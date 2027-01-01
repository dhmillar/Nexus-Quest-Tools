-- Real Route.lua refresh and WorldRoute.lua plus a public-native frame/
-- coordinate adapter; includes actual packaged terrain solves. No live client.
local root,variant,terrain,candidate,attack=...;root=root or "."
local AT={db={enabled=true,showQuestRoute=true,gathererRouteOverlays=false},char={}}
local check=function(b,msg) assert(b,msg) end
local frames,lines,drawWrites,hidden={}, {},0,0
local transitionLog={}
local stock,own,activeCanvas,refuseWorld,validateTransition,refuseViewport,failMode;local herbRefuse=false;local refuseParkedLayer;local miniRetireSet,miniRetireRefuse,miniRetireHook,draftShowHook=nil,false,nil,nil;local retireFaults,draftFaults=0,0;local miniMoveRefuse,miniMoveHook,miniMoveFrame,miniMoveTarget=nil,nil,nil,nil;local unknownGeometry={};local watchedForeignLayer,foreignParent,foreignWrites,newForeignHost,newForeignLayer=nil,nil,0,nil,nil;local revealHookHost,revealHook,revealLayer=nil,nil,nil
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
 self.shown=true;if changed then mark("show",self);if draftShowHook and self.line and not self.nqtHerbThickness and self.parent and self.parent.parent==Minimap then local g=draftShowHook;draftShowHook=nil;draftFaults=draftFaults+1;g(self)end;if self.scripts.OnShow then self.scripts.OnShow(self)end end end
 function f:Hide()if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;local changed=self.shown;if changed and miniRetireRefuse and miniRetireSet and miniRetireSet[self]then retireFaults=retireFaults+1;return end;self.shown=false;if changed then if miniRetireHook and miniRetireSet and miniRetireSet[self]then local g=miniRetireHook;miniRetireHook=nil;g(self)end;hidden=hidden+1;mark("hide",self);if self.scripts.OnHide then self.scripts.OnHide(self)end end end
 function f:SetAlpha(a)if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;self.alpha=a end
 function f:SetScript(k,fn)self.scripts[k]=fn end
 function f:SetText(v)self.text=v end;function f:GetText() return self.text or "" end
 function f:SetTextColor(...)self.textColor={...}end
 function f:GetTextColor()return unpack(self.textColor or {1,1,1,1})end
 function f:SetColorTexture(...)self.color={...}end
 function f:SetTexture(s)self.texture=s;return true end;function f:GetTexture()return self.texture end;function f:GetTextureFilePath()return self.texture end
 function f:SetVertexColor(...)if stalePinDraft==self then stalePinWrites=(stalePinWrites or 0)+1 end;if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;self.tint={...}end;function f:GetVertexColor()return unpack(self.tint or {1,1,1,1})end
 function f:SetThickness(t)if stalePinDraft==self then stalePinWrites=(stalePinWrites or 0)+1 end;if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;self.thickness=t end;function f:GetThickness()return self.thickness or 1 end
 function f:SetStartPoint(a,p,x,y)if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;self.start={a,p,x,y};drawWrites=drawWrites+1;if pinAnyAnchorHook then pinAnyAnchorHook(self)end end
 function f:SetEndPoint(a,p,x,y)if stalePinDraft==self then stalePinWrites=(stalePinWrites or 0)+1 end;if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;if herbRefuse and self.nqtHerbThickness and self.parent.parent==activeCanvas then error("native herb-only anchor refusal")end;if refuseWorld and self.line and self.parent and self.parent.parent==activeCanvas and not self.shown then faults=faults+1;error("refused native world write") end;self.finish={a,p,x,y};drawWrites=drawWrites+1 end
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
 GetBestMapForUnit=function()reads.map=reads.map+1;if receipt106Tap then receipt106Tap("best")end;return actualChart end,
 GetWorldPosFromMapPos=function(id,p)local x,y=p:GetXY();return 1,CreateVector2D(x*1000,y*1000)end,
 GetMapPosFromWorldPos=function(_,p,id)local x,y=p:GetXY();return id,CreateVector2D(x/1000,y/1000)end}
