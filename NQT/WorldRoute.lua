local _, AT = ...
local overlay, canvas, legend, lines
local projectedPath, projectedMap, points
local stitch,viewBounds,mapWise,mapWiseKey
local surfaces={}

local function clean(v)
    return not issecretvalue or not issecretvalue(v)
end
local function finite(v)
    return clean(v) and type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if not ok then return end
    if not clean(a) then a=nil end
    if not clean(b) then b=nil end
    if not clean(c) then c=nil end
    if not clean(d) then d=nil end
    return a,b,c,d
end
-- A pcall cannot prevent a protected measurement from emitting a client
-- warning. Check the live surface before attempting any frame geometry.
local function measurable(frame)
    return clean(frame) and frame
        and call(frame.IsForbidden,frame)~=true
        and (not frame.CanBeAccessedInContext or call(frame.CanBeAccessedInContext,frame)==true)
        and (not frame.IsAnchoringRestricted or call(frame.IsAnchoringRestricted,frame)==false)
end
-- MapWise replaces the world-map projection with its own terrain/paper
-- canvas. Reuse its exposed projection; do not change its current journey.
local function mapWiseSurface(map)
    local api=MapWiseAPI
    if not clean(api) or type(api)~="table" then return end
    local m=api.Map
    local r=api.RouteUI
    local db=api.db
    local ui=api.UI and api.UI.frame
    if not (m and m.view and m.canvas and m.container and r and type(r.Projection)=="function"
        and db and ui and call(ui.IsVisible,ui) and call(m.view.IsVisible,m.view)
        and (not api.Integration or not api.Integration.native or api.Integration.native==map)
        and not (api.Instances and api.Instances.active)) then return end
    return api,m,r,db
end
function AT.IsOpenMapPadSurfaceActive()
    local api,addon=OpenMapAPI,OpenMap
    if not clean(api) or type(api)~="table" or not finite(api.major) or api.major~=1
        or not clean(addon) or type(addon)~="table" then return false end
    local mod=call(addon.GetModule,addon,"worldmap",true)
    -- v0.8.15's controller surface hides Blizzard's canvas and does not
    -- expose its own canvas or a matching projection. It is not OwnView.
    return clean(mod) and type(mod)=="table" and call(mod.PadViewOn)==true or false
end

-- OpenMap 0.8.14 can draw its stitched combat view on a separate
-- canvas, leaving the stock scroll child fully transparent. Its public
-- projection still yields the host-canvas normalized coordinates used by
-- both surfaces. Read the alternate frame only; never edit map pins,
-- install hooks on OpenMap, or call Blizzard's protected map methods.
local function openMapSurface(map,usingMapWise)
    if usingMapWise then return end
    local api=OpenMapAPI
    if not clean(api) or type(api)~="table" or not finite(api.major) or api.major~=1
        or not finite(api.version) or api.version<2 then return end
    local addon=OpenMap
    local mod=clean(addon) and type(addon)=="table" and call(addon.GetModule,addon,"worldmap")
    local owns=clean(mod) and type(mod)=="table" and call(mod.OwnViewOn)==true
    local stitched=type(api.CanvasFromWorldPos)=="function" and call(api.IsStitched)==true
    if not owns then
        if stitched then return api end
        return
    end
    -- OpenMap has explicitly switched away from Blizzard. A temporarily
    -- missing/restricted combat canvas or projection cannot authorize drawing
    -- on the hidden stock canvas, even though its parent still looks visible.
    if stitched then
        local host,_,pinLevel=call(mod.OwnCanvas)
        local port=map and map.ScrollContainer
        if measurable(host) and type(host.GetWidth)=="function"
            and call(host.IsVisible,host)==true and port then
            return api,host,port,pinLevel
        end
    end
    return nil,nil,nil,nil,true
end

local function fraction(x,y)
    return finite(x) and finite(y) and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0)
end
local function mapKind(id)
    local info=C_Map and call(C_Map.GetMapInfo,id)
    if clean(info) and type(info)=="table" and finite(info.mapType) then return info.mapType,info.parentMapID end
