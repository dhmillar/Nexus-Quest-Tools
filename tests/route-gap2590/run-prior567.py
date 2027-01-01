from pathlib import Path
from lupa.lua51 import LuaRuntime
import hashlib,sys
home=Path(__file__).resolve().parent
root=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else home.parents[1]
expected={'Route.lua':'546d4ed3bbadd260ddac7660d7c8ae359ce3a541546d1b2653d2d55f4031d769','WorldRoute.lua':'23ca44222257375f108d01e377ce41cc9f8a74344f65a21c50980b7603edd8f0','Walking.lua':'e830ba180192e424feab11c1ef8c65d0714ad26e88b0ae74c8074b151a68f27f','GatherRouteOverlays.lua':'8688e15d88e22ddd336b49958cceaaec40649dbe4dcf8c582161efcfda8014d8'}
entries=[]
for row in (home.parent/'route-label2585/route-cases.tsv').read_text().splitlines():
 group,rel,c,v,terrain,patch=row.split('	')
 entries.append((group,home.parent/'route-label2585/fixtures'/rel,c,v,terrain=='True',patch or None))
assert len(entries)==567
if '--group' in sys.argv:
 wanted=sys.argv[sys.argv.index('--group')+1]
 entries=[e for e in entries if e[0]==wanted]
# Force exact actual merged source path for all modules, including historical fixture aliases.
good=0;bad=0
for group,p,c,v,terrain,patch in entries:
 s=p.read_text()
 if patch=='positive-viewport' and c=='fresh52-native-world-canvas-resize-during-retire':
  old='activeCanvas.w=1280;activeCanvas.h=860;WorldMapFrame:OnMapChanged()'
  new='activeCanvas.w=1280;activeCanvas.h=860;activeCanvas.parent.w=1280;activeCanvas.parent.h=860;WorldMapFrame:OnMapChanged()'
  assert old in s
  s=s.replace(old,new,1)
 seen={}
 def exact(path):
  name=path.replace('\\','/').rsplit('/',1)[-1]
  if name in expected:
   actual=root/'NQT'/name
   digest=hashlib.sha256(actual.read_bytes()).hexdigest()
   assert digest==expected[name],(name,digest)
   seen[name]=digest
   return str(actual)
  return path
 l=LuaRuntime(unpack_returned_tuples=True)
 l.globals().exact_loaded_path=exact
 l.execute('local original=loadfile;loadfile=function(p,...)return original(exact_loaded_path(p),...)end')
 try:
  l.execute(s,str(root),v,terrain,str(root),c)
  assert {'Route.lua','WorldRoute.lua'}<=set(seen)
  if terrain:assert 'Walking.lua' in seen
  print('RESULT PASS',group,p.name,v,c,';'.join(k+'='+h for k,h in sorted(seen.items())),sep='\t',flush=True);good+=1
 except Exception as e:print('RESULT RED',group,p.name,v,c,str(e),sep='\t',flush=True);bad+=1
print(f'TOTAL actual merged route {good} green {bad} red',flush=True)
raise SystemExit(bool(bad))