function IsInInstance()return false,"none" end
nativeCombat=false;nativeCombatGap=false;inverseGap=false;opaqueNew=false;errorNew=false;tripleHitConflict=false;tripleHitOpaque=false;function InCombatLockdown()return nativeCombat end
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
C_Map.GetPlayerMapPosition=function(id)reads.position=reads.position+1;if receipt106Tap then receipt106Tap("scoped")end;if nativeCombatGap then if opaqueNew or attack=="combat89-opaque" then return unknownGeometry elseif errorNew or attack=="combat89-error" then error("native scoped position unavailable")end;return nil end;return id==1411 and CreateVector2D(x,y)end
C_Map.GetMapWorldSize=function()return 1000,1000 end
placedPin=nil
C_Map.HasUserWaypoint=function()return placedPin~=nil end
C_Map.GetUserWaypoint=function()if receipt106Tap then receipt106Tap("pin")end;return placedPin end
local nativeTarget=true;local selectedNative=true;local nativeGlobal=true;local watches=1;local ready=false;local held=true;local selectedReading=nil;local progress=0;local phase=1;local objectiveID=70001;local secondProgress=0;local reverseObjectives=false;local objectiveKind=attack=="credit-collection-text-changes" and "item" or "monster"
C_QuestLog={IsOnQuest=function(q)return q==qid and held end,ReadyForTurnIn=function()return ready end,IsComplete=function()return ready end,GetQuestObjectives=function()local rows={{text=objectiveKind=="item" and ("Collected items: "..progress.."/100") or "Quest objective A",type=objectiveKind,objectiveID=objectiveID,finished=phase==2,numFulfilled=phase==2 and 100 or progress,numRequired=100},{text="Quest objective B",type="monster",objectiveID=70002,finished=false,numFulfilled=secondProgress,numRequired=100}};if reverseObjectives then rows[1],rows[2]=rows[2],rows[1]end;return rows end,GetNextWaypointForMap=function(q,map)if nativeTarget then return goal.x,goal.y end end,GetNextWaypoint=function()if nativeTarget and nativeGlobal then return goal.map,goal.x,goal.y end end,GetNumQuestWatches=function()return watches end,GetQuestIDForQuestWatchIndex=function()return qid end,GetQuestWatchType=function()return 1 end,GetQuestsOnMap=function()if nativeTarget then return {{questID=qid,x=goal.x,y=goal.y,isQuestStart=false,inProgress=true}}end;return {} end}
C_SuperTrack={GetSuperTrackedQuestID=function()if selectedReading=="error" then error("native selection unavailable")elseif selectedReading then return selectedReading end;if selectedNative then return qid end end,IsSuperTrackingUserWaypoint=function()return false end}
function GetBuildInfo()return "1.60.1","71619" end
function UnitGUID()return "Player-0-123456" end
function UnitFactionGroup()return "Horde" end
function UnitPosition()return x*1000,y*1000,30,1 end
function IsIndoors()return false end;function IsSwimming()return false end;function IsFlying()return false end;function IsFalling()return false end;function UnitOnTaxi()if taxi=="error" then error("native taxi read unavailable") end;return taxi end;function UnitInVehicle()return false end;function UnitIsDeadOrGhost()return false end
local nativeRadius=attack=="mini-private-projection-reveal-refusal" and 85 or 150;local nativeFacing=0
local nativeRotate=true;function GetCVarBool(n)return n=="rotateMinimap" and nativeRotate end
function GetPlayerFacing()return nativeFacing end
local nativeShape="SQUARE"
function GetMinimapShape()return nativeShape end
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
 C_Map.GetMapPosFromWorldPos=function(w,p,id)local a,b=p:GetXY();if inverseGap then if attack=="combat89-inverse-nil" then return nil elseif attack=="combat89-inverse-map" then return 1412,CreateVector2D(uv(a,b)) elseif attack=="combat89-inverse-offset" then local u,v=uv(a,b);return id or 1411,CreateVector2D(u+.01,v) elseif attack=="combat89-inverse-secret" then return unknownGeometry,unknownGeometry elseif attack=="combat89-inverse-secret-coordinate" then return id or 1411,{GetXY=function()return unknownGeometry,unknownGeometry end} elseif attack=="combat89-inverse-zero" then return id or 1411,CreateVector2D(0,0) end end;return id or 1411,CreateVector2D(uv(a,b))end
 C_Map.GetMapInfo=function(id)return {mapID=id,mapType=id==1411 and 3 or 2,parentMapID=id==1411 and 1414 or 947}end
 C_Map.GetMapWorldSize=function()return hiY-loY,hiX-loX end
 C_Map.GetMapInfoAtPosition=function()if receipt106Tap then receipt106Tap("hit")end;if tripleHitConflict then return {mapID=1412,mapType=3,parentMapID=1414} elseif tripleHitOpaque then return unknownGeometry end;return {mapID=1411,mapType=3,parentMapID=1414}end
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
local altActive=false;local altMarkerGap=false
local alt=qid+1
local other={map=1411,x=goal.x+.02,y=goal.y+.02}
C_QuestLog.GetNumQuestLogEntries=function()local n=altActive and 2 or 1;return n,n end
local oldInfo=C_QuestLog.GetInfo;C_QuestLog.GetInfo=function(i)if i==2 and altActive then return {questID=alt,title="Alternate quest",isHeader=false}end;return oldInfo(i)end
local oldHeld=C_QuestLog.IsOnQuest;C_QuestLog.IsOnQuest=function(q)return q==alt and altActive or oldHeld(q)end
local oldReady=C_QuestLog.ReadyForTurnIn;C_QuestLog.ReadyForTurnIn=function(q)if q==alt then return false end;return oldReady(q)end
local oldComplete=C_QuestLog.IsComplete;C_QuestLog.IsComplete=function(q)if q==alt then return false end;return oldComplete(q)end
local oldMap=C_QuestLog.GetNextWaypointForMap
C_QuestLog.GetNextWaypointForMap=function(q,map)if q==qid and reentrantMarker then local f=reentrantMarker;reentrantMarker=nil;f()end;if q==qid and markerMode=="error" then error("native marker unavailable") elseif q==qid and markerMode=="opaque" then return markerSecret,markerSecret end;if q==alt and altActive then if altMarkerGap then return nil end;return other.x,other.y end;return oldMap(q,map)end
local oldGlobal=C_QuestLog.GetNextWaypoint
C_QuestLog.GetNextWaypoint=function(q)if q==alt and altActive then if altMarkerGap then return nil end;return other.map,other.x,other.y end;return oldGlobal(q)end
C_QuestLog.GetQuestsOnMap=function()local t={};if altActive and not altMarkerGap then t[#t+1]={questID=alt,x=other.x,y=other.y,isQuestStart=false,inProgress=true}end;if nativeTarget then t[#t+1]={questID=qid,x=goal.x,y=goal.y,isQuestStart=false,inProgress=true}end;return t end
C_QuestLog.GetDistanceSqToQuest=function(q)if q==alt and altActive then if altMarkerGap then return nil end;return ((other.x-x)*5287.5)^2+((other.y-y)*3525)^2,true elseif q==qid and nativeTarget then return ((goal.x-x)*5287.5)^2+((goal.y-y)*3525)^2,true elseif q==qid and distanceOpaque then return distanceOpaque end end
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
if attack=="switch74-cold-closed" or attack=="switch77-cold-reopen" then WorldMapFrame:Hide()end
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
if attack=="switch74-cold-closed" or attack=="switch77-cold-reopen" then assert(m>0 and w==0) elseif attack~="cold" then assert(m>0 and w>0,"fixture must have actual mini/world route before motion") else assert(m==0 and w==0 and reads.walk==0 and reads.render==0,"cold taxi boot calculated or painted a route") end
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
 local angle=nativeRotate and nativeFacing or 0;local X,Y=(dx*math.cos(angle)+dy*math.sin(angle))*scale,(-dx*math.sin(angle)+dy*math.cos(angle))*scale
 local best=math.huge
 for _,l in ipairs(lines)do if l.line and not l.nqtHerbThickness and l.parent and l.parent.parent==new and l:IsVisible() and l.finish then
  local _,p,a,b=l:GetEndPoint();assert(p==l.parent);best=math.min(best,(a-X)^2+(b-Y)^2)
 end end
 assert(best<1e-8,"actual native mini endpoint not projected to exact replacement camera; pixel delta "..math.sqrt(best))
end
local function miniRecover(old,new,work)
 for i=1,35 do advance(.12);if seen(new)>0 and seen(old)==0 then break end end
 pair();assert(seen(old)==0 and AT.GetRouteDiagnosticWalkingState()==oldJob and AT.GetQuestNavigationID()==nil and AT.GetQuestRouteStatus()=="loading" and reqWalk==work,"mini recovery old/new="..seen(old).."/"..seen(new).." job="..tostring(AT.GetRouteDiagnosticWalkingState()).." expected="..oldJob.." nav="..tostring((AT.GetQuestNavigationID())).." status="..AT.GetQuestRouteStatus().." work="..reqWalk.."/"..work)
end

local function turnOffHerb()AT.db.gathererRouteOverlays=false;AT.RefreshGathererRouteOverlays()end
local function questAlloc()local n=0;for _,r in ipairs(lines)do if r.line and not r.nqtHerbThickness then n=n+1 end end;return n end
local function privateCurrent(work)
 pair();assert(AT.GetQuestRouteStatus()=="loading" and AT.GetQuestNavigationID()==nil and AT.GetRouteDiagnosticWalkingState()==oldJob and reqWalk==work)
end
local function actualBodies(parent)
 local n,good=0,0
 for _,r in ipairs(lines)do if r.line and not r.nqtHerbThickness and r.parent and r.parent.parent==parent and r.nqtShown then
   n=n+1;local _,_,_,a=r:GetVertexColor();local expected=parent==Minimap and 1.65 or r.nqtScale and 1.65/r.nqtScale
   if r:IsVisible() and r:GetEffectiveAlpha()>0 and r:GetEffectiveScale()>0 and type(a)=="number" and a>0
      and expected and math.abs(r:GetThickness()-expected)<.001 then good=good+1 end
 end end
 assert(n>0 and n==good,"actual own native bodies not all visible/opaque-free: "..good.."/"..n)
 return n
end
local function settledMini()
 local old,oldM,oldW,art,work=privateMiniStart();turnOffHerb()
 local new=newMini(220,200);nativeRadius=180;nativeFacing=.3;Minimap=new;miniRecover(old,new,work);miniEndpoint(new)
 return new,oldW,art,work
end
local function privateDifferentChart()
 local new,oldW,oldArt,work=settledMini();validateTransition=nil
 mapID=1412;WorldMapFrame:OnMapChanged();advance(.48)
 assert(seen(activeCanvas)==0 and seen(new)>0 and AT.GetQuestNavigationID()==nil)
 return new,oldW,oldArt,work
end
local function savedMiniAnchors(host)
 local points={}
 for r in pairs(oldSet(host))do local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();points[r]={a,b,c,d}end
 return points
end
local function unchangedMiniAnchors(host,points)
 for r,p in pairs(points)do local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();assert(r:IsVisible() and a==p[1] and b==p[2] and c==p[3] and d==p[4],"unproved world view authorized a new mini camera")end
 assert(seen(host)>0)
end


if attack:find("^selected101%-") then
 turnOffHerb();validateTransition=nil
 AT.db.autoFocus=false;dispatch("QUEST_LOG_UPDATE");pulse(20);stockSelected=qid;dispatch("SUPER_TRACKING_CHANGED");pulse(20);pair()
 local q,source=AT.GetQuestNavigationID();assert(q==qid and source=="selected")
 local old=AT.GetRouteDiagnosticWalkingState()
 if attack=="selected101-missing-marker" then nativeTarget=false;credits();pulse(4);pair()end
 nativeCombatGap=true;inverseGap=true;actualChart=nil;dispatch("PLAYER_MAP_CHANGED")
 local bM,bW,firstM=0,0,nil
 for i=1,120 do
  if attack=="selected101-stationary" then at(1,.12)else local edge=math.min(6,math.floor((i-1)/20)+1);at(edge,((i-1)%20)/20)end
  advance(.12)
  if seen(Minimap)==0 then bM=bM+1;firstM=firstM or i end
  if seen(activeCanvas)==0 then bW=bW+1 end
 end
 assert(bM==0 and bW==0 and AT.GetRouteDiagnosticWalkingState()==old and AT.GetQuestNavigationID()==qid)
 print("SELECTED101",attack,variant,bM,bW,firstM,old,AT.GetRouteDiagnosticWalkingState(),stockSelected,AT.GetQuestNavigationID(),AT.GetQuestRouteStatus())
 actualChart=1411;nativeCombatGap=false;nativeTarget=true;dispatch("PLAYER_MAP_CHANGED");credits();pulse(20);pair()
elseif attack:find("^receipt106%-") then
 turnOffHerb();validateTransition=nil;multiGap();nativeCombatGap=true;inverseGap=true;actualChart=nil;dispatch("PLAYER_MAP_CHANGED");pulse(6);pair()
 local old=AT.GetRouteDiagnosticWalkingState();local pt=initial.waypoints[9];placedPin={uiMapID=1411,position=CreateVector2D(pt.x,pt.y)}
 dispatch("USER_WAYPOINT_UPDATED");pulse(3);pair();assert(AT.GetWalkingNavigationID()==-1)
 local before=AT.GetRouteDiagnosticWalkingState();local u,v,w,z=boundary();local hit,n=0,0
 local boundaryKind=attack:find("hit%-") and "hit" or attack:find("scoped%-") and "scoped" or attack:find("best%-") and "best" or "pin"
 fresh107Anchors=savedMiniAnchors(Minimap);fresh107World={}
 for r in pairs(oldSet(activeCanvas))do local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();fresh107World[r]={a,b,c,d}end
 receipt106Tap=function(kind)
  if kind~=boundaryKind then return end
  n=n+1
  if n==(boundaryKind=="pin" and 6 or 2)then receipt106Tap=nil;hit=hit+1
   if attack=="receipt106-fresh107-taxi" then taxi=true;fresh107Taxi=reqWalk;dispatch("PLAYER_CONTROL_LOST")
   elseif attack=="receipt106-fresh107-abandon" then held=false;dispatch("QUEST_LOG_UPDATE")
   elseif attack:find("fresh107%-") and attack:find("same%-repin$") then dispatch("USER_WAYPOINT_UPDATED")
   elseif attack:find("fresh107%-") and attack:find("double%-repin$") then
    local nextP=initial.waypoints[11];placedPin={uiMapID=1411,position=CreateVector2D(nextP.x,nextP.y)};dispatch("USER_WAYPOINT_UPDATED")
    local latest=initial.waypoints[10];placedPin={uiMapID=1411,position=CreateVector2D(latest.x,latest.y)};dispatch("USER_WAYPOINT_UPDATED")
   elseif attack=="receipt106-fresh107-motion-repin" then at(2,.4);local p=initial.waypoints[11];placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")
   elseif attack=="receipt106-body-off" then x,y=w,z
   elseif attack=="receipt106-floor" then floorOffset=20
   elseif attack=="receipt106-chart-hit" then tripleHitConflict=true
   elseif attack=="receipt106-reader" then C_Map.GetMapInfoAtPosition=function()return {mapID=1411,mapType=3,parentMapID=1414}end
   elseif attack=="receipt106-opaque" then placedPin=unknownGeometry
   elseif attack:find("%-move$") then at(2,.4)
   elseif attack:find("%-repin$") then local p=initial.waypoints[11];placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")
   elseif attack:find("%-clear$") then placedPin=nil;dispatch("USER_WAYPOINT_UPDATED")
   elseif attack:find("%-crosschart$") then local p=initial.waypoints[11];placedPin={uiMapID=1412,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")
   elseif attack:find("%-opaque%-scoped$") then opaqueNew=true
   elseif attack:find("%-off$") then x,y=w,z
   end
  end
 end
 local blanks=0
 for i=1,12 do
  advance(.12)
  if seen(Minimap)==0 or seen(activeCanvas)==0 then blanks=blanks+1 end
  if attack:find("fresh107%-") and attack:find("%-repin$") then
   unchangedMiniAnchors(Minimap,fresh107Anchors)
   for r,p in pairs(fresh107World)do local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();assert(r:IsVisible() and a==p[1] and b==p[2] and c==p[3] and d==p[4],"old world ink rewritten during raw native pin gap")end
  end
 end
 assert(hit==1)
 print("RECEIPT106",attack,variant,n,hit,blanks,before,AT.GetRouteDiagnosticWalkingState(),AT.GetQuestRouteStatus(),AT.GetWalkingNavigationID())
 if attack:find("%-move$") or attack:find("%-repin$")then
  assert(blanks==0);actualChart=1411;nativeCombatGap=false;dispatch("PLAYER_MAP_CHANGED");pulse(25);pair();assert(AT.GetQuestRouteStatus()=="routed" and AT.GetWalkingNavigationID()==-1)
  if attack:find("fresh107%-") then local q=assert(AT.lastSnapshot.selected);local u,v=placedPin.position:GetXY();assert(q.map==1411 and math.abs(q.x-u)<.000001 and math.abs(q.y-v)<.000001,"latest positive pin not committed")end
 elseif attack:find("%-clear$")then assert(AT.GetWalkingNavigationID()~=-1 and placedPin==nil)
 else assert(seen(Minimap)==0 and seen(activeCanvas)==0,"positive conflict retained old physical route");if attack=="receipt106-fresh107-taxi" then assert(reqWalk==fresh107Taxi,"taxi requested new walking job")end end
elseif attack:find("^pin101%-") then
 turnOffHerb();validateTransition=nil
 if attack:find("gap") then
  multiGap();nativeCombatGap=true;inverseGap=true
  if attack:find("triple%-gap") then actualChart=nil;dispatch("PLAYER_MAP_CHANGED")end
  pulse(5);pair();assert(AT.GetQuestNavigationID()==nil)
 end
 if attack=="pin101-closed" or attack=="pin101-reopen" or attack:find("gap%-closed") or attack:find("gap%-reopen") then WorldMapFrame:Hide();pulse(2)end
 local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local anchors=savedMiniAnchors(Minimap);local retires,bad=0,0
 if attack=="pin101-quest-pending" then
  altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair()
  local p=initial.waypoints[11];other.x,other.y=p.x,p.y
  AT.db.autoFocus=false;stockSelected=alt;refuseWorld=true;dispatch("SUPER_TRACKING_CHANGED");pulse(3);pair()
  assert(AT.GetWalkingNavigationID()==alt);unchangedMiniAnchors(Minimap,anchors)
 end
 local openAtStart=WorldMapFrame:IsVisible()
 local pt=initial.waypoints[9];placedPin={uiMapID=attack=="pin101-crosschart" and 1412 or 1411,position=CreateVector2D(pt.x,pt.y)}
 if attack~="pin101-new" and attack~="pin101-closed" then refuseWorld=true end
 dispatch("USER_WAYPOINT_UPDATED")
 local negative=attack=="pin101-crosschart"
 local function countNew(set,host)
  local n=0;for r in pairs(oldSet(host))do if not set[r] then n=n+1 end end;return n
 end
 if not negative then validateTransition=function(event,r)
  if event=="hide" and (oldM[r] or oldW[r]) then
   retires=retires+1
   if countNew(oldM,Minimap)==0 or WorldMapFrame:IsVisible() and countNew(oldW,activeCanvas)==0 then bad=bad+1 end
  end
 end end
 if not negative and attack~="pin101-closed" then advance(.12);assert(seen(Minimap)>0)
  if attack=="pin101-reopen" or attack:find("gap%-reopen") then WorldMapFrame:Show() end
  if attack=="pin101-off" or attack:find("gap%-off") then local u,v,w,z=boundary();x,y=w,z;negative=true
  elseif attack=="pin101-floor" or attack:find("gap%-floor") then floorOffset=20;negative=true
  elseif attack:find("gap%-hit") then tripleHitConflict=true;negative=true
  elseif attack:find("gap%-chart%-reader") then C_Map.GetMapInfoAtPosition=function()return {mapID=1411,mapType=3,parentMapID=1414}end;negative=true
  elseif attack=="pin101-abandon" then held=false;dispatch("QUEST_LOG_UPDATE");negative=true
  elseif attack=="pin101-complete" then ready=true;dispatch("QUEST_LOG_UPDATE");negative=true
  elseif attack=="pin101-reader" or attack:find("gap%-pin%-reader") then C_Map.GetUserWaypoint=function()return placedPin end;negative=true
  elseif attack=="pin101-opaque" or attack:find("gap%-opaque") then placedPin=unknownGeometry;negative=true
  elseif attack=="pin101-clear" then placedPin=nil;dispatch("USER_WAYPOINT_UPDATED");negative=true
  elseif attack=="pin101-disable" then AT.db.showQuestRoute=false;AT.RefreshQuestRoute();negative=true
  elseif attack=="pin101-taxi" then taxi=true;dispatch("PLAYER_CONTROL_LOST");negative=true
  elseif attack=="pin101-repin" or attack:find("gap%-repin") then local p=initial.waypoints[11];placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")
  elseif attack:find("draft") then
   pinHookHit=0;pinAnyAnchorHook=function(r)
    if r.line and not r.nqtHerbThickness and r.parent and AT.GetWalkingNavigationID()==-1
     and ((attack:find("minidraft") and r.parent.parent==Minimap and not oldM[r])
      or (attack:find("worlddraft") and r.parent.parent==activeCanvas and not oldW[r])) then
     pinAnyAnchorHook=nil;pinHookHit=pinHookHit+1;stalePinDraft=r;stalePinWrites=0
     local p=initial.waypoints[attack:find("same") and 9 or 11]
     if attack:find("clear") then placedPin=nil
     elseif attack:find("opaque") then placedPin=unknownGeometry
     else placedPin={uiMapID=attack:find("crosschart") and 1412 or 1411,position=CreateVector2D(p.x,p.y)}end
     if attack:find("off")then local u,v,w,z=boundary();x,y=w,z end
     dispatch("USER_WAYPOINT_UPDATED")
     if attack:find("double")then local p=initial.waypoints[10];placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")end
    end
   end
  end
 end
 if negative then validateTransition=nil;pulse(8);local stale=0;for r in pairs(oldM)do if r:IsVisible()then stale=stale+1 end end
  local status=AT.GetQuestRouteStatus()
  local sameOld=pcall(unchangedMiniAnchors,Minimap,anchors)
  local nav=AT.GetWalkingNavigationID()
  print("NEG101",attack,variant,stale,seen(Minimap),seen(activeCanvas),nav,status,sameOld,AT.lastSnapshot and AT.lastSnapshot.path==initial)
  if attack=="pin101-clear" then
   assert(nav==qid and not placedPin and status=="routed")
  elseif attack=="pin101-disable" or attack=="pin101-taxi" or attack=="pin101-crosschart" or attack=="pin101-opaque" or attack=="pin101-floor" or attack:find("gap%-floor") or attack:find("gap%-hit") or attack:find("gap%-chart%-reader") or attack:find("gap%-pin%-reader") or attack:find("gap%-opaque") or attack:find("gap%-off") then
   assert(seen(Minimap)==0 and seen(activeCanvas)==0)
  else
   assert(not sameOld and (status~="routed" or AT.lastSnapshot and AT.lastSnapshot.path~=initial))
  end
 else
  local blanks,stale=0,0
  for i=1,30 do
   if i==6 and attack:find("chart%-first")then actualChart=1411;dispatch("PLAYER_MAP_CHANGED")end
   if i==6 and attack:find("scoped%-first")then nativeCombatGap=false end
   if i==12 then refuseWorld=false;if attack:find("gap")then actualChart=1411;nativeCombatGap=false;dispatch("PLAYER_MAP_CHANGED")end end
   advance(.12);if stalePinDraft then assert(stalePinWrites==0,"obsolete native draft wrote again after pin epoch changed");stalePinDraft=nil end
   if seen(Minimap)==0 or WorldMapFrame:IsVisible() and seen(activeCanvas)==0 and openAtStart then blanks=blanks+1 end
   if AT.GetQuestRouteStatus()~="routed" and not pcall(unchangedMiniAnchors,Minimap,anchors)then stale=stale+1 end
  end
  print("PIN101CHECK",attack,variant,blanks,bad,stale,retires,AT.GetQuestRouteStatus(),AT.GetWalkingNavigationID())
  if attack:find("draft") then assert(pinHookHit==1,"actual native draft setter callback not exercised")end
  if attack:find("draft") and (attack:find("clear") or attack:find("opaque") or attack:find("crosschart") or attack:find("off")) then
   local status=AT.GetQuestRouteStatus()
   if attack:find("clear")then assert(AT.GetWalkingNavigationID()==qid and status=="routed")
   elseif attack:find("opaque") or attack:find("crosschart")then assert(seen(Minimap)==0 and seen(activeCanvas)==0)
   else assert(not pcall(unchangedMiniAnchors,Minimap,anchors) and status=="routed" and AT.GetWalkingNavigationID()==-1)end
  else
   assert(blanks==0 and bad==0 and stale==0 and retires>0 and AT.GetQuestRouteStatus()=="routed" and AT.GetWalkingNavigationID()==-1)
   local q=assert(AT.lastSnapshot and AT.lastSnapshot.selected);local u,v=placedPin.position:GetXY()
   assert(q.map==placedPin.uiMapID and math.abs(q.x-u)<.000001 and math.abs(q.y-v)<.000001,"obsolete pin target published")
  end
 end
elseif attack:find("^combat98%-") or attack:find("^combat91%-") or attack:find("^combat89%-") then
 turnOffHerb();validateTransition=nil;multiGap();turnOffHerb()
 local old=AT.GetRouteDiagnosticWalkingState();local bM,bW,semanticFailures=0,0,0
 local au,av,bu,bv=boundary()
 local isSwitch=attack:find("^combat91%-")~=nil or attack:find("^combat98%-")~=nil;triple=attack:find("^combat98%-")~=nil
 local positive=attack=="combat89-positive" or attack=="combat89-noncombat" or attack=="combat89-repeated-recover" or isSwitch
 local negativeSwitch=isSwitch and (attack:find("^combat91%-negative%-")~=nil or attack:find("^combat98%-negative%-")~=nil)
 local selected=alt;local closed=false;heldMini=nil;heldAnchors=nil;retireErrors=0;pendingDone=false
 local oldInverse=C_Map.GetMapPosFromWorldPos
 for i=1,(positive and 160 or 25) do
  at(1,(i%30)/32)
  if i==5 then
   nativeCombat,nativeCombatGap,inverseGap=attack~="combat89-noncombat",true,true;if triple then actualChart=nil;dispatch("PLAYER_MAP_CHANGED")end
   if attack=="combat89-off-corridor" then x,y=bu,bv end
   if attack=="combat89-positive-complete" then ready=true;dispatch("QUEST_LOG_UPDATE")end
   if attack=="combat89-positive-abandon" then held=false;dispatch("QUEST_LOG_UPDATE")end
   if attack=="combat89-positive-chart" then actualChart=1412;dispatch("PLAYER_MAP_CHANGED")end
   if attack=="combat89-positive-floor" then floorOffset=20 end
   if attack=="combat89-inverse-provider-replaced" then C_Map.GetMapPosFromWorldPos=function(...)return oldInverse(...)end end
   if nativeCombat then dispatch("PLAYER_REGEN_DISABLED")end
  elseif i>5 and attack=="combat89-off-corridor" then x,y=bu,bv end
  if attack=="combat89-repeated-recover" and i%8==0 then nativeCombatGap=not nativeCombatGap end
  if isSwitch and i==81 then
   if not negativeSwitch then
    heldMini=oldSet(Minimap);heldAnchors={}
    for r in pairs(heldMini)do local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();heldAnchors[r]={u,v,x,y}end
    validateTransition=function(e,r)
     if e=="hide" and heldMini[r] and pendingDone then
      local distinct=0
      for _,z in ipairs(lines)do if z.line and not heldMini[z] and z.parent and z.parent.parent==Minimap and z:IsVisible() and z:GetEffectiveAlpha()>0 then distinct=distinct+1 end end
      if distinct==0 or WorldMapFrame:IsVisible() and seen(activeCanvas)==0 then retireErrors=retireErrors+1 end
     end
    end
   end
   local p=initial.waypoints[9];other.x,other.y=p.x,p.y;AT.db.autoFocus=false
   if attack=="combat91-same-id-retarget" or attack=="combat98-same-id-retarget" then
    goal.x,goal.y=p.x,p.y;nativeTarget=true;selected=qid
   end
   if attack=="combat91-same-id-retarget" or attack=="combat98-same-id-retarget" then assert(AT.FocusQuestFromWorldMap(qid))else stockSelected=selected;dispatch("SUPER_TRACKING_CHANGED")end
   if attack=="combat91-world-closed" or attack=="combat98-world-closed" then WorldMapFrame:Hide();closed=true end
   if attack=="combat91-negative-complete" or attack=="combat98-negative-complete" then ready=true;dispatch("QUEST_LOG_UPDATE")end
   if attack=="combat91-negative-abandon" or attack=="combat98-negative-abandon" then held=false;dispatch("QUEST_LOG_UPDATE")end
   if attack=="combat91-negative-off-corridor" or attack=="combat98-negative-off-corridor" then x,y=bu,bv end
   if attack=="combat91-negative-opaque" or attack=="combat98-negative-scoped-opaque" then opaqueNew=true end
   if attack=="combat91-negative-error" or attack=="combat98-negative-scoped-error" then errorNew=true end
   if attack=="combat98-negative-positive-other-chart" then actualChart=1412;dispatch("PLAYER_MAP_CHANGED")end
   if attack=="combat98-negative-opaque-chart" then actualChart=unknownGeometry;dispatch("PLAYER_MAP_CHANGED")end
   if attack=="combat98-negative-hit-conflict" then tripleHitConflict=true end
   if attack=="combat98-negative-hit-opaque" then tripleHitOpaque=true end
  elseif isSwitch and i>81 and i<121 and (attack=="combat91-negative-off-corridor" or attack=="combat98-negative-off-corridor") then x,y=bu,bv
  elseif isSwitch and i==101 and (attack=="combat91-successive-return" or attack=="combat98-successive-return") then
   nativeTarget=true;selected=qid;assert(AT.FocusQuestFromWorldMap(qid))
  elseif isSwitch and i==101 and attack=="combat98-chart-recovery-first" then
   actualChart=1411;dispatch("PLAYER_MAP_CHANGED")
  elseif isSwitch and i==101 and attack=="combat98-scoped-recovery-first" then
   nativeCombatGap=false;dispatch("QUEST_LOG_UPDATE")
  elseif isSwitch and i==121 then
   pendingDone=true;nativeCombat=false;nativeCombatGap=false;opaqueNew,errorNew=false,false
   if triple then actualChart=1411;tripleHitConflict,tripleHitOpaque=false,false;dispatch("PLAYER_MAP_CHANGED")end
   dispatch("PLAYER_REGEN_ENABLED");dispatch("QUEST_LOG_UPDATE")
   if closed then closed=false;WorldMapFrame:Show() end
  end
  advance(.12);local m,w=seen(Minimap),seen(activeCanvas)
  if m==0 then bM=bM+1 end;if not closed and w==0 then bW=bW+1 end
  if heldAnchors and i>=81 and i<121 then
   for r,q in pairs(heldAnchors)do
    local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint()
    assert(r:IsVisible() and u==q[1] and v==q[2] and x==q[3] and y==q[4],"previous visible mini was retired or rewritten during ordinary nil new-owner gap")
   end
  end
  if positive and not (isSwitch and i>=81) then
   local status,_,details,_,distance=AT.GetQuestRouteStatus()
   if AT.GetQuestNavigationID()~=nil or status~="loading" or distance~=nil or not details:find("distance: unavailable",1,true) then semanticFailures=semanticFailures+1 end
  end
 end
 print("COMBAT89",attack,variant,bM,bW,old,AT.GetRouteDiagnosticWalkingState(),semanticFailures,AT.GetQuestNavigationID(),AT.GetQuestRouteStatus())
 if isSwitch then
  assert(semanticFailures==0 and AT.GetQuestNavigationID()==selected,"new native owner did not settle")
  if negativeSwitch then assert(bM>0 and AT.GetRouteDiagnosticWalkingState()~=old,"negative new owner retained stale prior physical buffer")
  else assert(bM==0 and (bW==0 or attack=="combat91-world-closed" or attack=="combat98-world-closed") and seen(activeCanvas)>0 and retireErrors==0,"positive new owner failed held dual-gap continuity")end
 elseif positive then assert(bM==0 and bW==0 and semanticFailures==0 and AT.GetRouteDiagnosticWalkingState()==old,"ordinary exact dual gap failed private display-only continuity")
 else assert(AT.GetRouteDiagnosticWalkingState()~=old,"unproved old dual-gap route retained")end
elseif attack:find("^motion80%-") then

 turnOffHerb();validateTransition=nil
 local private=attack=="motion80-private-layout" or attack=="motion80-private-credit" or attack=="motion80-multi-reorder"
 local endpoint=attack=="motion80-endpoint-pin"
 local hiddenLayout=attack=="motion80-private-layout" or attack=="motion80-hidden-layout" or attack=="motion80-hidden-pan" or attack=="motion80-hidden-scale" or attack=="motion80-hidden-endpoint"
 local sourceSwitch=attack=="motion80-native-source-toggle"
 if private then multiGap();turnOffHerb()end
 local job=AT.GetRouteDiagnosticWalkingState()
 local closed=false;local miniBlank,worldBlank,pinBlank=0,0,0
 local function endpointVisible()
  local found=0
  for _,layer in ipairs(activeCanvas.children)do for _,pin in ipairs(layer.children or {})do
   if pin.textureRegion and type(pin:GetTexture())=="string" and pin:GetTexture():find("LevelGuideQuestCircle",1,true) and pin:IsVisible() and pin:GetEffectiveAlpha()>0 then
    local p,parent,rp,u,v=pin:GetPoint()
    local last=initial.waypoints[#initial.waypoints]
    assert(p=="CENTER" and parent==layer and rp=="TOPLEFT" and math.abs(u/activeCanvas.w-last.x)<.0001 and math.abs(-v/activeCanvas.h-last.y)<.0001,"native endpoint ring misplaced")
    found=found+1
   end
  end end
  return found
 end
 local function worldGeometry()
  local w,h=activeCanvas.w,activeCanvas.h
  local function onPath(u,v)
   local best=math.huge
   for i=1,#initial.waypoints-1 do local a,b=initial.waypoints[i],initial.waypoints[i+1];local dx,dy=b.x-a.x,b.y-a.y;local n=dx*dx+dy*dy;if n>0 then local f=math.max(0,math.min(1,((u-a.x)*dx+(v-a.y)*dy)/n));best=math.min(best,(u-a.x-f*dx)^2+(v-a.y-f*dy)^2)end end
   return best<1e-10
  end
  for _,r in ipairs(lines)do if r.line and not r.nqtHerbThickness and r.parent and r.parent.parent==activeCanvas and r:IsVisible() and r:GetEffectiveAlpha()>0 and r.start and r.finish then
   local A,p,u,v=r:GetStartPoint();local B,q,x,y=r:GetEndPoint()
   assert(A=="TOPLEFT" and B=="TOPLEFT" and p==activeCanvas and q==activeCanvas and onPath(u/w,-v/h) and onPath(x/w,-y/h),"visible world ink uses stale canvas geometry")
  end end
 end
 local showBad=0
 if hiddenLayout and variant=="stock" then validateTransition=function(event,widget)if event=="show" and widget.parent==activeCanvas and not closed then if not pcall(worldGeometry) then showBad=showBad+1;print("NATIVE LAYER SHOW STALE",now,activeCanvas.w,activeCanvas.h)end end end end
 if endpoint then assert(endpointVisible()>0,"initial actual native endpoint pin absent")end
 local function layout(i)
  if variant=="openmap-own" then viewU=.5+(i%5)*.003;viewV=.5+(i%3)*.004;viewZ=1+(i%4)*.025
  else
   activeCanvas.l=attack=="motion80-hidden-pan" and (i%5)*4 or 0;activeCanvas.b=attack=="motion80-hidden-pan" and (i%3)*3 or 0
   activeCanvas.w=1002+(i%3)*20;activeCanvas.h=668+(i%3)*12;port.w=activeCanvas.w;port.h=activeCanvas.h
   if attack=="motion80-hidden-scale" then activeCanvas.scale=1+(i%3)*.04;port.scale=activeCanvas.scale end
  end
  WorldMapFrame:OnMapChanged()
 end
 for i=1,160 do
  local j=(i-1)%80;at(1+math.floor(j/20),(j%20)/20)
  nativeFacing=(i%18)*.4;nativeRadius=i%3==0 and 150 or 180
  if i%5==0 then closed=not closed;if closed then WorldMapFrame:Hide()else WorldMapFrame:Show()end end
  if hiddenLayout and closed and i%2==0 then layout(i)end
  if endpoint then if not closed and i%4==0 then layout(i)end;dispatch("QUEST_POI_UPDATE",qid)end
  if private and i%4==0 then progress=21+math.floor(i/4);if attack=="motion80-multi-reorder" then secondProgress=math.floor(i/4);reverseObjectives=not reverseObjectives end;credits();dispatch("QUEST_LOG_UPDATE")end
  if sourceSwitch and i%12==0 then AT.db.autoFocus=not AT.db.autoFocus;stockSelected=qid;dispatch("SUPER_TRACKING_CHANGED");AT.RefreshQuestRoute() end
  if attack=="motion80-native-shape" then nativeShape=i%3==0 and "ROUND" or "SQUARE" end
  advance(.12);local m,w=seen(Minimap),seen(activeCanvas)
  if m==0 then miniBlank=miniBlank+1 end
  if not closed and w==0 then worldBlank=worldBlank+1 end
  if hiddenLayout and variant=="stock" and not closed and w>0 then worldGeometry()end
  if (endpoint or attack=="motion80-hidden-endpoint") and not closed and endpointVisible()==0 then pinBlank=pinBlank+1 end
  if closed and w>0 then error("hidden native chart claimed visible")end
 end
 print("MOTION80",attack,variant,miniBlank,worldBlank,pinBlank,job,AT.GetRouteDiagnosticWalkingState())
 print("SHOWBAD",showBad);assert(miniBlank==0 and worldBlank==0 and pinBlank==0 and showBad==0,"ordinary moving route/pin blank or stale native layer reveal")
 if not sourceSwitch then assert(AT.GetRouteDiagnosticWalkingState()==job)end
elseif attack=="switch77-cold-reopen" then

 turnOffHerb();validateTransition=nil;altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);assert(seen(Minimap)>0 and seen(activeCanvas)==0)
 local oldM=oldSet(Minimap);local pt=initial.waypoints[9];other.x,other.y=pt.x+.002,pt.y+.003
 AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED");advance(.12);assert(seen(Minimap)>0)
 refuseWorld=true;WorldMapFrame:Show()
 for i=1,10 do advance(.12);assert(seen(Minimap)>0)end
 for r in pairs(oldM)do assert(r:IsVisible())end
 assert(seen(activeCanvas)==0 and faults>0)
 local hides=0
 validateTransition=function(e,r)if e=="hide" and oldM[r] then assert(seen(Minimap)>0 and seen(activeCanvas)>0 and AT.routeInkPair and not AT.routeInkPair.published);hides=hides+1 end end
 refuseWorld=false
 for i=1,80 do advance(.12);if AT.GetQuestRouteStatus()=="routed" and seen(Minimap)>0 and seen(activeCanvas)>0 then break end end
 pair();assert(AT.GetQuestNavigationID()==alt and hides>0)
elseif attack:find("^switch76%-") then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();validateTransition=nil
 local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);local old=next(oldW)
 WorldMapFrame:Hide();advance(.3);assert(seen(Minimap)>0 and seen(activeCanvas)==0)
 local pt=initial.waypoints[9];other.x,other.y=pt.x+.002,pt.y+.003;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED");advance(.12)
 local body=old.autoTrackGlow;local hide=body.Hide;local hit=0;local restore
 body.Hide=function(self,...)
   local ret=hide(self,...)
   if hit==0 then
    hit=1
    if attack=="switch76-drain-foreign" then
      local previous=self.parent;foreignParent=obj(activeCanvas);watchedForeignLayer=self;self.parent=foreignParent;restore=function()self.parent=previous end
    elseif attack=="switch76-drain-opaque" then
      local previous=self.GetParent;self.GetParent=function()return unknownGeometry end;restore=function()self.GetParent=previous end
    elseif attack=="switch76-drain-protected" then
      local previous=self.IsProtected;self.IsProtected=function()return true end;restore=function()self.IsProtected=previous end
    elseif attack=="switch76-drain-close" then WorldMapFrame:Hide()
    else error("unknown")end
   end
   return ret
 end
 WorldMapFrame:Show()
 for i=1,8 do advance(.12);assert(seen(Minimap)>0)end
 assert(hit==1,"actual local hidden drain hook not reached")
 if restore then assert(foreignWrites==0);restore()end
 body.Hide=hide
 if attack=="switch76-drain-close" then
  for i=1,40 do advance(.12);assert(seen(Minimap)>0);if AT.GetQuestRouteStatus()=="routed" then break end end
  WorldMapFrame:Show()
 end
 for i=1,60 do advance(.12);if AT.GetQuestRouteStatus()=="routed" and seen(Minimap)>0 and seen(activeCanvas)>0 then break end end
 print("DRAIN",attack,hit,foreignWrites,seen(Minimap),seen(activeCanvas),AT.GetQuestRouteStatus())
 pair();assert(AT.GetQuestNavigationID()==alt)
elseif attack:find("^switch75%-") then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();validateTransition=nil
 local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas)
 local old=next(oldW);WorldMapFrame:Hide();advance(.3);assert(seen(Minimap)>0 and seen(activeCanvas)==0)
 local pt=initial.waypoints[9];other.x,other.y=pt.x+.002,pt.y+.003;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED");advance(.12)
 local body=attack=="switch75-hidden-glow-refusal" and old.autoTrackGlow or old
 local hide=body.Hide;local faults=0
 if attack~="switch75-reopen-control" then body.Hide=function()faults=faults+1;return false end end
 WorldMapFrame:Show()
 for i=1,8 do advance(.12);assert(seen(Minimap)>0)end
 if attack~="switch75-reopen-control" then assert(faults>0,"actual hidden old region drain not reached")end
 body.Hide=hide
 local hides=0
 validateTransition=function(e,r)if e=="hide" and oldM[r] then
  assert(seen(Minimap)>0 and seen(activeCanvas)>0 and AT.routeInkPair and not AT.routeInkPair.published);hides=hides+1
 end end
 for i=1,60 do advance(.12);if AT.GetQuestRouteStatus()=="routed" and seen(Minimap)>0 and seen(activeCanvas)>0 then break end end
 print("DRAIN",attack,variant,"fault",faults,"seen",seen(Minimap),seen(activeCanvas),"hides",hides)
 pair();assert(AT.GetQuestNavigationID()==alt)
