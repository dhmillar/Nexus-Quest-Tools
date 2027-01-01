-- Real Route.lua refresh and WorldRoute.lua plus a public-native frame/
-- coordinate adapter; includes actual packaged terrain solves. No live client.
local root,variant,terrain,candidate,attack=...;root=root or "."
local AT={db={enabled=true,showQuestRoute=true,gathererRouteOverlays=false},char={}}
local check=function(b,msg) assert(b,msg) end
local frames,lines,drawWrites,hidden={}, {},0,0
local transitionLog={}
local stock,own,activeCanvas,refuseWorld,validateTransition,refuseViewport,failMode;local herbRefuse=false;local refuseParkedLayer;local miniMoveRefuse,miniMoveHook,miniMoveFrame,miniMoveTarget=nil,nil,nil,nil;local unknownGeometry={};local watchedForeignLayer,foreignParent,foreignWrites,newForeignHost,newForeignLayer=nil,nil,0,nil,nil;local revealHookHost,revealHook,revealLayer=nil,nil,nil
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
 function f:GetRect()if failMode=="opaque-world-rect" and self==activeCanvas then return unknownGeometry end;if refuseViewport and activeCanvas and self==activeCanvas.parent or failMode=="canvas-rectangle" and self==activeCanvas then faults=faults+1;return nil end;return self.l or 0,self.b or 0,self.w,self.h end
 function f:GetFrameLevel()return self.level end;function f:SetFrameLevel(v)self.level=v end
 function f:GetFrameStrata()return self.strata end;function f:SetFrameStrata(v)self.strata=v end
 function f:HasSecretAspect()return false end;function f:IsForbidden()return false end;function f:CanBeAccessedInContext()return true end
 function f:IsProtected()return false end;function f:IsAnchoringRestricted()return false end
 function f:SetAllPoints(p)self.anchor=p;self.point,self.relative,self.relpoint,self.x,self.y="TOPLEFT",p,"TOPLEFT",0,0 end
 function f:SetSize(w,h)self.w,self.h=w,h end
 function f:SetPoint(a,p,b,x,y) if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;self.point,self.relative,self.relpoint,self.x,self.y=a,p,b,x,y;drawWrites=drawWrites+1 end
 function f:ClearAllPoints()self.point,self.relative,self.relpoint,self.x,self.y=nil,nil,nil,nil,nil end
 function f:GetPoint()return self.point,self.relative,self.relpoint,self.x,self.y end
 function f:Show()local changed=not self.shown;if changed and self==refuseParkedLayer then return end
 if changed and self.line and self.parent and ((failMode=="world-reveal" and self.parent.parent==activeCanvas) or (failMode=="minimap-reveal" and self.parent.parent==Minimap)) then faults=faults+1;return end
 self.shown=true;if changed then mark("show",self);if self.scripts.OnShow then self.scripts.OnShow(self)end end end
 function f:Hide()if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;local changed=self.shown;self.shown=false;if changed then hidden=hidden+1;mark("hide",self);if self.scripts.OnHide then self.scripts.OnHide(self)end end end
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
 function f:SetEndPoint(a,p,x,y)if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;if herbRefuse and self.nqtHerbThickness and self.parent.parent==activeCanvas then error("native herb-only anchor refusal")end;if refuseWorld and self.line and self.parent and self.parent.parent==activeCanvas and not self.shown then faults=faults+1;error("refused native world write") end;self.finish={a,p,x,y};drawWrites=drawWrites+1 end
 function f:GetStartPoint()return unpack(self.start or {}) end;function f:GetEndPoint()return unpack(self.finish or {}) end
 f.events={};f.RegisterEvent=function(self,e)self.events[e]=true end;f.UnregisterEvent=function(self,e)self.events[e]=nil end;f.UnregisterAllEvents=function(self)self.events={} end;f.HookScript=function(self,k,fn)local old=self.scripts[k];self.scripts[k]=function(...)if old then old(...)end;fn(...)end end;f.GetScript=function(self,k)return self.scripts[k]end;f.GetRegions=function()return end;f.SetMovable=noop;f.RegisterForDrag=noop;f.SetClampedToScreen=noop;f.SetShadowOffset=noop;f.SetShadowColor=noop;f.EnableMouse=noop;f.SetParent=function(self,p)if self==miniMoveFrame and p==miniMoveTarget and miniMoveRefuse then return false end;self.parent=p;if self==miniMoveFrame and p==miniMoveTarget and miniMoveHook then local g=miniMoveHook;miniMoveHook=nil;g(self)end end
 function f:CreateFontString()local a=obj(self);a.font=true;self.children[#self.children+1]=a;return a end
 function f:CreateTexture()local a=obj(self);a.textureRegion=true;self.children[#self.children+1]=a;return a end
 function f:CreateLine(_,layer)local a=obj(self);a.line=layer=="OVERLAY";self.children[#self.children+1]=a;lines[#lines+1]=a;return a end
 return f
end
function CreateFrame(_,_,p)local f=obj(p);frames[#frames+1]=f;if p then p.children[#p.children+1]=f end;if p==newForeignHost and p~=nil and not newForeignLayer then newForeignLayer=f;f:HookScript("OnShow",function()watchedForeignLayer=f;f.parent=foreignParent end)end;if p==revealHookHost and p~=nil and not revealLayer then revealLayer=f;f:HookScript("OnShow",function()if revealHook then local g=revealHook;revealHook=nil;g()end end)end;return f end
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
local viewReadHook;function WorldMapFrame:GetMapID()if viewReadHook then local f=viewReadHook;viewReadHook=nil;f()end;return mapID end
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
local showing=false;local ownOn=false;local art=120;local viewU,viewV,viewZ=.5,.5,1;local projectionError=false;local projectionFaultReads=0
activeCanvas=stock
if variant=="openmap-own" then showing="stitched";ownOn=true;stock.alpha=0;activeCanvas=own end
local mod={OwnViewOn=function()return ownOn end,OwnCanvas=function()if ownOn then return own,1,180,"HIGH" end end,
 DungeonViewShown=function()return false end,PadViewShown=function()return showing=="pad" end}
OpenMap={GetModule=function(_,name)check(name=="worldmap","bad module");return mod end}
OpenMapAPI={major=1,version=7,Showing=function()return showing end,
 IsStitched=function()return showing=="stitched" end,ArtTopLevel=function()return art end,
 GetView=function()return viewU,viewV,viewZ end,GetPadMap=function()return pad,947,.5,.5,1 end,
 WorldFromMap=function(id,x,y)if projectionError then projectionFaultReads=projectionFaultReads+1;error("native normalized projection unavailable") end;if id==1411 then return x,y end end,
 MapFromWorld=function(id,x,y)if id==1411 then return x,y end end,
 CanvasFromWorldPos=function(_,x,y)if projectionError then error("native OpenMap projection unavailable")end;return x/1000,y/1000 end}
if attack=="park-no-openmap-addon" then OpenMap=nil;OpenMapAPI=nil end
if attack=="view-ordinary-nil-art" or attack=="view-opaque-art" then WorldMapFrame.mapArtID=120 end
local function load(f)
 local src=(candidate and (f=="Route" or f=="WorldRoute" or f=="Walking")) and candidate or root
 local path=src.."/NQT/"..f..".lua"
 local chunk=loadfile(path)
 if not chunk then chunk=loadfile(root.."/NQT_Database/"..f..".lua") end
 if not chunk then chunk=loadfile(root.."/NQT_Terrain/"..f..".lua") end
 assert(chunk,path)("NQT",AT)
end
load("GatherRouteData");load("GatherRouteOverlays");load("WorldRoute")

local x,y=.21,.30;local floorOffset=0
local mode="path"
local path={current71542Graph=true,roadAware=false,waypoints={{map=1411,x=.21,y=.30},{map=1411,x=.30,y=.33},{map=1411,x=.35,y=.40},{map=1411,x=.42,y=.52}},yards=440}
local goal=path.waypoints[4]
C_Map.GetPlayerMapPosition=function(id)reads.position=reads.position+1;return id==1411 and CreateVector2D(x,y)end
C_Map.GetMapWorldSize=function()return 1000,1000 end
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()return nil end
local nativeTarget=true;local selectedNative=true;local nativeGlobal=true;local watches=1;local ready=false;local held=true;local selectedReading=nil;local progress=0;local phase=1;local objectiveID=70001;local objectiveKind=attack=="credit-collection-text-changes" and "item" or "monster"
C_QuestLog={IsOnQuest=function(q)return q==qid and held end,ReadyForTurnIn=function()return ready end,IsComplete=function()return ready end,GetQuestObjectives=function()return {{text=objectiveKind=="item" and ("Collected items: "..progress.."/100") or "Quest objective A",type=objectiveKind,objectiveID=objectiveID,finished=phase==2,numFulfilled=phase==2 and 100 or progress,numRequired=100},{text="Quest objective B",type="monster",objectiveID=70002,finished=false,numFulfilled=0,numRequired=100}} end,GetNextWaypointForMap=function(q,map)if nativeTarget then return goal.x,goal.y end end,GetNextWaypoint=function()if nativeTarget and nativeGlobal then return goal.map,goal.x,goal.y end end,GetNumQuestWatches=function()return watches end,GetQuestIDForQuestWatchIndex=function()return qid end,GetQuestWatchType=function()return 1 end,GetQuestsOnMap=function()if nativeTarget then return {{questID=qid,x=goal.x,y=goal.y,isQuestStart=false,inProgress=true}}end;return {} end}
C_SuperTrack={GetSuperTrackedQuestID=function()if selectedReading=="error" then error("native selection unavailable")elseif selectedReading then return selectedReading end;if selectedNative then return qid end end,IsSuperTrackingUserWaypoint=function()return false end}
function GetBuildInfo()return "1.60.1","71619" end
function UnitGUID()return "Player-0-123456" end
function UnitFactionGroup()return "Horde" end
function UnitPosition()return x*1000,y*1000,30,1 end
function IsIndoors()return false end;function IsSwimming()return false end;function IsFlying()return false end;function IsFalling()return false end;function UnitOnTaxi()if taxi=="error" then error("native taxi read unavailable") end;return taxi end;function UnitInVehicle()return false end;function UnitIsDeadOrGhost()return false end
local nativeRadius=attack=="mini-private-projection-reveal-refusal" and 85 or 150;local nativeFacing=0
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
  return a,b,z+floorOffset,1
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
C_Timer={After=schedule,NewTimer=schedule}
local targetMode="positive"
local watchActive=false;local stockSelected=0
-- Model the documented ordinary unrestricted 71619 UI API state; only
-- offline native adapters, never protected calls or real client settings.
C_Secrets={HasSecretRestrictions=function()return false end};Enum=Enum or {};Enum.SecretAspect={Alpha=0};Enum.AddOnRestrictionState={Inactive=0};Enum.AddOnRestrictionType={Combat=1,Encounter=2,ChallengeMode=3,PvPMatch=4,Map=5};C_RestrictedActions={GetAddOnRestrictionState=function()return Enum.AddOnRestrictionState.Inactive end}
C_QuestLog.GetNumQuestLogEntries=function()return 1,1 end
C_QuestLog.GetInfo=function(i)if i==1 then return {questID=qid,title="Native fixture objective",isHeader=false}end end
C_QuestLog.GetQuestUiMapID=function()return 1411 end
C_QuestLog.GetQuestWatchType=function()return watchActive and 1 or nil end
C_QuestLog.GetNumQuestWatches=function()return watchActive and 1 or 0 end
C_QuestLog.GetQuestIDForQuestWatchIndex=function(i)if watchActive and i==1 then return qid end end
C_QuestLog.AddQuestWatch=function(q)assert(q==qid);watchActive=true;return true end
C_QuestLog.RemoveQuestWatch=function(q)watchActive=false end
C_QuestLog.GetDistanceSqToQuest=function(q)return ((goal.x-x)*5287.5)^2+((goal.y-y)*3525)^2,true end
C_SuperTrack.GetSuperTrackedQuestID=function()return stockSelected end
C_SuperTrack.SetSuperTrackedQuestID=function(id)stockSelected=id end
C_SuperTrack.IsSuperTrackingQuest=function()return stockSelected~=0 end
C_Minimap.IsInsideQuestBlob=function()return false end
local oldFailed=false;local oldDisabled=false;local reentrantMarker=nil;local distanceOpaque=nil;local markerMode=nil;local markerSecret={};function issecretvalue(v)return v==markerSecret or v==unknownGeometry end
C_QuestLog.IsFailed=function(q)return q==qid and oldFailed end
C_QuestLog.IsQuestDisabledForSession=function(q)return q==qid and oldDisabled end
local altActive=false
local alt=qid+1
local other={map=1411,x=goal.x+.02,y=goal.y+.02}
C_QuestLog.GetNumQuestLogEntries=function()local n=altActive and 2 or 1;return n,n end
local oldInfo=C_QuestLog.GetInfo;C_QuestLog.GetInfo=function(i)if i==2 and altActive then return {questID=alt,title="Alternate quest",isHeader=false}end;return oldInfo(i)end
local oldHeld=C_QuestLog.IsOnQuest;C_QuestLog.IsOnQuest=function(q)return q==alt and altActive or oldHeld(q)end
local oldReady=C_QuestLog.ReadyForTurnIn;C_QuestLog.ReadyForTurnIn=function(q)if q==alt then return false end;return oldReady(q)end
local oldComplete=C_QuestLog.IsComplete;C_QuestLog.IsComplete=function(q)if q==alt then return false end;return oldComplete(q)end
local oldMap=C_QuestLog.GetNextWaypointForMap
C_QuestLog.GetNextWaypointForMap=function(q,map)if q==qid and reentrantMarker then local f=reentrantMarker;reentrantMarker=nil;f()end;if q==qid and markerMode=="error" then error("native marker unavailable") elseif q==qid and markerMode=="opaque" then return markerSecret,markerSecret end;if q==alt and altActive then return other.x,other.y end;return oldMap(q,map)end
local oldGlobal=C_QuestLog.GetNextWaypoint
C_QuestLog.GetNextWaypoint=function(q)if q==alt and altActive then return other.map,other.x,other.y end;return oldGlobal(q)end
C_QuestLog.GetQuestsOnMap=function()local t={};if altActive then t[#t+1]={questID=alt,x=other.x,y=other.y,isQuestStart=false,inProgress=true}end;if nativeTarget then t[#t+1]={questID=qid,x=goal.x,y=goal.y,isQuestStart=false,inProgress=true}end;return t end
C_QuestLog.GetDistanceSqToQuest=function(q)if q==alt and altActive then return ((other.x-x)*5287.5)^2+((other.y-y)*3525)^2,true elseif q==qid and nativeTarget then return ((goal.x-x)*5287.5)^2+((goal.y-y)*3525)^2,true elseif q==qid and distanceOpaque then return distanceOpaque end end
C_QuestLog.AddQuestWatch=function(q)watchActive=true;return true end
C_Timer.NewTicker=function(delay,fn)local t={};function t:Cancel()self.cancelled=true end;local function tick()if not t.cancelled then fn();schedule(delay,tick)end end;schedule(delay,tick);return t end
load("Quests")
load("Walking")
local reqReplan,reqWalk=0,0
local realReplan,realWalk=AT.ReplanQuestWalking,AT.GetFocusedQuestWalkingPath
function AT.ReplanQuestWalking(...)reqReplan=reqReplan+1;return realReplan(...)end
function AT.GetFocusedQuestWalkingPath(...)reqWalk=reqWalk+1;return realWalk(...)end
local function seen(parent)
 local count=0;local first
 for _,l in ipairs(lines)do
    if l.line and not l.nqtHerbThickness and l.parent and l.parent.parent==parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then count=count+1;first=first or l end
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
AT.db.autoFocus=true;AT.db.hideCompleted=false;AT.InitQuests();AT.InitQuestRoute();AT.db.gathererRouteOverlays=true;AT.InitGathererRouteOverlays()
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
 for _,l in ipairs(lines)do if l.line and not l.nqtHerbThickness and l.parent and l.parent.parent==parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then t[l]=true end end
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
local oldJob=AT.GetRouteDiagnosticWalkingState()
local function realSwitch()
 selectedNative=false;dispatch("SUPER_TRACKING_CHANGED");pulse(4)
end
local function changedJob(msg)
 assert(AT.GetRouteDiagnosticWalkingState()~=oldJob,msg or "ineligible handoff retained old actual job")
end
local function credits()
 dispatch("QUEST_WATCH_UPDATE",qid);dispatch("QUEST_POI_UPDATE")
end
local function prime()
 progress=20;credits();pulse(5);pair();currentPathStable()
end
local q,source=AT.GetQuestNavigationID();assert(q==qid and source=="nearby","actual auto focus owner missing")
local function boundary()
 local loX,loY,hiX,hiY=-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297
 local function xy(p)return hiX-p.y*(hiX-loX),hiY-p.x*(hiY-loY)end
 local function uv(a,b)return (hiY-b)/(hiY-loY),(hiX-a)/(hiX-loX)end
 local D=AT.NQTDB.Current71542Worlds[1];local read=assert(AT.GetCaveWorldReaders(1));local cell=(1600/3)/D.cells
 local function ground(a,b)local _,z=read(math.floor(a/cell-D.tx*D.cells),math.floor(b/cell-D.ty*D.cells));return z end
 local function nearest(a,b)
  local best=math.huge
  for i=1,#initial.waypoints-1 do local x,y=xy(initial.waypoints[i]);local u,v=xy(initial.waypoints[i+1]);local dx,dy=u-x,v-y;local len=dx*dx+dy*dy;if len>0 then local t=math.max(0,math.min(1,((a-x)*dx+(b-y)*dy)/len));best=math.min(best,(a-x-t*dx)^2+(b-y-t*dy)^2)end end
  return math.sqrt(best)
 end
 for i=1,5 do
  local a,b=xy(initial.waypoints[i]);local u,v=xy(initial.waypoints[i+1]);local dx,dy=u-a,v-b;local len=math.sqrt(dx*dx+dy*dy)
  if len>0 then local cx,cy=(a+u)/2,(b+v)/2;for _,dir in ipairs({-1,1})do
   local A,B=cx-dir*dy/len*9.9,cy+dir*dx/len*9.9;local X,Y=cx-dir*dy/len*10.1,cy+dir*dx/len*10.1
   local z,Z=ground(A,B),ground(X,Y);if z and Z and math.abs(z-Z)<4 and math.abs(nearest(A,B)-9.9)<.02 and math.abs(nearest(X,Y)-10.1)<.02 then local u,v=uv(A,B);local a,b=uv(X,Y);return u,v,a,b end
  end end
 end
 error("real terrain has no boundary pair")
end
local function multiGap()
 altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();assert(AT.GetQuestNavigationID()==qid)
 prime();nativeTarget=false;progress=21;credits();pulse(5);pair();assert(AT.GetQuestNavigationID()==nil)
end
local function retired()
 validateTransition=nil;pulse(12)
 assert(AT.GetRouteDiagnosticWalkingState()~=oldJob or AT.GetQuestNavigationID()~=nil,"private old solve survived conflicting native evidence")
 local status,owner,details=AT.GetQuestRouteStatus()
 assert(not (status=="routed" and owner==qid and AT.lastSnapshot and AT.lastSnapshot.path==initial),"superseded private old path published")
end
local function herbs(parent)
 local n,f=0,nil;for _,l in ipairs(lines)do if l.line and l.nqtHerbThickness and l.parent and l.parent.parent==parent and l:IsVisible() and l:GetEffectiveAlpha()>0 then n=n+1;f=f or l.parent end end
 return n,f
end
local function parked()
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local r=next(oldW);assert(r);local layer=r.parent
 validateTransition=nil;WorldMapFrame:Hide();advance(.3);assert(seen(Minimap)>0 and seen(activeCanvas)==0)
 return oldM,oldW,r,layer
end
local function reopen()
 WorldMapFrame:Show();advance(.3);pair();assert(AT.GetRouteDiagnosticWalkingState()==oldJob)
end
local function miniOld(old)
 assert(seen(Minimap)>0);for r in pairs(old)do assert(r:IsShown(),"old mini body retired before new pair")end
end
local function hiddenWorld(old)
 assert(seen(activeCanvas)==0,"unproved parked world bank visible");miniOld(old)
end
local function exactWorldGeometry()
 local w,h=activeCanvas.w,activeCanvas.h
 local function onPath(u,v)
  local best=math.huge
  for i=1,#initial.waypoints-1 do local a,b=initial.waypoints[i],initial.waypoints[i+1];local dx,dy=b.x-a.x,b.y-a.y;local len=dx*dx+dy*dy
   if len>0 then local f=math.max(0,math.min(1,((u-a.x)*dx+(v-a.y)*dy)/len));best=math.min(best,(u-a.x-f*dx)^2+(v-a.y-f*dy)^2)end
  end
  return best<1e-10
 end
 local n=0
 for _,l in ipairs(lines)do if l.line and not l.nqtHerbThickness and l.parent and l.parent.parent==activeCanvas and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then
   local A,p,u,v=l:GetStartPoint();local B,q,x,y=l:GetEndPoint()
   assert(A=="TOPLEFT" and B=="TOPLEFT" and p==activeCanvas and q==activeCanvas and onPath(u/w,-v/h) and onPath(x/w,-y/h),"native projected line no longer follows same signed world path")
   n=n+1
 end end
 assert(n>0 and AT.GetQuestRouteStatus()=="loading" and AT.GetQuestNavigationID()==nil and AT.GetRouteDiagnosticWalkingState()==oldJob)
end
local function createRoot(initialID)
 local fresh=obj();local p=obj(fresh);local c=obj(p);p.Child=c;fresh.ScrollContainer=p
 local id=initialID
 function fresh:GetMapID()return id end;function fresh:GetCanvas()return c end;function fresh:OnMapChanged()end
 return fresh,p,c,function(v)id=v end
end
local function selectRoot(m,p,c)WorldMapFrame=m;stock=c;activeCanvas=c;port=p end
local function rootHold(oldM,oldW,new)
 miniOld(oldM);assert(seen(new)==0)
 for l in pairs(oldW)do assert(l:IsVisible(),"prior visible native root retired before new pair")end
end
local function rootRecover(oldM,oldW,oldCanvas,work)
 for i=1,35 do advance(.12);if seen(activeCanvas)>0 then break end end
 pair();exactWorldGeometry();miniOld(oldM);assert(seen(oldCanvas)==0 and reqWalk==work)
end
local function newMini(w,h)
 local new=obj();new.w=w or 170;new.h=h or 170;function new:GetObjectType()return "Minimap"end;return new
end
local function privateMiniStart()
 multiGap();local old=Minimap;local oldM,oldW=oldSet(old),oldSet(activeCanvas);local r=next(oldM);assert(r)
 local art=r.parent;miniMoveFrame=art;local work=reqWalk
 return old,oldM,oldW,art,work
end
local function miniPairHeld(old,new,oldW)
 assert(seen(old)+seen(new)>0 and seen(activeCanvas)>0,"prior exact route pair lost before mini replacement")
 for l in pairs(oldW)do assert(l:IsVisible(),"old world body retired prematurely for same mini path")end
end
local function miniEndpoint(new)
 local scale=math.min(new.w,new.h)*.5/nativeRadius
 local dx,dy=(goal.x-x)*5287.5,(y-goal.y)*3525
 local X,Y=(dx*math.cos(nativeFacing)+dy*math.sin(nativeFacing))*scale,(-dx*math.sin(nativeFacing)+dy*math.cos(nativeFacing))*scale
 local best=math.huge
 for _,l in ipairs(lines)do if l.line and not l.nqtHerbThickness and l.parent and l.parent.parent==new and l:IsVisible() and l.finish then
  local _,p,a,b=l:GetEndPoint();assert(p==l.parent);best=math.min(best,(a-X)^2+(b-Y)^2)
 end end
 assert(best<1e-8,"actual native mini endpoint not projected to exact replacement camera")
end
local function miniRecover(old,new,work)
 for i=1,35 do advance(.12);if seen(new)>0 and seen(old)==0 then break end end
 pair();assert(seen(old)==0 and AT.GetRouteDiagnosticWalkingState()==oldJob and AT.GetQuestNavigationID()==nil and AT.GetQuestRouteStatus()=="loading" and reqWalk==work)
end
if attack:find("provider-fresh-",1,true)==1 then
 local old,oldM,oldW,artLayer,work=privateMiniStart();local oldCanvas=activeCanvas
 local new=newMini(220,200);nativeRadius=160;nativeFacing=.3
 local m,p,c,setID=createRoot(1411);local op=obj(m);local oc=obj(op);c.alpha=0
 local function changeWorld()
  selectRoot(m,p,c);ownOn=true;showing="stitched";ownport=op;own=oc;activeCanvas=oc
 end
 local function oldPair()
  assert(seen(old)+seen(new)>0 and seen(oldCanvas)>0,"prior native world or mini retired before complete provider pair")
  assert(seen(activeCanvas)==0,"unproved new provider actually drew")
 end
 local function both()assert(seen(old)+seen(new)>0 and seen(oldCanvas)+seen(activeCanvas)>0,"native provider replacement lost route half")end
 validateTransition=function(e,w)if e=="hide" and w.line and not w.nqtHerbThickness then both()end end
 if attack=="provider-fresh-own-faded" then oc.alpha=0
 elseif attack=="provider-fresh-missing-art" then art=nil
 elseif attack=="provider-fresh-opaque-view" then viewU=unknownGeometry
 elseif attack=="provider-fresh-projection-failure" then projectionError=true
 elseif attack=="provider-fresh-foreign-own-parent" then oc.parent=obj(UIParent)
 elseif attack=="provider-fresh-positive-other-chart" then setID(1412)
 elseif attack=="provider-fresh-hidden-new-mini" then new.shown=false
 elseif attack=="provider-fresh-view-changed-during-reveal" then
  revealHookHost=oc;revealHook=function()viewU=.53;oc.alpha=0 end
 elseif attack=="provider-fresh-provider-changed-during-reveal" then
  revealHookHost=oc;revealHook=function()ownOn=false;showing=false;c.alpha=0;activeCanvas=c end
 else error("unknown fresh provider")end
 Minimap=new;changeWorld();for i=1,8 do advance(.12);both()end;oldPair()
 if attack=="provider-fresh-own-faded" then oc.alpha=1
 elseif attack=="provider-fresh-missing-art" then art=120
 elseif attack=="provider-fresh-opaque-view" then viewU=.5
 elseif attack=="provider-fresh-projection-failure" then assert(projectionFaultReads>0,"actual normalized OpenMap path fault not exercised");projectionError=false
 elseif attack=="provider-fresh-foreign-own-parent" then oc.parent=op
 elseif attack=="provider-fresh-positive-other-chart" then setID(1411)
 elseif attack=="provider-fresh-hidden-new-mini" then new:Show()
 elseif attack=="provider-fresh-view-changed-during-reveal" then assert(revealLayer);oc.alpha=1
 elseif attack=="provider-fresh-provider-changed-during-reveal" then assert(revealLayer and not ownOn);c.alpha=1 end
 for i=1,45 do advance(.12);both();if seen(new)>0 and seen(activeCanvas)>0 and seen(old)==0 and seen(oldCanvas)==0 then break end end
 pair();assert(seen(old)==0 and seen(oldCanvas)==0 and reqWalk==work and AT.GetRouteDiagnosticWalkingState()==oldJob)
 for i=1,6 do advance(.12);pair()end;miniEndpoint(new);assert(AT.GetQuestRouteStatus()=="loading" and AT.GetQuestNavigationID()==nil)
elseif attack:find("provider-transition-",1,true)==1 then
 local target,order=attack:match("^provider%-transition%-(%a+)%-(%a+)$")
 assert(target and order)
 local old,oldM,oldW,art,work=privateMiniStart();local oldCanvas=activeCanvas
 local new=newMini(220,200);nativeRadius=160;nativeFacing=.37
 local m,p,c=createRoot(1411);local targetCanvas=c;local targetOwnPort,targetOwn
 if target=="openmap" then targetOwnPort=obj(m);targetOwn=obj(targetOwnPort);targetCanvas=targetOwn;c.alpha=0 end
 local function changeWorld()
  selectRoot(m,p,c)
  if target=="openmap" then ownOn=true;showing="stitched";ownport=targetOwnPort;own=targetOwn;activeCanvas=targetOwn
  else ownOn=false;showing=false end
 end
 local function changedMini()Minimap=new end
 local function bothStill()
  assert(seen(old)+seen(new)>0 and seen(oldCanvas)+seen(targetCanvas)>0,"interleaved provider root lost prior route half")
 end
 validateTransition=function(e,w)if e=="hide" and w.line and not w.nqtHerbThickness then bothStill()end end
 if order=="mini" then
  changedMini();for i=1,25 do advance(.12);bothStill();if seen(new)>0 and seen(old)==0 then break end end;assert(seen(new)>0 and seen(old)==0 and seen(oldCanvas)>0);changeWorld()
 elseif order=="world" then
  changeWorld();for i=1,25 do advance(.12);bothStill();if seen(targetCanvas)>0 and seen(oldCanvas)==0 then break end end;assert(seen(targetCanvas)>0 and seen(oldCanvas)==0 and seen(old)>0);changedMini()
 else changedMini();changeWorld() end
 for i=1,40 do advance(.12);bothStill();if seen(new)>0 and seen(targetCanvas)>0 and seen(old)==0 and seen(oldCanvas)==0 then break end end
 pair();assert(seen(old)==0 and seen(oldCanvas)==0 and reqWalk==work and AT.GetRouteDiagnosticWalkingState()==oldJob)
 for i=1,8 do advance(.12);pair()end;miniEndpoint(new)
 if target=="stock" then exactWorldGeometry()else
   local n=0;for _,l in ipairs(lines)do if l.line and not l.nqtHerbThickness and l.parent and l.parent.parent==targetCanvas and l:IsVisible() and l.start then
    local _,p,a,b=l:GetStartPoint();local _,q,x,y=l:GetEndPoint();assert(p==targetCanvas and q==targetCanvas and a==a and b==b and x==x and y==y and (a~=x or b~=y));n=n+1 end end
   assert(n>0);assert(AT.GetQuestRouteStatus()=="loading" and AT.GetQuestNavigationID()==nil)
 end
elseif attack=="mini-private-new-host-initial-hidden" then
 local old,oldM,oldW,art,work=privateMiniStart();local new=newMini();new.shown=false;Minimap=new;advance(.36);miniPairHeld(old,new,oldW);assert(seen(new)==0 and seen(old)>0);new:Show();miniRecover(old,new,work);miniEndpoint(new)
elseif attack=="mini-private-new-host-faded" then
 local old,oldM,oldW,art,work=privateMiniStart();local new=newMini();new.alpha=0;Minimap=new;advance(.36);miniPairHeld(old,new,oldW);assert(seen(new)==0 and seen(old)>0);new.alpha=1;miniRecover(old,new,work);miniEndpoint(new)
elseif attack=="mini-private-old-host-closed" then
 local old,oldM,oldW,art,work=privateMiniStart();old:Hide();assert(seen(old)==0 and seen(activeCanvas)>0);local new=newMini();Minimap=new;miniRecover(old,new,work);miniEndpoint(new)
elseif attack=="mini-private-resized-camera-native" then
 local old,oldM,oldW,art,work=privateMiniStart();local new=newMini(220,200);nativeFacing=.4;nativeRadius=160;Minimap=new;miniRecover(old,new,work);miniEndpoint(new);miniPairHeld(old,new,oldW)
elseif attack=="mini-private-new-camera-facing-nil" then
 local old,oldM,oldW,art,work=privateMiniStart();local new=newMini(220,200);nativeFacing=nil;Minimap=new;advance(.36);miniPairHeld(old,new,oldW);assert(seen(new)==0 and seen(old)>0);nativeFacing=.5;miniRecover(old,new,work);miniEndpoint(new)
elseif attack=="mini-private-native-parent-refusal" then
 local old,oldM,oldW,art,work=privateMiniStart();local new=newMini();miniMoveTarget=new;miniMoveRefuse=true;Minimap=new;advance(.36);miniPairHeld(old,new,oldW);assert(seen(old)>0 and seen(new)==0);miniMoveRefuse=false;miniRecover(old,new,work);miniEndpoint(new)
elseif attack=="mini-private-native-foreign-reparent" then
 local old,oldM,oldW,art,work=privateMiniStart();local new=newMini();miniMoveTarget=new;foreignParent=obj();miniMoveHook=function(a)watchedForeignLayer=a;a.parent=foreignParent end;Minimap=new;advance(.36);assert(seen(activeCanvas)>0 and foreignWrites==0 and art.parent==foreignParent);art.parent=old;miniRecover(old,new,work);miniEndpoint(new);assert(foreignWrites==0)
elseif attack=="mini-private-reentrant-new-owner" then
 local old,oldM,oldW,art,work=privateMiniStart();local new=newMini();miniMoveTarget=new;miniMoveHook=function()AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end;Minimap=new;advance(.36);retired();assert(AT.GetQuestNavigationID()==alt)
elseif attack=="mini-private-both-native-roots-interleaved" then
 local old,oldM,oldW,art,work=privateMiniStart();local oldCanvas=activeCanvas
 local new=newMini(220,200);nativeFacing=.33;nativeRadius=160
 local m,p,c=createRoot(1411);if variant=="openmap-own" then ownOn=false;showing=false end
 Minimap=new;selectRoot(m,p,c)
 for i=1,40 do advance(.12);assert(seen(old)+seen(new)>0 and seen(oldCanvas)+seen(c)>0,"both native roots interleaved lost a route half");if seen(new)>0 and seen(c)>0 and seen(old)==0 and seen(oldCanvas)==0 then break end end
 pair();assert(seen(old)==0 and seen(oldCanvas)==0 and reqWalk==work and AT.GetRouteDiagnosticWalkingState()==oldJob)
 for i=1,5 do advance(.12)end;miniEndpoint(new);exactWorldGeometry()
elseif attack=="mini-private-projection-reveal-refusal" then
 local old,oldM,oldW,art,work=privateMiniStart();local prior=seen(old)
 local new=newMini(220,200);nativeRadius=160;miniMoveTarget=new;Minimap=new;failMode="minimap-reveal";advance(.36);miniPairHeld(old,new,oldW);assert(faults>0,"actual staged native reveal refusal not exercised")
 failMode=nil;for i=1,20 do advance(.12);pair()end;assert(seen(new)>prior);miniEndpoint(new);assert(reqWalk==work and AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="private-mini-native-root-recreation" then
 multiGap();local old=Minimap;local oldM,oldW=oldSet(old),oldSet(activeCanvas)
 local new=obj();new.w=170;new.h=170;function new:GetObjectType()return "Minimap" end
 Minimap=new;advance(.12);print("MINI NEW",seen(old),seen(new),seen(activeCanvas),AT.GetQuestRouteStatus(),AT.GetRouteDiagnosticWalkingState())
 assert(seen(new)>0 or seen(old)>0,"old and new minimap went blank")
 assert(seen(activeCanvas)>0,"world map lost before replacement")
 for i=1,15 do advance(.12)end;pair();assert(seen(old)==0 and AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="root-private-new-root-initial-hidden" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local oldC=activeCanvas;local work=reqWalk
 local m,p,c=createRoot(1411);m.shown=false;selectRoot(m,p,c);advance(.6);rootHold(oldM,oldW,c);m:Show();rootRecover(oldM,oldW,oldC,work)
elseif attack=="root-private-new-root-native-id-nil" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local oldC=activeCanvas;local work=reqWalk
 local m,p,c,setID=createRoot(nil);selectRoot(m,p,c);advance(.6);rootHold(oldM,oldW,c);setID(1411);m:OnMapChanged();rootRecover(oldM,oldW,oldC,work)
elseif attack=="root-private-new-root-foreign-parent" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local oldC=activeCanvas;local work=reqWalk
 local m,p,c=createRoot(1411);local foreign=obj(m);c.parent=foreign;selectRoot(m,p,c);advance(.6);rootHold(oldM,oldW,c);c.parent=p;rootRecover(oldM,oldW,oldC,work)
elseif attack=="root-private-new-root-faded" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local oldC=activeCanvas;local work=reqWalk
 local m,p,c=createRoot(1411);c.alpha=0;selectRoot(m,p,c);advance(.6);rootHold(oldM,oldW,c);c.alpha=1;rootRecover(oldM,oldW,oldC,work)
elseif attack=="root-private-new-root-positive-other-chart" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local oldC=activeCanvas;local work=reqWalk
 local m,p,c,setID=createRoot(1412);selectRoot(m,p,c);advance(.6);rootHold(oldM,oldW,c);setID(1411);m:OnMapChanged();rootRecover(oldM,oldW,oldC,work)
elseif attack=="root-private-prior-root-closed-parked" then
 local oldM,oldW,r,layer=parked();local oldC=activeCanvas;local work=reqWalk
 local m,p,c=createRoot(1411);selectRoot(m,p,c);rootRecover(oldM,oldW,oldC,work);assert(not layer:IsShown())
elseif attack=="root-private-new-root-reveal-refusal" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local oldC=activeCanvas;local work=reqWalk
 local m,p,c=createRoot(1411);selectRoot(m,p,c);failMode="world-reveal";advance(.6);rootHold(oldM,oldW,c);failMode=nil;rootRecover(oldM,oldW,oldC,work)
elseif attack=="root-private-new-root-positive-art" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local oldC=activeCanvas;local work=reqWalk
 local m,p,c=createRoot(1411);m.mapArtID=17;selectRoot(m,p,c);advance(.6);rootHold(oldM,oldW,c);m.mapArtID=nil;rootRecover(oldM,oldW,oldC,work)
elseif attack=="root-private-new-root-reentrant-global-replacement" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local oldC=activeCanvas;local work=reqWalk
 local m,p,c=createRoot(1411);local fm,fp,fc=createRoot(1411);fc.alpha=0;revealHookHost=c;revealHook=function()selectRoot(fm,fp,fc)end
 selectRoot(m,p,c);advance(.6);assert(revealLayer and WorldMapFrame==fm);rootHold(oldM,oldW,fc);assert(seen(c)==0,"reentrant superseded new root left visible draft")
 fc.alpha=1;rootRecover(oldM,oldW,oldC,work)
elseif attack=="root-private-new-root-reentrant-other-owner" then
 multiGap();local m,p,c=createRoot(1411);revealHookHost=c;revealHook=function()AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end
 selectRoot(m,p,c);advance(.6);assert(revealLayer);retired();assert(AT.GetQuestNavigationID()==alt)
elseif attack=="private-world-root-recreated-actual" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local priorMap,priorCanvas=WorldMapFrame,activeCanvas
 local fresh=obj();local freshPort=obj(fresh);local freshCanvas=obj(freshPort);freshPort.Child=freshCanvas;fresh.ScrollContainer=freshPort
 function fresh:GetMapID()return 1411 end;function fresh:GetCanvas()return freshCanvas end;function fresh:OnMapChanged()end
 WorldMapFrame=fresh;stock=freshCanvas;activeCanvas=freshCanvas;port=freshPort
 for i=1,20 do advance(.12)end
 print("ROOT-NEW",seen(Minimap),seen(freshCanvas),seen(priorCanvas),AT.GetQuestRouteStatus(),AT.GetRouteDiagnosticWalkingState())
 assert(seen(Minimap)>0 and seen(freshCanvas)>0,"new native positive root while private gap never presents old signed path")
 assert(seen(priorCanvas)==0);exactWorldGeometry();miniOld(oldM)
elseif attack=="view-ordinary-nil-art" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.3);pair();miniOld(oldM)
 for r in pairs(oldW)do assert(r:IsVisible())end
 WorldMapFrame.mapArtID=120;WorldMapFrame:OnMapChanged();advance(.3);pair();exactWorldGeometry()
elseif attack=="view-opaque-art" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);WorldMapFrame.mapArtID=unknownGeometry;WorldMapFrame:OnMapChanged();advance(.3);pair();miniOld(oldM)
 for r in pairs(oldW)do assert(r:IsVisible())end
 WorldMapFrame.mapArtID=120;WorldMapFrame:OnMapChanged();advance(.3);pair();exactWorldGeometry()
elseif attack=="view-ordinary-nil-map-id" then
 multiGap();local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);mapID=nil;WorldMapFrame:OnMapChanged();advance(.3);pair();miniOld(oldM)
 for r in pairs(oldW)do assert(r:IsVisible())end
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.3);pair();exactWorldGeometry()
elseif attack=="view-positive-art-conflict-restored-resize" then
 multiGap();local oldM=oldSet(Minimap);WorldMapFrame.mapArtID=17;WorldMapFrame:OnMapChanged();advance(.3);hiddenWorld(oldM)
 activeCanvas.w=activeCanvas.w+42;WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.45);pair();exactWorldGeometry();miniOld(oldM)
elseif attack=="view-positive-art-conflict-actual-offcorridor" then
 multiGap();local _,_,a,b=boundary();WorldMapFrame.mapArtID=17;WorldMapFrame:OnMapChanged();advance(.3);x,y=a,b;credits();retired()
 WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.3);assert(not (AT.GetQuestRouteStatus()=="routed" and AT.lastSnapshot and AT.lastSnapshot.path==initial))
elseif attack=="view-art-conflict-reentrant-owner" then
 multiGap();WorldMapFrame.mapArtID=17;viewReadHook=function()AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end
 WorldMapFrame:OnMapChanged();advance(.3);retired();assert(AT.GetQuestNavigationID()==alt)
elseif attack=="view-closed-art-conflict-on-reopen" then
 local oldM,oldW,r,layer=parked();WorldMapFrame.mapArtID=17;WorldMapFrame:Show();advance(.3);hiddenWorld(oldM);WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.4);pair();exactWorldGeometry();miniOld(oldM)
