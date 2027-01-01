from pathlib import Path
from lupa.lua51 import LuaRuntime
import os,sys
ROOT='nqt-release2595-sweep106-hold/source'
CAND=os.getenv('NQT_CANDIDATE','nqt-routing-10h/sweep124')
s=Path('nqt-routing-10h/tests/physical-sweep110-long-motion.lua').read_text()
key='elseif attack:find("^pin101%-") then'
assert s.count(key)==1
branch=r'''elseif attack:find("^ordinary125%-") then
 (function()
 turnOffHerb();validateTransition=nil
 local work=AT.GetRouteDiagnosticWalkingState()
 local prev=activeCanvas.parent
 local pl,pb,pw,ph=prev:GetRect()
 local cl,cb,cw,ch=activeCanvas:GetRect()
 local function actual()
  local count=0;local endpoint=false
  local function onPath(u,v)
   local best=math.huge
   for i=1,#initial.waypoints-1 do local a,b=initial.waypoints[i],initial.waypoints[i+1];local dx,dy=b.x-a.x,b.y-a.y;local len=dx*dx+dy*dy
    if len>0 then local f=math.max(0,math.min(1,((u-a.x)*dx+(v-a.y)*dy)/len));best=math.min(best,(u-a.x-f*dx)^2+(v-a.y-f*dy)^2)end end
   return best<1e-10
  end
  local w,h=activeCanvas:GetWidth(),activeCanvas:GetHeight()
  for _,r in ipairs(lines)do if r.line and not r.nqtHerbThickness and r.parent and r.parent.parent==activeCanvas and r:IsVisible() and r:GetEffectiveAlpha()>0 and r.start and r.finish then
   local A,p,a,b=r:GetStartPoint();local B,q,c,d=r:GetEndPoint();assert(A=="TOPLEFT" and B=="TOPLEFT" and p==activeCanvas and q==activeCanvas and onPath(a/w,-b/h) and onPath(c/w,-d/h),"visible native world path no longer follows original signed route")
   if (a/w-goal.x)^2+(-b/h-goal.y)^2<1e-10 or (c/w-goal.x)^2+(-d/h-goal.y)^2<1e-10 then endpoint=true end
   count=count+1
  end end
  return count,endpoint
 end
 local function clip()
  prev.l=700;prev.b=0;prev.w=280;prev.h=ph
  WorldMapFrame:OnMapChanged()
 end
 local function restore()
  prev.l=pl;prev.b=pb;prev.w=pw;prev.h=ph
  WorldMapFrame:OnMapChanged()
 end
 local blank,late,maxDelay=0,0,0
 local cycles=attack=="ordinary125-repeat" and 32 or 3
 for k=1,cycles do
  if attack=="ordinary125-closed" then WorldMapFrame:Hide()end
  clip()
  for i=1,7 do
   if attack=="ordinary125-moving" or attack=="ordinary125-repeat" then at(1,(i%7)*.07) end
   if attack=="ordinary125-camera" or attack=="ordinary125-moving" or attack=="ordinary125-repeat" then nativeFacing=(i+k)*.17;nativeRadius=i%2==0 and 150 or 180 end
   advance(.12);if seen(Minimap)==0 then blank=blank+1 end
  end
  if attack=="ordinary125-chart" then mapID=1412;WorldMapFrame:OnMapChanged();pulse(4);assert(seen(activeCanvas)==0);mapID=1411 end
  if attack=="ordinary125-resized" then cw=1002+k*40;ch=668+k*30;activeCanvas.w=cw;activeCanvas.h=ch;pw=cw;ph=ch end
  restore()
  if attack=="ordinary125-closed" then WorldMapFrame:Show()end
  local got=false
  for i=1,20 do
   advance(.12);if seen(Minimap)==0 then blank=blank+1 end
   if seen(activeCanvas)>0 then local count,endpoint=actual();if count>0 and endpoint then got=true;maxDelay=math.max(maxDelay,i-1);break end end
  end
  if not got then late=late+1 end
  print("CLIP125",variant,attack,k,blank,late,maxDelay,seen(Minimap),seen(activeCanvas),AT.GetQuestRouteStatus(),work,AT.GetRouteDiagnosticWalkingState())
  assert(blank==0,"minimap blank while native world clip changed")
  assert(got and AT.GetQuestNavigationID()==qid and AT.GetQuestRouteStatus()=="routed","restored ordinary native world view never regained signed current route")
  assert(AT.GetRouteDiagnosticWalkingState()==work,"ordinary native viewport caused route solver change")
 end
 end)()
'''
s=s.replace(key,branch+key,1)
cases=sys.argv[1:] or ['stationary','moving','camera','repeat','closed','chart','resized']
bad=0
for c in cases:
 for v in ('stock','openmap-own'):
  print('CASE125',v,c,CAND,flush=True)
  try:
   l=LuaRuntime(unpack_returned_tuples=True);l.execute(s,ROOT,v,True,CAND,'ordinary125-'+c)
   print('GREEN125',v,c,flush=True)
  except Exception as e: print('RED125',v,c,e,flush=True);bad+=1
raise SystemExit(bool(bad))