elseif attack:find("^switch74%-") then
 turnOffHerb();validateTransition=nil
 local retarget=attack:find("retarget")~=nil
 local cold=attack=="switch74-cold-closed"
 local closeLater=attack=="switch74-close-during-refusal"
 if retarget then multiGap();turnOffHerb()
 else altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);if not cold then pair()end end
 if not closeLater and not cold then WorldMapFrame:Hide();advance(.3)end
 assert(seen(Minimap)>0 and (closeLater or seen(activeCanvas)==0))
 local oldM=oldSet(Minimap)
 local pt=initial.waypoints[9]
 if retarget then goal={map=1411,x=pt.x+.002,y=pt.y+.003};nativeTarget=true;credits();dispatch("QUEST_LOG_UPDATE")
 else other.x,other.y=pt.x+.002,pt.y+.003;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end
 advance(.12);assert(seen(Minimap)>0)
 if attack=="switch74-reopen-pending" then
  refuseWorld=true;WorldMapFrame:Show()
  for i=1,8 do at(1,i/100);nativeFacing=i*.03;advance(.12);assert(seen(Minimap)>0,"old mini lost while reopened new world refused")end
  for r in pairs(oldM)do assert(r:IsVisible(),"old mini retired without new world acceptance")end
  local hides=0
  validateTransition=function(e,r)if e=="hide" and oldM[r] then
   assert(seen(Minimap)>0 and seen(activeCanvas)>0 and AT.routeInkPair and not AT.routeInkPair.published,"reopened map missing new world at old mini retirement")
   hides=hides+1
  end end
  refuseWorld=false
  for i=1,60 do advance(.12);if AT.GetQuestRouteStatus()=="routed" and seen(Minimap)>0 and seen(activeCanvas)>0 then break end end
  pair();assert(hides>0)
 elseif closeLater then
  refuseWorld=true;for i=1,8 do advance(.12);pair()end
  WorldMapFrame:Hide();advance(.12);assert(seen(Minimap)>0 and seen(activeCanvas)==0)
  for i=1,30 do advance(.12);assert(seen(Minimap)>0);if AT.GetQuestRouteStatus()=="routed" and AT.GetQuestNavigationID()==alt then break end end
  assert(AT.GetQuestRouteStatus()=="routed");refuseWorld=false;WorldMapFrame:Show()
  for i=1,60 do advance(.12);if seen(activeCanvas)>0 then break end end;pair()
 elseif attack=="switch74-closed-marker-gap" then
  altMarkerGap=true;dispatch("QUEST_POI_UPDATE",alt)
  for i=1,12 do advance(.12);assert(seen(Minimap)>0)end
  altMarkerGap=false;dispatch("QUEST_POI_UPDATE",alt)
 elseif attack=="switch74-closed-old-complete" then
  altMarkerGap=true;dispatch("QUEST_POI_UPDATE",alt);advance(.24);assert(seen(Minimap)>0)
  ready=true;dispatch("QUEST_LOG_UPDATE");pulse(5);assert(seen(Minimap)==0,"completed old objective mini remained in closed map")
  ready=false;altMarkerGap=false;dispatch("QUEST_POI_UPDATE",alt)
 elseif attack=="switch74-closed-taxi" then
  altMarkerGap=true;dispatch("QUEST_POI_UPDATE",alt);advance(.24);assert(seen(Minimap)>0)
  local work=reqWalk;taxi=true;dispatch("PLAYER_CONTROL_LOST");pulse(10);assert(seen(Minimap)==0 and reqWalk==work)
  taxi=false;altMarkerGap=false;dispatch("PLAYER_CONTROL_GAINED")
 end
 if attack~="switch74-reopen-pending" and not closeLater then
  for i=1,80 do advance(.12);if AT.GetQuestRouteStatus()=="routed" and seen(Minimap)>0 then break end end
  assert(seen(Minimap)>0 and AT.GetQuestRouteStatus()=="routed")
  WorldMapFrame:Show();for i=1,60 do advance(.12);if seen(activeCanvas)>0 then break end end;pair()
 end
 assert(AT.GetQuestNavigationID()==(retarget and qid or alt))