elseif attack=="view-positive-art-conflict-newhost-return" then
 local oldM,oldW,r,layer=parked();local new=obj(port);port.Child=new;stock=new;activeCanvas=new;WorldMapFrame.mapArtID=17;WorldMapFrame:Show();WorldMapFrame:OnMapChanged();advance(.3);hiddenWorld(oldM)
 WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.45);pair();exactWorldGeometry();miniOld(oldM);assert(not layer:IsShown())
elseif attack=="view-positive-art-restore-show-refusal" then
 local oldM,oldW,r,layer=parked();WorldMapFrame.mapArtID=17;WorldMapFrame:Show();advance(.3);hiddenWorld(oldM);refuseParkedLayer=layer;WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.3);hiddenWorld(oldM);refuseParkedLayer=nil;advance(.45);pair();exactWorldGeometry();miniOld(oldM)
elseif attack=="fresh-reproject-repeat-native-resize" then
 local oldM,oldW,r,layer=parked();local work=reqWalk;WorldMapFrame:Show();advance(.3);pair();local w,h=activeCanvas.w,activeCanvas.h
 for i=1,16 do activeCanvas.w=w+(i%2)*40;activeCanvas.h=h+(i%3)*27;WorldMapFrame:OnMapChanged();advance(.36);pair();exactWorldGeometry();miniOld(oldM)end
 assert(reqWalk==work,"private native layout redraw started walking")
