local AT={}
local turnIn=false
AT.IsQuestTurnInNavigation=function() return turnIn end
local function nop() end
local function makeLayer(level)
    return {GetWidth=function()return 100 end,GetHeight=function()return 100 end,
        GetFrameLevel=function()return level end,IsVisible=function(self)return not self.hidden end}
end
local stock,terrain=makeLayer(2),makeLayer(12)
local overlays={}; local writes=0
CreateFrame=function(_,_,parent)
    local overlay={parent=parent,SetAllPoints=nop,EnableMouse=nop,
        SetFrameLevel=function(self,level)self.level=level end,parts={}}
    function overlay:CreateFontString()
        return {SetShadowOffset=nop,SetText=function(_,value) self.legendText=value end,SetTextColor=nop,SetPoint=nop,ClearAllPoints=nop,Show=nop,Hide=nop}
    end
    function overlay:CreateLine(_,layer)
        local line={SetThickness=function(self,n)writes=writes+1;self.thickness=n end,SetColorTexture=function(self,...)writes=writes+1;self.color={...}end,
            SetStartPoint=function(self,_,_,x,y)writes=writes+1;self.x=x;self.y=y end,
            SetEndPoint=function(self,_,_,x,y)writes=writes+1;self.endX=x;self.endY=y end,
            Show=function(self)writes=writes+1;self.shown=true end,Hide=function(self)writes=writes+1;self.shown=false end}
        if layer=="OVERLAY" then self.parts[#self.parts+1]=line end
        return line
    end
    function overlay:Hide() self.shown=false end
    function overlay:Show() self.shown=true end
    overlays[parent]=overlay
    return overlay
end
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return 120 end,GetCanvas=function()return stock end}
CreateVector2D=function(x,y)
    return {GetXY=function()return x,y end}
end
C_Map={
    GetBestMapForUnit=function()return 120 end,
    GetMapInfo=function()return {mapType=3}end,
    GetWorldPosFromMapPos=function(map,p)
        local x,y=p:GetXY();return 0,CreateVector2D(x+(map==121 and .5 or 0),y)
    end
}
local mapWiseDB={map="riverglades",mode="terrain"}
local state={canvas=stock,view=terrain,container={},active=true}
local viewRight=1
state.Viewport=function()return {-.2,0,viewRight,1},2 end
MapWiseAPI={Map=state,UI={frame=makeLayer(5)},Integration={native=WorldMapFrame},db=mapWiseDB,RouteUI={}}
local projectCount=0
MapWiseAPI.RouteUI.Projection=function(_,p)
    assert(p.c==0)
    projectCount=projectCount+1
    return p.x-(mapWiseDB.mode=="paper" and .1 or 0),p.y+.1
end
assert(loadfile("NQT/WorldRoute.lua"))("NQT",AT)
local route={quest=20, path={waypoints={{map=120,x=.1,y=.15},{map=120,x=.4,y=.15},{map=121,x=.2,y=.35}}},
    segment=1,fraction=.5,selected={map=121,x=.2,y=.35}}