elseif attack:find("^switch73%-") then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();validateTransition=nil
 WorldMapFrame:Hide();advance(.3);assert(seen(Minimap)>0 and seen(activeCanvas)==0)
 local pt=initial.waypoints[9];other.x,other.y=pt.x,pt.y
 if attack:find("auto")then credits();dispatch("QUEST_LOG_UPDATE")else AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end
 local blanks,first,ready=0,nil,nil
 for i=1,80 do
  at(1,(i%50)/100);nativeFacing=i*.02;advance(.12)
  if seen(Minimap)==0 then blanks=blanks+1;first=first or i end
  local p=AT.lastSnapshot
  if AT.GetQuestNavigationID()==alt and AT.GetQuestRouteStatus()=="routed" and p and p.quest==alt and seen(Minimap)>0 then ready=i;break end
 end
 print("CLOSED-SWITCH",attack,variant,"blank",blanks,"first",first,"ready",ready)
 assert(ready and blanks==0)
 WorldMapFrame:Show();for i=1,60 do advance(.12);if seen(activeCanvas)>0 then break end end;pair()
elseif attack=="retarget72-native-pair-retire" then
 turnOffHerb();multiGap();turnOffHerb()
 local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas)
 local retireM,retireW=0,0
 local function newVisible(host,old)
  local n=0
  for _,l in ipairs(lines)do
   if l.line and not l.nqtHerbThickness and not old[l] and l.parent and l.parent.parent==host and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then n=n+1 end
  end
  return n
 end
 validateTransition=function(e,r)
  if e=="hide" and (oldM[r] or oldW[r]) then
   local t=AT.routeInkPair
   assert(t and t.quest==qid and not t.published and seen(Minimap)>0 and seen(activeCanvas)>0,"old retarget front retired outside actual dual transaction")
   assert(newVisible(Minimap,oldM)>0 and newVisible(activeCanvas,oldW)>0,"old retarget body retired without distinct new visible body on both surfaces")
   if oldM[r]then retireM=retireM+1 end;if oldW[r]then retireW=retireW+1 end
  end
 end
 local pt=initial.waypoints[9];goal={map=1411,x=pt.x+.002,y=pt.y+.003};nativeTarget=true;credits();dispatch("QUEST_LOG_UPDATE")
 for i=1,80 do at(1,(i%50)/100);nativeFacing=i*.03;advance(.12);pair();local p=AT.lastSnapshot
  if AT.GetQuestRouteStatus()=="routed" and p and p.quest==qid and p.selected and p.selected.x==goal.x and p.selected.y==goal.y then break end
 end
 print("RETARGET-RETIRE",retireM,retireW)
 assert(retireM>0 and retireW>0 and AT.GetQuestRouteStatus()=="routed")
