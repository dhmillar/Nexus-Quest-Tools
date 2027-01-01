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
 function f:SetVertexColor(...)if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;self.tint={...}end;function f:GetVertexColor()return unpack(self.tint or {1,1,1,1})end
 function f:SetThickness(t)if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;self.thickness=t end;function f:GetThickness()return self.thickness or 1 end
 function f:SetStartPoint(a,p,x,y)if watchedForeignLayer and watchedForeignLayer.parent==foreignParent and (self==watchedForeignLayer or self.parent==watchedForeignLayer)then foreignWrites=foreignWrites+1 end;self.start={a,p,x,y};drawWrites=drawWrites+1 end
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
 local text=overrideSources and overrideSources[f];local chunk=text and assert(loadstring(text,"@"..path)) or loadfile(path)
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
 if attack:find("^cpu%-world%-edit%-read%-") or attack:find("^fresh62%-world%-apply%-read%-") then
  assert(n>0 and AT.GetQuestRouteStatus()=="routed" and AT.GetQuestNavigationID()==qid)
 else assert(n>0 and AT.GetQuestRouteStatus()=="loading" and AT.GetQuestNavigationID()==nil and AT.GetRouteDiagnosticWalkingState()==oldJob) end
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
if attack:find("^fresh64%-post%-native%-setter%-") then
 turnOffHerb();validateTransition=nil
 local hit,ticket,forbiddenWrites,forwardWrites=0,nil,0,0;local target,restore,foreign,layer,closed
 for r in pairs(oldSet(activeCanvas))do
  for _,body in ipairs({r,r.autoTrackGlow})do
   local anchor=body.SetStartPoint
   body.SetStartPoint=function(self,...)
    if ticket and AT.routeInkPair==ticket and not ticket.settling then forwardWrites=forwardWrites+1 end
    if foreign and (self==target or self.parent==target)then forbiddenWrites=forbiddenWrites+1 end
    local ret=anchor(self,...)
    if hit==0 and AT.routeInkPair and AT.routeInkPair.moveWorld and self:IsShown() and not AT.routeInkPair.settling then
     local inEdit=false;for k=2,18 do local d=debug.getinfo(k,"n");if d and d.name=="writeEdit" then inEdit=true;break end end
     if inEdit then
      hit=1;ticket=AT.routeInkPair;layer=self.parent
      local oldCanvas=activeCanvas
      if attack=="fresh64-post-native-setter-self-reparent" or attack=="fresh64-post-native-setter-peer-reparent" then
       target=attack=="fresh64-post-native-setter-self-reparent" and self or (self==r and r.autoTrackGlow or r)
       local p=target.parent;foreignParent=obj(activeCanvas);target.parent=foreignParent;foreign=true
       restore=function()target.parent=p;foreign=false end
      elseif attack=="fresh64-post-native-setter-layer-reparent" then
       target=layer;local p=target.parent;foreignParent=obj(WorldMapFrame);target.parent=foreignParent;foreign=true
       restore=function()target.parent=p;foreign=false end
      elseif attack=="fresh64-post-native-setter-native-canvas-hide" then
       oldCanvas:Hide();restore=function()oldCanvas:Show()end
      elseif attack=="fresh64-post-native-setter-other-chart" then
       mapID=1412;WorldMapFrame:OnMapChanged();restore=function()mapID=1411;WorldMapFrame:OnMapChanged()end
      elseif attack=="fresh64-post-native-setter-provider-replace" then
       local m,p,c=createRoot(1411);if variant=="openmap-own" then ownOn=false;showing=false end;selectRoot(m,p,c)
       restore=function()end
      else error("unknown fixture")end
     end
    end
    return ret
   end
  end
 end
 for i=1,80 do at(1,i%60/100);nativeRadius=180;nativeFacing=.2+i*.03;advance(.12);if hit>0 then break end;pair()end
 assert(hit==1 and ticket,"actual current-world native setter callback not reached")
 assert(not ticket.published and forbiddenWrites==0 and forwardWrites==0,"native setter callback authorized invalid next world geometry write")
 restore();for i=1,25 do advance(.12)end;pair()