elseif attack=="fresh-reproject-visible-native-pan" then
 local oldM,oldW,r,layer=parked();WorldMapFrame:Show();advance(.3);pair();local work=reqWalk
 for i=1,12 do port.l=(i%3)*25;port.w=700+(i%2)*80;WorldMapFrame:OnMapChanged();advance(.36);pair();exactWorldGeometry();miniOld(oldM)end
 assert(reqWalk==work)
elseif attack=="fresh-reproject-native-canvas-faded" then
 local oldM,oldW,r,layer=parked();local work=reqWalk;local new=obj(port);new.alpha=0;port.Child=new;stock=new;activeCanvas=new;WorldMapFrame:Show();advance(.3);hiddenWorld(oldM);new.alpha=1;advance(.45);pair();exactWorldGeometry();miniOld(oldM);assert(reqWalk==work)
elseif attack=="fresh-reproject-native-canvas-reveal-refusal" then
 local oldM,oldW,r,layer=parked();local work=reqWalk;local new=obj(port);port.Child=new;stock=new;activeCanvas=new;failMode="world-reveal";WorldMapFrame:Show();advance(.3);hiddenWorld(oldM);failMode=nil;advance(.45);pair();exactWorldGeometry();miniOld(oldM);assert(reqWalk==work)
elseif attack=="fresh-reproject-native-opaque-geometry" then
 local oldM,oldW,r,layer=parked();local work=reqWalk;activeCanvas.w=activeCanvas.w+32;failMode="opaque-world-rect";WorldMapFrame:Show();advance(.3);hiddenWorld(oldM);failMode=nil;advance(.45);pair();exactWorldGeometry();miniOld(oldM);assert(reqWalk==work)
