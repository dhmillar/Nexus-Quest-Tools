-- Real Route.lua refresh and WorldRoute.lua plus a public-native frame/
-- coordinate adapter; includes actual packaged terrain solves. No live client.
local root,variant,terrain,candidate,attack=...;root=root or "."
local AT={db={enabled=true,showQuestRoute=true,gathererRouteOverlays=false},char={}}
local check=function(b,msg) assert(b,msg) end
local frames,lines,drawWrites,hidden={}, {},0,0
local transitionLog={}
local stock,own,activeCanvas,refuseWorld,validateTransition,refuseViewport,failMode
local blankTransitions,faults=0,0
local actualChart=1411
local combatState,taxiState,instanceState=false,false,false
local expectedLoads=attack=="terrain-cold-refusal" and 2 or 1
local function mark(event,widget) transitionLog[#transitionLog+1]={event,widget};if validateTransition then validateTransition(event,widget) end end
local function noop()end
local function obj(parent)
 local f={parent=parent,shown=true,w=1002,h=668,alpha=1,level=5,strata="MEDIUM",children={},scripts={}}
 function f:GetParent()return self.parent end
 function f:IsShown()return self.shown end
 function f:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible()) end
 function f:GetAlpha()return self.alpha end
 function f:GetEffectiveAlpha()return self.alpha*(self.parent and self.parent:GetEffectiveAlpha() or 1) end
 function f:GetEffectiveScale()return self.scale or 1 end
 function f:GetWidth()if failMode=="canvas-dimensions" and self==activeCanvas then faults=faults+1;return nil end;return self.w end;function f:GetHeight()return self.h end
 function f:GetRect()if refuseViewport and activeCanvas and self==activeCanvas.parent or failMode=="canvas-rectangle" and self==activeCanvas then faults=faults+1;return nil end;return self.l or 0,self.b or 0,self.w,self.h end
 function f:GetFrameLevel()return self.level end;function f:SetFrameLevel(v)self.level=v end
 function f:GetFrameStrata()return self.strata end;function f:SetFrameStrata(v)self.strata=v end
 function f:IsForbidden()return false end;function f:CanBeAccessedInContext()return true end
 function f:IsProtected()return false end;function f:IsAnchoringRestricted()return false end
 function f:SetAllPoints(p)self.anchor=p end
 function f:SetSize(w,h)self.w,self.h=w,h end
 function f:SetPoint(a,p,b,x,y) self.point,self.relative,self.relpoint,self.x,self.y=a,p,b,x,y;drawWrites=drawWrites+1 end
 function f:ClearAllPoints()end
 function f:Show()local changed=not self.shown
 if changed and self.line and self.parent and ((failMode=="world-reveal" and self.parent.parent==activeCanvas) or (failMode=="minimap-reveal" and self.parent.parent==Minimap)) then faults=faults+1;return end
 self.shown=true;if changed then mark("show",self)end end
 function f:Hide()local changed=self.shown;self.shown=false;if changed then hidden=hidden+1;mark("hide",self) end end
 function f:SetAlpha(a)self.alpha=a end
 function f:SetScript(k,fn)self.scripts[k]=fn end
 function f:SetText(v)self.text=v end;function f:GetText() return self.text or "" end
 function f:SetTextColor(...)self.textColor={...}end
 function f:GetTextColor()return unpack(self.textColor or {1,1,1,1})end
 function f:SetColorTexture(...)self.color={...}end
 function f:SetTexture(s)self.texture=s end
 function f:SetVertexColor(...)self.tint={...}end
 function f:SetThickness(t)self.thickness=t end;function f:GetThickness()return self.thickness or 1 end
 function f:SetStartPoint(a,p,x,y)self.start={a,p,x,y};drawWrites=drawWrites+1 end
 function f:SetEndPoint(a,p,x,y)if refuseWorld and self.line and self.parent and self.parent.parent==activeCanvas and not self.shown then faults=faults+1;error("refused native world write") end;self.finish={a,p,x,y};drawWrites=drawWrites+1 end
 function f:GetStartPoint()return unpack(self.start or {}) end;function f:GetEndPoint()return unpack(self.finish or {}) end
 f.RegisterEvent=noop;f.UnregisterEvent=noop;f.UnregisterAllEvents=noop;f.GetScript=function(self,k)return self.scripts[k]end;f.GetRegions=function()return end;f.SetMovable=noop;f.RegisterForDrag=noop;f.SetClampedToScreen=noop;f.SetShadowOffset=noop;f.SetShadowColor=noop;f.EnableMouse=noop;f.SetParent=function(self,p)self.parent=p end
 function f:CreateFontString()local a=obj(self);a.font=true;self.children[#self.children+1]=a;return a end
 function f:CreateTexture()local a=obj(self);a.textureRegion=true;self.children[#self.children+1]=a;return a end
 function f:CreateLine(_,layer)local a=obj(self);a.line=layer=="OVERLAY";self.children[#self.children+1]=a;lines[#lines+1]=a;return a end
 return f
end
function CreateFrame(_,_,p)local f=obj(p);frames[#frames+1]=f;if p then p.children[#p.children+1]=f end;return f end
local now=10
function GetTime()return now end
UIParent=obj()
WorldMapFrame=obj()
local port=obj(WorldMapFrame)
stock=obj(port);port.Child=stock
local ownport=obj(WorldMapFrame)
own=obj(ownport)
local pad=obj(ownport)
local mapID=1411
function WorldMapFrame:GetMapID()return mapID end
function WorldMapFrame:GetCanvas()return stock end
WorldMapFrame.ScrollContainer=port
Minimap=obj();Minimap.w=170;Minimap.h=170
function CreateVector2D(x,y)return {GetXY=function()return x,y end} end
C_Map={GetMapInfo=function(id)return {mapID=id,mapType=id==947 and 1 or 3,parentMapID=1414}end,
 GetBestMapForUnit=function()return actualChart end,
 GetWorldPosFromMapPos=function(id,p)local x,y=p:GetXY();return 1,CreateVector2D(x*1000,y*1000)end,
 GetMapPosFromWorldPos=function(_,p,id)local x,y=p:GetXY();return id,CreateVector2D(x/1000,y/1000)end}
function IsInInstance()return instanceState,instanceState and "party" or "none" end
function InCombatLockdown()return combatState end
local qid=123
local source="selected"
function AT.GetQuestNavigationID()return qid,source end
AT.GetWalkingNavigationID=AT.GetQuestNavigationID
local showing=false;local ownOn=false;local art=120
activeCanvas=stock
if variant=="openmap-own" then showing="stitched";ownOn=true;stock.alpha=0;activeCanvas=own end
local mod={OwnViewOn=function()return ownOn end,OwnCanvas=function()if ownOn then return own,1,180,"HIGH" end end,
 DungeonViewShown=function()return false end,PadViewShown=function()return showing=="pad" end}
OpenMap={GetModule=function(_,name)check(name=="worldmap","bad module");return mod end}
OpenMapAPI={major=1,version=7,Showing=function()return showing end,
 IsStitched=function()return showing=="stitched" end,ArtTopLevel=function()return art end,
 GetView=function()return .5,.5,1 end,GetPadMap=function()return pad,947,.5,.5,1 end,
 WorldFromMap=function(id,x,y)if id==1411 then return x,y end end,
 MapFromWorld=function(id,x,y)if id==1411 then return x,y end end,
 CanvasFromWorldPos=function(_,x,y)return x/1000,y/1000 end}
local nativeState,errors,namespace,attempts={},{},{},0
local function manifest(n)
 local f=assert(io.open(candidate.."/"..n.."/"..n..".toc","r"))
 local files={};for line in f:lines()do if line:match("%.lua%s*$") then files[#files+1]=line:match("^%s*(.-)%s*$")end end
 f:close();return files
end
local function nativeLoad(n)
 nativeState[n]="loading"
 local ns={};namespace[n]=ns
 for _,f in ipairs(manifest(n))do
   local ok,err=pcall(assert(loadfile(candidate.."/"..n.."/"..f)),n,ns)
   if not ok then errors[n]=true;print("NATIVE LOAD ERROR",n,f,err);return nil,"LOAD_FAILED" end
 end
 nativeState[n]="loaded"
 return true
end
C_AddOns={
 IsAddOnLoaded=function(n)return nativeState[n]~=nil,nativeState[n]=="loaded"end,
 DoesAddOnHaveLoadError=function(n)return errors[n]==true end,
 IsAddOnLoadOnDemand=function(n)return n=="NQT_Terrain" or n=="NQT_Database" end,
 IsAddOnLoadable=function()return true end,
 LoadAddOn=function(n)
   attempts=attempts+1;assert(n=="NQT_Terrain")
   assert(not combatState and not taxiState and not instanceState,"native load while blocked")
   if attack=="terrain-cold-refusal" and attempts==1 then return nil,"LOAD_FAILED" end
   local loaded,reason=nativeLoad(n)
   if attack=="terrain-owner-change" then qid=nil end
   return loaded,reason
 end,
}
assert(nativeLoad("NQT_Database"))
nativeState.NQT="loading"
local function load(f)assert(loadfile(candidate.."/NQT/"..f..".lua"))("NQT",AT)end
load("NamespaceBridge");assert(AT.NQTDatabaseModuleReady==true)
load("TerrainLoader")
nativeState.NQT="loaded"
load("GatherRouteOverlays");load("WorldRoute")

local x,y=.21,.30
local mode="path"
local path={current71542Graph=true,roadAware=false,waypoints={{map=1411,x=.21,y=.30},{map=1411,x=.30,y=.33},{map=1411,x=.35,y=.40},{map=1411,x=.42,y=.52}},yards=440}
local goal=path.waypoints[4]
C_Map.GetPlayerMapPosition=function(id)return id==1411 and CreateVector2D(x,y)end
C_Map.GetMapWorldSize=function()return 1000,1000 end
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()return nil end
C_QuestLog={IsOnQuest=function(q)return q==qid end,ReadyForTurnIn=function()return false end,IsComplete=function()return false end,GetQuestObjectives=function()return {{text="Quest objective",type="monster",finished=false,numFulfilled=0,numRequired=10}} end,GetNextWaypointForMap=function(q,map)return goal.x,goal.y end,GetNextWaypoint=function()return goal.map,goal.x,goal.y end}
C_SuperTrack={GetSuperTrackedQuestID=function()return qid end,IsSuperTrackingUserWaypoint=function()return false end}
function GetBuildInfo()return "1.60.1","71619" end
function UnitGUID()return "Player-0-123456" end
function UnitFactionGroup()return "Horde" end
function UnitPosition()return x*1000,y*1000,30,1 end
function IsIndoors()return false end;function IsSwimming()return false end;function IsFlying()return false end;function IsFalling()return false end;function UnitOnTaxi()return taxiState end;function UnitInVehicle()return false end;function UnitIsDeadOrGhost()return false end
function GetCVarBool()return false end
function GetMinimapShape()return "SQUARE" end
C_Minimap={GetViewRadius=function()return 150 end}
function AT.IsQuestTurnInNavigation()return false end
function AT.GetFocusedQuestRoutePoint()return qid,goal.map,goal.x,goal.y end
function AT.GetFocusedQuestWalkingPath()if mode=="path" then return path,goal,"routed" elseif mode=="pending" then return nil,nil,"planning" else return nil,nil,"offmesh" end end
function AT.CheckPublishedDryWalk(p,q,from)return mode=="path" and p==path and q==qid and from.map==1411 end
function AT.HasPriorityWaypoint()return false end
function AT.GetWalkingTravelSuspension()if instanceState then return "interior" elseif taxiState then return "not_walking" end end
-- Additional integration with a real current-build packaged terrain solve.
-- The recorded source cell is a public Durotar grid coordinate, not the
-- player's position; the native API adapter round-trips the real chart.
local solveTerrain
if terrain then
 local loX,loY,hiX,hiY=-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297
 local function uv(X,Y)return (hiY-Y)/(hiY-loY),(hiX-X)/(hiX-loX) end
 local function worldXY(u,v)return hiX-v*(hiX-loX),hiY-u*(hiY-loY) end
 C_Map.GetWorldPosFromMapPos=function(id,p)local u,v=p:GetXY();return 1,CreateVector2D(worldXY(u,v))end
 C_Map.GetMapPosFromWorldPos=function(w,p,id)local a,b=p:GetXY();return id or 1411,CreateVector2D(uv(a,b))end
 C_Map.GetMapInfo=function(id)return {mapID=id,mapType=id==1411 and 3 or 2,parentMapID=id==1411 and 1414 or 947}end
 C_Map.GetMapWorldSize=function()return hiY-loY,hiX-loX end
 C_Map.GetMapInfoAtPosition=function()return {mapID=1411,mapType=3,parentMapID=1414}end
 local pending={}
 C_Timer={After=function(_,fn)pending[#pending+1]=fn end}
 local step=(1600/3)/67
 function UnitPosition()
  local a,b=worldXY(x,y);local D=AT.NQTDB.Current71542Worlds and AT.NQTDB.Current71542Worlds[1]
  local read=D and AT.GetCaveWorldReaders and AT.GetCaveWorldReaders(1)
  local _,z
  if read then _,z=read(math.floor(a/step-D.tx*D.cells),math.floor(b/step-D.ty*D.cells)) end
  return a,b,z or 30,1
 end
 -- Independently verified connected ordinary cell centers from the
 -- packaged 71542 graph under 71619's explicit compatibility contract.
 x,y=uv(1078.6069651741,-4366.1691542289)
 local u,v=uv(1174.1293532338,-4429.8507462687);goal={map=1411,x=u,y=v}
 function solveTerrain()
  local from={map=1411,x=x,y=y};local api=assert(AT.GetBundledWalkingAPI(from))
  local result,why;assert(api.WalkPath("quest-motion-terrain-fixture",from,goal,function(p,e)result,why=p,e end))
  local n=0;while #pending>0 do local f=table.remove(pending,1);now=now+.03;f();n=n+1;assert(n<1500)end
  assert(result and result.current71542Graph==true and #result.waypoints>=3,why)
  return result
 end
 local first=true
 local orig=AT.GetFocusedQuestWalkingPath
 function AT.GetFocusedQuestWalkingPath(...)
   if first then
     assert(AT.IsTerrainLoaded() and attempts==expectedLoads,"real Route tried solving before terrain commit")
     path=solveTerrain();first=false
     assert(math.abs(path.yards-121.90019502488)<.001 and #path.waypoints==13,"real split terrain graph changed")
   end
   return orig(...)
 end
end
local function seen(parent)
 local count=0;local first
 for _,l in ipairs(lines)do
    if l.line and l.parent and l.parent.parent==parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then count=count+1;first=first or l end
 end
 return count,first
end
local realRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(state,q,snap,...)
 AT.lastStatus,AT.lastSnapshot=state,snap
 return realRender(state,q,snap,...)
end
load("Route")
local oldqid=qid
qid=nil;AT.InitQuestRoute()
assert(attempts==0 and not AT.IsTerrainLoaded(),"cold idle actual route init loaded terrain")
qid=oldqid
if attack=="terrain-cold-combat" then combatState=true
elseif attack=="terrain-cold-taxi" then taxiState=true
elseif attack=="terrain-cold-instance" then instanceState=true end
AT.RefreshQuestRoute()
if attack=="terrain-cold-combat" or attack=="terrain-cold-taxi" or attack=="terrain-cold-instance" then
 assert(attempts==0 and not AT.IsTerrainLoaded() and seen(Minimap)==0 and seen(activeCanvas)==0,"blocked cold route loaded or painted terrain")
 combatState,taxiState,instanceState=false,false,false
 now=now+.3;AT.RefreshQuestRoute()
elseif attack=="terrain-cold-refusal" then
 assert(attempts==1 and not AT.IsTerrainLoaded() and seen(Minimap)==0 and seen(activeCanvas)==0,"refused terrain route painted")
 now=now+.3;AT.RefreshQuestRoute();assert(attempts==1,"rejected request retried without backoff")
 now=now+5.1;AT.RefreshQuestRoute()
elseif attack=="terrain-owner-change" then
 assert(attempts==1 and AT.IsTerrainLoaded() and seen(Minimap)==0 and seen(activeCanvas)==0,"old owner painted across native load")
 qid=oldqid;now=now+.3;AT.RefreshQuestRoute()
end
assert(attempts==expectedLoads and AT.IsTerrainLoaded(),"positive route demand did not load terrain once")
local function checkRoute(tag)
 local m,ml=seen(Minimap);local w,wl=seen(activeCanvas)
 print(tag,AT.lastStatus,AT.GetQuestRouteStatus(),m,w)
 return m,w,ml,wl
end
local m,w=checkRoute("initial")
assert(m>0 and w>0,"fixture must have actual mini/world route before motion")
validateTransition=function(event,widget)if event=="hide" and (seen(Minimap)==0 or seen(activeCanvas)==0) then blankTransitions=blankTransitions+1 end end
if terrain then
 local first=path
 for i=2,6 do
  x,y=path.waypoints[i].x,path.waypoints[i].y;mode="pending";now=now+.3;AT.RefreshQuestRoute()
  assert(seen(Minimap)>0 and seen(activeCanvas)>0,"actual terrain route blank during native motion and pending solve")
  mode="path";now=now+.3;AT.RefreshQuestRoute();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
 end
 path=solveTerrain();assert(path~=first);mode="path"
 if attack=="terrain-viewport" then
  local _,oldMini=seen(Minimap);local _,oldWorld=seen(activeCanvas)
  refuseViewport=true;faults=0;now=now+.3;AT.RefreshQuestRoute()
  assert(faults>0,"terrain viewport fault did not execute")
  assert(oldMini:IsVisible() and oldWorld:IsVisible() and seen(Minimap)>0 and seen(activeCanvas)>0,"actual terrain replacement lost its prior pair on viewport gap")
  refuseViewport=false
 end
 now=now+.3;AT.RefreshQuestRoute()
 assert(seen(Minimap)>0 and seen(activeCanvas)>0 and AT.lastSnapshot.path==path,"real terrain replacement not visible on both")
 assert(blankTransitions==0,"actual terrain route blank at native hide boundary")
 assert(attempts==expectedLoads)
 print("PASS native split idle then positive Route demand real 71619-compatible terrain solve 121.9 yd / 13 vertices, five moving provider gaps, complete replacement",path.yards,#path.waypoints)
 return
end
for i=1,3 do x=.21+.001*i;y=.30+.001*i/3;now=now+.3;AT.RefreshQuestRoute();local m,w=checkRoute("stable"..i);assert(m>0 and w>0)end
mode="pending";x=x+.001;y=y+.0003;now=now+.3;AT.RefreshQuestRoute();m,w=checkRoute("provider pending")
assert(m>0 and w>0,"committed route erased while same quest was still selected and its replacement was pending")

-- A genuine new path now arrives, but its world painter cannot finish.
-- Both original native banks must stay visible; only a successful joint
-- transaction is allowed to retire them.
local _,oldMini=seen(Minimap);local _,oldWorld=seen(activeCanvas)
local oldBodies={}
for _,l in ipairs(lines) do
 if l.line and l.parent and (l.parent.parent==Minimap or l.parent.parent==activeCanvas)
  and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then oldBodies[l]=true end
end
local oldTransition=validateTransition
local readyToCommit,retirements=false,0
validateTransition=function(event,widget)
 if oldTransition then oldTransition(event,widget) end
 if event=="hide" and oldBodies[widget] then
  assert(readyToCommit,"a prior native body retired before fault cleared")
  local m,w=0,0
  for _,l in ipairs(lines)do
   if not oldBodies[l] and l.line and l.parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then
    if l.parent.parent==Minimap then m=m+1
    elseif l.parent.parent==activeCanvas then w=w+1 end
   end
  end
  assert(m>=2 and w>=3,"prior body retired before complete new 2-minimap/3-world strokes simultaneously visible: "..m.."/"..w)
  retirements=retirements+1
 end
end
local original=path
path={current71542Graph=true,roadAware=false,waypoints={{map=1411,x=x,y=y},{map=1411,x=.27,y=.33},{map=1411,x=.39,y=.38},goal},yards=445}
mode="path"
if attack and attack~="primary" then
 failMode=attack;faults=0;now=now+.3;AT.RefreshQuestRoute()
 m,w=checkRoute("adversarial "..attack)
 assert(faults>0,attack.." injection did not execute")
 assert(m>0 and w>0 and oldMini:IsVisible() and oldWorld:IsVisible(),attack.." retired prior pair")
 print("actual fault invocations",attack,faults)
 failMode=nil
else
 refuseViewport=true;faults=0;now=now+.3;AT.RefreshQuestRoute()
 m,w=checkRoute("replacement viewport refused")
 assert(faults>0,"viewport fault did not execute")
 assert(m>0 and w>0 and oldMini:IsVisible() and oldWorld:IsVisible(),"ordinary missing replacement viewport retired prior pair")
 refuseViewport=false;refuseWorld=true;faults=0;now=now+.3;AT.RefreshQuestRoute()
 m,w=checkRoute("replacement refused")
 assert(faults>0,"native world write fault did not execute")
 assert(m>0 and w>0 and oldMini:IsVisible() and oldWorld:IsVisible(),"refused world paint retired a prior physical route")
 refuseWorld=false
end
readyToCommit=true;now=now+.3;AT.RefreshQuestRoute();m,w=checkRoute("replacement accepted")
assert(m>0 and w>0 and AT.lastSnapshot and AT.lastSnapshot.path==path,"replacement did not publish both surfaces")
assert(not oldMini:IsShown() and not oldWorld:IsShown() and retirements>0,"old pair not retired after full replacement")
validateTransition=oldTransition
print("PASS complete replacement 2/3 new physical strokes before every old native body retirement",retirements)
local stableMini,stableWorld=seen(Minimap),seen(activeCanvas)
-- Keep the route during movement, including transient planning gaps every
-- third full refresh. Use the public refresh entry point, not an isolated
-- painter's commit method. Count a positive native body on each surface.
for i=1,180 do
 x=x+.00019;y=y+.00012;now=now+.3
 mode=i%3==0 and "pending" or "path"
 AT.RefreshQuestRoute()
 assert(seen(Minimap)>0 and seen(activeCanvas)>0,"blank surface during moving full refresh "..i)
end
assert(blankTransitions==0,"native hide produced a blank surface within a refresh")
print("PASS 180 actual moving refreshes including 60 planning gaps; zero blank native hide transitions")
-- The existing 10-yard corridor still decides when solving must restart.
-- Rendering is independent: the old route stays visible during that solve.
local replans=0
function AT.ReplanQuestWalking(p)assert(p==path);replans=replans+1;mode="pending" end
mode="path";path={current71542Graph=true,roadAware=false,waypoints={{map=1411,x=x,y=y},{map=1411,x=x+.1,y=y},goal},yards=400}
local lineY=y
now=now+.3;AT.RefreshQuestRoute();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
x=x+.008;y=lineY+.0099;now=now+.3;AT.RefreshQuestRoute();assert(replans==0 and seen(Minimap)>0 and seen(activeCanvas)>0,"inside 10 yards must retain the same route")
y=lineY+.0101;now=now+.3;AT.RefreshQuestRoute();assert(replans==1 and seen(Minimap)>0 and seen(activeCanvas)>0,"off corridor must request replacement without clearing old pair")
mode="path";path={current71542Graph=true,roadAware=false,waypoints={{map=1411,x=x,y=y},{map=1411,x=x+.1,y=y},goal},yards=400}
now=now+.3;AT.RefreshQuestRoute();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
assert(blankTransitions==0,"corridor replan caused a native blank transition")
print("PASS 9.9/10.1-yard corridor boundary with prior route held through new solve")
mode="pending";now=now+.3;AT.RefreshQuestRoute();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
-- A closed map must not erase local minimap guidance while the solve is
-- pending; verify it separately because no world pixels can be visible.
validateTransition=nil; WorldMapFrame:Hide();x=x+.001;now=now+.3;AT.RefreshQuestRoute()
assert(seen(Minimap)>0 and seen(activeCanvas)==0,"closing the map erased the minimap front")
WorldMapFrame:Show();mode="path";now=now+.3;AT.RefreshQuestRoute()
assert(seen(Minimap)>0 and seen(activeCanvas)>0,"reopening the map did not publish both routes")
-- A genuine new player chart is not an ordinary pending projection.
mode="pending";actualChart=1412;mapID=1412;now=now+.3;AT.RefreshQuestRoute()
assert(seen(Minimap)==0 and seen(activeCanvas)==0,"prior quest still shown on an incompatible chart")
actualChart=1411;mapID=1411;mode="path";now=now+.3;AT.RefreshQuestRoute()
assert(seen(Minimap)>0 and seen(activeCanvas)>0,"known route did not redraw after return to chart")
-- Explicit loss of the quest/route scope is a genuine clear, not a gap.
qid=nil;now=now+.3;AT.RefreshQuestRoute()
assert(seen(Minimap)==0 and seen(activeCanvas)==0,"retained route after explicit owner loss")
print("PASS closed/open map, chart change, and explicit clear withdrawal")