elseif attack:find("^fresh63%-world%-width%-") then
 turnOffHerb();validateTransition=nil
 local hit,ticket,badWrite=0,nil,0;local target,restore,restricted
 local mode=attack:sub(26)
 for r in pairs(oldSet(activeCanvas))do
  for _,body in ipairs({r,r.autoTrackGlow})do
   local get,set=body.GetThickness,body.SetThickness
   body.GetThickness=function(self,...)
    local value=get(self,...)
    if hit==0 and AT.routeInkPair and AT.routeInkPair.moveWorld and not AT.routeInkPair.settling then
     local collecting,matching=false,false
     for k=2,15 do local d=debug.getinfo(k,"n");if d and d.name=="add" then collecting=true end;if d and d.name=="matches" then matching=true end end
     if not collecting and matching then
      hit=1;target=self;ticket=AT.routeInkPair;restricted=true
      if attack=="fresh63-world-width-reparent" then
       local oldParent=self.parent;foreignParent=obj(activeCanvas);self.parent=foreignParent
       restore=function()self.parent=oldParent;restricted=false end
      elseif attack=="fresh63-world-width-native-overlay-hidden" then self.parent:Hide();restore=function()self.parent:Show();restricted=false end
      else
       local field,value
       if attack=="fresh63-world-width-restricted" then field,value="CanBeAccessedInContext",false
       elseif attack=="fresh63-world-width-forbidden" then field,value="IsForbidden",true
       elseif attack=="fresh63-world-width-protected" then field,value="IsProtected",true
       elseif attack=="fresh63-world-width-parent-opaque" then field,value="GetParent",unknownGeometry
       elseif attack=="fresh63-world-width-native-overlay-hidden" then field,value="IsShown",false
       else error("unknown fixture")end
       local prior=self[field];self[field]=function()return value end
       restore=function()self[field]=prior;restricted=false end
      end
     end
    end
    return value
   end
   body.SetThickness=function(self,...)
    if self==target and restricted then badWrite=badWrite+1 end
    return set(self,...)
   end
  end
 end
 for i=1,80 do
  at(math.min(9,1+math.floor((i-1)/6)),((i-1)%6)*.14);nativeFacing=i*.03
  if i%4==0 then activeCanvas.scale=1+(i%3)*.12;port.scale=activeCanvas.scale;WorldMapFrame:OnMapChanged()end
  credits();advance(.12);if hit>0 then break end;pair()
 end
 assert(hit==1 and ticket,"actual post-collection native edit getter not reached")
 assert(badWrite==0 and not ticket.published,"actual reparented/restricted world body written after native last getter")
 restore();for i=1,20 do advance(.12)end;pair()
elseif attack:find("^fresh63%-world%-last%-epoch%-") then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();validateTransition=nil
 local hit,ticket,bad=0,nil,0
 for r in pairs(oldSet(activeCanvas))do for _,body in ipairs({r,r.autoTrackGlow})do
   local get,set=body.GetParent,body.SetStartPoint
   local _,_,x,y=body:GetStartPoint()
   body.GetParent=function(self,...)
    local parent=get(self,...)
    if hit==0 and AT.routeInkPair and AT.routeInkPair.moveWorld and not AT.routeInkPair.settling then
     local found=false
     for k=2,16 do local d=debug.getinfo(k,"n");if d and d.name=="writeEdit" then found=true;break end end
     if found then
      hit=1;ticket=AT.routeInkPair
      if attack=="fresh63-world-last-epoch-alt" then AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")
      elseif attack=="fresh63-world-last-epoch-same" then dispatch("SUPER_TRACKING_CHANGED")
      elseif attack=="fresh63-world-last-epoch-disabled" then AT.db.showQuestRoute=false;AT.RefreshQuestRoute()
      else error("unknown")end
     end
    end
    return parent
   end
   body.SetStartPoint=function(self,p,h,u,v)
    if hit>0 and AT.routeInkPair==ticket and not ticket.settling and (u~=x or v~=y)then bad=bad+1 end
    return set(self,p,h,u,v)
   end
 end end
 for i=1,80 do at(1,i%60/100);nativeRadius=180;nativeFacing=.2+i*.03;advance(.12);if hit>0 then break end;pair()end
 assert(hit==1 and bad==0 and not ticket.published,"last native owner event licensed revoked draft geometry")
 if attack=="fresh63-world-last-epoch-disabled" then AT.db.showQuestRoute=true;AT.RefreshQuestRoute()end
 for i=1,30 do advance(.12)end
 pair();assert(AT.GetQuestNavigationID()==(attack=="fresh63-world-last-epoch-alt" and alt or qid))