elseif attack=="fresh-private-visible-chart-switch" then
 multiGap();local oldM=oldSet(Minimap);mapID=1412;WorldMapFrame:OnMapChanged();advance(.3);hiddenWorld(oldM);mapID=1411;WorldMapFrame:OnMapChanged();advance(.45);pair();exactWorldGeometry();miniOld(oldM)
elseif attack=="fresh-private-visible-art-switch" then
 multiGap();local oldM=oldSet(Minimap);WorldMapFrame.mapArtID=17;WorldMapFrame:OnMapChanged();advance(.3);hiddenWorld(oldM);WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.45);pair();exactWorldGeometry();miniOld(oldM)
elseif attack=="fresh-park-native-foreign-reparent-on-show" then
 local oldM,oldW,r,layer=parked();local parent=layer.parent;foreignParent=obj(WorldMapFrame);local once=true
 layer:HookScript("OnShow",function()if once then once=false;watchedForeignLayer=layer;layer.parent=foreignParent end end)
 WorldMapFrame:Show();advance(.3);miniOld(oldM);assert(foreignWrites==0,"wrote a foreign reparented parked layer")
 layer.parent=parent;advance(.45);pair();exactWorldGeometry();miniOld(oldM);assert(foreignWrites==0)
elseif attack=="fresh-reproject-owner-switch-on-reveal" then
 local oldM,oldW,r,layer=parked();activeCanvas.w=activeCanvas.w+32
 layer:HookScript("OnShow",function()AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end)
 WorldMapFrame:Show();advance(.3);retired();assert(AT.GetQuestNavigationID()==alt)
