from pathlib import Path
from lupa.lua51 import LuaRuntime
import hashlib,sys
w=Path.cwd();r=w/'nqt-release2610-route-physical-front-v4-hold';root=r/'source';cand=w/'nqt-recovery130/route-physical-front2609-v4';old=w/'nqt-release2609-route-front-hold/source'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
expected={'Route.lua':'d3d06efaf84be9d3e2b7b6d184393775e50404fe311ac46980585b314ba6372a','WorldRoute.lua':'fdfdb7e0acc5c49f0d0cdde028d25834c51a7bdb9cb328bac445c4cb6618e53c','RoutePresentation.lua':'9d5b2f39e83279fcd68c41a529cbb1be79ec9e8a2c90021edadef2c5e9eed8cb'}
for n,h in expected.items():assert sha(root/'NQT'/n)==sha(cand/'NQT'/n)==h
toc=(root/'NQT/NQT.toc').read_text().splitlines();assert toc[toc.index('CityApproachProof.lua')+1:toc.index('CityApproachProof.lua')+4]==['RoutePresentation.lua','Route.lua','WorldRoute.lua']
data={n:(root/'NQT'/n).read_text()for n in expected}
for n,h in [('QuestHUD.lua','d10a4dd649dc0957cc04e0f51528a4277b59c74f45b32e029462e686d1710609'),('Gatherer.lua','7cb4b98c91d320b242970a2f69e7538acbfb9a529228d1fa7040babed7eeaaeb'),('GatherRouteOverlays.lua','8688e15d88e22ddd336b49958cceaaec40649dbe4dcf8c582161efcfda8014d8'),('Walking.lua','6c115ee2fb651eb255eec5243a3692e2cb1309e709de1e1f2cda5058ab56d623'),('Quests.lua','dcc1e75388f3ee5d67617c610902963ea5aa8ffdf5ad6c30e70dc00a5b9723e4')]:
 assert sha(root/'NQT'/n)==sha(old/'NQT'/n)==h;print('UNCHANGED',n,h)
def run_fixture(f,mode,variants):
 s=(cand/'tests'/f).read_text()
 old='assert(loadstring(candidateM))("NQT",AT);load("GatherRouteData");load("GatherRouteOverlays");load("WorldRoute")'
 if old in s:
  s=s.replace(old,'load("GatherRouteData");load("GatherRouteOverlays")',1)
  a=s.index('local realRender=AT.RenderWorldQuestRoute');b=s.index('SlashCmdList={}',a)
  spy=s[a:b];s=s[:a]+s[b:]
  s=s.replace('load("Route")','assert(loadstring(candidateM))("NQT",AT);assert(type(AT.NewRoutePhysicalFront)=="function");load("Route");load("WorldRoute")\n'+spy,1)
 for v in variants:
  vm=LuaRuntime(unpack_returned_tuples=True);vm.globals().candidateR=data['Route.lua'];vm.globals().candidateW=data['WorldRoute.lua'];vm.globals().candidateM=data['RoutePresentation.lua']
  vm.execute(s,str(root),v,True,str(root),'front277-'+mode);print('MERGED PASS',v,mode,flush=True)
names=("width-gap","own-gap","map-gap","viewport-gap","disable","taxi","clear","old-complete","close","supersede","third","third-after","world-write-refused","world-show-refused","mini-show-refused","native-other-chart","native-floor","foreign-old-world","mini-allocation-refusal","world-allocation-refusal","old-retire-refusal","pin","pin-clear","guide","replace-root","pin-offmesh")
for mode in names:run_fixture('public-route-physical-front.lua',mode,('stock','openmap-own'))
for f,mode,variants in [('public-turnin.lua','turnin',('stock','openmap-own')),('public-guide-recovery.lua','guide',('stock','openmap-own')),('public-city-native.lua','city-native',('stock',))]:run_fixture(f,mode,variants)
print('MERGED DIRECT 57/57 exact actual TOC producer order')
