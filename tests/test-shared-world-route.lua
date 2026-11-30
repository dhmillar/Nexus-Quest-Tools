local AT={db={enabled=true,showQuestRoute=true}}
local function noop() end
local function vec(x,y) return {GetXY=function()return x,y end} end
CreateVector2D=vec
local continent=false
local visible=true
local map={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 8 end}
WorldMapFrame={IsVisible=function()return visible end,GetCanvas=function()return map end,
    GetMapID=function()return continent and 2 or 20 end}
C_Map={
    GetMapInfo=function(id) return {mapType=id==2 and 2 or 3,parentMapID=id==2 and 1 or 2} end,
    GetBestMapForUnit=function() return 20 end,
    GetWorldPosFromMapPos=function(m,p)
        local x,y=p:GetXY();return 0,vec((m==21 and 1000 or 0)+x*1000,y*1000)
    end,
    GetMapPosFromWorldPos=function(_,p,dst)
        local x,y=p:GetXY();return dst,vec(dst==2 and x/2000 or x/1000,y/1000)
    end
}
local overlay,segments
local surfaces={}
function CreateFrame(_,_,parent)
    segments={}
    overlay={SetAllPoints=noop,EnableMouse=noop,SetFrameLevel=noop,
        Show=function(self) self.visible=true end,Hide=function(self) self.visible=false end}
    function overlay:CreateLine(_,layer)
        local l={SetThickness=noop,SetColorTexture=function(self,r,g,b)self.rgb={r,g,b}end,SetStartPoint=function(self,_,_,x,y)self.start={x,y}end,
            SetEndPoint=function(self,_,_,x,y)self.finish={x,y}end,
            Show=function(self)self.visible=true end,Hide=function(self)self.visible=false end}
        if layer=="OVERLAY" then segments[#segments+1]=l end
        return l
    end
    function overlay:CreateFontString() return {SetShadowOffset=noop,SetText=function(_,txt) surfaces[parent].overlay.lastText=txt end,SetPoint=noop,
        SetTextColor=noop,ClearAllPoints=noop,Show=noop,Hide=noop} end
    surfaces[parent]={overlay=overlay,segments=segments}
    return overlay
end
local path={waypoints={}}
for i=0,700 do path.waypoints[i+1]={map=i<350 and 20 or 21,x=i<350 and .2+i/1500 or (i-350)/1000,y=.6+i%2*.0005} end
local quest=18
local player=path.waypoints[1]
local goal=path.waypoints[#path.waypoints]
local function provider(kind)
    local a={version=2,minor=13,NavVersion=function() return kind end,started=0}
    a.EstimateWalks=function(owner,from,targets,callback)
        assert(owner=="AutoTrack.QuestWalking" and from==player and targets[1]==goal)
        a.started=a.started+1
        if a.unavailable then return nil,"nodata" end
        callback({1300})
        return noop
    end
    a.WalkPath=function(owner,from,to,callback)
        assert(owner=="AutoTrack.QuestWalking" and from==player and to==goal)
        callback({waypoints=path.waypoints,yards=1300,navVersion=kind})
        return noop
    end
    return a
end
local spf,road=provider("spf"),provider("road")
ShortestPathForever={API=spf}
function AT.GetQuestNavigationID() return quest end
function AT.GetFocusedQuestRouteTargets()return quest,{goal}end
function AT.GetRoadWalkingAPI()return road end
local now=1
function GetTime()return now end
assert(loadfile("NQT/Walking.lua"))("NQT",AT)
local result,selected,status=AT.GetFocusedQuestWalkingPath(quest,player,1000,1000)
assert(result and result.navVersion=="road" and #result.waypoints==701 and selected==goal and status=="routed")
assert(spf.started==0 and road.started==1)
assert(loadfile("NQT/WorldRoute.lua"))("NQT",AT)
continent=true
AT.RenderWorldQuestRoute("routed",quest,{path=result,selected=goal,quest=quest,segment=1,fraction=.25})
assert(overlay.visible and #segments==700 and segments[700].visible)
assert(math.abs(segments[700].finish[1]-810)<.00001,"last segment reaches the other zone on the continent map")
assert(segments[1].start[1]>120,"trim already-walked part of the first segment")
visible=false
AT.RenderWorldQuestRoute("routed",quest,{path=result,selected=goal,quest=quest,segment=1,fraction=0})
assert(not overlay.visible)

visible=true
AT.RenderWorldQuestRoute("nodata",quest,{quest=quest,bearing=true,from=player,target=goal})
assert(overlay.visible and segments[1].visible and not segments[2].visible)
assert(math.abs(segments[1].finish[1]-810)<.00001,"shared bearing projects across zones")
AT.db.routeStraightFallback=false
AT.RenderWorldQuestRoute("nodata",quest,{quest=quest,bearing=true,from=player,target=goal})
assert(not segments[1].visible,"fallback Off hides the shared world-map bearing")
AT.RenderWorldQuestRoute("routed",quest,{path=result,selected=goal,quest=quest,segment=1,fraction=0})
assert(segments[1].visible and segments[700].visible,"fallback Off does not disable the world walking route")
AT.db.routeStraightFallback=true
function AT.IsQuestTurnInNavigation()return true end
AT.RenderWorldQuestRoute("nodata",quest,{quest=quest,bearing=true,from=player,target=goal})
assert(segments[1].rgb[2]==1 and segments[1].rgb[1]<.5,"straight turn-in line is green")
result.nearbyApproach=true
AT.RenderWorldQuestRoute("routed",quest,{path=result,selected=goal,quest=quest,segment=1,fraction=0})
assert(overlay.lastText=="WALKING ROUTE","the world map does not show the nearby approach label")
result.nearbyApproach=nil
AT.RenderWorldQuestRoute("arrival",quest,nil)
assert(not overlay.visible)
assert(spf.started==0,"do not call the external provider even when installed")
-- Native map data may not have populated when a route was first painted.
-- Initially none of the neighboring-zone vertices can be projected.
local getWorld=C_Map.GetWorldPosFromMapPos
local blocked,attempts=true,0
C_Map.GetWorldPosFromMapPos=function(m,p)
    if m==21 then attempts=attempts+1;if blocked then return end end
    return getWorld(m,p)
end
local transient={waypoints=path.waypoints}
local args={path=transient,selected=goal,quest=quest,segment=1,fraction=0}
AT.RenderWorldQuestRoute("routed",quest,args)
assert(segments[349].visible and not segments[350].visible,"never bridge a projection failure")
attempts=0
AT.RenderWorldQuestRoute("routed",quest,args)
assert(attempts<=2,"do not reproject all the failed vertices every refresh")
blocked=false;now=now+3;attempts=0
AT.RenderWorldQuestRoute("routed",quest,args)
assert(segments[350].visible and attempts<=26,"nearby geometry recovers with bounded work even for a long route")
for i=1,20 do now=now+.3;AT.RenderWorldQuestRoute("routed",quest,args) end
assert(segments[700].visible and math.abs(segments[700].finish[1]-810)<.00001,
    "all later segments recover without reopening the map or reselecting the quest")
print("PASS transient native world-map projections recover via a bounded fair retry queue")
continent=false
function AT.IsQuestTurnInNavigation()return false end
function AT.GetQuestRouteDisplayPoint()return 20,.8,.7 end
function C_Map.GetPlayerMapPosition()return vec(.2,.6)end
local offscreen={waypoints={{map=20,x=1.2,y=.6},{map=20,x=1.5,y=.7}}}
AT.RenderWorldQuestRoute("routed",quest,{quest=quest,path=offscreen,segment=1,fraction=0})
assert(not segments[1].visible,"offscreen verified route must not be replaced by a direct line")
AT.db.routeStraightFallback=false
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(not segments[1].visible,"fallback Off also applies to the world-only estimate")
AT.db.routeStraightFallback=true
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(segments[1].visible,"the same world-only estimate appears when enabled")
continent=true

-- OpenMap v0.8.14 projects to host-map normalized coordinates but draws
-- combat terrain on a separate canvas while the native one is alpha zero.
local native=assert(surfaces[map])
local ownVisible,ownScale,ownLeft=false,1,0
local own={
    GetWidth=function() return 1200 end,GetHeight=function() return 800 end,
    GetFrameLevel=function() return 9201 end,IsVisible=function()return ownVisible end,
    GetRect=function()return ownLeft,0,1200,800 end,GetEffectiveScale=function()return ownScale end,
}
WorldMapFrame.ScrollContainer={
    GetRect=function()return 0,0,1200,800 end,
    GetEffectiveScale=function()return 1 end,
}
local function readOnly(t)
    return setmetatable(t,{__newindex=function()error("foreign UI mutation")end})
end
OpenMapAPI=readOnly({major=1,version=5,IsStitched=function()return true end,
    CanvasFromWorldPos=function(world,wx,wy) assert(world==0);return wx/2000,wy/1000 end,
    ArtTopLevel=function()return ownVisible and 9250 or 100 end})
local module=readOnly({OwnViewOn=function()return ownVisible end,
    OwnCanvas=function()return own,ownScale,9350,"HIGH" end})
OpenMap=readOnly({GetModule=function(self,key)assert(self==OpenMap and key=="worldmap");return module end})
local function lastVisible(segments)
    local n=0
    for _,s in ipairs(segments) do if s.visible then n=n+1 end end
    return n
end
ownVisible=true
AT.RenderWorldQuestRoute("routed",quest,args)
local active=assert(surfaces[own])
assert(not native.overlay.visible and active.overlay.visible and lastVisible(active.segments)==700,
    "when the map opens mid-combat the route draws on the active canvas")
assert(math.abs(active.segments[700].finish[1]-810)<.00001,"both canvases share exact projection")
ownScale=2
ownLeft=-120
AT.RenderWorldQuestRoute("routed",quest,args)
assert(active.overlay.visible and lastVisible(active.segments)<700,"zoom and pan clip against the active viewport")
ownVisible=false
AT.RenderWorldQuestRoute("routed",quest,args)
assert(native.overlay.visible and not active.overlay.visible and lastVisible(native.segments)==700,
    "restores stock host after combat without reopening or discarding route")
OpenMap=nil
OpenMapAPI.IsStitched=function()error("OpenMap reloading")end
AT.RenderWorldQuestRoute("routed",quest,args)
assert(native.overlay.visible,"an unavailable optional API must not suppress the native route")

print("PASS standalone road provider, full cross-zone walking path, shared bearing and OpenMap surface transitions")

-- A map opening during a provider transition must not index absent geometry.
AT.RenderWorldQuestRoute("routed",quest,{quest=quest,segment=1,fraction=0})
assert(not native.overlay.visible and native.overlay.lastText=="","missing completed route geometry is hidden")
AT.RenderWorldQuestRoute("nodata",quest,{quest=quest,bearing=true})
AT.RenderWorldQuestRoute("no_quest",nil,nil)
assert(not native.overlay.visible and native.overlay.lastText=="","no route or usable bearing stays quiet")
print("PASS incomplete and missing route shapes stay quiet on map open")

-- Transit advice works without fabricating a straight route or changing the target.
MapWise=nil;OpenMap=nil;OpenMapAPI=nil
visible=true;continent=true;quest=18
function AT.GetWalkingNavigationID() return quest,"waypoint" end
local activePin={map=21,x=.65,y=.55}
AT.GetSelectedUserWaypoint=function()return activePin end
AT.db.routeStraightFallback=false
function C_Map.GetPlayerMapPosition()return vec(.2,.6)end
local calls=0
AT.GetFlightRouteAdvice=function(from,to)
    calls=calls+1
    assert(from.map==20 and from.x==.2 and to==activePin)
    if to.x==.65 then return {instruction="Flight option: board at Sentinel Hill, fly to Darkshire."} end
end
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(native.overlay.visible and native.overlay.lastText:find("Sentinel Hill"))
assert(not native.segments[1].visible,"no transit suggestion is drawn as a walking line")
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(calls==1,"limit repeated flight calculations for an unchanged goal")
activePin={map=21,x=.7,y=.55}
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(calls==2 and not native.overlay.visible,"changing a waypoint cannot keep stale advice")
activePin={map=21,x=.65,y=.55}
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(native.overlay.visible)
AT.db.showQuestFlightAdvice=false
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(not native.overlay.visible and calls==3,"flight advice can be disabled")
print("PASS flight options in the world map with no bogus route and immediate invalidation")

AT.db.showQuestFlightAdvice=true
AT.db.routeStraightFallback=true
quest=95144
function AT.GetWalkingNavigationID() return quest end
local finish={map=21,x=.65,y=.55}
local bearing={quest=quest,bearing=true,from={map=20,x=.2,y=.6},target=finish}
AT.GetQuestRouteDisplayPoint=function() return 21,.65,.55 end
AT.GetFerryRouteAdvice=function(origin,dest,id)
    assert(id==95144 and origin.map==20 and dest==finish)
    return {mode="ferry",instruction="Take the ferry to Powderfuse Port"}
end
AT.RenderWorldQuestRoute("nodata",quest,bearing)
assert(native.overlay.visible and native.overlay.lastText:find("Powderfuse")
    and not native.segments[1].visible,"ferry cannot be shown with a cross-water walking bearing")
print("PASS ferry renders instructions rather than a direct walking line even with bearing enabled")
quest=95296
AT.GetQuestRouteDisplayPoint=function() end
AT.GetFerryRouteAdviceGoal=function(origin,id)
    assert(origin.map==20 and id==95296)
    return finish
end
AT.GetFerryRouteAdvice=function(origin,dest,id)
    assert(origin.map==20 and dest==finish and id==95296)
    return {mode="ferry",instruction="Take the ferry to Steamwheedle Port"}
end
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(native.overlay.visible and native.overlay.lastText:find("Steamwheedle"))
assert(not native.segments[1].visible,"a missing objective pin does not invent walking geometry")
print("PASS ferry advice works before the game exposes a customs objective pin")

-- A tracked objective may still exist while the player is inside a
-- Tanaris cave. Opening the map must not activate route projections,
-- create a canvas, measure it, or re-use the last outdoor route.
local mapReads,measurements=0,0
local oldMap=WorldMapFrame
local guardedCanvas={
    IsAnchoringRestricted=function() return true end,
    GetWidth=function() measurements=measurements+1;error("restricted geometry") end,
    GetHeight=function() measurements=measurements+1;error("restricted geometry") end,
    GetRect=function() measurements=measurements+1;error("restricted geometry") end,
}
local chart=71
WorldMapFrame={
    IsVisible=function() mapReads=mapReads+1;return true end,
    GetMapID=function()return chart end,
    GetCanvas=function()return guardedCanvas end,
}
OpenMapAPI={major=1,version=5,IsStitched=function() mapReads=mapReads+1;return false end,
    CanvasFromWorldPos=function()error("cannot project the cave")end}
AT.RenderWorldQuestRoute("interior",quest,nil)
assert(mapReads==0 and measurements==0 and not native.overlay.visible and native.overlay.lastText=="")
AT.db.routeStraightFallback=false
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(measurements==0 and not surfaces[guardedCanvas],"never measure a restricted map canvas")
chart=9971
local mapInfo=C_Map.GetMapInfo
C_Map.GetMapInfo=function(id)if id==9971 then return {mapType=5,parentMapID=71} end;return mapInfo(id) end
local original=WorldMapFrame.GetCanvas
WorldMapFrame.GetCanvas=function() measurements=measurements+1;return original() end
AT.RenderWorldQuestRoute("nodata",quest,nil)
assert(measurements==0,"a micro-map must not request outdoor route art, even with an unknown planner result")
WorldMapFrame=oldMap
print("PASS no-route cave open is inert; restricted and micro-map canvases bypass outdoor draw")

do
    local fresh={GetWidth=map.GetWidth,GetHeight=map.GetHeight,GetFrameLevel=map.GetFrameLevel}
    local getCanvas,make=WorldMapFrame.GetCanvas,CreateFrame
    local inspected,tries=0,0
    WorldMapFrame.GetCanvas=function()inspected=inspected+1;return fresh end
    CreateFrame=function(...)
        tries=tries+1
        local frame=make(...)
        if tries==1 then frame.CreateFontString=function() error("canvas became restricted during opening") end end
        return frame
    end
    AT.GetFlightRouteAdvice=nil; AT.db.routeStraightFallback=false; OpenMapAPI=nil
    AT.GetWalkingNavigationID=function()return quest,"nearby" end
    C_Map.GetMapInfo=function()return {mapType=3}end;visible=true
    AT.RenderWorldQuestRoute("no_quest",nil,nil)
    AT.RenderWorldQuestRoute("nodata",quest,nil)
    AT.RenderWorldQuestRoute("routed",quest,{quest=quest,segment=1})
    assert(inspected==0 and tries==0,"empty or invalid route must never construct a canvas")
    local good={quest=quest,path=result,segment=1,fraction=0}
    AT.RenderWorldQuestRoute("routed",quest,good)
    assert(tries==1 and not surfaces[fresh].overlay.visible,"failed canvas setup remains hidden")
    AT.RenderWorldQuestRoute("routed",quest,good)
    assert(tries==2 and surfaces[fresh].overlay.visible,"valid route retries and recovers after partial setup")
    AT.RenderWorldQuestRoute("no_quest",nil,nil)
    assert(not surfaces[fresh].overlay.visible)
    CreateFrame,WorldMapFrame.GetCanvas=make,getCanvas
    print("PASS opening an empty map does not touch its canvas; transient setup failure recovers when a route arrives")
end

-- Outdoors can still return a temporary missing route during zone load;
-- a cave room may also report indoors before the planner returns interior.
-- With a tracked quest, fallback enabled and an empty snapshot, neither
-- case should construct a world-map route surface that cannot draw.
do
    local oldCanvas, oldIndoor = WorldMapFrame.GetCanvas, IsIndoors
    local oldPosition = C_Map.GetPlayerMapPosition
    local inspected = 0
    WorldMapFrame.GetCanvas = function() inspected = inspected + 1; return map end
    AT.db.routeStraightFallback = true
    IsIndoors = function() return true end
    AT.RenderWorldQuestRoute("nodata",quest,nil)
    assert(inspected==0,"indoor no-route fallback cannot render and must not touch the canvas")
    IsIndoors = function() return false end
    C_Map.GetPlayerMapPosition = nil
    AT.RenderWorldQuestRoute("nodata",quest,nil)
    assert(inspected==0,"no position API means there is no world-map fallback to draw")
    WorldMapFrame.GetCanvas, IsIndoors, C_Map.GetPlayerMapPosition = oldCanvas, oldIndoor, oldPosition
    print("PASS world map skips impossible straight fallback without touching the canvas")
end
