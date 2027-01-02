local _, AT = ...
local overlay, canvas, legend, lines
local projectedPath, projectedMap, points
local stitch,viewBounds,mapWise,mapWiseKey
local surfaces={}
local controller,crossingNoticeViewport
local stitchedWake={}
local stockChartInk={full={0,1,0,1}}
-- The direct projection witness retains its prior bounds by reference.
-- Reuse exact rectangles, never mutate an earlier paint's witness.
function stockChartInk.bounds(l,r,t,b)
    if l==0 and r==1 and t==0 and b==1 then return stockChartInk.full end
    local v=viewBounds
    if v and v[1]==l and v[2]==r and v[3]==t and v[4]==b then return v end
    return {l,r,t,b}
end
local stockTravelLegend
local modeWake={}

local function clean(v)
    return not issecretvalue or not issecretvalue(v)
end
local function finite(v)
    return (not issecretvalue or not issecretvalue(v)) and type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if not ok then return end
    if issecretvalue and issecretvalue(a) then a=nil end
    if issecretvalue and issecretvalue(b) then b=nil end
    if issecretvalue and issecretvalue(c) then c=nil end
    if issecretvalue and issecretvalue(d) then d=nil end
    return a,b,c,d
end
-- A pcall cannot prevent a protected measurement from emitting a client
-- warning. Check the live surface before attempting any frame geometry.
local function frameMember(frame,key)
    return frame[key]
end
-- These checks compare only the first return, including IsProtected's
-- primary flag. Discard unused results before checking the observed value.
function stockChartInk.receipt(fn,object,value)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,object)
    return ok and (not issecretvalue or not issecretvalue(result)) and rawequal(result,value)
end
local function permitsMeasurement(frame,key,expected)
    local ok,fn=pcall(frameMember,frame,key)
    if not ok or not clean(fn) then return false end
    if fn==nil then return true end -- Older clients may not expose this predicate.
    return stockChartInk.receipt(fn,frame,expected)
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
    -- Route visuals and Gatherer now ask the same proven display owner.
    -- OpenMap OwnView sets the original stock child alpha to 0; a visible
    -- IsVisible flag on that child does not establish visible map art.
    if type(AT.GetNQTVisibleWorldMapSurface)=="function" and api.version>=7
        and call(api.Showing)=="stitched" then
        local ok,host,port,kind,provider,art,level,chart,strata=pcall(AT.GetNQTVisibleWorldMapSurface,map,call(map.GetMapID,map))
        if ok and kind=="stitched" and provider==api and measurable(host) and finite(art) then
            if rawequal(host,call(map.GetCanvas,map)) then return api,nil,port,nil,nil,strata,art end
            return api,host,port,level,nil,strata,art
        end
        return nil,nil,nil,nil,true
    end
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
local function mapKind(id,recheck)
    local maps=C_Map
    local read=maps and maps.GetMapInfo
    if type(read)~="function" then return end
    local ok,info=pcall(read,id)
    if not ok or not clean(info) then return end
    if info==nil and recheck and rawequal(maps,C_Map) and rawequal(read,maps.GetMapInfo) then
        -- An already painted stock chart still needs positive current metadata.
        info=call(read,id)
        if not rawequal(maps,C_Map) or not rawequal(read,maps.GetMapInfo) then return end
    end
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


-- v0.8.18 exposes the controller map's own pan/zoom canvas (OpenMap
-- API 1.7). It is not the usual stitched canvas or Blizzard's hidden
-- scroll child. All coordinates below stay on this read-only surface.
local function controllerSurface(map)
    if not measurable(map) or call(map.IsVisible,map)~=true then return end
    local api,addon=OpenMapAPI,OpenMap
    if not clean(api) or type(api)~="table" or not finite(api.major) or api.major~=1
        or not finite(api.version) or api.version<7 or call(api.Showing)~="pad"
        or not clean(addon) or type(addon)~="table" then return end
    local mod=call(addon.GetModule,addon,"worldmap",true)
    if type(mod)~="table" or call(mod.DungeonViewShown)~=false then return end
    local read,worldPoint,chartPoint=api.GetPadMap,api.WorldFromMap,api.MapFromWorld
    if not clean(read) or not clean(worldPoint) or not clean(chartPoint)
        or type(read)~="function" or type(worldPoint)~="function" or type(chartPoint)~="function" then return end
    local ok,host,id,u,v,zoom=pcall(read)
    if not ok or not finite(id) or id~=947 then return end
    local root=call(C_Map.GetMapInfo,id)
    if not clean(root) or type(root)~="table" then return end
    local reported,kind=rawget(root,"mapID"),rawget(root,"mapType")
    if not finite(reported) or reported~=id or not finite(kind)
        or kind~=(Enum and Enum.UIMapType and Enum.UIMapType.World or 1) then return end
    if not (measurable(host)
        and finite(u) and u>=0 and u<=1 and finite(v) and v>=0 and v<=1
        and finite(zoom) and zoom>0 and call(host.IsVisible,host)==true) then return end
    local viewport=call(host.GetParent,host)
    if not measurable(viewport) or rawequal(viewport,map) or rawequal(viewport,map.ScrollContainer)
        or not rawequal(call(viewport.GetParent,viewport),map) or call(viewport.IsVisible,viewport)~=true
        or not (type(viewport.GetRect)=="function" and type(host.GetRect)=="function") then return end
    local top=call(api.ArtTopLevel)
    if not finite(top) or top<0 then return end
    return {map=map,host=host,port=viewport,id=id,u=u,v=v,zoom=zoom,api=api,module=mod,
        read=read,forward=worldPoint,inverse=chartPoint,top=top,maps=C_Map,info=C_Map.GetMapInfo}
end

local function controllerPinOwner(goal,openOwner,rawChart)
    if call(AT.IsActiveTownServiceWaypoint,goal)~=false then return false end
    if finite(rawChart) and rawChart>0 and openOwner==nil then
        local raw=call(AT.GetNativeUserWaypoint)
        return type(raw)=="table" and finite(raw.map) and raw.map==rawChart and fraction(raw.x,raw.y)
            and call(C_Map.HasUserWaypoint)==true
            and call(AT.IsActiveTownServiceWaypoint,raw)==false
            and (not AT.IsLevelGuideNativeWaypoint or call(AT.IsLevelGuideNativeWaypoint,raw)==false)
    end
    if rawChart~=nil or not clean(openOwner) or type(openOwner)~="table"
        or call(C_Map.HasUserWaypoint)~=false or type(C_Map.GetUserWaypoint)~="function" then return false end
    local ok,native=pcall(C_Map.GetUserWaypoint)
    return ok and clean(native) and native==nil
end

local function controllerWalkPhase()
    return call(IsIndoors)==false and call(IsInInstance)==false and call(IsSwimming)==false
        and call(IsFlying)==false and call(IsFalling)==false and call(UnitOnTaxi,"player")==false
        and call(UnitInVehicle,"player")==false and call(UnitIsDeadOrGhost,"player")==false
end

local function sameControllerBasis(a,b)
    return a and b and rawequal(a.api,b.api) and rawequal(a.module,b.module) and rawequal(a.maps,b.maps)
        and rawequal(a.map,b.map) and rawequal(a.host,b.host) and rawequal(a.port,b.port) and a.id==b.id
        and rawequal(a.read,b.read) and rawequal(a.forward,b.forward) and rawequal(a.inverse,b.inverse)
        and rawequal(a.info,b.info)
end

local function controllerBounds(p,w,h)
    local port,host=p.port,p.host
    local l,b,pw,ph=call(port.GetRect,port)
    local cl,cb,cw,ch=call(host.GetRect,host)
    local ps,cs=call(port.GetEffectiveScale,port),call(host.GetEffectiveScale,host)
    if not (finite(l) and finite(b) and finite(pw) and pw>0 and finite(ph) and ph>0
        and finite(cl) and finite(cb) and finite(cw) and math.abs(cw-w)<=.02 and finite(ch) and math.abs(ch-h)<=.02
        and finite(ps) and ps>0 and finite(cs) and cs>0) then return end
    return l,b,pw,ph,cl,cb,ch,ps,cs
end


local function projectController(p,src,x,y,markPending)
    if not fraction(x,y) or not finite(src) then return end
    local kind=mapKind(src)
    local types=Enum and Enum.UIMapType
    if kind~=(types and types.Zone or 3) and kind~=(types and types.Continent or 2) then return end
    local u,v=call(p.forward,src,x,y)
    if not fraction(u,v) then return end
    local sx,sy=call(p.inverse,src,u,v)
    if not fraction(sx,sy) or math.abs(x-sx)>1e-6 or math.abs(y-sy)>1e-6 then return end
    local a,b
    if markPending then
        local ok
        ok,a,b=pcall(p.inverse,p.id,u,v)
        if not ok or not clean(a) or not clean(b) then return end
        if a==nil and b==nil then return nil,nil,nil,true end
    else a,b=call(p.inverse,p.id,u,v) end
    if not fraction(a,b) then return end
    local du,dv=call(p.forward,p.id,a,b)
    if fraction(du,dv) and math.abs(du-u)<=1e-6 and math.abs(dv-v)<=1e-6 then return a,b end
end

-- A native overview inverse may return nothing. Use the map rectangle
-- only to propose a display coordinate for an existing mainland vertex.
-- Require the source inverse and the independent destination forward
-- conversion, and never retain this alternate basis between paints.
function stockChartInk.rectangleCurrent(dst,chart)
    local root=chart.root
    if not root or not (dst==root or dst==947) or not rawequal(chart.stockMaps,C_Map)
        or not rawequal(chart.stockForward,C_Map.GetWorldPosFromMapPos)
        or not rawequal(chart.stockInverse,C_Map.GetMapPosFromWorldPos)
        or not rawequal(chart.info,C_Map.GetMapInfo) or not rawequal(chart.rect,C_Map.GetMapRectOnMap)
        or not rawequal(chart.vector,CreateVector2D) or call(InCombatLockdown)~=false
        or not measurable(canvas) or call(canvas.IsVisible,canvas)~=true
        or not (clean(OpenMapAPI) and OpenMapAPI==nil and clean(OpenMap) and OpenMap==nil
            and clean(MapWiseAPI) and MapWiseAPI==nil) then return end
    return true
end
function stockChartInk.rectangle(src,dst,chart)
    if not stockChartInk.rectangleCurrent(dst,chart) then return end
    local root=chart.root
    local function typed(m,k,parent)
        local row=call(chart.info,m)
        if type(row)~="table" then return false end
        local id,kind,p,flags=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID"),rawget(row,"flags")
        return finite(id) and id==m and finite(kind) and kind==k and finite(p) and p==parent
            and finite(flags) and flags>=0 and flags%1==0 and math.floor(flags/128)%2==0
            and math.floor(flags/1048576)%2==0
    end
    if not typed(src,3,root) or not typed(root,2,947) or dst==947 and not typed(dst,1,0) then return end
    if chart.rect==nil then return nil,nil,nil,nil,true end
    if type(chart.rect)~="function" then return end
    local function bounds(ok,...)
        if not ok then return end
        if select("#",...)==0 then return nil,nil,nil,nil,true end
        if select("#",...)~=4 then return end
        return ...
    end
    local l,r,t,b,missing=bounds(pcall(chart.rect,src,dst))
    if missing then return nil,nil,nil,nil,true end
    if finite(l) and finite(r) and finite(t) and finite(b) and 0<=l and l<r and r<=1 and 0<=t and t<b and b<=1 then
        return l,r,t,b
    end
end
function stockChartInk.onRectangle(chart,src,x,y,dst,world,vec)
    if not fraction(x,y) or not (chart.root==1414 and world==1 or chart.root==1415 and world==0) then return end
    if chart.basis==nil then
        local l,r,t,b=stockChartInk.rectangle(src,dst,chart)
        chart.basis=l and {src,l,r,t,b} or false
    end
    local c=chart.basis
    if not c or src~=c[1] then return end
    local id,v=call(chart.stockInverse,world,vec,src)
    if not finite(id) or id~=src or not v then return end
    local a,b=call(call(frameMember,v,"GetXY"),v)
    if not fraction(a,b) or math.abs(a-x)>.000001 or math.abs(b-y)>.000001 then return end
    return c[2]+x*(c[3]-c[2]),c[4]+y*(c[5]-c[4])
end

-- Only while a long stock walk needs the rectangle. The projection window
-- belongs to this paint, source chart, body sample and current destination.
function stockChartInk.windowOwner(snapshot,quest,kind,zone,root)
    local path,goal=snapshot.path,snapshot.selected
    local maps,log,body=C_Map,C_QuestLog,UnitPosition
    local char,settings=AT.char,AT.db
    local nextPoint,scoped=log and log.GetNextWaypoint,log and log.GetNextWaypointForMap
    local read,watch,proof=AT.GetWalkingNavigationID,AT.GetSignedOverviewPinEpoch,AT.CheckPublishedDryWalk
    local version,build=call(GetBuildInfo)
    local x,y,z,world=call(body,"player")
    local pin,epoch=call(AT.GetSignedOverviewPinEpoch)
    if not (version=="1.60.1" and (build=="71542" or build==71542 or build=="71619" or build==71619)
        and char and settings and snapshot.quest==quest and path.roadAware==false
        and goal and goal.map==zone and fraction(goal.x,goal.y) and finite(epoch)
        and finite(x) and finite(y) and (x~=0 or y~=0) and finite(z) and z~=0
        and (world==0 and root==1415 or world==1 and root==1414)
        and not (snapshot.caveStaging or snapshot.metricWitness or path.current71542Approach
            or path.gromgolApproach or path.freewindApproach or path.coldForwardWaypoint)) then return end
    local gx,gy=goal.x,goal.y
    local function current()
        if not (rawequal(maps,C_Map) and rawequal(log,C_QuestLog) and rawequal(body,UnitPosition)
            and rawequal(AT.char,char) and rawequal(AT.db,settings) and settings.enabled~=false
            and rawequal(read,AT.GetWalkingNavigationID) and rawequal(watch,AT.GetSignedOverviewPinEpoch)
            and rawequal(proof,AT.CheckPublishedDryWalk) and goal.map==zone and goal.x==gx and goal.y==gy
            and settings.showQuestRoute==true and rawequal(snapshot.path,path) and rawequal(snapshot.selected,goal)
            and call(maps.GetBestMapForUnit,"player")==zone and controllerWalkPhase()) then return false end
        local id,source=call(AT.GetWalkingNavigationID)
        if id~=quest or source~=kind then return false end
        if kind=="waypoint" then
            local target,owner,raw=call(AT.GetSelectedUserWaypoint)
            if not (raw==zone and owner==nil and type(target)=="table" and target.map==zone and target.x==gx and target.y==gy
                and call(AT.DoesPublishedWaypointMatch,path,owner,raw)==true) then return false end
        else
            if not (log and (kind=="selected" or kind=="nearby" or kind=="watched" or kind=="hud" or kind=="order")
                and call(log.IsOnQuest,quest)==true and call(AT.IsQuestTurnInNavigation,quest)==false) then return false end
            if not (rawequal(nextPoint,log.GetNextWaypoint) and rawequal(scoped,log.GetNextWaypointForMap)) then return false end
            local m,u,v=call(nextPoint,quest)
            local a,b=call(scoped,quest,zone)
            if not (m==zone and u==gx and v==gy and a==gx and b==gy) then return false end
        end
        local owner,revision=call(AT.GetSignedOverviewPinEpoch)
        local a,b,c,w=call(body,"player")
        return rawequal(owner,pin) and revision==epoch and a==x and b==y and c==z and w==world
    end
    if not current() then return end
    local u,v,why=call(AT.GetWaypointPlayerCoordinates,zone,false)
    if why or not fraction(u,v) then return end
    local origin={map=zone,x=u,y=v}
    return function()
        return call(proof,path,quest,origin)==true and current()
    end
end

local function project(src,x,y,dst,allowSibling,chart,strictWake,window,index,priorVertex)
    if controller then
        if chart and allowSibling then return projectController(controller,src,x,y,chart.recoverPending==true) end
        return
    end
    if not finite(src) or not finite(x) or not finite(y) then return end
    if src==dst and not stitch and not mapWise then return x,y end
    if not (CreateVector2D and C_Map.GetWorldPosFromMapPos
        or stitch and type(stitch.WorldFromMap)=="function" and type(stitch.MapFromWorld)=="function") then return end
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
        -- These are already ordinary, sourced chart coordinates of the
        -- verified walking path/objective, not a hidden player position.
        -- OpenMap's documented normalized chart transform is the same
        -- one used by the now working herbalism overlays.
        if type(stitch.WorldFromMap)=="function" and type(stitch.MapFromWorld)=="function" and fraction(x,y) then
            local u,v=call(stitch.WorldFromMap,src,x,y)
            if finite(u) and finite(v) then
                local a,b=call(stitch.MapFromWorld,dst,u,v)
                if finite(a) and finite(b) and math.abs(a)<100 and math.abs(b)<100 then return a,b end
            end
            return
        end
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
    local atlas=chart and chart.atlas
    if atlas and (not finite(parent) or parent~=atlas) then return end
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
    if chart and (chart.dryOverview or chart.zoneWorld) then
        local wx,wy=call(call(frameMember,vec,"GetXY"),vec)
        if not trustedAddonWorldPoint(src,x,y,world,vec,wx,wy) then return end
        if chart.zoneWorld then
            if world~=chart.zoneWorld then return end
            chart.zoneX,chart.zoneY=wx,wy
        end
    end
    if chart and allowSibling and dstKind==3 and AT.GetRouteProjectionWorld then
        local destinationWorld=AT.GetRouteProjectionWorld(dst,chart)
        if chart.zoneWorld and destinationWorld~=world then
            -- A wrong-world center during layout is not a permanent
            -- answer. Keep the reader's existing retry deadline and
            -- leave these vertices in the bounded failed-point queue.
            chart.worldProofID=nil
            chart.zoneWaiting=true
            return
        end
        if finite(destinationWorld) and world~=destinationWorld then return end
    end
    local id,dstVec,a,b,continued
    local cold=chart and chart.coldForward
    if cold then
        local ok
        ok,id,dstVec=pcall(C_Map.GetMapPosFromWorldPos,world,vec,dst)
        if not ok or not clean(id) or not clean(dstVec) then return end
    elseif chart and (chart.recoverPending or chart.dryOverview) then
        local ok
        ok,id,dstVec=pcall(C_Map.GetMapPosFromWorldPos,world,vec,dst)
        if not ok or not clean(id) or not clean(dstVec) then return end
        if dstVec==nil and (id==nil or id==dst) then
            if id==nil and chart.root then
                if window and index and index>=window.first and index<window.first+24 then
                    if window.current==nil then
                        window.current=call(stockChartInk.windowOwner,window.snapshot,window.quest,window.kind,src,chart.root) or false
                    end
                    if window.current then a,b=stockChartInk.onRectangle(chart,src,x,y,dst,world,vec) end
                elseif not window then
                    a,b=stockChartInk.onRectangle(chart,src,x,y,dst,world,vec)
                end
            end
            -- The inverse may return nothing during a same-chart replan.
            -- Reuse only an identical suffix vertex, and only through the
            -- strict live world round trip and anchor checks below.
            if not a and id==nil and strictWake and chart.root==dst and type(priorVertex)=="table"
                and not priorVertex[3] and fraction(priorVertex[1],priorVertex[2]) then
                a,b,continued=priorVertex[1],priorVertex[2],true
            end
            if not a then return nil,nil,nil,true end
        end
    else id,dstVec=call(C_Map.GetMapPosFromWorldPos,world,vec,dst) end
    if finite(id) and id==dst and clean(dstVec) and dstVec then
        a,b=call(call(frameMember,dstVec,"GetXY"),dstVec)
    end
    if chart and chart.dryOverview and id==dst and a==0 and b==0 then return nil,nil,nil,true end
    if cold then
        local blank=id==nil and dstVec==nil or id==dst and (dstVec==nil or a==0 and b==0)
        if blank and (dstKind==2 or dstKind==3) then
            chart.coldAxes=chart.coldAxes or {}
            local exact=call(AT.ProjectExactColdWalkChart,world,vec,dst,chart.coldAxes,dstKind==2)
            if exact then return exact.x,exact.y end
            -- These out-of-chart coordinates are screen parameters only.
            -- The corresponding signed edge still needs a native check
            -- at its visible clip points, not an extrapolated route vertex.
            if chart.crossOpen and dstVec==nil and dstKind==3 and AT.ProjectRouteZoneBoundary then
                local p,q=call(AT.ProjectRouteZoneBoundary,world,vec,dst,chart.coldAxes)
                if finite(p) and finite(q) and not fraction(p,q) then return p,q,true end
            end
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
    if strictWake or chart and chart.stockProofActive then
        -- Ordinary stock continent coordinates can be readable but
        -- still identify the wrong physical point. Do not cache it as
        -- a verified stroke or treat it as an early-recovery nil.
        local root=atlas or dst
        if not fraction(a,b) or not (root==1414 and world==1 or root==1415 and world==0) then return end
        local actual,sample=call(C_Map.GetWorldPosFromMapPos,dst,CreateVector2D(a,b))
        local wx,wy=call(vec.GetXY,vec)
        local ax,ay
        if clean(sample) and sample then ax,ay=call(call(frameMember,sample,"GetXY"),sample) end
        if not finite(actual) or actual~=world or not finite(wx) or not finite(wy) or not finite(ax) or not finite(ay)
            or (ax-wx)^2+(ay-wy)^2>.10^2 then return end
        -- Retain two already verified mainland vertices as checks on
        -- the projection cache. These never supply a point for drawing.
        if chart and chart.root and chart.dryOverview and index and (id==dst or continued) then
            local anchor=chart.lastDirect or {}
            anchor.src,anchor.x,anchor.y,anchor.u,anchor.v=src,x,y,a,b
            anchor.world,anchor.wx,anchor.wy=world,wx,wy
            if chart.firstDirect then chart.lastDirect=anchor else chart.firstDirect=anchor end
            chart.directAdded=true
            chart.directVector=chart.directVector or chart.vector
        end
    end
    if chart and chart.root and id==nil and a and not continued then
        chart.rectUsed=true
        if window then
            local slots=chart.rectSlots or {}
            slots[#slots+1]=index
            chart.rectSlots=slots
        end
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
local function clip(ax,ay,bx,by,bounds)
    bounds=bounds or viewBounds
    local left,right,top,bottom=bounds[1],bounds[2],bounds[3],bounds[4]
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
-- Local screen clipping for a cold cross-Zone OpenMap path only. Clip
-- parameters must coincide with the already-solved physical segment, and
-- both visible endpoints must be independently verified by native forward.
local function checkedOpenMapEdge(scope,A,B,a,b,u,v,startX,startY)
    if not scope or scope.work>=24 then return false end
    local ax,ay,bx,by=clip(startX,startY,u,v)
    if not finite(ax) or not finite(ay) or not finite(bx) or not finite(by) then return false end
    scope.work=scope.work+1
    -- Pay for current owner, camera and floor only if this new edge could
    -- draw on-screen. The prior exact points do not need another witness.
    if scope.ready==nil then scope.ready=scope.prepare()==true end
    if not scope.ready then return false end
    local function point(map,x,y)
        if not finite(map) or not fraction(x,y) then return end
        local w,p=call(scope.forward,map,call(scope.vector,x,y))
        local X,Y
        if clean(p) and p then X,Y=call(p.GetXY,p) end
        if finite(w) and w==scope.world and finite(X) and finite(Y) then return X,Y end
    end
    local X,Y=point(A.map,A.x,A.y)
    local U,V=point(B.map,B.x,B.y)
    if not X or not U then return false end
    local dx,dy=u-a,v-b
    local function measured(x,y)
        local f
        if math.abs(dx)>=math.abs(dy) and dx~=0 then f=(x-a)/dx
        elseif dy~=0 then f=(y-b)/dy end
        if not finite(f) or f<-.0000001 or f>1.0000001
            or x<-.0000001 or x>1.0000001 or y<-.0000001 or y>1.0000001 then return false end
        local px,py=point(scope.map,math.max(0,math.min(1,x)),math.max(0,math.min(1,y)))
        local tx,ty=X+(U-X)*f,Y+(V-Y)*f
        return px~=nil and (px-tx)^2+(py-ty)^2<=.10^2
    end
    local good=measured(ax,ay) and measured(bx,by)
    if good then scope.used=true end
    return good
end

-- Native region setters normally return nil. Retry a transient refusal
-- once, on this same region. Permanent failures still withdraw the overlay.
function stockChartInk.privateWorldWrite(r,ticket)
    if ticket and not ticket.published and not ticket.settling and ticket.ownerCurrent
        and not ticket.ownerCurrent() then return false end
    if not ticket or not ticket.privateWorldWitness then return true end
    if AT.routeInkPair~=ticket or ticket.revoked or call(ticket.privateWorldWitness)~=true
        or not measurable(r) or call(r.IsProtected,r)~=false then return false end
    local parent=call(r.GetParent,r)
    local host=ticket.privateWorldHost
    local saved=host and surfaces[host]
    local layer=saved and saved[1]
    return layer and measurable(layer) and call(layer.IsProtected,layer)==false
        and call(layer.GetParent,layer)==host and (r==layer and parent==host or r~=layer and parent==layer)
end
function stockChartInk.write(r,fn,...)
    local ticket=AT.routeInkPair
    if not stockChartInk.privateWorldWrite(r,ticket)
        or ticket and not ticket.published and not ticket.settling and ticket.ownerCurrent and not ticket.ownerCurrent()
        then error("private world stroke owner changed") end
    local ok,result=pcall(fn,r,...)
    if ok and not clean(result) then error("world route stroke unavailable") end
    if ok and result~=false then return end
    if not stockChartInk.privateWorldWrite(r,ticket)
        or ticket and not ticket.published and not ticket.settling and ticket.ownerCurrent and not ticket.ownerCurrent()
        then error("private world stroke owner changed") end
    result=fn(r,...)
    if not clean(result) or result==false then error("world route stroke refused") end
end
function stockChartInk.reveal(r)
    for attempt=1,2 do
        stockChartInk.write(r,r.Show)
        local shown
        if lines.visibleHost and type(r.IsVisible)=="function" then shown=r:IsVisible() else shown=r:IsShown() end
        if not clean(shown) then error("world route visibility unavailable") end
        if shown==true then return true end
        if shown~=false then error("world route visibility unavailable") end
    end
    return false
end
-- Only sample during a dry-graph handoff, never on an unchanged
-- contour or an ordinary leading trim. The walking owner remains
-- responsible for certifying the path and segment.
-- A cooperative replan can release Walking's publication one render
-- before the replacement exists. Only the retained local native-pin bank
-- may bridge that interval. Never use this to bless a new goal or path.
function stockChartInk.providerAbsent(key)
    local ok,value=pcall(frameMember,_G,key)
    return ok and clean(value) and value==nil
end
-- An installed OpenMap can be inactive while Blizzard owns the map.
-- This exception is only for reopening an already painted stock zone.
function stockChartInk.stockReopen(candidateHost,bank)
    local canvas,lines=candidateHost or canvas,bank or lines
    if not stockChartInk.providerAbsent("MapWiseAPI") then return false end
    if stockChartInk.providerAbsent("OpenMapAPI") and stockChartInk.providerAbsent("OpenMap") then return true end
    local function member(obj,key)
        local ok,value=pcall(frameMember,obj,key)
        if ok and (not issecretvalue or not issecretvalue(value)) then return value end
    end
    local api,addon=member(_G,"OpenMapAPI"),member(_G,"OpenMap")
    if type(api)~="table" or type(addon)~="table" or member(api,"major")~=1 or member(api,"version")~=7
        or lines.artID==nil or lines.stitchedView or not measurable(canvas) then return false end
    local ok,art=pcall(frameMember,WorldMapFrame,"mapArtID")
    if not ok or not clean(art) or not (art==nil and lines.artID==false or finite(art) and art==lines.artID) then return false end
    local get=member(addon,"GetModule")
    local mod=call(get,addon,"worldmap",true)
    local port=member(WorldMapFrame,"ScrollContainer")
    if type(mod)~="table" or not measurable(port) or not rawequal(member(port,"Child"),canvas)
        or not rawequal(call(member(canvas,"GetParent"),canvas),port)
        or call(member(port,"IsVisible"),port)~=true then return false end
    local aspect=Enum and Enum.SecretAspect and Enum.SecretAspect.Alpha
    if not finite(aspect) then return false end
    if not (call(member(api,"Showing"))==false
        and call(member(api,"IsStitched"))==false and call(member(mod,"OwnViewOn"))==false
        and call(member(mod,"PadViewShown"))==false and call(member(mod,"DungeonViewShown"))==false
        and rawequal(member(_G,"OpenMapAPI"),api) and rawequal(member(_G,"OpenMap"),addon)
        and rawequal(call(get,addon,"worldmap",true),mod) and stockChartInk.providerAbsent("MapWiseAPI")) then return false end
    if call(member(canvas,"HasSecretAspect"),canvas,aspect)~=false then return false end
    local alpha=call(member(canvas,"GetEffectiveAlpha"),canvas)
    return finite(alpha) and alpha>0
end
function stockChartInk.pinMatch(snapshot,owner,raw,combatPin)
    local path=snapshot.path
    local match=call(AT.DoesPublishedWaypointMatch,path,owner,raw)
    if match==nil and type(snapshot.metricWitness)=="function" and path.current71542Graph then return false end
    if combatPin and match==false and owner==nil and raw==snapshot.selected.map
        and call(combatPin)==true then return true end
    -- Closing a chart retires its pixels. Reopening that same stock
    -- chart can reproject the independently current minimap lease while
    -- the walking provider is waiting for a coordinate conversion.
    if match==false and owner==nil and finite(raw) and type(snapshot.metricWitness)=="function"
        and snapshot.quest==-1 and path.current71542Graph==true and not path.caveLayered
        and snapshot.selected and snapshot.selected.map==raw and lines and (not lines.walkPath or lines.parked==path)
        and lines.closedPin==path and lines.chart==raw and lines.mapHost==WorldMapFrame and lines.canvasHost==canvas
        and measurable(WorldMapFrame) and measurable(canvas)
        and call(stockChartInk.stockReopen)==true and call(WorldMapFrame.IsVisible,WorldMapFrame)==true
        and call(canvas.IsVisible,canvas)==true and call(WorldMapFrame.GetCanvas,WorldMapFrame)==canvas
        and call(WorldMapFrame.GetMapID,WorldMapFrame)==raw and call(C_Map.GetBestMapForUnit,"player")==raw
        and call(snapshot.metricWitness)==true and call(AT.IsCommittedWalkPaintCurrent,path)==true
        and lines and lines.closedPin==path then return true end
    -- A stock child-to-zone change drops every old pixel. Only the
    -- previously painted local pin may use the committed minimap proof
    -- to start a fresh projection onto its own verified parent chart.
    if match==false and owner==nil and finite(raw) and type(snapshot.metricWitness)=="function"
        and path.current71542Graph==true and not path.caveLayered and snapshot.selected and snapshot.selected.map==raw
        and lines and lines.parentPin==path and measurable(WorldMapFrame) and measurable(canvas)
        and rawequal(lines.mapHost,WorldMapFrame) and rawequal(lines.canvasHost,canvas)
        and stockChartInk.providerAbsent("OpenMapAPI") and stockChartInk.providerAbsent("OpenMap") and stockChartInk.providerAbsent("MapWiseAPI")
        and call(WorldMapFrame.IsVisible,WorldMapFrame)==true
        and call(canvas.IsVisible,canvas)==true and call(WorldMapFrame.GetCanvas,WorldMapFrame)==canvas
        and call(WorldMapFrame.GetMapID,WorldMapFrame)==raw and call(AT.GetOutdoorMicroRouteParent,lines.chart)==raw
        and call(C_Map.GetBestMapForUnit,"player")==raw and call(snapshot.metricWitness)==true
        and call(AT.IsCommittedWalkPaintCurrent,path)==true and lines and lines.parentPin==path then return true end
    if match~=false or type(snapshot.metricWitness)~="function" or owner~=nil or not finite(raw) or path.current71542Graph~=true
        or path.caveLayered or not lines or lines.revoked or lines.walkPath~=path
        or lines.canvasHost~=canvas or not snapshot.selected or snapshot.selected.map~=raw then return match end
    return call(AT.IsCommittedWalkPaintCurrent,path)==true and lines and not lines.revoked
        and lines.walkPath==path or false
end

function stockChartInk.guardBody(path)
    if not path.current71542Graph or lines.guard then return end
    local x,y,z,w=call(UnitPosition,"player")
    lines.guard={x,y,z,w,UnitPosition,C_Map,AT.CheckPublishedDryWalk,AT.GetBundledWalkingAPI}
end
function stockChartInk.sameBody(g,path)
    local x,y,z,w=call(UnitPosition,"player")
    return finite(x) and finite(y) and finite(z) and finite(w)
        and finite(g[1]) and finite(g[2]) and finite(g[3]) and finite(g[4]) and w==g[4]
        and (x==g[1] and y==g[2] and z==g[3] or (x~=g[1] or y~=g[2])
            and (x-g[1])^2+(y-g[2])^2<=3.5^2 and call(AT.IsCommittedWalkPaintCurrent,path)==true)
        and UnitPosition==g[5] and C_Map==g[6] and AT.CheckPublishedDryWalk==g[7]
        and AT.GetBundledWalkingAPI==g[8]
end
function stockChartInk.newPair()
    local function acquire(layer)
        local ticket=AT.routeInkPair
        if not stockChartInk.privateWorldWrite(overlay,ticket) then error("private world surface changed") end
        local ok,r=pcall(overlay.CreateLine,overlay,nil,layer)
        if not ok or not r then
            if not stockChartInk.privateWorldWrite(overlay,ticket) then error("private world surface changed") end
            r=assert(overlay:CreateLine(nil,layer))
        end
        if not stockChartInk.privateWorldWrite(r,ticket) then error("private world line ownership changed") end
        r:Hide()
        return r
    end
    local region=lines.partial or acquire("OVERLAY")
    lines.partial=region
    region.autoTrackGlow=acquire("ARTWORK")
    lines.partial=nil
    return region
end
-- Cached coordinates do not prove local visibility. Check just one retained
-- body per accepted projection. Never show a parent, defeat an ancestor fade,
-- or restore withdrawn art. A native callback can revoke the bank mid-write.
function stockChartInk.localInk(host,parent,bank,count,path)
    if not (path and count>0 and host and parent and host==overlay and parent==canvas and bank==lines and bank.walkPath==path and not bank.revoked and not host.nqtDunemaulMuted) then return end
    local index=(bank.nqtProbe or 0)%count+1
    bank.nqtProbe=index
    local r=bank[index]
    if not (r and r.nqtShown) then return end
    if host.IsForbidden and not stockChartInk.receipt(host.IsForbidden,host,false)
        or r.IsForbidden and not stockChartInk.receipt(r.IsForbidden,r,false)
        or host.CanBeAccessedInContext and not stockChartInk.receipt(host.CanBeAccessedInContext,host,true)
        or r.CanBeAccessedInContext and not stockChartInk.receipt(r.CanBeAccessedInContext,r,true) then return end
    local layer=host:GetAlpha()
    local alpha=r:GetAlpha()
    local shown=r:IsShown()
    if not (finite(layer) and finite(alpha) and clean(shown)) then return end
    if layer>0 and alpha>0 and shown==true then return end
    local function allowed(f,owner)
        return (not f.IsForbidden or stockChartInk.receipt(f.IsForbidden,f,false))
            and (not f.CanBeAccessedInContext or stockChartInk.receipt(f.CanBeAccessedInContext,f,true))
            and stockChartInk.receipt(f.IsProtected,f,false) and stockChartInk.receipt(f.GetParent,f,owner)
    end
    local function current()
        return allowed(host,parent) and allowed(r,host) and stockChartInk.receipt(host.IsVisible,host,true)
            and host==overlay and parent==canvas and bank==lines and bank.walkPath==path and not bank.revoked and not host.nqtDunemaulMuted and bank[index]==r and r.nqtShown
    end
    if layer==0 and current() then host:SetAlpha(1) end
    if alpha==0 and current() then r:SetAlpha(1) end
    if shown==false and current() then r:Show() end
end
-- A small passive ring identifies the already verified route endpoint,
-- including approach-only routes. It is not a native quest POI or an
-- interactive destination; never invent a pin past the solved line.
function stockChartInk.routeEndOwned(bank,pin,parent)
    return bank and pin and bank.routeEnd==pin and parent and measurable(pin)
        and stockChartInk.receipt(pin.IsProtected,pin,false) and stockChartInk.receipt(pin.GetParent,pin,parent)
end
-- A different marker for the same objective reuses its owned world pin.
-- Move that anchor only after both new body sets pass readback and before
-- releasing either previous set. Restore the old point on pair rollback.
function stockChartInk.stageMarker(t,path,w,h)
    local bank,layer,host=lines,overlay,canvas
    local pin=bank and bank.routeEnd
    local pt,bounds=points and points[#path.waypoints],viewBounds
    -- A previously clipped destination has no visible pin to hand off.
    -- Leave initial display to the normal route-end painter.
    if not pin or stockChartInk.routeEndOwned(bank,pin,layer) and stockChartInk.receipt(pin.IsShown,pin,false) then return true end
    if not pt or not bounds or not finite(pt[1]) or not finite(pt[2]) then return false end
    if pt[1]<bounds[1] or pt[1]>bounds[2] or pt[2]<bounds[3] or pt[2]>bounds[4] then return true end
    local function owns()
        return lines==bank and overlay==layer and canvas==host and not bank.revoked
            and AT.routeInkPair==t and t.path==path and not t.published and not t.revoked
            and stockChartInk.routeEndOwned(bank,pin,layer)
    end
    local function read()
        if not owns() then return end
        local ok,a,b,c,x,y=pcall(pin.GetPoint,pin,1)
        if ok and clean(a) and clean(b) and clean(c) and a=="CENTER" and b==layer and c=="TOPLEFT"
            and finite(x) and finite(y) and owns() then return x,y end
    end
    local x,y=pt[1]*w,-pt[2]*h
    local u,v=read()
    if not u or not stockChartInk.receipt(pin.IsVisible,pin,true) or not t.visible(pin) then return false end
    local function positioned()
        local a,b=read()
        return a and math.abs(a-x)<.001 and math.abs(b-y)<.001
            and stockChartInk.receipt(pin.IsVisible,pin,true) and t.visible(pin)
    end
    t.markerVisible=positioned
    if positioned() then return true end
    if not owns() then return false end
    t.restoreMarker=function()
        if positioned() and owns() then call(pin.SetPoint,pin,"CENTER",layer,"TOPLEFT",u,v) end
    end
    local ok,result=pcall(pin.SetPoint,pin,"CENTER",layer,"TOPLEFT",x,y)
    return ok and clean(result) and result~=false and positioned()
end

function stockChartInk.paintRouteEnd(bank,path,used,w,h,turnIn)
    if not bank or bank~=lines then return end
    local pin=bank.routeEnd
    local layer,host=overlay,canvas
    local pt=path and points and points[#path.waypoints]
    local bounds=viewBounds
    local function current()
        return bank==lines and layer==overlay and host==canvas and bank.walkPath==path and not bank.revoked
            and stockChartInk.routeEndOwned(bank,pin,layer)
    end
    if used<=0 or not pt or not finite(pt[1]) or not finite(pt[2])
        or not bounds or pt[1]<bounds[1] or pt[1]>bounds[2] or pt[2]<bounds[3] or pt[2]>bounds[4]
        or not layer or type(layer.CreateTexture)~="function" then
        if stockChartInk.routeEndOwned(bank,pin,layer) then call(pin.Hide,pin) end
        -- No marker is required for a positively clipped destination.
        return pt and bounds and finite(pt[1]) and finite(pt[2])
            and (pt[1]<bounds[1] or pt[1]>bounds[2] or pt[2]<bounds[3] or pt[2]>bounds[4])
            and (not pin or stockChartInk.receipt(pin.IsShown,pin,false))
    end
    if not pin then
        local created=call(layer.CreateTexture,layer,nil,"OVERLAY")
        if not created or bank~=lines or layer~=overlay then return end
        pin=created;bank.routeEnd=pin
        if type(pin.SetTexture)~="function" or type(pin.SetSize)~="function" or type(pin.SetPoint)~="function"
            or type(pin.Show)~="function" or type(pin.Hide)~="function" then return end
    end
    if not current() then return end
    local asset="Interface\\AddOns\\NQT\\LevelGuideQuestCircle"
    local function write(fn,...)
        if not current() or type(fn)~="function" then return false end
        local ok,r=pcall(fn,pin,...)
        return ok and clean(r) and r~=false and current()
    end
    local function texture(assigned)
        if type(pin.GetTexture)~="function" then return bank.endTexture==asset or assigned,true end
        local ok,value=pcall(pin.GetTexture,pin)
        if not ok or not clean(value) then return nil,false end
        if value==nil then return false,true end
        local id=finite(value) and value>0 and value or nil
        if type(pin.GetTextureFilePath)=="function" then
            local found,p=pcall(pin.GetTextureFilePath,pin)
            if not found or not clean(p) then return nil,false end
            if type(p)=="string" then value=p end
        end
        if type(value)=="string" then
            return value:gsub("/","\\"):lower():gsub("%.tga$","")==asset:lower(),true,id
        end
        if id then return bank.endTextureID==id or assigned and bank.endTextureID==nil,true,id end
        return false,true
    end
    local textureOK,readable,id=texture()
    if not readable then return end
    if not textureOK then
        if not write(pin.SetTexture,asset) then write(pin.Hide);return end
        textureOK,readable,id=texture(true)
        if not readable then return end
        if not textureOK then write(pin.Hide);return end
    end
    if id then bank.endTextureID=id end
    bank.endTexture=asset
    local width,height=call(pin.GetWidth,pin),call(pin.GetHeight,pin)
    if not clean(width) or not clean(height) then return end
    local wrongSize=finite(width) and finite(height) and (math.abs(width-16)>.001 or math.abs(height-16)>.001)
    if not bank.endSize or wrongSize then
        if not write(pin.SetSize,16,16) then if wrongSize then write(pin.Hide) end;return end
        width,height=call(pin.GetWidth,pin),call(pin.GetHeight,pin)
        if not clean(width) or not clean(height) then return end
        if finite(width) and finite(height) and (math.abs(width-16)>.001 or math.abs(height-16)>.001) then write(pin.Hide);return end
        bank.endSize=true
    end
    local r,g,b=turnIn and .43 or 1,turnIn and 1 or .85,turnIn and .38 or .30
    local tint=turnIn and 2 or 1
    local function tintRead()
        if type(pin.GetVertexColor)~="function" then return bank.endTint==tint,true,false end
        local ok,R,G,B,A=pcall(pin.GetVertexColor,pin)
        if not ok or not clean(R) or not clean(G) or not clean(B) or not clean(A) then return nil,false,false end
        if finite(R) and finite(G) and finite(B) and finite(A) then
            return math.abs(R-r)<.005 and math.abs(G-g)<.005 and math.abs(B-b)<.005 and math.abs(A-1)<.005,true,true
        end
        return bank.endTint==tint,true,false
    end
    local tintOK,tintReadable,tintKnown=tintRead()
    if not tintReadable then return end
    if type(pin.SetVertexColor)=="function" and not tintOK then
        if not write(pin.SetVertexColor,r,g,b,1) then if tintKnown then write(pin.Hide) end;return end
        local correct,readable,known=tintRead()
        if not readable then return end
        if known and not correct then write(pin.Hide);return end
        bank.endTint=tint
    end
    local alpha=call(pin.GetAlpha,pin)
    if finite(alpha) and alpha==0 and not write(pin.SetAlpha,1) then return end
    local x,y=pt[1]*w,-pt[2]*h
    local moved=bank.endX~=x or bank.endY~=y
    local actualPoint
    if type(pin.GetPoint)=="function" then
        local ok,p,relative,rp,a,b=pcall(pin.GetPoint,pin,1)
        if not ok or not clean(p) or not clean(relative) or not clean(rp) or not clean(a) or not clean(b) then return end
        actualPoint=p
        moved=not (p=="CENTER" and relative==layer and rp=="TOPLEFT" and finite(a) and finite(b)
            and math.abs(a-x)<.001 and math.abs(b-y)<.001)
    end
    if moved then
        if actualPoint and actualPoint~="CENTER" and pin.ClearAllPoints and not write(pin.ClearAllPoints) then write(pin.Hide);return end
        if not write(pin.SetPoint,"CENTER",layer,"TOPLEFT",x,y) then if type(pin.GetPoint)=="function" then write(pin.Hide) end;return end
        if type(pin.GetPoint)=="function" then
            local p,relative,rp,a,b
            local ok
            ok,p,relative,rp,a,b=pcall(pin.GetPoint,pin,1)
            if not ok or not clean(p) or not clean(relative) or not clean(rp) or not clean(a) or not clean(b) then return end
            if p~="CENTER" or relative~=layer or rp~="TOPLEFT" or not finite(a) or not finite(b)
                or math.abs(a-x)>=.001 or math.abs(b-y)>=.001 then write(pin.Hide);return end
        end
        bank.endX,bank.endY=x,y
    end
    if not pin.IsShown or stockChartInk.receipt(pin.IsShown,pin,false) then write(pin.Show) end
    if AT.RoutePhysicalPending then
        local opacity=call(pin.GetAlpha,pin)
        return current() and stockChartInk.receipt(pin.IsShown,pin,true)
            and type(pin.GetPoint)=="function" and finite(opacity) and opacity>0
    end
end
function stockChartInk.retire(used)
    for i=used+1,#lines do
        local hidden=lines[i]
        if hidden.nqtShown then
            hidden:Hide();hidden.autoTrackGlow:Hide();hidden.nqtShown=false
        end
    end
end
-- SimpleLine setters return nothing. Confirm changed body anchors before
-- publishing the cache. Allow single-precision UI-unit roundoff only.
function stockChartInk.endpoint(region,key,expected,host,x,y)
    local get=region[key]
    if not clean(get) then error("opaque line reader") end
    if get==nil then return end -- legacy line adapters without readback
    if type(get)~="function" then error("invalid line reader") end
    local point,relative,u,v=get(region)
    if not clean(point) or point~=expected or not clean(relative) or not rawequal(relative,host)
        or not finite(u) or not finite(v) or math.abs(u-x)>1e-6*math.max(1,math.abs(x))
        or math.abs(v-y)>1e-6*math.max(1,math.abs(y)) then error("line anchor not confirmed") end
end
-- Single-result getters only. Preserve individual pcall and secrecy
-- checks without processing three unused multi-return positions.
function stockChartInk.scalar(fn,f)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,f)
    if ok and clean(value) then return value end
end
-- Native SimpleLine inherits SimpleRegion.GetAlpha, not the Frame-only
-- GetEffectiveAlpha. An explicitly supplied getter must still return an
-- ordinary positive result; never substitute a value for a denied getter.
-- On a documented native Line, combine its own alpha with the actual exact
-- visible parent Frame effective alpha. No inferred transparency or writes.
function stockChartInk.lineEffectiveAlpha(r,layer)
    local alpha=stockChartInk.scalar(r.GetAlpha,r)
    if not finite(alpha) or alpha<=0 or not stockChartInk.receipt(r.GetParent,r,layer) then return end
    if not stockChartInk.receipt(layer.IsVisible,layer,true) then return end
    local parentAlpha=stockChartInk.scalar(layer.GetEffectiveAlpha,layer)
    if not finite(parentAlpha) or parentAlpha<=0 then return end
    local getter=r.GetEffectiveAlpha
    if not clean(getter) then return end
    local effective=alpha*parentAlpha
    if getter~=nil then effective=stockChartInk.scalar(getter,r) end
    if finite(effective) and effective>0
        and stockChartInk.receipt(r.GetParent,r,layer) then return effective end
end
function stockChartInk.movable(f,host)
    local scalar=stockChartInk.scalar
    if f.IsForbidden and scalar(f.IsForbidden,f)~=false then return false end
    if f.CanBeAccessedInContext and scalar(f.CanBeAccessedInContext,f)~=true then return false end
    local alpha=scalar(f.GetAlpha,f)
    return scalar(f.IsProtected,f)==false and rawequal(scalar(f.GetParent,f),host)
        and scalar(f.IsVisible,f)==true and finite(alpha) and alpha>0
end

-- Zoom changes stroke weight, not the certified centerline. Keep the
-- visible pair and confirm its new native width before caching the scale.
-- Only called on a changed scale, after the normal handoff checks.
function stockChartInk.zoom(pool,used,scale)
    if pool.sizing then return true end
    local tick,host=pool.paintTick,overlay
    local function current()
        return pool==lines and pool.paintTick==tick and not pool.revoked and host==overlay
    end
    local function weight(r,wanted)
        if not current() or not stockChartInk.movable(r,host) then return false end
        local old=call(r.GetThickness,r)
        if not finite(old) or old<=0 or not current() then return false end
        if math.abs(old-wanted)<.00001 then return true end
        local ok,result=pcall(r.SetThickness,r,wanted)
        if not current() or not stockChartInk.movable(r,host) then return false end
        local actual=call(r.GetThickness,r)
        if finite(actual) and actual<=0 and current() then pcall(r.SetThickness,r,old) end
        return ok and clean(result) and result~=false and finite(actual) and actual>0 and math.abs(actual-wanted)<.00001
    end
    for i=1,used do
        local r=pool[i]
        if r.nqtScale~=scale then
            r.nqtScale=nil -- a partial resize must retry even if the zoom reverses
            pool.sizing=true
            local ran,ok=pcall(weight,r,1.65/scale)
            if ran and ok then ran,ok=pcall(weight,r.autoTrackGlow,4/scale) end
            pool.sizing=nil
            if not current() or pool[i]~=r then return false end
            r.nqtScale=ran and ok and scale or nil
        end
    end
    return current()
end

-- Use exactly the same forward-only merge for budgeting and drawing.
function stockChartInk.extends(ax,ay,bx,by,x,y)
    local dx,dy=bx-ax,by-ay
    local ex,ey=x-bx,y-by
    local dot=dx*ex+dy*ey
    return dot>0 and math.abs(dx*ey-dy*ex)<=dot*1e-10
end

-- Only the private, fully projected same-zone run is folded. Its vertices
-- are immutable {u,v,outside} tuples: retry replaces a slot, never edits it.
-- Check every slot and waypoint map, and test a raw edge against the live
-- viewport on every use. No frame, visibility or ownership evidence is saved.
function stockChartInk.fold(cache,way,map,first,last,fraction)
    local e=cache.idleEdges or {vertices={}}
    cache.idleEdges=e
    local vertices=e.vertices
    local reuse=e.first==first and e.last==last and e.fraction==fraction
    for i=first,last do
        if way[i].map~=map or not cache[i] then return end
        if vertices[i-first+1]~=cache[i] then reuse=false end
    end
    local hit,px,py,hx,hy
    local runs=0
    if not reuse then e.first=nil end
    for i=first,last do
        local p=cache[i]
        local x,y=p[1],p[2]
        if not reuse then
            if p[3] or not finite(x) or not finite(y) or x<0 or x>1 or y<0 or y>1 then return end
            vertices[i-first+1]=p
        end
        if px then
            if i==first+1 then px,py=px+(x-px)*fraction,py+(y-py)*fraction end
            if not reuse and (x~=px or y~=py) then
                if not hx or not stockChartInk.extends(hx,hy,px,py,x,y) then
                    runs=runs+1
                    if runs>64 then return end
                    if runs==1 then e.x,e.y=px,py end
                    hx,hy=px,py
                end
                e[2*runs-1],e[2*runs]=x,y
            end
            if not hit then
                local a,b,c,d=clip(px,py,x,y)
                hit=a and math.abs(a-c)+math.abs(b-d)>=.00001
                if hit and reuse then break end
            end
        end
        px,py=x,y
    end
    if not hit then return end
    if not reuse then
        if runs==0 then return end
        e.first,e.last,e.fraction,e.count=first,last,fraction,runs
    end
    cache.idleEdges=nil -- detached until all region writes have returned
    return e
end

local function line(i,w,h,ax,ay,bx,by,turnIn,artScale,waypoint,bounds,path)
    local x,y,u,v=clip(ax,ay,bx,by,bounds)
    if not x or (controller and x==u and y==v)
        or not controller and (math.abs(x-u)+math.abs(y-v))<.00001 then return false end
    local style=waypoint=="direct_bearing" and 6 or waypoint=="layer_advisory" and 5 or waypoint=="city_approach" and 4 or waypoint and 3 or turnIn and 2 or 1
    local a,b,c,d=x*w,-y*h,u*w,-v*h
    local region=lines[i]
    -- A leading edge can retire while every later edge stays in place.
    -- Find the retained end once near the head, then try that same
    -- offset in constant time. Only unconsumed slots on this canvas
    -- may swap. The normal checks below still apply both exact anchors.
    if i==1 then lines.shift,lines.spare,lines.trimSlot=nil,1,nil end
    if region and region.nqtShown and (region.nqtEndX~=c or region.nqtEndY~=d) then
        local shift=lines.shift
        local last=shift or (i<=3 and 8 or 0)
        for delta=shift or 1,last do
            local nextLine=lines[i+delta]
            if not nextLine or not nextLine.nqtShown then break end
            if nextLine.nqtEndX==c and nextLine.nqtEndY==d and nextLine.nqtStyle==style
                and nextLine.nqtScale==artScale then
                lines[i+delta],lines[i]=region,nextLine
                lines.shift,region=delta,nextLine
                break
            end
        end
    end
    if path and region and region.nqtShown then
        -- Even the first moving endpoint belongs to the visible bank until
        -- the complete new walk has passed projection and ownership checks.
        if region.nqtScale~=artScale or region.nqtStyle~=style
            or region.nqtEndX~=c or region.nqtEndY~=d
            or region.nqtX~=a or region.nqtY~=b then
            stockChartInk.guardBody(path)
            -- The accepted world path is stationary. Defer movement of
            -- its leading point until all chart and owner checks pass.
            local pair=AT.routeInkPair
            -- The same owned path can retain its physical stroke even
            -- during a joint ticket. Its deferred edit is applied and
            -- read back *inside* the transaction, never after publication.
            local samePathPair=pair and not pair.revoked and pair.path==path and lines.walkPath==path
            if (not pair or samePathPair) and (i==1 or region.nqtX==a and region.nqtY==b and region.nqtScale~=artScale)
                and (lines.walkPath==path or lines.continues==path) and lines.canvasHost==canvas and lines.chartW==w and lines.chartH==h
                and region.nqtStyle==style and region.nqtEndX==c and region.nqtEndY==d
                and (region.nqtScale==artScale or lines.zoomChart)
                and (a~=c or b~=d) and lines.visibleHost and not lines.sliding
                and stockChartInk.movable(region,overlay) and stockChartInk.movable(region.autoTrackGlow,overlay)
                and (region.nqtScale==artScale or type(region.GetThickness)=="function"
                    and type(region.autoTrackGlow.GetThickness)=="function") then
                if region.nqtScale~=artScale then lines.zoomPending=true end
                if i==1 and (a~=region.nqtX or b~=region.nqtY) then lines.leading,lines.leadX,lines.leadY=region,a,b end
                return true
            end
            local spare=math.max(i+1,lines.spare)
            while lines[spare] and lines[spare].nqtShown do spare=spare+1 end
            lines.spare=spare+1
            local replacement=lines[spare] or stockChartInk.newPair()
            if i==1 and lines.walkPath==path and region.nqtEndX==c and region.nqtEndY==d
                and region.nqtStyle==style and region.nqtScale==artScale then lines.trimSlot=spare end
            lines[spare],lines[i]=region,replacement
            region=replacement
        end
    end
    if path and (not region or not region.nqtShown) then stockChartInk.guardBody(path) end
    if not region then
        region=stockChartInk.newPair()
        lines[i]=region
    end
    local glow=region.autoTrackGlow
    if region.nqtVertexUnproved and not region.nqtShown then
        local known,alpha=call(AT.ReadRouteLineVertexAlpha,region)
        if known~=true then error("world draft vertex unavailable") end
        if alpha==0 then
            if not measurable(region) or call(region.IsProtected,region)~=false or call(region.GetParent,region)~=overlay
                or call(region.IsShown,region)~=false then error("world draft vertex owner changed") end
            stockChartInk.write(region,region.SetVertexColor,1,1,1,1)
            known,alpha=call(AT.ReadRouteLineVertexAlpha,region)
            if known~=true or alpha~=1 then error("world draft vertex refused") end
        end
        region.nqtVertexUnproved=nil
    end
    if region.nqtScale~=artScale then
        stockChartInk.write(region,region.SetThickness,1.65/artScale)
        stockChartInk.write(glow,glow.SetThickness,4/artScale)
        region.nqtScale=artScale
    end
    if region.nqtStyle~=style then
        if style==6 then
            stockChartInk.write(region,region.SetColorTexture,.42,.65,.94,.78)
            stockChartInk.write(glow,glow.SetColorTexture,.25,.40,.70,.01)
        elseif style==5 then
            stockChartInk.write(region,region.SetColorTexture,.75,.82,.89,.86)
            stockChartInk.write(glow,glow.SetColorTexture,.35,.40,.46,.04)
        elseif style==4 then
            stockChartInk.write(region,region.SetColorTexture,.82,.45,1,.96)
            stockChartInk.write(glow,glow.SetColorTexture,.60,.24,1,.35)
        elseif style==3 then
            stockChartInk.write(region,region.SetColorTexture,.25,.65,1,1)
            stockChartInk.write(glow,glow.SetColorTexture,.12,.43,1,.36)
        elseif style==2 then
            stockChartInk.write(region,region.SetColorTexture,.32,1,.22,1)
            stockChartInk.write(glow,glow.SetColorTexture,.22,.85,.14,.29)
        else
            stockChartInk.write(region,region.SetColorTexture,1,.85,.13,1)
            stockChartInk.write(glow,glow.SetColorTexture,1,.64,.08,.34)
        end
        region.nqtStyle=style
    end
    -- Existing lines usually retain all or most of their geometry. Avoid
    -- resetting native anchor points every refresh just to redraw them.
    if a~=region.nqtX or b~=region.nqtY then
        region.nqtX=nil -- force a fresh write if a draft fails after native mutation
        stockChartInk.write(glow,glow.SetStartPoint,"TOPLEFT",canvas,a,b)
        stockChartInk.write(region,region.SetStartPoint,"TOPLEFT",canvas,a,b)
        stockChartInk.endpoint(region,"GetStartPoint","TOPLEFT",canvas,a,b)
        region.nqtX,region.nqtY=a,b
    end
    if c~=region.nqtEndX or d~=region.nqtEndY then
        region.nqtEndX=nil
        stockChartInk.write(glow,glow.SetEndPoint,"TOPLEFT",canvas,c,d)
        stockChartInk.write(region,region.SetEndPoint,"TOPLEFT",canvas,c,d)
        stockChartInk.endpoint(region,"GetEndPoint","TOPLEFT",canvas,c,d)
        region.nqtEndX,region.nqtEndY=c,d
    end
    if not path and not region.nqtShown then
        local bank=lines
        glow:Show();region:Show();region.nqtShown=true
        bank.drained=nil
    end
    return true
end
-- Only our own caption shares this line pool. Alternate layouts and
-- withdrawals invalidate the receipt before touching the font string.
function stockChartInk.resetCaption()
    lines.captionX,lines.captionY,lines.captionText,lines.captionColor=nil,nil,nil,nil
    lines.captionTick=(lines.captionTick or 0)+1
    lines.wantX,lines.wantY,lines.wantText,lines.wantColor=nil,nil,nil,nil
    lines.anchorRetry,lines.textRetry,lines.colorRetry=nil,nil,nil
end
-- Audit the same owned caption occasionally on the existing render
-- cadence; never re-write confirmed, unchanged art. Refused/opaque reads
-- do not confer permission or certify a successful mutation.
function stockChartInk.captionDue(tick,confirmed,wanted,retry)
    if confirmed then return tick%16==0 end
    return not wanted or not retry or tick>=retry
end
function stockChartInk.captionOwns(art,pool,host,tick)
    local layer,saved=overlay,surfaces[host]
    if not (art==legend and pool==lines and host==canvas and pool.captionTick==tick
        and saved and saved[1]==layer and saved[2]==pool and saved[3]==art
        and measurable(art) and permitsMeasurement(art,"IsProtected",false)) then return false end
    -- Saved Lua membership cannot authorize a native caption reparent.
    -- Check the actual ordinary Region parent before caption reads/writes,
    -- including hidden empty-world rollback, and recheck local generation.
    local read=call(frameMember,art,"GetParent")
    return stockChartInk.receipt(read,art,layer) and art==legend and pool==lines and host==canvas
        and layer==overlay and pool.captionTick==tick and surfaces[host]==saved
        and saved[1]==layer and saved[2]==pool and saved[3]==art
end
function stockChartInk.captionMethod(art,key)
    local ok,fn=pcall(frameMember,art,key)
    if ok and clean(fn) and type(fn)=="function" then return fn end
end
function stockChartInk.captionWrite(art,key,...)
    local fn=stockChartInk.captionMethod(art,key)
    local pool,host=lines,canvas
    if not (fn and pool and stockChartInk.captionOwns(art,pool,host,pool.captionTick)) then return false end
    local ok,result=pcall(fn,art,...)
    return ok and clean(result) and result~=false
end
function stockChartInk.anchorMatches(art,host,x,y)
    if not measurable(art) or not permitsMeasurement(art,"IsAnchoringSecret",false) then return end
    local count=call(stockChartInk.captionMethod(art,"GetNumPoints"),art)
    if not finite(count) or count<0 or count%1~=0 then return end
    if count~=1 then return false,count end
    local fn=stockChartInk.captionMethod(art,"GetPoint")
    if not fn then return end
    local ok,a,b,c,X,Y=pcall(fn,art,1)
    if not ok or not clean(a) or not clean(b) or not clean(c) or not finite(X) or not finite(Y)
        or type(a)~="string" or type(c)~="string" or (type(b)~="table" and type(b)~="userdata") then return end
    return a=="TOP" and b==host and c=="TOPLEFT" and math.abs(X-x)<=.01 and math.abs(Y-y)<=.01,count
end
function stockChartInk.anchorCaption(x,y)
    local art,pool,host=legend,lines,canvas
    local tick=(pool.captionTick or 0)+1
    pool.captionTick=tick
    local same=pool.captionX==x and pool.captionY==y
    if not stockChartInk.captionDue(tick,same,pool.wantX==x and pool.wantY==y,pool.anchorRetry) then return end
    pool.wantX,pool.wantY,pool.anchorRetry=x,y,tick+4
    local matched,count=stockChartInk.anchorMatches(art,host,x,y)
    if not stockChartInk.captionOwns(art,pool,host,tick) then return end
    pool.captionX,pool.captionY=nil,nil
    if matched==false and measurable(art) and call(stockChartInk.captionMethod(art,"CanChangeProtectedState"),art)==true
        and stockChartInk.captionOwns(art,pool,host,tick) then
        if count>0 then
            if not stockChartInk.captionWrite(art,"ClearAllPoints") then return end
            if not stockChartInk.captionOwns(art,pool,host,tick) or not measurable(art) then return end
            count=call(stockChartInk.captionMethod(art,"GetNumPoints"),art)
        end
        if count~=0 or not measurable(art) or call(stockChartInk.captionMethod(art,"CanChangeProtectedState"),art)~=true
            or not stockChartInk.captionOwns(art,pool,host,tick) then return end
        if not stockChartInk.captionWrite(art,"SetPoint","TOP",host,"TOPLEFT",x,y)
            or not stockChartInk.captionOwns(art,pool,host,tick) then return end
        matched=stockChartInk.anchorMatches(art,host,x,y)
    end
    if matched==true and stockChartInk.captionOwns(art,pool,host,tick) then
        pool.captionX,pool.captionY=x,y
    end
end
function stockChartInk.textMatches(art,text)
    if not measurable(art) then return end
    local actual=call(stockChartInk.captionMethod(art,"GetText"),art)
    if type(actual)=="string" then return actual==text end
end
function stockChartInk.caption(text)
    local art,pool,host=legend,lines,canvas
    local tick=pool.captionTick or 0
    if not stockChartInk.captionDue(tick,pool.captionText==text,pool.wantText==text,pool.textRetry) then return end
    pool.wantText,pool.textRetry=text,tick+4
    local matched=stockChartInk.textMatches(art,text)
    if not stockChartInk.captionOwns(art,pool,host,tick) then return end
    pool.captionText=nil
    if matched==false and measurable(art) and stockChartInk.captionOwns(art,pool,host,tick) then
        if not stockChartInk.captionWrite(art,"SetText",text) or not stockChartInk.captionOwns(art,pool,host,tick) then return end
        matched=stockChartInk.textMatches(art,text)
    end
    if matched==true and stockChartInk.captionOwns(art,pool,host,tick) then pool.captionText=text end
end
function stockChartInk.colorMatches(art,r,g,b)
    if not measurable(art) then return end
    local R,G,B,A=call(stockChartInk.captionMethod(art,"GetTextColor"),art)
    if finite(R) and finite(G) and finite(B) and finite(A) then
        -- Native color values can be stored at 8-bit channel precision.
        local epsilon=1/255+.000001
        return math.abs(R-r)<=epsilon and math.abs(G-g)<=epsilon and math.abs(B-b)<=epsilon
    end
end
function stockChartInk.tint(key,r,g,b)
    local art,pool,host=legend,lines,canvas
    local tick=pool.captionTick or 0
    if not stockChartInk.captionDue(tick,pool.captionColor==key,pool.wantColor==key,pool.colorRetry) then return end
    pool.wantColor,pool.colorRetry=key,tick+4
    local matched=stockChartInk.colorMatches(art,r,g,b)
    if not stockChartInk.captionOwns(art,pool,host,tick) then return end
    pool.captionColor=nil
    if matched==false and measurable(art) and stockChartInk.captionOwns(art,pool,host,tick) then
        if not stockChartInk.captionWrite(art,"SetTextColor",r,g,b) or not stockChartInk.captionOwns(art,pool,host,tick) then return end
        matched=stockChartInk.colorMatches(art,r,g,b)
    end
    if matched==true and stockChartInk.captionOwns(art,pool,host,tick) then pool.captionColor=key end
end
-- A visible-map host swap is itself a route replacement. Keep old
-- private art on its original native host until the new pair is proved.
-- Authoritative withdrawal is not a license to write a reused native
-- parent. The private layer and each native region must still belong to
-- the original addon-owned bank. A denied receipt only quarantines Lua
-- references; the old native layer is never reparented or forced hidden.
function stockChartInk.authorityState(region,parent)
    if not (measurable(region) and clean(parent) and parent and clean(region.GetParent)
        and type(region.GetParent)=="function") then return "unknown" end
    local ok,p=pcall(region.GetParent,region)
    if not ok or not clean(p) or p==nil then return "unknown" end
    if not rawequal(p,parent) then return "foreign" end
    return stockChartInk.receipt(region.IsProtected,region,false) and "own" or "unknown"
end
function stockChartInk.authorityParked(bank)
    return bank and bank.walkPath and (bank.parked==bank.walkPath or bank.stitchedView and bank.parked==nil) and not bank.revoked
        and call(AT.ShouldKeepParkedQuestWorldInk,bank.walkQuest,bank.walkPath)==true
end
function stockChartInk.authorityBank(bank,layer,host,caption)
    local state=stockChartInk.authorityState(layer,host)
    if state~="own" then return state end
    local function inspect(region)
        local s=stockChartInk.authorityState(region,layer)
        if s=="foreign" or state=="own" then state=s end
    end
    for _,r in ipairs(bank or {}) do
        inspect(r)
        if r.autoTrackGlow then inspect(r.autoTrackGlow) else return "unknown" end
        if state=="foreign" then return state end
    end
    if bank and bank.routeEnd then inspect(bank.routeEnd) end
    if caption then inspect(caption) end
    return state
end
function stockChartInk.quarantineAuthority(host,layer,bank,caption,reason)
    if not host or not layer or not bank then return end
    local list=stockChartInk.authorityQuarantine
    if not list then list={};stockChartInk.authorityQuarantine=list end
    local saved=surfaces[host]
    if not (saved and saved[1]==layer and saved[2]==bank) then saved={layer,bank,caption} end
    local found
    for _,e in ipairs(list) do if e.saved[1]==layer then found=e;break end end
    if not found then list[#list+1]={host=host,saved=saved};stockChartInk.authorityDrainBudget=6 end
    if surfaces[host]==saved then surfaces[host]=nil end
    bank.walkPath,bank.walkQuest,bank.parked,bank.closedPin,bank.privateOutsideView,bank.emptyWorld=nil,nil,nil,nil,nil,nil
    bank.parentPin,bank.childPin,bank.pendingSuffix,bank.guard,bank.hiddenSwitchDrain=nil,nil,nil,nil,nil
    bank.revoked,bank.drained=true,nil
    if layer==overlay and bank==lines and host==canvas then
        if AT.routeInkPair then AT.routeInkPair.revoked=true end
        overlay,canvas,legend,lines=nil,nil,nil,nil
        stockTravelLegend=nil
        stockChartInk.paint,stockChartInk.quest=nil,nil
        stockChartInk.returnLease,stockChartInk.returning=nil,nil
        call(AT.InvalidateWorldRouteProjection)
        worldRouteDisplay=type(reason)=="string" and reason or "retired route surface unavailable"
    end
    stockChartInk.scheduleAuthorityDrain()
end
function stockChartInk.retireOwnedBank(bank,layer,host,caption,stamp)
        if not bank or bank.paintTick~=stamp then return false end
        if stockChartInk.authorityBank(bank,layer,host,caption)~="own" then return false end
        local function owned(r,parent)
            return bank.paintTick==stamp and stockChartInk.authorityState(layer,host)=="own"
                and stockChartInk.authorityState(r,parent)=="own"
        end
        local function hide(r,parent)
            if not owned(r,parent) then return false end
            local shown=call(r.IsShown,r)
            if shown==false then return true end
            if shown~=true or not owned(r,parent) then return false end
            call(r.Hide,r)
            return owned(r,parent) and stockChartInk.receipt(r.IsShown,r,false)
        end
        if not hide(layer,host) then return false end
        if layer.nqtDunemaulMuted then
            if not owned(layer,host) then return false end
            call(layer.SetAlpha,layer,1)
            if not owned(layer,host) or not stockChartInk.receipt(layer.GetAlpha,layer,1) then return false end
            layer.nqtDunemaulMuted=nil
        end
        for _,r in ipairs(bank) do
            if not hide(r,layer) or not hide(r.autoTrackGlow,layer) then return false end
            r.nqtShown=false
        end
        if bank.routeEnd and not hide(bank.routeEnd,layer) then return false end
        if caption then
            if not owned(caption,layer) then return false end
            local ok,label=pcall(caption.GetText,caption)
            if not ok or not clean(label) then return false end
            if label~="" then
                if not owned(caption,layer) then return false end
                call(caption.SetText,caption,"")
                if not owned(caption,layer) or not stockChartInk.receipt(caption.GetText,caption,"") then return false end
            end
        end
        if bank.paintTick~=stamp or stockChartInk.authorityBank(bank,layer,host,caption)~="own"
            or not stockChartInk.receipt(layer.IsShown,layer,false) then return false end
        bank.drained=true
        bank.captionX,bank.captionY,bank.captionText,bank.captionColor=nil,nil,nil,nil
        bank.wantX,bank.wantY,bank.wantText,bank.wantColor=nil,nil,nil,nil
        bank.anchorRetry,bank.textRetry,bank.colorRetry=nil,nil,nil
        bank.captionTick=(bank.captionTick or 0)+1
        return true
end
function stockChartInk.drainAuthorityQuarantine()
    local list=stockChartInk.authorityQuarantine
    if not list then return end
    for i=#list,1,-1 do
        local e=list[i]
        if not e.recovered and stockChartInk.retireOwnedBank(e.saved[2],e.saved[1],e.host,e.saved[3],e.saved[2].paintTick) then e.recovered=true end
        if e.recovered and not surfaces[e.host] then
            local layer,bank,caption=e.saved[1],e.saved[2],e.saved[3]
            if stockChartInk.authorityBank(bank,layer,e.host,caption)=="own"
                and stockChartInk.receipt(layer.IsShown,layer,false) then
                surfaces[e.host]=e.saved;table.remove(list,i)
            end
        end
    end
    if #list==0 then stockChartInk.authorityQuarantine=nil end
    stockChartInk.finishAuthorityDrain()
end
-- Only the denied old native retirement remains active during disable or
-- taxi. This wake never reads route targets, invokes the planner, or
-- draws new regions. Ordinary steady state allocates no timer.
function stockChartInk.authorityWaiting()
    for _,e in ipairs(stockChartInk.authorityQuarantine or {}) do
        if not e.recovered then return true end
    end
    return false
end
function stockChartInk.finishAuthorityDrain()
    if stockChartInk.authorityWaiting() and not stockChartInk.authorityShutdown then return end
    stockChartInk.authorityDrainWake,stockChartInk.authorityDrainBudget=nil,nil
    local observer=stockChartInk.authorityObserver
    if observer and stockChartInk.authorityWatching then
        call(observer.UnregisterAllEvents,observer)
        stockChartInk.authorityWatching=nil
    end
end
function stockChartInk.observeAuthorityDrain()
    if stockChartInk.authorityWatching or stockChartInk.authorityShutdown then return end
    local observer=stockChartInk.authorityObserver
    if not observer then
        observer=call(CreateFrame,"Frame")
        if not observer then return end
        stockChartInk.authorityObserver=observer
        call(observer.SetScript,observer,"OnEvent",function(_,event)
            if event=="PLAYER_LOGOUT" then
                stockChartInk.authorityShutdown=true
                stockChartInk.finishAuthorityDrain()
                return
            end
            if stockChartInk.authorityShutdown or not stockChartInk.authorityWaiting() then
                stockChartInk.finishAuthorityDrain();return
            end
            stockChartInk.drainAuthorityQuarantine()
            if stockChartInk.authorityWaiting() and not stockChartInk.authorityDrainWake
                and (stockChartInk.authorityDrainBudget or 0)<=0 then
                -- A real native lifecycle event reopens only a short cleanup
                -- retry window, never the route's planner or paint scheduler.
                stockChartInk.authorityDrainBudget=3
                stockChartInk.scheduleAuthorityDrain()
            end
        end)
    end
    local events={"PLAYER_MAP_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_CONTROL_GAINED","PLAYER_REGEN_ENABLED","PLAYER_LOGOUT"}
    for _,event in ipairs(events) do call(observer.RegisterEvent,observer,event) end
    stockChartInk.authorityWatching=true
end
function stockChartInk.scheduleAuthorityDrain()
    if stockChartInk.authorityShutdown or not stockChartInk.authorityWaiting() then
        stockChartInk.finishAuthorityDrain();return
    end
    stockChartInk.observeAuthorityDrain()
    if stockChartInk.authorityDrainWake or (stockChartInk.authorityDrainBudget or 0)<=0 then return end
    local timer=C_Timer
    if not clean(timer) or type(timer)~="table" or not clean(timer.After)
        or type(timer.After)~="function" then return end
    local token={}
    stockChartInk.authorityDrainBudget=stockChartInk.authorityDrainBudget-1
    stockChartInk.authorityDrainWake=token
    local ok,result=pcall(timer.After,.6,function()
        if stockChartInk.authorityDrainWake~=token or stockChartInk.authorityShutdown then return end
        stockChartInk.authorityDrainWake=nil
        stockChartInk.drainAuthorityQuarantine()
        stockChartInk.scheduleAuthorityDrain()
    end)
    if not ok or not clean(result) or result==false then
        if stockChartInk.authorityDrainWake==token then stockChartInk.authorityDrainWake=nil end
    end
end
function stockChartInk.reuseAuthorityQuarantine(parent)
    stockChartInk.drainAuthorityQuarantine()
    if surfaces[parent] then return surfaces[parent] end
    local list=stockChartInk.authorityQuarantine
    if not list or call(InCombatLockdown)~=false or not measurable(parent) then return end
    for i,e in ipairs(list) do
        local saved,layer,bank,caption=e.saved,e.saved[1],e.saved[2],e.saved[3]
        if e.recovered and stockChartInk.authorityBank(bank,layer,e.host,caption)=="own"
            and stockChartInk.receipt(layer.IsShown,layer,false) then
            if not stockChartInk.anchorHiddenSurface(layer,parent) then
                if stockChartInk.authorityState(layer,parent)=="own" then e.host=parent;e.recovered=nil end
                return nil,true
            end
            e.host=parent
            if caption then
                if stockChartInk.authorityState(caption,layer)~="own"
                    or stockChartInk.authorityState(layer,parent)~="own" then return nil,true end
                call(caption.ClearAllPoints,caption)
                if stockChartInk.authorityState(caption,layer)~="own"
                    or stockChartInk.authorityState(layer,parent)~="own" then return nil,true end
                call(caption.SetPoint,caption,"TOP",parent,"TOP",0,-15)
                local a,b=call(caption.GetPoint,caption,1)
                if a~="TOP" or b~=parent then e.recovered=nil;return nil,true end
            end
            if stockChartInk.authorityBank(bank,layer,parent,caption)~="own" then return nil,true end
            for _,r in ipairs(bank) do
                r.nqtScale,r.nqtStyle,r.nqtX,r.nqtY,r.nqtEndX,r.nqtEndY=nil,nil,nil,nil,nil,nil
                r.nqtVertexUnproved=true
            end
            bank.chart,bank.mapHost,bank.canvasHost,bank.artID,bank.chartW,bank.chartH=nil,nil,parent,nil,nil,nil
            bank.stitchedView,bank.continues,bank.zoomChart,bank.endX,bank.endY=nil,nil,nil,nil,nil
            bank.captionX,bank.captionY,bank.captionText,bank.captionColor=nil,nil,nil,nil
            bank.wantX,bank.wantY,bank.wantText,bank.wantColor=nil,nil,nil,nil
            bank.nativeClipBounds,bank.parked,bank.closedPin,bank.guard=nil,nil,nil,nil
            bank.captionTick=(bank.captionTick or 0)+1
            layer.questRouteLevel=nil
            saved.unusable=nil;surfaces[parent]=saved;table.remove(list,i)
            if #list==0 then stockChartInk.authorityQuarantine=nil end
            return saved,false
        end
    end
end

function stockChartInk.retireSurface(prior)
    if not prior or prior.retired then return end
    prior.retired=true
    local bank,layer=prior.bank,prior.layer
    if not bank or not layer then return end
    if stockChartInk.authorityBank(bank,layer,prior.host,prior.caption)~="own" then
        stockChartInk.quarantineAuthority(prior.host,layer,bank,prior.caption)
        return
    end
    local stamp=bank.paintTick
    if not stockChartInk.retireOwnedBank(bank,layer,prior.host,prior.caption,stamp) then
        if bank.paintTick==stamp then stockChartInk.quarantineAuthority(prior.host,layer,bank,prior.caption) end
        return
    end
    bank.walkPath,bank.walkQuest,bank.parked,bank.closedPin,bank.privateOutsideView,bank.emptyWorld=nil,nil,nil,nil,nil,nil
    bank.hiddenSwitchDrain=nil
    bank.parentPin,bank.childPin,bank.pendingSuffix,bank.guard=nil,nil,nil,nil
    bank.revoked,bank.drained=true,true
end

-- WorldMap providers may recreate native canvases. Retain a small
-- stock/OpenMap/spare set rather than one immortal line pool per native
-- object. Only a hidden, unprotected addon-owned inactive layer may move;
-- never reparent the current front, a pending ticket, or native art.
function stockChartInk.anchorHiddenSurface(layer,to)
    if not measurable(layer) or call(layer.IsProtected,layer)~=false or call(InCombatLockdown)~=false
        or not stockChartInk.receipt(layer.IsShown,layer,false) then return false end
    if call(layer.GetParent,layer)~=to then
        local ok,result=pcall(layer.SetParent,layer,to)
        if not ok or not clean(result) or result==false or call(layer.GetParent,layer)~=to then return false end
    end
    local a,ar=pcall(layer.ClearAllPoints,layer)
    local b,br=pcall(layer.SetAllPoints,layer,to)
    if not a or not b or not clean(ar) or not clean(br) or ar==false or br==false or call(layer.GetParent,layer)~=to then return false end
    local g=layer.GetPoint
    if type(g)=="function" then
        local point,relative=call(g,layer,1)
        if not clean(point) or point==nil or relative~=to then return false end
    end
    return stockChartInk.receipt(layer.IsShown,layer,false)
end
function stockChartInk.inactiveSurface(parent)
    local recovered,blocked=stockChartInk.reuseAuthorityQuarantine(parent)
    if recovered or blocked then return recovered,blocked end
    local count=stockChartInk.closedQuarantine and #stockChartInk.closedQuarantine or 0
    count=count+(stockChartInk.authorityQuarantine and #stockChartInk.authorityQuarantine or 0)
    for _ in pairs(surfaces) do count=count+1 end
    if count<3 then return nil,false end
    if call(InCombatLockdown)~=false or not measurable(parent) then return nil,true end
    for host,saved in pairs(surfaces) do
        local layer,bank,caption=unpack(saved)
        if host~=canvas and layer and bank and (caption or saved.partial) and not bank.walkPath
            and measurable(layer) and call(layer.IsProtected,layer)==false
            and stockChartInk.receipt(layer.IsShown,layer,false) and call(layer.GetParent,layer)==host then
            local hidden=true
            for _,r in ipairs(bank) do
                if r.nqtShown or not stockChartInk.receipt(r.IsShown,r,false)
                    or not r.autoTrackGlow or not stockChartInk.receipt(r.autoTrackGlow.IsShown,r.autoTrackGlow,false) then hidden=false;break end
            end
            if hidden and stockChartInk.routeEndOwned(bank,bank.routeEnd,layer) then
                call(bank.routeEnd.Hide,bank.routeEnd)
                hidden=stockChartInk.receipt(bank.routeEnd.IsShown,bank.routeEnd,false)
            end
            if hidden then
                if stockChartInk.anchorHiddenSurface(layer,parent) then
                    surfaces[host]=nil;surfaces[parent]=saved;saved.unusable=nil
                    for _,r in ipairs(bank) do
                        r.nqtScale,r.nqtStyle,r.nqtX,r.nqtY,r.nqtEndX,r.nqtEndY=nil,nil,nil,nil,nil,nil
                        r.nqtVertexUnproved=true
                    end
                    bank.walkPath,bank.walkQuest,bank.parked,bank.closedPin,bank.privateOutsideView,bank.emptyWorld=nil,nil,nil,nil,nil,nil
                    bank.hiddenSwitchDrain=nil
                    bank.chart,bank.mapHost,bank.canvasHost,bank.artID,bank.chartW,bank.chartH=nil,nil,nil,nil,nil,nil
                    bank.parentPin,bank.childPin,bank.pendingSuffix,bank.guard,bank.leading,bank.zoomPending=nil,nil,nil,nil,nil,nil
                    bank.stitchedView,bank.continues,bank.zoomChart,bank.endX,bank.endY=nil,nil,nil,nil,nil
                    bank.captionX,bank.captionY,bank.captionText,bank.captionColor=nil,nil,nil,nil
                    bank.wantX,bank.wantY,bank.wantText,bank.wantColor=nil,nil,nil,nil
                    bank.anchorRetry,bank.textRetry,bank.colorRetry=nil,nil,nil
                    bank.captionTick=(bank.captionTick or 0)+1
                    layer.questRouteLevel=nil
                    if layer.nqtDunemaulMuted then call(layer.SetAlpha,layer,1);layer.nqtDunemaulMuted=nil end
                    if caption then call(caption.ClearAllPoints,caption);call(caption.SetPoint,caption,"TOP",parent,"TOP",0,-15) end
                    return saved,false
                end
                -- A refused reparent cannot authorize a mismatched pool on
                -- a future native host. Restore or quarantine this hidden
                -- allocation; the bounded table still accounts for it.
                if call(layer.GetParent,layer)~=host and not stockChartInk.anchorHiddenSurface(layer,host) then saved.unusable=true end
            end
        end
    end
    return nil,true
end

function stockChartInk.quarantineClosedStitched()
    local bank,host,layer=lines,canvas,overlay
    if not (bank and bank.stitchedView and bank.nativeClosedWorld
        and bank.parked==bank.walkPath and bank.walkPath and bank.canvasHost==host and layer) then return false end
    local function ownership(region,expected)
        if not measurable(region) or not clean(region.GetParent) or type(region.GetParent)~="function" then return "unknown" end
        local ok,parent=pcall(region.GetParent,region)
        if not ok or not clean(parent) or parent==nil then return "unknown" end
        if parent~=expected then return "foreign" end
        return stockChartInk.receipt(region.IsProtected,region,false) and "own" or "unknown"
    end
    local parentState=ownership(layer,host)
    if parentState=="own" then
        local function inspect(region)
            local state=ownership(region,layer)
            if state=="foreign" or parentState=="own" then parentState=state end
        end
        for _,region in ipairs(bank) do
            inspect(region)
            if region.autoTrackGlow then inspect(region.autoTrackGlow) end
            if parentState=="foreign" then break end
        end
        if bank.routeEnd then inspect(bank.routeEnd) end
        if legend then inspect(legend) end
    end
    if parentState=="own" then return false end
    -- A refused/opaque parent receipt is only a temporary quarantine.
    -- Keep the already hidden bank for later exact positive re-observation.
    -- Never spend one of the three native surface allocations on a gap.
    if parentState=="unknown" then return true end
    local saved=surfaces[host]
    if not (saved and saved[1]==layer and saved[2]==bank) then return false end
    -- The private layer was already locally hidden at genuine close.
    -- Foreign/unknown ownership cannot authorize a write, even a Hide.
    -- Account for this allocation in the existing three-surface bound.
    local quarantine=stockChartInk.closedQuarantine
    if not quarantine then quarantine={};stockChartInk.closedQuarantine=quarantine end
    quarantine[#quarantine+1]=saved
    surfaces[host]=nil
    bank.walkPath,bank.walkQuest,bank.parked,bank.closedPin,bank.nativeClosedWorld=nil,nil,nil,nil,nil
    bank.revoked,bank.guard=true,nil
    local ticket=AT.routeInkPair
    if ticket then
        ticket.revoked=true
        if ticket.previousSurface and ticket.previousSurface.bank==bank then ticket.previousSurface.retired=true end
    end
    overlay,canvas,legend,lines=nil,nil,nil,nil
    call(AT.InvalidateWorldRouteProjection)
    worldRouteDisplay="closed stitched route surface unavailable"
    return true
end

local function setup(parent,path,quest)
    if stockChartInk.quarantineClosedStitched() then return false,true end
    if overlay and canvas and lines then
        local state=stockChartInk.authorityState(overlay,canvas)
        if state=="unknown" then return false,true end
        if state=="foreign" then
            if stockChartInk.authorityParked(lines) then return false,true end
            stockChartInk.quarantineAuthority(canvas,overlay,lines,legend)
        end
    end
    if parent==canvas and overlay and lines and legend then return true end
    local pair=AT.routeInkPair
    local private=pair and pair.privateWorldWitness and pair.path==path and pair.quest==quest
        and call(pair.privateWorldWitness)==true
    local handoff=path and (call(AT.RequiresWorldRouteReplacement,quest)==true or private)
    if handoff then
        local display=call(WorldMapFrame.GetMapID,WorldMapFrame)
        if not finite(display) or display~=lines.chart then return false,true end
    end
    local ticket=handoff and AT.routeInkPair
    if handoff and not (ticket and ticket.path==path and ticket.quest==quest
        and not ticket.revoked and not ticket.published and not ticket.previousSurface) then return false,true end
    local saved=surfaces[parent]
    if saved and saved.unusable and call(saved[1].GetParent,saved[1])==parent
        and stockChartInk.anchorHiddenSurface(saved[1],parent) then saved.unusable=nil end
    if saved and (saved.unusable or call(saved[1].GetParent,saved[1])~=parent) then return false,handoff and true or nil end
    if not saved then
        local blocked
        saved,blocked=stockChartInk.inactiveSurface(parent)
        if blocked then return false,handoff and true or nil end
    end
    if not saved then
        local ok,nextOverlay=pcall(CreateFrame,"Frame",nil,parent)
        if not ok or not clean(nextOverlay) or not nextOverlay then return false,handoff and true or nil end
        -- Native frame creation may succeed before font/anchor allocation
        -- is refused. Retain the one known private partial in the bounded
        -- pool; never allocate another overlay every failed refresh.
        saved={nextOverlay,{},partial=true}
        surfaces[parent]=saved
    end
    if saved.partial then
        local nextOverlay=saved[1]
        local ok,nextLegend=pcall(function()
            if not saved.initialized then
                stockChartInk.write(nextOverlay,nextOverlay.Hide)
                if not stockChartInk.receipt(nextOverlay.IsShown,nextOverlay,false) then error("private overlay refused hide") end
                stockChartInk.write(nextOverlay,nextOverlay.SetAllPoints,parent)
                if type(nextOverlay.GetPoint)=="function" then
                    local p,relative=call(nextOverlay.GetPoint,nextOverlay,1)
                    if not clean(p) or p==nil or relative~=parent then error("private overlay anchor unproved") end
                end
                stockChartInk.write(nextOverlay,nextOverlay.EnableMouse,false)
                local base=call(parent.GetFrameLevel,parent)
                stockChartInk.write(nextOverlay,nextOverlay.SetFrameLevel,(finite(base) and base or 0)+15)
                saved.initialized=true
            end
            local caption=saved[3]
            if not caption then caption=nextOverlay:CreateFontString(nil,"OVERLAY","GameFontHighlight");saved[3]=caption end
            stockChartInk.write(caption,caption.SetPoint,"TOP",parent,"TOP",0,-15)
            if type(caption.GetPoint)=="function" then
                local p,relative=call(caption.GetPoint,caption,1)
                if p~="TOP" or relative~=parent then error("private caption anchor unproved") end
            end
            stockChartInk.write(caption,caption.SetShadowOffset,1,-1)
            return caption
        end)
        if not ok or not nextLegend then
            call(nextOverlay.Hide,nextOverlay)
            return false,handoff and true or nil
        end
        saved.partial=nil
    end
    if handoff then
        local prior={host=canvas,layer=overlay,bank=lines,caption=legend,
            path=lines.walkPath,quest=quest,stitch=stitch,controller=controller,mapWise=mapWise,mapWiseKey=mapWiseKey}
        ticket.previousSurface=prior
        ticket.surfaceRollback=function()
            if prior.retired then return end
            if ticket.revoked then stockChartInk.retireSurface(prior);return end
            if canvas~=parent or overlay~=saved[1] or lines~=saved[2] then return end
            if not ticket.privateWorldWitness or measurable(overlay) and call(overlay.IsProtected,overlay)==false
                and call(overlay.GetParent,overlay)==parent then call(overlay.Hide,overlay) end
            canvas,overlay,lines,legend=prior.host,prior.layer,prior.bank,prior.caption
            stitch,controller,mapWise,mapWiseKey=prior.stitch,prior.controller,prior.mapWise,prior.mapWiseKey
            AT.InvalidateWorldRouteProjection()
        end
    elseif overlay then AT.HideWorldQuestRoute() end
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

-- OpenMap's stitched combat view takes over without hiding the map
-- or changing the displayed map ID. A wake is not projection authority.
function stockChartInk.combatSurface(map,old,destination,expected)
    if not (expected and measurable(map) and call(map.IsVisible,map)==true and measurable(old)) then return false end
    local api,own=openMapSurface(map,false)
    local port=call(frameMember,map,"ScrollContainer")
    local stock=call(map.GetCanvas,map)
    local nextCanvas=own or stock
    local aspect=Enum and Enum.SecretAspect and Enum.SecretAspect.Alpha
    if not (rawequal(api,expected) and measurable(nextCanvas) and not rawequal(nextCanvas,old)
        and (not destination or rawequal(destination,nextCanvas)) and measurable(stock)
        and measurable(port) and rawequal(call(frameMember,port,"Child"),stock)
        and call(port.IsVisible,port)==true and call(nextCanvas.IsVisible,nextCanvas)==true
        and finite(aspect) and call(stock.HasSecretAspect,stock,aspect)==false
        and call(nextCanvas.HasSecretAspect,nextCanvas,aspect)==false
        and call(stock.GetAlpha,stock)==(own and 0 or 1)
        and (own and rawequal(old,stock) or not own and call(old.IsVisible,old)==false)) then return false end
    local alpha=call(nextCanvas.GetEffectiveAlpha,nextCanvas)
    if not (finite(alpha) and alpha>0 and call(nextCanvas.IsProtected,nextCanvas)==false
        and call(api.Showing)=="stitched") then return false end
    local addon=call(frameMember,_G,"OpenMap")
    local mod=type(addon)=="table" and call(addon.GetModule,addon,"worldmap",true)
    return type(mod)=="table" and call(mod.PadViewShown)==false and call(mod.DungeonViewShown)==false
        and call(mod.OwnViewOn)==(own~=nil) and (not own or rawequal(call(mod.OwnCanvas),nextCanvas))
        and rawequal(call(frameMember,_G,"OpenMapAPI"),api) and rawequal(map,WorldMapFrame)
end

function AT.IsStitchedCombatCanvasPending()
    return worldRouteDisplay=="walking path (OpenMap)" and measurable(WorldMapFrame)
        and rawequal(call(WorldMapFrame.GetCanvas,WorldMapFrame),canvas)
        and stockChartInk.combatSurface(WorldMapFrame,canvas,nil,stitch)
end

-- setup() revokes the outgoing bank before the new strokes commit.
-- Carry only its same-pin proof across that one synchronous bank swap.
function stockChartInk.combatPin(snapshot,map,id,parent,api)
    local bank,old,path=lines,canvas,snapshot.path
    local basis=bank and bank.stitchedView
    if not (basis and not bank.revoked and bank.walkPath==path and bank.canvasHost==old
        and bank.mapHost==map and bank.chart==id and snapshot.selected.map==id
        and path.current71542Graph==true and not path.caveLayered
        and type(snapshot.metricWitness)=="function" and rawequal(api,stitch)
        and not (path.sw71542 or path.explicit71427)
        and rawequal(api,basis.api) and stockChartInk.combatSurface(map,old,parent,api)) then return end
    local stock=call(map.GetCanvas,map)
    if not (rawequal(stock,old) or rawequal(stock,parent) and bank.combatCanvas) then return end
    local revision=bank.withdrawal or 0
    return function()
        if not (canvas==parent and lines~=bank and not lines.revoked and bank.revoked
            and bank.withdrawal==revision+1 and rawequal(stitch,api) and snapshot.path==path
            and rawequal(map,WorldMapFrame) and measurable(map) and call(map.GetMapID,map)==id
            and rawequal(call(map.GetCanvas,map),stock) and call(map.IsVisible,map)==true
            and rawequal(C_Map,basis.maps) and rawequal(C_Map.GetWorldPosFromMapPos,basis.forward)
            and rawequal(api.CanvasFromWorldPos,basis.project) and call(api.Showing)=="stitched"
            and call(C_Map.GetBestMapForUnit,"player")==id and call(snapshot.metricWitness)==true
            and call(AT.IsCommittedWalkPaintCurrent,path)==true) then return false end
        if not stockChartInk.combatSurface(map,old,parent,api) then return false end
        local view=points and points.stitchedBasis
        local u,v,z=call(api.GetView)
        return view and view.api==api
            and finite(u) and finite(v) and finite(z) and u==view.u and v==view.v and z==view.zoom
            and canvas==parent and not lines.revoked and bank.withdrawal==revision+1
    end
end

local function clearStitchedWake()
    local r=stitchedWake.pending
    if not r then return end
    stitchedWake.pending=nil
    pcall(r.unregister,r,"OpenMap_ViewChanged")
end
AT.ClearClippedStitchedPin=clearStitchedWake

local function liveStitchedViewport(r)
    local api,map=r.api,r.map
    if not (not controller and not mapWise and rawequal(stitch,api) and rawequal(api,OpenMapAPI)
        and rawequal(r.overlay,overlay) and rawequal(r.legend,legend) and rawequal(r.lines,lines)
        and rawequal(r.parent,canvas) and rawequal(projectedPath,r.path) and rawequal(projectedMap,r.id)
        and rawequal(r.projected,points) and rawequal(r.maps,C_Map)
        and rawequal(r.forward,r.maps.GetWorldPosFromMapPos) and rawequal(r.inverse,r.maps.GetMapPosFromWorldPos)
        and rawequal(r.info,r.maps.GetMapInfo) and rawequal(r.vector,CreateVector2D) and rawequal(map,WorldMapFrame) and measurable(map)
        and rawequal(r.visible,map.IsVisible) and call(r.visible,map)==true
        and rawequal(r.getCanvas,map.GetCanvas) and rawequal(call(r.getCanvas,map),canvas)
        and rawequal(r.getMap,map.GetMapID) and call(r.getMap,map)==r.id
        and rawequal(r.port,map.ScrollContainer) and measurable(r.port) and measurable(canvas)
        and rawequal(r.project,api.CanvasFromWorldPos) and rawequal(r.show,api.Showing)
        and rawequal(r.active,api.IsStitched) and rawequal(r.getView,api.GetView)
        and rawequal(r.register,api.RegisterCallback) and rawequal(r.unregister,api.UnregisterCallback)
        and call(r.show)=="stitched" and call(r.active)==true and clean(MapWiseAPI) and MapWiseAPI==nil
        and not AT.IsOpenMapDungeonSurfaceActive()
        and call(canvas.GetWidth,canvas)==r.w and call(canvas.GetHeight,canvas)==r.h) then return end
    local port=r.port
    local l,b,pw,ph=call(port.GetRect,port)
    local cl,cb,_,ch=call(canvas.GetRect,canvas)
    local ps,cs=call(port.GetEffectiveScale,port),call(canvas.GetEffectiveScale,canvas)
    if not finite(l) or not finite(b) or not finite(pw) or not finite(ph) or pw<=0 or ph<=0
        or not finite(cl) or not finite(cb) or not finite(ch) or ch~=r.h
        or not finite(ps) or not finite(cs) or ps<=0 or cs<=0 then return end
    local u,v,zoom=call(r.getView)
    if not fraction(u,v) or not finite(zoom) or zoom<=0 then return end
    local x0,x1=(l*ps-cl*cs)/(r.w*cs),((l+pw)*ps-cl*cs)/(r.w*cs)
    local y0,y1=((cb+ch)*cs-(b+ph)*ps)/(r.h*cs),((cb+ch)*cs-b*ps)/(r.h*cs)
    if x1<=x0 or y1<=y0 then return end
    return {x0,x1,y0,y1},math.max(1,cs/ps),u,v,zoom
end

local function armClippedStitchedPin(map,api,id,port,snapshot,w,h,strokes)
    if not (strokes and #strokes>0 and #strokes<=127 and clean(api) and finite(api.major)
        and api.major==1 and finite(api.version) and api.version>=7 and type(api.GetView)=="function"
        and type(api.RegisterCallback)=="function" and type(api.UnregisterCallback)=="function"
        and type(AT.CaptureClippedStitchedPin)=="function") then return end
    local path=snapshot.path
    local basis=points and points.stitchedBasis
    if not (basis and rawequal(api,basis.api) and rawequal(api.CanvasFromWorldPos,basis.project)
        and rawequal(C_Map,basis.maps) and rawequal(C_Map.GetWorldPosFromMapPos,basis.forward)
        and rawequal(C_Map.GetMapPosFromWorldPos,basis.inverse) and rawequal(C_Map.GetMapInfo,basis.info)
        and rawequal(CreateVector2D,basis.vector)) then return end
    if path.coldForwardWaypoint or path.roadAware~=false or path.openMapCrossZoneProjection
        or path.continentProjectionCarrier or path.verifiedDryFeeder or path.measuredFloorOrigin
        or path.surveyedNarrowOrigin or path.questSurveyPhase or path.signedAlternative
        or path.caveStaging or path.freewindApproach or path.gromgolApproach
        or path.nearbyApproach or path.observedApproach or path.verifiedTurnInApproach
        or path.durotarFloorArc or path.teldrassilFloorArc or snapshot.caveStaging
        or snapshot.worldRetread or snapshot.metricWitness or snapshot.zeroAutoOrigin then return end
    for i,pt in ipairs(path.waypoints) do
        local xy=points[i]
        if not (clean(pt) and type(pt)=="table" and pt.map==id and fraction(pt.x,pt.y)
            and xy and not xy[3] and fraction(xy[1],xy[2])
            and math.abs(pt.x-xy[1])<=.000001 and math.abs(pt.y-xy[2])<=.000001) then return end
    end
    local r={map=map,api=api,id=id,port=port,parent=canvas,overlay=overlay,legend=legend,lines=lines,
        path=path,projected=points,w=w,h=h,visible=map.IsVisible,getCanvas=map.GetCanvas,getMap=map.GetMapID,
        show=api.Showing,active=api.IsStitched,project=api.CanvasFromWorldPos,getView=api.GetView,
        register=api.RegisterCallback,unregister=api.UnregisterCallback,maps=basis.maps,forward=basis.forward,
        inverse=basis.inverse,info=basis.info,vector=basis.vector}
    local old,_,u,v,zoom=liveStitchedViewport(r)
    if not old then return end
    for i=1,4 do if old[i]~=viewBounds[i] then return end end
    local current=call(AT.CaptureClippedStitchedPin,snapshot,map)
    if type(current)~="function" then return end
    local function endpoints()
        for _,i in ipairs({snapshot.segment,#path.waypoints}) do
            local pt,xy=path.waypoints[i],r.projected[i]
            local w,pos=call(r.forward,id,call(r.vector,pt.x,pt.y))
            local x,y
            if clean(pos) and pos then x,y=call(pos.GetXY,pos) end
            if not finite(w) or not finite(x) or not finite(y) then return false end
            local u,v=call(r.project,w,x,y)
            if not fraction(u,v) or math.abs(u-xy[1])>.000001 or math.abs(v-xy[2])>.000001 then return false end
        end
        return true
    end
    stitchedWake.pending=r
    local ok=pcall(r.register,r,"OpenMap_ViewChanged",function(event,a,b,z)
        if stitchedWake.pending~=r then return end
        if event~="OpenMap_ViewChanged" or not fraction(a,b) or not finite(z) then clearStitchedWake();return end
        if a==u and b==v and z==zoom then return end
        local bounds,scale,U,V,Z=liveStitchedViewport(r)
        if not bounds or a~=U or b~=V or z~=Z or call(current)~=true then clearStitchedWake();return end
        u,v,zoom=a,b,z
        for _,s in ipairs(strokes) do
            local x,y,p,q=clip(s[1],s[2],s[3],s[4],bounds)
            if x and math.abs(x-p)+math.abs(y-q)>=.00001 then
                clearStitchedWake()
                local fresh,nowScale,c,d,e=liveStitchedViewport(r)
                if not fresh or c~=a or d~=b or e~=z or nowScale~=scale or call(current)~=true then return end
                for i=1,4 do if bounds[i]~=fresh[i] then return end end
                if not endpoints() or call(current)~=true then return end
                local n=0
                for _,edge in ipairs(strokes) do
                    if line(n+1,w,h,edge[1],edge[2],edge[3],edge[4],false,scale,true,bounds) then n=n+1 end
                end
                local settled,doneScale,j,k,f=liveStitchedViewport(r)
                local invariant=settled and j==a and k==b and f==z and doneScale==scale and call(current)==true
                if invariant then for i=1,4 do if settled[i]~=bounds[i] then invariant=false;break end end end
                if not invariant or n==0 then
                    if rawequal(overlay,r.overlay) then AT.HideWorldQuestRoute("OpenMap clipped pin changed") end
                    return
                end
                stockChartInk.resetCaption()
                legend:ClearAllPoints()
                legend:SetPoint("TOP",canvas,"TOPLEFT",w*(bounds[1]+bounds[2])/2,-h*bounds[3]-15)
                legend:SetTextColor(.40,.75,1)
                legend:SetText("WALK TO WAYPOINT")
                worldRouteDisplay="walking path (OpenMap)"
                if AT.RoutePhysicalPending then return end
                overlay:Show()
                if call(current)~=true and rawequal(overlay,r.overlay) then
                    AT.HideWorldQuestRoute("OpenMap clipped pin changed")
                end
                return
            end
        end
    end)
    if not ok or not rawequal(stitchedWake.pending,r) then
        if stitchedWake.pending==r then clearStitchedWake() else pcall(r.unregister,r,"OpenMap_ViewChanged") end
    end
end

function AT.GetWorldRouteDisplayStatus()
    return worldRouteDisplay
end

-- Pair only active walking surfaces. A closed map is never opened or
-- shown here. Its projection must be rebuilt on the next visible pass.
-- A genuine close is distinct from a missing/forbidden canvas. Keep one
-- offscreen pool. Its private layer stays hidden until current projection,
-- player and owner validation has completed on a visible map.
function AT.ParkClosedRouteBank(map)
    local bank,host,layer=lines,canvas,overlay
    local function stitchedClose(checkMovement)
        local basis=bank and bank.stitchedView
        local api=OpenMapAPI
        if not (basis and clean(api) and type(api)=="table" and api==basis.api
            and call(InCombatLockdown)==false and not (controller or mapWise)
            and clean(OpenMap) and type(OpenMap)=="table" and clean(OpenMap.GetModule)
            and type(OpenMap.GetModule)=="function"
            and clean(api.CanvasFromWorldPos) and api.CanvasFromWorldPos==basis.project
            and clean(api.WorldFromMap) and api.WorldFromMap==basis.worldFromMap
            and clean(api.MapFromWorld) and api.MapFromWorld==basis.mapFromWorld
            and clean(api.Showing) and clean(api.IsStitched)
            and call(api.Showing)=="stitched" and call(api.IsStitched)==true) then return false end
        local mod=call(OpenMap.GetModule,OpenMap,"worldmap",true)
        if not (clean(mod) and type(mod)=="table" and clean(mod.OwnViewOn) and clean(mod.OwnCanvas)
            and call(mod.OwnViewOn)==true) then return false end
        local own,scale,level,strata=call(mod.OwnCanvas)
        return own==host and finite(scale) and scale>0 and finite(level)
            and clean(strata) and type(strata)=="string"
            and (not checkMovement or bank.parked==bank.walkPath
                or call(AT.ShouldParkStitchedMovementFront,bank.walkQuest,bank.walkPath)==true)
    end
    if not (map==WorldMapFrame and bank and not bank.revoked and (not bank.combatCanvas
            or stitchedClose(true))
        and bank.mapHost==map and bank.canvasHost==host and bank.walkPath
        and bank.walkPath.current71542Graph and not bank.walkPath.caveLayered
        and measurable(map) and measurable(host) and measurable(layer)
        and stockChartInk.receipt(map.IsShown,map,false)
        and stockChartInk.receipt(host.IsVisible,host,false)
        and stockChartInk.receipt(layer.GetParent,layer,host)
        and stockChartInk.receipt(layer.IsProtected,layer,false)) then return false end
    if AT.routeInkPair then AT.routeInkPair.revoked=true end
    if not bank.parked then
        call(layer.Hide,layer)
        if not stockChartInk.receipt(layer.IsShown,layer,false) or bank~=lines or host~=canvas
            or layer~=overlay or bank.revoked or not stockChartInk.receipt(map.IsShown,map,false)
            or bank.combatCanvas and not stitchedClose(false) then return false end
        bank.parked=bank.walkPath
        bank.closedPin=bank.walkPath
        stockTravelLegend=nil
        AT.InvalidateWorldRouteProjection()
    end
    -- A native owner can change during the first private world draft
    -- after this genuine close. Preserve this exact old hidden-bank
    -- receipt until a current world pair is positively published.
    if bank.parked==bank.walkPath and stockChartInk.receipt(layer.IsShown,layer,false)
        and call(map.GetMapID,map)==bank.chart and stockChartInk.receipt(map.IsShown,map,false)
        and bank==lines and host==canvas and layer==overlay and map==WorldMapFrame
        and not bank.revoked and bank.parked==bank.walkPath then bank.nativeClosedWorld=map end
    return bank.parked==bank.walkPath
end

-- Pairing must validate the current visible map's real canvas, rather
-- than require Blizzard's transparent stock child on OpenMap.
function AT.HasWorldRouteBank(path,quest)
    if not (lines and lines.walkPath and not lines.revoked and overlay and canvas
        and lines.mapHost==WorldMapFrame and lines.canvasHost==canvas
        and call(WorldMapFrame.GetMapID,WorldMapFrame)==lines.chart
        and call(canvas.IsVisible,canvas)==true and call(WorldMapFrame.IsVisible,WorldMapFrame)==true
        and (path==nil or path==lines.walkPath and quest==lines.walkQuest and not lines.parked)) then return false end
    if type(AT.GetNQTVisibleWorldMapSurface)=="function" and not mapWise then
        local ok,host=pcall(AT.GetNQTVisibleWorldMapSurface,WorldMapFrame,lines.chart)
        if not ok or not rawequal(host,canvas) then return false end
    elseif not (controller or mapWise or lines.combatCanvas) and not rawequal(call(WorldMapFrame.GetCanvas,WorldMapFrame),canvas) then
        return false
    end
    -- A parked bank participates in the next joint reopening without
    -- pretending its hidden strokes are a visible same-path receipt.
    if lines.parked then return path==nil end
    if call(overlay.IsVisible,overlay)~=true or call(overlay.IsShown,overlay)~=true then return false end
    local alpha=overlay.GetEffectiveAlpha or overlay.GetAlpha
    if alpha then
        local value=call(alpha,overlay)
        if not finite(value) or value<=0 then return false end
    end
    return true
end

-- A temporarily invisible *known* front is different from a genuinely
-- closed map. It still owns the joint retirement obligation. This receipt
-- neither proves visible pixels nor authorizes projection or drawing.
function AT.RequiresWorldRouteReplacement(quest)
    local bank,map,host,layer=lines,WorldMapFrame,canvas,overlay
    local previous=bank and bank.mapHost
    if not (bank and not bank.revoked and bank.walkPath and bank.walkQuest==quest
        and map and previous and bank.canvasHost==host and host and layer
        and measurable(map) and measurable(host) and measurable(layer)
        and call(layer.GetParent,layer)==host) then return false end
    if previous~=map then
        if not (measurable(previous) and call(previous.IsVisible,previous)==true
            and call(layer.IsVisible,layer)==true and call(host.IsVisible,host)==true) then return false end
        local previousChart=call(previous.GetMapID,previous)
        if finite(previousChart) and previousChart~=bank.chart then return false end
    elseif call(map.IsShown,map)~=true then return false end
    local shown=call(map.GetMapID,map)
    -- A map ID loading/opaque read grants no new projection, but neither
    -- is it positive evidence that the currently owned chart was replaced.
    if finite(shown) and shown~=bank.chart then return false end
    return bank==lines and map==WorldMapFrame and host==canvas and layer==overlay
        and not bank.revoked and bank.walkQuest==quest
end

function AT.HasParkedOtherWorldRoute(path,quest)
    local bank,layer,map=lines,overlay,WorldMapFrame
    return bank and layer and map and bank.parked and bank.parked==bank.walkPath and bank.parked~=path
        and bank.walkQuest==quest and not bank.revoked and bank.mapHost==map
        and stockChartInk.receipt(layer.IsShown,layer,false)
        and bank==lines and layer==overlay or false
end

function stockChartInk.returnOrder(t,bank)
    local old=t.order
    t.order=nil
    for i=#old,1,-1 do old[old[i]]=nil;old[i]=nil end
    if bank==lines and not bank.idleOrder then bank.idleOrder=old end
end

function stockChartInk.stagePair(t,path,map,id,layout)
    if t.path~=path or t.rollback or t.revoked then error("route generation changed") end
    local bank,host,layer=lines,canvas,overlay
    -- This order and membership scratch is detached until the exact
    -- transaction has settled. All native values are sampled again.
    local old=bank.idleOrder or {}
    bank.idleOrder=nil
    for i,r in ipairs(bank) do old[i]=r;old[r]=r.nqtShown==true end
    t.order=old
    local function chartCurrent()
        if layout and call(layout)~=true then return false end
        if not map then return true end -- specialized controller has its own receipt
        if map~=WorldMapFrame or not measurable(map) or not stockChartInk.receipt(map.GetMapID,map,id) then return false end
        if type(AT.GetNQTVisibleWorldMapSurface)=="function" then
            if call(AT.GetNQTVisibleWorldMapSurface,map,id)~=host then return false end
        elseif call(map.GetCanvas,map)~=host then return false end
        return map==WorldMapFrame and stockChartInk.receipt(map.GetMapID,map,id)
    end
    local previous=bank.walkPath
    local nativeEdits,nativeMetadata,parkedRemoved
    local function owned(r,parent)
        return r and (not r.IsForbidden or stockChartInk.receipt(r.IsForbidden,r,false))
            and (not r.CanBeAccessedInContext or stockChartInk.receipt(r.CanBeAccessedInContext,r,true))
            and stockChartInk.receipt(r.IsProtected,r,false) and stockChartInk.receipt(r.GetParent,r,parent)
    end
    -- A positively empty, previously hidden current-path world bank
    -- has no old pixels to retire. It still needs a complete new native
    -- draft and same-current minimap receipt before its own layer is
    -- made visible; a normal hidden/replaced bank has no such allowance.
    local function emptyOwner()
        return t.order==old and AT.routeInkPair==t and not t.revoked and not t.published
            and bank==lines and host==canvas and layer==overlay and not bank.revoked and not bank.parked
            and bank.emptyWorld==path and bank.walkPath==path and bank.walkQuest==t.quest
            and bank.mapHost==map and bank.canvasHost==host and bank.chart==id
            and owned(layer,host) and chartCurrent()
    end
    local function emptyCaption()
        if not legend then return true end
        local art,tick=legend,bank.captionTick
        local function current()
            return emptyOwner() and stockChartInk.receipt(layer.IsShown,layer,false)
                and measurable(art) and stockChartInk.captionOwns(art,bank,host,tick)
        end
        if not current() then return false end
        local matched=stockChartInk.textMatches(art,"")
        -- A refused layer reveal can leave the new caption written on
        -- this still-hidden, otherwise empty owned bank. Restore only
        -- that known local decoration, never reveal it to repair text.
        if matched==false and current() then
            if not stockChartInk.captionWrite(art,"SetText","") or not current() then return false end
            matched=stockChartInk.textMatches(art,"")
        end
        if matched==true and current() then
            bank.captionText,bank.wantText,bank.textRetry="","",nil
            return true
        end
        return false
    end
    local function emptyArtHidden()
        if not emptyOwner() or not stockChartInk.receipt(layer.IsShown,layer,false) then return false end
        for _,r in ipairs(bank) do
            local g=r.autoTrackGlow
            if not (not r.nqtShown and owned(r,layer) and owned(g,layer)
                and stockChartInk.receipt(r.IsShown,r,false) and stockChartInk.receipt(g.IsShown,g,false)) then return false end
        end
        local pin=bank.routeEnd
        if pin and not (stockChartInk.routeEndOwned(bank,pin,layer) and stockChartInk.receipt(pin.IsShown,pin,false)) then return false end
        return emptyOwner() and stockChartInk.receipt(layer.IsShown,layer,false)
    end
    if bank.emptyWorld==path and emptyArtHidden() then
        if emptyCaption() and emptyArtHidden() then
            t.reopenEmptyWorld=true
            function t.emptyWorldReady(n)
                if n<1 or not emptyOwner() or not stockChartInk.receipt(layer.IsShown,layer,false)
                    or not t.ready() then return false end
                for i,r in ipairs(bank) do
                    local g=r.autoTrackGlow
                    if not (owned(r,layer) and owned(g,layer)) then return false end
                    if i<=n then
                        local width,alpha=call(r.GetThickness,r),call(r.GetAlpha,r)
                        local known,vertex=call(AT.ReadRouteLineVertexAlpha,r)
                        if not (r.nqtShown and stockChartInk.receipt(r.IsShown,r,true) and stockChartInk.receipt(g.IsShown,g,true)
                            and finite(width) and finite(r.nqtScale) and math.abs(width*r.nqtScale-1.65)<=.0001
                            and finite(alpha) and alpha>0 and known and vertex~=0
                            and pcall(stockChartInk.endpoint,r,"GetStartPoint","TOPLEFT",host,r.nqtX,r.nqtY)
                            and pcall(stockChartInk.endpoint,r,"GetEndPoint","TOPLEFT",host,r.nqtEndX,r.nqtEndY)) then return false end
                    elseif r.nqtShown or not stockChartInk.receipt(r.IsShown,r,false) or not stockChartInk.receipt(g.IsShown,g,false) then return false end
                end
                local endPin=bank.routeEnd
                if endPin and not (stockChartInk.routeEndOwned(bank,endPin,layer) and stockChartInk.receipt(endPin.IsShown,endPin,false)) then return false end
                return emptyOwner() and stockChartInk.receipt(layer.IsShown,layer,false) and t.ready() and emptyOwner()
            end
        end
    end
    local function editOwns(e)
        return t.order==old and bank==lines and host==canvas and layer==overlay and not bank.revoked
            and bank.walkPath==path and old[e.body] and (e.region==e.body or e.region==e.body.autoTrackGlow)
            and owned(layer,host) and owned(e.body,layer) and owned(e.region,layer)
    end
    local function readEdit(e)
        if not editOwns(e) then return end
        if e.kind=="width" then
            local w=stockChartInk.scalar(e.region.GetThickness,e.region)
            if finite(w) and w>=0 then return w end
        else
            local ok,p,relative,x,y=pcall(e.region.GetStartPoint,e.region)
            if ok and clean(p) and p=="TOPLEFT" and clean(relative) and relative==host
                and finite(x) and finite(y) then return x,y end
        end
    end
    local function matches(e,x,y)
        local a,b=readEdit(e)
        if not finite(a) or math.abs(a-x)>1e-6*math.max(1,math.abs(x)) then return false end
        return e.kind=="width" or finite(b) and math.abs(b-y)<=1e-6*math.max(1,math.abs(y))
    end
    local function writeEdit(e,x,y,newGuard)
        -- Readback itself may synchronously change the native target.
        -- Recheck exact region/body/layer ownership after the readback
        -- and before this setter. Rollback retains only its old owned
        -- target; new geometry additionally requires current visibility.
        if newGuard and not (stockChartInk.receipt(e.region.IsVisible,e.region,true)
            and t.visible(e.region)) then return false end
        if not editOwns(e) or newGuard and not newGuard() then return false end
        -- One ordinary native setter only. A refused or reentrant write
        -- is not permission to retry before the exact pair is rechecked.
        local ok,result
        if e.kind=="width" then ok,result=pcall(e.region.SetThickness,e.region,x)
        else ok,result=pcall(e.region.SetStartPoint,e.region,"TOPLEFT",host,x,y) end
        return ok and clean(result) and result~=false
    end
    local function restoreEdits()
        if not nativeEdits then return end
        -- A layout/owner reentry can refuse the proposed edit; restore
        -- only positively ordinary, still-owned native properties.
        for i=#nativeEdits,1,-1 do
            local e=nativeEdits[i]
            if e.touched and not t.revoked and editOwns(e) then
                local a,b=readEdit(e)
                if finite(a) and (e.kind=="width" or finite(b)) and not matches(e,e.x,e.y)
                    and editOwns(e) then writeEdit(e,e.x,e.y) end
            end
        end
        for r,m in pairs(nativeMetadata or {}) do
            if not bank.revoked and bank==lines and layer==overlay and host==canvas and old[r] then
                r.nqtX,r.nqtY,r.nqtScale=m.x,m.y,m.scale
            end
        end
        bank.sliding,bank.sizing=nil,nil
        nativeEdits,nativeMetadata=nil,nil
    end
    t.rollback=function()
        if t.order~=old or bank~=lines or host~=canvas or layer~=overlay or bank.revoked then return end
        restoreEdits()
        local function ownRollback(r,parent)
            if not t.privateWorldWitness then return true end
            local owned=measurable(layer) and call(layer.IsProtected,layer)==false and call(layer.GetParent,layer)==host
                and measurable(r) and call(r.IsProtected,r)==false and call(r.GetParent,r)==parent
            if not owned and bank.parked then bank.parkedDirty=true end
            return owned
        end
        if bank.parked and ownRollback(layer,host) then call(layer.Hide,layer) end
        if t.reopenEmptyWorld and bank.emptyWorld==path and owned(layer,host)
            and stockChartInk.receipt(layer.IsShown,layer,true) then call(layer.Hide,layer) end
        if parkedRemoved then
            -- These old local regions were retired only while the old
            -- layer was positively hidden. Restore old membership under
            -- that same hidden owned layer, never expose stale pixels.
            local function hiddenOwn(e)
                return bank==lines and not bank.revoked and host==canvas and layer==overlay
                    and bank.parked==path and stockChartInk.receipt(layer.IsShown,layer,false)
                    and ownRollback(layer,host) and ownRollback(e.r,layer)
            end
            for _,e in ipairs(parkedRemoved) do
                if hiddenOwn(e) then
                    local shown=call(e.r.IsShown,e.r)
                    if e.shown and shown==false and hiddenOwn(e) then call(e.r.Show,e.r) end
                    if e.body and hiddenOwn(e) then e.r.nqtShown=true end
                    if not hiddenOwn(e) or e.shown and call(e.r.IsShown,e.r)~=true then bank.parkedDirty=true end
                else bank.parkedDirty=true end
            end
        end
        local extra=#old
        for i,r in ipairs(bank) do
            if not old[r] then
                if r.nqtShown and ownRollback(r,layer) and ownRollback(r.autoTrackGlow,layer) then
                    call(r.Hide,r);call(r.autoTrackGlow.Hide,r.autoTrackGlow);r.nqtShown=false
                end
                -- A failed generation may leave any of its staged widths,
                -- colors or anchors unproved, including those not reached
                -- by the first failed confirmation. Repaint only hidden
                -- draft cache on the next valid attempt.
                r.nqtScale,r.nqtStyle,r.nqtX,r.nqtY,r.nqtEndX,r.nqtEndY=nil,nil,nil,nil,nil,nil
                r.nqtVertexUnproved=true
            end
            if old[r]==nil then extra=extra+1;old[extra]=r end
        end
        for i,r in ipairs(old) do bank[i]=r end
        bank.walkPath,bank.leading,bank.zoomPending=previous,nil,nil
        if t.reopenEmptyWorld and emptyArtHidden() then emptyCaption() end
        stockChartInk.returnOrder(t,bank)
    end
    local repairLease
    local function repairable(r)
        if repairLease==nil then repairLease=t.ready()==true end
        return repairLease and t.order==old and bank==lines and host==canvas and layer==overlay and not bank.revoked
            and bank.walkPath==path and not bank.parked and not layer.nqtDunemaulMuted
            and old[r] and owned(layer,host) and owned(r,layer)
            and chartCurrent() and stockChartInk.movable(layer,host) and t.visible(layer)
    end
    local function changedEndpoint(r,key,x,y)
        local fn=r[key]
        if not clean(fn) or type(fn)~="function" then return false end
        local ok,point,parent,a,b=pcall(fn,r)
        return ok and clean(point) and point=="TOPLEFT" and clean(parent) and rawequal(parent,host)
            and finite(a) and finite(b) and (math.abs(a-x)>1e-6*math.max(1,math.abs(x))
                or math.abs(b-y)>1e-6*math.max(1,math.abs(y)))
    end
    -- Cached body flags are not physical evidence. A stock canvas/overlay
    -- refresh can hide an owned region or move an anchor without touching
    -- its Lua receipt. Restore only the exact previous same-path body under
    -- the already accepted joint owner/host; never repair refused new art.
    local function repair(r,which)
        if not repairable(r) then return false end
        if which=="body" then
            local alpha,shown=call(r.GetAlpha,r),call(r.IsShown,r)
            local vertexKnown,vertexAlpha=call(AT.ReadRouteLineVertexAlpha,r)
            if not finite(alpha) or not clean(shown) or vertexKnown~=true then return false end
            if alpha==0 and repairable(r) then stockChartInk.write(r,r.SetAlpha,1) end
            if vertexAlpha==0 and repairable(r) then stockChartInk.write(r,r.SetVertexColor,1,1,1,1) end
            if shown==false and repairable(r) then stockChartInk.write(r,r.Show) end
        else
            local startOK=pcall(stockChartInk.endpoint,r,"GetStartPoint","TOPLEFT",host,r.nqtX,r.nqtY)
            local endOK=pcall(stockChartInk.endpoint,r,"GetEndPoint","TOPLEFT",host,r.nqtEndX,r.nqtEndY)
            if not startOK then
                if not changedEndpoint(r,"GetStartPoint",r.nqtX,r.nqtY) or not repairable(r) then return false end
                stockChartInk.write(r,r.SetStartPoint,"TOPLEFT",host,r.nqtX,r.nqtY)
            end
            if not endOK then
                if not changedEndpoint(r,"GetEndPoint",r.nqtEndX,r.nqtEndY) or not repairable(r) then return false end
                stockChartInk.write(r,r.SetEndPoint,"TOPLEFT",host,r.nqtEndX,r.nqtEndY)
            end
        end
        return repairable(r) and stockChartInk.movable(r,layer) and t.visible(r)
    end
    -- A private signed-path witness must retain the old parked bank's
    -- identity and geometry receipt until joint commit. A changed native
    -- canvas can nevertheless make its unused hidden old pixel bodies
    -- wrong. Remove just that old hidden suffix before revealing the
    -- freshly staged world body; keep explicit rollback membership.
    t.hidePrivateParkedSuffix=function(n)
        local function epoch()
            return AT.routeInkPair==t and t.order==old and bank==lines and bank.parked==path and bank.walkPath==path
                and not t.revoked and not t.published and not bank.revoked and host==canvas and layer==overlay
                and (not t.ownerEpochCurrent or t.ownerEpochCurrent())
        end
        local function current()
            return epoch() and owned(layer,host) and stockChartInk.receipt(layer.IsShown,layer,false)
                and chartCurrent() and call(t.privateWorldWitness)==true and t.ready()==true and epoch()
        end
        local function retire(r,body)
            if not current() or not owned(r,layer) then return false end
            local shown=call(r.IsShown,r)
            if not clean(shown) or type(shown)~="boolean" or not current() or not owned(r,layer) or not epoch() then return false end
            parkedRemoved[#parkedRemoved+1]={r=r,shown=shown,body=body}
            if shown then
                local accepted,result=pcall(r.Hide,r)
                if not accepted or not clean(result) or result==false then return false end
            end
            return current() and owned(r,layer) and stockChartInk.receipt(r.IsShown,r,false) and epoch()
        end
        if not current() then return false end
        parkedRemoved={}
        for i=n+1,#bank do
            local r=bank[i]
            if old[r] and r.nqtShown then
                if not retire(r,true) or not retire(r.autoTrackGlow,false) then return false end
                r.nqtShown=false
            end
        end
        local pin=bank.routeEnd
        if stockChartInk.routeEndOwned(bank,pin,layer) and not retire(pin,false) then return false end
        for _,e in ipairs(parkedRemoved) do
            if not owned(e.r,layer) or not stockChartInk.receipt(e.r.IsShown,e.r,false) or not epoch() then return false end
        end
        return current()
    end
    t.frontWorldVisible=function(n)
        if n<1 or t.order~=old or bank~=lines or bank.revoked or host~=canvas or layer~=overlay
            or not chartCurrent() or not stockChartInk.movable(layer,host) or not t.visible(layer) then return false end
        for i=1,n do
            local r=bank[i]
            if not r or not r.nqtShown or not stockChartInk.movable(r,layer) or not t.visible(r) then return false end
        end
        return t.order==old and bank==lines and not bank.revoked and host==canvas and layer==overlay and chartCurrent()
    end
    t.moveWorld=function(n,scale)
        if not bank.leading and not bank.zoomPending then return true end
        if nativeEdits or previous~=path or bank.parked then return false end
        -- Collect candidate native readback records only under the
        -- same Lua ticket epoch. These reads do not mutate any geometry;
        -- apply() still rechecks the COMPLETE current joint proof both
        -- before and after every actual native setter.
        local function epochCurrent()
            return AT.routeInkPair==t and not t.revoked and not t.published and t.order==old
                and bank==lines and host==canvas and layer==overlay and bank.walkPath==path and not bank.revoked
        end
        local function current()
            return epochCurrent() and chartCurrent() and t.ready()==true and t.frontWorldVisible(n)==true
        end
        if not current() then return false end
        nativeEdits,nativeMetadata={},{}
        local function add(body,region,kind,x,y,newX,newY)
            local e={body=body,region=region,kind=kind,x=x,y=y,newX=newX,newY=newY}
            if not (epochCurrent() and finite(x) and finite(newX) and (kind=="width" or finite(y) and finite(newY))
                and editOwns(e) and stockChartInk.movable(region,layer) and t.visible(region)
                and matches(e,x,y) and epochCurrent()) then return false end
            nativeEdits[#nativeEdits+1]=e
            if not nativeMetadata[body] then nativeMetadata[body]={x=body.nqtX,y=body.nqtY,scale=body.nqtScale} end
            return true
        end
        local leading=bank.leading
        if leading then
            local x,y=bank.leadX,bank.leadY
            if bank[1]~=leading or not add(leading,leading.autoTrackGlow,"start",leading.nqtX,leading.nqtY,x,y)
                or not add(leading,leading,"start",leading.nqtX,leading.nqtY,x,y) then return false end
        end
        if bank.zoomPending then
            if not finite(scale) or scale<=0 then return false end
            for i=1,n do
                local r=bank[i]
                if r.nqtScale~=scale then
                    if not finite(r.nqtScale) or r.nqtScale<=0
                        or not add(r,r,"width",1.65/r.nqtScale,nil,1.65/scale,nil)
                        or not add(r,r.autoTrackGlow,"width",4/r.nqtScale,nil,4/scale,nil) then return false end
                end
            end
        end
        bank.sliding,bank.sizing=leading and true or nil,bank.zoomPending and true or nil
        local function finalEpoch()
            return epochCurrent() and (not t.ownerEpochCurrent or t.ownerEpochCurrent())
        end
        local function apply()
            for _,e in ipairs(nativeEdits) do
                if not (current() and editOwns(e) and matches(e,e.x,e.y) and (not t.ownerCurrent or t.ownerCurrent())) then return false end
                e.touched=true
                if not writeEdit(e,e.newX,e.newY,finalEpoch)
                    or not current() or not matches(e,e.newX,e.newY) then return false end
            end
            return current()
        end
        local ok,done=pcall(apply)
        bank.sliding,bank.sizing=nil,nil
        if not ok or done~=true then return false end
        for _,e in ipairs(nativeEdits) do
            if e.region==e.body then
                if e.kind=="width" then e.body.nqtScale=scale else e.body.nqtX,e.body.nqtY=e.newX,e.newY end
            end
        end
        bank.leading,bank.zoomPending=nil,nil
        return current()
    end
    t.confirm=function(n)
        if n<1 or t.order~=old or bank~=lines or bank.revoked or host~=canvas or layer~=overlay
            or not stockChartInk.movable(layer,host) or not t.visible(layer) then return false end
        for i=1,n do
            local r=bank[i]
            if not r or not r.nqtShown
                or not finite(r.nqtX) or not finite(r.nqtY) or not finite(r.nqtEndX) or not finite(r.nqtEndY)
                or r.nqtX==r.nqtEndX and r.nqtY==r.nqtEndY then return false end
            if not (stockChartInk.movable(r,layer) and t.visible(r)) and not repair(r,"body") then return false end
            if r.GetThickness then
                local width=stockChartInk.scalar(r.GetThickness,r)
                if not finite(width) or not finite(r.nqtScale) or math.abs(width*r.nqtScale-1.65)>.0001 then
                    if finite(width) and width>=0 and finite(r.nqtScale) and r.nqtScale>0 and repairable(r) then
                        stockChartInk.write(r,r.SetThickness,1.65/r.nqtScale)
                        width=stockChartInk.scalar(r.GetThickness,r)
                    end
                    if not finite(width) or not finite(r.nqtScale) or math.abs(width*r.nqtScale-1.65)>.0001 then
                        if not old[r] then r.nqtScale=nil end
                        return false
                    end
                end
            end
            local a=pcall(stockChartInk.endpoint,r,"GetStartPoint","TOPLEFT",host,r.nqtX,r.nqtY)
            local b=pcall(stockChartInk.endpoint,r,"GetEndPoint","TOPLEFT",host,r.nqtEndX,r.nqtEndY)
            if not (a and b) then
                if not repair(r,"anchors") then return false end
                stockChartInk.endpoint(r,"GetStartPoint","TOPLEFT",host,r.nqtX,r.nqtY)
                stockChartInk.endpoint(r,"GetEndPoint","TOPLEFT",host,r.nqtEndX,r.nqtEndY)
            end
        end
        return t.ready() and t.order==old and lines==bank and not bank.revoked and canvas==host and layer==overlay and chartCurrent()
    end
end

-- Native world-retirement is reversible too. Do not commit old minimap
-- metadata while either old world host has not survived actual Hide/readback.
-- The new pair stays staged throughout; successful finalization is Lua-only.
function stockChartInk.prepareWorldRetirement(t,used,visible,complete)
    local target,targetHost,targetLayer=lines,canvas,overlay
    local prior=t.previousSurface
    local removed={}
    local extra={}
    local function current()
        return AT.routeInkPair==t and not t.revoked and not t.published and lines==target
            and canvas==targetHost and overlay==targetLayer and not target.revoked
            and (not prior or not prior.retired and not prior.bank.revoked)
    end
    local function owned(r,parent)
        return r and (not r.IsForbidden or stockChartInk.receipt(r.IsForbidden,r,false))
            and (not r.CanBeAccessedInContext or stockChartInk.receipt(r.CanBeAccessedInContext,r,true))
            and stockChartInk.receipt(r.IsProtected,r,false) and stockChartInk.receipt(r.GetParent,r,parent)
    end
    local function restore()
        if not current() then return false end
        for i=#extra,1,-1 do
            local e=extra[i]
            if current() and e.shown and owned(e.r,e.parent) and stockChartInk.receipt(e.r.IsShown,e.r,false) then call(e.r.Show,e.r) end
        end
        for _,e in ipairs(removed) do
            local r,layer=e.r,e.layer
            if current() and owned(r,layer) and stockChartInk.receipt(r.IsShown,r,false) then call(r.Show,r) end
            local g=r.autoTrackGlow
            if current() and owned(g,layer) and stockChartInk.receipt(g.IsShown,g,false) then call(g.Show,g) end
        end
        return false
    end
    local function hide(r,parent)
        if not current() or not owned(r,parent) or t.ownerCurrent and not t.ownerCurrent() then return false end
        call(r.Hide,r)
        return current() and stockChartInk.receipt(r.IsShown,r,false)
    end
    local function body(r,layer)
        if not r.nqtShown then return true end
        if call(visible)~=true then return false end
        removed[#removed+1]={r=r,layer=layer}
        return hide(r,layer) and hide(r.autoTrackGlow,layer) and call(visible)==true
    end
    for i=used+1,#target do if not body(target[i],targetLayer) then return restore() end end
    if prior then
        for _,r in ipairs(prior.bank) do if not body(r,prior.layer) then return restore() end end
        local pin=prior.bank.routeEnd
        if stockChartInk.routeEndOwned(prior.bank,pin,prior.layer) then
            local shown=call(pin.IsShown,pin)
            if not clean(shown) or type(shown)~="boolean" then return restore() end
            extra[#extra+1]={r=pin,parent=prior.layer,shown=shown}
            if shown and (not hide(pin,prior.layer) or call(visible)~=true) then return restore() end
        end
        local shown=call(prior.layer.IsShown,prior.layer)
        if not clean(shown) or type(shown)~="boolean" then return restore() end
        extra[#extra+1]={r=prior.layer,parent=prior.host,shown=shown}
        if shown and (not hide(prior.layer,prior.host) or call(visible)~=true) then return restore() end
    end
    if not current() or call(complete)~=true then return restore() end
    local function finish()
        for _,e in ipairs(removed) do e.r.nqtShown=false end
        if prior then
            local bank=prior.bank
            prior.retired=true
            bank.walkPath,bank.walkQuest,bank.parked,bank.closedPin,bank.privateOutsideView,bank.emptyWorld=nil,nil,nil,nil,nil,nil
            bank.parentPin,bank.childPin,bank.pendingSuffix,bank.guard=nil,nil,nil,nil
            bank.revoked,bank.drained=true,true
        end
    end
    return finish,restore
end

function AT.HideWorldQuestRoute(reason)
    if stockChartInk.quarantineClosedStitched() then return end
    -- A failed projection or pending planner result may not retire the
    -- other half of a still-owned visible quest generation. The route
    -- coordinator alone owns the prior minimap receipt; this check also
    -- confirms the old world bank belongs to the actual visible surface.
    local transient=reason=="no walking geometry" or reason=="missing route geometry"
        or reason=="world-map chart loading" or reason=="world-map artwork unavailable" or reason=="world-map dimensions unavailable"
        or reason=="world-map canvas unavailable" or reason=="OpenMap projection unavailable"
        or reason=="OpenMap canvas unavailable" or reason=="world-map viewport geometry unavailable"
        or reason=="world route withdrawn during paint" or reason=="world-map chart changed"
        or reason=="closed or unavailable" and lines and lines.mapHost~=WorldMapFrame
            and call(AT.RequiresWorldRouteReplacement,lines.walkQuest)==true
    if overlay and canvas and lines then
        local state=stockChartInk.authorityBank(lines,overlay,canvas,legend)
        if state~="own" then
            if transient and (state=="unknown" or stockChartInk.authorityParked(lines)) then return end
            stockChartInk.quarantineAuthority(canvas,overlay,lines,legend,reason)
            return
        end
    end
    local ticket=AT.routeInkPair
    local prior=ticket and ticket.previousSurface
    if prior and not prior.retired then
        if (transient or reason=="world-map viewport unavailable" or reason=="OpenMap controller viewport unavailable"
            or reason=="world stroke unavailable" or reason=="world-map chart projection incomplete")
            and call(AT.ShouldKeepQuestWorldInk,prior.quest,prior.path)==true then return end
        stockChartInk.retireSurface(prior)
    end
    if transient and lines and lines.parked and lines.parked==lines.walkPath and finite(lines.walkQuest)
        and call(AT.ShouldKeepParkedQuestWorldInk,lines.walkQuest,lines.walkPath)==true then return end
    if transient and lines and lines.walkPath and finite(lines.walkQuest)
        and call(AT.ShouldKeepQuestWorldInk,lines.walkQuest,lines.walkPath,reason=="world-map chart changed")==true
        and (AT.HasWorldRouteBank(lines.walkPath,lines.walkQuest) or AT.RequiresWorldRouteReplacement(lines.walkQuest)) then return end
    if lines then lines.parked,lines.walkQuest,lines.pendingSuffix,lines.privateOutsideView,lines.hiddenSwitchDrain,lines.emptyWorld=nil,nil,nil,nil,nil,nil end
    if AT.routeInkPair then AT.routeInkPair.revoked=true end
    if lines then
        if lines.walkPath then
            lines.closedPin=WorldMapFrame and canvas and lines.mapHost==WorldMapFrame and lines.canvasHost==canvas
                and measurable(WorldMapFrame) and measurable(canvas)
                and (call(WorldMapFrame.IsVisible,WorldMapFrame)==false or call(canvas.IsVisible,canvas)==false)
                and lines.walkPath or nil
        elseif lines.closedPin and (not WorldMapFrame or not canvas or lines.mapHost~=WorldMapFrame
            or lines.canvasHost~=canvas or not measurable(WorldMapFrame) or not measurable(canvas)
            or call(WorldMapFrame.IsVisible,WorldMapFrame)~=false and call(canvas.IsVisible,canvas)~=false) then
            lines.closedPin=nil
        end
        lines.parentPin,lines.childPin=nil,nil
        lines.withdrawal=(lines.withdrawal or 0)+1
    end
    stockTravelLegend=nil
    stockChartInk.paint,stockChartInk.quest=nil,nil
    stockChartInk.returnLease,stockChartInk.returning=nil,nil
    if not modeWake.serving then modeWake.clear() end
    clearStitchedWake()
    worldRouteDisplay=type(reason)=="string" and reason or "hidden"
    -- Keep revoking ownership on every withdrawal. A closed map can still
    -- receive route updates. Skip only already confirmed presentation work.
    local pool,layer,host,caption=lines,overlay,canvas,legend
    if pool then
        local repeated,stamp=pool.revoked,pool.paintTick
        pool.walkPath,pool.revoked,pool.guard=nil,true,nil
        -- Repeated withdrawal of a positively drained hidden bank does not
        -- repaint hidden children. Any actual new write uses a fresh receipt.
        if not (repeated and pool.drained and not layer.nqtDunemaulMuted
            and stockChartInk.receipt(layer.IsShown,layer,false)) then
            if not stockChartInk.retireOwnedBank(pool,layer,host,caption,stamp) then
                if pool.paintTick==stamp then stockChartInk.quarantineAuthority(host,layer,pool,caption,reason) end
                return
            end
        elseif pool==lines and caption then stockChartInk.resetCaption() end
    end
end

-- A closed or replaced view can rebuild its chart without replacing the
-- world-map canvas. Drop only projected pixels; the walking route and pin
-- are still valid and the minimap can keep painting them independently.
function AT.InvalidateWorldRouteProjection()
    modeWake.clear()
    stockChartInk.paint,stockChartInk.quest=nil,nil
    stockChartInk.returnLease,stockChartInk.returning=nil,nil
    clearStitchedWake()
    projectedPath,projectedMap,points=nil,nil,nil
end
local function suspendWorldProjection(reason)
    stockTravelLegend=nil
    AT.InvalidateWorldRouteProjection()
    AT.HideWorldQuestRoute(reason)
end

-- MapCanvas:SetMapID can replace the artwork without changing the map
-- ID. Keep a missing art ID distinct from an unreadable or changing one.
local function displayedArt(map)
    local ok,art=pcall(frameMember,map,"mapArtID")
    if not ok or not clean(art) then return end
    if art==nil then return false end
    if finite(art) and art>=0 and art%1==0 then return art end
end

-- Existing local signed path may be freshly projected, but only if a
-- newly settled stock host/viewport is positively different. Never
-- retry a refused native re-show as an alternate path on the same host.
-- A positively clipped private path has no physical world ink in this
-- viewport. This is separate from a visible-bank receipt; it authorizes
-- neither a new route nor a world Show. Its owner may move the independent
-- minimap while the exact native viewport remains outside the signed path.
function AT.IsPrivateQuestWorldRouteOutsideView(quest,path,owner)
    local bank,host,layer=lines,canvas,overlay
    local receipt=bank and bank.privateOutsideView
    if not (receipt and bank.parked==path and bank.walkPath==path and bank.walkQuest==quest
        and not bank.revoked and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)
        and stockChartInk.receipt(layer.IsProtected,layer,false) and stockChartInk.receipt(layer.IsShown,layer,false)
        and call(receipt)==true) then return false end
    local verify=owner or AT.ShouldKeepParkedQuestWorldInk
    return type(verify)=="function" and call(verify,quest,path)==true and bank==lines and host==canvas
        and layer==overlay and bank.privateOutsideView==receipt and bank.parked==path
        and stockChartInk.receipt(layer.IsShown,layer,false) and call(receipt)==true
end

-- The exact old private bank is also intentionally parked while the
-- player inspects a positively different native chart or stock art.
-- This never certifies visible world pixels and does not change any
-- native frame. Unknown/opaque artwork and chart reads prove nothing.
function AT.IsPrivateQuestWorldRouteDifferentView(quest,path,owner)
    local bank,map,host,layer=lines,WorldMapFrame,canvas,overlay
    local function incompatible()
        if not (bank and bank==lines and map==WorldMapFrame and host==canvas and layer==overlay
            and bank.parked==path and bank.walkPath==path and bank.walkQuest==quest and not bank.revoked
            and bank.mapHost==map and bank.canvasHost==host and measurable(map) and measurable(host) and measurable(layer)
            and stockChartInk.receipt(map.IsVisible,map,true)
            and stockChartInk.receipt(layer.GetParent,layer,host) and stockChartInk.receipt(layer.IsProtected,layer,false)
            and stockChartInk.receipt(layer.IsShown,layer,false)) then return false end
        local shown=call(map.GetMapID,map)
        if not finite(shown) or not finite(bank.chart) then return false end
        if shown~=bank.chart then return true end
        if bank.stitchedView or bank.combatCanvas or not (bank.artID==false or finite(bank.artID)) then return false end
        local art=displayedArt(map)
        if not finite(art) or art==bank.artID then return false end
        local native,port,kind=call(AT.GetNQTVisibleWorldMapSurface,map,shown)
        return native==host and kind=="stock" and measurable(port) and port==map.ScrollContainer
            and call(host.GetParent,host)==port and call(port.GetParent,port)==map
            and bank==lines and bank.parked==path and displayedArt(map)==art
    end
    local verify=owner or AT.ShouldKeepParkedQuestWorldInk
    return incompatible() and type(verify)=="function" and call(verify,quest,path)==true and incompatible() or false
end

function AT.GetParkedQuestWorldReprojectReceipt(quest,path)
    if call(AT.IsPrivateQuestWorldRouteOutsideView,quest,path)==true then return end
    local old,map,oldHost,layer=lines,WorldMapFrame,canvas,overlay
    local bounds=old and old.nativeClipBounds
    local parked=old and old.parked
    local oldMap=old and old.mapHost
    local basis=old and old.stitchedView
    local oldPort=measurable(oldHost) and call(oldHost.GetParent,oldHost)
    if not (old and bounds and (parked==nil or parked==path) and old.walkPath==path and old.walkQuest==quest
        and not old.revoked and not old.externalHiddenUnproved and not (controller or mapWise) and (basis or not old.combatCanvas and not stitch)
        and measurable(oldMap) and measurable(oldPort) and (basis or oldPort==oldMap.ScrollContainer)
        and call(oldPort.GetParent,oldPort)==oldMap and old.canvasHost==oldHost and measurable(layer)
        and stockChartInk.receipt(layer.GetParent,layer,oldHost) and stockChartInk.receipt(layer.IsProtected,layer,false)
        and stockChartInk.receipt(layer.IsShown,layer,parked==nil) and path.current71542Graph==true and path.roadAware==false
        and not path.caveLayered and type(path.waypoints)=="table" and #path.waypoints>=2 and #path.waypoints<=512) then return end
    if basis and not (clean(basis.api) and type(basis.api)=="table" and finite(basis.u) and finite(basis.v) and finite(basis.zoom)
        and clean(basis.project) and type(basis.project)=="function" and clean(basis.worldFromMap)
        and type(basis.worldFromMap)=="function" and clean(basis.mapFromWorld) and type(basis.mapFromWorld)=="function") then return end
    local function geometry(ownerRequired)
        if not (map==WorldMapFrame and measurable(map) and call(map.IsVisible,map)==true
            and call(map.GetMapID,map)==old.chart
            and (not ownerRequired or call(AT.ShouldKeepParkedQuestWorldInk,quest,path)==true)) then return end
        local ok,host,port,kind,api,art=pcall(AT.GetNQTVisibleWorldMapSurface,map,old.chart)
        if not ok or not clean(host) or not clean(port) or not clean(kind) or not clean(api) or not clean(art)
            or (kind~="stock" and kind~="stitched") or not measurable(host) or not measurable(port)
            or call(host.GetParent,host)~=port or call(port.GetParent,port)~=map or call(port.IsVisible,port)~=true then return end
        local u,v,z,project,toWorld,fromWorld
        if kind=="stock" then
            art=displayedArt(map)
            if art==nil or not basis and art~=old.artID or port~=map.ScrollContainer
                or not stockChartInk.stockReopen(host,{artID=art}) then return end
        else
            if not (clean(api) and type(api)=="table" and api==OpenMapAPI and clean(api.major) and api.major==1
                and finite(api.version) and api.version>=7 and finite(art) and call(api.Showing)=="stitched"
                and call(api.IsStitched)==true) then return end
            u,v,z=call(api.GetView)
            project,toWorld,fromWorld=api.CanvasFromWorldPos,api.WorldFromMap,api.MapFromWorld
            if not (finite(u) and finite(v) and finite(z) and z>0 and clean(project) and type(project)=="function"
                and clean(toWorld) and type(toWorld)=="function" and clean(fromWorld) and type(fromWorld)=="function") then return end
        end
        local w,h=call(host.GetWidth,host),call(host.GetHeight,host)
        local l,b,pw,ph=call(port.GetRect,port)
        local cl,cb,cw,ch=call(host.GetRect,host)
        local ps,cs=call(port.GetEffectiveScale,port),call(host.GetEffectiveScale,host)
        if not (finite(w) and finite(h) and w>30 and h>30 and w<20000 and h<20000
            and finite(l) and finite(b) and finite(pw) and pw>0 and finite(ph) and ph>0
            and finite(cl) and finite(cb) and cw==w and ch==h and finite(ps) and ps>0 and finite(cs) and cs>0) then return end
        local left,right=(l*ps-cl*cs)/(w*cs),((l+pw)*ps-cl*cs)/(w*cs)
        local top,bottom=((cb+ch)*cs-(b+ph)*ps)/(h*cs),((cb+ch)*cs-b*ps)/(h*cs)
        if kind=="stock" then left,right=math.max(0,left),math.min(1,right);top,bottom=math.max(0,top),math.min(1,bottom) end
        if right>left and bottom>top then
            return host,w,h,left,right,top,bottom,math.max(.125,cs/ps),kind,art,api,u,v,z,project,toWorld,fromWorld
        end
    end
    local host,w,h,l,r,t,b,scale,kind,art,api,u,v,z,project,toWorld,fromWorld=geometry()
    local sameView=kind=="stock" and not basis or kind=="stitched" and basis and basis.api==api and basis.u==u and basis.v==v
        and basis.zoom==z and basis.project==project and basis.worldFromMap==toWorld and basis.mapFromWorld==fromWorld
        and old.nativeProviderArt==art
    if not host or not old.parkedDirty and sameView and host==oldHost and w==old.chartW and h==old.chartH
        and l==bounds[1] and r==bounds[2] and t==bounds[3] and b==bounds[4] and scale==old.nativeClipScale then return end
    if call(AT.ShouldKeepParkedQuestWorldInk,quest,path)~=true then return end
    for _,pt in ipairs(path.waypoints) do if pt.map~=old.chart or not fraction(pt.x,pt.y) then return end end
    return function()
        local pair=AT.routeInkPair
        if not (old.parked==parked and old.walkPath==path and old.walkQuest==quest and not old.revoked
            and old.nativeClipBounds==bounds and old.mapHost==oldMap and old.canvasHost==oldHost and old.stitchedView==basis
            and measurable(oldMap) and measurable(oldPort) and measurable(oldHost)
            and (basis or oldMap.ScrollContainer==oldPort) and call(oldHost.GetParent,oldHost)==oldPort
            and call(oldPort.GetParent,oldPort)==oldMap
            and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,oldHost)
            and stockChartInk.receipt(layer.IsProtected,layer,false)
            and (lines==old or pair and not pair.revoked and pair.previousSurface and pair.previousSurface.bank==old)) then return false end
        local H,W,S,L,R,T,B,A,K,Art,Api,U,V,Z,P,To,From=geometry(true)
        return H==host and W==w and S==h and L==l and R==r and T==t and B==b and A==scale
            and K==kind and Art==art and Api==api and U==u and V==v and Z==z and P==project and To==toWorld and From==fromWorld
    end,host
end

-- Only known local body defects may be repaired, with the exact native
-- owner/corridor and the already drawn cached anchor positively verified.
-- Effective visibility is checked by the caller after its layer is shown.
function stockChartInk.restorePrivateBody(r,host,layer,current)
    if not (r and r.nqtShown and measurable(r) and stockChartInk.receipt(r.GetParent,r,layer)
        and stockChartInk.receipt(r.IsProtected,r,false) and type(r.GetStartPoint)=="function"
        and type(r.GetEndPoint)=="function" and finite(r.nqtScale) and r.nqtScale>0
        and finite(r.nqtX) and finite(r.nqtY) and finite(r.nqtEndX) and finite(r.nqtEndY)
        and (r.nqtX~=r.nqtEndX or r.nqtY~=r.nqtEndY)) then return false end
    local function owns()
        return current() and measurable(r) and r.nqtShown and stockChartInk.receipt(r.GetParent,r,layer)
            and stockChartInk.receipt(r.IsProtected,r,false)
    end
    local function anchor(key,setter,x,y)
        if pcall(stockChartInk.endpoint,r,key,"TOPLEFT",host,x,y) then return true end
        local read=r[key]
        if not clean(read) or type(read)~="function" then return false end
        local ok,point,parent,u,v=pcall(read,r)
        if not (ok and clean(point) and point=="TOPLEFT" and clean(parent) and parent==host
            and finite(u) and finite(v) and owns()) then return false end
        call(setter,r,"TOPLEFT",host,x,y)
        return owns() and pcall(stockChartInk.endpoint,r,key,"TOPLEFT",host,x,y)
    end
    if not anchor("GetStartPoint",r.SetStartPoint,r.nqtX,r.nqtY)
        or not anchor("GetEndPoint",r.SetEndPoint,r.nqtEndX,r.nqtEndY) then return false end
    local alpha,shown,width=call(r.GetAlpha,r),call(r.IsShown,r),call(r.GetThickness,r)
    local known,vertex=call(AT.ReadRouteLineVertexAlpha,r)
    if not (finite(alpha) and alpha>=0 and clean(shown) and type(shown)=="boolean"
        and finite(width) and width>=0 and known) then return false end
    local wanted=1.65/r.nqtScale
    if alpha==0 then if not owns() then return false end;call(r.SetAlpha,r,1) end
    if vertex==0 then if not owns() then return false end;call(r.SetVertexColor,r,1,1,1,1) end
    if math.abs(width-wanted)>.0001 then if not owns() then return false end;call(r.SetThickness,r,wanted) end
    if shown==false then if not owns() then return false end;call(r.Show,r) end
    alpha,width=call(r.GetAlpha,r),call(r.GetThickness,r);known,vertex=call(AT.ReadRouteLineVertexAlpha,r)
    return finite(alpha) and alpha>0 and stockChartInk.receipt(r.IsShown,r,true) and known and vertex~=0
        and finite(width) and math.abs(width-wanted)<=.0001
end

function stockChartInk.parkPrivateDifferentView(quest,path)
    local bank,map,host,layer=lines,WorldMapFrame,canvas,overlay
    local function owns()
        return bank and bank==lines and map==WorldMapFrame and host==canvas and layer==overlay
            and not bank.revoked and (bank.parked==nil or bank.parked==path)
            and bank.walkPath==path and bank.walkQuest==quest and bank.mapHost==map and bank.canvasHost==host
            and measurable(map) and measurable(host) and measurable(layer)
            and stockChartInk.receipt(map.IsVisible,map,true)
            and stockChartInk.receipt(layer.GetParent,layer,host) and stockChartInk.receipt(layer.IsProtected,layer,false)
    end
    local function incompatible()
        local shown=call(map.GetMapID,map)
        if not finite(shown) or not finite(bank.chart) then return false end
        if shown~=bank.chart then return true end
        -- Ordinary missing artwork is a layout gap, not positive conflict.
        if bank.stitchedView or bank.combatCanvas or not (bank.artID==false or finite(bank.artID)) then return false end
        local art=displayedArt(map)
        if not finite(art) or art==bank.artID then return false end
        local native,port,kind=call(AT.GetNQTVisibleWorldMapSurface,map,shown)
        return native==host and kind=="stock" and measurable(port) and port==map.ScrollContainer
            and call(host.GetParent,host)==port and call(port.GetParent,port)==map
            and displayedArt(map)==art
    end
    -- A previously parked private layer may be locally re-shown during
    -- a native view refresh. Hide that exact stale owned layer only when
    -- positive incompatible chart/art and the live private owner remain
    -- proven; never write an already hidden, foreign, or unknown layer.
    if not (owns() and stockChartInk.receipt(layer.IsShown,layer,true) and incompatible()
        and call(AT.ShouldKeepParkedQuestWorldInk,quest,path)==true and owns()
        and stockChartInk.receipt(layer.IsShown,layer,true) and incompatible()) then return end
    call(layer.Hide,layer)
    if owns() and stockChartInk.receipt(layer.IsShown,layer,false) then
        bank.parked,bank.closedPin=path,path
        -- Stitched views require a new positively witnessed projection.
        if bank.stitchedView then bank.parkedDirty=true end
    end
end

function stockChartInk.parkPrivateNativeHidden(quest,path)
    local bank,map,host,layer=lines,WorldMapFrame,canvas,overlay
    if not (bank and bank.walkPath==path and bank.walkQuest==quest and not bank.revoked and bank.mapHost==map
        and bank.canvasHost==host and measurable(map) and measurable(host) and measurable(layer)
        and stockChartInk.receipt(layer.GetParent,layer,host) and stockChartInk.receipt(layer.IsProtected,layer,false)) then return end
    local alpha,shown=call(layer.GetAlpha,layer),call(layer.IsShown,layer)
    if not (finite(alpha) and alpha>=0 and clean(shown) and type(shown)=="boolean") then return end
    if not bank.externalHidden and (bank.parked or shown and alpha>0) then return end
    local function current()
        if not (bank==lines and map==WorldMapFrame and host==canvas and layer==overlay and not bank.revoked
            and bank.walkPath==path and bank.walkQuest==quest and call(map.GetMapID,map)==bank.chart
            and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)
            and stockChartInk.receipt(layer.IsProtected,layer,false)
            and call(AT.ShouldKeepParkedQuestWorldInk,quest,path)==true) then return false end
        local native,port,kind,api=call(AT.GetNQTVisibleWorldMapSurface,map,bank.chart)
        return native==host and measurable(port) and call(host.GetParent,host)==port and call(port.GetParent,port)==map
            and (kind=="stock" and not bank.stitchedView and displayedArt(map)==bank.artID
                or kind=="stitched" and bank.stitchedView and api==bank.stitchedView.api)
    end
    if not current() then return end
    -- A known zero-alpha own layer already has no physical body pixels.
    -- Park it hidden before restoring its local opacity; do not reveal
    -- old coordinates on an unrelated or not-yet-measurable native view.
    if shown and alpha==0 then call(layer.Hide,layer) end
    if not current() or not stockChartInk.receipt(layer.IsShown,layer,false) then return end
    if alpha==0 then call(layer.SetAlpha,layer,1) end
    local a=call(layer.GetAlpha,layer)
    if not current() or not finite(a) or a<=0 then return end
    bank.parked,bank.closedPin,bank.externalHidden=path,path,true
    bank.externalHiddenUnproved=true
    if bank.stitchedView then bank.parkedDirty=true end
    local count=0
    for _,r in ipairs(bank) do if r.nqtShown then
        if not stockChartInk.restorePrivateBody(r,host,layer,current) then return end
        count=count+1
    end end
    if count>0 and current() then bank.externalHiddenUnproved=nil end
end

-- Restore an already drawn parked stock bank only when its exact native
-- host/chart/clip/scale and every old body are positively re-observed.
-- The independent minimap presentation supplies same owner/target/body
-- authority. This does not compute, trim, publish or replace a route.
function AT.RepresentParkedQuestWorldInk(quest,path)
    stockChartInk.parkPrivateDifferentView(quest,path)
    stockChartInk.parkPrivateNativeHidden(quest,path)
    local bank,map,host,layer=lines,WorldMapFrame,canvas,overlay
    local bounds=bank and bank.nativeClipBounds
    local stitched=bank and bank.stitchedView
    local function owner() return call(AT.ShouldKeepQuestWorldInk,quest,path)==true end
    if not (bank and bank.parked==path and bank.walkPath==path and bank.walkQuest==quest and bounds
        and not bank.revoked and not bank.externalHiddenUnproved
        and (not bank.combatCanvas and not bank.stitchedView and not stitch
            or bank.stitchedView and bank.nativeClosedWorld==map and call(InCombatLockdown)==false)
        and not bank.sliding and not bank.sizing
        and layer and not layer.nqtDunemaulMuted and not AT.routeInkPair and not (controller or mapWise)
        and bank.mapHost==map and bank.canvasHost==host and measurable(map) and measurable(host)
        and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)
        and stockChartInk.receipt(layer.IsProtected,layer,false)) then return false end
    if bank.parkedDirty then
        if call(AT.ShouldKeepParkedQuestWorldInk,quest,path)==true and stockChartInk.receipt(layer.IsShown,layer,true)
            and bank==lines and layer==overlay and host==canvas and stockChartInk.receipt(layer.GetParent,layer,host) then call(layer.Hide,layer) end
        return false
    end
    if not stockChartInk.receipt(layer.IsShown,layer,false) then return false end
    local function current()
        if not (bank==lines and map==WorldMapFrame and host==canvas and layer==overlay
            and bank.parked==path and bank.walkPath==path and bank.walkQuest==quest and not bank.revoked
            and not AT.routeInkPair and bank.nativeClipBounds==bounds and measurable(map) and measurable(host)
            and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)
            and stockChartInk.receipt(layer.IsProtected,layer,false) and call(map.IsVisible,map)==true
            and call(host.IsVisible,host)==true and call(map.GetMapID,map)==bank.chart
            and call(host.GetWidth,host)==bank.chartW
            and call(host.GetHeight,host)==bank.chartH
            and (stitched or owner())) then return false end
        local ok,native,port,kind,api,art=pcall(AT.GetNQTVisibleWorldMapSurface,map,bank.chart)
        if not (ok and clean(native) and clean(port) and clean(kind) and clean(api) and clean(art)) then return false end
        local basis=bank.stitchedView
        if basis then
            if not (kind=="stitched" and clean(api) and type(api)=="table" and api==basis.api and api==OpenMapAPI
                and call(InCombatLockdown)==false and clean(api.GetView) and type(api.GetView)=="function") then return false end
            local u,v,z=call(api.GetView)
            if not (kind=="stitched" and api==basis.api and api==OpenMapAPI
                and finite(art) and art==bank.nativeProviderArt and clean(api.Showing) and clean(api.IsStitched)
                and call(api.Showing)=="stitched"
                and call(api.IsStitched)==true and finite(u) and finite(v) and finite(z) and z>0
                and u==basis.u and v==basis.v and z==basis.zoom
                and clean(api.CanvasFromWorldPos) and api.CanvasFromWorldPos==basis.project
                and clean(api.WorldFromMap) and api.WorldFromMap==basis.worldFromMap
                and clean(api.MapFromWorld) and api.MapFromWorld==basis.mapFromWorld and C_Map==basis.maps and CreateVector2D==basis.vector
                and C_Map.GetWorldPosFromMapPos==basis.forward and C_Map.GetMapPosFromWorldPos==basis.inverse
                and C_Map.GetMapInfo==basis.info) then return false end
        elseif kind~="stock" or port~=map.ScrollContainer or displayedArt(map)~=bank.artID
            or not stockChartInk.stockReopen() then return false end
        if native~=host or not measurable(port)
            or call(host.GetParent,host)~=port or call(port.GetParent,port)~=map
            or call(port.IsVisible,port)~=true then return false end
        local w,h=bank.chartW,bank.chartH
        local l,b,pw,ph=call(port.GetRect,port)
        local cl,cb,cw,ch=call(host.GetRect,host)
        local ps,cs=call(port.GetEffectiveScale,port),call(host.GetEffectiveScale,host)
        if not (finite(w) and finite(h) and w>0 and h>0 and finite(l) and finite(b) and finite(pw) and pw>0
            and finite(ph) and ph>0 and finite(cl) and finite(cb) and cw==w and ch==h
            and finite(ps) and ps>0 and finite(cs) and cs>0 and math.max(.125,cs/ps)==bank.nativeClipScale) then return false end
        local left,right=(l*ps-cl*cs)/(w*cs),((l+pw)*ps-cl*cs)/(w*cs)
        local top,bottom=((cb+ch)*cs-(b+ph)*ps)/(h*cs),((cb+ch)*cs-b*ps)/(h*cs)
        if not basis then left,right=math.max(0,left),math.min(1,right);top,bottom=math.max(0,top),math.min(1,bottom) end
        return right>left and bottom>top and left==bounds[1] and right==bounds[2] and top==bounds[3] and bottom==bounds[4]
            and bank==lines and map==WorldMapFrame and host==canvas and layer==overlay
            and bank.parked==path and bank.walkPath==path and bank.walkQuest==quest and not bank.revoked
            and not AT.routeInkPair and (stitched or owner())
    end
    local function bodies(visible)
        local n=0
        for i,r in ipairs(bank) do if r.nqtShown then
            if not (i==n+1 and measurable(r) and stockChartInk.receipt(r.GetParent,r,layer)
                and stockChartInk.receipt(r.IsProtected,r,false) and stockChartInk.receipt(r.IsShown,r,true)
                and finite(r.nqtX) and finite(r.nqtY) and finite(r.nqtEndX) and finite(r.nqtEndY)
                and (r.nqtX~=r.nqtEndX or r.nqtY~=r.nqtEndY) and finite(r.nqtScale)
                and r.nqtScale==bank.nativeClipScale and type(r.GetStartPoint)=="function" and type(r.GetEndPoint)=="function") then return end
            local a=call(r.GetAlpha,r)
            local width=call(r.GetThickness,r)
            local getter=r.GetVertexColor
            if not clean(getter) or type(getter)~="function" then return end
            local known,vertex=call(AT.ReadRouteLineVertexAlpha,r)
            -- SimpleRegion.GetVertexColor documents MayReturnNothing. An
            -- ordinary no-value from this actual reader does not contradict
            -- our exact previously painted body. A known zero, denied or
            -- opaque read still cannot authorize reopening; actual visible
            -- parent and local alpha are checked after the layer reveal.
            if not (finite(a) and a>0 and finite(width) and math.abs(width*r.nqtScale-1.65)<=.0001
                and known and (vertex==nil or finite(vertex) and vertex>0)
                and pcall(stockChartInk.endpoint,r,"GetStartPoint","TOPLEFT",host,r.nqtX,r.nqtY)
                and pcall(stockChartInk.endpoint,r,"GetEndPoint","TOPLEFT",host,r.nqtEndX,r.nqtEndY)) then return end
            if visible then
                local alpha,scale=stockChartInk.lineEffectiveAlpha(r,layer),call(r.GetEffectiveScale,r)
                if call(r.IsVisible,r)~=true or not finite(alpha) or alpha<=0 or not finite(scale) or scale<=0 then return end
            end
            n=n+1
        end end
        if n>0 then return n end
    end
    local function endpoint(visible)
        if not bank.stitchedView or not bank.routeEnd then return true end
        local pin=bank.routeEnd
        if not stockChartInk.routeEndOwned(bank,pin,layer) then return false end
        local shown=call(pin.IsShown,pin)
        if shown==false then return true end
        if shown~=true or not finite(bank.endX) or not finite(bank.endY)
            or not (clean(pin.GetPoint) and type(pin.GetPoint)=="function") then return false end
        local ok,p,parent,rp,x,y=pcall(pin.GetPoint,pin,1)
        local a=call(pin.GetAlpha,pin)
        local width,height=call(pin.GetWidth,pin),call(pin.GetHeight,pin)
        return ok and clean(p) and clean(parent) and clean(rp)
            and p=="CENTER" and parent==layer and rp=="TOPLEFT"
            and finite(x) and finite(y) and math.abs(x-bank.endX)<.001 and math.abs(y-bank.endY)<.001
            and finite(a) and a>0 and finite(width) and finite(height)
            and math.abs(width-16)<=.001 and math.abs(height-16)<=.001
            and (not visible or call(pin.IsVisible,pin)==true)
    end
    local n=current() and endpoint(false) and bodies(false)
    if not n or not current() or not endpoint(false)
        or stitched and not (owner() and current()) then return false end
    if AT.RoutePhysicalPending then return false end
    call(layer.Show,layer)
    local good=current() and stockChartInk.movable(layer,host) and bodies(true)==n and endpoint(true) and current()
        and (not stitched or owner() and current())
    if not good then
        -- Do not hide a newly published/reparented replacement from a
        -- synchronous native callback while restoring the parked front.
        if lines==bank and overlay==layer and canvas==host and bank.parked==path and not bank.revoked
            and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)
            and stockChartInk.receipt(layer.IsProtected,layer,false) then call(layer.Hide,layer)
        elseif lines==bank and overlay==layer and canvas==host and bank.parked==path and not bank.revoked then
            bank.parkedDirty=true
        end
        return false
    end
    bank.parked,bank.closedPin,bank.parkedDirty,bank.externalHidden,bank.externalHiddenUnproved,bank.nativeClosedWorld=nil,nil,nil,nil,nil,nil
    worldRouteDisplay="retained walking path (loading)"
    return true
end

-- Separate city approach visual. No snapshot/path, quest, route or
-- arrival authority. Use only the independently measured exact stock
-- city canvas: alternate art, projection and missing viewport stay hidden.
function stockChartInk.renderCityApproach(proof)
    local map=WorldMapFrame
    local function reject(reason)
        suspendWorldProjection(reason or "city approach unavailable")
        return true
    end
    if not (clean(proof) and type(proof)=="table" and proof.status=="approach_only"
        and proof.arrivalAllowed==false and proof.finalConnectorVerified==false
        and call(proof.current)==true and measurable(map) and call(map.IsVisible,map)==true
        and call(map.GetMapID,map)==1457) then return reject() end
    local function stockSurface()
        if map~=WorldMapFrame or not measurable(map) or call(map.IsVisible,map)~=true
            or call(map.GetMapID,map)~=1457 or mapWiseSurface(map)
            or AT.IsOpenMapPadSurfaceActive() or AT.IsOpenMapDungeonSurfaceActive() then return end
        local stitch,own,_,_,unavailable=openMapSurface(map,false)
        if stitch or own or unavailable then return end
        local id,parent=mapKind(1457)
        if id~=3 or parent~=1414 then return end
        local host=call(map.GetCanvas,map)
        local port=call(frameMember,map,"ScrollContainer")
        if not (measurable(host) and measurable(port) and call(host.IsVisible,host)==true) then return end
        local art=displayedArt(map)
        local w,h=call(host.GetWidth,host),call(host.GetHeight,host)
        local l,b,pw,ph=call(port.GetRect,port)
        local cl,cb,cw,ch=call(host.GetRect,host)
        local ps,cs=call(port.GetEffectiveScale,port),call(host.GetEffectiveScale,host)
        if art==nil or not (finite(w) and w>0 and finite(h) and h>0
            and finite(l) and finite(b) and finite(pw) and pw>0 and finite(ph) and ph>0
            and finite(cl) and finite(cb) and finite(cw) and cw>0 and finite(ch) and ch>0
            and finite(ps) and ps>0 and finite(cs) and cs>0) then return end
        local left,right=math.max(0,(l*ps-cl*cs)/(w*cs)),math.min(1,((l+pw)*ps-cl*cs)/(w*cs))
        local top,bottom=math.max(0,((cb+ch)*cs-(b+ph)*ps)/(h*cs)),math.min(1,((cb+ch)*cs-b*ps)/(h*cs))
        if left>=right or top>=bottom then return end
        return {host=host,port=port,art=art,w=w,h=h,scale=math.max(.125,cs/ps),bounds={left,right,top,bottom}}
    end
    local s=stockSurface()
    if not s then return reject() end
    AT.InvalidateWorldRouteProjection()
    controller,stitch,mapWise,mapWiseKey=nil,nil,nil,nil
    if not setup(s.host) then return reject() end
    local used=0
    for i=1,#proof.points-1 do
        local a,b=proof.points[i],proof.points[i+1]
        if a.map~=1457 or b.map~=1457 or not fraction(a.x,a.y) or not fraction(b.x,b.y) then return reject() end
        if line(used+1,s.w,s.h,a.x,a.y,b.x,b.y,false,s.scale,"city_approach",s.bounds) then used=used+1 end
    end
    for i=used+1,#lines do
        local r=lines[i]
        if r.nqtShown then r:Hide();r.autoTrackGlow:Hide();r.nqtShown=false end
    end
    local latest=stockSurface()
    if not (latest and rawequal(latest.host,s.host) and rawequal(latest.port,s.port) and latest.art==s.art
        and latest.w==s.w and latest.h==s.h and latest.scale==s.scale
        and call(proof.current)==true) then return reject() end
    for i=1,4 do if latest.bounds[i]~=s.bounds[i] then return reject() end end
    stockChartInk.resetCaption()
    legend:ClearAllPoints()
    legend:SetPoint("TOP",s.host,"TOPLEFT",s.w*(s.bounds[1]+s.bounds[2])/2,-s.h*s.bounds[3]-15)
    legend:SetTextColor(.82,.45,1)
    legend:SetText("CITY APPROACH | "..math.floor(proof.yards+.5).." yd | FINAL CONNECTION UNVERIFIED")
    worldRouteDisplay=used>0 and "city approach only (Blizzard)" or "city approach outside view or at approach point"
    if AT.RoutePhysicalPending then
        local bank,layer=lines,overlay
        local function layout()
            local fresh=stockSurface()
            if not (fresh and fresh.host==s.host and fresh.port==s.port and fresh.art==s.art
                and fresh.w==s.w and fresh.h==s.h and fresh.scale==s.scale
                and bank==lines and layer==overlay and s.host==canvas and call(proof.current)==true) then return false end
            for j=1,4 do if fresh.bounds[j]~=s.bounds[j] then return false end end
            return true
        end
        local desc=used>0 and stockChartInk.physicalDescriptor(bank,layer,s.host,map,layout,layout,proof)
        if desc then call(AT.PromoteOrdinaryCityPhysicalFront,proof,desc) end
        return true
    end
    overlay:Show()
    return true
end

function stockChartInk.zoneBinding(quest,kind,selected)
    local read=AT.GetSignedOverviewPinEpoch
    local owner,epoch=call(read)
    local log=C_QuestLog
    local native=(kind=="selected" or kind=="nearby" or kind=="watched") and log and log.GetNextWaypoint
    local m,x,y=call(native,quest)
    local exact=selected and finite(m) and fraction(x,y)
        and m==selected.map and x==selected.x and y==selected.y
    return function()
        local id,source=call(AT.GetWalkingNavigationID)
        if id~=quest or source~=kind then return false end
        if exact then
            local a,b,c=call(native,quest)
            if a~=m or b~=x or c~=y or not rawequal(C_QuestLog,log)
                or not rawequal(log.GetNextWaypoint,native) then return false end
        end
        local who,revision=call(read)
        return finite(epoch) and revision==epoch and rawequal(owner,who)
            and rawequal(read,AT.GetSignedOverviewPinEpoch)
    end
end

-- Stock artwork and map IDs can stay constant while the underlying
-- coordinate conversion changes. On a scene transition, compare only
-- two cached vertices against the same physical points. A mismatch
-- invalidates pixels only. The normal projection must earn them again.
-- A pan can require a new audit of already projected continent points
-- while the native conversions return no values. Check the cached pair
-- against independent stock UVs; this cannot create or repair a vertex.
function stockChartInk.cachedContinent(chart,dst,snapshot)
    if not (snapshot and snapshot.metricWitness and chart.root==dst and chart.dryOverview
        and not (chart.zoneWorld or chart.rectUsed or chart.directAdded or lines.revoked)
        and projectedMap==dst and rawequal(snapshot.path,projectedPath)
        and lines.chart==dst and lines.canvasHost==canvas and lines.walkPath==snapshot.path
        and lines.artID==chart.stockArt and lines.mapHost==WorldMapFrame
        and chart.firstDirect and chart.lastDirect and chart.firstDirect.src==chart.lastDirect.src
        and clean(chart.boundRect) and rawequal(chart.boundRect,chart.rect)
        and rawequal(chart.boundInfo,chart.info) and rawequal(chart.boundPlayer,C_Map.GetPlayerMapPosition)) then return false end
    local src=chart.firstDirect.src
    -- Direct-only stock views can lack the optional rectangle reader.
    -- Reuse only the two witnessed endpoints of the same drawn bank, on
    -- the same canvas. Pan/zoom transforms the canvas, not its map UVs.
    local l,r,t,b,direct=stockChartInk.rectangle(src,dst,chart)
    if direct then
        if not (chart.directBounds and chart.directW==lines.chartW and chart.directH==lines.chartH
            and lines.visibleHost and call(canvas.GetWidth,canvas)==lines.chartW and call(canvas.GetHeight,canvas)==lines.chartH
            and call(chart.stockMaps.GetBestMapForUnit,"player")==src and chart.verifiedDirect==chart.lastDirect) then return false end
    elseif not l then return false end
    local function matches(x,y,u,v)
        return fraction(x,y) and fraction(u,v) and math.abs(l+x*(r-l)-u)<=1e-6 and math.abs(t+y*(b-t)-v)<=1e-6
    end
    local function empty(ok,...) return ok and select("#",...)==0 end
    -- An exact live inverse is stronger than an absent one. Verify the
    -- complete cached pair in both charts; never construct new points.
    local inverseState
    local function inverse(map,x,y,ok,...)
        if not ok then return false end
        local count=select("#",...)
        if count~=0 and count~=2 or inverseState and count~=inverseState then return false end
        inverseState=count
        if count==0 then return true end
        local id,vec=...
        if not finite(id) or id~=map or not clean(vec) or not vec then return false end
        local u,v=call(call(frameMember,vec,"GetXY"),vec)
        return fraction(u,v) and math.abs(x-u)<=1e-6 and math.abs(y-v)<=1e-6
    end
    local function vacant(p)
        if not (direct and fraction(p.x,p.y) and fraction(p.u,p.v) or not direct and matches(p.x,p.y,p.u,p.v)) or p.world~=(dst==1414 and 1 or 0) then return false end
        local at=call(chart.vector,p.wx,p.wy)
        local from=call(chart.vector,p.x,p.y)
        local to=call(chart.vector,p.u,p.v)
        return at and from and to and empty(pcall(chart.stockForward,src,from))
            and empty(pcall(chart.stockForward,dst,to))
            and inverse(src,p.x,p.y,pcall(chart.stockInverse,p.world,at,src))
            and inverse(dst,p.u,p.v,pcall(chart.stockInverse,p.world,at,dst))
    end
    local function player(m)
        local v=call(chart.boundPlayer,m,"player")
        if v then return call(call(frameMember,v,"GetXY"),v) end
    end
    if not vacant(chart.firstDirect) or not vacant(chart.lastDirect) then return false end
    local x,y=player(src)
    if direct then
        local _,_,_,_,missing=stockChartInk.rectangle(src,dst,chart)
        return missing==true and inverseState==0 and fraction(x,y) and call(snapshot.metricWitness)==true
            and stockChartInk.rectangleCurrent(dst,chart)==true
    end
    local u,v=player(dst)
    if not matches(x,y,u,v) then return false end
    local left,right,top,bottom=stockChartInk.rectangle(src,dst,chart)
    return left==l and right==r and top==t and bottom==b and rawequal(chart.boundPlayer,C_Map.GetPlayerMapPosition)
        and call(snapshot.metricWitness)==true and stockChartInk.rectangleCurrent(dst,chart)==true
end

function stockChartInk.directCurrent(chart,dst,snapshot)
    if not chart or chart.directChecking then return false end
    if not chart.firstDirect then return true end
    chart.directChecking=true
    local read,map=AT.GetSignedOverviewPinEpoch,WorldMapFrame
    local owner,revision=call(read)
    local forward,vector=chart.stockForward,chart.directVector
    local function stable()
        return rawequal(points,chart) and rawequal(C_Map,chart.stockMaps)
            and rawequal(forward,C_Map.GetWorldPosFromMapPos)
            and rawequal(chart.stockInverse,C_Map.GetMapPosFromWorldPos)
            and rawequal(vector,CreateVector2D)
    end
    local blank=false
    local function same(p,map,x,y)
        local v=call(vector,x,y)
        if not v then return false end
        local function result(ok,...)
            if ok and p==chart.firstDirect and map==p.src and select("#",...)==0 then blank=true end
            if ok then return ... end
        end
        local w,out=result(pcall(forward,map,v))
        if not finite(w) or w~=p.world or not clean(out) or not out then return false end
        local a,b=call(call(frameMember,out,"GetXY"),out)
        return finite(a) and finite(b) and (a-p.wx)^2+(b-p.wy)^2<=.10^2
    end
    local axes
    local function verified(p)
        if not same(p,p.src,p.x,p.y) then return false end
        if not chart.zoneWorld or fraction(p.u,p.v) then return same(p,dst,p.u,p.v) end
        -- An edge can enter the view from outside this chart. Never
        -- pass out-of-bounds UVs to the client. Recheck the original
        -- three measured basis points once, solely to reject stale ink.
        if axes==nil then
            local a=chart.chart
            local function sample(u,v,x,y)
                return same({world=p.world,wx=x,wy=y},dst,u,v)
            end
            axes=a and a[8]==p.world and a[9]==dst
                and sample(.25,.25,a[1],a[2])
                and sample(.75,.25,a[1]+a[3]/2,a[2]+a[4]/2)
                and sample(.25,.75,a[1]+a[5]/2,a[2]+a[6]/2)
        end
        return axes
    end
    local ok=stable() and (verified(chart.firstDirect)
        and (not chart.lastDirect or verified(chart.lastDirect)) or blank and stockChartInk.cachedContinent(chart,dst,snapshot))
        and map and rawequal(map,WorldMapFrame) and displayedArt(map)==chart.stockArt
        and call(map.GetMapID,map)==dst and rawequal(call(map.GetCanvas,map),canvas)
    if ok and chart.zoneBinding then ok=call(chart.zoneBinding)==true end
    local current,latest=call(read)
    ok=ok and stable() and rawequal(read,AT.GetSignedOverviewPinEpoch)
        and finite(revision) and revision==latest and rawequal(owner,current)
    chart.directChecking=nil
    if ok and not blank then chart.verifiedDirect=chart.lastDirect end
    chart.checkAgain=ok and blank or nil
    return ok
end

-- Native Show may precede the final canvas resize in the same UI frame.
-- A positive size change on the current owned provider requires a fresh
-- joint projection now, not a new solve or an unrelated later poll.
function AT.HasCurrentWorldRouteResize(map,path)
    local bank,host,layer=lines,canvas,overlay
    if not (bank and bank.walkPath==path and not bank.revoked and bank.mapHost==map and bank.canvasHost==host
        and measurable(map) and measurable(host) and measurable(layer)
        and map==WorldMapFrame and call(map.IsVisible,map)==true and call(host.IsVisible,host)==true
        and stockChartInk.receipt(layer.GetParent,layer,host) and stockChartInk.receipt(layer.IsProtected,layer,false)
        and call(map.GetMapID,map)==bank.chart and (bank.stitchedView or displayedArt(map)==bank.artID)
        and call(AT.GetNQTVisibleWorldMapSurface,map,bank.chart)==host) then return false end
    local W,H=call(host.GetWidth,host),call(host.GetHeight,host)
    return finite(W) and finite(H) and W>0 and H>0 and (W~=bank.chartW or H~=bank.chartH)
        and bank==lines and host==canvas and layer==overlay and map==WorldMapFrame
end

function AT.WithdrawChangedWorldChart(map,path)
    local chart=points
    if not (chart and chart.stockArt~=nil and rawequal(path,projectedPath)) then return end
    if not measurable(map) or call(map.GetMapID,map)~=projectedMap
        or displayedArt(map)~=chart.stockArt
        or chart.firstDirect and not stockChartInk.directCurrent(chart,projectedMap) then
        local bank=lines
        local revision=bank and not bank.revoked and bank.walkPath==path and bank.childPin==path
            and (bank.withdrawal or 0)
        suspendWorldProjection("world-map chart changed")
        if revision and bank==lines and bank.revoked and bank.withdrawal==revision+1 then
            bank.parentPin=path
        end
    elseif chart.firstDirect then
        -- A map change can precede the new conversions. Confirm once
        -- on the next ordinary paint, even if the view never moved.
        chart.directPending=true
    end
end

function AT.ReleaseWorldQuestRouteState()
    AT.HideWorldQuestRoute()
    projectedPath,projectedMap,points=nil,nil,nil
    stitch,viewBounds,mapWise,mapWiseKey,controller=nil,nil,nil,nil,nil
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
    local ok,p,owner,chart,_,raw=pcall(AT.GetSelectedUserWaypoint,zeppelinArrival)
    if not ok then return end
    if not clean(p) then p=nil end
    if not clean(owner) then owner=nil end
    if not clean(chart) then chart=nil end
    if not clean(raw) then raw=nil end
    if finite(chart) and overviewWorld[chart]~=nil then
        local exact,proof=coldNativeTravelPoint(p,chart,sourceMap)
        if exact then return exact,owner,chart,proof end
    end
    return p,owner,chart,nil,raw
end
function AT.GetTravelAdvicePoints(quest,kind,snapshot,originKey)
    if kind~="waypoint" and kind~="guide" and call(AT.IsCompletedObjectiveRouteAwaitingMarker,quest)==true then return end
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
    local target,stock,directCardStock,literalStock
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
        local ok,selected,owner,chart,proof,raw=pcall(AT.GetWaypointForTravelAdvice,zeppelinScope,playerMap)
        if not ok or not clean(selected) or not selected then return end
        if not clean(owner) then owner=nil end
        if not clean(chart) then chart=nil end
        target,stock=selected,clean(proof) and proof or nil
        directCardStock=clean(owner) and owner==nil and finite(chart) and chart==target.map
        literalStock=directCardStock and clean(raw) and sameTravelPoint(raw,target) or nil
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
    return origin,target,stock,recovered,directCardStock,literalStock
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
-- The native dock chart can lag behind the already readable body
-- across a continental transfer. This is only a veto for the stale
-- stock travel prompt, not proof of arrival, walking or the next leg.
local function staleNativeDepartureChart(origin,target)
    local maps=C_Map
    local _,build=call(GetBuildInfo)
    if not clean(maps) or type(maps)~="table" or (build~="71139" and build~="71309" and build~="71346")
        or call(maps.GetBestMapForUnit,"player")~=origin.map then return false end
    local physical=UnitPosition
    local x,y,z,world=call(physical,"player")
    if not (finite(x) and finite(y) and finite(z) and (x~=0 or y~=0) and (world==0 or world==1)) then return false end
    local projected,vector=call(maps.GetWorldPosFromMapPos,origin.map,call(CreateVector2D,origin.x,origin.y))
    if not ((projected==0 or projected==1) and projected~=world and vector) then return false end
    local a,b=call(vector.GetXY,vector)
    if not (finite(a) and finite(b) and (a~=0 or b~=0)
        and call(maps.HasUserWaypoint)==true) then return false end
    if type(AT.GetSelectedUserWaypoint)~="function" then return false end
    local ok,selected,foreign,chart=pcall(AT.GetSelectedUserWaypoint)
    return ok and clean(foreign) and sameTravelPoint(selected,target) and foreign==nil and finite(chart) and chart==target.map
        and sameTravelPoint(call(AT.GetNativeUserWaypoint),target) and rawequal(C_Map,maps)
        and rawequal(physical,UnitPosition) and call(maps.GetBestMapForUnit,"player")==origin.map
end

local function flightInstruction(status,quest,kind,snapshot,origin,target,stock,recovered,freshCardChoice,directStock)
    if call(AT.IsTransitPopupOwned)==true then return end
    if status=="position_conflict" or suspendPinnedTravelAdvice(kind) or (not AT.GetFlightRouteAdvice and not AT.GetPinnedFerryRouteAdvice) or (AT.db and AT.db.showQuestFlightAdvice==false)
        or status=="interior" or status=="hostile_settlement" then return end
    if not origin or not target then
        local ownerHint
        origin,target,stock,recovered,ownerHint,directStock=AT.GetTravelAdvicePoints(quest,kind,snapshot,optionStatus(status) and crossingOriginKey)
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
    if kind=="waypoint" and (staleNativeDepartureChart(origin,target)
        or optionStatus(status) and call(AT.HasStaleGroundedLocalFerryDeparture,origin,target)==true) then
        lastFlight=nil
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
    if not (capital or island or scopedZone or zephras or freshCardChoice) and current and not current.stockZone and not current.namedCrossing and not current.liveFlight and rawequal(current.character,character) and current.side==side and current.race==race and current.build==build
        and current.quest==quest and current.kind==kind and current.map==playerMap
        and current.ferryDeparture==ferryDeparture and current.status==status and current.goalMap==target.map and current.x==target.x and current.y==target.y
        and now>=current.at and now-current.at<.8 then
        -- Keep sharing the cached lookup unless the player crossed the
        -- verified ferry's approach/boarding threshold on the same chart.
        if current.mode~="lift_board" and current.mode~="lift_approach"
            and (current.mode~="lift_option" or current.originX==origin.x and current.originY==origin.y)
            and (not current.dock or call(AT.IsAtFerryAdviceDock,origin,current.dock)==current.atDock) then
            return current.text,current.ferry,current.mode,current.cardChoice,directStock and not (stock or recovered) and current.directLeg or nil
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
        if kind=="waypoint" and clean(advice.stage) and (advice.stage=="ferry_transfer_option"
            or advice.stage=="crossing_option" or advice.stage=="island_ferry_option") then lastFlight.cardChoice=advice end
        -- A live, named port choice must not survive losing current
        -- manual pin ownership or outdoor/floor authorization.
        lastFlight.namedCrossing=advice.stage=="named_crossing_option" or advice.stage=="menethil_through_inland_option"
        lastFlight.liveFlight=clean(advice.stage)
            and (advice.stage=="choose_flight" or advice.stage=="confirm_flight")
        lastFlight.mode=clean(advice.mode) and advice.mode or nil
        lastFlight.ferry=lastFlight.mode=="ferry"
        if (lastFlight.ferry or lastFlight.mode=="zeppelin" or lastFlight.mode=="skycutter") and clean(advice.board) and type(advice.board)=="table"
            and advice.board.map==origin.map and fraction(advice.board.x,advice.board.y) then
            lastFlight.dock=advice.board
            lastFlight.atDock=call(AT.IsAtFerryAdviceDock,origin,advice.board)
        end
        if kind=="waypoint" and directStock and not (stock or recovered)
            and clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
            and clean(MapWiseAPI) and MapWiseAPI==nil
            and (lastFlight.mode=="ferry" or lastFlight.mode=="zeppelin") and clean(advice.stage) and advice.stage==nil
            and clean(advice.board) and type(advice.board)=="table" and advice.board.map==origin.map
            and fraction(advice.board.x,advice.board.y) and clean(advice.land) and type(advice.land)=="table"
            and advice.land.map==target.map and fraction(advice.land.x,advice.land.y)
            and math.abs(advice.land.x-target.x)<=.002 and math.abs(advice.land.y-target.y)<=.002 then
            lastFlight.directLeg={origin=origin.map,goal=target,board=advice.board,land=advice.land,
                mode=lastFlight.mode,text=lastFlight.text,side=side,build=build}
        end
        return lastFlight.text,lastFlight.ferry,lastFlight.mode,lastFlight.cardChoice,lastFlight.directLeg
    end
end

-- The on-screen pin card and visible map share one bounded advice lookup.
function AT.GetPinnedTravelCardInstruction(status,quest,origin,target)
    local text,isFerry,mode=flightInstruction(status,quest,"waypoint",nil,origin,target)
    return text,isFerry,mode
end
-- The card's key/dismiss check is read-only with respect to native input.
-- Do not expose a token-taking renderer API for other callers or frames.
function AT.GetPinnedTravelCardDecision(status,quest,allowGoal,choiceSink,fresh,legendSink)
    local origin,goal,stock,recovered,directCardStock,literalStock=AT.GetTravelAdvicePoints(quest,"waypoint",nil,optionStatus(status) and crossingOriginKey)
    if call(allowGoal,goal)~=true or not origin then return end
    local text,isFerry,mode,choice,leg=flightInstruction(status,quest,"waypoint",nil,origin,goal,stock,recovered,fresh,literalStock)
    if leg then call(legendSink,leg) end
    if choiceSink and directCardStock and not (stock or recovered) and clean(choice) and type(choice)=="table" then
        call(choiceSink,origin,goal,choice)
    end
    return text,isFerry,mode,stock and stock.native
end
-- A controller map can show an independently verified travel option
-- even when there is no continuous walking route to paint. Use viewport
-- rather than the moving/zoomed world canvas, and never place a route.
function AT.HideOpenMapCrossingNotice()
    if crossingNoticeViewport and rawequal(canvas,crossingNoticeViewport) then
        suspendWorldProjection("OpenMap travel notice dismissed")
    end
    crossingNoticeViewport=nil
end

local function renderControllerCrossing(map,status,quest,snapshot)
    if call(AT.IsTransitPopupOwned)==true then AT.HideOpenMapCrossingNotice();return true end
    local liftStaging,zeppelinStaging=status=="lift_staging",status=="zeppelin_staging"
    if quest~=-1 or not (liftStaging or zeppelinStaging or optionStatus(status)) or not controllerWalkPhase()
        or call(InCombatLockdown)~=false then return false end
    local pad=controllerSurface(map)
    local maps,settings,character=C_Map,AT.db,AT.char
    local selectPin,readRaw,readAdvice,crossings=AT.GetSelectedUserWaypoint,AT.GetNativeUserWaypoint,
        AT.GetTravelAdvicePoints,AT.GetOverseasPinCrossings
    if not (pad and settings and settings.enabled~=false and settings.showQuestRoute~=false
        and settings.showQuestFlightAdvice~=false and character) then return false end
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    if (build~="71139" and build~="71309" and build~="71346") or (side~="Alliance" and side~="Horde") then return false end
    local goal,openOwner,rawChart=call(selectPin)
    if not (clean(goal) and type(goal)=="table" and finite(goal.map) and fraction(goal.x,goal.y)
        and controllerPinOwner(goal,openOwner,rawChart)) then return false end
    local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
    local raw=finite(rawChart) and call(readRaw) or nil
    local aliasWorld=raw and not sameTravelPoint(raw,goal) and overviewWorld[rawChart]
    if not finite(epoch) or finite(rawChart) and not (owner and raw and (sameTravelPoint(raw,goal) or aliasWorld~=nil and aliasWorld~=false)) then
        return false
    end
    local read,show,resolve=pad.module.WaypointPoint,pad.api.Showing,OpenMap.GetModule
    local get,has,best,pose,forward,inverse=maps.GetUserWaypoint,maps.HasUserWaypoint,maps.GetBestMapForUnit,
        maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
    local body,ground,vector=UnitPosition,AT.IsRecoveredWaypointOriginGround,CreateVector2D
    local scoped,hit,info,city,cell=maps.GetUserWaypointPositionForMap,maps.GetMapInfoAtPosition,maps.GetMapInfo,
        maps.IsCityMap,AT.IsBundledRawStockWaypointCell
    local alias=aliasWorld==0 or aliasWorld==1
    local islandChart=AT.IsTeldrassilTravelChart
    local initialX,initialY
    local function overviewSame()
        if not alias then return true end
        -- Only an already resolved, native continent placement can show
        -- the existing option for its exact ordinary Zone. Stock absence
        -- on the competing provider, a fresh child projection and a
        -- positive independent native hit are not interchangeable.
        local function typed(row,id,kind,parent)
            if not (clean(row) and type(row)=="table") then return false end
            local m,t,p=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
            return finite(m) and m==id and finite(t) and t==kind and finite(p) and p==parent
        end
        local function apiSame()
            return rawequal(info,maps.GetMapInfo) and rawequal(hit,maps.GetMapInfoAtPosition)
                and rawequal(scoped,maps.GetUserWaypointPositionForMap) and rawequal(city,maps.IsCityMap)
                and rawequal(cell,AT.IsBundledRawStockWaypointCell) and rawequal(read,pad.module.WaypointPoint)
        end
        local types=Enum and Enum.UIMapType
        local zone,continent=types and types.Zone or 3,types and types.Continent or 2
        local island=call(islandChart,goal.map)
        if raw.map~=rawChart or not apiSame() or type(read)~="function" or not clean(read)
            or not rawequal(islandChart,AT.IsTeldrassilTravelChart)
            or not (island==false or island==true and goal.map==1438 and side=="Alliance")
            or call(city,goal.map)~=false
            or not typed(call(info,rawChart),rawChart,continent,947)
            or not typed(call(info,goal.map),goal.map,zone,rawChart)
            or not typed(call(hit,rawChart,raw.x,raw.y),goal.map,zone,rawChart) then return false end
        local ok,a,b,c,o=pcall(read)
        if call(AT.IsNoncompetingOpenMapNativePin,ok,a,b,c,o,raw)~=true then return false end
        local world,v=call(forward,rawChart,call(vector,raw.x,raw.y))
        local x,y=travelXY(v)
        if not finite(world) or world~=aliasWorld or not finite(x) or not finite(y)
            or initialX and (initialX-x)^2+(initialY-y)^2>1e-10 then return false end
        local parent,p=call(inverse,world,v,rawChart)
        local u,k=travelXY(p)
        if not (finite(parent) and parent==rawChart and fraction(u,k)
            and math.abs(u-raw.x)<=1e-7 and math.abs(k-raw.y)<=1e-7) then return false end
        local child,r=call(inverse,world,v,goal.map)
        local U,V=travelXY(r)
        local sa,sb=travelXY(call(scoped,goal.map))
        if not (finite(child) and child==goal.map and fraction(U,V) and fraction(sa,sb)
            and math.abs(U-goal.x)<=1e-7 and math.abs(V-goal.y)<=1e-7
            and math.abs(sa-goal.x)<=1e-7 and math.abs(sb-goal.y)<=1e-7) then return false end
        local other,otherPoint=call(forward,goal.map,call(vector,sa,sb))
        local X,Y=travelXY(otherPoint)
        if not (finite(other) and other==world and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=.02^2
            and call(cell,goal,world,x,y)==true and apiSame()) then return false end
        initialX,initialY=initialX or x,initialY or y
        return true
    end
    if not overviewSame() then return false end
    local w,h=call(pad.host.GetWidth,pad.host),call(pad.host.GetHeight,pad.host)
    if not finite(w) or not finite(h) then return false end
    local bounds={controllerBounds(pad,w,h)}
    if not bounds[1] or bounds[3]<320 or bounds[4]<100 then return false end
    local function sameScene()
        local q,kind=call(AT.GetWalkingNavigationID)
        local _,stamp=call(GetBuildInfo)
        return rawequal(AT.char,character) and rawequal(AT.db,settings)
            and settings.enabled~=false and settings.showQuestRoute~=false and settings.showQuestFlightAdvice~=false
            and rawequal(maps,C_Map) and rawequal(get,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(pose,maps.GetPlayerMapPosition)
            and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(inverse,maps.GetMapPosFromWorldPos)
            and rawequal(selectPin,AT.GetSelectedUserWaypoint) and rawequal(readRaw,AT.GetNativeUserWaypoint)
            and rawequal(readAdvice,AT.GetTravelAdvicePoints) and rawequal(crossings,AT.GetOverseasPinCrossings)
            and rawequal(body,UnitPosition) and rawequal(ground,AT.IsRecoveredWaypointOriginGround) and rawequal(vector,CreateVector2D)
            and rawequal(read,pad.module.WaypointPoint) and rawequal(show,pad.api.Showing)
            and OpenMap and rawequal(resolve,OpenMap.GetModule) and rawequal(map,WorldMapFrame)
            and finite(q) and q==quest and kind=="waypoint" and stamp==build and call(UnitFactionGroup,"player")==side
            and controllerWalkPhase() and call(InCombatLockdown)==false
            and call(AT.IsPinnedTravelNoticeDismissed,goal)==false
    end
    local function samePin()
        local g,o,r=call(selectPin)
        local n,e=call(AT.GetSignedOverviewPinEpoch)
        return sameTravelPoint(g,goal) and rawequal(o,openOwner) and r==rawChart
            and rawequal(n,owner) and e==epoch and controllerPinOwner(g,o,r)
            and (not raw or sameTravelPoint(raw,call(readRaw)))
    end
    if not sameScene() then return false end
    local origin,target,stock,recovered=call(readAdvice,quest,"waypoint",nil,crossingOriginKey)
    if not sameScene() then return false end
    if not sameTravelPoint(goal,target) or not origin then return false end
    local sw,s=call(forward,origin.map,call(vector,origin.x,origin.y))
    local gw=call(forward,target.map,call(vector,target.x,target.y))
    local X,Y=travelXY(s)
    local startX,startY,startZ,startWorld=call(body,"player")
    local islandOrigin,goalIsland=call(islandChart,origin.map),call(islandChart,goal.map)
    -- A regular stock continent pin with a freshly proven child may
    -- display the existing two-boat choice, not a continuation line.
    local islandOverview=alias and side=="Alliance" and gw==aliasWorld
        and (sw==1 and gw==0 and origin.map==1438 and islandOrigin==true and goalIsland==false
            or sw==0 and gw==1 and goal.map==1438 and goalIsland==true and islandOrigin==false)
    if alias and (stock or recovered or sw==gw or not islandOverview and (islandOrigin~=false or goalIsland~=false)
        or call(maps.IsCityMap,origin.map)~=false) then return false end
    local sameIslandCrossing=sw==1 and gw==1 and side=="Alliance"
        and (islandOrigin==true)~=(goalIsland==true)
    -- Mainland Feralas and Feathermoon are different verified dry
    -- components of one chart. Neither point proves a pier walk.
    local canonical,opposite,dry=AT.GetFeathermoonCanonicalPinOption,AT.GetFeathermoonFerryOption,AT.GetFeathermoonDryShore
    local suspension=AT.GetWalkingTravelSuspension
    -- The direct path 301 towers and the first path 11167 ferry leg
    -- are on the same continent. Mirror the existing card only for
    -- these exact local stop pairs, never a remote or inferred board.
    local southshoreThrough=side=="Alliance" and origin.map==1424 and goal.map==1437
    local localMode=sw==0 and gw==0 and not alias and not stock and not recovered
        and (status=="unreachable" or status=="offmesh" or status=="provider_missing")
        and (side=="Horde" and (origin.map==1434 and goal.map==1420 or origin.map==1420 and goal.map==1434)
            and "zeppelin" or side=="Alliance" and (origin.map==1437 and goal.map==1424 or southshoreThrough) and "ferry")
    local recoveredLocal=sw==0 and gw==0 and not alias and not stock and recovered
        and not (liftStaging or zeppelinStaging) and optionStatus(status)
    -- The existing Freewind walk has ended on its signed approach,
    -- not at the pin or on a moving lift.
    local lift=liftStaging and build=="71346" and side=="Horde" and sw==1 and gw==1
        and origin.map==1441 and goal.map==1441 and not alias and not stock and not recovered
    if liftStaging and not lift then return false end
    -- Only the existing, separately authenticated dry end of a
    -- directed path 285/301/302 approach. Never show a boarding line.
    local towerWitness,towerStation,towerMaster,towerNative285
    if zeppelinStaging then
        if side~="Horde" or alias or stock or recovered then return false end
        if origin.map==1434 and goal.map==1411 and sw==0 and gw==1 then
            towerNative285=raw~=nil
            if not towerNative285 then towerStation=false end
            towerWitness=towerNative285 and AT.GetGromgolStagePinWitness or AT.GetGromgolOrgrimmarDirectStageWitness
        elseif sw==0 and gw==0 and (origin.map==1434 and goal.map==1420 or origin.map==1420 and goal.map==1434) then
            towerWitness=AT.GetGromgolUndercityStageWitness
            towerStation=goal.map==1420 and "Undercity" or "Grom'gol"
        elseif origin.map==1411 and goal.map==1420 and sw==1 and gw==0
            or origin.map==1420 and goal.map==1411 and sw==0 and gw==1 then
            towerWitness=AT.GetOrgrimmarUndercityStageWitness
            towerStation,towerMaster=goal.map==1420 and "Undercity" or "Orgrimmar",goal.map==1420 and "Frezza" or "Zapetta"
        end
        if not clean(towerWitness) or type(towerWitness)~="function" then return false end
    end
    local skycutter=origin.map==2521 and sw==2991 and (gw==0 or gw==1)
        and not alias and not stock and not recovered
    local feralas=build=="71346" and side=="Alliance" and sw==1 and gw==1
        and origin.map==1444 and goal.map==1444 and not alias and not stock and not recovered
        and (status=="unreachable" or status=="offmesh" or status=="provider_missing")
    local skyOption,skyGround,exactFerry=AT.GetZephrasSkycutterOption,AT.IsZephrasSkycutterGround,AT.GetPinnedFerryRouteAdvice
    local function signedGround(x,y,z)
        if skycutter then
            return rawequal(skyGround,AT.IsZephrasSkycutterGround) and call(skyGround,origin,x,y,z)==true
        end
        return call(ground,origin,sw,x,y,z)==true
    end
    if not ((lift or zeppelinStaging or skycutter or (sw==0 or sw==1) and (gw==0 or gw==1) and (sw~=gw or sameIslandCrossing or feralas or localMode or recoveredLocal))
        and startWorld==sw and finite(X) and finite(Y) and finite(startX) and finite(startY) and finite(startZ)
        and (startX-X)^2+(startY-Y)^2<=.10^2 and call(best,"player")==origin.map
        and signedGround(startX,startY,startZ)) then return false end
    -- Keep the already verified manual Zephras departure visible on the
    -- controller. A journey quest, inferred chart or exact platform cue
    -- is not this option. Neither a route nor a boarding stage is added.
    local function skyOwns()
        if not (clean(read) and type(read)=="function"
            and rawequal(suspension,AT.GetWalkingTravelSuspension) and call(suspension)==nil) then return false end
        local ok,id,x,y,owns=pcall(read)
        if not (ok and clean(id) and clean(x) and clean(y) and clean(owns)) then return false end
        if raw then
            return sameTravelPoint(raw,goal) and rawChart==goal.map and owner~=nil and not openOwner
                and call(AT.IsNoncompetingOpenMapNativePin,ok,id,x,y,owns,raw)==true
        end
        return not owner and rawChart==nil and openOwner~=nil and id==goal.map
            and fraction(x,y) and x==goal.x and y==goal.y and owns==true
    end
    local function skyChoice()
        if not (clean(skyOption) and type(skyOption)=="function" and rawequal(skyOption,AT.GetZephrasSkycutterOption)
            and clean(exactFerry) and type(exactFerry)=="function" and rawequal(exactFerry,AT.GetPinnedFerryRouteAdvice)
            and skyOwns() and samePin() and sameScene()) then return end
        -- Honor a more specific instruction that already wins on stock.
        local readable,direct=pcall(exactFerry,origin,goal)
        if not readable or not clean(direct) or direct~=nil then return end
        local option=call(skyOption,origin,goal)
        if not (clean(option) and type(option)=="table" and clean(option.mode) and option.mode=="skycutter_option"
            and clean(option.stage) and option.stage=="verified_skycutter_option" and option.complete==false
            and clean(option.board) and type(option.board)=="table" and option.board.map==2521
            and fraction(option.board.x,option.board.y)
            and clean(option.land) and type(option.land)=="table"
            and option.land.map==(side=="Alliance" and 1416 or 1412) and fraction(option.land.x,option.land.y)
            and sameTravelPoint(option.goal,goal) and not option.eta and not option.waypoints and not option.transfer) then return end
        return option
    end
    local feralasChoice
    if feralas then feralasChoice=function()
        if not (rawequal(canonical,AT.GetFeathermoonCanonicalPinOption)
            and rawequal(opposite,AT.GetFeathermoonFerryOption) and rawequal(dry,AT.GetFeathermoonDryShore)
            and rawequal(info,maps.GetMapInfo) and rawequal(city,maps.IsCityMap)
            and type(read)=="function" and clean(read) and call(city,1444)==false
            and rawequal(suspension,AT.GetWalkingTravelSuspension) and call(suspension)==nil) then return end
        local t=Enum and Enum.UIMapType
        local meta=call(info,1444)
        if not (clean(meta) and type(meta)=="table") then return end
        local f,k,b=rawget(meta,"mapID"),rawget(meta,"mapType"),rawget(meta,"parentMapID")
        if not (finite(f) and f==1444 and finite(k) and k==(t and t.Zone or 3) and finite(b) and b==1414) then return end
        local ok,id,x,y,owns=pcall(read)
        if not (ok and clean(id) and clean(x) and clean(y) and clean(owns)) then return end
        if rawChart==1444 then
            if not (owner and not openOwner and sameTravelPoint(raw,goal)
                and call(AT.IsNoncompetingOpenMapNativePin,ok,id,x,y,owns,raw)==true) then return end
        elseif not (rawChart==nil and not owner and openOwner and id==1444 and fraction(x,y)
            and x==goal.x and y==goal.y and owns==true) then return end
        local source=call(dry,origin,true)
        if source~=5422 and source~=6651 then return end
        local function exact(p)
            local w,v=call(forward,1444,call(vector,p.x,p.y))
            if not finite(w) or w~=1 or not clean(v) or not v then return false end
            local id,r=call(inverse,w,v,1444)
            local u,k=travelXY(r)
            return finite(id) and id==1444 and fraction(u,k)
                and math.abs(u-p.x)<=1e-7 and math.abs(k-p.y)<=1e-7
        end
        if not exact(origin) or not exact(goal) then return end
        local option=rawChart and call(canonical,origin,goal,status)
        if not option and status~="provider_missing" then
            local shore=call(dry,goal,false)
            if source==5422 and shore==6651 or source==6651 and shore==5422 then
                option=call(opposite,origin,goal)
            end
        end
        if not (clean(option) and type(option)=="table" and clean(option.mode) and option.mode=="ferry_option"
            and clean(option.instruction) and type(option.instruction)=="string"
            and not option.eta and not option.waypoints and not option.complete) then return end
        -- An already preferred live taxi or a different current cue must
        -- not be overridden by this rendering-only branch.
        local text,_,mode=flightInstruction(status,quest,"waypoint",nil,origin,goal)
        if clean(text) and text==option.instruction and clean(mode) and mode=="ferry_option" then
            return option
        end
    end
    end
    local function localChoice()
        if not (localMode and type(exactFerry)=="function" and rawequal(exactFerry,AT.GetPinnedFerryRouteAdvice)
            and rawequal(info,maps.GetMapInfo) and rawequal(city,maps.IsCityMap)
            and skyOwns() and samePin() and sameScene()) then return end
        local function typed(id,root,kind)
            local row=call(info,id)
            return clean(row) and type(row)=="table" and finite(rawget(row,"mapID")) and rawget(row,"mapID")==id
                and finite(rawget(row,"mapType")) and rawget(row,"mapType")== (kind or Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
                and finite(rawget(row,"parentMapID")) and rawget(row,"parentMapID")== (root or 1415) and call(city,id)==false
        end
        local function exact(point,expected,area)
            if not (clean(point) and type(point)=="table" and finite(point.map) and point.map==expected
                and fraction(point.x,point.y) and (point.x~=0 or point.y~=0)) then return end
            local w,v=call(forward,expected,call(vector,point.x,point.y))
            local x,y=travelXY(v)
            if not finite(w) or w~=(area or 0) or not finite(x) or not finite(y) then return end
            local id,p=call(inverse,w,v,expected)
            local u,k=travelXY(p)
            if finite(id) and id==expected and fraction(u,k)
                and math.abs(u-point.x)<=1e-7 and math.abs(k-point.y)<=1e-7 then return x,y end
        end
        if not typed(origin.map) or not typed(goal.map) or not exact(origin,origin.map) then return end
        local a,b=exact(goal,goal.map)
        if not a then return end
        local choice=call(exactFerry,origin,goal)
        if not (clean(choice) and type(choice)=="table" and clean(choice.mode) and choice.mode==localMode
            and clean(choice.instruction) and type(choice.instruction)=="string" and #choice.instruction>0
            and not choice.eta and not choice.waypoints and not choice.complete and not choice.transfer
            and clean(choice.via) and exact(choice.board,origin.map)) then return end
        local x,y=exact(choice.land,goal.map)
        if not x or (a-x)^2+(b-y)^2>.10^2 then return end
        if southshoreThrough then
            -- All three stops are the one authored directed circuit.
            -- Nothing here proves a footpath, boarding or arrival.
            local types=Enum and Enum.UIMapType
            local continent=types and types.Continent or 2
            local ix,iy=exact(choice.via,1439,1)
            local bx,by=exact(choice.board,1424)
            if not (ix and bx and typed(1439,1414) and typed(1414,947,continent) and typed(1415,947,continent)
                and (ix-6406.2)^2+(iy-823.1)^2<=.10^2 and (bx+1102.6)^2+(by+554.7)^2<=.10^2
                and (x+3709.5)^2+(y+575.1)^2<=.10^2) then return end
        elseif choice.via~=nil then return end
        local message,_,mode=flightInstruction(status,quest,"waypoint",nil,origin,target)
        if clean(message) and message==choice.instruction and clean(mode) and mode==localMode
            and sameScene() and skyOwns() and samePin() then return choice end
    end
    local getLift,walkStage=AT.GetFreewindLiftPinAdvice,AT.GetFreewindWalkStageAt
    local function liftChoice()
        if not (lift and type(getLift)=="function" and type(walkStage)=="function"
            and rawequal(getLift,AT.GetFreewindLiftPinAdvice) and rawequal(walkStage,AT.GetFreewindWalkStageAt)
            and rawequal(info,maps.GetMapInfo) and rawequal(city,maps.IsCityMap)
            and skyOwns() and samePin() and sameScene() and call(city,1441)==false) then return end
        local kinds=Enum and Enum.UIMapType
        local function typed(map,kind,parent)
            local row=call(info,map)
            return clean(row) and type(row)=="table" and finite(rawget(row,"mapID")) and rawget(row,"mapID")==map
                and finite(rawget(row,"mapType")) and rawget(row,"mapType")==kind
                and finite(rawget(row,"parentMapID")) and rawget(row,"parentMapID")==parent
        end
        if not typed(1441,kinds and kinds.Zone or 3,1414)
            or not typed(1414,kinds and kinds.Continent or 2,947) then return end
        -- lift_staging returns a direction only if the packed walk
        -- stage independently proves this floor and this pin now.
        local advice=call(getLift,origin,goal,status)
        if clean(advice) and type(advice)=="table" and clean(advice.mode) and advice.mode=="lift_approach"
            and clean(advice.instruction) and type(advice.instruction)=="string"
            and not advice.board and not advice.land and not advice.eta and not advice.waypoints
            and not advice.transfer and not advice.complete then return advice end
    end
    local atTower=AT.IsAtGromgolWalkStage
    local function towerChoice()
        local stop=clean(snapshot) and type(snapshot)=="table" and snapshot.zeppelinStop
        if not (zeppelinStaging and clean(stop) and type(stop)=="table"
            and rawequal(stop.maps,maps) and rawequal(stop.character,character) and rawequal(stop.settings,settings)
            and clean(snapshot.path) and type(snapshot.path)=="table" and rawequal(stop.path,snapshot.path)
            and clean(stop.approach) and type(stop.approach)=="table" and rawequal(stop.approach,snapshot.path.gromgolApproach)
            and stop.source==origin.map and sameTravelPoint(stop.goal,goal) and finite(stop.epoch) and stop.epoch==epoch
            and rawequal(stop.nativeOwner,owner) and rawequal(stop.openOwner,openOwner) and stop.rawChart==rawChart
            and call(AT.DoesPublishedWaypointMatch,snapshot.path,openOwner,rawChart)==true)
            or not rawequal(atTower,AT.IsAtGromgolWalkStage)
            or not rawequal(info,maps.GetMapInfo) or not rawequal(city,maps.IsCityMap)
            or not skyOwns() or not samePin() or not sameScene() then return end
        local witness
        if towerNative285 then
            if not rawequal(towerWitness,AT.GetGromgolStagePinWitness) then return end
            witness=call(towerWitness,goal,origin,false)
        else
            local verify=origin.map==1434 and goal.map==1411 and AT.GetGromgolOrgrimmarDirectStageWitness
                or sw==0 and gw==0 and AT.GetGromgolUndercityStageWitness or AT.GetOrgrimmarUndercityStageWitness
            if not rawequal(towerWitness,verify) then return end
            witness=call(towerWitness,origin,goal)
        end
        if not (sameTravelPoint(witness,goal) and (not openOwner and witness.stageOpenOwner==nil
            or openOwner and rawequal(witness.stageOpenOwner,openOwner) and witness.stageOpenEpoch==epoch)) then return end
        local reached,station,master=call(atTower,origin,goal)
        if reached~=true or station~=towerStation or master~=towerMaster then return end
        local text,_,mode=flightInstruction(status,quest,"waypoint",nil,origin,goal)
        if clean(text) and type(text)=="string" and clean(mode) and mode=="zeppelin_option"
            and sameScene() and samePin() and skyOwns() then return {instruction=text,mode=mode} end
    end
    local options=not (lift or zeppelinStaging or feralas or skycutter or localMode) and ferryChoices(origin,target,stock,recovered)
    local first=lift and liftChoice() or zeppelinStaging and towerChoice() or skycutter and skyChoice() or feralas and feralasChoice() or localMode and localChoice()
        or clean(options) and type(options)=="table" and rawget(options,1)
    local readCard=AT.GetPinnedTravelCardInstruction
    local function islandOption(v)
        return clean(v) and type(v)=="table" and clean(v.board) and type(v.board)=="table"
            and clean(v.land) and type(v.land)=="table"
            and v.stage=="island_ferry_option" and v.mode=="ferry_option"
            and finite(v.board.map) and v.board.map==(islandOrigin==true and 1438 or 1439)
            and finite(v.land.map) and v.land.map==(islandOrigin==true and 1439 or 1438)
            and v.transfer==nil and v.via==nil
    end
    if not (clean(first) and type(first)=="table" and clean(first.instruction)
        and type(first.instruction)=="string" and #first.instruction>0
        and #first.instruction<=510 and not first.instruction:find("[%c|]")
        and (lift or zeppelinStaging or skycutter or feralas or localMode or first.complete==false and (first.mode=="ferry_option" or first.mode=="zeppelin_option")
            and (sameIslandCrossing and islandOption(first) or not sameIslandCrossing
                and (first.stage=="crossing_option" or first.stage=="ferry_transfer_option" or first.stage=="named_crossing_option"
                    or first.stage=="menethil_through_inland_option" and first.menethilThrough==true
                    or recoveredLocal and first.stage=="recovered_local_vessel"))
            and sameTravelPoint(first.goal,goal) and first.board and first.land and not first.eta and not first.waypoints)) then return false end
    local function islandTransferKey(v)
        if not (clean(v) and type(v)=="table" and v.stage=="ferry_transfer_option" and v.mode=="ferry_option"
            and v.complete==false and not v.eta and not v.waypoints and sameTravelPoint(v.goal,goal)
            and clean(v.id) and type(v.id)=="string" and #v.id>0 and #v.id<=200
            and clean(v.instruction) and type(v.instruction)=="string" and #v.instruction>0
            and #v.instruction<=510 and not v.instruction:find("[%c|]")) then return end
        local transfer=v.transfer
        if not (clean(transfer) and type(transfer)=="table" and not transfer.eta and not transfer.waypoints) then return end
        local function eastern(map) return map==1424 or map==1437 or map==1453 end
        local function stop(p,map,east)
            if not (clean(p) and type(p)=="table" and finite(p.map)
                and (map and p.map==map or east and eastern(p.map)) and fraction(p.x,p.y)
                and (p.x~=0 or p.y~=0) and clean(p.name) and type(p.name)=="string" and #p.name>0
                and #p.name<=90 and not p.name:find("[%c|]")) then return end
            return ("%d:%.17g:%.17g:%s"):format(p.map,p.x,p.y,p.name)
        end
        local function via(p)
            if clean(p) and p==nil then return "-" end
            return stop(p,nil,true)
        end
        local outbound=islandOrigin==true
        local board=outbound and stop(v.board,1438) or not outbound and stop(v.board,nil,true)
        local land=stop(v.land,1439)
        local board2=stop(transfer.board,1439)
        local land2=outbound and stop(transfer.land,nil,true) or not outbound and stop(transfer.land,1438)
        if not (board and land and board2 and land2 and not sameTravelPoint(v.land,transfer.board)) then return end
        if outbound and (not clean(v.via) or v.via~=nil)
            or not outbound and (not clean(transfer.via) or transfer.via~=nil) then return end
        local v1,v2=via(v.via),via(transfer.via)
        if not v1 or not v2 then return end
        return table.concat({v.id,board,land,board2,land2,v1,v2,v.instruction},"\031")
    end
    local transferKey=islandOverview and islandTransferKey(first)
    if islandOverview and not transferKey then return false end
    local function islandStillCurrent()
        if not sameIslandCrossing then return true end
        -- Do not tell the player to board when the actual route card
        -- instead prefers its existing learned taxi or exact local cue.
        -- For the known ferry verify its current directed stops again;
        -- layout does not grant a stale instruction or prove arrival.
        if not rawequal(islandChart,AT.IsTeldrassilTravelChart)
            or not rawequal(readCard,AT.GetPinnedTravelCardInstruction) then return false end
        local text,_,mode=call(readCard,status,quest,origin,target)
        if not clean(text) or text~=first.instruction or not clean(mode) or mode~="ferry_option" then return false end
        local choices=ferryChoices(origin,target,stock,recovered)
        local v=clean(choices) and type(choices)=="table" and rawget(choices,1)
        return islandOption(v) and v.complete==false and sameTravelPoint(v.goal,goal)
            and sameTravelPoint(v.board,first.board) and sameTravelPoint(v.land,first.land)
            and v.instruction==first.instruction and not v.eta and not v.waypoints
    end
    local function overviewOptionStillCurrent()
        if not alias then return true end
        local options=ferryChoices(origin,target,nil,nil)
        local next=clean(options) and type(options)=="table" and rawget(options,1)
        if islandOverview then
            -- Recheck both quays, the ordered transfer and the same
            -- stock card wording after patient projection/layout reads.
            if not (rawequal(readCard,AT.GetPinnedTravelCardInstruction)
                and rawequal(islandChart,AT.IsTeldrassilTravelChart)
                and islandTransferKey(next)==transferKey) then return false end
            local message,_,mode=call(readCard,status,quest,origin,target)
            return clean(message) and message==first.instruction and mode=="ferry_option"
        end
        return clean(next) and type(next)=="table" and next.complete==false and not next.eta and not next.waypoints
            and next.stage==first.stage and next.mode==first.mode and next.instruction==first.instruction
            and sameTravelPoint(next.goal,goal) and sameTravelPoint(next.board,first.board) and sameTravelPoint(next.land,first.land)
            and not next.transfer and not first.transfer
            and (not next.via and not first.via or sameTravelPoint(next.via,first.via))
    end
    local function current(confirmOption)
        local latest=controllerSurface(map)
        if not sameControllerBasis(pad,latest) or latest.u~=pad.u or latest.v~=pad.v
            or latest.zoom~=pad.zoom or latest.top~=pad.top then return false end
        if zeppelinStaging and (call(latest.host.GetWidth,latest.host)~=w
            or call(latest.host.GetHeight,latest.host)~=h) then return false end
        local box={controllerBounds(latest,w,h)}
        for i=1,8 do if box[i]~=bounds[i] then return false end end
        if not samePin() or not sameScene() or call(best,"player")~=origin.map then return false end
        local a,b,c,d=call(body,"player")
        if not (finite(a) and finite(b) and finite(c) and d==startWorld
            and (a-startX)^2+(b-startY)^2<=.10^2 and math.abs(c-startZ)<=.20
            and signedGround(a,b,c)) then return false end
        local ok,q=pcall(pose,origin.map,"player")
        if not ok or not clean(q) then return false end
        local u,v=travelXY(q)
        if (not fraction(u,v) or (u==0 and v==0)) then
            if not recovered or not (q==nil or u==0 and v==0) then return false end
        elseif math.abs(u-origin.x)>1e-7 or math.abs(v-origin.y)>1e-7 then return false end
        if confirmOption then
            if lift then
                local fresh=liftChoice()
                return fresh~=nil and fresh.instruction==first.instruction
                    and current(false) and skyOwns() and samePin()
            elseif zeppelinStaging then
                local fresh=towerChoice()
                return fresh~=nil and fresh.instruction==first.instruction
                    and current(false) and skyOwns() and samePin()
            elseif skycutter then
                local fresh=skyChoice()
                return fresh~=nil and fresh.instruction==first.instruction
                    and sameTravelPoint(fresh.board,first.board) and sameTravelPoint(fresh.land,first.land)
                    and current(false) and skyOwns() and samePin()
            elseif feralas then
                local fresh=feralasChoice()
                return fresh~=nil and fresh.instruction==first.instruction and fresh.stage==first.stage and current(false)
            elseif localMode then
                local fresh=localChoice()
                return fresh~=nil and fresh.instruction==first.instruction
                    and sameTravelPoint(fresh.board,first.board) and sameTravelPoint(fresh.land,first.land)
                    and (not southshoreThrough or sameTravelPoint(fresh.via,first.via))
                    and current(false) and skyOwns() and samePin()
            elseif recoveredLocal then
                local again=ferryChoices(origin,target,nil,recovered)
                local v=clean(again) and type(again)=="table" and rawget(again,1)
                return first.stage=="recovered_local_vessel" and clean(v) and type(v)=="table"
                    and v.stage==first.stage and v.id==first.id and v.mode==first.mode and v.instruction==first.instruction
                    and v.complete==false and not v.eta and not v.waypoints and not v.transfer
                    and sameTravelPoint(v.goal,goal) and sameTravelPoint(v.board,first.board)
                    and sameTravelPoint(v.land,first.land)
                    and (v.via==nil and first.via==nil or sameTravelPoint(v.via,first.via))
                    and current(false) and skyOwns() and samePin()
            elseif first.menethilThrough==true then
                local again=ferryChoices(origin,target,stock,recovered)
                local v=clean(again) and type(again)=="table" and rawget(again,1)
                return clean(v) and type(v)=="table" and v.menethilThrough==true and v.stage==first.stage
                    and (v.stage~="menethil_through_inland_option" or not v.transfer)
                    and clean(v.mode) and v.mode=="ferry_option" and v.complete==false and not v.eta and not v.waypoints
                    and sameTravelPoint(v.board,first.board) and sameTravelPoint(v.via,first.via)
                    and sameTravelPoint(v.land,first.land) and sameTravelPoint(v.goal,goal)
                    and v.instruction==first.instruction and current(false)
            elseif not (islandStillCurrent() and overviewOptionStillCurrent() and overviewSame()) then return false
            elseif islandOverview and not current(false) then return false end
        end
        return samePin() and sameScene()
    end
    if not current() or not setup(pad.port) then return false end
    crossingNoticeViewport=pad.port
    -- An existing walk must not reappear behind a transfer-stage cue.
    if lift or zeppelinStaging then AT.HideWorldQuestRoute() else overlay:Hide() end
    stockChartInk.resetCaption()
    legend:ClearAllPoints()
    legend:SetPoint("TOPLEFT",pad.port,"TOPLEFT",14,-17)
    legend:SetPoint("TOPRIGHT",pad.port,"TOPRIGHT",-14,-17)
    legend:SetJustifyH("CENTER")
    legend:SetWordWrap(true)
    legend:SetTextColor(.62,.88,1)
    local message=first.instruction
    if localMode then
        if southshoreThrough then message=message:gsub("%.$","") end
        message=message..". Walking and boarding paths are unverified."
    end
    legend:SetText(message)
    overlay:SetFrameLevel(math.max(pad.top+2,(call(pad.port.GetFrameLevel,pad.port) or 0)+15))
    if not current(true) then return false end
    worldRouteDisplay="travel advice only (OpenMap controller)"
    if AT.RoutePhysicalPending then return false end
    overlay:Show()
    return true
end

-- A tracked Skyborne hand-in owns two directed, previously verified
-- voyages. Keep that advice visible on the OpenMap controller without
-- letting a guessed floor, a stale focus or a port become a route target.
-- These three held quest trips already exist in Transit.lua. Display
-- only their current directed advice, never a route to the berth.
local powderfuseVoyages={[95144]={1446,2548,1,0},[95296]={2548,1446,0,1},[95472]={1446,2548,1,0}}
local function renderControllerQuestVoyage(map,status,quest,kind)
    local ferry=powderfuseVoyages[quest]
    local shipping=quest==95296
    if not ferry and quest~=94946 and quest~=95349 or not optionStatus(status)
        or kind~="turn-in" and kind~="hud" and kind~="nearby-turn-in" and not (shipping and kind=="selected")
        or not controllerWalkPhase() or call(InCombatLockdown)~=false then return false end
    local pad=controllerSurface(map)
    local maps,log,db,char=C_Map,C_QuestLog,AT.db,AT.char
    if not (pad and log and db and char and db.enabled~=false and db.showQuestRoute~=false
        and db.showQuestFlightAdvice~=false) then return false end
    local _,build=call(GetBuildInfo)
    if build~="71139" and build~="71309" and build~="71346" then return false end
    local side,race,zone,world,parent
    local from,fromWorld,fromParent,travelMode=2521,2991,947,"skycutter"
    if ferry then
        from,zone,fromWorld,world=ferry[1],ferry[2],ferry[3],ferry[4]
        fromParent,parent=fromWorld==0 and 1415 or 1414,world==0 and 1415 or 1414
        side,travelMode=call(UnitFactionGroup,"player"),"ferry"
        if not clean(side) or side~="Alliance" and side~="Horde" then return false end
    elseif quest==94946 then side,race,zone,world,parent="Alliance",95,1416,0,1415
    else side,race,zone,world,parent="Horde",96,1412,1,1414 end
    local openRead=pad.module.WaypointPoint
    local ready,held,nextPoint=log.ReadyForTurnIn,log.IsOnQuest,log.GetNextWaypoint
    local best,info,pose,fwd,inv=maps.GetBestMapForUnit,maps.GetMapInfo,maps.GetPlayerMapPosition,
        maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
    local has,native,body,ground,vector=maps.HasUserWaypoint,maps.GetUserWaypoint,
        UnitPosition,ferry and AT.IsRecoveredWaypointOriginGround or AT.IsZephrasSkycutterGround,CreateVector2D
    local nav,turn,read,advice=AT.GetWalkingNavigationID,AT.IsQuestTurnInNavigation,
        AT.GetTravelAdvicePoints,AT.GetFerryRouteAdvice
    local scoped,failed,disabled,poi=log.GetNextWaypointForMap,log.IsFailed,log.IsQuestDisabledForSession,log.GetQuestsOnMap
    local track,item=C_SuperTrack,C_Item
    local stockQuest=track and track.GetSuperTrackedQuestID
    local itemCount=item and item.GetItemCount
    local canonical=AT.GetFerryRouteAdviceGoal
    local function ferryPhase()
        if not (rawequal(canonical,AT.GetFerryRouteAdviceGoal) and rawequal(track,C_SuperTrack)
            and rawequal(stockQuest,track and track.GetSuperTrackedQuestID)
            and rawequal(scoped,log.GetNextWaypointForMap) and rawequal(failed,log.IsFailed)
            and rawequal(disabled,log.IsQuestDisabledForSession) and rawequal(poi,log.GetQuestsOnMap)
            and call(failed,quest)==false and call(disabled,quest)==false) then return false end
        local picked=call(stockQuest)
        if not finite(picked) or picked~=quest then return false end
        if shipping then
            -- Before customs there is no general ready-to-turn-in proof.
            -- Carry the original quest's actual stash, never a bank copy.
            local count=call(itemCount,268811,false,false,false)
            if not (rawequal(item,C_Item) and rawequal(itemCount,item and item.GetItemCount)
                and finite(count) and count>=1) then return false end
            local r=call(ready,quest)
            return clean(r) and (r==false or r==true and call(turn,quest)==true)
        end
        return call(ready,quest)==true and call(turn,quest)==true
    end
    local function current()
        if not (rawequal(maps,C_Map) and rawequal(log,C_QuestLog) and rawequal(db,AT.db) and rawequal(char,AT.char)
            and db.enabled~=false and db.showQuestRoute~=false and db.showQuestFlightAdvice~=false
            and rawequal(log.ReadyForTurnIn,ready) and rawequal(log.IsOnQuest,held)
            and rawequal(log.GetNextWaypoint,nextPoint)
            and rawequal(maps.GetBestMapForUnit,best) and rawequal(maps.GetMapInfo,info)
            and rawequal(maps.GetPlayerMapPosition,pose) and rawequal(maps.GetWorldPosFromMapPos,fwd)
            and rawequal(maps.GetMapPosFromWorldPos,inv) and rawequal(maps.HasUserWaypoint,has)
            and rawequal(maps.GetUserWaypoint,native) and rawequal(UnitPosition,body)
            and rawequal(ferry and AT.IsRecoveredWaypointOriginGround or AT.IsZephrasSkycutterGround,ground)
            and rawequal(CreateVector2D,vector)
            and rawequal(AT.GetWalkingNavigationID,nav) and rawequal(AT.IsQuestTurnInNavigation,turn)
            and rawequal(AT.GetTravelAdvicePoints,read) and rawequal(AT.GetFerryRouteAdvice,advice)
            and type(native)=="function" and type(openRead)=="function" and rawequal(openRead,pad.module.WaypointPoint)) then return false end
        local active,source=call(nav)
        local _,_,r=call(UnitRace,"player")
        local _,b=call(GetBuildInfo)
        if not (finite(active) and active==quest and clean(source) and source==kind
            and clean(b) and b==build and (ferry or finite(r) and r==race) and call(UnitFactionGroup,"player")==side
            and call(held,quest)==true and (ferry and ferryPhase()
                or not ferry and call(ready,quest)==true and call(turn,quest)==true)
            and call(best,"player")==from and controllerWalkPhase() and call(InCombatLockdown)==false
            and call(has)==false) then return false end
        local ok,p=pcall(native)
        if not ok or not clean(p) or p~=nil then return false end
        local good,m,x,y,owner=pcall(openRead)
        return good and clean(m) and m==nil and clean(x) and x==nil and clean(y) and y==nil
            and clean(owner) and (owner==nil or owner==false)
    end
    local function chart(id,ancestor)
        local row=call(info,id)
        return clean(row) and type(row)=="table" and finite(rawget(row,"mapID")) and rawget(row,"mapID")==id
            and finite(rawget(row,"mapType")) and rawget(row,"mapType")== (Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
            and finite(rawget(row,"parentMapID")) and rawget(row,"parentMapID")==ancestor
    end
    local function exactPoint(p,m,w)
        if not (clean(p) and type(p)=="table" and finite(p.map) and p.map==m and fraction(p.x,p.y)
            and (p.x~=0 or p.y~=0)) then return end
        local W,v=call(fwd,m,call(vector,p.x,p.y))
        if not finite(W) or W~=w then return end
        local a,b=travelXY(v)
        if not finite(a) or not finite(b) or (a==0 and b==0) then return end
        local id,q=call(inv,W,v,m)
        local x,y=travelXY(q)
        if finite(id) and id==m and fraction(x,y) and math.abs(x-p.x)<=1e-7 and math.abs(y-p.y)<=1e-7 then return a,b end
    end
    local w,h=call(pad.host.GetWidth,pad.host),call(pad.host.GetHeight,pad.host)
    if not finite(w) or not finite(h) then return false end
    local bounds={controllerBounds(pad,w,h)}
    if not bounds[1] or bounds[3]<320 or bounds[4]<100 or not current() then return false end
    local origin,goal=call(read,quest,kind)
    local X,Y=exactPoint(origin,from,fromWorld)
    if not X or not exactPoint(goal,zone,world)
        or ferry and not sameTravelPoint(goal,call(canonical,origin,quest)) then return false end
    local function goalStillMatches()
        -- An entirely absent native marker is this voyage's expected
        -- loading state. A partial, opaque or different point is not.
        if type(nextPoint)~="function" then return false end
        local ok,m,x,y=pcall(nextPoint,quest)
        if not (ok and clean(m) and clean(x) and clean(y)) then return false end
        if ferry then
            if type(scoped)~="function" or type(poi)~="function" then return false end
            local shown,pins=pcall(poi,zone)
            if not shown or not clean(pins) or pins~=nil and (type(pins)~="table" or #pins>256) then return false end
            local seen
            for _,p in ipairs(pins or {}) do
                if not (clean(p) and type(p)=="table" and finite(rawget(p,"questID"))) then return false end
                if p.questID==quest then
                    local chart,other,u,v=rawget(p,"mapID"),rawget(p,"uiMapID"),rawget(p,"x"),rawget(p,"y")
                    if seen or not (clean(chart) and (chart==nil or chart==zone) and clean(other) and (other==nil or other==zone)
                        and fraction(u,v) and math.abs(u-goal.x)<=.001 and math.abs(v-goal.y)<=.001) then return false end
                    for _,flag in ipairs({"isQuestStart","isMapTransition","isMapIndicatorQuest","isHidden"}) do
                        local value=rawget(p,flag)
                        if not clean(value) or value~=nil and value~=false then return false end
                    end
                    local inProgress=rawget(p,"inProgress")
                    if not clean(inProgress) or type(inProgress)~="boolean"
                        or (not shipping or call(ready,quest)==true) and inProgress~=false then return false end
                    seen=true
                end
            end
            local good,u,v=pcall(scoped,quest,zone)
            if not (good and clean(u) and clean(v)) then return false end
            if m==nil and x==nil and y==nil and u==nil and v==nil then
                return not shipping and sameTravelPoint(goal,call(canonical,origin,quest))
            end
            if not (finite(m) and m==goal.map and fraction(x,y) and fraction(u,v)
                and math.abs(x-u)<=1e-7 and math.abs(y-v)<=1e-7
                and sameTravelPoint(goal,call(canonical,origin,quest))) then return false end
        elseif m==nil and x==nil and y==nil then return true end
        return finite(m) and m==goal.map and fraction(x,y)
            and math.abs(x-goal.x)<=.001 and math.abs(y-goal.y)<=.001
    end
    local function grounded()
        if not chart(from,fromParent) or not chart(zone,parent) then return false end
        local x,y=travelXY(call(pose,from,"player"))
        local a,b,z,W=call(body,"player")
        return fraction(x,y) and math.abs(x-origin.x)<=1e-7 and math.abs(y-origin.y)<=1e-7
            and finite(a) and finite(b) and finite(z) and finite(W) and W==fromWorld
            and (a-X)^2+(b-Y)^2<=.10^2
            and (ferry and call(ground,origin,fromWorld,a,b,z)==true
                or not ferry and call(ground,origin,a,b,z)==true)
    end
    if not grounded() or not goalStillMatches() then return false end
    local option=call(advice,origin,goal,quest)
    if not (clean(option) and type(option)=="table" and option.mode==travelMode
        and exactPoint(option.board,from,fromWorld)
        and exactPoint(option.land,zone,world)
        and clean(option.instruction) and type(option.instruction)=="string" and #option.instruction>0
        and #option.instruction<=400 and not option.instruction:find("[%c|]")) then return false end
    local function sameDecision(final)
        local latest=controllerSurface(map)
        if not sameControllerBasis(pad,latest) or latest.u~=pad.u or latest.v~=pad.v
            or latest.zoom~=pad.zoom or latest.top~=pad.top then return false end
        local box={controllerBounds(latest,w,h)}
        for i=1,9 do if box[i]~=bounds[i] then return false end end
        if not current() or not grounded() or not goalStillMatches() then return false end
        if not final then return true end
        local o,g=call(read,quest,kind)
        if not sameTravelPoint(o,origin) or not sameTravelPoint(g,goal) then return false end
        local new=call(advice,o,g,quest)
        return type(new)=="table" and clean(new) and new.mode==travelMode and clean(new.instruction)
            and new.instruction==option.instruction and sameTravelPoint(new.board,option.board)
            and sameTravelPoint(new.land,option.land) and current() and goalStillMatches() and grounded()
    end
    if not sameDecision(false) or not setup(pad.port) then return false end
    overlay:Hide()
    stockChartInk.resetCaption()
    legend:ClearAllPoints()
    legend:SetPoint("TOPLEFT",pad.port,"TOPLEFT",14,-17)
    legend:SetPoint("TOPRIGHT",pad.port,"TOPRIGHT",-14,-17)
    legend:SetJustifyH("CENTER")
    legend:SetWordWrap(true)
    legend:SetTextColor(.62,.88,1)
    legend:SetText(option.instruction..". Walking and boarding paths are unverified.")
    overlay:SetFrameLevel(math.max(pad.top+2,(call(pad.port.GetFrameLevel,pad.port) or 0)+15))
    if not sameDecision(true) then return false end
    worldRouteDisplay="quest transport advice only (OpenMap controller)"
    if AT.RoutePhysicalPending then return false end
    overlay:Show()
    return true
end

-- These three ready recipients share an existing, observed flight option.
-- The native quest packet, not these actor IDs, supplies the coordinates.
local readyFlightActors={[94277]=7408,[94289]=14743,[94313]=6568}
function AT.CaptureReadyQuestFlightEndpoint(quest,origin,goal)
    local actor=finite(quest) and readyFlightActors[quest]
    local maps,log,track,db,char=C_Map,C_QuestLog,C_SuperTrack,AT.db,AT.char
    if not (actor and clean(origin) and type(origin)=="table" and clean(goal) and type(goal)=="table"
        and finite(origin.map) and origin.map==1452 and finite(goal.map) and goal.map==1446
        and fraction(origin.x,origin.y) and fraction(goal.x,goal.y) and maps and log and track and db and char) then return end
    local _,build=call(GetBuildInfo)
    if build~="71139" and build~="71309" and build~="71346" then return end
    local addon=OpenMap
    local resolver=addon and clean(addon) and type(addon)=="table" and addon.GetModule
    local provider=type(resolver)=="function" and call(resolver,addon,"worldmap",true)
    local providerRead=clean(provider) and type(provider)=="table" and provider.WaypointPoint
    local refs=AT.ForeverSupplementalTurnInReferences
    local rows=refs and refs[quest]
    local reference=rows and rows[1]
    if not (type(rows)=="table" and #rows==1 and clean(reference) and type(reference)=="table"
        and reference[1]==1446 and reference[4]==1 and reference[5]==actor and (reference[6]==0 or reference[6]==2)
        and clean(reference[7]) and type(reference[7])=="string" and reference[7]~=""
        and fraction(reference[2],reference[3])) then return end
    local u,v,px,py,rx,ry=origin.x,origin.y,goal.x,goal.y,reference[2],reference[3]
    local name,side=reference[7],reference[6]
    local best,info,pose,forward,inverse,has,raw=maps.GetBestMapForUnit,maps.GetMapInfo,
        maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,maps.HasUserWaypoint,maps.GetUserWaypoint
    local nav,turn,body,ground,make=AT.GetWalkingNavigationID,AT.IsQuestTurnInNavigation,
        UnitPosition,AT.IsRecoveredWaypointOriginGround,CreateVector2D
    local ready,held,failed,disabled,global,scoped,pins=log.ReadyForTurnIn,log.IsOnQuest,log.IsFailed,
        log.IsQuestDisabledForSession,log.GetNextWaypoint,log.GetNextWaypointForMap,log.GetQuestsOnMap
    local selected,super,priority=track.GetSuperTrackedQuestID,track.IsSuperTrackingQuest,track.GetHighestPrioritySuperTrackingType
    local active=Enum and Enum.SuperTrackingType and Enum.SuperTrackingType.Quest
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone
    if not (finite(active) and finite(zone) and type(raw)=="function" and type(global)=="function"
        and type(scoped)=="function" and type(pins)=="function") then return end
    local function stable()
        return rawequal(C_Map,maps) and rawequal(C_QuestLog,log) and rawequal(C_SuperTrack,track)
            and rawequal(AT.db,db) and rawequal(AT.char,char)
            and rawequal(maps.GetBestMapForUnit,best) and rawequal(maps.GetMapInfo,info)
            and rawequal(maps.GetPlayerMapPosition,pose) and rawequal(maps.GetWorldPosFromMapPos,forward)
            and rawequal(maps.GetMapPosFromWorldPos,inverse) and rawequal(maps.HasUserWaypoint,has)
            and rawequal(maps.GetUserWaypoint,raw) and rawequal(AT.GetWalkingNavigationID,nav)
            and rawequal(AT.IsQuestTurnInNavigation,turn) and rawequal(UnitPosition,body)
            and rawequal(AT.IsRecoveredWaypointOriginGround,ground) and rawequal(CreateVector2D,make)
            and rawequal(log.ReadyForTurnIn,ready) and rawequal(log.IsOnQuest,held) and rawequal(log.IsFailed,failed)
            and rawequal(log.IsQuestDisabledForSession,disabled) and rawequal(log.GetNextWaypoint,global)
            and rawequal(log.GetNextWaypointForMap,scoped) and rawequal(log.GetQuestsOnMap,pins)
            and rawequal(track.GetSuperTrackedQuestID,selected) and rawequal(track.IsSuperTrackingQuest,super)
            and rawequal(track.GetHighestPrioritySuperTrackingType,priority)
            and rawequal(refs,AT.ForeverSupplementalTurnInReferences) and rawequal(refs[quest],rows)
            and #rows==1 and rawequal(rows[1],reference) and reference[1]==1446
            and reference[2]==rx and reference[3]==ry and reference[4]==1 and reference[5]==actor
            and reference[6]==side and reference[7]==name
            and origin.map==1452 and origin.x==u and origin.y==v and goal.map==1446 and goal.x==px and goal.y==py
            and db.enabled==true and db.showQuestRoute~=false and db.showQuestFlightAdvice~=false and db.autoFocus==false
    end
    local function currentlySelected()
        local q,kind=call(nav)
        local _,b=call(GetBuildInfo)
        return finite(q) and q==quest and clean(kind) and kind=="turn-in" and b==build
            and call(selected)==quest and call(super)==true and call(priority)==active and call(turn,quest)==true
            and call(held,quest)==true and call(ready,quest)==true and call(failed,quest)==false
            and call(disabled,quest)==false and call(UnitFactionGroup,"player")=="Horde" and call(best,"player")==1452
            and controllerWalkPhase() and call(InCombatLockdown)==false and call(has)==false
    end
    local function noCompetingPin()
        local ok,p=pcall(raw)
        if not ok or not clean(p) or p~=nil or call(has)~=false then return false end
        local currentAPI,currentAddon=OpenMapAPI,OpenMap
        -- The same provider may legitimately switch from the stock canvas
        -- to its v7 controller between the two separate observations.
        if not clean(currentAPI) or not clean(currentAddon) then return false end
        if currentAPI==nil and currentAddon==nil then return true end
        if not (type(currentAPI)=="table" and currentAPI.major==1 and finite(currentAPI.version) and currentAPI.version>=7
            and type(currentAddon)=="table" and rawequal(currentAddon,addon) and type(resolver)=="function"
            and rawequal(currentAddon.GetModule,resolver)) then return false end
        local resolve=resolver
        local mod=call(resolve,currentAddon,"worldmap",true)
        if not clean(mod) or not rawequal(mod,provider) or type(providerRead)~="function" or not rawequal(mod.WaypointPoint,providerRead) then return false end
        local reader=providerRead
        local ok,id,x,y,owns=pcall(reader)
        return ok and clean(id) and id==nil and clean(x) and x==nil and clean(y) and y==nil and clean(owns)
            and (owns==nil or owns==false) and rawequal(currentAPI,OpenMapAPI) and rawequal(currentAddon,OpenMap)
            and rawequal(resolve,currentAddon.GetModule) and rawequal(reader,mod.WaypointPoint)
    end
    local function chart(id)
        local t=call(info,id)
        return clean(t) and type(t)=="table" and rawget(t,"mapID")==id and rawget(t,"mapType")==zone
            and rawget(t,"parentMapID")==1414
    end
    local function projected(id,x,y)
        local w,vector=call(forward,id,call(make,x,y))
        local a,b=travelXY(vector)
        if w~=1 or not finite(a) or not finite(b) then return end
        local back,v=call(inverse,w,vector,id)
        local j,k=travelXY(v)
        if back==id and fraction(j,k) and math.abs(j-x)<=1e-7 and math.abs(k-y)<=1e-7 then return a,b end
    end
    local function exactNativePacket()
        local map,x,y=call(global,quest)
        local a,b=call(scoped,quest,1446)
        if not (finite(map) and map==1446 and fraction(x,y) and fraction(a,b) and x==px and y==py and a==px and b==py) then return false end
        local list=call(pins,1446)
        if not clean(list) or type(list)~="table" or #list>256 then return false end
        local record
        for k,p in ipairs(list) do
            if not clean(p) or type(p)~="table" then return false end
            local id=rawget(p,"questID")
            if not finite(id) then return false end
            if id==quest then
                local other=rawget(p,"uiMapID")
                local map,x,y=rawget(p,"mapID"),rawget(p,"x"),rawget(p,"y")
                local progress,start,indicator=rawget(p,"inProgress"),rawget(p,"isQuestStart"),rawget(p,"isMapIndicatorQuest")
                if record or not finite(map) or map~=1446 or not clean(other) or (other~=nil and other~=1446)
                    or not clean(progress) or progress~=false or not clean(start) or start~=false
                    or not clean(indicator) or indicator~=false or not fraction(x,y) or x~=px or y~=py then return false end
                local hidden,transition=rawget(p,"isHidden"),rawget(p,"isMapTransition")
                if not clean(hidden) or (hidden~=nil and hidden~=false)
                    or not clean(transition) or (transition~=nil and transition~=false) then return false end
                record=true
            end
        end
        return record==true
    end
    return function()
        if not stable() or not currentlySelected() or not noCompetingPin() or not chart(1452) or not chart(1446)
            or not exactNativePacket() then return false end
        local U,V=travelXY(call(pose,1452,"player"))
        local a,b,z,w=call(body,"player")
        if not (fraction(U,V) and U==u and V==v and finite(a) and finite(b) and finite(z) and finite(w) and w==1) then return false end
        local X,Y=projected(1452,U,V)
        if not X or (X-a)^2+(Y-b)^2>.10^2 or call(ground,origin,1,a,b,z)~=true then return false end
        local gx,gy=projected(1446,px,py)
        local tx,ty=projected(1446,rx,ry)
        return gx~=nil and tx~=nil and (gx-tx)^2+(gy-ty)^2<=2^2 and currentlySelected()
            and noCompetingPin() and stable()
    end
end

-- The controller has reached the same signed outdoor stop as Stock. Its
-- only guidance here is the existing legend, never a cave floor or path.
local function controllerCaveStageLegend(pad,s)
    local maps,mod,map=pad.maps,pad.module,pad.map
    local api,addon=pad.api,OpenMap
    local resolve,read=addon and addon.GetModule,mod.WaypointPoint
    local pin,has,best,pose=maps.GetUserWaypoint,maps.HasUserWaypoint,maps.GetBestMapForUnit,maps.GetPlayerMapPosition
    local fwd,body,ground=maps.GetWorldPosFromMapPos,UnitPosition,AT.IsRecoveredWaypointOriginGround
    local nav,stage,epoch=AT.GetWalkingNavigationID,AT.GetScrimshankStagingTarget,AT.GetSignedOverviewPinEpoch
    local chartRead=map.GetMapID
    local chart=call(chartRead,map)
    local sGoal=s.selected
    local u,v=sGoal.x,sGoal.y
    local function current()
        local _,build=call(GetBuildInfo)
        return (build=="71139" or build=="71309" or build=="71346")
            and (chart==1446 or chart==1414 or chart==947) and rawequal(map,WorldMapFrame)
            and rawequal(chartRead,map.GetMapID) and call(chartRead,map)==chart and call(best,"player")==1446
            and call(map.IsVisible,map)==true and call(pad.host.IsVisible,pad.host)==true
            and rawequal(pad.character,AT.char) and rawequal(pad.settings,AT.db) and AT.db.enabled~=false
            and AT.db.showQuestRoute~=false and call(UnitFactionGroup,"player")==pad.side
            and type(resolve)=="function" and type(read)=="function" and type(pin)=="function"
            and rawequal(maps,C_Map) and rawequal(mod,call(resolve,addon,"worldmap",true))
            and rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap) and call(api.Showing)=="pad"
            and rawequal(resolve,addon.GetModule) and rawequal(read,mod.WaypointPoint)
            and rawequal(pin,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(pose,maps.GetPlayerMapPosition)
            and rawequal(fwd,maps.GetWorldPosFromMapPos) and rawequal(body,UnitPosition)
            and rawequal(ground,AT.IsRecoveredWaypointOriginGround) and rawequal(nav,AT.GetWalkingNavigationID)
            and rawequal(stage,AT.GetScrimshankStagingTarget) and rawequal(epoch,AT.GetSignedOverviewPinEpoch)
            and rawequal(sGoal,s.selected) and sGoal.map==1446 and sGoal.x==u and sGoal.y==v
    end
    local function unowned()
        local ok,p=pcall(pin)
        local got,m,x,y,own=pcall(read)
        local token,rev=call(epoch)
        return ok and clean(p) and p==nil and call(has)==false and got and clean(m) and m==nil
            and clean(x) and x==nil and clean(y) and y==nil and clean(own) and (own==nil or own==false)
            and clean(token) and token==nil and finite(rev) and rev==pad.epoch
    end
    return function()
        if not current() or not unowned() then return false end
        local stop,goal=call(stage,10,1446)
        if not sameTravelPoint(goal,sGoal) or not clean(stop) or type(stop)~="table" or stop.map~=1446
            or not fraction(stop.x,stop.y) then return false end
        local pos=call(pose,1446,"player")
        local a,b=travelXY(pos)
        if not fraction(a,b) then return false end
        local w,p=call(fwd,1446,pos)
        local W,q=call(fwd,1446,call(CreateVector2D,stop.x,stop.y))
        local X,Y=travelXY(p)
        local U,V=travelXY(q)
        local x,y,z,bodyWorld=call(body,"player")
        if not (w==1 and W==w and bodyWorld==w and finite(X) and finite(Y) and finite(U) and finite(V)
            and finite(x) and finite(y) and finite(z) and (X-U)^2+(Y-V)^2<=.24^2
            and (X-x)^2+(Y-y)^2<=.10^2 and (U-x)^2+(V-y)^2<=.24^2
            and call(ground,{map=1446,x=a,y=b},w,x,y,z)==true) then return false end
        local id,source=call(nav)
        return id==10 and source=="selected" and unowned() and controllerWalkPhase()
            and call(AT.GetWalkingTravelSuspension)==nil and current()
    end
end

local function renderControllerReadyQuestFlight(map,status,quest,kind)
    if status~="offmesh" or kind~="turn-in" or not readyFlightActors[quest] then return false end
    local pad=controllerSurface(map)
    if not pad then return false end
    local read=AT.ReadReadyQuestFlightCue
    local receipt=call(read,quest)
    if not receipt then return false end
    local w,h=call(pad.host.GetWidth,pad.host),call(pad.host.GetHeight,pad.host)
    if not finite(w) or not finite(h) then return false end
    local bounds={controllerBounds(pad,w,h)}
    if not bounds[1] or bounds[3]<320 or bounds[4]<100 or not setup(pad.port) then return false end
    overlay:Hide()
    stockChartInk.resetCaption()
    legend:ClearAllPoints()
    legend:SetPoint("TOPLEFT",pad.port,"TOPLEFT",14,-17)
    legend:SetPoint("TOPRIGHT",pad.port,"TOPRIGHT",-14,-17)
    legend:SetJustifyH("CENTER")
    legend:SetWordWrap(true)
    legend:SetTextColor(.62,.88,1)
    legend:SetText("Optional flight: ask the flight master at Everlook whether Gadgetzan is available.")
    overlay:SetFrameLevel(math.max(pad.top+2,(call(pad.port.GetFrameLevel,pad.port) or 0)+15))
    local after=controllerSurface(map)
    if not sameControllerBasis(pad,after) or after.u~=pad.u or after.v~=pad.v or after.zoom~=pad.zoom or after.top~=pad.top
        or not rawequal(read,AT.ReadReadyQuestFlightCue) or not rawequal(call(read,quest),receipt) then return false end
    local box={controllerBounds(after,w,h)}
    for i=1,9 do if box[i]~=bounds[i] then return false end end
    worldRouteDisplay="quest flight option (OpenMap controller)"
    if AT.RoutePhysicalPending then return false end
    overlay:Show()
    return true
end

-- Only the current NQT-owned stock pin for Nearby Services can display
-- its existing ordinary dry walk. A local service marker, another
-- provider's pin, an unverified origin or a different floor cannot.
local function captureControllerTownWalk(pad,path,goal,rawChart,openOwner)
    local maps,module=pad.maps,pad.module
    local ownerRead,rawRead=AT.GetConfirmedTownServiceNativeWaypoint,AT.GetNativeUserWaypoint
    local published=AT.IsPublishedNativeTownWalk
    local p=call(ownerRead)
    local map,x,y=goal.map,goal.x,goal.y
    if not (rawChart==map and openOwner==nil and sameTravelPoint(p,goal)
        and clean(path) and type(path)=="table" and path.roadAware==false
        and not (path.caveStaging or path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.signedAlternative or path.verifiedDryFeeder or path.coldForwardWaypoint
            or path.questSurveyPhase or path.nearbyApproach or path.observedApproach or path.verifiedTurnInApproach
            or path.durotarFloorArc or path.teldrassilFloorArc or path.gromgolApproach or path.freewindApproach)) then return end
    local points,dist,yards=path.waypoints,path.cumulativeYards,path.yards
    if not (clean(points) and type(points)=="table" and clean(dist) and type(dist)=="table"
        and #points>=2 and #points<=128 and #points==#dist and finite(yards) and yards>0 and dist[#points]==yards) then return end
    local _,build=call(GetBuildInfo)
    if not (build=="71139" or build=="71309" or build=="71346") then return end
    local get,has,best,pose,meta,city=maps.GetUserWaypoint,maps.HasUserWaypoint,maps.GetBestMapForUnit,
        maps.GetPlayerMapPosition,maps.GetMapInfo,maps.IsCityMap
    local fwd,inv,body,make=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,UnitPosition,CreateVector2D
    local open,show=module.WaypointPoint,pad.api.Showing
    local atlas=AT.NQTDB
    local worlds=atlas and atlas.RouteWorlds
    local endpoint,ground,cell=AT.IsBundledColdOutdoorPin,AT.IsRecoveredWaypointOriginGround,AT.IsBundledRawStockWaypointCell
    if not (clean(open) and type(open)=="function" and worlds) then return end
    local world,wx,wy
    local function sampleWorld(u,v)
        local w,p=call(fwd,map,call(make,u,v))
        local X,Y=travelXY(p)
        if (w==0 or w==1) and finite(X) and finite(Y) then return w,X,Y,p end
    end
    local function inverse(w,pos,u,v)
        local id,point=call(inv,w,pos,map)
        local U,V=travelXY(point)
        return finite(id) and id==map and fraction(U,V) and math.abs(U-u)<=1e-7 and math.abs(V-v)<=1e-7
    end
    local dest
    world,wx,wy,dest=sampleWorld(x,y)
    local terrain=world and worlds[world]
    local tiles=terrain and terrain.tiles
    if not (tiles and inverse(world,dest,x,y) and call(endpoint,goal,world)==true
        and call(cell,points[#points],world,wx,wy)==true) then return end
    local trace={}
    local previous=-1
    for i=1,#points do
        local v,d=points[i],dist[i]
        if not clean(v) or type(v)~="table" or not finite(v.map) or v.map~=map or not fraction(v.x,v.y)
            or not finite(d) or d<0 or d<previous then return end
        trace[i]={v,v.x,v.y,d}
        previous=d
    end
    local function identity()
        return rawequal(maps,C_Map) and rawequal(AT.char,pad.character) and rawequal(AT.db,pad.settings)
            and rawequal(OpenMapAPI,pad.api) and rawequal(module.WaypointPoint,open) and rawequal(pad.api.Showing,show)
            and rawequal(AT.NQTDB,atlas) and rawequal(atlas.RouteWorlds,worlds)
            and rawequal(worlds[world],terrain) and rawequal(terrain.tiles,tiles)
            and rawequal(maps.GetUserWaypoint,get) and rawequal(maps.HasUserWaypoint,has)
            and rawequal(maps.GetBestMapForUnit,best) and rawequal(maps.GetPlayerMapPosition,pose)
            and rawequal(maps.GetMapInfo,meta) and rawequal(maps.IsCityMap,city)
            and rawequal(maps.GetWorldPosFromMapPos,fwd) and rawequal(maps.GetMapPosFromWorldPos,inv)
            and rawequal(UnitPosition,body) and rawequal(CreateVector2D,make)
            and rawequal(AT.GetConfirmedTownServiceNativeWaypoint,ownerRead) and rawequal(AT.GetNativeUserWaypoint,rawRead)
            and rawequal(AT.IsPublishedNativeTownWalk,published)
            and rawequal(AT.IsBundledColdOutdoorPin,endpoint) and rawequal(AT.IsRecoveredWaypointOriginGround,ground)
            and rawequal(AT.IsBundledRawStockWaypointCell,cell)
            and goal.map==map and goal.x==x and goal.y==y and rawequal(path.waypoints,points)
            and rawequal(path.cumulativeYards,dist) and path.yards==yards and path.roadAware==false
    end
    local function owns()
        local _,epoch=call(AT.GetSignedOverviewPinEpoch)
        local ok,id,a,b,on=pcall(open)
        return call(AT.IsNoncompetingOpenMapNativePin,ok,id,a,b,on,goal)==true
            and finite(epoch) and epoch==pad.epoch and call(has)==true
            and sameTravelPoint(call(rawRead),goal) and rawequal(call(ownerRead),p)
            and sameTravelPoint(p,goal) and call(published,path,goal,p,pad.side,build,world)==true
    end
    local function poseNow()
        local row=call(meta,map)
        local parent=world==0 and 1415 or 1414
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        local b=select(2,call(GetBuildInfo))
        if not (controllerWalkPhase() and call(InCombatLockdown)==false and clean(b) and b==build
            and call(UnitFactionGroup,"player")==pad.side and call(best,"player")==map and call(city,map)==false
            and clean(row) and type(row)=="table") then return end
        local id,kind,root=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
        if not (finite(id) and id==map and finite(kind) and kind==zone and finite(root) and root==parent) then return end
        local position=call(pose,map,"player")
        local u,v=travelXY(position)
        if not fraction(u,v) then return end
        local w,X,Y,pt=sampleWorld(u,v)
        local A,B,Z,W=call(body,"player")
        if not (w==world and finite(W) and W==world and finite(A) and finite(B) and finite(Z)
            and (A-X)^2+(B-Y)^2<=.02^2 and inverse(w,pt,u,v)
            and call(ground,{map=map,x=u,y=v},w,A,B,Z)==true) then return end
        return A,B,Z
    end
    if not (identity() and owns()) then return end
    local X,Y,Z=poseNow()
    if not X then return end
    return function()
        if not (identity() and owns() and #points==#trace and #dist==#trace) then return false end
        for i=1,#trace do
            local v,b=points[i],trace[i]
            if not (clean(v) and rawequal(v,b[1]) and finite(v.map) and v.map==map and finite(v.x) and v.x==b[2]
                and finite(v.y) and v.y==b[3] and finite(dist[i]) and dist[i]==b[4]) then return false end
        end
        local a,b,c=poseNow()
        local w,gx,gy,q=sampleWorld(x,y)
        return a==X and b==Y and c==Z and w==world and gx==wx and gy==wy and inverse(w,q,x,y)
            and owns() and identity()
    end
end

-- The native stock pin and OpenMap's read-only echo can show the same
-- already-solved dry transport approach. Neither supplies a ride,
-- deck, berth, or different waypoint.
local function captureControllerNativeStage(pad,path,goal,openOwner,rawChart)
    if openOwner~=nil or not clean(goal) or type(goal)~="table" or not finite(rawChart)
        or rawChart~=goal.map or not fraction(goal.x,goal.y) or path.roadAware~=false then return end
    local lift,tower=path.freewindApproach,path.gromgolApproach
    if not clean(lift) or not clean(tower) then return end
    local source,validator,exactTower
    if type(lift)=="table" and tower==nil and rawChart==1441 and (lift.stage==1 or lift.stage==2)
        and lift.goal and lift.goal.openOwner==nil and lift.goal.openEpoch==nil then
        source,validator=1441,AT.IsFreewindWalkStageCurrent
    elseif type(tower)=="table" and lift==nil and rawChart==1411 and tower.source==nil
        and not tower.direct285 and not tower.direct302 and tower.goal
        and tower.goal.stageOpenOwner==nil and tower.goal.stageOpenEpoch==nil then
        source,validator,exactTower=1434,AT.IsGromgolWalkStageCurrent,AT.GetGromgolStagePinWitness
        if not clean(exactTower) or type(exactTower)~="function" then return end
    else return end
    local sign=lift or tower
    if not sameTravelPoint(sign.goal,goal) or not clean(validator) or type(validator)~="function" then return end
    local maps,ownerRead=pad.maps,AT.GetSignedOverviewPinEpoch
    local addon,pinRead=OpenMap,pad.module.WaypointPoint
    local resolve=addon and addon.GetModule
    if not clean(pinRead) or type(pinRead)~="function" or not clean(resolve) or type(resolve)~="function" then return end
    local manual,match,echo,rawRead=AT.GetManualTaxiWalkingPin,AT.DoesPublishedWaypointMatch,AT.IsNoncompetingOpenMapNativePin,
        AT.GetNativeUserWaypoint
    local owner,epoch=call(ownerRead)
    local best,pose,forward,inverse,city=maps.GetBestMapForUnit,maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos,
        maps.GetMapPosFromWorldPos,maps.IsCityMap
    local get,has,body,vector=maps.GetUserWaypoint,maps.HasUserWaypoint,UnitPosition,CreateVector2D
    local data=AT.NQTDB
    local sourceWorld=source==1434 and 0 or 1
    local worlds=data and data.RouteWorlds
    local fromTerrain=worlds and worlds[sourceWorld]
    local toTerrain=worlds and worlds[1]
    local fromTiles,toTiles=fromTerrain and fromTerrain.tiles,toTerrain and toTerrain.tiles
    local points,cost=path.waypoints,path.cumulativeYards
    local gx,gy=goal.x,goal.y
    if not (clean(owner) and type(owner)=="table" and finite(epoch) and epoch==pad.epoch and fromTiles and toTiles
        and clean(points) and type(points)=="table" and #points>=2 and #points<=13
        and clean(cost) and type(cost)=="table" and #cost==#points and cost[1]==0
        and finite(path.yards) and path.yards>0 and cost[#points]==path.yards) then return end
    local trace,previous={},-1
    for i,p in ipairs(points) do
        local d=cost[i]
        if not clean(p) or type(p)~="table" or p.map~=source or not fraction(p.x,p.y) or not finite(d) or d<=previous then return end
        trace[i]={p,p.x,p.y,d}
        previous=d
    end
    local function still()
        local now,e=call(ownerRead)
        local _,build=call(GetBuildInfo)
        return clean(build) and build=="71346" and finite(e) and e==epoch and rawequal(now,owner)
            and rawequal(maps,C_Map) and rawequal(WorldMapFrame,pad.map)
            and rawequal(AT.char,pad.character) and rawequal(AT.db,pad.settings)
            and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false and AT.db.showQuestFlightAdvice~=false
            and controllerWalkPhase() and call(InCombatLockdown)==false and call(UnitFactionGroup,"player")=="Horde"
            and call(best,"player")==source and call(pad.api.Showing)=="pad"
            and rawequal(OpenMapAPI,pad.api) and rawequal(OpenMap,addon) and rawequal(addon.GetModule,resolve)
            and rawequal(pad.module.WaypointPoint,pinRead) and rawequal(call(resolve,addon,"worldmap",true),pad.module)
            and rawequal(maps.GetMapInfo,pad.info) and rawequal(maps.IsCityMap,city)
            and rawequal(maps.GetBestMapForUnit,best) and rawequal(maps.GetPlayerMapPosition,pose)
            and rawequal(maps.GetWorldPosFromMapPos,forward) and rawequal(maps.GetMapPosFromWorldPos,inverse)
            and rawequal(maps.GetUserWaypoint,get) and rawequal(maps.HasUserWaypoint,has)
            and rawequal(UnitPosition,body) and rawequal(CreateVector2D,vector)
            and rawequal(ownerRead,AT.GetSignedOverviewPinEpoch) and rawequal(manual,AT.GetManualTaxiWalkingPin)
            and rawequal(match,AT.DoesPublishedWaypointMatch) and rawequal(echo,AT.IsNoncompetingOpenMapNativePin)
            and rawequal(rawRead,AT.GetNativeUserWaypoint)
            and rawequal(validator,lift and AT.IsFreewindWalkStageCurrent or AT.IsGromgolWalkStageCurrent)
            and (not exactTower or rawequal(exactTower,AT.GetGromgolStagePinWitness))
            and rawequal(AT.NQTDB,data) and rawequal(data.RouteWorlds,worlds) and rawequal(worlds[sourceWorld],fromTerrain)
            and rawequal(worlds[1],toTerrain) and rawequal(fromTerrain.tiles,fromTiles) and rawequal(toTerrain.tiles,toTiles)
            and rawequal(path.freewindApproach,lift) and rawequal(path.gromgolApproach,tower)
            and rawequal(sign.maps,maps) and rawequal(sign.character,pad.character)
            and rawequal(path.waypoints,points) and rawequal(path.cumulativeYards,cost)
            and #points==#trace and #cost==#trace and path.yards==trace[#trace][4]
            and goal.map==rawChart and goal.x==gx and goal.y==gy and sameTravelPoint(sign.goal,goal)
    end
    local function rawCurrent()
        local p=call(rawRead)
        local n,e=call(ownerRead)
        return sameTravelPoint(p,goal) and call(has)==true and rawequal(n,owner) and finite(e) and e==epoch
    end
    local function owns()
        local p,n,e,k=call(manual,rawChart)
        if not sameTravelPoint(p,goal) or not rawequal(n,owner) or not finite(e) or e~=epoch
            or not clean(k) or k~="native" or call(match,path,nil,rawChart)~=true
            or not controllerPinOwner(p,nil,rawChart) then return false end
        local ok,id,x,y,own=pcall(pinRead)
        return finite(id) and id==rawChart and call(echo,ok,id,x,y,own,p)==true and rawCurrent()
    end
    local function typed(i,kind,parent)
        local row=call(pad.info,i)
        if not clean(row) or type(row)~="table" then return false end
        local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
        return finite(a) and a==i and finite(b) and b==kind and finite(c) and c==parent
    end
    local function current()
        local kinds=Enum and Enum.UIMapType
        local zone,continent=kinds and kinds.Zone or 3,kinds and kinds.Continent or 2
        local root=sourceWorld==0 and 1415 or 1414
        if not still() or not owns() or not typed(root,continent,947) or not typed(1414,continent,947)
            or not typed(source,zone,root) or not typed(rawChart,zone,1414)
            or call(city,source)~=false or call(city,rawChart)~=false then return false end
        local u,v=travelXY(call(pose,source,"player"))
        if not fraction(u,v) or u==0 and v==0 then return false end
        local origin={map=source,x=u,y=v}
        if call(validator,path,origin)~=true or exactTower and not sameTravelPoint(call(exactTower,goal,origin,false),goal)
            or not owns() then return false end
        local x,y=travelXY(call(pose,source,"player"))
        local w,p=call(forward,source,call(vector,x,y))
        local X,Y=travelXY(p)
        local a,b,z,area=call(body,"player")
        if x~=u or y~=v or not finite(w) or w~=sourceWorld or not finite(area) or area~=w
            or not finite(a) or not finite(b) or not finite(z) or not finite(X) or not finite(Y)
            or (a-X)^2+(b-Y)^2>.10^2 then return false end
        for i,r in ipairs(trace) do
            local p=points[i]
            if not rawequal(p,r[1]) or not clean(p) or p.map~=source or p.x~=r[2] or p.y~=r[3] or cost[i]~=r[4] then return false end
        end
        return still() and rawCurrent()
    end
    if current() then return current end
end

-- A missing draw is not a new solve. An earlier retry is allowed only with
-- the same published manual pin, supported outdoor body, and actual current
-- projection/chart. Nothing here chooses a target or mutates route state.
local function previewRecoveryCurrent(snapshot,pad,id,isVisible,map,pending,single)
    local maps,path=C_Map,snapshot.path
    if not maps or not controllerWalkPhase() or call(InCombatLockdown)~=false
        or call(AT.GetWalkingTravelSuspension)~=nil then return end
    local character,settings=AT.char,AT.db
    local reader,epochRead,body,ownerReader=AT.GetSelectedUserWaypoint,AT.GetSignedOverviewPinEpoch,UnitPosition,AT.DoesPublishedWaypointMatch
    local best,pose,info,forward,inverse=maps.GetBestMapForUnit,maps.GetPlayerMapPosition,maps.GetMapInfo,
        maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
    local owns,rawRead,vector,ground=maps.HasUserWaypoint,AT.GetNativeUserWaypoint,CreateVector2D,AT.IsRecoveredWaypointOriginGround
    local mapID=call(best,"player")
    local side=call(UnitFactionGroup,"player")
    local _,build=call(GetBuildInfo)
    local row=call(info,mapID)
    if not clean(row) or type(row)~="table" or not finite(mapID) then return end
    local reported,kind,parent=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
    if not finite(reported) or reported~=mapID or not finite(kind) or not finite(parent) or kind~=(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
        or parent~=1414 and parent~=1415 or not pad and id~=parent or call(maps.IsCityMap,mapID)~=false
        or not clean(side) or not clean(build) or side~="Alliance" and side~="Horde" or build~="71139" and build~="71309" and build~="71346" then return end
    local w=parent==1414 and 1 or 0
    local selected,owner,rawChart=call(reader)
    local _,epoch=call(epochRead)
    if not finite(epoch) or epoch~=pending.recoveryEpoch or not rawequal(character,pending.recoveryChar)
        or not rawequal(settings,pending.recoverySettings) or not rawequal(maps,pending.recoveryMaps)
        or not clean(owner) or not clean(rawChart) or not clean(selected) or type(selected)~="table" or not snapshot.selected
        or selected.map~=snapshot.selected.map or selected.x~=snapshot.selected.x or selected.y~=snapshot.selected.y
        or call(ownerReader,path,owner,rawChart)~=true or not controllerPinOwner(selected,owner,rawChart) then return end
    local raw=selected
    if owner==nil then raw=call(rawRead) end
    if not raw or not finite(raw.map) or not fraction(raw.x,raw.y) then return end
    local pmap,px,py=raw.map,raw.x,raw.y
    local providerCheck
    if single then
        local api,addon=OpenMapAPI,OpenMap
        local pin,epochSource=AT.GetManualTaxiWalkingPin,AT.IsNoncompetingOpenMapNativePin
        if not clean(api) or not clean(addon) or type(pin)~="function" or not clean(pin)
            or type(epochSource)~="function" or not clean(epochSource) then return end
        local resolve,module,read
        if api~=nil or addon~=nil then
            if not (type(api)=="table" and type(addon)=="table" and clean(api.major) and api.major==1
                and finite(api.version) and api.version>=7 and type(addon.GetModule)=="function"
                and clean(addon.GetModule)) then return end
            resolve=addon.GetModule
            module=call(resolve,addon,"worldmap",true)
            if not (clean(module) and type(module)=="table" and type(module.WaypointPoint)=="function"
                and clean(module.WaypointPoint) and (not pad or rawequal(module,pad.module))) then return end
            read=module.WaypointPoint
        elseif pad or owner~=nil then return end
        providerCheck=function()
            if not (rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
                and rawequal(pin,AT.GetManualTaxiWalkingPin) and rawequal(epochSource,AT.IsNoncompetingOpenMapNativePin)) then return false end
            local point,token,e,source=call(pin,selected.map)
            if not (sameTravelPoint(point,selected) and finite(e) and e==epoch
                and clean(source) and (owner==nil and source=="native" and sameTravelPoint(point,raw)
                    or owner~=nil and source=="openmap" and rawequal(token,owner))
                and (owner~=nil or rawChart==selected.map)) then return false end
            if not read then return true end
            if not (rawequal(resolve,addon.GetModule) and rawequal(module,call(resolve,addon,"worldmap",true))
                and rawequal(read,module.WaypointPoint)) then return false end
            local ok,id,x,y,claim=pcall(read)
            if owner==nil then return call(epochSource,ok,id,x,y,claim,raw)==true end
            return ok and finite(id) and id==pmap and fraction(x,y) and x==px and y==py
                and clean(claim) and claim==true
        end
        if not providerCheck() then return end
    end
    local origin=call(pose,mapID,"player")
    local u,v
    if clean(origin) and origin then u,v=call(origin.GetXY,origin) end
    local x,y,z,world
    if type(body)=="function" then
        local ok
        ok,x,y,z,world=pcall(body,"player")
        if not ok then return end
    end
    if not fraction(u,v) or not finite(x) or not finite(y) or not finite(z) or not finite(world) or world~=w then return end
    local area,vec=call(forward,mapID,call(vector,u,v))
    local q,r
    if clean(vec) and vec then q,r=call(vec.GetXY,vec) end
    if not finite(area) or area~=w or not finite(q) or not finite(r) or (q-x)^2+(r-y)^2>.10^2
        or call(ground,{map=mapID,x=u,y=v},w,x,y,z)~=true then return end
    return function()
        if not rawequal(maps,C_Map) or not rawequal(character,AT.char) or not rawequal(settings,AT.db)
            or not rawequal(body,UnitPosition) or not rawequal(reader,AT.GetSelectedUserWaypoint)
            or not rawequal(epochRead,AT.GetSignedOverviewPinEpoch) or not rawequal(ownerReader,AT.DoesPublishedWaypointMatch)
            or not rawequal(rawRead,AT.GetNativeUserWaypoint) or not rawequal(vector,CreateVector2D)
            or not rawequal(best,maps.GetBestMapForUnit) or not rawequal(pose,maps.GetPlayerMapPosition)
            or not rawequal(owns,maps.HasUserWaypoint) or not rawequal(info,maps.GetMapInfo)
            or not rawequal(forward,maps.GetWorldPosFromMapPos) or not rawequal(inverse,maps.GetMapPosFromWorldPos)
            or not rawequal(ground,AT.IsRecoveredWaypointOriginGround) or not rawequal(map,WorldMapFrame)
            or not rawequal(isVisible,map.IsVisible) or call(isVisible,map)~=true or not controllerWalkPhase()
            or call(InCombatLockdown)~=false or call(AT.GetWalkingTravelSuspension)~=nil
            or call(best,"player")~=mapID or call(UnitFactionGroup,"player")~=side then return end
        if pad then
            local latest=controllerSurface(map)
            if not sameControllerBasis(pad,latest) or latest.u~=pad.u or latest.v~=pad.v
                or latest.zoom~=pad.zoom or latest.top~=pad.top then return end
            local box=pad.bounds
            if not box or not pad.dimensions then return end
            local a,b,c,d,e,f,g,h,i=controllerBounds(latest,pad.dimensions[1],pad.dimensions[2])
            if a~=box[1] or b~=box[2] or c~=box[3] or d~=box[4] or e~=box[5]
                or f~=box[6] or g~=box[7] or h~=box[8] or i~=box[9] then return end
        elseif call(map.GetMapID,map)~=id then return end
        local _,ver=call(GetBuildInfo)
        local n,source=call(AT.GetWalkingNavigationID)
        local nextPin,token,chart=call(reader)
        local _,now=call(epochRead)
        if not clean(ver) or ver~=build or not finite(n) or n~=-1 or not clean(source) or source~="waypoint" or not clean(now) or now~=epoch
            or not clean(nextPin) or type(nextPin)~="table" or nextPin.map~=selected.map or nextPin.x~=selected.x or nextPin.y~=selected.y
            or not clean(token) or not clean(chart) or not rawequal(token,owner) or chart~=rawChart
            or call(ownerReader,path,token,chart)~=true or not controllerPinOwner(nextPin,token,chart) then return end
        local stable=nextPin
        if token==nil then stable=call(rawRead) end
        if not stable or stable.map~=pmap or stable.x~=px or stable.y~=py then return end
        local current=call(pose,mapID,"player")
        local a,b
        if clean(current) and current then a,b=call(current.GetXY,current) end
        local ok,X,Y,Z,W=pcall(body,"player")
        local _,final=call(epochRead)
        return ok and finite(final) and final==epoch and finite(X) and finite(Y) and finite(Z) and finite(W)
            and W==w and Z==z and (X-x)^2+(Y-y)^2<=.10^2 and a==u and b==v
            and (not providerCheck or providerCheck())
    end
end

local closedIdleKey={}
function AT.CaptureClosedIdleRouteLookup()
    local character,order=call(AT.GetIdleWalkingOrder)
    if not character or not clean(MapWiseAPI) or MapWiseAPI~=nil then return end
    local map=WorldMapFrame
    if not measurable(map) then return end
    local ok,visible=pcall(frameMember,map,"IsVisible")
    if not ok or not clean(visible) or type(visible)~="function" or call(visible,map)~=false
        or not rawequal(WorldMapFrame,map) or not clean(MapWiseAPI) or MapWiseAPI~=nil then return end
    return {key=closedIdleKey,map=map,visible=visible,character=character,order=order,settings=AT.db}
end

function AT.IsClosedIdleRouteLookupCurrent(r,character,order)
    if not (clean(r) and type(r)=="table" and rawequal(rawget(r,"key"),closedIdleKey)
        and rawequal(WorldMapFrame,r.map) and rawequal(character,r.character)
        and rawequal(order,r.order) and rawequal(AT.db,r.settings)
        and clean(MapWiseAPI) and MapWiseAPI==nil) then return false end
    local ok,visible=pcall(frameMember,r.map,"IsVisible")
    return ok and clean(visible) and rawequal(visible,r.visible)
end

-- Only a real change to the visible Blizzard chart may consume its old
-- walking projection. A chart ID is not a destination or a player pose.
local function ordinaryStockNil(v) return clean(v) and v==nil end
-- Repaint the signed sibling path on the same stock atlas, never the
-- old screen geometry. On an unproved transition retire only our stale
-- stock strokes; the ordinary route/minimap and both pin owners remain.
function stockChartInk.sibling(old,map,snapshot,capture,id,cross,returning)
    local host,port=old.canvas,map.ScrollContainer
    local api,addon=old.api,old.addon
    local prior,overlayBefore=old.id,overlay
    local function ours()
        local receipt=returning and stockChartInk.returning==returning and returning.current()
            and stockChartInk.returning==returning
        return (receipt or not returning and stockChartInk.paint==old)
            and old.id==prior and rawequal(canvas,host)
            and rawequal(overlay,overlayBefore) and rawequal(WorldMapFrame,map)
            and rawequal(call(old.getCanvas,map),host) and call(old.display,map)==id
    end
    local function revoke()
        if ours() then suspendWorldProjection("signed sibling chart awaiting repaint") end
    end
    if not ours() or modeWake.serving then return end
    if not (measurable(host) and measurable(port) and rawequal(port.Child,host)
        and call(old.show,map)==true and not stitchedWake.pending) then revoke();return end
    if not (rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon) and ordinaryStockNil(MapWiseAPI)
        and not AT.IsOpenMapPadSurfaceActive() and not AT.IsOpenMapDungeonSurfaceActive()) then revoke();return end
    local reader,module,resolve,show,stitched,pad,own,dungeon
    if not (ordinaryStockNil(api) and ordinaryStockNil(addon)) then
        if not (clean(api) and type(api)=="table" and finite(api.major) and api.major==1
            and finite(api.version) and api.version==7 and clean(addon) and type(addon)=="table") then revoke();return end
        resolve,show,stitched=addon.GetModule,api.Showing,api.IsStitched
        module=call(resolve,addon,"worldmap",true)
        if not (clean(module) and type(module)=="table") then revoke();return end
        reader,pad,own,dungeon=module.WaypointPoint,module.PadViewOn,module.OwnViewOn,module.DungeonViewShown
        if type(reader)~="function" then revoke();return end
    end
    local function provider()
        return rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon) and ordinaryStockNil(MapWiseAPI)
            and (not module or finite(api.major) and api.major==1 and finite(api.version) and api.version==7
                and rawequal(api.Showing,show) and call(show)==false and rawequal(api.IsStitched,stitched) and call(stitched)==false
                and rawequal(addon.GetModule,resolve) and rawequal(call(resolve,addon,"worldmap",true),module)
                and rawequal(reader,module.WaypointPoint) and rawequal(pad,module.PadViewOn) and call(pad)==false
                and rawequal(own,module.OwnViewOn) and call(own)==false
                and rawequal(dungeon,module.DungeonViewShown) and call(dungeon)==false)
    end
    local alpha,visible=host.GetAlpha,host.IsVisible
    local hr,pr=host.GetRect,port.GetRect
    local hs,ps=host.GetEffectiveScale,port.GetEffectiveScale
    local w,h=host.GetWidth,host.GetHeight
    local function camera()
        if not (ours() and rawequal(map.ScrollContainer,port) and rawequal(port.Child,host)
            and measurable(host) and measurable(port) and measurable(map) and call(old.show,map)==true
            and rawequal(old.show,map.IsVisible) and rawequal(old.display,map.GetMapID) and rawequal(old.getCanvas,map.GetCanvas)
            and rawequal(alpha,host.GetAlpha) and call(alpha,host)==1
            and rawequal(visible,host.IsVisible) and call(visible,host)==true
            and rawequal(hr,host.GetRect) and rawequal(pr,port.GetRect)
            and rawequal(hs,host.GetEffectiveScale) and rawequal(ps,port.GetEffectiveScale)
            and rawequal(w,host.GetWidth) and rawequal(h,host.GetHeight)) then return end
        local a,b,c,d=call(hr,host)
        local l,t,x,y=call(pr,port)
        local z,s=call(hs,host),call(ps,port)
        local width,height=call(w,host),call(h,host)
        if not (finite(a) and finite(b) and finite(c) and c>0 and finite(d) and d>0
            and finite(l) and finite(t) and finite(x) and x>0 and finite(y) and y>0
            and finite(z) and z>0 and finite(s) and s>0 and finite(width) and math.abs(c-width)<=.02
            and finite(height) and math.abs(d-height)<=.02) then return end
        return {a,b,c,d,l,t,x,y,z,s,width,height}
    end
    local measured=provider() and camera()
    local shape=measured and modeWake.shape(snapshot.path)
    local proof=shape and call(capture,snapshot,reader,cross)
    local function valid()
        if not (proof and type(proof)=="function" and provider() and modeWake.sameShape(shape)
            and call(AT.GetSignedCrossAtlasPaintProof,snapshot.path)==cross and call(proof)==true) then return false end
        local latest=camera()
        if not latest then return false end
        for i=1,#measured do if latest[i]~=measured[i] then return false end end
        return true
    end
    if not valid() then revoke();return end
    stockChartInk.serving={snapshot=snapshot,witness=valid,cross=cross}
    local ok=pcall(AT.RenderWorldQuestRoute,"routed",-1,snapshot)
    stockChartInk.serving=nil
    if not ok then revoke() end
end

-- The opposite-continent transition erases all projected pixels. Only
-- its single-use stock chart provenance can survive that blank view.
function stockChartInk.returnToRoute(map,snapshot,capture)
    local r=stockChartInk.returnLease
    if not r then return end
    stockChartInk.returnLease=nil
    local old=r.old
    if not (rawequal(old.map,map) and rawequal(WorldMapFrame,map)
        and rawequal(old.show,map.IsVisible) and call(old.show,map)==true
        and rawequal(old.display,map.GetMapID) and rawequal(old.getCanvas,map.GetCanvas)
        and rawequal(call(old.getCanvas,map),old.canvas)
        and ordinaryStockNil(OpenMapAPI) and ordinaryStockNil(OpenMap) and ordinaryStockNil(MapWiseAPI)
        and not modeWake.lease and not modeWake.serving and not stitchedWake.pending
        and snapshot.path==old.path and call(AT.GetSignedCrossAtlasPaintProof,snapshot.path)==r.cross
        and rawequal(old.character,AT.char) and rawequal(old.settings,AT.db)) then return end
    local id=call(old.display,map)
    local function current()
        local maps=C_Map
        local _,build=call(r.buildRead)
        if not (rawequal(maps,r.maps) and rawequal(r.buildRead,GetBuildInfo) and build==r.build
            and rawequal(r.info,maps.GetMapInfo) and rawequal(old.has,maps.HasUserWaypoint)
            and rawequal(old.get,maps.GetUserWaypoint) and rawequal(old.pinRead,AT.GetNativeUserWaypoint)
            and rawequal(old.epochRead,AT.GetSignedOverviewPinEpoch) and rawequal(old.character,AT.char)
            and rawequal(old.settings,AT.db) and clean(AT.char) and type(AT.char)=="table"
            and ordinaryStockNil(rawget(AT.char,"townServicePin"))
            and ordinaryStockNil(OpenMapAPI) and ordinaryStockNil(OpenMap) and ordinaryStockNil(MapWiseAPI)
            and call(old.has)==true and call(old.show,map)==true and call(old.display,map)==id) then return false end
        local other=call(r.info,r.opposite)
        local pin=call(old.pinRead)
        local owner,epoch=call(old.epochRead)
        if not clean(other) or type(other)~="table" then return false end
        local mapID,kind,parent=rawget(other,"mapID"),rawget(other,"mapType"),rawget(other,"parentMapID")
        return finite(mapID) and mapID==r.opposite and finite(kind) and kind==r.continentKind
            and finite(parent) and parent==947
            and sameTravelPoint(pin,r.cross.goal)
            and rawequal(owner,old.pinOwner) and epoch==old.pinEpoch
            and call(AT.DoesPublishedWaypointMatch,old.path,nil,r.cross.goal.map)==true
    end
    if not current() then return end
    if id==r.opposite then
        -- The map can repeat its callback for the still-blank continent.
        stockChartInk.returnLease=r
        return
    end
    if id~=r.cross.map and id~=r.cross.goal.map then return end
    local receipt={current=current}
    stockChartInk.returning=receipt
    local ok=pcall(stockChartInk.sibling,old,map,snapshot,capture,id,r.cross,receipt)
    stockChartInk.returning=nil
    if not ok then suspendWorldProjection("stock signed chart return unavailable") end
end

function AT.InvalidateStockRouteReturn(map)
    local r=stockChartInk.returnLease
    if r and rawequal(r.old.map,map) then stockChartInk.returnLease=nil end
    local inFlight=stockChartInk.returning
    if inFlight and rawequal(map,WorldMapFrame) then stockChartInk.returning=nil end
end

-- The Stock callback may reuse its canvas for different chart coordinates.
-- Retire only the stock quest overlay whose ordinary walking path was
-- already painted. The regular route refresh owns all future drawings.
function AT.WithdrawOldStockQuestInk(map,snapshot)
    local r=stockChartInk.quest
    if not (r and rawequal(r.map,map) and rawequal(map,WorldMapFrame) and rawequal(r.snapshot,snapshot)
        and rawequal(r.art,overlay) and rawequal(r.canvas,canvas) and rawequal(r.maps,C_Map) and rawequal(r.stock,C_SuperTrack)
        and rawequal(r.character,AT.char) and rawequal(r.settings,AT.db)
        and (r.hud or r.character.questSuperOwned==r.quest)
        and rawequal(r.display,map.GetMapID) and rawequal(r.visible,map.IsVisible) and rawequal(r.host,map.GetCanvas)
        and rawequal(r.info,r.maps.GetMapInfo) and rawequal(r.best,r.maps.GetBestMapForUnit)
        and rawequal(r.has,r.maps.HasUserWaypoint) and rawequal(r.pin,r.maps.GetUserWaypoint)
        and rawequal(r.focus,r.stock.GetSuperTrackedQuestID) and rawequal(r.build,GetBuildInfo)
        and ordinaryStockNil(OpenMapAPI) and ordinaryStockNil(OpenMap) and ordinaryStockNil(MapWiseAPI)
        and not (modeWake.lease or modeWake.serving or stitchedWake.pending)
        and sameTravelPoint(snapshot.selected,r.goal) and measurable(map) and measurable(canvas)
        and call(r.visible,map)==true and rawequal(call(r.host,map),canvas)
        and call(r.art.IsShown,r.art)==true) then return end
    local id=call(r.display,map)
    if id==r.id or not (finite(id) and (id==1414 or id==1415 or id==r.goal.map)) then return end
    local _,ver=call(r.build)
    if ver~="71139" and ver~="71309" and ver~="71346" then return end
    local kinds=Enum and Enum.UIMapType
    local continent,zone=kinds and kinds.Continent or 2,kinds and kinds.Zone or 3
    local function chart(i)
        local data=call(r.info,i)
        if not clean(data) or type(data)~="table" then return end
        local k,p,n=rawget(data,"mapType"),rawget(data,"parentMapID"),rawget(data,"mapID")
        if finite(k) and finite(p) and finite(n) and n==i then return k,p end
    end
    local localKind,root=chart(r.goal.map)
    if localKind~=zone or (root~=1414 and root~=1415) then return end
    local oldKind,oldParent=r.kind,r.parent
    if r.id~=r.goal.map and not (r.id==root and oldKind==continent and oldParent==947) then return end
    if r.id==r.goal.map and not (oldKind==zone and oldParent==root) then return end
    if r.hud and (r.id~=r.goal.map or id~=(root==1414 and 1415 or 1414)) then return end
    if id~=r.goal.map then
        local k,p=chart(id)
        if k~=continent or p~=947 then return end
    end
    if call(r.best,"player")~=r.goal.map or call(r.focus)~=r.quest or call(r.has)~=false
        or call(InCombatLockdown)~=false or call(IsIndoors)~=false
        or call(IsInInstance)~=false or call(UnitOnTaxi,"player")~=false
        or call(UnitInVehicle,"player")~=false or call(IsFlying)~=false or call(IsSwimming)~=false
        or type(r.pin)~="function" then return end
    local ok,pin=pcall(r.pin)
    if not ok or not ordinaryStockNil(pin) or stockChartInk.quest~=r or call(r.display,map)~=id then return end
    if r.hud then
        local source=AT.GetExplicitStockHUDInkProof
        local epochRead=AT.GetSignedOverviewPinEpoch
        local owner,epoch=call(epochRead)
        local log=C_QuestLog
        local x,y,z,world
        if rawequal(r.body,UnitPosition) then
            local good,a,b,c,d=pcall(r.body,"player")
            if good then x,y,z,world=a,b,c,d end
        end
        if not (rawequal(source,r.hudRead) and rawequal(call(source,r.quest),r.hud)
            and rawequal(epochRead,r.epochRead) and ordinaryStockNil(owner) and epoch==r.epoch
            and rawequal(log,r.log) and call(log and log.IsOnQuest,r.quest)==true
            and call(log.ReadyForTurnIn,r.quest)==false and call(IsFalling)==false
            and call(UnitIsDeadOrGhost,"player")==false
            and finite(x) and finite(y) and finite(z) and finite(world) and world==(root==1414 and 1 or 0)
            and rawequal(r.port,map.ScrollContainer) and measurable(r.port)) then return end
        local al,ab,aw,ah=call(canvas.GetRect,canvas)
        local pl,pb,pw,ph=call(r.port.GetRect,r.port)
        local as,ps=call(canvas.GetEffectiveScale,canvas),call(r.port.GetEffectiveScale,r.port)
        if not (finite(al) and finite(ab) and finite(aw) and aw>0 and finite(ah) and ah>0
            and finite(pl) and finite(pb) and finite(pw) and pw>0 and finite(ph) and ph>0
            and finite(as) and as>0 and finite(ps) and ps>0) then return end
        local p=call(r.maps.GetPlayerMapPosition,r.goal.map,"player")
        local u,v=call(function() return p:GetXY() end)
        if not (fraction(u,v) and (u~=0 or v~=0)
            and call(AT.IsRecoveredWaypointOriginGround,{map=r.goal.map,x=u,y=v},world,x,y,z)==true
            and stockChartInk.quest==r and call(r.display,map)==id) then return end
    end
    stockChartInk.quest=nil
    call(r.art.Hide,r.art)
    worldRouteDisplay="stock quest chart changed"
end

-- A local Stock walk can be painted on its zone or its own continent.
-- When the same canvas opens the opposite continent, retire those pixels
-- without changing or repainting the published route. The ordinary refresh
-- still owns the next drawing, including a return to the original chart.
function stockChartInk.withdrawLocal(old,map,snapshot,zone,parent,id,typed)
    local path,goal=snapshot.path,snapshot.selected
    local host,art=old.canvas,old.art
    local port=map.ScrollContainer
    local maps=C_Map
    if not (snapshot.quest==-1 and not (modeWake.lease or modeWake.serving or stitchedWake.pending)
        and ordinaryStockNil(old.api) and ordinaryStockNil(old.addon)
        and ordinaryStockNil(OpenMapAPI) and ordinaryStockNil(OpenMap) and ordinaryStockNil(MapWiseAPI)
        and old.pinOwner and finite(old.pinEpoch) and rawequal(old.maps,maps)
        and rawequal(old.pinRead,AT.GetNativeUserWaypoint) and rawequal(old.epochRead,AT.GetSignedOverviewPinEpoch)
        and rawequal(old.has,maps.HasUserWaypoint) and rawequal(old.get,maps.GetUserWaypoint)
        and rawequal(old.character,AT.char) and rawequal(old.settings,AT.db)
        and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and clean(AT.char) and type(AT.char)=="table" and ordinaryStockNil(rawget(AT.char,"townServicePin"))
        and rawequal(art,overlay) and rawequal(host,canvas)
        and projectedPath==path and projectedMap==old.id and worldRouteDisplay=="walking path (Blizzard)"
        and measurable(map) and measurable(host) and measurable(port) and rawequal(port.Child,host)
        and call(old.show,map)==true and rawequal(call(old.getCanvas,map),host)
        and call(art.IsShown,art)==true and call(host.IsVisible,host)==true and call(host.GetAlpha,host)==1
        and clean(path) and type(path)=="table" and path.roadAware==false
        and path.navVersion=="NQTDB-dry-multiworld-faction-1"
        and not (path.verifiedDryFeeder or path.openMapCrossZoneProjection or path.coldForwardWaypoint
            or path.continentProjectionCarrier or path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.questSurveyPhase or path.signedAlternative or path.caveStaging
            or path.gromgolApproach or path.freewindApproach or path.durotarFloorArc or path.teldrassilFloorArc)
        and finite(goal.map) and goal.map==zone and fraction(goal.x,goal.y)) then return end
    local buildRead=GetBuildInfo
    local _,build=call(buildRead)
    if build~="71139" and build~="71309" and build~="71346" then return end
    local kinds=Enum and Enum.UIMapType
    local continent,zoneKind=kinds and kinds.Continent or 2,kinds and kinds.Zone or 3
    if not (typed(zone,zoneKind,parent) and typed(parent,continent,947) and typed(id,continent,947)) then return end
    local vertices=path.waypoints
    if not (clean(vertices) and type(vertices)=="table" and #vertices>=2 and #vertices<=128) then return end
    for i=1,#vertices do
        local pt=vertices[i]
        if not (clean(pt) and type(pt)=="table" and clean(pt.map) and pt.map==zone and fraction(pt.x,pt.y)) then return end
    end
    local side=call(UnitFactionGroup,"player")
    local best,position,forward,vector,body=maps.GetBestMapForUnit,maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos,CreateVector2D,UnitPosition
    local info,walk,match=maps.GetMapInfo,AT.GetWalkingTravelSuspension,AT.DoesPublishedWaypointMatch
    local isTown,isGuide=AT.IsActiveTownServiceWaypoint,AT.IsLevelGuideNativeWaypoint
    local ground=AT.IsRecoveredWaypointOriginGround
    local owner,epoch=call(old.epochRead)
    if not ((side=="Alliance" or side=="Horde") and call(best,"player")==zone
        and controllerWalkPhase() and call(InCombatLockdown)==false and call(walk)==nil
        and call(old.has)==true and rawequal(owner,old.pinOwner) and epoch==old.pinEpoch
        and call(match,path,nil,zone)==true) then return end
    local pin=call(old.pinRead)
    if not (sameTravelPoint(pin,goal) and call(isTown,pin)==false
        and (ordinaryStockNil(isGuide) or call(isGuide,pin)==false)) then return end
    -- A hidden, changed, or wrong-floor player sample isn't positive
    -- ownership of this ordinary walking layer. Sample once, only here.
    local u,v=travelXY(call(position,zone,"player"))
    local x,y,z,world=call(body,"player")
    if not (fraction(u,v) and finite(x) and finite(y) and finite(z) and finite(world)
        and (parent==1414 and world==1 or parent==1415 and world==0)) then return end
    local physical,p=call(forward,zone,call(vector,u,v))
    local a,b=travelXY(p)
    if not (finite(physical) and physical==world and finite(a) and finite(b) and (a-x)^2+(b-y)^2<=.10^2
        and call(ground,{map=zone,x=u,y=v},world,x,y,z)==true) then return end
    local current,revision=call(old.epochRead)
    if not (rawequal(current,owner) and revision==epoch and call(match,path,nil,zone)==true
        and rawequal(AT.char,old.character) and rawequal(AT.db,old.settings)
        and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and ordinaryStockNil(rawget(AT.char,"townServicePin"))
        and rawequal(WorldMapFrame,map) and rawequal(map.IsVisible,old.show) and call(old.show,map)==true
        and rawequal(map.GetMapID,old.display) and call(old.display,map)==id
        and rawequal(map.GetCanvas,old.getCanvas) and rawequal(call(old.getCanvas,map),host)
        and rawequal(map.ScrollContainer,port) and rawequal(port.Child,host)
        and rawequal(C_Map,maps) and rawequal(maps.GetMapInfo,info) and rawequal(maps.GetBestMapForUnit,best)
        and rawequal(maps.GetPlayerMapPosition,position) and rawequal(maps.GetWorldPosFromMapPos,forward)
        and rawequal(CreateVector2D,vector) and rawequal(UnitPosition,body) and rawequal(GetBuildInfo,buildRead)
        and call(UnitFactionGroup,"player")==side and controllerWalkPhase() and call(InCombatLockdown)==false
        and rawequal(old.has,maps.HasUserWaypoint) and call(old.has)==true and rawequal(old.get,maps.GetUserWaypoint)
        and rawequal(old.pinRead,AT.GetNativeUserWaypoint) and sameTravelPoint(call(old.pinRead),pin)
        and rawequal(old.epochRead,AT.GetSignedOverviewPinEpoch) and rawequal(match,AT.DoesPublishedWaypointMatch)
        and rawequal(walk,AT.GetWalkingTravelSuspension) and call(walk)==nil
        and rawequal(ground,AT.IsRecoveredWaypointOriginGround)
        and rawequal(isTown,AT.IsActiveTownServiceWaypoint) and rawequal(isGuide,AT.IsLevelGuideNativeWaypoint)
        and ordinaryStockNil(OpenMapAPI) and ordinaryStockNil(OpenMap) and ordinaryStockNil(MapWiseAPI)
        and stockChartInk.paint==old and rawequal(overlay,art) and rawequal(canvas,host)
        and projectedPath==path and projectedMap==old.id and worldRouteDisplay=="walking path (Blizzard)"
        and not (modeWake.lease or modeWake.serving or stitchedWake.pending)) then return end
    call(art.Hide,art)
    worldRouteDisplay="stock waypoint chart changed"
    return true
end

function AT.RefreshStockChartRouteInk(map,snapshot,capture)
    if stockChartInk.serving or stockChartInk.returning then return end
    local old=stockChartInk.paint
    if not old then return stockChartInk.returnToRoute(map,snapshot,capture) end
    stockChartInk.returnLease=nil
    if not (old.map==map and old.path==snapshot.path
        and rawequal(map,WorldMapFrame) and rawequal(old.show,map.IsVisible)
        and rawequal(old.display,map.GetMapID) and rawequal(old.getCanvas,map.GetCanvas)) then return end
    local id=call(old.display,map)
    if not (finite(id) and id>0 and id%1==0 and id~=old.id) then return end
    local selected=snapshot.selected
    if not (clean(selected) and type(selected)=="table" and finite(selected.map)) then return end
    local zone=selected.map
    local cross=call(AT.GetSignedCrossAtlasPaintProof,snapshot.path)
    if cross and cross.goal.map==zone and (old.id==zone and id==cross.map or old.id==cross.map and id==zone) then
        return stockChartInk.sibling(old,map,snapshot,capture,id,cross)
    end
    local maps=C_Map
    if not clean(maps) or type(maps)~="table" then return end
    local info,canvasHost=maps.GetMapInfo,old.canvas
    local forward,inverse,vector=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,CreateVector2D
    local priorID=old.id
    local kinds=Enum and Enum.UIMapType
    local function typed(i,kind,parent)
        local row=call(info,i)
        return clean(row) and type(row)=="table" and finite(rawget(row,"mapID"))
            and rawget(row,"mapID")==i and finite(rawget(row,"mapType")) and rawget(row,"mapType")==kind
            and finite(rawget(row,"parentMapID")) and rawget(row,"parentMapID")==parent
    end
    local row=call(info,zone)
    local parent=clean(row) and type(row)=="table" and rawget(row,"parentMapID")
    if not finite(parent) or (parent~=1414 and parent~=1415) then return end
    local unrelated=parent==1414 and 1415 or 1414
    local positive=(old.id==zone and id==parent) or (old.id==parent and id==zone)
    local opposite=priorID==zone and id==unrelated
    if not cross and (old.id==zone or old.id==parent) and id==unrelated
        and stockChartInk.withdrawLocal(old,map,snapshot,zone,parent,id,typed) then return end
    if not (positive or (old.id==zone or old.id==parent) and id==unrelated) or opposite then
        -- The current route is still valid, but its old zone pixels cannot
        -- stay on a different sibling canvas. Withdraw only this painted
        -- Stock waypoint preview; the existing route poll owns all drawing.
        if (id==zone or priorID==zone) and ordinaryStockNil(old.api) and ordinaryStockNil(old.addon)
            and ordinaryStockNil(OpenMapAPI) and ordinaryStockNil(OpenMap) and ordinaryStockNil(MapWiseAPI)
            and not modeWake.lease and not modeWake.serving and not stitchedWake.pending
            and clean(AT.char) and type(AT.char)=="table" and ordinaryStockNil(rawget(AT.char,"townServicePin"))
            and rawequal(old.character,AT.char) and rawequal(old.settings,AT.db) and old.pinOwner
            and rawequal(old.pinRead,AT.GetNativeUserWaypoint) and rawequal(old.epochRead,AT.GetSignedOverviewPinEpoch)
            and rawequal(old.has,maps.HasUserWaypoint) and rawequal(old.get,maps.GetUserWaypoint)
            and finite(old.pinEpoch) and measurable(map) and measurable(canvasHost) and call(old.show,map)==true and rawequal(call(old.getCanvas,map),canvasHost) then
            local path=snapshot.path
            local source=call(maps.GetBestMapForUnit,"player")
            local zoneKind=kinds and kinds.Zone or 3
            local vertices=clean(path) and type(path)=="table" and path.waypoints
            local terminal=clean(vertices) and type(vertices)=="table" and vertices[#vertices]
            local buildRead=GetBuildInfo
            local _,build
            if opposite then _,build=call(buildRead) end
            local knownOpposite=opposite and (build=="71139" or build=="71309" or build=="71346")
                and typed(unrelated,kinds and kinds.Continent or 2,947)
            if finite(source) and source~=zone
                and (priorID==source and id==zone or priorID==zone and id==source or knownOpposite)
                and clean(vertices) and type(vertices)=="table" and #vertices>=2 and path.roadAware==false
                and clean(vertices[1]) and type(vertices[1])=="table" and vertices[1].map==source
                and clean(terminal) and type(terminal)=="table" and (terminal.map==source or terminal.map==zone)
                and fraction(terminal.x,terminal.y) and fraction(selected.x,selected.y)
                and typed(source,zoneKind,parent) and typed(zone,zoneKind,parent)
                and typed(parent,kinds and kinds.Continent or 2,947) then
                -- A verified border contour can store its terminal in the
                -- origin chart. Compare the original physical point, never draw it here.
                local world,a=call(forward,zone,call(vector,selected.x,selected.y))
                local endWorld,b=call(forward,terminal.map,call(vector,terminal.x,terminal.y))
                local ax,ay=call(function()return a:GetXY() end)
                local bx,by=call(function()return b:GetXY() end)
                local exact=finite(world) and world==(parent==1415 and 0 or 1) and endWorld==world
                    and finite(ax) and finite(ay) and finite(bx) and finite(by) and (ax-bx)^2+(ay-by)^2<=.10^2
                -- Passive reads only. A current raw position may be refused;
                -- don't invoke the routing resolver or write/reaffirm its owner.
                local guide=AT.IsLevelGuideNativeWaypoint
                local pin=exact and call(old.has)==true and call(old.pinRead)
                local regular=sameTravelPoint(pin,selected) and clean(guide)
                    and (guide==nil or call(guide,pin)==false)
                local owner,epoch
                if regular then owner,epoch=call(old.epochRead) end
                if regular and rawequal(owner,old.pinOwner) and epoch==old.pinEpoch
                    and call(AT.DoesPublishedWaypointMatch,path,nil,zone)==true
                    and stockChartInk.paint==old and old.id==priorID
                    and not modeWake.lease and not modeWake.serving and not stitchedWake.pending
                    and rawequal(old.character,AT.char) and rawequal(old.settings,AT.db)
                    and ordinaryStockNil(rawget(AT.char,"townServicePin")) and rawequal(guide,AT.IsLevelGuideNativeWaypoint)
                    and rawequal(old.pinRead,AT.GetNativeUserWaypoint) and rawequal(old.epochRead,AT.GetSignedOverviewPinEpoch)
                    and rawequal(old.has,maps.HasUserWaypoint) and rawequal(old.get,maps.GetUserWaypoint)
                    and rawequal(C_Map,maps) and rawequal(WorldMapFrame,map)
                    and measurable(map) and measurable(canvasHost)
                    and rawequal(map.IsVisible,old.show) and rawequal(map.GetMapID,old.display)
                    and rawequal(map.GetCanvas,old.getCanvas) and rawequal(maps.GetMapInfo,info)
                    and ordinaryStockNil(OpenMapAPI) and ordinaryStockNil(OpenMap) and ordinaryStockNil(MapWiseAPI)
                    and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(vector,CreateVector2D)
                    and call(old.show,map)==true and call(old.display,map)==id
                    and rawequal(call(old.getCanvas,map),canvasHost)
                    and (not opposite or knownOpposite and rawequal(buildRead,GetBuildInfo)
                        and select(2,call(buildRead))==build and call(maps.GetBestMapForUnit,"player")==source
                        and typed(source,zoneKind,parent) and typed(zone,zoneKind,parent)
                        and typed(parent,kinds and kinds.Continent or 2,947)
                        and typed(unrelated,kinds and kinds.Continent or 2,947)) then
                    -- Do not carry the old destination-zone ink onto the
                    -- positively different continent. The minimap and
                    -- walking solver still own the same exact route.
                    local returnLease
                    if knownOpposite and cross and cross.map==source and cross.goal.map==zone then
                        local valid=call(capture,snapshot,nil,cross)
                        if type(valid)=="function" and call(valid)==true and stockChartInk.paint==old
                            and call(old.display,map)==id and rawequal(call(old.getCanvas,map),canvasHost) then
                            returnLease={old=old,cross=cross,opposite=unrelated,maps=maps,info=info,
                                build=build,buildRead=buildRead,continentKind=kinds and kinds.Continent or 2}
                        end
                    end
                    AT.HideWorldQuestRoute("world-map chart changed; awaiting repaint")
                    stockChartInk.returnLease=returnLease
                    return
                end
            end
        end
        if not opposite then return end
    end
    local api,addon,wise=OpenMapAPI,OpenMap,MapWiseAPI
    if not (ordinaryStockNil(wise) and clean(api) and clean(addon) and rawequal(api,old.api) and rawequal(addon,old.addon)) then return end
    local module,resolve,reader,show,stitching,ownView,dungeonView
    if not (ordinaryStockNil(api) and ordinaryStockNil(addon)) then
        if not (clean(api) and type(api)=="table" and finite(api.major) and api.major==1
            and finite(api.version) and api.version==7 and clean(addon) and type(addon)=="table") then return end
        resolve,show,stitching=addon.GetModule,api.Showing,api.IsStitched
        module=call(resolve,addon,"worldmap",true)
        if not clean(module) or type(module)~="table" then return end
        reader,ownView,dungeonView=module.WaypointPoint,module.OwnViewOn,module.DungeonViewShown
        if not clean(reader) or type(reader)~="function" then return end
    end
    local function current()
        return stockChartInk.paint==old and old.id==priorID and old.path==snapshot.path
            and rawequal(WorldMapFrame,map) and measurable(map) and measurable(canvasHost)
            and rawequal(map.IsVisible,old.show) and call(old.show,map)==true
            and rawequal(map.GetMapID,old.display) and call(old.display,map)==id
            and rawequal(map.GetCanvas,old.getCanvas) and rawequal(call(old.getCanvas,map),canvasHost)
            and rawequal(C_Map,maps) and rawequal(maps.GetMapInfo,info)
            and rawequal(maps.GetWorldPosFromMapPos,forward) and rawequal(maps.GetMapPosFromWorldPos,inverse)
            and rawequal(CreateVector2D,vector)
            and typed(zone,kinds and kinds.Zone or 3,parent)
            and typed(parent,kinds and kinds.Continent or 2,947)
            and (positive or typed(unrelated,kinds and kinds.Continent or 2,947))
            and ordinaryStockNil(MapWiseAPI) and clean(OpenMapAPI) and clean(OpenMap)
            and rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon)
            and (not module or finite(api.major) and api.major==1 and finite(api.version) and api.version==7
                and rawequal(api.Showing,show) and call(show)==false and rawequal(api.IsStitched,stitching)
                and call(stitching)==false and rawequal(addon.GetModule,resolve)
                and rawequal(call(resolve,addon,"worldmap",true),module) and rawequal(module.WaypointPoint,reader)
                and rawequal(module.OwnViewOn,ownView) and call(ownView)==false
                and rawequal(module.DungeonViewShown,dungeonView) and call(dungeonView)==false)
    end
    if not current() then return end
    local valid=call(capture,snapshot,reader)
    if type(valid)~="function" then return end
    local function witness()
        return current() and call(valid)==true and current()
    end
    if not witness() then return end
    if not positive then
        suspendWorldProjection("path outside view or projection unavailable")
        return
    end
    stockChartInk.serving={snapshot=snapshot,witness=witness}
    local ok=pcall(AT.RenderWorldQuestRoute,"routed",-1,snapshot)
    stockChartInk.serving=nil
    if not ok then suspendWorldProjection("world-map chart projection unavailable") end
end


function modeWake.clear()
    local r=modeWake.lease
    if not r then return end
    modeWake.lease=nil
    pcall(r.unregister,r,"OpenMap_Showing")
end
AT.ClearVisibleRouteModeLease=modeWake.clear

-- A controller style change leaves the world map open. The public
-- notice is only a wake: both the now-visible host and the exact
-- already-published direct pin must prove themselves independently.
function modeWake.basis(r)
    local map,api,mod=r.map,r.api,r.module
    return clean(MapWiseAPI) and MapWiseAPI==nil and rawequal(map,WorldMapFrame)
        and measurable(map) and rawequal(r.visible,map.IsVisible) and call(r.visible,map)==true
        and rawequal(r.chart,map.GetMapID) and call(r.chart,map)==r.id
        and rawequal(r.getCanvas,map.GetCanvas) and rawequal(r.scroll,map.ScrollContainer)
        and measurable(r.scroll) and rawequal(r.stock,r.scroll.Child)
        and rawequal(call(r.getCanvas,map),r.stock) and measurable(r.stock)
        and rawequal(r.alpha,r.stock.GetAlpha) and rawequal(r.stockVisible,r.stock.IsVisible)
        and rawequal(api,OpenMapAPI) and finite(api.major) and api.major==1 and finite(api.version) and api.version==7
        and rawequal(r.show,api.Showing) and rawequal(r.stitched,api.IsStitched) and call(r.stitched)==false
        and rawequal(r.getPad,api.GetPadMap) and rawequal(r.toWorld,api.WorldFromMap)
        and rawequal(r.fromWorld,api.MapFromWorld) and rawequal(r.register,api.RegisterCallback)
        and rawequal(r.unregister,api.UnregisterCallback) and clean(OpenMap) and rawequal(r.addon,OpenMap)
        and rawequal(r.resolve,r.addon.GetModule) and rawequal(mod,call(r.resolve,r.addon,"worldmap",true))
        and rawequal(r.waypoint,mod.WaypointPoint) and rawequal(r.padOn,mod.PadViewOn)
        and rawequal(r.ownView,mod.OwnViewOn) and call(r.ownView)==false
        and rawequal(r.dungeon,mod.DungeonViewShown) and call(r.dungeon)==false
        and rawequal(r.paint,AT.RenderWorldQuestRoute)
end

function modeWake.host(r,v)
    if (v~=false and v~="pad") or not modeWake.basis(r) or call(r.show)~=v then return end
    local pad
    if v=="pad" then
        if call(r.alpha,r.stock)~=0 or call(r.padOn)~=true then return end
        pad=controllerSurface(r.map)
        if not (pad and rawequal(pad.api,r.api) and rawequal(pad.module,r.module)) then return end
    else
        local ok,a,b,c,d,e=pcall(r.getPad)
        if not (ok and clean(a) and a==nil and clean(b) and b==nil and clean(c) and c==nil
            and clean(d) and d==nil and clean(e) and e==nil
            and call(r.padOn)==false and call(r.alpha,r.stock)==1 and call(r.stockVisible,r.stock)==true) then return end
    end
    local frame,port=pad and pad.host or r.stock,pad and pad.port or r.scroll
    local w,h=call(frame.GetWidth,frame),call(frame.GetHeight,frame)
    if not (finite(w) and w>=1 and finite(h) and h>=1) then return end
    local bounds
    if pad then
        bounds={controllerBounds(pad,w,h)}
        if not bounds[1] then return end
    else
        local a,b,c,d=call(port.GetRect,port)
        local x,y,i,j=call(frame.GetRect,frame)
        local s,t=call(port.GetEffectiveScale,port),call(frame.GetEffectiveScale,frame)
        if not (finite(a) and finite(b) and finite(c) and c>0 and finite(d) and d>0
            and finite(x) and finite(y) and finite(i) and math.abs(i-w)<=.02
            and finite(j) and math.abs(j-h)<=.02 and finite(s) and s>0 and finite(t) and t>0) then return end
        bounds={a,b,c,d,x,y,i,j,s,t}
    end
    return {frame=frame,port=port,w=w,h=h,bounds=bounds,pad=pad}
end

function modeWake.sameHost(a,b)
    if not (a and b and rawequal(a.frame,b.frame) and rawequal(a.port,b.port)
        and a.w==b.w and a.h==b.h and #a.bounds==#b.bounds) then return false end
    if (a.pad or b.pad) and not (sameControllerBasis(a.pad,b.pad)
        and a.pad.u==b.pad.u and a.pad.v==b.pad.v and a.pad.zoom==b.pad.zoom and a.pad.top==b.pad.top) then return false end
    for i=1,#a.bounds do if a.bounds[i]~=b.bounds[i] then return false end end
    return true
end

function modeWake.shape(path)
    local points,cost=path.waypoints,path.cumulativeYards
    if not (clean(points) and type(points)=="table" and clean(cost) and type(cost)=="table"
        and #points>=2 and #points<=128 and #points==#cost and finite(path.yards) and cost[#cost]==path.yards) then return end
    local record={path=path,points=points,cost=cost,yards=path.yards}
    local prior
    for i,p in ipairs(points) do
        local n=cost[i]
        if not (clean(p) and type(p)=="table" and finite(p.map) and fraction(p.x,p.y)
            and finite(n) and (i==1 and n==0 or prior and n>=prior)) then return end
        prior=n
        record[i]={point=p,id=p.map,x=p.x,y=p.y,cost=n}
    end
    if #record~=#points then return end
    return record
end

function modeWake.sameShape(r)
    local p=r.path
    if not (rawequal(r.points,p.waypoints) and rawequal(r.cost,p.cumulativeYards)
        and r.yards==p.yards and #r==#r.points and #r==#r.cost) then return false end
    for i,a in ipairs(r) do
        local b=r.points[i]
        if not rawequal(b,a.point) or not finite(b.map) or b.map~=a.id or not fraction(b.x,b.y)
            or b.x~=a.x or b.y~=a.y or not finite(r.cost[i]) or r.cost[i]~=a.cost then return false end
    end
    return true
end

function modeWake.wake(r,event,v)
    if not rawequal(modeWake.lease,r) or modeWake.serving or event~="OpenMap_Showing"
        or not clean(v) or v~=false and v~="pad" or v==r.view or r.remaining<=0 then return end
    local current=call(r.show)
    if current~=v then return end
    local new=modeWake.host(r,v)
    local origin=r.prior
    if not (new and origin and not rawequal(new.frame,origin.frame) and origin.frame==canvas
        and rawequal(r.snapshot.path,projectedPath) and overlay and call(overlay.IsShown,overlay)==true
        and modeWake.sameShape(r.shape)) then
        modeWake.clear()
        return
    end
    r.remaining=r.remaining-1
    local cross=call(AT.GetSignedCrossAtlasPaintProof,r.snapshot.path)
    local witness=call(r.capture,r.snapshot,r.waypoint,cross)
    local function valid()
        return rawequal(modeWake.lease,r) and call(witness)==true
            and modeWake.sameHost(new,modeWake.host(r,v)) and modeWake.sameShape(r.shape)
    end
    if not valid() then
        suspendWorldProjection("map mode route no longer verified")
        return
    end
    modeWake.serving={snapshot=r.snapshot,witness=valid,pad=v=="pad",cross=cross}
    local ok=pcall(r.paint,"routed",-1,r.snapshot)
    modeWake.serving=nil
    if not ok or not valid() then suspendWorldProjection("map mode route no longer verified");return end
    if canvas~=new.frame or worldRouteDisplay~=(v=="pad" and "walking path (OpenMap controller)" or "walking path (Blizzard)") then
        modeWake.clear()
        return
    end
    r.view,r.prior=v,new
    if r.remaining==0 then modeWake.clear() end
end

-- Install at most one lease on the existing full periodic paint.
-- Cheap basis bookkeeping only: the expensive signed proof is lazy.
function AT.UpdateVisibleRouteModeLease(s,capture)
    local r=modeWake.lease
    if not (s and type(capture)=="function" and clean(s) and type(s)=="table" and s.quest==-1
        and clean(s.selected) and type(s.selected)=="table" and finite(s.selected.map)
        and clean(s.path) and type(s.path)=="table" and s.path==projectedPath and not (stitch or mapWise)
        and (worldRouteDisplay=="walking path (Blizzard)" or worldRouteDisplay=="walking path (OpenMap controller)")) then
        modeWake.clear();return
    end
    if r and rawequal(r.prior.frame,canvas) and rawequal(r.shape.path,s.path)
        and rawequal(r.capture,capture) and r.id==s.selected.map and rawequal(r.map,WorldMapFrame)
        and rawequal(r.api,OpenMapAPI) and rawequal(r.addon,OpenMap)
        and rawequal(r.show,r.api.Showing) and call(r.show)==r.view then
        r.snapshot,r.remaining=s,2
        return
    end
    modeWake.clear()
    local map,api,addon=WorldMapFrame,OpenMapAPI,OpenMap
    if not (clean(MapWiseAPI) and MapWiseAPI==nil and measurable(map) and clean(api) and type(api)=="table"
        and finite(api.major) and api.major==1 and finite(api.version) and api.version==7
        and clean(addon) and type(addon)=="table" and type(api.Showing)=="function" and type(api.IsStitched)=="function"
        and type(api.GetPadMap)=="function" and type(api.RegisterCallback)=="function"
        and type(api.UnregisterCallback)=="function" and type(map.GetCanvas)=="function") then return end
    local scroll=map.ScrollContainer
    local stock=measurable(scroll) and scroll.Child
    local mod=call(addon.GetModule,addon,"worldmap",true)
    if not (measurable(stock) and type(stock.GetAlpha)=="function" and type(stock.IsVisible)=="function"
        and clean(mod) and type(mod)=="table" and type(mod.PadViewOn)=="function"
        and type(mod.WaypointPoint)=="function") then return end
    local v=call(api.Showing)
    if (v==false and worldRouteDisplay~="walking path (Blizzard)")
        or (v=="pad" and worldRouteDisplay~="walking path (OpenMap controller)") or v~=false and v~="pad" then return end
    local shape=modeWake.shape(s.path)
    if not shape then return end
    r={map=map,visible=map.IsVisible,chart=map.GetMapID,id=s.selected.map,getCanvas=map.GetCanvas,
        scroll=scroll,stock=stock,alpha=stock.GetAlpha,stockVisible=stock.IsVisible,api=api,addon=addon,
        resolve=addon.GetModule,module=mod,waypoint=mod.WaypointPoint,ownView=mod.OwnViewOn,dungeon=mod.DungeonViewShown,
        padOn=mod.PadViewOn,show=api.Showing,stitched=api.IsStitched,getPad=api.GetPadMap,
        toWorld=api.WorldFromMap,fromWorld=api.MapFromWorld,shape=shape,
        register=api.RegisterCallback,unregister=api.UnregisterCallback,paint=AT.RenderWorldQuestRoute,
        capture=capture,snapshot=s,view=v,remaining=2}
    r.prior=modeWake.host(r,v)
    if not (r.prior and rawequal(r.prior.frame,canvas)) then return end
    modeWake.lease=r
    local ok=pcall(r.register,r,"OpenMap_Showing",function(event,mode)
        local called=pcall(modeWake.wake,r,event,mode)
        if not called and rawequal(modeWake.lease,r) then
            modeWake.serving=nil
            suspendWorldProjection("map mode route no longer verified")
        end
    end)
    if not ok then modeWake.clear() end
end

-- A travel-only legend has no walking art. Retire just the matching
-- duplicate when Transit consumes the current floating-card dismissal.
function AT.HideDismissedStockTravelLegend()
    local r=stockTravelLegend
    if r and r.canvas==canvas and r.overlay==overlay and r.map==WorldMapFrame
        and worldRouteDisplay=="travel advice only" and call(AT.IsStockTravelLegDismissed,r.leg)==true then
        stockChartInk.resetCaption()
        legend:SetText("")
        overlay:Hide()
        worldRouteDisplay="stock travel advice dismissed"
        stockTravelLegend=nil
    end
end

-- OpenMap 0.8.19.2 does not stitch Micro charts. Showing()==false
-- also describes a closed map, and its dungeon art has a separate owner.
-- Pin this read-only witness to a single paint on the visible stock child.
function stockChartInk.childOwner(map,host,port,kind,pinMap,rawChild)
    local api,addon,maps=OpenMapAPI,OpenMap,C_Map
    if not ordinaryStockNil(MapWiseAPI) then return end
    if ordinaryStockNil(api) and ordinaryStockNil(addon) then
        return function()
            return ordinaryStockNil(OpenMapAPI) and ordinaryStockNil(OpenMap) and ordinaryStockNil(MapWiseAPI)
        end
    end
    if not (clean(api) and type(api)=="table" and clean(addon) and type(addon)=="table") then return end
    local release,resolve=addon.version,addon.GetModule
    if not (clean(release) and (release=="0.8.19.2" or release=="v0.8.19.2")) then return end
    local mod=call(resolve,addon,"worldmap",true)
    if type(mod)~="table" then return end
    local showing,stitched,pad,view=api.Showing,api.IsStitched,api.GetPadMap,api.GetView
    local own,dungeon,padShown,pin=mod.OwnViewOn,mod.DungeonViewShown,mod.PadViewShown,mod.WaypointPoint
    local has,get,read,revision=maps.HasUserWaypoint,maps.GetUserWaypoint,AT.GetNativeUserWaypoint,AT.GetSignedOverviewPinEpoch
    local owner,epoch=call(revision)
    if not (finite(epoch) and epoch>=0 and type(pin)=="function" and type(get)=="function") then return end
    local function empty(ok,a,b,c,d,e)
        return ok and ordinaryStockNil(a) and ordinaryStockNil(b) and ordinaryStockNil(c)
            and ordinaryStockNil(d) and ordinaryStockNil(e)
    end
    -- The pinned module returns zero values when neither pin exists.
    local function noMarker(ok,...)
        return ok and select("#",...)==0
    end
    local function target()
        local now,rev=call(revision)
        if not (rawequal(now,owner) and rev==epoch) then return false end
        if kind~="waypoint" then
            return owner==nil and call(has)==false and empty(pcall(get)) and noMarker(pcall(pin))
        end
        -- Never infer a native placement from the addon's mirror. Require
        -- the existing published walk, raw point and current placement epoch.
        local raw=call(read)
        local point=owner and owner.placement
        -- A native pin inside this exact outdoor child has a raw chart
        -- distinct from the normalized zone used by the solved dry graph.
        -- The mirror must still match the actual native placement, not the
        -- normalized destination. The caller separately verifies the same
        -- published walk, child floor and reciprocal projection at commit.
        local rawMap=raw and raw.map
        if not (point and epoch>0 and owner.epoch==epoch and rawequal(owner.owner,AT.char)
            and rawequal(owner.maps,maps) and rawequal(owner.has,has) and rawequal(owner.get,get)
            and call(has)==true and finite(rawMap) and (rawMap==pinMap or rawMap==rawChild)
            and finite(point.map) and point.map==rawMap
            and fraction(raw.x,raw.y) and raw.x==point.x and raw.y==point.y) then return false end
        local ok,m,x,y,owned=pcall(pin)
        return ok and finite(m) and m==rawMap and finite(x) and finite(y)
            and x==raw.x and y==raw.y and clean(owned) and owned==false
    end
    return function()
        return ordinaryStockNil(MapWiseAPI) and rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
            and clean(addon.version) and addon.version==release and finite(api.major) and api.major==1
            and finite(api.version) and api.version==7 and rawequal(resolve,addon.GetModule)
            and rawequal(mod,call(resolve,addon,"worldmap",true))
            and rawequal(showing,api.Showing) and rawequal(stitched,api.IsStitched)
            and rawequal(pad,api.GetPadMap) and rawequal(view,api.GetView)
            and rawequal(own,mod.OwnViewOn) and rawequal(dungeon,mod.DungeonViewShown)
            and rawequal(padShown,mod.PadViewShown) and rawequal(pin,mod.WaypointPoint)
            and rawequal(has,maps.HasUserWaypoint) and rawequal(get,maps.GetUserWaypoint)
            and rawequal(read,AT.GetNativeUserWaypoint) and rawequal(revision,AT.GetSignedOverviewPinEpoch)
            and call(map.IsShown,map)==true and rawequal(call(host.GetParent,host),port)
            and call(host.GetAlpha,host)==1 and call(port.GetAlpha,port)==1
            and call(showing)==false and call(stitched)==false and call(own)==false
            and call(dungeon)==false and call(padShown)==false and empty(pcall(pad)) and empty(pcall(view))
            and target()
    end
end

-- Only the outdoor child the player is actually standing in can borrow
-- its zone's solved dry walk. A displayed child alone is not floor proof.
function stockChartInk.outdoorChild(map,id,zone,snapshot,quest,kind)
    local maps,path=C_Map,snapshot.path
    local version,build=call(GetBuildInfo)
    if not (version=="1.60.1" and (build=="71542" or build==71542 or build=="71619" or build==71619)
        and path.current71542Graph==true and path.roadAware==false and not snapshot.caveStaging
        and finite(zone) and id~=zone and call(AT.GetOutdoorMicroRouteParent,id)==zone
        and call(maps.GetBestMapForUnit,"player")==id and controllerWalkPhase()) then return end
    local host,port=call(map.GetCanvas,map),map.ScrollContainer
    if not (measurable(host) and measurable(port) and rawequal(port.Child,host)
        and call(host.IsVisible,host)==true and call(port.IsVisible,port)==true) then return end
    local selected=snapshot.selected
    if not (selected and finite(selected.map) and fraction(selected.x,selected.y)) then return end
    local targetMap=selected.map
    local remote=targetMap~=zone
    local owns=stockChartInk.childOwner(map,host,port,kind,targetMap,not remote and id or nil)
    if not owns then return end
    local ready,guideWitness
    if kind=="guide" then
        local q,m,x,y=call(AT.GetLevelGuideRoutePoint)
        if remote or q~=quest or m~=zone or x~=selected.x or y~=selected.y then return end
        guideWitness=call(AT.ReadLevelGuideOwnedChildPickup,quest,id,zone)
        if type(guideWitness)~="function" or call(guideWitness)~=true then return end
    elseif (kind=="turn-in" or kind=="hud") and call(AT.IsQuestTurnInNavigation,quest)==true then
        local source=kind=="hud" and "hud"
            or call(AT.CaptureCurrentDirectQuestOwner,quest,"order",true) and "order"
            or call(AT.CaptureCurrentDirectQuestOwner,quest,"selected",true) and "selected" or "watched"
        ready=call(AT.CaptureCurrentReadyNativeRecipient,quest,source)
        if not (ready and ready.id==quest and sameTravelPoint(ready,selected)
            and call(ready.current)==true) then return end
    end
    local function lit(f)
        local a=call(f.GetEffectiveAlpha or f.GetAlpha,f)
        return finite(a) and a>0
    end
    local fwd,inv,pose,meta,body,vec=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,
        maps.GetPlayerMapPosition,maps.GetMapInfo,UnitPosition,CreateVector2D
    local function record(m,t,parent)
        local r=call(meta,m)
        if type(r)~="table" then return false end
        local key,k,p,flags=rawget(r,"mapID"),rawget(r,"mapType"),rawget(r,"parentMapID"),rawget(r,"flags")
        return finite(key) and key==m and finite(k) and k==t and finite(p) and p==parent and clean(flags)
            and (flags==nil or finite(flags) and flags>=0 and flags%1==0
            and math.floor(flags/128)%2==0 and math.floor(flags/1048576)%2==0)
    end
    local X,Y,Z,world=call(body,"player")
    if not (finite(X) and finite(Y) and (X~=0 or Y~=0) and finite(Z) and Z~=0 and finite(world)) then return end
    local root=world==0 and 1415 or world==1 and 1414 or world==2991 and zone==2521 and 947
    if not root then return end
    local function physical(m,u,v)
        if not fraction(u,v) then return end
        local w,p=call(fwd,m,call(vec,u,v))
        if w~=world or not p then return end
        local x,y=call(p.GetXY,p)
        if finite(x) and finite(y) and (x~=0 or y~=0) then return x,y,p end
    end
    local function onChild(pt)
        if not pt or pt.map~=zone then return end
        local x,y,p=physical(zone,pt.x,pt.y)
        if not p then return end
        local dst,q=call(inv,world,p,id)
        if dst~=id or not q then return end
        local a,b=call(q.GetXY,q)
        local A,B=physical(id,a,b)
        if A and (A-x)^2+(B-y)^2<=.10^2 then return a,b end
    end
    local u,v,why=call(AT.GetWaypointPlayerCoordinates,zone,true)
    if why or not fraction(u,v) then return end
    local origin={map=zone,x=u,y=v}
    local function current()
        if not (rawequal(map,WorldMapFrame) and rawequal(maps,C_Map) and rawequal(body,UnitPosition)
            and rawequal(pose,maps.GetPlayerMapPosition) and rawequal(meta,maps.GetMapInfo)
            and rawequal(fwd,maps.GetWorldPosFromMapPos) and rawequal(inv,maps.GetMapPosFromWorldPos)
            and rawequal(vec,CreateVector2D) and call(map.IsVisible,map)==true and call(map.GetMapID,map)==id
            and rawequal(call(map.GetCanvas,map),host) and rawequal(map.ScrollContainer,port)
            and rawequal(port.Child,host) and lit(host) and lit(port) and call(host.IsVisible,host)==true and call(port.IsVisible,port)==true
            and owns() and call(maps.GetBestMapForUnit,"player")==id and record(id,5,zone) and record(zone,3,root)
            and controllerWalkPhase()) then return false end
        local nav,source=call(AT.GetWalkingNavigationID)
        if nav~=quest or source~=kind or not rawequal(path,snapshot.path) then return false end
        local goal=snapshot.selected
        if not (goal and goal.map==targetMap and sameTravelPoint(goal,selected) and fraction(goal.x,goal.y)) then return false end
        if remote and not ((world==0 or world==1) and record(targetMap,3,root)
            and call(AT.CheckPublishedDryWalk,path,quest,origin,goal,world,ready and ready.current or nil)==true) then return false end
        if kind=="waypoint" then
            local target,owner,raw=call(AT.GetSelectedUserWaypoint)
            if not (owner==nil and (raw==targetMap or not remote and raw==id) and sameTravelPoint(target,goal)
                and stockChartInk.pinMatch(snapshot,owner,raw)==true) then return false end
        elseif guideWitness then
            local q,m,x,y=call(AT.GetLevelGuideRoutePoint)
            if q~=quest or m~=zone or x~=goal.x or y~=goal.y or call(guideWitness)~=true then return false end
        elseif ready then
            -- A current native ready row, not an objective waypoint or a
            -- recorded NPC, owns the displayed local fraction of the route.
            if call(AT.IsQuestTurnInNavigation,quest)~=true or call(ready.current)~=true then return false end
        else
            local log=C_QuestLog
            if not (log and (kind=="selected" or kind=="nearby" or kind=="watched" or kind=="hud" or kind=="order")
                and call(log.IsOnQuest,quest)==true and call(AT.IsQuestTurnInNavigation,quest)==false) then return false end
            local m,x,y=call(log.GetNextWaypoint,quest)
            if not (m==targetMap and x==goal.x and y==goal.y) then
                local raw=not remote and m==id and call(AT.ReadCurrentChildObjectivePoint,quest,zone,kind,m,x,y)
                if not (raw and sameTravelPoint(raw,goal)) then return false end
            end
        end
        local a,b,c,w=call(body,"player")
        return a==X and b==Y and c==Z and w==world
    end
    if not current() then return end
    local px,py=onChild(origin)
    local pos=call(pose,id,"player")
    if not (px and pos) then return end
    local a,b=call(pos.GetXY,pos)
    if not (fraction(a,b) and math.abs(px-a)<=.000001 and math.abs(py-b)<=.000001) then return end
    if remote then
        -- current() checks the remote proof again at commit. onChild
        -- still projects only vertices belonging to the player's zone.
        return {project=onChild,current=current,host=host,localOnly=true}
    elseif AT.CheckPublishedDryWalk then
        local published=call(AT.CheckPublishedDryWalk,path,quest,origin)
        if not clean(published) or published~=true and not (published==false and type(snapshot.metricWitness)=="function"
            and lines and not lines.revoked and lines.walkPath==path and lines.canvasHost==host
            and call(snapshot.metricWitness)==true and call(AT.IsCommittedWalkPaintCurrent,path)==true) then return end
    else
        local api=call(AT.GetBundledWalkingAPI,origin,false)
        if not (api and path.navVersion and call(api.NavVersion)==path.navVersion) then return end
    end
    return {project=onChild,current=current,host=host}
end

-- Layered child chart rendering: native parent and current physical body
-- must round-trip into the child surface. Do not reuse the ordinary
-- outdoor child helper, which intentionally excludes indoor/multi-floor maps.
function stockChartInk.layeredChild(map,id,snapshot)
    local maps=C_Map
    local path=snapshot and snapshot.path
    if not path or not path.caveLayered or not map or call(map.IsVisible,map)~=true
        or call(map.GetMapID,map)~=id or call(maps.GetBestMapForUnit,"player")~=id
        or call(IsInInstance)~=false or call(AT.IsCavePathCurrent,path)~=true then return end
    local info=call(maps.GetMapInfo,id)
    if type(info)~="table" or info.mapType~=4 and info.mapType~=5 or not finite(info.parentMapID) then return end
    local host=call(map.GetCanvas,map)
    if not measurable(host) then return end
    local forward,inverse,body,vec=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,UnitPosition,CreateVector2D
    local X,Y,Z,W=call(body,"player")
    if not(finite(X) and finite(Y) and finite(W) and (W==0 or W==1)) then return end
    local function projectWorld(x,y)
        local m,v=call(inverse,W,call(vec,x,y),id)
        if m~=id or not v then return end
        local u,t=call(v.GetXY,v)
        if not fraction(u,t) then return end
        local w,q=call(forward,id,call(vec,u,t))
        if w~=W or not q then return end
        local a,b=call(q.GetXY,q)
        if finite(a) and finite(b) and (a-x)^2+(b-y)^2<=1 then return u,t end
    end
    local px,py=projectWorld(X,Y)
    local p=call(maps.GetPlayerMapPosition,id,"player")
    local u,v=call(p and p.GetXY,p)
    if not (px and fraction(u,v) and math.abs(px-u)<.00005 and math.abs(py-v)<.00005) then return end
    local function current()
        if not rawequal(maps,C_Map) or not rawequal(forward,maps.GetWorldPosFromMapPos)
            or not rawequal(inverse,maps.GetMapPosFromWorldPos) or not rawequal(body,UnitPosition)
            or not rawequal(vec,CreateVector2D) or call(map.IsVisible,map)~=true or call(map.GetMapID,map)~=id
            or call(map.GetCanvas,map)~=host or call(maps.GetBestMapForUnit,"player")~=id
            or call(IsInInstance)~=false or call(AT.IsCavePathCurrent,path)~=true then return false end
        local x,y,z,w=call(body,"player")
        return x==X and y==Y and z==Z and w==W
    end
    local function projectPoint(pt)
        if not pt or not finite(pt.map) or not fraction(pt.x,pt.y) then return end
        local w,p=call(forward,pt.map,call(vec,pt.x,pt.y))
        if w~=W or not p then return end
        local x,y=call(p.GetXY,p)
        if finite(x) and finite(y) then return projectWorld(x,y) end
    end
    return {host=host,project=projectPoint,current=current,localOnly=true,layered=true}
end
-- A scroll-child resize can temporarily leave one dimension cold even
-- while its actual, scaled canvas rectangle is still fully available.
-- Never substitute the previous size, a guessed chart or a different host.
-- GetRect may return no values during layout. Distinguish that case
-- from a failed, partial or restricted read before confirming the pair.
function stockChartInk.rectResult(ok,...)
    if not ok then return end
    if select("#",...)==0 then return nil,nil,nil,nil,true end
    local x,y,w,h=...
    if finite(x) and finite(y) and finite(w) and finite(h) and w>0 and h>0 then
        return x,y,w,h,false
    end
end
-- A stock scroll child may return no rectangle during a resize. Use
-- only current, independently measured edges. Never use a previous pan
-- or a partial, refused or secret rectangle as layout information.
function stockChartInk.edgeRect(f)
    if not measurable(f) or not stockChartInk.receipt(f.IsAnchoringSecret,f,false)
        or not stockChartInk.receipt(f.IsVisible,f,true) then return end
    local l,b=call(f.GetLeft,f),call(f.GetBottom,f)
    local r,t=call(f.GetRight,f),call(f.GetTop,f)
    local w,h=call(f.GetWidth,f),call(f.GetHeight,f)
    local scale=call(f.GetEffectiveScale,f)
    if finite(l) and finite(b) and finite(r) and finite(t) and finite(w) and finite(h)
        and finite(scale) and scale>0 and w>0 and h>0 and r>l and t>b
        and math.abs(r-l-w)<.001 and math.abs(t-b-h)<.001 then return l,b,w,h,scale end
end
function stockChartInk.sameEdges(f,x,y,w,h,scale)
    local l,b,a,c,s=stockChartInk.edgeRect(f)
    return l~=nil and x==l and y==b and w==a and h==c and scale==s
end
-- The stock canvas keeps its own scroll transform while layout is
-- pending. Hold only the already drawn, independently confirmed bank.
function stockChartInk.emptyRead(ok,...)
    return ok and select("#",...)==0
end
function stockChartInk.emptyLayout(f)
    return measurable(f) and stockChartInk.receipt(f.IsAnchoringSecret,f,false)
        and stockChartInk.receipt(f.IsVisible,f,true)
        and stockChartInk.emptyRead(pcall(f.GetLeft,f))
        and stockChartInk.emptyRead(pcall(f.GetBottom,f))
        and stockChartInk.emptyRead(pcall(f.GetRight,f))
        and stockChartInk.emptyRead(pcall(f.GetTop,f))
end
function stockChartInk.viewportPair(map,id,port,host,w,h,path,previous)
    local pr,cr=port.GetRect,host.GetRect
    if not (path and path.current71542Graph and lines.walkPath) then
        local left,bottom,width,height=call(pr,port)
        local x,y,_,size=call(cr,host)
        return left,bottom,width,height,x,y,size
    end
    local l,b,pw,ph,pm=stockChartInk.rectResult(pcall(pr,port))
    local cl,cb,cw,ch,cm=stockChartInk.rectResult(pcall(cr,host))
    if pm==nil or cm==nil then return end
    if pm or cm then
        -- Only an existing compatible walking bank can request this second
        -- sample. Never mix old scroll bounds with a new canvas or vice versa.
        local pair=AT.routeInkPair
        local suffix=pair and path and pair.path==path and not pair.revoked and not pair.published
            and (path==lines.pendingSuffix or previous==lines.walkPath or previous and previous==lines.pendingSuffix)
        if not ((path==lines.walkPath or previous==lines.walkPath or suffix) and not lines.revoked
            and map==lines.mapHost and id==lines.chart and host==lines.canvasHost
            and measurable(map) and measurable(port) and measurable(host)
            and permitsMeasurement(port,"IsAnchoringSecret",false)
            and permitsMeasurement(host,"IsAnchoringSecret",false)
            and rawequal(map.ScrollContainer,port) and call(map.GetCanvas,map)==host
            and call(map.GetMapID,map)==id and call(map.IsVisible,map)==true
            and call(port.IsVisible,port)==true and call(host.IsVisible,host)==true
            and rawequal(pr,port.GetRect) and rawequal(cr,host.GetRect)) then return end
        l,b,pw,ph,pm=stockChartInk.rectResult(pcall(pr,port))
        if pm==nil or not measurable(host) or not permitsMeasurement(host,"IsAnchoringSecret",false)
            or not rawequal(cr,host.GetRect) then return end
        cl,cb,cw,ch,cm=stockChartInk.rectResult(pcall(cr,host))
        if cm==nil then return end
        if pm or cm then
            if mapWise or controller or not rawequal(map,WorldMapFrame)
                or not rawequal(port.Child,host) or call(host.GetParent,host)~=port
                or call(port.GetParent,port)~=map then return end
            if pm and cm and (path==lines.walkPath or suffix) and pair
                and stockChartInk.emptyLayout(port) and stockChartInk.emptyLayout(host) then
                return nil,nil,nil,nil,nil,nil,nil,true
            end
            if stitch then return end
            local x,y,a,c,s=stockChartInk.edgeRect(port)
            local u,v,d,e,z=stockChartInk.edgeRect(host)
            if not x or not u or d~=w or e~=h
                or not pm and (l~=x or b~=y or pw~=a or ph~=c)
                or not cm and (cl~=u or cb~=v or cw~=d or ch~=e)
                or not stockChartInk.sameEdges(port,x,y,a,c,s)
                or not stockChartInk.sameEdges(host,u,v,d,e,z)
                or lines.revoked or not (path==lines.walkPath or previous==lines.walkPath)
                or map~=lines.mapHost or id~=lines.chart or host~=lines.canvasHost
                or not rawequal(map,WorldMapFrame) or not rawequal(port.Child,host)
                or call(host.GetParent,host)~=port or call(port.GetParent,port)~=map
                or call(map.IsVisible,map)~=true then return end
            l,b,pw,ph,cl,cb,cw,ch=x,y,a,c,u,v,d,e
        end
        if not (finite(cw) and cw==w and finite(ch) and ch==h
            and measurable(map) and measurable(port) and measurable(host)
            and rawequal(map.ScrollContainer,port) and call(map.GetCanvas,map)==host
            and call(map.GetMapID,map)==id and canvas==host
            and rawequal(pr,port.GetRect) and rawequal(cr,host.GetRect)) then return end
    end
    return l,b,pw,ph,cl,cb,ch
end

function stockChartInk.dimensions(host,path,id,map,previous)
    local a,w=pcall(host.GetWidth,host)
    local b,h=pcall(host.GetHeight,host)
    if not (a and b and clean(w) and clean(h)) then return end
    if finite(w) and w>0 and finite(h) and h>0 then return w,h end
    -- A same-owner replan can replace the path between layout passes.
    -- Accept only a live matching rectangle against the last painted bank.
    if not (path and path.current71542Graph and (path==lines.walkPath
        or previous and previous==lines.walkPath and lines.artID~=nil and displayedArt(map)==lines.artID) and host==canvas
        and host==lines.canvasHost and id==lines.chart and map==lines.mapHost
        and (w==nil or finite(w) and w>=0) and (h==nil or finite(h) and h>=0)
        and permitsMeasurement(host,"IsAnchoringSecret",false) and call(host.IsVisible,host)==true
        and call(map.GetCanvas,map)==host and map.ScrollContainer and measurable(map.ScrollContainer)
        and type(map.ScrollContainer.GetRect)=="function") then return end
    local x,y,r,s=call(host.GetRect,host)
    if finite(x) and finite(y) and finite(r) and finite(s) and r>0 and s>0
        and (not w or w==0 or w==r) and (not h or h==0 or h==s)
        and r==lines.chartW and s==lines.chartH then return r,s end
end

-- Do not collapse a restricted read into an ordinary missing owner.
-- Only the same already committed path can authorize a display fallback.
function stockChartInk.readOwner(snapshot,quest)
    local read=AT.GetWalkingNavigationID or AT.GetQuestNavigationID
    if type(read)~="function" then return end
    local ok,q,kind=pcall(read)
    if not clean(q) or not clean(kind) then return end
    if ok and (q~=nil or kind~=nil) then return q,kind end
    if ok and q==nil and kind==nil and snapshot and snapshot.quest==quest
        and type(snapshot.privateWorldWitness)=="function" and snapshot.metricWitness==snapshot.privateWorldWitness
        and call(snapshot.privateWorldWitness)==true then return quest,"nearby" end
    if snapshot and snapshot.quest==quest and snapshot.path and snapshot.path.current71542Graph then
        return call(AT.ReadCommittedPaintOwner,snapshot.path,quest,snapshot.selected)
    end
end

-- A failed dispatch cannot revoke a still-current, untouched world bank.
-- An interrupted bank edit, changed view, or lost authority cannot use it.
function AT.HasCommittedWorldPaint(snapshot,quest,layoutPair,holdOnly,privatePair)
    local bank,map,host,layer=lines,WorldMapFrame,canvas,overlay
    local path=snapshot and snapshot.path
    local prior=bank and bank.walkPath
    -- The solver may already own the exact remaining suffix while both
    -- physical banks still show the predecessor. Never authorize a new
    -- projection from the predecessor or reuse this for error recovery.
    local joining=layoutPair and path and layoutPair==AT.routeInkPair and prior and prior~=path
        and not layoutPair.revoked and layoutPair.path==path and layoutPair.quest==quest
        and bank.walkQuest==quest and (snapshot.previousInkPath==prior or bank.pendingSuffix==path
            or bank.pendingSuffix and snapshot.previousInkPath==bank.pendingSuffix)
    if not (path and (path.current71542Graph and not path.caveLayered
            or holdOnly and path.caveLayered and bank and bank.walkQuest==quest) and snapshot.quest==quest
        and bank and not bank.revoked and not bank.sliding and not bank.sizing
        and (prior==path or joining) and bank.mapHost==map and bank.canvasHost==host
        and measurable(map) and measurable(host) and call(map.IsVisible,map)==true
        and call(map.GetMapID,map)==bank.chart
        and call(host.GetWidth,host)==bank.chartW and call(host.GetHeight,host)==bank.chartH
        and layer and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)
        and stockChartInk.receipt(layer.IsProtected,layer,false)
        and stockChartInk.providerAbsent("MapWiseAPI")) then return false end
    local basis=bank.stitchedView
    if basis then
        local api,other,_,_,blocked=openMapSurface(map,false)
        if blocked or other and other~=host or (bank.combatCanvas and other~=host) or not api or api~=basis.api or not clean(api.CanvasFromWorldPos) or not rawequal(api.CanvasFromWorldPos,basis.project)
            or not rawequal(api.WorldFromMap,basis.worldFromMap) or not rawequal(api.MapFromWorld,basis.mapFromWorld)
            or call(api.Showing)~="stitched" or call(api.IsStitched)~=true then return false end
        local u,v,z=call(api.GetView)
        if not (finite(u) and finite(v) and finite(z) and u==basis.u and v==basis.v and z==basis.zoom) then return false end
    elseif holdOnly and path.caveLayered then
        if bank.layerArt==nil or displayedArt(map)~=bank.layerArt or not stockChartInk.stockReopen() then return false end
    elseif bank.artID==nil or displayedArt(map)~=bank.artID or not stockChartInk.stockReopen() then return false end
    if privatePair and not stockChartInk.movable(layer,host) then
        -- A reentrant native Hide during mini retirement must not end
        -- the private owner lease. Repair only the exact local world
        -- layer on an unchanged, positively measurable current chart.
        local native,port,kind,api=call(AT.GetNQTVisibleWorldMapSurface,map,bank.chart)
        local bounds=bank.nativeClipBounds
        local function current()
            if not (lines==bank and canvas==host and overlay==layer and map==WorldMapFrame
                and bank.walkPath==path and bank.walkQuest==quest and not bank.revoked and not bank.parked
                and call(map.GetMapID,map)==bank.chart and call(host.GetWidth,host)==bank.chartW
                and call(host.GetHeight,host)==bank.chartH and measurable(layer)
                and stockChartInk.receipt(layer.GetParent,layer,host)
                and stockChartInk.receipt(layer.IsProtected,layer,false)
                and native==host and measurable(port) and call(host.GetParent,host)==port
                and call(port.GetParent,port)==map and call(host.IsVisible,host)==true
                and type(privatePair)=="function" and call(privatePair)==true) then return false end
            local n,p,k,a=call(AT.GetNQTVisibleWorldMapSurface,map,bank.chart)
            if n~=native or p~=port or k~=kind or a~=api then return false end
            if basis then
                local u,v,z=call(api.GetView)
                return kind=="stitched" and api==basis.api and finite(u) and finite(v) and finite(z)
                    and u==basis.u and v==basis.v and z==basis.zoom
                    and call(api.Showing)=="stitched" and call(api.IsStitched)==true
            end
            if not (kind=="stock" and bounds and displayedArt(map)==bank.artID and stockChartInk.stockReopen()) then return false end
            local l,b,pw,ph=call(port.GetRect,port)
            local cl,cb,cw,ch=call(host.GetRect,host)
            local ps,cs=call(port.GetEffectiveScale,port),call(host.GetEffectiveScale,host)
            if not (finite(l) and finite(b) and finite(pw) and pw>0 and finite(ph) and ph>0
                and finite(cl) and finite(cb) and cw==bank.chartW and ch==bank.chartH
                and finite(ps) and ps>0 and finite(cs) and cs>0 and math.max(.125,cs/ps)==bank.nativeClipScale) then return false end
            local left,right=math.max(0,(l*ps-cl*cs)/(cw*cs)),math.min(1,((l+pw)*ps-cl*cs)/(cw*cs))
            local top,bottom=math.max(0,((cb+ch)*cs-(b+ph)*ps)/(ch*cs)),math.min(1,((cb+ch)*cs-b*ps)/(ch*cs))
            return left==bounds[1] and right==bounds[2] and top==bounds[3] and bottom==bounds[4]
        end
        local alpha,shown=call(layer.GetAlpha,layer),call(layer.IsShown,layer)
        if not (finite(alpha) and alpha>=0 and clean(shown) and type(shown)=="boolean" and current()) then return false end
        for _,r in ipairs(bank) do if r.nqtShown and not stockChartInk.restorePrivateBody(r,host,layer,current) then return false end end
        if alpha==0 then if not current() then return false end;call(layer.SetAlpha,layer,1) end
        if not shown then if AT.RoutePhysicalPending or not current() then return false end;call(layer.Show,layer) end
        if not current() then return false end
    end
    if not AT.HasWorldRouteBank() or not stockChartInk.movable(layer,host) then return false end
    local visible=false
    for _,r in ipairs(bank) do
        if r.nqtShown then
            if not (finite(r.nqtX) and finite(r.nqtY) and finite(r.nqtEndX) and finite(r.nqtEndY)
                and (r.nqtX~=r.nqtEndX or r.nqtY~=r.nqtEndY)) then return false end
            if privatePair then
                -- A native IsVisible flag alone is not body ink. This
                -- exact old world half gates mini-only private camera
                -- projection; repair positive known defects on the same
                -- owned stroke, never certify a hidden/foreign/opaque one.
                if not (holdOnly and not layoutPair) then return false end
                local function current()
                    return lines==bank and canvas==host and overlay==layer and map==WorldMapFrame
                        and bank.walkPath==path and bank.walkQuest==quest and not bank.revoked
                        and stockChartInk.movable(layer,host)
                        and type(privatePair)=="function" and call(privatePair)==true
                end
                if not stockChartInk.restorePrivateBody(r,host,layer,current) then return false end
                local effective,scale=stockChartInk.lineEffectiveAlpha(r,layer),call(r.GetEffectiveScale,r)
                if not (finite(effective) and effective>0 and finite(scale) and scale>0) then return false end
            end
            if not stockChartInk.movable(r,layer) then return false end
            stockChartInk.endpoint(r,"GetStartPoint","TOPLEFT",host,r.nqtX,r.nqtY)
            stockChartInk.endpoint(r,"GetEndPoint","TOPLEFT",host,r.nqtEndX,r.nqtEndY)
            visible=true
        end
    end
    -- A hold-only caller checks its own signed player and target receipt.
    -- This returns surface identity only. It never stages or shows art.
    return visible and (not privatePair or type(privatePair)=="function" and call(privatePair)==true)
        and (holdOnly and bank.walkQuest==quest or call(AT.ReadCommittedPaintOwner,path,quest,snapshot.selected)==quest)
        and lines==bank and not bank.revoked and bank.walkPath==prior and overlay==layer and canvas==host
        and (not joining or layoutPair==AT.routeInkPair and not layoutPair.revoked and not layoutPair.published)
end

-- Read the previous world front as a display-only switch buffer.
-- Unlike the private refresh path this never repairs or reprojects it.
-- A genuinely closed chart has no visible world half. Keep only an
-- exact already owned parked layer, never claim that hidden pixels are
-- visible or write/re-present the former owner's geometry.
function AT.HasParkedRouteSwitchWorldBank(snapshot,quest,expected)
    local bank,host,layer,map=lines,canvas,overlay,WorldMapFrame
    if not (bank and bank.walkPath==snapshot.path and bank.walkQuest==quest and bank.parked==snapshot.path
        and not bank.revoked and (not expected or expected==bank) and bank.mapHost==map
        and bank.canvasHost==host and measurable(host) and measurable(layer)
        and stockChartInk.receipt(layer.GetParent,layer,host) and stockChartInk.receipt(layer.IsProtected,layer,false)
        and stockChartInk.receipt(layer.IsShown,layer,false)) then return false end
    local used=0
    for _,r in ipairs(bank) do if r.nqtShown then
        local width,alpha=call(r.GetThickness,r),call(r.GetAlpha,r)
        local known,vertex=call(AT.ReadRouteLineVertexAlpha,r)
        if not (measurable(r) and stockChartInk.receipt(r.GetParent,r,layer)
            and stockChartInk.receipt(r.IsProtected,r,false) and stockChartInk.receipt(r.IsShown,r,true)
            and finite(width) and finite(r.nqtScale) and math.abs(width*r.nqtScale-1.65)<=.0001
            and finite(alpha) and alpha>0 and known and vertex~=0
            and pcall(stockChartInk.endpoint,r,"GetStartPoint","TOPLEFT",host,r.nqtX,r.nqtY)
            and pcall(stockChartInk.endpoint,r,"GetEndPoint","TOPLEFT",host,r.nqtEndX,r.nqtEndY)) then return false end
        used=used+1
    end end
    local valid=used>0 and bank==lines and host==canvas and layer==overlay and map==WorldMapFrame
        and bank.parked==snapshot.path and not bank.revoked and stockChartInk.receipt(layer.IsShown,layer,false)
    return valid,valid and bank or nil,valid and bank.nativeClosedWorld or nil
end

-- A previously certified same-chart world bank may remain physically
-- correct when the viewport pans without resizing the underlying art.
-- Prove old actual endpoints still lie on the signed chart path and
-- within the new positive viewport. OpenMap's same-chart normalized
-- transform is read afresh at each old endpoint; a changed projection,
-- zoom, art, foreign/opaque host or clipped stroke is not this case.
-- This is read-only prior display validation, not a new layout receipt.
function stockChartInk.switchPanReceipt(bank,snapshot,map,host,port,kind,api,basis,w,h,u,v,z)
    local path=snapshot and snapshot.path
    local way=path and path.waypoints
    if not (clean(way) and type(way)=="table" and #way>1 and path==bank.walkPath and path.current71542Graph==true and not path.caveLayered
        and not bank.sliding and not bank.sizing and finite(w) and finite(h) and w==bank.chartW and h==bank.chartH
        and w>0 and h>0 and bank.nativeClipBounds and finite(bank.nativeClipScale)) then return end
    for _,pt in ipairs(way) do
        if not (clean(pt) and type(pt)=="table" and finite(pt.map) and pt.map==bank.chart and fraction(pt.x,pt.y)) then return end
    end
    local viewRead=api and api.GetView
    local function sample()
        if not (bank==lines and map==WorldMapFrame and host==canvas and bank.canvasHost==host
            and not bank.revoked and not bank.parked and not bank.sliding and not bank.sizing
            and bank.walkPath==path and measurable(map) and measurable(host) and measurable(port)
            and call(map.GetMapID,map)==bank.chart and call(host.GetWidth,host)==w and call(host.GetHeight,host)==h
            and call(host.GetParent,host)==port and call(port.GetParent,port)==map) then return end
        local ok,native,p,k,a,art=pcall(AT.GetNQTVisibleWorldMapSurface,map,bank.chart)
        if not (ok and clean(native) and clean(p) and clean(k) and clean(a) and clean(art)
            and native==host and p==port and k==kind) then return end
        if kind=="stitched" then
            if not (basis and a==api and api==basis.api and api.GetView==viewRead and type(viewRead)=="function"
                and api.CanvasFromWorldPos==basis.project and api.WorldFromMap==basis.worldFromMap
                and api.MapFromWorld==basis.mapFromWorld and C_Map==basis.maps and CreateVector2D==basis.vector
                and C_Map.GetWorldPosFromMapPos==basis.forward and finite(art) and art==bank.nativeProviderArt
                and call(api.Showing)=="stitched" and call(api.IsStitched)==true) then return end
            local x,y,zoom=call(viewRead)
            if not (finite(x) and finite(y) and finite(zoom) and x==u and y==v and zoom==z and z==basis.zoom) then return end
        elseif kind~="stock" or displayedArt(map)~=bank.artID or not stockChartInk.stockReopen() then return end
        local l,b,pw,ph=call(port.GetRect,port)
        local cl,cb,cw,ch=call(host.GetRect,host)
        local ps,cs=call(port.GetEffectiveScale,port),call(host.GetEffectiveScale,host)
        if not (finite(l) and finite(b) and finite(pw) and pw>0 and finite(ph) and ph>0
            and finite(cl) and finite(cb) and cw==w and ch==h
            and finite(ps) and ps>0 and finite(cs) and cs>0 and math.max(.125,cs/ps)==bank.nativeClipScale) then return end
        local left,right=(l*ps-cl*cs)/(w*cs),((l+pw)*ps-cl*cs)/(w*cs)
        local top,bottom=((cb+ch)*cs-(b+ph)*ps)/(h*cs),((cb+ch)*cs-b*ps)/(h*cs)
        if kind=="stock" then
            left,right=math.max(0,left),math.min(1,right)
            top,bottom=math.max(0,top),math.min(1,bottom)
        end
        if right<=left or bottom<=top then return end
        return left,right,top,bottom,l,b,pw,ph,cl,cb,ps,cs
    end
    local l,r,t,b,pl,pb,pw,ph,cl,cb,ps,cs=sample()
    if not l then return end
    local cursor=1
    local function point(x,y)
        if not finite(x) or not finite(y) then return false end
        x,y=x/w,-y/h
        local eps=1e-8
        if x<l-eps or x>r+eps or y<t-eps or y>b+eps then return false end
        if basis then
            local a,c=call(basis.worldFromMap,bank.chart,x,y)
            if not finite(a) or not finite(c) then return false end
            local X,Y=call(basis.mapFromWorld,bank.chart,a,c)
            if not (finite(X) and finite(Y) and math.abs(X-x)<=eps and math.abs(Y-y)<=eps) then return false end
        end
        -- Logical world strokes are in route order (including trimmed
        -- and collinear folded segments). Advance a one-way cursor, not
        -- an all-strokes x all-waypoints search.
        for i=cursor,#way-1 do
            local a,c=way[i],way[i+1]
            local dx,dy=c.x-a.x,c.y-a.y
            local n=dx*dx+dy*dy
            if n>0 then
                local f=math.max(0,math.min(1,((x-a.x)*dx+(y-a.y)*dy)/n))
                if math.abs(x-a.x-f*dx)<=eps and math.abs(y-a.y-f*dy)<=eps then cursor=i;return true end
            end
        end
        return false
    end
    local function current()
        local L,R,T,B,PL,PB,PW,PH,CL,CB,PS,CS=sample()
        return L==l and R==r and T==t and B==b and PL==pl and PB==pb and PW==pw and PH==ph
            and CL==cl and CB==cb and PS==ps and CS==cs
    end
    return point,current
end
function AT.HasVisibleRouteSwitchWorldBank(snapshot,quest,expected)
    local bank,map,host,layer=lines,WorldMapFrame,canvas,overlay
    if not (bank and bank.walkQuest==quest and bank.walkPath==snapshot.path
        and (not expected or expected==bank) and not bank.revoked and not bank.parked
        and bank.mapHost==map and bank.canvasHost==host and measurable(host) and measurable(layer)
        and stockChartInk.receipt(layer.GetParent,layer,host)
        and stockChartInk.movable(layer,host)) then return false end
    local full=call(AT.HasCommittedWorldPaint,snapshot,quest,nil,true)==true
    local native,port,kind,api=call(AT.GetNQTVisibleWorldMapSurface,map,bank.chart)
    if native~=host or not measurable(port) or call(host.GetParent,host)~=port
        or call(port.GetParent,port)~=map or not (kind=="stock" or kind=="stitched")
        or call(map.GetMapID,map)~=bank.chart then return false end
    -- An ordinary missing readback is not a positive viewport change.
    -- Only a previously verified exact bank can use this display-only
    -- allowance. It cannot certify new projection or repair old art.
    local kw,w=pcall(host.GetWidth,host)
    local kh,h=pcall(host.GetHeight,host)
    if not (kw and kh and clean(w) and clean(h)
        and (w==nil or w==bank.chartW) and (h==nil or h==bank.chartH)) then return false end
    local gap=w==nil or h==nil
    local panPoint,panCurrent
    if bank.stitchedView then
        local basis=bank.stitchedView
        if not (kind=="stitched" and api==basis.api and call(api.Showing)=="stitched"
            and call(api.IsStitched)==true and api.CanvasFromWorldPos==basis.project
            and api.WorldFromMap==basis.worldFromMap and api.MapFromWorld==basis.mapFromWorld) then return false end
        local u,v,z=call(api.GetView)
        if not (finite(u) and finite(v) and finite(z) and z==basis.zoom) then return false end
        if u~=basis.u or v~=basis.v then
            if not expected or gap then return false end
            panPoint,panCurrent=stockChartInk.switchPanReceipt(bank,snapshot,map,host,port,kind,api,basis,w,h,u,v,z)
            if not panPoint then return false end
        end
    else
        local bounds=bank.nativeClipBounds
        if not (kind=="stock" and bounds and displayedArt(map)==bank.artID and stockChartInk.stockReopen()) then return false end
        local ok,l,b,pw,ph=pcall(port.GetRect,port)
        local got,cl,cb,cw,ch=pcall(host.GetRect,host)
        local ps,cs=call(port.GetEffectiveScale,port),call(host.GetEffectiveScale,host)
        if not (ok and got and clean(l) and clean(b) and clean(pw) and clean(ph)
            and clean(cl) and clean(cb) and clean(cw) and clean(ch)
            and finite(ps) and ps>0 and finite(cs) and cs>0 and math.max(.125,cs/ps)==bank.nativeClipScale) then return false end
        local emptyPort=l==nil and b==nil and pw==nil and ph==nil
        local emptyHost=cl==nil and cb==nil and cw==nil and ch==nil
        if not (emptyPort or finite(l) and finite(b) and finite(pw) and pw>0 and finite(ph) and ph>0)
            or not (emptyHost or finite(cl) and finite(cb) and cw==bank.chartW and ch==bank.chartH) then return false end
        if emptyPort or emptyHost then gap=true
        else
            local left,right=math.max(0,(l*ps-cl*cs)/(cw*cs)),math.min(1,((l+pw)*ps-cl*cs)/(cw*cs))
            local top,bottom=math.max(0,((cb+ch)*cs-(b+ph)*ps)/(ch*cs)),math.min(1,((cb+ch)*cs-b*ps)/(ch*cs))
            if left~=bounds[1] or right~=bounds[2] or top~=bounds[3] or bottom~=bounds[4] then
                if not expected or gap then return false end
                panPoint,panCurrent=stockChartInk.switchPanReceipt(bank,snapshot,map,host,port,kind,nil,nil,w,h)
                if not panPoint then return false end
            end
        end
    end
    if not full and not (expected and gap) and not panPoint or gap and not expected then return false end
    local used=0
    for _,r in ipairs(bank) do
        if r.nqtShown then
            local width,alpha,scale=call(r.GetThickness,r),stockChartInk.lineEffectiveAlpha(r,layer),call(r.GetEffectiveScale,r)
            local known,vertex=call(AT.ReadRouteLineVertexAlpha,r)
            if not (stockChartInk.movable(r,layer) and finite(width) and finite(r.nqtScale)
                and math.abs(width*r.nqtScale-1.65)<=.0001 and finite(alpha) and alpha>0
                and finite(scale) and scale>0 and known and vertex~=0
                and pcall(stockChartInk.endpoint,r,"GetStartPoint","TOPLEFT",host,r.nqtX,r.nqtY)
                and pcall(stockChartInk.endpoint,r,"GetEndPoint","TOPLEFT",host,r.nqtEndX,r.nqtEndY)
                and (not panPoint or panPoint(r.nqtX,r.nqtY) and panPoint(r.nqtEndX,r.nqtEndY))) then return false end
            used=used+1
        end
    end
    local valid=used>0 and bank==lines and map==WorldMapFrame and host==canvas and layer==overlay
        and bank.walkQuest==quest and bank.walkPath==snapshot.path and not bank.revoked
        and (not panCurrent or panCurrent()==true) and call(AT.HasWorldRouteBank,snapshot.path,quest)==true
        and bank==lines and map==WorldMapFrame and host==canvas and layer==overlay and not bank.revoked
    return valid,valid and bank or nil
end

function stockChartInk.advanceLeading(path,used)
    if lines.leading and used>0 and lines[1]==lines.leading then
        local pool,r=lines,lines.leading
        local glow,x,y=r.autoTrackGlow,lines.leadX,lines.leadY
        local function current()
            return lines==pool and not pool.revoked and pool.leading==r and pool[1]==r
                and pool.canvasHost==canvas and (pool.walkPath==path or pool.continues==path)
        end
        if current() and stockChartInk.movable(r,overlay) and stockChartInk.movable(glow,overlay) then
            pool.sliding=true
            local ok=pcall(stockChartInk.write,glow,glow.SetStartPoint,"TOPLEFT",canvas,x,y)
            if ok and current() then ok=pcall(stockChartInk.write,r,r.SetStartPoint,"TOPLEFT",canvas,x,y) end
            if ok and current() then ok=pcall(stockChartInk.endpoint,r,"GetStartPoint","TOPLEFT",canvas,x,y) end
            if ok and current() and stockChartInk.movable(r,overlay) and stockChartInk.movable(glow,overlay) then
                r.nqtX,r.nqtY=x,y
            elseif current() then
                if stockChartInk.movable(glow,overlay) then pcall(stockChartInk.write,glow,glow.SetStartPoint,"TOPLEFT",canvas,r.nqtX,r.nqtY) end
                if current() and stockChartInk.movable(r,overlay) then pcall(stockChartInk.write,r,r.SetStartPoint,"TOPLEFT",canvas,r.nqtX,r.nqtY) end
            end
            pool.sliding=nil
            if not current() then return false end
        end
        pool.leading=nil
    end
    return true
end

-- A positively published ordinary bank is detached from the mutable
-- world painter before a different held owner starts a new draft.
function stockChartInk.physicalDescriptor(bank,layer,host,map,layout,retained,city,layered)
    if not (bank and layer and host and map
        and (city and city.status=="approach_only" and city.arrivalAllowed==false and city.finalConnectorVerified==false
            or bank.walkPath and bank.walkQuest and (layered and bank.walkPath.caveLayered or bank.walkPath.current71542Graph and not bank.walkPath.caveLayered))
        and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)) then return end
    local desc={layer=layer,host=host,anchorHost=host,strokes={},extra={},
        layout=layout,retainedLayout=retained}
    local expected={}
    local prior,run=nil,0
    for _,r in ipairs(bank) do if r.nqtShown then
        if not (finite(r.nqtX) and finite(r.nqtY) and finite(r.nqtEndX) and finite(r.nqtEndY)
            and finite(r.nqtScale) and r.nqtScale>0) then return end
        if not prior or math.abs(prior.u-r.nqtX)>.001 or math.abs(prior.v-r.nqtY)>.001 then run=run+1 end
        local p={region=r,anchor="TOPLEFT",anchorHost=host,x=r.nqtX,y=r.nqtY,
            u=r.nqtEndX,v=r.nqtEndY,width=1.65/r.nqtScale,run=run}
        desc.strokes[#desc.strokes+1]=p;prior=p
    end end
    local function extra(r,isLine)
        if not r then return true end
        if not measurable(r) or not stockChartInk.receipt(r.GetParent,r,layer) then return false end
        local shown=call(r.IsShown,r)
        if not clean(shown) or type(shown)~="boolean" then return false end
        local e={shown=shown}
        if isLine then
            local a,p,x,y=call(r.GetStartPoint,r)
            local b,q,u,v=call(r.GetEndPoint,r)
            if shown and not (a=="TOPLEFT" and b==a and p==host and q==host
                and finite(x) and finite(y) and finite(u) and finite(v)) then return false end
            e.line=true;e.a,e.p,e.x,e.y,e.b,e.q,e.u,e.v=a,p,x,y,b,q,u,v
        elseif type(r.GetPoint)=="function" then
            local ok,a,p,b,x,y=pcall(r.GetPoint,r,1)
            if not ok or not (clean(a) and clean(p) and clean(b) and clean(x) and clean(y)) then return false end
            e.a,e.p,e.b,e.x,e.y=a,p,b,x,y
        end
        if type(r.GetText)=="function" then e.text=call(r.GetText,r) end
        if type(r.GetTexture)=="function" then e.texture=call(r.GetTexture,r) end
        desc.extra[#desc.extra+1]=r;expected[r]=e
        return true
    end
    for _,r in ipairs(bank) do if r.nqtShown and not extra(r.autoTrackGlow,true) then return end end
    if not extra(bank.routeEnd) or not extra(legend) then return end
    desc.extraCurrent=function(_,r,visible)
        local e=expected[r]
        if not e or not measurable(r) or not stockChartInk.receipt(r.GetParent,r,layer)
            or not stockChartInk.receipt(r.IsShown,r,e.shown) then return false end
        if visible and e.shown and call(r.IsVisible,r)~=true then return false end
        if r==bank.routeEnd and e.shown then
            local alpha=call(r.GetAlpha,r)
            if not finite(alpha) or alpha<=0 then return false end
        end
        if e.line and e.shown then
            return pcall(stockChartInk.endpoint,r,"GetStartPoint",e.a,e.p,e.x,e.y)
                and pcall(stockChartInk.endpoint,r,"GetEndPoint",e.b,e.q,e.u,e.v)
        end
        if not e.line and e.a then
            local ok,a,p,b,x,y=pcall(r.GetPoint,r,1)
            if not ok or not (clean(a) and clean(p) and clean(b) and clean(x) and clean(y)
                and a==e.a and p==e.p and b==e.b and x==e.x and y==e.y) then return false end
        end
        return (e.text==nil or call(r.GetText,r)==e.text)
            and (e.texture==nil or call(r.GetTexture,r)==e.texture)
    end
    return #desc.strokes>0 and desc or nil
end
function AT.OrdinaryRouteWorldIncompatible(saved)
    if not saved or not measurable(WorldMapFrame) or call(WorldMapFrame.IsVisible,WorldMapFrame)~=true then return false end
    local layer,bank=saved[1],saved[2]
    local host=bank.canvasHost
    if not host or not measurable(layer) then return false end
    local actual=call(layer.GetParent,layer)
    if clean(actual) and actual and actual~=host then return true end
    if actual~=host then return false end
    local chart=call(WorldMapFrame.GetMapID,WorldMapFrame)
    if finite(chart) and finite(bank.chart) and chart~=bank.chart then return true end
    if bank.mapHost~=WorldMapFrame then return true end
    local art=displayedArt(WorldMapFrame)
    if not bank.stitchedView and finite(art) and finite(bank.artID) and art~=bank.artID then return true end
    return false
end
function AT.IsOrdinaryRouteWorldClosed(saved)
    if not (saved and WorldMapFrame and measurable(WorldMapFrame)
        and call(WorldMapFrame.IsVisible,WorldMapFrame)==false) then return false end
    local art=saved[1]
    local host=call(art.GetParent,art)
    local port=host and call(host.GetParent,host)
    local bank=saved[2]
    local sc=WorldMapFrame.ScrollContainer
    return host and port and measurable(port) and (call(port.GetParent,port)==WorldMapFrame
        or bank and bank.stitchedView and bank.canvasHost==host and measurable(sc)
            and call(port.GetParent,port)==sc and call(sc.GetParent,sc)==WorldMapFrame)
        and call(art.IsVisible,art)==false
end
function AT.RecycleOrdinaryWorldFront(saved,coord)
    if not saved or not coord then return false end
    local layer,bank=saved[1],saved[2]
    local host=bank and bank.canvasHost
    if not host then return false end
    stockChartInk.ordinaryAlternate={saved=saved,host=host,coord=coord}
    return true
end
function AT.CaptureOrdinaryWorldFront(quest,path,layered)
    local bank,layer,host,map=lines,overlay,canvas,WorldMapFrame
    local bounds=bank and (layered and bank.layerBounds or bank.nativeClipBounds)
    if not (bank and bank.walkPath==path and bank.walkQuest==quest and not bank.revoked
        and not bank.parked and bank.mapHost==map and bank.canvasHost==host
        and bounds and not (controller or mapWise)
        and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)
        and call(layer.IsVisible,layer)==true and call(host.IsVisible,host)==true) then return end
    local saved=surfaces[host]
    if not (saved and saved[1]==layer and saved[2]==bank) then return end
    local port=call(host.GetParent,host)
    local basis=bank.stitchedView
    local function sample(f,o,expected)
        if not clean(f) or type(f)~="function" then return false end
        local ok,v=pcall(f,o)
        return ok and clean(v) and (v==nil or v==expected)
    end
    local desc
    local function retained(surface)
        -- The old scissor is part of adoption. After a viewport change the
        -- detached bank is only a physical retirement receipt. Require
        -- another measured draft on this exact map and canvas, never use
        -- its new bounds to validate old pathfinding or a different host.
        local pending=AT.RoutePhysicalPending
        local nextBank=surface and pending and pending.oldWorld==saved and pending.oldPath==path
            and canvas==host and lines~=bank and lines and lines.mapHost==map and lines.canvasHost==host
            and lines.chart==bank.chart and lines.chartW==bank.chartW and lines.chartH==bank.chartH
            and lines.walkPath and not lines.revoked and lines
        local changedView=false
        if not (map==WorldMapFrame and measurable(map) and measurable(host) and measurable(port)
            and call(map.IsVisible,map)==true and call(host.IsVisible,host)==true
            and call(port.IsVisible,port)==true and call(host.GetParent,host)==port
            and sample(map.GetMapID,map,bank.chart)
            and sample(host.GetWidth,host,bank.chartW) and sample(host.GetHeight,host,bank.chartH)
            and stockChartInk.receipt(layer.GetParent,layer,host)) then return false end
        if basis then
            local api=OpenMapAPI
            if not (clean(api) and type(api)=="table" and basis.api==api
                and clean(api.CanvasFromWorldPos) and clean(api.WorldFromMap) and clean(api.MapFromWorld)
                and api.CanvasFromWorldPos==basis.project and api.WorldFromMap==basis.worldFromMap
                and api.MapFromWorld==basis.mapFromWorld and call(api.IsStitched)==true
                and call(api.Showing)=="stitched") then return false end
            local addon=OpenMap
            if not clean(addon) or type(addon)~="table" then return false end
            local mod=call(addon.GetModule,addon,"worldmap",true)
            if not (clean(mod) and type(mod)=="table") then return false end
            local owns=call(mod.OwnViewOn)
            local sc=map.ScrollContainer
            if not (measurable(sc) and call(sc.GetParent,sc)==map and call(sc.IsVisible,sc)==true) then return false end
            if owns==true then
                -- OpenMap's canvas is under a view anchored to the scroll
                -- container. Its stock sibling can have effective alpha zero.
                if port~=sc and call(port.GetParent,port)~=sc then return false end
                local ok,own=pcall(mod.OwnCanvas)
                if not (ok and clean(own) and (own==nil or own==host)) then return false end
            elseif owns~=false or port~=sc or sc.Child~=host or not sample(map.GetCanvas,map,host) then return false end
            local u,v,z=call(api.GetView)
            if not (finite(u) and finite(v) and finite(z) and z>0) then return false end
            changedView=u~=basis.u or v~=basis.v or z~=basis.zoom
            if changedView then
                local target=nextBank and nextBank.stitchedView
                if not (target and target.api==api and target.u==u and target.v==v and target.zoom==z
                    and target.project==basis.project and target.worldFromMap==basis.worldFromMap
                    and target.mapFromWorld==basis.mapFromWorld) then return false end
            end
            if call(api.ArtTopLevel)~=(layered and bank.transferArt or bank.nativeProviderArt) then return false end
        else
            if not (call(port.GetParent,port)==map and sample(map.GetCanvas,map,host) and map.ScrollContainer==port
                and (layered and bank.layerArt~=nil and displayedArt(map)==bank.layerArt or not layered and displayedArt(map)==bank.artID)) then return false end
        end
        local ok,l,b,pw,ph=pcall(port.GetRect,port)
        local got,cl,cb,cw,ch=pcall(host.GetRect,host)
        if not (ok and got and clean(l) and clean(b) and clean(pw) and clean(ph)
            and clean(cl) and clean(cb) and clean(cw) and clean(ch)) then return false end
        local ps,cs=call(port.GetEffectiveScale,port),call(host.GetEffectiveScale,host)
        if not (finite(ps) and ps>0 and finite(cs) and cs>0) then return false end
        local sameScale=math.max(layered and 1 or .125,cs/ps)==(layered and bank.layerScale or bank.nativeClipScale)
        if l==nil and b==nil and pw==nil and ph==nil or cl==nil and cb==nil and cw==nil and ch==nil then return sameScale and not changedView end
        if not (finite(l) and finite(b) and finite(pw) and finite(ph) and finite(cl) and finite(cb)
            and cw==bank.chartW and ch==bank.chartH) then return false end
        local left,right=(l*ps-cl*cs)/(cw*cs),((l+pw)*ps-cl*cs)/(cw*cs)
        local top,bottom=((cb+ch)*cs-(b+ph)*ps)/(ch*cs),((cb+ch)*cs-b*ps)/(ch*cs)
        if not basis then left,right=math.max(0,left),math.min(1,right);top,bottom=math.max(0,top),math.min(1,bottom) end
        if sameScale and not changedView and left==bounds[1] and right==bounds[2]
            and top==bounds[3] and bottom==bounds[4] then return true end
        if not nextBank and not changedView and not layered and AT.db and AT.db.autoRouteRecalculate==true
            and lines==bank and canvas==host and overlay==layer and right>left and bottom>top
            and desc and finite(bank.endX) and finite(bank.endY)
            and bank.endX>left*cw and bank.endX<right*cw and -bank.endY>top*ch and -bank.endY<bottom*ch then
            -- A planning hold can span a native scroll. Recheck actual
            -- pin registration and visible clipped ink on this same canvas.
            local pin=bank.routeEnd
            if not stockChartInk.routeEndOwned(bank,pin,layer) then return false end
            local ok,a,parent,b,x,y=pcall(pin.GetPoint,pin,1)
            local alpha=call(pin.GetEffectiveAlpha,pin)
            if not (ok and clean(a) and a=="CENTER" and clean(parent) and parent==layer
                and clean(b) and b=="TOPLEFT" and finite(x) and finite(y)
                and x==bank.endX and y==bank.endY and finite(alpha) and alpha>0
                and stockChartInk.receipt(pin.IsVisible,pin,true)) then return false end
            local window={left,right,top,bottom}
            for _,p in ipairs(desc.strokes) do
                local x,y,u,v=clip(p.x/cw,-p.y/ch,p.u/cw,-p.v/ch,window)
                if x and (x~=u or y~=v) then return true end
            end
        end
        if not nextBank or right<=left or bottom<=top then return false end
        local window=nextBank.nativeClipBounds or nextBank.layerBounds
        local scale=nextBank.nativeClipScale or nextBank.layerScale
        if not (window and left==window[1] and right==window[2] and top==window[3] and bottom==window[4]
            and math.max(nextBank.nativeClipBounds and .125 or 1,cs/ps)==scale) then return false end
        -- The coordinator still re-reads every endpoint, parent, opacity
        -- and pin, and requires both successor surfaces before either Hide.
        for _,p in ipairs(surface.strokes) do
            local x,y,u,v=clip(p.x/cw,-p.y/ch,p.u/cw,-p.v/ch,window)
            if x and (x~=u or y~=v) then return true end
        end
        return false
    end
    local function layout()
        return retained() and call(AT.GetNQTVisibleWorldMapSurface,map,bank.chart)==host
    end
    desc=stockChartInk.physicalDescriptor(bank,layer,host,map,layout,retained,nil,layered)
    if not desc or not retained() then return end
    local function detach()
        if lines~=bank or overlay~=layer or canvas~=host or surfaces[host]~=saved or not retained() then return false end
        local alternate=stockChartInk.ordinaryAlternate
        if alternate and (not alternate.coord:drain()
            or not stockChartInk.receipt(alternate.saved[1].GetParent,alternate.saved[1],alternate.host)
            or not stockChartInk.receipt(alternate.saved[1].IsShown,alternate.saved[1],false)) then return false end
        if alternate then
            local priorLayer,priorBank=alternate.saved[1],alternate.saved[2]
            for _,r in ipairs(priorBank) do
                local g=r.autoTrackGlow
                if not (measurable(r) and measurable(g) and stockChartInk.receipt(r.IsProtected,r,false)
                    and stockChartInk.receipt(g.IsProtected,g,false)
                    and stockChartInk.receipt(r.GetParent,r,priorLayer)
                    and stockChartInk.receipt(g.GetParent,g,priorLayer)) then return false end
                call(r.Hide,r);call(g.Hide,g)
                if not (stockChartInk.receipt(r.IsShown,r,false)
                    and stockChartInk.receipt(g.IsShown,g,false)) then return false end
                r.nqtShown,g.nqtShown=false,false
            end
            local pin=priorBank.routeEnd
            if pin then
                if not stockChartInk.routeEndOwned(priorBank,pin,priorLayer) then return false end
                call(pin.Hide,pin)
                if not stockChartInk.receipt(pin.IsShown,pin,false) then return false end
            end
            priorBank.used=0
            if alternate.host~=host then
                if call(InCombatLockdown)~=false or not measurable(host)
                    or call(host.IsVisible,host)~=true then return false end
                local moved=stockChartInk.anchorHiddenSurface(priorLayer,host)
                if not moved then
                    if call(priorLayer.GetParent,priorLayer)==host then
                        alternate.host=host
                        alternate.reanchor=true
                    end
                    return false
                end
                alternate.host=host;alternate.reanchor=true
            end
            if alternate.reanchor then
                if not stockChartInk.anchorHiddenSurface(priorLayer,host) then return false end
                local caption=alternate.saved[3]
                if not (caption and measurable(caption) and stockChartInk.receipt(caption.GetParent,caption,priorLayer)
                    and stockChartInk.receipt(caption.IsProtected,caption,false)) then return false end
                call(caption.ClearAllPoints,caption)
                if not (measurable(caption) and stockChartInk.receipt(caption.GetParent,caption,priorLayer)
                    and stockChartInk.receipt(caption.IsProtected,caption,false)
                    and stockChartInk.receipt(priorLayer.GetParent,priorLayer,host)
                    and stockChartInk.receipt(priorLayer.IsShown,priorLayer,false)) then return false end
                call(caption.SetPoint,caption,"TOP",host,"TOP",0,-15)
                local point,relative=call(caption.GetPoint,caption,1)
                if point~="TOP" or relative~=host then return false end
                for _,r in ipairs(priorBank) do
                    r.nqtScale,r.nqtStyle,r.nqtX,r.nqtY,r.nqtEndX,r.nqtEndY=nil,nil,nil,nil,nil,nil
                    r.nqtVertexUnproved=true
                end
                priorBank.chart,priorBank.mapHost,priorBank.canvasHost,priorBank.artID,priorBank.chartW,priorBank.chartH=nil,nil,host,nil,nil,nil
                priorBank.stitchedView,priorBank.continues,priorBank.zoomChart,priorBank.endX,priorBank.endY=nil,nil,nil,nil,nil
                priorBank.captionX,priorBank.captionY,priorBank.captionText,priorBank.captionColor=nil,nil,nil,nil
                priorBank.wantX,priorBank.wantY,priorBank.wantText,priorBank.wantColor=nil,nil,nil,nil
                priorBank.nativeClipBounds,priorBank.parked,priorBank.closedPin,priorBank.guard=nil,nil,nil,nil
                priorBank.captionTick=(priorBank.captionTick or 0)+1
                alternate.reanchor=nil
            end
        end
        surfaces[host]=alternate and alternate.saved or nil
        stockChartInk.ordinaryAlternate=nil
        if alternate then alternate.saved[2].walkPath=nil;alternate.saved[2].parked=nil;alternate.saved[2].nativeClosedWorld=nil end
        overlay,canvas,legend,lines=nil,nil,nil,nil
        AT.InvalidateWorldRouteProjection()
        return true
    end
    return desc,detach,saved
end

function AT.RenderWorldQuestRoute(status,quest,snapshot,idle)
    if AT.IsTerrainWorldAllowed and AT.IsTerrainWorldAllowed()~=true then
        if not stockChartInk.terrainPaused then
            stockChartInk.terrainPaused=true
            if lines then AT.HideWorldQuestRoute("terrain context unavailable") end
        end
        return
    end
    stockChartInk.terrainPaused=nil
    if stockChartInk.authorityQuarantine then stockChartInk.drainAuthorityQuarantine() end
    if stockChartInk.quarantineClosedStitched() then return end
    if overlay and canvas and lines then
        local state=stockChartInk.authorityState(overlay,canvas)
        if state=="unknown" then return end
        if state=="foreign" then
            if stockChartInk.authorityParked(lines) then return end
            stockChartInk.quarantineAuthority(canvas,overlay,lines,legend)
        end
    end
    if not snapshot and (status=="planning" or status=="loading" or status=="replan")
        and lines and lines.walkQuest==quest and lines.walkPath
        and call(AT.ShouldKeepParkedQuestWorldInk,quest,lines.walkPath)==true then
        -- The user viewed a different native chart/art. Preserve the
        -- old offscreen bank, never display it on that chart.
        stockChartInk.parkPrivateDifferentView(quest,lines.walkPath)
        return
    end
    if not snapshot and (status=="planning" or status=="loading" or status=="replan")
        and lines and lines.walkQuest==quest and lines.walkPath
        and call(AT.ShouldKeepQuestWorldInk,quest,lines.walkPath)==true
        and (AT.HasWorldRouteBank(lines.walkPath,quest) or AT.RequiresWorldRouteReplacement(quest)) then return end
    do
    local pendingPair=AT.routeInkPair
    if pendingPair and status=="routed" and snapshot and quest==pendingPair.quest
        and (pendingPair.path~=snapshot.path or pendingPair.rollback or pendingPair.published) then return end
    end
    stockTravelLegend=nil
    stockChartInk.quest=nil
    -- A bearing is not walking geometry. Reject even a stale previously
    -- issued bearing snapshot instead of painting a line through terrain.
    if snapshot and snapshot.bearing==true then
        AT.HideWorldQuestRoute("no walking geometry")
        return
    end
    local layered=snapshot and snapshot.path and snapshot.path.caveLayered==true
    local bearing=snapshot and snapshot.bearing==true and call(snapshot.current)==true
    if layered then
        local bank=lines
        local stamp=bank and bank.paintTick
        local current,reason=call(AT.IsCavePathCurrent,snapshot.path)
        if current~=true then
            if reason=="retired-context" and bank and bank==lines and bank.paintTick==stamp
                and bank.walkQuest==quest and bank.walkPath==snapshot.path
                and call(AT.HoldRetiredWaypointDisplay,snapshot,quest)==true then return end
            if bank~=lines or bank and bank.paintTick~=stamp then return end
            local paired=bank and bank.walkQuest==quest and bank.walkPath==snapshot.path
            suspendWorldProjection("floor changed")
            if paired and bank==lines and bank.paintTick==stamp and bank.revoked and not bank.walkPath then
                call(AT.RejectLayeredRouteDisplay,snapshot,quest)
            end
            return
        end
    end
    if snapshot and snapshot.path and snapshot.path.sw71542 then
        local host=WorldMapFrame
        if not (host and quest==snapshot.path.swQuest and status=="routed" and call(host.IsVisible,host)==true
            and call(AT.CheckSW71542,snapshot.path,call(host.GetMapID,host))==true) then
            suspendWorldProjection("no walking geometry")
            return
        end
    end
    if snapshot and snapshot.path and snapshot.path.explicit71427 then
        local host=WorldMapFrame
        local id=call(host and host.GetMapID,host)
        if not (host and call(host.IsVisible,host)==true and quest==-1
            and call(AT.CanPaintExplicit71427Waypoint,snapshot.path,id)==true) then
            suspendWorldProjection("no walking geometry")
            return
        end
    end
    local modeInk=modeWake.serving
    modeInk=modeInk and rawequal(modeInk.snapshot,snapshot) and modeInk or nil
    local chartInk=stockChartInk.serving
    local chartCross=chartInk and rawequal(chartInk.snapshot,snapshot) and chartInk.cross or nil
    chartInk=chartInk and rawequal(chartInk.snapshot,snapshot) and chartInk.witness or nil
    clearStitchedWake()
    local nav,kind
    if idle and status=="no_quest" and quest==nil and snapshot==nil
        and type(AT.ReadIdleWalkingNavigationID)=="function" then
        nav,kind=call(AT.ReadIdleWalkingNavigationID,idle)
    else
        nav,kind=stockChartInk.readOwner(snapshot,quest)
    end
    local waypoint=kind=="waypoint" and finite(nav) and nav==quest
    if not (chartInk or modeInk or snapshot and snapshot.privateWorldWitness) and AT.ObserveReadyQuestFlightScope then AT.ObserveReadyQuestFlightScope(nav,kind,status) end
    local map=WorldMapFrame
    -- Cave/instance routes have no outdoor geometry. Do not query map
    -- providers, inspect the canvas, or create an overlay just to hide it.
    if not (chartInk or modeInk or snapshot and snapshot.privateWorldWitness) then call(AT.UpdateWorldWaypointControl) end
    if waypoint and quest==-1 and not snapshot and (status=="provider_missing" or status=="offmesh" or status=="unreachable")
        and not (chartInk or modeInk) then
        local city=call(AT.ReadCityApproachVisual)
        if city and stockChartInk.renderCityApproach(city) then return end
    end
    if status=="interior" or status=="objective_approach" then
        AT.HideWorldQuestRoute(status=="objective_approach" and "approach reached; final walk unmapped" or "no walking geometry")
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
        if not modeInk then
            lastFlight=nil
            call(AT.CancelQuestWalking)
        end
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
    if not mw and nativeVisible==false and (status=="routed" or status=="road")
        and lines and lines.walkPath and lines.walkQuest==quest and clean(nav) and (nav==quest or lines.parked and nav==nil)
        and call(AT.ParkClosedRouteBank,map)==true then
        -- Offscreen storage has no display or navigation authority. Heading
        -- gaps may withhold the snapshot entirely; recheck on reopen.
        worldRouteDisplay="closed"
        return
    end
    if not mw and not nativeVisible then suspendWorldProjection("closed or unavailable");return end
    local pad
    local padActive=not mw and AT.IsOpenMapPadSurfaceActive()
    if chartInk and (mw or padActive or not nativeVisible) then
        suspendWorldProjection("world-map stock surface changed")
        return
    end
    if modeInk and (mw or nativeVisible~=true or (not not padActive)~=modeInk.pad) then
        suspendWorldProjection("map mode host unavailable")
        return
    end
    if padActive then
        if waypoint and (optionStatus(status) or status=="lift_staging" or status=="zeppelin_staging") then
            if not call(renderControllerCrossing,map,status,quest,snapshot) then
                suspendWorldProjection("OpenMap crossing unavailable")
            end
            return
        end
        if not waypoint and finite(nav) and nav==quest and (quest==94946 or quest==95349 or powderfuseVoyages[quest])
            and optionStatus(status) and call(renderControllerQuestVoyage,map,status,quest,kind) then return end
        if not waypoint and finite(nav) and nav==quest
            and call(renderControllerReadyQuestFlight,map,status,quest,kind) then return end
        -- The controller can display a previously solved manual walk or
        -- the exact current nearby objective or static native hand-in. Neither supplies
        -- a target, changes focus, or grants any route/arrival authority.
        local auto=not waypoint and finite(nav) and nav==quest and clean(kind) and (kind=="nearby" or kind=="nearby-turn-in")
        local explicit=not waypoint and finite(nav) and nav==quest and clean(kind)
            and (kind=="hud" or kind=="selected" or kind=="turn-in" or kind=="watched")
        local measured=not waypoint and finite(nav) and nav==98407 and nav==quest and clean(kind) and kind=="turn-in"
            and type(snapshot)=="table" and clean(snapshot) and type(snapshot.path)=="table"
            and clean(snapshot.path) and snapshot.path.measuredFloorOrigin
        local journey=not waypoint and finite(nav) and nav==quest and clean(kind) and kind=="guide"
        local stageOnly=not waypoint and quest==10 and nav==quest and kind=="selected" and status=="cave_staging"
            and clean(snapshot) and type(snapshot)=="table" and snapshot.quest==quest and snapshot.caveStaging==true
            and ordinaryStockNil(snapshot.path) and clean(snapshot.selected) and type(snapshot.selected)=="table"
            and snapshot.selected.map==1446 and fraction(snapshot.selected.x,snapshot.selected.y)
            and type(AT.db)=="table" and AT.db.enabled~=false and AT.db.showQuestRoute~=false
            and call(AT.GetWalkingTravelSuspension)==nil
        if (stageOnly or (waypoint or auto or explicit or measured or journey) and status=="routed") and (controllerWalkPhase() or layered) or bearing and controllerWalkPhase() then
            pad=controllerSurface(map)
        end
        if not pad then suspendWorldProjection("OpenMap controller view");return end
        local _,epoch=call(AT.GetSignedOverviewPinEpoch)
        local side=call(UnitFactionGroup,"player")
        if not finite(epoch) or side~="Alliance" and side~="Horde" or not AT.char then
            suspendWorldProjection("OpenMap controller waypoint unavailable");return
        end
        pad.epoch,pad.side,pad.character,pad.settings=epoch,side,AT.char,AT.db
        if bearing then pad.autoSource=kind;pad.auto=snapshot.current end
        if stageOnly then
            pad.caveLabel,pad.autoSource=true,kind
            pad.auto=controllerCaveStageLegend(pad,snapshot)
        end
    end
    if not mw and AT.IsOpenMapDungeonSurfaceActive() then suspendWorldProjection("OpenMap dungeon view");return end
    local full=(status=="routed" or status=="road")
    local usable=clean(snapshot) and type(snapshot)=="table" and finite(snapshot.quest) and snapshot.quest==quest
    local walk=full and usable and clean(snapshot.path) and type(snapshot.path)=="table"
        and clean(snapshot.path.waypoints) and type(snapshot.path.waypoints)=="table"
        and finite(snapshot.segment) and snapshot.segment%1==0 and snapshot.segment>=1
        and snapshot.segment<#snapshot.path.waypoints and finite(snapshot.fraction)
        and snapshot.fraction>=0 and snapshot.fraction<=1
    if full and not walk then AT.HideWorldQuestRoute("missing route geometry");return end
    if pad and not waypoint and not pad.caveLabel and not bearing then
        pad.autoSource=kind
        if layered and walk then
            pad.auto=function() return call(AT.IsCavePathCurrent,snapshot.path)==true end
        elseif kind=="selected" and walk and quest==10 and snapshot.caveStaging then
            pad.cave=call(AT.CaptureOpenMapScrimshankApproach,snapshot.path,snapshot.selected,pad.module,kind)
            pad.auto=pad.cave
        elseif kind=="guide" and walk then
            pad.auto,pad.searchBookmark=call(AT.CaptureOpenMapGuideWalk,snapshot.path,quest,snapshot.selected,pad.module)
        elseif kind=="turn-in" and walk and quest==98407 and snapshot.path.measuredFloorOrigin then
            pad.measured=call(AT.CaptureOpenMapMeasuredReadyPaint,snapshot.path,quest,snapshot.selected,pad.module)
            pad.auto=pad.measured
        else
            local nativeReady=kind=="turn-in"
            pad.explicitReady=nativeReady or kind=="hud" and call(AT.IsQuestTurnInNavigation,quest)==true
            pad.nativeSelected=kind=="selected"
            pad.nativeWatched=kind=="watched"
            pad.nativeObjective=pad.nativeWatched or pad.nativeSelected
            if walk then
                pad.auto,pad.commitNativeItemPaint=call(AT.CaptureOpenMapNativeObjectivePaint,snapshot.path,quest,snapshot.selected,pad.module,
                    kind=="nearby-turn-in" or pad.explicitReady,kind=="hud" or pad.nativeObjective or nativeReady,
                    pad.nativeSelected,nativeReady,pad.nativeWatched,pad.host)
            end
        end
        if type(pad.auto)~="function" then suspendWorldProjection("OpenMap objective not currently verified");return end
    end
    local directStockPin
    if pad and layered and walk and snapshot.path.transitLeg then
        pad.autoSource=kind;pad.auto=function() return call(AT.IsCavePathCurrent,snapshot.path)==true end
    end
    if walk and waypoint and not (layered and snapshot.path.transitLeg) and type(AT.GetSelectedUserWaypoint)=="function" then
        -- All manual destinations share the same internal ID. A pin can
        -- move between the walking update and world painting; require the
        -- same resolved destination before reusing its geometry.
        local selected=snapshot.selected
        local current,openOwner,rawChart=call(AT.GetSelectedUserWaypoint,nil,not pad and not layered and selected or nil)
        local match=layered and call(AT.IsCavePathCurrent,snapshot.path) or stockChartInk.pinMatch(snapshot,openOwner,rawChart)
        if pad and match==true and clean(current) and type(current)=="table"
            and call(AT.IsActiveTownServiceWaypoint,current)==true then
            pad.town=call(captureControllerTownWalk,pad,snapshot.path,current,rawChart,openOwner)
        end
        if not clean(selected) or type(selected)~="table" or not finite(selected.map)
            or not fraction(selected.x,selected.y)
            or not clean(current) or type(current)~="table" or not finite(current.map)
            or not fraction(current.x,current.y)
            or selected.map~=current.map or selected.x~=current.x or selected.y~=current.y
            or match==false or pad and match~=true then
            AT.HideWorldQuestRoute("waypoint changed or loading")
            return
        end
        if not pad and match==true and openOwner==nil and rawChart==current.map then
            directStockPin=current
        elseif pad and pad.api.version==7 and snapshot.path.nearbyApproach==true and openOwner==nil and rawChart==1449
            and current.map==1449 and not (snapshot.path.observedApproach or snapshot.caveStaging) then
            local read=pad.module.WaypointPoint
            if type(read)=="function" and clean(read) then
                pad.authoredStand=call(AT.CaptureNativeAuthoredStandPaint,snapshot.path,current,pad.epoch,pad.side)
                if pad.authoredStand then pad.authoredStandRead=read end
            end
        end
        if pad and not pad.town and not controllerPinOwner(current,openOwner,rawChart) then
            if openOwner==nil and rawChart==current.map then
                pad.scopedStock=call(AT.CaptureOpenMapScopedStockPin,snapshot.path,current,rawChart,pad.module)
            end
            if type(pad.scopedStock)~="function" then
                AT.HideWorldQuestRoute("waypoint changed or loading")
                return
            end
        end
    end

    -- The controller can display only independently audited direct
    -- OpenMap dry approaches on paths 301, 302 and outbound 285.
    -- Its actual waypoint remains the layered far berth, never a stop
    -- that this painter (or these routes) can claim to reach.
    local stage=pad and walk and snapshot.path.gromgolApproach
    local stagePin=clean(stage) and type(stage)=="table" and stage.goal
    local padStage=clean(stagePin) and type(stagePin)=="table" and clean(stagePin.stageOpenOwner)
        and type(stagePin.stageOpenOwner)=="table" and finite(stagePin.stageOpenEpoch)
        and (stage.source==1434 and stagePin.map==1420 or stage.source==1420 and stagePin.map==1434
            or stage.direct285==true and stage.source==1434 and stagePin.map==1411
            or stage.direct302==true
                and (stage.source==1411 and stagePin.map==1420 or stage.source==1420 and stagePin.map==1411))
    -- Only the signed, directly owned Freewind dry approaches can paint
    -- on this controller. There is no line across either lift landing.
    local lift=pad and walk and snapshot.path.freewindApproach
    local liftPin=clean(lift) and type(lift)=="table" and lift.goal
    local padLift=clean(liftPin) and type(liftPin)=="table" and liftPin.map==1441
        and (lift.stage==1 or lift.stage==2) and clean(liftPin.openOwner)
        and type(liftPin.openOwner)=="table" and finite(liftPin.openEpoch)
    if pad and walk and waypoint and (stage or lift) and not (padStage or padLift) then
        local goal,openOwner,rawChart=call(AT.GetSelectedUserWaypoint)
        if sameTravelPoint(goal,snapshot.selected) then
            pad.nativeStage=call(captureControllerNativeStage,pad,snapshot.path,goal,openOwner,rawChart)
            if pad.nativeStage then padStage,padLift=stage~=nil,lift~=nil end
        end
    end
    -- The two exact layered coastal walks have their own proof. The
    -- normal controller must not turn another measured floor into a pin.
    local padCoast=pad and walk and (snapshot.path.durotarFloorArc or snapshot.path.teldrassilFloorArc)
        and call(AT.GetCertifiedOpenMapCoastChart,snapshot.path)
    local narrowChart,narrowStock,narrowRead
    if walk and snapshot.path.surveyedNarrowOrigin then
        narrowRead=pad and pad.module.WaypointPoint
        narrowChart,narrowStock=call(AT.GetPublishedOpenMapSurveyedChart,snapshot.path,false,pad and pad.module,narrowRead)
    end
    if pad and not pad.caveLabel and (not walk or snapshot.path.roadAware or (snapshot.caveStaging or snapshot.path.caveStaging) and not pad.cave
        or snapshot.path.freewindApproach and not padLift
        or snapshot.path.gromgolApproach and not padStage or snapshot.path.measuredFloorOrigin and not pad.measured
        or snapshot.path.surveyedNarrowOrigin and not narrowChart
        or (snapshot.path.durotarFloorArc or snapshot.path.teldrassilFloorArc) and not padCoast
        or snapshot.path.nearbyApproach and not pad.authoredStand or snapshot.path.observedApproach
        or call(AT.GetWalkingTravelSuspension)~=nil) then
        suspendWorldProjection("OpenMap controller walk unavailable")
        return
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
    local staging=usable and snapshot.caveStaging or not (snapshot and snapshot.privateWorldWitness) and quest==10 and call(AT.GetScrimshankStagingTarget,10,1446)
    local flight,directLeg
    if not (chartInk or modeInk or snapshot and snapshot.privateWorldWitness) and not pad and not staging and not (walk and (snapshot.path.freewindApproach or snapshot.path.gromgolApproach)) then
        local ok,text,_,_,_,leg=pcall(flightInstruction,status,quest,kind,snapshot)
        if ok and clean(text) then flight=text end
        if flight and waypoint and not (walk or mw) and nativeVisible==true and clean(leg) then directLeg=leg end
        if directLeg and call(AT.IsStockTravelLegDismissed,directLeg)==true then flight,directLeg=nil,nil end
    end
    local calculating=status=="planning" or status=="replan" or status=="loading"
    local guide=finite(nav) and nav==quest and kind=="guide"
    local turnIn=not waypoint and call(AT.IsQuestTurnInNavigation,quest)
    if not walk and not flight and not bearing and status~="cave_staging" and not calculating then
        AT.HideWorldQuestRoute("no walking geometry")
        return
    end
    local id=pad and pad.id or map and call(map.GetMapID,map)
    if not finite(id) and m then id=call(C_Map.GetBestMapForUnit,"player") end
    if not finite(id) then AT.HideWorldQuestRoute("world-map chart loading");return end
    local kinds=Enum and Enum.UIMapType
    local kindOnMap,parentOnMap=mapKind(id,not pad and map and lines and lines.mapHost==map and lines.chart==id)
    -- A visible map can publish its numeric ID before its chart metadata.
    -- No world-map drawing until we can rule out an instance/cave surface.
    -- The minimap and walking snapshot do not depend on the displayed chart.
    if type(C_Map.GetMapInfo)=="function" and (not finite(kindOnMap) or kindOnMap%1~=0
        or kindOnMap<0 or kindOnMap>(kinds and kinds.Micro or 5)) then
        suspendWorldProjection("world-map chart loading")
        return
    end
    local child
    if kindOnMap==(kinds and kinds.Micro or 5) or kindOnMap==(kinds and kinds.Dungeon or 4) then
        if layered and walk and not (pad or mw or chartInk or modeInk) then
            child=call(stockChartInk.layeredChild,map,id,snapshot)
        elseif kindOnMap==(kinds and kinds.Micro or 5) and walk and status=="routed" and not (pad or mw or chartInk or modeInk) then
            child=call(stockChartInk.outdoorChild,map,id,parentOnMap,snapshot,quest,kind)
        end
        if not child then suspendWorldProjection("interior chart unavailable");return end
    end
    local nextStitch,ownCanvas,ownPort,pinLevel,ownUnavailable,ownStrata,ownArt
    if not pad then nextStitch,ownCanvas,ownPort,pinLevel,ownUnavailable,ownStrata,ownArt=openMapSurface(map,r~=nil) end
    if (child or chartInk or modeInk) and (nextStitch or ownCanvas or ownUnavailable) then
        suspendWorldProjection("world-map stock surface changed")
        return
    end
    if walk and snapshot.path.current71542Graph and not (pad or mw or nextStitch)
        and clean(OpenMapAPI) and type(OpenMapAPI)=="table" and call(OpenMapAPI.Showing)=="stitched" then
        suspendWorldProjection("OpenMap projection unavailable")
        return
    end
    if ownUnavailable then suspendWorldProjection("OpenMap canvas unavailable");return end
    local parent=pad and pad.host or m and m.view or ownCanvas or (map and call(map.GetCanvas,map))
    local sizeHost=m and m.canvas or parent
    if not measurable(parent) or not measurable(sizeHost) then suspendWorldProjection("world-map canvas unavailable");return end
    local w,h=stockChartInk.dimensions(sizeHost,walk and not (pad or m or ownCanvas) and snapshot.path,id,map,walk and not nextStitch and snapshot.previousInkPath)
    if not finite(w) or not finite(h) or w<1 or h<1 then
        if walk and rawequal(canvas,parent) and AT.HasWorldRouteBank(snapshot.path,quest) then return end
        suspendWorldProjection("world-map dimensions unavailable");return
    end
    local changedSurface=parent~=canvas
    local combatPin=changedSurface and nextStitch and directStockPin and not layered
        and stockChartInk.combatPin(snapshot,map,id,parent,nextStitch)
    do
        local prepared,waiting=setup(parent,walk and snapshot.path,quest)
        if not prepared then if not waiting then AT.HideWorldQuestRoute() end;return end
    end
    local nextKey=m and (tostring(parent)..":"..tostring(db.map)..":"..tostring(db.mode)..":"..tostring(m.active)
        ..":"..tostring(mw.PaperAtlas and mw.PaperAtlas.state)..":"..tostring(mw.Seamless and mw.Seamless.state))
    if mapWise~=r or mapWiseKey~=nextKey then
        mapWise,mapWiseKey=r,nextKey
        projectedPath,projectedMap,points=nil,nil,nil
    end
    if (controller or pad) and not sameControllerBasis(controller,pad) then
        projectedPath,projectedMap,points=nil,nil,nil
    end
    controller=pad
    if changedSurface or not rawequal(stitch,nextStitch) then
        stitch=nextStitch
        projectedPath,projectedMap,points=nil,nil,nil
    end
    local port=pad and pad.port or ownPort or (map and map.ScrollContainer)
    local canvasLevel=call(canvas.GetFrameLevel,canvas)
    local level=(finite(canvasLevel) and canvasLevel or 0)+15
    local artScale=1
    local layoutReceipt
    if pad then
        local l,b,pw,ph,cl,cb,ch,ps,cs=controllerBounds(pad,w,h)
        if not l then suspendWorldProjection("OpenMap controller viewport unavailable");return end
        local left,right=math.max(0,(l*ps-cl*cs)/(w*cs)),math.min(1,((l+pw)*ps-cl*cs)/(w*cs))
        local top,bottom=math.max(0,((cb+ch)*cs-(b+ph)*ps)/(h*cs)),math.min(1,((cb+ch)*cs-b*ps)/(h*cs))
        if right<=left or bottom<=top then AT.HideWorldQuestRoute();return end
        viewBounds=stockChartInk.bounds(left,right,top,bottom)
        artScale=math.max(1,cs/ps)
        pad.bounds={l,b,pw,ph,cl,cb,ch,ps,cs}
    elseif m then
        local rect,scale=call(m.Viewport,m)
        local l,t,right,b
        if type(rect)=="table" then l,t,right,b=unpack(rect) end
        if finite(l) and finite(t) and finite(right) and finite(b) and right>l and b>t then
            viewBounds=stockChartInk.bounds(l,right,t,b)
            if finite(scale) and scale>0 then artScale=math.max(1,scale) end
        elseif type(m.Viewport)=="function" then
            -- Active MapWise view is measurable only with a readable viewport;
            -- a transient or empty rectangle does not expose the full canvas.
            suspendWorldProjection("MapWise viewport unavailable")
            return
        else
            viewBounds=stockChartInk.full
        end
    else
        local art=pad and pad.top or ownArt or stitch and call(stitch.ArtTopLevel)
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
            local l,b,pw,ph,cl,cb,ch,emptyLayout=stockChartInk.viewportPair(map,id,port,canvas,w,h,
                walk and not ownCanvas and snapshot.path,walk and snapshot.previousInkPath)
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
                viewBounds=stockChartInk.bounds(left,right,top,bottom)
                -- MapCanvas can fit the art below unit scale. Keep the
                -- walk stroke in viewport units, with bounded compensation.
                local floorScale=walk and snapshot.path.current71542Graph==true and .125 or 1
                artScale=math.max(floorScale,cs/ps)
                if walk and (snapshot.path.current71542Graph==true and not layered or layered and AT.RoutePhysicalPending and AT.RoutePhysicalPending.canStageLayered) and not (child or flight) then
                    local host=canvas
                    local pr,cr,pscale,cscale=port.GetRect,host.GetRect,port.GetEffectiveScale,host.GetEffectiveScale
                    local api=stitch
                    local readView=api and api.GetView
                    local vu,vv,vz
                    if readView then vu,vv,vz=call(readView) end
                    -- Match the precise measured viewport used for clipping,
                    -- not only map/host identity or visibility of cached pixels.
                    -- An ordinary resize/pan during a native callback invalidates
                    -- this draft without withdrawing either previous bank.
                    layoutReceipt=function()
                        if not (canvas==host and map==WorldMapFrame and measurable(map) and measurable(host)
                            and measurable(port) and rawequal(pr,port.GetRect) and rawequal(cr,host.GetRect)
                            and rawequal(pscale,port.GetEffectiveScale) and rawequal(cscale,host.GetEffectiveScale)
                            and stitch==api and call(map.GetMapID,map)==id) then return false end
                        local aw,ah=stockChartInk.dimensions(host,not ownCanvas and snapshot.path,id,map,snapshot.previousInkPath)
                        if aw~=w or ah~=h then return false end
                        local a,B,c,d,e,f,g=stockChartInk.viewportPair(map,id,port,host,w,h,
                            not ownCanvas and snapshot.path,snapshot.previousInkPath)
                        if a~=l or B~=b or c~=pw or d~=ph or e~=cl or f~=cb or g~=ch then return false end
                        if call(pscale,port)~=ps or call(cscale,host)~=cs then return false end
                        if readView and finite(vu) and finite(vv) and finite(vz) then
                            if not rawequal(readView,api.GetView) then return false end
                            local u,v,z=call(readView)
                            if u~=vu or v~=vv or z~=vz then return false end
                        end
                        return canvas==host and stitch==api and map==WorldMapFrame and call(map.GetMapID,map)==id
                    end
                end
            else
                -- An unreadable live viewport is not the whole canvas.
                -- Atlas geometry may have rebuilt without a new canvas or map ID.
                -- Keep the solved route; reproject it when the viewport is ready.
                if emptyLayout and finite(ps) and ps>0 and finite(cs) and cs>0
                    and rawequal(port.Child,canvas) and call(canvas.GetParent,canvas)==port
                    and call(port.GetParent,port)==map
                    and call(AT.HasCommittedWorldPaint,snapshot,quest,AT.routeInkPair)==true then
                    lines.pendingSuffix=snapshot.path~=lines.walkPath and snapshot.path or nil
                    return
                end
                -- Transient zoom/layout can lose a rectangle on the same
                -- visible canvas. Preserve the last verified same-route ink
                -- while the normal joint update waits for a real viewport.
                if walk and AT.HasWorldRouteBank(snapshot.path,quest) then return end
                suspendWorldProjection("world-map viewport geometry unavailable")
                return
            end
        else
            viewBounds=stockChartInk.full
        end
    end
    -- OpenMap raises its icon/art strata after opening. Follow the actual
    -- exposed own-view layer as the working Gatherer overlay does.
    if ownStrata and type(overlay.SetFrameStrata)=="function" and call(overlay.GetFrameStrata,overlay)~=ownStrata then
        overlay:SetFrameStrata(ownStrata)
    end
    if overlay.questRouteLevel~=level or call(overlay.GetFrameLevel,overlay)~=level and type(overlay.GetFrameLevel)=="function" then
        overlay:SetFrameLevel(level)
        overlay.questRouteLevel=level
    end
    stockChartInk.anchorCaption(w*(viewBounds[1]+viewBounds[2])/2,-h*viewBounds[3]-15)
    local used,x,y,text=0
    -- Only the immediately preceding verified bank can be remapped.
    -- Reproject normally and require the same canvas and exact end vertex.
    local switchTicket=walk and AT.routeInkPair
    local switchFront=switchTicket and switchTicket.switchFront
    local reopened=switchFront and switchFront.closedWorld==map and stockChartInk.receipt(overlay.IsShown,overlay,false)
    local resizedParked=switchTicket and not snapshot.privateWorldWitness and lines.parked==snapshot.path and lines.walkQuest==quest
        and lines.chart==id and lines.mapHost==map and lines.canvasHost==canvas and not changedSurface
        and (stitch or lines.artID==displayedArt(map)) and (lines.chartW~=w or lines.chartH~=h)
        and stockChartInk.receipt(overlay.IsShown,overlay,false)
    if resizedParked or reopened and lines.parked and lines.parked~=snapshot.path then
        -- This old world front is already genuinely hidden. Retire only
        -- its owned hidden local strokes without revoking the new mini
        -- ticket. A resized same-path park also has obsolete local pixel
        -- coordinates, so drain it before a native layer Show could reveal
        -- them. New world strokes are staged independently; the prior
        -- visible mini cannot retire before that positive pair.
        local bank,layer,host=lines,overlay,canvas
        local old=resizedParked and {path=snapshot.path,quest=quest} or switchFront.r
        local oldSnapshot=resizedParked and snapshot or switchFront.p.snapshot
        local oldBank=resizedParked and bank or switchFront.worldBank
        local drain=bank.hiddenSwitchDrain
        if not drain then
            if call(AT.HasParkedRouteSwitchWorldBank,oldSnapshot,old.quest,oldBank)~=true then return end
            drain={path=old.path,quest=old.quest,layer=layer,host=host,map=map}
            bank.hiddenSwitchDrain=drain
        end
        if not (drain.path==old.path and drain.quest==old.quest and drain.layer==layer and drain.host==host and drain.map==map
            and bank.parked==old.path and bank.walkQuest==old.quest and not bank.revoked) then return end
        local function current()
            return AT.routeInkPair==switchTicket and not switchTicket.revoked and not switchTicket.published
                and bank==lines and layer==overlay and host==canvas and bank.hiddenSwitchDrain==drain
                and map==WorldMapFrame and call(layoutReceipt)==true and switchTicket.ownerCurrent()
                and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)
                and stockChartInk.receipt(layer.IsProtected,layer,false) and stockChartInk.receipt(layer.IsShown,layer,false)
        end
        local function retire(r)
            if not (current() and measurable(r) and stockChartInk.receipt(r.GetParent,r,layer)
                and stockChartInk.receipt(r.IsProtected,r,false) and switchTicket.ownerEpochCurrent()) then return false end
            -- A previous attempt may have hidden the body but not its
            -- glow. Resume the exact local drain, never require already
            -- confirmed hidden art to become shown again.
            local ok,shown=pcall(r.IsShown,r)
            if not (ok and clean(shown) and type(shown)=="boolean") then return false end
            if not current() or not measurable(r) or not stockChartInk.receipt(r.GetParent,r,layer)
                or not stockChartInk.receipt(r.IsProtected,r,false) or not switchTicket.ownerEpochCurrent() then return false end
            if not shown then return true end
            local accepted,result=pcall(r.Hide,r)
            return accepted and clean(result) and result~=false and stockChartInk.receipt(r.IsShown,r,false)
                and current() and measurable(r) and stockChartInk.receipt(r.GetParent,r,layer)
                and stockChartInk.receipt(r.IsProtected,r,false) and switchTicket.ownerEpochCurrent()
        end
        for _,r in ipairs(bank) do
            if r.nqtShown then
                if not retire(r) or not retire(r.autoTrackGlow) then return end
                r.nqtShown=false
            end
        end
        if stockChartInk.routeEndOwned(bank,bank.routeEnd,layer) and not retire(bank.routeEnd) then return end
        -- A later old-region native callback may have changed an earlier
        -- hidden spare. Prove all local membership before the new owner
        -- can reuse this hidden pool, never write a foreign spare.
        for _,r in ipairs(bank) do
            local glow=r.autoTrackGlow
            if not (measurable(r) and measurable(glow) and stockChartInk.receipt(r.GetParent,r,layer)
                and stockChartInk.receipt(glow.GetParent,glow,layer) and stockChartInk.receipt(r.IsProtected,r,false)
                and stockChartInk.receipt(glow.IsProtected,glow,false)
                and stockChartInk.receipt(r.IsShown,r,false) and stockChartInk.receipt(glow.IsShown,glow,false)) then return end
        end
        if not current() or not switchTicket.ownerEpochCurrent() then return end
        bank.walkPath,bank.walkQuest,bank.parked,bank.closedPin,bank.privateOutsideView,bank.emptyWorld=nil,nil,nil,nil,nil,nil
        bank.parentPin,bank.childPin,bank.pendingSuffix,bank.guard=nil,nil,nil,nil
        bank.hiddenSwitchDrain=nil;bank.drained=true
    end
    if reopened or resizedParked then switchTicket.reopenHiddenSwitch=true end
    if lines.parked and (not walk or lines.parked~=snapshot.path or lines.chart~=id
        or lines.mapHost~=map or lines.canvasHost~=canvas
        or changedSurface or (not stitch and lines.artID~=displayedArt(map)))
        and not (snapshot and snapshot.privateWorldWitness and call(snapshot.privateWorldWitness)==true) then
        -- Chart/host/art mismatch invalidates the parked pixels. An
        -- ordinary size change on the same native canvas does not:
        -- leave its layer parked and let the current joint ticket draw
        -- freshly projected geometry before revealing the world bank.
        AT.HideWorldQuestRoute("parked surface changed")
        if AT.routeInkPair then return end
    end
    local transaction=walk and AT.routeInkPair
    if transaction then
        if transaction.quest~=quest or transaction.path~=snapshot.path or transaction.rollback then return end
        stockChartInk.stagePair(transaction,snapshot.path,not (pad or m or child) and map or nil,id,layoutReceipt)
    elseif walk and lines.walkPath~=snapshot.path and lines.walkPath==snapshot.previousInkPath
        and lines.chart==id and lines.canvasHost==canvas
        and AT.HasWorldRouteBank() and call(AT.HasMinimapRouteBank)==true then
        -- A map-only callback cannot promote NEW geometry ahead of its
        -- minimap. A same-route projection change is not a replacement.
        return
    end
    lines.continues=walk and snapshot.previousInkPath and snapshot.previousInkPath==lines.walkPath
        and lines.chart==id and lines.mapHost==map and lines.canvasHost==canvas
        and lines.chartW==w and lines.chartH==h and snapshot.path or nil
    lines.visibleHost=call(overlay.IsVisible,overlay)==true
    lines.paintTick=(lines.paintTick or 0)+1
    lines.zoomPending=nil
    lines.zoomChart=walk and lines.chart==id and lines.mapHost==map and not changedSurface
        and not (pad or m or ownCanvas) and snapshot.path.current71542Graph==true
    lines.revoked,lines.revealed,lines.guard=nil,nil,nil
    lines.leading=nil
    local clippedStrokes,outsidePort,privateOffscreen
    local watchClipped=stitch and not (pad or m or ownCanvas or flight) and port and waypoint and status=="routed"
        and walk and #snapshot.path.waypoints<=128 and snapshot.selected and snapshot.selected.map==id
        and finite(stitch.version) and stitch.version>=7 and type(port.GetRect)=="function" and type(canvas.GetRect)=="function"
    local edgeScope,recoveryUsed,stockWitness,stockChecked,crossInvalid,stockArt
    if walk then
        local path=snapshot.path
        local recoverPending=waypoint and path.roadAware==false and not path.coldForwardWaypoint
            and not path.measuredFloorOrigin and not path.surveyedNarrowOrigin and not path.questSurveyPhase
            and not path.durotarFloorArc and not path.teldrassilFloorArc and not path.gromgolApproach and not path.freewindApproach
            and not path.signedAlternative and not snapshot.caveStaging
            and (pad and not pad.town and not pad.autoSource and not pad.explicitReady and not pad.nativeObjective and not pad.cave and not pad.nativeStage
                or not (pad or stitch or mapWise or ownCanvas) and (id==1414 or id==1415))
        local mark=path.openMapCrossZoneProjection
        if waypoint and not (pad or stitch or mapWise or ownCanvas)
            and port and mark and (id==mark[1] or id==mark[2]) then
            local maps=C_Map
            local fwd,inv,info,vec=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,maps.GetMapInfo,CreateVector2D
            edgeScope={work=0,forward=fwd,inverse=inv,info=info,vector=vec,map=id,world=mark[3],maps=maps}
            edgeScope.prepare=function()
                local side=call(UnitFactionGroup,"player")
                local c=call(maps.GetBestMapForUnit,"player")
                local root=mark[3]==0 and 1415 or 1414
                local read=AT.GetManualTaxiWalkingPin
                local p,token,epoch,source=call(read,mark[2])
                if not ((side=="Alliance" or side=="Horde") and clean(source) and source=="openmap" and p
                    and snapshot.selected and p.map==snapshot.selected.map and p.x==snapshot.selected.x and p.y==snapshot.selected.y
                    and finite(epoch) and call(AT.DoesPublishedWaypointMatch,path,token,nil)==true) then return false end
                local owner,settings,body,sourcePose=AT.char,AT.db,UnitPosition,maps.GetPlayerMapPosition
                local nativeBest,worldMapMeta,canvasRead=maps.GetBestMapForUnit,map.GetMapID,map.GetCanvas
                local api,addon=OpenMapAPI,OpenMap
                if not clean(api) or type(api)~="table" or not clean(addon) or type(addon)~="table" then return false end
                local resolve=addon.GetModule
                local provider=call(resolve,addon,"worldmap",true)
                if not clean(provider) or type(provider)~="table" then return false end
                local reader=provider.WaypointPoint
                local ground,city=AT.IsRecoveredWaypointOriginGround,maps.IsCityMap
                local _,build=call(GetBuildInfo)
                if not clean(build) or build~="71139" and build~="71309" and build~="71346" then return false end
                local function typed(map,kind,parent)
                    local row=call(info,map)
                    if not clean(row) or type(row)~="table" then return false end
                    local a,b,d=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
                    return finite(a) and a==map and finite(b) and b==kind and finite(d) and d==parent
                end
                local function grounded()
                    local zone=kinds and kinds.Zone or 3
                    if not finite(c) or c~=mark[1] and c~=mark[2] or not controllerWalkPhase()
                        or call(InCombatLockdown)~=false or call(city,mark[1])~=false
                        or call(city,mark[2])~=false or not typed(mark[1],zone,root)
                        or not typed(mark[2],zone,root) or not typed(root,kinds and kinds.Continent or 2,947) then return false end
                    local pos=call(sourcePose,c,"player")
                    local u,v
                    if clean(pos) and pos then u,v=call(pos.GetXY,pos) end
                    if not fraction(u,v) or u==0 and v==0 then return false end
                    local w,point=call(fwd,c,call(vec,u,v))
                    local X,Y
                    if clean(point) and point then X,Y=call(point.GetXY,point) end
                    local x,y,z,area=call(body,"player")
                    return finite(w) and w==mark[3] and finite(area) and area==w and finite(X) and finite(Y)
                        and finite(x) and finite(y) and finite(z) and (x-X)^2+(y-Y)^2<=.10^2
                        and call(ground,{map=c,x=u,y=v},w,x,y,z)==true
                end
                local function stable()
                    return rawequal(C_Map,maps) and rawequal(maps.GetWorldPosFromMapPos,fwd)
                        and rawequal(maps.GetMapPosFromWorldPos,inv) and rawequal(maps.GetMapInfo,info)
                        and rawequal(AT.char,owner) and rawequal(AT.db,settings) and settings.enabled~=false
                        and settings.showQuestRoute~=false and rawequal(maps.GetPlayerMapPosition,sourcePose)
                        and rawequal(CreateVector2D,vec) and rawequal(UnitPosition,body) and rawequal(maps.GetBestMapForUnit,nativeBest)
                        and rawequal(AT.GetManualTaxiWalkingPin,read) and rawequal(map.GetMapID,worldMapMeta)
                        and rawequal(map.GetCanvas,canvasRead) and rawequal(WorldMapFrame,map)
                        and rawequal(AT.IsRecoveredWaypointOriginGround,ground) and rawequal(maps.IsCityMap,city)
                        and rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon) and rawequal(addon.GetModule,resolve)
                        and rawequal(provider.WaypointPoint,reader)
                end
                local function viewport()
                    if not (measurable(map) and measurable(port) and measurable(canvas)
                        and call(map.IsVisible,map)==true and call(worldMapMeta,map)==id
                        and rawequal(call(canvasRead,map),canvas) and rawequal(map.ScrollContainer,port)
                        and call(canvas.GetWidth,canvas)==w and call(canvas.GetHeight,canvas)==h
                        and call(AT.IsOpenMapDungeonSurfaceActive)==false and call(AT.IsOpenMapPadSurfaceActive)==false) then return false end
                    local l,b,pw,ph=call(port.GetRect,port)
                    local cl,cb,_,ch=call(canvas.GetRect,canvas)
                    local ps,cs=call(port.GetEffectiveScale,port),call(canvas.GetEffectiveScale,canvas)
                    return finite(l) and finite(b) and finite(pw) and pw>0 and finite(ph) and ph>0
                        and finite(cl) and finite(cb) and finite(ch) and finite(ps) and ps>0 and finite(cs) and cs>0
                        and math.max(0,(l*ps-cl*cs)/(w*cs))==viewBounds[1]
                        and math.min(1,((l+pw)*ps-cl*cs)/(w*cs))==viewBounds[2]
                        and math.max(0,((cb+ch)*cs-(b+ph)*ps)/(h*cs))==viewBounds[3]
                        and math.min(1,((cb+ch)*cs-b*ps)/(h*cs))==viewBounds[4]
                end
                if not (stable() and grounded() and viewport() and stable()) then return false end
                edgeScope.finish=function()
                    if not stable() then return false end
                    local a,b,e,k=call(read,mark[2])
                    local _,freshBuild=call(GetBuildInfo)
                    local who=call(UnitFactionGroup,"player")
                    return a and a.map==p.map and a.x==p.x and a.y==p.y and clean(k) and k=="openmap"
                        and rawequal(b,token) and finite(e) and e==epoch and call(AT.DoesPublishedWaypointMatch,path,b,nil)==true
                        and call(nativeBest,"player")==c and clean(who) and who==side and clean(freshBuild) and freshBuild==build
                        and grounded() and viewport() and rawequal(call(resolve,addon,"worldmap",true),provider) and stable()
                end
                return true
            end
        end
        local stockRoundTrip=recoverPending==true and directStockPin~=nil
            and #path.waypoints<=128 and not (pad or stitch or mapWise or ownCanvas) and (id==1414 or id==1415)
        local maps=C_Map
        local forward,inverse=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
        local root=path.navVersion=="NQTDB-world0-71542-strict-1" and 1415
            or path.navVersion=="NQTDB-world1-71542-strict-1" and 1414 or nil
        local stockWalk=path.current71542Graph==true and not (pad or stitch or mapWise or ownCanvas)
        local atlas=stockWalk and id==947 and kindOnMap==1 and root or nil
        local zoneWorld=stockWalk and root and kindOnMap==3 and parentOnMap==root
            and (root==1415 and 0 or 1) or nil
        -- A hidden child can rebuild without a root map event.
        if zoneWorld and (call(canvas.IsVisible,canvas)~=true or port and call(port.IsVisible,port)~=true) then
            suspendWorldProjection("world-map zone surface hidden")
            return
        end
        local dryOverview=stockWalk and (atlas~=nil or (id==1414 or id==1415) and kindOnMap==2 and parentOnMap==947)
        if path.current71542Graph==true and not (pad or stitch or mapWise or ownCanvas) then
            stockArt=displayedArt(map)
            if stockArt==nil then
                suspendWorldProjection("world-map artwork unavailable")
                return
            end
        end
        -- Forget only the temporary long-route projections. Keep healthy
        -- native vertices and the existing failed-vertex retry queue hot.
        if points and points.rectSlots then
            for _,i in ipairs(points.rectSlots) do points[i]=nil end
            points.rectUsed,points.rectSlots=nil,nil
        end
        local prior=points and points.edgeBasis
        local basis=points and points.stitchedBasis
        local u0,v0,z0
        if path.current71542Graph and stitch and finite(stitch.version)
            and (stitch.version>=7 or stitch.version>=6 and type(stitch.GetView)=="function") then
            u0,v0,z0=call(stitch.GetView)
            if not (finite(u0) and finite(v0) and finite(z0) and z0>0 and call(stitch.Showing)=="stitched"
                and call(stitch.IsStitched)==true and finite(call(stitch.ArtTopLevel))) then
                suspendWorldProjection("OpenMap projection unavailable")
                return
            end
        end
        -- A stitched host can change its projection without changing
        -- Blizzard's map ID, the canvas object or the API table.
        local changed=path.current71542Graph and basis and stitch and
            (not rawequal(basis.project,stitch.CanvasFromWorldPos)
            or not rawequal(basis.worldFromMap,stitch.WorldFromMap) or not rawequal(basis.mapFromWorld,stitch.MapFromWorld)
            or not rawequal(basis.forward,forward)
            or not rawequal(basis.maps,maps) or not rawequal(basis.vector,CreateVector2D)
            or basis.u~=u0 or basis.v~=v0 or basis.zoom~=z0)
            or points and mapWise and (not points.mapWiseBasis
                or not rawequal(points.mapWiseBasis.project,mapWise.Projection)
                or not rawequal(points.mapWiseBasis.maps,maps)
                or not rawequal(points.mapWiseBasis.forward,forward)
                or not rawequal(points.mapWiseBasis.vector,CreateVector2D))
            or points and (points.rectUsed or points.atlas~=atlas or points.stockArt~=stockArt or points.stockRoundTrip~=stockRoundTrip
                or points.zoneWorld~=zoneWorld or zoneWorld and not rawequal(points.directVector,CreateVector2D)
                or (stockRoundTrip or dryOverview or zoneWorld) and (not rawequal(points.stockMaps,maps)
                    or not rawequal(points.stockForward,forward) or not rawequal(points.stockInverse,inverse)))
            or edgeScope and (not prior or not rawequal(prior.maps,edgeScope.maps)
            or not rawequal(prior.info,edgeScope.info) or not rawequal(prior.forward,edgeScope.forward)
            or not rawequal(prior.inverse,edgeScope.inverse) or not rawequal(prior.vector,edgeScope.vector))
            or prior and not edgeScope
        -- Some exposed map projections can change their internal transform
        -- while their frame, provider table, callback and map ID stay put.
        -- On MapWise or an older stitched surface without a view tuple,
        -- compare at most two previously projected vertices to the live
        -- provider. Unreadable or displaced anchors invalidate cached
        -- pixels, not the solved route or selected destination.
        if not changed and path==projectedPath and id==projectedMap and points
            and (mapWise or stitch and not finite(u0)) then
            local first,last=points.externalFirst,points.externalLast
            for _,i in ipairs({first,last~=first and last or nil}) do
                local prior,pt=points[i],path.waypoints[i]
                if type(prior)=="table" and clean(pt) and type(pt)=="table" then
                    local u,v=project(pt.map,pt.x,pt.y,id,true,points)
                    if not finite(u) or not finite(v) or math.abs(u-prior[1])>1e-8 or math.abs(v-prior[2])>1e-8 then
                        changed=true;break
                    end
                end
            end
        end
        -- Route supplies previousInkPath only after checking the owner,
        -- goal and every remaining dry waypoint. Keep no old path chain.
        local suffix,skip
        if not changed and not changedSurface and not child and dryOverview and id==root
            and lines.continues==path and lines.visibleHost and points and points.root==id
            and not points.rectUsed and points.firstDirect and rawequal(points.directVector,CreateVector2D)
            and projectedMap==id and projectedPath and projectedPath==snapshot.previousInkPath
            and projectedPath~=path and projectedPath.waypoints then
            skip=#projectedPath.waypoints-#path.waypoints
            if skip>=0 then suffix=points end
        end
        if child or path~=projectedPath or id~=projectedMap or changed or points and points.dryOverview~=dryOverview or pad and (pad.autoSource=="guide" or pad.explicitReady or pad.town or pad.nativeObjective or pad.cave or pad.nativeStage) then
            -- A layered path uses the endpoint witness above for reprojection.
            -- Record the view only when constructing its projected points,
            -- so a later display-only hold can verify the original camera.
            if path.caveLayered and AT.db and AT.db.autoRouteRecalculate==true
                and stitch and finite(stitch.version) and stitch.version>=6
                and type(stitch.GetView)=="function" then
                local u,v,z=call(stitch.GetView)
                if finite(u) and finite(v) and finite(z) and z>0 and call(stitch.Showing)=="stitched"
                    and call(stitch.IsStitched)==true and finite(call(stitch.ArtTopLevel)) then
                    u0,v0,z0=u,v,z
                end
            end
            projectedPath,projectedMap,points=path,id,{coldForward=path.coldForwardWaypoint==true,
                boundRect=dryOverview and maps.GetMapRectOnMap,boundInfo=dryOverview and maps.GetMapInfo,
                boundPlayer=dryOverview and maps.GetPlayerMapPosition,
                stockArt=stockArt,dryOverview=dryOverview,recoverPending=recoverPending==true,stockRoundTrip=stockRoundTrip,
                zoneWorld=zoneWorld,directVector=zoneWorld and CreateVector2D or nil,
                stockMaps=(stockRoundTrip or dryOverview or zoneWorld) and maps or nil,
                stockForward=(stockRoundTrip or dryOverview or zoneWorld) and forward or nil,
                stockInverse=(stockRoundTrip or dryOverview or zoneWorld) and inverse or nil,atlas=atlas,
                stitchedBasis=stitch and {u=u0,v=v0,zoom=z0,api=stitch,project=stitch.CanvasFromWorldPos,
                    worldFromMap=stitch.WorldFromMap,mapFromWorld=stitch.MapFromWorld,maps=C_Map,vector=CreateVector2D,
                    forward=C_Map.GetWorldPosFromMapPos,inverse=C_Map.GetMapPosFromWorldPos,info=C_Map.GetMapInfo},
                mapWiseBasis=mapWise and {project=mapWise.Projection,maps=maps,forward=forward,vector=CreateVector2D},
                crossOpen=edgeScope~=nil,edgeBasis=edgeScope and {maps=edgeScope.maps,info=edgeScope.info,
                    forward=edgeScope.forward,inverse=edgeScope.inverse,vector=edgeScope.vector}}
        end
        points.root=dryOverview and not (chartInk or modeInk) and (not waypoint or directStockPin) and root or nil
        local window
        if points.root then
            if #path.waypoints>24 then
                window={first=snapshot.segment,snapshot=snapshot,quest=quest,kind=kind}
            end
            points.basis=nil
            points.rect,points.info,points.vector=maps.GetMapRectOnMap,maps.GetMapInfo,CreateVector2D
        end
        local first,last=snapshot.segment,#path.waypoints
        if child then last=math.min(last,first+128) end
        local now=GetTime and GetTime() or 0
        local function attempt(i,early)
            local pt=path.waypoints[i]
            if not clean(pt) or type(pt)~="table" then return end
            if child then
                -- No cached child coordinates across paints. Keep projection
                -- work local and never connect across a missing vertex.
                local x,y=call(child.project,pt)
                if not x then return end
                points[i]={x,y}
                return points[i]
            end
            if stockRoundTrip and not stockChecked then
                stockChecked=true
                local _,stockBuild=call(GetBuildInfo)
                points.stockProofActive=clean(stockBuild) and (stockBuild=="71139" or stockBuild=="71309" or stockBuild=="71346")
                    and call(AT.IsActiveTownServiceWaypoint,directStockPin)==false
                    and (not AT.IsLevelGuideNativeWaypoint or call(AT.IsLevelGuideNativeWaypoint,directStockPin)==false)
                if points.stockProofActive then
                    -- Capture once per paint with new vertices. Cached,
                    -- healthy contours make no extra projection calls.
                    local character,settings=AT.char,AT.db
                    local best,info=maps.GetBestMapForUnit,maps.GetMapInfo
                    local navRead,pinRead,rawRead=AT.GetWalkingNavigationID,AT.GetSelectedUserWaypoint,AT.GetNativeUserWaypoint
                    local epochRead,owns=AT.GetSignedOverviewPinEpoch,AT.DoesPublishedWaypointMatch
                    local view,isVisible,readCanvas,vector=map.GetMapID,map.IsVisible,map.GetCanvas,CreateVector2D
                    local source=call(best,"player")
                    local side=call(UnitFactionGroup,"player")
                    local outdoors,inCombat=controllerWalkPhase(),call(InCombatLockdown)
                    local token,epoch=call(epochRead)
                    stockWitness=function()
                        local who,k=call(navRead)
                        local p,o,r=call(pinRead)
                        local n,e=call(epochRead)
                        local _,ver=call(GetBuildInfo)
                        return finite(source) and call(best,"player")==source
                            and finite(who) and who==quest and k=="waypoint"
                            and (side=="Alliance" or side=="Horde") and call(UnitFactionGroup,"player")==side
                            and stockBuild==ver
                            and clean(o) and o==nil and finite(r) and r==directStockPin.map
                            and finite(epoch) and e==epoch and token and rawequal(n,token)
                            and sameTravelPoint(p,directStockPin) and sameTravelPoint(p,call(rawRead))
                            and call(owns,path,o,r)==true and call(maps.HasUserWaypoint)==true
                            and rawequal(maps,C_Map) and rawequal(info,maps.GetMapInfo)
                            and rawequal(vector,CreateVector2D)
                            and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(inverse,maps.GetMapPosFromWorldPos)
                            and rawequal(best,maps.GetBestMapForUnit) and rawequal(navRead,AT.GetWalkingNavigationID)
                            and rawequal(pinRead,AT.GetSelectedUserWaypoint) and rawequal(rawRead,AT.GetNativeUserWaypoint)
                            and rawequal(epochRead,AT.GetSignedOverviewPinEpoch) and rawequal(owns,AT.DoesPublishedWaypointMatch)
                            and rawequal(character,AT.char) and rawequal(settings,AT.db) and settings
                            and settings.enabled~=false and settings.showQuestRoute~=false and rawequal(map,WorldMapFrame)
                            and rawequal(view,map.GetMapID) and call(view,map)==id
                            and rawequal(isVisible,map.IsVisible) and call(isVisible,map)==true
                            and rawequal(readCanvas,map.GetCanvas) and rawequal(call(readCanvas,map),parent)
                            and call(parent.GetWidth,parent)==w and call(parent.GetHeight,parent)==h
                            and controllerWalkPhase()==outdoors and call(InCombatLockdown)==inCombat
                            and call(AT.GetWalkingTravelSuspension)==nil
                            and not AT.IsOpenMapPadSurfaceActive() and not AT.IsOpenMapDungeonSurfaceActive()
                    end
                end
            end
            local cross=chartCross or modeInk and modeInk.cross
            if not cross and (chartInk or modeInk) and pt.map~=snapshot.selected.map then return end
            if cross then
                local sample=cross.points[i]
                if not sample or (pt.map~=cross.map and pt.map~=cross.goal.map) then return end
                local area,pos=call(cross.forward,pt.map,call(CreateVector2D,pt.x,pt.y))
                local a,b=travelXY(pos)
                if not (finite(area) and area==cross.world and finite(a) and finite(b)
                    and (a-sample.x)^2+(b-sample.y)^2<=.10^2) then crossInvalid=true;return end
                local u,v,edge=project(pt.map,pt.x,pt.y,id,true,points,false)
                if finite(u) and finite(v) and (u~=0 or v~=0) then
                    if not pad then
                        local dest,out=call(cross.forward,id,call(CreateVector2D,u,v))
                        local X,Y=travelXY(out)
                        if not (finite(dest) and dest==cross.world and finite(X) and finite(Y)
                            and (X-sample.x)^2+(Y-sample.y)^2<=.10^2) then crossInvalid=true;return end
                    end
                    return {u,v,edge}
                end
                return
            end
            if zoneWorld and pt.map~=id and not points.zoneBinding then
                points.zoneBinding=stockChartInk.zoneBinding(quest,kind,snapshot.selected)
            end
            local u,v,outside,blank=project(pt.map,pt.x,pt.y,id,true,points,early or dryOverview or chartInk~=nil or modeInk~=nil,
                window,not early and i or nil,not early and suffix and suffix[i+skip])
            if u then
                local p={u,v,outside}
                if not early then
                    points[i]=p
                    if mapWise or stitch and not finite(u0) then
                        points.externalFirst=points.externalFirst or i
                        points.externalLast=i
                    end
                    -- A stock zone can display vertices from another
                    -- outdoor chart. These pixels depend on both native
                    -- conversions even while the map and art IDs stay put.
                    if zoneWorld and pt.map~=id then
                        local anchor=points.lastDirect or {}
                        anchor.src,anchor.x,anchor.y,anchor.u,anchor.v=pt.map,pt.x,pt.y,u,v
                        anchor.world,anchor.wx,anchor.wy=zoneWorld,points.zoneX,points.zoneY
                        if points.firstDirect then points.lastDirect=anchor else points.firstDirect=anchor end
                        points.directAdded=true
                    end
                end
                return p
            end
            if early then return end
            if blank and points.recoveryEpoch==nil then
                local _,epoch=call(AT.GetSignedOverviewPinEpoch)
                points.recoveryEpoch=finite(epoch) and epoch or false
                points.recoveryChar,points.recoverySettings,points.recoveryMaps=AT.char,AT.db,C_Map
            end
            points[i]=false
            local q=points.retry
            if not q then q={head=1,tail=0}; points.retry=q end
            q.tail=q.tail+1
            -- On a cold continent map, give the first blank dry-graph
            -- projections one normal refresh to settle. The existing
            -- 24-vertex budget and two-second backoff still apply on retry.
            local delay=(mapWise or stitch) and .35 or 2
            if dryOverview and blank and not points.retryStarted then delay=.25 end
            if points.zoneWaiting and not points.retryStarted then delay=.35 end
            q[q.tail]={i,now+delay,blank==true}
        end
        -- Stock and third-party map projection data can arrive late.
        -- Retry failed vertices in insertion order with a per-refresh cap.
        -- Valid vertices are never recalculated and gaps are never joined.
        local q=points.retry
        if q then
            local tried=0
            -- A rendered route can open before the stock/controller inverse
            -- is published. Its existing, bounded queue should not keep two
            -- adjacent verified vertices blank after both recover together.
            local a,b=q[q.head],q[q.head+1]
            local leadingPair=a and b and a[3] and b[3] and a[1]==first and b[1]==first+1
            local before,after=points[first],points[first+2]
            local single=a and a[3] and a[1]==first+1 and type(before)=="table" and type(after)=="table"
                and not before[3] and not after[3]
            local previousTail=points[last-1]
            local terminal=a and a[3] and a[1]==last and last>first
                and type(previousTail)=="table" and not previousTail[3]
            local recoverBurst
            if recoverPending and (leadingPair or single or terminal)
                and finite(now) and now>=a[2]-1.75 and now<a[2] and (not leadingPair or now<b[2])
                and (not points.recoveryAt or now>=points.recoveryAt+.25)
                and (points.recoveryCount or 0)<3 then
                points.recoveryAt,points.recoveryCount=now,(points.recoveryCount or 0)+1
                if pad then pad.dimensions={w,h} end
                local witness=previewRecoveryCurrent(snapshot,pad,id,map.IsVisible,map,points,single or terminal)
                if witness then
                    if terminal then
                        local signed=AT.IsExactPublishedTerminalPinEdge
                        local function current()
                            return rawequal(signed,AT.IsExactPublishedTerminalPinEdge)
                                and call(signed,path,snapshot.selected)==true and witness()
                                and call(signed,path,snapshot.selected)==true
                        end
                        if current() then
                            -- Test the last original edge's two projections.
                            -- A blank endpoint never connects across a gap.
                            local prior,finish=attempt(last-1,true),attempt(last,true)
                            tried=2
                            if prior and finish and not prior[3] and not finish[3]
                                and prior[1]==previousTail[1] and prior[2]==previousTail[2] and current() then
                                points[last]=finish
                                q[q.head]=nil
                                q.head=q.head+1
                                recoveryUsed=current
                            end
                        end
                    elseif leadingPair then
                        local firstPoint,secondPoint=attempt(a[1],true),attempt(b[1],true)
                        tried=2
                        if firstPoint and secondPoint and witness() then
                            points[a[1]],points[b[1]]=firstPoint,secondPoint
                            q[q.head],q[q.head+1]=nil,nil
                            q.head=q.head+2
                            recoveryUsed,recoverBurst=witness,true
                        end
                    else
                        -- A single missing next vertex is not permission
                        -- to connect its neighbors. Re-read the three
                        -- exact vertices and verify both existing ends
                        -- before restoring the two original edges.
                        local p,mid,r=attempt(first,true),attempt(first+1,true),attempt(first+2,true)
                        tried=3
                        if p and mid and r and not p[3] and not mid[3] and not r[3]
                            and p[1]==before[1] and p[2]==before[2] and r[1]==after[1] and r[2]==after[2]
                            and witness() then
                            points[first+1]=mid
                            q[q.head]=nil
                            q.head=q.head+1
                            recoveryUsed=witness
                        end
                    end
                end
            end
            if dryOverview or points.zoneWaiting then points.retryStarted=true end
            for _=tried+1,24 do
                local entry=q[q.head]
                if not entry then break end
                local i=entry[1]
                if now<entry[2] then
                    if not recoverBurst or not entry[3] or i<first then break end
                    local point=attempt(i,true)
                    if not point then break end
                    points[i]=point
                elseif i>=first then attempt(i) else points[i]=nil end
                q[q.head]=nil
                q.head=q.head+1
            end
            if q.head>q.tail then points.retry=nil end
        end
        local function at(i)
            local p=points[i]
            if p==nil then p=attempt(i) end
            if p then return p[1],p[2],p[3] end
        end
        local a,b,edge=at(first)
        -- Only a complete positively projected private same-chart path can
        -- prove zero visible intersection. Missing/opaque vertices or a
        -- changed viewport are not evidence of clipping.
        if transaction and type(snapshot.privateWorldWitness)=="function" and layoutReceipt
            and not transaction.previousSurface and lines.walkPath==path and lines.walkQuest==quest
            and finite(snapshot.fraction) and snapshot.fraction>=0 and snapshot.fraction<=1
            and first<last and last-first<=512 and viewBounds~=stockChartInk.full
            and call(snapshot.privateWorldWitness)==true and call(layoutReceipt)==true then
            local u,v,edgeFlag=a,b,edge
            local outside=finite(u) and finite(v) and (edgeFlag==nil or edgeFlag==false)
            local edges=0
            if outside then for i=first,last-1 do
                local X,Y,flag=at(i+1)
                if not (finite(X) and finite(Y) and (flag==nil or flag==false)) then outside=false;break end
                local x,y=u,v
                if i==first then x,y=x+(X-x)*snapshot.fraction,y+(Y-y)*snapshot.fraction end
                if x~=X or y~=Y then
                    edges=edges+1
                    if clip(x,y,X,Y) then outside=false;break end
                end
                u,v=X,Y
            end end
            if outside and edges>0 and call(snapshot.privateWorldWitness)==true and call(layoutReceipt)==true then
                privateOffscreen=true
            end
        end
        -- A stock ScrollFrame already clips its child continuously during pan.
        -- Keep bounded, verified same-chart runs on that child between paints.
        -- Custom canvases and larger paths retain software viewport clipping.
        local nativeBounds,fold
        if viewBounds~=stockChartInk.full and not (pad or m or stitch or ownCanvas or child or layered or flight)
            and path.current71542Graph==true and snapshot.selected
            and (last-first<=64 or last-first<=128 and snapshot.selected.map==id)
            and (snapshot.selected.map==id or (dryOverview and id==root and not (modeInk or chartInk)))
            and measurable(port) and measurable(canvas) and rawequal(port.Child,canvas)
            and stockChartInk.receipt(port.IsProtected,port,false)
            and stockChartInk.receipt(call(frameMember,port,"GetScrollChild"),port,canvas)
            and stockChartInk.receipt(canvas.GetParent,canvas,port) then
            nativeBounds=stockChartInk.full
            local longer=last-first>64
            if longer then
                fold=stockChartInk.fold(points,path.waypoints,snapshot.selected.map,first,last,snapshot.fraction)
                if not fold then nativeBounds=nil end
            else
                for i=first,last do
                    if path.waypoints[i].map~=snapshot.selected.map then nativeBounds=nil;break end
                end
            end
            if nativeBounds and not longer and snapshot.selected.map~=id then
                local hit,px,py
                for i=first,last do
                    local x,y,out=at(i)
                    if out or not finite(x) or not finite(y) or x<0 or x>1 or y<0 or y>1 then
                        nativeBounds=nil;break
                    end
                    if px and not hit then
                        if i==first+1 then
                            px,py=px+(x-px)*snapshot.fraction,py+(y-py)*snapshot.fraction
                        end
                        local x1,y1,x2,y2=clip(px,py,x,y)
                        hit=x1 and math.abs(x1-x2)+math.abs(y1-y2)>=.00001
                    end
                    px,py=x,y
                end
                if not hit then nativeBounds=nil end
            end
            if nativeBounds then outsidePort=true end
        end
        local headX,headY,tailX,tailY
        local function flush()
            if headX then
                if line(used+1,w,h,headX,headY,tailX,tailY,turnIn,artScale,waypoint,nativeBounds,path) then
                    if outsidePort then
                        local x1,y1,x2,y2=clip(headX,headY,tailX,tailY)
                        if x1 and math.abs(x1-x2)+math.abs(y1-y2)>=.00001 then outsidePort=nil end
                    end
                    used=used+1
                    clippedStrokes=nil
                elseif watchClipped and used==0 then
                    clippedStrokes=clippedStrokes or {}
                    clippedStrokes[#clippedStrokes+1]={headX,headY,tailX,tailY}
                end
            end
            headX,headY,tailX,tailY=nil,nil,nil,nil
        end
        if fold and not privateOffscreen then
            local owner,x,y=points,fold.x,fold.y
            for i=1,fold.count do
                headX,headY=x,y
                tailX,tailY=fold[2*i-1],fold[2*i]
                x,y=tailX,tailY
                flush()
            end
            if points==owner then owner.idleEdges=fold end
        end
        local stop=(fold or privateOffscreen) and first or last
        for i=first,stop-1 do
            if child and child.localOnly and not a then break end
            local u,v,outside=at(i+1)
            if a and u then
                local startX,startY=a,b
                if i==first then
                    startX=a+(u-a)*snapshot.fraction
                    startY=b+(v-b)*snapshot.fraction
                end
                -- Consecutive vertices on the same straight segment are one
                -- stroke. This changes only rendering, not route geometry or
                -- distance. Never join a reversal, corner or unmapped vertex.
                if (edge or outside) and not checkedOpenMapEdge(edgeScope,path.waypoints[i],path.waypoints[i+1],
                    a,b,u,v,startX,startY) then
                    flush()
                elseif layered and path.waypoints[i+1].advisoryFromPrevious then
                    flush()
                    local sx,sy=startX+(u-startX)*.25,startY+(v-startY)*.25
                    local tx,ty=startX+(u-startX)*.75,startY+(v-startY)*.75
                    if line(used+1,w,h,sx,sy,tx,ty,turnIn,artScale,"layer_advisory",nil,path) then used=used+1 end
                elseif u~=startX or v~=startY then
                    if layered then flush() end
                    local extends=false
                    if headX and tailX==startX and tailY==startY then
                        extends=stockChartInk.extends(headX,headY,tailX,tailY,u,v)
                    end
                    if not extends then flush();headX,headY=startX,startY end
                    tailX,tailY=u,v
                end
            elseif chartInk and (not chartCross or crossInvalid) or modeInk and (not modeInk.cross or pad or crossInvalid) then
                suspendWorldProjection("world-map chart projection incomplete")
                return
            elseif pad and (pad.autoSource=="guide" or pad.explicitReady or pad.town or pad.nativeObjective or pad.cave
                or pad.nativeStage or pad.authoredStand) then
                suspendWorldProjection(pad.authoredStand and "OpenMap verified approach projection incomplete"
                    or pad.town and "OpenMap service projection incomplete"
                    or pad.explicitReady and "OpenMap hand-in projection incomplete"
                    or pad.nativeObjective and "OpenMap tracked objective projection incomplete"
                    or (pad.cave or pad.nativeStage) and "OpenMap staging approach projection incomplete" or "OpenMap Journey pickup projection incomplete")
                return
            else
                if window then window.gap=true end
                flush()
            end
            a,b,edge=u,v,outside
        end
        flush()
        if window and points.rectUsed then
            -- The existing stock commit rechecks this after the final rectangle read.
            stockWitness=window.current
        end
        if used>0 and not outsidePort then
            text=(path.transitLeg and "WALK TO TRANSIT  |  DOTTED = NEXT TERRAIN POINT" or path.caveLayered and "MULTI-LEVEL WALK  |  DOTTED = NEXT TERRAIN POINT" or path.gromgolApproach and "ZEPPELIN APPROACH ONLY  |  TOWER WALK NOT VERIFIED"
                or path.freewindApproach and "LIFT APPROACH ONLY  |  PLATFORM NOT VERIFIED" or snapshot.caveStaging and "CAVE STAGING POINT ONLY" or waypoint and "WALK TO WAYPOINT" or guide and "WALK TO QUEST START" or path.verifiedTurnInApproach and "WALK TO VERIFIED TURN-IN" or path.observedApproach and "WALK TO OBSERVED QUEST AREA" or status=="road" and "ROAD-AWARE WALK" or "WALKING ROUTE")
            if path.swApproach or path.current71542Approach then
                text="VERIFIED APPROACH ONLY  |  FINAL WALK UNVERIFIED"
            end
            if (child and child.localOnly and not path.current71542Approach)
                or (window and points.rectUsed and window.gap) then text="PARTIAL WALKING ROUTE" end
            if pad and pad.town then text="WALK TO NEARBY SERVICE" end
            if pad and pad.authoredStand then text="WALK TO VERIFIED APPROACH  |  PIN BEYOND WALKABLE ROUTE" end
            if pad and pad.searchBookmark==true then text="WALK TO BOOKMARKED NPC" end
            if pad and pad.explicitReady then text="WALK TO QUEST TURN-IN" end
            if pad and pad.nativeSelected then text="WALK TO TRACKED QUEST OBJECTIVE" end
            if pad and pad.nativeWatched then text="WALK TO WATCHED QUEST OBJECTIVE" end
            if snapshot.turnInApproachOnly==true and turnIn==true and kind=="turn-in" and nav==quest
                and not (pad or stitch or mapWise or ownCanvas) and snapshot.selected and snapshot.selected.map==id then
                local span=w*(viewBounds[2]-viewBounds[1])
                if span>=400 then text="APPROACH ONLY  |  FINAL LEG UNVERIFIED"
                elseif span>=250 then text="APPROACH ONLY" end
            end
            if path.genericApproach then text="APPROACH ONLY  |  FINAL WALK UNMAPPED" end
            if not turnIn and (quest==28 or quest==29) then
                text=call(AT.TrialLakeRouteLegend,quest,id,text) or text
            end
            if not turnIn and (quest==30 or quest==272) then
                text=call(AT.SeaLionRouteLegend,quest,id,text) or text
            end
            if turnIn then
                local _,_,_,provenance=call(AT.GetQuestRouteDisplayPoint,quest)
                if provenance=="recorded NPC location" then text=text.."  |  RECORDED NPC" end
            end
        end
    else
        projectedPath,projectedMap,points=nil,nil,nil
    end
    if bearing and not walk and not flight and call(snapshot.current)==true then
        local a,b=snapshot.origin,snapshot.selected
        local ax,ay=project(a.map,a.x,a.y,id,false)
        local bx,by=project(b.map,b.x,b.y,id,false)
        if ax and bx then
            for i=0,7 do
                local t,u=i/8,(i+.45)/8
                if line(used+1,w,h,ax+(bx-ax)*t,ay+(by-ay)*t,ax+(bx-ax)*u,ay+(by-ay)*u,turnIn,artScale,"direct_bearing") then used=used+1 end
            end
            if used>0 then text="DIRECT BEARING ONLY" end
        end
        if call(snapshot.current)~=true then suspendWorldProjection("bearing target changed");return end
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
            text=(waypoint and "WAYPOINT" or turnIn and (provenance=="recorded NPC location" and "RECORDED TURN-IN NPC" or "TURN-IN LOCATION") or guide and "QUEST START" or "QUEST OBJECTIVE")
        end
    end
    if walk then
        -- All anchors are ready. Show the complete new set before the
        -- final owner checks and retirement of the old visible strokes.
        for i=1,used do
            local r=lines[i]
            if not r.nqtShown then
                local bank=lines
                bank.drained=nil
                r.nqtShown=true -- include both parts in error cleanup
                local shown=stockChartInk.reveal(r.autoTrackGlow) and stockChartInk.reveal(r)
                local alpha=shown and call(r.GetAlpha,r)
                if not shown or not finite(alpha) or alpha<=0 then
                    if transaction then return end
                    -- A refused reveal is not a commit. The prior first stroke is
                    -- valid only on the same chart, scale, path and end vertex.
                    local slot=i==1 and lines.trimSlot
                    local previous=slot and lines[slot]
                    local basis=stitch and points and points.stitchedBasis
                    local sameView=not stitch and not lines.stitchedView
                    if basis and basis==lines.stitchedView and basis.api==stitch
                        and basis.project==stitch.CanvasFromWorldPos and finite(basis.zoom)
                        and call(stitch.Showing)=="stitched" and call(stitch.IsStitched)==true then
                        local u,v,z=call(stitch.GetView)
                        sameView=finite(u) and finite(v) and finite(z) and u==basis.u and v==basis.v and z==basis.zoom
                    end
                    local priorAlpha=previous and call(previous.GetAlpha,previous)
                    if not (previous and slot>used and previous.nqtShown and lines.walkPath==snapshot.path
                        and previous.nqtEndX==r.nqtEndX and previous.nqtEndY==r.nqtEndY
                        and lines.chart==id and lines.mapHost==map and lines.canvasHost==canvas
                        and lines.artID==stockArt and lines.chartW==w and lines.chartH==h
                        and not (pad or m or ownCanvas or lines.revoked) and sameView
                        and finite(priorAlpha) and priorAlpha>0
                        and call(previous.IsVisible,previous)==true) then
                        suspendWorldProjection("world stroke unavailable")
                        return
                    end
                    r:Hide();r.autoTrackGlow:Hide();r.nqtShown=false
                    lines[i],lines[slot]=previous,r
                    r=previous
                end
                bank.drained=nil
                r.nqtShown,lines.revealed=true,true
            end
        end
    end
    if edgeScope and edgeScope.used and not edgeScope.finish() then
        suspendWorldProjection("OpenMap boundary witness changed")
        return
    end
    if (padStage or padLift) and not pad.nativeStage then
        -- Resolve the same authored floor and owner again after all
        -- projected vertices; a view/pin/phase change may not paint it.
        local chart=padLift and 1441 or stage.source
        local validate=padLift and AT.IsFreewindWalkStageCurrent or AT.IsGromgolWalkStageCurrent
        local pos=call(C_Map.GetPlayerMapPosition,chart,"player")
        local x,y=travelXY(pos)
        if not fraction(x,y) or call(validate,snapshot.path,{map=chart,x=x,y=y})~=true then
            suspendWorldProjection("OpenMap controller transfer approach changed")
            return
        end
    end
    if narrowChart and call(AT.GetPublishedOpenMapSurveyedChart,snapshot.path,true,pad and pad.module,narrowRead)~=narrowChart then
        if not narrowStock then call(AT.ReplanQuestWalking,snapshot.path) end
        suspendWorldProjection("OpenMap surveyed origin or pin changed")
        return
    end
    if padCoast and call(AT.GetCertifiedOpenMapCoastChart,snapshot.path)~=padCoast then
        suspendWorldProjection("OpenMap controller coastal floor or pin changed")
        return
    end
    local zeroAuto=snapshot and snapshot.zeroAutoOrigin
    local earlyLegend=pad and (pad.autoSource=="guide" or pad.explicitReady or pad.town or pad.nativeObjective or pad.cave or pad.nativeStage
        or zeroAuto and pad.autoSource=="nearby")
    if earlyLegend then stockChartInk.caption(text or "") end
    if pad then
        if pad.authoredStand then
            -- Require the live Pad to mirror this native pin, never its
            -- own marker or unreadable state. The normal final checks
            -- revalidate the viewport, path owner and pin after this read.
            local read=pad.authoredStandRead
            local classify=AT.IsNoncompetingOpenMapNativePin
            local ok,id,x,y,owned=pcall(read)
            if not rawequal(read,pad.module.WaypointPoint) then
                suspendWorldProjection("OpenMap verified approach provider changed")
                return
            end
            pad.authoredStandHidden=call(classify,ok,id,x,y,owned,snapshot.selected)~=true
                or id~=1449 or owned~=false
        end
        -- Both the shown provider and exact target can change inside a
        -- getter during resize/close/repin. Never leave stale pixels behind.
        local latest=controllerSurface(map)
        if not sameControllerBasis(pad,latest) or pad.u~=latest.u or pad.v~=latest.v
            or pad.zoom~=latest.zoom or pad.top~=latest.top or not rawequal(map,WorldMapFrame) then
            suspendWorldProjection("OpenMap controller route changed")
            return
        end
        local a,b,c,d,e,f,g,j,k=controllerBounds(latest,w,h)
        local box=pad.bounds
        if not box or a~=box[1] or b~=box[2] or c~=box[3] or d~=box[4] or e~=box[5]
            or f~=box[6] or g~=box[7] or j~=box[8] or k~=box[9] then
            suspendWorldProjection("OpenMap controller viewport changed")
            return
        end
        if pad.auto then
            local q,source=call(AT.GetWalkingNavigationID)
            local _,epoch=call(AT.GetSignedOverviewPinEpoch)
            if not finite(q) or q~=quest or not clean(source) or source~=pad.autoSource or not finite(epoch) or epoch~=pad.epoch
                or not rawequal(AT.char,pad.character) or not rawequal(AT.db,pad.settings)
                or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false
                or call(UnitFactionGroup,"player")~=pad.side or not (controllerWalkPhase() or layered and call(AT.IsCavePathCurrent,snapshot.path)==true)
                or call(AT.GetWalkingTravelSuspension)~=nil or call(pad.api.Showing)~="pad"
                or call(pad.auto)~=true then
                suspendWorldProjection("OpenMap controller objective changed")
                return
            end
        elseif pad.nativeStage then
            if call(pad.nativeStage)~=true then suspendWorldProjection("OpenMap native transport approach changed");return end
        else
            local q,source=call(AT.GetWalkingNavigationID)
            local p,o,rawChart=call(AT.GetSelectedUserWaypoint)
            local _,epoch=call(AT.GetSignedOverviewPinEpoch)
            if not finite(q) or q~=quest or source~="waypoint" or not finite(epoch) or epoch~=pad.epoch
                or not clean(p) or type(p)~="table" or not finite(p.map) or not fraction(p.x,p.y)
                or p.map~=snapshot.selected.map or p.x~=snapshot.selected.x or p.y~=snapshot.selected.y
                or not (layered and call(AT.IsCavePathCurrent,snapshot.path)==true or call(AT.DoesPublishedWaypointMatch,snapshot.path,o,rawChart)==true)
                or not (pad.town and call(pad.town)==true
                    or pad.scopedStock and not o and rawChart==p.map and call(pad.scopedStock)==true
                    or not pad.town and not pad.scopedStock and controllerPinOwner(p,o,rawChart))
                or not rawequal(AT.char,pad.character) or not rawequal(AT.db,pad.settings)
                or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false
                or call(UnitFactionGroup,"player")~=pad.side or not (controllerWalkPhase() or layered and call(AT.IsCavePathCurrent,snapshot.path)==true)
                or call(AT.GetWalkingTravelSuspension)~=nil or call(pad.api.Showing)~="pad"
                or pad.authoredStand and call(pad.authoredStand)~=true then
                suspendWorldProjection("OpenMap controller route changed")
                return
            end
        end
        if pad.authoredStandHidden then
            -- This exact still-current path and the same projection basis
            -- survived all final checks. Hide its pixels without rebuilding
            -- a long projection merely to recheck a foreign marker.
            AT.HideWorldQuestRoute("OpenMap verified approach ownership changed")
            return
        end
    end

    text=status=="cave_staging" and "CAVE STAGING POINT" or flight or text
    if not earlyLegend then stockChartInk.caption(text or "") end
    if zeroAuto and not pad and walk and status=="routed" then
        local a,b,p=call(AT.ReadExactAutoFocusZeroPose,quest,zeroAuto.map)
        local goal=snapshot.selected
        if not finite(a) or not finite(b) or a~=zeroAuto.x or b~=zeroAuto.y
            or not clean(p) or type(p)~="table" or not goal or goal.map~=p.map or goal.x~=p.x or goal.y~=p.y then
            suspendWorldProjection("automatic objective or recovered position changed")
            return
        end
    end
    if snapshot and snapshot.path and snapshot.path.sw71542
        and (id~=1453 or call(AT.CheckSW71542,snapshot.path,id)~=true) then
        suspendWorldProjection("no walking geometry")
        return
    end
    if snapshot and snapshot.path and snapshot.path.explicit71427
        and call(AT.CanPaintExplicit71427Waypoint,snapshot.path,id)~=true then
        suspendWorldProjection("no walking geometry")
        return
    end
    if snapshot and snapshot.metricWitness and call(snapshot.metricWitness)~=true then
        suspendWorldProjection("world-map placement or calibrated scale changed")
        return false
    end
    if stockArt~=nil and points and (points.dryOverview or points.zoneWorld and points.firstDirect) then
        -- A pan, zoom or changed progress window can be the first
        -- refresh after a silent chart rebuild. A steady view does no
        -- further reads. Also reject a change during the initial paint.
        if points.firstDirect and (points.directAdded or points.directPending or not points.directBounds
            or points.directW~=w or points.directH~=h or points.directScale~=artScale or points.directFirst~=snapshot.segment
            or points.directBounds[1]~=viewBounds[1] or points.directBounds[2]~=viewBounds[2]
            or points.directBounds[3]~=viewBounds[3] or points.directBounds[4]~=viewBounds[4]) then
            if not stockChartInk.directCurrent(points,id,snapshot) or points.zoneWorld and
                (not measurable(canvas) or call(canvas.IsVisible,canvas)~=true
                    or call(canvas.GetWidth,canvas)~=w or call(canvas.GetHeight,canvas)~=h
                    or not rawequal(port,map.ScrollContainer) or port and
                        (not measurable(port) or call(port.IsVisible,port)~=true)) then
                suspendWorldProjection("world-map projection changed")
                return
            end
            points.directPending,points.directAdded,points.directBounds=points.directAdded or points.checkAgain,nil,viewBounds
            points.directW,points.directH,points.directScale,points.directFirst=w,h,artScale,snapshot.segment
        end
        local c=points.rectUsed and points.basis
        if c then
            local l,r,t,b=stockChartInk.rectangle(c[1],id,points)
            local alpha=call(canvas.GetEffectiveAlpha or canvas.GetAlpha,canvas)
            if l~=c[2] or r~=c[3] or t~=c[4] or b~=c[5] or not finite(alpha) or alpha<=0
                or not measurable(port) or not rawequal(port.Child,canvas) or not rawequal(map.ScrollContainer,port)
                or call(port.IsVisible,port)~=true or call(canvas.GetWidth,canvas)~=w or call(canvas.GetHeight,canvas)~=h then
                suspendWorldProjection("world-map rectangle changed")
                return
            end
            if waypoint then
                local current,owner,raw=call(AT.GetSelectedUserWaypoint)
                if not (directStockPin and owner==nil and sameTravelPoint(current,snapshot.selected)
                    and raw==directStockPin.map and stockChartInk.pinMatch(snapshot,owner,raw)==true) then
                    suspendWorldProjection("world-map waypoint changed")
                    return
                end
            end
        end
        if not rawequal(C_Map,points.stockMaps) or not rawequal(points.stockForward,C_Map.GetWorldPosFromMapPos)
            or not rawequal(points.stockInverse,C_Map.GetMapPosFromWorldPos) then
            suspendWorldProjection("world-map projection changed")
            return
        end
    end
    -- A chart can change while the existing refresh is projecting points.
    if stockArt~=nil and (not rawequal(map,WorldMapFrame) or not measurable(map)
        or call(map.GetMapID,map)~=id or not rawequal(call(map.GetCanvas,map),canvas)
        or displayedArt(map)~=stockArt) then
        suspendWorldProjection("world-map chart changed")
        return
    end
    if child and (not rawequal(canvas,child.host) or call(child.current)~=true) then
        suspendWorldProjection("outdoor chart changed")
        return
    end
    if stockWitness and call(stockWitness)~=true then
        suspendWorldProjection("stock walking target changed during projection")
        return
    end
    -- The last rectangle read and target checks may themselves invalidate
    -- the native surface. A prior check cannot authorize a changed owner.
    if stockArt~=nil and points and points.rectUsed and not stockChartInk.rectangleCurrent(id,points) then
        suspendWorldProjection("world-map rectangle owner changed")
        return
    end
    if recoveryUsed and recoveryUsed()~=true then
        suspendWorldProjection("world-map placement or ground changed during preview recovery")
        return
    end
    if bearing then stockChartInk.tint(1,.42,.65,.94)
    elseif flight then stockChartInk.tint(2,.62,.88,1)
    elseif waypoint then stockChartInk.tint(3,.40,.75,1)
    elseif turnIn then stockChartInk.tint(4,.42,1,.38) else stockChartInk.tint(5,1,.85,.30) end
    worldRouteDisplay=used>0 and not outsidePort and ((bearing and "direct bearing only (" or "walking path (")..(pad and "OpenMap controller" or m and "MapWise" or stitch and "OpenMap" or "Blizzard")..")")
        or walk and "path outside view or projection unavailable"
        or pad and pad.caveLabel and "cave staging (OpenMap controller)"
        or flight and "travel advice only"
        or calculating and "planning"
        or "no walking geometry"
    if chartInk and call(chartInk)~=true or modeInk and call(modeInk.witness)~=true then
        suspendWorldProjection("world-map chart witness changed")
        return
    end
    local returnLease=stockChartInk.returnLease
    if returnLease and not (used==0 and waypoint and walk and status=="routed"
        and not (pad or m or stitch or ownCanvas or flight) and id==returnLease.opposite
        and rawequal(map,returnLease.old.map) and rawequal(snapshot.path,returnLease.old.path)) then
        stockChartInk.returnLease=nil
    end
    if used>0 and not outsidePort and waypoint and walk and status=="routed" and not (pad or m or stitch or ownCanvas or flight) then
        local record=stockChartInk.paint or {}
        if record.path~=snapshot.path then
            record.character,record.settings=AT.char,AT.db
            record.pinRead,record.epochRead=AT.GetNativeUserWaypoint,AT.GetSignedOverviewPinEpoch
            record.has,record.get=C_Map and C_Map.HasUserWaypoint,C_Map and C_Map.GetUserWaypoint
            record.pinOwner,record.pinEpoch=call(record.epochRead)
        end
        record.map,record.id,record.canvas,record.path=map,id,canvas,snapshot.path
        record.show,record.display,record.getCanvas=map.IsVisible,map.GetMapID,map.GetCanvas
        record.api,record.addon,record.maps,record.art=OpenMapAPI,OpenMap,C_Map,overlay
        stockChartInk.paint=record
    else
        stockChartInk.paint=nil
    end
    if walk and (lines.revealed or lines.leading or lines.zoomPending) then
        if directStockPin then
            local p,o,raw=call(AT.GetSelectedUserWaypoint,nil,not layered and directStockPin or nil)
            if not (clean(o) and o==nil and finite(raw) and raw==directStockPin.map
                and sameTravelPoint(p,snapshot.selected)
                and (layered and call(AT.IsCavePathCurrent,snapshot.path)==true
                    or not layered and stockChartInk.pinMatch(snapshot,o,raw,combatPin)==true)) then
                suspendWorldProjection("waypoint changed during stroke handoff")
                return
            end
        end
        if lines.guard and not stockChartInk.sameBody(lines.guard,snapshot.path) then
            suspendWorldProjection("walking position changed during stroke handoff")
            return
        end
        if snapshot.path.current71542Graph and nav==quest then
            local current,source=stockChartInk.readOwner(snapshot,quest)
            if not finite(current) or current~=nav or not clean(source) or source~=kind then
                suspendWorldProjection("route owner changed during stroke handoff")
                return
            end
        end
    end
    if lines.revoked then suspendWorldProjection("world route withdrawn during paint");return end
    if privateOffscreen and transaction and used==0 then
        local bank,host,layer,path=lines,canvas,overlay,snapshot.path
        local reader=AT.GetNQTVisibleWorldMapSurface
        local native,port,kind,provider,art=call(reader,map,id)
        if not (type(reader)=="function" and native==host and measurable(port)
            and (kind=="stock" or kind=="stitched") and clean(provider) and clean(art)
            and call(host.GetParent,host)==port and call(port.GetParent,port)==map) then return end
        local function outsideReceipt()
            if not (rawequal(reader,AT.GetNQTVisibleWorldMapSurface) and call(layoutReceipt)==true
                and call(host.GetParent,host)==port and call(port.GetParent,port)==map) then return false end
            local H,P,K,A,R=call(reader,map,id)
            return H==native and P==port and K==kind and A==provider and R==art
                and bank==lines and host==canvas and layer==overlay and call(layoutReceipt)==true
        end
        local function owns()
            return AT.routeInkPair==transaction and not transaction.revoked and not transaction.published
                and not transaction.previousSurface and bank==lines and host==canvas and layer==overlay
                and not bank.revoked and bank.walkPath==path and bank.walkQuest==quest
                and bank.mapHost==map and measurable(layer) and stockChartInk.receipt(layer.GetParent,layer,host)
                and stockChartInk.receipt(layer.IsProtected,layer,false)
        end
        local function valid()
            return owns() and call(outsideReceipt)==true and call(snapshot.privateWorldWitness)==true
                and transaction.ready()==true and owns() and call(outsideReceipt)==true
        end
        if valid() then
            -- The old world pixel coordinates no longer depict anything
            -- visible in this real viewport. Park only our layer, preserve
            -- its actual stroke membership and old geometry for re-entry.
            -- The independent mini is not retired by this world-only park.
            if transaction.rollback then
                local undo=transaction.rollback
                call(undo)
                transaction.rollback=nil
            end
            if valid() then
                if stockChartInk.receipt(layer.IsShown,layer,true) then call(layer.Hide,layer) end
                if owns() and stockChartInk.receipt(layer.IsShown,layer,false) then
                    local exact=valid()
                    bank.parked,bank.closedPin,bank.parkedDirty=path,path,true
                    bank.privateOutsideView=exact and outsideReceipt or nil
                    stockTravelLegend=nil
                    worldRouteDisplay="path outside view"
                end
            end
        end
        return
    end
    if transaction and used==0 and not outsidePort then return end
    if lines.parked and used>0 and walk then
        if not transaction or not transaction.ready() then return end
        if snapshot.privateWorldWitness and (lines.chartW~=w or lines.chartH~=h)
            and stockChartInk.receipt(overlay.IsShown,overlay,false)
            and not transaction.hidePrivateParkedSuffix(used) then return end
        if AT.RoutePhysicalPending then return end
        overlay:Show()
        if lines.revoked or transaction.revoked then return end
    end
    if transaction and used>0 then
        if transaction.reopenEmptyWorld and call(overlay.IsShown,overlay)==false then
            if type(transaction.emptyWorldReady)~="function" or not transaction.emptyWorldReady(used)
                or not measurable(canvas) or call(canvas.IsVisible,canvas)~=true or not transaction.visible(canvas) then return end
            if AT.RoutePhysicalPending then return end
            overlay:Show()
            if lines.revoked or transaction.revoked then return end
        end
        if (transaction.previousSurface or transaction.reopenHiddenSwitch) and call(overlay.IsShown,overlay)==false then
            if not transaction.ready() or not measurable(canvas) or call(canvas.IsVisible,canvas)~=true
                or not transaction.visible(canvas) then return end
            if AT.RoutePhysicalPending then return end
            overlay:Show()
            if lines.revoked or transaction.revoked then return end
        end
        if transaction.path~=snapshot.path or transaction.quest~=quest or not transaction.confirm(used)
            or transaction.path~=snapshot.path or transaction~=AT.routeInkPair then return end
        if (lines.leading or lines.zoomPending) and (not transaction.moveWorld(used,artScale)
            or not transaction.confirm(used) or transaction~=AT.routeInkPair) then return end
        -- Retiring a native old minimap body can synchronously invoke
        -- another provider. Keep the old world and rollback authority until
        -- the new pair still exists after every old minimap retirement.
        local retiring=transaction.publish or transaction.previousSurface
        if not retiring then for i=used+1,#lines do if lines[i].nqtShown then retiring=true;break end end end
        if retiring then
            if transaction.markerTransfer and (not stockChartInk.stageMarker(transaction,snapshot.path,w,h)
                or not transaction.confirm(used)) then return end
            local function visible() return transaction.frontWorldVisible(used)==true and transaction.frontVisible()==true
                and (not transaction.markerVisible or transaction.markerVisible()==true) end
            local function complete() return transaction.confirm(used)==true
                and (not transaction.markerVisible or transaction.markerVisible()==true) end
            local finishMini,restoreMini
            if transaction.publish then
                finishMini,restoreMini=transaction.publish(visible,complete,true)
                if type(finishMini)~="function" then return end
            end
            local finishWorld,restoreWorld=stockChartInk.prepareWorldRetirement(transaction,used,visible,complete)
            if type(finishWorld)~="function" then if restoreMini then restoreMini() end;return end
            if finishMini and finishMini()~=true then restoreWorld();return end
            finishWorld()
        end
        transaction.published,transaction.rollback=true,nil
        stockChartInk.returnOrder(transaction,lines)
    end
    if not transaction then
        if not stockChartInk.advanceLeading(snapshot and snapshot.path,used) then return end
        if lines.zoomPending and not stockChartInk.zoom(lines,used,artScale) then return end
    end
    lines.parentPin=nil
    lines.childPin=walk and child and directStockPin and not layered and used>0 and snapshot.path or nil
    lines.closedPin=nil
    lines.parked,lines.parkedDirty,lines.externalHidden,lines.externalHiddenUnproved,lines.privateOutsideView,lines.hiddenSwitchDrain,lines.nativeClosedWorld=nil,nil,nil,nil,nil,nil,nil
    lines.combatCanvas=ownCanvas~=nil
    lines.walkQuest=walk and quest or nil
    lines.layerArt=nil
    if walk and layered and not (pad or m or stitch or ownCanvas) then lines.layerArt=displayedArt(map) end
    lines.pendingSuffix=nil
    lines.walkPath=walk and snapshot.path or nil
    lines.stitchedView=walk and stitch and points and points.stitchedBasis or nil
    lines.chart,lines.mapHost,lines.canvasHost,lines.artID,lines.chartW,lines.chartH=id,map,canvas,stockArt,w,h
    lines.nativeClipBounds=walk and snapshot.path.current71542Graph==true and not (pad or m or child or layered or flight) and viewBounds or nil
    -- Detached layered art keeps its actual viewport scale (minimum one).
    -- Keep these receipts separate from the dry map's zoom compensation.
    lines.layerBounds=walk and layered and AT.db and AT.db.autoRouteRecalculate==true and not (pad or m or child or flight) and viewBounds or nil
    lines.layerScale=lines.layerBounds and artScale or nil
    lines.transferArt=lines.layerBounds and stitch and (ownArt or call(stitch.ArtTopLevel)) or nil
    lines.nativeClipScale=lines.nativeClipBounds and artScale or nil
    lines.nativeProviderArt=lines.nativeClipBounds and stitch and (ownArt or call(stitch.ArtTopLevel)) or nil
    local mute=quest==5863 and kind=="selected" and walk and not (pad or m or stitch or ownCanvas)
        and call(AT.IsDunemaulDisplayMuted,snapshot.path)==true or false
    if mute~=(overlay.nqtDunemaulMuted==true) then
        overlay:SetAlpha(mute and 0 or 1)
        overlay.nqtDunemaulMuted=mute
    end
    if directLeg and used==0 and flight and not (pad or m or stitch or ownCanvas) and worldRouteDisplay=="travel advice only" then
        stockTravelLegend={leg=directLeg,map=map,canvas=canvas,overlay=overlay}
    end
    if text or used>0 then
        if not AT.RoutePhysicalPending and call(overlay.IsShown,overlay)~=true then overlay:Show() end
    else overlay:Hide() end
    stockChartInk.retire(used)
    local endOK,endReady=pcall(stockChartInk.paintRouteEnd,lines,walk and not mute and snapshot.path or nil,used,w,h,turnIn)
    lines.emptyWorld=walk and used==0 and snapshot.path.current71542Graph==true and not snapshot.path.caveLayered
        and stockChartInk.receipt(overlay.IsShown,overlay,false) and snapshot.path or nil
    if walk and not mute then pcall(stockChartInk.localInk,overlay,canvas,lines,used,snapshot.path) end
    if AT.RoutePhysicalPending and endOK and endReady==true and walk and used>0 and snapshot and (snapshot.path.current71542Graph or AT.RoutePhysicalPending.canStageLayered and snapshot.path.caveLayered)
        and type(layoutReceipt)=="function" then
        local function currentLayout() return call(layoutReceipt)==true end
        local desc=stockChartInk.physicalDescriptor(lines,overlay,canvas,map,currentLayout,currentLayout,nil,AT.RoutePhysicalPending.canStageLayered)
        if desc then call(AT.PromoteOrdinaryRoutePhysicalFront,snapshot,desc) end
    end
    if used>0 and pad and pad.commitNativeItemPaint then call(pad.commitNativeItemPaint) end
    if used>0 and not outsidePort and kind=="selected" and nav==quest and (quest==4290 or quest==3881)
        and status=="routed" and walk and id==1449 and not (turnIn or guide or flight or pad or m or stitch or ownCanvas
            or chartInk or modeInk or recoveryUsed or snapshot.caveStaging or snapshot.metricWitness) then
        call(AT.RecordStockItemWatchPrior,snapshot,map,canvas)
    end
    if used>0 and not outsidePort and (kind=="nearby" or kind=="hud") and nav==quest and status=="routed" and walk
        and not (turnIn or guide or flight or pad or m or stitch or ownCanvas or chartInk or modeInk
            or recoveryUsed or snapshot.caveStaging or snapshot.zeppelinStop or snapshot.metricWitness)
        and ordinaryStockNil(OpenMapAPI) and ordinaryStockNil(OpenMap) and ordinaryStockNil(MapWiseAPI)
        and type(AT.char)=="table" and C_SuperTrack and snapshot.quest==quest then
        local goal,path=snapshot.selected,snapshot.path
        local hudRead=kind=="hud" and goal and id==goal.map and AT.GetExplicitStockHUDInkProof
        local hud=call(hudRead,quest)
        local epochRead=hud and AT.GetSignedOverviewPinEpoch
        local owner,epoch=call(epochRead)
        if (kind=="nearby" and AT.char.questSuperOwned==quest or hud and ordinaryStockNil(owner) and finite(epoch))
            and goal and fraction(goal.x,goal.y) and finite(goal.map) and path and path.roadAware==false
            and path.navVersion=="NQTDB-dry-multiworld-faction-1"
            and not (path.verifiedDryFeeder or path.continentProjectionCarrier or path.durotarFloorArc or path.teldrassilFloorArc)
            and (id==goal.map or id==1414 or id==1415) then
            local original=snapshot.stockQuestSnapshot
            if not (clean(original) and type(original)=="table" and original.path==path
                and original.quest==quest and rawequal(original.selected,goal)) then original=snapshot end
            stockChartInk.quest={map=map,id=id,kind=kindOnMap,parent=parentOnMap,canvas=canvas,art=overlay,
                snapshot=original,quest=quest,goal={map=goal.map,x=goal.x,y=goal.y},
                character=AT.char,settings=AT.db,maps=C_Map,stock=C_SuperTrack,
                display=map.GetMapID,visible=map.IsVisible,host=map.GetCanvas,info=C_Map.GetMapInfo,
                best=C_Map.GetBestMapForUnit,has=C_Map.HasUserWaypoint,pin=C_Map.GetUserWaypoint,
                focus=C_SuperTrack.GetSuperTrackedQuestID,build=GetBuildInfo,
                hud=hud,hudRead=hudRead,epochRead=epochRead,epoch=epoch,body=UnitPosition,log=C_QuestLog,port=map.ScrollContainer}
        end
    end
    if snapshot and snapshot.privateWorldWitness and used>0 then worldRouteDisplay="retained walking path (loading)" end
    if used==0 and clippedStrokes then armClippedStitchedPin(map,stitch,id,port,snapshot,w,h,clippedStrokes) end
end