elseif attack:find("^fresh62%-world%-apply%-read%-") then
 turnOffHerb();validateTransition=nil
 local hit,ticket,badWrite=0,nil,0;local target,restore,restricted
 local mode=attack:sub(26)
 for r in pairs(oldSet(activeCanvas))do
  for _,body in ipairs({r,r.autoTrackGlow})do
   local get,set=body.GetStartPoint,body.SetStartPoint
   body.GetStartPoint=function(self,...)
    local point,parent,u,v=get(self,...)
    if hit==0 and AT.routeInkPair and AT.routeInkPair.moveWorld and not AT.routeInkPair.settling then
     local collecting,matching=false,false
     for k=2,15 do local d=debug.getinfo(k,"n");if d and d.name=="add" then collecting=true end;if d and d.name=="matches" then matching=true end end
     if not collecting and matching then
      hit=1;target=self;ticket=AT.routeInkPair;restricted=true
      if attack=="fresh62-world-apply-read-reparent" then
       local oldParent=self.parent;foreignParent=obj(activeCanvas);self.parent=foreignParent
       restore=function()self.parent=oldParent;restricted=false end
      elseif attack=="fresh62-world-apply-read-native-overlay-hidden" then self.parent:Hide();restore=function()self.parent:Show();restricted=false end
      else
       local field,value
       if attack=="fresh62-world-apply-read-restricted" then field,value="CanBeAccessedInContext",false
       elseif attack=="fresh62-world-apply-read-forbidden" then field,value="IsForbidden",true
       elseif attack=="fresh62-world-apply-read-protected" then field,value="IsProtected",true
       elseif attack=="fresh62-world-apply-read-parent-opaque" then field,value="GetParent",unknownGeometry
       elseif attack=="fresh62-world-apply-read-native-overlay-hidden" then field,value="IsShown",false
       else error("unknown fixture")end
       local prior=self[field];self[field]=function()return value end
       restore=function()self[field]=prior;restricted=false end
      end
     end
    end
    return point,parent,u,v
   end
   body.SetStartPoint=function(self,...)
    if self==target and restricted then badWrite=badWrite+1 end
    return set(self,...)
   end
  end
 end
 for i=1,80 do at(1,i%60/100);nativeRadius=180;nativeFacing=.2+i*.03;advance(.12);if hit>0 then break end;pair()end
 assert(hit==1 and ticket,"actual post-collection native edit getter not reached")
 assert(badWrite==0 and not ticket.published,"actual reparented/restricted world body written after native last getter")
 restore();for i=1,20 do advance(.12)end;pair();exactWorldGeometry()
elseif attack=="plan-disable-reenable-same-quest" or attack=="plan-disable-reenable-new-owner" then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();validateTransition=nil
 local hit,writes,oldPlan=0,0,nil;local old={}
 local function slidePlan()
  for k=2,18 do local d=debug.getinfo(k,"n");if d and d.name=="slide" then for j=1,30 do local key,value=debug.getlocal(k,j);if key=="plan" then return value end end end end
 end
 for r in pairs(oldSet(Minimap))do for _,body in ipairs({r,r.autoTrackGlow})do
  local _,_,a,b=body:GetStartPoint();local _,_,c,d=body:GetEndPoint();old[body]={a,b,c,d}
  for _,name in ipairs({"SetStartPoint","SetEndPoint"})do local fn=body[name];local i=name=="SetStartPoint" and 1 or 3
   body[name]=function(self,point,relative,u,v)
    local plan=slidePlan()
    if hit>0 and plan==oldPlan and (u~=old[self][i] or v~=old[self][i+1]) then writes=writes+1 end
    local ret=fn(self,point,relative,u,v)
    if hit==0 and plan and AT.routeInkPair==nil and (u~=old[self][i] or v~=old[self][i+1]) then
     hit=1;oldPlan=plan
     AT.db.showQuestRoute=false;AT.RefreshQuestRoute()
     if attack=="plan-disable-reenable-new-owner" then AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end
     AT.db.showQuestRoute=true;AT.RefreshQuestRoute()
    end
    return ret
   end
  end
 end end
 for i=1,60 do at(1,i/100);nativeRadius=180;nativeFacing=.2+i*.04;advance(.12);if hit>0 then break end;pair()end
 assert(hit==1 and writes==0,"retired original mini plan wrote after disable/re-enable")
 for i=1,20 do advance(.12)end;pair();assert(AT.GetQuestNavigationID()==(attack=="plan-disable-reenable-new-owner" and alt or qid))