elseif attack:find("^retarget71%-") then
 turnOffHerb();multiGap();turnOffHerb()
 local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas)
 local pt=initial.waypoints[9];goal={map=1411,x=pt.x+.002,y=pt.y+.003}
 validateTransition=nil;refuseWorld=true;nativeTarget=true;credits();dispatch("QUEST_LOG_UPDATE")
 for i=1,8 do at(1,i/100);nativeFacing=i*.07;advance(.12);pair("old display vanished before new retarget world acceptance")end
 assert(faults>0 and AT.GetQuestNavigationID()==qid)
 for r in pairs(oldM)do assert(r:IsVisible())end;for r in pairs(oldW)do assert(r:IsVisible())end
 if attack=="retarget71-world-refusal" then
 elseif attack=="retarget71-new-marker-gap" then
  nativeTarget=false;credits();for i=1,12 do advance(.12);pair()end;nativeTarget=true;credits()
 elseif attack=="retarget71-second-target" then
  pt=initial.waypoints[11];goal={map=1411,x=pt.x-.002,y=pt.y+.001};credits();for i=1,12 do advance(.12);pair()end
 elseif attack=="retarget71-completed" then
  ready=true;credits();dispatch("QUEST_LOG_UPDATE");pulse(5)
  for r in pairs(oldW)do assert(not r:IsVisible(),"completed old objective remained as replacement buffer")end
  ready=false;AT.db.autoFocus=false;stockSelected=qid;dispatch("SUPER_TRACKING_CHANGED");credits()
 elseif attack=="retarget71-identity-changed" then
  objectiveID=79991;credits();pulse(5)
  for r in pairs(oldW)do assert(not r:IsVisible(),"old replaced objective identity remained")end
 elseif attack=="retarget71-offcorridor" then
  local _,_,u,v=boundary();x,y=u,v;advance(.48)
  for r in pairs(oldW)do assert(not r:IsVisible(),"off-corridor retarget prior world remained")end
 elseif attack=="retarget71-taxi" then
  local work=reqWalk;taxi=true;dispatch("PLAYER_CONTROL_LOST");pulse(10)
  assert(seen(Minimap)==0 and seen(activeCanvas)==0 and reqWalk==work)
  taxi=false;dispatch("PLAYER_CONTROL_GAINED")
 elseif attack=="retarget71-other-owner" then
  pt=initial.waypoints[11];other.x,other.y=pt.x,pt.y;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED");pulse(4);pair()
 else error("unknown case")end
 refuseWorld=false
 for i=1,100 do advance(.12);if AT.GetQuestRouteStatus()=="routed" and seen(Minimap)>0 and seen(activeCanvas)>0 then break end end
 pair();assert(AT.GetQuestNavigationID()==(attack=="retarget71-other-owner" and alt or qid))
elseif attack:find("^retarget70%-") then
 turnOffHerb();validateTransition=nil
 if attack:find("private") then multiGap();turnOffHerb()end
 local pt=initial.waypoints[9];goal={map=1411,x=pt.x+.002,y=pt.y+.003}
 nativeTarget=true;credits();dispatch("QUEST_LOG_UPDATE")
 local blanks,first,ready=0,nil,nil
 for i=1,150 do
  at(1,(i%50)/100);nativeFacing=i*.02;advance(.12)
  if seen(Minimap)==0 or seen(activeCanvas)==0 then blanks=blanks+1;first=first or i end
  local p=AT.lastSnapshot
  if AT.GetQuestRouteStatus()=="routed" and p and p.quest==qid and p.selected and p.selected.x==goal.x and p.selected.y==goal.y and seen(Minimap)>0 and seen(activeCanvas)>0 then ready=i;break end
 end
 print("RETARGET",attack,variant,blanks,first,ready)
 assert(ready and blanks==0)
elseif attack=="switch69-native-pair-retire" then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair()
 local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas)
 local retireM,retireW=0,0
 local function newVisible(host,old)
  local n=0
  for _,l in ipairs(lines)do
   if l.line and not l.nqtHerbThickness and not old[l] and l.parent and l.parent.parent==host and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then n=n+1 end
  end
  return n
 end
 validateTransition=function(e,r)
  if e=="hide" and (oldM[r] or oldW[r]) then
   local t=AT.routeInkPair
   assert(t and t.quest==alt and not t.published and seen(Minimap)>0 and seen(activeCanvas)>0,"old compatible front retired outside new-owner actual dual transaction")
   assert(newVisible(Minimap,oldM)>0 and newVisible(activeCanvas,oldW)>0,"old body retired without distinct new visible native body on both surfaces")
   if oldM[r]then retireM=retireM+1 end;if oldW[r]then retireW=retireW+1 end
  end
 end
 local pt=initial.waypoints[9];other.x,other.y=pt.x+.002,pt.y+.003
 AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")
 for i=1,80 do at(1,(i%50)/100);nativeFacing=i*.03;advance(.12);pair();if AT.GetQuestNavigationID()==alt and AT.GetQuestRouteStatus()=="routed" and AT.lastSnapshot and AT.lastSnapshot.quest==alt then break end end
 print("RETIRE",retireM,retireW,AT.GetQuestRouteStatus())
 assert(retireM>0 and retireW>0 and AT.GetQuestNavigationID()==alt and AT.GetQuestRouteStatus()=="routed")
elseif attack:find("^switch66%-") then
 turnOffHerb();validateTransition=nil
 local private=attack:find("private")~=nil
 local explicit=attack:find("explicit")~=nil
 if private then multiGap();turnOffHerb()
 else altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair()end
 local pt=initial.waypoints[9];other.x,other.y=pt.x,pt.y
 nativeTarget=true
 if explicit then AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")
 else credits();dispatch("QUEST_LOG_UPDATE")end
 local blank,first,ready=0,nil,nil
 for i=1,150 do
  at(1,(i%50)/100);nativeFacing=i*.02;advance(.12)
  local m,w=seen(Minimap),seen(activeCanvas)
  if m==0 or w==0 then blank=blank+1;first=first or i end
  if AT.GetQuestNavigationID()==alt and AT.lastSnapshot and AT.lastSnapshot.quest==alt and AT.GetQuestRouteStatus()=="routed" and m>0 and w>0 then ready=i;break end
 end
 print("SWITCH",attack,variant,"blank",blank,"first",first,"ready",ready)
 assert(ready and blank==0,"new valid pair did not replace old visible pair")
elseif attack:find("^switch67%-") then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair()
 local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas)
 local formerWorld={}
 for r in pairs(oldW)do local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();formerWorld[r]={a,b,c,d}end
 local function oldWorldRetired()
  for r,points in pairs(formerWorld)do
   if r:IsVisible() then
    local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint()
    assert(a~=points[1] or b~=points[2] or c~=points[3] or d~=points[4],"old obsolete world geometry remained")
    assert(AT.GetQuestRouteStatus()=="routed" and AT.lastSnapshot and AT.lastSnapshot.quest==alt
      and seen(Minimap)>0 and seen(activeCanvas)>0,"old object reused without positive new route pair")
   end
  end
 end
 local oldWrites=0
 for _,pool in ipairs({oldM,oldW})do for r in pairs(pool)do for _,body in ipairs({r,r.autoTrackGlow})do
   for _,name in ipairs({"SetStartPoint","SetEndPoint"})do local fn=body[name];body[name]=function(self,...)if stockSelected==alt then oldWrites=oldWrites+1 end;return fn(self,...)end end
 end end end
 validateTransition=function(e,r)if e=="hide" and (oldM[r] or oldW[r]) then assert(seen(Minimap)>0 and seen(activeCanvas)>0,"retired prior physical half before replacement peer")end end
 local pt=initial.waypoints[9];other.x,other.y=pt.x,pt.y
 nativeTarget=true;refuseWorld=true;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")
 for i=1,8 do at(1,i/100);nativeFacing=i*.04;advance(.12);pair("compatible front vanished before new world acceptance")end
 assert(AT.GetQuestNavigationID()==alt and faults>0,"actual new world paint refusal not reached")
 for r in pairs(oldM)do assert(r:IsVisible(),"old mini retired before valid world")end
 for r in pairs(oldW)do assert(r:IsVisible(),"old world retired before valid mini")end
 if attack=="switch67-world-refusal" then refuseWorld=false
 elseif attack=="switch67-repeat-owner" then
  stockSelected=qid;dispatch("SUPER_TRACKING_CHANGED");pulse(3);pair();stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED");pulse(3);pair();refuseWorld=false
 elseif attack=="switch67-old-completed" then
  validateTransition=nil;ready=true;dispatch("QUEST_LOG_UPDATE");pulse(4)
  oldWorldRetired()
  assert(AT.GetQuestNavigationID()==alt and (not AT.lastSnapshot or AT.lastSnapshot.quest==alt));refuseWorld=false
 elseif attack=="switch67-old-abandoned" then
  validateTransition=nil;held=false;dispatch("QUEST_REMOVED",qid);dispatch("QUEST_LOG_UPDATE");pulse(4)
  oldWorldRetired()
  assert(AT.GetQuestNavigationID()==alt and (not AT.lastSnapshot or AT.lastSnapshot.quest==alt));refuseWorld=false
 elseif attack=="switch67-offcorridor" then
  validateTransition=nil;local _,_,u,v=boundary();x,y=u,v;advance(.48)
  assert(seen(Minimap)==0 and seen(activeCanvas)==0,"off-corridor old pair remained");refuseWorld=false
 elseif attack=="switch67-chart-conflict" then
  validateTransition=nil;mapID=1412;WorldMapFrame:OnMapChanged();advance(.36);assert(seen(activeCanvas)==0,"stale old world geometry on incompatible chart")
  mapID=1411;WorldMapFrame:OnMapChanged();refuseWorld=false
 else error("unknown")end
 for i=1,80 do advance(.12);if AT.GetQuestNavigationID()==alt and AT.GetQuestRouteStatus()=="routed" and seen(Minimap)>0 and seen(activeCanvas)>0 then break end end
 pair();assert(AT.GetQuestNavigationID()==alt and AT.GetQuestRouteStatus()=="routed")
 if attack=="switch67-world-refusal" then assert(oldWrites==0,"old owner geometry mutated instead of display-only")end
elseif attack:find("^switch68%-") then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();validateTransition=nil
 local pt=initial.waypoints[9];other.x,other.y=pt.x,pt.y;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")
 advance(.12);pair()
 if attack=="switch68-viewport-gap" then refuseViewport=true
 elseif attack=="switch68-missing-dimensions" then failMode="canvas-dimensions"
 elseif attack=="switch68-opacity" then activeCanvas.alpha=0
 elseif attack=="switch68-mini-draft-refusal" then draftShowHook=function(r)r.tint={1,1,1,0};r.thickness=0 end
 elseif attack=="switch68-native-marker-gap" then altMarkerGap=true;dispatch("QUEST_POI_UPDATE",alt)
 elseif attack=="switch68-native-marker-change" then pt=initial.waypoints[11];other.x,other.y=pt.x,pt.y;dispatch("QUEST_POI_UPDATE",alt)
 else error("unknown")end
 local blanks=0
 for i=1,10 do at(1,i/100);nativeFacing=.2+i*.03;advance(.12);if seen(Minimap)==0 or seen(activeCanvas)==0 then blanks=blanks+1 end end
 print("POST",attack,variant,blanks,seen(Minimap),seen(activeCanvas),AT.GetQuestRouteStatus())
 if attack~="switch68-opacity" then assert(blanks==0,"compatible prior physical front blinked during new-owner native gap")end
 refuseViewport=nil;failMode=nil;activeCanvas.alpha=1
 if altMarkerGap then altMarkerGap=false;dispatch("QUEST_POI_UPDATE",alt)end
 for i=1,80 do advance(.12);if AT.GetQuestNavigationID()==alt and AT.GetQuestRouteStatus()=="routed" and seen(Minimap)>0 and seen(activeCanvas)>0 then break end end
 pair();assert(AT.GetQuestNavigationID()==alt)