elseif attack=="fresh-reproject-new-layer-foreign-on-reveal" then
 local oldM,oldW,r,layer=parked();local new=obj(port);port.Child=new;stock=new;activeCanvas=new;newForeignHost=new;foreignParent=obj(WorldMapFrame)
 WorldMapFrame:Show();advance(.3);assert(newForeignLayer and newForeignLayer.parent==foreignParent,"new layout reveal fault not exercised");miniOld(oldM);assert(foreignWrites==0)
 newForeignLayer.parent=new;newForeignLayer:Hide();newForeignLayer.scripts.OnShow=nil;advance(.45);pair();exactWorldGeometry();miniOld(oldM);assert(foreignWrites==0)
elseif attack=="park-herb-disabled" or attack=="park-no-openmap-addon" then
 AT.db.gathererRouteOverlays=false;AT.RefreshGathererRouteOverlays();local oldM,oldW,r,layer=parked();reopen()
 for l in pairs(oldW)do assert(l:IsVisible(),"previous native line not re-presented")end
 miniOld(oldM)
elseif attack=="park-existing-endpoint-pin" then
 multiGap();local _,r=seen(activeCanvas);local layer=r.parent;local pin
 for _,a in ipairs(layer.children)do if a.textureRegion and type(a.texture)=="string" and a.texture:find("LevelGuideQuestCircle",1,true) and a:IsVisible()then pin=a end end
 assert(pin,"actual route-end pin fixture absent");validateTransition=nil;WorldMapFrame:Hide();advance(.3);WorldMapFrame:Show();advance(.3);pair();assert(pin:IsVisible() and pin:GetParent()==layer,"old actual quest-end pin was lost on reopen")
