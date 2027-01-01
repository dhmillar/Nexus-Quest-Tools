from pathlib import Path
import hashlib,re,sys,collections
d=Path(sys.argv[1]).resolve()
def read(name):return (d/name).read_text()
def exact_marker(name,pattern,n):
 s=read(name);hits=re.findall(pattern,s);assert len(hits)==n and len(set(hits))==n,(name,len(hits),len(set(hits)),n)
 assert not re.search(r'\b(?:RED50|RED169|RED169MOVE|RED170VERTEX|RED integration|ERROR|RED [^\n]+)\b',s),name
 print(name,n,'verified distinct cases')
for n in ('rank-merged.log','rank-empty-merged.log'):
 exact_marker(n,r'AUTO-RESULT\t(stock|openmap-own)\t7\t0\t0\t0\t3\tRETIRE\t7\t0\trouted\b',2)
for n,c in [('alpha-merged.log',24),('vertex-merged.log',8),('movement-merged.log',4)]:
 exact_marker(n,r'GREEN(?:169MOVE|169|170VERTEX) ([^\r\n]+)',c)
for n,c in [('successor-validated.log',20),('reverse-final.log',22),('native-fresh.log',20)]:
 exact_marker(n,r'GREEN50 ([^\r\n]+)',c)
exact_marker('integrated-route10.log',r'GREEN integration-([^\r\n]+)',10)
print('TOTAL ROUTE NATIVE/DIRECT/SHARED 112/112')
expected={'reminder54.log':'TOTAL 54/54 green 0 red','reminder9.log':'TOTAL 9/9 green 0 red','reminder-settings12.log':'TOTAL 12 green 0 red','reminder-independent-settings12.log':'TOTAL 12 green 0 red','vendor27.log':'TOTAL 27 0','vendor9.log':'TOTAL 9 0','vendor-cpu15.log':'TOTAL 15 0','vendor-reminder-shared4.log':'TOTAL 4 0','questmenu36.log':'TOTAL 36 0','questmenu-shared1.log':'GREEN shared actual installed surface helper','riverglades-hud31.log':'TOTAL\t31\t31','riverglades-route32.log':'TOTAL\t32\t32','riverglades-render-search.log':'TOTAL\t12\t12','escort-catalog1189.log':'TOTAL\tcandidate\t1189\t10229','escort-fresh9.log':'TOTAL FRESH\t9\t29','escort-shared9.log':'TOTAL ACTUAL MERGED ESCORT/NEXUS 9/9'}
for n,marker in expected.items():
 s=read(n);assert marker in s,(n,marker)
 assert not re.search(r'(^|\n)(RED|Traceback|ERROR)\b',s),n
 print(n,marker)
census=read('escort-census4974.log')
prior=Path('nqt-2607-escort-coverage/all-current-candidate.log').read_text()
assert census==prior and len(census.splitlines())==4974 and len({row.split('\t')[0] for row in census.splitlines()})==4974
print('TOTAL ESCORT CENSUS 4974/4974 exact output byte-identical')
assert 'HUD\t[36] Food for the Taking\t\tfalse\tRiverglades\ttrue' in read('riverglades-render-search.log')
print('ALL EXACT TARGETED GROUPS GREEN')