elseif attack=="fresh59-world-double-phase-rollback-refusal" then
 turnOffHerb();local trigger,refused,body=0,0,nil;local deny=true
 for r in pairs(oldSet(activeCanvas))do
  local setter=r.SetStartPoint
  r.SetStartPoint=function(self,point,relative,u,v)
   local t=AT.routeInkPair;local _,_,x,y=self:GetStartPoint()
   if t and t.settling and self==body and deny then refused=refused+1;return false end
   local ret=setter(self,point,relative,u,v)
   if trigger==0 and t and t.moveWorld and not t.published and self:IsVisible() and (u~=x or v~=y) then
    trigger=trigger+1;body=self;failMode="canvas-rectangle"
   end
   return ret
  end
 end
 for i=1,80 do at(1,i%60/100);nativeRadius=180;nativeFacing=.2+i*.03;advance(.12);pair()
  if trigger>0 then break end
 end
 assert(trigger==1 and refused>0,"actual world native old-rollback refusal not exercised")
 failMode=nil;deny=false
 for i=1,30 do at(1,i/100);nativeFacing=.6+i*.02;advance(.12);pair()end
 local _,_,u,v=body:GetStartPoint()
 assert(not body:IsShown() or u==body.nqtX and v==body.nqtY,"retained world body remains physically inconsistent after native rollback refusal")
elseif attack=="fresh59-repeated-local-reshow" then
 local new,oldW,oldArt,work=privateDifferentChart();local layer=next(oldW).parent
 for i=1,8 do layer:Show();nativeFacing=.2+i*.08;at(1,i/30);advance(.48);assert(seen(activeCanvas)==0);miniEndpoint(new)end
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work);exactWorldGeometry()
elseif attack=="fresh59-foreign-reshown-layer-no-write" then
 local new,oldW,oldArt,work=privateDifferentChart();local layer=next(oldW).parent;local prior=layer.parent;local points=savedMiniAnchors(new)
 foreignParent=obj(WorldMapFrame);watchedForeignLayer=layer;layer.parent=foreignParent;layer:Show()
 nativeFacing=.8;at(1,.15);advance(.48);assert(foreignWrites==0);unchangedMiniAnchors(new,points)
 layer.parent=prior;advance(.48);assert(seen(activeCanvas)==0 and foreignWrites==0);miniEndpoint(new)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh59-reshown-layer-hide-refusal" then
 local new,oldW,oldArt,work=privateDifferentChart();local layer=next(oldW).parent;local hide=layer.Hide;local points=savedMiniAnchors(new)
 layer:Show();layer.Hide=function()end
 nativeFacing=.8;at(1,.15);advance(.48);assert(layer:IsShown());unchangedMiniAnchors(new,points)
 layer.Hide=hide;advance(.48);assert(seen(activeCanvas)==0);miniEndpoint(new)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh59-opaque-chart-reshown-layer-no-write" then
 local new,oldW,oldArt,work=privateDifferentChart();local layer=next(oldW).parent;local points=savedMiniAnchors(new)
 mapID=unknownGeometry;WorldMapFrame:OnMapChanged();layer:Show()
 nativeFacing=.8;at(1,.15);advance(.48);assert(layer:IsShown());unchangedMiniAnchors(new,points)
 mapID=1412;WorldMapFrame:OnMapChanged();advance(.48);assert(seen(activeCanvas)==0);miniEndpoint(new)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh59-native-map-reopen-reshows-local-layer" then
 local new,oldW,oldArt,work=privateDifferentChart();local layer=next(oldW).parent
 WorldMapFrame:Hide();advance(.3);assert(seen(new)>0 and seen(activeCanvas)==0)
 WorldMapFrame:HookScript("OnShow",function()layer:Show()end)
 WorldMapFrame:Show();nativeFacing=.8;at(1,.15);advance(.48);assert(seen(activeCanvas)==0);miniEndpoint(new)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work);exactWorldGeometry()
elseif attack=="fresh59-reshown-layer-positive-art" then
 local new,oldW,oldArt,work=settledMini();validateTransition=nil;local layer=next(oldW).parent
 WorldMapFrame.mapArtID=17;WorldMapFrame:OnMapChanged();advance(.48);assert(seen(activeCanvas)==0)
 for i=1,6 do layer:Show();WorldMapFrame.mapArtID=17+i;WorldMapFrame:OnMapChanged();nativeFacing=.2+i*.12;at(1,i/30);advance(.48);assert(seen(activeCanvas)==0);miniEndpoint(new)end
 WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work);exactWorldGeometry()
elseif attack=="fresh58-repeated-compatible-chart-returns" then
 local new,oldW,oldArt,work=settledMini();validateTransition=nil;local allocations=questAlloc()
 for i=1,8 do mapID=1412;WorldMapFrame:OnMapChanged();nativeFacing=.2+i*.08;at(1,i/30);advance(.48);assert(seen(activeCanvas)==0);miniEndpoint(new)
  mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work);exactWorldGeometry()end
 assert(questAlloc()-allocations<40)
elseif attack=="fresh58-incompatible-layout-ordinary-unavailable" then
 local new,oldW,oldArt,work=privateDifferentChart()
 failMode="canvas-dimensions";nativeFacing=.8;at(1,.15);advance(.48);assert(seen(activeCanvas)==0);miniEndpoint(new)
 failMode=nil;mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh58-positive-art-succession" then
 local new,oldW,oldArt,work=settledMini();validateTransition=nil
 for i=1,6 do WorldMapFrame.mapArtID=17+i;WorldMapFrame:OnMapChanged();nativeFacing=.2+i*.12;at(1,i/30);advance(.48);assert(seen(activeCanvas)==0);miniEndpoint(new)end
 WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work);exactWorldGeometry()
elseif attack=="fresh58-incompatible-rotation-and-radius" then
 local new,oldW,oldArt,work=privateDifferentChart();nativeRotate=false;nativeRadius=55;advance(.48);assert(seen(new)>0 and seen(activeCanvas)==0)
 nativeRadius=180;advance(.48);miniEndpoint(new);nativeRotate=true;nativeFacing=.8;advance(.48);miniEndpoint(new)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh58-incompatible-ordinary-objective-credit" then
 local new,oldW,oldArt,work=privateDifferentChart()
 for i=1,35 do nativeFacing=.3+i*.04;at(1,i/100);progress=21+i;credits();advance(.12);assert(seen(activeCanvas)==0 and AT.GetQuestNavigationID()==nil and AT.GetRouteDiagnosticWalkingState()==oldJob);miniEndpoint(new)end
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh58-incompatible-world-hide-refusal-recovery" then
 local new,oldW,oldArt,work=settledMini();validateTransition=nil
 local layer=next(oldW).parent;local hide=layer.Hide;layer.Hide=function()end
 mapID=1412;WorldMapFrame:OnMapChanged();nativeFacing=.8;at(1,.15);advance(.48);assert(seen(new)>0 and layer:IsShown())
 layer.Hide=hide;advance(.48);assert(seen(activeCanvas)==0);miniEndpoint(new)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh58-incompatible-world-own-layer-externally-reshown" then
 local new,oldW,oldArt,work=privateDifferentChart()
 local layer=next(oldW).parent;layer:Show()
 nativeFacing=.8;at(1,.15);advance(.48);assert(seen(activeCanvas)==0,"same-owned parked world layer incorrectly remained visible on positively different chart");miniEndpoint(new)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="different-view-positive-chart-camera" then
 local new,oldW,oldArt,work=privateDifferentChart()
 for i=1,35 do nativeFacing=.3+i*.04;at(1,i/100);advance(.12);assert(seen(activeCanvas)==0 and seen(new)>0 and AT.GetRouteDiagnosticWalkingState()==oldJob);miniEndpoint(new)end
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work);exactWorldGeometry()
elseif attack=="different-view-positive-art-camera" then
 local new,oldW,oldArt,work=settledMini();validateTransition=nil
 WorldMapFrame.mapArtID=17;WorldMapFrame:OnMapChanged();advance(.48);assert(seen(activeCanvas)==0 and seen(new)>0)
 nativeFacing=.8;at(1,.15);advance(.48);assert(seen(activeCanvas)==0 and seen(new)>0);miniEndpoint(new)
 WorldMapFrame.mapArtID=nil;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work);exactWorldGeometry()
elseif attack=="fresh57-incompatible-then-ordinary-unknown" or attack=="fresh57-incompatible-then-opaque" then
 local new,oldW,oldArt,work=privateDifferentChart();local points=savedMiniAnchors(new)
 mapID=attack=="fresh57-incompatible-then-opaque" and unknownGeometry or nil;WorldMapFrame:OnMapChanged()
 nativeFacing=.8;at(1,.15);advance(.48);unchangedMiniAnchors(new,points);assert(seen(activeCanvas)==0)
 mapID=1412;WorldMapFrame:OnMapChanged();advance(.48);miniEndpoint(new)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh57-incompatible-foreign-old-layer" then
 local new,oldW,oldArt,work=privateDifferentChart();local layer=next(oldW).parent;local prior=layer.parent;local points=savedMiniAnchors(new)
 watchedForeignLayer=layer;foreignParent=obj(WorldMapFrame);layer.parent=foreignParent
 nativeFacing=.8;at(1,.15);advance(.48);unchangedMiniAnchors(new,points);assert(foreignWrites==0)
 layer.parent=prior;advance(.48);miniEndpoint(new);assert(foreignWrites==0)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh57-incompatible-new-mini-root" then
 local old,oldW,oldArt,work=privateDifferentChart();local new=newMini(180,195)
 Minimap=new;nativeRadius=180;nativeFacing=.8;advance(.48)
 assert(seen(old)+seen(new)>0 and seen(activeCanvas)==0)
 for i=1,18 do advance(.12);assert(seen(old)+seen(new)>0 and seen(activeCanvas)==0)end
 assert(seen(old)==0 and seen(new)>0);miniEndpoint(new)
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work)
elseif attack=="fresh57-incompatible-other-native-owner" then
 local new,oldW,oldArt,work=privateDifferentChart()
 AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED");retired();assert(AT.GetQuestNavigationID()==alt)
elseif attack=="fresh57-incompatible-stationary-no-write" then
 local new,oldW,oldArt,work=privateDifferentChart();nativeFacing=.8;advance(.48);miniEndpoint(new)
 local writes,hides,allocated=drawWrites,hidden,questAlloc()
 for i=1,160 do advance(.12);assert(seen(activeCanvas)==0 and seen(new)>0)end
 assert(drawWrites==writes and hidden==hides and questAlloc()==allocated,"stationary different world view caused native route churn")
 mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work);exactWorldGeometry()
elseif attack=="fresh53-fast-success-topology" or attack=="fresh53-fast-success-slide" or attack=="fresh53-fast-repeated-refuse-recover" or attack=="fresh53-fast-rollback-owner-event" or attack=="fresh53-fast-private-gap-after-reject" then
 turnOffHerb();local mode=attack
 local function paintedValue()for i=1,80 do local n,v=debug.getupvalue(AT.GetQuestRouteStatus,i);if n=="painted" then return v end end end
 if mode=="fresh53-fast-rollback-owner-event" then altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair()end
 local original=AT.RenderWorldQuestRoute;local prior,stamp,origin,scale,point,ticket,success,refusal,callback=0,0,nil,nil,nil,nil,0,0,0
 local eventDone=false
 AT.RenderWorldQuestRoute=function(state,q,snap,...)
  local t=AT.routeInkPair;local p=paintedValue()
  local want=t and p==prior and (mode=="fresh53-fast-success-slide" or mode=="fresh53-fast-rollback-owner-event") and not t.publish
  want=want or t and p==prior and (mode=="fresh53-fast-success-topology" or mode=="fresh53-fast-private-gap-after-reject") and t.publish
  want=want or t and p==prior and mode=="fresh53-fast-repeated-refuse-recover"
  if want and not ticket and (not eventDone or mode~="fresh53-fast-rollback-owner-event") then
   ticket=t;assert(p.minimapAt==stamp and p.minimapOrigin==origin and p.minimapScale==scale,"metadata moved before actual native world commit")
   local denied=mode=="fresh53-fast-private-gap-after-reject" or mode=="fresh53-fast-rollback-owner-event" or mode=="fresh53-fast-repeated-refuse-recover" and (success+refusal)%2==0
   if denied then failMode="canvas-rectangle" end
   local ret=original(state,q,snap,...);failMode=nil
   assert(p.minimapAt==stamp and p.minimapOrigin==origin,"metadata changed before native pair settled")
   return ret
  end
  return original(state,q,snap,...)
 end
 for i=1,120 do
  prior=paintedValue();stamp=prior and prior.minimapAt or 0;origin=prior and prior.minimapOrigin;scale=prior and prior.minimapScale;ticket=nil;point={}
  for r in pairs(oldSet(Minimap))do
   local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();point[r]={a,b,c,d}
   if mode=="fresh53-fast-rollback-owner-event" and not r.nqtFreshOwnerHook then
    local write=r.SetStartPoint;r.nqtFreshOwnerHook=true
    r.SetStartPoint=function(self,...)
     local t=AT.routeInkPair;local ret=write(self,...)
     if t and t.settling and not eventDone then eventDone=true;callback=callback+1;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED");assert(AT.routeInkPair==t,"rollback lost transaction guard during actual native callback")end
     return ret
    end
   end
  end
  nativeRadius=(mode=="fresh53-fast-success-slide" or mode=="fresh53-fast-rollback-owner-event") and 180 or i%4<=1 and 55 or 180;nativeFacing=.2+i*.03;at(1,i%70/100);advance(.12)
  if ticket then
   if ticket.published then success=success+1;assert(prior.minimapAt>=stamp and prior.minimapAt==now,"accepted fast pair did not bind actual camera clock")
   else
    refusal=refusal+1;assert(prior.minimapAt==stamp and prior.minimapOrigin==origin,"rejected pair advanced prior receipt")
    if not eventDone then for r,p in pairs(point)do local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();assert(r:IsVisible() and a==p[1] and b==p[2] and c==p[3] and d==p[4])end end
   end
   if mode=="fresh53-fast-private-gap-after-reject" and refusal>=1 then
    altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);prime();nativeTarget=false;progress=21;credits();pulse(5);pair();assert(AT.GetQuestNavigationID()==nil);break
   elseif mode=="fresh53-fast-rollback-owner-event" and callback>0 then break
   elseif mode=="fresh53-fast-repeated-refuse-recover" and success>=5 and refusal>=5 then break
   elseif mode:find("fresh53-fast-success",1,true) and success>=8 then break end
  end
  if not eventDone then pair()end
 end
 if mode=="fresh53-fast-rollback-owner-event" then assert(callback==1);retired();assert(AT.GetQuestNavigationID()==alt)
 elseif mode=="fresh53-fast-private-gap-after-reject" then assert(refusal>=1);for i=1,20 do nativeFacing=i*.03;advance(.12);pair()end;nativeRadius=180;advance(.48);miniEndpoint(Minimap)
 elseif mode=="fresh53-fast-repeated-refuse-recover" then assert(success>=5 and refusal>=5)
 else assert(success>=8)end
