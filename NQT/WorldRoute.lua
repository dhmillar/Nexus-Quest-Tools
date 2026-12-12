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
local function frameMember(frame,key)
    return frame[key]
end
local function permitsMeasurement(frame,key,expected)
    local ok,fn=pcall(frameMember,frame,key)
    if not ok or not clean(fn) then return false end
    if fn==nil then return true end -- Older clients may not expose this predicate.
    return call(fn,frame)==expected
end
local function measurable(frame)
    if not clean(frame) then return false end
    local kind=type(frame)
    return (kind=="table" or kind=="userdata")
        and permitsMeasurement(frame,"IsForbidden",false)
        and permitsMeasurement(frame,"CanBeAccessedInContext",true)
        and permitsMeasurement(frame,"IsAnchoringRestricted",false)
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
    if not clean(api) or type(api)~="table" or not finite(api.major) or api.major~=1 then return false end
    -- API 6 reports the visible surface. The legacy option can already be off
    -- while the controller canvas is still visible until the map closes.
    if finite(api.version) and api.version>=6 then
        local showing=call(api.Showing)
        if showing=="pad" then return true end
        if showing==false or showing=="stitched" then return false end
    end
    if not clean(addon) or type(addon)~="table" then return false end
    local mod=call(addon.GetModule,addon,"worldmap",true)
    -- v0.8.15's controller surface hides Blizzard's canvas and does not
    -- expose its own canvas or a matching projection. It is not OwnView.
    return clean(mod) and type(mod)=="table" and call(mod.PadViewOn)==true or false
end

-- OpenMap v0.8.17 uses a separate dungeon floor while Blizzard's
-- map ID can still be the outdoor host. Only a positive ownership
-- report suppresses outdoor art; an absent optional API is not ownership.
function AT.IsOpenMapDungeonSurfaceActive()
    local api,addon=OpenMapAPI,OpenMap
    if not clean(api) or type(api)~="table" or not finite(api.major) or api.major~=1
        or not clean(addon) or type(addon)~="table" then return false end
    local mod=call(addon.GetModule,addon,"worldmap",true)
    return clean(mod) and type(mod)=="table" and call(mod.DungeonViewShown)==true or false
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
    if clean(info) and type(info)=="table" then
        local kind=call(frameMember,info,"mapType")
        if finite(kind) then return kind,call(frameMember,info,"parentMapID") end
    end