AT.RenderWorldQuestRoute("routed",20,route)
local overlay=assert(overlays[terrain])
assert(overlay.shown and not overlays[stock] and overlay.level>12 and projectCount>=3)
assert(#overlay.parts==2 and math.abs(overlay.parts[1].x-25)<.00001)
assert(math.abs(overlay.parts[2].endX-70)<.00001 and math.abs(overlay.parts[2].endY+45)<.00001)
assert(overlay.parts[1].color[1]==1 and overlay.parts[1].color[2]==.85,"in-progress is yellow")
turnIn=true
AT.RenderWorldQuestRoute("routed",20,route)
assert(overlay.parts[1].color[2]==1 and overlay.parts[1].color[1]==.32,"ready turn-in is green")
mapWiseDB.mode="paper"
viewRight=.5
AT.RenderWorldQuestRoute("routed",20,route)
assert(math.abs(overlay.parts[1].x-15)<.00001,"display-mode changes invalidate projection cache")
assert(math.abs(overlay.parts[2].endX-50)<.00001,"continue to edge of visible area, not beyond it")
MapWiseAPI.UI.frame.hidden=true
AT.RenderWorldQuestRoute("routed",20,route)
assert(not overlay.shown and overlays[stock].shown and overlays[stock].parts[1].color[2]==1)
MapWiseAPI.UI.frame.hidden=false
AT.RenderWorldQuestRoute("routed",20,route)
assert(overlays[terrain]==overlay and not overlays[stock].shown and overlay.shown,"switching surfaces reuses the inert overlay")
-- An independently visible MapWise canvas can render while the native frame is hidden.
WorldMapFrame.IsVisible=function()return false end
AT.RenderWorldQuestRoute("routed",20,route)
assert(overlay.shown and overlay.parts[1].shown,"visible MapWise must not depend on native frame visibility")
-- Bearings aimed outside the viewport continue as one solid segment to its edge.
AT.GetQuestTurnInPoint=function()return 121,.2,.35 end
C_Map.GetPlayerMapPosition=function()return CreateVector2D(.2,.2) end
AT.RenderWorldQuestRoute("planning",20,nil)
assert(overlay.shown and not overlay.parts[1].shown and not overlay.parts[2].shown)
assert(overlay.legendText=="TURN-IN LOCATION  |  PLANNING WALKING ROUTE")
AT.RenderWorldQuestRoute("offmesh",20,nil)
assert(overlay.shown and overlay.parts[1].shown and not overlay.parts[2].shown)
assert(math.abs(overlay.parts[1].endX-50)<.00001 and overlay.parts[1].color[2]==1 and overlay.parts[1].color[1]==.32)
assert(overlay.legendText=="","an unobstructed fallback line no longer carries a caption")
local bearing={quest=20,bearing=true,from={map=120,x=.2,y=.2},target={map=120,x=.8,y=.8}}
AT.RenderWorldQuestRoute("offmesh",20,bearing)
assert(overlay.shown and overlay.parts[1].shown and overlay.legendText=="","snapshot fallback is also caption-free")
AT.RenderWorldQuestRoute("no_quest",nil,nil)
assert(not overlay.shown)
print("PASS MapWise shares full NQT route, clips on the visible terrain, reprojects when switching map mode, and matches yellow/green stock colors")

-- Test the actual stock viewport as well, including offsets used for panning.
MapWiseAPI.UI.frame.hidden=true
WorldMapFrame.IsVisible=function()return true end
WorldMapFrame.ScrollContainer={GetRect=function()return 30,20,20,60 end,GetEffectiveScale=function()return 1 end}
stock.GetEffectiveScale=function()return 2 end
stock.GetRect=function()return 0,0,100,100 end
C_Map.GetMapPosFromWorldPos=function(_,vec,map)return map,vec end
route.path.waypoints={{map=120,x=.05,y=.7},{map=120,x=.2,y=.7},{map=120,x=.5,y=.7}}
route.fraction=0
AT.RenderWorldQuestRoute("routed",20,route)
local layer=overlays[stock]
assert(layer.shown and #layer.parts==2)
assert(math.abs(layer.parts[1].x-15)<.00001 and math.abs(layer.parts[2].endX-25)<.00001)
assert(layer.parts[1].thickness==.825,"retain readable screen-pixel line weight during stock zoom")
local previous=writes
AT.RenderWorldQuestRoute("routed",20,route)
assert(writes==previous,"unchanged view does not re-anchor or repaint native route lines")
route.fraction=.8
AT.RenderWorldQuestRoute("routed",20,route)
assert(writes-previous==2 and math.abs(layer.parts[1].x-17)<.00001,"route progress moves only its first glow and line anchor")
print("PASS native zoom/pan clipping, line weight, and redraw work bounded to changed native properties")

function AT.GetQuestNavigationID()return 20,"guide" end
function AT.GetLevelGuideRoutePoint()return 20,120,.21,.7,"Known Giver" end
C_Map.GetPlayerMapPosition=nil
C_QuestLog={GetNextWaypointForMap=function()error("do not replace an explicitly tracked quest start")end}
turnIn=false
AT.RenderWorldQuestRoute("routed",20,route)
assert(layer.legendText=="WALK TO QUEST START")
AT.RenderWorldQuestRoute("planning",20,nil)
assert(layer.legendText=="QUEST START  |  PLANNING WALKING ROUTE","keep selected giver when terrain route is unavailable")
print("PASS Level Guide world overlay preserves explicit quest-giver destination")

-- A tracked user waypoint shares routed geometry on stock and MapWise,
-- but no fit/POI failure should manufacture a straight line.
local waypoint,scope={map=120,x=.48,y=.55},true
AT.GetWalkingNavigationID=function()if scope then return -1,"waypoint" end end
AT.GetSelectedUserWaypoint=function()return waypoint end
AT.IsQuestTurnInNavigation=function()error("waypoint must not query quest status")end
local snap={quest=-1,path=route.path,segment=1,fraction=0,selected=waypoint}
WorldMapFrame.IsVisible=function()return true end
MapWiseAPI.UI.frame.hidden=true
AT.RenderWorldQuestRoute("routed",-1,snap)
local native=assert(overlays[stock])
assert(native.shown and native.parts[1].shown and native.legendText=="WALK TO WAYPOINT")
assert(native.parts[1].color[1]==.25 and native.parts[1].color[3]==1,"stock waypoint is blue")
MapWiseAPI.UI.frame.hidden=false
AT.RenderWorldQuestRoute("routed",-1,snap)
assert(overlay.shown and overlay.parts[1].shown and overlay.legendText=="WALK TO WAYPOINT")
assert(overlay.parts[1].color[1]==.25 and overlay.parts[1].color[3]==1,"MapWise waypoint is blue")
AT.RenderWorldQuestRoute("offmesh",-1,nil)
assert(not overlay.shown and not overlay.parts[1].shown and overlay.legendText=="",
    "MapWise clears the old line and caption when no route is drawable")
MapWiseAPI.UI.frame.hidden=true
AT.RenderWorldQuestRoute("offmesh",-1,nil)
assert(not native.shown and not native.parts[1].shown and native.legendText=="",
    "stock map also clears stale no-route art and caption")
assert(AT.GetSelectedUserWaypoint()==waypoint,"silencing the no-route overlay does not clear the waypoint")
MapWiseAPI.UI.frame.hidden=false
local direct={quest=-1,bearing=true,service=true,from={map=120,x=.2,y=.4},target=waypoint}
AT.RenderWorldQuestRoute("planning",-1,direct)
assert(overlay.shown and overlay.parts[1].shown and overlay.legendText=="DIRECT TO SERVICE")
MapWiseAPI.UI.frame.hidden=true
WorldMapFrame.ScrollContainer=nil
AT.RenderWorldQuestRoute("offmesh",-1,direct)
assert(native.shown and native.parts[1].shown and native.legendText=="DIRECT TO SERVICE")
assert(native.parts[1].color[1]==.25 and native.parts[1].color[3]==1,"direct service bearing is blue")
AT.RenderWorldQuestRoute("not_walking",-1,direct)
assert(not native.shown and not overlay.shown,"paused travel cannot reuse a service bearing on either world map")
assert(AT.GetSelectedUserWaypoint()==waypoint,"travel never clears a selected waypoint")
scope=false
AT.RenderWorldQuestRoute("no_quest",nil,nil)
assert(not native.shown and not overlay.shown)
print("PASS a tracked map waypoint shares verified walking geometry on both world map styles, and never shows fallback bearing")


-- A verified route across a stock-zone edge can be clipped at the edge
-- even when native inverse coordinates refuse every off-chart sample.
assert(loadfile("NQT/Route.lua"))("NQT",AT)
AT.GetWalkingNavigationID=function()return 20,"order"end
AT.IsQuestTurnInNavigation=function()return false end
MapWiseAPI.UI.frame.hidden=true
WorldMapFrame.IsVisible=function()return true end
WorldMapFrame.ScrollContainer=nil
local distant=0
C_Map.GetWorldPosFromMapPos=function(m,p)
 local a,b=p:GetXY()
 return m==121 and distant or 0,CreateVector2D((a+(m==121 and 1 or 0))*1000,b*1000)
end
C_Map.GetMapPosFromWorldPos=function(_,p,m)
 local a,b=p:GetXY()
 if m==120 and a>=0 and a<=1000 then return m,CreateVector2D(a/1000,b/1000) end
end
local function crossing()
 return {quest=20,path={waypoints={{map=120,x=.96,y=.7},{map=121,x=.04,y=.7}}},
    segment=1,fraction=0}
end
AT.RenderWorldQuestRoute("routed",20,crossing())
assert(layer.parts[1].shown and math.abs(layer.parts[1].x-96)<.00001
 and math.abs(layer.parts[1].endX-100)<.00001,"clip verified line to the stock zone's edge")
distant=1
AT.RenderWorldQuestRoute("routed",20,crossing())
assert(not layer.parts[1].shown,"do not project a line from a different world")
print("PASS world-map route clips to the zone edge without a native inverse outside that zone")

-- Measurement at the actual MapWise route-render entry point. A temporary
-- provider projection gap must never be bridged or hot-loop the whole path.
local clock,calls,live=10,0,false
GetTime=function() return clock end
MapWiseAPI.UI.frame.hidden=false
MapWiseAPI.RouteUI.Projection=function(_,p)
    calls=calls+1
    if live then return p.x/1000,p.y/1000 end
end
viewRight=1
local routePoints={}
for i=1,96 do routePoints[i]={map=120,x=i/100,y=.5} end
local temporary={quest=20,path={waypoints=routePoints},segment=1,fraction=0}
AT.RenderWorldQuestRoute("routed",20,temporary)
assert(calls==96 and not overlay.shown,"initial projection gap must keep route straight-line fallback off")
for _=1,8 do AT.RenderWorldQuestRoute("routed",20,temporary) end
assert(calls==96,"unavailable MapWise projection must not be retried every paint")
clock=clock+.36;AT.RenderWorldQuestRoute("routed",20,temporary)
assert(calls==120 and not overlay.shown,"only 24 vertices retry; no line bridges missing geometry")
live=true
for _=1,5 do
    clock=clock+.36
    local before=calls
    AT.RenderWorldQuestRoute("routed",20,temporary)
    assert(calls-before<=24,"recovery work remains bounded")
end
assert(overlay.shown and overlay.parts[95].shown and math.abs(overlay.parts[95].endX-96)<1e-6)
local settled=calls
AT.RenderWorldQuestRoute("routed",20,temporary);assert(calls==settled,"a stable route stays cached")
print("PASS MapWise world-route projection gaps bounded to 24 retries/paint, complete geometry recovers, no gap bridging")