elseif attack=="plan-owner-mini-native-reparent-mid-setter" then
 turnOffHerb();validateTransition=nil;local hit,foreignBody,oldParent,writes=0,nil,nil,0
 for r in pairs(oldSet(Minimap))do
  for _,body in ipairs({r,r.autoTrackGlow})do
   local start,finish=body.SetStartPoint,body.SetEndPoint
   body.SetStartPoint=function(self,...)
    if self==foreignBody and self.parent==foreignParent then writes=writes+1 end
    local ret=start(self,...)
    local inSlide=false;for k=2,14 do local d=debug.getinfo(k,"n");if d and d.name=="slide" then inSlide=true;break end end
    if hit==0 and inSlide and AT.routeInkPair==nil then hit=1;foreignBody=self;oldParent=self.parent;foreignParent=obj(Minimap);self.parent=foreignParent end
    return ret
   end
   body.SetEndPoint=function(self,...)
    if self==foreignBody and self.parent==foreignParent then writes=writes+1 end
    return finish(self,...)
   end
  end
 end
 for i=1,60 do at(1,i/100);nativeRadius=180;nativeFacing=.2+i*.04;advance(.12);if hit>0 then break end;pair()end
 assert(hit==1 and writes==0,"native anchor setter wrote a foreign-reparented body")
 foreignBody.parent=oldParent;for i=1,15 do advance(.12)end;pair();miniEndpoint(Minimap)
elseif attack:find("^plan%-ownership%-") then
 turnOffHerb();validateTransition=nil;local hit,foreignBody,oldParent,writes=0,nil,nil,0;local restore,restricted;local mode=attack:sub(16)
 for r in pairs(oldSet(Minimap))do
  for _,body in ipairs({r,r.autoTrackGlow})do
   local start,finish=body.SetStartPoint,body.SetEndPoint
   body.SetStartPoint=function(self,...)
    if self==foreignBody and restricted then writes=writes+1 end
    local ret=start(self,...)
    local inSlide=false;for k=2,14 do local d=debug.getinfo(k,"n");if d and d.name=="slide" then inSlide=true;break end end
    if hit==0 and inSlide and AT.routeInkPair==nil then
      hit=1;foreignBody=self;oldParent=self.parent;restricted=true
      local key,value
      if mode=="protected" then key,value="IsProtected",true
      elseif mode=="forbidden" then key,value="IsForbidden",true
      elseif mode=="access" then key,value="CanBeAccessedInContext",false
      elseif mode=="opaque-parent" then key,value="GetParent",unknownGeometry
      elseif mode=="opaque-protected" then key,value="IsProtected",unknownGeometry
      elseif mode=="opaque-access" then key,value="CanBeAccessedInContext",unknownGeometry
      else error("unknown ownership mode "..mode) end
      local previous=self[key];self[key]=function() return value end;restore=function() self[key]=previous;restricted=false end
    end
    return ret
   end
   body.SetEndPoint=function(self,...)
    if self==foreignBody and restricted then writes=writes+1 end
    return finish(self,...)
   end
  end
 end
 for i=1,60 do at(1,i/100);nativeRadius=180;nativeFacing=.2+i*.04;advance(.12);if hit>0 then break end;pair()end
 assert(hit==1 and writes==0,"native anchor setter wrote a newly restricted or opaque body")
 restore();for i=1,15 do advance(.12)end;pair();miniEndpoint(Minimap)
