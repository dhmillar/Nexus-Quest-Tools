from pathlib import Path
from lupa.lua51 import LuaRuntime
import hashlib,sys
candidate=Path("nqt-release2612-dungeon-guide-v6-hold/source").resolve()
home=Path("nqt-recovery130").resolve()
root=candidate
history=home/"source"
sources={'TerrainLoader.lua':candidate/'NQT/TerrainLoader.lua','Route.lua':candidate/'NQT/Route.lua','Walking.lua':candidate/'NQT/Walking.lua','Transit.lua':candidate/'NQT/Transit.lua','WorldRoute.lua':candidate/'NQT/WorldRoute.lua','Quests.lua':candidate/'NQT/Quests.lua','NQTDBWalking.lua':candidate/'NQT_Terrain/NQTDBWalking.lua','CaveWalking.lua':candidate/'NQT_Terrain/CaveWalking.lua','Stormwind71542.lua':candidate/'NQT_Terrain/Stormwind71542.lua','GatherRouteOverlays.lua':candidate/'NQT/GatherRouteOverlays.lua','RoutePresentation.lua':root/'NQT/RoutePresentation.lua'}
expected={'TerrainLoader.lua': '7785477c91414b8c20c213cc02e79bc025295b3212ef25c74122e23463426235', 'Route.lua': '449032c7da6539ca342582355b9b5c69d13d14c399bfa5becd555a507f42bf2b', 'Walking.lua': '5b123c688004b00025f9eb4c5ae11e448fd9c2fa3d3d7de0047f7c79e6c35396', 'Transit.lua': '59259a0fbf2307f3f4a2b051c4b706ed8a65aed1d9bf38ea3f690fbbfdb9af85', 'WorldRoute.lua': '3b85e31c92d665340fd24b82d65d15819b11d2da548721eaddb541f4ef4e64f7', 'Quests.lua': '3c1437481a711e6ac7e660c707131999d84be2bd2fffad3381151ff693bf1523', 'NQTDBWalking.lua': 'fd21811a1664b0055e5b56da7006de313fe2bc2083d6a52111c1dbdab300c1cf', 'CaveWalking.lua': 'ba958d0164e8945ab6366791e0517429c04e89f9d56da3ee7b300e11d850ca81', 'Stormwind71542.lua': '08d1cea0f2e9440dbb2d924fabe3793d9d78496789d3daba78d00e11fe9d15db', 'GatherRouteOverlays.lua': 'a74d058541006ff0b520ebf50941ac4b48a5a5b57f570779fe90ab4fc28ab7e4', 'RoutePresentation.lua': '9d5b2f39e83279fcd68c41a529cbb1be79ec9e8a2c90021edadef2c5e9eed8cb'}
for name,actual in sources.items(): assert hashlib.sha256(actual.read_bytes()).hexdigest()==expected[name]
m0=history/"tests/route-label2585";m1=history/"tests/route-gap2590";m2=history/"tests/route-cumulative2592";m3=history/"tests/route-pin2595"
groups={"prior567":m0/"route-cases.tsv",**{x:m1/(x+".tsv") for x in ["extra110","extra121","extra50","extra13","extra-gap50"]},**{x:m2/(x+".tsv") for x in ["extra-owner34","extra-taxi12","extra-triple140"]},**{x:m3/(x+".tsv") for x in ["extra-pin156","extra-pin10"]}}
mode='extra-pin156';manifest=groups[mode];cases=[]
for row in manifest.read_text().splitlines():
 g,rel,c,v,terrain,patch=row.split("\t");cases.append((g,manifest.parent/"fixtures"/rel,c,v,terrain=="True",patch or None))