elseif attack=="fast-metadata-refusal" or attack=="fast-metadata-slide-refusal" then
 turnOffHerb()
 local function paintedValue()
  for i=1,80 do local n,v=debug.getupvalue(AT.GetQuestRouteStatus,i);if n=="painted" then return v end end
 end
 local original=AT.RenderWorldQuestRoute;local old,stamp,origin,scale,prior,hit,point
 AT.RenderWorldQuestRoute=function(state,q,snap,...)
  local t=AT.routeInkPair;local p=paintedValue()
  if t and (attack=="fast-metadata-refusal" and t.publish or attack=="fast-metadata-slide-refusal" and not t.publish) and p==old and not hit then
   -- A real native viewport read is refused during the exact timer's
   -- normal world paint; no fake renderer return, route or path.
   hit=t;failMode="canvas-rectangle";local ret=original(state,q,snap,...);failMode=nil
   return ret
  end
  return original(state,q,snap,...)
 end
 for i=1,80 do
  old=paintedValue();stamp=old and old.minimapAt or 0;origin=old and old.minimapOrigin;scale=old and old.minimapScale;prior=oldSet(Minimap)
  point={};for r in pairs(prior)do local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();point[r]={a,b,c,d}end
  nativeRadius=attack=="fast-metadata-slide-refusal" and 180 or i%4<=1 and 55 or 180;nativeFacing=.2+i*.03;at(1,i%70/100);advance(.12);pair()
  if hit then
   assert(not hit.published,"native actual rectangle refusal must reject pair")
   assert(old.minimapAt==stamp and old.minimapOrigin==origin and old.minimapScale==scale,"failed native world transaction updated prior physical mini receipt")
   for r,p in pairs(point)do local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();assert(r:IsVisible() and a==p[1] and b==p[2] and c==p[3] and d==p[4],"old mini physical body was not restored to prior camera receipt")end
   break
  end
 end
 assert(hit,"exact native fast transaction was not exercised")
 nativeRadius=180
 for i=1,12 do advance(.12);pair()end
 miniEndpoint(Minimap)
elseif attack=="fresh52-closed-world-pending-growth-show" then
 local new,oldW,art,work=settledMini();nativeRadius=55;advance(.48);privateCurrent(work);validateTransition=nil
 WorldMapFrame:Hide();nativeRadius=180;failMode="minimap-reveal";advance(.36);assert(seen(new)>0 and seen(activeCanvas)==0)
 failMode=nil;WorldMapFrame:Show();for i=1,18 do advance(.12);assert(seen(new)>0);if seen(activeCanvas)>0 then break end end
 for i=1,15 do advance(.12);privateCurrent(work)end;miniEndpoint(new);actualBodies(activeCanvas)
elseif attack=="fresh52-native-world-canvas-resize-during-retire" then
 local new,oldW,art,work=settledMini();miniRetireSet=oldSet(new)
 miniRetireHook=function()activeCanvas.w=1280;activeCanvas.h=860;WorldMapFrame:OnMapChanged()end
 nativeRadius=55;nativeFacing=.6;advance(.48);assert(miniRetireHook==nil);privateCurrent(work)
 for i=1,20 do advance(.12);privateCurrent(work)end;exactWorldGeometry()
 nativeRadius=180;advance(.48);privateCurrent(work);miniEndpoint(new)
elseif attack=="fresh52-world-native-root-recreated-during-retire" then
 local new,oldW,art,work=settledMini();local before=activeCanvas;local m,p,c=createRoot(1411)
 miniRetireSet=oldSet(new);miniRetireHook=function()if variant=="openmap-own" then ownOn=false;showing=false end;selectRoot(m,p,c)end
 nativeRadius=55;validateTransition=nil;for i=1,6 do advance(.12);assert(seen(new)>0 and seen(before)+seen(c)>0)end
 assert(miniRetireHook==nil);for i=1,20 do advance(.12);privateCurrent(work)end;exactWorldGeometry();assert(seen(before)==0)
 nativeRadius=180;advance(.48);privateCurrent(work);miniEndpoint(new)
elseif attack=="fresh52-positive-same-owner-restored-during-retire" then
 local new,oldW,art,work=settledMini();miniRetireSet=oldSet(new);miniRetireHook=function()nativeTarget=true;credits()end
 nativeRadius=55;advance(.48);assert(miniRetireHook==nil);for i=1,20 do advance(.12);pair()end
 assert(AT.GetQuestNavigationID()==qid and AT.GetRouteDiagnosticWalkingState()==oldJob)
 nativeRadius=180;advance(.48);pair();miniEndpoint(new)
elseif attack=="fresh52-reveal-recovery-plus-camera-and-topology" then
 local new,oldW,art,work=settledMini();nativeRadius=55;advance(.48);privateCurrent(work)
 for i=1,6 do
 nativeRadius=180;nativeFacing=i*.08;failMode="minimap-reveal";advance(.36);privateCurrent(work)
 nativeFacing=i*.08+.2;at(1,i/100);credits();failMode=nil;for j=1,12 do advance(.12);privateCurrent(work)end;miniEndpoint(new)
 nativeRadius=55;advance(.48);privateCurrent(work)
 end;assert(faults>0)
elseif attack=="fresh52-stationary-after-native-world-retire-repair" then
 local new,oldW,art,work=settledMini();local body=next(oldW);miniRetireSet=oldSet(new);miniRetireHook=function()body:Hide()end
 nativeRadius=55;validateTransition=nil;advance(.48);assert(miniRetireHook==nil)
 nativeRadius=180;advance(.48);privateCurrent(work);actualBodies(activeCanvas);miniEndpoint(new)
 local writes,hides,alloc=drawWrites,hidden,questAlloc();for i=1,100 do advance(.12);privateCurrent(work)end
 assert(drawWrites==writes and hidden==hides and questAlloc()==alloc,"stationary route churn after world repair")
elseif attack=="fresh50-repeated-radius-topology-cadence" then
 local new,oldW,art,work=settledMini();local changes=0;local last=seen(new)
 for i=1,150 do nativeRadius=i%4<=1 and 82 or 180;nativeFacing=.3+i*.03;at(1,(i%70)/100);credits();advance(.12);privateCurrent(work);actualBodies(new);actualBodies(activeCanvas);local n=seen(new);if n~=last then changes=changes+1;last=n end end
 nativeRadius=180;credits();advance(.12);privateCurrent(work);miniEndpoint(new);assert(changes>10,"actual mini topology did not change repeatedly")
elseif attack=="fresh50-repeated-reveal-refusal-recovery" then
 local new,oldW,art,work=settledMini()
 for i=1,8 do nativeRadius=55;advance(.48);privateCurrent(work);assert(seen(new)<12);nativeRadius=180;nativeFacing=i*.08;failMode="minimap-reveal";advance(.48);privateCurrent(work);failMode=nil;advance(.48);privateCurrent(work);miniEndpoint(new)end
 assert(faults>0)
elseif attack=="fresh50-old-mini-native-retire-refusal" then
 local new,oldW,art,work=settledMini()
 miniRetireSet=oldSet(new);miniRetireRefuse=true;nativeRadius=65;nativeFacing=.6;advance(.36);privateCurrent(work);assert(retireFaults>0,"native old stroke retirement refusal not exercised")
 miniRetireRefuse=false;advance(.36);privateCurrent(work);nativeRadius=180;advance(.36);privateCurrent(work);miniEndpoint(new)
elseif attack=="fresh50-new-mini-body-alpha-fault-on-reveal" then
 local new,oldW,art,work=settledMini();nativeRadius=55;advance(.48);privateCurrent(work);assert(seen(new)<12)
 draftShowHook=function(r)r.tint={1,1,1,0};r.thickness=0 end
 nativeRadius=180;nativeFacing=.7;advance(.36);privateCurrent(work);assert(draftFaults>0)
 for i=1,12 do advance(.12);privateCurrent(work)end;actualBodies(new);miniEndpoint(new)
elseif attack=="fresh50-world-own-layer-hidden-during-mini-retirement" then
 local new,oldW,art,work=settledMini();local oldBody=next(oldW);local oldLayer=oldBody.parent
 miniRetireSet=oldSet(new);miniRetireHook=function()oldLayer:Hide()end
 nativeRadius=65;nativeFacing=.6;validateTransition=nil;for i=1,4 do advance(.12);assert(seen(new)>0)end
 assert(miniRetireHook==nil,"actual old mini retirement callback not exercised")
 for i=1,12 do advance(.12);privateCurrent(work)end
 nativeRadius=180;advance(.24);privateCurrent(work);actualBodies(activeCanvas);miniEndpoint(new)
elseif attack=="fresh51-world-own-layer-alpha" then
 local new,oldW,art,work=settledMini();local layer=next(oldW).parent
 miniRetireSet=oldSet(new);miniRetireHook=function()layer:SetAlpha(0)end
 nativeRadius=55;nativeFacing=.6;validateTransition=nil;advance(.48);assert(miniRetireHook==nil);privateCurrent(work);actualBodies(activeCanvas)
elseif attack=="fresh51-world-own-body-native-faults" then
 local new,oldW,art,work=settledMini();local body=next(oldW)
 miniRetireSet=oldSet(new);miniRetireHook=function()body.tint={1,1,1,0};body.thickness=0;body:Hide()end
 nativeRadius=55;nativeFacing=.6;validateTransition=nil;advance(.48);assert(miniRetireHook==nil);privateCurrent(work);actualBodies(activeCanvas)
elseif attack=="fresh51-world-layer-show-refusal" then
 local new,oldW,art,work=settledMini();local layer=next(oldW).parent
 miniRetireSet=oldSet(new);miniRetireHook=function()layer:Hide();refuseParkedLayer=layer end
 nativeRadius=55;nativeFacing=.6;validateTransition=nil;advance(.36);assert(miniRetireHook==nil);assert(seen(new)>0)
 refuseParkedLayer=nil;for i=1,12 do advance(.12);assert(seen(new)>0)end;privateCurrent(work);actualBodies(activeCanvas)
elseif attack=="fresh51-native-world-ancestor-hidden" then
 local new,oldW,art,work=settledMini()
 miniRetireSet=oldSet(new);miniRetireHook=function()activeCanvas:Hide()end
 nativeRadius=55;nativeFacing=.6;validateTransition=nil;advance(.36);assert(miniRetireHook==nil);assert(not activeCanvas:IsShown() and seen(new)>0)
 activeCanvas:Show();for i=1,12 do advance(.12);assert(seen(new)>0)end;privateCurrent(work);actualBodies(activeCanvas)
elseif attack=="fresh51-repeated-own-layer-hide-during-shrink-grow" then
 local new,oldW,art,work=settledMini();local layer=next(oldW).parent
 for i=1,8 do nativeRadius=180;advance(.48);privateCurrent(work);miniRetireSet=oldSet(new);miniRetireHook=function()layer:Hide()end
  nativeRadius=55;nativeFacing=.2+i*.08;validateTransition=nil;advance(.48);assert(miniRetireHook==nil);privateCurrent(work);actualBodies(activeCanvas)end
 nativeRadius=180;advance(.48);privateCurrent(work);miniEndpoint(new)
elseif attack=="fresh50-reentrant-other-owner-during-mini-retirement" then
 local new,oldW,art,work=settledMini();miniRetireSet=oldSet(new)
 miniRetireHook=function()AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end
 nativeRadius=65;nativeFacing=.6;advance(.36);assert(miniRetireHook==nil);retired();assert(AT.GetQuestNavigationID()==alt)