elseif attack=="plan-owner-disabled-during-native-mini-setter" then
 turnOffHerb();validateTransition=nil;local hit,writes=0,0;local old={}
 for r in pairs(oldSet(Minimap))do for _,body in ipairs({r,r.autoTrackGlow})do
  local _,_,a,b=body:GetStartPoint();local _,_,c,d=body:GetEndPoint();old[body]={a,b,c,d}
  for _,name in ipairs({"SetStartPoint","SetEndPoint"})do local fn=body[name];local i=name=="SetStartPoint" and 1 or 3
   body[name]=function(self,point,relative,u,v)
    local inSlide=false;for k=2,14 do local info=debug.getinfo(k,"n");if info and info.name=="slide" then inSlide=true;break end end
    if hit>0 and inSlide and (u~=old[self][i] or v~=old[self][i+1]) then writes=writes+1 end
    local ret=fn(self,point,relative,u,v)
    if hit==0 and inSlide and AT.routeInkPair==nil and (u~=old[self][i] or v~=old[self][i+1]) then hit=1;AT.db.showQuestRoute=false;AT.RefreshQuestRoute()end
    return ret
   end
  end
 end end
 for i=1,60 do at(1,i/100);nativeRadius=180;nativeFacing=.2+i*.04;advance(.12);if hit>0 then break end;pair()end
 assert(hit==1 and writes==0,"revoked native plan executed subsequent geometry setters")
 AT.db.showQuestRoute=true;AT.RefreshQuestRoute();for i=1,15 do advance(.12)end;pair()
elseif attack:find("^plan%-epoch%-") then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();validateTransition=nil
 local closed=attack=="plan-epoch-closed-world";if closed then WorldMapFrame:Hide();advance(.3);assert(seen(Minimap)>0)end
 local hit,writes,nested=0,0,0;local old={};local opaqueReader
 local function fire()
  hit=hit+1
  if attack=="plan-epoch-same-owner" then dispatch("SUPER_TRACKING_CHANGED")
  elseif attack=="plan-epoch-waypoint" then
   local pin={mapID=1411,position=CreateVector2D(goal.x,goal.y)}
   C_Map.HasUserWaypoint=function()return true end;C_Map.GetUserWaypoint=function()return pin end
   C_SuperTrack.IsSuperTrackingUserWaypoint=function()return true end;dispatch("USER_WAYPOINT_UPDATED")
  elseif attack=="plan-epoch-opaque-nav" then
   -- Defensive replacement of the route reader itself, not an ordinary
   -- native WoW owner event. Refuse new writes and recover after restore.
   opaqueReader=AT.GetWalkingNavigationID;AT.GetWalkingNavigationID=function()return unknownGeometry,unknownGeometry end;dispatch("SUPER_TRACKING_CHANGED")
  else
   AT.db.autoFocus=false;stockSelected=alt
   if attack=="plan-epoch-nested-owner-event" then
    local reader=C_SuperTrack.GetSuperTrackedQuestID
    C_SuperTrack.GetSuperTrackedQuestID=function(...)if nested==0 then nested=1;dispatch("SUPER_TRACKING_CHANGED")end;return reader(...)end
   end
   dispatch("SUPER_TRACKING_CHANGED")
  end
 end
 for r in pairs(oldSet(Minimap))do
  for _,body in ipairs({r,r.autoTrackGlow})do
   local _,_,a,b=body:GetStartPoint();local _,_,c,d=body:GetEndPoint();old[body]={a,b,c,d}
   if attack=="plan-epoch-native-getter-owner" then
    local get=body.GetStartPoint
    body.GetStartPoint=function(self,...)
     local point,parent,u,v=get(self,...)
     if hit==0 and AT.routeInkPair==nil and (u~=old[self][1] or v~=old[self][2]) then
      local inAnchor=false;for k=2,12 do local d=debug.getinfo(k,"n");if d and d.name=="anchorStroke" then inAnchor=true;break end end
      if inAnchor then fire()end
     end
     return point,parent,u,v
    end
   end
   for _,name in ipairs({"SetStartPoint","SetEndPoint"})do
    local fn=body[name];local i=name=="SetStartPoint" and 1 or 3
    body[name]=function(self,point,relative,u,v)
     local inSlide=false;for k=2,14 do local info=debug.getinfo(k,"n");if info and info.name=="slide" then inSlide=true;break end end
     if hit>0 and inSlide and (u~=old[self][i] or v~=old[self][i+1]) then writes=writes+1 end
     local ret=fn(self,point,relative,u,v)
     if attack~="plan-epoch-native-getter-owner" and hit==0 and inSlide and AT.routeInkPair==nil and (u~=old[self][i] or v~=old[self][i+1]) then fire()end
     return ret
    end
   end
  end
 end
 for i=1,60 do at(1,i/100);nativeRadius=180;nativeFacing=.2+i*.04;advance(.12);if hit>0 then break end;assert(seen(Minimap)>0)end
 assert(hit==1,"actual native in-place mini setter/getter before ticket not reached")
 if attack=="plan-epoch-same-owner" then assert(writes>0 and AT.GetQuestNavigationID()==qid);pair()
 else
  assert(writes==0,"native mini prior paint still writes new old-owner anchors after changed/opaque selection")
  if opaqueReader then
   AT.GetWalkingNavigationID=opaqueReader
   for i=1,12 do advance(.12)end;pair();assert(AT.GetQuestNavigationID()==qid);miniEndpoint(Minimap)
  elseif attack=="plan-epoch-waypoint" then assert(AT.GetWalkingNavigationID()==-1)
  else retired();assert(AT.GetQuestNavigationID()==alt);if attack=="plan-epoch-nested-owner-event" then assert(nested==1)end end
 end
 if closed then WorldMapFrame:Show();advance(.48);assert(seen(Minimap)>0)end
