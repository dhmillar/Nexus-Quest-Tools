from pathlib import Path
import re,sys,collections,hashlib
root=Path(sys.argv[1]);logs=Path(sys.argv[2]);stage=Path(sys.argv[3])
expectedSHA={'Route.lua':'a7dd2a086ef39b62ecdd53d694a2f04a2e4f95697a99593b051c53269678280a','Quests.lua':'dcc1e75388f3ee5d67617c610902963ea5aa8ffdf5ad6c30e70dc00a5b9723e4','WorldRoute.lua':'44cf15b8252df4ccb464d5636cd6230594cb81d22581c182b730dfa928d19d23','Walking.lua':'6c115ee2fb651eb255eec5243a3692e2cb1309e709de1e1f2cda5058ab56d623'}
for n,h in expectedSHA.items():assert hashlib.sha256(((root if n=='Quests.lua' else stage)/'NQT'/n).read_bytes()).hexdigest()==h
groups={'prior567':root/'tests/route-label2585/route-cases.tsv',**{x:root/'tests/route-gap2590'/(x+'.tsv') for x in ['extra110','extra121','extra50','extra13','extra-gap50']},**{x:root/'tests/route-cumulative2592'/(x+'.tsv') for x in ['extra-owner34','extra-taxi12','extra-triple140']},**{x:root/'tests/route-pin2595'/(x+'.tsv') for x in ['extra-pin156','extra-pin10']}}
total=0
for n,m in groups.items():
 expected=set()
 for row in m.read_text().splitlines():
  g,rel,case,var,terrain,patch=row.split('\t');expected.add((g,Path(rel).name,var,case))
 actual=set();red=0;dups=0
 for p in logs.glob('historical-'+n+'*.log'):
  s=p.read_text();red+=s.count('RESULT RED\t')
  for line in s.splitlines(keepends=True):
   if 'RESULT PASS\t' not in line:continue
   match=re.search(r'RESULT PASS\t([^\t\n]+)\t([^\t\n]+)\t([^\t\n]+)\t([^\t\n]+)\n$',line)
   assert match,(p,line)
   k=match.groups();dups+=k in actual;actual.add(k)
 assert not red and not dups and actual==expected,(n,len(actual),len(expected),red,expected-actual,actual-expected)
 print(n,len(actual),'unique,',dups,'duplicates,',red,'red')
 total+=len(actual)
assert total==1263
print('TOTAL PACKAGER ACTUAL CANDIDATE HISTORICAL 1263/1263 unique zero red')
configs={'credits114':20,'fresh116':32,'fresh117':18,'successor-probe':4,'successor117':20,'successor118':16,'clear119':20,'ordinary120':20,'clipped121':6,'restore122':16,'pan120':10,'pan121':10,'spf123':12,'caption123':8,'caption124':10,'ordinary125':14}
count=0
for k,n in configs.items():
 t=(logs/f'latest-{k}.log').read_text()
 hits=re.findall(r'EXACT PASS\t'+re.escape(k)+r'\t(stock|openmap-own)\t([^\t\r\n]+)\t',t)
 assert len(hits)==n and len(set(hits))==n,(k,len(hits),n)
 assert f'TOTAL EXACT {k} {n} green 0 red' in t
 assert collections.Counter(v for v,c in hits)=={'stock':n//2,'openmap-own':n//2}
 count+=n;print(k,n,'unique cases, 0 red')
assert count==236
print('TOTAL PACKAGER ACTUAL CANDIDATE LATEST 236/236 unique zero red')
