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
local function mark(event,widget) transitionLog[#transitionLog+1]={event,widget};if validateTransition then validateTransition(event,widget) end end
local function noop()end
local function obj(parent)
 local f={parent=parent,shown=true,w=1002,h=668,alpha=1,level=5,strata="MEDIUM",children={},scripts={}}
 function f:GetParent()return self.parent end
 function f:IsShown()return self.shown end
 function f:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible()) end
 function f:GetAlpha()return self.alpha end
 function f:GetEffectiveAlpha()return self.alpha*(self.parent and self.parent:GetEffectiveAlpha() or 1) end
 function f:GetEffectiveScale()return (self.scale or 1)*(self.parent and self.parent:GetEffectiveScale() or 1) end
 function f:GetWidth()if failMode=="canvas-dimensions" and self==activeCanvas then faults=faults+1;return nil end;return self.w end;function f:GetHeight()return self.h end
 function f:GetRect()if refuseViewport and activeCanvas and self==activeCanvas.parent or failMode=="canvas-rectangle" and self==activeCanvas then faults=faults+1;return nil end;return self.l or 0,self.b or 0,self.w,self.h end
 function f:GetFrameLevel()return self.level end;function f:SetFrameLevel(v)self.level=v end
 function f:GetFrameStrata()return self.strata end;function f:SetFrameStrata(v)self.strata=v end
 function f:IsForbidden()return false end;function f:CanBeAccessedInContext()return true end
 function f:IsProtected()return false end;function f:IsAnchoringRestricted()return false end
 function f:SetAllPoints(p)self.anchor=p;self.point,self.relative,self.relpoint,self.x,self.y="TOPLEFT",p,"TOPLEFT",0,0 end
 function f:SetSize(w,h)self.w,self.h=w,h end
 function f:SetPoint(a,p,b,x,y) self.point,self.relative,self.relpoint,self.x,self.y=a,p,b,x,y;drawWrites=drawWrites+1 end
 function f:ClearAllPoints()self.point,self.relative,self.relpoint,self.x,self.y=nil,nil,nil,nil,nil end
 function f:GetPoint()return self.point,self.relative,self.relpoint,self.x,self.y end
 function f:Show()local changed=not self.shown
 if changed and self.line and self.parent and ((failMode=="world-reveal" and self.parent.parent==activeCanvas) or (failMode=="minimap-reveal" and self.parent.parent==Minimap)) then faults=faults+1;return end
 self.shown=true;if changed then mark("show",self);if self.scripts.OnShow then self.scripts.OnShow(self)end end end
 function f:Hide()local changed=self.shown;self.shown=false;if changed then hidden=hidden+1;mark("hide",self);if self.scripts.OnHide then self.scripts.OnHide(self)end end end
 function f:SetAlpha(a)self.alpha=a end
 function f:SetScript(k,fn)self.scripts[k]=fn end
 function f:SetText(v)self.text=v end;function f:GetText() return self.text or "" end
 function f:SetTextColor(...)self.textColor={...}end
 function f:GetTextColor()return unpack(self.textColor or {1,1,1,1})end
 function f:SetColorTexture(...)self.color={...}end
 function f:SetTexture(s)self.texture=s;return true end;function f:GetTexture()return self.texture end;function f:GetTextureFilePath()return self.texture end
 function f:SetVertexColor(...)self.tint={...}end;function f:GetVertexColor()return unpack(self.tint or {1,1,1,1})end
 function f:SetThickness(t)self.thickness=t end;function f:GetThickness()return self.thickness or 1 end
 function f:SetStartPoint(a,p,x,y)self.start={a,p,x,y};drawWrites=drawWrites+1 end
 function f:SetEndPoint(a,p,x,y)if refuseWorld and self.line and self.parent and self.parent.parent==activeCanvas and not self.shown then faults=faults+1;error("refused native world write") end;self.finish={a,p,x,y};drawWrites=drawWrites+1 end
 function f:GetStartPoint()return unpack(self.start or {}) end;function f:GetEndPoint()return unpack(self.finish or {}) end
 f.events={};f.RegisterEvent=function(self,e)self.events[e]=true end;f.UnregisterEvent=function(self,e)self.events[e]=nil end;f.UnregisterAllEvents=function(self)self.events={} end;f.HookScript=function(self,k,fn)local old=self.scripts[k];self.scripts[k]=function(...)if old then old(...)end;fn(...)end end;f.GetScript=function(self,k)return self.scripts[k]end;f.GetRegions=function()return end;f.SetMovable=noop;f.RegisterForDrag=noop;f.SetClampedToScreen=noop;f.SetShadowOffset=noop;f.SetShadowColor=noop;f.EnableMouse=noop;f.SetParent=function(self,p)self.parent=p end
 function f:CreateFontString()local a=obj(self);a.font=true;self.children[#self.children+1]=a;return a end
 function f:CreateTexture()local a=obj(self);a.textureRegion=true;self.children[#self.children+1]=a;return a end
 function f:CreateLine(_,layer)local a=obj(self);a.line=layer=="OVERLAY";self.children[#self.children+1]=a;lines[#lines+1]=a;return a end
 return f
end
function CreateFrame(_,_,p)local f=obj(p);frames[#frames+1]=f;if p then p.children[#p.children+1]=f end;return f end
local now=10
local taxi=false
local secret={}
function issecretvalue(v)return v==secret end
local reads={map=0,position=0,nav=0,walk=0,render=0,cancel=0,transit=0,flight=0}
local timers={}
local function schedule(delay,fn)
 local t={at=now+delay,fn=fn};function t:Cancel()self.cancelled=true end
 timers[#timers+1]=t;return t
end
C_Timer={After=schedule,NewTimer=schedule}
local function dispatch(e,...)
 local n=0;for _,f in ipairs(frames)do if f.events[e] and f.scripts.OnEvent then n=n+1;f.scripts.OnEvent(f,e,...)end end;return n
end
local function advance(dt)
 now=now+dt
 local ready={}
 for i=#timers,1,-1 do if timers[i].at<=now then ready[#ready+1]=table.remove(timers,i) end end
 for i=#ready,1,-1 do local t=ready[i];if not t.cancelled then t.fn()end end
 for _,f in ipairs(frames)do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,dt)end end
end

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
function WorldMapFrame:OnMapChanged()end
function hooksecurefunc(owner,method,callback)
 local original=owner[method]
 owner[method]=function(...)original(...);callback(...)end
end
function WorldMapFrame:GetCanvas()return stock end
WorldMapFrame.ScrollContainer=port
Minimap=obj();Minimap.w=170;Minimap.h=170
function CreateVector2D(x,y)return {GetXY=function()return x,y end} end
C_Map={GetMapInfo=function(id)return {mapID=id,mapType=id==947 and 1 or 3,parentMapID=1414}end,
 GetBestMapForUnit=function()reads.map=reads.map+1;return actualChart end,
 GetWorldPosFromMapPos=function(id,p)local x,y=p:GetXY();return 1,CreateVector2D(x*1000,y*1000)end,
 GetMapPosFromWorldPos=function(_,p,id)local x,y=p:GetXY();return id,CreateVector2D(x/1000,y/1000)end}
function IsInInstance()return false,"none" end
function InCombatLockdown()return false end
local qid=999991
local source="selected"
function AT.GetQuestNavigationID()reads.nav=reads.nav+1;return qid,source end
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
local function load(f)
 local src=(candidate and (f=="Route" or f=="WorldRoute" or f=="Walking" and candidate:find("sweep05",1,true))) and candidate or root
 local path=src.."/NQT/"..f..".lua"
 local chunk=loadfile(path)
 if not chunk then chunk=loadfile(root.."/NQT_Database/"..f..".lua") end
 if not chunk then chunk=loadfile(root.."/NQT_Terrain/"..f..".lua") end
 assert(chunk,path)("NQT",AT)
end
load("GatherRouteData");load("GatherRouteOverlays");load("WorldRoute")

local x,y=.21,.30
local mode="path"
local path={current71542Graph=true,roadAware=false,waypoints={{map=1411,x=.21,y=.30},{map=1411,x=.30,y=.33},{map=1411,x=.35,y=.40},{map=1411,x=.42,y=.52}},yards=440}
local goal=path.waypoints[4]
C_Map.GetPlayerMapPosition=function(id)reads.position=reads.position+1;return id==1411 and CreateVector2D(x,y)end
C_Map.GetMapWorldSize=function()return 1000,1000 end
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()return nil end
local nativeTarget=true;local selectedNative=true
C_QuestLog={IsOnQuest=function(q)return q==qid end,ReadyForTurnIn=function()return false end,IsComplete=function()return false end,GetQuestObjectives=function()return {{text="Quest objective",type="monster",finished=false,numFulfilled=0,numRequired=10}} end,GetNextWaypointForMap=function(q,map)if nativeTarget then if scopedContradiction then return goal.x+.0005,goal.y+.0005 end;return goal.x,goal.y end end,GetNextWaypoint=function()if nativeTarget then return goal.map,goal.x,goal.y end end,GetNumQuestWatches=function()return 1 end,GetQuestIDForQuestWatchIndex=function()if not watchUnknown then return qid end end,GetQuestWatchType=function()return 1 end,GetQuestsOnMap=function()if nativeTarget then return {{questID=qid,x=goal.x,y=goal.y,isQuestStart=false,inProgress=true}}end;return {} end}
C_SuperTrack={GetSuperTrackedQuestID=function()if selectedNative then return qid end end,IsSuperTrackingUserWaypoint=function()return false end}
function GetBuildInfo()return "1.60.1","71619" end
function UnitGUID()return "Player-0-123456" end
function UnitFactionGroup()return "Horde" end
function UnitPosition()return x*1000,y*1000,30,1 end
function IsIndoors()return false end;function IsSwimming()return false end;function IsFlying()return false end;function IsFalling()return false end;function UnitOnTaxi()if taxi=="error" then error("native taxi read unavailable") end;return taxi end;function UnitInVehicle()return false end;function UnitIsDeadOrGhost()return false end
local nativeRadius=150;local nativeFacing=0
function GetCVarBool(n)return n=="rotateMinimap" end
function GetPlayerFacing()return nativeFacing end
function GetMinimapShape()return "SQUARE" end
C_Minimap={GetViewRadius=function()return nativeRadius end}
function AT.IsQuestTurnInNavigation()return false end
function AT.GetFocusedQuestRoutePoint()return qid,goal.map,goal.x,goal.y end
function AT.GetFocusedQuestWalkingPath()reads.walk=reads.walk+1;if mode=="path" then return path,goal,"routed" elseif mode=="pending" then return nil,nil,"planning" else return nil,nil,"offmesh" end end
function AT.CheckPublishedDryWalk(p,q,from)return mode=="path" and p==path and q==qid and from.map==1411 end
function AT.HasPriorityWaypoint()return false end
function AT.GetWalkingTravelSuspension()return taxi==true and "not_walking" or nil end
function AT.CancelQuestWalking() reads.cancel=reads.cancel+1 end
function AT.CancelIntegratedTransit() reads.transit=reads.transit+1 end
function AT.InitFlightRoutes() reads.flight=reads.flight+1 end

-- Additional integration with a real current-build packaged terrain solve.
-- The recorded source cell is a public Durotar grid coordinate, not the
-- player's position; the native API adapter round-trips the real chart.
local solveTerrain,findOffCorridor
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
 AT.NQTDB={};load("NQTDB");load("NQTDBRouteTiles");load("NQTDBCurrent71542_1_00")
 for i=1,8 do load(("NQTDBCurrent71542_1_tiles%02d"):format(i))end
 for i=1,4 do load(("NQTDBCurrent71542_1_components%02d"):format(i))end
 load("NQTDBWalking")
 local D=AT.NQTDB.Current71542Worlds[1];local step=(1600/3)/D.cells
 local read=assert(AT.GetCaveWorldReaders(1))
 function UnitPosition()
  local a,b=worldXY(x,y);local _,z=read(math.floor(a/step-D.tx*D.cells),math.floor(b/step-D.ty*D.cells))
  return a,b,z,1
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
 path=solveTerrain()
 findOffCorridor=function(p)
  local function distanceToPath(X,Y)
   local best=math.huge
   for i=1,#p.waypoints-1 do
    local a,b=p.waypoints[i],p.waypoints[i+1]
    local ax,ay=worldXY(a.x,a.y);local bx,by=worldXY(b.x,b.y)
    local dx,dy=bx-ax,by-ay;local len=dx*dx+dy*dy
    local t=len>0 and math.max(0,math.min(1,((X-ax)*dx+(Y-ay)*dy)/len)) or 0
    local d=(X-ax-t*dx)^2+(Y-ay-t*dy)^2;if d<best then best=d end
   end
   return math.sqrt(best)
  end
  local a=p.waypoints[1];local ax,ay=worldXY(a.x,a.y)
  local ai,aj=math.floor(ax/step-D.tx*D.cells),math.floor(ay/step-D.ty*D.cells)
  local _,az=read(ai,aj)
  for di=-5,5 do for dj=-5,5 do
   local i,j=ai+di,aj+dj
   local m,z=read(i,j)
   local X,Y=(i+.5+D.tx*D.cells)*step,(j+.5+D.ty*D.cells)*step
   local d=distanceToPath(X,Y)
   if m and z and math.abs(z-az)<3 and d>12 and d<20 then local a,b=uv(X,Y);return a,b,d end
  end end
 end
 assert(math.abs(path.yards-121.90019502488)<.001 and #path.waypoints==13,"original terrain graph route does not match recorded solve")
end
C_Timer={After=schedule,NewTimer=schedule}
local targetMode="positive"
load("Quests")
load("Walking")
local reqReplan,reqWalk=0,0
local realReplan,realWalk=AT.ReplanQuestWalking,AT.GetFocusedQuestWalkingPath
function AT.ReplanQuestWalking(...)reqReplan=reqReplan+1;return realReplan(...)end
function AT.GetFocusedQuestWalkingPath(...)reqWalk=reqWalk+1;return realWalk(...)end
local function seen(parent)
 local count=0;local first
 for _,l in ipairs(lines)do
    if l.line and l.parent and l.parent.parent==parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then count=count+1;first=first or l end
 end
 return count,first
end
local realRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(state,q,snap,...)
 reads.render=reads.render+1;AT.lastStatus,AT.lastSnapshot=state,snap
 return realRender(state,q,snap,...)
end
load("Route")
if attack=="cold" then taxi=true end
if attack=="frame-fallback" then C_Timer.NewTimer=nil end
AT.InitQuestRoute()
local asyncBefore,asyncPhase
if attack=="actual-source-switch-during-first-solve" then
 asyncBefore,asyncPhase=AT.GetRouteDiagnosticWalkingState()
 assert(asyncPhase=="pending","fixture never observed actual asynchronous first solve")
 selectedNative=false;dispatch("SUPER_TRACKING_CHANGED")
end
for i=1,1500 do if AT.lastStatus=="routed" then break end;advance(.03) end
local function checkRoute(tag)
 local m,ml=seen(Minimap);local w,wl=seen(activeCanvas)
 print(tag,AT.lastStatus,AT.GetQuestRouteStatus(),m,w)
 return m,w,ml,wl
end
local m,w=checkRoute("initial")
if attack~="cold" then assert(m>0 and w>0,"fixture must have actual mini/world route before motion") else assert(m==0 and w==0 and reads.walk==0 and reads.render==0,"cold taxi boot calculated or painted a route") end
validateTransition=function(event,widget)if event=="hide" and (seen(Minimap)==0 or seen(activeCanvas)==0) then blankTransitions=blankTransitions+1 end end

local function oldSet(parent)
 local t={}
 for _,l in ipairs(lines)do if l.line and l.parent and l.parent.parent==parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then t[l]=true end end
 return t
end
local function pair(msg)
 assert(seen(Minimap)>0 and seen(activeCanvas)>0,msg or "both surfaces absent")
end
local function replacement()
 path={current71542Graph=true,roadAware=false,waypoints={{map=1411,x=x,y=y},{map=1411,x=.27,y=.33},{map=1411,x=.39,y=.38},goal},yards=445}
end
local function pulse(n)
 for i=1,n do advance(.12) end
end
local function expectHeld(oldM,oldW)
 for r in pairs(oldM)do assert(r:IsShown(),"old mini prematurely retired")end
 for r in pairs(oldW)do assert(r:IsShown(),"old world prematurely retired")end
end
local function mapChanged()
 assert(WorldMapFrame.OnMapChanged)
 WorldMapFrame:OnMapChanged();pulse(2)
end
local initial=assert(AT.lastSnapshot.path);local job=AT.GetRouteDiagnosticWalkingState()
assert(#initial.waypoints==13 and math.abs(initial.yards-121.90019502488)<.001,"real Walking scheduler did not solve exact packaged terrain fixture")
local function step(msg)advance(.12);pair(msg)end
local function at(edge,fraction)
 local a,b=initial.waypoints[edge],initial.waypoints[edge+1]
 x=a.x+(b.x-a.x)*fraction;y=a.y+(b.y-a.y)*fraction
end
local function currentPathStable()
 if AT.lastSnapshot and AT.lastSnapshot.path then assert(AT.lastSnapshot.path==initial,"real Walking source replaced same-target in-corridor route")end
 assert(reqReplan==0,"real walking renderer requested unnecessary replan")
end

local function switch(on)
 selectedNative=on
 dispatch("SUPER_TRACKING_CHANGED")
 pulse(4)
end
local function settleNew(old)
 for i=1,180 do
  if AT.lastSnapshot and AT.lastSnapshot.path and AT.lastSnapshot.path~=old then break end
  advance(.12)
 end
 assert(AT.lastSnapshot and AT.lastSnapshot.path and AT.lastSnapshot.path~=old,"new positive native owner/goal never published")
 pair()
end
if attack=="actual-source-switch-through-terrain-corners" then
 local oldJob=AT.GetRouteDiagnosticWalkingState()
 for i=1,100 do
  local t=(i-1)/100*6
  at(math.floor(t)+1,t%1)
  nativeFacing=i*.06;nativeRadius=i%2==0 and 150 or 180;selectedNative=i%3~=0
  dispatch("SUPER_TRACKING_CHANGED");advance(.12)
  if seen(Minimap)==0 or seen(activeCanvas)==0 then
    local status,q,dist,src=AT.GetQuestRouteStatus();local id,nsrc=AT.GetQuestNavigationID()
    print("REAL CORNER FAIL",i,status,q,dist,src,id,nsrc,seen(Minimap),seen(activeCanvas),AT.GetRouteDiagnosticWalkingState(),x,y,goal.x,goal.y,reqReplan)
  end
  pair("actual same-target selected/watched through terrain corners blank "..i);currentPathStable()
 end
 assert(AT.GetRouteDiagnosticWalkingState()==oldJob and blankTransitions==0)
elseif attack=="actual-source-switch-during-first-solve" then
 local q,src=AT.GetQuestNavigationID()
 assert(q==qid and src=="watched","ordinary sole watched owner not current after async solve")
 assert(AT.lastSnapshot and AT.lastSnapshot.path and AT.lastSnapshot.quest==qid and AT.nativeSelectedWatchedHandoff==nil)
 local nowJob=AT.GetRouteDiagnosticWalkingState()
 for i=1,20 do step("actual async source handoff failed stable pair")end
 assert(AT.GetRouteDiagnosticWalkingState()==nowJob)
elseif attack=="actual-positive-switch-then-native-goal-update" then
 switch(false);currentPathStable();assert(AT.GetRouteDiagnosticWalkingState()==job)
 local target=initial.waypoints[10];goal={map=1411,x=target.x,y=target.y}
 dispatch("QUEST_POI_UPDATE");dispatch("SUPER_TRACKING_PATH_UPDATED");pulse(4)
 settleNew(initial);assert(AT.lastSnapshot.selected.x==goal.x and AT.lastSnapshot.selected.y==goal.y)
 assert(AT.GetRouteDiagnosticWalkingState()~=job)
elseif attack=="actual-watched-to-selected-while-multiple-watches" then
 switch(false);currentPathStable();assert(AT.GetRouteDiagnosticWalkingState()==job)
 watches=2;selectedNative=true;dispatch("QUEST_WATCH_LIST_CHANGED");dispatch("SUPER_TRACKING_CHANGED");pulse(8)
 pair();currentPathStable()
 assert(AT.GetRouteDiagnosticWalkingState()==job,"positive selected same quest unnecessarily re-solved merely because other watch added")
elseif attack=="actual-conflicting-native-scoped-global-point" then
 scopedContradiction=true;switch(false);pulse(4)
 assert(AT.GetRouteDiagnosticWalkingState()~=job,"conflicting native markers reused prior exact source job")
 assert(AT.nativeSelectedWatchedHandoff==nil)
elseif attack=="actual-watch-id-loading-then-restored" then
 switch(false);currentPathStable()
 watchUnknown=true;dispatch("QUEST_WATCH_LIST_CHANGED");pulse(5)
 assert(AT.GetQuestNavigationID()==nil,"unknown watched ID fixture did not withdraw authority")
 assert(AT.nativeSelectedWatchedHandoff==nil)
 watchUnknown=false;dispatch("QUEST_WATCH_LIST_CHANGED");pulse(15);pair()
 local q,src=AT.GetQuestNavigationID();assert(q==qid and src=="watched")
elseif attack=="actual-offcorridor-source-switch" then
 local a,b,d=findOffCorridor(initial);assert(a and d>12,"no measured off-corridor dry cell")
 x,y=a,b;selectedNative=false;dispatch("SUPER_TRACKING_CHANGED");pulse(4)
 assert(reqReplan>0 or AT.GetRouteDiagnosticWalkingState()~=job,"true off-corridor source switch retained original planning job")
 for i=1,180 do if AT.lastSnapshot and AT.lastSnapshot.path and AT.lastSnapshot.path~=initial then break end;advance(.12)end
 pair();assert(AT.lastSnapshot.path~=initial,"off-corridor actual route never replaced")
 assert(blankTransitions==0)
elseif attack=="actual-final-watch-reader-event" then
 local orig=AT.TryRetainNativeSelectedWatchedWalk
 local getter=C_QuestLog.GetQuestIDForQuestWatchIndex
 local inside=false;local calls=0;local fired=false
 C_QuestLog.GetQuestIDForQuestWatchIndex=function(...)
  local id=getter(...)
  if inside then calls=calls+1
   -- Actual last owner read sends a native event; no identity mutation.
   if calls==11 then fired=true;dispatch("QUEST_WATCH_LIST_CHANGED") end
  end
  return id
 end
 AT.TryRetainNativeSelectedWatchedWalk=function(...)inside=true;calls=0;local result=orig(...);inside=false;return result end
 switch(false);assert(fired,"final watch reader event not reached")
 assert(AT.nativeSelectedWatchedHandoff==nil)
 assert(AT.GetRouteDiagnosticWalkingState()~=job,"actual native final owner event failed to revoke handoff")
else error("unknown independent actual candidate")end
print("PASS INDEPENDENT REAL SWEEP05",variant,attack,AT.GetRouteDiagnosticWalkingState())