elseif attack=="owner-epoch-mini-before-ticket" then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();validateTransition=nil
 local hit,writes=0,0;local old={}
 for r in pairs(oldSet(Minimap))do
  for _,body in ipairs({r,r.autoTrackGlow})do
   local _,_,a,b=body:GetStartPoint();local _,_,c,d=body:GetEndPoint();old[body]={a,b,c,d}
   for _,name in ipairs({"SetStartPoint","SetEndPoint"})do
    local fn=body[name];local i=name=="SetStartPoint" and 1 or 3
    body[name]=function(self,point,relative,u,v)
     local inSlide=false;for k=2,14 do local info=debug.getinfo(k,"n");if info and info.name=="slide" then inSlide=true;break end end
     if hit>0 and inSlide and (u~=old[self][i] or v~=old[self][i+1]) then writes=writes+1 end
     local ret=fn(self,point,relative,u,v)
     if hit==0 and inSlide and AT.routeInkPair==nil and (u~=old[self][i] or v~=old[self][i+1]) then
      hit=1;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED");assert(AT.GetQuestNavigationID()==alt)
     end
     return ret
    end
   end
  end
 end
 for i=1,60 do at(1,i/100);nativeRadius=180;nativeFacing=.2+i*.04;advance(.12);if hit>0 then break end;pair()end
 assert(hit==1,"actual native in-place mini setter before ticket not reached")
 assert(writes==0,"native mini prior paint still writes new old-owner anchors after positive selection")
 retired();assert(AT.GetQuestNavigationID()==alt)