end
local function outdoor(id)
    local kind=mapKind(id)
    return kind==(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
end
-- A native forward (0,0) may be a loading sentinel rather than world
-- origin. On third-party canvases it can project into a plausible interior
-- pixel. Keep a genuine world origin only with a matching source inverse.
local function trustedAddonWorldPoint(src,x,y,world,vec,wx,wy)
    if not finite(wx) or not finite(wy) then return false end
    if wx~=0 or wy~=0 then return true end
    if not fraction(x,y) or not C_Map.GetMapPosFromWorldPos then return false end
    local chart,pos=call(C_Map.GetMapPosFromWorldPos,world,vec,src)
    if not finite(chart) or chart~=src or not clean(pos) or not pos then return false end
    local a,b=call(pos.GetXY,pos)
    return fraction(a,b) and math.abs(a-x)<=.000001 and math.abs(b-y)<=.000001
end

local function project(src,x,y,dst,allowSibling,chart)
    if not finite(src) or not finite(x) or not finite(y) then return end
    if src==dst and not stitch and not mapWise then return x,y end
    if not (CreateVector2D and C_Map.GetWorldPosFromMapPos) then return end
    if mapWise then
        local world,vec=call(C_Map.GetWorldPosFromMapPos,src,CreateVector2D(x,y))
        if not finite(world) or not clean(vec) or not vec then return end
        local wx,wy=call(vec.GetXY,vec)
        if not trustedAddonWorldPoint(src,x,y,world,vec,wx,wy) then return end
        local a,b=call(mapWise.Projection,mapWise,{c=world,x=wx,y=wy})
        if finite(a) and finite(b) then return a,b end
        return
    end
    if stitch then
        local world,vec=call(C_Map.GetWorldPosFromMapPos,src,CreateVector2D(x,y))
        if not finite(world) or not clean(vec) or not vec then return end
        local wx,wy=call(vec.GetXY,vec)
        if not trustedAddonWorldPoint(src,x,y,world,vec,wx,wy) then return end
        local a,b=call(stitch.CanvasFromWorldPos,world,wx,wy)
        if finite(a) and finite(b) then return a,b end
        return
    end
    if not C_Map.GetMapPosFromWorldPos then return end
    local srcKind,parent=mapKind(src)
    local dstKind,dstParent=mapKind(dst)
    -- A solved native path can carry vertices on the parent continent
    -- while the local inverse loads. Only project a verified walk into
    -- its indicated child zone. Only request this for verified route vertices.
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
    if chart and allowSibling and dstKind==3 and AT.GetRouteProjectionWorld then
        local destinationWorld=AT.GetRouteProjectionWorld(dst,chart)
        if finite(destinationWorld) and world~=destinationWorld then return end
    end
    local id,dstVec
    local cold=chart and chart.coldForward
    if cold then
        local ok
        ok,id,dstVec=pcall(C_Map.GetMapPosFromWorldPos,world,vec,dst)
        if not ok or not clean(id) or not clean(dstVec) then return end
    else id,dstVec=call(C_Map.GetMapPosFromWorldPos,world,vec,dst) end
    local a,b
    if finite(id) and id==dst and clean(dstVec) and dstVec then
        a,b=call(dstVec.GetXY,dstVec)
    end
    if cold then
        local blank=id==nil and dstVec==nil or id==dst and (dstVec==nil or a==0 and b==0)
        if blank and (dstKind==2 or dstKind==3) then
            chart.coldAxes=chart.coldAxes or {}
            local exact=call(AT.ProjectExactColdWalkChart,world,vec,dst,chart.coldAxes,dstKind==2)
            if exact then return exact.x,exact.y end
        end
        if not finite(a) or not finite(b) or a==0 and b==0 then return end
        -- No cold-route fallback may hide a finite contrary location.
        local w,p=call(C_Map.GetWorldPosFromMapPos,dst,CreateVector2D(a,b))
        local X,Y
        if clean(p) and p then X,Y=call(p.GetXY,p) end
        local wx,wy=call(vec.GetXY,vec)
        if not (finite(w) and w==world and finite(X) and finite(Y) and finite(wx) and finite(wy)
            and (X-wx)^2+(Y-wy)^2<=.10^2) then return end
        return a,b
    end
    if not (finite(a) and finite(b)) or (a==0 and b==0) then
        -- A client loading sentinel must not paint a long false stroke to
        -- the corner or be cached as a successfully projected vertex.
        -- A readable chart ID alone is not a usable projection. Reuse the
        -- boundary proof only for already-verified outdoor walk vertices.
        if chart and dstKind==3 and AT.ProjectRouteZoneBoundary then return AT.ProjectRouteZoneBoundary(world,vec,dst,chart) end
        return
    end
    if chart and allowSibling and dstKind==3 and srcKind==3 and AT.RepairRouteZoneInverse then
        a,b=AT.RepairRouteZoneInverse(world,vec,dst,chart,a,b)
    end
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
local function line(i,w,h,ax,ay,bx,by,turnIn,artScale,waypoint)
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
    local style=waypoint and 3 or turnIn and 2 or 1
    if region.nqtStyle~=style then
        if style==3 then
            region:SetColorTexture(.25,.65,1,1)
            glow:SetColorTexture(.12,.43,1,.36)
        elseif style==2 then
            region:SetColorTexture(.32,1,.22,1)
            glow:SetColorTexture(.22,.85,.14,.29)
        else
            region:SetColorTexture(1,.85,.13,1)
            glow:SetColorTexture(1,.64,.08,.34)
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

local worldRouteDisplay="hidden"
function AT.GetWorldRouteDisplayStatus()
    return worldRouteDisplay
end

function AT.HideWorldQuestRoute(reason)
    worldRouteDisplay=type(reason)=="string" and reason or "hidden"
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

-- A closed or replaced view can rebuild its chart without replacing the
-- world-map canvas. Drop only projected pixels; the walking route and pin
-- are still valid and the minimap can keep painting them independently.
function AT.InvalidateWorldRouteProjection()
    projectedPath,projectedMap,points=nil,nil,nil
end
local function suspendWorldProjection(reason)
    AT.InvalidateWorldRouteProjection()
    AT.HideWorldQuestRoute(reason)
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
local function suspendPinnedTravelAdvice(kind)
    if kind=="waypoint" and (call(IsIndoors)==true or call(IsInInstance)==true
        or call(IsSwimming)==true or call(IsFlying)==true) then
        lastFlight=nil
        return true
    end
end
function AT.InvalidateTravelAdvice() lastFlight=nil end
-- Some Forever client states report Stormwind as City, not Zone.
-- Admit only this existing harbor ferry chart for the exact pin pair;
-- Transit still checks faction, build, round-trip coordinates and dock.
local function stormwindHarborCity(id)
    return id==1453 and mapKind(id)==(Enum and Enum.UIMapType and Enum.UIMapType.City or 2)
end
-- This explicitly read-only recovery is narrower than walking waypoint
-- normalization. An overview-native pin can still be precisely readable
-- through the stock waypoint projection while general chart inverses load.
local overviewWorld={[1414]=1,[1415]=0}
local stockIssuance={}
local activeStockDecision
local activeCrossingOrigin
local crossingOriginKey={}
local function optionStatus(status)
    return status=="unreachable" or status=="offmesh" or status=="provider_missing"
        or status=="objective_missing" or status=="projection" or status=="position"
end
local function sameTravelPoint(a,b)
    return clean(a) and type(a)=="table" and clean(b) and type(b)=="table"
        and a.map==b.map and a.x==b.x and a.y==b.y
end
local function travelXY(vector)
    if not clean(vector) or not vector then return end
    return call(vector.GetXY,vector)
end
local function coldNativeTravelPoint(selected,rawChart,sourceMap)
    local maps=C_Map
    local expected=overviewWorld[rawChart]
    local coldZone=finite(sourceMap) and clean(selected) and type(selected)=="table"
        and call(AT.IsNavigationColdForwardPin,selected)==true
        and call(AT.IsKnownCrossingCapital,selected.map)~=true and call(AT.IsTeldrassilTravelChart,selected.map)~=true
    if expected==nil or not maps or not clean(selected) or type(selected)~="table"
        or not finite(selected.map) or not fraction(selected.x,selected.y)
        or (selected.map~=rawChart and not coldZone and call(AT.IsKnownCrossingCapital,selected.map)~=true)
        or call(IsIndoors)~=false or call(IsInInstance)~=false
        or call(IsFlying)~=false or call(IsSwimming)~=false
        or call(InCombatLockdown)~=false or call(UnitOnTaxi,"player")~=false
        or type(maps.GetMapPosFromWorldPos)~="function" then return end
    local kinds=Enum and Enum.UIMapType
    local continent,zone=kinds and kinds.Continent or 2,kinds and kinds.Zone or 3
    local function fact(row,k)
        if clean(row) and type(row)=="table" then
            local v=rawget(row,k)
            if clean(v) then return v end
        end
    end
    local currentSide
    if coldZone then
        -- Only a freshly derived C38 Zone on the opposite continent.
        -- Do not use this capability to replace ordinary taxi or walking
        -- coordinates, or to keep a previously displayed card alive.
        currentSide=call(UnitFactionGroup,"player")
        if not clean(currentSide) or currentSide~="Alliance" and currentSide~="Horde" then return end
        local start=call(maps.GetMapInfo,sourceMap)
        if fact(start,"mapID")~=sourceMap or fact(start,"mapType")~=zone
            or fact(start,"parentMapID")~=(expected==0 and 1414 or 1415) then return end
    end
    local native=call(AT.GetNativeUserWaypoint)
    if not clean(native) or type(native)~="table" or native.map~=rawChart or not fraction(native.x,native.y)
        or selected.map==rawChart and not sameTravelPoint(selected,native) then return end
    local character=AT.char
    local w,vector=call(maps.GetWorldPosFromMapPos,rawChart,call(CreateVector2D,native.x,native.y))
    local x,y=travelXY(vector)
    if w~=expected or not finite(x) or not finite(y) or x==0 and y==0 then return end
    local id,hit
    if selected.map~=rawChart then id=selected.map
    else
        hit=call(maps.GetMapInfoAtPosition,native.map,native.x,native.y)
        id=fact(hit,"mapID")
    end
    if not finite(id) or not coldZone and call(AT.IsKnownCrossingCapital,id)~=true then return end
    -- A scoped error or incompatible report is not loading data. The
    -- positive regular path retains priority and never calls the stock
    -- waypoint location API on a fully ready projection.
    local ok,scoped,scopedVector=pcall(maps.GetMapPosFromWorldPos,w,vector,id)
    if not ok or not clean(scoped) or not clean(scopedVector) or scopedVector~=nil
        or scoped~=nil and scoped~=id then return end
    local parent=call(maps.GetMapInfo,rawChart)
    if fact(parent,"mapID")~=rawChart or fact(parent,"mapType")~=continent then return end
    hit=hit or call(maps.GetMapInfoAtPosition,native.map,native.x,native.y)
    if fact(hit,"mapID")~=id or fact(hit,"mapType")~=zone then return end
    local info=call(maps.GetMapInfo,id)
    if fact(info,"mapType")~=zone or fact(info,"mapID")~=id then return end
    if coldZone then
        local city=call(maps.IsCityMap,id)
        if fact(info,"parentMapID")~=rawChart or fact(hit,"parentMapID")~=rawChart
            or not clean(city) or city~=false then return end
    elseif call(maps.IsCityMap,id)~=true
        or call(AT.GetFriendlyCrossingCapitalWorld,id,call(UnitFactionGroup,"player"))~=expected then return end
    local ready,default,defaultVector=pcall(maps.GetMapPosFromWorldPos,w,vector)
    if not ready or not clean(default) or not clean(defaultVector)
        or (default~=nil and default~=id and default~=rawChart)
        or (default==nil and defaultVector~=nil) then return end
    local function exact(chart,u,v)
        if not fraction(u,v) then return false end
        local q,p=call(maps.GetWorldPosFromMapPos,chart,call(CreateVector2D,u,v))
        local a,b=travelXY(p)
        return q==w and finite(a) and finite(b) and (a-x)^2+(b-y)^2<=.10^2
    end
    if defaultVector~=nil then
        local a,b=travelXY(defaultVector)
        if not exact(default,a,b) then return end
    end
    local stock=call(maps.GetUserWaypointPositionForMap,id)
    local u,v=travelXY(stock)
    if not exact(id,u,v) or selected.map==id and not exact(id,selected.x,selected.y) then return end
    -- Confirm actual stock ownership after the scoped API call. An OpenMap
    -- overlay, a clear, a replacement or a cross-character read cannot win.
    if call(maps.HasUserWaypoint)~=true or not sameTravelPoint(native,call(AT.GetNativeUserWaypoint))
        or not rawequal(character,AT.char) then return end
    local point={map=id,x=u,y=v}
    return point,{issuer=stockIssuance,character=character,point=point,map=id,u=u,v=v,
        world=w,x=x,y=y,native=native,ordinaryZone=coldZone or nil,
        sourceMap=coldZone and sourceMap or nil,mapAPI=coldZone and maps or nil,side=currentSide}
end
function AT.GetWaypointForTravelAdvice(zeppelinArrival,sourceMap)
    local p,owner,chart=call(AT.GetSelectedUserWaypoint,zeppelinArrival)
    if finite(chart) and overviewWorld[chart]~=nil then
        local exact,proof=coldNativeTravelPoint(p,chart,sourceMap)
        if exact then return exact,owner,chart,proof end
    end
    return p,owner,chart
end
function AT.GetTravelAdvicePoints(quest,kind,snapshot,originKey)
    if suspendPinnedTravelAdvice(kind) or not C_Map or not finite(quest) or (quest<=0 and kind~="waypoint")
        or call(InCombatLockdown)==true or call(UnitOnTaxi,"player")==true then return end
    local playerMap=call(C_Map.GetBestMapForUnit,"player")
    if not finite(playerMap) then return end
    local initialMap=playerMap
    local capitalOrigin=kind=="waypoint" and call(AT.IsKnownCrossingCapital,playerMap)==true
    local side=capitalOrigin and call(UnitFactionGroup,"player")
    if capitalOrigin and (call(IsIndoors)~=false or call(IsInInstance)~=false
        or not finite(call(AT.GetFriendlyCrossingCapitalWorld,playerMap,side))) then return end
    if not outdoor(playerMap) and not capitalOrigin then
        -- Outdoor town micro-maps can briefly report themselves as the
        -- current chart. Read the actual player position on their native
        -- outdoor parent, never reinterpret micro-map fractions.
        if call(IsIndoors)~=false or call(IsInInstance)~=false then return end
        local micro=Enum and Enum.UIMapType and Enum.UIMapType.Micro or 5
        local seen={}
        for _=1,6 do
            local kind,parent=mapKind(playerMap)
            if kind~=micro or not finite(parent) or parent<=0 or parent%1~=0 or seen[parent] then return end
            seen[playerMap]=true
            playerMap=parent
            if outdoor(playerMap) then break end
        end
        if not outdoor(playerMap) then return end
    end
    local maps=C_Map
    local playerOK,p=pcall(maps.GetPlayerMapPosition,playerMap,"player")
    if not playerOK then return end
    local px,py=travelXY(p)
    local recovered
    -- A blank stock position during an outdoor transfer does not disprove
    -- a fresh independent inverse plus signed, physically occupied floor.
    -- The private renderer-only key never authorizes taxi or route progress.
    if not fraction(px,py) or (px==0 and py==0) then
        if not rawequal(originKey,crossingOriginKey) or kind~="waypoint"
            or playerMap~=initialMap or capitalOrigin or not clean(p)
            or p~=nil and (not finite(px) or not finite(py) or px~=0 or py~=0)
            or call(IsIndoors)~=false or call(IsInInstance)~=false
            or call(IsFlying)~=false or call(IsSwimming)~=false
            or call(InCombatLockdown)~=false or call(UnitOnTaxi,"player")~=false then return end
        local character,faction=AT.char,call(UnitFactionGroup,"player")
        if not clean(faction) or faction~="Alliance" and faction~="Horde" then return end
        -- Walking already treats the native zero vector as blank. Pass
        -- that placeholder if the observed stock response was nil, so
        -- the helper does not make a redundant unscoped stock read.
        local blank=p or call(CreateVector2D,0,0)
        if not blank then return end
        local ok,rx,ry,_,verified,cold=pcall(AT.GetWaypointPlayerCoordinates,playerMap,true,blank)
        if not ok then return end
        px,py=rx,ry
        -- Do not stack two tentative chart proofs or accept a fresh stock
        -- conflict as a reason to select either source.
        if not fraction(px,py) or verified~=true or cold~=false
            or not rawequal(character,AT.char) or not rawequal(maps,C_Map) then return end
        recovered={character=character,maps=maps,side=faction}
    end
    local target,stock
    local zeppelinScope
    if kind=="waypoint" then
        -- A city-chart arrival uses the same exact Grom'gol platform
        -- from any witnessed outdoor Eastern Kingdoms zone. This is
        -- advice-only: Transit still validates the live origin inverse
        -- and both exact stops before naming a transport option.
        if playerMap~=1420 and outdoor(playerMap) and call(UnitFactionGroup,"player")=="Horde"
            and call(IsIndoors)==false and call(IsInInstance)==false then
            local point=call(CreateVector2D,px,py)
            local world,position
            if clean(point) and point then world,position=call(C_Map.GetWorldPosFromMapPos,playerMap,point) end
            if finite(world) and world==0 and clean(position) and position then
                local x,y=call(position.GetXY,position)
                zeppelinScope=finite(x) and finite(y) and (x~=0 or y~=0)
            end
        end
        local owner,chart
        target,owner,chart,stock=call(AT.GetWaypointForTravelAdvice,zeppelinScope,playerMap)
        if not target then return end
        if recovered then
            if finite(chart) then
                local native=call(AT.GetNativeUserWaypoint)
                if not clean(native) or type(native)~="table" or native.map~=chart
                    or not fraction(native.x,native.y) or call(maps.HasUserWaypoint)~=true then return end
                recovered.native=native
            elseif not clean(owner) or type(owner)~="table" then return end
            recovered.owner,recovered.rawChart,recovered.zeppelin=owner,chart,zeppelinScope
        end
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
        or not fraction(target.x,target.y) then return end
    local capitalTarget=kind=="waypoint" and call(AT.IsKnownCrossingCapital,target.map)==true
    if capitalTarget and (call(IsIndoors)~=false or call(IsInInstance)~=false
        or not finite(call(AT.GetFriendlyCrossingCapitalWorld,target.map,side or call(UnitFactionGroup,"player")))) then return end
    if not outdoor(target.map) and not capitalTarget then return end
    return origin,target,stock,recovered
end

local pinAdviceSuppressed={routed=true,road=true,not_walking=true,arrival=true,disabled=true,
    no_quest=true,cave_staging=true,interior=true,hostile_settlement=true}
-- The decision is a synchronous, single-use scope, never a cache.
-- A separately invoked selector receives no old witness. Each card and
-- each world overlay independently read the stock position once.
local function ferryChoices(origin,target,stock,recovered)
    local scoped=clean(stock) and type(stock)=="table" and rawequal(stock.issuer,stockIssuance)
        and rawequal(stock.point,target)
    if not scoped and not recovered then return call(AT.GetOverseasPinCrossings,origin,target) end
    local prior,priorOrigin=activeStockDecision,activeCrossingOrigin
    if scoped then activeStockDecision={origin=origin,target=target,stock=stock} end
    if recovered then activeCrossingOrigin={origin=origin,target=target,proof=recovered,stock=scoped and stock or nil} end
    local options=call(AT.GetOverseasPinCrossings,origin,target)
    activeStockDecision,activeCrossingOrigin=prior,priorOrigin
    return options
end
function AT.TakeScopedCrossingOrigin(origin,target,side)
    local decision=activeCrossingOrigin
    if not decision or not rawequal(decision.origin,origin) or not rawequal(decision.target,target) then return end
    activeCrossingOrigin=nil
    local proof=decision.proof
    local function owns()
        if not rawequal(proof.character,AT.char) or not rawequal(proof.maps,C_Map)
            or proof.side~=side or call(UnitFactionGroup,"player")~=side
            or call(C_Map.GetBestMapForUnit,"player")~=origin.map then return false end
        local _,kind=call(AT.GetWalkingNavigationID)
        if not clean(kind) or kind~="waypoint" then return false end
        if proof.native then
            if call(C_Map.HasUserWaypoint)~=true or not sameTravelPoint(proof.native,call(AT.GetNativeUserWaypoint)) then return false end
            -- The target already has a scoped native stock proof; never
            -- run a second resolver that could fabricate a replacement.
            if decision.stock then return true end
        end
        local current,owner,rawChart=call(AT.GetSelectedUserWaypoint,proof.zeppelin)
        return clean(rawChart) and rawChart==proof.rawChart and rawequal(owner,proof.owner)
            and sameTravelPoint(current,target)
    end
    if not owns() then return nil,true end
    return owns,true
end
function AT.TakeScopedCapitalStock(origin,target)
    local decision=activeStockDecision
    if not decision or not rawequal(decision.origin,origin) or not rawequal(decision.target,target) then return end
    activeStockDecision=nil
    local p=decision.stock
    if not rawequal(p.character,AT.char) or p.map~=target.map or p.u~=target.x or p.v~=target.y
        or p.ordinaryZone and (not rawequal(p.mapAPI,C_Map) or origin.map~=p.sourceMap)
        or call(C_Map and C_Map.HasUserWaypoint)~=true
        or not sameTravelPoint(p.native,call(AT.GetNativeUserWaypoint)) then return nil,true end
    return p,true
end
local function flightInstruction(status,quest,kind,snapshot,origin,target,stock,recovered)
    if status=="position_conflict" or suspendPinnedTravelAdvice(kind) or (not AT.GetFlightRouteAdvice and not AT.GetPinnedFerryRouteAdvice) or (AT.db and AT.db.showQuestFlightAdvice==false)
        or status=="interior" or status=="hostile_settlement" then return end
    if not origin or not target then
        origin,target,stock,recovered=AT.GetTravelAdvicePoints(quest,kind,snapshot,optionStatus(status) and crossingOriginKey)
    end
    -- The card can supply explicit points rather than using the map
    -- reader above. Apply the same coordinate checks before caching.
    if not clean(origin) or type(origin)~="table" or not finite(origin.map) or not fraction(origin.x,origin.y)
        or not clean(target) or type(target)~="table" or not finite(target.map) or not fraction(target.x,target.y) then return end
    if kind=="waypoint" and (pinAdviceSuppressed[status]
        or call(InCombatLockdown)==true or call(UnitOnTaxi,"player")==true) then return end
    if recovered then
        -- No direct boarding/landing, taxi selection or cached hint when
        -- authority is only the current independently verified ground pose.
        lastFlight=nil
        local options=ferryChoices(origin,target,stock,recovered)
        local first=type(options)=="table" and options[1]
        if first and clean(first) and clean(first.instruction) and clean(first.mode)
            and (first.mode=="ferry_option" or first.mode=="zeppelin_option") then
            return first.instruction,false,first.mode
        end
        return
    end
    local playerMap=origin.map
    if kind=="waypoint" and status=="zeppelin_staging" then
        local at,station,master=call(AT.IsAtGromgolWalkStage,origin,target)
        if at==true then
            if (station=="Undercity" and master=="Frezza") or (station=="Orgrimmar" and master=="Zapetta") then
                return "Verified walking ends here. Ask "..master.." about the zeppelin to "..station..". The boarding path is not verified.",false,"zeppelin_option"
            end
            if station=="Undercity" or station=="Grom'gol" then
                -- These are Blizzard's destination-specific masters and
                -- the same NPCs in our Forever transit directory (12137/3150).
                local master=station=="Undercity" and "Squibby Overspeck" or "Hin Denburg"
                return "Verified walking ends here. Ask "..master.." about the zeppelin to "..station..". The boarding path is not verified.",false,"zeppelin_option"
            end
            return "Walk toward Grom'gol zeppelin tower for Orgrimmar. The verified walking line ends before the tower.",false,"zeppelin_option"
        end
        return
    end
    local zephras=kind=="waypoint" and playerMap==2521
    local capital=kind=="waypoint" and (call(AT.IsKnownCrossingCapital,origin.map)==true
        or call(AT.IsKnownCrossingCapital,target.map)==true)
    local island=kind=="waypoint" and (call(AT.IsTeldrassilTravelChart,origin.map)==true
        or call(AT.IsTeldrassilTravelChart,target.map)==true)
    local now=call(GetTime) or 0
    local current=lastFlight
    local ferryDeparture=kind=="waypoint" and call(AT.GetFeralasFerryDeparture,origin,target)
    -- Taxi reachability comes from the active character, not the pin ID.
    local character=AT.char
    local side,race,build
    if kind=="waypoint" then
        side=call(UnitFactionGroup,"player")
        race=select(3,call(UnitRace,"player"))
        build=select(2,call(GetBuildInfo))
    end
    -- A capital option needs a current two-source player position and
    -- positive pin/typed chart. Never reuse across a phase that loses one.
    -- A "select this flight" instruction belongs to the current live
    -- taxi snapshot, never the ordinary off-board advice cache.
    local scopedZone=clean(stock) and type(stock)=="table" and rawequal(stock.issuer,stockIssuance)
        and rawequal(stock.point,target) and stock.ordinaryZone==true
    if not (capital or island or scopedZone or zephras) and current and not current.stockZone and not current.namedCrossing and not current.liveFlight and rawequal(current.character,character) and current.side==side and current.race==race and current.build==build
        and current.quest==quest and current.kind==kind and current.map==playerMap
        and current.ferryDeparture==ferryDeparture and current.status==status and current.goalMap==target.map and current.x==target.x and current.y==target.y
        and now>=current.at and now-current.at<.8 then
        -- Keep sharing the cached lookup unless the player crossed the
        -- verified ferry's approach/boarding threshold on the same chart.
        if current.mode~="lift_board" and current.mode~="lift_approach"
            and (current.mode~="lift_option" or current.originX==origin.x and current.originY==origin.y)
            and (not current.dock or call(AT.IsAtFerryAdviceDock,origin,current.dock)==current.atDock) then
            return current.text,current.ferry,current.mode
        end
    end
    lastFlight={character=character,side=side,race=race,build=build,quest=quest,kind=kind,map=playerMap,
        ferryDeparture=ferryDeparture,status=status,at=now,goalMap=target.map,x=target.x,y=target.y,
        originX=origin.x,originY=origin.y,stockZone=scopedZone or nil}
    local advice
    if kind=="waypoint" then
        if zephras then
            advice=call(AT.GetPinnedFerryRouteAdvice,origin,target)
            if not advice and optionStatus(status) then advice=call(AT.GetZephrasSkycutterOption,origin,target) end
        elseif island then
            if status=="unreachable" or status=="offmesh" or status=="provider_missing"
                or status=="objective_missing" or status=="projection" or status=="position" then
                local options=ferryChoices(origin,target,stock)
                local first=type(options)=="table" and options[1]
                if first then
                    -- Keep the verified, exact local pier prompt. Never
                    -- use a legacy bare pier hint for a multi-voyage pin.
                    if not first.transfer and origin.map~=target.map then
                        local localPier=call(AT.GetPinnedFerryRouteAdvice,origin,target)
                        if localPier and origin.map==first.board.map and target.map==first.land.map then
                            advice=localPier
                        end
                    end
                    -- Keep the established same-world learned flight option
                    -- when present. It is never compared to an unknown ferry ETA.
                    if not advice and not first.transfer and not capital then
                        advice=call(AT.GetFlightRouteAdvice,origin,target)
                    end
                    advice=advice or first
                end
            end
        elseif capital then
            if status=="unreachable" or status=="offmesh" or status=="provider_missing"
                or status=="objective_missing" or status=="projection" or status=="position" then
                local overseas=ferryChoices(origin,target,stock)
                if type(overseas)=="table" and overseas[1] then
                    -- Preserve the old, exactly matched local pier
                    -- instruction; broad city endpoints only get an option.
                    advice=call(AT.GetPinnedFerryRouteAdvice,origin,target) or overseas[1]
                end
            end
            if not advice then
                -- A capital that Blizzard reports as an ordinary Zone
                -- could already use same-world observed taxi advice.
                -- Keep that path only while both charts are live Zone
                -- charts with matching same-world native coordinates.
                if not outdoor(origin.map) or not outdoor(target.map)
                    or call(AT.IsKnownSameWorldCapitalTaxi,origin,target,side)~=true then lastFlight=nil;return end
            end
        else
            if not scopedZone then advice=call(AT.GetPinnedFerryRouteAdvice,origin,target) end
            if not advice and (status=="unreachable" or status=="offmesh" or status=="provider_missing"
                or status=="objective_missing" or status=="projection" or scopedZone and status=="position") then
                local overseas=ferryChoices(origin,target,stock)
                advice=type(overseas)=="table" and overseas[1]
            end
        end
        if scopedZone and not advice then return end
        if not advice and playerMap==1444 and target.map==1444
            and (status=="unreachable" or status=="offmesh" or status=="provider_missing") then
            advice=call(AT.GetFeathermoonCanonicalPinOption,origin,target,status)
        end
        if not advice and (status=="unreachable" or status=="offmesh") then
            advice=call(AT.GetFeathermoonFerryOption,origin,target)
        end
        if not advice and (status=="unreachable" or status=="offmesh" or status=="projection" or status=="lift_staging" or status=="provider_missing") then
            advice=call(AT.GetFreewindLiftPinAdvice,origin,target,status)
        end
    elseif kind~="guide" then
        advice=call(AT.GetFerryRouteAdvice,origin,target,quest)
    end
    if not advice and not (kind=="waypoint" and (origin.map==1454 and not outdoor(playerMap)
        or target.map==1454 and not outdoor(target.map)
        or stormwindHarborCity(origin.map) or stormwindHarborCity(target.map))) then
        advice=call(AT.GetFlightRouteAdvice,origin,target)
    end
    if clean(advice) and type(advice)=="table" and clean(advice.instruction)
        and type(advice.instruction)=="string" and advice.instruction~="" then
        lastFlight.text=advice.instruction
        -- A live, named port choice must not survive losing current
        -- manual pin ownership or outdoor/floor authorization.
        lastFlight.namedCrossing=advice.stage=="named_crossing_option"
        lastFlight.liveFlight=clean(advice.stage) and advice.stage=="choose_flight"
        lastFlight.mode=clean(advice.mode) and advice.mode or nil
        lastFlight.ferry=lastFlight.mode=="ferry"
        if (lastFlight.ferry or lastFlight.mode=="zeppelin" or lastFlight.mode=="skycutter") and clean(advice.board) and type(advice.board)=="table"
            and advice.board.map==origin.map and fraction(advice.board.x,advice.board.y) then
            lastFlight.dock=advice.board
            lastFlight.atDock=call(AT.IsAtFerryAdviceDock,origin,advice.board)
        end
        return lastFlight.text,lastFlight.ferry,lastFlight.mode
    end
end

-- The on-screen pin card and visible map share one bounded advice lookup.
function AT.GetPinnedTravelCardInstruction(status,quest,origin,target)
    return flightInstruction(status,quest,"waypoint",nil,origin,target)
end
-- The card's key/dismiss check is read-only with respect to native input.
-- Do not expose a token-taking renderer API for other callers or frames.
function AT.GetPinnedTravelCardDecision(status,quest,allowGoal)
    local origin,goal,stock,recovered=AT.GetTravelAdvicePoints(quest,"waypoint",nil,optionStatus(status) and crossingOriginKey)
    if call(allowGoal,goal)~=true or not origin then return end
    local text,isFerry,mode=flightInstruction(status,quest,"waypoint",nil,origin,goal,stock,recovered)
    return text,isFerry,mode,stock and stock.native
end
function AT.RenderWorldQuestRoute(status,quest,snapshot)
    local nav,kind=call(AT.GetWalkingNavigationID or AT.GetQuestNavigationID)
    local waypoint=kind=="waypoint" and finite(nav) and nav==quest
    local map=WorldMapFrame
    -- Cave/instance routes have no outdoor geometry. Do not query map
    -- providers, inspect the canvas, or create an overlay just to hide it.
    call(AT.UpdateWorldWaypointControl)
    if status=="interior" then
        AT.HideWorldQuestRoute("no walking geometry")
        return
    end
    if not (CreateFrame and C_Map and finite(quest) and (quest>0 or waypoint))
        or status=="arrival" or status=="disabled" or status=="no_quest" or status=="not_walking" then
        AT.HideWorldQuestRoute("inactive")
        return
    end
    -- A map repaint can precede the next walking tick as a vehicle
    -- begins. Retire stale pin geometry and hints, not the original pin.
    if finite(nav) and nav==quest and (status=="routed" or status=="road")
        and call(AT.IsWalkingVehicleSuspended)==true then
        lastFlight=nil
        call(AT.CancelQuestWalking)
        suspendWorldProjection("inactive")
        return
    end
    -- Planning a flight or projecting caches with no visible world map
    -- cannot affect the minimap route or any on-screen advice.
    local mw,m,r,db=mapWiseSurface(map)
    -- A map root can become protected before its canvas is replaced. Do
    -- not inspect restricted native geometry or request travel advice just
    -- because that object still exists. MapWise's own host is independent.
    local nativeVisible=not mw and measurable(map) and call(map.IsVisible,map)
    if not mw and not nativeVisible then suspendWorldProjection("closed or unavailable");return end
    if not mw and AT.IsOpenMapPadSurfaceActive() then suspendWorldProjection("OpenMap controller view");return end
    if not mw and AT.IsOpenMapDungeonSurfaceActive() then suspendWorldProjection("OpenMap dungeon view");return end
    local full=(status=="routed" or status=="road")
    local usable=clean(snapshot) and type(snapshot)=="table" and finite(snapshot.quest) and snapshot.quest==quest
    local walk=full and usable and clean(snapshot.path) and type(snapshot.path)=="table"
        and clean(snapshot.path.waypoints) and type(snapshot.path.waypoints)=="table"
        and finite(snapshot.segment) and snapshot.segment%1==0 and snapshot.segment>=1
        and snapshot.segment<#snapshot.path.waypoints and finite(snapshot.fraction)
        and snapshot.fraction>=0 and snapshot.fraction<=1
    if full and not walk then AT.HideWorldQuestRoute("missing route geometry");return end
    if walk and waypoint and type(AT.GetSelectedUserWaypoint)=="function" then
        -- All manual destinations share the same internal ID. A pin can
        -- move between the walking update and world painting; require the
        -- same resolved destination before reusing its geometry.
        local selected=snapshot.selected
        local current,openOwner,rawChart=call(AT.GetSelectedUserWaypoint)
        if not clean(selected) or type(selected)~="table" or not finite(selected.map)
            or not fraction(selected.x,selected.y)
            or not clean(current) or type(current)~="table" or not finite(current.map)
            or not fraction(current.x,current.y)
            or selected.map~=current.map or selected.x~=current.x or selected.y~=current.y
            or call(AT.DoesPublishedWaypointMatch,snapshot.path,openOwner,rawChart)==false then
            AT.HideWorldQuestRoute("waypoint changed or loading")
            return
        end
    end

    if walk and snapshot.path.surveyedNarrowOrigin
        and call(AT.IsPublishedWaypointFloorCurrent,snapshot.path,snapshot.path.surveyedNarrowOrigin.map)~=true then
        AT.HideWorldQuestRoute("surveyed pin origin changed")
        return
    end

    if walk and (snapshot.path.freewindApproach or snapshot.path.gromgolApproach) then
        local mark=snapshot.path.gromgolApproach
        local map=mark and (mark.source or 1434) or 1441
        local validate=snapshot.path.gromgolApproach and AT.IsGromgolWalkStageCurrent or AT.IsFreewindWalkStageCurrent
        local pos=call(C_Map.GetPlayerMapPosition,map,"player")
        local x,y=travelXY(pos)
        if not fraction(x,y) or call(validate,snapshot.path,{map=map,x=x,y=y})~=true then
            AT.HideWorldQuestRoute("transport floor or pin changed")
            return
        end
    end
    local staging=usable and snapshot.caveStaging or quest==10 and call(AT.GetScrimshankStagingTarget,10,1446)
    local flight
    if not staging and not (walk and (snapshot.path.freewindApproach or snapshot.path.gromgolApproach)) then
        flight=call(flightInstruction,status,quest,kind,snapshot)
    end
    local calculating=status=="planning" or status=="replan" or status=="loading"
    local guide=finite(nav) and nav==quest and kind=="guide"
    local turnIn=not waypoint and call(AT.IsQuestTurnInNavigation,quest)
    if not walk and not flight and status~="cave_staging" and not calculating then
        AT.HideWorldQuestRoute("no walking geometry")
        return
    end
    local id=map and call(map.GetMapID,map)
    if not finite(id) and m then id=call(C_Map.GetBestMapForUnit,"player") end
    if not finite(id) then AT.HideWorldQuestRoute();return end
    local kinds=Enum and Enum.UIMapType
    local kindOnMap=mapKind(id)
    -- A visible map can publish its numeric ID before its chart metadata.
    -- No world-map drawing until we can rule out an instance/cave surface.
    -- The minimap and walking snapshot do not depend on the displayed chart.
    if type(C_Map.GetMapInfo)=="function" and (not finite(kindOnMap) or kindOnMap%1~=0
        or kindOnMap<0 or kindOnMap>(kinds and kinds.Micro or 5)) then
        suspendWorldProjection("world-map chart loading")
        return
    end
    if kindOnMap==(kinds and kinds.Dungeon or 4) or kindOnMap==(kinds and kinds.Micro or 5) then
        AT.HideWorldQuestRoute()
        return
    end
    local nextStitch,ownCanvas,ownPort,pinLevel,ownUnavailable=openMapSurface(map,r~=nil)
    if ownUnavailable then suspendWorldProjection("OpenMap canvas unavailable");return end
    local parent=m and m.view or ownCanvas or (map and call(map.GetCanvas,map))
    local sizeHost=m and m.canvas or parent
    if not measurable(parent) or not measurable(sizeHost) then suspendWorldProjection("world-map canvas unavailable");return end
    local w,h=call(sizeHost.GetWidth,sizeHost),call(sizeHost.GetHeight,sizeHost)
    if not finite(w) or not finite(h) or w<1 or h<1 then suspendWorldProjection("world-map dimensions unavailable");return end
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
            suspendWorldProjection("MapWise viewport unavailable")
            return
        end
    else
        local art=stitch and call(stitch.ArtTopLevel)
        if finite(art) then level=math.max(level,art+2) end
        if ownCanvas and finite(pinLevel) then level=math.max(level,pinLevel+1) end
        -- ScrollContainer can exist before its geometry API is readable.
        -- Gate the frame before looking up its geometry methods; an unsafe
        -- viewport is not permission to draw across the full map.
        if (not clean(port)) or (port~=nil and not measurable(port)) then
            suspendWorldProjection("world-map viewport unavailable")
            return
        end
        local hasRectAPI=port and type(port.GetRect)=="function" and type(canvas.GetRect)=="function"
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
                -- Atlas geometry may have rebuilt without a new canvas or map ID.
                -- Keep the solved route; reproject it when the viewport is ready.
                suspendWorldProjection("world-map viewport geometry unavailable")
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
            projectedPath,projectedMap,points=path,id,{coldForward=path.coldForwardWaypoint==true}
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
            q[q.tail]={i,now+((mapWise or stitch) and .35 or 2)}
        end
        -- Stock and third-party map projection data can arrive late.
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
        local headX,headY,tailX,tailY
        local function flush()
            if headX and line(used+1,w,h,headX,headY,tailX,tailY,turnIn,artScale,waypoint) then used=used+1 end
            headX,headY,tailX,tailY=nil,nil,nil,nil
        end
        for i=first,last-1 do
            local u,v=at(i+1)
            if a and u then
                local startX,startY=a,b
                if i==first then
                    startX=a+(u-a)*snapshot.fraction
                    startY=b+(v-b)*snapshot.fraction
                end
                -- Consecutive vertices on the same straight segment are one
                -- stroke. This changes only rendering, not route geometry or
                -- distance. Never join a reversal, corner or unmapped vertex.
                if u~=startX or v~=startY then
                    local extends=false
                    if headX and tailX==startX and tailY==startY then
                        local dx,dy=tailX-headX,tailY-headY
                        local ex,ey=u-startX,v-startY
                        local dot=dx*ex+dy*ey
                        extends=dot>0 and math.abs(dx*ey-dy*ex)<=dot*1e-10
                    end
                    if not extends then flush();headX,headY=startX,startY end
                    tailX,tailY=u,v
                end
            else
                flush()
            end
            a,b=u,v
        end
        flush()
        if used>0 then
            text=(path.gromgolApproach and "ZEPPELIN APPROACH ONLY  |  TOWER WALK NOT VERIFIED"
                or path.freewindApproach and "LIFT APPROACH ONLY  |  PLATFORM NOT VERIFIED" or snapshot.caveStaging and "CAVE STAGING POINT ONLY" or waypoint and "WALK TO WAYPOINT" or guide and "WALK TO QUEST START" or path.verifiedTurnInApproach and "WALK TO VERIFIED TURN-IN" or path.observedApproach and "WALK TO OBSERVED QUEST AREA" or status=="road" and "ROAD-AWARE WALK" or "WALKING ROUTE")
            if turnIn then
                local _,_,_,provenance=call(AT.GetQuestRouteDisplayPoint,quest)
                if provenance=="recorded NPC location" then text=text.."  |  RECORDED NPC" end
            end
        end
    else
        projectedPath,projectedMap,points=nil,nil,nil
    end
    if used==0 and calculating then
        local _,provenance
        if waypoint then
            local p=call(AT.GetSelectedUserWaypoint)
            if p then x,y=project(p.map,p.x,p.y,id,false) end
        else
            x,y,_,provenance=objective(quest,id,guide)
        end
        if x then
            text=(waypoint and "WAYPOINT" or turnIn and (provenance=="recorded NPC location" and "RECORDED TURN-IN NPC" or "TURN-IN LOCATION") or guide and "QUEST START" or "QUEST OBJECTIVE").."  |  PLANNING WALKING ROUTE"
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
    worldRouteDisplay=used>0 and ("walking path ("..(m and "MapWise" or stitch and "OpenMap" or "Blizzard")..")")
        or walk and "path outside view or projection unavailable"
        or flight and "travel advice only"
        or calculating and "planning"
        or "no walking geometry"
    if text or used>0 then overlay:Show() else overlay:Hide() end
end