end
local function outdoor(id)
    local kind=mapKind(id)
    return kind==(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
end
local function project(src,x,y,dst,allowSibling,chart)
    if not finite(src) or not finite(x) or not finite(y) then return end
    if src==dst and not stitch and not mapWise then return x,y end
    if not (CreateVector2D and C_Map.GetWorldPosFromMapPos) then return end
    if mapWise then
        local world,vec=call(C_Map.GetWorldPosFromMapPos,src,CreateVector2D(x,y))
        if not finite(world) or not clean(vec) or not vec then return end
        local wx,wy=call(vec.GetXY,vec)
        if not finite(wx) or not finite(wy) then return end
        local a,b=call(mapWise.Projection,mapWise,{c=world,x=wx,y=wy})
        if finite(a) and finite(b) then return a,b end
        return
    end
    if stitch then
        local world,vec=call(C_Map.GetWorldPosFromMapPos,src,CreateVector2D(x,y))
        if not finite(world) or not clean(vec) or not vec then return end
        local wx,wy=call(vec.GetXY,vec)
        if not finite(wx) or not finite(wy) then return end
        local a,b=call(stitch.CanvasFromWorldPos,world,wx,wy)
        if finite(a) and finite(b) then return a,b end
        return
    end
    if not C_Map.GetMapPosFromWorldPos then return end
    local srcKind,parent=mapKind(src)
    local dstKind,dstParent=mapKind(dst)
    -- A solved native path can carry vertices on the parent continent
    -- while the local inverse loads. Only project a verified walk into
    -- its indicated child zone. Never use these vertices as a bearing.
    local parentVertex=chart and allowSibling and srcKind==2 and dstKind==3 and dstParent==src
    if not parentVertex and (srcKind~=3 or not (dstKind==1 or dstKind==2 or allowSibling and dstKind==3)) then return end
    if dstKind~=3 then
        for _=1,8 do
            if parent==dst then break end
            if not finite(parent) or parent<1 then return end
            local _,ancestor=mapKind(parent)
            parent=ancestor
        end
        if parent~=dst then return end
    end
    local world, vec=call(C_Map.GetWorldPosFromMapPos,src,CreateVector2D(x,y))
    if not finite(world) or not clean(vec) or not vec then return end
    local id,dstVec=call(C_Map.GetMapPosFromWorldPos,world,vec,dst)
    if not finite(id) or id~=dst or not clean(dstVec) or not dstVec then
        if chart and dstKind==3 and AT.ProjectRouteZoneBoundary then return AT.ProjectRouteZoneBoundary(world,vec,dst,chart) end
        return
    end
    local a,b=call(dstVec.GetXY,dstVec)
    if not (finite(a) and finite(b)) then return end
    if parentVertex then
        -- The native inverse can return a chart that doesn't describe the
        -- requested world at this point. Check its round trip before use.
        local back,backVec=call(C_Map.GetWorldPosFromMapPos,dst,CreateVector2D(a,b))
        if back~=world or not backVec then return end
        local wx,wy=call(vec.GetXY,vec)
        local bx,by=call(backVec.GetXY,backVec)
        if not (finite(wx) and finite(wy) and finite(bx) and finite(by))
            or (wx-bx)^2+(wy-by)^2>1 then return end
    end
    return a,b
end

-- Clip across visible map bounds without connecting missing or unsupported segments.
local function clip(ax,ay,bx,by)
    local left,right,top,bottom=viewBounds[1],viewBounds[2],viewBounds[3],viewBounds[4]
    local lowX,highX=math.min(ax,bx),math.max(ax,bx)
    local lowY,highY=math.min(ay,by),math.max(ay,by)
    if highX<left or lowX>right or highY<top or lowY>bottom then return end
    if lowX>=left and highX<=right and lowY>=top and highY<=bottom then return ax,ay,bx,by end
    -- The segment overlaps the view but crosses at least one edge. Clip
    -- each axis as a parametric interval without a closure per segment.
    local lo,hi,dx,dy=0,1,bx-ax,by-ay
    if dx>0 then
        lo,hi=math.max(lo,(left-ax)/dx),math.min(hi,(right-ax)/dx)
    elseif dx<0 then
        lo,hi=math.max(lo,(right-ax)/dx),math.min(hi,(left-ax)/dx)
    end
    if dy>0 then
        lo,hi=math.max(lo,(top-ay)/dy),math.min(hi,(bottom-ay)/dy)
    elseif dy<0 then
        lo,hi=math.max(lo,(bottom-ay)/dy),math.min(hi,(top-ay)/dy)
    end
    if lo<hi then return ax+dx*lo,ay+dy*lo,ax+dx*hi,ay+dy*hi end
end
local function line(i,w,h,ax,ay,bx,by,isRoute,turnIn,artScale,waypoint)
    local x,y,u,v=clip(ax,ay,bx,by)
    if not x or (math.abs(x-u)+math.abs(y-v))<.00001 then return false end
    local region=lines[i]
    if not region then
        local glow=overlay:CreateLine(nil,"ARTWORK")
        region=overlay:CreateLine(nil,"OVERLAY")
        region.autoTrackGlow=glow
        lines[i]=region
    end
    local glow=region.autoTrackGlow
    if region.nqtScale~=artScale then
        region:SetThickness(1.65/artScale)
        glow:SetThickness(4/artScale)
        region.nqtScale=artScale
    end
    local style=waypoint and 3 or turnIn and 2 or isRoute and 1 or 0
    if region.nqtStyle~=style then
        if style==3 then
            region:SetColorTexture(.25,.65,1,1)
            glow:SetColorTexture(.12,.43,1,.36)
        elseif style==2 then
            region:SetColorTexture(.32,1,.22,1)
            glow:SetColorTexture(.22,.85,.14,.29)
        elseif style==1 then
            region:SetColorTexture(1,.85,.13,1)
            glow:SetColorTexture(1,.64,.08,.34)
        else
            region:SetColorTexture(1,.66,.29,1)
            glow:SetColorTexture(1,.47,.12,.28)
        end
        region.nqtStyle=style
    end
    -- Existing lines usually retain all or most of their geometry. Avoid
    -- resetting native anchor points every refresh just to redraw them.
    local a,b,c,d=x*w,-y*h,u*w,-v*h
    if a~=region.nqtX or b~=region.nqtY then
        glow:SetStartPoint("TOPLEFT",canvas,a,b)
        region:SetStartPoint("TOPLEFT",canvas,a,b)
        region.nqtX,region.nqtY=a,b
    end
    if c~=region.nqtEndX or d~=region.nqtEndY then
        glow:SetEndPoint("TOPLEFT",canvas,c,d)
        region:SetEndPoint("TOPLEFT",canvas,c,d)
        region.nqtEndX,region.nqtEndY=c,d
    end
    if not region.nqtShown then
        glow:Show();region:Show();region.nqtShown=true
    end
    return true
end
local function setup(parent)
    if parent==canvas and overlay and lines and legend then return true end
    local saved=surfaces[parent]
    if not saved then
        local nextOverlay
        local ok,nextLegend=pcall(function()
            nextOverlay=CreateFrame("Frame",nil,parent)
            nextOverlay:Hide()
            nextOverlay:SetAllPoints(parent)
            nextOverlay:EnableMouse(false)
            local base=call(parent.GetFrameLevel,parent)
            nextOverlay:SetFrameLevel((finite(base) and base or 0)+15)
            local caption=nextOverlay:CreateFontString(nil,"OVERLAY","GameFontHighlight")
            caption:SetPoint("TOP",parent,"TOP",0,-15)
            caption:SetShadowOffset(1,-1)
            return caption
        end)
        -- Optional canvas can be replaced or restricted mid-open. Never
        -- cache partial state; the next legitimate draw can retry cleanly.
        if not ok or not nextLegend then
            if nextOverlay then call(nextOverlay.Hide,nextOverlay) end
            return false
        end
        saved={nextOverlay,{},nextLegend}
        surfaces[parent]=saved
    end
    if overlay then AT.HideWorldQuestRoute() end
    canvas=parent
    overlay,lines,legend=unpack(saved)
    return true
end

local function objective(quest,id,guide)
    if guide then
        local ok,q,m,x,y=pcall(AT.GetLevelGuideRoutePoint)
        if ok and finite(q) and q==quest and finite(m) and fraction(x,y) then
            local px,py=project(m,x,y,id,false)
            if finite(px) and finite(py) and (stitch or mapWise or fraction(px,py)) then return px,py,m,nil,{map=m,x=x,y=y} end
        end
        return
    end
    if AT.IsQuestTurnInNavigation and AT.IsQuestTurnInNavigation(quest) then
        local m,x,y,provenance=call(AT.GetQuestTurnInPoint,quest,id)
        if finite(m) and fraction(x,y) then
            local px,py=project(m,x,y,id,false)
            if finite(px) and finite(py) and (stitch or mapWise or fraction(px,py)) then return px,py,m,provenance,{map=m,x=x,y=y} end
        end
        return
    end
    -- Prefer the displayed map's native quest marker to stale coordinates
    -- when the user has opened the destination map from another zone.
    local q=C_QuestLog
    if not stitch and not mapWise and q and q.GetNextWaypointForMap then
        local x,y=call(q.GetNextWaypointForMap,quest,id)
        if fraction(x,y) and (not AT.IsCompletedNativeQuestObjectivePoint
            or call(AT.IsCompletedNativeQuestObjectivePoint,quest,id,x,y)~=true) then
            return x,y,id,nil,{map=id,x=x,y=y}
        end
    end
    if not stitch and not mapWise and AT.GetNativeQuestRoutePointForMap then
        local x,y=AT.GetNativeQuestRoutePointForMap(quest,id)
        if fraction(x,y) and (not AT.IsCompletedNativeQuestObjectivePoint
            or call(AT.IsCompletedNativeQuestObjectivePoint,quest,id,x,y)~=true) then
            return x,y,id,nil,{map=id,x=x,y=y}
        end
    end
    if AT.GetQuestRouteDisplayPoint or AT.GetFocusedQuestRoutePoint then
        local qid,m,x,y
        if AT.GetQuestRouteDisplayPoint then qid=quest; m,x,y=AT.GetQuestRouteDisplayPoint(quest)
        else qid,m,x,y=AT.GetFocusedQuestRoutePoint() end
        if finite(qid) and qid==quest and fraction(x,y) then
            local px,py=project(m,x,y,id,false)
            if finite(px) and finite(py) and (stitch or mapWise or fraction(px,py)) then return px,py,m,nil,{map=m,x=x,y=y} end
        end
    end
    if q and q.GetQuestsOnMap then
        local rows=call(q.GetQuestsOnMap,id)
        if clean(rows) and type(rows)=="table" then
            for _,p in ipairs(rows) do
                if clean(p) and type(p)=="table" and finite(p.questID) and p.questID==quest
                    and fraction(p.x,p.y) then
                    local x,y=project(id,p.x,p.y,id,false)
                    if finite(x) and finite(y) then return x,y,id,nil,{map=id,x=p.x,y=p.y} end
                end
            end
        end
    end
end

function AT.HideWorldQuestRoute()
    if overlay then call(overlay.Hide,overlay) end
    if lines then
        for _,line in ipairs(lines) do
            if line.nqtShown then
                call(line.Hide,line)
                if line.autoTrackGlow then call(line.autoTrackGlow.Hide,line.autoTrackGlow) end
                line.nqtShown=false
            end
        end
    end
    if legend then call(legend.SetText,legend,"") end
end

function AT.ReleaseWorldQuestRouteState()
    AT.HideWorldQuestRoute()
    projectedPath,projectedMap,points=nil,nil,nil
    stitch,viewBounds,mapWise,mapWiseKey=nil,nil,nil,nil
end

local waypointControl,waypointHost,displayedWaypoint
function AT.UpdateWorldWaypointControl()
    if not (AT.db and AT.db.enabled~=false and CreateFrame and UIParent) then
        displayedWaypoint=nil
        if waypointControl then waypointControl:Hide() end
        return
    end
    local map=WorldMapFrame
    local _,m=mapWiseSurface(map)
    local host=m and m.view or map
    if not (measurable(host) and call(host.IsVisible,host)==true) then
        displayedWaypoint=nil
        if waypointControl then waypointControl:Hide() end
        return
    end
    if call(InCombatLockdown)==true and (not waypointControl or waypointHost~=host) then return end
    local target=call(AT.GetWorldWaypointClearTarget)
    if not target then
        displayedWaypoint=nil
        if waypointControl then waypointControl:Hide() end
        return
    end
    if not waypointControl then
        waypointControl=CreateFrame("Button",nil,host,"UIPanelButtonTemplate")
        waypointControl:SetSize(122,23)
        waypointControl:SetText("Clear Waypoint")
        waypointControl:SetScript("OnClick",function()
            if not displayedWaypoint or call(AT.ClearNavigationWaypoint,nil,true,displayedWaypoint)~=true then
                if UIErrorsFrame then call(UIErrorsFrame.AddMessage,UIErrorsFrame,"Couldn't clear the waypoint. Try again.",1,.3,.2) end
            end
            AT.UpdateWorldWaypointControl()
        end)
    end
    if waypointHost~=host then
        waypointHost=host
        waypointControl:SetParent(host)
        waypointControl:SetFrameStrata("TOOLTIP")
        local hostLevel=call(host.GetFrameLevel,host)
        waypointControl:SetFrameLevel((finite(hostLevel) and hostLevel or 0)+10)
        waypointControl:ClearAllPoints()
        waypointControl:SetPoint("BOTTOMRIGHT",host,"BOTTOMRIGHT",-24,39)
    end
    displayedWaypoint=target
    waypointControl:Show()
end

-- Travel advice is an optional step, not walking geometry. It never
-- changes the selected quest, waypoint, native taxi selection, or route line.
local lastFlight
function AT.GetTravelAdvicePoints(quest,kind,snapshot)
    if not C_Map or not finite(quest) or (quest<=0 and kind~="waypoint")
        or call(InCombatLockdown)==true or call(UnitOnTaxi,"player")==true then return end
    local playerMap=call(C_Map.GetBestMapForUnit,"player")
    if not finite(playerMap) or not outdoor(playerMap) then return end
    local p=call(C_Map.GetPlayerMapPosition,playerMap,"player")
    local px,py
    if clean(p) and p then px,py=call(p.GetXY,p) end
    if not fraction(px,py) then return end
    local target
    if kind=="waypoint" then
        target=call(AT.GetSelectedUserWaypoint)
    elseif clean(snapshot) and type(snapshot)=="table" and snapshot.quest==quest then
        target=snapshot.selected or snapshot.target
    end
    if not target then
        local m,x,y
        if kind=="guide" then
            local q
            q,m,x,y=call(AT.GetLevelGuideRoutePoint)
            if q~=quest then return end
        elseif call(AT.IsQuestTurnInNavigation,quest)==true then
            m,x,y=call(AT.GetQuestTurnInPoint,quest,playerMap)
        else
            m,x,y=call(AT.GetQuestRouteDisplayPoint,quest)
        end
        target={map=m,x=x,y=y}
    end
    local origin={map=playerMap,x=px,y=py}
    if kind~="waypoint" and kind~="guide" and clean(target) and type(target)=="table"
        and not (finite(target.map) and fraction(target.x,target.y)) then
        target=call(AT.GetFerryRouteAdviceGoal,origin,quest) or target
    end
    if not clean(target) or type(target)~="table" or not finite(target.map)
        or not fraction(target.x,target.y) or not outdoor(target.map) then return end
    return origin,target
end

local function flightInstruction(status,quest,kind,snapshot)
    if not AT.GetFlightRouteAdvice or (AT.db and AT.db.showQuestFlightAdvice==false)
        or status=="interior" or status=="hostile_settlement" then return end
    local origin,target=AT.GetTravelAdvicePoints(quest,kind,snapshot)
    if not origin then return end
    local playerMap=origin.map
    local now=call(GetTime) or 0
    local current=lastFlight
    if current and current.quest==quest and current.kind==kind and current.map==playerMap
        and current.status==status and current.goalMap==target.map and current.x==target.x and current.y==target.y
        and now>=current.at and now-current.at<.8 then return current.text,current.ferry end
    lastFlight={quest=quest,kind=kind,map=playerMap,status=status,at=now,goalMap=target.map,x=target.x,y=target.y}
    local advice
    if kind~="waypoint" and kind~="guide" then
        advice=call(AT.GetFerryRouteAdvice,origin,target,quest)
    end
    if not advice then advice=call(AT.GetFlightRouteAdvice,origin,target) end
    if clean(advice) and type(advice)=="table" and clean(advice.instruction)
        and type(advice.instruction)=="string" and advice.instruction~="" then
        lastFlight.text=advice.instruction
        lastFlight.ferry=advice.mode=="ferry"
        return lastFlight.text,lastFlight.ferry
    end
end

function AT.RenderWorldQuestRoute(status,quest,snapshot)
    local nav,kind=call(AT.GetWalkingNavigationID or AT.GetQuestNavigationID)
    local waypoint=kind=="waypoint" and finite(nav) and nav==quest
    local map=WorldMapFrame
    -- Cave/instance routes have no outdoor geometry. Do not query map
    -- providers, inspect the canvas, or create an overlay just to hide it.
    -- Preserve the explicit Nearby Services exception if it has a bearing.
    local serviceBearing=waypoint and clean(snapshot) and type(snapshot)=="table"
        and clean(snapshot.service) and snapshot.service and clean(snapshot.bearing) and snapshot.bearing==true
    call(AT.UpdateWorldWaypointControl)
    if status=="interior" and not serviceBearing then
        AT.HideWorldQuestRoute()
        return
    end
    if not (CreateFrame and C_Map and finite(quest) and (quest>0 or waypoint))
        or status=="arrival" or status=="disabled" or status=="no_quest" or status=="not_walking" then
        AT.HideWorldQuestRoute()
        return
    end
    -- Planning a flight or projecting caches with no visible world map
    -- cannot affect the minimap route or any on-screen advice.
    local mw,m,r,db=mapWiseSurface(map)
    local nativeVisible=map and call(map.IsVisible,map)
    if not mw and (not nativeVisible or AT.IsOpenMapPadSurfaceActive()) then AT.HideWorldQuestRoute(); return end
    local full=(status=="routed" or status=="road")
    local usable=clean(snapshot) and type(snapshot)=="table" and finite(snapshot.quest) and snapshot.quest==quest
    local walk=full and usable and clean(snapshot.path) and type(snapshot.path)=="table"
        and clean(snapshot.path.waypoints) and type(snapshot.path.waypoints)=="table"
        and finite(snapshot.segment) and snapshot.segment%1==0 and snapshot.segment>=1
        and snapshot.segment<#snapshot.path.waypoints and finite(snapshot.fraction)
        and snapshot.fraction>=0 and snapshot.fraction<=1
    if full and not walk then AT.HideWorldQuestRoute();return end
    local staging=usable and snapshot.caveStaging or quest==10 and call(AT.GetScrimshankStagingTarget,10,1446)
    local flight,ferry
    if not staging then flight,ferry=call(flightInstruction,status,quest,kind,snapshot) end
    local allowBearing=not staging and not ferry and (not AT.db or AT.db.routeStraightFallback~=false)
    local calculating=status=="planning" or status=="replan" or status=="loading"
    local bearingReady=usable and clean(snapshot.bearing) and snapshot.bearing==true
        and clean(snapshot.from) and type(snapshot.from)=="table" and clean(snapshot.target)
        and type(snapshot.target)=="table" and fraction(snapshot.from.x,snapshot.from.y) and fraction(snapshot.target.x,snapshot.target.y)
    local guide=finite(nav) and nav==quest and kind=="guide"
    local turnIn=not waypoint and call(AT.IsQuestTurnInNavigation,quest)
    if not walk and not flight and status~="cave_staging" and not (allowBearing and bearingReady) then
        if not calculating and (not allowBearing or waypoint or status=="position" or status=="turnin_missing"
            or status=="hostile_settlement" or not C_Map.GetPlayerMapPosition
            or call(IsIndoors)==true) then AT.HideWorldQuestRoute();return end
    end
    local id=map and call(map.GetMapID,map)
    if not finite(id) and m then id=call(C_Map.GetBestMapForUnit,"player") end
    if not finite(id) then AT.HideWorldQuestRoute();return end
    local kinds=Enum and Enum.UIMapType
    local kindOnMap=mapKind(id)
    if kindOnMap==(kinds and kinds.Dungeon or 4) or kindOnMap==(kinds and kinds.Micro or 5) then
        AT.HideWorldQuestRoute()
        return
    end
    local nextStitch,ownCanvas,ownPort,pinLevel,ownUnavailable=openMapSurface(map,r~=nil)
    if ownUnavailable then AT.HideWorldQuestRoute();return end
    local parent=m and m.view or ownCanvas or (map and call(map.GetCanvas,map))
    local sizeHost=m and m.canvas or parent
    if not measurable(parent) or not measurable(sizeHost) then AT.HideWorldQuestRoute();return end
    local w,h=call(sizeHost.GetWidth,sizeHost),call(sizeHost.GetHeight,sizeHost)
    if not finite(w) or not finite(h) or w<1 or h<1 then AT.HideWorldQuestRoute(); return end
    local changedSurface=parent~=canvas
    if not setup(parent) then AT.HideWorldQuestRoute();return end
    local nextKey=m and (tostring(parent)..":"..tostring(db.map)..":"..tostring(db.mode)..":"..tostring(m.active)
        ..":"..tostring(mw.PaperAtlas and mw.PaperAtlas.state)..":"..tostring(mw.Seamless and mw.Seamless.state))
    if mapWise~=r or mapWiseKey~=nextKey then
        mapWise,mapWiseKey=r,nextKey
        projectedPath,projectedMap,points=nil,nil,nil
    end
    if changedSurface or stitch~=nextStitch then
        stitch=nextStitch
        projectedPath,projectedMap,points=nil,nil,nil
    end
    viewBounds={0,1,0,1}
    local port=ownPort or (map and map.ScrollContainer)
    local canvasLevel=call(canvas.GetFrameLevel,canvas)
    local level=(finite(canvasLevel) and canvasLevel or 0)+15
    local artScale=1
    if m then
        local rect,scale=call(m.Viewport,m)
        local l,t,right,b
        if type(rect)=="table" then l,t,right,b=unpack(rect) end
        if finite(l) and finite(t) and finite(right) and finite(b) and right>l and b>t then
            viewBounds={l,right,t,b}
            if finite(scale) and scale>0 then artScale=math.max(1,scale) end
        elseif type(m.Viewport)=="function" then
            -- Active MapWise view is measurable only with a readable viewport;
            -- a transient or empty rectangle does not expose the full canvas.
            AT.HideWorldQuestRoute()
            return
        end
    else
        local art=stitch and call(stitch.ArtTopLevel)
        if finite(art) then level=math.max(level,art+2) end
        if ownCanvas and finite(pinLevel) then level=math.max(level,pinLevel+1) end
        local hasRectAPI=clean(port) and port and type(port.GetRect)=="function" and type(canvas.GetRect)=="function"
        if hasRectAPI and not measurable(port) then AT.HideWorldQuestRoute();return end
        if hasRectAPI then
            local l,b,pw,ph=call(port.GetRect,port)
            local cl,cb,_,ch=call(canvas.GetRect,canvas)
            local ps,cs=call(port.GetEffectiveScale,port),call(canvas.GetEffectiveScale,canvas)
            if finite(l) and finite(b) and finite(pw) and finite(ph) and pw>0 and ph>0
                and finite(cl) and finite(cb) and finite(ch) and finite(ps) and ps>0 and finite(cs) and cs>0 then
                local left,right=(l*ps-cl*cs)/(w*cs),((l+pw)*ps-cl*cs)/(w*cs)
                local top,bottom=((cb+ch)*cs-(b+ph)*ps)/(h*cs),((cb+ch)*cs-b*ps)/(h*cs)
                if not stitch then
                    left,right=math.max(0,left),math.min(1,right)
                    top,bottom=math.max(0,top),math.min(1,bottom)
                end
                -- A measured empty intersection is not an unknown viewport.
                -- Do not fall back to painting the entire canvas during a pan.
                if right<=left or bottom<=top then
                    AT.HideWorldQuestRoute()
                    return
                end
                viewBounds={left,right,top,bottom}
                artScale=math.max(1,cs/ps)
            else
                -- An unreadable live viewport is not the whole canvas.
                -- Keep the solved route and retry geometry next render.
                AT.HideWorldQuestRoute()
                return
            end
        end
    end
    if overlay.questRouteLevel~=level then
        overlay:SetFrameLevel(level)
        overlay.questRouteLevel=level
    end
    legend:ClearAllPoints()
    legend:SetPoint("TOP",canvas,"TOPLEFT",w*(viewBounds[1]+viewBounds[2])/2,-h*viewBounds[3]-15)
    local used,x,y,text=0
    if walk then
        local path=snapshot.path
        if path~=projectedPath or id~=projectedMap then
            projectedPath,projectedMap,points=path,id,{}
        end
        local first,last=snapshot.segment,#path.waypoints
        local now=GetTime and GetTime() or 0
        local function attempt(i)
            local pt=path.waypoints[i]
            if not clean(pt) or type(pt)~="table" then return end
            local u,v=project(pt.map,pt.x,pt.y,id,true,points)
            if u then points[i]={u,v}; return points[i] end
            points[i]=false
            local q=points.retry
            if not q then q={head=1,tail=0}; points.retry=q end
            q.tail=q.tail+1
            q[q.tail]={i,now+(mapWise and .35 or 2)}
        end
        -- Stock chart and MapWise projection data can both arrive late.
        -- Retry failed vertices in insertion order with a per-refresh cap.
        -- Valid vertices are never recalculated and gaps are never joined.
        local q=points.retry
        if q then
            for _=1,24 do
                local entry=q[q.head]
                if not entry or now<entry[2] then break end
                q[q.head]=nil
                q.head=q.head+1
                local i=entry[1]
                if i>=first then attempt(i) else points[i]=nil end
            end
            if q.head>q.tail then points.retry=nil end
        end
        local function at(i)
            local p=points[i]
            if p==nil then p=attempt(i) end
            if p then return p[1],p[2] end
        end
        local a,b=at(first)
        for i=first,last-1 do
            local u,v=at(i+1)
            if a and u then
                local startX,startY=a,b
                if i==first then
                    startX=a+(u-a)*snapshot.fraction
                    startY=b+(v-b)*snapshot.fraction
                end
                if line(used+1,w,h,startX,startY,u,v,true,turnIn,artScale,waypoint) then used=used+1 end
            end
            a,b=u,v
        end
        if used>0 then
            text=(snapshot.caveStaging and "CAVE STAGING POINT ONLY" or waypoint and "WALK TO WAYPOINT" or guide and "WALK TO QUEST START" or path.verifiedTurnInApproach and "WALK TO VERIFIED TURN-IN" or path.observedApproach and "WALK TO OBSERVED QUEST AREA" or status=="road" and "ROAD-AWARE WALK" or "WALKING ROUTE")
            if turnIn then
                local _,_,_,provenance=call(AT.GetQuestRouteDisplayPoint,quest)
                if provenance=="recorded NPC location" then text=text.."  |  RECORDED NPC" end
            end
        end
    else
        projectedPath,projectedMap,points=nil,nil,nil
    end
    if allowBearing and used==0 and bearingReady then
        local from,dst=snapshot.from,snapshot.target
        local ax,ay,bx,by
        if clean(from) and type(from)=="table" and clean(dst) and type(dst)=="table" then
            ax,ay=project(from.map,from.x,from.y,id,true)
            bx,by=project(dst.map,dst.x,dst.y,id,true)
        end
        if ax and bx and (not AT.IsFactionWalkSegmentSafe or AT.IsFactionWalkSegmentSafe(from,dst))
            and line(1,w,h,ax,ay,bx,by,false,turnIn,artScale,waypoint) then
            used=1
            if snapshot.service then text="DIRECT TO SERVICE" end
        end
    end
    if used==0 and (calculating or allowBearing and not full and not waypoint) then
        local source,provenance,destination
        if waypoint then
            local p=call(AT.GetSelectedUserWaypoint)
            if p then x,y=project(p.map,p.x,p.y,id,false) end
        else
            x,y,source,provenance,destination=objective(quest,id,guide)
        end
        if x then
            -- No-route overlays are silent; keep native pins and routing unchanged.
            if calculating then
                text=(waypoint and "WAYPOINT" or turnIn and (provenance=="recorded NPC location" and "RECORDED TURN-IN NPC" or "TURN-IN LOCATION") or guide and "QUEST START" or "QUEST OBJECTIVE").."  |  PLANNING WALKING ROUTE"
            end
            local player=call(C_Map.GetBestMapForUnit,"player")
            local comparable=player==source
            -- A cross-zone turn-in may be visible on a shared parent map.
            -- Require both zones to actually project on that map.
            if not comparable and turnIn and finite(player) and outdoor(player) and outdoor(source) then
                local root=call(C_Map.GetMapInfo,id)
                local kinds=Enum and Enum.UIMapType
                comparable=mapWise~=nil or root and (root.mapType==(kinds and kinds.Continent or 2))
            end
            -- A verified route can be completely offscreen or briefly
            -- fail projection. Never substitute a straight line for it.
            if allowBearing and status~="routed" and status~="road" and not calculating and not waypoint and status~="interior" and status~="hostile_settlement"
                and finite(player) and comparable and outdoor(player)
                and call(IsIndoors)~=true and C_Map.GetPlayerMapPosition then
                local p=call(C_Map.GetPlayerMapPosition,player,"player")
                if clean(p) and p and type(p.GetXY)=="function" then
                    local px,py=call(p.GetXY,p)
                    if fraction(px,py) and (not AT.IsFactionWalkSegmentSafe or destination and call(AT.IsFactionWalkSegmentSafe,{map=player,x=px,y=py},destination)==true) then
                        px,py=project(player,px,py,id,false)
                    else px,py=nil,nil end
                    if finite(px) and finite(py) then
                        if line(1,w,h,px,py,x,y,false,turnIn,artScale) then
                            used=1
                            text=nil
                        end
                    end
                end
            end
        end
    end
    for i=used+1,#lines do
        local hidden=lines[i]
        if hidden.nqtShown then
            hidden:Hide();hidden.autoTrackGlow:Hide();hidden.nqtShown=false
        end
    end
    text=status=="cave_staging" and "CAVE STAGING POINT  |  INDOOR ROUTE UNAVAILABLE" or flight or text
    legend:SetText(text or "")
    if flight then legend:SetTextColor(.62,.88,1)
    elseif waypoint then legend:SetTextColor(.40,.75,1)
    elseif turnIn then legend:SetTextColor(.42,1,.38) else legend:SetTextColor(1,.85,.30) end
    if text or used>0 then overlay:Show() else overlay:Hide() end
end