cases=[x for x in cases if x[2]=='pin101-fresh105-close-reopen']
assert cases
good=bad=0
for g,p,c,v,terrain,patch in cases:
 s=p.read_text()
 if c=='pin101-fresh105-close-reopen':
  old='  assert(AT.GetQuestRouteStatus()=="routed" and AT.GetWalkingNavigationID()==-1 and seen(Minimap)>0 and seen(activeCanvas)==0 and not WorldMapFrame:IsVisible(),"native closed pin did not actually commit before open")'
  new="  local function terminalAt(u,v)\n   local scale=math.min(Minimap.w,Minimap.h)*.5/nativeRadius\n   local dx,dy=(u-x)*5287.5,(y-v)*3525\n   local angle=nativeRotate and nativeFacing or 0\n   local X,Y=(dx*math.cos(angle)+dy*math.sin(angle))*scale,(-dx*math.sin(angle)+dy*math.cos(angle))*scale\n   local points={};local function put(a,b)\n    local k=string.format(\"%.4f,%.4f\",a,b)\n    local p=points[k] or {a,b,0};p[3]=p[3]+1;points[k]=p\n   end\n   for r in pairs(oldSet(Minimap))do local _,a,b,c=r:GetStartPoint();local _,d,e,f=r:GetEndPoint();assert(a==r.parent and d==r.parent);put(b,c);put(e,f)end\n   local found,n=false,0;for _,p in pairs(points)do if p[3]==1 then n=n+1;if (p[1]-X)^2+(p[2]-Y)^2<1e-5 then found=true end end end\n   return found and n==2\n  end\n  local job,state,current=AT.GetRouteDiagnosticWalkingState()\n  assert(AT.GetQuestRouteStatus()==\"loading\" and AT.GetWalkingNavigationID()==-1 and current==alt\n   and terminalAt(other.x,other.y) and not terminalAt(u,v)\n   and seen(Minimap)>0 and seen(activeCanvas)==0 and not WorldMapFrame:IsVisible(),\"closed native pin event must not claim interior old B vertex as current C terminal\")\n  local settled\n  for i=1,40 do\n   advance(.12)\n   assert(seen(Minimap)>0 and seen(activeCanvas)==0 and not WorldMapFrame:IsVisible(),\"closed native map must preserve complete mini\")\n   local job,state,current=AT.GetRouteDiagnosticWalkingState()\n   if AT.GetQuestRouteStatus()==\"routed\" and current==-1 and terminalAt(u,v) then settled=i;break end\n   assert(terminalAt(other.x,other.y) or terminalAt(u,v),\"closed native map showed neither signed B nor C terminal\")\n  end\n  print(\"ACTUAL_CLOSED_PIN_TERMINAL\",variant,settled,AT.GetQuestRouteStatus(),AT.GetRouteDiagnosticWalkingState())\n  assert(settled,\"actual C never settled before world reopen\")\n  for i=1,6 do advance(.12);assert(terminalAt(u,v) and seen(activeCanvas)==0 and not WorldMapFrame:IsVisible())end\n"
  assert old in s;s=s.replace(old,new,1)
 if patch=="positive-viewport" and c=="fresh52-native-world-canvas-resize-during-retire":
  old="activeCanvas.w=1280;activeCanvas.h=860;WorldMapFrame:OnMapChanged()";new="activeCanvas.w=1280;activeCanvas.h=860;activeCanvas.parent.w=1280;activeCanvas.parent.h=860;WorldMapFrame:OnMapChanged()"
  assert old in s;s=s.replace(old,new,1)
 seen={}
 def exact(path):
  name=path.replace("\\","/").rsplit("/",1)[-1]
  if name in sources:
   actual=sources[name];digest=hashlib.sha256(actual.read_bytes()).hexdigest();assert digest==expected[name]
   seen[name]=digest;return str(actual),name
  return path,""
 vm=LuaRuntime(unpack_returned_tuples=True);vm.globals().exact_loaded_path=exact
 vm.globals().exact_module_path=str(sources["RoutePresentation.lua"])
 vm.execute("""local original=loadfile;local moduleLoaded=false
loadfile=function(p,...)
 local path,name=exact_loaded_path(p);local f,e=original(path,...)
 if name~="" then assert(f,e) end
 if name=="WorldRoute.lua" or name=="Route.lua" then
  return function(...)
   if not moduleLoaded then
    local mp,mn=exact_loaded_path(exact_module_path);assert(mn=="RoutePresentation.lua")
    assert(original(mp))(...);moduleLoaded=true
    local _,AT=...;assert(type(AT.NewRoutePhysicalFront)=="function")
   end
   return f(...)
  end
 end
 return f,e
end""")
 try:
  vm.execute(s,str(root),v,terrain,str(root),c)
  assert {"Route.lua","WorldRoute.lua","RoutePresentation.lua"}<=set(seen),seen
  if terrain: assert "Walking.lua" in seen
  print("RESULT PASS",g,p.name,v,c,sep="\t",flush=True);good+=1
 except Exception as e:print("RESULT RED",g,p.name,v,c,str(e),sep="\t",flush=True);bad+=1
print("TOTAL EXACT PHYSICAL FRONT",mode,good,"green",bad,"red",flush=True)
raise SystemExit(bool(bad))