elseif attack=="fresh50-reentrant-mini-root-during-retire" then
 local new,oldW,art,work=settledMini();local nextRoot=newMini(215,195);miniRetireSet=oldSet(new)
 miniRetireHook=function()Minimap=nextRoot end
 nativeRadius=65;nativeFacing=.6;validateTransition=nil;for i=1,6 do advance(.12);assert(seen(new)+seen(nextRoot)>0 and seen(activeCanvas)>0)end
 assert(miniRetireHook==nil)
 for i=1,15 do advance(.12);privateCurrent(work)end;assert(seen(nextRoot)>0);nativeRadius=180;advance(.48);privateCurrent(work);miniEndpoint(nextRoot)
elseif attack=="fresh50-root-and-topology-changing-across-census" then
 local old,oldM,oldW,art,work=privateMiniStart();turnOffHerb()
 for i=1,12 do local prior=Minimap;local new=newMini(170+(i%4)*20,170+(i%3)*15);nativeRadius=i%2==0 and 180 or 90;nativeFacing=i*.13;Minimap=new;miniRecover(prior,new,work);for j=1,4 do advance(.12);privateCurrent(work)end;if nativeRadius==180 then miniEndpoint(new)end end
 nativeRadius=180;advance(.24);privateCurrent(work);miniEndpoint(Minimap)
elseif attack=="fresh50-bank-growth-stationary-old-rank" then
 local new,oldW,art,work=settledMini();nativeRadius=55;advance(.48);privateCurrent(work);assert(seen(new)<12);nativeRadius=180;advance(.36);privateCurrent(work);miniEndpoint(new)
 local writes,hides,allocated=drawWrites,hidden,questAlloc();for i=1,250 do advance(.12);privateCurrent(work)end
 assert(drawWrites==writes and hidden==hides and questAlloc()==allocated,"postcommit stationary bank churn");miniEndpoint(new)
elseif attack=="fresh48-original-mini-camera-motion" then
 local old,oldM,oldW,art,work=privateMiniStart();turnOffHerb();nativeRadius=180
 for i=1,35 do nativeFacing=i*.05;at(1,i/100);progress=21+i;credits();advance(.12);privateCurrent(work);miniEndpoint(old)end
elseif attack=="fresh48-stationary-no-native-writes" then
 local new,oldW,art,work=settledMini();local writes,hides,allocated=drawWrites,hidden,questAlloc()
 for i=1,200 do advance(.12);privateCurrent(work)end
 assert(drawWrites==writes and hidden==hides and questAlloc()==allocated,"stationary private route rewrote native lines")
 miniEndpoint(new)
elseif attack=="fresh48-subpixel-cumulative-motion" then
 local new,oldW,art,work=settledMini();local writes=drawWrites
 for i=1,5 do nativeFacing=.3+i*.00024;credits();advance(.12);privateCurrent(work);assert(drawWrites==writes,"subpixel camera jitter repainted early")end
 nativeFacing=.3+.00144;credits();advance(.12);privateCurrent(work);assert(drawWrites>writes);miniEndpoint(new)
 writes=drawWrites;for i=1,5 do at(1,i*.0005);credits();advance(.12);privateCurrent(work);assert(drawWrites==writes,"subpixel player jitter repainted early")end
 at(1,.2);credits();advance(.12);privateCurrent(work);assert(drawWrites>writes);miniEndpoint(new)
elseif attack=="fresh48-native-shape-zoom-rotation" then
 local new,oldW,art,work=settledMini();nativeRadius=220
 for i=1,25 do nativeShape=({"ROUND","SQUARE","CORNER-TOPLEFT"})[(i%3)+1];nativeRotate=i%4~=0;nativeFacing=i*.09;nativeRadius=200+i;credits();advance(.12);privateCurrent(work);miniEndpoint(new)end
elseif attack=="fresh48-world-closed-camera-turn" then
 local new,oldW,art,work=settledMini();validateTransition=nil;WorldMapFrame:Hide()
 for i=1,20 do nativeFacing=.3+i*.05;at(1,i/100);credits();advance(.12);assert(seen(new)>0 and seen(activeCanvas)==0 and AT.GetRouteDiagnosticWalkingState()==oldJob);miniEndpoint(new)end
 WorldMapFrame:Show();for i=1,10 do advance(.12);if seen(activeCanvas)>0 then break end end;privateCurrent(work);miniEndpoint(new);actualBodies(activeCanvas)
elseif attack=="fresh48-both-own-layers-and-bodies-hidden" then
 local new,oldW,art,work=settledMini();local ms=oldSet(new);local ws=oldSet(activeCanvas);local mb=next(ms);local wb=next(ws);validateTransition=nil
 mb.parent.alpha=0;mb.parent:Hide();wb.parent.alpha=0;wb.parent:Hide()
 for r in pairs(ms)do r.tint={1,1,1,0};r.alpha=0;r:Hide()end
 for r in pairs(ws)do r.tint={1,1,1,0};r.alpha=0;r:Hide()end
 nativeFacing=.6;credits();for i=1,8 do advance(.12)end;privateCurrent(work);actualBodies(new);actualBodies(activeCanvas);miniEndpoint(new)
elseif attack=="fresh48-both-native-ancestors-hidden" then
 local new,oldW,art,work=settledMini();validateTransition=nil;new:Hide();WorldMapFrame:Hide();local writes=drawWrites
 for i=1,25 do nativeFacing=.3+i*.03;credits();advance(.12);assert(AT.GetRouteDiagnosticWalkingState()==oldJob and seen(new)==0 and seen(activeCanvas)==0)end
 assert(drawWrites==writes,"native ancestor hide caused unnecessary strokes or forced show")
 WorldMapFrame:Show();new:Show();for i=1,20 do advance(.12);if seen(new)>0 and seen(activeCanvas)>0 then break end end
 privateCurrent(work);actualBodies(new);actualBodies(activeCanvas);miniEndpoint(new)
elseif attack=="fresh48-world-opaque-vertex-fail-closed" then
 local new,oldW,art,work=settledMini();for r in pairs(oldW)do r.tint={1,1,1,unknownGeometry}end
 local writes=drawWrites;nativeFacing=.6;credits();advance(.24);assert(drawWrites==writes,"opaque native world body authorized mini projection")
 for r in pairs(oldW)do r.tint={1,1,1,1}end;advance(.24);privateCurrent(work);actualBodies(activeCanvas);miniEndpoint(new)
elseif attack=="fresh48-foreign-world-and-mini-bodies" then
 local new,oldW,art,work=settledMini();local wb=next(oldW);local wp=wb.parent
 foreignParent=obj(UIParent);watchedForeignLayer=wb;wb.parent=foreignParent;local writes=drawWrites
 nativeFacing=.6;credits();advance(.24);assert(drawWrites==writes and foreignWrites==0,"foreign world body wrote or licensed camera update")
 wb.parent=wp;advance(.24);privateCurrent(work);miniEndpoint(new)
 local mb=next(oldSet(new));local mp=mb.parent;watchedForeignLayer=mb;mb.parent=foreignParent;writes=drawWrites
 nativeFacing=.9;credits();advance(.24);assert(drawWrites==writes and foreignWrites==0,"foreign mini body wrote or licensed camera update")
 mb.parent=mp;advance(.24);privateCurrent(work);miniEndpoint(new);actualBodies(new);actualBodies(activeCanvas)
elseif attack=="fresh48-known-native-both-body-anchor-width-vertex" then
 local new,oldW,art,work=settledMini();local mb=next(oldSet(new));local wb=next(oldW)
 mb.start[3]=mb.start[3]+10;mb.thickness=mb.thickness+1;mb.tint={1,1,1,0}
 wb.start[3]=wb.start[3]+10;wb.thickness=wb.thickness+1;wb.tint={1,1,1,0}
 nativeFacing=.6;credits();advance(.24);privateCurrent(work);miniEndpoint(new);actualBodies(new);actualBodies(activeCanvas)
 assert(math.abs(wb.start[3]-wb.nqtX)<.001)
elseif attack=="private-new-mini-camera-turn-after-handoff" then
 local old,oldM,oldW,art,work=privateMiniStart();turnOffHerb()
 local new=newMini(220,200);nativeRadius=180;nativeFacing=.3;Minimap=new
 miniRecover(old,new,work);miniEndpoint(new)
 for i=1,24 do
  nativeFacing=.3+i*.04;at(1,i/100);progress=21+i;credits();advance(.12)
  privateCurrent(work);miniEndpoint(new)
 end
elseif attack=="private-repeat-mini-hosts-bounded" then
 local old,oldM,oldW,art,work=privateMiniStart();turnOffHerb()
 local initialAlloc=questAlloc()
 for i=1,12 do
  local last=Minimap;local new=newMini(190+(i%3)*18,180+(i%2)*14)
  nativeFacing=.15+i*.07;nativeRadius=180;Minimap=new
  print("REPEAT MINI",i);miniRecover(last,new,work);miniEndpoint(new);miniPairHeld(last,new,oldW)
 end
 assert(questAlloc()-initialAlloc<=36,"ordinary repeated mini roots leaked strokes")
elseif attack=="private-new-mini-round-shape" then
 local old,oldM,oldW,art,work=privateMiniStart();turnOffHerb()
 nativeShape="ROUND";local new=newMini(210,200);nativeRadius=180;nativeFacing=.4;Minimap=new
 miniRecover(old,new,work);miniEndpoint(new);miniPairHeld(old,new,oldW)
elseif attack=="private-native-provider-toggle-same-root" then
 if variant~="stock" then return end
 multiGap();turnOffHerb();local work=reqWalk;local oldM=oldSet(Minimap)
 for i=1,12 do
  local prior=activeCanvas
  if i%2==1 then stock.alpha=0;own.alpha=1;ownOn=true;showing="stitched";activeCanvas=own
  else own.alpha=0;stock.alpha=1;ownOn=false;showing=false;activeCanvas=stock end
  WorldMapFrame:OnMapChanged()
  for j=1,20 do advance(.12);assert(seen(Minimap)>0);if seen(activeCanvas)>0 then break end end
  privateCurrent(work);exactWorldGeometry();miniOld(oldM)
  assert(seen(prior)==0,"previous physically hidden provider still counted as visible")
 end
elseif attack=="private-openmap-pan-zoom-same-host" then
 if variant~="openmap-own" then return end
 multiGap();turnOffHerb();local work=reqWalk;local oldM=oldSet(Minimap)
 for i=1,20 do
  viewU=.5+(i%4)*.005;viewV=.5;viewZ=1+(i%3)*.05
  activeCanvas.w=1002+(i%2)*20;activeCanvas.h=668+(i%3)*12
  WorldMapFrame:OnMapChanged()
  for j=1,15 do advance(.12);assert(seen(Minimap)>0);if seen(activeCanvas)>0 then break end end
  privateCurrent(work);exactWorldGeometry();miniOld(oldM)
 end
elseif attack=="private-mini-camera-changes-on-native-parent" then
 local old,oldM,oldW,art,work=privateMiniStart();turnOffHerb()
 local new=newMini(220,200);nativeRadius=160;nativeFacing=.2;miniMoveTarget=new
 miniMoveHook=function()nativeRadius=180;nativeFacing=.57 end
 Minimap=new;miniRecover(old,new,work);miniEndpoint(new);miniPairHeld(old,new,oldW)
elseif attack=="private-mini-parent-callback-world-provider-changes" then
 local old,oldM,oldW,art,work=privateMiniStart();turnOffHerb();local oldC=activeCanvas
 local new=newMini(220,200);nativeRadius=180;nativeFacing=.4;miniMoveTarget=new
 local m,p,c=createRoot(1411)
 miniMoveHook=function()ownOn=false;showing=false;selectRoot(m,p,c)end
 Minimap=new
 for i=1,50 do advance(.12);assert(seen(old)+seen(new)>0 and seen(oldC)+seen(c)>0,"actual mini native callback changed world root and lost pair");if seen(new)>0 and seen(c)>0 and seen(old)==0 and seen(oldC)==0 then break end end
 privateCurrent(work);miniEndpoint(new);exactWorldGeometry()
 assert(seen(old)==0 and seen(oldC)==0)
elseif attack=="private-repeated-both-root-switches" then
 local old,oldM,oldW,art,work=privateMiniStart();turnOffHerb()
 local initialAlloc=questAlloc()
 for i=1,8 do
  local priorMini,priorWorld=Minimap,activeCanvas
  local new=newMini(210+(i%2)*20,190);local m,p,c=createRoot(1411)
  local target=c;nativeRadius=180;nativeFacing=.3+i*.06
  Minimap=new;selectRoot(m,p,c)
  if i%2==1 then ownOn=true;showing="stitched";ownport=obj(m);own=obj(ownport);c.alpha=0;target=own;activeCanvas=own
  else ownOn=false;showing=false end
  for j=1,50 do advance(.12);assert(seen(priorMini)+seen(new)>0 and seen(priorWorld)+seen(target)>0,"repeated native host pair lost route half at "..i..":"..j.." mini old/new "..seen(priorMini).."/"..seen(new).." world old/new "..seen(priorWorld).."/"..seen(target).." status "..AT.GetQuestRouteStatus());if seen(new)>0 and seen(target)>0 and seen(priorMini)==0 and seen(priorWorld)==0 then break end end
  privateCurrent(work);miniEndpoint(new);exactWorldGeometry();assert(seen(priorMini)==0 and seen(priorWorld)==0)
 end
 assert(questAlloc()-initialAlloc<=64,"repeated provider/root pair unbounded strokes")
else error("unknown independent native provider47")end
print("PASS INDEPENDENT NATIVE PROVIDER47",variant,attack)