elseif attack:find("^owner%-epoch%-world%-") then
 turnOffHerb();altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair();validateTransition=nil
 local hit,ticket,postWrites,nested=0,nil,0,0
 local function fire()
  hit=hit+1;ticket=AT.routeInkPair
  if attack=="owner-epoch-world-same-owner" then dispatch("SUPER_TRACKING_CHANGED")
  elseif attack=="owner-epoch-world-same-quest-source" then AT.db.autoFocus=false;stockSelected=qid;dispatch("SUPER_TRACKING_CHANGED")
  elseif attack=="owner-epoch-world-native-waypoint" then
   local pin={mapID=1411,position=CreateVector2D(goal.x,goal.y)}
   C_Map.HasUserWaypoint=function()return true end;C_Map.GetUserWaypoint=function()return pin end
   C_SuperTrack.IsSuperTrackingUserWaypoint=function()return true end
   dispatch("USER_WAYPOINT_UPDATED")
  else
   AT.db.autoFocus=false;stockSelected=alt
   if attack=="owner-epoch-world-nested-owner-event" then
    local reader=C_SuperTrack.GetSuperTrackedQuestID
    C_SuperTrack.GetSuperTrackedQuestID=function(...)
     if nested==0 then nested=1;dispatch("SUPER_TRACKING_CHANGED")end
     return reader(...)
    end
   end
   dispatch("SUPER_TRACKING_CHANGED")
  end
 end
 for r in pairs(oldSet(activeCanvas))do
  for _,body in ipairs({r,r.autoTrackGlow})do
   local get,set=body.GetStartPoint,body.SetStartPoint
   body.GetStartPoint=function(self,...)
    local point,parent,u,v=get(self,...)
    if hit==0 and AT.routeInkPair and AT.routeInkPair.moveWorld and attack~="owner-epoch-world-setter-owner" then
     local collect,matching=false,false
     for k=2,12 do local d=debug.getinfo(k,"n");if d then if d.name=="add" then collect=true end;if d.name=="matches" then matching=true end end end
     local relevant=attack=="owner-epoch-world-apply-read-owner" and matching and not collect or attack~="owner-epoch-world-apply-read-owner" and collect
     if relevant and not AT.routeInkPair.settling then fire() end
    end
    return point,parent,u,v
   end
   body.SetStartPoint=function(self,...)
    if ticket and AT.routeInkPair==ticket and hit>0 and not ticket.settling then postWrites=postWrites+1 end
    local ret=set(self,...)
    if hit==0 and AT.routeInkPair and AT.routeInkPair.moveWorld and attack=="owner-epoch-world-setter-owner" and self:IsShown() then fire()end
    return ret
   end
  end
 end
 for i=1,80 do at(1,i%60/100);nativeRadius=180;nativeFacing=.2+i*.03;advance(.12);if hit>0 then break end;pair()end
 assert(hit==1 and ticket,"actual relevant native callback not reached")
 if attack=="owner-epoch-world-same-owner" or attack=="owner-epoch-world-same-quest-source" then
  assert(ticket.published and postWrites>0,"same quest ordinary owner event incorrectly revoked current paint")
  pair()
 else
  assert(not ticket.published and postWrites==0,"positive superseding native owner still authorized old ticket writes")
  if attack=="owner-epoch-world-native-waypoint" then local q=AT.GetWalkingNavigationID();assert(q==-1,"actual waypoint was not positively selected")
  else retired();assert(AT.GetQuestNavigationID()==alt)end
  if attack=="owner-epoch-world-nested-owner-event" then assert(nested==1)end
 end
elseif attack=="owner-epoch-private-nil-event" then
 local new,oldW,art,work=settledMini();validateTransition=nil;local old=WorldMapFrame.GetMapID;local n=0
 WorldMapFrame.GetMapID=function(self)if n==0 then n=1;dispatch("SUPER_TRACKING_CHANGED")end;return old(self)end
 nativeFacing=.8;at(1,.15);advance(.48);assert(n==1);privateCurrent(work);miniEndpoint(new)
