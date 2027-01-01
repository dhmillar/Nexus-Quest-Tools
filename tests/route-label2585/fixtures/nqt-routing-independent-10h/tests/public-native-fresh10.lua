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
local nativeRadius=150;local nativeFacing=0
function GetCVarBool(n)return attack=="native-zoom-pending-motion" and n=="rotateMinimap" end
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
if attack=="native-mapchange-pending-motion" then
 local before=reads.render;local old=oldSet(activeCanvas)
 for i=1,50 do
  x=.21+i*.0001;y=.30+(x-.21)/3;mode=i%3==0 and "pending" or "path"
  mapChanged();pair("native OnMapChanged during compatible movement blank")
 end
 assert(reads.render>before,"native hook did not exercise actual route rendering")
 assert(blankTransitions==0,"same-map callback retired visible pair")
 for r in pairs(old)do assert(r:IsShown(),"<10 yard native motion replaced old world line")end
elseif attack=="native-zoom-pending-motion" then
 local facing=0
 local callbacks=0;local before=reads.render
 for i=1,40 do
  nativeRadius=i%2==0 and 150 or 180;facing=facing+.04;nativeFacing=facing;x=.21+i*.0001;y=.30+(x-.21)/3
  mode=i%4==0 and "pending" or "path"
  callbacks=callbacks+dispatch("MINIMAP_UPDATE_ZOOM");pulse(2);print("ZOOM",variant,i,mode,reads.walk,reads.render,AT.GetQuestRouteStatus(),seen(Minimap),seen(activeCanvas));pair("native zoom movement/poll blank at "..i.." callbacks "..callbacks.." status "..tostring(AT.GetQuestRouteStatus()).." mini "..seen(Minimap).." world "..seen(activeCanvas))
 end
 -- Ordinary route polls native zoom geometry; this route type does not require a dedicated zoom event subscription.
 assert(reads.render>before and blankTransitions==0)
elseif attack=="native-quest-path-events-pending" then
 local callbacks=0;local before=reads.render
 for i=1,45 do
  x=.21+i*.0001;y=.30+(x-.21)/3;mode=i%3==0 and "pending" or "path"
  callbacks=callbacks+dispatch("SUPER_TRACKING_PATH_UPDATED")+dispatch("WAYPOINT_UPDATE")+dispatch("QUEST_WATCH_LIST_CHANGED")
  pulse(2);pair("ordinary quest tracking native event blank")
 end
 assert(callbacks>0 and reads.render>before and blankTransitions==0,"native tracking callback coverage or physical pair failed")
elseif attack=="native-map-open-cold-viewport" then
 validateTransition=nil
 assert(type(WorldMapFrame.scripts.OnShow)=="function","native map show hook absent")
 for i=1,15 do
  WorldMapFrame:Hide();pulse(2);assert(seen(Minimap)>0 and seen(activeCanvas)==0)
  mode="pending";refuseViewport=true;WorldMapFrame:Show();pulse(3)
  assert(seen(Minimap)>0,"native OnShow cold viewport erased minimap")
  refuseViewport=false;mode="path";pulse(8);pair("native map viewport ready did not recover both")
 end
elseif attack=="native-map-change-clipped-viewport" then
 if variant~="stock" then return end
 validateTransition=nil
 for i=1,12 do
  port.l,port.w=230,220
  mapChanged();pair("native map pan clipped visible route unexpectedly")
  port.l,port.w=0,1002
  mapChanged();pair("native map pan restore failed")
 end
elseif attack=="native-map-pending-replacement-commit" then
 local oldM,oldW=oldSet(Minimap),oldSet(activeCanvas)
 mode="pending";x=x+.012;mapChanged();expectHeld(oldM,oldW)
 mode="path";replacement()
 local retired=0
 validateTransition=function(event,r)
   if event=="hide" and (oldM[r] or oldW[r])then
    local m,w=0,0
    for _,l in ipairs(lines)do if l.line and not oldM[l] and not oldW[l] and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then
      if l.parent.parent==Minimap then m=m+1 elseif l.parent.parent==activeCanvas then w=w+1 end
    end end
    assert(m>=2 and w>=3,"native map callback retired old before full new physical pair");retired=retired+1
   end
 end
 mapChanged();pulse(8);pair();assert(retired>0,"native replacement retirement never exercised")
elseif attack=="native-disabled-with-open-queued" then
 validateTransition=nil
 WorldMapFrame:Hide();pulse(2);WorldMapFrame:Show()
 AT.db.showQuestRoute=false;AT.RefreshQuestRoute();pulse(8)
 assert(seen(Minimap)==0 and seen(activeCanvas)==0,"queued map event resurrected disabled route")
 AT.db.showQuestRoute=true;AT.RefreshQuestRoute();pulse(4);pair()
else error("unknown native fresh10 case")end
print("PASS INDEPENDENT NATIVE FRESH10",variant,attack)