elseif attack=="park-native-show-refusal" then
 local oldM,oldW,r,layer=parked();if variant=="stock" then refuseParkedLayer=layer;WorldMapFrame:Show();advance(.3);hiddenWorld(oldM);refuseParkedLayer=nil;advance(.4);pair();miniOld(oldM)else reopen()end
elseif attack=="park-native-viewport-loading" then
 local oldM,oldW,r,layer=parked();if variant=="stock" then failMode="canvas-rectangle";WorldMapFrame:Show();advance(.3);hiddenWorld(oldM);failMode=nil;advance(.4);pair();miniOld(oldM)else reopen()end
elseif attack=="park-native-viewport-resized" then
 local oldM,oldW,r,layer=parked();if variant=="stock" then local w=activeCanvas.w;activeCanvas.w=w+30;WorldMapFrame:Show();advance(.3);pair();miniOld(oldM);activeCanvas.w=w;advance(.4);pair();miniOld(oldM)else reopen()end
elseif attack=="park-native-width-mismatch" then
 local oldM,oldW,r,layer=parked();if variant=="stock" then local w=r.thickness;r.thickness=w+1;WorldMapFrame:Show();advance(.3);hiddenWorld(oldM);r.thickness=w;advance(.4);pair();miniOld(oldM)else reopen()end
