from pathlib import Path
import os,json,re,collections
e=Path(__file__).resolve().parents[1];logs=e/'logs';root=Path(os.environ['NQT_ROUTE_FIXTURES'])
paths={'prior567':root/'tests/route-label2585/route-cases.tsv',**{x:root/'tests/route-gap2590'/(x+'.tsv') for x in ['extra110','extra121','extra50','extra13','extra-gap50']},**{x:root/'tests/route-cumulative2592'/(x+'.tsv') for x in ['extra-owner34','extra-taxi12','extra-triple140']},**{x:root/'tests/route-pin2595'/(x+'.tsv') for x in ['extra-pin156','extra-pin10']}}
latest={'credits114':20,'fresh116':32,'fresh117':18,'successor-probe':4,'successor117':20,'successor118':16,'clear119':20,'ordinary120':20,'clipped121':6,'restore122':16,'pan120':10,'pan121':10,'spf123':12,'caption123':8,'caption124':10,'ordinary125':14}
allkeys=set(); nh=nl=0
for group,p in paths.items():
 rows=[line.split('\t') for line in p.read_text().splitlines()]
 for begin in range(0,len(rows),80):
  end=min(len(rows),begin+80);f=logs/f'historical-{group}-{begin}-{end}.log';t=f.read_text()
  expected=[('RESULT PASS\t'+'\t'.join((g,Path(rel).name,v,case))) for g,rel,case,v,terrain,patch in rows[begin:end]]
  assert len(expected)==len(set(expected)),(group,begin)
  parsed=re.findall(r'RESULT PASS\t[^\r\n]+',t)
  assert collections.Counter(parsed)==collections.Counter(expected),(group,begin,[k for k in expected if k not in parsed],[k for k in parsed if k not in expected])
  assert t.count('RESULT PASS\t')==len(expected) and 'RESULT RED\t' not in t and f'{len(expected)} green 0 red' in t,(group,begin)
  assert not allkeys.intersection(expected);allkeys.update(expected)
  nh+=len(expected);print('PASS exact manifest rows',group,begin,end,len(expected))
for group,n in latest.items():
 f=logs/f'latest-{group}.log';t=f.read_text()
 hits=re.findall(r'EXACT PASS\t'+re.escape(group)+r'\t(stock|openmap-own)\t([^\t\r\n]+)\t',t)
 assert len(hits)==n and len(set(hits))==n,(group,len(hits),n)
 assert collections.Counter(v for v,c in hits)=={'stock':n//2,'openmap-own':n//2}
 assert f'TOTAL EXACT {group} {n} green 0 red' in t,(group,'missing total')
 nl+=n;print('PASS exact latest',group,n)
assert (nh,nl)==(1263,236)
print('TOTAL EXACT MERGED 1263 historical + 236 latest = 1499 green 0 red')