elseif attack:find("^cpu%-world%-edit%-read%-") then
 turnOffHerb();local hit,ticket,mutations,foreigned,oldParent=0,nil,0,nil,nil
 local oldCanvas,oldMap,oldPort,oldAlpha,oldAnchor=activeCanvas,WorldMapFrame,port,nil,nil
 if attack=="cpu-world-edit-read-owner" then altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(6);pair()end
 if attack~="cpu-world-edit-read-opaque" then validateTransition=nil end
 for r in pairs(oldSet(activeCanvas))do
  for _,body in ipairs({r,r.autoTrackGlow})do
   local get,set=body.GetStartPoint,body.SetStartPoint
   body.GetStartPoint=function(self,...)
    local point,parent,u,v=get(self,...)
    if hit==0 and AT.routeInkPair and AT.routeInkPair.moveWorld then
     local collecting=false
     for k=2,10 do local d=debug.getinfo(k,"n");if d and d.name=="add" then collecting=true;break end end
     if collecting then
      hit=hit+1;ticket=AT.routeInkPair
      if attack=="cpu-world-edit-read-resize" then
       activeCanvas.w,activeCanvas.h=activeCanvas.w*1.1,activeCanvas.h*1.1;activeCanvas.parent.w,activeCanvas.parent.h=activeCanvas.w,activeCanvas.h;WorldMapFrame:OnMapChanged()
      elseif attack=="cpu-world-edit-read-opaque" then return unknownGeometry
      elseif attack=="cpu-world-edit-read-foreign" then
       local layer=self.parent;oldParent=layer.parent;foreigned=layer;foreignParent=obj(WorldMapFrame);watchedForeignLayer=layer;layer.parent=foreignParent
      elseif attack=="cpu-world-edit-read-disable" then AT.db.showQuestRoute=false;AT.RefreshQuestRoute()
      elseif attack=="cpu-world-edit-read-map-chart-changed" then mapID=1412;WorldMapFrame:OnMapChanged()
      elseif attack=="cpu-world-edit-read-world-native-fade" then activeCanvas.alpha=0
      elseif attack=="cpu-world-edit-read-mini-fade" then Minimap.alpha=0
      elseif attack=="cpu-world-edit-read-parent-viewport-rescale" then activeCanvas.parent.scale=1.3;WorldMapFrame:OnMapChanged()
      elseif attack=="cpu-world-edit-read-owner" then AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")
      elseif attack=="cpu-world-edit-read-world-root-replaced" then
       local m,p,c=createRoot(1411);if variant=="openmap-own" then ownOn=false;showing=false end;selectRoot(m,p,c)
      end
     end
    end
    return point,parent,u,v
   end
   body.SetStartPoint=function(self,...)
    if ticket and AT.routeInkPair==ticket and hit>0 and not ticket.settling then mutations=mutations+1 end
    return set(self,...)
   end
  end
 end
 for i=1,80 do
  at(1,i%60/100);nativeRadius=180;nativeFacing=.2+i*.03;advance(.12)
  if hit>0 then break end;pair()
 end
 assert(hit==1,"actual read-only world edit collection native getter not reached")
 assert(not ticket.published and mutations==0,"positive invalidated edit record reached a setter or publication")
 if attack=="cpu-world-edit-read-owner" then retired();assert(AT.GetQuestNavigationID()==alt)
 elseif attack=="cpu-world-edit-read-map-chart-changed" then mapID=1411;WorldMapFrame:OnMapChanged()
 elseif attack=="cpu-world-edit-read-world-native-fade" then activeCanvas.alpha=1
 elseif attack=="cpu-world-edit-read-mini-fade" then Minimap.alpha=1
 elseif attack=="cpu-world-edit-read-parent-viewport-rescale" then activeCanvas.parent.scale=1;WorldMapFrame:OnMapChanged()
 end
 if foreigned then assert(foreignWrites==0);foreigned.parent=oldParent end
 if attack=="cpu-world-edit-read-disable" then AT.db.showQuestRoute=true;AT.RefreshQuestRoute() end
 validateTransition=nil;for i=1,20 do advance(.12)end;pair()
 if attack~="cpu-world-edit-read-owner" then exactWorldGeometry() end
elseif attack:find("^cpu%-private%-read%-") then
 local new,oldW,art,work=settledMini();validateTransition=nil
 local original=WorldMapFrame.GetMapID
 local hit=0
 if attack=="cpu-private-read-owner" then
  WorldMapFrame.GetMapID=function(self)
   local id=original(self)
   if hit==0 then hit=1;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")end
   return id
  end
 elseif attack=="cpu-private-read-chart" then
  WorldMapFrame.GetMapID=function(self)
   if hit==0 then hit=1;mapID=1412;WorldMapFrame:OnMapChanged()end
   return original(self)
  end
 elseif attack=="cpu-private-read-opaque" then
  WorldMapFrame.GetMapID=function(self)hit=hit+1;return unknownGeometry end
 end
 nativeFacing=.8;at(1,.15);advance(.48);assert(hit>0)
 WorldMapFrame.GetMapID=original
 if attack=="cpu-private-read-owner" then retired();assert(AT.GetQuestNavigationID()==alt)
 else
  assert(seen(new)>0)
  mapID=1411;WorldMapFrame:OnMapChanged();advance(.48);privateCurrent(work);miniEndpoint(new)
 end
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
