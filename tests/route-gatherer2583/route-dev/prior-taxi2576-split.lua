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
 self.shown=true;if changed then mark("show",self);if self.scripts.OnShow then self.scripts.OnShow(self)end end end
 function f:Hide()local changed=self.shown;self.shown=false;if changed then hidden=hidden+1;mark("hide",self);if self.scripts.OnHide then self.scripts.OnHide(self)end end end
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
 f.events={};f.RegisterEvent=function(self,e)self.events[e]=true end;f.UnregisterEvent=function(self,e)self.events[e]=nil end;f.UnregisterAllEvents=function(self)self.events={} end;f.HookScript=function(self,k,fn)self.scripts[k]=fn end;f.GetScript=function(self,k)return self.scripts[k]end;f.GetRegions=function()return end;f.SetMovable=noop;f.RegisterForDrag=noop;f.SetClampedToScreen=noop;f.SetShadowOffset=noop;f.SetShadowColor=noop;f.EnableMouse=noop;f.SetParent=function(self,p)self.parent=p end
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
 for _,f in ipairs(frames)do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f,e,...)end end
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
local qid=123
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
 local src=(candidate and (f=="Route" or f=="WorldRoute")) and candidate or root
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
C_QuestLog={IsOnQuest=function(q)return q==qid end,ReadyForTurnIn=function()return false end,IsComplete=function()return false end,GetQuestObjectives=function()return {{text="Quest objective",type="monster",finished=false,numFulfilled=0,numRequired=10}} end,GetNextWaypointForMap=function(q,map)return goal.x,goal.y end,GetNextWaypoint=function()return goal.map,goal.x,goal.y end}
C_SuperTrack={GetSuperTrackedQuestID=function()return qid end,IsSuperTrackingUserWaypoint=function()return false end}
function GetBuildInfo()return "1.60.1","71619" end
function UnitGUID()return "Player-0-123456" end
function UnitFactionGroup()return "Horde" end
function UnitPosition()return x*1000,y*1000,30,1 end
function IsIndoors()return false end;function IsSwimming()return false end;function IsFlying()return false end;function IsFalling()return false end;function UnitOnTaxi()if taxi=="error" then error("native taxi read unavailable") end;return taxi end;function UnitInVehicle()return false end;function UnitIsDeadOrGhost()return false end
function GetCVarBool()return false end
function GetMinimapShape()return "SQUARE" end
C_Minimap={GetViewRadius=function()return 150 end}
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
 assert(math.abs(path.yards-121.90019502488)<.001 and #path.waypoints==13,"original terrain graph route does not match recorded solve")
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
 reads.render=reads.render+1;AT.lastStatus,AT.lastSnapshot=state,snap
 return realRender(state,q,snap,...)
end
load("Route")
if attack=="cold" then taxi=true end
if attack=="frame-fallback" then C_Timer.NewTimer=nil end
AT.InitQuestRoute()
local function checkRoute(tag)
 local m,ml=seen(Minimap);local w,wl=seen(activeCanvas)
 print(tag,AT.lastStatus,AT.GetQuestRouteStatus(),m,w)
 return m,w,ml,wl
end
local m,w=checkRoute("initial")
if attack~="cold" then assert(m>0 and w>0,"fixture must have actual mini/world route before motion") else assert(m==0 and w==0 and reads.walk==0 and reads.render==0,"cold taxi boot calculated or painted a route") end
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
 print("PASS actual 71619-compatible terrain solve 121.9 yd / 13 vertices, five moving provider gaps, replacement",path.yards,#path.waypoints)
 return
end

local function counters()local c={};for k,v in pairs(reads)do c[k]=v end;return c end
local function frozen(before,tag)
 for _,k in ipairs({"map","position","nav","walk","render","cancel","transit","flight"})do
  assert(reads[k]==before[k],tag.." changed "..k.." "..before[k].." -> "..reads[k])
 end
end
local function boarding()
 taxi=true;dispatch("PLAYER_CONTROL_LOST");AT.RefreshQuestRoute();advance(1)
end
local pendingDiscard,pendingValid=0,0
if attack=="queued" then
 AT.QueueCurrentAutoQuestPaint({},function()pendingValid=pendingValid+1;return true end,function()pendingDiscard=pendingDiscard+1 end)
 assert(#timers>0,"queued paint not scheduled")
end
local pre=counters()
if attack=="missed-control" or attack=="frame-fallback" then
 taxi=true;advance(1)
elseif attack~="cold" then boarding()
else advance(1)end
if attack~="baseline" then assert(reads.cancel>=pre.cancel and reads.cancel-pre.cancel<=1,"cancellation repeated") end
if attack~="baseline" then assert(seen(Minimap)==0 and seen(activeCanvas)==0,"invalid airborne walking ink") end
if attack=="queued" then assert(pendingDiscard==1 and pendingValid==0,"queued paint not cancelled once")end
local before=counters()
if attack=="primary" or attack=="baseline" then
 for i=1,30 do AT.RefreshQuestRoute();advance(.5)end
elseif attack=="zone" then
 for i=1,12 do actualChart=1411+i;mapID=actualChart;dispatch("PLAYER_MAP_CHANGED",actualChart-1,actualChart);dispatch("ZONE_CHANGED_NEW_AREA");WorldMapFrame:OnMapChanged();advance(.5)end
 actualChart=1411;mapID=1411
elseif attack=="native-events" then
 for i=1,25 do dispatch("SUPER_TRACKING_CHANGED");dispatch("SUPER_TRACKING_PATH_UPDATED");dispatch("QUEST_WATCH_LIST_CHANGED");dispatch("WAYPOINT_UPDATE");advance(.5)end
elseif attack=="queued" then
 for i=1,25 do advance(.5)end
elseif attack=="canvas" then
 for i=1,12 do WorldMapFrame:Hide();WorldMapFrame:Show();advance(.5)end
elseif attack=="uncertain" then
 for _,value in ipairs({secret,"error",0})do taxi=value;dispatch("PLAYER_CONTROL_GAINED");for i=1,12 do AT.RefreshQuestRoute();advance(.5)end end;taxi=nil;AT.RefreshQuestRoute();advance(.5);taxi=true
elseif attack=="cold" or attack=="missed-control" or attack=="frame-fallback" then
 for i=1,12 do advance(.5)end
elseif attack=="disabled" then
 AT.db.showQuestRoute=false;AT.RefreshQuestRoute();for i=1,12 do advance(.5)end
 AT.db.showQuestRoute=true;AT.RefreshQuestRoute();for i=1,12 do advance(.5)end
elseif attack=="diagnostic" then
 for i=1,12 do assert(AT.GetOnDemandGpsStatus()=="not_walking");assert(AT.GetQuestRouteStatus()=="not_walking");advance(.5)end
end
frozen(before,attack)
taxi=false
if attack=="missed-control" or attack=="frame-fallback" then advance(1)
else dispatch("PLAYER_CONTROL_GAINED");advance(1) end

assert(reads.walk>before.walk and seen(Minimap)>0 and seen(activeCanvas)>0,"landing failed to revalidate both route surfaces")
print("PASS taxi",attack,"walk/render changes",reads.walk-before.walk,reads.render-before.render,"landing")