elseif attack=="park-native-anchor-mismatch" then
 local oldM,oldW,r,layer=parked();if variant=="stock" then local x=r.start[3];r.start[3]=x+10;WorldMapFrame:Show();advance(.3);hiddenWorld(oldM);r.start[3]=x;advance(.4);pair();miniOld(oldM)else reopen()end
elseif attack=="park-native-layer-foreign-parent" then
 local oldM,oldW,r,layer=parked();if variant=="stock" then local oldParent=layer.parent;local foreign=obj(WorldMapFrame);layer.parent=foreign;WorldMapFrame:Show();advance(.3);assert(not layer:IsShown());miniOld(oldM);layer.parent=oldParent;advance(.4);pair();miniOld(oldM)else reopen()end
elseif attack=="park-positive-other-chart" then
 local oldM,oldW,r,layer=parked();if variant=="stock" then mapID=1412;WorldMapFrame:Show();WorldMapFrame:OnMapChanged();advance(.3);hiddenWorld(oldM);mapID=1411;WorldMapFrame:OnMapChanged();advance(.4);pair()else reopen()end
elseif attack=="park-native-canvas-recreated" then
 local oldM,oldW,r,layer=parked();if variant=="stock" then local oldHost=activeCanvas;local fresh=obj(port);port.Child=fresh;stock=fresh;activeCanvas=fresh;WorldMapFrame:Show();WorldMapFrame:OnMapChanged();advance(.3);pair();miniOld(oldM);assert(not layer:IsShown());nativeTarget=true;credits();for i=1,40 do advance(.12);if seen(activeCanvas)>0 and seen(Minimap)>0 then break end end;pair();assert(not (layer.parent==activeCanvas and layer:IsShown()),"old parked layer transferred to new native canvas")else reopen()end
elseif attack=="park-reentrant-other-owner-on-reveal" then
 local oldM,oldW,r,layer=parked();if variant=="stock" then layer:HookScript("OnShow",function()AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end);WorldMapFrame:Show();advance(.3);retired();assert(AT.GetQuestNavigationID()==alt)else reopen()end
elseif attack=="coexist-actual-herb-quest-motion" then
 pulse(5);assert(herbs(activeCanvas)>0 and herbs(Minimap)>0)
 prime();for i=1,100 do at(1,(i%80)/100);progress=20+math.min(i,60);nativeTarget=i%4~=0;nativeFacing=i*.04;credits();dispatch("QUEST_LOG_UPDATE");if i%17==0 then WorldMapFrame:OnMapChanged() end;advance(.12);pair();assert(herbs(activeCanvas)>0)end
 assert(blankTransitions==0);currentPathStable()
elseif attack=="coexist-toggle-during-private-gap" then
 multiGap();assert(herbs(activeCanvas)>0)
 for i=1,20 do AT.db.gathererRouteOverlays=false;AT.RefreshGathererRouteOverlays();pair();assert(herbs(activeCanvas)==0);AT.db.gathererRouteOverlays=true;AT.RefreshGathererRouteOverlays();pair();assert(herbs(activeCanvas)>0);advance(.12)end
 assert(AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="coexist-world-close-open" then
 multiGap();validateTransition=nil
 for i=1,12 do WorldMapFrame:Hide();advance(.3);assert(seen(Minimap)>0 and herbs(activeCanvas)==0);WorldMapFrame:Show();advance(.3);pair();assert(herbs(activeCanvas)>0)end
elseif attack=="coexist-world-art-level-change" then
 prime();for i=1,30 do art=120+i;progress=20+i;nativeTarget=i%5~=0;nativeFacing=i*.1;credits();WorldMapFrame:OnMapChanged();advance(.24);pair();assert(herbs(activeCanvas)>0)end
 assert(AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="coexist-native-herb-only-write-refusal" then
 prime();local h=activeCanvas.h;activeCanvas.h=h+22;herbRefuse=true;advance(.24);pair();assert(herbs(activeCanvas)==0,"herbal-only failed write did not hide invalid overlay")
 herbRefuse=false;advance(.3);pair();assert(herbs(activeCanvas)>0,"herb layout did not recover")
 assert(AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="coexist-external-herb-bank-hide" then
 prime();local n,f=herbs(activeCanvas);assert(n>0 and f);f:Hide();assert(herbs(activeCanvas)==0);pair();advance(.24);pair();assert(herbs(activeCanvas)>0)
elseif attack=="coexist-rotating-zoom-native" then
 prime();for i=1,75 do nativeRadius=i%2==0 and 150 or 180;nativeFacing=i*.08;at(1,(i%70)/100);progress=20+i;nativeTarget=i%5~=0;credits();advance(.12);pair();assert(herbs(activeCanvas)>0)end
 assert(blankTransitions==0 and AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="new-positive-recovery-without-event" then
 multiGap();local work=reqWalk;nativeTarget=true;advance(.12);pair();currentPathStable()
 assert(reqWalk==work and AT.GetQuestNavigationID()==nil and AT.GetQuestRouteStatus()=="loading")
 for i=1,25 do advance(.12);pair();currentPathStable()end
 assert(AT.GetQuestNavigationID()==qid and AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="new-recovered-positive-different-marker" then
 multiGap();local pt=initial.waypoints[11];goal={map=1411,x=pt.x,y=pt.y};nativeTarget=true;retired()
 assert(not (AT.lastSnapshot and AT.lastSnapshot.path==initial and AT.GetQuestRouteStatus()=="routed"))
elseif attack=="new-recovered-same-marker-counter-reset" then
 multiGap();nativeTarget=true;progress=1;retired()
elseif attack=="new-recovered-same-marker-identity-change" then
 multiGap();nativeTarget=true;objectiveID=79991;retired()
elseif attack=="new-marker-provider-error-during-gap" then
 multiGap();markerMode="error";credits();retired()
elseif attack=="new-marker-opaque-during-gap" then
 multiGap();markerMode="opaque";credits();retired()
elseif attack=="new-taxi-during-private-gap" then
 multiGap();validateTransition=nil;local work=reqWalk;taxi=true;dispatch("PLAYER_CONTROL_LOST");for i=1,70 do progress=20+i;credits();advance(.12)end
 assert(reqWalk==work and seen(Minimap)==0 and seen(activeCanvas)==0)
elseif attack=="new-recovery-event-rotating-canvas" then
 multiGap();nativeTarget=true;credits();dispatch("QUEST_LOG_UPDATE")
 for i=1,60 do nativeFacing=i*.08;at(1,(i%60)/100);if i%5==0 then WorldMapFrame:OnMapChanged() end;advance(.12);pair();currentPathStable()end
 assert(AT.GetQuestNavigationID()==qid and AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="multi-stationary-long-distance-marker-gap" then
 altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);prime();nativeTarget=false
 local work=reqWalk
 for i=1,160 do if i%9==0 then credits();dispatch("QUEST_LOG_UPDATE")end;advance(.12);pair();currentPathStable()end
 local status,_,detail=AT.GetQuestRouteStatus();assert(status=="loading" and detail:find("distance: unavailable",1,true) and reqWalk==work)
 nativeTarget=true;credits();pulse(6);pair();assert(AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="multi-intermittent-credit-marker-distance" then
 altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);prime()
 for i=1,75 do at(1,(i%70)/100);progress=20+i;nativeTarget=i%5~=0;nativeFacing=i*.02;credits();dispatch("QUEST_LOG_UPDATE");step();currentPathStable()end
 nativeTarget=true;credits();pulse(8);pair();assert(AT.GetRouteDiagnosticWalkingState()==oldJob and blankTransitions==0)
elseif attack=="multi-actual-nearer-rank-switch" then
 multiGap();nativeTarget=true;local point=initial.waypoints[4];other.x,other.y=point.x,point.y;credits();dispatch("QUEST_LOG_UPDATE")
 for i=1,80 do advance(.12);if AT.GetQuestNavigationID()==alt then break end end
 assert(AT.GetQuestNavigationID()==alt and stockSelected==alt,"positive nearer alternate not selected")
 retired()
elseif attack=="multi-explicit-native-other-selection" then
 multiGap();AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED");AT.RefreshQuestRoute();retired()
 assert(AT.GetQuestNavigationID()==alt,"explicit native owner was overridden")
elseif attack=="multi-owner-abandoned" then
 multiGap();held=false;dispatch("QUEST_REMOVED",qid);dispatch("QUEST_LOG_UPDATE");retired()
elseif attack=="multi-owner-complete" then
 multiGap();ready=true;dispatch("QUEST_LOG_UPDATE");credits();retired()
elseif attack=="multi-owner-failed" then
 multiGap();oldFailed=true;dispatch("QUEST_LOG_UPDATE");credits();retired()
elseif attack=="multi-real-corridor-boundary" then
 multiGap();local a,b,c,d=boundary();x,y=a,b;credits();pulse(8);pair();assert(AT.GetRouteDiagnosticWalkingState()==oldJob)
 x,y=c,d;credits();retired();assert(seen(Minimap)==0 and seen(activeCanvas)==0 or AT.GetQuestNavigationID()==alt)
elseif attack=="multi-native-floor-conflict" then
 multiGap();floorOffset=9;credits();retired()
elseif attack=="multi-native-map-conflict" then
 multiGap();actualChart=1412;dispatch("PLAYER_MAP_CHANGED",1411,1412);retired();assert(seen(Minimap)==0 and seen(activeCanvas)==0)
elseif attack=="multi-reentrant-native-owner" then
 multiGap();reentrantMarker=function()AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end
 progress=22;credits();retired();assert(AT.GetQuestNavigationID()==alt,"normal reentrant new stock owner lost")
elseif attack=="auto-multiple-native-marker-gap-credit" then
 altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();assert(AT.GetQuestNavigationID()==qid)
 prime();nativeTarget=false
 for i=1,100 do at(1,(i%70)/100);progress=20+math.min(i,60);nativeFacing=i*.04;credits();dispatch("QUEST_LOG_UPDATE");advance(.12);if seen(Minimap)==0 or seen(activeCanvas)==0 then print("diagnostic",i,AT.GetQuestNavigationID(),AT.GetWalkingNavigationID(),AT.GetQuestRouteStatus(),AT.GetRouteDiagnosticWalkingState(),seen(Minimap),seen(activeCanvas),stockSelected)end;pair("multiple actual quests, prolonged marker gap blank "..i);currentPathStable()end
 assert(AT.GetRouteDiagnosticWalkingState()==oldJob)
 nativeTarget=true;credits();pulse(6);pair();assert(AT.GetQuestNavigationID()==qid)
elseif attack=="auto-native-credit-progress" then
 for i=1,80 do at(1,(i%70)/100);progress=i;nativeFacing=i*.04;dispatch("QUEST_LOG_UPDATE");credits();step("actual automatic credit movement blank "..i);currentPathStable()end
 assert(AT.GetRouteDiagnosticWalkingState()==oldJob and blankTransitions==0)
elseif attack=="auto-native-marker-gap-credit" then
 for i=1,70 do at(1,(i%65)/100);progress=i;nativeTarget=i%4~=0;nativeFacing=i*.05;dispatch("QUEST_LOG_UPDATE");credits();step("automatic native marker gap credit blank "..i);currentPathStable()end
 nativeTarget=true;credits();pulse(5);pair();assert(AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="auto-native-long-marker-gap-credit" then
 prime();nativeTarget=false;for i=1,120 do at(1,(i%65)/100);progress=20+math.min(i,60);credits();step("automatic native prolonged marker gap blank "..i);currentPathStable()end
 nativeTarget=true;credits();pulse(6);pair();assert(AT.GetRouteDiagnosticWalkingState()==oldJob)
elseif attack=="auto-native-positive-credit-target-change" then
 for i=1,15 do at(1,i/100);progress=i;step()end
 local waypoint=initial.waypoints[11];goal={map=1411,x=waypoint.x,y=waypoint.y};phase=2;progress=100;credits();dispatch("QUEST_LOG_UPDATE")
 for i=1,100 do if AT.lastSnapshot and AT.lastSnapshot.path and AT.lastSnapshot.path~=initial then break end;step("automatic positive new target blank while pending")end
 pair();assert(AT.lastSnapshot.path~=initial and AT.lastSnapshot.selected.x==goal.x)
elseif attack=="auto-native-taxi-credit-events" then
 validateTransition=nil;local calls=reqWalk;taxi=true;dispatch("PLAYER_CONTROL_LOST");for i=1,40 do progress=i;credits();dispatch("QUEST_LOG_UPDATE");advance(.12)end
 assert(reqWalk==calls and seen(Minimap)==0 and seen(activeCanvas)==0,"actual automatic credit events invoked walking while taxi")
else error("unknown auto27")end
print("PASS REAL AUTO27",variant,attack,reqWalk,reqReplan,AT.GetRouteDiagnosticWalkingState())
