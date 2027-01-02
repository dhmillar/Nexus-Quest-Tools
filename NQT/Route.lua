local _, AT = ...
local frame, lines, elapsed = nil, nil, 0
local observer, routePolling, controlEvents, eventPending, mapHooked, routeTimer
local refresh, stopRoute, viewYards
local padOpenWake={}
local autoPaintPending,refreshing
local refreshPeriod, enterAreaYards, leaveAreaYards = 0.3, 35, 52
local minimapPeriod, lastRefreshAt = .075, nil
local stableMinimapPeriod,stableRefreshPeriod=.20,1.05
local previewYards, minimapScanBudget, offPathYards = 90, 256, 10
local currentPath, cursor, projected, arrival, currentProjectionMap
local scopeQuest, scopeTurnIn, scopeGuide, scopeWaypoint, positionLost, routeStatus, statusQuest
local meter, metadata, travelDetail, measure, mapRoute
local distanceSource, selectionSource, drawFailure
local dunemaulDisplayMuted
local lastWalkAt,lastWalkMap
local painted,trimSegment,trimFraction,taskArrivalAt,projectionWaitAt
local newFocusPose,handedOffPose,indoorAuto,exteriorWake,taxiAuto
local taxiManual,manualTaxiWake,indoorManual,delayedTaxiChart,vehicleManual
local delayedSelectedTaxi
local watchingTaxiReturn,watchingIndoorPin,watchingManualObjective=false,false,false
local watchingVehicleExit=false
local worldRetread
local watchedSwitch={}
watchedSwitch.ink={}

local function ordinary(value)
    return not issecretvalue or not issecretvalue(value)
end

local function finite(value)
    return (not issecretvalue or not issecretvalue(value)) and type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end

local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c=pcall(fn,...)
    if ok then return a,b,c end
end

-- Static accessors, still invoked under call() on the current object.
function padOpenWake.readMember(object,key) return object[key] end
function padOpenWake.readXY(vector) return vector:GetXY() end

function padOpenWake.closedStockHost(host)
    if host then
        local method=call(padOpenWake.readMember,host,"IsVisible")
        if not ordinary(method) or type(method)~="function" then return false end
        local visible=call(method,host)
        if not ordinary(visible) or visible~=false then return false end
    end
    return true
end

-- Bounded, memory-only display diagnostics. No periodic logging, raw
-- native values, GUIDs, player positions, saved data or provider calls.
-- Only the user's explicit slash command prints the last observed loss.
watchedSwitch.diag={sequence=0,visible=false}
function watchedSwitch.diag.kind(path)
    if not ordinary(path) or type(path)~="table" then return "none" end
    if path.caveLayered==true then
        return path.caveContext and path.caveContext.ordinary==true and "layered-ordinary" or "layered-provider"
    end
    if path.current71542Graph==true then return "signed-dry" end
    if path.sw71542 then return "surveyed-city" end
    if path.genericApproach or path.caveApproach then return "approach" end
    return "other"
end
function watchedSwitch.diag.text(value)
    if ordinary(value) and type(value)=="string" then
        -- Static route state names only. Never print native error text.
        if #value<=80 and value:match("^[%w _%-%(%)%./%+]+$") then return value end
    end
    return "unknown"
end
function watchedSwitch.diag.num(value)
    return finite(value) and value or nil
end
function watchedSwitch.diag.nav(ok,quest,source)
    local g=watchedSwitch.diag
    g.navState=not ok and "refused/opaque" or finite(quest) and ordinary(source) and type(source)=="string" and "positive"
        or quest==nil and source==nil and "ordinary-empty" or "incomplete"
    g.navQuest=finite(quest) and quest or nil
    g.navSource=g.text(source)
end
function watchedSwitch.diag.data(ok,d,reason,gapMap,old)
    local g=watchedSwitch.diag
    if not ok or not ordinary(d) or type(d)~="table" then d=nil end
    g.dataState=not ok and "error" or d and "data" or "no-data"
    g.dataReason=g.text(d and d.reason or reason)
    g.map=g.num(d and d.origin and d.origin.map or gapMap)
    g.rawMap=g.num(d and d.rawPlayerChart)
    g.path=g.kind(d and d.path)
    g.projection=d and d.minimapProjection and "positive" or "unavailable"
    local target=d and d.selected
    local p=g.lastShow
    g.target=target and p and finite(target.map) and finite(target.x) and finite(target.y)
        and finite(p.goalMap) and finite(p.goalX) and finite(p.goalY)
        and (target.map==p.goalMap and target.x==p.goalX and target.y==p.goalY and "same" or "changed") or "unknown"
    g.pathRelation=d and d.path and old and old.snapshot and (d.path==old.snapshot.path and "same" or "replacement") or "unknown"
end
function watchedSwitch.diag.reject(code)
    local g=watchedSwitch.diag
    g.guardFirst=g.guardFirst or code
    g.guard=code
    return false
end
function watchedSwitch.diag.targetNative(kind,goal,epoch,oldEpoch)
    local g=watchedSwitch.diag
    local p=g.lastShow
    g.nativeTarget=kind
    if p and ordinary(goal) and type(goal)=="table"
        and finite(goal.map) and finite(goal.x) and finite(goal.y)
        and finite(p.goalMap) and finite(p.goalX) and finite(p.goalY) then
        g.nativeTarget=(goal.map==p.goalMap and goal.x==p.goalX and goal.y==p.goalY) and "same" or "positive-changed"
    end
    if finite(epoch) and finite(oldEpoch) then g.pinEpoch=epoch==oldEpoch and "same" or "positive-changed" end
    if g.nativeTarget=="positive-changed" or g.pinEpoch=="positive-changed" then g.targetConflict=true end
end
function watchedSwitch.diag.floor(mask,height,z)
    local g=watchedSwitch.diag
    g.floorState=finite(mask) and finite(height) and finite(z)
        and (mask<=0 or math.abs(z-height)>4) and "positive-incompatible"
        or finite(mask) and finite(height) and finite(z) and "positive-compatible" or "unknown"
end
function watchedSwitch.diag.body(ok,x,y,z,w,stockOK,stock)
    local g=watchedSwitch.diag
    g.bodyState=not ok and "refused" or not (ordinary(x) and ordinary(y) and ordinary(z) and ordinary(w)) and "opaque"
        or finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and "positive" or "ordinary-incomplete"
    if stockOK~=nil then
        g.stockState=not stockOK and "refused" or not ordinary(stock) and "opaque" or stock==nil and "ordinary-empty" or "present"
    end
end
function watchedSwitch.diag.show(count,path,mode,map,goal,at)
    local g=watchedSwitch.diag
    if not finite(count) or count<=0 then return end
    local kind=g.kind(path)
    local source=g.text(selectionSource)
    local quest=g.num(statusQuest)
    local qmap=g.num(map)
    local p=g.lastShow
    -- No allocations, native clock reads or planner receipts for stable
    -- repeated trim redraws. Record the first accepted draw or changed owner/target.
    if g.visible and p and p.quest==quest and p.source==source and p.map==qmap and p.kind==kind
        and (not goal or goal.map==p.goalMap and goal.x==p.goalX and goal.y==p.goalY) then
        p.strokes=count
        if finite(at) then p.at=at end
        if mode=="full" then
            local job,phase=call(AT.GetRouteDiagnosticWalkingState)
            p.job,p.phase=g.num(job),g.text(phase)
            p.cave=g.text(call(AT.GetRouteDiagnosticCaveState))
            p.mode=mode
        end
        return
    end
    local now=finite(at) and at or lastRefreshAt
    g.sequence=g.sequence+1
    local job,phase=call(AT.GetRouteDiagnosticWalkingState)
    local cave=call(AT.GetRouteDiagnosticCaveState)
    g.lastShow={sequence=g.sequence,at=g.num(now),quest=quest,source=source,map=qmap,kind=kind,
        strokes=count,mode=mode,rawMap=g.rawMap,goalMap=goal and g.num(goal.map),
        goalX=goal and g.num(goal.x),goalY=goal and g.num(goal.y),job=g.num(job),phase=g.text(phase),cave=g.text(cave)}
    g.visible=true
end
function watchedSwitch.diag.drop(reason,authority)
    local g=watchedSwitch.diag
    g.latestLoss=reason
    if not g.visible then return end
    g.visible=false
    g.sequence=g.sequence+1
    local now=call(GetTime)
    local job,phase,owner=call(AT.GetRouteDiagnosticWalkingState)
    local cave,caveOwner=call(AT.GetRouteDiagnosticCaveState)
    local p=g.lastShow
    local ownerState=g.navState
    if ownerState=="positive" and p then
        ownerState=(g.navQuest==p.quest and g.navSource==p.source) and "same" or "positive-changed"
    end
    local certainty=authority or "unproved"
    if certainty=="unproved" then
        if g.targetConflict then certainty="positive native target or pin epoch changed"
        elseif g.floorState=="positive-incompatible" then certainty="positive source floor conflict" end
    end
    g.lastLoss={sequence=g.sequence,at=g.num(now),reason=reason,authority=certainty,
        guard=g.guard,guardFirst=g.guardFirst,phase=g.phase,event=g.event,nav=ownerState,quest=g.navQuest,source=g.navSource,
        data=g.dataState,status=g.text(routeStatus),dataReason=g.dataReason,map=g.map,rawMap=g.rawMap,
        path=g.path,projection=g.projection,target=g.target,pathRelation=g.pathRelation,
        nativeTarget=g.nativeTarget,pinEpoch=g.pinEpoch,targetConflict=g.targetConflict,
        body=g.bodyState,stock=g.stockState,floor=g.floorState,job=g.num(job),planner=g.text(phase),plannerOwner=g.num(owner),
        cave=g.text(cave),caveOwner=g.num(caveOwner),strokes=lines and g.num(lines.used),
        world=g.text(call(AT.GetWorldRouteDisplayStatus)),lastPaint=p and p.sequence,
        previous=p and {at=p.at,quest=p.quest,source=p.source,map=p.map,kind=p.kind,strokes=p.strokes,job=p.job,phase=p.phase} or nil}
    g.losses=(g.losses or 0)+1
end
function watchedSwitch.diag.report()
    local g=watchedSwitch.diag
    local p,l=g.lastShow,g.lastLoss
    local now=call(GetTime)
    local function age(t)
        return finite(now) and finite(t) and now>=t and string.format("%.1fs",now-t) or "?"
    end
    local function scalar(v)
        if not ordinary(v) then return "?" end
        if v==true then return "Y" elseif v==false then return "N" end
        return finite(v) and tostring(v) or g.text(v)
    end
    -- Only this explicit user command reads these ordinary properties
    -- of the addon's own frame. Denied/opaque values are never formatted.
    local function readOwn(method)
        if not frame then return end
        local ok,value=pcall(function() return frame[method](frame) end)
        if ok and ordinary(value) then return value end
    end
    local shown,visible=readOwn("IsShown"),readOwn("IsVisible")
    local alpha,effective=readOwn("GetAlpha"),readOwn("GetEffectiveAlpha")
    local function bit(v)return ordinary(v) and type(v)=="boolean" and scalar(v) or "?" end
    local function opacity(v)return finite(v) and v>=0 and v<=1 and string.format("%.2f",v) or "?" end
    local out=print
    if type(out)~="function" then return end
    out("NQT RouteDiag 1 | status "..g.text(routeStatus).." | owner "..g.text(selectionSource).."/"..scalar(statusQuest)
        .." | frame shown/visible "..bit(shown).."/"..bit(visible).." alpha/effective "..opacity(alpha).."/"..opacity(effective)
        .." | strokes "..scalar(lines and lines.used).." | losses "..tostring(g.losses or 0))
    if p then out("Last paint #"..p.sequence.." "..age(p.at).." | "..p.source.."/"..scalar(p.quest).." map "..scalar(p.map)
        .." | "..p.kind.." "..p.mode.." strokes "..p.strokes.." | job "..scalar(p.job).."/"..p.phase.." cave "..p.cave)
    else out("Last paint: none recorded since login/reload.") end
    if l then
        out("Last loss #"..l.sequence.." "..age(l.at).." | "..l.reason.." | "..l.authority
            .." | guard "..scalar(l.guardFirst).."/"..scalar(l.guard).." | event "..scalar(l.event).."/"..scalar(l.phase)
            .." | nav "..scalar(l.nav).." "..scalar(l.source).."/"..scalar(l.quest))
        out("Loss receipt | status "..l.status.." data "..scalar(l.data).."/"..scalar(l.dataReason)
            .." | map/raw "..scalar(l.map).."/"..scalar(l.rawMap).." target "..scalar(l.target).."/"..scalar(l.nativeTarget)
            .." pinEpoch "..scalar(l.pinEpoch).." changed "..scalar(l.targetConflict)
            .." path "..scalar(l.path).."/"..scalar(l.pathRelation).." proj "..scalar(l.projection)
            .." | body/stock/floor "..scalar(l.body).."/"..scalar(l.stock).."/"..scalar(l.floor))
        out("Loss solver | job "..scalar(l.job).."/"..l.planner.." owner "..scalar(l.plannerOwner)
            .." | cave "..l.cave.."/"..scalar(l.caveOwner).." | world "..l.world.." | strokes "..scalar(l.strokes)
            .." | latest gate "..scalar(g.latestLoss))
        local previous=l.previous
        if previous then out("Lost prior ink | "..previous.source.."/"..scalar(previous.quest).." map "..scalar(previous.map)
            .." "..previous.kind.." strokes "..previous.strokes.." | job "..scalar(previous.job).."/"..previous.phase) end
    else out("Last loss: none recorded since reload | latest gate "..scalar(g.latestLoss)
        .." | nav "..scalar(g.navState).." "..scalar(g.navSource).."/"..scalar(g.navQuest)
        .." data "..scalar(g.dataState).."/"..scalar(g.dataReason).." guard "..scalar(g.guardFirst).."/"..scalar(g.guard)) end
    if g.visible and (shown==false or visible==false or finite(effective) and effective==0) then
        out("Own-frame visibility differs from the last accepted draw; ancestor or native display state may be unavailable.")
    end
end

-- A native host can become unreadable without being replaced. Refuse
-- geometry reads and new minimap ink for that exact object until the
-- host can again be accessed; this never changes world route authority.
function padOpenWake.miniReadable(host)
    if not host or not ordinary(host) then return false end
    local forbidden,access,anchor=host.IsForbidden,host.CanBeAccessedInContext,host.IsAnchoringRestricted
    if type(forbidden)=="function" and call(forbidden,host)~=false
        or type(access)=="function" and call(access,host)~=true
        or type(anchor)=="function" and call(anchor,host)~=false then return false end
    return rawequal(host,Minimap)
end
function padOpenWake.miniReady()
    local host=Minimap
    return frame~=nil and rawequal(frame.nqtHost,host) and padOpenWake.miniReadable(host)
end

watchedSwitch.miniReadable,watchedSwitch.miniReady=padOpenWake.miniReadable,padOpenWake.miniReady

local function zoneChart(map,cache,verifiedParent,stockGapWorld)
    local maps=C_Map
    if not (maps and CreateVector2D and finite(map)) then return end
    local a=cache.chart
    local now=not a and GetTime and GetTime() or 0
    if a==nil or a==false and cache.chartRetryAt and now>=cache.chartRetryAt then
        local info=call(maps.GetMapInfo,map)
        local types=Enum and Enum.UIMapType
        local zone=types and types.Zone or 3
        local continent=types and types.Continent or 2
        local chartWorld
        local blanks,invalid,stockGap=0,false,false
        local function sample(u,v)
            local w,p
            if stockGapWorld~=nil then
                local ok
                ok,w,p=pcall(maps.GetWorldPosFromMapPos,map,CreateVector2D(u,v))
                if not ok or not ordinary(w) or not ordinary(p) then invalid=true;return end
                if p==nil and (w==nil or finite(w) and w==stockGapWorld) then
                    blanks=blanks+1
                    return
                end
                if not finite(w) or w~=stockGapWorld then invalid=true;return end
            else
                w,p=call(maps.GetWorldPosFromMapPos,map,CreateVector2D(u,v))
            end
            if finite(w) and (not chartWorld or chartWorld==w) and ordinary(p) and p then
                chartWorld=w
                local x,y=call(p.GetXY,p)
                if finite(x) and finite(y) then return x,y end
            end
            if stockGapWorld~=nil then invalid=true end
        end
        if ordinary(info) and type(info)=="table" and finite(info.mapType)
            and (info.mapType==zone or verifiedParent and info.mapType==continent) then
            local x,y=sample(.25,.25)
            local rx,ry=sample(.75,.25)
            local sx,sy=sample(.25,.75)
            local tx,ty=sample(.75,.75)
            local mx,my=sample(.5,.5)
            if x and rx and sx and tx and mx and math.abs(tx-rx-sx+x)<=.5 and math.abs(ty-ry-sy+y)<=.5
                and math.abs(mx-(rx+sx)/2)<=.5 and math.abs(my-(ry+sy)/2)<=.5 then
                local xx,xy,yx,yy=2*(rx-x),2*(ry-y),2*(sx-x),2*(sy-y)
                local det=xx*yy-xy*yx
                if finite(det) and math.abs(det)>1 then a={x,y,xx,xy,yx,yy,det,chartWorld,map} end
            end
            if not a and stockGapWorld~=nil and not invalid and blanks==1 and chartWorld==stockGapWorld then
                -- Only classify the missing measurement. These inferred
                -- corners are used to reject contradictions, never to
                -- produce or authorize a waypoint position.
                if not x then x,y=rx+sx-tx,ry+sy-ty
                elseif not rx then rx,ry=x+tx-sx,y+ty-sy
                elseif not sx then sx,sy=x+tx-rx,y+ty-ry
                elseif not tx then tx,ty=rx+sx-x,ry+sy-y end
                if x and rx and sx and tx and math.abs(tx-rx-sx+x)<=.5 and math.abs(ty-ry-sy+y)<=.5
                    and (not mx or math.abs(mx-(rx+sx)/2)<=.5 and math.abs(my-(ry+sy)/2)<=.5) then
                    local det=4*((rx-x)*(sy-y)-(ry-y)*(sx-x))
                    stockGap=finite(det) and math.abs(det)>1
                end
            end
        end
        cache.chartGap=stockGap or nil
        cache.chart=a or false
        if not a then cache.chartRetryAt=now+2 end
    end
    if a and a[9]==map then return a end
end

-- The native inverse often refuses to return coordinates outside a zone's
-- bounds. For an already verified world route, validate the destination
-- chart's local transform before clipping a short cross-boundary segment.
function AT.ProjectRouteZoneBoundary(world,pos,map,cache)
    if not (finite(world) and ordinary(pos) and pos and finite(map)) then return end
    local wx,wy=call(pos.GetXY,pos)
    if not finite(wx) or not finite(wy) then return end
    local a=zoneChart(map,cache)
    if not a or a[8]~=world then return end
    local dx,dy=wx-a[1],wy-a[2]
    local u=.25+(dx*a[6]-dy*a[5])/a[7]
    local v=.25+(dy*a[3]-dx*a[4])/a[7]
    if not finite(u) or not finite(v) then return end
    local du,dv=u-math.max(0,math.min(1,u)),v-math.max(0,math.min(1,v))
    local ox,oy=du*a[3]+dv*a[5],du*a[4]+dv*a[6]
    if ox*ox+oy*oy<=650^2 then return u,v end
end

-- Only a clean missing native inverse may ask for this projection.
-- The caller still owns chart selection. Invert the same five witnessed
-- forward samples, require in-chart coordinates, then check the actual
-- point through the native forward API. Never extrapolate or snap a pin.
function AT.ProjectExactColdWalkChart(world,pos,map,cache,verifiedParent,observeStockAxisGap)
    local maps=C_Map
    local types=Enum and Enum.UIMapType
    local info=call(maps and maps.GetMapInfo,map)
    local kind=ordinary(info) and type(info)=="table" and rawget(info,"mapType")
    local zone,continent=types and types.Zone or 3,types and types.Continent or 2
    -- Some client builds use the same numeric kind for City. Never
    -- infer a continental projection on a city with that enum value.
    local parent=verifiedParent and kind==continent and
        (world==0 and map==1415 or world==1 and map==1414)
    if not (finite(world) and finite(map) and maps and ordinary(pos) and pos and finite(kind)
        and (kind==zone or parent)) then return end
    local wx,wy=call(pos.GetXY,pos)
    if not finite(wx) or not finite(wy) or wx==0 and wy==0 then return end
    local forward=maps.GetWorldPosFromMapPos
    local now=call(GetTime)
    if cache.source~=maps or cache.forward~=forward or cache.info~=maps.GetMapInfo
        or cache.map~=map or cache.kind~=kind or not finite(now) or not finite(cache.at)
        or now<cache.at or now-cache.at>.65 then
        cache.chart,cache.chartRetryAt,cache.chartGap=nil,nil,nil
        cache.source,cache.forward,cache.info,cache.map,cache.kind,cache.at=maps,forward,maps.GetMapInfo,map,kind,now
    end
    local a=zoneChart(map,cache,parent,observeStockAxisGap and not parent and world or nil)
    if not a or a[8]~=world then
        if observeStockAxisGap and not a and cache.chartGap then return nil,"stock_axis_blank" end
        return
    end
    local dx,dy=wx-a[1],wy-a[2]
    local u=.25+(dx*a[6]-dy*a[5])/a[7]
    local v=.25+(dy*a[3]-dx*a[4])/a[7]
    if not (finite(u) and finite(v) and u>=0 and u<=1 and v>=0 and v<=1) or u==0 and v==0 then return end
    local vector=call(CreateVector2D,u,v)
    local w,p=call(forward,map,vector)
    local x,y
    if ordinary(p) and p then x,y=call(p.GetXY,p) end
    if not (finite(w) and w==world and finite(x) and finite(y)
        and (x-wx)^2+(y-wy)^2<=.10^2) then return end
    return {map=map,x=u,y=v}
end

-- A native inverse can return a plausible point on the requested map
-- but at the wrong location. Repair only when the independently sampled
-- affine zone agrees with the world, and the delta exceeds rounding.
function AT.RepairRouteZoneInverse(world,pos,map,cache,x,y)
    if not finite(x) or not finite(y) or not ordinary(pos) or not pos then return x,y end
    local px,py=call(pos.GetXY,pos)
    -- A corroborated real world origin has a stricter source round trip;
    -- leave its separately validated inverse alone.
    if not finite(px) or not finite(py) or (px==0 and py==0) then return x,y end
    local u,v=AT.ProjectRouteZoneBoundary(world,pos,map,cache)
    if not finite(u) or not finite(v) then return x,y end
    local a=cache.chart
    local dx,dy=x-u,y-v
    local wx,wy=dx*a[3]+dy*a[5],dx*a[4]+dy*a[6]
    if wx*wx+wy*wy>1.25^2 then return u,v end
    return x,y
end

local function frac(x, y)
    return finite(x) and finite(y) and x >= 0 and x <= 1 and y >= 0 and y <= 1
end

local metricChart
local function routeMapSize(map)
    local w,h=call(C_Map.GetMapWorldSize,map)
    if finite(w) and finite(h) and w>0 and h>0 then return w,h end
    if not metricChart or metricChart.map~=map then metricChart={map=map} end
    local a=zoneChart(map,metricChart)
    if not a then return end
    -- Native world axes point north/west. Only a cardinal outdoor chart
    -- supports the scalar widths used by minimap rotation and route progress.
    if math.abs(a[3])>.05 or math.abs(a[6])>.05 or a[4]>=-1 or a[5]>=-1 then return end
    local now=GetTime and GetTime() or 0
    if not metricChart.confirmed then
        if metricChart.inverseRetry and now<metricChart.inverseRetry then return end
        local cx,cy=a[1]+(a[3]+a[5])*.25,a[2]+(a[4]+a[6])*.25
        local id,v=call(C_Map.GetMapPosFromWorldPos,a[8],CreateVector2D(cx,cy),map)
        local u,z
        if finite(id) and id==map and ordinary(v) and v then u,z=call(v.GetXY,v) end
        if not finite(u) or not finite(z) or math.abs(u-.5)*(-a[4])>.5 or math.abs(z-.5)*(-a[5])>.5 then
            metricChart.inverseRetry=now+2
            return
        end
        metricChart.confirmed=true
    end
    return -a[4],-a[5]
end

-- A direct manual pin can still have two independently readable map
-- observations while the dimension API and its usual center probe load.
-- Recover only the current chart's measured cardinal scale, never a route
-- point or a replacement pin. Both endpoints must already stand on ground.
local function manualMapMetrics(map,u,v)
    local maps,ownerReader,body=C_Map,AT.GetManualTaxiWalkingPin,UnitPosition
    if not maps or type(ownerReader)~="function" or type(body)~="function" or not frac(u,v)
        or u==0 and v==0 or (map>=1453 and map<=1458) then return end
    local info,best,position,city,size,forward,inverse=maps.GetMapInfo,maps.GetBestMapForUnit,maps.GetPlayerMapPosition,
        maps.IsCityMap,maps.GetMapWorldSize,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
    if type(size)~="function" or type(inverse)~="function" or type(forward)~="function" then return end
    local vector,ground,endpoint=CreateVector2D,AT.IsRecoveredWaypointOriginGround,AT.IsBundledColdOutdoorPin
    local char,settings=AT.char,AT.db
    local side=call(UnitFactionGroup,"player")
    local _,build=call(GetBuildInfo)
    if not ordinary(side) or (side~="Alliance" and side~="Horde") or not ordinary(build)
        or (build~="71139" and build~="71309" and build~="71346") then return end
    local function off(fn,...)
        local r=call(fn,...)
        return ordinary(r) and r==false
    end
    local function typed(id,world)
        local q=call(info,id)
        if not ordinary(q) or type(q)~="table" then return end
        local i,k,p=rawget(q,"mapID"),rawget(q,"mapType"),rawget(q,"parentMapID")
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        return finite(i) and i==id and finite(k) and k==zone and finite(p)
            and (world==0 and p==1415 or world==1 and p==1414) and off(city,id)
    end
    local function currentPhase(w)
        if not (rawequal(maps,C_Map) and rawequal(AT.char,char) and rawequal(AT.db,settings)
            and rawequal(body,UnitPosition) and rawequal(ground,AT.IsRecoveredWaypointOriginGround)
            and rawequal(endpoint,AT.IsBundledColdOutdoorPin) and rawequal(ownerReader,AT.GetManualTaxiWalkingPin)
            and rawequal(info,maps.GetMapInfo) and rawequal(city,maps.IsCityMap) and rawequal(best,maps.GetBestMapForUnit)
            and rawequal(position,maps.GetPlayerMapPosition) and rawequal(size,maps.GetMapWorldSize)
            and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(inverse,maps.GetMapPosFromWorldPos)
            and rawequal(vector,CreateVector2D) and settings and settings.enabled~=false and settings.showQuestRoute~=false
            and off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying) and off(IsFalling)
            and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
            and off(InCombatLockdown) and typed(map,w)) then return false end
        local chart,faction=call(best,"player"),call(UnitFactionGroup,"player")
        local _,b=call(GetBuildInfo)
        local nav,source=call(AT.GetWalkingNavigationID)
        return finite(chart) and chart==map and ordinary(faction) and faction==side and ordinary(b) and b==build
            and finite(nav) and nav==-1 and ordinary(source) and source=="waypoint"
    end
    local function sizeState()
        local ok,w,h=pcall(size,map)
        if not ok or not ordinary(w) or not ordinary(h) then return end
        if w==nil and h==nil or finite(w) and finite(h) and w==0 and h==0 then return "blank" end
        if finite(w) and finite(h) and w>0 and h>0 then return "native",w,h end
    end
    if sizeState()~="blank" then return end
    local function xy(p)
        if ordinary(p) and p then return call(p.GetXY,p) end
    end
    local function stock()
        local a,b=xy(call(position,map,"player"))
        return finite(a) and finite(b) and a==u and b==v
    end
    local ok,x,y,z,w=pcall(body,"player")
    if not (ok and finite(x) and finite(y) and finite(z) and finite(w) and (x~=0 or y~=0)
        and currentPhase(w) and stock()) then return end
    local read,goal,owner,epoch,source=pcall(ownerReader,map)
    if not (read and ordinary(owner) and type(owner)=="table" and finite(epoch) and ordinary(goal) and type(goal)=="table"
        and ordinary(source) and (source=="native" or source=="openmap") and finite(goal.map) and (goal.map<1453 or goal.map>1458)
        and typed(goal.map,w) and frac(goal.x,goal.y) and (goal.x~=0 or goal.y~=0)) then return end
    local gm,gu,gv=goal.map,goal.x,goal.y
    local function samePin()
        local ok,p,token,revision,mode=pcall(ownerReader,map)
        return ok and ordinary(p) and type(p)=="table" and p.map==gm and p.x==gu and p.y==gv
            and ordinary(token) and rawequal(token,owner) and finite(revision) and revision==epoch and ordinary(mode) and mode==source
    end
    local a=zoneChart(map,{})
    if not a or a[8]~=w or math.abs(a[3])>.05 or math.abs(a[6])>.05
        or a[4]>=-1 or a[5]>=-1 then return end
    local width,height=-a[4],-a[5]
    local cx,cy=a[1]+(a[3]+a[5])*.25,a[2]+(a[4]+a[6])*.25
    local function centerState()
        local p=call(vector,cx,cy)
        if not ordinary(p) or not p then return end
        local ok,i,v=pcall(inverse,w,p,map)
        if not ok or not ordinary(i) or not ordinary(v) then return end
        if v==nil and (i==nil or i==map) then return "blank" end
        if not finite(i) or i~=map then return end
        local u,v=xy(v)
        if frac(u,v) and math.abs(u-.5)*width<=.10 and math.abs(v-.5)*height<=.10 then return "native" end
    end
    if centerState()~="blank" then return end
    local function observed(id,px,py)
        local world,p=call(forward,id,call(vector,px,py))
        local x,y=xy(p)
        if finite(world) and world==w and finite(x) and finite(y) and (x~=0 or y~=0) then return x,y end
    end
    local function verifiedInverse(id,x,y)
        local map,p=call(inverse,w,call(vector,x,y),id)
        if not finite(map) or map~=id then return end
        local u,v=xy(p)
        if not frac(u,v) or u==0 and v==0 then return end
        local a,b=observed(id,u,v)
        if a and (a-x)^2+(b-y)^2<=.10^2 then return u,v end
    end
    local X,Y=observed(map,u,v)
    local a0,b0=verifiedInverse(map,x,y)
    local U,V=observed(gm,gu,gv)
    if not X or (X-x)^2+(Y-y)^2>.10^2 or not a0
        or math.abs(a0-u)*width>.10 or math.abs(b0-v)*height>.10
        or not U or (U-x)^2+(V-y)^2<=12^2 then return end
    local lu,lv=verifiedInverse(gm,U,V)
    if not lu or math.abs(lu-gu)>1e-7 or math.abs(lv-gv)>1e-7 then return end
    local q,r=lu,lv
    if gm~=map then q,r=verifiedInverse(map,U,V) end
    -- Do not validate a scale solely at its invariant midpoint. Repetitive
    -- north/south routes may have the same east/west coordinate, but a
    -- real observation away from each midpoint still checks both axes.
    if not q or not frac(q,r) or math.max(math.abs(q-.5),math.abs(u-.5))*width<=8
        or math.max(math.abs(r-.5),math.abs(v-.5))*height<=8 then return end
    local function predicts(u,v,x,y)
        local s,t=u-.25,v-.25
        local X,Y=a[1]+s*a[3]+t*a[5],a[2]+s*a[4]+t*a[6]
        return (X-x)^2+(Y-y)^2<=.10^2
    end
    if not predicts(u,v,x,y) or not predicts(q,r,U,V)
        or call(ground,{map=map,x=u,y=v},w,x,y,z)~=true
        or call(endpoint,goal,w)~=true then return end
    local function current()
        if not currentPhase(w) or not typed(gm,w) or not stock() then return false end
        local mode,ww,hh=sizeState()
        if mode=="native" then
            if math.abs(ww-width)>.10 or math.abs(hh-height)>.10 then return false end
        elseif mode~="blank" or not centerState() then return false end
        -- The map object can stay intact while its readers settle. Keep
        -- the two physical positions and both measured axes current.
        local A,B=observed(map,u,v)
        local C,D=observed(gm,gu,gv)
        local E,F=observed(map,.75,.25)
        local G,H=observed(map,.25,.75)
        if not A or (A-x)^2+(B-y)^2>.10^2 or not C or (C-U)^2+(D-V)^2>.10^2
            or not E or not predicts(.75,.25,E,F) or not G or not predicts(.25,.75,G,H)
            or not samePin() then return false end
        local ok,a,b,c,world=pcall(body,"player")
        return ok and finite(a) and finite(b) and finite(c) and finite(world)
            and world==w and c==z and (a-x)^2+(b-y)^2<=.10^2
            and rawequal(maps,C_Map) and rawequal(position,maps.GetPlayerMapPosition)
            and currentPhase(w) and stock() and samePin()
    end
    if current() then return width,height,current,gm,gu,gv end
end

local function hide(reason,authority)
    local ink=watchedSwitch.ink
    if AT.RoutePhysicalPending and ink.revokeOrdinaryFront then
        if reason=="no-navigation-owner" then ink.revokeOrdinaryFront("clear")
        elseif reason=="arrival-state" then ink.revokeOrdinaryFront("arrival") end
    end
    -- A planning/projection miss is not an instruction to clear a visible
    -- route. Only the presentation owner can keep that prior generation.
    local hadSwitchFront=ink.switchFront~=nil
    if ink.holdSwitchFront and ink.holdSwitchFront(reason,authority) then return end
    -- A rejected display-only switch receipt is not the same owner's
    -- still-current normal presentation; do not fall back to that proof.
    if not hadSwitchFront and ink.holdPresentation and ink.holdPresentation(reason,authority) then return end
    ink.switchFront=nil
    ink.presentation,ink.presentationHeld=nil,nil
    if AT.routeInkPair then AT.routeInkPair.revoked=true end
    watchedSwitch.ink.committed=nil;watchedSwitch.ink.livePath=nil
    watchedSwitch.diag.drop(reason or "unclassified-hide",authority)
    watchedSwitch.ink.pixelPath,watchedSwitch.ink.pixelFrame,watchedSwitch.ink.chartRoundoff=nil,nil,nil
    local ink=watchedSwitch.ink
    if ink.abort then ink.abort() end
    if frame then frame:Hide() end
end

-- The world renderer rejected the exact displayed layered snapshot.
-- A different owner, another publication or a pending pair owns its own
-- lifecycle. Never use this rejection as authority over a successor.
-- A solver swap invalidates planner authority immediately. The last
-- displayed waypoint must independently prove both physical banks,
-- its exact owner, camera and current reciprocal terrain for display only.
function AT.HoldRetiredWaypointDisplay(snapshot,quest)
    local ink,p=watchedSwitch.ink,painted
    local function owns()
        return p and p==painted and ink.committed==p and p.snapshot==snapshot
            and snapshot and snapshot.quest==quest and quest==-1 and scopeWaypoint
            and currentPath==snapshot.path and mapRoute==snapshot and ink.livePath==currentPath
            and selectionSource=="waypoint" and AT.db and AT.db.autoRouteRecalculate==true
            and not (ink.plan or ink.retiring or AT.routeInkPair or AT.RoutePhysicalPending)
    end
    if not (owns() and ink.layeredOwnerGap(p,quest,true,nil,true)
        and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true
        and call(AT.HasCommittedWorldPaint,snapshot,quest,nil,true)==true and owns()) then return false end
    mapRoute,travelDetail,distanceSource=nil,nil,nil
    watchedSwitch.frozenInk=true
    routeStatus="loading"
    return true
end

function AT.RejectLayeredRouteDisplay(snapshot,quest)
    local ink=watchedSwitch.ink
    local p,art=painted,frame
    local function current()
        return p and p.atomicInk and art and frame==art and p.atomicInk.frame==art
            and p.atomicInk.host==Minimap and painted==p and ink.committed==p
            and mapRoute==snapshot and p.snapshot==snapshot and snapshot and snapshot.quest==quest
            and snapshot.path and snapshot.path.caveLayered and ink.livePath==snapshot.path
            and currentPath==snapshot.path and scopeQuest==quest and statusQuest==quest
            and not (ink.plan or ink.retiring or AT.routeInkPair or AT.RoutePhysicalPending)
    end
    if not current() or call(ink.nativeWriteOwned,art,Minimap)~=true or not current() then return end
    mapRoute,painted,travelDetail,distanceSource=nil,nil,nil,nil
    routeStatus="position_conflict"
    hide("layered-floor-rejected","world floor unavailable")
    if not painted and not mapRoute and meter then call(meter.Hide,meter) end
end

-- Only an explicit ordinary nil is a missing heading. Errors, opaque
-- values and absent results are not evidence for a new hold.
function watchedSwitch.ink.headingRead(ok,...)
    if not ok then return end
    local angle=...
    if finite(angle) then return angle end
    if select("#",...)==1 and ordinary(angle) and angle==nil then return nil,true end
end
local function rotateEnabled()
    local uncertain
    if C_Minimap and C_Minimap.IsRotateMinimapIgnored then
        local ok,ignored=pcall(C_Minimap.IsRotateMinimapIgnored)
        if ok and ordinary(ignored) and ignored==true then return false end
        uncertain=not ok or not ordinary(ignored) or type(ignored)~="boolean"
    end
    if C_CVar and C_CVar.GetCVarBool then return call(C_CVar.GetCVarBool,"rotateMinimap"),uncertain end
    if GetCVarBool then return call(GetCVarBool,"rotateMinimap"),uncertain end
    return false,uncertain
end

-- Build-71139 signed unstacked outdoor staging cell (component 979).
-- The lower cave entrance and upper shelves share XY. Never draw that leg.
local scrimshankAnchor={map=1446,x=0.5618510729446754,y=0.7085496430889033}
local scrimshankSites={{.5596,.7124},{.56,.7116},{.56,.7121}}
local function nearScrimshankTarget(t,tolerance)
    if not ordinary(t) or type(t)~="table" or not finite(t.map) or t.map~=1446 or not frac(t.x,t.y) then return end
    for _,p in ipairs(scrimshankSites) do
        if math.abs(t.x-p[1])<=tolerance and math.abs(t.y-p[2])<=tolerance then return true end
    end
end
function AT.GetScrimshankStagingTarget(quest,playerMap)
    if quest~=10 or playerMap~=1446 then return end
    local maps=C_Map
    local actualMap=maps and call(maps.GetBestMapForUnit,"player")
    if not finite(actualMap) or actualMap~=1446 then return end
    local _,build=call(GetBuildInfo)
    local Q=C_QuestLog
    local held=Q and call(Q.IsOnQuest,10)
    local instance,indoor=call(IsInInstance),call(IsIndoors)
    if not ordinary(build) then return end
    -- Later verified terrain uses the same signed staging cell, but only
    -- the live native item/objective and native waypoint can select it.
    local requireNative=build=="71309" or build=="71346"
    if (build~="71139" and not requireNative) or not ordinary(held) or held~=true
        or not ordinary(instance) or instance~=false or not ordinary(indoor) or indoor~=false
        or call(AT.IsQuestTurnInNavigation,10)==true then return end
    local id,source=call(AT.GetWalkingNavigationID)
    if not finite(id) or id~=10 or not ordinary(source) or type(source)~="string" or source=="guide" or source=="waypoint" or source=="turn-in" or source=="nearby-turn-in" then return end
    local list=call(Q.GetQuestObjectives,10)
    if not ordinary(list) or type(list)~="table" or #list~=1 then return end
    local row=list[1]
    if not ordinary(row) or type(row)~="table" or not ordinary(row.finished) or row.finished~=false
        or not ordinary(row.type) or row.type~="item"
        or not ordinary(row.itemID) or row.itemID~=nil and row.itemID~=8593
        or requireNative and
            (not ordinary(row.objectiveID) or row.objectiveID~=nil and row.objectiveID~=380049
              or row.itemID~=8593 and row.objectiveID~=380049)
        or not finite(row.numFulfilled) or row.numFulfilled~=0 or not finite(row.numRequired) or row.numRequired~=1 then return end
    if requireNative then
        local x,y=call(Q.GetNextWaypointForMap,10,1446)
        if not nearScrimshankTarget({map=1446,x=x,y=y},.003) then return end
    end
    local db=AT.NQTDB
    local item=db and db.ObjectPickupApproaches and db.ObjectPickupApproaches[10] and db.ObjectPickupApproaches[10][1]
    local objects=db and db.NamedObjectPickups and db.NamedObjectPickups[10] and db.NamedObjectPickups[10][8593]
    if not item or item[1]~="item" or item[2]~=8593 or item[3]~=1 or not objects or not objects[1] or objects[1][1]~=144053 then return end
    -- Only the actual unmodified quest route target list may authorize this
    -- presentation-only subgoal. Never consult or replace a user waypoint.
    local actual,targets,backups=call(AT.GetFocusedQuestRouteTargets,playerMap)
    if not finite(actual) or actual~=10 or not ordinary(targets) or type(targets)~="table" then return end
    for _,t in ipairs(targets) do
        if nearScrimshankTarget(t,.000015) then return scrimshankAnchor,t end
    end
    local native=targets[1]
    if not nearScrimshankTarget(native,.003) then return end
    if ordinary(backups) and type(backups)=="table" then
        for _,t in ipairs(backups) do
            if nearScrimshankTarget(t,.000015) then return scrimshankAnchor,native end
        end
    end
end

-- The fast redraw and full solver share the same floor classification.
-- A temporarily unreadable chart can only reuse bounded, verified geometry
-- through the full refresh hold; a positively interior chart cannot.
-- Only a positive conflicting native chart identity invalidates an existing
-- route here. Missing/secret metadata remains subject to the existing
-- bounded position-gap and source-specific floor checks.
function watchedSwitch.chartIdentityConflict(maps,id)
    if not maps or not finite(id) then return false end
    local row=call(maps.GetMapInfo,id)
    local actual=ordinary(row) and type(row)=="table" and rawget(row,"mapID")
    return finite(actual) and actual~=id
end
function watchedSwitch.routeChartConflict(d,raw)
    if not d then return false end
    local maps,seen=C_Map,{}
    local function conflict(id)
        if not finite(id) or seen[id] then return false end
        seen[id]=true
        return watchedSwitch.chartIdentityConflict(maps,id)
    end
    return conflict(raw) or conflict(d.rawPlayerChart) or conflict(d.origin and d.origin.map)
        or conflict(d.selected and d.selected.map)
end
local function walkingPlayerChart(maps,playerMap)
    local info = call(maps.GetMapInfo,playerMap)
    local actual=ordinary(info) and type(info)=="table" and rawget(info,"mapID")
    if finite(actual) and actual~=playerMap then return nil,"position_conflict" end
    local mapType=ordinary(info) and type(info)=="table" and rawget(info,"mapType")
    local kinds=Enum and Enum.UIMapType
    -- A chart swap may expose coordinates before a valid map type.
    -- The caller can briefly hold verified geometry for the same chart
    -- without asking the solver to use unclassified player coordinates.
    if type(maps.GetMapInfo)=="function" and (not finite(mapType) or mapType%1~=0
        or mapType<0 or mapType>(kinds and kinds.Orphan or 6)) then return nil,"position" end
    if finite(mapType) then
        if mapType==(kinds and kinds.Dungeon or 4) then return nil,"interior" end
        if mapType==(kinds and kinds.Micro or 5) then
            playerMap=call(AT.GetOutdoorMicroRouteParent,playerMap)
            if not finite(playerMap) then return nil,"interior" end
        end
    end
    return playerMap
end

-- A clean missing direct Zone position is not a reason to drop a
-- positively current native quest. Use only an exact native body round
-- trip on signed ordinary ground; this does not grant arrival authority.
local coldTrackingConflicts={"IsSuperTrackingCorpse","IsSuperTrackingUserWaypoint","IsSuperTrackingMapPin","IsSuperTrackingContent"}
local function coldNearbyQuestOrigin(maps,map,quest,stale,zero)
    local db,character,log,stock=AT.db,AT.char,C_QuestLog,C_SuperTrack
    if not db or db.autoFocus~=true or db.enabled==false or db.showQuestRoute==false or not character
        or not ordinary(log) or type(log)~="table" or not ordinary(stock) or type(stock)~="table"
        or not CreateVector2D or not UnitPosition then return end
    local forward,inverse,best,info,city,position,body=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,
        maps.GetBestMapForUnit,maps.GetMapInfo,maps.IsCityMap,maps.GetPlayerMapPosition,UnitPosition
    local channel,global=log.GetNextWaypointForMap,log.GetNextWaypoint
    local pinHas,pinGet=maps.HasUserWaypoint,maps.GetUserWaypoint
    local function noStockPin()
        if not zero then return true end
        if not rawequal(pinHas,maps.HasUserWaypoint) or not rawequal(pinGet,maps.GetUserWaypoint)
            or type(pinHas)~="function" or type(pinGet)~="function" then return false end
        local read,has=pcall(pinHas)
        local ok,pin=pcall(pinGet)
        return read and ok and ordinary(has) and has==false and ordinary(pin) and pin==nil
    end
    local _,build=call(GetBuildInfo)
    if not ordinary(build) or build~="71139" and build~="71309" and build~="71346" then return end
    local function stillOwner()
        local nav,source=call(AT.GetWalkingNavigationID)
        local stockQuest,tracking=call(stock.GetSuperTrackedQuestID),call(stock.IsSuperTrackingQuest)
        local held,ready=call(log.IsOnQuest,quest),call(AT.IsQuestReadyForTurnIn,quest)
        return rawequal(AT.char,character) and rawequal(AT.db,db) and db.autoFocus==true
            and db.enabled~=false and db.showQuestRoute~=false
            and finite(nav) and nav==quest and ordinary(source) and source=="nearby"
            and finite(stockQuest) and stockQuest==quest and ordinary(tracking) and tracking==true
            and ordinary(held) and held==true and ordinary(ready) and ready==false
    end
    local function off(fn,...)
        local v=call(fn,...)
        return ordinary(v) and v==false
    end
    local function onGround()
        return off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying)
            and off(IsFalling) and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player")
            and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
    end
    if not stillOwner() or not onGround() or not noStockPin() then return end
    local function noOtherTracker()
        local types=Enum and Enum.SuperTrackingType
        if types and types.Quest~=nil then
            local highest=call(stock.GetHighestPrioritySuperTrackingType)
            if not ordinary(highest) or highest~=types.Quest then return false end
        end
        for _,name in ipairs(coldTrackingConflicts) do
            local read=rawget(stock,name)
            if not ordinary(read) or type(read)=="function" and not off(read) then return false end
        end
        return true
    end
    if not noOtherTracker() then return end
    local function goal()
        local x,y=call(channel,quest,map)
        if not frac(x,y) or x==0 and y==0 then return end
        local m,u,v=call(global,quest)
        if not ordinary(m) or not ordinary(u) or not ordinary(v) or (stale or zero) and not finite(m) then return end
        if (m~=nil or u~=nil or v~=nil) and (not finite(m) or m~=map or not frac(u,v) or x~=u or y~=v) then return end
        return x,y
    end
    local gx,gy=goal()
    if not gx or stale and (gx~=stale.targetX or gy~=stale.targetY) then return end
    local faction=call(UnitFactionGroup,"player")
    if not ordinary(faction) or faction~="Alliance" and faction~="Horde" then return end
    local ok,wx,wy,z,world=pcall(body,"player")
    if not ok or not finite(wx) or not finite(wy) or not finite(z) or not finite(world)
        or wx==0 and wy==0 or world~=0 and world~=1 then return end
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local function knownChart()
        local native,meta=call(best,"player"),call(info,map)
        if not finite(native) or native~=map or not ordinary(meta) or type(meta)~="table" or not off(city,map) then return false end
        local id,kind,parent=rawget(meta,"mapID"),rawget(meta,"mapType"),rawget(meta,"parentMapID")
        return finite(id) and id==map and finite(kind) and kind==zone and finite(parent)
            and parent==(world==0 and 1415 or 1414)
    end
    if not knownChart() then return end
    if zero then
        -- Rule out the real geographic map corner. The invalid stock
        -- sample itself never supplies the origin, floor, or arrival.
        local w,p=call(forward,map,call(CreateVector2D,0,0))
        local x,y
        if ordinary(p) and p then x,y=call(p.GetXY,p) end
        if not finite(w) or w~=world or not finite(x) or not finite(y) or (wx-x)^2+(wy-y)^2<=4^2 then return end
    end
    local mapped,v=call(inverse,world,call(CreateVector2D,wx,wy),map)
    if not finite(mapped) or mapped~=map or not ordinary(v) or not v then return end
    local x,y=call(v.GetXY,v)
    if not frac(x,y) or x==0 and y==0 then return end
    local w,raw=call(forward,map,call(CreateVector2D,x,y))
    local a,b
    if ordinary(raw) and raw then a,b=call(raw.GetXY,raw) end
    if not finite(w) or w~=world or not finite(a) or not finite(b) or (a-wx)^2+(b-wy)^2>.10^2 then return end
    local ground=AT.IsRecoveredWaypointOriginGround
    local seen=stale and stale.ground
    local same=seen and seen.fn==ground and seen.build==build and seen.side==faction
        and seen.wx==wx and seen.wy==wy and seen.z==z and seen.x==x and seen.y==y and seen.world==world
    if not same and call(ground,{map=map,x=x,y=y},world,wx,wy,z)~=true then return end
    if not rawequal(C_Map,maps) or not rawequal(AT.char,character) or not rawequal(AT.db,db)
        or not rawequal(C_QuestLog,log) or not rawequal(C_SuperTrack,stock) or not rawequal(UnitPosition,body)
        or not rawequal(maps.GetWorldPosFromMapPos,forward) or not rawequal(maps.GetMapPosFromWorldPos,inverse)
        or not rawequal(maps.GetBestMapForUnit,best) or not rawequal(maps.GetMapInfo,info) or not rawequal(maps.IsCityMap,city)
        or not rawequal(maps.GetPlayerMapPosition,position) or not rawequal(log.GetNextWaypointForMap,channel)
        or not rawequal(log.GetNextWaypoint,global) or not knownChart() then return end
    local side=call(UnitFactionGroup,"player")
    local _,currentBuild=call(GetBuildInfo)
    local ox,oy=goal()
    local clear,p=pcall(position,map,"player")
    local validPose=clear and ordinary(p) and p==nil and not stale and not zero
    if (stale or zero) and clear and ordinary(p) and p then
        local u,v=call(p.GetXY,p)
        validPose=frac(u,v) and (zero and u==0 and v==0 or not zero and u==stale.x and v==stale.y)
    end
    local read,P,Q,Z,W=pcall(body,"player")
    if not ordinary(side) or side~=faction or not ordinary(currentBuild) or currentBuild~=build
        or gx~=ox or gy~=oy or not validPose or not read
        or not finite(P) or not finite(Q) or not finite(Z) or not finite(W) or W~=world
        or (P-wx)^2+(Q-wy)^2>.10^2 or math.abs(Z-z)>.50
        or not stillOwner() or not onGround() or not noOtherTracker() or not noStockPin() then return end
    if stale and not same then
        -- Exact signed floor is static while body, chart, side and build
        -- agree. Recheck role & projections, not the terrain on every paint.
        stale.ground={fn=ground,build=build,side=faction,wx=wx,wy=wy,z=z,x=x,y=y,world=world}
    end
    return x,y,{map=map,x=gx,y=gy}
end

-- Read-only corroboration for OpenMap's independent auto-objective
-- painter. It cannot authorize a pin, ready finisher or manual quest.
function AT.ReadExactAutoFocusZeroPose(quest,map)
    local maps=C_Map
    if maps then return coldNearbyQuestOrigin(maps,map,quest,nil,true) end
end

local function handoffPoseScope(t,maps,map,quest,source)
    if not (t and source=="nearby" and not scopeTurnIn and t.quest==quest and t.map==map and t.maps==maps
        and t.settings==AT.db and t.owner==AT.char and t.log==C_QuestLog and t.stock==C_SuperTrack) then return false end
    local side=call(UnitFactionGroup,"player")
    return ordinary(side) and t.side==side
end

local function nearbyQuestPosition(maps,map,quest,source,raw)
    local t=handedOffPose
    if t and not handoffPoseScope(t,maps,map,quest,source) then handedOffPose,t=nil,nil end
    local ok,v=pcall(maps.GetPlayerMapPosition,map,"player")
    if not ok or not ordinary(v) then
        if t then return nil,nil,nil,nil,"position_conflict" end
        return
    end
    local x,y
    if v then x,y=call(v.GetXY,v) end
    if raw and raw~=map and not (t or scopeTurnIn or scopeGuide or scopeWaypoint)
        and (source=="nearby" or source=="selected" or source=="hud" or source=="order" or source=="watched")
        and (v==nil or finite(x) and finite(y) and x==0 and y==0) then
        local u,w=call(AT.ReadOutdoorMicroQuestOrigin,maps,raw,map,quest)
        if frac(u,w) then return u,w,nil,nil,nil,nil,nil,true end
    end
    -- An explicitly owned native child pickup is the only unheld
    -- Guide point permitted to recover a nil/zero parent body position.
    if raw and raw~=map and scopeGuide and not (t or scopeTurnIn or scopeWaypoint)
        and source=="guide" and (v==nil or finite(x) and finite(y) and x==0 and y==0) then
        local u,w=call(AT.ReadOutdoorMicroGuideOrigin,maps,raw,map,quest)
        if frac(u,w) then return u,w,nil,nil,nil,nil,nil,true end
    end
    -- A positively witnessed same-zone ready receiver while standing
    -- on the exact current outdoor child can use the already existing
    -- signed child-body origin. A generic hint, missing recipient, or
    -- different recipient zone/raw chart
    -- cannot enable this recovery.
    if raw and raw~=map and scopeTurnIn and not (t or scopeGuide or scopeWaypoint)
        and (source=="turn-in" or source=="hud")
        and (v==nil or finite(x) and finite(y) and x==0 and y==0) then
        local kind=source=="hud" and "hud"
            or (call(AT.CaptureCurrentDirectQuestOwner,quest,"order",true) and "order"
                or call(AT.CaptureCurrentDirectQuestOwner,quest,"selected",true) and "selected" or "watched")
        local receipt=call(AT.CaptureCurrentReadyNativeRecipient,quest,kind)
        if receipt and (receipt.rawChild==nil or receipt.rawChild==raw) and receipt.map==map and call(receipt.current)==true then
            local u,w=call(AT.ReadOutdoorMicroQuestOrigin,maps,raw,map,quest)
            if frac(u,w) and call(receipt.current)==true then return u,w,nil,nil,nil,nil,nil,true end
        end
    end
    if v then
        if source=="nearby" and not scopeTurnIn and finite(x) and finite(y) and x==0 and y==0 then
            local u,w,goal=coldNearbyQuestOrigin(maps,map,quest,nil,true)
            if goal and (not t or goal.x==t.targetX and goal.y==t.targetY) then return u,w,goal,true,nil,nil,true end
        end
        if not t then return x,y end
        if not frac(x,y) then return nil,nil,nil,nil,"position_conflict" end
        local read,wx,wy,z,w=pcall(UnitPosition,"player")
        local world,p=call(maps.GetWorldPosFromMapPos,map,call(CreateVector2D,x,y))
        local a,b=call(padOpenWake.readXY,p)
        if not (read and finite(wx) and finite(wy) and finite(z) and finite(w) and w==t.world
            and finite(world) and world==t.world and finite(a) and finite(b)) then return nil,nil,nil,nil,"position_conflict" end
        local distance=(wx-a)^2+(wy-b)^2
        if distance<=4^2 then handedOffPose=nil;return x,y end
        local now=call(GetTime)
        if x==t.x and y==t.y and distance<=24^2 and finite(now) and now>=t.at and now-t.at<=.65 then
            local px,py,goal=coldNearbyQuestOrigin(maps,map,quest,t)
            if goal then return px,py,goal end
        end
        -- Both readers are non-nil, but the position is incompatible.
        -- Never keep the pre-handoff line or treat its origin as arrival.
        return nil,nil,nil,nil,"position_conflict"
    end
    -- A genuinely blank stock position remains the older, separately
    -- authenticated nil-origin case; do not feed it the stale-vector proof.
    if t then handedOffPose=nil end
    if source=="nearby" and not scopeTurnIn then
        local x,y,goal=coldNearbyQuestOrigin(maps,map,quest)
        return x,y,goal,true
    end
    if source=="nearby-turn-in" and scopeTurnIn then
        local r=newFocusPose
        if r and r.usingBody and r.quest==quest and r.map==map then
            local x,y,g=call(AT.GetFirstNativeReadyBodyOrigin,r.ready)
            if g then return x,y,nil,true,nil,g end
        end
        return nil,nil,nil,true
    end
end

local function sameColdQuestPath(path,selected,goal)
    return ordinary(path) and type(path)=="table" and not path.roadAware and not path.caveStaging
        and not path.nearbyApproach and not path.observedApproach and not path.verifiedTurnInApproach
        and not path.gromgolApproach and not path.freewindApproach and not path.signedAlternative
        and not path.measuredFloorOrigin and not path.surveyedNarrowOrigin and not path.questSurveyPhase
        and ordinary(selected) and type(selected)=="table" and finite(selected.map) and selected.map==goal.map
        and frac(selected.x,selected.y) and selected.x==goal.x and selected.y==goal.y
end

-- A taxi receipt does not own a placement. Both providers must
-- positively remain free of a competing pin for a native quest wake.
local function selectedTaxiNoPin(t)
    local m=t.maps
    if not (rawequal(m.GetUserWaypoint,t.nativeRead) and rawequal(m.HasUserWaypoint,t.nativeHas)
        and type(t.nativeRead)=="function" and call(t.nativeHas)==false
        and rawequal(OpenMap,t.openAddon) and rawequal(OpenMapAPI,t.openAPI)) then return false end
    local ok,raw=pcall(t.nativeRead)
    if not ok or not ordinary(raw) or raw~=nil then return false end
    if not t.openAddon then return t.openAPI==nil end
    if not (rawequal(t.openAddon.GetModule,t.openResolve)
        and rawequal(call(t.openResolve,t.openAddon,"worldmap",true),t.openModule)
        and rawequal(t.openModule.WaypointPoint,t.openRead) and type(t.openRead)=="function") then return false end
    local good,m,x,y,owns=pcall(t.openRead)
    return good and ordinary(m) and m==nil and ordinary(x) and x==nil and ordinary(y) and y==nil
        and ordinary(owns) and (owns==nil or owns==false)
        and rawequal(OpenMap,t.openAddon) and rawequal(OpenMapAPI,t.openAPI)
        and rawequal(t.openModule.WaypointPoint,t.openRead)
end

local function selectedTaxiEpoch(t)
    if not t.lateEpoch or not rawequal(t.pinEpoch,AT.GetSignedOverviewPinEpoch) then return false end
    local owner,epoch=call(t.pinEpoch)
    return ordinary(owner) and rawequal(owner,t.pinOwner) and finite(epoch) and epoch==t.lateEpoch
end

-- Remember a positively shielded quest leg on its actual outdoor chart.
-- Selected work needs either a witnessed taxi phase or a new native
-- endpoint for the same already painted, nonautomatic quest.
local function exteriorScope(t,indoor,onTaxi,loadingTaxi)
    if (loadingTaxi or t.lateGoal) and not selectedTaxiEpoch(t) then return false end
    if (t.taxi or t.advance) and not rawequal(t.taxiReader,UnitOnTaxi) then return false end
    if t.advance then
        local pinOwner,epoch=call(t.pinEpoch)
        if not rawequal(t.pinEpoch,AT.GetSignedOverviewPinEpoch) or not finite(epoch)
            or epoch~=t.epoch or t.selectedWatch and not (ordinary(pinOwner) and pinOwner==nil) then return false end
    end
    local maps,quest,stock,log=t.maps,t.quest,t.stock,t.log
    local q,source=call(AT.GetWalkingNavigationID)
    local _,build=call(GetBuildInfo)
    local mode=call(IsIndoors)
    local watched=t.advance and t.source=="watched"
    local selected=(t.taxi or t.advance) and t.source=="selected"
    local manual=selected or watched
    if not (rawequal(maps,C_Map) and rawequal(stock,C_SuperTrack) and rawequal(log,C_QuestLog)
        and rawequal(t.owner,AT.char) and rawequal(t.db,AT.db) and AT.db.enabled~=false
        and AT.db.autoFocus==(not manual)
        and AT.db.showQuestRoute~=false and ordinary(build) and build==t.build and ordinary(mode) and mode==indoor
        and finite(q) and q==quest and ordinary(source) and source==t.source
        and call(UnitFactionGroup,"player")==t.side and call(maps.IsCityMap,t.map)==false
        and rawequal(t.chart,maps.GetBestMapForUnit) and rawequal(t.position,maps.GetPlayerMapPosition)
        and rawequal(t.forward,maps.GetWorldPosFromMapPos) and rawequal(t.inverse,maps.GetMapPosFromWorldPos)
        and rawequal(t.body,UnitPosition) and rawequal(t.poi,log.GetQuestsOnMap)
        and rawequal(t.scoped,log.GetNextWaypointForMap) and rawequal(t.general,log.GetNextWaypoint)
        and rawequal(t.ready,log.ReadyForTurnIn) and rawequal(t.track,stock.GetSuperTrackedQuestID)) then return false end
    local map
    if loadingTaxi then
        local ok,raw=pcall(t.chart,"player")
        if not (t.taxi and t.source=="selected" and not t.advance and ok and ordinary(raw) and raw==nil) then return false end
        map=t.map
    else
        map=call(t.chart,"player")
        if not finite(map) or map~=t.map then return false end
    end
    local info=call(maps.GetMapInfo,t.map)
    if not ordinary(info) or type(info)~="table" then return false end
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local id,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
    if not (finite(id) and id==map and finite(kind) and kind==zone and finite(parent) and parent==t.parent) then return false end
    local function off(fn,...)
        local v=call(fn,...);return ordinary(v) and v==false
    end
    local taxi=call(UnitOnTaxi,"player")
    if not (ordinary(taxi) and taxi==(onTaxi==true) and off(IsInInstance) and off(IsSwimming)
        and (onTaxi or off(IsFlying) and off(IsFalling))
        and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
        and off(InCombatLockdown)) then return false end
    local active,id,held,ready=call(stock.IsSuperTrackingQuest),call(t.track),
        call(log.IsOnQuest,quest),call(t.ready,quest)
    if not (ordinary(active) and ordinary(id) and ordinary(held) and held==true
        and ordinary(ready) and ready==(source=="nearby-turn-in")) then return false end
    if watched then
        if active~=false or id~=nil and id~=0 then return false end
        -- Readable absence of all tracking is rechecked by the exact
        -- watch witness below; a protected priority is not absence.
    else
        if active~=true or not finite(id) or id~=quest then return false end
        local types=Enum and Enum.SuperTrackingType
        if types and types.Quest~=nil then
            local best=call(stock.GetHighestPrioritySuperTrackingType)
            if not ordinary(best) or best~=types.Quest then return false end
        end
    end
    for _,name in ipairs(coldTrackingConflicts) do
        local getter=rawget(stock,name)
        if not ordinary(getter) or type(getter)=="function" and not off(getter) then return false end
    end
    if manual then
        if not (rawequal(t.selectedReader,watched and AT.ReadNativeWatchedAdvanceObjective or AT.ReadSelectedTaxiObjective)
            and rawequal(t.selectedScope,watched and AT.CaptureOpenMapNativeWatchedScope or AT.CaptureOpenMapNativeSelectedScope)
            and selectedTaxiNoPin(t)) then return false end
        local scope=call(t.selectedScope,quest,loadingTaxi)
        return type(scope)=="function" and call(scope)==true and selectedTaxiNoPin(t)
            and (not (loadingTaxi or t.lateGoal) or selectedTaxiEpoch(t))
    end
    return true
end

local function notePausedAutomaticRoute(quest,source,map,prior,onTaxi,advance)
    local maps,stock,log=C_Map,C_SuperTrack,C_QuestLog
    local now=call(GetTime)
    -- The renderer already saw this exact raw chart and paused phase.
    -- Updating that observation doesn't rescan the stock owner or POIs.
    if prior and prior.taxi==(onTaxi==true) and prior.quest==quest and prior.source==source and prior.map==map
        and prior.maps==maps and prior.stock==stock and prior.log==log
        and prior.owner==AT.char and prior.db==AT.db and finite(now) and now>=prior.at then
        prior.at=now
        return prior
    end
    if not (AT.char and (source=="nearby" or source=="nearby-turn-in" or (onTaxi or advance) and source=="selected"
        or advance and source=="watched")
        and ordinary(maps) and type(maps)=="table" and ordinary(stock) and type(stock)=="table"
        and ordinary(log) and type(log)=="table") then return end
    local side=call(UnitFactionGroup,"player")
    local _,build=call(GetBuildInfo)
    local info=finite(map) and call(maps.GetMapInfo,map)
    local parent=ordinary(info) and type(info)=="table" and rawget(info,"parentMapID")
    if not (finite(now) and ordinary(build) and (build=="71139" or build=="71309" or build=="71346")
        and finite(parent) and (parent==1414 or parent==1415)
        and ordinary(side) and (side=="Alliance" or side=="Horde")) then return end
    local t={quest=quest,source=source,map=map,maps=maps,stock=stock,log=log,side=side,at=now,taxi=onTaxi==true,
        taxiReader=(onTaxi or advance) and UnitOnTaxi or nil,advance=advance,
        owner=AT.char,db=AT.db,build=build,parent=parent,chart=maps.GetBestMapForUnit,position=maps.GetPlayerMapPosition,
        forward=maps.GetWorldPosFromMapPos,inverse=maps.GetMapPosFromWorldPos,body=UnitPosition,
        poi=log.GetQuestsOnMap,scoped=log.GetNextWaypointForMap,general=log.GetNextWaypoint,
        ready=log.ReadyForTurnIn,track=stock.GetSuperTrackedQuestID}
    if advance then
        t.pinEpoch=AT.GetSignedOverviewPinEpoch
        local _,epoch=call(t.pinEpoch)
        if not finite(epoch) then return end
        t.epoch=epoch
    end
    if source=="selected" or source=="watched" then
        local watched=source=="watched"
        t.selectedScope=watched and AT.CaptureOpenMapNativeWatchedScope or AT.CaptureOpenMapNativeSelectedScope
        t.selectedReader=watched and AT.ReadNativeWatchedAdvanceObjective or AT.ReadSelectedTaxiObjective
        if onTaxi and source=="selected" then
            t.loadingReader=AT.ReadLoadingSelectedTaxiObjective
            t.pinEpoch=AT.GetSignedOverviewPinEpoch
            local owner,epoch=call(t.pinEpoch)
            if ordinary(owner) and finite(epoch) then t.pinOwner,t.lateEpoch=owner,epoch end
        end
        t.nativeRead,t.nativeHas=maps.GetUserWaypoint,maps.HasUserWaypoint
        t.openAddon,t.openAPI=OpenMap,OpenMapAPI
        if not ordinary(t.openAddon) or not ordinary(t.openAPI) then return end
        if t.openAddon~=nil or t.openAPI~=nil then
            local addon,api=t.openAddon,t.openAPI
            if not (type(addon)=="table" and type(api)=="table" and ordinary(api.major) and api.major==1
                and finite(api.version) and api.version>=7 and ordinary(addon.GetModule)
                and type(addon.GetModule)=="function") then return end
            t.openResolve=addon.GetModule
            t.openModule=call(t.openResolve,addon,"worldmap",true)
            if not ordinary(t.openModule) or type(t.openModule)~="table" then return end
            t.openRead=t.openModule.WaypointPoint
            if not ordinary(t.openRead) or type(t.openRead)~="function" then return end
        end
    end
    if exteriorScope(t,not onTaxi and not advance,onTaxi) then return t end
end


local function manualTaxiPhase(t,onTaxi,inside,awaitChart,seated)
    local m=t.maps
    if t.indoor and not rawequal(t.indoorReader,IsIndoors) then return false end
    if t.seatReader and not (rawequal(t.seatReader,UnitInVehicle) and ordinary(t.seatChart)
        and type(t.seatChart)=="function" and rawequal(t.seatChart,m.GetMapInfoAtPosition)) then return false end
    if t.sameTaxiChart and not (ordinary(t.taxiChartHit) and type(t.taxiChartHit)=="function"
        and rawequal(t.taxiChartHit,m.GetMapInfoAtPosition)) then return false end
    local function indoorMatches()
        local value=call(IsIndoors)
        return ordinary(value) and value==(inside==true)
    end
    local function off(fn,...)
        local value=call(fn,...)
        return ordinary(value) and value==false
    end
    if not (rawequal(m,C_Map) and rawequal(AT.char,t.char) and rawequal(AT.db,t.db)
        and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and rawequal(m.GetBestMapForUnit,t.best) and rawequal(m.GetMapInfo,t.info)
        and rawequal(m.GetPlayerMapPosition,t.position) and rawequal(m.GetWorldPosFromMapPos,t.forward)
        and rawequal(m.GetMapPosFromWorldPos,t.inverse) and rawequal(m.IsCityMap,t.city)
        and rawequal(UnitPosition,t.body) and rawequal(UnitOnTaxi,t.taxi)
        and rawequal(AT.GetManualTaxiWalkingPin,t.pin) and rawequal(CreateVector2D,t.vector)
        and rawequal(AT.IsRecoveredWaypointOriginGround,t.ground)
        and rawequal(AT.IsBundledColdOutdoorPin,t.endpoint)) then return false end
    local _,build=call(GetBuildInfo)
    local side,taxi=call(UnitFactionGroup,"player"),call(t.taxi,"player")
    local seat=call(UnitInVehicle,"player")
    if not (ordinary(side) and side==t.side and ordinary(build) and build==t.build
        and ordinary(taxi) and taxi==onTaxi and indoorMatches()
        and off(IsInInstance) and off(IsSwimming)
        and ordinary(seat) and seat==(seated==true) and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
        and (onTaxi or off(IsFlying) and off(IsFalling))) then return false end
    if awaitChart then
        local ok,chart=pcall(t.best,"player")
        return ok and ordinary(chart) and chart==nil
    end
    if call(t.best,"player")~=t.map or not off(t.city,t.map) then return false end
    local row=call(t.info,t.map)
    if not ordinary(row) or type(row)~="table" then return false end
    local id,kind,parent=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    return finite(id) and id==t.map and finite(kind) and kind==zone and finite(parent)
        and parent==(t.world==0 and 1415 or 1414)
end

local function sameTaxiPin(t,pin,owner,epoch)
    return pin and t.goal.map==pin.map and t.goal.x==pin.x and t.goal.y==pin.y
        and rawequal(t.owner,owner) and finite(epoch) and t.epoch==epoch
end

local function manualPinProviderCurrent(t)
    local api,addon=t.openAPI,t.openAddon
    if not (rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)) then return false end
    if addon==nil then return api==nil and t.pinKind=="native" end
    if not (rawequal(addon.GetModule,t.openResolve) and finite(api.version) and api.version>=7
        and ordinary(api.major) and api.major==1 and rawequal(call(t.openResolve,addon,"worldmap",true),t.openModule)
        and rawequal(t.openModule.WaypointPoint,t.openRead)) then return false end
    local ok,m,x,y,owned=pcall(t.openRead)
    local matches
    if t.pinKind=="native" then
        matches=call(AT.IsNoncompetingOpenMapNativePin,ok,m,x,y,owned,t.goal)==true
    else
        matches=ok and ordinary(owned) and owned==true and finite(m) and m==t.goal.map
            and frac(x,y) and x==t.goal.x and y==t.goal.y
    end
    return matches and rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
        and rawequal(t.openModule.WaypointPoint,t.openRead)
end

local function captureManualPinProvider(t,kind)
    if kind~="native" and kind~="openmap" then return false end
    local api,addon=OpenMapAPI,OpenMap
    t.openAPI,t.openAddon,t.pinKind=api,addon,kind
    if not ordinary(api) or not ordinary(addon) then return false end
    if api==nil and addon==nil then return manualPinProviderCurrent(t) end
    if type(api)~="table" or type(addon)~="table" or not ordinary(addon.GetModule)
        or type(addon.GetModule)~="function" then return false end
    local module=call(addon.GetModule,addon,"worldmap",true)
    if not ordinary(module) or type(module)~="table" or not ordinary(module.WaypointPoint)
        or type(module.WaypointPoint)~="function" then return false end
    t.openResolve,t.openModule,t.openRead=addon.GetModule,module,module.WaypointPoint
    return manualPinProviderCurrent(t)
end

local function notePausedManualPin(map,prior,inside,seated)
    local m,now=C_Map,call(GetTime)
    inside=inside==true
    if prior and (prior.seatReader~=nil)==(seated==true) and prior.indoor==inside
        and (not seated or rawequal(prior.seatReader,UnitInVehicle))
        and prior.map==map and rawequal(prior.maps,m)
        and rawequal(prior.char,AT.char) and rawequal(prior.db,AT.db)
        and rawequal(prior.taxi,UnitOnTaxi) and finite(now) and now>=prior.at then
        -- draw has freshly observed the blocking phase and raw chart.
        -- Full owner, phase, floor and pose are checked on the exit signal.
        prior.at=now
        return prior
    end
    local side=call(UnitFactionGroup,"player")
    local _,build=call(GetBuildInfo)
    if not (AT.char and ordinary(m) and type(m)=="table" and finite(now)
        and ordinary(build) and (build=="71139" or build=="71309" or build=="71346")
        and ordinary(side) and (side=="Alliance" or side=="Horde")) then return end
    local row=call(m.GetMapInfo,map)
    local parent=ordinary(row) and type(row)=="table" and rawget(row,"parentMapID")
    if not finite(parent) or parent~=1414 and parent~=1415 then return end
    local ok,pin,owner,epoch,kind=pcall(AT.GetManualTaxiWalkingPin,map)
    if not ok then return end
    if not pin or inside and pin.map~=map then return end
    local t={map=map,world=parent==1415 and 0 or 1,goal=pin,owner=owner,epoch=epoch,at=now,
        indoor=inside,indoorReader=inside and IsIndoors or nil,
        taxiChartHit=not inside and not seated and m.GetMapInfoAtPosition or nil,
        seatReader=seated and UnitInVehicle or nil,seatChart=seated and m.GetMapInfoAtPosition or nil,
        seatAtlas=seated and AT.NQTDB or nil,
        char=AT.char,db=AT.db,side=side,build=build,maps=m,pin=AT.GetManualTaxiWalkingPin,
        best=m.GetBestMapForUnit,info=m.GetMapInfo,position=m.GetPlayerMapPosition,forward=m.GetWorldPosFromMapPos,
        inverse=m.GetMapPosFromWorldPos,city=m.IsCityMap,body=UnitPosition,taxi=UnitOnTaxi,vector=CreateVector2D,
        ground=AT.IsRecoveredWaypointOriginGround,endpoint=AT.IsBundledColdOutdoorPin}
    local capturedProvider=captureManualPinProvider(t,kind)
    t.taxiPinProvider=not inside and capturedProvider or nil
    if t.taxiPinProvider and kind=="native" and not seated and pin.map==map
        and ordinary(OpenMapAPI) and OpenMapAPI==nil and ordinary(OpenMap) and OpenMap==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil then
        local stock=WorldMapFrame
        local shown=stock and stock.IsVisible
        if ordinary(stock) and stock and call(shown,stock)==true then
            t.signedTaxiWitness,t.signedTaxiAtlas=AT.CanResumeLiteralNativeTaxiPin,AT.NQTDB
            t.signedTaxiStock,t.signedTaxiShown=stock,shown
        end
    end
    if (not (inside or seated) or capturedProvider)
        and manualTaxiPhase(t,not (inside or seated),inside,false,seated) and sameTaxiPin(t,call(t.pin,map))
        and (not seated or manualTaxiPhase(t,false,false,false,true) and manualPinProviderCurrent(t)) then return t end
end

-- The control signal is not position, a flight ID, or arrival. Only the
-- current ordinary dry position under this same exact pin can wake a walk.
local function manualTaxiPose(t,initial,noteMissingPosition)
    local now=call(GetTime)
    if not finite(now) or now<t.at or now-t.at>.8 or not manualTaxiPhase(t,false)
        or (t.indoor or t.changedTaxiChart or t.seatReader or t.sameTaxiChart) and not manualPinProviderCurrent(t) then return end
    local nav,source=call(AT.GetWalkingNavigationID)
    if not finite(nav) or nav~=-1 or not ordinary(source) or source~="waypoint" then return end
    local function xy(v)
        if ordinary(v) and v then return call(padOpenWake.readXY,v) end
    end
    local function nativePosition()
        local ok,v=pcall(t.position,t.map,"player")
        if not ok or not ordinary(v) then return end
        local a,b=xy(v)
        local blank=v==nil or finite(a) and finite(b) and a==0 and b==0
        return a,b,blank,v==nil
    end
    local dx,dy,blank,missing=nativePosition()
    -- An actual, already observed seat exit may use the current native
    -- body + exact inverse below while JUST its stock vector is blank.
    -- Taxi, loading, ordinary samples and contradictory vectors do not.
    local seatInverse=t.seatReader and t.goal.map==t.map and blank==true or nil
    if seatInverse then
        if not t.seatAtlas or not rawequal(t.seatAtlas,AT.NQTDB) then return end
    elseif not frac(dx,dy) or dx==0 and dy==0 then
        -- An isolated off-taxi signal can arrive before the stock player
        -- vector on a known destination chart. Keep authority, not a pose.
        if noteMissingPosition and missing and t.changedTaxiChart and t.goal.map==t.map
            and sameTaxiPin(t,call(t.pin,t.map)) and manualPinProviderCurrent(t)
            and manualTaxiPhase(t,false) then return nil,true end
        return
    end
    local ok,x,y,z,w=pcall(t.body,"player")
    if not (ok and finite(x) and finite(y) and finite(z) and finite(w) and w==t.world
        and (x~=0 or y~=0)) then return end
    if not initial then
        if t.seatInverse~=seatInverse or not seatInverse and (dx~=t.x or dy~=t.y)
            or (x-t.wx)^2+(y-t.wy)^2>.10^2 or math.abs(z-t.z)>.2 then return end
    end
    if not seatInverse then
        local actual,p=call(t.forward,t.map,call(t.vector,dx,dy))
        local u,v=xy(p)
        if not (finite(actual) and actual==w and finite(u) and finite(v)
            and (u-x)^2+(v-y)^2<=.10^2) then return end
    end
    local id,q=call(t.inverse,w,call(t.vector,x,y),t.map)
    local qx,qy=xy(q)
    if not finite(id) or id~=t.map or not frac(qx,qy) or qx==0 and qy==0 then return end
    if seatInverse then
        if not initial and (qx~=t.x or qy~=t.y) then return end
        dx,dy=qx,qy
    end
    local back,r=call(t.forward,id,q)
    local bx,by=xy(r)
    if not (finite(back) and back==w and finite(bx) and finite(by)
        and (bx-x)^2+(by-y)^2<=.10^2) then return end
    local point={map=t.map,x=dx,y=dy}
    local dry=call(t.ground,point,w,x,y,z)
    local signedTaxi
    local function signedScope()
        return initial and t.sameTaxiChart and t.signedTaxiControl and t.pinKind=="native" and t.goal.map==t.map
            and t.signedTaxiAtlas and rawequal(t.signedTaxiAtlas,AT.NQTDB)
            and type(t.signedTaxiWitness)=="function" and rawequal(t.signedTaxiWitness,AT.CanResumeLiteralNativeTaxiPin)
            and rawequal(t.signedTaxiStock,WorldMapFrame)
            and rawequal(t.signedTaxiShown,t.signedTaxiStock.IsVisible)
            and call(t.signedTaxiShown,t.signedTaxiStock)==true
            and ordinary(OpenMapAPI) and OpenMapAPI==nil and ordinary(OpenMap) and OpenMap==nil
            and ordinary(MapWiseAPI) and MapWiseAPI==nil and manualPinProviderCurrent(t)
    end
    if dry~=true then
        if dry~=false or not signedScope() or call(t.signedTaxiWitness,point,t.goal)~=true then return end
        signedTaxi=true
    end
    if t.seatReader or t.sameTaxiChart then
        -- A rectangle can overlap a different player chart. Confirm the
        -- typed chart at the exact body, not the old in-flight chart.
        local parent=w==0 and 1415 or 1414
        local root=call(t.info,parent)
        local kinds=Enum and Enum.UIMapType
        local function typed(row,id,kind,up)
            if not (ordinary(row) and type(row)=="table") then return false end
            local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
            return finite(a) and a==id and finite(b) and b==kind and finite(c) and c==up
        end
        if not typed(root,parent,kinds and kinds.Continent or 2,947) then return end
        local id,v=call(t.inverse,w,call(t.vector,x,y),parent)
        local u,k=xy(v)
        if not (finite(id) and id==parent and frac(u,k) and (u~=0 or k~=0)) then return end
        local W,P=call(t.forward,parent,v)
        local X,Y=xy(P)
        if not (finite(W) and W==w and finite(X) and finite(Y)
            and (X-x)^2+(Y-y)^2<=.10^2) then return end
        local hit=call(t.sameTaxiChart and t.taxiChartHit or t.seatChart,parent,u,k)
        if not typed(hit,t.map,kinds and kinds.Zone or 3,parent) then return end
    end
    if initial or t.goal.map~=t.map then
        local goal=t.goal
        local targetWorld,s=call(t.forward,goal.map,call(t.vector,goal.x,goal.y))
        local gx,gy=xy(s)
        if not (finite(targetWorld) and targetWorld==w and finite(gx) and finite(gy)
            and (gx-x)^2+(gy-y)^2>12^2 and (signedTaxi or call(t.endpoint,goal,w)==true)) then return end
        if goal.map~=t.map then
            -- At a cross-chart handoff the native goal must independently
            -- round-trip on its OWN map. This is not evidence of a taxi
            -- destination or authority to build a same-world shortcut.
            local gid,v=call(t.inverse,w,call(t.vector,gx,gy),goal.map)
            local gu,gv=xy(v)
            if not (finite(gid) and gid==goal.map and frac(gu,gv)
                and math.abs(gu-goal.x)<=1e-6 and math.abs(gv-goal.y)<=1e-6) then return end
            local gw,b=call(t.forward,gid,v)
            local X,Y=xy(b)
            if not (finite(gw) and gw==w and finite(X) and finite(Y)
                and (X-gx)^2+(Y-gy)^2<=.10^2) then return end
        end
    end
    if not sameTaxiPin(t,call(t.pin,t.map)) or not manualTaxiPhase(t,false) then return end
    -- Reject a phase/position swap from the last native owner observation.
    if t.indoor or t.changedTaxiChart or t.seatReader or t.sameTaxiChart then
        if not manualPinProviderCurrent(t) then return end
        local outside=call(t.indoor and t.indoorReader or IsIndoors)
        if not ordinary(outside) or outside~=false then return end
    end
    local fresh,a,b,c,world=pcall(t.body,"player")
    local stillOff,raw=call(t.taxi,"player"),call(t.best,"player")
    if not (fresh and finite(a) and finite(b) and finite(c) and finite(world) and world==w
        and (a-x)^2+(b-y)^2<=.10^2 and math.abs(c-z)<=.2 and
        rawequal(UnitPosition,t.body) and rawequal(AT.char,t.char) and rawequal(AT.db,t.db)
        and ordinary(stillOff) and stillOff==false and finite(raw) and raw==t.map) then return end
    if t.seatReader or t.sameTaxiChart then
        local finalTime=call(GetTime)
        if not (finite(finalTime) and finalTime>=now and finalTime-t.at<=.8
            and manualTaxiPhase(t,false)) then return end
    end
    if seatInverse then
        local _,_,stillBlank=nativePosition()
        if stillBlank~=true or not manualPinProviderCurrent(t) or not manualTaxiPhase(t,false)
            or not rawequal(t.seatAtlas,AT.NQTDB) then return end
        local ok,X,Y,Z,W=pcall(t.body,"player")
        if not (ok and finite(X) and finite(Y) and finite(Z) and finite(W) and W==w
            and (X-x)^2+(Y-y)^2<=.10^2 and math.abs(Z-z)<=.2 and manualTaxiPhase(t,false)) then return end
    end
    if signedTaxi and (not signedScope() or not sameTaxiPin(t,call(t.pin,t.map)) or not manualTaxiPhase(t,false)) then return end
    if initial then
        t.x,t.y,t.wx,t.wy,t.z,t.seatInverse=dx,dy,x,y,z,seatInverse
        t.signedRefreshOnly=signedTaxi
    end
    return true
end

-- When the raw zone settles after the last in-flight poll, use the
-- already-owned receipt only to try the ordinary solver from a new,
-- independently verified ground pose. The receipt's world and pin do
-- not change, and the captured chart never supplies new coordinates.
local function currentManualTaxiGround(t,isolatedReturn,taggedMap)
    local map=call(t.best,"player")
    if not finite(map) or map<=0 or map%1~=0 or taggedMap and map~=taggedMap then return end
    if map==t.map then
        -- A taxi may already report this chart before controls return.
        -- The ordinary signed solver can end at the pin's cell center;
        -- bind that first paint only to current dry chart and pin proof.
        if isolatedReturn and t.taxiPinProvider and t.goal.map==map
            and ordinary(t.taxiChartHit) and type(t.taxiChartHit)=="function"
            and not (t.indoor or t.seatReader) then
            local ground={}
            for k,v in pairs(t) do ground[k]=v end
            ground.sameTaxiChart=true
            if manualTaxiPose(ground,true) then return ground end
        end
        if manualTaxiPose(t,true) then return t end
        return
    end
    local now=call(GetTime)
    if not finite(now) or now<t.at or now-t.at>.8 then return end
    local ground={}
    for k,v in pairs(t) do ground[k]=v end
    ground.map=map
    -- The extra terminal-cell paint is only for a changed chart with
    -- the same uncontested provider observed in flight, not a new owner.
    if t.taxiPinProvider and manualPinProviderCurrent(t) then ground.changedTaxiChart=true end
    -- Existing exact-terminal continuation retains its normal path.
    local ready,waiting=manualTaxiPose(ground,true,isolatedReturn)
    if ready then return ground end
    if waiting then return nil,map end
end

-- A serviced control event may precede the first readable exterior
-- chart. Preserve its original, short-lived authority, never its pose.
-- A secret, zero, contradictory or errored chart is not a loading nil.
local function awaitingManualTaxiChart(t)
    local now=call(GetTime)
    local nav,source=call(AT.GetWalkingNavigationID)
    return finite(now) and now>=t.at and now-t.at<=.8 and t.taxiPinProvider
        and finite(nav) and nav==-1 and ordinary(source) and source=="waypoint"
        and manualTaxiPhase(t,false,false,true) and manualPinProviderCurrent(t)
        and sameTaxiPin(t,call(t.pin,t.map)) and manualTaxiPhase(t,false,false,true)
end

local function setTaxiRouteReceipts(a,b)
    taxiAuto,taxiManual=a,b
    local active=a~=nil or b~=nil
    if observer and active~=watchingTaxiReturn then
        watchingTaxiReturn=active
        if active then call(observer.RegisterEvent,observer,"PLAYER_CONTROL_GAINED")
        else call(observer.UnregisterEvent,observer,"PLAYER_CONTROL_GAINED") end
    end
end

-- Only a remembered manual pin on the same raw chart sponsors an
-- interior-to-ground wake. Do not subscribe for unrelated zone changes.
local function setIndoorPinReceipt(t)
    indoorManual=t
    local active=t~=nil
    if observer and active~=watchingIndoorPin then
        watchingIndoorPin=active
        if active then call(observer.RegisterEvent,observer,"ZONE_CHANGED_INDOORS")
        else call(observer.UnregisterEvent,observer,"ZONE_CHANGED_INDOORS") end
    end
end

-- An actual positive vehicle seat may suppress an existing manual route.
-- Its native exit event requests a fresh ground check, not a vessel or
-- an arrival coordinate. No watch or poll is added outside that receipt.
local function setVehiclePinReceipt(t)
    vehicleManual=t
    local active=t~=nil
    if observer and active~=watchingVehicleExit then
        watchingVehicleExit=active
        if active then
            call(observer.RegisterEvent,observer,"UNIT_EXITED_VEHICLE")
            call(observer.RegisterEvent,observer,"UNIT_ENTERED_VEHICLE")
        else
            call(observer.UnregisterEvent,observer,"UNIT_EXITED_VEHICLE")
            call(observer.UnregisterEvent,observer,"UNIT_ENTERED_VEHICLE")
        end
    end
end

local function exteriorProof(t,poseOnly)
    local now=call(GetTime)
    if not finite(now) or now<t.at or now-t.at>.8 or not exteriorScope(t,false) then return end
    local x,y=call(function()
        local p=t.position(t.map,"player")
        if ordinary(p) and p then return p:GetXY() end
    end)
    if not frac(x,y) or x==0 and y==0 then return end
    local w,p=call(t.forward,t.map,call(CreateVector2D,x,y))
    local wx,wy=call(padOpenWake.readXY,p)
    local ok,bx,by,z,world=pcall(t.body,"player")
    if not (ok and finite(bx) and finite(by) and finite(z) and finite(world) and world==(t.parent==1415 and 0 or 1)
        and finite(w) and w==world and finite(wx) and finite(wy) and (wx-bx)^2+(wy-by)^2<=.5^2) then return end
    local map,mapped=call(t.inverse,world,call(CreateVector2D,bx,by),t.map)
    local u,v=call(padOpenWake.readXY,mapped)
    if not (finite(map) and map==t.map and frac(u,v) and (u~=0 or v~=0)) then return end
    local back,projected=call(t.forward,t.map,mapped)
    local qx,qy=call(padOpenWake.readXY,projected)
    if not (finite(back) and back==world and finite(qx) and finite(qy) and (qx-bx)^2+(qy-by)^2<=.1^2
        and call(AT.IsRecoveredWaypointOriginGround,{map=t.map,x=x,y=y},world,bx,by,z)==true) then return end
    if t.crossChart and not t.crossChart(bx,by,world) then return end
    if t.markerChart and not t.markerChart(bx,by,world) then return end
    local saved=t.markerPose
    if saved and (x~=saved.x or y~=saved.y or world~=saved.world
        or (bx-saved.wx)^2+(by-saved.wy)^2>.10^2 or math.abs(z-saved.z)>.20) then return end
    if poseOnly then
        local ok,X,Y,Z,W=pcall(t.body,"player")
        if ok and finite(X) and finite(Y) and finite(Z) and finite(W) and W==world
            and (X-bx)^2+(Y-by)^2<=.03^2 and math.abs(Z-z)<=.20 and exteriorScope(t,false) then
            return {x=x,y=y,wx=bx,wy=by,z=z,world=world}
        end
        return
    end
    local manual=(t.taxi or t.advance) and t.source=="selected" or t.advance and t.source=="watched"
    local goal=call(manual and t.selectedReader or AT.ReadAutomaticExteriorPoint,t.quest,t.map,t.source)
    if manual then
        if not (ordinary(goal) and type(goal)=="table" and goal.map==t.map
            and frac(goal.x,goal.y) and (goal.x~=0 or goal.y~=0)) then return end
        local area,vec=call(t.forward,t.map,call(CreateVector2D,goal.x,goal.y))
        local gx,gy=call(padOpenWake.readXY,vec)
        if not (finite(area) and area==world and finite(gx) and finite(gy)
            and (gx-bx)^2+(gy-by)^2>20^2) then return end
        local id,pos=call(t.inverse,world,vec,t.map)
        local a,b=call(padOpenWake.readXY,pos)
        if not (finite(id) and id==t.map and frac(a,b)
            and math.abs(a-goal.x)<=1e-7 and math.abs(b-goal.y)<=1e-7) then return end
        local ok,X,Y,Z,W=pcall(t.body,"player")
        if not (ok and finite(X) and finite(Y) and finite(Z) and finite(W) and W==world
            and (X-bx)^2+(Y-by)^2<=.03^2 and math.abs(Z-z)<=.20) then return end
    end
    local last=t.goal
    local late=t.lateGoal
    if t.stockSwitch then
        local owner,epoch=call(t.pinEpoch)
        if x~=t.switchX or y~=t.switchY or not ordinary(owner) or not rawequal(t.pinOwner,owner)
            or not finite(epoch) or epoch~=t.epoch then return end
    end
    if not (goal and (not late or goal.map==late.map and goal.x==late.x and goal.y==late.y)
        and (not last or goal.x==last.x and goal.y==last.y) and
        call(AT.IsBundledColdOutdoorPin,goal,world)==true and exteriorScope(t,false)) then return end
    t.goal=goal
    return goal,x,y
end

local function awaitingSelectedTaxiChart(t)
    local now=call(GetTime)
    if not (finite(now) and now>=t.at and now-t.at<=.8 and type(t.loadingReader)=="function"
        and rawequal(t.loadingReader,AT.ReadLoadingSelectedTaxiObjective) and exteriorScope(t,false,false,true)) then return end
    local g=call(t.loadingReader,t.quest)
    local row=ordinary(g) and type(g)=="table" and finite(g.map) and call(t.maps.GetMapInfo,g.map)
    if not ordinary(row) or type(row)~="table" then return end
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local id,kind,parent=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
    if not (g.map~=t.map and frac(g.x,g.y) and finite(id) and id==g.map and finite(kind) and kind==zone
        and finite(parent) and parent==t.parent
        and call(t.maps.IsCityMap,g.map)==false
        and call(AT.IsBundledColdOutdoorPin,g,t.parent==1415 and 0 or 1)==true
        and rawequal(t.loadingReader,AT.ReadLoadingSelectedTaxiObjective) and exteriorScope(t,false,false,true)) then return end
    return {taxi=t,goal={map=g.map,x=g.x,y=g.y}}
end

-- The chart and footing can already be settled while Blizzard still
-- supplies no objective. Keep only this exact, previously committed
-- goal across one native marker notification, never a boarded ride.
local function awaitingSelectedTaxiMarker(t)
    local goal=t.markerGoal
    local m=t.maps
    local map=call(t.chart,"player")
    if not (goal and finite(map) and map==goal.map and selectedTaxiEpoch(t)) then return end
    local g={}
    for k,v in pairs(t) do g[k]=v end
    g.map,g.lateGoal=map,goal
    if not exteriorScope(g,false) then return end
    local a,x,y=pcall(t.scoped,t.quest,map)
    local b,n,u,v=pcall(t.general,t.quest)
    if not (a and b and ordinary(x) and x==nil and ordinary(y) and y==nil
        and ordinary(n) and n==nil and ordinary(u) and u==nil and ordinary(v) and v==nil) then return end
    local rows=call(t.poi,map)
    if not ordinary(rows) or type(rows)~="table" or #rows>256 then return end
    for _,p in ipairs(rows) do
        if not ordinary(p) or type(p)~="table" then return end
        local q=rawget(p,"questID")
        if not finite(q) or q==t.quest then return end
    end
    local info,hit,vector,ground=m.GetMapInfo,m.GetMapInfoAtPosition,CreateVector2D,AT.IsRecoveredWaypointOriginGround
    if not (ordinary(info) and type(info)=="function" and ordinary(hit) and type(hit)=="function"
        and ordinary(vector) and type(vector)=="function" and ordinary(ground) and type(ground)=="function") then return end
    local parent=t.parent
    local kinds=Enum and Enum.UIMapType
    local zone,continent=kinds and kinds.Zone or 3,kinds and kinds.Continent or 2
    local function typed(row,id,kind,up)
        if not ordinary(row) or type(row)~="table" then return false end
        local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
        return finite(a) and a==id and finite(b) and b==kind and finite(c) and c==up
    end
    g.markerChart=function(x,y,w)
        local function readers()
            return rawequal(m,C_Map) and rawequal(m.GetMapInfo,info) and rawequal(m.GetMapInfoAtPosition,hit)
                and rawequal(vector,CreateVector2D) and rawequal(ground,AT.IsRecoveredWaypointOriginGround)
        end
        if not readers() or not typed(call(info,parent),parent,continent,947) then return false end
        local id,v=call(t.inverse,w,call(vector,x,y),parent)
        local a,b=call(padOpenWake.readXY,v)
        if not (finite(id) and id==parent and frac(a,b) and (a~=0 or b~=0)) then return false end
        local W,p=call(t.forward,parent,v)
        local X,Y=call(padOpenWake.readXY,p)
        return finite(W) and W==w and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=.10^2
            and typed(call(hit,parent,a,b),map,zone,parent) and readers()
    end
    local pose=exteriorProof(g,true)
    if not pose or call(AT.IsBundledColdOutdoorPin,goal,pose.world)~=true then return end
    g.markerPose=pose
    return {taxi=g,goal=goal,marker=true}
end

local function currentSelectedTaxiGround(t,expected,lateGoal)
    local map=call(t.chart,"player")
    if not finite(map) or map<=0 or map%1~=0 or expected and map~=expected then return end
    local current={}
    for k,v in pairs(t) do current[k]=v end
    -- No previous player position is carried. exteriorProof keeps the
    -- original parent world and proves the actual now-dry outdoor chart.
    current.map=map
    current.lateGoal=lateGoal
    if exteriorProof(current) then return current end
end

local function selectedQuestSwitch(cross)
    local old=painted
    local snap=old and old.snapshot
    local prior=snap and snap.selected
    local now=call(GetTime)
    if not (old and snap and old.status=="routed" and routeStatus=="routed"
        and selectionSource=="selected" and not (scopeTurnIn or scopeGuide or scopeWaypoint or exteriorWake)
        and finite(statusQuest) and snap.quest==statusQuest and statusQuest==scopeQuest
        and rawequal(mapRoute,snap) and sameColdQuestPath(snap.path,prior,prior) and prior.map==old.map
        and not (snap.path.verifiedDryFeeder or snap.path.durotarFloorArc or snap.path.teldrassilFloorArc)
        and finite(now) and finite(old.at) and now>=old.at and now-old.at<=.8) then return end
    local map=call(C_Map and C_Map.GetBestMapForUnit,"player")
    if not finite(map) then return end
    if not cross and map~=old.map then return nil,map end
    if cross and (
        not rawequal(cross.paint,old) or cross.from~=old.map or cross.to~=map or cross.from==map
        or not old.minimapData or old.minimapData.rawPlayerChart~=old.map
        or old.minimapData.recoveredOrigin or old.coldGround or old.bodyX) then return end
    local quest,source=call(AT.GetWalkingNavigationID)
    if not (finite(quest) and quest>0 and quest~=snap.quest and ordinary(source) and source=="selected")
        or cross and quest~=cross.quest then return end
    local t=notePausedAutomaticRoute(quest,"selected",map,nil,false,true)
    if not (t and t.side==old.faction and rawequal(painted,old)) then return end
    local owner,epoch=call(t.pinEpoch)
    if not ordinary(owner) or not finite(epoch) or epoch~=t.epoch then return end
    if cross then
        if epoch~=cross.epoch or not rawequal(cross.owner,owner) or not rawequal(cross.epochReader,t.pinEpoch)
            or not rawequal(cross.maps,t.maps) or not rawequal(cross.char,t.owner) then return end
        local maps=t.maps
        local info,hit,vector=maps.GetMapInfo,maps.GetMapInfoAtPosition,CreateVector2D
        if not (ordinary(info) and type(info)=="function" and ordinary(hit) and type(hit)=="function"
            and ordinary(vector) and type(vector)=="function") then return end
        local kinds=Enum and Enum.UIMapType
        local zone,continent=kinds and kinds.Zone or 3,kinds and kinds.Continent or 2
        local parent=t.parent
        local function typed(row,id,kind,up)
            if not ordinary(row) or type(row)~="table" then return false end
            local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
            return finite(a) and a==id and finite(b) and b==kind and finite(c) and c==up
        end
        t.crossChart=function(x,y,w)
            if not (rawequal(info,maps.GetMapInfo) and rawequal(hit,maps.GetMapInfoAtPosition)
                and rawequal(vector,CreateVector2D) and w==(parent==1415 and 0 or 1)
                and typed(call(info,cross.from),cross.from,zone,parent)
                and typed(call(info,parent),parent,continent,947)) then return false end
            local id,v=call(t.inverse,w,call(vector,x,y),parent)
            local a,b=call(padOpenWake.readXY,v)
            if not (finite(id) and id==parent and frac(a,b) and (a~=0 or b~=0)) then return false end
            local world,p=call(t.forward,parent,v)
            local u,k=call(padOpenWake.readXY,p)
            return finite(world) and world==w and finite(u) and finite(k) and (u-x)^2+(k-y)^2<=.10^2
                and typed(call(hit,parent,a,b),t.map,zone,parent)
                and rawequal(info,maps.GetMapInfo) and rawequal(hit,maps.GetMapInfoAtPosition)
                and rawequal(vector,CreateVector2D)
        end
    end
    local point,x,y=exteriorProof(t)
    if not point or point.map~=map or not cross and point.x==prior.x and point.y==prior.y or not rawequal(painted,old) then return end
    t.stockSwitch,t.switchX,t.switchY,t.pinOwner=true,x,y,owner
    return {scope=t,old=old}
end

local function currentSelectedQuestSwitch(p)
    if not (p and rawequal(p.old,painted) and rawequal(p.old.snapshot,mapRoute)
        and selectionSource=="selected" and not exteriorWake and routeStatus=="routed"
        and p.old.snapshot.quest==scopeQuest and scopeQuest==statusQuest) then return end
    local t=p.scope
    if exteriorProof(t) then return t end
end

local function selectedEndpointAdvance(packet)
    local old=packet.paint
    local snapshot=old and old.snapshot
    local now=call(GetTime)
    if not (finite(packet.at) and finite(now) and now>=packet.at and now-packet.at<=.8) then return end
    local goal=snapshot and snapshot.selected
    local source=packet.source or "selected"
    if not (rawequal(painted,old) and rawequal(mapRoute,snapshot)
        and (source=="selected" or source=="watched") and routeStatus=="routed" and selectionSource==source
        and not (scopeTurnIn or scopeWaypoint or scopeGuide or exteriorWake)
        and finite(statusQuest) and statusQuest==scopeQuest and snapshot and snapshot.quest==statusQuest
        and sameColdQuestPath(snapshot.path,goal,goal) and goal.map==old.map) then return end
    local watch=packet.selectedWatch
    if watch and not (rawequal(watch.char,AT.char) and rawequal(watch.settings,AT.db)
        and rawequal(watch.maps,C_Map) and rawequal(watch.stock,C_SuperTrack) and rawequal(watch.log,C_QuestLog)
        and rawequal(watch.open,OpenMap) and rawequal(watch.api,OpenMapAPI)
        and rawequal(watch.reader,AT.GetSignedOverviewPinEpoch)) then return end
    -- Cheap negative preflight only; a changed scoped hint grants no
    -- authority without the complete paired marker and ground proof.
    local log=C_QuestLog
    local nx,ny=call(log and log.GetNextWaypointForMap,statusQuest,old.map)
    if not frac(nx,ny) or (nx==0 and ny==0)
        or math.abs(nx-goal.x)<=1e-6 and math.abs(ny-goal.y)<=1e-6 then return end
    local t=notePausedAutomaticRoute(statusQuest,source,old.map,nil,false,true)
    if not t or t.side~=old.faction or watch and t.epoch~=watch.epoch then return end
    t.at,t.selectedWatch=packet.at,watch
    -- The native marker read is objective proof only; this receipt
    -- does not represent travel or a change to what the player watches.
    local nextGoal=exteriorProof(t)
    if not nextGoal or nextGoal.x==goal.x and nextGoal.y==goal.y then return end
    local w,p=call(t.forward,goal.map,call(CreateVector2D,goal.x,goal.y))
    local world,new=call(t.forward,nextGoal.map,call(CreateVector2D,nextGoal.x,nextGoal.y))
    local x,y=call(padOpenWake.readXY,p)
    local nx,ny=call(padOpenWake.readXY,new)
    if not (finite(w) and w==world and finite(x) and finite(y) and finite(nx) and finite(ny)
        and (x-nx)^2+(y-ny)^2>15^2 and call(AT.IsBundledColdOutdoorPin,goal,w)==true
        and call(AT.IsBundledRawStockWaypointCell,goal,w,nx,ny)==false
        and exteriorScope(t,false) and rawequal(painted,old) and rawequal(mapRoute,snapshot)) then return end
    return t
end

-- A new sole manual watch can lose its first position sample before it
-- has a route. Its tagged native wake may retry the ordinary path once.
-- No old route or old position survives this receipt.
function watchedSwitch.capture(old,prior,quest)
    local data=old and old.minimapData
    local snap=old and old.snapshot
    local goal=snap and snap.selected
    local map=old and old.map
    local now=call(GetTime)
    local notice=watchedSwitch.renderList
    if not (notice and rawequal(notice.paint,old) and (notice.quest==nil or notice.quest==quest)
        and finite(notice.at) and finite(now) and now>=notice.at and now-notice.at<=.2
        and finite(prior) and prior>0 and finite(quest) and quest>0 and prior~=quest
        and data and data.rawPlayerChart==map and data.origin and data.origin.map==map
        and not (old.coldGround or old.bodyX or data.recoveredOrigin)
        and old.status=="routed" and snap.quest==prior and goal and goal.map==map
        and sameColdQuestPath(snap.path,goal,goal) and not (snap.path.verifiedDryFeeder
        or snap.path.durotarFloorArc or snap.path.teldrassilFloorArc)
        and finite(now) and finite(old.at) and now>=old.at and now-old.at<=.8) then return end
    local maps=C_Map
    local position=maps and maps.GetPlayerMapPosition
    local ok,value=pcall(position,map,"player")
    -- A protected result, a contradictory position, or an unknown chart
    -- is not a clean, temporary absence of the native player position.
    if not (ok and ordinary(value) and value==nil) then return end
    local t=notePausedAutomaticRoute(quest,"watched",map,nil,false,true)
    if not t or t.side~=old.faction or not rawequal(t.position,position) then return end
    local owner,epoch=call(t.pinEpoch)
    local next=call(t.selectedReader,quest,map)
    if not (ordinary(owner) and owner==nil and finite(epoch) and epoch==t.epoch
        and ordinary(next) and type(next)=="table" and next.map==map and frac(next.x,next.y)
        and (next.x~=goal.x or next.y~=goal.y) and (next.x~=0 or next.y~=0)
        and call(AT.IsBundledColdOutdoorPin,next,t.parent==1415 and 0 or 1)==true) then return end
    t.goal={map=map,x=next.x,y=next.y}
    -- This also rechecks the original no-owner placement epoch on every
    -- use of the existing exterior/advance validation and paint gate.
    t.selectedWatch=true
    if exteriorScope(t,false) then return t end
end

function watchedSwitch.fresh(t)
    local now=call(GetTime)
    return finite(now) and now>=t.at and now-t.at<=.8
end

function watchedSwitch.resume(t)
    if not (watchedSwitch.fresh(t) and routeStatus=="position" and not painted and not exteriorWake
        and selectionSource=="watched" and scopeQuest==t.quest and statusQuest==t.quest
        and not (scopeTurnIn or scopeGuide or scopeWaypoint)) then return end
    if exteriorProof(t) then return t end
end

function watchedSwitch.keepPath(path)
    return AT.db and AT.db.autoRouteRecalculate~=true and path and path.current71542Graph
        and not (path.caveLayered or path.sw71542 or path.freewindApproach or path.gromgolApproach
            or path.measuredFloorOrigin or path.surveyedNarrowOrigin)
end

local function data(quest,diagnostic)
    local suspended=call(AT.GetWalkingTravelSuspension)
    if suspended then
        if suspended=="not_walking" and (scopeWaypoint or selectionSource=="nearby" or selectionSource=="nearby-turn-in"
            or selectionSource=="selected") then
            local taxi=call(UnitOnTaxi,"player")
            if ordinary(taxi) and taxi==true then
                local tmap=call(C_Map and C_Map.GetBestMapForUnit,"player")
                return nil,suspended,nil,tmap,true
            end
            local seat=scopeWaypoint and ordinary(taxi) and taxi==false and call(UnitInVehicle,"player")
            if ordinary(seat) and seat==true then
                local vmap=call(C_Map and C_Map.GetBestMapForUnit,"player")
                return nil,suspended,nil,vmap,false,true
            end
        end
        return nil,suspended
    end
    local maps = C_Map
    if not (maps and maps.GetBestMapForUnit and maps.GetPlayerMapPosition) then return nil,"position" end
    if watchedSwitch.chartIdentityConflict(maps,call(maps.GetBestMapForUnit,"player")) then
        return nil,"position_conflict"
    end
    -- An ordinary navigation owner reached this verified walking demand.
    -- Never enter the terrain solver or fall back through absent terrain
    -- before the native module has completely loaded.
    if AT.EnsureTerrainLoaded and not (AT.IsTerrainLoaded and AT.IsTerrainLoaded()) then
        local source=selectionSource
        local ready,reason=AT.EnsureTerrainLoaded()
        if not ready then return nil,reason or "loading" end
        -- Loading dispatches native ADDON_LOADED synchronously. A new
        -- owner or travel phase may have arrived during that callback.
        local q,kind=call(AT.GetWalkingNavigationID or AT.GetQuestNavigationID or AT.GetFocusedQuestID)
        if not ordinary(q) or not ordinary(kind) or q~=quest or kind~=source or C_Map~=maps
            or call(AT.GetWalkingTravelSuspension) then
            return nil,"loading"
        end
    end
    -- Layered routes are resolved against the physical 3-D body before the
    -- stock outdoor-only chart guard. No direct fallback through a cave wall.
    -- Do not recruit a different terrain solver simply because the
    -- character has moved into its coverage while following a dry path.
    local settled=painted and painted.snapshot
    local first=settled and settled.quest==quest and settled.path==currentPath
        and watchedSwitch.keepPath(currentPath) and not (scopeGuide or scopeTurnIn)
        and (painted.atomicInk and painted.atomicInk.source==selectionSource
            or painted.minimapData and painted.minimapData.firstChildSource==selectionSource and selectionSource~=nil)
    -- An outdoor Micro can replace the native Zone ID without changing the
    -- planner chart. This authorizes only a later same-path proof, never
    -- a floor, distance or new owner. Recovered coordinates deliberately
    -- lack atomicInk, so carry only the source of a proven first path.
    local firstChart=first and call(maps.GetBestMapForUnit,"player")
    first=first and finite(firstChart) and (firstChart==painted.map or not scopeWaypoint
        and call(AT.GetOutdoorMicroRouteParent,firstChart)==painted.map)
    if not first and AT.GetCaveQuestWalkingData then
        local ok,handled,origin,path,selected,reason,raw=pcall(AT.GetCaveQuestWalkingData,quest,selectionSource)
        if not ok or not ordinary(handled) or not ordinary(origin) or not ordinary(path) or not ordinary(selected) or not ordinary(reason) or not ordinary(raw) then handled=nil end
        if handled and origin then
            local w,h=routeMapSize(origin.map)
            if not finite(w) or not finite(h) or w<=0 or h<=0 then return nil,"position" end
            local rotating=rotateEnabled()
            local projection=ordinary(rotating) and type(rotating)=="boolean"
            local heading=0
            if projection and rotating then
                heading=call(GetPlayerFacing)
                if not finite(heading) then heading=0;projection=false end
            end
            return {quest=quest,origin=origin,w=w,h=h,cosine=math.cos(heading),sine=math.sin(heading),
                path=path,selected=selected,reason=reason,minimapProjection=projection,rotating=rotating,rawPlayerChart=raw}
        elseif handled then return nil,reason or "position" end
    end
    if quest==10 and not scopeTurnIn and not scopeGuide and not scopeWaypoint then
        local outside=call(IsIndoors)
        if not ordinary(outside) or outside~=false then return nil,"interior" end
    end
    local playerMap = call(maps.GetBestMapForUnit,"player")
    if not finite(playerMap) or playerMap <= 0 then return nil,"position" end
    -- A wide outdoor quest area can overlap a cave below it. Native area
    -- membership does not prove arrival on an interior or floor chart.
    if call(IsIndoors)==true then return nil,"interior",nil,playerMap end
    local rawChart=playerMap
    local chart,whyChart=walkingPlayerChart(maps,playerMap)
    if not chart then return nil,whyChart end
    playerMap=chart
    local staging,original=AT.GetScrimshankStagingTarget(quest,1446)
    -- A broad quest blob says the player is in the task area, not at a
    -- particular unfinished objective. Let a positively solved path win;
    -- preserve the old area-only behavior only when no exact goal exists.
    local insideTaskArea=false
    if not staging and not scopeTurnIn and not scopeGuide and not scopeWaypoint and type(GetTaskInfo) == "function" then
        local ok, inside = pcall(GetTaskInfo, quest)
        if ok and ordinary(inside) and inside == true then insideTaskArea=true end
    end
    if not insideTaskArea and not staging and not scopeTurnIn and not scopeGuide and not scopeWaypoint and C_Minimap and C_Minimap.IsInsideQuestBlob then
        local ok,inside=pcall(C_Minimap.IsInsideQuestBlob,quest)
        if ok and ordinary(inside) and inside==true then insideTaskArea=true end
    end
    local px,py,originReason,recovered,coldGround,bodyX,bodyY,coldCapital,surveyedNarrow,coldGoal,gap,readyBody,bodyCurrent
    local freshX,freshY,freshZ,freshWorld,freshBody,freshPosition,freshForward,freshMaps
    local exactExit,ex,ey
    local readyHandoff=padOpenWake.readyRoleWake
    padOpenWake.readyRoleWake=nil
    local zeroAuto,microOrigin
    local exit=exteriorWake
    local manualExit=manualTaxiWake
    manualTaxiWake=nil
    if manualExit and (selectionSource~="waypoint" or manualExit.map~=playerMap
        or not manualTaxiPose(manualExit,false)) then return nil,"replan" end
    if exit then
        if exit.quest==quest and exit.map==playerMap and exit.source==selectionSource then
            exactExit,ex,ey=exteriorProof(exit)
        end
        if not exactExit then
            exteriorWake=nil
            call(AT.CancelQuestWalking)
            return nil,"replan"
        end
    end
    if scopeWaypoint and AT.GetWaypointPlayerCoordinates then
        px,py,originReason,recovered,coldGround,bodyX,bodyY,coldCapital,surveyedNarrow,bodyCurrent,
            freshX,freshY,freshZ,freshWorld,freshBody,freshPosition,freshForward,freshMaps=
            AT.GetWaypointPlayerCoordinates(playerMap,true,nil,true)
        if originReason then return nil,originReason end
    else
        px,py,coldGoal,gap,originReason,readyBody,zeroAuto,microOrigin=nearbyQuestPosition(maps,playerMap,quest,selectionSource,rawChart)
        if originReason then return nil,originReason end
        if coldGoal or readyBody or microOrigin then recovered,coldGround=true,true end
    end
    if exactExit and (px~=ex or py~=ey or coldGoal or readyBody) then
        exteriorWake=nil
        call(AT.CancelQuestWalking)
        return nil,"position_conflict"
    end
    if not frac(px,py) or px==0 and py==0 then
        if gap and playerMap==rawChart and not staging then return nil,"position",playerMap end
        return
    end
    if manualExit and (px~=manualExit.x or py~=manualExit.y
        or (recovered==true)~=(manualExit.seatInverse==true)
        or manualExit.seatInverse and (playerMap~=rawChart or coldGround~=false)) then return nil,"position_conflict" end
    local w,h=routeMapSize(playerMap)
    local metrics,metricMap,metricX,metricY
    if not finite(w) and scopeWaypoint and playerMap==rawChart and not (manualExit or recovered or coldGround
        or coldCapital or surveyedNarrow or bodyX or bodyY) then
        w,h,metrics,metricMap,metricX,metricY=manualMapMetrics(playerMap,px,py)
    end
    if not (frac(px, py) and (px ~= 0 or py ~= 0) and finite(w) and finite(h) and w > 0 and h > 0) then return end
    local rotating,uncertainRotation = rotateEnabled()
    local minimapProjection=ordinary(rotating) and type(rotating)=="boolean"
    local heading,missingFacing = 0,nil
    if minimapProjection and rotating then
        if type(GetPlayerFacing)=="function" then
            heading,missingFacing=watchedSwitch.ink.headingRead(pcall(GetPlayerFacing))
        else heading=nil end
        if not heading then minimapProjection,heading=false,0 end
        if uncertainRotation then missingFacing=nil end
    end
    local origin = {map=playerMap,x=px,y=py,coldCapitalSource=coldCapital==true or nil,
        surveyedNarrowOrigin=surveyedNarrow==true or nil,autoColdGoal=coldGoal,autoReadyBody=readyBody,
        autoExactExitGoal=exactExit}
    if readyHandoff then
        if selectionSource~="turn-in" or not scopeTurnIn or quest~=readyHandoff.quest
            or playerMap~=rawChart or recovered or coldGround or metrics or readyHandoff.goal.map~=playerMap
            or call(readyHandoff.current)~=true then return nil,"position" end
        origin.selectedReadyPaint=readyHandoff
    end
    local released=watchedSwitch.pinClearPaint or watchedSwitch.readyItemPaint
    if released and not (exit or manualExit or recovered or coldGround or metrics or bodyX or bodyY
        or scopeWaypoint or scopeGuide) and released.quest==quest and released.map==playerMap and rawChart==playerMap then
        if released.ready and scopeTurnIn and selectionSource=="turn-in" and not readyHandoff
            and call(released.current)==true then origin.pinClearReadyPaint=released
        elseif not released.ready and not scopeTurnIn and selectionSource=="selected"
            and call(released.current)==true then origin.scopedSelectedPaint=released end
    end
    if exactExit and (exit.source=="selected" or exit.advance and exit.source=="watched") then
        origin.selectedTaxiPaint={goal=exactExit,watched=exit.source=="watched" or nil,
            late=(exit.lateGoal~=nil or exit.stockSwitch) or nil,current=function()
            if not rawequal(exteriorWake,exit) then return false end
            local point=exteriorProof(exit)
            return point~=nil and point.map==exactExit.map and point.x==exactExit.x and point.y==exactExit.y
        end}
    end
    if manualExit then
        origin.manualTaxiPaint={goal=manualExit.goal,strict=manualExit.indoor or manualExit.seatReader~=nil or manualExit.sameTaxiChart,
            changedTaxiChart=manualExit.changedTaxiChart,
            boundTerminal=manualExit.coalescedIndoor or manualExit.seatReader~=nil or manualExit.sameTaxiChart,
            crossChart=manualExit.goal.map~=manualExit.map,current=function()return manualTaxiPose(manualExit,false) end}
    end
    local path, selected, why
    if staging and microOrigin then return nil,"position" end
    if staging and playerMap==1446 then
        local dx,dy=(origin.x-staging.x)*w,(origin.y-staging.y)*h
        if dx*dx+dy*dy<=.24^2 then
            return {quest=quest,origin=origin,caveStaging=true,selected=original,caveStagingAt=true}
        end
    else
        staging,original=nil,nil
    end
    local exactObjectPoint,staticItemPoint,following
    if first and painted and painted.snapshot==settled and settled.path==currentPath
        and currentPath and playerMap==painted.map
        and not staging and not manualExit and not exit
        and not (scopeGuide or scopeTurnIn) and painted.minimapData
        and (scopeWaypoint and call(AT.DoesPublishedWaypointMatch,currentPath,nil,playerMap)==true
            or not scopeWaypoint and quest>0 and call(C_QuestLog and C_QuestLog.IsOnQuest,quest)==true)
        and call(AT.CheckPublishedDryWalk,currentPath,quest,origin)==true then
        -- The native Zone/Micro selection may change between map reads.
        -- A published dry path is still owned, but a mixed sample cannot
        -- establish progress. Never ask the planner to settle a chart race.
        if rawChart~=firstChart or rawChart~=playerMap
            and not watchedSwitch.ink.outdoorChild({rawPlayerChart=rawChart,origin=origin}) then
            local latest=call(maps.GetBestMapForUnit,"player")
            local parent=finite(latest) and call(AT.GetOutdoorMicroRouteParent,latest)
            local nav,source=call(AT.GetWalkingNavigationID)
            local inside=call(IsIndoors)
            local held=call(C_QuestLog and C_QuestLog.IsOnQuest,quest)
            local ready=call(AT.IsQuestReadyForTurnIn,quest)
            if not scopeWaypoint and finite(latest) and (latest==playerMap or finite(parent) and parent==playerMap)
                and finite(nav) and nav==quest and ordinary(source) and source==selectionSource
                and ordinary(held) and held==true and ordinary(ready) and ready==false
                and C_Map==maps and ordinary(inside) and inside==false and painted and painted.snapshot==settled
                and settled.path==currentPath and watchedSwitch.ink.livePath==currentPath then
                return nil,"first_chart_transition"
            end
            return nil,"position_conflict"
        end
        following=true
        path,selected,why=currentPath,settled.selected,"routed"
        exactObjectPoint,staticItemPoint=painted.minimapData.exactObjectPoint,painted.minimapData.stockStaticItemPoint
    elseif AT.GetFocusedQuestWalkingPath then
        path,selected,why,exactObjectPoint,staticItemPoint=AT.GetFocusedQuestWalkingPath(quest,origin,w,h,diagnostic,
            freshX,freshY,freshZ,rawChart==playerMap and freshWorld or nil)
    end
    if microOrigin and path and not path.current71542Graph then return nil,"position" end
    if microOrigin then insideTaskArea=false end
    if metrics and path and (not selected or selected.map~=metricMap or selected.x~=metricX or selected.y~=metricY
        or path.roadAware~=false or path.coldForwardWaypoint or path.measuredFloorOrigin or path.surveyedNarrowOrigin
        or path.gromgolApproach or path.freewindApproach or path.durotarFloorArc or path.teldrassilFloorArc
        or path.signedAlternative or not metrics()) then return nil,"position_conflict" end
    local bodyGoal=coldGoal or readyBody
    if bodyGoal and path and not sameColdQuestPath(path,selected,bodyGoal) then path,selected,why=nil,nil,"position" end
    if manualExit and path and (not selected or selected.map~=manualExit.goal.map
        or selected.x~=manualExit.goal.x or selected.y~=manualExit.goal.y or path.roadAware
        or (manualExit.indoor or manualExit.seatReader or manualExit.sameTaxiChart or manualExit.goal.map~=manualExit.map)
            and (not sameColdQuestPath(path,selected,manualExit.goal) or path.verifiedDryFeeder
                or path.durotarFloorArc or path.teldrassilFloorArc)
        or not manualTaxiPose(manualExit,false)) then
        call(AT.CancelQuestWalking)
        return nil,"replan"
    end
    if exactExit and path then
        if not sameColdQuestPath(path,selected,exactExit) or not exteriorProof(exit) then
            exteriorWake=nil
            call(AT.CancelQuestWalking)
            return nil,"replan"
        end
        exteriorWake=nil
    end
    if staging and path then
        local endpoint=path.waypoints and path.waypoints[#path.waypoints]
        if not endpoint or endpoint.map~=1446 or not frac(endpoint.x,endpoint.y) or path.roadAware
            or ((endpoint.x-staging.x)*w)^2+((endpoint.y-staging.y)*h)^2>.24^2 then
            path,why=nil,"position"
        end
    end
    if path and path.sw71542 and uncertainRotation then minimapProjection=false end
    if insideTaskArea and not path and why=="objective_missing" then
        -- No walking destination has been accepted; a display-only marker
        -- must not be promoted into route geometry or "arrival".
        local map,x,y=call(AT.GetQuestRouteDisplayPoint,quest)
        if not (finite(map) and map>0 and frac(x,y) and (x~=0 or y~=0)) then
            return {insideTaskArea=true}
        end
    end
    local routeData={firstPath=following,firstChildSource=following and microOrigin and selectionSource or nil,
        quest=quest, origin=origin, w=w, h=h, cosine=math.cos(heading), sine=math.sin(heading),
        path=path, selected=original or selected, reason=why, minimapProjection=minimapProjection,
        exactObjectPoint=selectionSource=="nearby" and exactObjectPoint==true and not (scopeWaypoint
            or scopeGuide or scopeTurnIn or staging or recovered or metrics) and playerMap==rawChart,
        stockStaticItemPoint=selectionSource=="selected" and not (scopeWaypoint or scopeGuide or scopeTurnIn
            or staging or recovered or metrics or readyBody or exactExit) and playerMap==rawChart and staticItemPoint or nil,
        recoveredOrigin=recovered, metricWitness=metrics,
        readyBody=readyBody,zeroAuto=zeroAuto==true,microOrigin=microOrigin,
        coldGround=coldGround==true,caveStaging=staging~=nil, rotating=minimapProjection and rotating,bodyX=bodyX,bodyY=bodyY,bodyCurrent=bodyCurrent,
        rawPlayerChart=rawChart,freshX=freshX,freshY=freshY,freshZ=freshZ,freshWorld=freshWorld,
        freshBody=freshBody,freshPosition=freshPosition,freshForward=freshForward,freshMaps=freshMaps}
    if missingFacing then routeData.missingFacing=true end
    return routeData
end

-- The retained values are only native drawing state. A fresh projection
-- still decides which strokes are authorized, clipped and visible.
-- Native adjacent-chart projections of the same signed physical path
-- can differ by floating-point roundoff (observed <1e-12 UI pixels).
-- This is only drawing-state equality, never geometric/owner tolerance.
local function samePixel(a,b)
    return a==b or finite(a) and finite(b) and math.abs(a-b)<=1e-8
end
-- SimpleLine setters return nothing. Confirm changed body anchors before
-- publishing the cache. Allow single-precision UI-unit roundoff only.
function watchedSwitch.ink.endpoint(region,get,expected,host,x,y,repair,index,kind)
    if not ordinary(get) then error("opaque line reader") end
    if get==nil then return end -- legacy line adapters without readback
    if type(get)~="function" then error("invalid line reader") end
    local point,relative,u,v=get(region)
    if not ordinary(point) or point~=expected or not ordinary(relative) or not rawequal(relative,host)
        or not finite(u) or not finite(v) then error("line anchor not confirmed") end
    if math.abs(u-x)>1e-6*math.max(1,math.abs(x)) or math.abs(v-y)>1e-6*math.max(1,math.abs(y)) then
        if repair and repair(region,index,kind,x,y)==true then
            return watchedSwitch.ink.endpoint(region,get,expected,host,x,y)
        end
        error("line anchor not confirmed")
    end
end
-- A native setter/readback may synchronously reparent or restrict a
-- previously observed local SimpleLine. Verify the native write target
-- itself immediately before each next mutation. This is read-only,
-- never reparenting a foreign or opaque region.
function watchedSwitch.ink.nativeWriteOwned(region,host)
    local forbidden,access=region.IsForbidden,region.CanBeAccessedInContext
    if not ordinary(forbidden) or not ordinary(access) then return false end
    if forbidden~=nil then
        if type(forbidden)~="function" then return false end
        local v=forbidden(region)
        if not ordinary(v) or v~=false then return false end
    end
    if access~=nil then
        if type(access)~="function" then return false end
        local v=access(region)
        if not ordinary(v) or v~=true then return false end
    end
    local protected=region:IsProtected()
    if not ordinary(protected) or protected~=false then return false end
    local parent=region:GetParent()
    return ordinary(parent) and rawequal(parent,host)
end
local function anchorStroke(region,x,y,u,v,rollback,plan)
    local ink=watchedSwitch.ink
    plan=plan or ink.plan
    local host=frame
    local path=currentPath
    if ink.pixelPath~=path or ink.pixelFrame~=frame then
        ink.pixelPath,ink.pixelFrame=path,frame
        ink.pixelEpoch=(ink.pixelEpoch or 0)+1
    end
    local same=ink.chartRoundoff==true and path and path.current71542Graph==true and not path.caveLayered
        and region.nqtPixelEpoch==ink.pixelEpoch
    if x~=region.nqtX or y~=region.nqtY then
        if not same or not samePixel(x,region.nqtX) or not samePixel(y,region.nqtY) then
            if (plan or rollback) and (not ink.nativeWriteOwned(region,host) or frame~=host)
                or not rollback and not ink.planOwnerCurrent(plan) then error("route owner changed during anchor") end
            region.nqtX=nil -- a failed readback cannot validate the prior cached point
            local result=region:SetStartPoint("CENTER",host,x,y)
            if not ordinary(result) or result==false then error("route start refused") end
            if region.autoTrackGlow then ink.endpoint(region,region.GetStartPoint,"CENTER",host,x,y) end
            region.nqtX,region.nqtY=x,y
        end
    end
    if u~=region.nqtEndX or v~=region.nqtEndY then
        if not same or not samePixel(u,region.nqtEndX) or not samePixel(v,region.nqtEndY) then
            if (plan or rollback) and (not ink.nativeWriteOwned(region,host) or frame~=host)
                or not rollback and not ink.planOwnerCurrent(plan) then error("route owner changed during anchor") end
            region.nqtEndX=nil
            local result=region:SetEndPoint("CENTER",host,u,v)
            if not ordinary(result) or result==false then error("route end refused") end
            if region.autoTrackGlow then ink.endpoint(region,region.GetEndPoint,"CENTER",host,u,v) end
            region.nqtEndX,region.nqtEndY=u,v
        end
    end
    region.nqtPixelEpoch=ink.pixelEpoch
end

-- A successful Lua call alone does not confirm that new ink is shown.
-- Confirm local visibility only on hidden -> shown, never on anchor moves.
function watchedSwitch.ink.present(region,plan)
    local ink=watchedSwitch.ink
    plan=plan or ink.plan
    local host=frame
    if plan and (not ink.nativeWriteOwned(region,host) or frame~=host)
        or not ink.planOwnerCurrent(plan) then error("route owner changed during reveal") end
    region:Show()
    local shown
    if watchedSwitch.ink.plan and watchedSwitch.ink.visibleHost and type(region.IsVisible)=="function" then
        shown=region:IsVisible()
    else
        shown=region:IsShown()
    end
    if not ordinary(shown) or shown~=true then
        local plan=watchedSwitch.ink.plan
        if not plan then error("minimap stroke presentation refused") end
        plan.refused=plan.batch
    end
end
local function place(line,x,y,u,v,gx,gy,gu,gv)
    if line.atomicInk then
        line.x,line.y,line.u,line.v,line.gx,line.gy,line.gu,line.gv=x,y,u,v,gx,gy,gu,gv
        return
    end
    local ink=watchedSwitch.ink
    local plan=ink.plan
    anchorStroke(line,x,y,u,v,false,plan)
    if not ink.planOwnerCurrent(plan) then error("route owner changed during native stroke") end
    local glow=line.autoTrackGlow
    local lit=line.nqtLit and gx~=false
    if lit then
        if gx then anchorStroke(glow,gx,gy,gu,gv,false,plan)
        else anchorStroke(glow,x,y,u,v,false,plan) end
    end
    if not ink.planOwnerCurrent(plan) then error("route owner changed during native glow") end
    if glow.nqtShown~=lit then
        if lit then watchedSwitch.ink.present(glow,plan) else
            local host=frame
            if plan and (not ink.nativeWriteOwned(glow,host) or frame~=host)
                or not ink.planOwnerCurrent(plan) then error("route owner changed during glow retirement") end
            glow:Hide()
        end
        glow.nqtShown=lit
    end
    if not ink.planOwnerCurrent(plan) then error("route owner changed during native presentation") end
    if not line.nqtShown then watchedSwitch.ink.present(line,plan);line.nqtShown=true end
end

local function createStroke()
    -- Count even partial allocations against this overlay. A permanently
    -- inaccessible pool must not grow on every retry. Reserve two banks
    -- at observed demand plus one bounded spare inspection window.
    local ink=watchedSwitch.ink
    local plan=ink.plan
    local host=frame
    if not ink.planOwnerCurrent(plan) then error("route owner changed before allocation") end
    ink.allocated=ink.allocated+1
    local glow=host:CreateLine(nil,"ARTWORK")
    if plan and (not ink.nativeWriteOwned(glow,host) or frame~=host) then error("foreign route glow allocation") end
    glow:Hide();glow.nqtShown=false
    if plan and (not ink.nativeWriteOwned(glow,host) or frame~=host)
        or not ink.planOwnerCurrent(plan) then error("route owner changed during allocation") end
    glow:SetThickness(4)
    if not ink.planOwnerCurrent(plan) then error("route owner changed during allocation") end
    local line=host:CreateLine(nil,"OVERLAY")
    if plan and (not ink.nativeWriteOwned(line,host) or frame~=host) then error("foreign route body allocation") end
    line:Hide();line.nqtShown=false
    if plan and (not ink.nativeWriteOwned(line,host) or frame~=host)
        or not ink.planOwnerCurrent(plan) then error("route owner changed during allocation") end
    line:SetThickness(1.65)
    line.autoTrackGlow=glow
    return line
end

local function styleStroke(line,style,alpha)
    if line.nqtStyle~=style or line.nqtAlpha~=alpha then
        local glow=line.autoTrackGlow
        local ink=watchedSwitch.ink
        local plan=ink.plan
        local host=frame
        local function color(region,...)
            if plan and (not ink.nativeWriteOwned(region,host) or frame~=host)
                or not ink.planOwnerCurrent(plan) then error("route owner changed during style") end
            return region:SetColorTexture(...)
        end
        if style==7 then color(line,.25,.65,1,.67)
        elseif style==6 then color(line,1,.88,.19,.67)
        elseif style==5 then color(line,.75,.82,.89,.86)
        elseif style==4 then
            color(line,.82,.45,1,.96)
            color(glow,.60,.24,1,.35)
        elseif style==3 then
            color(line,.25,.65,1,alpha or .96)
            if not alpha then color(glow,.12,.43,1,.36) end
        elseif style==2 then
            color(line,.27,1,.32,alpha or .96)
            if not alpha then color(glow,.17,.96,.24,.29) end
        else
            color(line,1,.88,.19,alpha or .96)
            if not alpha then color(glow,1,.69,.10,.29) end
        end
        line.nqtStyle,line.nqtAlpha,line.nqtLit=style,alpha,style<=4 and not alpha
    end
end

-- Fast minimap growth can follow an atomic shrink. Both paint
-- consumers share the same hidden, exact overlay-owned spare pairs.
-- Native shown/protected/parent readback must certify both pieces.
function watchedSwitch.ink.readHidden(region,host,allowShown)
    local forbidden,access=region.IsForbidden,region.CanBeAccessedInContext
    if not ordinary(forbidden) or not ordinary(access) then return false end
    if forbidden~=nil then
        if type(forbidden)~="function" then return false end
        local value=forbidden(region)
        if not ordinary(value) or value~=false then return false end
    end
    if access~=nil then
        if type(access)~="function" then return false end
        local value=access(region)
        if not ordinary(value) or value~=true then return false end
    end
    local protected=region:IsProtected()
    if not ordinary(protected) or protected~=false then return false end
    local shown=region:IsShown()
    if not ordinary(shown) or shown~=false and not (allowShown and shown==true) then return false end
    local parent=region:GetParent()
    return ordinary(parent) and rawequal(parent,host)
end
-- The native 71619 SimpleRegion color read may legitimately return no
-- values. Distinguish that documented absence from an opaque/error or
-- known zero-alpha vertex; no getter alone proves actual texel contents.
function AT.ReadRouteLineVertexAlpha(region)
    local getter=region and region.GetVertexColor
    if not ordinary(getter) then return false end
    if getter==nil then return true end
    if type(getter)~="function" then return false end
    local ok,r,g,b,a=pcall(getter,region)
    if not ok or not ordinary(r) or not ordinary(g) or not ordinary(b) or not ordinary(a) then return false end
    if r==nil and g==nil and b==nil and a==nil then return true end
    if not (finite(r) and finite(g) and finite(b) and finite(a) and a>=0 and a<=1) then return false end
    return true,a
end
function watchedSwitch.ink.takeSpare()
    local ink=watchedSwitch.ink
    local spare,pool,host,path=ink.spare,lines,frame,currentPath
    local plan,staged=ink.plan,ink.staged
    if ink.retiring or ink.host~=host or ink.ownerPool~=pool or type(spare)~="table" then return end
    -- A denied or unexpectedly shown pair is no longer a reusable
    -- native receipt. Quarantine without any mutation, and inspect only
    -- a bounded number per requested slot, never spin on the same line.
    for _=1,4 do
        local slot=#spare
        if slot==0 then return end
        local r=spare[slot]
        local g=r and r.autoTrackGlow
        -- The two receipts stay separate and ordered. No per-slot closure.
        local accepted=r and g and r.nqtShown==false and g.nqtShown==false
        if accepted then
            local ok,value=pcall(ink.readHidden,r,host)
            if ok and ordinary(value) and value==true then
                ok,value=pcall(ink.readHidden,g,host)
                accepted=ok and ordinary(value) and value==true
            else accepted=false end
        end
        -- A native read may be nested inside a new refresh. Do not
        -- consume or mutate an old pool once its exact owner changes.
        if frame~=host or lines~=pool or currentPath~=path or ink.spare~=spare
            or ink.ownerPool~=pool or ink.host~=host or ink.plan~=plan or ink.staged~=staged or ink.retiring
            or #spare~=slot or spare[slot]~=r or r and r.autoTrackGlow~=g then error("route spare ownership changed") end
        spare[slot]=nil
        if accepted and r.nqtWidthUnproved then
            local width=call(r.GetThickness,r)
            if finite(width) and width>=0 and math.abs(width-1.65)>.0001 then
                local ok,result=pcall(r.SetThickness,r,1.65)
                local actual=call(r.GetThickness,r)
                accepted=ok and ordinary(result) and result~=false and finite(actual)
                    and math.abs(actual-1.65)<=.0001
            else accepted=finite(width) and math.abs(width-1.65)<=.0001 end
            if accepted and (frame~=host or lines~=pool or currentPath~=path or ink.spare~=spare
                or ink.plan~=plan or ink.staged~=staged or ink.retiring or call(ink.readHidden,r,host)~=true) then
                error("route spare width ownership changed")
            end
            if accepted then r.nqtWidthUnproved=nil end
        end
        if accepted and r.nqtVertexUnproved then
            local known,alpha=AT.ReadRouteLineVertexAlpha(r)
            if known and alpha==0 then
                local ok,result=pcall(r.SetVertexColor,r,1,1,1,1)
                known,alpha=AT.ReadRouteLineVertexAlpha(r)
                accepted=ok and ordinary(result) and result~=false and known and alpha==1
            else accepted=known==true end
            if accepted and (frame~=host or lines~=pool or currentPath~=path or ink.spare~=spare
                or ink.plan~=plan or ink.staged~=staged or ink.retiring or call(ink.readHidden,r,host)~=true) then
                error("route spare vertex ownership changed")
            end
            if accepted then r.nqtVertexUnproved=nil end
        end
        if accepted then return r end
        if r then
            -- Quarantine is local to the spare. Never switch an active
            -- bank back to live writes because one retired pair failed.
            ink.poolDenied=true
            if not ink.quarantine then ink.quarantine=setmetatable({},{__mode="k"}) end
            ink.quarantine[r]=true
        end
    end
end

local function lineFor(i,style,alpha)
    style=style or (scopeWaypoint and 3 or scopeTurnIn and 2 or 1)
    local ink=watchedSwitch.ink
    if ink.plan then
        local spec=ink.plan[i]
        if not spec then
            spec={atomicInk=true}
            ink.plan[i]=spec
        end
        -- No old endpoint, optional glow or style is an input to a
        -- subsequent projection, including partial and shorter paints.
        spec.style,spec.alpha,spec.batch=style,alpha,ink.plan.batch
        spec.x,spec.y,spec.u,spec.v=nil,nil,nil,nil
        spec.gx,spec.gy,spec.gu,spec.gv=nil,nil,nil,nil
        return spec
    end
    local line=lines[i]
    if not line then line=ink.takeSpare() or createStroke();lines[i]=line end
    if i>(lines.used or 0) then lines.used=i end
    styleStroke(line,style,alpha)
    return line
end

-- Replacement drawing is recorded first, then prepared in a bounded
-- spare pool. Existing exact strokes are reused without native writes,
-- and no old visible stroke is retired until all new strokes are drawn.
-- A native exception destroys only the uncommitted spare ink.
function watchedSwitch.ink.abort()
    local ink=watchedSwitch.ink
    ink.plan=nil
    local clean=true
    if ink.staged then
        for _,r in ipairs(ink.staged) do
            local a=pcall(r.Hide,r)
            if not a then a=pcall(r.Hide,r) end
            local g=r.autoTrackGlow
            local b=pcall(g.Hide,g)
            if not b then b=pcall(g.Hide,g) end
            if a and b then
                r.nqtShown=false;g.nqtShown=false;r.nqtWidthUnproved,r.nqtVertexUnproved=true,true
                ink.spare[#ink.spare+1]=r
            else clean=false end
        end
    end
    ink.staged=nil
    -- A native region that refuses to hide cannot safely coexist with
    -- the prior pixels. Retire the owned frame instead of stale ink.
    if not clean then
        ink.retiring=true
        watchedSwitch.diag.drop("atomic-spare-hide-refused","native write failure")
        if frame then call(frame.Hide,frame) end
    end
    return clean
end
-- Only rotate banks at movement cadence if native lines support
-- the pool's existing hidden-region checks. Never accumulate unusable spares.
function watchedSwitch.ink.motionReady()
    local ink=watchedSwitch.ink
    if not (frame and lines and lines[1]) then return false end
    if ink.checkedHost~=frame then
        local ok,result=pcall(function(r) return type(r.IsProtected) end,lines[1])
        if not ok or result~="function" then return false end
        ink.checkedHost=frame
    end
    return call(frame.IsShown,frame)==true
end
function watchedSwitch.ink.bankCurrent()
    local ink=watchedSwitch.ink
    return frame==ink.host and lines==ink.ownerPool and ink.plan~=nil and not ink.retiring
end
-- A replacement job can publish fresh tables for the exact same dry walk.
-- Compare the ordered geometry once, only after the ordinary retained-owner
-- admission. This is a stroke reuse hint, never path or distance authority.
function watchedSwitch.ink.sameDrySuccessor(p,d)
    local ink=watchedSwitch.ink
    local old=p and p.snapshot
    local a,b=old and old.path,d.path
    if not (a and b and a~=b and p==ink.committed and a==ink.livePath
        and p.atomicInk and p.atomicInk.source==selectionSource and old.quest==d.quest
        and old.selected and d.selected and old.selected.map==d.selected.map
        and old.selected.x==d.selected.x and old.selected.y==d.selected.y
        and p.map==d.origin.map and p.map==d.selected.map
        and a.current71542Graph and b.current71542Graph and not (a.caveLayered or b.caveLayered)
        and a.roadAware==false and b.roadAware==false and a.navVersion==b.navVersion
        and not (d.atomicPending or d.displayOnly or d.blankXY or d.blankChart or d.markerGap)
        and type(p.atomicInk.displayLease)=="function") then return end
    local prior,nextPoints=a.waypoints,b.waypoints
    if not (prior and nextPoints and #nextPoints>=2 and #nextPoints<=512) then return end
    local skipped=#prior-#nextPoints
    if skipped<0 or skipped>(p.minimapSegment or old.segment or 1) then return end
    for i=1,#nextPoints do
        local x,y=prior[i+skipped],nextPoints[i]
        if not x or not y or x.map~=p.map or y.map~=x.map or not frac(x.x,x.y)
            or x.x~=y.x or x.y~=y.y then return end
    end
    return a,skipped
end
function watchedSwitch.ink.continuation(p,d)
    local ink=watchedSwitch.ink
    if not ink.bankCurrent() or ink.plan.routePath~=d.path then return end
    return ink.sameDrySuccessor(p,d)
end
function watchedSwitch.ink.begin(path)
    local ink=watchedSwitch.ink
    if ink.host~=frame or ink.ownerPool~=lines then
        ink.spare={};ink.host=frame;ink.ownerPool=lines;ink.idlePlan=nil
    end
    -- Only recycle committed numeric drafts, never aborted or
    -- in-flight plans. An immediate retry owns the original plan.
    local plan=ink.idlePlan or {}
    plan.batch=(plan.batch or 0)+1
    plan.routePath,plan.previous=path,nil
    plan.ownerEpoch,plan.quest,plan.ownerConflict=ink.nativeOwnerEpoch or 0,scopeQuest,nil
    -- While the minimap itself is hidden the exact local bank can still
    -- track motion. Do not swap every segment merely because the ancestor
    -- hides it. Nil/denied visibility is never a hidden-host receipt.
    ink.hiddenParent=frame and Minimap and rawequal(frame.nqtHost,Minimap)
        and ink.receipt(Minimap.IsVisible,Minimap,false) and ink.receipt(frame.IsShown,frame,true)
        and ink.receipt(frame.GetParent,frame,Minimap) or nil
    ink.visibleHost=frame and call(frame.IsVisible,frame)==true or nil
    ink.plan,ink.idlePlan,ink.staged,ink.retiring=plan,nil,ink.idleStage or {},nil
    ink.idleStage=nil
end
-- The event epoch is pure Lua until a native route-owner notice actually
-- occurs. Re-read positive native navigation only on a changed epoch.
-- A superseded draft cannot change the previous physical bank receipt.
function watchedSwitch.ink.recheckOwnerEpoch(receipt,quest)
    local ink=watchedSwitch.ink
    local epoch=ink.nativeOwnerEpoch or 0
    if receipt.ownerConflict then return false end
    if epoch==receipt.ownerEpoch then return true end
    if receipt.ownerChecking then return false end
    receipt.ownerChecking=true
    local reader=AT.GetWalkingNavigationID or AT.GetQuestNavigationID
    local ok,q,kind=pcall(reader)
    receipt.ownerChecking=nil
    if epoch~=(ink.nativeOwnerEpoch or 0) or not ok or not ordinary(q) or not ordinary(kind) then return false end
    if finite(q) and q~=quest and (q>0 or q==-1 and kind=="waypoint") then
        receipt.ownerConflict=true;return false
    end
    receipt.ownerEpoch=epoch
    return true
end
function watchedSwitch.ink.planOwnerCurrent(plan)
    if not plan then return true end
    local ink=watchedSwitch.ink
    if ink.plan~=plan or plan.quest~=scopeQuest or not ink.bankCurrent() or plan.ownerConflict
        or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false then return false end
    if plan.ownerEpoch==(ink.nativeOwnerEpoch or 0) then return true end
    return ink.recheckOwnerEpoch(plan,plan.quest) and ink.plan==plan
        and plan.quest==scopeQuest and ink.bankCurrent() and not plan.ownerConflict
        and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
end
-- Persistent projection. Validate a complete draft before changing any
-- visible point. The reusable numeric draft doubles as the rollback log.
function watchedSwitch.ink.moveReceipt(r,host)
    if not r or not r.nqtShown then return false end
    if r.IsForbidden then
        local denied=r:IsForbidden()
        if not ordinary(denied) or denied~=false then return false end
    end
    if r.CanBeAccessedInContext then
        local access=r:CanBeAccessedInContext()
        if not ordinary(access) or access~=true then return false end
    end
    local protected=r:IsProtected()
    if not ordinary(protected) or protected~=false then return false end
    local parent=r:GetParent()
    if not ordinary(parent) or not rawequal(parent,host) then return false end
    local shown
    if watchedSwitch.ink.hiddenParent then shown=r:IsShown() else shown=r:IsVisible() end
    if not ordinary(shown) or shown~=true then return false end
    local alpha=r:GetAlpha()
    return finite(alpha) and alpha>0
end
function watchedSwitch.ink.movable(r,host)
    local ok,yes=pcall(watchedSwitch.ink.moveReceipt,r,host)
    return ok and yes==true
end
function watchedSwitch.ink.canMove(a,r,g,lit)
    local ink=watchedSwitch.ink
    if not (r and r.nqtShown and r.nqtStyle==a.style and r.nqtAlpha==a.alpha
        and (a.x~=a.u or a.y~=a.v) and (a.x~=r.nqtEndX or a.y~=r.nqtEndY)
        and ink.movable(r,frame) and (not g.nqtShown or ink.movable(g,frame))) then return false end
    -- A wider halo clips sooner at the rim. Its transition alone must
    -- not replace a usable body. Check the hidden leaf before relighting.
    a.toggle=g.nqtShown~=lit
    if a.toggle and lit then
        local ok,hidden=pcall(ink.readHidden,g,frame)
        if not ok or not hidden then return false end
    end
    a.wasLit=g.nqtShown
    a.ox,a.oy,a.ou,a.ov=r.nqtX,r.nqtY,r.nqtEndX,r.nqtEndY
    a.px,a.py,a.pu,a.pv=g.nqtX,g.nqtY,g.nqtEndX,g.nqtEndY
    a.move=true
    return true
end
function watchedSwitch.ink.slide(plan,count,valid,paired)
    local ink=watchedSwitch.ink
    local pool,host=lines,frame
    if ink.sliding or ink.plan~=plan or not ink.bankCurrent() then return false end
    ink.sliding=true
    local moved=0
    local oldPath=ink.livePath
    local function restore(ticket)
        local function owns()
            if pool~=lines or host~=frame or ink.retiring or ink.livePath~=oldPath then return false end
            if ticket then
                return AT.routeInkPair==ticket and not ticket.revoked and not ticket.published
                    and ticket.prior==pool and ticket.host==host
            end
            return ink.plan==plan and ink.bankCurrent()
        end
        if not owns() then return false end
        for i=moved,1,-1 do
            local a,r=plan[i],pool[i]
            if a.move and owns() and ink.movable(r,host) then
                r.nqtX,r.nqtEndX=nil,nil
                pcall(anchorStroke,r,a.ox,a.oy,a.ou,a.ov,true)
                local g=r.autoTrackGlow
                if a.toggle and owns() then
                    local ok,owned=pcall(ink.readHidden,g,host,true)
                    if ok and owned and owns() then
                        if a.wasLit then
                            g.nqtX,g.nqtEndX=nil,nil
                            if pcall(anchorStroke,g,a.px,a.py,a.pu,a.pv,true) and owns() then pcall(g.Show,g) end
                        else pcall(g.Hide,g) end
                        g.nqtShown=ink.receipt(g.IsShown,g,true)
                    end
                elseif owns() and g.nqtShown and ink.movable(g,host) then
                    g.nqtX,g.nqtEndX=nil,nil
                    pcall(anchorStroke,g,a.px,a.py,a.pu,a.pv,true)
                end
            end
        end
        return owns()
    end
    for i=1,count do
        local a,r=plan[i],pool[i]
        if a.move then
            moved=i
            if not pcall(place,r,a.x,a.y,a.u,a.v,a.gx,a.gy,a.gu,a.gv)
                or ink.plan~=plan or not ink.bankCurrent() or plan.refused==plan.batch
                or a.toggle and a.wasLit and not ink.receipt(r.autoTrackGlow.IsShown,r.autoTrackGlow,false)
                or not ink.movable(r,host)
                or r.autoTrackGlow.nqtShown and not ink.movable(r.autoTrackGlow,host) then break end
        end
        if i==count and call(valid)==true and ink.plan==plan and ink.bankCurrent()
            and (ink.receipt(host.IsVisible,host,true) or ink.hiddenParent and ink.receipt(host.IsShown,host,true)
                and rawequal(host.nqtHost,Minimap) and ink.receipt(Minimap.IsVisible,Minimap,false))
            and ink.planOwnerCurrent(plan) then
            ink.sliding=nil
            return true,paired and restore or nil
        end
    end
    restore()
    ink.sliding=nil
    return false
end
-- Cached coordinates do not prove local visibility. Check just one retained
-- body per accepted projection. Never show a parent, defeat an ancestor fade,
-- or restore withdrawn art. A native callback can revoke the bank mid-write.
function watchedSwitch.ink.receipt(fn,object,value)
    local result=call(fn,object)
    return ordinary(result) and rawequal(result,value)
end
function watchedSwitch.ink.localInk(host,parent,bank,count,path,requested)
    if not (path and count>0 and host and parent and host==frame and rawequal(parent,Minimap) and bank==lines and watchedSwitch.ink.livePath==path and not dunemaulDisplayMuted) then return end
    local index=requested or (bank.nqtProbe or 0)%count+1
    if not requested then bank.nqtProbe=index end
    local r=bank[index]
    if not (r and r.nqtShown) then return end
    if host.IsForbidden and not watchedSwitch.ink.receipt(host.IsForbidden,host,false)
        or r.IsForbidden and not watchedSwitch.ink.receipt(r.IsForbidden,r,false)
        or host.CanBeAccessedInContext and not watchedSwitch.ink.receipt(host.CanBeAccessedInContext,host,true)
        or r.CanBeAccessedInContext and not watchedSwitch.ink.receipt(r.CanBeAccessedInContext,r,true) then return end
    local layer=host:GetAlpha()
    local alpha=r:GetAlpha()
    local shown=r:IsShown()
    local vertexKnown,vertexAlpha=AT.ReadRouteLineVertexAlpha(r)
    if not (finite(layer) and finite(alpha) and ordinary(shown) and vertexKnown) then return end
    if layer>0 and alpha>0 and shown==true and vertexAlpha~=0 then return end
    local function allowed(f,owner)
        return (not f.IsForbidden or watchedSwitch.ink.receipt(f.IsForbidden,f,false))
            and (not f.CanBeAccessedInContext or watchedSwitch.ink.receipt(f.CanBeAccessedInContext,f,true))
            and watchedSwitch.ink.receipt(f.IsProtected,f,false) and watchedSwitch.ink.receipt(f.GetParent,f,owner)
    end
    local function current()
        return allowed(host,parent) and allowed(r,host) and watchedSwitch.ink.receipt(host.IsVisible,host,true)
            and host==frame and rawequal(parent,Minimap) and bank==lines and watchedSwitch.ink.livePath==path and not dunemaulDisplayMuted and bank[index]==r and r.nqtShown
    end
    if layer==0 and current() then host:SetAlpha(1) end
    if alpha==0 and current() then r:SetAlpha(1) end
    if vertexAlpha==0 and current() then r:SetVertexColor(1,1,1,1) end
    if shown==false and current() then r:Show() end
end
-- A ticket owns exactly one minimap draft and one world pass. No
-- callback can publish a different path using the same receipt.
function watchedSwitch.ink.settlePair()
    local ink=watchedSwitch.ink
    local t=AT.routeInkPair
    if not t or t.settling then return end
    t.settling=true
    if not t.published and t.restoreMarker then pcall(t.restoreMarker) end
    if t.rollback then pcall(t.rollback) end
    if not t.published and t.surfaceRollback then pcall(t.surfaceRollback) end
    if not t.published and t.slideRollback then pcall(t.slideRollback,t) end
    t.slideRollback=nil
    if t.staged and not t.published then
        for _,r in ipairs(t.staged) do
            local glow=r.autoTrackGlow
            if pcall(r.Hide,r) and pcall(glow.Hide,glow) then
                r.nqtShown,glow.nqtShown=false,false
                r.nqtWidthUnproved,r.nqtVertexUnproved=true,true
                if frame==t.host and ink.spare==t.free then t.free[#t.free+1]=r end
            end
        end
    end
    -- Keep the exact transaction visible to the reentrancy guards until
    -- native rollback has ended. Only a completed pair changes the fast
    -- projection timestamp, pose and trim receipt.
    if AT.routeInkPair==t then AT.routeInkPair=nil end
    if t.fastFinish then
        local finish=t.fastFinish;t.fastFinish=nil
        pcall(finish,t.published==true and not t.revoked)
    end
    -- A failed two-surface handoff is not a committed generation.
    if not t.published and not t.revoked and ink.presentation and ink.presentationCurrent
        and call(ink.presentationCurrent,ink.presentation)==true then
        painted=ink.presentation.paint
        mapRoute,travelDetail,distanceSource=nil,nil,nil
        watchedSwitch.frozenInk=true;ink.presentationHeld=true;routeStatus="loading"
    end
    if t.frontNext then
        if t.published then
            if t.switchFront then ink.switchFront=nil end
            ink.recordCommitted(t.frontNext)
        elseif t.switchFront and ink.switchFront==t.switchFront and not t.revoked
            and call(ink.switchFrontCurrent,t.switchFront)==true then
            painted,mapRoute,travelDetail,distanceSource=nil,nil,nil,nil
            watchedSwitch.frozenInk=true;routeStatus="loading"
        elseif not t.switchFront and not t.revoked and ink.committed==t.frontPrevious then
            painted=t.frontPrevious
            mapRoute,travelDetail,distanceSource=nil,nil,nil
            watchedSwitch.frozenInk=true
            routeStatus="loading"
        end
    end
    -- A staged list belongs exclusively to this ticket until settlement.
    -- Recycle its capacity only. Never reuse a generation or native proof.
    if t.staged then
        local batch=t.staged
        t.staged=nil
        for i=#batch,1,-1 do batch[i]=nil end
        if not ink.idleStage and not ink.staged then ink.idleStage=batch end
    end
end

function AT.HasMinimapRouteBank()
    return frame and lines and (lines.used or 0)>0 and call(frame.IsShown,frame)==true
end

function watchedSwitch.ink.pairVisible(r)
    if r.GetEffectiveAlpha then
        local alpha=call(r.GetEffectiveAlpha,r)
        if not finite(alpha) or alpha<=0 then return false end
    end
    if r.GetEffectiveScale then
        local scale=call(r.GetEffectiveScale,r)
        if not finite(scale) or scale<=0 then return false end
    end
    if type(r.GetThickness)=="function" then
        local known,alpha=AT.ReadRouteLineVertexAlpha(r)
        if not known or alpha==0 then return false end
    end
    return true
end

function watchedSwitch.ink.visibleBodies(pool,count,visible,repair)
    local ink=watchedSwitch.ink
    for i=1,count do
        local r=pool[i]
        local physical=r and r.nqtShown and ink.movable(r,frame) and visible(r)
        if not physical and r and r.nqtShown and repair then
            repair(r,i)
            physical=ink.movable(r,frame) and visible(r)
        end
        if not (physical and finite(r.nqtX) and finite(r.nqtY) and finite(r.nqtEndX) and finite(r.nqtEndY)
            and (r.nqtX~=r.nqtEndX or r.nqtY~=r.nqtEndY)) then return false end
        if r.GetThickness then
            local width=call(r.GetThickness,r)
            if not finite(width) or math.abs(width-1.65)>.0001 then
                if finite(width) and width>=0 and repair and repair(r,i,"width",1.65)==true then width=call(r.GetThickness,r) end
                if not finite(width) or math.abs(width-1.65)>.0001 then
                    r.nqtWidthUnproved=true
                    return false
                end
            end
        end
        ink.endpoint(r,r.GetStartPoint,"CENTER",frame,r.nqtX,r.nqtY,repair,i,"start")
        ink.endpoint(r,r.GetEndPoint,"CENTER",frame,r.nqtEndX,r.nqtEndY,repair,i,"end")
    end
    return true
end

function watchedSwitch.ink.preparePair(path,pool,count)
    local ink=watchedSwitch.ink
    local ticket={path=path,host=frame,prior=lines,free=ink.spare,quest=scopeQuest}
    local source,owner,settings,selected=selectionSource,AT.char,AT.db,currentPath
    ticket.ownerEpoch=ink.plan and ink.plan.ownerEpoch or ink.nativeOwnerEpoch or 0
    ticket.ownerConflict=ink.plan and ink.plan.ownerConflict or nil
    local function localCurrent()
        return AT.routeInkPair==ticket and not ticket.revoked and not ticket.published and not ticket.ownerConflict
            and ticket.quest==scopeQuest and source==selectionSource and currentPath==selected
            and AT.char==owner and AT.db==settings and frame==ticket.host and lines==ticket.prior and not ink.retiring
            and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
    end
    local function current()
        if not localCurrent() then return false end
        if ticket.ownerEpoch==(ink.nativeOwnerEpoch or 0) then return true end
        return ink.recheckOwnerEpoch(ticket,ticket.quest) and localCurrent()
    end
    ticket.ownerCurrent=current
    -- No native reads after the final region access/parent witness.
    -- A synchronous owner notice at that last boundary aborts this
    -- proposal; the ordinary next paint will resolve the new epoch.
    ticket.ownerEpochCurrent=function()
        return localCurrent() and ticket.ownerEpoch==(ink.nativeOwnerEpoch or 0)
    end
    ticket.visible=ink.pairVisible
    local function repair(r,i,kind,x,y)
        if not (current() and pool==ticket.prior and ticket.prior==lines and ink.livePath==path and pool[i]==r) then return false end
        if not kind then
            ink.localInk(frame,Minimap,lines,count,path,i)
            return current()
        end
        -- Only repair positive ordinary same-frame anchor displacement.
        -- Opaque/foreign anchors failed before this callback and never write.
        if not (ink.movable(r,frame) and ticket.visible(r) and current()) then return false end
        local ok,result
        if kind=="width" then
            local width=call(r.GetThickness,r)
            if not finite(width) or width<0 or not current() then return false end
            ok,result=pcall(r.SetThickness,r,x)
        else
            local setter=kind=="start" and r.SetStartPoint or r.SetEndPoint
            ok,result=pcall(setter,r,"CENTER",frame,x,y)
        end
        return ok and ordinary(result) and result~=false and current() and ink.movable(r,frame) and ticket.visible(r)
    end
    function ticket.frontVisible()
        if not current() or not ticket.visible(frame) or not ink.receipt(frame.IsVisible,frame,true) then return false end
        for i=1,count do
            local r=pool[i]
            if not r or not r.nqtShown or not ink.movable(r,frame) or not ticket.visible(r) then return false end
        end
        return current()
    end
    function ticket.ready()
        if not ticket.visible(frame) then return false end
        if not current() or not ink.receipt(frame.GetParent,frame,Minimap) or not ink.receipt(frame.IsVisible,frame,true) then return false end
        if not ink.visibleBodies(pool,count,ticket.visible,repair) then return false end
        return current()
    end
    AT.routeInkPair=ticket
    return ticket
end

function watchedSwitch.ink.commit(count,valid,repeatDry,notifyPair)
    local ink=watchedSwitch.ink
    local plan=ink.plan
    if not plan then return true end
    plan.refused=nil
    if not finite(count) or count<=0 or count>minimapScanBudget*2+2 then ink.abort();return false end
    if count>ink.peak then ink.peak=count end
    local pair=plan.routePath and (ink.visibleHost and call(AT.HasWorldRouteBank)==true
        or call(AT.RequiresWorldRouteReplacement,scopeQuest)==true
        or ink.switchFront and call(ink.switchWorldNeedsPair,ink.switchFront)==true)
    -- The minimap may already have committed a different route while the
    -- stock world map was genuinely closed. Its offscreen former world
    -- art is no visible partner: permit immediate world-only reprojection.
    if AT.RoutePhysicalPending then pair=false end
    if pair and ink.livePath==plan.routePath and call(AT.HasParkedOtherWorldRoute,plan.routePath,scopeQuest)==true then pair=false end
    if AT.routeInkPair then return false end
    -- Same-route motion is a projection update, not a new route.
    -- Keep the actual native bodies on BOTH open surfaces instead of
    -- swapping an entire minimap pool each movement pulse. The joint
    -- receipt remains required for new geometry and any removed tail.
    local samePair=pair and ink.livePath==plan.routePath and call(AT.HasWorldRouteBank,plan.routePath,scopeQuest)==true
    local flexible=(not pair or samePair) and plan.routePath
        and (ink.livePath==plan.routePath or not pair and plan.previous and ink.livePath==plan.previous)
        and (ink.visibleHost or ink.hiddenParent) and not ink.sliding and ink.bankCurrent()
    local motion=false
    -- Delay replacement bookkeeping until a slot really differs.
    -- An exact repeat still requires current source, owner and host.
    local nextLines,retained,free=nil,nil,ink.spare or {}
    local function acquire()
        nextLines,retained=ink.idleLines or {},ink.idleMarks or {}
        ink.idleLines,ink.idleMarks=nil,nil
    end
    if count~=lines.used or count~=#lines then acquire() end
    -- Reuse matching body/glow pairs even when a tail enters or leaves
    -- the viewport. Only new topology or changed styles need spare art.
    for i=1,count do
        local spec,old=plan[i],lines[i]
        if not spec or spec.batch~=plan.batch or not finite(spec.x) or not finite(spec.y)
            or not finite(spec.u) or not finite(spec.v) then
            ink.abort();return false
        end
        spec.move=nil
        local lit=spec.style<=4 and not spec.alpha and spec.gx~=false
        local glow=old and old.autoTrackGlow
        local gx,gy,gu,gv=spec.gx or spec.x,spec.gy or spec.y,spec.gu or spec.u,spec.gv or spec.v
        if old and old.nqtShown and old.nqtStyle==spec.style and old.nqtAlpha==spec.alpha
            and old.nqtX==spec.x and old.nqtY==spec.y and old.nqtEndX==spec.u and old.nqtEndY==spec.v
            and glow.nqtShown==(lit and true or false)
            and (not lit or glow.nqtX==gx and glow.nqtY==gy and glow.nqtEndX==gu and glow.nqtEndY==gv) then
            if nextLines then nextLines[i]=old;retained[old]=true end
        elseif flexible and ink.canMove(spec,old,glow,lit and true or false) then
            motion=true
            if nextLines then nextLines[i]=old;retained[old]=true end
        else
            if not nextLines then
                acquire()
                for j=1,i-1 do nextLines[j]=lines[j];retained[lines[j]]=true end
            end
            local r=ink.takeSpare()
            if not r then
                if ink.poolDenied and ink.allocated>=2*ink.peak+4 then return false end
                r=createStroke()
            end
            ink.staged[#ink.staged+1]=r
            styleStroke(r,spec.style,spec.alpha)
            place(r,spec.x,spec.y,spec.u,spec.v,spec.gx,spec.gy,spec.gu,spec.gv)
            nextLines[i]=r
        end
    end
    -- A Show failure cannot retire the previous frame. Do this before
    -- hiding any obsolete stroke, even if the frame is already shown.
    if plan.refused==plan.batch or type(valid)~="function" or call(valid)~=true
        or not ink.planOwnerCurrent(plan) then return false end
    local slideUndo
    if motion and not nextLines then
        local moved,undo=ink.slide(plan,count,valid,pair)
        if not moved then return false end
        slideUndo=undo
    end
    -- No replacement was staged. The fresh full validation above
    -- already proved this very same dry path and shown host after
    -- projection. Avoid a no-op Show and its post-mutation work.
    if pair and not nextLines then
        local ticket=ink.preparePair(plan.routePath,lines,count)
        ticket.slideRollback=slideUndo
        if notifyPair then notifyPair(ticket) end
    end
    if repeatDry and not nextLines and ink.plan==plan and not ink.retiring and call(frame.IsShown,frame)==true then
        ink.idleStage=ink.staged
        ink.plan,ink.staged,ink.idlePlan=nil,nil,plan
        if not motion then pcall(ink.localInk,frame,Minimap,lines,count,plan.routePath) end
        return true
    end
    if not ink.planOwnerCurrent(plan) then return false end
    if not AT.RoutePhysicalPending and not ink.visibleHost and not ink.hiddenParent then frame:Show() end
    if call(valid)~=true or ink.visibleHost and call(frame.IsVisible,frame)~=true
        or not ink.planOwnerCurrent(plan) then return false end
    if not nextLines then
        ink.idleStage=ink.staged
        ink.plan,ink.staged,ink.idlePlan=nil,nil,plan
        if not motion then pcall(ink.localInk,frame,Minimap,lines,count,plan.routePath) end
        return true
    end
    -- A successful Show is not proof of visible body art. Check staged
    -- bodies after the last potentially reentrant validation, before retirement.
    for i=1,#ink.staged do
        local body=ink.staged[i]
        local alpha=call(body.GetAlpha,body)
        if not finite(alpha) or alpha<=0 or ink.plan~=plan or ink.retiring
            or ink.visibleHost and call(body.IsVisible,body)~=true then return false end
    end
    if motion then
        local moved,undo=ink.slide(plan,count,valid,pair)
        if not moved then return false end
        slideUndo=undo
    end
    -- Native Hide can invoke a nested provider callback. Keep ownership
    -- and old-body receipts until every retirement is confirmed, and
    -- restore only same-owned hidden old art if the new pair loses proof.
    local function publish(check,finalCheck,defer)
        local prior,host=lines,frame
        local ticket=AT.routeInkPair
        local removed={}
        local function ownerCurrent()
            return ticket and ticket.ownerCurrent() or not ticket and ink.planOwnerCurrent(plan)
        end
        local function owns()
            return lines==prior and frame==host and not ink.retiring
                and (not ticket or AT.routeInkPair==ticket and not ticket.revoked)
        end
        local function restore()
            if not owns() then return false end
            for _,r in ipairs(removed) do
                if not owns() then return false end
                if r.nqtShown~=false and call(ink.readHidden,r,host,true)==true and ink.receipt(r.IsShown,r,false) then call(r.Show,r) end
                local g=r.autoTrackGlow
                if g.nqtShown~=false and call(ink.readHidden,g,host,true)==true and ink.receipt(g.IsShown,g,false) then call(g.Show,g) end
            end
            return false
        end
        for i=1,prior.used or 0 do
            local r=prior[i]
            if not retained[r] then
                if not owns() or check and call(check)~=true then return restore() end
                removed[#removed+1]=r
                if r.nqtShown~=false then
                    if not ownerCurrent() then return restore() end
                    if not pcall(r.Hide,r) and not pcall(r.Hide,r) then return restore() end
                    if not ink.receipt(r.IsShown,r,false) or not owns() then return restore() end
                end
                if r.autoTrackGlow.nqtShown~=false then
                    if not ownerCurrent() then return restore() end
                    local g=r.autoTrackGlow
                    if not pcall(g.Hide,g) and not pcall(g.Hide,g) then return restore() end
                    if not ink.receipt(g.IsShown,g,false) or not owns() then return restore() end
                end
                if check and call(check)~=true then return restore() end
            end
        end
        if not owns() or finalCheck and call(finalCheck)~=true or not ownerCurrent() then return restore() end
        local function finish()
            if not owns() or finalCheck and call(finalCheck)~=true or not ownerCurrent() then return restore() end
            for _,r in ipairs(removed) do
                r.nqtShown,r.autoTrackGlow.nqtShown=false,false
                free[#free+1]=r
            end
            for i=(prior.used or 0)+1,#prior do free[#free+1]=prior[i] end
            ink.livePath=plan.routePath
            nextLines.used=count
            for i=#prior,1,-1 do retained[prior[i]]=nil;prior[i]=nil end
            ink.idleLines,ink.idleMarks=prior,retained
            lines=nextLines;ink.ownerPool=lines;ink.spare=free
            return true
        end
        if defer then return finish,restore end
        return finish()
    end
    if pair then
        local t=ink.preparePair(plan.routePath,nextLines,count)
        t.slideRollback=slideUndo
        if notifyPair then notifyPair(t) end
        t.publish,t.staged=publish,ink.staged
        ink.plan,ink.staged,ink.idlePlan=nil,nil,plan
        return true
    end
    local physical
    if ink.visibleHost then
        physical=function()
            return ink.bankCurrent() and ink.pairVisible(frame)
                and ink.visibleBodies(nextLines,count,ink.pairVisible)==true
        end
        if call(physical)~=true then return false end
    end
    if not publish(physical,physical) then return false end
    for i=#ink.staged,1,-1 do ink.staged[i]=nil end
    ink.idleStage=ink.staged
    ink.plan,ink.staged,ink.idlePlan=nil,nil,plan
    return true
end

local function clearLines(first)
    if first==1 and lines and (lines.used or 0)>0 then watchedSwitch.diag.drop("zero-clipped-strokes","rendered stroke count zero") end
    for i=first,lines.used or 0 do
        local line=lines[i]
        local glow=line.autoTrackGlow
        if line.nqtShown~=false then line:Hide();line.nqtShown=false end
        if glow.nqtShown~=false then glow:Hide();glow.nqtShown=false end
    end
    lines.used=first-1
end

local function relative(d, x, y)
    local east, north = (x-d.origin.x)*d.w, (d.origin.y-y)*d.h
    return east*d.cosine + north*d.sine, -east*d.sine + north*d.cosine
end

-- Some map API transitions return a plausible inverse on the wrong
-- world. A sampled destination chart world is positive contrary evidence.
-- Share one sample per chart and projection cache, not one per vertex.
function AT.GetRouteProjectionWorld(map,cache)
    local maps=C_Map
    local forward=maps and maps.GetWorldPosFromMapPos
    if type(cache)~="table" or not finite(map) or not ordinary(forward) or type(forward)~="function" then return end
    local now=call(GetTime)
    if cache.worldProofChart==map and cache.worldProofForward==forward and cache.worldProofMaps==maps then
        if finite(cache.worldProofID) then return cache.worldProofID end
        if finite(now) and finite(cache.worldProofRetry) and now>=cache.worldProofRetry-.35
            and now<cache.worldProofRetry then return end
    end
    local center=call(CreateVector2D,.5,.5)
    local world,pos=call(forward,map,center)
    local x,y
    if ordinary(pos) and pos then x,y=call(pos.GetXY,pos) end
    local proven=finite(world) and finite(x) and finite(y) and (x~=0 or y~=0) and world or nil
    cache.worldProofChart,cache.worldProofForward,cache.worldProofMaps=map,forward,maps
    cache.worldProofID,cache.worldProofRetry=proven,finite(now) and now+.35 or nil
    return proven
end

local function projectedPoint(d, i)
    local projected=d.committedProjectionCache or projected
    local cached = projected[i]
    if cached then return cached.x, cached.y end
    local pt = d.path.waypoints[i]
    if not pt then return end
    local x, y = pt.x, pt.y
    local map = d.origin.map
    if pt.map ~= map then
        -- Progress, ETA, arrival and paint share this refresh's projection
        -- evidence. Failed vertices can recover on the next sample.
        local failed=d.failedProjection
        if failed and failed[i] then return end
        local m = C_Map
        if not (CreateVector2D and m.GetWorldPosFromMapPos and m.GetMapPosFromWorldPos) then return end
        local world,pos=call(m.GetWorldPosFromMapPos,pt.map,CreateVector2D(x,y))
        local wx,wy
        if finite(world) and ordinary(pos) and pos then wx,wy=call(pos.GetXY,pos) end
        local valid=finite(wx) and finite(wy)
        -- The source can return a world-origin loading sentinel that
        -- the destination inverse maps to a plausible interior pixel.
        if valid and wx==0 and wy==0 then
            local source,back=call(m.GetMapPosFromWorldPos,world,pos,pt.map)
            local a,b
            if finite(source) and source==pt.map and ordinary(back) and back then a,b=call(back.GetXY,back) end
            valid=frac(a,b) and frac(x,y) and math.abs(a-x)<=.000001 and math.abs(b-y)<=.000001
        end
        local destinationWorld=valid and AT.GetRouteProjectionWorld(map,projected)
        if finite(destinationWorld) and world~=destinationWorld then valid=false end
        if valid then
            local dstMap,dst=call(m.GetMapPosFromWorldPos,world,pos,map)
            x,y=nil,nil
            if finite(dstMap) and dstMap==map and ordinary(dst) and dst then
                x,y=call(dst.GetXY,dst)
            end
            -- A cross-chart (0,0) can be a loading sentinel rather than
            -- a position. Use only the checked, same-world chart transform
            -- to recover it; never cache the sentinel as a route vertex.
            if not finite(x) or not finite(y) or (x==0 and y==0) then
                x,y=AT.ProjectRouteZoneBoundary(world,pos,map,projected)
            else
                x,y=AT.RepairRouteZoneInverse(world,pos,map,projected,x,y)
            end
        else
            x,y=nil,nil
        end
        if not finite(x) or not finite(y) then
            if not failed then failed={};d.failedProjection=failed end
            failed[i]=true
            return
        end
    end
    if not finite(x) or not finite(y) then return end
    projected[i] = {x=x,y=y}
    return x,y
end

local function offset(d, i)
    local x, y = projectedPoint(d, i)
    if x then return relative(d, x, y) end
end

-- GetMinimapShape describes square and rounded quadrants for these
-- standard addon masks. Unknown art keeps the conservative round clip.
local masks={
    ["CORNER-TOPLEFT"]="BR",["CORNER-TOPRIGHT"]="BL",
    ["CORNER-BOTTOMLEFT"]="TR",["CORNER-BOTTOMRIGHT"]="TL",
    ["TRICORNER-TOPLEFT"]="!BR",["TRICORNER-TOPRIGHT"]="!BL",
    ["TRICORNER-BOTTOMLEFT"]="!TR",["TRICORNER-BOTTOMRIGHT"]="!TL",
    ["SIDE-LEFT"]="R",["SIDE-RIGHT"]="L",["SIDE-TOP"]="B",["SIDE-BOTTOM"]="T",
}

local function minimapBounds(w,h,yards)
    if not finite(w) or not finite(h) or math.min(w,h)<42 or not finite(yards) or yards<=0 then return end
    local radius=math.min(w,h)*.5
    local scale=radius/yards
    local provider=GetMinimapShape
    local defaultRound=ordinary(provider) and provider==nil
    local shape
    if ordinary(provider) then shape=call(provider) end
    local mask=ordinary(shape) and type(shape)=="string" and masks[shape]
    if mask or ordinary(shape) and shape=="SQUARE" then
        return scale,(w*.5-1)/scale,(h*.5-1)/scale,mask or nil
    end
    return scale,(radius-1)/scale,nil,nil,defaultRound
end

local function clip(ax, ay, bx, by, yardRadius, yLimit)
    if yLimit then
        local low,high=0,1
        -- Use scalar intervals instead of allocating a closure and
        -- captured limits for every rectangular edge and outer glow.
        for axis=1,2 do
            local a,b,r=ax,bx,yardRadius
            if axis==2 then a,b,r=ay,by,yLimit end
            local delta=b-a
            if math.abs(delta)<.000001 then
                if math.abs(a)>r then return end
            else
                local x,y=(-r-a)/delta,(r-a)/delta
                low,high=math.max(low,math.min(x,y)),math.min(high,math.max(x,y))
                if low>=high then return end
            end
        end
        return ax+(bx-ax)*low,ay+(by-ay)*low,ax+(bx-ax)*high,ay+(by-ay)*high
    end
    local dx, dy = bx-ax, by-ay
    local aa = dx*dx + dy*dy
    if aa <= .01 then return end
    -- A disk is convex. Preserve the original parametric endpoints
    -- for interior segments; leave even near-rim cases to the solver.
    local inner=yardRadius*yardRadius-.000001
    if ax*ax+ay*ay<inner and bx*bx+by*by<inner then
        return ax,ay,ax+dx,ay+dy
    end
    local bb = 2*(ax*dx + ay*dy)
    local cc = ax*ax + ay*ay - yardRadius*yardRadius
    local disc = bb*bb - 4*aa*cc
    if disc < 0 then return end
    local root = math.sqrt(disc)
    local low, high = math.max(0, (-bb-root)/(2*aa)), math.min(1, (-bb+root)/(2*aa))
    if low >= high then return end
    return ax+dx*low, ay+dy*low, ax+dx*high, ay+dy*high
end

-- A single straight edge can cross two quadrant boundaries. Clip each
-- portion with its own mask, joining only continuous visible intervals.
local function clipMini(ax,ay,bx,by,xLimit,yLimit,mask,seekReturn)
    if not mask then return clip(ax,ay,bx,by,xLimit,yLimit) end
    local dx,dy=bx-ax,by-ay
    local xCut=dx~=0 and -ax/dx or 1
    local yCut=dy~=0 and -ay/dy or 1
    if xCut<=0 or xCut>=1 then xCut=1 end
    if yCut<=0 or yCut>=1 then yCut=1 end
    if xCut>yCut then xCut,yCut=yCut,xCut end
    local low=0
    local firstX,firstY,lastX,lastY
    local returnX,returnY,endX,endY
    local inverted=mask:sub(1,1)=="!"
    for i=1,3 do
        local high=i==1 and xCut or i==2 and yCut or 1
        if high>low then
            local middle=(low+high)*.5
            local vertical=ay+dy*middle>=0 and "T" or "B"
            local horizontal=ax+dx*middle>=0 and "R" or "L"
            local match=mask:find(vertical..horizontal,1,true)
                or #mask==1 and (mask==vertical or mask==horizontal)
            local rounded=(not not match)~=inverted
            local lx,ly,hx,hy=ax+dx*low,ay+dy*low,ax+dx*high,ay+dy*high
            local x1,y1,x2,y2
            if rounded then x1,y1,x2,y2=clip(lx,ly,hx,hy,math.min(xLimit,yLimit))
            else x1,y1,x2,y2=clip(lx,ly,hx,hy,xLimit,yLimit) end
            if x1 then
                if returnX then
                    if math.abs(x1-endX)>1e-6 or math.abs(y1-endY)>1e-6 then break end
                    endX,endY=x2,y2
                elseif lastX and (math.abs(x1-lastX)>1e-6 or math.abs(y1-lastY)>1e-6) then
                    if not seekReturn then break end
                    returnX,returnY,endX,endY=x1,y1,x2,y2
                else
                    if not firstX then firstX,firstY=x1,y1 end
                    lastX,lastY=x2,y2
                end
                if not seekReturn and (math.abs(x2-hx)>1e-6 or math.abs(y2-hy)>1e-6) then break end
            elseif (not seekReturn and firstX) or returnX then break end
            low=high
        end
        if high==1 then break end
    end
    return firstX,firstY,lastX,lastY,returnX,returnY,endX,endY
end

-- Clip the four-pixel outer stroke independently. The existing primary
-- centerline is already inset one pixel; changing it would shift the
-- familiar rim exit and the rest of the exact route. The outer stroke
-- needs a further 1.05px for both sides of its width to stay in the mask.
local function placeMinimapStroke(line,x1,y1,x2,y2,scale,X,Y,R,pad,mask)
    local a,b,c,d
    if not Y or mask then
        if x1*x1+y1*y1<=R*R and x2*x2+y2*y2<=R*R then
            return place(line,x1*scale,y1*scale,x2*scale,y2*scale)
        end
        if mask then
            -- A quadrilateral inside one square corner is safe. Near a
            -- rounded seam use only the eroded disk for the extra glow.
            if math.abs(x1)<=X and math.abs(x2)<=X and math.abs(y1)<=Y and math.abs(y2)<=Y then
                if x1*x2>0 and y1*y2>0 and math.min(math.abs(x1),math.abs(y1),math.abs(x2),math.abs(y2))>=pad then
                    local v=y1>=0 and "T" or "B"
                    local h=x1>=0 and "R" or "L"
                    local rounded=(mask:find(v..h,1,true)~=nil or #mask==1 and (mask==v or mask==h))~=(mask:sub(1,1)=="!")
                    if not rounded then return place(line,x1*scale,y1*scale,x2*scale,y2*scale) end
                end
            end
        end
        a,b,c,d=clip(x1,y1,x2,y2,R)
    else
        if math.abs(x1)<=X and math.abs(x2)<=X and math.abs(y1)<=Y and math.abs(y2)<=Y then
            return place(line,x1*scale,y1*scale,x2*scale,y2*scale)
        end
        a,b,c,d=clip(x1,y1,x2,y2,X,Y)
    end
    if a then
        return place(line,x1*scale,y1*scale,x2*scale,y2*scale,a*scale,b*scale,c*scale,d*scale)
    end
    place(line,x1*scale,y1*scale,x2*scale,y2*scale,false)
end

-- The new muted segment may enter a square corner exactly at the axis,
-- beyond the neighboring rounded part. Keep its own thin stroke on the
-- visible side. This only advances along its same signed edge.
local function insetRimEntry(x,y,X,Y,scale,roundLimit)
    local pad=.85/scale
    if x*x+y*y<=(roundLimit-pad)^2 then return x,y end
    local ix,iy=math.abs(x)<=1e-6,math.abs(y)<=1e-6
    local dx,dy=X-x,Y-y
    if not ix and not iy then return x,y end
    if ix and math.abs(dx)<=pad or iy and math.abs(dy)<=pad then return end
    local t=math.max(ix and pad/math.abs(dx) or 0,iy and pad/math.abs(dy) or 0)
    if t<1 then return x+dx*t,y+dy*t end
end

-- The ordinary full draw already has a current native chart fraction.
-- Close enough for either arrival rule, bind it to one contemporary
-- native world/height sample. The fast minimap pass never does this.
function watchedSwitch.staticItemGround(d)
    local r,maps=d.stockStaticItemPoint,C_Map
    if not (r and r.quest==d.quest and r.maps==maps and r.character==AT.char and r.settings==AT.db
        and r.log==C_QuestLog and r.stock==C_SuperTrack and d.origin.map==1449
        and d.selected and d.selected.map==1449 and d.selected.x==r.x and d.selected.y==r.y) then return false end
    local body,forward,vector=UnitPosition,maps.GetWorldPosFromMapPos,CreateVector2D
    local ground,epoch=AT.IsRecoveredWaypointOriginGround,AT.GetSignedOverviewPinEpoch
    if not ordinary(body) or type(body)~="function" then return false end
    local read,px,py,z,area=pcall(body,"player")
    if not (read and finite(px) and finite(py) and finite(z) and finite(area) and area==1 and (px~=0 or py~=0)) then return false end
    local world,pos=call(forward,1449,call(vector,d.origin.x,d.origin.y))
    local x,y=call(padOpenWake.readXY,pos)
    if not (finite(world) and world==1 and finite(x) and finite(y) and (x-px)^2+(y-py)^2<=.10^2
        and call(ground,d.origin,world,x,y,z)==true) then return false end
    local owner,placement=call(epoch)
    return ordinary(owner) and owner==nil and placement==r.epoch and rawequal(epoch,AT.GetSignedOverviewPinEpoch)
        and rawequal(ground,AT.IsRecoveredWaypointOriginGround)
        and rawequal(maps,C_Map) and rawequal(body,UnitPosition) and rawequal(forward,maps.GetWorldPosFromMapPos)
        and rawequal(vector,CreateVector2D) and r.character==AT.char and r.settings==AT.db
        and r.log==C_QuestLog and r.stock==C_SuperTrack
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil
end

local function insideObjectiveArea(d, x, y, distance)
    if not (finite(x) and finite(y) and finite(distance)) then return false end
    local same = arrival and arrival.quest == d.quest and arrival.map == d.origin.map
    if same then
        local dx, dy = (arrival.x-x)*d.w, (arrival.y-y)*d.h
        same = dx*dx + dy*dy <= 4
    end
    -- A turn-in NPC or waypoint is a point, not a 35-yard objective area.
    local precise=d.stockStaticItemPoint and distance<=leaveAreaYards and watchedSwitch.staticItemGround(d)
    if precise and same and (arrival.precisePath~=d.path or arrival.staticObject~=d.stockStaticItemPoint.object) then same=false end
    local point=d.exactObjectPoint==true or precise
    local limit = (scopeTurnIn or scopeWaypoint or d.path.nearbyApproach or point) and (same and 12 or 8)
        or (same and leaveAreaYards or enterAreaYards)
    if distance > limit then
        arrival = nil
        return false
    end
    arrival = {quest=d.quest, map=d.origin.map, x=x, y=y, current71542Graph=d.path.current71542Graph,
        precisePath=precise and d.path or nil,staticObject=precise and d.stockStaticItemPoint.object or nil}
    return true
end

local function remainingWalkingYards(d, candidate, fraction, best, count)
    local endX, endY = offset(d, count)
    if not endX or endX*endX+endY*endY > leaveAreaYards*leaveAreaYards then return math.huge end
    local sum = math.sqrt(best)
    -- Arrival requires the last section of the actual route to be short.
    -- Bound work if a road/path loops, or has missing cross-map geometry.
    local ax, ay = offset(d, candidate)
    if not ax or count-candidate > 35 then return math.huge end
    for i=candidate+1,count do
        local bx, by = offset(d,i)
        if not bx then return math.huge end
        local dx, dy = bx-ax, by-ay
        sum = sum + (i==candidate+1 and (1-fraction) or 1)*math.sqrt(dx*dx+dy*dy)
        if sum > leaveAreaYards then return math.huge end
        ax, ay = bx, by
    end
    return sum
end
local function measureSome(d,count)
    if not measure then measure={next=count-1,suffix={[count]=0},leg={}} end
    local now=GetTime and GetTime() or 0
    if measure.retryAt and now<measure.retryAt then return end
    for _=1,256 do
        local i=measure.next
        if i<1 then return end
        local ax,ay=projectedPoint(d,i)
        local bx,by=projectedPoint(d,i+1)
        if ax and bx then
            local dx,dy=(bx-ax)*d.w,(by-ay)*d.h
            measure.leg[i]=math.sqrt(dx*dx+dy*dy)
            if measure.suffix[i+1] then measure.suffix[i]=measure.leg[i]+measure.suffix[i+1] end
        elseif measure.suffix[i+1] then
            -- An unreadable coordinate does not invalidate the route, and
            -- can recover while it is still selected. Retry only the first
            -- missing suffix segment, never an entire per-frame rebuild.
            local retries=math.min(4,(measure.retries or 0)+1)
            measure.retries=retries
            -- A chart can stay unavailable beyond the initial retries. Keep
            -- this one unresolved edge on a slow cadence instead of giving up
            -- on the distance for the lifetime of the selected walk.
            measure.retryAt=now+(retries<4 and retries*.5 or 4)
            return
        end
        measure.retries,measure.retryAt=nil,nil
        measure.next=i-1
    end
end
local function detailedProgress(d,candidate,fraction,best,count,remain)
    local ax,ay=offset(d,candidate)
    if not ax then return end
    local total, toTurn, turn = math.sqrt(best), nil, nil
    local vx,vy,previous,bend
    local points=d.path.waypoints
    local localLeg=points[candidate].map==d.origin.map
    for i=candidate+1,math.min(count,candidate+32) do
        local bx,by=offset(d,i)
        if not bx then return {remain=remain,turn=turn,toTurn=toTurn,bend=bend} end
        localLeg=localLeg and points[i].map==d.origin.map
        local dx,dy=bx-ax,by-ay
        local len=math.sqrt(dx*dx+dy*dy)
        if len>3 then
            if vx and not turn then
                local dot=vx*dx/len+vy*dy/len
                if dot<.88 then
                    local cross=vx*dy/len-vy*dx/len
                    turn=dot<-.85 and "Turn back" or (cross>0 and "Turn left" or "Turn right")
                    toTurn=total
                    if localLeg and previous==i-1 and turn~="Turn back" then bend=i-1 end
                end
            end
            vx,vy,previous=dx/len,dy/len,i
        end
        total=total+(i==candidate+1 and (1-fraction) or 1)*len
        ax,ay=bx,by
    end
    if not remain and measure and measure.suffix[candidate+1] and measure.leg[candidate] then
        remain=math.sqrt(best)+(1-fraction)*measure.leg[candidate]+measure.suffix[candidate+1]
    elseif not remain and count-candidate<=32 then remain=total end
    return {remain=remain,turn=turn,toTurn=toTurn,bend=bend}
end
-- Static same-chart projection envelope for one rim edge. It bounds
-- every eligible offscreen edge, independently of player or rotation.
-- Cache just one negative-pruning proof in the existing path/chart cache;
-- even a valid proof cannot authorize drawing, progress or arrival.
local function roundRimCannotReturn(d,exitEdge,stop,limit)
    local last=math.min(stop,exitEdge+24)
    local p=projected.rimEnvelope
    if not p or p.edge~=exitEdge or p.last~=last or p.w~=d.w or p.h~=d.h then
        local points,cost=d.path.waypoints,d.path.cumulativeYards
        local start=points[exitEdge+1]
        local x,y=start.x,start.y
        if not frac(x,y) then return false end
        local lowX,highX,lowY,highY=x,x,y,y
        local total=0
        for j=exitEdge+1,last do
            local q=points[j+1]
            local a,b=cost[j],cost[j+1]
            if q.map~=d.origin.map or not frac(q.x,q.y) or not finite(a) or not finite(b) or b<=a then break end
            local dx,dy=(q.x-x)*d.w,(q.y-y)*d.h
            local step=dx*dx+dy*dy
            if step<=.01 then break end
            lowX,highX=math.min(lowX,q.x),math.max(highX,q.x)
            lowY,highY=math.min(lowY,q.y),math.max(highY,q.y)
            total=total+math.sqrt(step)
            if total>=96 then break end -- Include the full final edge.
            x,y=q.x,q.y
        end
        p={edge=exitEdge,last=last,w=d.w,h=d.h,lowX=lowX,highX=highX,lowY=lowY,highY=highY}
        projected.rimEnvelope=p
    end
    local x,y=d.origin.x,d.origin.y
    local h=math.max(0,p.lowX-x,x-p.highX)*d.w
    local v=math.max(0,p.lowY-y,y-p.highY)*d.h
    return h*h+v*v>(limit+.0001)^2
end

-- When the same admitted outdoor walk briefly leaves the minimap and
-- curls back in, show its first returning interval too. It is a separate,
-- muted preview along exact existing edges, not a new line over the gap.
local function mayReturnForNearbyObjective(d)
    local path=d.path
    return selectionSource=="nearby" and not scopeTurnIn and not scopeWaypoint and not scopeGuide
        and not d.caveStaging and not d.recoveredOrigin and not d.minimapRecovering
        and path.roadAware==false and not path.caveLayered and not path.measuredFloorOrigin and not path.signedAlternative
        and not path.nearbyApproach and not path.observedApproach and not path.verifiedTurnInApproach
        and not path.surveyedNarrowOrigin and not path.durotarFloorArc and not path.teldrassilFloorArc
        and not path.freewindApproach and not path.gromgolApproach
end

local function admitsMinimapReturn(d,exitEdge,nearby)
    local path,chart=d.path,d.origin.map
    if not (scopeWaypoint or nearby) or path.caveLayered or path.roadAware~=false or path.measuredFloorOrigin or path.signedAlternative
        or path.nearbyApproach or d.caveStaging or d.recoveredOrigin then return end
    local points,cost=path.waypoints,path.cumulativeYards
    if not ordinary(cost) or type(cost)~="table" or #cost~=#points or cost[1]~=0
        or not finite(path.yards) or cost[#points]~=path.yards or points[exitEdge].map~=chart
        or points[exitEdge+1].map~=chart then return end
    return true
end

local function canPaintMinimapReturn(d,nearby)
    if not nearby then return true end
    -- The full/fast renderers already checked position and ownership.
    -- Recheck the held phase once, only if there is visible geometry to add.
    local log=C_QuestLog
    local held,inside,indoors=call(log and log.IsOnQuest,scopeQuest),call(IsInInstance),call(IsIndoors)
    if not ordinary(held) or held~=true or not ordinary(inside) or inside~=false
        or not ordinary(indoors) or indoors~=false then return end
    if d.path.questSurveyPhase then
        local phase=call(AT.IsQuestSurveyPhaseCurrent,d.path)
        if not ordinary(phase) or phase~=true then return end
    end
    return true
end

local function paintMinimapReturn(d,scale,xLimit,yLimit,mask,used,exitEdge,stop,ax,ay,exitX,exitY,returned,nearby)
    local path,chart=d.path,d.origin.map
    local points,cost=path.waypoints,path.cumulativeYards
    local left=96-math.sqrt((ax-exitX)^2+(ay-exitY)^2)
    if not returned and (left<=0 or not yLimit and roundRimCannotReturn(d,exitEdge,stop,xLimit)) then return used end
    local roundSquared=not yLimit and xLimit*xLimit
    for j=exitEdge+1,stop do
        -- Extra work never requests a cross-chart native projection or
        -- bridges a gap/floor. Stay on the same contiguous signed trace.
        local b=cost[j+1]
        local q=points[j+1]
        local a=cost[j]
        if not finite(a) or not finite(b) or b<=a or q.map~=chart or not frac(q.x,q.y) then break end
        if not returned then
            if left<=0 or j-exitEdge>24 then break end
            if yLimit then
                if math.abs(ax)>xLimit+left or math.abs(ay)>yLimit+left then break end
            elseif ax*ax+ay*ay>(xLimit+left)^2 then break end
        end
        local bx,by=offset(d,j+1)
        if not bx then break end
        local dx,dy=bx-ax,by-ay
        local step=dx*dx+dy*dy
        if step<=.01 then break end
        local x1,y1,x2,y2
        -- On a round mask the minima of outward edges are at their
        -- already-outside beginnings. No boundary intersection to solve.
        if returned or not roundSquared or ax*ax+ay*ay<=roundSquared or ax*dx+ay*dy<0 then
            x1,y1,x2,y2=clipMini(ax,ay,bx,by,xLimit,yLimit,mask)
        end
        if x1 then
            if returned and math.abs(x1-ax)+math.abs(y1-ay)>1e-6
                or not returned and ((x1-ax)^2+(y1-ay)^2>left*left or not canPaintMinimapReturn(d,nearby)) then break end
            used=used+1
            local line=lineFor(used,nearby and 6 or 7)
            place(line,x1*scale,y1*scale,x2*scale,y2*scale)
            returned=true
            if math.abs(x2-bx)>1e-6 or math.abs(y2-by)>1e-6 then break end
        elseif returned then
            break
        else
            left=left-math.sqrt(step)
        end
        ax,ay=bx,by
    end
    return used
end

local function paintMinimap(d, scale, xLimit, yLimit, candidate, fraction, mask)
    local count,limitSquared=#d.path.waypoints,offPathYards^2+.000001
    local used = 0
    local ax,ay=offset(d,candidate)
    local stop=math.min(count-1,candidate+minimapScanBudget-1)
    local hasGap
    local nearby=mayReturnForNearbyObjective(d)
    local margin=1.05/scale
    local gx,gy=xLimit-margin,yLimit and yLimit-margin
    local gr,pad=gy and math.min(gx,gy) or gx,2.05/scale
    -- Dense paths can have many short, verified edges before the rim.
    -- Walk the actual polyline until it exits rather than ending after 30 edges.
    for i=candidate,stop do
        local bx,by=offset(d,i+1)
        if ax and bx then
            if i==candidate then
                ax,ay=ax+(bx-ax)*fraction,ay+(by-ay)*fraction
                -- This short return-to-route lead is visual guidance only:
                -- it does not replace verified terrain or change the ETA.
                if not d.path.explicit71427 and not d.path.sw71542 and not d.path.freewindApproach and not d.path.gromgolApproach
                    and not d.path.current71542Graph and not d.path.caveLayered and ax*ax+ay*ay>.01 and ax*ax+ay*ay<=limitSquared then
                    local a,b,c,e=clipMini(0,0,ax,ay,xLimit,yLimit,mask)
                    local x0,y0=projectedPoint(d,i)
                    local tx,ty=projectedPoint(d,i+1)
                    local join=x0 and tx and {map=d.origin.map,x=x0+(tx-x0)*fraction,y=y0+(ty-y0)*fraction}
                    local signedLead=a and join and scopeWaypoint and d.quest==-1 and d.rawPlayerChart==2521
                        and d.origin.map==2521 and d.path.waypoints[i].map==2521 and d.path.waypoints[i+1].map==2521
                        and d.path.roadAware==false and d.path.navVersion=="NQTDB-dry-multiworld-faction-1"
                        and not (d.recoveredOrigin or d.minimapRecovering or d.metricWitness or d.path.signedAlternative
                            or d.path.nearbyApproach or d.path.observedApproach or d.path.measuredFloorOrigin or d.path.surveyedNarrowOrigin)
                        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
                        and ordinary(MapWiseAPI) and MapWiseAPI==nil
                        and d.freshWorld==2991 and (c-ax)^2+(e-ay)^2<=.000001^2 and d or nil
                    if a and join and (not AT.IsFactionWalkSegmentSafe or AT.IsFactionWalkSegmentSafe(d.origin,join,signedLead)) then
                        used=used+1
                        local leadAlpha=ax*ax+ay*ay<=12^2 and .88 or .58
                        place(lineFor(used,nil,leadAlpha),a*scale,b*scale,c*scale,e*scale)
                    end
                end
            end
            local seekReturn=mask and not hasGap and (scopeWaypoint or nearby)
            -- A high-water trim exactly at the signed vertex leaves a
            -- zero-length first edge. It is not native drawable body
            -- ink, and must not poison the joint mini/world receipt.
            -- Continue the actual next signed edge; no fabricated join.
            local x1,y1,x2,y2,u1,v1,u2,v2
            if ax~=bx or ay~=by then x1,y1,x2,y2,u1,v1,u2,v2=clipMini(ax,ay,bx,by,xLimit,yLimit,mask,seekReturn) end
            if x1 and (x1*scale~=x2*scale or y1*scale~=y2*scale) then
                used=used+1
                if d.path.caveLayered and d.path.waypoints[i+1].advisoryFromPrevious then
                    -- A baked walking adjacency without straight clearance:
                    -- show a short, muted breadcrumb, not a solid shortcut.
                    local stroke=lineFor(used,5)
                    local sx,sy=x1+(x2-x1)*.25,y1+(y2-y1)*.25
                    local tx,ty=x1+(x2-x1)*.75,y1+(y2-y1)*.75
                    placeMinimapStroke(stroke,sx,sy,tx,ty,scale,gx,gy,gr,pad,mask)
                else
                    placeMinimapStroke(lineFor(used),x1,y1,x2,y2,scale,gx,gy,gr,pad,mask)
                end
                -- Two visible portions can belong to one ordinary signed
                -- edge on an oblong mixed mask. Keep a single muted return,
                -- never color the intervening offscreen pixels.
                if math.abs(x2-bx)>1e-6 or math.abs(y2-by)>1e-6 then
                    local admits=not hasGap and admitsMinimapReturn(d,i,nearby)
                    if u1 then u1,v1=insetRimEntry(u1,v1,u2,v2,scale,math.min(xLimit,yLimit)) end
                    if u1 and admits and (u1-x2)^2+(v1-y2)^2<=96^2 then
                        if not canPaintMinimapReturn(d,nearby) then break end
                        used=used+1
                        local line=lineFor(used,nearby and 6 or 7)
                        place(line,u1*scale,v1*scale,u2*scale,v2*scale)
                        if math.abs(u2-bx)<=1e-6 and math.abs(v2-by)<=1e-6 then
                            used=paintMinimapReturn(d,scale,xLimit,yLimit,mask,used,i,stop,bx,by,x2,y2,true,nearby)
                        end
                    elseif admits then
                        used=paintMinimapReturn(d,scale,xLimit,yLimit,mask,used,i,stop,bx,by,x2,y2,false,nearby)
                    end
                    break
                end
            end
        else hasGap=true end
        -- A bad projection breaks only its adjoining segments. Never join
        -- across it, but render later valid edges inside the minimap.
        ax,ay=bx,by
    end
    return used > 0 and used or nil
end

-- Draw from the current physical pose only if it actually lies along
-- the same signed ordinary edge or its contiguous next edge. The stock
-- route trim/high-water stays exactly what the walking renderer found.
local function paintMinimapFromBody(d,scale,xLimit,yLimit,segment,fraction,mask)
    d.bodyPainted,d.cornerPainted=nil,nil
    local bodyCurrent=d.bodyCurrent
    d.bodyCurrent=nil
    if not (scopeWaypoint and finite(d.bodyX) and finite(d.bodyY) and not d.recoveredOrigin
         and not d.minimapRecovering and not d.caveStaging) then
        return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
    end
    local path=d.path
    local points,cost=path.waypoints,path.cumulativeYards
    if path.roadAware~=false or path.signedAlternative or path.measuredFloorOrigin
        or path.nearbyApproach or path.freewindApproach or path.gromgolApproach
        or not ordinary(cost) or type(cost)~="table" or #cost~=#points then
        return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
    end
    local x,y,w,h=d.bodyX,d.bodyY,d.w,d.h
    local origin=d.origin
    local function edge(i,ox,oy)
        local a,b=points[i],points[i+1]
        if not a or not b or a.map~=origin.map or b.map~=origin.map
            or not frac(a.x,a.y) or not frac(b.x,b.y) then return end
        local px,py=(a.x-ox)*w,(a.y-oy)*h
        local dx,dy=(b.x-a.x)*w,(b.y-a.y)*h
        local len=dx*dx+dy*dy
        if len>.01 then
            local f=math.max(0,math.min(1,-(px*dx+py*dy)/len))
            local a,b=px+dx*f,py+dy*f
            return f,a*a+b*b
        end
    end
    local oldT,oldFit=edge(segment,origin.x,origin.y)
    local a,b=cost[segment],cost[segment+1]
    if not oldFit or oldFit>.10^2 or not finite(a) or not finite(b) or b<=a then
        return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
    end
    local cursor=a+(b-a)*fraction
    local best,progress,trailing,junction
    -- Two different positions are still ambiguous. The active edge's
    -- end and next edge's start can name the very same signed corner.
    for i=math.max(1,segment-1),math.min(#points-1,segment+1) do
        local t,fit=edge(i,x,y)
        if fit and fit<=.10^2 then
            if i<segment or not finite(cost[i]) or not finite(cost[i+1]) or cost[i+1]<=cost[i] then
                return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
            end
            if best then
                local corner=points[i]
                local delta=b-cursor
                if not (best==segment and i==segment+1 and progress>=1-1e-8 and t<=1e-8
                    and ((corner.x-x)*w)^2+((corner.y-y)*h)^2<=1e-10
                    and delta>=.15 and delta<=2.5 and math.abs(oldT-fraction)*(b-a)<=.10
                    and finite(d.minimapEpoch) and type(bodyCurrent)=="function"
                    and not (path.surveyedNarrowOrigin or path.questSurveyPhase or path.durotarFloorArc
                        or path.teldrassilFloorArc or path.observedApproach or path.verifiedTurnInApproach
                        or path.verifiedDryFeeder or path.coldForwardWaypoint or path.continentProjectionCarrier
                        or path.openMapCrossZoneProjection)) then
                    return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
                end
                local _,nextFit=edge(i+1,x,y)
                local _,oldFit=edge(segment-2,x,y)
                local first,last=points[segment],points[i+1]
                local vx,vy=(corner.x-first.x)*w,(corner.y-first.y)*h
                local wx,wy=(last.x-corner.x)*w,(last.y-corner.y)*h
                local dot=(vx*wx+vy*wy)/math.sqrt((vx*vx+vy*vy)*(wx*wx+wy*wy))
                if (nextFit and nextFit<=.10^2) or (oldFit and oldFit<=.10^2) or dot>=.88 or dot<=-.65 then
                    return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
                end
                local ax,ay,bx,by,cx,cy=first.x,first.y,corner.x,corner.y,last.x,last.y
                local tail,yards,version=cost[i+1],path.yards,path.navVersion
                junction=function()
                    return rawequal(points,path.waypoints) and rawequal(cost,path.cumulativeYards)
                        and rawequal(points[segment],first) and rawequal(points[i],corner) and rawequal(points[i+1],last)
                        and first.map==origin.map and corner.map==origin.map and last.map==origin.map
                        and first.x==ax and first.y==ay and corner.x==bx and corner.y==by and last.x==cx and last.y==cy
                        and cost[segment]==a and cost[i]==b and cost[i+1]==tail and path.yards==yards and path.navVersion==version
                end
                best,progress=i,0
            else
                local walked=cost[i]+(cost[i+1]-cost[i])*t-cursor
                if walked<.15 or walked>2.5 then
                    -- A readable stock XY can also lead the verified body.
                    -- Restore only the missing head of the very same edge.
                    -- Do not unwind a true trim, a corner, a floor or an owner.
                    if walked>-.15 or walked < -1.75 or i~=segment
                        or math.abs(oldT-fraction)*(b-a)>.10
                        or type(bodyCurrent)~="function" or path.surveyedNarrowOrigin
                        or path.questSurveyPhase or path.durotarFloorArc or path.teldrassilFloorArc
                        or path.observedApproach or path.verifiedTurnInApproach or path.verifiedDryFeeder then
                        return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
                    end
                    trailing=true
                end
                best,progress=i,t
            end
        end
    end
    if not best then return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask) end
    if junction then
        -- The normal fast paint already read both positions. Reuse the
        -- bounded fresh-body check before confirming the original pin.
        local epochRead=AT.GetSignedOverviewPinEpoch
        local native,epoch=call(epochRead)
        if epoch~=d.minimapEpoch or call(bodyCurrent)~=true then
            return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
        end
        local target,owner,raw=call(AT.GetSelectedUserWaypoint)
        local exact=d.selected
        local live,revision=call(epochRead)
        if not (ordinary(target) and type(target)=="table" and exact and target.map==exact.map
            and target.x==exact.x and target.y==exact.y
            and (raw==origin.map and owner==nil and native or raw==nil and ordinary(owner) and type(owner)=="table" and native==nil)
            and exact.map==origin.map and rawequal(native,live) and revision==epoch
            and rawequal(epochRead,AT.GetSignedOverviewPinEpoch) and currentPath==path
            and call(AT.IsActiveTownServiceWaypoint,target)==false
            and (not AT.IsLevelGuideNativeWaypoint or call(AT.IsLevelGuideNativeWaypoint,target)==false)
            and call(AT.DoesPublishedWaypointMatch,path,owner,raw)==true and junction()) then
            return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
        end
    elseif trailing then
        local nav,source=call(AT.GetWalkingNavigationID)
        local target,owner,raw=call(AT.GetSelectedUserWaypoint)
        local exact=d.selected
        if not finite(nav) or nav~=-1 or not ordinary(source) or source~="waypoint"
            or not ordinary(target) or type(target)~="table" or not exact or target.map~=exact.map
            or target.x~=exact.x or target.y~=exact.y
            or call(AT.DoesPublishedWaypointMatch,path,owner,raw)~=true
            or call(bodyCurrent)~=true then
            return paintMinimap(d,scale,xLimit,yLimit,segment,fraction,mask)
        end
    end
    d.origin={map=origin.map,x=x,y=y}
    local shown=paintMinimap(d,scale,xLimit,yLimit,best,progress,mask)
    d.origin=origin
    if shown then
        if junction then d.cornerPainted=true else d.bodyPainted=true end
    end
    return shown
end

-- Local retread paint, not a new route or a new arrival proof. The
-- current sample must fit one already signed earlier edge and be well
-- separated from the nearby forward run. This prevents a short off-side
-- line to the old high-water point from shortcutting a genuine bend.
local function minimapRetread(d,high,highFraction,knownSeg,knownFraction)
    if not high or high<=1 or not finite(highFraction) then return end
    local points=d.path.waypoints
    local function edge(i)
        local a,b=points[i],points[i+1]
        -- This local proof is intentionally same-chart. Never bridge a
        -- missing projection, chart boundary, or movement onto a new floor.
        if not a or not b or a.map~=d.origin.map or b.map~=d.origin.map then return end
        local ax,ay=offset(d,i)
        local bx,by=offset(d,i+1)
        if ax and bx then return ax,ay,bx-ax,by-ay end
    end
    local ax,ay,dx,dy=edge(high)
    if not ax then return end
    local hx,hy=ax+dx*highFraction,ay+dy*highFraction
    local gap=hx*hx+hy*hy
    if gap<6^2 or gap>50^2+.000001 then return end
    -- A parallel/self-intersecting forward branch wins against retreading.
    for j=high,math.min(high+4,#points-1) do
        local x,y,u,v=edge(j)
        if not x then return end
        local n=u*u+v*v
        if n>.001 then
            local floor=j==high and highFraction or 0
            local t=math.max(floor,math.min(1,-(x*u+y*v)/n))
            local a,b=x+t*u,y+t*v
            if a*a+b*b<6^2-.000001 then return end
        end
    end

    local arc=0
    local best,bestFraction,bestDistance,bestBack,matches
    for j=high,math.max(high-12,1),-1 do
        local x,y,u,v=edge(j)
        if not x then break end
        local n=u*u+v*v
        if n>.001 then
            local length=math.sqrt(n)
            local ceil=j==high and highFraction or 1
            local t=math.max(0,math.min(ceil,-(x*u+y*v)/n))
            local a,b=x+t*u,y+t*v
            local distance=a*a+b*b
            local back=arc+(ceil-t)*length
            if distance<=2^2 and back>=8 and back<=46 then
                matches=matches or {}
                matches[j]=back
                -- A real bend, not a straight segment or heading jitter.
                -- The old chord has to disagree with the first signed edge.
                local gx,gy=hx-a,hy-b
                local chord=math.sqrt(gx*gx+gy*gy)
                if t<.999 and chord>=6 and (gx*u+gy*v)<.88*chord*length
                    and (not knownSeg or j==knownSeg and math.abs(t-knownFraction)<.02)
                    and (not bestDistance or distance<bestDistance-.000001) then
                    best,bestFraction,bestDistance,bestBack=j,t,distance,back
                end
            end
            arc=arc+ceil*length
            if arc>46 then break end
        end
    end
    if best and matches then
        for j,back in pairs(matches) do
            -- Compare competing fits to the best edge. Its two adjacent
            -- sampled corners (or short arcs) do not form another branch.
            if math.abs(j-best)>1 and math.abs(back-bestBack)>4.5 then return end
        end
    end
    return best,bestFraction,bestDistance
end


-- Separate the visual start of a real retread from the authoritative
-- forward trim. Only the displayed part of an unchanged signed path is
-- moved; arrival, distance, pin state and routing work keep their scope.
local function worldRetreadPhase()
    local map=WorldMapFrame
    local function off(fn,...)
        local a=call(fn,...)
        return ordinary(a) and a==false
    end
    local visible=ordinary(map) and map and call(map.IsVisible,map)
    local blocked=call(AT.GetWalkingTravelSuspension)
    return ordinary(visible) and visible==true and ordinary(blocked) and blocked==nil
        and off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying) and off(IsFalling)
        and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
end

local function worldRetreadPoint(p)
    return ordinary(p) and type(p)=="table" and finite(p.map) and p.map>0 and frac(p.x,p.y)
        and (p.x~=0 or p.y~=0)
end

local function worldRetreadOwner(d)
    local map=C_Map
    local nav,source=call(AT.GetWalkingNavigationID)
    local target,open,chart=call(AT.GetSelectedUserWaypoint)
    local _,revision=call(AT.GetSignedOverviewPinEpoch)
    local selected=d.selected
    if not (finite(nav) and nav==-1 and ordinary(source) and source=="waypoint" and finite(revision)
        and ordinary(open) and ordinary(chart) and worldRetreadPoint(target) and worldRetreadPoint(selected) and target.map==selected.map
        and target.x==selected.x and target.y==selected.y
        and call(AT.DoesPublishedWaypointMatch,d.path,open,chart)==true
        and call(AT.IsActiveTownServiceWaypoint,target)==false) then return end
    local placed=call(map.HasUserWaypoint)
    if not ordinary(placed) then return end
    if finite(chart) and open==nil then
        local raw=call(AT.GetNativeUserWaypoint)
        if not worldRetreadPoint(raw) or raw.map~=chart or placed~=true
            or call(AT.IsActiveTownServiceWaypoint,raw)~=false then return end
        return revision,chart,nil,raw
    end
    if chart~=nil or not ordinary(open) or type(open)~="table" or placed~=false then return end
    if type(map.GetUserWaypoint)~="function" then return end
    local read,native=pcall(map.GetUserWaypoint)
    if read and ordinary(native) and native==nil then return revision,nil,open,target end
end

-- A short reciprocal turn can be below the ordinary retread distance.
-- Require successive player/stock samples on the outgoing leg, the
-- literal vertex, and the incoming leg. This never changes route trim.
local shortCorner={}
function shortCorner.eligible(d)
    local path,from=d.path,d.origin
    return scopeWaypoint and d.quest==-1 and from.map==d.rawPlayerChart
        and d.freshMaps==C_Map and finite(d.freshX) and finite(d.freshY) and finite(d.freshZ)
        and (d.freshWorld==0 or d.freshWorld==1)
        and not (d.recoveredOrigin or d.metricWitness or d.caveStaging or d.bodyX or d.minimapRecovering)
        and path.roadAware==false and not (path.nearbyApproach or path.observedApproach or path.verifiedTurnInApproach
            or path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.questSurveyPhase or path.verifiedDryFeeder
            or path.durotarFloorArc or path.teldrassilFloorArc or path.gromgolApproach or path.freewindApproach
            or path.signedAlternative or path.coldForwardWaypoint or path.continentProjectionCarrier or path.openMapCrossZoneProjection)
end

function shortCorner.sameSample(a,b)
    return a and b and a.path==b.path and a.origin.map==b.origin.map
        and rawequal(a.freshMaps,b.freshMaps) and rawequal(a.freshBody,b.freshBody)
        and rawequal(a.freshPosition,b.freshPosition) and rawequal(a.freshForward,b.freshForward)
        and a.freshWorld==b.freshWorld and finite(a.freshZ) and finite(b.freshZ)
        and math.abs(a.freshZ-b.freshZ)<=.20
end

function shortCorner.fit(t,i,origin)
    local a,b=t.points[i],t.points[i+1]
    if not worldRetreadPoint(a) or not worldRetreadPoint(b) or a.map~=t.map or b.map~=t.map then return end
    local x,y=(a.x-origin.x)*t.w,(a.y-origin.y)*t.h
    local dx,dy=(b.x-a.x)*t.w,(b.y-a.y)*t.h
    local len=dx*dx+dy*dy
    if len<=.01 then return end
    local f=math.max(0,math.min(1,-(x*dx+y*dy)/len))
    return f,(x+dx*f)^2+(y+dy*f)^2
end

function shortCorner.unique(t,origin,first,second)
    for i=math.max(1,t.high-2),math.min(t.high+1,#t.points-1) do
        local _,fit=shortCorner.fit(t,i,origin)
        if not fit or (fit<=.10^2)~=(i==first or i==second) then return false end
    end
    return true
end

function shortCorner.owner(t,d)
    local map=t.map
    local checked,pin,owner,epoch,kind=pcall(AT.GetManualTaxiWalkingPin,map)
    local native,rev=call(AT.GetSignedOverviewPinEpoch)
    local goal=t.goal
    if not (checked and worldRetreadPoint(pin) and pin.map==map and pin.x==goal.x and pin.y==goal.y
        and d.selected and d.selected.map==map and d.selected.x==goal.x and d.selected.y==goal.y
        and finite(epoch) and epoch==t.epoch and rev==epoch and ordinary(owner) and type(owner)=="table"
        and (kind=="native" and rawequal(native,owner) and call(AT.DoesPublishedWaypointMatch,d.path,nil,map)==true
            or kind=="openmap" and native==nil and call(AT.DoesPublishedWaypointMatch,d.path,owner,nil)==true)) then return end
    local api,addon=OpenMapAPI,OpenMap
    if not (ordinary(api) and ordinary(addon) and rawequal(api,t.api) and rawequal(addon,t.addon)) then return end
    if addon~=nil or api~=nil then
        if not (type(api)=="table" and finite(api.version) and api.version>=7 and ordinary(api.major) and api.major==1
            and type(addon)=="table" and rawequal(addon.GetModule,t.resolve)) then return end
        local mod=call(t.resolve,addon,"worldmap",true)
        local read=ordinary(mod) and type(mod)=="table" and mod.WaypointPoint
        if not ordinary(read) or type(read)~="function" then return end
        local ok,m,x,y,p=pcall(read)
        if not rawequal(mod,call(t.resolve,addon,"worldmap",true)) or not rawequal(mod.WaypointPoint,read)
            or not rawequal(api,OpenMapAPI) or not rawequal(addon,OpenMap) then return end
        if kind=="native" then
            if call(AT.IsNoncompetingOpenMapNativePin,ok,m,x,y,p,pin)~=true then return end
        elseif not (ok and finite(m) and m==map and frac(x,y) and x==pin.x and y==pin.y and ordinary(p) and p==true) then
            return
        end
        if t.owner and (not rawequal(mod,t.module) or not rawequal(read,t.reader)) then return end
        return owner,mod,read
    end
    if kind=="native" then return owner end
end

function shortCorner.current(d,t,now,high,fraction,scale,xLimit,yLimit,mask)
    if not (t and finite(now) and now>=t.at and now-t.at<=.52
        and t.high==high and t.fraction==fraction and shortCorner.eligible(d)
        and currentPath==t.path and d.path==t.path and d.origin.map==t.map
        and t.yards==d.path.yards and t.version==d.path.navVersion and d.w==t.w and d.h==t.h
        and rawequal(d.path.waypoints,t.points) and rawequal(d.path.cumulativeYards,t.costs)
        and #t.points==t.n and #t.costs==t.n and t.costs[t.n]==t.yards
        and rawequal(AT.char,t.character) and rawequal(AT.db,t.db)
        and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and rawequal(d.freshMaps,t.maps) and rawequal(d.freshBody,UnitPosition)
        and rawequal(d.freshPosition,t.maps.GetPlayerMapPosition)
        and rawequal(d.freshForward,t.maps.GetWorldPosFromMapPos)
        and rawequal(C_Map,t.maps) and rawequal(UnitPosition,t.body)
        and rawequal(t.best,t.maps.GetBestMapForUnit) and rawequal(t.position,t.maps.GetPlayerMapPosition)
        and rawequal(t.forward,t.maps.GetWorldPosFromMapPos) and rawequal(t.inverse,t.maps.GetMapPosFromWorldPos)
        and rawequal(t.info,t.maps.GetMapInfo) and rawequal(t.ground,AT.IsRecoveredWaypointOriginGround)
        and rawequal(t.atlas,AT.NQTDB) and rawequal(t.proofRead,AT.ProveReciprocalWaypointSeamTurn)) then return end
    for i=1,3 do
        local x=t.geometry[i]
        local p=t.points[high+i-2]
        if not (rawequal(p,x.p) and p.map==t.map and p.x==x.x and p.y==x.y and t.costs[high+i-2]==x.cost) then return end
    end
    local t0,fit=shortCorner.fit(t,high-1,d.origin)
    if not (fit and fit<=.03^2 and shortCorner.unique(t,d.origin,high-1)) then return end
    local incoming=(1-t0)*(t.geometry[2].cost-t.geometry[1].cost)
    if incoming<.50 or incoming>3.5 or incoming+t.outgoing>=6 then return end
    local before,vertex,after=t.before,t.vertex,t.after
    local wx,wy,z,world=d.freshX,d.freshY,d.freshZ,d.freshWorld
    if not (world==t.world and math.abs(z-vertex.z)<=.20 and math.abs(z-after.z)<=.20
        and (wx-vertex.x)^2+(wy-vertex.y)^2>=.50^2
        and (wx-vertex.x)^2+(wy-vertex.y)^2<=3.5^2) then return end
    if before and ((before.x-wx)^2+(before.y-wy)^2>.03^2 or before.z~=z
        or before.origin.x~=d.origin.x or before.origin.y~=d.origin.y) then return end
    local function off(fn,...)
        local b=call(fn,...)
        return ordinary(b) and b==false
    end
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    if not (ordinary(side) and side==t.side and ordinary(build) and build==t.build
        and call(t.best,"player")==t.map and off(t.maps.IsCityMap,t.map)
        and off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying) and off(IsFalling)
        and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player")
        and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)) then return end
    local row=call(t.info,t.map)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not (ordinary(row) and type(row)=="table" and finite(rawget(row,"mapID")) and rawget(row,"mapID")==t.map
        and finite(rawget(row,"mapType")) and rawget(row,"mapType")==zone
        and finite(rawget(row,"parentMapID")) and rawget(row,"parentMapID")== (d.freshWorld==0 and 1415 or 1414)) then return end
    local owner,provider,reader=shortCorner.owner(t,d)
    if not owner or t.owner and not rawequal(owner,t.owner) then return end
    if not (call(t.ground,after.origin,world,after.x,after.y,after.z)==true
        and call(t.ground,vertex.origin,world,vertex.x,vertex.y,vertex.z)==true
        and call(t.ground,d.origin,world,wx,wy,z)==true) then return end
    local proof=call(t.proofRead,d.origin,world,wx,wy,z,t.geometry[2].p,vertex.x,vertex.y,after.x,after.y,after.z)
    if type(proof)~="function" or call(proof)~=true then return end
    local b,p=call(t.inverse,world,call(CreateVector2D,wx,wy),t.map)
    local u,v
    if ordinary(p) and p then u,v=call(p.GetXY,p) end
    if b~=t.map or not frac(u,v) or ((u-d.origin.x)*d.w)^2+((v-d.origin.y)*d.h)^2>.03^2 then return end
    if not padOpenWake.miniReady() then return end
    local s,l,r,k=minimapBounds(call(Minimap.GetWidth,Minimap),call(Minimap.GetHeight,Minimap),viewYards())
    local rotated=rotateEnabled()
    if s~=scale or l~=xLimit or r~=yLimit or k~=mask or not ordinary(rotated) or rotated~=d.rotating then return end
    if rotated then
        local heading=call(GetPlayerFacing)
        if not finite(heading) or math.abs(math.cos(heading)-d.cosine)>.000001
            or math.abs(math.sin(heading)-d.sine)>.000001 then return end
    end
    local currentOwner,currentProvider,currentReader=shortCorner.owner(t,d)
    if not (rawequal(currentOwner,owner) and rawequal(currentProvider,provider) and rawequal(currentReader,reader)) then return end
    local stock=call(t.position,t.map,"player")
    local x,y
    if ordinary(stock) and stock then x,y=call(stock.GetXY,stock) end
    local read,X,Y,Z,W=pcall(t.body,"player")
    if not (frac(x,y) and x==d.origin.x and y==d.origin.y
        and read and finite(X) and finite(Y) and finite(Z) and finite(W) and W==world
        and (X-wx)^2+(Y-wy)^2<=.03^2 and math.abs(Z-z)<=.10
        and rawequal(AT.char,t.character) and rawequal(AT.db,t.db) and rawequal(C_Map,t.maps)
        and currentPath==d.path and call(t.best,"player")==t.map and call(proof)==true) then return end
    local pin,epoch=call(AT.GetSignedOverviewPinEpoch)
    if epoch~=t.epoch or pin~=nil and not rawequal(pin,owner)
        or not rawequal(AT.char,t.character) or not rawequal(AT.db,t.db) or currentPath~=d.path then return end
    if not t.before then
        t.before={origin=d.origin,x=wx,y=wy,z=z}
        t.owner,t.module,t.reader=owner,provider,reader
    end
    return high-1,t0
end

function shortCorner.note(d,p,now,high,fraction)
    local base=p.minimapData
    local path=d.path
    local points,costs=path.waypoints,path.cumulativeYards
    if not (shortCorner.eligible(d) and shortCorner.sameSample(base,d) and finite(high) and high>1
        and finite(fraction) and fraction>0 and fraction<1 and finite(p.at) and now>p.at and now-p.at<=.30
        and finite(p.minimapEpoch) and rawequal(p.shortCharacter,AT.char) and rawequal(p.shortSettings,AT.db)
        and ordinary(costs) and type(costs)=="table" and #costs==#points and costs[1]==0
        and finite(path.yards) and costs[#costs]==path.yards) then return end
    local a,b,c=points[high-1],points[high],points[high+1]
    local n,j,k=costs[high-1],costs[high],costs[high+1]
    if not (worldRetreadPoint(a) and worldRetreadPoint(b) and worldRetreadPoint(c)
        and a.map==b.map and b.map==c.map and b.map==d.origin.map
        and math.abs(d.origin.x-b.x)*d.w<=.02 and math.abs(d.origin.y-b.y)*d.h<=.02
        and finite(n) and finite(j) and finite(k) and n>=0 and j>n and k>j
        and worldRetreadPoint(d.selected) and d.selected.map==b.map) then return end
    local reached=(k-j)*fraction
    if reached<.50 or reached>3.5 then return end
    local vx,vy=(b.x-a.x)*d.w,(b.y-a.y)*d.h
    local wx,wy=(c.x-b.x)*d.w,(c.y-b.y)*d.h
    local dot=(vx*wx+vy*wy)/math.sqrt((vx*vx+vy*vy)*(wx*wx+wy*wy))
    if not finite(dot) or dot>=.88 or dot<=-.65 then return end
    local maps,addon=C_Map,OpenMap
    local _,build=call(GetBuildInfo)
    local t={at=now,path=path,w=d.w,h=d.h,map=b.map,high=high,fraction=fraction,outgoing=reached,
        n=#points,yards=path.yards,version=path.navVersion,costs=costs,points=points,
        geometry={{p=a,x=a.x,y=a.y,cost=n},{p=b,x=b.x,y=b.y,cost=j},{p=c,x=c.x,y=c.y,cost=k}},
        goal={map=d.selected.map,x=d.selected.x,y=d.selected.y},epoch=p.minimapEpoch,
        world=d.freshWorld,side=p.faction,build=build,character=AT.char,db=AT.db,maps=maps,
        body=d.freshBody,position=d.freshPosition,forward=d.freshForward,info=maps.GetMapInfo,
        inverse=maps.GetMapPosFromWorldPos,best=maps.GetBestMapForUnit,atlas=AT.NQTDB,
        ground=AT.IsRecoveredWaypointOriginGround,proofRead=AT.ProveReciprocalWaypointSeamTurn,
        addon=addon,api=OpenMapAPI,resolve=ordinary(addon) and type(addon)=="table" and addon.GetModule,
        vertex={origin=d.origin,x=d.freshX,y=d.freshY,z=d.freshZ},
        after={origin=base.origin,x=base.freshX,y=base.freshY,z=base.freshZ}}
    if not ordinary(build) or (build~="71139" and build~="71309" and build~="71346")
        or (t.side~="Alliance" and t.side~="Horde") then return end
    local f,s=shortCorner.fit(t,high,base.origin)
    if s and s<=.03^2 and math.abs(f-fraction)*(k-j)<=.08
        and (base.freshX-d.freshX)^2+(base.freshY-d.freshY)^2>=.50^2
        and (base.freshX-d.freshX)^2+(base.freshY-d.freshY)^2<=3.5^2
        and shortCorner.unique(t,base.origin,high) and shortCorner.unique(t,d.origin,high-1,high) then
        return t
    end
end

-- Retread does not pick a target. The ordinary local quest must retain
-- its exact Stock focus, path and visible zone; the final paint also
-- rechecks the established native objective before showing old edges.
local function worldRetreadQuestOwner(d,r)
    local map,maps,stock,log=WorldMapFrame,C_Map,C_SuperTrack,C_QuestLog
    local path,goal,quest=d.path,d.selected,d.quest
    local chart=d.origin and d.rawPlayerChart or r and r.routeMap
    local confirm,epoch=AT.ConfirmAutomaticObjectiveBodyPaint,AT.GetSignedOverviewPinEpoch
    if not (selectionSource=="nearby" and not (scopeWaypoint or scopeGuide or scopeTurnIn)
        and statusQuest==quest and scopeQuest==quest and finite(quest) and quest>0
        and AT.db and AT.db.autoFocus==true and AT.char and AT.char.questSuperOwned==quest
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil and ordinary(map) and map and ordinary(maps) and maps
        and ordinary(stock) and stock and ordinary(log) and log and type(confirm)=="function"
        and worldRetreadPoint(goal) and goal.map==chart and (not d.origin or d.origin.map==chart)
        and path==currentPath and path.navVersion=="NQTDB-dry-multiworld-faction-1" and not (path.verifiedDryFeeder
            or path.continentProjectionCarrier or path.openMapCrossZoneProjection or path.coldForwardWaypoint)
        and call(map.IsVisible,map)==true and call(map.GetMapID,map)==goal.map
        and call(InCombatLockdown)==false and call(stock.IsSuperTrackingQuest)==true
        and call(stock.GetSuperTrackedQuestID)==quest and call(maps.HasUserWaypoint)==false) then return end
    local owner,revision=call(epoch)
    if not ordinary(owner) or owner~=nil or not finite(revision) then return end
    if r and not (r.quest==quest and rawequal(r.map,map) and rawequal(r.view,map.GetMapID)
        and rawequal(r.confirm,confirm) and rawequal(r.epoch,epoch) and rawequal(r.stock,stock)
        and rawequal(r.log,log) and rawequal(r.focus,stock.GetSuperTrackedQuestID)) then return end
    return revision,goal.map,nil,goal,r or {quest=quest,map=map,routeMap=goal.map,view=map.GetMapID,
        confirm=confirm,epoch=epoch,stock=stock,log=log,focus=stock.GetSuperTrackedQuestID}
end

local function visualRetread(d,segment,fraction,best,high,atHigh)
    local path=d.path
    local auto=not scopeWaypoint and selectionSource=="nearby"
    if (not scopeWaypoint and not auto) or best>.10^2 or d.recoveredOrigin or d.metricWitness or d.caveStaging or path.roadAware~=false
        or path.nearbyApproach or path.observedApproach or path.verifiedTurnInApproach
        or path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.questSurveyPhase
        or path.durotarFloorArc or path.teldrassilFloorArc or path.gromgolApproach or path.freewindApproach
        or path.signedAlternative or segment>high or segment==high and fraction>=atHigh then
        worldRetread=nil;return
    end
    local old=worldRetread
    worldRetread=nil
    local sums,points=path.cumulativeYards,path.waypoints
    if not ordinary(sums) or type(sums)~="table" or #sums~=#points then return end
    local a,b=sums[segment],sums[segment+1]
    if not finite(a) or not finite(b) or a<0 or b<=a then return end
    local arc=a+(b-a)*fraction
    local h,n=sums[high],sums[high+1]
    if not finite(h) or not finite(n) or n<=h then return end
    local setback=h+(n-h)*atHigh-arc
    if setback<1.25 or setback>46 or not worldRetreadPhase() then return end
    local actual,progress=minimapRetread(d,high,atHigh,segment,fraction)
    local displayable=actual==segment and math.abs(progress-fraction)<=.02
    local maps,body=C_Map,UnitPosition
    local from=d.origin;local map=from.map
    if type(body)~="function" or not maps or d.rawPlayerChart~=map
        or call(maps.GetBestMapForUnit,"player")~=map or call(maps.IsCityMap,map)~=false then return end
    local now=call(GetTime)
    local side=call(UnitFactionGroup,"player")
    if not (finite(now) and ordinary(side) and (side=="Alliance" or side=="Horde") and AT.char and AT.db) then return end
    local build=select(2,call(GetBuildInfo))
    if not ordinary(build) or (build~="71139" and build~="71309" and build~="71346") then return end
    local revision,stock,open,raw,questOwner
    if auto then revision,stock,open,raw,questOwner=worldRetreadQuestOwner(d,old and old.questOwner)
    else revision,stock,open,raw=worldRetreadOwner(d) end
    if not finite(revision) or not raw then return end
    local info=call(maps.GetMapInfo,map)
    if not ordinary(info) or type(info)~="table" then return end
    local id,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not (finite(id) and id==map and finite(kind) and kind==zone and finite(parent)
        and (parent==1414 or parent==1415)) then return end
    local ok,wx,wy,z,w=pcall(body,"player")
    if not (ok and finite(wx) and finite(wy) and finite(z) and finite(w) and w==(parent==1415 and 0 or 1)
        and (wx~=0 or wy~=0)) then return end
    local function xy(v)
        if ordinary(v) and v then return call(v.GetXY,v) end
    end
    local x,y=xy(call(maps.GetPlayerMapPosition,map,"player"))
    if not frac(x,y) or x~=from.x or y~=from.y or x==0 and y==0 then return end
    local fw,vec=call(maps.GetWorldPosFromMapPos,map,call(CreateVector2D,x,y))
    local ax,ay=xy(vec)
    if not (finite(fw) and fw==w and finite(ax) and finite(ay) and (ax-wx)^2+(ay-wy)^2<=.10^2) then return end
    local back,pos=call(maps.GetMapPosFromWorldPos,w,call(CreateVector2D,wx,wy),map)
    local bx,by=xy(pos)
    if not finite(back) or back~=map or not frac(bx,by)
        or ((bx-x)*d.w)^2+((by-y)*d.h)^2>.10^2
        or call(AT.IsRecoveredWaypointOriginGround,from,w,wx,wy,z)~=true then return end
    local next={path=path,map=map,at=now,arc=arc,i=segment,segment=segment,fraction=fraction,
        body=body,maps=maps,side=side,build=build,world=w,x=wx,y=wy,z=z,u=x,v=y,char=AT.char,db=AT.db,
        revision=revision,stock=stock,open=open,raw={map=raw.map,x=raw.x,y=raw.y},questOwner=questOwner,
        best=maps.GetBestMapForUnit,position=maps.GetPlayerMapPosition,
        forward=maps.GetWorldPosFromMapPos,inverse=maps.GetMapPosFromWorldPos,info=maps.GetMapInfo,
        get=maps.GetUserWaypoint,has=maps.HasUserWaypoint}
    worldRetread=next
    if not displayable or not old or not rawequal(old.path,path) or old.map~=map or old.side~=side or old.build~=build or old.world~=w
        or not rawequal(old.char,next.char) or not rawequal(old.db,next.db)
        or not rawequal(old.maps,maps) or not rawequal(old.body,body) or not rawequal(old.best,next.best)
        or not rawequal(old.position,next.position) or not rawequal(old.forward,next.forward)
        or not rawequal(old.inverse,next.inverse) or not rawequal(old.info,next.info)
        or not rawequal(old.get,next.get) or not rawequal(old.has,next.has)
        or old.revision~=revision or old.stock~=stock or not rawequal(old.open,open)
        or not rawequal(old.questOwner,questOwner) or old.raw.map~=raw.map or old.raw.x~=raw.x or old.raw.y~=raw.y
        or now<=old.at or now-old.at>.52 or math.abs(old.i-segment)>2 then return end
    local delta=old.arc-arc
    local moved=(old.x-wx)^2+(old.y-wy)^2
    -- Two actual scoped positions must walk back along a contiguous
    -- reciprocal leg. A one-tick jump/rotation does not establish it.
    local reverse=delta>=.50 and delta<=8 and moved>=.35^2 and moved<=8^2
    local keep=old.active and math.abs(delta)<=8 and moved<=8^2
    if reverse or keep then
        next.active=true
        return next
    end
end

local function worldRetreadPaint(d,t)
    local now=call(GetTime)
    if not t or not t.active or not rawequal(t,worldRetread) or not finite(now) or now<t.at or now-t.at>.52
        or not worldRetreadPhase() or not rawequal(t.maps,C_Map)
        or not rawequal(t.body,UnitPosition) or not rawequal(t.char,AT.char) or not rawequal(t.db,AT.db)
        or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false
        or not rawequal(t.best,t.maps.GetBestMapForUnit) or not rawequal(t.position,t.maps.GetPlayerMapPosition)
        or not rawequal(t.forward,t.maps.GetWorldPosFromMapPos) or not rawequal(t.inverse,t.maps.GetMapPosFromWorldPos)
        or not rawequal(t.info,t.maps.GetMapInfo) or not rawequal(t.get,t.maps.GetUserWaypoint)
        or not rawequal(t.has,t.maps.HasUserWaypoint) then return end
    local side=call(UnitFactionGroup,"player")
    local map=call(t.best,"player")
    local _,build=call(GetBuildInfo)
    if not ordinary(side) or side~=t.side or not finite(map) or map~=t.map
        or not ordinary(build) or build~=t.build then return end
    local revision,stock,open,raw
    if t.questOwner then revision,stock,open,raw=worldRetreadQuestOwner(d,t.questOwner)
    else revision,stock,open,raw=worldRetreadOwner(d) end
    if revision~=t.revision or stock~=t.stock or not rawequal(open,t.open) or not raw
        or raw.map~=t.raw.map or raw.x~=t.raw.x or raw.y~=t.raw.y then return end
    if t.questOwner and call(t.questOwner.confirm,d.path,d.quest,t.map,raw)~=true then return end
    local point=call(t.position,t.map,"player")
    if not ordinary(point) or not point then return end
    local u,v=call(point.GetXY,point)
    if not frac(u,v) or u~=t.u or v~=t.v then return end
    local ok,x,y,z,w=pcall(t.body,"player")
    return ok and finite(x) and finite(y) and finite(z) and finite(w) and w==t.world
        and z==t.z and (x-t.x)^2+(y-t.y)^2<=.10^2
end

-- Prove a crossing of one missed vertex from the last painted sample.
-- The chord must pass the current endpoint and land on the immediate
-- forward leg. No nearest-leg search, route replacement or extrapolation.
function watchedSwitch.crossHead(d,index,prior,ax,ay,bx,by)
    local p=painted
    local old=p and p.minimapData
    local from=p and (p.minimapOrigin or old and old.origin)
    if not (old and p.snapshot and p.snapshot.path==d.path and old.path==d.path and currentPath==d.path
        and watchedSwitch.ink.livePath==d.path and not AT.RoutePhysicalPending
        and p.status=="routed" and not (d.path.signedAlternative or d.path.roadAware or d.metricWitness or old.metricWitness)
        and p.snapshot.quest==d.quest and p.map==d.origin.map and from and from.map==p.map
        and old.w==d.w and old.h==d.h and old.rawPlayerChart==d.rawPlayerChart
        and (p.minimapSegment or p.snapshot.segment)==index
        and (p.minimapFraction or p.snapshot.fraction)==prior and finite(p.minimapAt)
        and not (p.minimapRecovering or p.detourHold
            or old.displayOnly or old.ownerGap or old.blankChart or old.dualGap or old.blankXY
            or d.blankXY or d.atomicPending)) then return end
    -- A nil/zero parent read is allowed only for two consecutive
    -- signed child poses already accepted by the locked-path reader.
    if old.microOrigin or d.microOrigin then
        if not (old.microOrigin and d.microOrigin and old.firstPath and d.firstPath
            and d.firstChildSource and d.firstChildSource==old.firstChildSource
            and d.firstChildSource==selectionSource and d.rawPlayerChart~=p.map) then return end
    elseif p~=watchedSwitch.ink.committed or p.coldGround or old.recoveredOrigin
        or d.recoveredOrigin or d.coldGround or d.rawPlayerChart~=p.map then return end
    -- Do not join through a chart boundary, a long sampling gap or a
    -- discontinuous body jump. These limits only reject ambiguous spans.
    local points=d.path.waypoints
    if points[index].map~=p.map or points[index+1].map~=p.map or points[index+2].map~=p.map then return end
    local now=call(GetTime)
    if not finite(now) or now<=p.minimapAt or now-p.minimapAt>.5 then return end
    local dx,dy=bx-ax,by-ay
    local px,py=relative(d,from.x,from.y)
    local len=px*px+py*py
    if len<=0 or len>math.min(8,20*(now-p.minimapAt)+.25)^2
        or (px-ax-prior*dx)^2+(py-ay-prior*dy)^2>1
        or bx*dx+by*dy>=0 or (px-bx)*dx+(py-by)*dy>=0 then return end
    local t=(bx*px+by*py)/len
    if t<=0 or t>=1 or (bx-t*px)^2+(by-t*py)^2>1 then return end
    local cx,cy=offset(d,index+2)
    if not cx then return end
    local ex,ey=cx-bx,cy-by
    local n=ex*ex+ey*ey
    -- Keep the two directed edges within 30 degrees. A reversal,
    -- switchback or sharp bend requires an observed approach to the tip.
    local dot=dx*ex+dy*ey
    if dot<=0 or dot*dot<.75*n*(dx*dx+dy*dy) then return end
    local f=-(bx*ex+by*ey)/n
    if f<=0 or f>=1 then return end
    local error2=(bx+f*ex)^2+(by+f*ey)^2
    if error2<=1 then return index+1,f,error2 end
end

function watchedSwitch.followHead(d,index,prior)
    local ax,ay=offset(d,index)
    local bx,by=offset(d,index+1)
    if not ax or not bx then return end
    local dx,dy=bx-ax,by-ay
    local len=dx*dx+dy*dy
    local u=len>0 and math.max(prior,math.min(1,-(ax*dx+ay*dy)/len)) or 1
    local fit=(ax+u*dx)^2+(ay+u*dy)^2
    if fit>1.5^2 and index<#d.path.waypoints-1 and not (d.displayOnly or d.ownerGap or d.blankChart or d.dualGap) then
        local nextIndex,fraction,dist=watchedSwitch.crossHead(d,index,prior,ax,ay,bx,by)
        if nextIndex then return nextIndex,fraction,dist end
    end
    if fit>1.5^2 or d.displayOnly or d.ownerGap or d.blankChart or d.dualGap then
        return index,prior,(ax+prior*dx)^2+(ay+prior*dy)^2
    end
    if u>=1-.000001 and index<#d.path.waypoints-1 then return index+1,0,fit end
    return index,u,fit
end

local function walk(d, scale, xLimit, yLimit, mask)
    local ink=watchedSwitch.ink
    ink.chartRoundoff=d.path==currentPath and d.path.current71542Graph==true and not d.path.caveLayered
        and ink.pixelFrame==frame and currentProjectionMap~=nil and currentProjectionMap~=d.origin.map or nil
    if d.path ~= currentPath then
        local sameGeometry=currentPath and d.path.caveLayered and currentPath.caveLayered
            and currentPath.waypoints==d.path.waypoints
        if d.continues and finite(cursor) and d.continues==currentPath and currentProjectionMap==d.origin.map then
            -- Keep the cursor on the same physical edge. Reproject from
            -- the newly approved vertices; no cross-job pixel cache.
            cursor=math.max(1,cursor-d.skipped)
            if trimSegment and trimSegment>d.skipped then trimSegment=trimSegment-d.skipped
            else trimSegment,trimFraction=nil,nil end
            projected,measure,projectionWaitAt,worldRetread={},nil,nil,nil
            sameGeometry=true
        end
        currentPath=d.path
        if not sameGeometry then cursor,currentProjectionMap=1,nil;worldRetread=nil;trimSegment,trimFraction=nil,nil end
    end
    if currentProjectionMap~=d.origin.map then
        currentProjectionMap,projected,measure,projectionWaitAt=d.origin.map,{},nil,nil
    end
    if d.path.caveLayered then
        -- This suffix is anchored to the live height-selected grid node.
        -- Never use 2-D nearest-segment progress across overlapping floors.
        worldRetread,arrival=nil,nil
        if call(AT.IsCavePathCurrent,d.path)~=true then return nil,"projection" end
        local count=#d.path.waypoints
        if count<2 then return 0,"cave_end" end
        local pose=d.path.caveProgress
        local fraction=pose and pose.fraction or 0
        if not finite(fraction) or fraction<0 or fraction>1 then return nil,"projection" end
        trimSegment,trimFraction,cursor=1,fraction,1
        mapRoute={path=d.path,selected=d.selected,segment=1,fraction=fraction,quest=d.quest,caveLayered=true}
        travelDetail={remain=d.path.caveRemainingYards or d.path.yards}
        if scale then return paintMinimap(d,scale,xLimit,yLimit,1,fraction,mask) end
        return
    end
    local count = #d.path.waypoints
    if count < 2 then worldRetread=nil;return 0 end
    local candidate, fraction, best, cursorFraction, cursorOffsetSquared
    local nearbyIncomplete
    local function scan(first,last,checkLocal)
        for i=first,last do
            local ax, ay = offset(d, i)
            local bx, by = offset(d, i+1)
            if ax and bx then
                local dx, dy = bx-ax, by-ay
                local length = dx*dx + dy*dy
                local t = length > 0 and math.max(0, math.min(1, -(ax*dx+ay*dy)/length)) or 0
                local px, py = ax+t*dx, ay+t*dy
                local d2 = px*px+py*py
                if i==cursor then cursorFraction,cursorOffsetSquared=t,d2 end
                if not best or d2 < best - .001 or (math.abs(d2-best)<=.001 and math.abs(i-cursor)<math.abs(candidate-cursor)) then
                    candidate, fraction, best = i, t, d2
                end
            elseif checkLocal and d.failedProjection
                and (d.failedProjection[i] or d.failedProjection[i+1]) then
                nearbyIncomplete=true
            end
        end
    end
    local backOnGraph=false
    local fixedPath=watchedSwitch.keepPath(d.path) and not d.caveStaging
    if fixedPath then
        -- The only eligible edge is the unconsumed head. A later leg can
        -- cross this one in screen space or on a different level.
        cursor=trimSegment or 1
        local prior=trimFraction or 0
        candidate,fraction,best=watchedSwitch.followHead(d,cursor,prior)
        if not candidate then return nil,"projection" end
    else
    -- Start with the local route to avoid skipping corners at an
    -- intersection. Only widen the search after losing that section.
    local begin,finish=math.max(1,cursor-6),math.min(cursor+7,count-1)
    scan(begin,finish,true)
    -- The strict graph has no player-to-line connector. Even an
    -- interior leg can be completely outside the minimap after a detour.
    -- Use the existing near-leg budget only on ordinary dry walks.
    -- A replacement resets the trim cursor. Check its first sample
    -- against the same dry corridor as subsequent movement, before it
    -- can retire an independently validated, still usable display.
    local committed=ink.plan and ink.committed and ink.committed.snapshot
    local checkSource=trimSegment or committed and committed.path and committed.path~=d.path
        and committed.path.current71542Graph and d.path.roadAware==false
        and not committed.path.caveLayered and not d.path.caveLayered
        and not (d.path.nearbyApproach or d.path.measuredFloorOrigin or d.path.surveyedNarrowOrigin
            or d.path.freewindApproach or d.path.gromgolApproach or d.caveStaging or d.coldGround)
    local checkDetour=best and best>offPathYards^2+.000001 and checkSource and d.path.current71542Graph and d.path.roadAware==false
        and not (d.metricWitness or nearbyIncomplete or d.recoveredOrigin and d.rawPlayerChart==d.origin.map)
        and not (d.path.nearbyApproach or d.path.measuredFloorOrigin or d.path.surveyedNarrowOrigin
            or d.path.freewindApproach or d.path.gromgolApproach or d.caveStaging or d.coldGround)
    local limitSquared=offPathYards^2+.000001 -- coordinate rounding at exactly 10 yd
    -- A validated Stormwind walk fits within .65 yd of a recorded leg.
    -- After missed updates, recover that leg before painting a stale tail.
    if not best or best>limitSquared or (d.path.sw71542 and best>.65^2+.000001) then
        scan(math.max(1,cursor-32),begin-1)
        scan(finish+1,math.min(count-1,cursor+48))
    elseif checkDetour and candidate==finish and finish<count-1 then
        -- Missed frames can leave the player beyond the local scan. Look
        -- for forward progress within the existing recovery window first.
        scan(finish+1,math.min(count-1,cursor+48),true)
    elseif d.path.current71542Graph and candidate==begin and begin>1 and best>.65^2+.000001 then
        -- A reversal can leave the local window while still inside the
        -- 10-yard deviation cap. Only look back, within the existing budget.
        scan(math.max(1,cursor-32),begin-1,true)
    end
    if nearbyIncomplete and (not candidate or candidate<begin or candidate>finish) then
        local now=call(GetTime)
        if finite(now) then
            projectionWaitAt=projectionWaitAt or now
            if now>=projectionWaitAt and now-projectionWaitAt<1.25 then return nil,"projection" end
        end
        if not (d.displayOnly or d.blankChart or d.ownerGap or d.dualGap) then
            if AT.ReplanQuestWalking then AT.ReplanQuestWalking(d.path)
            elseif AT.CancelQuestWalking then AT.CancelQuestWalking() end
        end
        return
    end
    if not candidate then return end
    -- A near-tie with a later, nonadjacent edge can be cross-track
    -- sampling drift on a tight switchback; advancing the trim there
    -- cannot be undone. Keep the current edge only while both fits are
    -- within the small tolerance. Ordinary turns and clear rejoins win.
    if candidate>cursor+1 and cursorOffsetSquared and cursorOffsetSquared<=9
        and math.sqrt(cursorOffsetSquared)-math.sqrt(best)<=1 then
        candidate,fraction,best=cursor,cursorFraction,cursorOffsetSquared
    end
    local detached=checkDetour and best>limitSquared
    if d.path.current71542Graph and checkSource and not (d.metricWitness or nearbyIncomplete)
        and (not d.recoveredOrigin or d.rawPlayerChart~=d.origin.map)
        and (trimSegment and (candidate<trimSegment or candidate==trimSegment and fraction<trimFraction)
            or detached or candidate==1 and fraction==0 and best>12^2)
        and d.path.waypoints[candidate].map==d.origin.map and d.path.waypoints[candidate+1].map==d.origin.map then
        -- Origin admission already checked the terrain. Do not move a trim
        -- backwards on a missing body or loading height.
        local ok,x,y,z,w=pcall(UnitPosition,"player")
        watchedSwitch.diag.body(ok,x,y,z,w)
        backOnGraph=ok and finite(x) and finite(y) and (x~=0 or y~=0) and finite(z) and z~=0 and finite(w)
    end
    -- Ask the normal planner for a fresh trace instead of joining
    -- the player to the old one or advancing a detached cursor.
    if best > limitSquared or backOnGraph and (detached or candidate==1 and fraction==0 and best>12^2) then
        local old=ink.committed
        -- Ordinary current signed ground-route deviation can wait until
        -- 50 yards. This never extends the 10-yard connector or private
        -- credit witness: outside the signed corridor old ink is only a
        -- display buffer, without a fabricated lead or current ETA.
        if best<=50^2+.000001 and old and old.snapshot and old.snapshot.path==d.path
            and old==painted and checkSource and d.path.current71542Graph and d.path.roadAware==false
            and not (scopeWaypoint or d.displayOnly or d.blankChart or d.blankXY or d.ownerGap or d.dualGap
                or d.metricWitness or nearbyIncomplete or d.recoveredOrigin or d.coldGround
                or d.path.caveLayered or d.path.nearbyApproach or d.path.measuredFloorOrigin
                or d.path.surveyedNarrowOrigin or d.path.freewindApproach or d.path.gromgolApproach or d.caveStaging)
            and ink.questSource(selectionSource) then
            -- This branch only returns a candidate; it performs no new
            -- native painter write. holdMovementDetour independently
            -- proves the full owner/ground/marker/component before any
            -- reproject setter and rechecks it before public state.
            d.movementFit=best
            projectionWaitAt=nil
            return nil,"corridor-hold"
        end
        watchedSwitch.diag.reject("walk-off-corridor-replan")
        -- An adjacent chart can transiently fail to project its vertices.
        -- A distant visible segment cannot prove deviation while a local
        -- edge is unreadable; allow one bounded recovery without painting it.
        local now=call(GetTime)
        if nearbyIncomplete and finite(now) then
            projectionWaitAt=projectionWaitAt or now
            if now>=projectionWaitAt and now-projectionWaitAt<1.25 then return nil,"projection" end
        else
            projectionWaitAt=nil
        end
        if not (d.displayOnly or d.blankChart or d.ownerGap or d.dualGap) then
            if AT.ReplanQuestWalking then AT.ReplanQuestWalking(d.path)
            elseif AT.CancelQuestWalking then AT.CancelQuestWalking() end
            return nil,"corridor-replan"
        end
        return
    end
    end
    projectionWaitAt=nil
    if not (d.displayOnly or d.blankChart or d.ownerGap or d.dualGap) and AT.NoteQuestWalkingProgress then AT.NoteQuestWalkingProgress(d.path,d.origin,math.sqrt(best),candidate) end
    cursor = candidate
    local remain
    local costs,full=d.path.cumulativeYards,d.path.yards
    if ordinary(costs) and type(costs)=="table" and finite(full) and full>0 and #costs==count
        and finite(costs[1]) and costs[1]==0 and finite(costs[count]) and costs[count]==full then
        local a,b=costs[candidate],costs[candidate+1]
        if finite(a) and finite(b) and a>=0 and b>a and b<=full then
            remain=math.sqrt(best)+full-(a+(b-a)*fraction)
        end
    end
    if not remain then measureSome(d,count) end -- Existing provider or invalid/missing cost metadata.
    travelDetail = detailedProgress(d,candidate,fraction,best,count,remain)
    d.turnFit=best
    local targetX, targetY
    if d.selected and d.selected.map == d.origin.map and frac(d.selected.x,d.selected.y) then
        targetX,targetY = d.selected.x,d.selected.y
    else
        targetX,targetY = projectedPoint(d,count)
    end
    local remaining = remainingWalkingYards(d,candidate,fraction,best,count)
    if d.path.gromgolApproach and not d.recoveredOrigin then
        local ox,oy=offset(d,count)
        if ox and ox*ox+oy*oy<=6^2 then
            arrival=nil
            return 0,"zeppelin_staging"
        end
    end
    if d.path.sw71542 and scopeWaypoint then
        arrival=nil
        if remaining<=.8 then return 0,"sw_end" end
    elseif d.recoveredOrigin or d.metricWitness then arrival=nil
    elseif d.path.freewindApproach or d.path.gromgolApproach then
        arrival=nil
        if remaining<=6 then return 0,d.path.gromgolApproach and "zeppelin_staging" or "lift_staging" end
        local approach=d.path.freewindApproach
        -- The signed lower dry stop can be in front of the bounded progress
        -- scan after a missed refresh. It is not the pin or a lift platform.
        if ordinary(approach) and type(approach)=="table" and approach.stage==1
            and scopeWaypoint and d.quest==-1 and d.rawPlayerChart==1441 and d.origin.map==1441
            and not d.metricWitness and d.path.roadAware==false and worldRetreadPoint(d.selected)
            and d.selected.map==1441 and d.path.waypoints[count].map==1441 then
            local ox,oy=offset(d,count)
            if ox and ox*ox+oy*oy<=6^2 then
                local revision,chart,owner,pin=worldRetreadOwner(d)
                local proof=AT.GetFreewindWalkStageAt
                if revision and (chart==1441 or owner and chart==nil) and worldRetreadPoint(pin)
                    and pin.map==1441 and pin.x==d.selected.x and pin.y==d.selected.y then
                    local isPad=AT.IsOpenMapPadSurfaceActive
                    local pad=call(isPad)
                    if not ordinary(pad) then pad=nil end
                    local addon,api=OpenMap,OpenMapAPI
                    local get=ordinary(addon) and type(addon)=="table" and addon.GetModule
                    local mod=not owner and pad==true and call(get,addon,"worldmap",true)
                    local read=ordinary(mod) and type(mod)=="table" and mod.WaypointPoint
                    local echo=AT.IsNoncompetingOpenMapNativePin
                    local function uncontested()
                        if owner or pad==false then return true end
                        if not (pad==true and ordinary(read) and type(read)=="function"
                            and rawequal(addon,OpenMap) and rawequal(api,OpenMapAPI)
                            and rawequal(get,addon.GetModule) and rawequal(mod,call(get,addon,"worldmap",true))
                            and rawequal(read,mod.WaypointPoint) and rawequal(echo,AT.IsNoncompetingOpenMapNativePin)) then return false end
                        local ok,a,b,c,h=pcall(read)
                        return call(echo,ok,a,b,c,h,pin)==true
                    end
                    if uncontested() then
                        local stage,still=call(proof,d.origin,d.selected,d.path)
                        if stage=="lower" and rawequal(proof,AT.GetFreewindWalkStageAt) then
                            local now,raw,current,target=worldRetreadOwner(d)
                            if now==revision and raw==chart and rawequal(current,owner) and worldRetreadPoint(target)
                                and target.map==pin.map and target.x==pin.x and target.y==pin.y
                                and rawequal(isPad,AT.IsOpenMapPadSurfaceActive) and rawequal(pad,call(isPad)) and uncontested()
                                and call(still)==true then return 0,"lift_staging" end
                        end
                    end
                end
            end
        end
    elseif not d.caveStaging and insideObjectiveArea(d,targetX,targetY,remaining) then return 0 end
    if not targetX or not targetY or remaining==math.huge then arrival = nil end
    -- A revalidated dry walk can regain an earlier part of its own trace.
    -- Use cumulative distance to ignore corner jitter. Only rewind on a
    -- close fit to an existing same-chart leg, never add a player connector.
    if not trimSegment or candidate>trimSegment or candidate==trimSegment and fraction>trimFraction then
        trimSegment,trimFraction=candidate,fraction
    elseif (d.path.sw71542 or backOnGraph) and remain and best<=.65^2+.000001 then
        local high=costs[trimSegment]+(costs[trimSegment+1]-costs[trimSegment])*trimFraction
        local live=costs[candidate]+(costs[candidate+1]-costs[candidate])*fraction
        if high-live>.65+.000001 then trimSegment,trimFraction=candidate,fraction end
    end
    local liveSegment,liveFraction=candidate,fraction
    candidate,fraction=trimSegment,trimFraction
    mapRoute={path=d.path, selected=d.selected, segment=candidate, fraction=fraction, quest=d.quest,caveStaging=d.caveStaging}
    if scopeTurnIn and selectionSource=="turn-in" and d.path.nearbyApproach==true
        and not (d.path.verifiedTurnInApproach or d.path.observedApproach or d.path.roadAware
            or d.path.freewindApproach or d.path.gromgolApproach or d.path.measuredFloorOrigin
            or d.path.surveyedNarrowOrigin or d.path.signedAlternative or d.path.verifiedDryFeeder
            or d.caveStaging or d.recoveredOrigin or d.coldGround or d.metricWitness or d.readyBody)
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil and d.rawPlayerChart==d.origin.map then
        -- Use the chart's existing walking dimensions and the actual last
        -- dry vertex. This is a caption witness, not a route or arrival test.
        local goal,last=d.selected,d.path.waypoints[count]
        if worldRetreadPoint(goal) and worldRetreadPoint(last)
            and goal.map==d.rawPlayerChart and last.map==goal.map then
            local gap=((goal.x-last.x)*d.w)^2+((goal.y-last.y)*d.h)^2
            if gap>3^2 and gap<=16^2 then mapRoute.turnInApproachOnly=true end
        end
    end
    if d.zeroAuto then mapRoute.zeroAutoOrigin={map=d.origin.map,x=d.origin.x,y=d.origin.y} end
    mapRoute.metricWitness=d.metricWitness
    if not fixedPath and not d.path.explicit71427 and not d.path.sw71542 then
        mapRoute.worldRetread=visualRetread(d,liveSegment,liveFraction,best,candidate,fraction)
    end
    if not scale then return end -- World-map snapshot does not need a drawable minimap.
    -- A real reversal can put the high-water trim beyond the safe join cap.
    -- Repaint the verified retread only on the minimap; keep world progress,
    -- arrival, ETA and the selected route based on their original evidence.
    if best<=offPathYards^2+.000001 and (liveSegment<candidate or liveSegment==candidate and liveFraction<fraction) then
        local a,b=offset(d,candidate)
        local c,e=offset(d,candidate+1)
        if a and c then
            local jx,jy=a+(c-a)*fraction,b+(e-b)*fraction
            local limit=offPathYards
            if jx*jx+jy*jy>limit^2+.000001 then
                candidate,fraction=liveSegment,liveFraction
                d.minimapRecovering=true
            elseif best<=2^2 and minimapRetread(d,candidate,fraction,liveSegment,liveFraction) then
                candidate,fraction=liveSegment,liveFraction
                d.minimapRecovering=true
            end
        end
    end
    d.minimapSegment,d.minimapFraction=candidate,fraction
    local proof=painted and painted.shortProven
    if proof and not d.minimapRecovering then
        local leg,pct=shortCorner.current(d,proof,call(GetTime),trimSegment,trimFraction,scale,xLimit,yLimit,mask)
        if leg then
            local count=paintMinimap(d,scale,xLimit,yLimit,leg,pct,mask)
            if count then d.shortProven=proof;return count end
        end
    end
    return paintMinimapFromBody(d,scale,xLimit,yLimit,candidate,fraction,mask)
end

local function pointOK(map,x,y)
    return finite(map) and map>0 and frac(x,y) and (x~=0 or y~=0)
end

local function routeObjectivePoint(quest,map,x,y)
    return pointOK(map,x,y) and (not AT.IsCompletedNativeQuestObjectivePoint
        or AT.IsCompletedNativeQuestObjectivePoint(quest,map,x,y)~=true)
end

function AT.GetNativeQuestRoutePointForMap(quest,map)
    if not finite(quest) or not finite(map) or not C_SuperTrack or not C_Navigation then return end
    local selected=call(C_SuperTrack.GetSuperTrackedQuestID)
    local owns=call(C_SuperTrack.IsSuperTrackingQuest)
    if not (finite(selected) and selected==quest and ordinary(owns) and owns==true) then return end
    local kind=call(C_SuperTrack.GetHighestPrioritySuperTrackingType)
    local types=Enum and Enum.SuperTrackingType
    if types and types.Quest~=nil and (not ordinary(kind) or kind~=types.Quest) then return end
    for _,name in ipairs({"IsSuperTrackingCorpse","IsSuperTrackingUserWaypoint","IsSuperTrackingMapPin","IsSuperTrackingContent"}) do
        local other=call(C_SuperTrack[name])
        if not ordinary(other) or other==true then return end
    end
    local x,y=call(C_Navigation.GetNextWaypointForMap,map)
    if routeObjectivePoint(quest,map,x,y) then return x,y end
end

local function nativeOrParentPoint(quest)
    if not C_Map or not C_QuestLog then return end
    local map=call(C_Map.GetBestMapForUnit,"player")
    for _=1,4 do
        if not finite(map) or map<=0 then break end
        local x,y=AT.GetNativeQuestRoutePointForMap(quest,map)
        if pointOK(map,x,y) then return map,x,y,"native waypoint" end
        x,y=call(C_QuestLog.GetNextWaypointForMap,quest,map)
        if routeObjectivePoint(quest,map,x,y) then return map,x,y,"quest waypoint" end
        if _>1 then
            local rows=call(C_QuestLog.GetQuestsOnMap,map)
            if ordinary(rows) and type(rows)=="table" then
                for _,item in ipairs(rows) do
                    if ordinary(item) and type(item)=="table" and finite(item.questID) and item.questID==quest
                        and routeObjectivePoint(quest,map,item.x,item.y) then return map,item.x,item.y,"parent-map quest POI" end
                end
            end
        end
        local info=call(C_Map.GetMapInfo,map)
        if not ordinary(info) or type(info)~="table" or not finite(info.parentMapID) or info.parentMapID==map then break end
        map=info.parentMapID
    end
end

local function metaFor(quest)
    if scopeWaypoint and quest==scopeQuest then
        if not AT.GetSelectedUserWaypoint then return {} end
        local p,owner,chart,gap,raw=AT.GetSelectedUserWaypoint()
        if not p then return {} end
        local service=call(AT.IsActiveTownServiceWaypoint,p)
        -- Keep direct native coordinates distinct from converted charts,
        -- nearby services and third-party pins. Reuse the existing sample.
        local exact=service==false and owner==nil and gap==nil and finite(chart)
            and chart==p.map and ordinary(raw) and type(raw)=="table"
            and raw.map==chart and raw.x==p.x and raw.y==p.y
        return {map=p.map,x=p.x,y=p.y,source="native waypoint",
            service=service==true,exactNative=exact}
    end
    local now=GetTime and GetTime() or 0
    local turnIn=AT.IsQuestTurnInNavigation and AT.IsQuestTurnInNavigation(quest) or false
    if metadata and metadata.quest==quest and metadata.turnIn==turnIn and now-metadata.when<.5
        and (not turnIn or metadata.map) then return metadata end
    metadata={quest=quest,when=now,turnIn=turnIn}
    if AT.GetFocusedQuestRoutePoint then
        local ok,id,map,x,y,source=pcall(AT.GetFocusedQuestRoutePoint)
        if ok and id==quest and ordinary(source) and source=="riverglades-work-unresolved" then return metadata end
        if ok and id==quest and finite(map) and frac(x,y) then
            if pointOK(map,x,y) then
                metadata.map,metadata.x,metadata.y,metadata.source=map,x,y,(turnIn and (source or "verified turn-in") or "native quest coordinates")
                -- The nearest recorded area need not be the solver's chosen
                -- spot. Preserve the raw point, but keep its origin for GPS.
                if not turnIn and ordinary(source) and source=="observed objective area" then
                    metadata.recordedArea=true
                end
            end
        end
    end
    if not metadata.map and not turnIn then metadata.map,metadata.x,metadata.y,metadata.source=nativeOrParentPoint(quest) end
    return metadata
end

function AT.IsCompletedObjectiveRouteAwaitingMarker(quest)
    local ink=watchedSwitch.ink
    local s=ink.switchFront
    return s and (s.completionGap==true and s.awaitingMarker==true and s.quest==quest
            or s.oldCompletionGap==true and s.oldAwaitingMarker==true and s.r.quest==quest)
        and s.r==ink.presentation and s.p==ink.committed and s.r.path==ink.livePath or false
end

function AT.GetQuestRouteDisplayPoint(quest)
    if AT.RoutePhysicalPending then return end
    if not finite(quest) or quest<=0 or AT.IsCompletedObjectiveRouteAwaitingMarker(quest)
        or call(AT.IsConfirmedFailedSelectedQuestRoute,quest)==true then return end
    local m=metaFor(quest)
    return m.map,m.x,m.y,m.source
end

local function yardEstimate(meta)
    if not meta.map or (not meta.service and IsIndoors and IsIndoors())
        or (IsInInstance and IsInInstance()) or not C_Map then return end
    local source=C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not finite(source) then return end
    local function outdoor(map)
        local info=C_Map.GetMapInfo and C_Map.GetMapInfo(map)
        if not C_Map.GetMapInfo then return source==meta.map end
        return info and ordinary(info.mapType) and info.mapType==(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
    end
    if meta.service and not outdoor(source) then
        -- Some towns report an outdoor micro-map as the best map even
        -- though the native client exposes the player on the parent zone.
        for _=1,6 do
            local info=call(C_Map.GetMapInfo,source)
            local kind=info and info.mapType
            local parent=info and info.parentMapID
            if kind~=(Enum and Enum.UIMapType and Enum.UIMapType.Micro or 5)
                or not finite(parent) or parent<=0 or parent==source then break end
            source=parent
            if outdoor(source) then break end
        end
    end
    if not outdoor(source) then return end
    local targetInfo=C_Map.GetMapInfo and C_Map.GetMapInfo(meta.map)
    local kind=targetInfo and targetInfo.mapType
    if not outdoor(meta.map) and not (source~=meta.map and (kind==1 or kind==2)) then return end
    local pos=C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(source,"player")
    if not ordinary(pos) or not pos then return end
    local px,py=pos:GetXY()
    if not frac(px,py) or (px==0 and py==0) then return end
    local dx,dy
    if source==meta.map then
        local w,h=routeMapSize(source)
        if finite(w) and finite(h) and w>0 and h>0 then dx,dy=(meta.x-px)*w,(meta.y-py)*h end
    end
    if not dx and CreateVector2D and C_Map.GetWorldPosFromMapPos then
        local a,ap=C_Map.GetWorldPosFromMapPos(source,CreateVector2D(px,py))
        local b,bp=C_Map.GetWorldPosFromMapPos(meta.map,CreateVector2D(meta.x,meta.y))
        if not finite(a) or not finite(b) or a~=b or not ordinary(ap) or not ordinary(bp) or not ap or not bp then return end
        -- C_Map world X points north and world Y points west.
        local ax,ay=ap:GetXY()
        local bx,by=bp:GetXY()
        if not (finite(ax) and finite(ay) and finite(bx) and finite(by)) then return end
        dx,dy=ay-by,ax-bx
    end
    if not dx then return end
    return math.sqrt(dx*dx+dy*dy),dx,dy,{map=source,x=px,y=py}
end
local function setHudLabel(region,text)
    if region.lastATText~=text then region:SetText(text);region.lastATText=text end
end

local function distanceStatus(blockedOrigin,blockedOwner,blockedEpoch,blockedPin)
    if watchedSwitch.frozenInk then return end
    if not statusQuest or routeStatus=="disabled" or routeStatus=="no_quest" or routeStatus=="interior" or routeStatus=="not_walking" or routeStatus=="position_conflict" or routeStatus=="floor_unknown" or routeStatus=="cave_approach" or routeStatus=="objective_approach" or routeStatus=="loading" or routeStatus=="objective_missing" or routeStatus=="replan" or routeStatus=="planning" then return end
    if routeStatus=="sw_local" or routeStatus=="sw_end" or routeStatus=="sw_sector" then return end
    if routeStatus=="routed" and mapRoute and mapRoute.path and mapRoute.path.swApproach then
        distanceSource="verified approach only"
        return
    end
    if routeStatus=="arrival" or routeStatus=="cave_staging" then return end
    if (routeStatus=="routed" or routeStatus=="road") and travelDetail and finite(travelDetail.remain) then
        distanceSource=currentPath and (currentPath.current71542Approach or currentPath.genericApproach) and "walk to verified approach" or "walking path"
        return travelDetail.remain,false
    end
    if statusQuest==10 and call(AT.GetScrimshankStagingTarget,10,1446) then return end
    local meta=metaFor(statusQuest)
    local ok,yards,dx,dy,from=pcall(yardEstimate,meta)
    -- A readable current native pin can remain useful even when the current
    -- walking provider declines the chart or endpoint. Show direction
    -- and horizontal map range, not a pretend walking distance or line.
    -- Never substitute a stale service marker for a newly placed pin.
    if scopeWaypoint and statusQuest==-1 and selectionSource=="waypoint" and (meta.service or meta.exactNative)
        and not (meta.exactNative and ok and finite(yards) and yards<.5)
        and not (mapRoute or travelDetail) and (routeStatus=="provider_missing"
            or routeStatus=="offmesh" or routeStatus=="unreachable") then
        local pin=call(C_Map and C_Map.GetUserWaypoint)
        if ordinary(pin) and type(pin)=="table" and finite(pin.uiMapID) and pin.uiMapID==meta.map
            and ordinary(pin.position) and pin.position then
            local x,y=call(pin.position.GetXY,pin.position)
            local live=call(C_Map.GetBestMapForUnit,"player")
            if finite(x) and finite(y) and math.abs(x-meta.x)<.0001 and math.abs(y-meta.y)<.0001
                and finite(live) and live==meta.map then
                local direction=""
                if ok and finite(yards) and yards>=.5 and finite(dx) and finite(dy) and from and from.map==meta.map then
                    local ax,ay=math.abs(dx),math.abs(dy)
                    local vertical=ay>=ax*.414214 and (dy<0 and "N" or "S") or ""
                    local horizontal=ax>=ay*.414214 and (dx<0 and "W" or "E") or ""
                    direction=vertical..horizontal
                    distanceSource="direct map coordinates (not a walking route)"
                    return yards,true,nil,nil,nil,direction
                end
                distanceSource="destination pin only"
                return nil,nil,nil,nil,nil,direction
            end
        end
        -- Retain existing non-service cross-chart estimate behavior; no
        -- native pin-only label is authorized for a different/opaque pin.
        if meta.service then return end
    end
    if ok and finite(yards) then
        distanceSource="map coordinates"
        -- A local XY estimate can round to zero without a verified walk or
        -- usable arrival proof. Do not present that as route distance.
        local nearUnverified=scopeWaypoint and statusQuest==-1 and selectionSource=="waypoint"
            and meta.exactNative and from and from.map==meta.map and yards<.5
            and routeStatus=="provider_missing" and not mapRoute and not travelDetail
        local direct=scopeWaypoint and statusQuest==-1 and selectionSource=="waypoint"
            and meta.exactNative and from and (from.map~=meta.map or (routeStatus=="planning" or routeStatus=="unreachable") and yards>=.5)
        -- A typed refusal is not a distance along a walk. Accept only
        -- the same observed native placement and position sampled by this
        -- draw, never an unsolved replacement or an inferred faction cause.
        if blockedOwner and meta.exactNative and not (mapRoute or travelDetail)
            and routeStatus=="hostile_settlement" and scopeWaypoint and statusQuest==-1 and selectionSource=="waypoint"
            and from and from.map==blockedOrigin.map and from.x==blockedOrigin.x and from.y==blockedOrigin.y
            and meta.map==from.map and meta.map==blockedPin.map and meta.x==blockedPin.x and meta.y==blockedPin.y then
            local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
            if rawequal(owner,blockedOwner) and epoch==blockedEpoch and owner.epoch==epoch
                and rawequal(owner.placement,blockedPin) and rawequal(owner.maps,C_Map) and rawequal(owner.owner,AT.char) then
                local version,build=call(GetBuildInfo)
                if ordinary(version) and version=="1.60.1" and ordinary(build)
                    and (build=="71139" or build=="71309" or build=="71346") then
                    return yards,true,direct,nearUnverified,true
                end
            end
        end
        return yards,true,direct,nearUnverified
    end
    if not scopeTurnIn and not scopeWaypoint and not (IsIndoors and IsIndoors()) and C_QuestLog then
        local sq,same=call(C_QuestLog.GetDistanceSqToQuest,statusQuest)
        if finite(sq) and sq>0 and ordinary(same) and same==true then
            distanceSource="native quest distance"
            return math.sqrt(sq),true
        end
    end
end

local function meterOffset()
    local clock=TimeManagerClockButton
    if not (clock and clock.IsVisible and clock:IsVisible() and clock.GetTop and clock.GetCenter
        and clock.GetEffectiveScale and Minimap.GetBottom and Minimap.GetCenter and Minimap.GetEffectiveScale) then return 5 end
    local top,center=clock:GetTop(),clock:GetCenter()
    local bottom,mapCenter=Minimap:GetBottom(),Minimap:GetCenter()
    local cScale,mScale=clock:GetEffectiveScale(),Minimap:GetEffectiveScale()
    local w,h=Minimap:GetWidth(),Minimap:GetHeight()
    if not (finite(top) and finite(center) and finite(bottom) and finite(mapCenter)
        and finite(cScale) and finite(mScale) and mScale>0 and finite(w) and finite(h)) then return 5 end
    local scale=cScale/mScale
    local clockOffset=top*scale-bottom
    if math.abs(center*scale-mapCenter)>w*.27 or clockOffset< -24 or clockOffset>h*.25 then return 5 end
    return math.max(2,clockOffset+2)
end

local function clearTurnCue()
    if meter and meter.turnCueVisible then
        meter.turnCue:Hide()
        meter.turnCueVisible=nil
    end
end

local function showTurnCue(cue,segment,fraction,resize)
    if not (cue and finite(segment) and segment<cue.index and finite(fraction)
        and fraction>=0 and fraction<=1) then clearTurnCue();return end
    local cost=cue.path.cumulativeYards
    local a,b,at=cost[segment],cost[segment+1],cost[cue.index]
    if not (finite(a) and finite(b) and finite(at) and b>a and at>=b) then clearTurnCue();return end
    local left=at-(a+(b-a)*fraction)
    local width=resize and call(Minimap.GetWidth,Minimap)
    if left<=0 or left>55 or resize and (not finite(width) or width<108) then clearTurnCue();return end
    -- Round to five yards. This is distance along the signed path, not
    -- an ETA or a new compass bearing.
    local message=left<3 and cue.text or cue.text.." in "..math.max(5,math.floor(left/5+.5)*5).." yd"
    if not meter.turnCueVisible or meter.turnCue.routeShown~=message then
        if call(cue.current)~=true then clearTurnCue();return end
        setHudLabel(meter.turnCue,message)
        if call(cue.current,true)~=true then clearTurnCue();return end
        meter.turnCue.routeShown=message
        meter.turnCue:Show()
        meter.turnCueVisible=true
    end
end

-- Coexist with coordinate and other navigation readouts without changing
-- their frames or hiding a real route/status/turn instruction. Only our
-- bare duplicate yard counter may be suppressed on a positive collision.
do
    local readout={}
    padOpenWake.meterReadout=readout
    function readout.captionText(t)
        if not ordinary(t) or type(t)~="string" or #t>80 then return end
        if not t:find("|",1,true) then return t end
        return t:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    end
    -- Both predicates consume the same ordinary, stripped caption.
    function readout.distanceText(t)
        if not t then return false end
        return t:match("^%s*~?%d[%d,.]*%s*[yY][dD][sS]?%s*$")~=nil
            or t:match("^%s*~?%d[%d,.]*%s*[yY][aA][rR][dD][sS]?%s*$")~=nil
    end
    function readout.coordinateText(t)
        if not t then return false end
        -- A bounded comma/slash pair also covers integer coordinate
        -- widgets. Unseparated pairs still require decimal precision.
        local a,b=t:match("^%s*(%d+%.?%d*)%s*[,/]%s*(%d+%.?%d*)%s*$")
        if not a then a,b=t:match("^%s*(%d+%.%d+)%s+(%d+%.%d+)%s*$") end
        a,b=tonumber(a),tonumber(b)
        return finite(a) and finite(b) and a>=0 and a<=100 and b>=0 and b<=100
    end
    function readout.readable(f)
        return ordinary(f) and (type(f)=="table" or type(f)=="userdata")
            and (type(f.IsForbidden)~="function" or call(f.IsForbidden,f)==false)
            and (type(f.CanBeAccessedInContext)~="function" or call(f.CanBeAccessedInContext,f)==true)
    end
    function readout.rect(f,owner)
        if not readout.readable(f) then return end
        local scale=call(f.GetEffectiveScale,f)
        if not finite(scale) and readout.readable(owner) then scale=call(owner.GetEffectiveScale,owner) end
        if not finite(scale) or scale<=0 then return end
        local l,r,b,t=call(f.GetLeft,f),call(f.GetRight,f),call(f.GetBottom,f),call(f.GetTop,f)
        if not (finite(l) and finite(r) and finite(b) and finite(t)) and type(f.GetRect)=="function" then
            local ok,x,y,w,h=pcall(f.GetRect,f)
            if ok and finite(x) and finite(y) and finite(w) and finite(h) and w>0 and h>0 then
                l,r,b,t=x,x+w,y,y+h
            end
        end
        if not (finite(l) and finite(r) and finite(b) and finite(t) and r>l and t>b) then return end
        return l*scale,r*scale,b*scale,t*scale
    end
    function readout.same(a,b)
        return a==b or finite(a) and finite(b) and math.abs(a-b)<.01
    end
    function readout.horizontal(x,y,left,right)
        return left and math.min(right,y)>math.max(left,x)
    end
    function readout.overlaps(row,left,right,bottom,top,dy,gap)
        return readout.horizontal(row.left,row.right,left,right)
            and row.top+gap>bottom+dy and row.bottom-gap<top+dy
    end
    function readout.visible(f,fontOnly)
        if not readout.readable(f) then return false end
        local shown=call(f.IsVisible,f)
        if not ordinary(shown) or shown~=true then return false end
        -- Text is the only regional obstacle. Skip alpha queries for artwork.
        if fontOnly then
            local kind=call(f.GetObjectType,f)
            if not ordinary(kind) or kind~="FontString" then return false end
        end
        local a=call(f.GetEffectiveAlpha,f)
        if not finite(a) then a=call(f.GetAlpha,f) end
        return finite(a) and a>.05
    end
end

function padOpenWake.meterCoexistence()
    if not (meter and meter.label and type(meter.label.SetAlpha)=="function") then return end
    local label,cue,host=meter.label,meter.turnCue,Minimap
    local readout=padOpenWake.meterReadout
    local captionText,distanceText,coordinateText,readable,rect,visible=readout.captionText,
        readout.distanceText,readout.coordinateText,readout.readable,readout.rect,readout.visible
    local text=captionText(label.lastATText)
    local numeric=distanceText(text)
    local cueText=cue and meter.turnCueVisible and captionText(cue.lastATText)
    local active=readable(host) and padOpenWake.miniReady() and call(meter.IsVisible,meter)==true
        and (text and text:find("%S") or cueText and cueText:find("%S"))
    local baseOK,base=pcall(meterOffset)
    if not baseOK or not finite(base) then base=5 end
    local collision,lift=false,0
    if active then
        local l,r,b,t
        if text and text:find("%S") then l,r,b,t=rect(label,meter) end
        local cl,cr,cb,ct
        if cueText and cueText:find("%S") and call(cue.IsVisible,cue)==true then cl,cr,cb,ct=rect(cue,meter) end
        local scale=call(host.GetEffectiveScale,host)
        local current=finite(meter.atOffset) and meter.atOffset or 5
        if finite(scale) and scale>0 and (l or cl) then
            -- Compare normal unshifted geometry even after our previous lift.
            local shift=(current-base)*scale
            if l then b,t=b-shift,t-shift end
            if cl then cb,ct=cb-shift,ct-shift end
            local now=call(GetTime)
            local old=meter.collisionGeometry
            -- No census on every yard tick. A change in actual text extent,
            -- anchor/scale, status-vs-numeric mode, or cue visibility must
            -- invalidate immediately rather than overlap for a full tick.
            local same=readout.same
            if rawequal(meter.collisionHost,host) and old and finite(now)
                and finite(meter.collisionAt) and now>=meter.collisionAt and now-meter.collisionAt<.35
                and same(old.l,l) and same(old.r,r) and same(old.b,b) and same(old.t,t)
                and same(old.cl,cl) and same(old.cr,cr) and same(old.cb,cb) and same(old.ct,ct)
                and same(old.scale,scale) and old.numeric==numeric and old.base==base then return end
            meter.collisionHost,meter.collisionAt=host,now
            meter.collisionGeometry={l=l,r=r,b=b,t=t,cl=cl,cr=cr,cb=cb,ct=ct,scale=scale,numeric=numeric,base=base}
            local low=math.min(b or cb,cb or b)
            local high=math.max(t or ct,ct or t)
            local _,_,_,hostTop=rect(host,host)
            -- Known lower-center readouts may occupy several rows. Inspect
            -- the visible host rather than retaining the former 24px cap,
            -- which could leave stacked coordinates partially overlapped.
            local scanTop=finite(hostTop) and math.max(high+25*scale,hostTop) or high+64*scale
            local visited,count,regions={},0,0
            local rows={}
            local horizontal=readout.horizontal
            local function record(x,y,z,w,yards)
                if x and (horizontal(x,y,l,r) or horizontal(x,y,cl,cr))
                    and w>=low-2*scale and z<=scanTop then
                    rows[#rows+1]={left=x,right=y,bottom=z,top=w,yards=yards}
                end
            end
            -- SexyMap's explicitly identified coordinate frame also covers
            -- a widget whose FontString text is not independently readable.
            local coord=SexyMapCoordFrame
            if visible(coord) and rawequal(call(coord.GetParent,coord),host) then
                local x,y,z,w=rect(coord,host);record(x,y,z,w,false)
            end
            -- GetRegions/GetChildren return varargs. Consume them directly
            -- under the same pcall, without allocating result arrays for
            -- each visited frame. The existing caps and ordering remain.
            local scan
            local function scanRegions(root,ok,...)
                if not ok then return end
                local n=select("#",...)
                -- Wide native result lists are cheaper to index once than
                -- repeatedly copying a long vararg tail in Lua 5.1.
                local first,second,third=...
                local list=n>3 and {...} or nil
                for i=1,math.min(n,160-regions) do
                    regions=regions+1
                    local region
                    if list then region=list[i] elseif i==1 then region=first elseif i==2 then region=second else region=third end
                    if not rawequal(region,label) and not rawequal(region,cue) and visible(region,true) then
                        local text=captionText(call(region.GetText,region))
                        local yards=distanceText(text)
                        if yards or coordinateText(text) then
                            local x,y,z,w=rect(region,root);record(x,y,z,w,yards==true)
                        end
                    end
                end
            end
            local function scanChildren(depth,ok,...)
                if not ok then return end
                local n=select("#",...)
                local first,second,third=...
                local list=n>3 and {...} or nil
                for i=1,math.min(n,72-count) do
                    local child
                    if list then child=list[i] elseif i==1 then child=first elseif i==2 then child=second else child=third end
                    scan(child,depth-1)
                    if count>=72 or regions>=160 then return end
                end
            end
            scan=function(root,depth)
                if count>=72 or regions>=160 or not readable(root)
                    or rawequal(root,meter) or rawequal(root,frame) or visited[root] then return end
                if not rawequal(root,host) and call(root.IsVisible,root)~=true then return end
                visited[root]=true;count=count+1
                if type(root.GetRegions)=="function" then scanRegions(root,pcall(root.GetRegions,root)) end
                if depth>0 and type(root.GetChildren)=="function" then scanChildren(depth,pcall(root.GetChildren,root)) end
            end
            scan(host,2)
            local parent=call(host.GetParent,host)
            if readable(parent) and not rawequal(parent,UIParent) and not rawequal(parent,host) then scan(parent,1) end
            local margin=2*scale
            local overlaps=readout.overlaps
            -- The monotonically increasing lift clears at least one more
            -- finite row each time. Bound by the observed row count; never
            -- suppress a status/cue or hide someone else's coordinates.
            for _=1,2*#rows+2 do
                local need=lift
                local restart=false
                for _,row in ipairs(rows) do
                    if l and not collision and overlaps(row,l,r,b,t,lift*scale,margin) then
                        if numeric and row.yards and overlaps(row,l,r,b,t,lift*scale,0) then
                            collision=true;lift=0;restart=true;break
                        end
                        need=math.max(need,math.ceil((row.top-b)/scale+2))
                    end
                    if cl and overlaps(row,cl,cr,cb,ct,lift*scale,margin) then
                        need=math.max(need,math.ceil((row.top-cb)/scale+2))
                    end
                end
                if not restart then
                    if need<=lift then break end
                    lift=need
                end
            end
        else
            -- Geometry can be unavailable during native host replacement.
            -- Preserve the last safe lift until a readable sample; a
            -- status must never inherit numeric alpha suppression.
            lift=meter.coordLift or 0
            meter.collisionGeometry=nil
            collision=numeric and meter.distanceSuppressed==true or false
        end
    else
        meter.collisionGeometry=nil
        meter.collisionHost,meter.collisionAt=nil,nil
    end
    if collision~=not not meter.distanceSuppressed then
        if pcall(label.SetAlpha,label,collision and 0 or 1) then meter.distanceSuppressed=collision end
    end
    if readable(host) and padOpenWake.miniReady() and call(meter.IsVisible,meter)==true then
        local offset=base+lift
        if offset~=meter.atOffset then
            meter:ClearAllPoints();meter:SetPoint("BOTTOM",host,"BOTTOM",0,offset)
            meter.atOffset=offset
        end
        meter.coordLift=lift
    end
end

local function drawMeter(yards,estimated,direct,nearUnverified,blockedUnverified,serviceDirection)
    if not meter then return end
    if AT.RoutePhysicalPending then meter:Hide();return end
    if routeStatus=="routed" and painted and painted.turnSeenAt==lastRefreshAt and finite(yards) then
        showTurnCue(painted.turn,painted.minimapSegment,painted.minimapFraction,true)
    else clearTurnCue() end
    local city=watchedSwitch.cityApproach
    if city and call(city.current)==true then
        setHudLabel(meter.label,"CITY APPROACH")
        setHudLabel(meter.turnCue,math.floor(city.yards+.5).." yd | PIN KEPT")
        meter.turnCue:Show();meter.turnCueVisible=true;meter:Show();return
    end
    if routeStatus=="sw_sector" then meter:Hide();return end
    if routeStatus=="sw_end" or routeStatus=="sw_local" then meter:Hide();return end
    if routeStatus=="routed" and mapRoute and mapRoute.path and mapRoute.path.swApproach then
        setHudLabel(meter.label,"APPROACH ONLY");meter:Show();return
    end
    if (routeStatus=="unreachable" or routeStatus=="offmesh") and serviceDirection==nil
        and not (estimated==true and direct==true and finite(yards) and yards>=.5 and distanceSource=="map coordinates")
        or routeStatus=="loading" or routeStatus=="objective_missing" or routeStatus=="replan" or routeStatus=="planning"
        or routeStatus=="floor_unknown" then meter:Hide();return end
    if routeStatus=="transit_boarding" then setHudLabel(meter.label,"BOARD TRANSIT");meter:Show();return end
    if routeStatus=="objective_approach" then
        setHudLabel(meter.label,"APPROACH ONLY");meter:Show();return
    end
    if routeStatus=="cave_approach" then setHudLabel(meter.label,"OBJECTIVE APPROACH");meter:Show();return end
    if routeStatus=="cave_staging" then setHudLabel(meter.label,"CAVE STAGING ONLY");meter:Show();return end
    if routeStatus=="zeppelin_staging" then setHudLabel(meter.label,"ZEPPELIN APPROACH");meter:Show();return end
    if routeStatus=="lift_staging" then setHudLabel(meter.label,"LIFT APPROACH");meter:Show();return end
    if not finite(yards) and serviceDirection==nil then meter:Hide(); return end
    local ok,offset=pcall(meterOffset)
    if not ok then offset=5 end
    offset=offset+(meter.coordLift or 0)
    if meter.atOffset~=offset then
        meter:ClearAllPoints()
        meter:SetPoint("BOTTOM",Minimap,"BOTTOM",0,offset)
        meter.atOffset=offset
    end
    if serviceDirection~=nil then
        if finite(yards) and yards>=.5 then
            setHudLabel(meter.label,serviceDirection.." "..math.floor(yards+.5).." yd direct")
            meter:Show()
        else meter:Hide() end
        return
    end
    if blockedUnverified or nearUnverified then meter:Hide();return end
    -- Cross-chart pin range is not a walk or the distance to board.
    if estimated==true and direct==true and distanceSource=="map coordinates"
        and not mapRoute and not travelDetail
        and (routeStatus=="planning" or routeStatus=="offmesh" or routeStatus=="unreachable") then
        setHudLabel(meter.label,"~"..math.floor(yards+.5).." yd direct")
        meter:Show();return
    end
    setHudLabel(meter.label,math.floor(yards+.5) .. (mapRoute and mapRoute.caveStaging and " yd  |  CAVE STAGING"
        or mapRoute and mapRoute.path and mapRoute.path.transitLeg and " yd  |  BOARDING"
        or mapRoute and mapRoute.path and mapRoute.path.genericApproach and " yd  |  APPROACH ONLY"
        or mapRoute and mapRoute.path and mapRoute.path.caveLayered and " yd  |  WALK / DOTS"
        or mapRoute and mapRoute.path and mapRoute.path.freewindApproach and " yd  |  LIFT APPROACH"
        or mapRoute and mapRoute.path and mapRoute.path.gromgolApproach and " yd  |  ZEPPELIN APPROACH" or " yd"))
    meter:Show()
end

local function makeMeter()
    -- Keep the distance inside the minimap. No solid background.
    local labelFrame=CreateFrame("Frame",nil,Minimap)
    labelFrame:SetSize(86,14)
    labelFrame:SetPoint("BOTTOM",Minimap,"BOTTOM",0,5)
    if labelFrame.SetFrameStrata then labelFrame:SetFrameStrata("HIGH") end
    labelFrame:SetFrameLevel(Minimap:GetFrameLevel()+12)
    labelFrame:EnableMouse(false)
    local label=labelFrame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    label:SetPoint("CENTER",labelFrame,"CENTER",0,0)
    label:SetTextColor(1,1,1)
    if label.SetShadowColor then label:SetShadowColor(0,0,0,1) end
    if label.SetShadowOffset then label:SetShadowOffset(1,-1) end
    labelFrame.label=label
    local cue=labelFrame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    cue:SetPoint("BOTTOM",labelFrame,"TOP",0,-2)
    cue:SetTextColor(.64,.89,1)
    if cue.SetShadowColor then cue:SetShadowColor(0,0,0,1) end
    if cue.SetShadowOffset then cue:SetShadowOffset(1,-1) end
    cue:Hide()
    labelFrame.turnCue=cue
    labelFrame:Hide()
    meter=labelFrame
end

viewYards=function(strict)
    if C_Minimap and C_Minimap.GetViewRadius then
        local ok,yards=pcall(C_Minimap.GetViewRadius)
        if ok and finite(yards) and yards>0 then return yards end
        -- The client has zoom telemetry but this sample is unavailable. An
        -- assumed scale can move the path to the wrong streets after zoom.
        -- Suppress only minimap geometry; the world route remains usable.
        return
    end
    if not strict then return previewYards end
end

local function steadyStatus(status,map)
    local now=GetTime and GetTime() or 0
    if status=="routed" or status=="road" then
        lastWalkAt,lastWalkMap=now,map
    elseif map~=lastWalkMap or (status=="arrival" or status=="interior" or status=="turnin_missing" or status=="objective_missing" or status=="floor_unknown" or status=="transit_boarding") then
        lastWalkAt,lastWalkMap=nil,nil
    elseif not scopeWaypoint and lastWalkAt and now>=lastWalkAt and now-lastWalkAt<1.8
        and status~="planning" and status~="loading" then
        -- Do not flash a straight shortcut when a walking sample briefly
        -- drops out. Never hold geometry for a stale or uncertain position.
        return "replan"
    end
    return status
end

local function minimapProjectionMatches(p)
    if not (p and p.minimapAt and padOpenWake.miniReady()) then return false end
    local w,h=call(Minimap.GetWidth,Minimap),call(Minimap.GetHeight,Minimap)
    local scale,xLimit,yLimit,mask,defaultRound=minimapBounds(w,h,viewYards())
    return scale~=nil and scale==p.minimapScale and xLimit==p.xLimit and yLimit==p.yLimit and mask==p.minimapMask
        and (defaultRound==true)==(p.defaultRound==true)
end

local function heldMinimapProjectionMatches(p,strict)
    if not minimapProjectionMatches(p) then return false end
    local rotating=rotateEnabled()
    if not ordinary(rotating) or type(rotating)~="boolean" then return not strict end
    if rotating~=p.minimapRotating then return false end
    if not rotating then return true end
    local heading=call(GetPlayerFacing)
    if not finite(heading) then return not strict end -- tolerate brief unknown only on the usual hold
    return finite(p.minimapCosine) and finite(p.minimapSine)
        and math.abs(math.cos(heading)-p.minimapCosine)<.008
        and math.abs(math.sin(heading)-p.minimapSine)<.008
end

local function routeFaction()
    local side=call(UnitFactionGroup,"player")
    if ordinary(side) and (side=="Alliance" or side=="Horde") then return side end
end

local function sameGuideTarget(quest,selected)
    if not ordinary(selected) or type(selected)~="table" or type(AT.GetLevelGuideRoutePoint)~="function" then return false end
    local ok,id,map,x,y=pcall(AT.GetLevelGuideRoutePoint)
    return ok and finite(id) and id==quest and pointOK(map,x,y)
        and finite(selected.map) and frac(selected.x,selected.y)
        and map==selected.map and x==selected.x and y==selected.y
end

-- Most routes need only chart and target checks here. A floor-scoped
-- route also needs its original independent floor proof on fast redraws.
local function routeFloorCurrent(path,from)
    if not path then return true end
    if path.caveLayered or path.sw71542 or path.explicit71427 or path.current71542Graph then return false end -- require a fresh position
    if path.gromgolApproach and (not from or call(AT.IsGromgolWalkStageCurrent,path,from)~=true) then return false end
    if path.freewindApproach and (not from or call(AT.IsFreewindWalkStageCurrent,path,from)~=true) then return false end
    if path.signedAlternative and (not from or call(AT.IsBundledSignedObjectiveAlternativeCurrent,path,from)~=true) then return false end
    if path.measuredFloorOrigin and (not from or call(AT.IsMeasuredFloorOriginCurrent,path,from)~=true) then return false end
    return true
end

local function heldObjectiveCompleted(quest,point)
    -- Invalidate only a positively credited, exact native objective.
    return ordinary(point) and type(point)=="table" and finite(point.map) and frac(point.x,point.y)
        and call(AT.IsCompletedNativeQuestObjectivePoint,quest,point.map,point.x,point.y)==true
end

local function heldTurnInReplaced(quest,point)
    return ordinary(point) and type(point)=="table" and finite(point.map) and frac(point.x,point.y)
        and call(AT.HasReplacedNativeQuestTurnInPoint,quest,point.map,point.x,point.y)==true
end

-- Atomic route ink is allowed only with a current native owner and
-- explicitly validated walking geometry. This is not a provider or route
-- fallback: no old pixels survive a changed map, floor, pin, quest or
-- projection. Ordinary live progress continues through the normal walk.
-- A short marker cache gap is not a new target if native quest ownership,
-- current progress and the existing signed path are independently proved.
-- Snapshot only ordinary native rows; no inferred or frozen progress.
-- ReadyForTurnIn is nullable on 71619. A successful explicit nil
-- can revalidate retained ink only against positive incomplete rows.
function watchedSwitch.ink.incomplete(allowCold,completeReader,q,ok,...)
    if not ok or select("#",...)~=1 then return false end
    local ready=...
    if not ordinary(ready) or not (ready==false or allowCold and ready==nil) then return false end
    local complete=call(completeReader,q)
    return ordinary(complete) and complete==false,ready==nil
end
function watchedSwitch.ink.objectiveIdentity(row)
    local a,b=rawget(row,"objectiveID"),rawget(row,"objectiveId")
    if not ordinary(a) or not ordinary(b) or a~=nil and (not finite(a) or a<=0 or a%1~=0)
        or b~=nil and (not finite(b) or b<=0 or b%1~=0) or a~=nil and b~=nil and a~=b then return nil,false end
    return a or b,true
end
function watchedSwitch.ink.objectiveRows(log,q,prior)
    if not ordinary(log) or type(log)~="table" then return end
    local reader,readyReader,completeReader=log.GetQuestObjectives,log.ReadyForTurnIn,log.IsComplete
    if not (ordinary(reader) and type(reader)=="function" and ordinary(readyReader)
        and type(readyReader)=="function" and ordinary(completeReader) and type(completeReader)=="function") then return end
    local incomplete,cold=watchedSwitch.ink.incomplete(true,completeReader,q,pcall(readyReader,q))
    if not incomplete then return end
    if cold then
        local held,failed,disabled=call(log.IsOnQuest,q),call(log.IsFailed,q),call(log.IsQuestDisabledForSession,q)
        if not (ordinary(held) and held==true and ordinary(failed) and failed==false
            and ordinary(disabled) and disabled==false) then return end
    end
    local ok,rows=pcall(reader,q)
    if not ok or not ordinary(rows) or type(rows)~="table" or #rows<1 or #rows>32
        or prior and #prior~=#rows then return end
    local snapshot=not prior and {} or nil
    local unfinished=false
    for i=1,#rows do
        local row=rows[i]
        if not ordinary(row) or type(row)~="table" then return end
        local kind,text,done,got,need,objectiveType=row.type,row.text,row.finished,row.numFulfilled,row.numRequired,row.objectiveType
        if not ordinary(kind) or type(kind)~="string" or not ordinary(text) or type(text)~="string"
            or not ordinary(done) or type(done)~="boolean" or not finite(got) or not finite(need)
            or got<0 or need<1 or got>need or not ordinary(objectiveType)
            or objectiveType~=nil and not finite(objectiveType) then return end
        if not done and (not cold or got<need) then unfinished=true end
        if prior then
            local r=prior[i]
            if kind~=r[1] or text~=r[2] or done~=r[3] or got~=r[4] or need~=r[5] or objectiveType~=r[6] then return end
            if r[8]~=nil then
                local nativeID,identityReadable=watchedSwitch.ink.objectiveIdentity(row)
                if not identityReadable or r[8]~=true or nativeID~=r[7] then return end
            end
        else
            local nativeID,identityReadable=watchedSwitch.ink.objectiveIdentity(row)
            snapshot[i]={kind,text,done,got,need,objectiveType,nativeID,identityReadable}
        end
    end
    if unfinished then return prior or snapshot end
end

-- Partial credit with both exact native marker APIs ordinarily empty can
-- keep the immediately previous presentation ONLY. A changed/completed
-- objective, role, counter reset, ambiguous row or opaque identity cannot
-- use this receipt to retain pixels, and it never grants trim/route/ETA.
-- An ordinary 71619 objective row need not expose an ID. Its display
-- text may incorporate the structured progress numbers. Recognize only
-- a single actual ASCII numerator/denominator pair, with both numbers
-- matching the row and otherwise byte-identical text. No guessed locale,
-- objective ID or location; this is an old-presentation-only witness.
function watchedSwitch.ink.progressLiteral(row,ambiguityCheck)
    local text=row and row[2]
    if not ordinary(text) or type(text)~="string" then return end
    local first,last,n,separator,d=text:find("(%d+)(%s*/%s*)(%d+)")
    if not first or text:find("%d+%s*/%s*%d+",last+1)
        or text:sub(last+1):match("^%s*/%s*%d")
        or not ambiguityCheck and (tonumber(n)~=row[4] or tonumber(d)~=row[5]) then return end
    return text:sub(1,first-1),separator,text:sub(last+1)
end
function watchedSwitch.ink.sameProgressLiteral(a,b,ambiguityCheck)
    local x,s,y=watchedSwitch.ink.progressLiteral(a,ambiguityCheck)
    local X,S,Y=watchedSwitch.ink.progressLiteral(b,ambiguityCheck)
    return x~=nil and X~=nil and x==X and s==S and y==Y
end
function watchedSwitch.ink.partialObjectiveCredit(log,quest,prior)
    local rows=watchedSwitch.ink.objectiveRows(log,quest)
    if not rows then return false end
    if #rows~=#prior then return false,"changed" end
    -- The native array has no documented stable order. Only when BOTH
    -- observations actually expose complete, unique positive objective
    -- identities may we match by identity rather than their array slots.
    -- Missing/opaque/duplicate IDs keep the existing positional proof.
    local indexed,seen={},{}
    for i,r in ipairs(rows) do
        local old=prior[i]
        if not (r[8]==true and old[8]==true and finite(r[7]) and r[7]>0
            and finite(old[7]) and old[7]>0 and not indexed[old[7]] and not seen[r[7]]) then
            indexed=nil;break
        end
        indexed[old[7]],seen[r[7]]=i,true
    end
    local progressed,reordered=false,false
    for i,r in ipairs(rows) do
        local slot=indexed and indexed[r[7]] or i
        if indexed and not indexed[r[7]] then return false,"changed" end
        local old=prior[slot]
        if slot~=i then reordered=true end
        if old and old[8]==true and r[8]==true and (old[7]~=r[7] or r[1]~=old[1]
            or r[3]~=old[3] or r[5]~=old[5] or r[6]~=old[6] or r[4]<old[4]
            or not r[3] and r[4]>=r[5]) then return false,"changed" end
        if not (old and old[8]==true and r[8]==true and old[7]==r[7]
            and r[1]==old[1] and r[3]==old[3] and r[5]==old[5] and r[6]==old[6]
            and (r[2]==old[2] or r[7]~=nil and r[4]>old[4]
                or r[7]==nil and r[4]>old[4] and watchedSwitch.ink.sameProgressLiteral(old,r))
            and r[4]>=old[4] and (r[3] or r[4]<r[5])) then return false end
        if r[4]~=old[4] then
            if r[3] then return false end
            for j,other in ipairs(prior) do
                if j~=slot and (old[7]~=nil and old[7]==other[7]
                    or old[7]==nil and other[7]==nil and old[1]==other[1]
                        and (old[2]==other[2] or watchedSwitch.ink.sameProgressLiteral(old,other,true))
                        and old[5]==other[5] and old[6]==other[6]) then return false end
            end
            progressed=true
        end
    end
    return progressed or reordered
end
-- A positive newly selected marker can follow completion of one objective
-- without completion of the held quest. This is NOT the nil-marker credit
-- lease: an exact newly completed typed row plus another incomplete row
-- can retain only the already visible old signed front until replacement.
function watchedSwitch.ink.completedObjectiveAdvance(t,receipt)
    if not (t and receipt and t.log.GetQuestObjectives==receipt.reader
        and t.log.ReadyForTurnIn==receipt.ready and t.log.IsComplete==receipt.complete) then return false end
    local prior=receipt.rows
    local rows=watchedSwitch.ink.objectiveRows(t.log,t.quest)
    if not (rows and prior and #rows==#prior) then return false end
    local index,seen={},{}
    for i,r in ipairs(rows) do
        local old=prior[i]
        if not (r[8]==true and old[8]==true and finite(r[7]) and r[7]>0
            and finite(old[7]) and old[7]>0 and not index[old[7]] and not seen[r[7]]) then index=nil;break end
        index[old[7]],seen[r[7]]=i,true
    end
    local completed,remaining,positionIDs=false,false,{}
    for i,r in ipairs(rows) do
        local slot=index and (index[r[7]] or 0) or i
        local old=prior[slot]
        if not (old and old[8]==true and r[8]==true and old[7]==r[7]
            and r[1]==old[1] and r[5]==old[5] and r[6]==old[6] and r[4]>=old[4]
            and (r[2]==old[2] or r[4]>old[4] and (r[7]~=nil or watchedSwitch.ink.sameProgressLiteral(old,r)))) then return false end
        if not index then
            if old[7]~=nil then
                if positionIDs[old[7]] then return false end
                positionIDs[old[7]]=true
            else
                -- Without IDs, native array positions alone are not an
                -- identity. Accept only uniquely matching ordinary typed
                -- literal rows, including their exact structured counts.
                -- An empty or numbers/punctuation-only display string
                -- carries no objective identity even if its counts agree.
                if not old[2]:find("[^%s%d%p]") or not r[2]:find("[^%s%d%p]") then return false end
                for j,other in ipairs(prior) do
                    if j~=slot and other[8]==true and other[7]==nil and old[1]==other[1]
                        and old[5]==other[5] and old[6]==other[6]
                        and (old[2]==other[2] or watchedSwitch.ink.sameProgressLiteral(old,other,true)) then return false end
                end
            end
        end
        if old[3] then
            if not r[3] or r[4]~=old[4] then return false end
        elseif r[3] then
            if old[4]>=old[5] or r[4]~=r[5] then return false end
            completed=true
        elseif r[4]<r[5] then remaining=true
        else return false end
    end
    return completed and remaining
end
function watchedSwitch.ink.markerCurrent(t,goal,permitGap,displayCreditGap,permitCompletedGap)
    if not (t and t.log and ordinary(t.next) and type(t.next)=="function" and ordinary(t.scoped) and type(t.scoped)=="function"
        and rawequal(C_QuestLog,t.log) and ordinary(t.log.GetNextWaypoint) and rawequal(t.next,t.log.GetNextWaypoint)
        and ordinary(t.log.GetNextWaypointForMap) and rawequal(t.scoped,t.log.GetNextWaypointForMap)
        and ordinary(t.log.IsOnQuest) and rawequal(t.held,t.log.IsOnQuest)
        and ordinary(goal) and type(goal)=="table") then return end
    local a,G,X,Y=pcall(t.next,t.quest)
    local b,U,V=pcall(t.scoped,t.quest,goal.map)
    local classified,kind,m,x,y=pcall(AT.ClassifyRouteObjectiveMarker,goal.map,goal.x,goal.y,a,G,X,Y,b,U,V)
    if not classified or not ordinary(kind) then watchedSwitch.diag.targetNative("marker-refused-or-conflicting");return end
    if kind=="current" then watchedSwitch.diag.targetNative("same");return "current" end
    if kind=="changed" then watchedSwitch.diag.targetNative("positive-changed");return kind,m,x,y end
    if kind~="empty" then watchedSwitch.diag.targetNative("marker-refused-or-conflicting");return end
    if not permitGap then return end
    local receipt=t.markerReceipt
    local now=call(GetTime)
    if not (receipt and finite(now) and now>=receipt.at
        and t.log.GetQuestObjectives==receipt.reader and t.log.ReadyForTurnIn==receipt.ready
        and t.log.IsComplete==receipt.complete) then return end
    if call(watchedSwitch.ink.objectiveRows,t.log,t.quest,receipt.rows)==receipt.rows then watchedSwitch.diag.targetNative("ordinary-empty");return "gap" end
    if displayCreditGap then
        local partial,proof=call(watchedSwitch.ink.partialObjectiveCredit,t.log,t.quest,receipt.rows)
        if partial==true and call(AT.IsCompletedNativeQuestObjectivePoint,t.quest,goal.map,goal.x,goal.y)==false then
            watchedSwitch.diag.targetNative("ordinary-empty-partial-credit");return "credit-gap"
        end
        if proof=="changed" then
            -- This narrow renderer-only classification requires BOTH
            -- native marker readers to be ordinarily empty, and a positive
            -- completed typed objective with another still incomplete.
            if permitCompletedGap and call(watchedSwitch.ink.completedObjectiveAdvance,t,receipt)==true then
                return "complete-gap"
            end
            return "credit-conflict"
        end
    end
end

-- A town micro chart can stay active throughout a local dry replan.
-- Require its own live coordinates to agree with the zone origin. The
-- ordinary body, floor, marker and provider proofs still run in current.
function watchedSwitch.ink.outdoorChild(d)
    local raw,origin,m=d.rawPlayerChart,d.origin,C_Map
    if not (finite(raw) and raw~=origin.map and frac(origin.x,origin.y)
        and call(AT.GetOutdoorMicroRouteParent,raw)==origin.map
        and call(m.GetBestMapForUnit,"player")==raw) then return false end
    local pos=call(m.GetPlayerMapPosition,raw,"player")
    if not ordinary(pos) or not pos then return false end
    local u,v=call(pos.GetXY,pos)
    if not frac(u,v) or u==0 and v==0 then return false end
    local world,pt=call(m.GetWorldPosFromMapPos,raw,call(CreateVector2D,u,v))
    if not finite(world) or not ordinary(pt) or not pt then return false end
    local zone,uv=call(m.GetMapPosFromWorldPos,world,pt,origin.map)
    if not finite(zone) or zone~=origin.map or not ordinary(uv) or not uv then return false end
    local x,y=call(uv.GetXY,uv)
    return frac(x,y) and math.abs(x-origin.x)<=1e-6 and math.abs(y-origin.y)<=1e-6
        and C_Map==m and call(m.GetBestMapForUnit,"player")==raw
end

function watchedSwitch.ink.capture(p,d)
    local m=C_Map
    if not (p and d and d.path and d.minimapProjection and m and d.origin
        and (d.rawPlayerChart==d.origin.map or d.blankChart and d.rawPlayerChart==nil
            or d.path.current71542Graph==true and not d.path.caveLayered and d.selected
                and d.selected.map==d.origin.map and watchedSwitch.ink.outdoorChild(d))
        and (d.path.current71542Graph==true or d.path.caveLayered==true)
        and not (d.metricWitness or d.coldGround or d.recoveredOrigin or d.bodyX or d.caveStaging
            or d.path.sw71542 or d.path.explicit71427 or d.path.signedAlternative or d.path.gromgolApproach
            or d.path.freewindApproach or d.path.measuredFloorOrigin or d.path.surveyedNarrowOrigin
            or d.path.nearbyApproach or d.path.genericApproach or d.path.continentProjectionCarrier)
        and not (scopeGuide or scopeTurnIn) and frame and call(frame.IsShown,frame)==true) then return end
    local guid=call(UnitGUID,"player")
    if not ordinary(guid) or type(guid)~="string" or guid=="" then return end
    local bodyOK,x,y,z,w=pcall(UnitPosition,"player")
    if not (bodyOK and finite(x) and finite(y) and finite(z) and z~=0 and (w==0 or w==1)) then return end
    local version,build=call(GetBuildInfo)
    if not ordinary(version) or version~="1.60.1" or not ordinary(build) or (build~=71619 and build~="71619") then return end
    local nativeOwner,epoch=call(AT.GetSignedOverviewPinEpoch)
    p.atomicInk={frame=frame,host=Minimap,character=AT.char,settings=AT.db,side=p.faction,guid=guid,
        nav=AT.GetWalkingNavigationID,questReader=AT.GetQuestNavigationID,source=selectionSource,quest=d.quest,maps=m,log=C_QuestLog,stock=C_SuperTrack,
        body=UnitPosition,best=m.GetBestMapForUnit,position=m.GetPlayerMapPosition,forward=m.GetWorldPosFromMapPos,
        inverse=m.GetMapPosFromWorldPos,info=m.GetMapInfo,vector=CreateVector2D,guidRead=UnitGUID,
        build=GetBuildInfo,version=version,buildID=build,reader=AT.GetCaveWorldReaders,atlas=AT.NQTDB,epoch=epoch,
        caveReader=AT.IsCavePathCurrent,
        terrain=AT.NQTDB and AT.NQTDB.Current71542Worlds and AT.NQTDB.Current71542Worlds[w],
        has=m.HasUserWaypoint,get=m.GetUserWaypoint,rawPin=AT.GetSelectedUserWaypoint,
        next=C_QuestLog and C_QuestLog.GetNextWaypoint,scoped=C_QuestLog and C_QuestLog.GetNextWaypointForMap,
        held=C_QuestLog and C_QuestLog.IsOnQuest,complete=AT.IsCompletedNativeQuestObjectivePoint,
        x=x,y=y,z=z,world=w}
    local t=p.atomicInk
    t.chartHit=m.GetMapInfoAtPosition
    t.micro=finite(d.rawPlayerChart) and d.rawPlayerChart~=p.map and d.rawPlayerChart or nil
    t.facing=GetPlayerFacing
    t.rotationGetter=C_CVar and C_CVar.GetCVarBool or GetCVarBool
    t.rotationIgnored=C_Minimap and C_Minimap.IsRotateMinimapIgnored
    t.headingShape=GetMinimapShape
    if d.rotating==true and ordinary(t.headingShape) then t.headingShapeValue=t.headingShape==nil and "ROUND" or call(t.headingShape) end
    t.headingWidth=Minimap.GetWidth
    t.headingHeight=Minimap.GetHeight
    t.headingRadius=C_Minimap and C_Minimap.GetViewRadius
    t.pinMatch=AT.DoesPublishedWaypointMatch
    t.provider=AT.GetBundledWalkingAPI
    t.chartProvider=AT.GetRetainedDryChartInkAPI
    t.xyProvider=AT.GetRetainedDryWalkAPI
    t.ownerLease=d.ownerLease
    t.ownerAt=d.ownerAt
    if not d.blankChart and not d.ownerGap and d.rawPlayerChart==p.map and (t.source=="nearby" or t.source=="watched") then
        t.ownerLease,t.nearbyUnmeasuredLease=call(AT.CaptureRetainedQuestInkOwner,t.quest,t.source,p.map)
        if t.ownerLease and finite(p.at) then t.ownerAt=p.at end
    end
    local chart=call(t.best,"player")
    if d.blankChart then t.chartAt=d.blankChart
    elseif finite(chart) and chart==p.map and finite(p.at) then t.chartAt=p.at end
    t.replacementInk=d.replacementInk or call(AT.CaptureDryReplacementInk,d.path,d.quest,d.origin)
    t.displayLease=d.displayLease or call(AT.CapturePersistentDryDisplayInk,d.path,d.quest,d.origin,d.selected)
    if d.path.current71542Graph==true and not d.path.caveLayered then
        t.detourGround=AT.IsRecoveredWaypointOriginGround
        t.detourLayer=AT.GetNQTCaveLayerConnectivityReader
        -- Record the signed, already painted pin before a native clear
        -- revokes its planner lease. Never use this as an active waypoint.
        if d.quest==-1 and scopeWaypoint and t.source=="waypoint" and t.displayLease
            and ordinary(nativeOwner) and type(nativeOwner)=="table" and nativeOwner.epoch==epoch
            and d.rawPlayerChart==p.map and not (d.displayOnly or d.atomicPending or d.blankXY or d.blankChart) then
            t.paintPin=nativeOwner
            t.paintPoints,t.paintCosts,t.paintYards,t.paintNav=d.path.waypoints,d.path.cumulativeYards,d.path.yards,d.path.navVersion
        end
    end
    if d.path.caveLayered==true then
        t.caveDisplayLease,t.fixedLiftPin,t.fixedLiftMute=call(AT.CapturePersistentCaveDisplayInk,d.path,d.quest,selectionSource,d.selected)
        if (t.source=="waypoint" or t.source=="nearby" or t.source=="selected" or t.source=="hud" or t.source=="order" or t.source=="watched") and ordinary(t.headingShape) then
            local pin=scopeWaypoint and t.source=="waypoint" and t.quest==-1
            local super=t.stock and t.stock.GetSuperTrackedQuestID
            local tracking=t.stock and t.stock.IsSuperTrackingQuest
            local function owner(pending)
                -- A new selection owns planning. The old signed front may
                -- remain display-only while both quest identities stay valid.
                if pending=="handoff" then
                    local q,k=call(t.nav)
                    return AT.char==t.character and AT.db==t.settings and t.settings.autoRouteRecalculate==true
                        and AT.GetWalkingNavigationID==t.nav and t.stock==C_SuperTrack and t.stock and t.log==C_QuestLog
                        and t.stock.IsSuperTrackingQuest==tracking and t.stock.GetSuperTrackedQuestID==super
                        and t.maps==C_Map and t.has==C_Map.HasUserWaypoint and call(t.has)==false and call(AT.HasPriorityWaypoint)==false
                        and finite(q) and q>0 and (k=="selected" or k=="nearby")
                        and (k=="nearby" or call(tracking)==true and call(super)==q)
                        and call(t.held,q)==true and call(t.log.IsComplete,q)==false
                        and call(t.log.ReadyForTurnIn,q)==false and call(t.log.IsFailed,q)==false
                        and call(t.log.IsQuestDisabledForSession,q)==false and call(AT.IsQuestTurnInNavigation,q)==false
                end
                if not (AT.char==t.character and AT.db==t.settings and AT.GetWalkingNavigationID==t.nav
                    and scopeQuest==t.quest and selectionSource==t.source and not (scopeGuide or scopeTurnIn)
                    and C_Map==t.maps and C_QuestLog==t.log and C_SuperTrack==t.stock
                    and (pin and scopeWaypoint and call(t.has)==true or not pin and not scopeWaypoint
                        and call(t.has)==false and call(AT.HasPriorityWaypoint)==false
                        and call(t.held,t.quest)==true and call(AT.IsQuestTurnInNavigation,t.quest)==false)) then return false end
                local ok,q,kind=pcall(t.nav)
                if not ok or not ordinary(q) or not ordinary(kind) then return false end
                if pending=="tracking" then
                    if t.source~="selected" or q~=t.quest or kind~="watched" or not t.stock
                        or t.stock.GetSuperTrackedQuestID~=super or t.stock.IsSuperTrackingQuest~=tracking
                        or call(tracking)~=true then return false end
                    local read,id=pcall(super)
                    return read and ordinary(id) and id==nil and call(tracking)==true
                end
                if q==t.quest and kind==t.source then
                    -- A normal measured census may replace its rank object
                    -- without replacing the actual same quest. Bind the
                    -- current private owner on that positive public read;
                    -- never earn a new receipt from an empty owner.
                    if t.source=="nearby" and call(t.ownerLease)~=true then
                        local lease,gap=call(AT.CaptureRetainedQuestInkOwner,t.quest,t.source,p.map)
                        if type(lease)=="function" and type(gap)=="function" and call(lease)==true then
                            t.ownerLease,t.nearbyUnmeasuredLease=lease,gap
                        end
                    end
                    return true
                end
                return t.source=="nearby" and q==nil and kind==nil
                    and call(t.ownerLease)==true and call(t.nearbyUnmeasuredLease)==true or false
            end
            t.layeredOwnerCurrent=owner
            t.layeredNearbyGap=call(AT.CaptureCommittedLayeredRouteInk,d.path,d.quest,t.source,d.selected,owner,owner)
            if t.layeredNearbyGap then t.committedProjectionCache={} end
        end
    end
    if (scopeWaypoint and selectionSource=="waypoint" or not scopeWaypoint
        and (selectionSource=="selected" or selectionSource=="nearby" or selectionSource=="hud" or selectionSource=="order" or selectionSource=="watched"))
        and d.path.current71542Graph==true and not d.path.caveLayered then
        t.xyReady,t.xyComplete=t.log and t.log.ReadyForTurnIn,t.log and t.log.IsComplete
        if d.blankXY then
            t.xyAt=d.blankXY
            t.xyReady,t.xyComplete=d.blankXYReady,d.blankXYComplete
        else
            local ok,pos=pcall(t.position,p.map,"player")
            local u,v
            if ok and ordinary(pos) and pos then u,v=call(pos.GetXY,pos) end
            if finite(u) and finite(v) and u==d.origin.x and v==d.origin.y and finite(p.at) then
                t.xyAt=p.at
            end
        end
    end
    if (selectionSource=="selected" or selectionSource=="nearby" or selectionSource=="hud" or selectionSource=="order" or selectionSource=="watched") and d.path.current71542Graph==true and not d.path.caveLayered
        and not scopeWaypoint then
        if d.markerGap then
            t.markerReceipt=d.markerGap
        elseif watchedSwitch.ink.markerCurrent(t,d.selected,false)=="current" then
            local rows=call(watchedSwitch.ink.objectiveRows,t.log,d.quest)
            local at=call(GetTime)
            if rows and finite(at) then
                t.markerReceipt={at=at,rows=rows,reader=t.log.GetQuestObjectives,
                    ready=t.log.ReadyForTurnIn,complete=t.log.IsComplete}
            end
        else
            -- A progress repaint can publish the same path while both native markers
            -- are empty. Carry the original evidence, never renew its timestamp.
            local prior=watchedSwitch.ink.committed
            local old=prior and prior.atomicInk
            local snap=prior and prior.snapshot
            local goal=snap and snap.selected
            if old and old.markerReceipt and snap.path==d.path and goal and d.selected
                and goal.map==d.selected.map and goal.x==d.selected.x and goal.y==d.selected.y
                and old.quest==t.quest and old.source==t.source and old.guid==t.guid
                and old.character==t.character and old.settings==t.settings and old.side==t.side
                and old.nav==t.nav and old.log==t.log and old.stock==t.stock and old.maps==t.maps
                and old.held==t.held and old.next==t.next and old.scoped==t.scoped
                and old.complete==t.complete and old.world==t.world and old.terrain==t.terrain
                and watchedSwitch.ink.markerCurrent(old,d.selected,true)=="gap" then
                t.markerReceipt=old.markerReceipt
            end
        end
    end
    watchedSwitch.ink.bindAxes(p,t,d.path)
end

-- A nil planner owner is not itself a cancellation. The last positively
-- painted ordinary chart may have a separate current renderer-only
-- owner receipt. An actual different navigation ID always wins.
function watchedSwitch.ink.ownerLeaseCurrent(t,d)
    local now=call(GetTime)
    return d.ownerGap and finite(t.ownerAt) and d.ownerGap==t.ownerAt
        and finite(now) and now>=t.ownerAt
        and d.ownerLease and rawequal(d.ownerLease,t.ownerLease) and call(d.ownerLease)==true
end
-- Reconcile the committed drawing only. An unavailable NQT navigation
-- dispatcher is not an instruction to drop the last verified route.
-- No fallback here can select a path, provide a cost or start a solve.
function watchedSwitch.ink.displayOwner(t)
    if not t or not rawequal(t.nav,AT.GetWalkingNavigationID) then return false end
    local ok,q,source=pcall(t.nav)
    if not ordinary(q) or not ordinary(source) then return false end
    if ok and (q~=nil or source~=nil) then return true,q,source end
    local p=watchedSwitch.ink.committed
    if not (p and p.atomicInk==t and p.snapshot and t.quest==scopeQuest and selectionSource==t.source
        and AT.db==t.settings and AT.char==t.character and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and rawequal(t.has,C_Map.HasUserWaypoint) and rawequal(t.maps,C_Map)) then return false end
    local has=call(t.has)
    if t.source=="waypoint" and has==true and t.quest==-1 then
        -- Full pin position, owner and placement epoch are rechecked in current().
        return true,t.quest,t.source
    end
    if has==false and t.source~="waypoint" and type(t.questReader)=="function"
        and rawequal(AT.GetQuestNavigationID,t.questReader) then
        local read,id,kind=pcall(t.questReader)
        if not read or not ordinary(id) or not ordinary(kind) then return false end
        if id~=nil or kind~=nil then return true,id,kind end
        if call(t.ownerLease)==true then return true,nil,nil end
    end
    return false
end
function watchedSwitch.ink.ownerNow(t,d)
    local ok,q,source
    if d.committedDry then ok,q,source=watchedSwitch.ink.displayOwner(t)
    else ok,q,source=pcall(t.nav) end
    if not ok or not ordinary(q) or not ordinary(source) then return nil,nil,false end
    if q==nil and source==nil and watchedSwitch.ink.ownerLeaseCurrent(t,d) then return t.quest,t.source,true end
    return q,source,false
end
-- The same blank-UV proof used by a published native walk, now bound
-- to the last display receipt while the solver has no publication.
-- Never substitute an API after an exception or positive disagreement.
function watchedSwitch.ink.pinUV(t,path,d,goal)
    if not (t and t.source=="waypoint" and d.quest==-1 and d.atomicPending
        and t.xyProvider and t.xyProvider==AT.GetRetainedDryWalkAPI and t.provider==AT.GetBundledWalkingAPI
        and t.pinMatch==AT.DoesPublishedWaypointMatch and type(t.displayLease)=="function") then return false end
    local saved=call(t.displayLease,path,-1,d.origin,goal)
    if not saved then return false end
    local ok,normal=pcall(t.provider,d.origin,false)
    if not ok or not ordinary(normal) or normal~=nil then return false end
    local api=call(t.xyProvider,d.origin)
    if not ordinary(api) or not api or not rawequal(api,saved.api) then return false end
    local version=call(api.NavVersion)
    local read,xy=pcall(t.position,d.origin.map,"player")
    return ordinary(version) and version==saved.nav and read and ordinary(xy) and xy==nil
        and call(t.displayLease,path,-1,d.origin,goal)==saved
end
-- A dry display may lose both conversion results while the independent
-- player UV and measured world body are still live. Bind the stock zone's
-- sampled axes to this commit. Never use these samples to build a path.
function watchedSwitch.ink.bindAxes(p,t,path)
    if not t.xyAt or not t.displayLease or t.micro or path.caveLayered or not p.minimapData then return end
    local previous=watchedSwitch.ink.committed
    local prior=previous and previous.atomicInk
    local size=t.maps.GetMapWorldSize
    if not ordinary(size) or type(size)~="function" then return end
    local a
    if prior and prior.zoneAxes and previous.map==p.map and prior.world==t.world
        and prior.maps==t.maps and prior.forward==t.forward and prior.inverse==t.inverse
        and prior.vector==t.vector and prior.info==t.info and prior.zoneSize==size
        and previous.snapshot.path==path then
        a=prior.zoneAxes
    else
        a=call(zoneChart,p.map,{})
    end
    local d=p.minimapData
    if not (a and a[8]==t.world and a[9]==p.map and d and d.origin and d.origin.map==p.map
        and finite(d.w) and finite(d.h) and math.abs(a[3])<=.05 and math.abs(a[6])<=.05
        and math.abs(a[4]+d.w)<=.05 and math.abs(a[5]+d.h)<=.05) then return end
    local dx,dy=d.origin.x-.25,d.origin.y-.25
    if (a[1]+a[3]*dx+a[5]*dy-t.x)^2+(a[2]+a[4]*dx+a[6]*dy-t.y)^2<=.10^2 then
        t.zoneAxes,t.zoneSize=a,size
    end
end

function watchedSwitch.ink.pairedBody(p,t,d,path,goal,x,y,z,w)
    local a=t.zoneAxes
    if not (a and t.world==w and (not d.ownerGap or d.committedDry and watchedSwitch.ink.ownerLeaseCurrent(t,d)) and not d.markerGap and not d.blankXY
        and not d.blankChart and d.rawPlayerChart==p.map and watchedSwitch.ink.committed==p
        and rawequal(t.zoneSize,t.maps.GetMapWorldSize)
        and finite(p.map) and not (p.map>=1453 and p.map<=1458)) then return false end
    local info=call(t.info,p.map)
    if not ordinary(info) or type(info)~="table" then return false end
    local id,kind,parent,flags=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID"),rawget(info,"flags")
    if not (finite(id) and id==p.map and finite(kind) and kind==3 and finite(parent)
        and parent==(w==0 and 1415 or 1414) and ordinary(flags) and (flags==nil or finite(flags)
            and math.floor(flags/128)%2==0 and math.floor(flags/1048576)%2==0)) then return false end
    local u,v=d.origin.x,d.origin.y
    local dx,dy=u-.25,v-.25
    if (a[1]+a[3]*dx+a[5]*dy-x)^2+(a[2]+a[4]*dx+a[6]*dy-y)^2>.10^2 then return false end
    if not scopeWaypoint and (not t.markerReceipt or not rawequal(t.log.ReadyForTurnIn,t.xyReady)
        or not rawequal(t.log.IsComplete,t.xyComplete)
        or not watchedSwitch.ink.incomplete(false,t.xyComplete,t.quest,pcall(t.xyReady,t.quest))) then return false end
    local saved=call(t.displayLease,path,t.quest,d.origin,goal)
    if not saved or not saved.api or not ordinary(saved.nav) or type(saved.nav)~="string" then return false end
    local nav=call(saved.api.NavVersion)
    if not ordinary(nav) or nav~=saved.nav or saved.nav~=path.navVersion then return false end
    local terrain=t.terrain
    local read,safeEdge=call(t.reader,w)
    local safe=call(safeEdge,x,y,x,y)
    if not (terrain and terrain.cells==67 and terrain.navigationBuild==71542
        and type(read)=="function" and type(safeEdge)=="function" and ordinary(safe) and safe==true) then return false end
    local step=(1600/3)/terrain.cells
    local mask,height=call(read,math.floor(x/step-terrain.tx*terrain.cells),math.floor(y/step-terrain.ty*terrain.cells))
    if not (finite(mask) and mask>0 and finite(height) and math.abs(z-height)<=4) then return false end
    local uv=call(t.position,p.map,"player")
    if not ordinary(uv) or type(uv)~="table" and type(uv)~="userdata" then return false end
    local U,V=call(uv.GetXY,uv)
    return finite(U) and finite(V) and U==u and V==v and t.maps==C_Map
        and rawequal(t.zoneSize,t.maps.GetMapWorldSize) and t.reader==AT.GetCaveWorldReaders
        and call(t.displayLease,path,t.quest,d.origin,goal)==saved
end

-- A route trimmed during forward travel may start just ahead of a
-- reversing player. Revalidate only its actual first vertex; never join
-- the player to it. Require the same open cell or one reciprocal edge.
function watchedSwitch.ink.atHead(p,t,d,path,x,y,z,w)
    local a=t.zoneAxes
    local D=t.terrain
    local pt=path.waypoints[1]
    if not (d.committedDry and a and D and pt and pt.map==p.map and frac(pt.x,pt.y)
        and p==watchedSwitch.ink.committed and D.navigationBuild==71542 and D.cells==67
        and t.world==w and a[8]==w and a[9]==p.map) then return false end
    local u,v=pt.x-.25,pt.y-.25
    local X,Y=a[1]+a[3]*u+a[5]*v,a[2]+a[4]*u+a[6]*v
    local step=(1600/3)/D.cells
    local ox,oy=d.origin.x-.25,d.origin.y-.25
    if (a[1]+a[3]*ox+a[5]*oy-x)^2+(a[2]+a[4]*ox+a[6]*oy-y)^2>.10^2 then return false end
    local read,safe=call(t.reader,w)
    local I,J=math.floor(x/step-D.tx*67),math.floor(y/step-D.ty*67)
    local A,B=math.floor(X/step-D.tx*67),math.floor(Y/step-D.ty*67)
    if math.abs(I-A)+math.abs(J-B)>1 then return false end
    local m,h=call(read,I,J)
    local M,H=call(read,A,B)
    if not (finite(m) and m>0 and finite(M) and M>0 and finite(h) and finite(H)
        and math.abs(h-z)<=4 and math.abs(H-z)<=4 and call(safe,x,y,X,Y)==true
        and call(safe,X,Y,x,y)==true) then return false end
    if I==A and J==B then return true end
    local f=A>I and 1 or A<I and 2 or B>J and 4 or 8
    local r=A>I and 2 or A<I and 1 or B>J and 8 or 4
    return math.floor(m/f)%2==1 and math.floor(M/r)%2==1
end
function watchedSwitch.ink.current(p,d,stationary,blankPosition,duplicateGap,checkLeg)
    local t=p and p.atomicInk
    local old=p and p.snapshot
    local path=old and old.path
    local goal=old and old.selected
    local m=C_Map
    local chartGap=d and d.blankChart~=nil
    local function providerCurrent()
        if not (d and (d.blankChart or d.ownerGap or d.markerGap or d.blankXY or d.dualGap or d.atomicPending)) then return true end
        if not (ordinary(t.provider) and type(t.provider)=="function"
            and rawequal(AT.GetBundledWalkingAPI,t.provider)) then return watchedSwitch.diag.reject("atomic-provider-identity") end
        if chartGap then return ordinary(t.chartProvider) and type(t.chartProvider)=="function"
            and rawequal(AT.GetRetainedDryChartInkAPI,t.chartProvider) end
        if d.blankXY or d.dualGap then return ordinary(t.xyProvider) and type(t.xyProvider)=="function"
            and rawequal(AT.GetRetainedDryWalkAPI,t.xyProvider) end
        return true
    end
    local function currentChart()
        if t.micro then
            -- Returning from the outdoor child to the actual graph zone
            -- does not change this local path. Require a live zone sample
            -- and the same verified ancestry before checking body and goal.
            if d.rawPlayerChart==p.map then
                return not (chartGap or d.blankXY or d.markerGap or d.ownerGap)
                    and call(AT.GetOutdoorMicroRouteParent,t.micro)==p.map and call(t.best,"player")==p.map
            end
            return d.rawPlayerChart==t.micro and not (chartGap or d.blankXY or d.markerGap or d.ownerGap)
                and watchedSwitch.ink.outdoorChild(d)
        end
        if not chartGap then return call(t.best,"player")==p.map end
        local ok,raw=pcall(t.best,"player")
        local at=call(GetTime)
        return ok and ordinary(raw) and raw==nil and finite(at) and finite(t.chartAt)
            and d.blankChart==t.chartAt and at>=t.chartAt
            and ordinary(t.chartHit) and type(t.chartHit)=="function"
            and rawequal(t.maps.GetMapInfoAtPosition,t.chartHit)
    end
    if not (t and path and goal and d and d.origin and d.quest==t.quest
        and (d.rawPlayerChart==p.map or chartGap and d.rawPlayerChart==nil or t.micro and t.micro==d.rawPlayerChart)
        and d.origin.map==p.map and old.quest==t.quest and selectionSource==t.source
        and not (scopeGuide or scopeTurnIn or d.metricWitness or d.coldGround or d.recoveredOrigin or d.bodyX or d.caveStaging)
        and (ordinary(d.selected) and (d.selected==nil or type(d.selected)=="table"
            and finite(d.selected.map) and frac(d.selected.x,d.selected.y)
            and d.selected.map==goal.map and d.selected.x==goal.x and d.selected.y==goal.y))
        and frame==t.frame and Minimap==t.host and padOpenWake.miniReady()
        and call(frame.IsShown,frame)==true and AT.char==t.character and AT.db==t.settings
        and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and routeFaction()==t.side and AT.GetWalkingNavigationID==t.nav and UnitGUID==t.guidRead
        and call(t.guidRead,"player")==t.guid and m==t.maps and C_QuestLog==t.log and C_SuperTrack==t.stock
        and UnitPosition==t.body and m.GetBestMapForUnit==t.best and m.GetPlayerMapPosition==t.position
        and m.GetWorldPosFromMapPos==t.forward and m.GetMapPosFromWorldPos==t.inverse and m.GetMapInfo==t.info
        and CreateVector2D==t.vector and GetBuildInfo==t.build and AT.GetCaveWorldReaders==t.reader
        and AT.NQTDB==t.atlas and m.HasUserWaypoint==t.has and m.GetUserWaypoint==t.get
        and AT.GetSelectedUserWaypoint==t.rawPin and AT.IsCompletedNativeQuestObjectivePoint==t.complete
        and (not t.log or t.log.GetNextWaypoint==t.next and t.log.GetNextWaypointForMap==t.scoped and t.log.IsOnQuest==t.held)
        and d.minimapProjection and providerCurrent() and currentChart()) then return watchedSwitch.diag.reject("atomic-scope-projection-or-host") end
    local version,build=call(t.build)
    if not ordinary(version) or not ordinary(build) or version~=t.version or build~=t.buildID
        or not rawequal(t.terrain,t.atlas and t.atlas.Current71542Worlds and t.atlas.Current71542Worlds[t.world]) then return watchedSwitch.diag.reject("atomic-build-terrain") end
    local q,source,ownerGap=watchedSwitch.ink.ownerNow(t,d)
    if not finite(q) or q~=t.quest or not ordinary(source) or source~=t.source or call(AT.GetWalkingTravelSuspension)~=nil
        or call(IsInInstance)~=false or call(IsSwimming)~=false or call(IsFlying)~=false
        or call(IsFalling)~=false or call(UnitOnTaxi,"player")~=false
        or call(UnitInVehicle,"player")~=false or call(UnitIsDeadOrGhost,"player")~=false then return watchedSwitch.diag.reject("atomic-owner-travel") end
    if scopeWaypoint and d.holdPlacement then
        if not (d.committedDry and t.source=="waypoint" and not d.blankXY and not chartGap
            and type(t.displayLease)=="function" and call(t.displayLease,path,t.quest,d.origin,goal,d.holdPlacement)
            and call(AT.IsPublishedWaypointFloorCurrent,path,p.map)~=false) then return false end
    elseif scopeWaypoint then
        local pin,owner,chart=call(t.rawPin)
        local _,epoch=call(AT.GetSignedOverviewPinEpoch)
        watchedSwitch.diag.targetNative("pin-unproved",pin,epoch,t.epoch)
        if t.source~="waypoint" or not finite(epoch) or epoch~=t.epoch or not ordinary(owner) or owner~=nil
            or not ordinary(pin) or type(pin)~="table" or not finite(pin.map) or not frac(pin.x,pin.y)
            or pin.map~=goal.map or pin.x~=goal.x or pin.y~=goal.y or call(t.has)~=true
            or not path.caveLayered and call(AT.DoesPublishedWaypointMatch,path,owner,chart)~=true
                and not call(t.displayLease,path,t.quest,d.origin,goal)
            or not path.caveLayered and call(AT.IsPublishedWaypointFloorCurrent,path,p.map)==false then return watchedSwitch.diag.reject("atomic-pin-target-floor") end
    else
        if not (t.source=="selected" or t.source=="watched" or t.source=="hud" or t.source=="nearby" or t.source=="order")
            or call(t.held,q)~=true or call(AT.IsQuestTurnInNavigation,q)==true
            or call(AT.HasPriorityWaypoint)~=false or call(t.complete,q,goal.map,goal.x,goal.y)~=false then return watchedSwitch.diag.reject("atomic-quest-held-role") end
        if (blankPosition or d.blankXY) and (t.source=="selected" or t.source=="nearby" or t.source=="hud" or t.source=="order" or t.source=="watched") then
            if not (ordinary(t.xyReady) and type(t.xyReady)=="function" and ordinary(t.xyComplete)
                and type(t.xyComplete)=="function" and rawequal(t.log.ReadyForTurnIn,t.xyReady)
                and rawequal(t.log.IsComplete,t.xyComplete)) then return watchedSwitch.diag.reject("atomic-objective-reader") end
            if not watchedSwitch.ink.incomplete(t.markerReceipt~=nil,t.xyComplete,q,pcall(t.xyReady,q)) then
                return watchedSwitch.diag.reject("atomic-objective-ready")
            end
        end
        local permitDual=d.blankXY~=nil and t.markerReceipt~=nil and not scopeWaypoint
        if (blankPosition or d.blankXY) and t.markerReceipt
            and call(watchedSwitch.ink.objectiveRows,t.log,q,t.markerReceipt.rows)~=t.markerReceipt.rows then
            return watchedSwitch.diag.reject("atomic-xy-objectives-changed")
        end
        local marker=watchedSwitch.ink.markerCurrent(t,goal,d.markerGap~=nil and t.markerReceipt==d.markerGap or permitDual)
        if marker=="gap" and permitDual then
            d.markerGap=t.markerReceipt
            if not chartGap then d.dualGap=true end
            d.atomicPending=true
        end
        if marker~="current" and marker~="gap" or duplicateGap and marker~="gap" then return watchedSwitch.diag.reject("atomic-native-marker") end
    end
    local bodyOK,x,y,z,w=pcall(t.body,"player")
    local function vectorXY(value)
        if ordinary(value) and value then return call(value.GetXY,value) end
    end
    local posOK,vec=pcall(t.position,p.map,"player")
    watchedSwitch.diag.body(bodyOK,x,y,z,w,posOK,vec)
    local u,v=vectorXY(vec)
    blankPosition=blankPosition or d.blankXY~=nil
    local now=call(GetTime)
    local retainedXY=d.blankXY~=nil and finite(t.xyAt) and d.blankXY==t.xyAt
        and finite(now) and now>=t.xyAt
    local cleanBlank=blankPosition and (stationary or retainedXY) and posOK and ordinary(vec) and vec==nil
    local function readForward(ok,...)
        if not ok then return end
        local id,pos=...
        return id,pos,select("#",...)==0
    end
    local uv=call(t.vector,d.origin.x,d.origin.y)
    if not ordinary(uv) or not uv then return false end
    local W,world,forwardGap=readForward(pcall(t.forward,p.map,uv))
    local X,Y=vectorXY(world)
    if not (bodyOK and finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and w==t.world
        and (cleanBlank or finite(u) and finite(v) and u==d.origin.x and v==d.origin.y)) then return watchedSwitch.diag.reject("atomic-body-stock-projection") end
    if forwardGap then
        local width,height=call(t.maps.GetMapWorldSize,p.map)
        if not (finite(width) and finite(height) and width==d.w and height==d.h
            and d.committedDry and d.atomicPending and not stationary and not chartGap and not blankPosition
            and not path.caveLayered and not d.markerGap and d.rawPlayerChart==p.map
            and watchedSwitch.ink.committed==p and t.displayLease and finite(d.w) and finite(d.h)
            and d.w>0 and d.h>0 and p.minimapData and d.w==p.minimapData.w and d.h==p.minimapData.h) then return false end
    elseif not (finite(W) and W==w and finite(X) and finite(Y) and (x-X)^2+(y-Y)^2<=.20^2) then
        return watchedSwitch.diag.reject("atomic-body-stock-projection")
    end
    if blankPosition and not cleanBlank then return watchedSwitch.diag.reject("atomic-stock-not-blank") end
    -- Zero returns only. With both directions missing, the committed
    -- display must also pass the independent pairedBody proof below.
    local inverseGap=false
    local function inverseReceipt(ok,...)
        if not ok then return false end
        if select("#",...)==0 and d.committedDry and d.atomicPending and not stationary
            and not blankPosition and not path.caveLayered and not d.markerGap
            and (not chartGap and d.rawPlayerChart==p.map or chartGap and not t.micro and d.rawPlayerChart==nil)
            and watchedSwitch.ink.committed==p and t.displayLease then inverseGap=true;return true end
        local M,position=...
        local a,b=vectorXY(position)
        return finite(M) and M==p.map and finite(a) and finite(b)
            and math.abs(a-d.origin.x)<=1e-6 and math.abs(b-d.origin.y)<=1e-6
    end
    local point=call(t.vector,x,y)
    if not (ordinary(point) and point and inverseReceipt(pcall(t.inverse,w,point,p.map))) then
        return watchedSwitch.diag.reject("atomic-forward-inverse")
    end
    if stationary then
        local origin=p.minimapOrigin or p.minimapData and p.minimapData.origin
        if not origin or origin.map~=d.origin.map or origin.x~=d.origin.x or origin.y~=d.origin.y
            or (x-t.x)^2+(y-t.y)^2>.03^2 or math.abs(z-t.z)>.12
            or duplicateGap and (x~=t.x or y~=t.y or z~=t.z)
            or not heldMinimapProjectionMatches(p,true) then return watchedSwitch.diag.reject("atomic-stationary-projection") end
    end
    if path.caveLayered then
        if call(AT.IsCavePathCurrent,path)==true then return true end
        -- A new suffix of the same exact immutable cave-context chain
        -- is a visual replacement, not a new floor or navigation owner.
        -- Never freeze the old suffix after any physical displacement.
        local nextPath=d.path
        return not stationary and nextPath and nextPath.caveLayered==true and path.caveContext~=nil
            and rawequal(path.caveContext,nextPath.caveContext)
            and call(AT.IsCavePathCurrent,nextPath)==true or false
    end
    if call(IsIndoors)~=false or path.current71542Graph~=true then return watchedSwitch.diag.reject("atomic-dry-mode") end
    local published=not d.holdPlacement and not forwardGap and not d.dualGap and not chartGap and call(AT.CheckPublishedDryWalk,path,t.quest,d.origin)==true
    local replacement=not forwardGap and not published and not chartGap and not scopeWaypoint and not d.blankXY and not d.markerGap
        and (d.atomicPending or d.path and d.path~=path)
        and type(t.replacementInk)=="function" and call(t.replacementInk,d.origin,goal)==true
    local dual,dualOwner
    local confirmedMarker=d.committedDry and not chartGap and cleanBlank and not d.markerGap
        and t.markerReceipt and not scopeWaypoint and watchedSwitch.ink.markerCurrent(t,goal,false)=="current"
    if not published and not replacement and cleanBlank and retainedXY and not scopeWaypoint
        and (confirmedMarker or d.dualGap==true and d.markerGap~=nil and d.markerGap==t.markerReceipt) then
        dual,dualOwner=call(AT.CheckRetainedDualGapInk,path,t.quest,d.origin,goal,function()
            -- Both original prior-positive receipts are fixed. A restored or
            -- changed native reader requires normal reconciliation.
            local at=call(GetTime)
            local receipt=t.markerReceipt
            return finite(at) and finite(t.xyAt) and at>=t.xyAt
                and (confirmedMarker or receipt==d.markerGap) and finite(receipt.at) and at>=receipt.at
                and rawequal(t.log.GetQuestObjectives,receipt.reader)
                and rawequal(t.log.ReadyForTurnIn,receipt.ready)
                and rawequal(t.log.IsComplete,receipt.complete)
                and call(watchedSwitch.ink.objectiveRows,t.log,t.quest,receipt.rows)==receipt.rows
        end,d.ownerGap and function()return watchedSwitch.ink.ownerLeaseCurrent(t,d)end or nil,t.displayLease,confirmedMarker)
        dual=ordinary(dual) and dual==true and ordinary(dualOwner) and type(dualOwner)=="function"
    end
    local chartInk,chartOwner
    if chartGap and (not d.blankXY or retainedXY and cleanBlank)
        and (scopeWaypoint and t.source=="waypoint" and not d.markerGap or not scopeWaypoint and t.markerReceipt)
        and t.chartHit==t.maps.GetMapInfoAtPosition then
        chartInk,chartOwner=call(AT.CheckRetainedDryChartInk,path,t.quest,d.origin,goal,function()
            local at=call(GetTime)
            if d.blankXY and not (finite(at) and finite(t.xyAt) and d.blankXY==t.xyAt and at>=t.xyAt) then return watchedSwitch.diag.reject("atomic-xy-receipt") end
            if scopeWaypoint then
                local pin,owner,chart=call(t.rawPin)
                local _,epoch=call(AT.GetSignedOverviewPinEpoch)
                return currentChart() and ordinary(pin) and type(pin)=="table" and finite(pin.map) and frac(pin.x,pin.y)
                    and pin.map==goal.map and pin.x==goal.x and pin.y==goal.y
                    and ordinary(owner) and owner==nil and finite(epoch) and epoch==t.epoch
                    and call(t.has)==true and (call(AT.DoesPublishedWaypointMatch,path,owner,chart)==true
                        or call(t.displayLease,path,t.quest,d.origin,goal)~=nil)
            end
            local receipt=t.markerReceipt
            return currentChart() and receipt~=nil
                and (not d.markerGap or receipt==d.markerGap and finite(at) and finite(receipt.at) and at>=receipt.at)
                and rawequal(t.log.GetQuestObjectives,receipt.reader)
                and rawequal(t.log.ReadyForTurnIn,receipt.ready) and rawequal(t.log.IsComplete,receipt.complete)
                and call(watchedSwitch.ink.objectiveRows,t.log,t.quest,receipt.rows)==receipt.rows
        end,d.ownerGap and function()return watchedSwitch.ink.ownerLeaseCurrent(t,d)end or nil,d.blankXY~=nil,d.markerGap~=nil,t.displayLease,inverseGap)
        chartInk=ordinary(chartInk) and chartInk==true and ordinary(chartOwner) and type(chartOwner)=="function"
    end
    local pinUV=scopeWaypoint and not published and not chartGap and retainedXY and cleanBlank
        and watchedSwitch.ink.pinUV(t,path,d,goal)
    local function displayValid()
        if d.holdPlacement then
            if inverseGap or forwardGap then return false end
            local function prior(candidate,id,pose,target)
                return t.displayLease(candidate,id,pose,target,d.holdPlacement)
            end
            return call(AT.CheckPersistentDryDisplayInk,path,t.quest,d.origin,goal,prior)==true
        end
        if inverseGap and forwardGap then
            if type(x)~="number" then return false end
            return watchedSwitch.ink.pairedBody(p,t,d,path,goal,x,y,z,w)
        end
        return call(AT.CheckPersistentDryDisplayInk,path,t.quest,d.origin,goal,t.displayLease,inverseGap,forwardGap)==true
    end
    local displayOnly=pinUV or not published and not chartGap and not d.blankXY and not dual and not chartInk
        and type(t.displayLease)=="function" and displayValid()
    -- The preceding proof may be temporarily unavailable after an
    -- equivalent signed dry route is published. A positively certified
    -- identical suffix can stage a VISUAL handoff, not revive the old
    -- planner result or bypass any ownership, floor, or receipt check.
    local successor=not (stationary or scopeWaypoint or forwardGap or inverseGap or chartGap or blankPosition
        or ownerGap or d.atomicPending or d.markerGap or d.holdPlacement or published or replacement or dual or chartInk or displayOnly)
        and watchedSwitch.ink.sameDrySuccessor(p,d)~=nil
        and call(AT.CheckPublishedDryWalk,d.path,t.quest,d.origin)==true
    if not published and not replacement and not dual and not chartInk and not displayOnly and not successor then return watchedSwitch.diag.reject("atomic-publication-receipt") end
    if replacement or successor then
        local receipt=t.markerReceipt
        if not (receipt and t.log.GetQuestObjectives==receipt.reader and t.log.ReadyForTurnIn==receipt.ready
            and t.log.IsComplete==receipt.complete and call(AT.IsQuestTurnInNavigation,q)==false
            and call(watchedSwitch.ink.objectiveRows,t.log,q,receipt.rows)==receipt.rows) then return watchedSwitch.diag.reject("atomic-objective-rows") end
    end
    local D=t.atlas and t.atlas.Current71542Worlds and t.atlas.Current71542Worlds[w]
    if not D or D.navigationBuild~=71542 or D.cells~=67 then return watchedSwitch.diag.reject("atomic-terrain-domain") end
    local read=call(t.reader,w)
    if type(read)~="function" then return watchedSwitch.diag.reject("atomic-terrain-reader") end
    local step=(1600/3)/D.cells
    local mask,h=call(read,math.floor(x/step-D.tx*D.cells),math.floor(y/step-D.ty*D.cells))
    watchedSwitch.diag.floor(mask,h,z)
    if not (finite(mask) and mask>0 and finite(h) and math.abs(z-h)<=4) then return watchedSwitch.diag.reject("atomic-source-floor") end
    if d.atomicPending or d.blankXY or replacement or displayOnly or successor then
        -- During a replacement solve only a fresh physical pose on the
        -- old signed source chain can authorize retaining it. No off-route
        -- connector, projected gap or distant line may be held.
        local points=path.waypoints
        local segment=d.committedDry and (p.minimapSegment or old.segment) or trimSegment or old.segment
        if not ordinary(points) or type(points)~="table" or not finite(segment) then return watchedSwitch.diag.reject("atomic-old-chain") end
        -- Use only unchanged same-zone metric axes for the proximity
        -- check. Never synthesize world vertices or join other charts.
        local bx,by=x,y
        if forwardGap then bx,by=0,0 end
        local function ground(pt)
            if ordinary(pt) and type(pt)=="table" and finite(pt.map) and frac(pt.x,pt.y) then
                if forwardGap then
                    if pt.map==p.map then return relative(d,pt.x,pt.y) end
                    return
                end
                local W,P=call(t.forward,pt.map,call(t.vector,pt.x,pt.y))
                local X,Y=vectorXY(P)
                if finite(W) and W==w and finite(X) and finite(Y) then return X,Y end
            end
        end
        local priorLeg
        for i=math.max(1,segment-3),math.min(#points-1,segment+8) do
            local X,Y=ground(points[i]);local A,B=ground(points[i+1])
            if X and A then
                local dx,dy=A-X,B-Y
                local len=dx*dx+dy*dy
                local f=len>0 and math.max(0,math.min(1,((bx-X)*dx+(by-Y)*dy)/len)) or 0
                if (checkLeg or d.xyProbe) and i==segment and segment==p.minimapSegment and f>0 and f<1
                    and points[i].map==p.map and points[i+1].map==p.map and finite(t.x) and finite(t.y) then
                    local before=(t.x-X)*dx+(t.y-Y)*dy
                    if before>0 and before<len then priorLeg=i end
                end
                if (bx-X-dx*f)^2+(by-Y-dy*f)^2<=3.5^2 or i==1 and f==0 and d.committedDry and len>0
                    and ((bx-X)*dy-(by-Y)*dx)^2<=3.5^2*len
                    and watchedSwitch.ink.atHead(p,t,d,path,x,y,z,w) then
                    d.headOnly=d.committedDry and i==1 and f==0 and (bx-X)^2+(by-Y)^2>3.5^2 or nil
                    if chartInk then
                        if call(chartOwner)~=true or not currentChart() then return watchedSwitch.diag.reject("atomic-chart-owner") end
                        local ok2,x2,y2,z2,w2=pcall(t.body,"player")
                        local q2,s2=watchedSwitch.ink.ownerNow(t,d)
                        return ok2 and finite(x2) and finite(y2) and finite(z2) and finite(w2)
                            and x2==x and y2==y and z2==z and w2==w
                            and finite(q2) and q2==q and ordinary(s2) and s2==source
                            and routeFaction()==t.side and AT.char==t.character and AT.db==t.settings
                            and C_Map==t.maps and C_QuestLog==t.log and AT.NQTDB==t.atlas
                            and AT.GetCaveWorldReaders==t.reader and t.atlas.Current71542Worlds[w]==t.terrain and providerCurrent()
                    end
                    if displayOnly then
                        local q2,s2=watchedSwitch.ink.ownerNow(t,d)
                        if not (finite(q2) and q2==q and ordinary(s2) and s2==source and currentChart()) then return watchedSwitch.diag.reject("atomic-display-owner") end
                        if not scopeWaypoint then
                            local receipt=t.markerReceipt
                            local marker=call(watchedSwitch.ink.markerCurrent,t,goal,d.markerGap~=nil)
                            if not (receipt and (marker=="current" or d.markerGap==receipt and marker=="gap")
                                and call(watchedSwitch.ink.objectiveRows,t.log,q,receipt.rows)==receipt.rows) then return watchedSwitch.diag.reject("atomic-display-marker-rows") end
                        end
                        if pinUV and not watchedSwitch.ink.pinUV(t,path,d,goal)
                            or not pinUV and not displayValid() then
                            return watchedSwitch.diag.reject("atomic-display-receipt")
                        end
                        local body2,a,b,c,e=pcall(t.body,"player")
                        local q3,s3=watchedSwitch.ink.ownerNow(t,d)
                        if not (body2 and finite(a) and finite(b) and finite(c) and finite(e) and a==x and b==y and c==z and e==w
                            and finite(q3) and q3==q and ordinary(s3) and s3==source and currentChart() and providerCurrent()
                            and scopeQuest==q and selectionSource==source and AT.char==t.character and AT.db==t.settings
                            and C_Map==t.maps and AT.NQTDB==t.atlas and AT.GetCaveWorldReaders==t.reader
                            and t.atlas.Current71542Worlds[w]==t.terrain) then return watchedSwitch.diag.reject("atomic-display-late-body") end
                        -- This proof belongs to the old pixels only. Do not
                        -- stamp a newly published path with the old lease or
                        -- exempt it from its own final provider validation.
                        if not d.path or d.path==path then
                            d.displayLease=t.displayLease;d.displayOnly=true
                        end
                        return true
                    end
                    if ownerGap and not replacement and not dual then
                        -- The native planner may have no measured owner,
                        -- but every late renderer read must still agree
                        -- with the exact previous private rank/watch.
                        local receipt=t.markerReceipt
                        local q2,s2=watchedSwitch.ink.ownerNow(t,d)
                        local marker=call(watchedSwitch.ink.markerCurrent,t,goal,d.markerGap~=nil)
                        if not (q2==q and ordinary(s2) and s2==source
                            and receipt and (marker=="current" or d.markerGap==receipt and marker=="gap")
                            and rawequal(t.log.GetQuestObjectives,receipt.reader)
                            and rawequal(t.log.ReadyForTurnIn,receipt.ready) and rawequal(t.log.IsComplete,receipt.complete)
                            and call(watchedSwitch.ink.objectiveRows,t.log,q,receipt.rows)==receipt.rows
                            and currentChart() and call(AT.CheckPublishedDryWalk,path,q,d.origin)==true) then return watchedSwitch.diag.reject("atomic-owner-gap") end
                        local q3,s3=watchedSwitch.ink.ownerNow(t,d)
                        local ok3,x3,y3,z3,w3=pcall(t.body,"player")
                        return finite(q3) and q3==q and ordinary(s3) and s3==source and ok3
                            and finite(x3) and finite(y3) and finite(z3) and finite(w3)
                            and x3==x and y3==y and z3==z and w3==w and currentChart()
                            and scopeQuest==q and selectionSource==source
                            and AT.char==t.character and AT.db==t.settings and C_Map==t.maps and C_QuestLog==t.log
                            and AT.GetCaveWorldReaders==t.reader and AT.NQTDB==t.atlas and t.atlas.Current71542Worlds[w]==t.terrain
                    end
                    if successor then
                        local again=watchedSwitch.ink.sameDrySuccessor(p,d)
                        local q2,s2=watchedSwitch.ink.ownerNow(t,d)
                        local ok2,x2,y2,z2,w2=pcall(t.body,"player")
                        local receipt=t.markerReceipt
                        return again~=nil and finite(q2) and q2==q and ordinary(s2) and s2==source
                            and ok2 and finite(x2) and finite(y2) and finite(z2) and finite(w2)
                            and x2==x and y2==y and z2==z and w2==w and currentChart()
                            and AT.char==t.character and AT.db==t.settings and C_Map==t.maps and C_QuestLog==t.log
                            and AT.NQTDB==t.atlas and AT.GetCaveWorldReaders==t.reader and t.atlas.Current71542Worlds[w]==t.terrain
                            and call(t.has)==false and call(t.held,q)==true and call(AT.IsQuestTurnInNavigation,q)==false
                            and receipt and call(watchedSwitch.ink.markerCurrent,t,goal,false)=="current"
                            and call(watchedSwitch.ink.objectiveRows,t.log,q,receipt.rows)==receipt.rows
                            and providerCurrent() and call(AT.CheckPublishedDryWalk,d.path,t.quest,d.origin)==true
                    end
                    if not replacement and not dual then return providerCurrent() end
                    if dual then
                        local ok2,x2,y2,z2,w2=pcall(t.body,"player")
                        local q2,s2=watchedSwitch.ink.ownerNow(t,d)
                        local at=call(GetTime)
                        local receipt=t.markerReceipt
                        local chart,has=call(t.best,"player"),call(t.has)
                        local valid=ok2 and finite(x2) and finite(y2) and finite(z2) and finite(w2)
                            and x2==x and y2==y and z2==z and w2==w
                            and finite(q2) and q2==q and ordinary(s2) and s2==source
                            and finite(at) and at>=t.xyAt
                    and (confirmedMarker or receipt==d.markerGap)
                    and call(watchedSwitch.ink.markerCurrent,t,goal,true)==(confirmedMarker and "current" or "gap")
                            and finite(chart) and chart==p.map and ordinary(has) and has==false
                            and AT.char==t.character and AT.db==t.settings and C_Map==t.maps and C_QuestLog==t.log
                        if not valid or call(dualOwner)~=true then return watchedSwitch.diag.reject("atomic-marker-late") end
                        -- Owner proof calls native rows. A callback may
                        -- change the physical pose or projection afterward.
                        local body3,X3,Y3,Z3,W3=pcall(t.body,"player")
                        local q3,s3=watchedSwitch.ink.ownerNow(t,d)
                        return body3 and finite(X3) and finite(Y3) and finite(Z3) and finite(W3)
                            and X3==x and Y3==y and Z3==z and W3==w
                            and finite(q3) and q3==q and ordinary(s3) and s3==source
                            and routeFaction()==t.side and AT.char==t.character and AT.db==t.settings
                            and C_Map==t.maps and C_QuestLog==t.log and AT.NQTDB==t.atlas
                            and AT.GetCaveWorldReaders==t.reader and t.atlas.Current71542Worlds[w]==t.terrain and providerCurrent()
                    end
                    -- Native calls during corridor projection may change
                    -- the owner or origin. Recheck the complete same receipt.
                    local q2,s2=watchedSwitch.ink.ownerNow(t,d)
                    local ok2,x2,y2,z2,w2=pcall(t.body,"player")
                    local valid=finite(q2) and q2==q and ordinary(s2) and s2==source
                        and ok2 and finite(x2) and finite(y2) and finite(z2) and finite(w2)
                        and x2==x and y2==y and z2==z and w2==w
                        and call(t.best,"player")==p.map and call(t.has)==false
                        and call(t.held,q)==true and call(AT.IsQuestTurnInNavigation,q)==false
                        and call(watchedSwitch.ink.markerCurrent,t,goal,false)=="current"
                        and call(watchedSwitch.ink.objectiveRows,t.log,q,t.markerReceipt.rows)==t.markerReceipt.rows
                        and call(t.replacementInk,d.origin,goal)==true and providerCurrent()
                    if valid and d.atomicPending and (not d.path or d.path==path) then
                        d.replacementInk=t.replacementInk
                    end
                    return valid
                end
            end
        end
        -- Hold only the already drawn pair. A published walk can be valid
        -- beside its first diagonal while stock player XY alone is blank.
        -- Require the very same signed cell and leg, never a pending solve.
        if priorLeg and published and retainedXY and cleanBlank and t.markerReceipt
            and not (stationary or d.atomicPending or d.markerGap or chartGap or ownerGap or t.micro)
            and (t.source=="selected" or t.source=="nearby") and p==watchedSwitch.ink.committed
            and math.floor(x/step-D.tx*D.cells)==math.floor(t.x/step-D.tx*D.cells)
            and math.floor(y/step-D.ty*D.cells)==math.floor(t.y/step-D.ty*D.cells)
            and (x-t.x)^2+(y-t.y)^2<=3.5^2 and providerCurrent() then
            if checkLeg then
                d.xyProbe,d.minimapSegment=true,priorLeg
                return false
            end
            if not (d.xyProbe and d.minimapSegment==priorLeg
                and watchedSwitch.ink.markerCurrent(t,goal,false)=="current"
                and call(watchedSwitch.ink.objectiveRows,t.log,q,t.markerReceipt.rows)==t.markerReceipt.rows) then return false end
            local function blank(ok,...)
                local value=...
                return ok and select("#",...)==1 and ordinary(value) and value==nil
            end
            if not blank(pcall(t.position,p.map,"player")) then return false end
            local q2,s2=watchedSwitch.ink.ownerNow(t,d)
            local ok,a,b,c,e=pcall(t.body,"player")
            d.xyConfirmed=true
            return ok and finite(a) and finite(b) and finite(c) and finite(e)
                and a==x and b==y and c==z and e==w and finite(q2) and q2==q and ordinary(s2) and s2==source
                and currentChart() and p.atomicInk==t and AT.char==t.character and AT.db==t.settings
                and C_Map==t.maps and t.maps.GetPlayerMapPosition==t.position and C_QuestLog==t.log
                and AT.GetCaveWorldReaders==t.reader and AT.NQTDB==t.atlas and t.atlas.Current71542Worlds[w]==D
                and providerCurrent()
        end
        return watchedSwitch.diag.reject("atomic-old-corridor-not-reproved")
    end
    if not chartGap and not blankPosition and published and finite(now) then
        t.chartAt=now
        if not ownerGap and not d.ownerGap and t.ownerLease then t.ownerAt=now end
    end
    if not blankPosition and finite(now) and (t.source=="selected" or t.source=="nearby"
        or t.source=="hud" or t.source=="order" or t.source=="watched"
        or scopeWaypoint and t.source=="waypoint" and not chartGap and published) then t.xyAt=now end
    local receipt=t.markerReceipt
    if receipt and not d.markerGap and (t.source=="selected" or t.source=="nearby" or t.source=="hud" or t.source=="order" or t.source=="watched") then
        local now=call(GetTime)
        if finite(now) and now>=receipt.at+.20 and t.log.GetQuestObjectives==receipt.reader
            and t.log.ReadyForTurnIn==receipt.ready and t.log.IsComplete==receipt.complete
            and call(watchedSwitch.ink.objectiveRows,t.log,t.quest,receipt.rows)==receipt.rows then
            receipt.at=now
        end
    end
    local valid=providerCurrent()
    if valid and d.headingProbe and published and not (chartGap or blankPosition or d.atomicPending or d.markerGap or ownerGap)
        and finite(x) and finite(y) and finite(z) and finite(w) then return true,x,y,z,w end
    return valid
end

-- Retain only the existing published ordinary dry route when stock XY
-- successfully returns nil AND the same current native body exactly
-- round-trips to its ordinary signed floor. The normal new-plan API
-- cannot use this origin. Carry the last positive XY's original positive receipt.
function watchedSwitch.ink.blankData(p,quest,deferDualProof)
    local t=p and p.atomicInk
    local old=p and p.snapshot
    local path=old and old.path
    local now=call(GetTime)
    if not (t and path and old.quest==quest and path==currentPath and (t.source=="selected" or t.source=="nearby" or t.source=="hud" or t.source=="order" or t.source=="watched")
        and selectionSource==t.source and p.status=="routed" and path.current71542Graph==true
        and not (path.caveLayered or p.bodyX or p.cornerX or p.shortVisible or p.minimapRecovering
            or scopeWaypoint or scopeGuide or scopeTurnIn or exteriorWake or p.coldGround)
        and finite(t.xyAt) and finite(now) and now>=t.xyAt
        and rawequal(C_Map,t.maps) and rawequal(UnitPosition,t.body) and rawequal(CreateVector2D,t.vector)
        and rawequal(t.maps.GetPlayerMapPosition,t.position) and rawequal(t.maps.GetBestMapForUnit,t.best)
        and rawequal(t.maps.GetWorldPosFromMapPos,t.forward) and rawequal(t.maps.GetMapPosFromWorldPos,t.inverse)
        and call(t.best,"player")==p.map) then return end
    local ok,stock=pcall(t.position,p.map,"player")
    if not ok or not ordinary(stock) or stock~=nil then return end
    local body,x,y,z,w=pcall(t.body,"player")
    watchedSwitch.diag.body(body,x,y,z,w)
    if not (body and finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and w==t.world) then return end
    local m,v=call(t.inverse,w,call(t.vector,x,y),p.map)
    if not (finite(m) and m==p.map and ordinary(v) and v) then return end
    local u,f=call(v.GetXY,v)
    if not frac(u,f) or u==0 and f==0 then return end
    local width,height=routeMapSize(m)
    if not (finite(width) and width>=0 and finite(height) and height>0) then return end
    local rotating=rotateEnabled()
    if not ordinary(rotating) or type(rotating)~="boolean" then return end
    local facing=rotating and call(GetPlayerFacing) or 0
    if not finite(facing) then return end
    local d={quest=quest,path=path,selected=old.selected,origin={map=m,x=u,y=f},w=width,h=height,
        cosine=math.cos(facing),sine=math.sin(facing),rotating=rotating,minimapProjection=true,
        rawPlayerChart=m,blankXY=t.xyAt,blankXYReady=t.xyReady,blankXYComplete=t.xyComplete,displayLease=t.displayLease}
    -- The full painter already requires atomic.current before drawing.
    -- For the second recovery attempt only, defer that expensive exact
    -- provider receipt to the atomic admission rather than repeat it.
    if deferDualProof and painted==p and currentPath==path
        and watchedSwitch.ink.markerCurrent(t,old.selected,true)=="gap" then
        d.markerGap=t.markerReceipt;d.dualGap=true;d.atomicPending=true
        return d
    end
    if watchedSwitch.ink.current(p,d,false,true,nil,not deferDualProof) and painted==p and currentPath==path then return d end
    if d.xyProbe and painted==p and currentPath==path then
        -- A second result is exclusively for pendingPaint, never a drawable
        -- replacement or a source of route progress or distance.
        return nil,d
    end
end

-- A raw chart gap is different from a blank scoped position. Only
-- the current previously published local dry path qualifies. The
-- atomic provider admission below independently proves parent zone.
function watchedSwitch.ink.blankChartData(p,quest,ownerOnly,committed)
    local t=p and p.atomicInk
    local old=p and p.snapshot
    local path=old and old.path
    local now=call(GetTime)
    if not (t and path and old.quest==quest and (path==currentPath or committed and watchedSwitch.ink.committed==p) and p.status=="routed"
        and path.current71542Graph==true and not path.caveLayered
        and (scopeWaypoint and t.source=="waypoint" and quest==-1 and finite(t.epoch)
            or not scopeWaypoint and t.markerReceipt
                and (t.source=="selected" or t.source=="nearby" or t.source=="watched" or t.source=="hud" or t.source=="order"))
        and selectionSource==t.source and not (scopeGuide or scopeTurnIn or exteriorWake
            or p.bodyX or p.cornerX or p.shortVisible or p.minimapRecovering or p.coldGround)
        and finite(now) and (not ownerOnly or finite(t.ownerAt) and now>=t.ownerAt
            and call(t.ownerLease)==true)
        and C_Map==t.maps and UnitPosition==t.body and t.maps.GetBestMapForUnit==t.best
        and t.maps.GetPlayerMapPosition==t.position and t.maps.GetMapInfoAtPosition==t.chartHit) then return end
    local ok,raw=pcall(t.best,"player")
    if not ok or not ordinary(raw) or raw~=nil and (not (ownerOnly or committed) or raw~=p.map and not (committed and t.micro==raw)) then return end
    local chartGap=raw==nil
    if chartGap and not (finite(t.chartAt) and now>=t.chartAt) then return end
    local readable,pos=pcall(t.position,p.map,"player")
    if not readable or not ordinary(pos) then return end
    local u,v,xyGap
    if pos then u,v=call(pos.GetXY,pos)
    elseif finite(t.xyAt) and now>=t.xyAt then
        local body,x,y,z,w=pcall(t.body,"player")
        if not (body and finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and w==t.world) then return end
        local m,point=call(t.inverse,w,call(t.vector,x,y),p.map)
        if not (finite(m) and m==p.map and ordinary(point) and point) then return end
        u,v=call(point.GetXY,point);xyGap=t.xyAt
    end
    if not frac(u,v) or u==0 and v==0 then return end
    local markerGap
    if not scopeWaypoint then
        local marker=watchedSwitch.ink.markerCurrent(t,old.selected,true)
        if marker=="gap" then markerGap=t.markerReceipt elseif marker~="current" then return end
    end
    local width,height=routeMapSize(p.map)
    if not (finite(width) and width>=0 and finite(height) and height>0) then return end
    local rotating=rotateEnabled()
    if not ordinary(rotating) or type(rotating)~="boolean" then return end
    local facing=0
    if rotating and not committed then facing=call(GetPlayerFacing) end
    if not finite(facing) then return end
    return {quest=quest,path=path,selected=old.selected,origin={map=p.map,x=u,y=v},w=width,h=height,
        cosine=math.cos(facing),sine=math.sin(facing),rotating=rotating,minimapProjection=true,
        rawPlayerChart=raw,blankChart=chartGap and t.chartAt or nil,blankXY=xyGap,blankXYReady=t.xyReady,
        blankXYComplete=t.xyComplete,markerGap=markerGap,dualGap=not chartGap and xyGap~=nil and markerGap~=nil or nil,
        atomicPending=true,ownerLease=t.ownerLease,ownerAt=t.ownerAt,ownerGap=ownerOnly and t.ownerAt or nil,displayLease=t.displayLease,
        committedDry=committed or nil,committedProjectionCache=committed and t.committedProjectionCache or nil}
end
-- Automatic census uses this only to defer releasing the exact existing
-- privately ranked owner during a short, independently proved raw chart
-- gap. It never paints, changes rank, or authorizes a walking solve.
function AT.CanHoldCurrentMinimapQuestInk(quest,map)
    local ink=watchedSwitch.ink
    local r=ink.presentation
    local switch=ink.switchFront
    if switch and switch.completionGap and switch.r==r and r.quest==quest and r.map==map
        and call(ink.switchFrontCurrent,switch)==true then return true end
    if r and r.quest==quest and r.map==map and r.nearbyGapHeld==true then
        if call(ink.presentationCurrent,r)==true then return true end
        -- An ordinary native census may run before the route observer
        -- can move its exact old minimap frame to a compatible new host.
        -- Keep this *private rank* only with the actual prior local bank,
        -- native incomplete owner/marker and signed current corridor;
        -- this does not certify new-host visibility or a target/ETA.
        if call(ink.presentationCurrent,r,true,true)==true
            and call(ink.privateLocalBodies,r.frame,r.bank,r.bank.used)==true then return true end
    end
    local committed=ink.committed
    local p=painted or committed
    -- A camera gap can publish a same-path world sample without a
    -- minimap receipt. Do not let it mask the still-visible bank during
    -- a subsequent chart gap. Only the full committed proof may defer
    -- the census here, never a different path or a superseded owner.
    if p and committed and p~=committed and not p.atomicInk and p.status=="routed"
        and p.snapshot and p.snapshot.quest==quest and p.snapshot.path==currentPath
        and committed.snapshot and committed.snapshot.path==currentPath
        and committed.map==map and committed.atomicInk and committed.atomicInk.source=="nearby"
        and committed.atomicInk.quest==quest and scopeQuest==quest and selectionSource=="nearby" then
        return watchedSwitch.ink.dryCommittedPaint(committed,quest,true,true)==true
    end
    local t=p and p.atomicInk
    if not (p and t and t.quest==quest and t.source=="nearby" and p.map==map and scopeQuest==quest
        and selectionSource=="nearby" and call(t.ownerLease)==true) then return false end
    if t.layeredNearbyGap and watchedSwitch.ink.layeredOwnerGap(p,quest,true) then return true end
    if watchedSwitch.ink.committed==p and watchedSwitch.ink.dryCommittedPaint(p,quest,true,true) then return true end
    local d=watchedSwitch.ink.blankChartData(p,quest,true)
    return d~=nil and watchedSwitch.ink.current(p,d,false,false) and painted==p
        and p.atomicInk==t and currentPath==p.snapshot.path
        or call(watchedSwitch.ink.freezeLast,p,quest,true)==true
end
function watchedSwitch.ink.holdBlankChart(p,quest)
    local d=p and p.minimapData
    if not (d and (d.blankChart or d.ownerGap) and p.snapshot and p.snapshot.quest==quest and p.snapshot.path==currentPath
        and p.status=="routed" and watchedSwitch.ink.current(p,d,true,false)) then return false end
    mapRoute,travelDetail,routeStatus=p.snapshot,p.detail,p.status
    return true
end

-- A missing ordinary stock XY is not a loss of player position when the
-- same native body, inverse, floor, owner and projection all independently
-- prove the already drawn stationary pose. Never renew the receipt here.
function watchedSwitch.ink.holdBlank(p,quest)
    local d=p and p.minimapData
    local now=call(GetTime)
    local positiveAt=p and p.at
    if p and p.atomicInk and (p.atomicInk.source=="selected" or p.atomicInk.source=="nearby" or p.atomicInk.source=="hud" or p.atomicInk.source=="order" or p.atomicInk.source=="watched") then positiveAt=p.atomicInk.xyAt end
    if not (p and d and p.snapshot and p.snapshot.path==currentPath
        and p.snapshot.quest==quest and p.status=="routed" and p.atomicInk
        and p.snapshot.path.current71542Graph==true and not p.snapshot.path.caveLayered
        and not (p.bodyX or p.cornerX or p.shortVisible or p.minimapRecovering)
        and finite(positiveAt) and finite(now) and now>=positiveAt
        and watchedSwitch.ink.current(p,d,true,true)) then return false end
    mapRoute,travelDetail,routeStatus=p.snapshot,p.detail,p.status
    return true
end

-- A positive incompatible projection revokes old screen geometry. A
-- successful ordinary nil read is not in itself a zoom/rotation change.
-- This check never paints a guessed projection.
function watchedSwitch.ink.frozenProjection(p)
    if not (p and p.minimapAt and finite(p.minimapScale) and p.minimapScale>0
        and finite(p.xLimit) and padOpenWake.miniReady() and frame and call(frame.IsShown,frame)==true) then return watchedSwitch.diag.reject("frozen-host") end
    local function read(fn,...)
        if not ordinary(fn) or type(fn)~="function" then return watchedSwitch.diag.reject("frozen-projection-read") end
        local ok,v=pcall(fn,...);return ok and ordinary(v),v
    end
    local a,w=read(Minimap.GetWidth,Minimap)
    local b,h=read(Minimap.GetHeight,Minimap)
    local c,yards=read(C_Minimap and C_Minimap.GetViewRadius)
    local provider=GetMinimapShape
    if not ordinary(provider) then return watchedSwitch.diag.reject("frozen-shape-provider") end
    local defaultRound=provider==nil
    if defaultRound~=(p.defaultRound==true) then return watchedSwitch.diag.reject("frozen-shape-provider") end
    local g,shape
    if defaultRound then
        if not (finite(w) and finite(h) and math.min(w,h)>=42 and finite(yards) and yards>0
            and not p.yLimit and not p.minimapMask) then return watchedSwitch.diag.reject("frozen-default-round") end
        g,shape=true,"ROUND"
    else g,shape=read(provider) end
    if not (a and b and c and g) then return watchedSwitch.diag.reject("frozen-size-values") end
    if w~=nil and not finite(w) or h~=nil and not finite(h) or yards~=nil and (not finite(yards) or yards<=0)
        or shape~=nil and type(shape)~="string" then return watchedSwitch.diag.reject("frozen-square-bounds") end
    local halfW=p.xLimit*p.minimapScale+1
    local halfH=p.yLimit and p.yLimit*p.minimapScale+1 or nil
    local radius=halfH and math.min(halfW,halfH) or halfW
    if halfH then
        if finite(w) and math.abs(w*.5-halfW)>.01 or finite(h) and math.abs(h*.5-halfH)>.01 then return watchedSwitch.diag.reject("frozen-round-bounds") end
    elseif finite(w) and w*.5<radius-.01 or finite(h) and h*.5<radius-.01
        or finite(w) and finite(h) and math.abs(math.min(w,h)*.5-radius)>.01 then return watchedSwitch.diag.reject("frozen-radius-changed") end
    if finite(yards) and math.abs(yards-radius/p.minimapScale)>.01 then return watchedSwitch.diag.reject("frozen-shape-changed") end
    if shape~=nil then
        local mask=masks[shape]
        if mask~=p.minimapMask or (mask or shape=="SQUARE") and not halfH
            or not mask and shape~="SQUARE" and halfH then return watchedSwitch.diag.reject("frozen-ignore-rotation") end
    end
    local ignored
    if C_Minimap and C_Minimap.IsRotateMinimapIgnored then
        local ok,v=read(C_Minimap.IsRotateMinimapIgnored)
        if not ok or v~=nil and type(v)~="boolean" then return watchedSwitch.diag.reject("frozen-rotation-read") end
        ignored=v
    end
    local getter=C_CVar and C_CVar.GetCVarBool or GetCVarBool
    local ok,rot=read(getter,"rotateMinimap")
    if not ok or rot~=nil and type(rot)~="boolean" then return watchedSwitch.diag.reject("frozen-rotation-changed") end
    if ignored==true then rot=false end
    if rot~=nil and rot~=p.minimapRotating then return watchedSwitch.diag.reject("frozen-facing-read") end
    if p.minimapRotating then
        local got,heading=read(GetPlayerFacing)
        if not got or heading~=nil and not finite(heading) then return watchedSwitch.diag.reject("frozen-facing-changed") end
        if finite(heading) and (math.abs(math.cos(heading)-p.minimapCosine)>=.008
            or math.abs(math.sin(heading)-p.minimapSine)>=.008) then return watchedSwitch.diag.reject("frozenProjection-13") end
    end
    return true
end

-- An ordinary empty automatic rank is not an instruction to cancel its
-- still positively held, same native layered objective. Trim the last
-- serialized signed suffix only; no planner or world-route publication.
function watchedSwitch.ink.readCommittedCamera(t,requireGap)
        if not (t and Minimap==t.host and ordinary(GetMinimapShape) and rawequal(GetMinimapShape,t.headingShape)
            and rawequal(GetPlayerFacing,t.facing) and rawequal(Minimap.GetWidth,t.headingWidth)
            and rawequal(Minimap.GetHeight,t.headingHeight) and rawequal(C_Minimap and C_Minimap.GetViewRadius,t.headingRadius)
            and rawequal(C_CVar and C_CVar.GetCVarBool or GetCVarBool,t.rotationGetter)
            and rawequal(C_Minimap and C_Minimap.IsRotateMinimapIgnored,t.rotationIgnored)) then return end
        local a,w=pcall(t.headingWidth,t.host)
        local b,h=pcall(t.headingHeight,t.host)
        local c,yards=pcall(t.headingRadius)
        local shape=GetMinimapShape==nil and "ROUND" or call(GetMinimapShape)
        local rotating,uncertain=rotateEnabled()
        if not (a and b and c and ordinary(w) and ordinary(h) and ordinary(yards)
            and (w==nil or finite(w) and w>=0) and (h==nil or finite(h) and h>=0)
            and (yards==nil or finite(yards) and yards>0)
            and ordinary(shape) and type(shape)=="string" and (shape=="ROUND" or shape=="SQUARE" or masks[shape])
            and ordinary(rotating) and type(rotating)=="boolean" and not uncertain) then return end
        local ok,facing=true,0
        if requireGap then
            if not rotating then return end
            facing,ok=watchedSwitch.ink.headingRead(pcall(t.facing))
        elseif rotating then ok,facing=pcall(t.facing) end
        if not ok or not ordinary(facing) or facing~=nil and not finite(facing) then return end
        if not w or not h or w==0 or h==0 or not yards or not facing then
            -- No transform is licensed. Preserve only already committed artwork.
            return w or 0,h,yards,shape,rotating,facing,nil,nil,nil,nil,true
        end
        if math.min(w,h)<42 then return end
        local radius=math.min(w,h)*.5
        local scale=radius/yards
        local mask=masks[shape]
        local xlim,ylim=(radius-1)/scale,nil
        if mask or shape=="SQUARE" then xlim,ylim=(w*.5-1)/scale,(h*.5-1)/scale end
        return w,h,yards,shape,rotating,facing,scale,xlim,ylim,mask
    end

function watchedSwitch.ink.layeredOwnerGap(p,quest,checkOnly,pending,holdOnly,successor)
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local path=snap and snap.path
    local ink=watchedSwitch.ink
    local function scope()
        return ink.committed==p and p.atomicInk==t and snap==p.snapshot
            and selectionSource==t.source and scopeQuest==quest and not(scopeGuide or scopeTurnIn)
            and (scopeWaypoint and t.source=="waypoint" or not scopeWaypoint and t.source~="waypoint")
            and AT.char==t.character and AT.db==t.settings and AT.db.enabled~=false and AT.db.showQuestRoute~=false
            and frame==t.frame and Minimap==t.host and C_Map==t.maps and C_QuestLog==t.log and C_SuperTrack==t.stock
            and AT.GetWalkingNavigationID==t.nav and AT.GetCaveWorldReaders==t.reader and AT.NQTDB==t.atlas
            and routeFaction()==t.side and call(t.layeredOwnerCurrent,pending)==true
            and ordinary(GetMinimapShape) and rawequal(GetMinimapShape,t.headingShape)
            and rawequal(GetPlayerFacing,t.facing) and rawequal(Minimap.GetWidth,t.headingWidth)
            and rawequal(Minimap.GetHeight,t.headingHeight) and rawequal(C_Minimap and C_Minimap.GetViewRadius,t.headingRadius)
            and rawequal(C_CVar and C_CVar.GetCVarBool or GetCVarBool,t.rotationGetter)
            and rawequal(C_Minimap and C_Minimap.IsRotateMinimapIgnored,t.rotationIgnored)
            and watchedSwitch.miniReady() and call(frame.IsShown,frame)==true
    end
    if not (t and snap and path and path.caveLayered==true and t.quest==quest
        and snap.quest==quest and p.status=="routed" and type(t.layeredNearbyGap)=="function"
        and not (p.bodyX or p.cornerX or p.shortVisible or p.coldGround or exteriorWake)
        and scope()) then return false end
    -- Camera is an independent current presentation input. A genuine
    -- same-host rotation/zoom/size change does not invalidate a signed
    -- terrain path: project the old remaining geometry into a complete
    -- fresh camera receipt before atomically replacing its pixels.
    local function camera() return ink.readCommittedCamera(t) end
    local W,H,R,shape,rotating,facing,scale,xlim,ylim,mask,gap=camera()
    local function cameraCurrent()
        if gap then return true end
        local a,b,c,d,e,f=camera()
        return a==W and b==H and c==R and d==shape and e==rotating and f==facing
    end
    local origin,seg,fraction=call(t.layeredNearbyGap,false,nil,nil,pending,checkOnly and holdOnly,successor)
    if not (finite(W) and origin and origin.map==p.map and frac(origin.x,origin.y) and finite(seg) and finite(fraction)
        and scope() and cameraCurrent()) then return false end
    if checkOnly then return true end
    local function geometryCurrent(commit)
        if not scope() then return false end
        local a,b,c=call(t.layeredNearbyGap,commit,seg,fraction)
        return a and a.map==origin.map and a.x==origin.x and a.y==origin.y and b==seg and c==fraction
            and ink.committed==p and scope()
    end
    local function current(commit)
        return geometryCurrent(commit) and cameraCurrent()
    end
    local last=p.layeredOwnerGapState
    if gap then
        if not current(true) then return false end
        p.layeredOwnerGapState=nil
    elseif not (last and last.x==origin.x and last.y==origin.y and last.seg==seg and last.fraction==fraction
        and last.W==W and last.H==H and last.R==R and last.shape==shape
        and last.rotating==rotating and last.facing==facing) then
        local w,h=routeMapSize(p.map)
        if not(finite(w) and w>0 and finite(h) and h>0 and current()) then return false end
        local d={quest=quest,path=path,selected=snap.selected,origin=origin,w=w,h=h,
            cosine=math.cos(facing),sine=math.sin(facing),rotating=rotating,minimapProjection=true,rawPlayerChart=p.map,committedProjectionCache=t.committedProjectionCache}
        ink.begin(path)
        local ok,count=pcall(paintMinimap,d,scale,xlim,ylim,seg,fraction,mask)
        local done,committed
        if ok and (not finite(count) or count<=0) then ink.abort();return false end
        if ok then done,committed=pcall(ink.commit,count,current) end
        if not done or not committed then
            -- A refused replacement does not invalidate the previous
            -- signed suffix. Keep it only with a fresh exact current
            -- proof and successful rollback; retry on the normal pulse.
            if ink.retiring or not ink.abort() or not current() then return false end
        else
            if not current(true) then return false end
            p.layeredOwnerGapState={x=origin.x,y=origin.y,seg=seg,fraction=fraction,W=W,H=H,R=R,shape=shape,rotating=rotating,facing=facing}
            p.minimapScale,p.xLimit,p.yLimit,p.minimapMask,p.defaultRound=scale,xlim,ylim,mask,GetMinimapShape==nil or nil
            p.minimapRotating,p.minimapCosine,p.minimapSine=rotating,math.cos(facing),math.sin(facing)
            p.minimapAt=call(GetTime)
        end
    elseif not current(true) then return false end
    p.turn,p.turnBasis=nil,nil
    clearTurnCue()
    watchedSwitch.frozenInk=true
    mapRoute,travelDetail,routeStatus=nil,nil,p.status
    if WorldMapFrame and call(WorldMapFrame.IsVisible,WorldMapFrame)==true then
        watchedSwitch.displayGap={quest=quest,path=path,selected=snap.selected,segment=seg,fraction=fraction,metricWitness=geometryCurrent}
    end
    return true
end

-- A physical paint receipt is separate from the solver's latest
-- published path and world snapshot. Call only from ordinary replacement
-- failure exits, not explicit cancellation/contradiction/arrival.
function watchedSwitch.ink.committedReplacement(d,scale,xlimit,ylimit,mask,defaultRound)
    local ink=watchedSwitch.ink
    local p=ink.committed
    local q=d.quest
    local goal=p and p.snapshot and p.snapshot.selected
    local oldPath=p and p.snapshot and p.snapshot.path
    -- The ordinary live dry painter already owns an unchanged published
    -- path. Do not promote every motion pulse to a replacement transaction.
    if oldPath and oldPath.current71542Graph==true and not oldPath.caveLayered
        and d.path==oldPath and painted==p and currentPath==oldPath then return end
    local transfer=goal and oldPath and oldPath.caveLayered and (d.path.caveLayered or d.path.current71542Graph)
        and d.selected and (d.selected.x~=goal.x or d.selected.y~=goal.y)
        and AT.db and AT.db.autoRouteRecalculate==true and (selectionSource=="selected" or selectionSource=="nearby")
        and d.rawPlayerChart==p.map and q==p.snapshot.quest and not (scopeTurnIn or scopeGuide or scopeWaypoint)
    if not (p and goal and oldPath and (d.path.caveLayered or d.path.current71542Graph) and d.selected and d.selected.map==goal.map
        and (transfer or d.selected.x==goal.x and d.selected.y==goal.y) and p.map==d.origin.map
        and p.atomicInk and p.atomicInk.source==selectionSource) then return end
    local function priorCurrent()
        if transfer then return ink.layeredOwnerGap(p,q,true,nil,true,d) end
        if oldPath.caveLayered then return ink.layeredOwnerGap(p,q,true) end
        return ink.dryCommittedPaint(p,q,true,false)
    end
    local function nextCurrent()
        if d.path.caveLayered then return call(AT.IsCavePathCurrent,d.path)==true end
        return d.path.current71542Graph==true and call(AT.CheckPublishedDryWalk,d.path,d.quest,d.origin)==true
    end
    if not priorCurrent() or not nextCurrent() then return end
    local function valid()
        local w,h=call(Minimap.GetWidth,Minimap),call(Minimap.GetHeight,Minimap)
        local s,x,y,m,round=minimapBounds(w,h,viewYards(d.path and d.path.sw71542))
        local rotating=rotateEnabled()
        local facing=0
        if rotating then facing=call(GetPlayerFacing) end
        return ink.committed==p and s==scale and x==xlimit and y==ylimit and m==mask
            and (round==true)==(defaultRound==true) and ordinary(rotating) and rotating==d.rotating and finite(facing)
            and math.abs(math.cos(facing)-d.cosine)<.000001 and math.abs(math.sin(facing)-d.sine)<.000001
            and priorCurrent() and nextCurrent()
    end
    if valid() then return valid,transfer end
end

function watchedSwitch.ink.holdMarkerTransfer(p,quest,valid)
    local ink=watchedSwitch.ink
    if ink.retiring or ink.plan or AT.routeInkPair or p~=ink.committed or not p
        or call(valid)~=true or call(ink.visibleBodies,lines,lines.used,ink.pairVisible)~=true
        or call(AT.HasCommittedWorldPaint,p.snapshot,quest,nil,true)~=true
        or p~=ink.committed or call(valid)~=true then return false end
    painted=p
    mapRoute,travelDetail,distanceSource=nil,nil,nil
    routeStatus="loading"
    watchedSwitch.frozenInk=true
    return true
end

function watchedSwitch.ink.recordCommitted(p)
    local ink=watchedSwitch.ink
    local t=p and p.atomicInk
    local path=p and p.snapshot and p.snapshot.path
    if t and path and (t.layeredNearbyGap or path.current71542Graph==true and not path.caveLayered and type(t.displayLease)=="function")
        and frame and call(frame.IsShown,frame)==true and (lines.used or 0)>0 then
        if not t.committedProjectionCache then t.committedProjectionCache={} end
        ink.committed=p;ink.livePath=path
    else
        -- A transient UV gap may paint a verified same-path sample that
        -- cannot itself issue a new lease. Never erase the previous lease
        -- just because that sample succeeded. Reprove it against live data.
        local prior=ink.committed
        if not (prior and prior.snapshot.path==path and prior.snapshot.quest==p.snapshot.quest
            and p.status=="routed" and call(AT.IsCommittedWalkPaintCurrent,path)==true) then
            ink.committed=nil
        end
    end
end

function watchedSwitch.ink.dryCommittedPaint(p,quest,checkOnly,ownerOnly)
    local ink=watchedSwitch.ink
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local path=snap and snap.path
    if not (p==ink.committed and t and path and path.current71542Graph==true and not path.caveLayered
        and type(t.displayLease)=="function" and p.status=="routed" and snap.quest==quest
        and scopeQuest==quest and selectionSource==t.source and frame==t.frame and Minimap==t.host
        and not (scopeGuide or scopeTurnIn or exteriorWake)) then return false end
    local d=ink.blankChartData(p,quest,ownerOnly,true)
    if not d then return false end
    local W,H,R,shape,rotating,facing,scale,xlim,ylim,mask,gap=ink.readCommittedCamera(t)
    if not finite(W) then return false end
    -- Nearest-segment distance is invariant under rotation. Use chart axes
    -- only for progress math during a camera gap. Never draw with this basis.
    d.cosine,d.sine,d.rotating=gap and 1 or math.cos(facing),gap and 0 or math.sin(facing),rotating
    -- World projection uses the proven player/owner/path, never the
    -- minimap camera. A rotation between surfaces isn't a floor conflict.
    local function geometryCurrent()
        return ink.current(p,d,false) and ink.committed==p and p.atomicInk==t
            and scopeQuest==quest and selectionSource==t.source
    end
    -- A second GetPlayerFacing sample can become ordinary nil after a
    -- usable first one. It cannot authorize a transform or commit, but
    -- the existing strokes may survive on the independently proved walk.
    local lostFacing=false
    local function valid()
        if lostFacing or not geometryCurrent() then return false end
        if gap then return true end
        local w,h,r,m,rot,a=ink.readCommittedCamera(t)
        if w~=W or h~=H or r~=R or m~=shape or rot~=rotating then return false end
        lostFacing=rot==true and a==nil
        return not lostFacing and a==facing
    end
    local function canKeep()
        return valid() or lostFacing and geometryCurrent()
    end
    if not canKeep() then return false end
    if checkOnly then return true end
    local previous=p.minimapSegment or snap.segment
    if not finite(previous) then return false end
    local segment,fraction,best
    for i=math.max(1,previous-3),math.min(#path.waypoints-1,previous+8) do
        local x,y=offset(d,i);local A,B=offset(d,i+1)
        if x and A then
            local X,Y=A-x,B-y
            local len=X*X+Y*Y
            local f=len>0 and math.max(0,math.min(1,-(x*X+y*Y)/len)) or 0
            local a,b=x+f*X,y+f*Y
            local dist=a*a+b*b
            if not best or dist<best-.001 or math.abs(dist-best)<=.001 and math.abs(i-previous)<math.abs(segment-previous) then
                segment,fraction,best=i,f,dist
            end
        end
    end
    if not best or best>3.5^2 and not (d.headOnly and segment==1 and fraction==0) then return false end
    local last=p.committedDryState
    if gap or lostFacing then
        p.committedDryState=nil
    elseif not (last and last.x==d.origin.x and last.y==d.origin.y and last.segment==segment and last.fraction==fraction
        and last.W==W and last.H==H and last.R==R and last.shape==shape
        and last.rotating==rotating and last.facing==facing) then
        ink.begin(path)
        local ok,count=pcall(paintMinimap,d,scale,xlim,ylim,segment,fraction,mask)
        if ok and (not finite(count) or count<=0) then ink.abort();return false end
        local done,committed
        if ok then done,committed=pcall(ink.commit,count,valid) end
        if not done or not committed then
            if ink.retiring or not ink.abort() or not canKeep() then return false end
            -- The old bank is intact. Only the world view gets the fresh trim
            -- until a complete minimap replacement can be committed.
            p.committedDryState=nil
        else
            p.committedDryState={x=d.origin.x,y=d.origin.y,segment=segment,fraction=fraction,
                W=W,H=H,R=R,shape=shape,rotating=rotating,facing=facing}
            p.minimapSegment,p.minimapFraction=segment,fraction
            p.minimapScale,p.xLimit,p.yLimit,p.minimapMask,p.defaultRound=scale,xlim,ylim,mask,GetMinimapShape==nil or nil
            p.minimapRotating,p.minimapCosine,p.minimapSine=rotating,d.cosine,d.sine
            p.minimapOrigin=d.origin;p.minimapAt=call(GetTime)
        end
    elseif not canKeep() then return false end
    p.turn,p.turnBasis=nil,nil
    clearTurnCue()
    watchedSwitch.frozenInk=true
    mapRoute,travelDetail,routeStatus=nil,nil,p.status
    -- A proved dry chart gap is display-only. Forward the committed trim
    -- for this draw alone, without publishing a target or distance.
    if WorldMapFrame and call(WorldMapFrame.IsVisible,WorldMapFrame)==true then
        -- The map may paint after another movement sample. Validate the
        -- committed chain against *current* body, chart and native marker,
        -- without requiring the body to be frozen at the minimap sample.
        local function worldCurrent()
            if ink.committed~=p or p.atomicInk~=t or scopeQuest~=quest or selectionSource~=t.source then return false end
            local ok,id,kind=ink.displayOwner(t)
            if not ok or not ordinary(id) or not ordinary(kind) then return false end
            local now=ink.blankChartData(p,quest,id==nil and kind==nil,true)
            return now~=nil and ink.current(p,now,false) and ink.committed==p and p.atomicInk==t
        end
        watchedSwitch.displayGap={quest=quest,path=path,selected=snap.selected,segment=segment,fraction=fraction,metricWitness=worldCurrent}
        return true,watchedSwitch.displayGap
    end
    return true
end

-- Narrow read-only witness for an ordinary movement sample during a
-- world stroke handoff. No route creation, publication or owner change.
function AT.IsCommittedWalkPaintCurrent(path)
    local ink=watchedSwitch.ink
    local p=ink.committed
    if not (p and p.snapshot.path==path and p.atomicInk and not ink.retiring and not ink.plan) then return false end
    if p.atomicInk.source=="waypoint" and not rawequal(p.atomicInk.pinMatch,AT.DoesPublishedWaypointMatch) then return false end
    local ok,q,kind=ink.displayOwner(p.atomicInk)
    if not ok or not ordinary(q) or not ordinary(kind) then return false end
    return ink.dryCommittedPaint(p,p.snapshot.quest,true,q==nil and kind==nil)==true
end

function AT.ReadCommittedPaintOwner(path,quest,goal)
    local bank=watchedSwitch.ink
    local p=bank.committed
    local s=p and p.snapshot
    local target=s and s.selected
    if not (s and s.path==path and s.quest==quest and target and goal
        and goal.map==target.map and goal.x==target.x and goal.y==target.y
        and AT.IsCommittedWalkPaintCurrent(path) and bank.committed==p) then return end
    return s.quest,p.atomicInk.source
end

function watchedSwitch.ink.creditCorridor(p,from)
    local t,d=p and p.atomicInk,p and p.minimapData
    local snap=p and p.snapshot
    if not (t and d and snap and snap.path and snap.path.current71542Graph==true and snap.path.roadAware==false
        and from and from.map==p.map and frac(from.x,from.y) and finite(d.w) and d.w>0 and finite(d.h) and d.h>0
        and t.body==UnitPosition and t.reader==AT.GetCaveWorldReaders and t.atlas==AT.NQTDB and t.maps==C_Map
        and t.forward==C_Map.GetWorldPosFromMapPos and t.position==C_Map.GetPlayerMapPosition) then return false end
    local ok,x,y,z,w=pcall(t.body,"player")
    if not (ok and finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and w==t.world) then return false end
    local world,pos=call(t.forward,from.map,call(CreateVector2D,from.x,from.y))
    if not (finite(world) and world==w and ordinary(pos) and pos) then return false end
    local u,v=call(pos.GetXY,pos)
    if not (finite(u) and finite(v) and (u-x)^2+(v-y)^2<=.10^2
        and call(AT.IsRecoveredWaypointOriginGround,from,w,x,y,z)==true) then return false end
    local points=snap.path.waypoints
    local center=p.minimapSegment or snap.segment
    if not (ordinary(points) and type(points)=="table" and finite(center) and center>=1) then return false end
    for i=math.max(1,center-32),math.min(#points-1,center+48) do
        local a,b=points[i],points[i+1]
        if a.map==from.map and b.map==from.map and frac(a.x,a.y) and frac(b.x,b.y) then
            local px,py=(from.x-a.x)*d.w,(from.y-a.y)*d.h
            local dx,dy=(b.x-a.x)*d.w,(b.y-a.y)*d.h
            local len=dx*dx+dy*dy
            if len>0 then
                local f=math.max(0,math.min(1,(px*dx+py*dy)/len))
                if (px-f*dx)^2+(py-f*dy)^2<=offPathYards^2+.000001 then return true end
            end
        end
    end
    return false
end
-- Walking may leave its exact already-solved job private during an
-- ordinary native objective marker gap. This read-only receipt never
-- returns a path or authorizes a new route, trim, distance or arrival.
function AT.GetOrdinaryCreditWalkMarkerState(path,quest,from,goal)
    local ink=watchedSwitch.ink
    local r,p=ink.presentation,ink.committed
    local t=p and p.atomicInk
    local prior=p and p.snapshot and p.snapshot.selected
    if not (r and p and t and t.markerReceipt and path and path.current71542Graph==true and not path.caveLayered
        and not (scopeWaypoint or scopeGuide or scopeTurnIn) and r.path==path and p.snapshot.path==path
        and r.quest==quest and t.quest==quest and t.source==selectionSource and r.map==from.map
        and frac(from.x,from.y) and prior and goal and goal.map==from.map
        and prior.map==goal.map and prior.x==goal.x and prior.y==goal.y and call(AT.HasPriorityWaypoint)==false
        and call(AT.IsCompletedNativeQuestObjectivePoint,quest,goal.map,goal.x,goal.y)==false
        and ink.presentationCurrent(r,true,call(AT.RequiresWorldRouteReplacement,quest)==true)) then return end
    local kind=ink.markerCurrent(t,prior,true,true)
    if ink.presentation~=r or ink.committed~=p or p.atomicInk~=t or r.path~=path
        or not ink.presentationCurrent(r,true,call(AT.RequiresWorldRouteReplacement,quest)==true) then return end
    if kind=="gap" or kind=="credit-gap" then
        return ink.creditCorridor(p,from) and "gap" or "gap-off-corridor"
    end
    if kind=="current" or kind=="changed" or kind=="credit-conflict" then return kind end
end
function watchedSwitch.ink.nativeGap(d,quest)
    local ink=watchedSwitch.ink
    local blocked=ink.withdrawn
    if blocked and blocked.path~=d.path then ink.withdrawn,blocked=nil,nil end
    if scopeWaypoint or scopeGuide or scopeTurnIn then return false end
    local p=ink.committed
    local t=p and p.atomicInk
    local completedRetarget
    if not (t and t.markerReceipt and t.quest==quest and t.source==selectionSource
        and p.snapshot.path==d.path and d.path.current71542Graph and not d.path.caveLayered) then
        if not blocked then return false end
        local log=C_QuestLog
        if log and blocked.quest==quest and call(log.IsOnQuest,quest)==true
            and ink.markerCurrent({quest=quest,log=log,held=log.IsOnQuest,next=log.GetNextWaypoint,
                scoped=log.GetNextWaypointForMap},blocked.goal,false)=="current"
            and call(AT.IsCompletedNativeQuestObjectivePoint,quest,blocked.goal.map,blocked.goal.x,blocked.goal.y)==false
            and ink.objectiveRows(log,quest) then
            ink.withdrawn=nil
            return false
        end
    else
        local marker=ink.markerCurrent(t,p.snapshot.selected,true,true,true)
        if marker=="current" then return false end
        completedRetarget=(marker=="changed" or marker=="complete-gap") and call(ink.completedObjectiveAdvance,t,t.markerReceipt)==true
        if marker=="gap" and ink.dryCommittedPaint(p,quest,false,false) then return true end
        if marker=="gap" then return false end
        if marker=="credit-conflict" or marker=="complete-gap" then call(AT.WithdrawNativeCreditPath,d.path,quest,p.snapshot.selected) end
        local r=ink.presentation
        if marker=="credit-gap" and not blocked and r and r.path==d.path and r.quest==quest
            and r.map==d.origin.map and r.paint and r.paint.snapshot
            and r.paint.snapshot.selected and p.snapshot.selected
            and r.paint.snapshot.selected.map==p.snapshot.selected.map
            and r.paint.snapshot.selected.x==p.snapshot.selected.x and r.paint.snapshot.selected.y==p.snapshot.selected.y and ink.creditCorridor(p,d.origin)
            and call(ink.holdPresentation,"objective-credit-marker-gap","unproved")==true then return true end
    end
    ink.withdrawn=blocked or {path=d.path,quest=quest,goal=p.snapshot.selected}
    if t and p and ink.holdFront and ink.holdFront(p,d,quest) then
        currentPath=nil
        return true
    end
    local heldNext=completedRetarget and call(ink.captureRetargetFront,quest,selectionSource)==true
    painted,mapRoute,travelDetail,currentPath=nil,nil,nil,nil
    routeStatus="objective_missing"
    hide(heldNext and "native-objective-changed" or "cached-objective-no-longer-current","native marker or objective changed")
    return true
end
function watchedSwitch.ink.tryCommitted(quest)
    local ink=watchedSwitch.ink
    local p=ink.committed
    if ink.retiring or not p or not p.atomicInk or scopeQuest~=quest or statusQuest~=quest then return false end
    if ink.plan and not ink.abort() then return false end
    local path=p.snapshot and p.snapshot.path
    if path and path.caveLayered then return ink.layeredOwnerGap(p,quest)==true end
    if path and path.current71542Graph then
        local ok,q,kind=ink.displayOwner(p.atomicInk)
        if not ok or not ordinary(q) or not ordinary(kind) then return false end
        return ink.dryCommittedPaint(p,quest,false,q==nil and kind==nil)==true
    end
    return false
end

function watchedSwitch.ink.freezeLast(p,quest,checkOnly,headingCurrent,headingPose)
    local function vectorXY(value)
        if ordinary(value) and value then return call(value.GetXY,value) end
    end
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local path=snap and snap.path
    local goal=snap and snap.selected
    local data=p and p.minimapData
    local cave=path and path.caveLayered==true
    local headingOrigin=headingPose and headingCurrent and headingPose.origin
    if headingPose and not (headingCurrent and p.latestHeadingPose==headingPose and headingPose.receipt==t
        and headingPose.path==path and headingOrigin==p.minimapOrigin and not cave) then return false end
    local function displayCurrent()
        if cave then return call(t.caveDisplayLease,path,quest,t.source,goal)==true end
        return call(t.displayLease,path,quest,headingOrigin or data.origin,goal)~=nil
    end
    if not (t and data and snap and snap.quest==quest and t.quest==quest and scopeQuest==quest
        and t.source==selectionSource and p.status=="routed" and path==currentPath
        and (cave and type(t.caveDisplayLease)=="function" or path.current71542Graph==true and not cave and type(t.displayLease)=="function")
        and not (scopeGuide or scopeTurnIn or exteriorWake or p.bodyX or p.cornerX or p.shortVisible or p.coldGround)
        and AT.char==t.character and AT.db==t.settings and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and frame==t.frame and Minimap==t.host and C_Map==t.maps and C_QuestLog==t.log and C_SuperTrack==t.stock
        and UnitPosition==t.body and AT.GetWalkingNavigationID==t.nav and UnitGUID==t.guidRead
        and AT.NQTDB==t.atlas and AT.GetCaveWorldReaders==t.reader and routeFaction()==t.side
        and call(t.guidRead,"player")==t.guid and rawequal(t.maps.GetBestMapForUnit,t.best)
        and rawequal(t.maps.GetPlayerMapPosition,t.position) and rawequal(t.maps.GetMapInfo,t.info)
        and rawequal(t.maps.GetWorldPosFromMapPos,t.forward) and rawequal(t.maps.GetMapPosFromWorldPos,t.inverse)
        and rawequal(t.maps.GetMapInfoAtPosition,t.chartHit) and CreateVector2D==t.vector and GetBuildInfo==t.build
        and rawequal(t.maps.HasUserWaypoint,t.has) and rawequal(t.maps.GetUserWaypoint,t.get)
        and AT.GetSelectedUserWaypoint==t.rawPin and AT.IsCompletedNativeQuestObjectivePoint==t.complete
        and watchedSwitch.ink.frozenProjection(p) and displayCurrent()) then return watchedSwitch.diag.reject("freeze-scope-display-receipt") end
    local ownerData={ownerGap=t.ownerAt,ownerLease=t.ownerLease}
    local q,source=watchedSwitch.ink.ownerNow(t,ownerData)
    if not finite(q) or q~=quest or source~=t.source or call(AT.GetWalkingTravelSuspension)~=nil
        or not cave and call(IsIndoors)~=false or call(IsInInstance)~=false or call(IsSwimming)~=false or call(IsFlying)~=false
        or call(IsFalling)~=false or call(UnitOnTaxi,"player")~=false or call(UnitInVehicle,"player")~=false
        or call(UnitIsDeadOrGhost,"player")~=false then return watchedSwitch.diag.reject("freeze-owner-travel") end
    local ok,raw=pcall(t.best,"player")
    if not ok or not ordinary(raw) or raw~=nil and raw~=p.map then return watchedSwitch.diag.reject("freeze-native-chart") end
    if scopeWaypoint then
        local pin,owner,chart=call(t.rawPin)
        local _,epoch=call(AT.GetSignedOverviewPinEpoch)
        local target=t.fixedLiftPin or goal
        watchedSwitch.diag.targetNative("pin-unproved",pin,epoch,t.epoch)
        if not (ordinary(pin) and type(pin)=="table" and finite(pin.map) and frac(pin.x,pin.y)
            and pin.map==target.map and pin.x==target.x and pin.y==target.y
            and ordinary(owner) and owner==nil and finite(epoch) and epoch==t.epoch and call(t.has)==true) then return watchedSwitch.diag.reject("freeze-pin-owner-target") end
    else
        if call(t.has)~=false or call(AT.HasPriorityWaypoint)~=false or call(t.held,q)~=true
            or call(AT.IsQuestTurnInNavigation,q)~=false or call(t.complete,q,goal.map,goal.x,goal.y)~=false then return watchedSwitch.diag.reject("freeze-quest-held-role") end
        if not cave then
            local receipt=t.markerReceipt
            local marker=watchedSwitch.ink.markerCurrent(t,goal,true)
            if not (receipt and (marker=="current" or marker=="gap")
                and rawequal(t.log.GetQuestObjectives,receipt.reader) and rawequal(t.log.ReadyForTurnIn,receipt.ready)
                and rawequal(t.log.IsComplete,receipt.complete)
                and call(watchedSwitch.ink.objectiveRows,t.log,q,receipt.rows)==receipt.rows) then return watchedSwitch.diag.reject("freeze-native-marker-rows") end
        end
    end
    local body,x,y,z,w=pcall(t.body,"player")
    if not (body and ordinary(x) and ordinary(y) and ordinary(z) and ordinary(w)) then return watchedSwitch.diag.reject("freeze-body-read") end
    if x~=nil and not finite(x) or y~=nil and not finite(y) or z~=nil and not finite(z)
        or w~=nil and (not finite(w) or w~=t.world) then return watchedSwitch.diag.reject("freeze-body-domain") end
    local actualPose=finite(x) and finite(y) and finite(z) and z~=0 and finite(w)
    local version,build=call(t.build)
    if not ordinary(version) or not ordinary(build) or version~=t.version or build~=t.buildID
        or not rawequal(t.terrain,t.atlas and t.atlas.Current71542Worlds and t.atlas.Current71542Worlds[t.world]) then return watchedSwitch.diag.reject("freeze-build-terrain") end
    local stockOK,stock=pcall(t.position,p.map,"player")
    watchedSwitch.diag.body(body,x,y,z,w,stockOK,stock)
    if not stockOK or not ordinary(stock) then return watchedSwitch.diag.reject("freeze-stock-read") end
    if stock~=nil then
        local u,v=vectorXY(stock)
        if not frac(u,v) or u==0 and v==0 then return watchedSwitch.diag.reject("freeze-stock-coordinate") end
        if actualPose then
            local sw,point=call(t.forward,p.map,call(t.vector,u,v))
            local sx,sy=vectorXY(point)
            if not (finite(sw) and sw==w and finite(sx) and finite(sy) and (sx-x)^2+(sy-y)^2<=2^2) then return watchedSwitch.diag.reject("freeze-stock-body-conflict") end
        end
    end
    if actualPose then
        -- A current positive parent hit is stronger than the absent best
        -- chart. Denied/opaque or contradictory evidence is not a hold.
        local mi=call(t.info,p.map)
        local parent=ordinary(mi) and type(mi)=="table" and mi.parentMapID
        if not finite(parent) then return watchedSwitch.diag.reject("freeze-chart-parent") end
        local mapped,chart,point=pcall(t.inverse,w,call(t.vector,x,y),parent)
        if not mapped or not ordinary(chart) or not ordinary(point) then return watchedSwitch.diag.reject("freeze-parent-projection-read") end
        if chart~=nil or point~=nil then
            local u,v=vectorXY(point)
            if chart~=parent or not frac(u,v) then return watchedSwitch.diag.reject("freeze-parent-projection-result") end
            local hitOK,hit=pcall(t.chartHit,parent,u,v)
            if not hitOK or not ordinary(hit) then return watchedSwitch.diag.reject("freeze-parent-hit-read") end
            if hit~=nil and (type(hit)~="table" or not finite(hit.mapID) or hit.mapID~=p.map
                or not finite(hit.mapType) or hit.mapType~=3 or not finite(hit.parentMapID) or hit.parentMapID~=parent) then return watchedSwitch.diag.reject("freeze-parent-hit-conflict") end
        end
        -- A positively observed floor cannot be masked by a missing
        -- projection; reject an incompatible/unknown signed source cell.
        if not cave then
        local D=t.terrain;local read=call(t.reader,w)
        if not (D and type(read)=="function" and D.cells==67 and D.navigationBuild==71542) then return watchedSwitch.diag.reject("freeze-dry-terrain-domain") end
        local step=(1600/3)/D.cells
        local mask,h=call(read,math.floor(x/step-D.tx*D.cells),math.floor(y/step-D.ty*D.cells))
        watchedSwitch.diag.floor(mask,h,z)
        if not (finite(mask) and mask>0 and finite(h) and math.abs(z-h)<=4) then return watchedSwitch.diag.reject("freeze-source-floor") end
        -- If the current full pose has a usable local projection and is
        -- actually elsewhere, old pixels need a real new projection, not
        -- freezing at the prior player position.
        local prior=headingPose or t
        if x~=prior.x or y~=prior.y or z~=prior.z then
            local mapped,chart,point=pcall(t.inverse,w,call(t.vector,x,y),p.map)
            if not mapped or not ordinary(chart) or not ordinary(point) then return watchedSwitch.diag.reject("freeze-current-projection-read") end
            if chart~=nil or point~=nil then return watchedSwitch.diag.reject("freeze-current-projection-available") end
        end
        end
    elseif finite(z) and z~=0 and math.abs(z-t.z)>4 then return watchedSwitch.diag.reject("freeze-positive-height-change") end
    if headingCurrent and headingCurrent()~=true then return false end
    local current,chart=pcall(t.best,"player")
    local q2,s2=watchedSwitch.ink.ownerNow(t,ownerData)
    if not (current and ordinary(chart) and (chart==nil or chart==p.map)
        and finite(q2) and q2==q and ordinary(s2) and s2==source
        and painted==p and p.atomicInk==t and currentPath==path and watchedSwitch.ink.frozenProjection(p)
        and displayCurrent()) then return watchedSwitch.diag.reject("freeze-late-owner-projection") end
    if headingCurrent and (headingCurrent(true)~=true or painted~=p or p.atomicInk~=t or currentPath~=path) then return false end
    if not checkOnly then
        if t.fixedLiftPin and (type(t.fixedLiftMute)~="function" or call(t.fixedLiftMute)~=true
            or painted~=p or currentPath~=path or not displayCurrent()) then return false end
        watchedSwitch.frozenInk=true
        mapRoute,travelDetail,routeStatus=not headingPose and snap or nil,nil,p.status
    end
    return true
end

-- A successful ordinary nil from GetPlayerFacing is a documented native
-- read outage. Freeze existing pixels only at their positively unchanged
-- physical pose; do not invent an angle, move the line, or expose ETA.
function watchedSwitch.ink.revokeLatestHeading(p)
    if not (p and p.latestHeadingPose and painted==p) then return false end
    local rotating=rotateEnabled()
    if ordinary(rotating) and rotating==false then return false end
    local ok,angle=pcall(GetPlayerFacing)
    if ordinary(rotating) and rotating==true and ok and ordinary(angle) and finite(angle) then return false end
    -- Current native angle cannot produce a new geometry, and the exact
    -- last-render pose/owner/projection receipt was rejected. Do not let
    -- the older generic 1.25s projection hold resurrect these pixels.
    if ok and ordinary(angle) and angle==nil and watchedSwitch.ink.tryCommitted(scopeQuest) then return true end
    local goal=p.snapshot and p.snapshot.selected
    if ordinary(goal) and type(goal)=="table" and finite(goal.map) and frac(goal.x,goal.y) and p.atomicInk then watchedSwitch.latestHeadingRevoked={quest=p.snapshot.quest,source=p.atomicInk.source,map=goal.map,x=goal.x,y=goal.y} end
    p.latestHeadingPose,p.headingFrozen,p.minimapAt=nil,nil,nil
    mapRoute,travelDetail=nil,nil
    hide("latest-heading-receipt-revoked","current pose or projection incompatible")
    return false
end
function watchedSwitch.ink.holdHeading(p,quest)
    local t=p and p.atomicInk
    if not (t and not t.fixedLiftPin and p.minimapRotating==true and painted==p and finite(quest)
        and ordinary(Minimap) and Minimap and rawequal(Minimap,t.host)
        and rawequal(GetPlayerFacing,t.facing) and ordinary(t.facing) and type(t.facing)=="function"
        and rawequal(C_CVar and C_CVar.GetCVarBool or GetCVarBool,t.rotationGetter)
        and rawequal(C_Minimap and C_Minimap.IsRotateMinimapIgnored,t.rotationIgnored)
        and rawequal(AT.GetBundledWalkingAPI,t.provider)
        and rawequal(GetMinimapShape,t.headingShape)
        and rawequal(Minimap.GetWidth,t.headingWidth) and rawequal(Minimap.GetHeight,t.headingHeight)
        and rawequal(C_Minimap and C_Minimap.GetViewRadius,t.headingRadius)) then return watchedSwitch.ink.revokeLatestHeading(p) end
    local latest=p.latestHeadingPose
    if latest and not (latest.receipt==t and latest.path==p.snapshot.path and latest.origin==p.minimapOrigin
        and latest.world==t.world and finite(latest.x) and finite(latest.y) and finite(latest.z)
        and ordinary(latest.provider) and ordinary(AT.CheckPublishedDryWalk) and latest.provider==AT.CheckPublishedDryWalk) then latest=nil end
    local pose=latest or t
    local function positive(identityOnly)
        local function identities()
            return painted==p and p.atomicInk==t and p.minimapRotating==true
                and rawequal(C_Map,t.maps) and rawequal(UnitPosition,t.body)
                and ordinary(t.body) and type(t.body)=="function"
                and ordinary(t.best) and type(t.best)=="function"
                and ordinary(t.position) and type(t.position)=="function"
                and rawequal(C_Map.GetBestMapForUnit,t.best) and rawequal(C_Map.GetPlayerMapPosition,t.position)
                and ordinary(Minimap) and Minimap and rawequal(Minimap,t.host) and ordinary(GetMinimapShape) and ordinary(t.headingShape)
                and rawequal(t.facing,GetPlayerFacing) and rawequal(GetMinimapShape,t.headingShape)
                and rawequal(Minimap.GetWidth,t.headingWidth) and rawequal(Minimap.GetHeight,t.headingHeight)
                and rawequal(C_Minimap and C_Minimap.GetViewRadius,t.headingRadius)
                and rawequal(C_CVar and C_CVar.GetCVarBool or GetCVarBool,t.rotationGetter)
                and rawequal(C_Minimap and C_Minimap.IsRotateMinimapIgnored,t.rotationIgnored)
                and rawequal(AT.GetBundledWalkingAPI,t.provider)
                and (not latest or p.latestHeadingPose==latest and latest.receipt==t and latest.path==p.snapshot.path
                    and latest.origin==p.minimapOrigin and ordinary(AT.CheckPublishedDryWalk) and latest.provider==AT.CheckPublishedDryWalk)
        end
        if not identities() then return false end
        if identityOnly then
            if not latest then return true end
            local chart=call(t.best,"player")
            local ok,x,y,z,w=pcall(t.body,"player")
            return finite(chart) and chart==p.map and ok and finite(x) and finite(y) and finite(z) and finite(w)
                and x==pose.x and y==pose.y and z==pose.z and w==pose.world and identities()
        end
        local ok,h=pcall(t.facing)
        if not ok or not ordinary(h) or h~=nil or not identities() then return false end
        local w_=call(t.headingWidth,Minimap)
        if not identities() then return false end
        local h_=call(t.headingHeight,Minimap)
        if not identities() then return false end
        local rad=call(t.headingRadius)
        if not identities() then return false end
        local shape=t.headingShape==nil and "ROUND" or call(t.headingShape)
        if not identities() or not (finite(w_) and finite(h_) and finite(rad) and rad>0 and ordinary(shape) and type(shape)=="string" and ordinary(t.headingShapeValue) and shape==t.headingShapeValue) then return false end
        local rotating,uncertain=rotateEnabled()
        if uncertain or rotating~=true or not identities() or call(t.best,"player")~=p.map or not identities() then return false end
        local body,x,y,z,w=pcall(t.body,"player")
        if not (body and finite(x) and finite(y) and finite(z) and finite(w)
            and x==pose.x and y==pose.y and z==pose.z and w==pose.world) or not identities() then return false end
        local got,stock=pcall(t.position,p.map,"player")
        if not identities() then return false end
        local u,v
        if got and ordinary(stock) and stock then u,v=call(stock.GetXY,stock) end
        local o=p.minimapOrigin or p.minimapData and p.minimapData.origin
        return o and frac(u,v) and u==o.x and v==o.y and identities()
            and rawequal(t.facing,GetPlayerFacing) and rawequal(GetMinimapShape,t.headingShape)
            and rawequal(Minimap.GetWidth,t.headingWidth) and rawequal(Minimap.GetHeight,t.headingHeight)
            and rawequal(C_Minimap and C_Minimap.GetViewRadius,t.headingRadius)
            and rawequal(C_CVar and C_CVar.GetCVarBool or GetCVarBool,t.rotationGetter)
            and rawequal(C_Minimap and C_Minimap.IsRotateMinimapIgnored,t.rotationIgnored)
    end
    if not positive() or not watchedSwitch.ink.freezeLast(p,quest,false,positive,latest) then
        return watchedSwitch.ink.revokeLatestHeading(p)
    end
    local first=not p.headingFrozen
    p.headingFrozen=true
    if first then
        p.turn,p.turnBasis=nil,nil
        clearTurnCue()
        if painted==p and p.atomicInk==t and meter then call(meter.Hide,meter) end
    end
    return true
end

-- A real off-corridor body can ask for a replacement without changing
-- native destination. Preserve only the already shown ink while both old
-- and current bodies are on the same signed ordinary dry component and
-- the old provider, native target, chart and projection remain current.
-- No old path is adopted, moved, trimmed, connected or assigned an ETA.
function watchedSwitch.ink.detourCurrent(p,d,quest,movementOnly,reproject,switchDisplay)
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local path=snap and snap.path
    local goal=snap and snap.selected
    local from=d and d.origin
    local ink=watchedSwitch.ink
    -- Only an already positively admitted ordinary movement display
    -- may retain its ORIGINAL signed old quest while a distinct new held
    -- quest is independently native-positive. This does not extend any
    -- private marker/credit gap or native-pin receipt beyond 10 yards.
    local switched=movementOnly and switchDisplay and ink.switchFront==switchDisplay and p and p.movementHold
        and switchDisplay.movementFront==true and switchDisplay.p==p and switchDisplay.r==ink.presentation
        and switchDisplay.r.quest==quest and finite(switchDisplay.quest) and switchDisplay.quest>0
        and (switchDisplay.quest~=quest or switchDisplay.movementReturn==true and goal
            and switchDisplay.x==goal.x and switchDisplay.y==goal.y)
        and not switchDisplay.pinOwner and ink.questSource(switchDisplay.source)
        and switchDisplay.source~="turn-in" and switchDisplay.source~="nearby-turn-in"
        and (scopeQuest==switchDisplay.quest and selectionSource==switchDisplay.source
            or scopeQuest==switchDisplay.from and selectionSource==switchDisplay.source
            or switchDisplay.pendingScope==true and scopeQuest==switchDisplay.from and selectionSource==switchDisplay.fromSource)
    if switchDisplay and not switched then return false end
    if movementOnly and not (d and d.path==path and quest>0 and p==watchedSwitch.ink.committed
        and not (scopeWaypoint or scopeGuide or scopeTurnIn or d.displayOnly or d.atomicPending or d.blankXY or d.blankChart
            or d.ownerGap or d.dualGap or d.markerGap or d.recoveredOrigin or d.metricWitness or d.coldGround)
        and path and path.roadAware==false and path.current71542Graph==true
        and not (path.caveLayered or path.signedAlternative or path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.nearbyApproach or path.freewindApproach or path.gromgolApproach)) then return false end
    if not (t and snap and path and goal and p.minimapData and from
        and finite(quest) and snap.quest==quest and t.quest==quest and (switched or scopeQuest==quest)
        and (switched or t.source==selectionSource) and p.status=="routed"
        and path.current71542Graph==true and not path.caveLayered and type(t.displayLease)=="function"
        and not (scopeGuide or scopeTurnIn or exteriorWake or p.bodyX or p.cornerX or p.shortVisible or p.coldGround
            or d.metricWitness or d.recoveredOrigin or d.coldGround or d.blankChart or d.blankXY or d.ownerGap or d.dualGap)
        and from.map==p.map and d.rawPlayerChart==p.map and frac(from.x,from.y)
        and (not d.selected or d.selected.map==goal.map and d.selected.x==goal.x and d.selected.y==goal.y)
        and AT.char==t.character and AT.db==t.settings and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and frame==t.frame and Minimap==t.host and C_Map==t.maps and C_QuestLog==t.log and C_SuperTrack==t.stock
        and UnitPosition==t.body and AT.GetWalkingNavigationID==t.nav and UnitGUID==t.guidRead
        and AT.NQTDB==t.atlas and AT.GetCaveWorldReaders==t.reader and routeFaction()==t.side
        and call(t.guidRead,"player")==t.guid
        and t.detourGround==AT.IsRecoveredWaypointOriginGround and type(t.detourGround)=="function"
        and t.detourLayer==AT.GetNQTCaveLayerConnectivityReader and type(t.detourLayer)=="function"
        and rawequal(t.maps.GetBestMapForUnit,t.best) and rawequal(t.maps.GetPlayerMapPosition,t.position)
        and rawequal(t.maps.GetMapInfo,t.info) and rawequal(t.maps.GetMapInfoAtPosition,t.chartHit)
        and rawequal(t.maps.GetWorldPosFromMapPos,t.forward) and rawequal(t.maps.GetMapPosFromWorldPos,t.inverse)
        and CreateVector2D==t.vector and GetBuildInfo==t.build
        and rawequal(t.maps.HasUserWaypoint,t.has) and rawequal(t.maps.GetUserWaypoint,t.get)
        and AT.GetSelectedUserWaypoint==t.rawPin and AT.IsCompletedNativeQuestObjectivePoint==t.complete
        and (movementOnly and reproject or watchedSwitch.ink.frozenProjection(p))
        and call(AT.CheckPersistentDryDisplayInk,path,quest,from,goal,t.displayLease)==true) then return false end
    local ok,q,source=pcall(t.nav)
    if not (ok and finite(q) and q==(switched and switchDisplay.quest or quest) and ordinary(source)
        and source==(switched and switchDisplay.source or t.source))
        or call(AT.GetWalkingTravelSuspension)~=nil or call(IsIndoors)~=false or call(IsInInstance)~=false
        or call(IsSwimming)~=false or call(IsFlying)~=false or call(IsFalling)~=false
        or call(UnitOnTaxi,"player")~=false or call(UnitInVehicle,"player")~=false
        or call(UnitIsDeadOrGhost,"player")~=false then return false end
    local function target()
        if scopeWaypoint then
            local pin,owner=call(t.rawPin)
            local _,epoch=call(AT.GetSignedOverviewPinEpoch)
            return ordinary(pin) and type(pin)=="table" and finite(pin.map) and frac(pin.x,pin.y)
                and pin.map==goal.map and pin.x==goal.x and pin.y==goal.y and ordinary(owner) and owner==nil
                and finite(epoch) and epoch==t.epoch and call(t.has)==true
        end
        local receipt=t.markerReceipt
        local marker=watchedSwitch.ink.markerCurrent(t,goal,true)
        return call(t.has)==false and call(AT.HasPriorityWaypoint)==false and call(t.held,quest)==true
            and call(AT.IsQuestTurnInNavigation,quest)==false and call(t.complete,quest,goal.map,goal.x,goal.y)==false
            and receipt and (marker=="current" or not movementOnly and marker=="gap")
            and rawequal(t.log.GetQuestObjectives,receipt.reader) and rawequal(t.log.ReadyForTurnIn,receipt.ready)
            and rawequal(t.log.IsComplete,receipt.complete)
            and (call(watchedSwitch.ink.objectiveRows,t.log,quest,receipt.rows)==receipt.rows
                or movementOnly and marker=="current" and call(watchedSwitch.ink.partialObjectiveCredit,t.log,quest,receipt.rows)==true)
    end
    if not target() then return false end
    local version,build=call(t.build)
    local chartOK,chart=pcall(t.best,"player")
    local body,x,y,z,w=pcall(t.body,"player")
    local stockOK,stock=pcall(t.position,p.map,"player")
    watchedSwitch.diag.body(body,x,y,z,w,stockOK,stock)
    if not (ordinary(version) and version==t.version and ordinary(build) and build==t.buildID
        and chartOK and finite(chart) and chart==p.map
        and body and finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and w==t.world
        and stockOK and ordinary(stock) and stock) then return false end
    local u,v=call(stock.GetXY,stock)
    if not (frac(u,v) and u==from.x and v==from.y) then return false end
    local W,point=call(t.forward,p.map,call(t.vector,u,v))
    local X,Y
    if ordinary(point) and point then X,Y=call(point.GetXY,point) end
    local chart2,back=call(t.inverse,w,call(t.vector,x,y),p.map)
    local a,b
    if ordinary(back) and back then a,b=call(back.GetXY,back) end
    if not (finite(W) and W==w and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=1
        and finite(chart2) and chart2==p.map and frac(a,b)
        and math.abs(a-u)<=1e-6 and math.abs(b-v)<=1e-6) then return false end
    local info=call(t.info,p.map)
    local parent=ordinary(info) and type(info)=="table" and info.parentMapID
    if not finite(parent) then return false end
    local parentMap,vec=call(t.inverse,w,call(t.vector,x,y),parent)
    local A,B;if ordinary(vec) and vec then A,B=call(vec.GetXY,vec) end
    if not finite(parentMap) or parentMap~=parent or not frac(A,B) then return false end
    local hit=call(t.chartHit,parent,A,B)
    if not (ordinary(hit) and type(hit)=="table" and finite(hit.mapID) and hit.mapID==p.map
        and finite(hit.mapType) and hit.mapType==3 and finite(hit.parentMapID) and hit.parentMapID==parent) then return false end
    local D=t.terrain
    if not (D and D.navigationBuild==71542 and D.cells==67 and t.atlas.Current71542Worlds and rawequal(t.atlas.Current71542Worlds[w],D)
        and call(t.detourGround,from,w,x,y,z)==true
        and call(t.detourGround,t.movementBodyOrigin or p.minimapData.origin,w,t.x,t.y,t.z)==true) then return false end
    local step=(1600/3)/D.cells
    local r=t.detourReceipt
    if not r then
        local read=call(t.detourLayer,w)
        if type(read)~="function" then return false end
        local component=call(read,math.floor(t.x/step-D.tx*D.cells),math.floor(t.y/step-D.ty*D.cells),0)
        if not finite(component) or component<=0 then return false end
        r={read=read,component=component}
    end
    local currentComponent=call(r.read,math.floor(x/step-D.tx*D.cells),math.floor(y/step-D.ty*D.cells),0)
    if not finite(currentComponent) or currentComponent~=r.component then return false end
    local body2,A2,B2,Z2,W2=pcall(t.body,"player")
    local q2,s2=watchedSwitch.ink.ownerNow(t,{})
    if not (body2 and finite(A2) and finite(B2) and finite(Z2) and finite(W2)
        and A2==x and B2==y and Z2==z and W2==w and finite(q2) and q2==q and ordinary(s2) and s2==source
        and call(t.best,"player")==p.map and target() and (movementOnly and reproject or watchedSwitch.ink.frozenProjection(p))
        and AT.char==t.character and AT.db==t.settings and C_Map==t.maps and AT.NQTDB==t.atlas
        and AT.GetCaveWorldReaders==t.reader and AT.IsRecoveredWaypointOriginGround==t.detourGround
        and AT.GetNQTCaveLayerConnectivityReader==t.detourLayer
        and call(AT.CheckPersistentDryDisplayInk,path,quest,from,goal,t.displayLease)==true) then return false end
    local finalOK,q3,s3=pcall(t.nav)
    local finalBody,A3,B3,Z3,W3=pcall(t.body,"player")
    if not (finalOK and finite(q3) and q3==q and ordinary(s3) and s3==source
        and finalBody and finite(A3) and finite(B3) and finite(Z3) and finite(W3)
        and A3==x and B3==y and Z3==z and W3==w and C_Map==t.maps
        and AT.char==t.character and AT.db==t.settings and AT.NQTDB==t.atlas
        and AT.GetCaveWorldReaders==t.reader and AT.IsRecoveredWaypointOriginGround==t.detourGround
        and AT.GetNQTCaveLayerConnectivityReader==t.detourLayer) then return false end
    t.detourReceipt=r
    return not switched or ink.switchFront==switchDisplay and ink.committed==p and p.movementHold==true
end
function watchedSwitch.ink.holdDetour(p,d,quest,movementOnly)
    local ink=watchedSwitch.ink
    if ink.retiring or not ink.detourCurrent(p,d,quest,movementOnly) then return false end
    if not ink.abort() then return false end
    p.detourHold=true
    p.turn,p.turnBasis=nil,nil
    clearTurnCue()
    painted=p
    watchedSwitch.frozenInk=true
    mapRoute,travelDetail=nil,nil
    routeStatus=steadyStatus(d.path and "replan" or d.reason or "planning",d.origin.map)
    return true
end

function AT.CaptureGenericNativePinInkForLift(id,source)
    local p=painted
    local snap=p and p.snapshot
    local path=snap and snap.path
    local ctx=path and path.caveContext
    local goal=snap and snap.selected
    if not (id==-1 and source=="waypoint" and scopeQuest==id and scopeWaypoint
        and selectionSource==source and p and p.status=="routed" and snap.quest==id
        and path==currentPath and path.caveLayered==true and path.genericApproach==true
        and ctx and ctx.pinOwner and finite(ctx.pinEpoch) and worldRetreadPoint(goal)
        and frame and (lines.used or 0)>0 and call(frame.IsShown,frame)==true) then return end
    local host,art,maps=Minimap,frame,C_Map
    local epochRead,targetRead,pathRead=AT.GetSignedOverviewPinEpoch,AT.GetSelectedUserWaypoint,AT.IsCavePathCurrent
    local nativeOwner,revision=ctx.pinOwner,ctx.pinEpoch
    local map,u,v=goal.map,goal.x,goal.y
    local function current()
        local live=painted
        if not (scopeQuest==id and scopeWaypoint and selectionSource==source
            and live and live.snapshot and live.snapshot.path==path and currentPath==path
            and Minimap==host and frame==art and C_Map==maps
            and AT.GetSignedOverviewPinEpoch==epochRead and AT.GetSelectedUserWaypoint==targetRead
            and AT.IsCavePathCurrent==pathRead and AT.char==ctx.character and AT.db==ctx.settings
            and call(art.IsShown,art)==true and (lines.used or 0)>0 and heldMinimapProjectionMatches(live,true)) then return false end
        local owner,epoch=call(epochRead)
        local target,open=call(targetRead)
        return ordinary(owner) and rawequal(owner,nativeOwner) and finite(epoch) and epoch==revision
            and ordinary(open) and open==nil and worldRetreadPoint(target) and target.map==map
            and target.x==u and target.y==v and call(ctx.hasPin)==true
            and call(pathRead,path)==true and painted==live and currentPath==path
            and frame==art and Minimap==host and C_Map==maps and AT.GetSignedOverviewPinEpoch==epochRead
    end
    if current() then return current end
end

-- An authoritative current same-chart lift can replace an earlier
-- ordinary generic approximation without replacing the native pin.
-- The approximation is not a validated replacement route anymore;
-- keep its already drawn pixels only inside this one synchronous atomic
-- draw. A failed proof or paint must retire it, never freeze it.
function watchedSwitch.ink.fixedLiftReplacement(p,d,quest,pinOwner,pinEpoch,pinPoint,scale,xlim,ylim,mask,defaultRound)
    local old=p and p.snapshot
    local a=old and old.path
    local b=d and d.path
    local ac,bc=a and a.caveContext,b and b.caveContext
    local prior=p and p.minimapData
    local oldOrigin=prior and prior.origin
    local from=d and d.origin
    local stand=d and d.selected
    local pin=pinPoint and {map=pinPoint.map,x=pinPoint.x,y=pinPoint.y}
    local function point(a,b)
        return worldRetreadPoint(a) and worldRetreadPoint(b) and a.map==b.map and a.x==b.x and a.y==b.y
    end
    if not (p and painted==p and currentPath==a and old and old.quest==-1 and quest==-1
        and scopeWaypoint and selectionSource=="waypoint" and scopeQuest==-1
        and a and a.caveLayered==true and a.genericApproach==true and a.transitLeg~=true
        and b and b.caveLayered==true and b.transitLeg==true and not b.genericApproach
        and ac and bc and ac~=bc and ac.generic==true and not ac.transitKey and bc.transitKey~=nil
        and ac.pinOwner and rawequal(ac.pinOwner,pinOwner) and rawequal(bc.pinOwner,pinOwner)
        and finite(pinEpoch) and ac.pinEpoch==pinEpoch and bc.pinEpoch==pinEpoch
        and pin and point(old.selected,pin) and point(ac.original,pin) and point(ac.selected,pin)
        and stand and finite(stand.z) and point(bc.selected,stand) and bc.selected.z==stand.z
        and ac.snapshot and ac.snapshot.phase=="pin" and ac.snapshot.chart==ac.map
        and ac.snapshot.candidates and #ac.snapshot.candidates==1
        and ac.snapshot.candidates[1].evidence=="native-pin" and point(ac.snapshot.candidates[1],pin)
        and oldOrigin and from and point(oldOrigin,from) and p.map==from.map and pin.map==from.map and stand.map==from.map
        and prior.rawPlayerChart==from.map and d.rawPlayerChart==from.map
        and ac.raw==from.map and bc.raw==from.map and ac.map==from.map and bc.map==from.map
        and ac.world==bc.world and ac.side==bc.side and ac.guid==bc.guid and ac.D==bc.D
        and ac.character==bc.character and ac.settings==bc.settings
        and ac.chartReader==bc.chartReader and ac.positionReader==bc.positionReader and ac.bodyReader==bc.bodyReader
        and ac.waypointRead==bc.waypointRead and ac.hasPin==bc.hasPin
        and ac.terrainFactory==bc.terrainFactory and ac.terrainAtlas==bc.terrainAtlas
        and ac.terrainBase==bc.terrainBase and ac.terrainHazards==bc.terrainHazards
        and ac.terrainTiles==bc.terrainTiles and ac.terrainIndex==bc.terrainIndex
        and a.caveProgress and b.caveProgress and finite(a.caveProgress.x) and finite(a.caveProgress.y) and finite(a.caveProgress.z)
        and a.caveProgress.x==b.caveProgress.x and a.caveProgress.y==b.caveProgress.y and a.caveProgress.z==b.caveProgress.z
        and d.minimapProjection and p.minimapAt and p.minimapScale==scale and p.xLimit==xlim and p.yLimit==ylim
        and p.minimapMask==mask and (p.defaultRound==true)==(defaultRound==true)
        and p.minimapRotating==d.rotating and p.minimapCosine==d.cosine and p.minimapSine==d.sine
        and frame and (lines.used or 0)>0 and watchedSwitch.miniReady() and call(frame.IsShown,frame)==true) then return end
    local m,host,art,pool=C_Map,Minimap,frame,lines
    local epochRead=AT.GetSignedOverviewPinEpoch
    local nativeRead=AT.GetSelectedUserWaypoint
    local caveRead=AT.IsCavePathCurrent
    local coreRead=AT.CaptureFixedLiftApproachInk
    local snapshotRead=ac.snapshot.current
    local core=call(coreRead,bc.transitKey,bc.transitJob,stand,pin)
    if not ordinary(core) or type(core)~="function" or not ordinary(snapshotRead) or type(snapshotRead)~="function" then return end
    local function identity()
        return frame==art and lines==pool and Minimap==host and C_Map==m
            and AT.GetSignedOverviewPinEpoch==epochRead and AT.GetSelectedUserWaypoint==nativeRead
            and AT.IsCavePathCurrent==caveRead and AT.CaptureFixedLiftApproachInk==coreRead
            and ac.snapshot.current==snapshotRead and AT.char==ac.character and AT.db==ac.settings
            and ordinary(m) and m and m.GetUserWaypoint==ac.waypointRead and m.HasUserWaypoint==ac.hasPin
            and m.GetBestMapForUnit==ac.chartReader and m.GetPlayerMapPosition==ac.positionReader and UnitPosition==ac.bodyReader
            and scopeWaypoint and scopeQuest==-1 and selectionSource=="waypoint"
            and (painted==p and currentPath==a or painted and painted.snapshot and painted.snapshot.path==b and currentPath==b)
    end
    local function current()
        if not identity() or not watchedSwitch.miniReady() or call(art.IsShown,art)~=true then return false end
        local owner,epoch=call(epochRead)
        local target,third=call(nativeRead)
        local id,source=call(AT.GetWalkingNavigationID)
        if not (ordinary(owner) and rawequal(owner,pinOwner) and finite(epoch) and epoch==pinEpoch
            and point(target,pin) and ordinary(third) and third==nil and call(ac.hasPin)==true
            and finite(id) and id==-1 and ordinary(source) and source=="waypoint"
            and call(snapshotRead)==true and call(core)==true and call(caveRead,b)==true and identity()) then return false end
        local ok,x,y,z,w=pcall(ac.bodyReader,"player")
        if not (ok and finite(x) and finite(y) and finite(z) and finite(w) and w==ac.world
            and x==b.caveProgress.x and y==b.caveProgress.y and z==b.caveProgress.z
            and call(ac.chartReader,"player")==from.map and identity()) then return false end
        local rotating,uncertain=rotateEnabled()
        if uncertain or not ordinary(rotating) or type(rotating)~="boolean" or rotating~=d.rotating then return false end
        local heading=rotating and call(GetPlayerFacing) or (not rotating and 0)
        local ss,xx,yy,mm,rr=minimapBounds(call(host.GetWidth,host),call(host.GetHeight,host),viewYards(false))
        return finite(heading) and math.cos(heading)==d.cosine and math.sin(heading)==d.sine
            and ss==scale and xx==xlim and yy==ylim and mm==mask and (rr==true)==(defaultRound==true)
            and call(core)==true and call(caveRead,b)==true and identity()
            and call(function()
                local owner2,epoch2=call(epochRead)
                local target2,open2=call(nativeRead)
                return ordinary(owner2) and rawequal(owner2,pinOwner) and finite(epoch2) and epoch2==pinEpoch
                    and point(target2,pin) and ordinary(open2) and open2==nil
                    and call(ac.hasPin)==true and identity()
            end)==true
    end
    if current() then return current end
end

local function holdPainted(quest,from)
    -- A double-blank projection was proven only for its exact active
    -- sample. Losing that proof is not permission to show stale pixels.
    if painted and painted.coldGround and not from then return false end
    if not painted or painted.snapshot.quest~=quest or painted.faction~=routeFaction()
        or not routeFloorCurrent(painted.snapshot.path,from) then return false end
    local now=call(GetTime) or 0
    if not finite(now) then return false end
    local age=now-painted.at
    local extended=age>1.25
    if age<0 or extended and (from or not scopeWaypoint or age>3) then return false end
    local map=call(C_Map and C_Map.GetBestMapForUnit,"player")
    if watchedSwitch.routeChartConflict(painted.minimapData or painted.snapshot,map) then return false end
    if extended and (not ordinary(map) or map~=nil) then return false end
    if finite(map) and map~=painted.map
        and call(AT.GetOutdoorMicroRouteParent,map)~=painted.map then return false end
    if call(IsIndoors)==true or call(IsInInstance)==true then return false end
    if scopeWaypoint then
        local goal,openOwner,rawChart=call(AT.GetSelectedUserWaypoint)
        local prior=painted.snapshot.selected
        if not goal or not prior or goal.map~=prior.map or goal.x~=prior.x or goal.y~=prior.y
            or call(AT.DoesPublishedWaypointMatch,painted.snapshot.path,openOwner,rawChart)==false
            or call(AT.IsPublishedWaypointFloorCurrent,painted.snapshot.path,map)==false then return false end
        if extended then
            local data=painted.minimapData
            if not data or data.rawPlayerChart~=painted.map
                or call(AT.CanHoldStationaryNativePin,painted.snapshot.path,data.origin,goal,rawChart,openOwner)~=true then return false end
            if openOwner then
                -- Its active controller may have panned, closed or changed
                -- provider. Redraw only the already published path through
                -- the normal checked canvas, then confirm its original pin
                -- and dry pose once more before retaining either surface.
                local render=AT.RenderWorldQuestRoute
                if type(render)=="function" then
                    local old=painted
                    if not pcall(render,old.status,quest,old.snapshot) or not rawequal(painted,old)
                        or call(AT.CanHoldStationaryNativePin,old.snapshot.path,data.origin,goal,rawChart,openOwner)~=true then
                        return false
                    end
                    local finished=call(GetTime)
                    if not finite(finished) or finished<now or finished-old.at>3 then return false end
                end
            end
        end
    elseif scopeGuide then
        if not sameGuideTarget(quest,painted.snapshot.selected) then return false end
    elseif scopeTurnIn then
        if heldTurnInReplaced(quest,painted.snapshot.selected) then return false end
    elseif heldObjectiveCompleted(quest,painted.snapshot.selected) then
        return false
    end
    mapRoute,travelDetail,routeStatus=painted.snapshot,painted.detail,painted.status
    -- The world route may outlive one position sample, but old minimap
    -- pixels no longer describe it after a zoom or mask/size change.
    if painted.bodyX or painted.cornerX or painted.shortVisible or not painted.minimapAt or now-painted.minimapAt>(extended and 3 or 1.25)
        or not heldMinimapProjectionMatches(painted,extended) then
        painted.minimapAt=nil
        hide("held-projection-expired-or-unproved","unproved")
    end
    return true
end

-- The stock path event may be the first wake after a focus-ID switch
-- that happened without player XY. Unlike the ordinary cold-target
-- cache, this receipt catches the case that never sampled targets.
local function readFocusPoseTarget(receipt)
    local maps,log,stock=receipt.maps,receipt.log,receipt.stock
    if not rawequal(C_Map,maps) or not rawequal(C_QuestLog,log) or not rawequal(C_SuperTrack,stock)
        or not rawequal(AT.char,receipt.char) or not rawequal(AT.db,receipt.settings)
        or AT.db.autoFocus~=true or AT.db.enabled==false or AT.db.showQuestRoute==false then return end
    local q,source=call(AT.GetWalkingNavigationID)
    if not finite(q) or q~=receipt.quest or not ordinary(source) or source~="nearby" then return end
    local id,tracked=call(stock.GetSuperTrackedQuestID),call(stock.IsSuperTrackingQuest)
    local held,ready=call(log.IsOnQuest,q),call(AT.IsQuestReadyForTurnIn,q)
    if not finite(id) or id~=q or not ordinary(tracked) or tracked~=true
        or not ordinary(held) or held~=true or not ordinary(ready) or ready~=false then return end
    local side,rawMap=routeFaction(),call(maps.GetBestMapForUnit,"player")
    local _,build=call(GetBuildInfo)
    local info=call(maps.GetMapInfo,receipt.map)
    if not (side and side==receipt.side and ordinary(build) and build==receipt.build
        and finite(rawMap) and rawMap==receipt.map and ordinary(info) and type(info)=="table") then return end
    local mapID,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not (finite(mapID) and mapID==rawMap and finite(kind) and kind==zone and finite(parent)
        and (parent==1414 or parent==1415)) then return end
    local function off(fn,...)
        local a=call(fn,...);return ordinary(a) and a==false
    end
    if not (off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying) and off(IsFalling)
        and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
        and off(InCombatLockdown)) then return end
    local types=Enum and Enum.SuperTrackingType
    if types and types.Quest~=nil then
        local v=call(stock.GetHighestPrioritySuperTrackingType)
        if not ordinary(v) or v~=types.Quest then return end
    end
    for _,name in ipairs(coldTrackingConflicts) do
        local getter=rawget(stock,name)
        if not ordinary(getter) or type(getter)=="function" and not off(getter) then return end
    end
    local ok,x,y=pcall(log.GetNextWaypointForMap,q,rawMap)
    local global,m,u,v=pcall(log.GetNextWaypoint,q)
    if ok and global and ordinary(x) and ordinary(y) and ordinary(m) and ordinary(u) and ordinary(v)
        and x==nil and y==nil and m==nil and u==nil and v==nil then return nil,true end
    if not ok or not global or not pointOK(rawMap,x,y) or not ordinary(m) or not ordinary(u) or not ordinary(v)
        or (m~=nil or u~=nil or v~=nil) and (not pointOK(m,u,v) or m~=rawMap or x~=u or y~=v) then return end
    return {map=rawMap,x=x,y=y},nil,m~=nil
end

local function rememberNewFocusPose(old,quest,map,originalAt,allowBody)
    local maps,log,stock=C_Map,C_QuestLog,C_SuperTrack
    local side,now=routeFaction(),call(GetTime)
    local _,build=call(GetBuildInfo)
    if not (AT.char and ordinary(maps) and type(maps)=="table" and ordinary(log) and type(log)=="table"
        and ordinary(stock) and type(stock)=="table" and side and finite(now) and ordinary(build)
        and (build=="71139" or build=="71309" or build=="71346")) then return end
    if originalAt and (now<originalAt or now-originalAt>.8) then return end
    local receipt={prior=old,quest=quest,map=map,char=AT.char,settings=AT.db,maps=maps,
        stock=stock,log=log,side=side,build=build,at=originalAt or now}
    local goal,empty,paired=readFocusPoseTarget(receipt)
    receipt.goal=goal
    if goal and paired and allowBody and type(UnitPosition)=="function" then
        local ok,x,y,z,world=pcall(UnitPosition,"player")
        if ok and ordinary(x) and ordinary(y) and ordinary(z) and ordinary(world)
            and (x==nil and y==nil and z==nil and world==nil
                or x==0 and y==0 and finite(z) and (world==0 or world==1)) then
            receipt.bodyReader,receipt.mapReader=UnitPosition,maps.GetPlayerMapPosition
        end
    end
    if empty then receipt.empty=call(AT.GetEmptyAutomaticFocusPoseToken,old,quest,map) end
    if goal or receipt.empty then newFocusPose=receipt end
end

local function wasLocalReadyHandoffOrigin(oldPaint,old,source,map)
    if not (oldPaint and oldPaint.snapshot.quest==old and oldPaint.map==map
        and oldPaint.faction==routeFaction() and (source=="nearby" or source=="nearby-turn-in")) then return false end
    local snap=oldPaint.snapshot
    local target,path=snap.selected,snap.path
    if not target or target.map~=map or not path then return false end
    return sameColdQuestPath(path,target,target) or source=="nearby-turn-in"
        and (path.verifiedTurnInApproach==true or path.nearbyApproach==true) and path.roadAware==false
        and not path.measuredFloorOrigin and not path.signedAlternative and not path.questSurveyPhase
end

local function rememberNewReadyFocusPose(old,quest,map)
    local ready=call(AT.GetAwaitingNativeTurnInRouteToken)
    local maps,stock,log=C_Map,C_SuperTrack,C_QuestLog
    local now=call(GetTime)
    if not (ready and ready.quest==quest and ready.map==map and finite(now) and maps and stock and log) then return end
    local chart,tracking,id=call(maps.GetBestMapForUnit,"player"),call(stock.IsSuperTrackingQuest),call(stock.GetSuperTrackedQuestID)
    if not (finite(chart) and chart==map and ordinary(tracking) and tracking==true and finite(id) and id==quest) then return end
    newFocusPose={prior=old,quest=quest,map=map,at=now,ready=ready,maps=maps,stock=stock,log=log,
        poseReader=maps.GetPlayerMapPosition,bodyReader=UnitPosition,body=call(AT.CaptureAwaitingReadyBody,ready,now)}
end

local function wakeNewReadyFocusPose(receipt)
    if not (rawequal(receipt.maps,C_Map) and rawequal(receipt.stock,C_SuperTrack)
        and rawequal(receipt.log,C_QuestLog) and rawequal(receipt.poseReader,C_Map.GetPlayerMapPosition)
        and rawequal(receipt.bodyReader,UnitPosition)) then newFocusPose=nil;return false end
    local ok,pos=pcall(receipt.poseReader,receipt.map,"player")
    if ok and ordinary(pos) and pos==nil then
        if not receipt.body or call(AT.WakeAwaitingNativeTurnInRoute,receipt.ready,receipt.body)~=true then return false end
        receipt.usingBody=true
        call(AT.CancelQuestWalking)
        metadata=nil
        return true
    end
    local x,y
    if ok and ordinary(pos) and pos then x,y=call(padOpenWake.readXY,pos) end
    if not pointOK(receipt.map,x,y) then newFocusPose=nil;return false end
    if call(AT.WakeAwaitingNativeTurnInRoute,receipt.ready)~=true then return false end
    newFocusPose=nil
    call(AT.CancelQuestWalking)
    metadata=nil
    return true
end

local function wakeNewFocusPose(receipt)
    if newFocusPose~=receipt then return false end
    local now=call(GetTime)
    if not finite(now) or now<receipt.at or now-receipt.at>.8 or scopeQuest~=receipt.quest
        or receipt.prior==scopeQuest or selectionSource~=(receipt.ready and "nearby-turn-in" or "nearby") then
        newFocusPose=nil;return false
    end
    if receipt.usingBody then return false end
    if routeStatus~="position" then newFocusPose=nil;return false end
    if receipt.ready then return wakeNewReadyFocusPose(receipt) end
    local goal,empty,paired=readFocusPoseTarget(receipt)
    if receipt.empty and empty then return false end -- no new destination yet
    if not goal or receipt.goal and (goal.x~=receipt.goal.x or goal.y~=receipt.goal.y) then
        newFocusPose=nil;return false
    end
    local ok,pos=pcall(receipt.maps.GetPlayerMapPosition,receipt.map,"player")
    if ok and ordinary(pos) and pos==nil then
        -- A genuinely new destination may also arrive while the chart
        -- vector is still missing. Walking must authenticate the body.
        if receipt.empty and paired then
            if call(AT.PrimeLateAutomaticFocusPoseTarget,receipt.empty,goal,true)~=true then return false end
            newFocusPose=nil
            return true
        end
        -- The direct chart vector can lag after the real body returns.
        -- Only the existing signed, reciprocal ground proof may wake B.
        if not (receipt.goal and paired and receipt.bodyReader
            and rawequal(receipt.bodyReader,UnitPosition)
            and rawequal(receipt.mapReader,receipt.maps.GetPlayerMapPosition)) then return false end
        local x,y,current=coldNearbyQuestOrigin(receipt.maps,receipt.map,receipt.quest)
        if newFocusPose~=receipt or not pointOK(receipt.map,x,y) or not current
            or current.map~=goal.map or current.x~=goal.x or current.y~=goal.y then return false end
        newFocusPose=nil
        return call(AT.PrimeNewAutomaticFocusTarget,receipt.quest,receipt.map,goal)==true
    end
    if not ok or not ordinary(pos) or not pos then newFocusPose=nil;return false end
    local x,y=call(padOpenWake.readXY,pos)
    if not pointOK(receipt.map,x,y) then newFocusPose=nil;return false end
    if receipt.empty then
        if call(AT.PrimeLateAutomaticFocusPoseTarget,receipt.empty,goal)~=true then return false end
        newFocusPose=nil
        return true
    end
    newFocusPose=nil
    return call(AT.PrimeNewAutomaticFocusTarget,receipt.quest,receipt.map,goal)==true
end

-- A warm, verified, same-ID quest destination changed while the old
-- ordinary route is still published. Only that paint may identify the stale
-- direct vector; don't generalize this to arbitrary incompatible positions.
local function noteHandedOffPose(previous)
    handedOffPose=nil
    if not (previous and not previous.postCredit and previous.autoAuthority and previous.warmNative) then return end
    local old,got,from=previous.autoAuthority,painted and painted.snapshot,painted and painted.minimapData
    local claim=previous.warmNative
    local now=call(GetTime)
    if not (from and from.origin and got and got.quest==previous.quest and old.map==previous.map and from.origin.map==previous.map
        and not painted.coldGround and not painted.bodyX and frac(from.origin.x,from.origin.y)
        and from.origin.x~=0 and from.origin.y~=0 and finite(now) and now>=painted.at and now-painted.at<=.4
        and sameColdQuestPath(got.path,got.selected,old)
        and claim.owner==AT.char and claim.settings==AT.db and claim.maps==C_Map
        and claim.log==C_QuestLog and claim.stock==C_SuperTrack and claim.side==routeFaction()) then return end
    local x,y=call(claim.log.GetNextWaypointForMap,previous.quest,previous.map)
    local map,u,v=call(claim.log.GetNextWaypoint,previous.quest)
    if not frac(x,y) or x==0 and y==0 or x==old.x and y==old.y
        or not finite(map) or map~=previous.map or not frac(u,v) or x~=u or y~=v then return end
    local info=call(claim.maps.GetMapInfo,map)
    if not ordinary(info) or type(info)~="table" then return end
    local id,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not (finite(id) and id==map and finite(kind) and kind==zone and finite(parent)
        and (parent==1414 or parent==1415)) then return end
    handedOffPose={quest=previous.quest,map=map,x=from.origin.x,y=from.origin.y,owner=claim.owner,settings=claim.settings,
        maps=claim.maps,log=claim.log,stock=claim.stock,side=claim.side,world=parent==1415 and 0 or 1,
        targetX=x,targetY=y,at=now}
end

-- Expose an already calculated turn only for an unambiguous, current
-- ordinary local pin route. Neither this cue nor its reads can create a
-- path, move a pin, authorize arrival, or choose any transport.
local function localPinTurn(d,previous,side)
    local detail,path,from=travelDetail,d.path,d.origin
    local selected=d.selected
    -- Stay within roughly half an ordinary atlas cell of this signed leg.
    if not (scopeWaypoint and d.quest==-1 and side
        and detail and (detail.turn=="Turn left" or detail.turn=="Turn right")
        and detail and finite(detail.bend) and finite(detail.toTurn) and detail.toTurn>0 and detail.toTurn<=55
        and finite(d.turnFit) and d.turnFit<=4^2
        and selected and selected.map==from.map and d.rawPlayerChart==from.map and path.roadAware==false
        and not (d.bodyPainted or d.recoveredOrigin or d.metricWitness or d.coldGround or d.caveStaging or d.minimapRecovering
            or path.nearbyApproach or path.observedApproach or path.verifiedTurnInApproach or path.measuredFloorOrigin
            or path.surveyedNarrowOrigin or path.questSurveyPhase or path.coldForwardWaypoint or path.verifiedDryFeeder
            or path.durotarFloorArc or path.teldrassilFloorArc or path.gromgolApproach or path.freewindApproach or path.signedAlternative)) then return end
    local index=detail.bend
    local cost=path.cumulativeYards
    local segment,fraction=d.minimapSegment,d.minimapFraction
    if not (finite(segment) and finite(fraction) and index>segment and index<=#path.waypoints-1
        and ordinary(cost) and type(cost)=="table" and #cost==#path.waypoints and cost[1]==0
        and cost[#cost]==path.yards and finite(cost[segment]) and finite(cost[segment+1])
        and finite(cost[index]) and cost[index]>cost[segment]) then return end
    local maps,character,settings=C_Map,AT.char,AT.db
    local a=maps and call(maps.GetMapInfo,from.map)
    local area=ordinary(a) and type(a)=="table" and a.parentMapID
    local _,build=call(GetBuildInfo)
    if not (build=="71139" or build=="71309" or build=="71346") or not ordinary(area)
        or area~=1414 and area~=1415 or not finite(a.mapID) or a.mapID~=from.map
        or not finite(a.mapType) or a.mapType~=(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
        or call(maps.IsCityMap,from.map)~=false then return end
    local world=area==1414 and 1 or 0
    local body,ground,pose,forward=UnitPosition,AT.IsRecoveredWaypointOriginGround,maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos
    local function grounded()
        if type(body)~="function" or not rawequal(body,UnitPosition) or not rawequal(ground,AT.IsRecoveredWaypointOriginGround)
            or not rawequal(pose,maps.GetPlayerMapPosition) or not rawequal(forward,maps.GetWorldPosFromMapPos) then return end
        local ok,x,y,z,w=pcall(body,"player")
        local p=call(pose,from.map,"player")
        local u,v
        if ordinary(p) and p then u,v=call(p.GetXY,p) end
        if not (ok and finite(x) and finite(y) and finite(z) and finite(w) and w==world and frac(u,v) and (u~=0 or v~=0)) then return end
        local area,point=call(forward,from.map,p)
        local X,Y
        if ordinary(point) and point then X,Y=call(point.GetXY,point) end
        return finite(area) and area==world and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=.10^2
            and call(ground,{map=from.map,x=u,y=v},world,x,y,z)==true
    end
    local e,c,o,raw=worldRetreadOwner(d)
    if not raw or raw.map~=selected.map or raw.x~=selected.x or raw.y~=selected.y then return end
    local mg,xg,yg=raw.map,raw.x,raw.y
    local function off(fn,...)
        local state=call(fn,...)
        return ordinary(state) and state==false
    end
    local function current(checkGround)
        if not (rawequal(maps,C_Map) and rawequal(character,AT.char) and rawequal(settings,AT.db) and currentPath==path
            and settings.enabled~=false and settings.showQuestRoute~=false and routeStatus=="routed"
            and call(maps.GetBestMapForUnit,"player")==from.map and routeFaction()==side
            and off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying) and off(IsFalling)
            and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
            and off(InCombatLockdown) and call(AT.GetWalkingTravelSuspension)==nil) then return end
        local epoch,chart,owner,point=worldRetreadOwner(d)
        return epoch==e and chart==c and rawequal(owner,o) and point
            and point.map==mg and point.x==xg and point.y==yg and (not checkGround or grounded())
    end
    if not current(true) then return end
    local basis={path=path,epoch=e,chart=c,owner=o,map=mg,x=xg,y=yg,side=side,character=character}
    local before=previous and previous.turnBasis
    local now=lastRefreshAt
    local stable=before and previous.status=="routed" and previous.minimapData and finite(now) and finite(previous.at)
        and now>=previous.at and now-previous.at<=.8 and before.path==path and before.epoch==e and before.chart==c
        and rawequal(before.owner,o) and before.map==mg and before.x==xg and before.y==yg
        and before.side==side and rawequal(before.character,character)
    return stable and {index=index,text=detail.turn,path=path,current=current} or nil,basis
end

-- Manual 71542 quest notices wake the normal planner. They never supply
-- coordinates or choose a quest. Keep all pin changes on their own path.
local swNotice={
    extra={QUEST_LOG_UPDATE=true,QUEST_POI_UPDATE=true,QUEST_ACCEPTED=true,QUEST_COMPLETE=true,
        QUEST_FINISHED=true,QUEST_REMOVED=true,QUEST_TURNED_IN=true},
    existing={SUPER_TRACKING_CHANGED=true,SUPER_TRACKING_PATH_UPDATED=true,
        QUEST_WATCH_UPDATE=true,QUEST_WATCH_LIST_CHANGED=true,WAYPOINT_UPDATE=true},
}
-- Boarding can begin and end between two ordinary route samples.
-- Retire the old trim immediately. Only the usual planner may draw again.
function swNotice.watchBoarding(on)
    if not observer or (swNotice.boarding==true)==on then return end
    swNotice.boarding=on
    local change=on and observer.RegisterEvent or observer.UnregisterEvent
    call(change,observer,"PLAYER_CONTROL_LOST")
    call(change,observer,"MINIMAP_UPDATE_ZOOM")
    if not watchingVehicleExit then call(change,observer,"UNIT_ENTERED_VEHICLE") end
end
-- Only subscribed for a certified route. Let a queued focus event
-- own its refresh. Never scale cached pixels.
function swNotice.zoom()
    if swNotice.boarding and not refreshing and routeStatus=="routed" and currentPath
        and currentPath.sw71542 and mapRoute and rawequal(mapRoute.path,currentPath) then
        hide("surveyed-board-zoom","projection changed")
        if not eventPending then AT.RefreshQuestRoute() end
    end
end
-- Use only a readable native replacement. Move our own two frames
-- together and reuse their lines. A failed move stays hidden for retry.
function swNotice.bind(host)
    local kind=call(host.GetObjectType,host)
    if not (ordinary(kind) and kind=="Minimap" and call(host.IsForbidden,host)==false
        and call(InCombatLockdown)==false) then return end
    if type(host.CanBeAccessedInContext)=="function" and call(host.CanBeAccessedInContext,host)~=true
        or type(host.IsAnchoringRestricted)=="function" and call(host.IsAnchoringRestricted,host)~=false then return end
    local level=call(host.GetFrameLevel,host)
    if not finite(level) then return end
    frame.nqtHost=nil
    frame:ClearAllPoints()
    frame:SetParent(host)
    frame:SetAllPoints(host)
    frame:SetFrameLevel(level+1)
    if meter then
        meter:ClearAllPoints()
        meter:SetParent(host)
        meter:SetPoint("BOTTOM",host,"BOTTOM",0,5)
        meter:SetFrameLevel(level+12)
        meter.atOffset=5
        meter.coordLift,meter.collisionHost,meter.collisionAt=0,nil,nil
    end
    if rawequal(host,Minimap) and rawequal(frame:GetParent(),host)
        and (not meter or rawequal(meter:GetParent(),host)) then
        frame.nqtHost=host
        return true
    end
end
function watchedSwitch.ink.privateMiniCamera(host)
    local ink=watchedSwitch.ink
    if host~=Minimap or not padOpenWake.miniReadable(host) or not ink.pairVisible(host)
        or call(host.IsVisible,host)~=true then return end
    local w,h=call(host.GetWidth,host),call(host.GetHeight,host)
    local radius=call(C_Minimap and C_Minimap.GetViewRadius)
    local shape=GetMinimapShape==nil and "ROUND" or call(GetMinimapShape)
    local rotating,uncertain=rotateEnabled()
    if not (finite(w) and finite(h) and math.min(w,h)>=42 and finite(radius) and radius>0
        and ordinary(shape) and type(shape)=="string" and (shape=="ROUND" or shape=="SQUARE" or masks[shape])
        and ordinary(rotating) and type(rotating)=="boolean" and not uncertain) then return end
    local angle=0
    if rotating then angle=call(GetPlayerFacing) end
    if not finite(angle) then return end
    local scale,xlim,ylim,mask,round=minimapBounds(w,h,radius)
    if finite(scale) and finite(xlim) then return w,h,radius,shape,rotating,angle,scale,xlim,ylim,mask,round end
end

-- A moved private front may need new camera projection, not a route
-- solve. Reuse the exact signed local path and its last trim. The old
-- minimap bank is not retired until its new physical bank AND the
-- unchanged native world front have both been re-observed.
function watchedSwitch.ink.reprojectPrivateMinimap(r,movement)
    local ink=watchedSwitch.ink
    local p=ink.committed
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local data=p and p.minimapData
    local host=Minimap
    if not (r and (r.nearbyGapHeld or movement) and p and t and snap and data
        and snap.path==r.path and snap.quest==r.quest and r.host==host and frame==r.frame and frame.nqtHost==host
        and ink.presentation==r and lines==r.bank and not AT.routeInkPair and not ink.plan
        and padOpenWake.miniReady() and ink.pairVisible(frame)) then return false end
    if movement and not (movement.path==r.path and movement.quest==r.quest and movement.origin and movement.origin.map==r.map
        and finite(movement.movementFit) and movement.movementFit>offPathYards^2
        and movement.movementFit<=50^2+.000001 and ink.detourCurrent(p,movement,r.quest,true,true)) then return false end
    local function owner()
        if movement then return ink.detourCurrent(p,movement,r.quest,true,true) end
        return ink.nearbyCreditPresentation(r)
    end
    local function corridor(u,v)
        if movement then return frac(u,v) and u==movement.origin.x and v==movement.origin.y end
        return ink.creditCorridor(p,{map=r.map,x=u,y=v})
    end
    local segment,fraction=p.minimapSegment or snap.segment,p.minimapFraction or snap.fraction
    if not (finite(segment) and segment>=1 and segment<#r.path.waypoints and finite(fraction) and fraction>=0 and fraction<=1) then return false end
    local function camera()
        if not padOpenWake.miniReady() then return end
        return ink.privateMiniCamera(host)
    end
    local w,h,R,shape,rotating,angle,scale,xlim,ylim,mask,round=camera()
    if not finite(w) then return false end
    local function readPosition()
        local ok,pos=pcall(t.position,r.map,"player")
        local u,v
        if ok and ordinary(pos) and pos then u,v=call(pos.GetXY,pos) end
        if frac(u,v) then return u,v end
    end
    local x,y=readPosition()
    if not (frac(x,y) and finite(data.w) and data.w>0 and finite(data.h) and data.h>0) then return false end
    -- Compare with the last *rendered* camera/pose. A sub-eighth-pixel
    -- native jitter never reallocates/rewrites ink; cumulative movement
    -- or a real turn/zoom/shape change still produces a fresh projection.
    local priorOrigin=p.minimapOrigin or data.origin
    local ec,es=math.cos(angle),math.sin(angle)
    -- A native close, pan, resize or chart change can invalidate the
    -- physical world projection. Restore the same signed path while its previous actual
    -- mini strokes remain locally valid display-only art. If the layout
    -- changed, use the existing guarded paired world draft, NEVER reveal
    -- old coordinates on the resized/panned viewport. The subsequent
    -- mini transaction still checks the current camera before retiring
    -- its old physical strokes. Neither operation promotes an ETA.
    if movement and call(WorldMapFrame and WorldMapFrame.IsVisible,WorldMapFrame)==true
        and call(AT.HasCommittedWorldPaint,snap,r.quest,nil,true)~=true
        and not ink.movementWorldWitness then
        local movementTicket
        local function witness(q,path)
            return q==r.quest and path==r.path and ink.presentation==r and ink.committed==p and lines==r.bank
                and (not AT.routeInkPair or AT.routeInkPair==movementTicket and not movementTicket.revoked)
                and not ink.plan and owner()
                and call(ink.privateLocalBodies,frame,lines,lines.used,false)==true
                and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true
                and ink.presentation==r and ink.committed==p and lines==r.bank
        end
        ink.movementWorldWitness=witness
        local represented=call(AT.RepresentParkedQuestWorldInk,r.quest,r.path)==true
        if not represented and witness(r.quest,r.path) and not AT.routeInkPair then
            local worldWitness,host=call(AT.GetParkedQuestWorldReprojectReceipt,r.quest,r.path)
            if worldWitness and host and witness(r.quest,r.path) then
                local ticket=ink.preparePair(r.path,lines,lines.used)
                movementTicket=ticket
                ticket.privateWorldWitness,ticket.privateWorldHost=worldWitness,host
                local ready,visible=ticket.ready,ticket.frontVisible
                ticket.ready=function()return call(worldWitness)==true and ready() and call(worldWitness)==true end
                ticket.frontVisible=function()return call(worldWitness)==true and visible() and call(worldWitness)==true end
                local visual={quest=r.quest,path=r.path,selected=snap.selected,segment=snap.segment,fraction=snap.fraction,
                    privateWorldWitness=worldWitness,metricWitness=worldWitness}
                call(AT.RenderWorldQuestRoute,"routed",r.quest,visual)
                ink.settlePair()
                movementTicket=nil
            end
        end
        if ink.movementWorldWitness==witness then ink.movementWorldWitness=nil end
    end
    if not r.privateMiniProjectionPending and priorOrigin and priorOrigin.map==r.map
        and frac(priorOrigin.x,priorOrigin.y) and finite(p.minimapCosine) and finite(p.minimapSine)
        and p.minimapScale==scale and p.xLimit==xlim and p.yLimit==ylim and p.minimapMask==mask
        and (p.defaultRound==true)==(round==true) and p.minimapRotating==rotating
        and ((x-priorOrigin.x)*data.w*scale)^2+((y-priorOrigin.y)*data.h*scale)^2<=.125^2
        and ((ec-p.minimapCosine)*math.min(w,h)*.5)^2+((es-p.minimapSine)*math.min(w,h)*.5)^2<=.125^2 then return true end
    if not owner() or not corridor(x,y)
        or call(ink.visibleBodies,lines,lines.used,ink.pairVisible)~=true then return false end
    for _,pt in ipairs(r.path.waypoints) do if pt.map~=r.map or not frac(pt.x,pt.y) then return false end end
    local function position()
        local u,v=readPosition()
        if frac(u,v) and corridor(u,v) then return u,v end
    end
    local miniTicket
    local function worldOwner()
        if miniTicket then
            -- During the actual mini retirement the candidate native
            -- bank, not the deliberately disappearing prior bodies,
            -- supplies the mini half of the same signed-path pair.
            return AT.routeInkPair==miniTicket and not miniTicket.revoked and miniTicket.path==r.path
                and miniTicket.quest==r.quest and owner()
                and miniTicket.ready()==true and miniTicket.frontVisible()==true
        end
        return not AT.routeInkPair and (movement and owner()
            and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true or not movement and ink.presentationCurrent(r)==true)
    end
    local function world()
        local map=WorldMapFrame
        if map and call(map.IsVisible,map)==false and call(AT.RequiresWorldRouteReplacement,r.quest)~=true then return true end
        -- A positively clipped-out world path is not a visible partner;
        -- its wrong prior pixels must already be parked under the exact
        -- native layout and owner receipt. Keep the current mini camera.
        if call(AT.IsPrivateQuestWorldRouteOutsideView,r.quest,r.path,worldOwner)==true
            or call(AT.IsPrivateQuestWorldRouteDifferentView,r.quest,r.path,worldOwner)==true then return true end
        return call(AT.HasCommittedWorldPaint,snap,r.quest,nil,true,worldOwner)==true
    end
    local prior=lines
    local function valid()
        -- World repair callbacks already prove this same private owner
        -- before any native write. Recheck the live owner again after
        -- the actual world and camera/position reads; do not duplicate
        -- an additional owner census before those read-only checks.
        if ink.presentation~=r or ink.committed~=p or p.atomicInk~=t or frame~=r.frame or lines~=prior
            or r.host~=host or not world() then return false end
        local a,b,c,m,rot,facing,s,X,Y,M,D=camera()
        local u,v=position()
        return a==w and b==h and c==R and m==shape and rot==rotating and facing==angle and s==scale
            and X==xlim and Y==ylim and M==mask and D==round and u==x and v==y
            and ink.presentation==r and lines==prior and owner()
    end
    if not valid() then return false end
    local d={quest=r.quest,path=r.path,selected=snap.selected,origin={map=r.map,x=x,y=y},w=data.w,h=data.h,
        cosine=ec,sine=es,rotating=rotating,minimapProjection=true,rawPlayerChart=r.map,
        minimapRecovering=true,committedProjectionCache=t.committedProjectionCache or {}}
    ink.begin(r.path)
    local ok,count=pcall(paintMinimap,d,scale,xlim,ylim,segment,fraction,mask)
    local done,accepted
    if ok and finite(count) and count>0 then
        done,accepted=pcall(ink.commit,count,valid,false,function(ticket) miniTicket=ticket end)
    end
    if not done or not accepted then
        if miniTicket and AT.routeInkPair==miniTicket then ink.settlePair() end
        if ink.plan then ink.abort() end
        return false
    end
    local ticket=miniTicket
    if ticket and AT.routeInkPair==ticket then
        local function both()
            -- The final full valid() already re-observes the actual
            -- world and mini proof after ready() (which may repair art).
            -- Keep both complete boundaries without a third world pass.
            return valid() and ticket.ready()==true and valid()
        end
        if both() then
            if ticket.publish then
                local finish,restore=ticket.publish(both,both,true)
                if type(finish)=="function" and finish()==true then ticket.published,ticket.rollback=true,nil
                elseif type(restore)=="function" then restore() end
            else ticket.published,ticket.rollback=true,nil end
        end
        local published=ticket.published
        ink.settlePair()
        miniTicket=nil
        if not published then return false end
    end
    if not (ink.presentation==r and ink.committed==p and ink.livePath==r.path and frame==r.frame
        and frame.nqtHost==host and owner()
        and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true) then return false end
    -- commit/publish already jointly rechecked world and candidate mini
    -- before every old retirement. Bind the just-committed physical bank
    -- now, before asking the world verifier that itself requires this
    -- presentation's current bank. A failed later check cannot point the
    -- owner receipt back at a retired pool.
    r.bank=lines;r.privateMiniProjectionPending=nil
    -- Preserve the original signed dry body/ground witness; the new
    -- display-only camera origin is not new planner or trim authority.
    if movement and not t.movementBodyOrigin then t.movementBodyOrigin=data.origin end
    p.minimapData=d;p.minimapOrigin=d.origin
    p.minimapSegment,p.minimapFraction=segment,fraction
    p.minimapScale,p.xLimit,p.yLimit,p.minimapMask,p.defaultRound=scale,xlim,ylim,mask,round
    p.minimapRotating,p.minimapCosine,p.minimapSine=rotating,d.cosine,d.sine
    p.minimapAt=call(GetTime)
    ink.rememberPresentationBody(r,d)
    if not world() then r.privateMiniProjectionPending=true end
    return true
end

-- A genuinely closed/faded old native host cannot certify effective
-- visibility. Its exact already owned and locally shown bank can still
-- be re-presented on a positive replacement host without erasing it.
function watchedSwitch.ink.holdMovementDetour(p,d,quest)
    local ink=watchedSwitch.ink
    if not (p and ink.reprojectPrivateMinimap(ink.presentation,d)
        and ink.holdDetour(p,d,quest,true)) then
        -- A real native owner event can invalidate the old movement
        -- proof synchronously before the next scope refresh. Capture
        -- the independently positive held successor BEFORE any generic
        -- old-route withdrawal. This is only the original admitted
        -- signed physical front; no old target or metric is published.
        if p and p.movementHold==true and p==ink.committed and p.atomicInk and not ink.switchFront
            and scopeQuest==quest and p.atomicInk.quest==quest and not (scopeWaypoint or scopeGuide or scopeTurnIn) then
            local q,source=call(AT.GetWalkingNavigationID)
            if finite(q) and q>0 and q~=quest and ordinary(source) and ink.questSource(source)
                and ink.captureSwitchFront(quest,p.atomicInk.source,q,source,true)
                and ink.holdSwitchFront("walk-projection-wait","unproved") then
                -- Drop only that exact old published path; if the latest
                -- job already exists, the provider's identity check
                -- deliberately leaves it alone.
                call(AT.ReplanQuestWalking,d.path)
                return true
            end
        end
        return false
    end
    p.movementHold=true
    distanceSource=nil
    if meter then call(meter.Hide,meter) end
    return true
end
-- Only a previously admitted wider ordinary movement hold uses this
-- extra current-body check. Never carry old signed outdoor ink across
-- a positively unverified floor while the provider returns no path.
function watchedSwitch.ink.revokeMovementGround(p)
    local ink=watchedSwitch.ink
    local t=p and p.atomicInk
    if not (p and p.movementHold and p==ink.committed and t and t.maps==C_Map
        and AT.char==t.character and AT.db==t.settings and AT.NQTDB==t.atlas
        and AT.IsRecoveredWaypointOriginGround==t.detourGround and type(t.detourGround)=="function"
        and UnitPosition==t.body and t.best==t.maps.GetBestMapForUnit and t.position==t.maps.GetPlayerMapPosition
        and call(t.best,"player")==p.map) then return false end
    local a,pos=pcall(t.position,p.map,"player")
    local b,x,y,z,w=pcall(t.body,"player")
    local u,v
    if a and ordinary(pos) and pos then u,v=call(pos.GetXY,pos) end
    if not (frac(u,v) and b and finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and w==t.world) then return false end
    local ground=call(t.detourGround,{map=p.map,x=u,y=v},w,x,y,z)
    if not ordinary(ground) or ground~=false then return false end
    local c,A,B,Z,W=pcall(t.body,"player")
    if not (c and finite(A) and finite(B) and finite(Z) and finite(W) and A==x and B==y and Z==z and W==w
        and p==painted and p==ink.committed and p.movementHold and AT.IsRecoveredWaypointOriginGround==t.detourGround
        and C_Map==t.maps and AT.char==t.character and AT.db==t.settings and call(t.best,"player")==p.map) then return false end
    p.movementHold=nil
    call(AT.CancelQuestWalking)
    painted,currentPath,mapRoute,travelDetail,arrival,metadata,measure,distanceSource=nil,nil,nil,nil,nil,nil,nil,nil
    trimSegment,trimFraction,cursor,projected=nil,nil,nil,nil
    routeStatus="floor_unknown"
    hide("movement-ground-conflict","current signed ground unavailable")
    call(AT.HideWorldQuestRoute,"movement-ground-conflict")
    if meter then call(meter.Hide,meter) end
    return true
end
function watchedSwitch.ink.privateLocalBodies(art,bank,count,allowLayerHidden)
    local ink=watchedSwitch.ink
    if not (art==frame and bank==lines and finite(count) and count>0) then return false end
    local shown,alpha=call(art.IsShown,art),call(art.GetAlpha,art)
    if not (ordinary(shown) and type(shown)=="boolean" and finite(alpha) and alpha>=0
        and (allowLayerHidden or shown==true and alpha>0)) then return false end
    for i=1,count do
        local r=bank[i]
        if not (r and r.nqtShown and call(ink.readHidden,r,art,true)==true
            and ink.receipt(r.IsShown,r,true) and finite(r.nqtX) and finite(r.nqtY) and finite(r.nqtEndX) and finite(r.nqtEndY)
            and (r.nqtX~=r.nqtEndX or r.nqtY~=r.nqtEndY) and type(r.GetStartPoint)=="function" and type(r.GetEndPoint)=="function") then return false end
        local alpha,width=call(r.GetAlpha,r),call(r.GetThickness,r)
        local known,vertex=AT.ReadRouteLineVertexAlpha(r)
        if not (finite(alpha) and alpha>0 and finite(width) and math.abs(width-1.65)<=.0001
            and known and vertex~=0
            and pcall(ink.endpoint,r,r.GetStartPoint,"CENTER",art,r.nqtX,r.nqtY)
            and pcall(ink.endpoint,r,r.GetEndPoint,"CENTER",art,r.nqtEndX,r.nqtEndY)) then return false end
    end
    return true
end

-- Re-present the same captured local mini bank when only our owned
-- layer/body was natively hidden/faded. Never change the native parent,
-- cure an ancestor fade, or turn an opaque/foreign body into evidence.
function watchedSwitch.ink.restorePrivateMiniFront(r)
    local ink=watchedSwitch.ink
    local art,bank,host=frame,lines,Minimap
    local function current()
        return r and r.nearbyGapHeld and ink.presentation==r and r.frame==art and r.bank==bank
            and r.host==host and host==Minimap and art==frame and bank==lines and art.nqtHost==host
            and padOpenWake.miniReady() and call(host.IsVisible,host)==true and ink.pairVisible(host)
            and ink.presentationCurrent(r,true,true)==true
    end
    if not current() then return false end
    local function owns(body,i)
        return current() and bank[i]==body and body.nqtShown and call(ink.readHidden,body,art,true)==true
    end
    local function repair(body,i,kind,x,y)
        if not owns(body,i) then return false end
        local setter=kind=="start" and body.SetStartPoint or body.SetEndPoint
        local ok,result=pcall(setter,body,"CENTER",art,x,y)
        return ok and ordinary(result) and result~=false and owns(body,i)
    end
    local layerAlpha,layerShown=call(art.GetAlpha,art),call(art.IsShown,art)
    if not (finite(layerAlpha) and layerAlpha>=0 and ordinary(layerShown) and type(layerShown)=="boolean") then return false end
    for i=1,bank.used or 0 do
        local body=bank[i]
        if not (body and owns(body,i) and finite(body.nqtX) and finite(body.nqtY) and finite(body.nqtEndX)
            and finite(body.nqtEndY) and (body.nqtX~=body.nqtEndX or body.nqtY~=body.nqtEndY)
            and type(body.GetStartPoint)=="function" and type(body.GetEndPoint)=="function") then return false end
        if not pcall(ink.endpoint,body,body.GetStartPoint,"CENTER",art,body.nqtX,body.nqtY,repair,i,"start")
            or not pcall(ink.endpoint,body,body.GetEndPoint,"CENTER",art,body.nqtEndX,body.nqtEndY,repair,i,"end") then return false end
        local alpha,shown,width=call(body.GetAlpha,body),call(body.IsShown,body),call(body.GetThickness,body)
        local known,vertex=AT.ReadRouteLineVertexAlpha(body)
        if not (finite(alpha) and alpha>=0 and ordinary(shown) and type(shown)=="boolean"
            and finite(width) and width>=0 and known) then return false end
        if alpha==0 then if not owns(body,i) then return false end;call(body.SetAlpha,body,1) end
        if vertex==0 then if not owns(body,i) then return false end;call(body.SetVertexColor,body,1,1,1,1) end
        if math.abs(width-1.65)>.0001 then if not owns(body,i) then return false end;call(body.SetThickness,body,1.65) end
        if shown==false then if not owns(body,i) then return false end;call(body.Show,body) end
    end
    if not current() or not ink.privateLocalBodies(art,bank,bank.used,true) then return false end
    if layerAlpha==0 then if not current() then return false end;call(art.SetAlpha,art,1) end
    if layerShown==false then if AT.RoutePhysicalPending or not current() then return false end;call(art.Show,art) end
    return current() and call(art.IsVisible,art)==true and ink.pairVisible(art)
        and call(ink.visibleBodies,bank,bank.used,ink.pairVisible)==true
end

-- Native Minimap can be replaced while the ordinary route remains
-- owned. For an equivalent visible host, move the same positively
-- verified private frame intact rather than first erasing its front.
-- Failed/unequal host moves use the normal rebind/reprojection path.
function swNotice.moveOrdinaryFront(host)
    local ink=watchedSwitch.ink
    local r=ink.presentation
    local old=frame and frame.nqtHost
    if not (r and frame==r.frame and r.host==old and old~=host and lines==r.bank and ink.livePath==r.path
        and AT.char==r.character and AT.db==r.settings and scopeQuest==r.quest and scopeTurnIn==r.turnIn
        and r.maps==C_Map and r.best==C_Map.GetBestMapForUnit
        and r.log==C_QuestLog and r.nav==AT.GetWalkingNavigationID and routeFaction()==r.side
        and old and call(AT.GetWalkingTravelSuspension)==nil and call(r.log.IsOnQuest,r.quest)==true) then return false end
    local function privateCurrent()
        return r.nearbyGapHeld==true and ink.nearbyCreditPresentation(r)==true
    end
    local privateGap=privateCurrent()
    if not ink.presentationCurrent(r,true,true) then return privateGap and "held" or false end
    local q,source=call(r.nav)
    if not privateGap and (q~=r.quest or source~=selectionSource or not ink.questSource(source)
        or call(AT.IsQuestTurnInNavigation,q)~=r.turnIn) then return false end
    local function priorBodies()
        if not ordinary(old) or old.IsForbidden and not ink.receipt(old.IsForbidden,old,false)
            or old.CanBeAccessedInContext and not ink.receipt(old.CanBeAccessedInContext,old,true) then return false end
        if call(old.IsVisible,old)==true and ink.pairVisible(old) then
            return ink.pairVisible(frame) and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true
        end
        return privateGap and call(ink.privateLocalBodies,frame,lines,lines.used)==true
    end
    if not priorBodies() then return privateGap and "held" or false end
    local valid,blank=ink.presentationChart(r,true)
    if not valid then return false end
    if blank or not (watchedSwitch.miniReadable(host) and call(host.GetObjectType,host)=="Minimap"
        and call(InCombatLockdown)==false and call(host.IsVisible,host)==true and ink.pairVisible(host)
        and finite(call(host.GetWidth,host)) and call(host.GetWidth,host)>0
        and finite(call(host.GetHeight,host)) and call(host.GetHeight,host)>0) then return "held" end
    if privateGap and not finite(call(ink.privateMiniCamera,host)) then return "held" end
    local art,bank=frame,lines
    local function private(owner)
        return frame==art and bank==lines and (not art.IsForbidden or ink.receipt(art.IsForbidden,art,false))
            and (not art.CanBeAccessedInContext or ink.receipt(art.CanBeAccessedInContext,art,true))
            and ink.receipt(art.IsProtected,art,false) and ink.receipt(art.GetParent,art,owner)
    end
    local function write(fn,...)
        if privateGap and not privateCurrent() then return false end
        local ok,v=pcall(fn,art,...);return ok and ordinary(v) and v~=false
    end
    local function anchor(to)
        if art.GetPoint==nil then return true,true end
        if type(art.GetPoint)~="function" then return false,false end
        local count=art.GetNumPoints and call(art.GetNumPoints,art) or nil
        if art.GetNumPoints and not finite(count) then return false,false end
        if count~=nil and count~=2 then return false,true end
        local first,second
        for i=1,count or 1 do
            local ok,point,relative,relativePoint,x,y=pcall(art.GetPoint,art,i)
            if not ok or not ordinary(point) or not ordinary(relative) or not ordinary(relativePoint)
                or not ordinary(x) or not ordinary(y) then return false,false end
            if relative~=to or (point~="TOPLEFT" and point~="BOTTOMRIGHT") or relativePoint~=point
                or not finite(x) or not finite(y) or math.abs(x)>=.001 or math.abs(y)>=.001 then return false,true end
            if point=="TOPLEFT" then first=true else second=true end
        end
        return not not (count==nil and (first or second) or first and second),true
    end
    local _,oldAnchorReadable=anchor(old)
    if not oldAnchorReadable then return "held" end
    local function move(to,from,rollback)
        local level=call(to.GetFrameLevel,to)
        local function put(fn,...)
            if not rollback then return write(fn,...) end
            local ok,v=pcall(fn,art,...);return ok and ordinary(v) and v~=false
        end
        return private(from) and finite(level) and call(InCombatLockdown)==false
            and put(art.ClearAllPoints) and private(from) and put(art.SetParent,to)
            and private(to) and put(art.SetAllPoints,to) and private(to) and anchor(to)
            and put(art.SetFrameLevel,level+1) and private(to)
    end
    if not move(host,old) then
        if private(host) then move(old,host,true) end
        if private(old) then
            if not privateGap or privateCurrent() then write(art.SetAllPoints,old) end
            if anchor(old) and priorBodies() then if privateGap and not privateCurrent() then return false end;return "held" end
        end
        return privateGap and privateCurrent() and "held" or false
    end
    if host~=Minimap or not private(host) or call(art.IsVisible,art)~=true
        or not ink.pairVisible(art) or call(ink.visibleBodies,bank,bank.used,ink.pairVisible)~=true
        or privateGap and not privateCurrent() then
        if private(host) then move(old,host,true) end
        if private(old) then
            if not privateGap or privateCurrent() then write(art.SetAllPoints,old) end
            if anchor(old) and priorBodies() then if privateGap and not privateCurrent() then return false end;return "held" end
        end
        return privateGap and privateCurrent() and "held" or false
    end
    art.nqtHost=host;r.host=host
    if privateGap then
        r.privateMiniProjectionPending=true
        call(ink.reprojectPrivateMinimap,r)
    end
    if meter then
        -- The distance meter is independent of route pixels.
        local level=call(host.GetFrameLevel,host)
        if finite(level) and call(meter.IsProtected,meter)==false
            and (not privateGap or privateCurrent() and ink.receipt(meter.GetParent,meter,old)) then
            pcall(function()
                meter:ClearAllPoints()
                if privateGap and (not privateCurrent() or not ink.receipt(meter.GetParent,meter,old)) then return end
                meter:SetParent(host)
                if privateGap and (not privateCurrent() or not ink.receipt(meter.GetParent,meter,host)) then return end
                meter:SetPoint("BOTTOM",host,"BOTTOM",0,5)
                if privateGap and (not privateCurrent() or not ink.receipt(meter.GetParent,meter,host)) then return end
                meter:SetFrameLevel(level+12);meter.atOffset=5;meter.coordLift,meter.collisionHost,meter.collisionAt=0,nil,nil
            end)
        end
    end
    return true
end
function swNotice.board(event,unit)
    if not (swNotice.boarding and routeStatus=="routed" and currentPath and currentPath.sw71542
        and mapRoute and rawequal(currentPath,mapRoute.path)) then return end
    local taxi=event=="PLAYER_CONTROL_LOST"
    if not taxi and not (ordinary(unit) and unit=="player") then return end
    local riding
    if taxi then riding=call(UnitOnTaxi,"player") else riding=call(UnitInVehicle,"player") end
    if not ordinary(riding) or riding~=true then return end
    AT.WithdrawSW71542(false,true)
    lastWalkAt,lastWalkMap,metadata,arrival=nil,nil,nil,nil
    call(AT.CancelQuestWalking)
end
-- Only explicit Guide or current-session ordered objective receipts qualify.
-- A plain HUD focus or automatic selection is never enough.
swNotice.guideReader=AT.ReadGuideObjectiveFocus
swNotice.orderReader=AT.ReadOrderObjectiveFocus
function swNotice.guide(id,prior)
    if selectionSource=="order" and not (scopeTurnIn or scopeGuide or scopeWaypoint)
        and rawequal(swNotice.orderReader,AT.ReadOrderObjectiveFocus) then
        local token=call(swNotice.orderReader,id)
        return ordinary(token) and type(token)=="table" and token or nil
    end
    if selectionSource~="hud" or scopeTurnIn or scopeWaypoint or scopeGuide
        or not finite(id) or id<=0 or not rawequal(swNotice.guideReader,AT.ReadGuideObjectiveFocus) then return end
    local token=call(swNotice.guideReader,id,prior)
    return ordinary(token) and type(token)=="table" and token or nil
end
function swNotice.inScope()
    if scopeWaypoint or exteriorWake or not AT.db then return false end
    if currentPath and currentPath.sw71542 and (selectionSource=="selected" or selectionSource=="hud" or selectionSource=="order") then return true end
    if (AT.db.autoFocus==true and selectionSource~="hud" and selectionSource~="order") or painted or delayedSelectedTaxi or routeStatus=="not_walking"
        or routeStatus=="interior" or routeStatus=="planning" or routeStatus=="loading"
        or (selectionSource and selectionSource~="selected" and selectionSource~="turn-in"
        and selectionSource~="hud" and selectionSource~="order" and selectionSource~="guide") then return false end
    local version,build=call(GetBuildInfo)
    local map=call(C_Map and C_Map.GetBestMapForUnit,"player")
    return ordinary(version) and version=="1.60.1" and ordinary(build) and (build=="71542" or build==71542)
        and finite(map) and map==1453 and (AT.db.autoFocus~=true or swNotice.guide(statusQuest)~=nil)
end
function swNotice.subscribe(active)
    local watch=active and swNotice.inScope() or false
    swNotice.x,swNotice.y=nil,nil
    -- Keep the explicit owner across a chart callback that retires
    -- the old path before the queued objective event is consumed.
    local prior=routeStatus=="position" and currentPath and currentPath.sw71542
        and not mapRoute and not painted and swNotice.token
    swNotice.token=watch and swNotice.guide(statusQuest,prior) or nil
    if watch and (selectionSource=="selected" or swNotice.token) and (routeStatus=="sw_sector" or routeStatus=="sw_blocked"
        or routeStatus=="sw_floor" or routeStatus=="sw_range" or routeStatus=="sw_local") then
        local map,x,y=call(C_QuestLog and C_QuestLog.GetNextWaypoint,statusQuest)
        if finite(map) and map==1453 and frac(x,y) then swNotice.x,swNotice.y=x,y end
    end
    if watch==swNotice.active then return end
    swNotice.active=watch
    for event in pairs(swNotice.extra) do
        call(watch and observer.RegisterEvent or observer.UnregisterEvent,observer,event)
    end
end
function swNotice.retire()
    -- A changed quest, role, objective, credit, owner or lost proof retires
    -- both surfaces before the coalesced solve. No old distance grace period.
    if not (currentPath and currentPath.sw71542 and (selectionSource=="selected" or selectionSource=="hud" or selectionSource=="order")) then return false end
    if call(AT.CheckSW71542,currentPath,1453)==true then return false end
    AT.WithdrawSW71542(true)
    lastWalkAt,lastWalkMap,metadata,arrival=nil,nil,nil,nil
    call(AT.CancelQuestWalking)
    return true
end
function swNotice.note()
    local sw=swNotice
    if not sw.pending then sw.pending={retired=sw.retire()}
    elseif not sw.pending.retired and currentPath and currentPath.sw71542 and mapRoute
        and mapRoute.path==currentPath and mapRoute.selected then
        -- A later event in the same batch can move the objective.
        -- Skip another full validation for an unchanged location.
        local target=mapRoute.selected
        local id=call(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
        local m,x,y=call(C_QuestLog and C_QuestLog.GetNextWaypoint,statusQuest)
        if not (finite(id) and id==statusQuest and finite(m) and m==target.map and frac(x,y) and x==target.x and y==target.y) then
            sw.pending.retired=sw.retire()
        end
    end
end
function swNotice.consume(pending)
    if not pending or scopeWaypoint then return end
    if pending.retired then return true end
    if not swNotice.active or not swNotice.inScope() then return end
    if currentPath and currentPath.sw71542 then return swNotice.retire() end
    if painted or currentPath then return end
    local id,source=call(AT.GetWalkingNavigationID)
    if not ordinary(source) or not ordinary(id) then return end
    if id~=statusQuest or source~=selectionSource then return true end
    if not finite(id) or id<=0 then return end
    if source~="selected" and not ((source=="hud" or source=="order") and swNotice.token
        and rawequal(swNotice.token,(swNotice.guide(id)))) then return end
    -- A previously unsupported target may have moved into coverage while
    -- the short target cache still names its prior location.
    local map,x,y=call(C_QuestLog and C_QuestLog.GetNextWaypoint,id)
    if swNotice.x and frac(x,y) and x==swNotice.x and y==swNotice.y then return end
    if finite(map) and map==1453 and (routeStatus=="objective_missing" or routeStatus=="provider_missing"
        or routeStatus=="replan" or routeStatus=="arrival" or routeStatus=="sw_sector"
        or routeStatus=="sw_floor" or routeStatus=="sw_local" or routeStatus=="sw_blocked"
        or routeStatus=="sw_range" or routeStatus=="sw_chart" or routeStatus=="sw_stale") then
        call(AT.CancelQuestWalking)
        return true
    end
end
function watchedSwitch.finishCityApproach()
    local proof=watchedSwitch.cityApproach
    if proof and call(proof.current)~=true then
        watchedSwitch.cityApproach,watchedSwitch.cityApproachCached=nil,nil
        hide("city-approach-current-failed","unproved")
        if meter then call(meter.Hide,meter) end
        call(AT.HideWorldQuestRoute,"city approach owner or floor changed")
    end
end

function watchedSwitch.paintCityApproach(d)
-- Independent city approach: not a walking path, never enters
-- mapRoute/currentPath or grants quest / arrival authority.
if scopeWaypoint and d.origin.map==1457 and d.rawPlayerChart==1457
    and (routeStatus=="provider_missing" or routeStatus=="offmesh" or routeStatus=="unreachable") then
    local owner=call(AT.GetTownServiceWaypoint)
    local id=call(AT.MatchCityApproachOwner,owner)
    local prior=watchedSwitch.cityApproachCached
    local proof=id and prior and prior.serviceID==id and call(prior.current)==true and prior
        or id and call(AT.PlanVerifiedCityApproach,id,owner)
    watchedSwitch.cityApproachCached=proof
    if proof and call(proof.current)==true then
        watchedSwitch.cityApproach=proof
        -- No estimated minimap scale: current city projection is
        -- admitted only with a live native view radius/rotation.
        local scale,xlim,ylim,mask
        local rotating,uncertain=rotateEnabled()
        if d.minimapProjection and not uncertain and rotating==d.rotating
            and watchedSwitch.miniReady() then
            scale,xlim,ylim,mask=minimapBounds(call(Minimap.GetWidth,Minimap),call(Minimap.GetHeight,Minimap),viewYards(true))
        end
        if scale then
            local used=0
            -- The proof origin and assignment dimensions are
            -- independently round-tripped; no synthetic connector.
            local projection={origin=proof.origin,w=proof.width,h=proof.height,cosine=d.cosine,sine=d.sine}
            for i=1,#proof.points-1 do
                local a,b=proof.points[i],proof.points[i+1]
                local ax,ay=relative(projection,a.x,a.y)
                local bx,by=relative(projection,b.x,b.y)
                local x,y,u,v=clipMini(ax,ay,bx,by,xlim,ylim,mask)
                if x then
                    used=used+1
                    local l=lineFor(used,4)
                    place(l,x*scale,y*scale,u*scale,v*scale)
                end
            end
            clearLines(used+1)
            local rotateNow,uncertainNow=rotateEnabled()
            local sx,xx,yy,mm=minimapBounds(call(Minimap.GetWidth,Minimap),call(Minimap.GetHeight,Minimap),viewYards(true))
            local facing=rotating and call(GetPlayerFacing) or 0
            if used>0 and call(proof.current)==true and watchedSwitch.miniReady()
                and not uncertainNow and rotateNow==rotating and sx==scale and xx==xlim and yy==ylim and mm==mask
                and finite(facing) and math.cos(facing)==d.cosine and math.sin(facing)==d.sine then
                if not AT.RoutePhysicalPending then frame:Show() end;watchedSwitch.diag.show(used,nil,"city-approach",d.origin.map,d.selected,lastRefreshAt)
            else hide("city-approach-draw-unproved","unproved") end
        end
    end
end
end

-- A confirmed short automatic chart gap retires ink, not the already
-- solved local dry path. It can be reused only after the same exact
-- native objective and route/provider owners are independently restored.
function padOpenWake.captureAutoChartHold(rank,quest,source,oldPaint,nav)
    local snap=oldPaint and oldPaint.snapshot
    local path,goal=snap and snap.path,snap and snap.selected
    if not (rank and snap and snap.quest==quest and oldPaint.status=="routed"
        and oldPaint.faction==routeFaction() and ordinary(goal) and type(goal)=="table" and oldPaint.map==goal.map
        and source=="nearby" and not (scopeTurnIn or scopeGuide or scopeWaypoint)
        and ordinary(path) and type(path)=="table" and path==currentPath and path.current71542Graph==true and path.roadAware==false
        and not (path.caveLayered or path.explicit71427 or path.sw71542 or path.verifiedDryFeeder
            or path.durotarFloorArc or path.teldrassilFloorArc or path.coldForwardWaypoint
            or path.continentProjectionCarrier or path.openMapCrossZoneProjection)
        and sameColdQuestPath(path,goal,goal) and ordinary(goal.destinationEvidence) and goal.destinationEvidence=="native-objective"
        and ordinary(C_Map) and ordinary(C_QuestLog) and ordinary(C_SuperTrack)) then return end
    local maps,log=C_Map,C_QuestLog
    return {rank=rank,quest=quest,source=source,path=path,points=path.waypoints,costs=path.cumulativeYards,
        yards=path.yards,goal={map=goal.map,x=goal.x,y=goal.y},nav=nav,owner=AT.char,settings=AT.db,
        maps=maps,log=log,stock=C_SuperTrack,best=maps.GetBestMapForUnit,info=maps.GetMapInfo,
        position=maps.GetPlayerMapPosition,forward=maps.GetWorldPosFromMapPos,inverse=maps.GetMapPosFromWorldPos,
        body=UnitPosition,general=log.GetNextWaypoint,scoped=log.GetNextWaypointForMap,
        resolve=AT.GetFocusedQuestRouteTargets,faction=oldPaint.faction}
end

function padOpenWake.sameAutoChartHold(h,quest,source,nav)
    local maps,log=h.maps,h.log
    return h.quest==quest and h.source==source and source=="nearby" and h.path==currentPath
        and rawequal(h.points,h.path.waypoints) and rawequal(h.costs,h.path.cumulativeYards)
        and h.yards==h.path.yards and h.faction==routeFaction()
        and rawequal(h.nav,nav) and rawequal(h.owner,AT.char) and rawequal(h.settings,AT.db)
        and rawequal(maps,C_Map) and rawequal(log,C_QuestLog) and rawequal(h.stock,C_SuperTrack)
        and rawequal(h.best,maps.GetBestMapForUnit) and rawequal(h.info,maps.GetMapInfo)
        and rawequal(h.position,maps.GetPlayerMapPosition) and rawequal(h.forward,maps.GetWorldPosFromMapPos)
        and rawequal(h.inverse,maps.GetMapPosFromWorldPos) and rawequal(h.body,UnitPosition)
        and rawequal(h.general,log.GetNextWaypoint) and rawequal(h.scoped,log.GetNextWaypointForMap)
        and rawequal(h.resolve,AT.GetFocusedQuestRouteTargets)
end

function padOpenWake.resumeAutoChartHold(h,quest,source,nav)
    if not padOpenWake.sameAutoChartHold(h,quest,source,nav) then return false end
    local function off(fn,...)
        local v=call(fn,...)
        return ordinary(v) and v==false
    end
    local raw,held,ready=call(h.best,"player"),call(h.log.IsOnQuest,quest),call(AT.IsQuestTurnInNavigation,quest)
    if not finite(raw) or raw~=h.goal.map or not off(AT.HasPriorityWaypoint)
        or not ordinary(held) or held~=true or not ordinary(ready) or ready==true then return false end
    local goal=h.goal
    local prior=h.rank and h.rank.chart
    local ok,x,y,z,w=pcall(h.body,"player")
    local suspended=call(AT.GetWalkingTravelSuspension)
    if not (prior and ok and finite(x) and finite(y) and finite(z) and z~=0 and finite(w)
        and w==prior.w and (x-prior.x)^2+(y-prior.y)^2<=30^2 and math.abs(z-prior.z)<=8
        and ordinary(suspended) and suspended==nil and off(IsIndoors) and off(IsInInstance)
        and off(IsSwimming) and off(IsFlying) and off(IsFalling)
        and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player")
        and off(UnitIsDeadOrGhost,"player")) then return false end
    local pos=call(h.position,goal.map,"player")
    if not ordinary(pos) or not pos then return false end
    local u,v=call(pos.GetXY,pos)
    local world,physical=call(h.forward,goal.map,pos)
    if not ordinary(physical) or not physical then return false end
    local X,Y=call(physical.GetXY,physical)
    if not (frac(u,v) and (u~=0 or v~=0) and finite(world) and world==w and finite(X) and finite(Y)
        and (X-x)^2+(Y-y)^2<=1) then return false end
    local dry=call(AT.CheckPublishedDryWalk,h.path,quest,{map=goal.map,x=u,y=v})
    if not ordinary(dry) or dry~=true then return false end
    local m,x,y=call(h.general,quest)
    local a,b=call(h.scoped,quest,goal.map)
    if not (finite(m) and m==goal.map and frac(x,y) and x==goal.x and y==goal.y
        and frac(a,b) and a==x and b==y
        and off(AT.IsCompletedNativeQuestObjectivePoint,quest,m,x,y)) then return false end
    local ok,id,points,_,authority=pcall(h.resolve,goal.map)
    if not (ok and finite(id) and id==quest and ordinary(points) and type(points)=="table" and #points==1
        and ordinary(authority) and type(authority)=="table" and rawequal(authority,points[1])
        and finite(authority.map) and finite(authority.x) and finite(authority.y)
        and authority.map==goal.map and authority.x==goal.x and authority.y==goal.y
        and ordinary(authority.destinationEvidence) and authority.destinationEvidence=="native-objective") then return false end
    local q,kind=call(nav)
    local chart=call(h.best,"player")
    return finite(q) and q==quest and ordinary(kind) and kind==source
        and finite(chart) and chart==goal.map and padOpenWake.sameAutoChartHold(h,quest,source,nav)
end

function padOpenWake.handleAutoChartHold(quest,origin,source,old,oldSource,oldPaint)
    local chartHold=padOpenWake.autoChartHold
    if ordinary(quest) and quest==nil and ordinary(origin) and origin==nil then
        local q,kind,rank=call(AT.GetAutomaticChartGapRouteOwner)
        if finite(q) and q==old and ordinary(kind) and kind=="nearby" and oldSource==kind
            and ordinary(rank) and type(rank)=="table" then
            if not chartHold then chartHold=padOpenWake.captureAutoChartHold(rank,q,kind,oldPaint,source) end
            if chartHold and rawequal(rank,chartHold.rank)
                and padOpenWake.sameAutoChartHold(chartHold,q,kind,source) then
                padOpenWake.autoChartHold=chartHold
                -- No canvas, target, distance or stock-arrow suppression
                -- survives this private receipt. The signed solver path
                -- and scope only remain available for a later re-proof.
                painted,metadata,arrival,worldRetread,taskArrivalAt=nil,nil,nil,nil,nil
                lastWalkAt,lastWalkMap,projectionWaitAt=nil,nil,nil
                newFocusPose,handedOffPose,indoorAuto,exteriorWake,delayedTaxiChart,delayedSelectedTaxi=nil,nil,nil,nil,nil,nil
                watchedSwitch.pending,watchedSwitch.wake,watchedSwitch.list=nil,nil,nil
                setTaxiRouteReceipts(nil);setIndoorPinReceipt(nil);setVehiclePinReceipt(nil)
                routeStatus,statusQuest="position",nil
                hide("automatic-chart-hold-retired","unproved");return true,false
            end
        end
    end
    local retireChartHold
    if chartHold then
        padOpenWake.autoChartHold=nil
        if finite(quest) and ordinary(origin) and padOpenWake.resumeAutoChartHold(chartHold,quest,origin,source) then
            -- Reproject the real path against the current chart after its
            -- exact native point was independently recovered.
            currentProjectionMap=nil
        else retireChartHold=true end
    end
    return false,retireChartHold
end

watchedSwitch.handleAutoChartHold=padOpenWake.handleAutoChartHold
function watchedSwitch.clearAutoChartHold() padOpenWake.autoChartHold=nil end

-- A hold preserves only previously painted regions. It cannot issue
-- coordinates, distance, arrival, solver ownership or an action.
-- No heading means no new transform. Check the native camera independently
-- of the published terrain proof, including after the last owner read.
function watchedSwitch.ink.waitingForFacing(t)
    local w,h,r,shape,rotating,angle=watchedSwitch.ink.readCommittedCamera(t,true)
    return finite(w) and w>=42 and finite(h) and h>=42 and finite(r) and r>0
        and ordinary(t.headingShapeValue) and shape==t.headingShapeValue and rotating==true and angle==nil
end
function watchedSwitch.ink.pendingPaint(p,quest,pending,motion)
    local ink=watchedSwitch.ink
    if not (p and p==painted and p==ink.committed and p.snapshot and p.snapshot.path==ink.livePath
        and p.snapshot.quest==quest and scopeQuest==quest and p.atomicInk and not ink.retiring
        and not ink.plan and not AT.routeInkPair and AT.HasMinimapRouteBank()
        and ink.pairVisible(frame) and call(frame.IsVisible,frame)==true) then return false end
    local map=WorldMapFrame
    if not ordinary(map) or not map or not ink.receipt(frame.GetParent,frame,Minimap)
        or call(ink.visibleBodies,lines,lines.used,ink.pairVisible)~=true then return false end
    if call(map.IsShown,map)~=false and call(AT.HasCommittedWorldPaint,p.snapshot,quest,nil,true)~=true then return false end
    if motion then
        -- A refused native write is not a missing solver. Require the current
        -- exact published leg and a small move from the last physical paint.
        -- The tighter off-chain bound for an unproved solve still applies.
        local t=p.atomicInk
        if pending=="heading" then
            if not (motion.missingFacing and p.minimapRotating and p.minimapAt and not p.latestHeadingPose
                and not (motion.atomicPending or motion.displayOnly or motion.metricWitness or motion.coldGround
                    or motion.recoveredOrigin or motion.bodyX or motion.caveStaging or motion.blankXY or motion.blankChart
                    or motion.ownerGap or motion.markerGap or motion.dualGap or p.minimapRecovering or p.shortVisible)
                and mapRoute and mapRoute.path==motion.path and mapRoute.quest==quest and motion.selected
                and ink.waitingForFacing(t)) then return false end
            -- Validate only the previously drawn projection against the fresh
            -- chart position. Never feed this geometry probe to a painter.
            motion={quest=quest,origin=motion.origin,rawPlayerChart=motion.rawPlayerChart,
                path=motion.path,selected=motion.selected,minimapSegment=mapRoute.segment,
                minimapProjection=true,headingProbe=true}
        end
        local ok,x,y,z,w=pcall(t.body,"player")
        if not (ok and finite(x) and finite(y) and finite(z) and finite(w) and w==t.world
            and finite(t.x) and finite(t.y) and (x-t.x)^2+(y-t.y)^2<=3.5^2
            and motion.path==p.snapshot.path and motion.path.current71542Graph==true
            and not (motion.path.caveLayered or motion.atomicPending or motion.displayOnly)
            and motion.minimapSegment==p.minimapSegment and p.minimapSegment==p.snapshot.segment
            and call(AT.CheckPublishedDryWalk,motion.path,quest,motion.origin)==true
            and ink.current(p,motion,false) and not motion.displayOnly and currentPath==motion.path
            and not ink.retiring and not ink.plan and not AT.routeInkPair) then return false end
        if pending=="heading" and (not ink.waitingForFacing(t) or currentPath~=motion.path or p.atomicInk~=t) then return false end
    elseif pending=="pin" then
        local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
        local t=p.atomicInk
        if not (scopeWaypoint and quest==-1 and finite(epoch) and epoch==t.epoch and ordinary(owner)
            and type(owner)=="table" and owner.epoch==epoch and worldRetreadPoint(owner.placement)
            and rawequal(owner.owner,AT.char) and rawequal(owner.maps,C_Map)
            and rawequal(owner.get,t.get) and rawequal(owner.has,t.has) and call(t.has)==true) then return false end
        local d=ink.blankChartData(p,quest,false,true)
        if not d then return false end
        d.holdPlacement=owner.placement
        if not ink.current(p,d,false) then return false end
    elseif type(pending)=="table" and pending.xyProbe then
        -- Repeat the complete blank-position proof after both live bank
        -- checks. Neither a generic corridor pass nor a new plan suffices.
        local d=pending
        if not (d.path==currentPath and d.path==p.snapshot.path
            and d.minimapSegment==p.minimapSegment and p.minimapSegment==p.snapshot.segment
            and ink.current(p,d,false,true) and d.xyConfirmed and d.path==currentPath
            and not ink.retiring and not ink.plan and not AT.routeInkPair) then return false end
    elseif not ink.layeredOwnerGap(p,quest,true,pending) then return false end
    if p~=painted or p~=ink.committed or map~=WorldMapFrame or scopeQuest~=quest then return false end
    watchedSwitch.frozenInk=true
    mapRoute,travelDetail,routeStatus=nil,nil,"loading"
    return true
end

-- The committed drawing is a front buffer, not the planner's current
-- result. Ordinary replans may invalidate a path table before a replacement
-- exists. A front buffer cannot authorize an arrow, ETA, new route or action.
function watchedSwitch.ink.frontReady(p,d,quest,displayOnly)
    local ink=watchedSwitch.ink
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local path=snap and snap.path
    if not (t and path and path.current71542Graph==true and not path.caveLayered
        and p==ink.committed and ink.livePath==path and p.status=="routed"
        and snap.quest==quest and scopeQuest==quest and t.source==selectionSource
        and d and d.origin and d.origin.map==p.map and (d.rawPlayerChart==p.map or displayOnly and not scopeWaypoint and AT.db and AT.db.autoRouteRecalculate==true and ink.outdoorChild(d))
        and not (scopeGuide or scopeTurnIn or exteriorWake or ink.retiring)
        and AT.char==t.character and AT.db==t.settings and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and C_Map==t.maps and C_QuestLog==t.log and Minimap==t.host and frame==t.frame
        and UnitPosition==t.body and UnitGUID==t.guidRead and call(UnitGUID,"player")==t.guid
        and routeFaction()==t.side and AT.NQTDB==t.atlas and AT.GetCaveWorldReaders==t.reader
        and call(t.best,"player")==d.rawPlayerChart and call(UnitOnTaxi,"player")==false
        and call(IsFlying,"player")==false and AT.HasMinimapRouteBank()
        and ink.pairVisible(frame) and call(frame.IsVisible,frame)==true
        and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true) then return false end
    local version,build=call(GetBuildInfo)
    if version~=t.version or build~=t.buildID then return false end
    local q,source=call(AT.GetWalkingNavigationID)
    if q~=quest or source~=t.source then return false end
    if scopeWaypoint then
        local pin,epoch=call(AT.GetSignedOverviewPinEpoch)
        if not (quest==-1 and finite(epoch) and finite(t.epoch) and call(t.has)==true
            and snap.selected and rawequal(t.maps.GetUserWaypoint,t.get)
            and rawequal(t.maps.HasUserWaypoint,t.has)) then return false end
        local goal=snap.selected
        if epoch~=t.epoch then
            -- A newly placed, positively readable native pin on the same
            -- chart is a replacement, not a clear. Its new epoch has no
            -- authority over the old solve, only this physical front.
            goal=call(AT.GetNativeUserWaypoint)
            if not (epoch>t.epoch and worldRetreadPoint(goal) and goal.map==p.map) then return false end
            if d.path and d.path~=path then
                if not (ordinary(pin) and type(pin)=="table" and pin.epoch==epoch
                    and pin.placement and pin.placement.map==goal.map and pin.placement.x==goal.x
                    and pin.placement.y==goal.y) then return false end
            end
        elseif not (ordinary(pin) and type(pin)=="table" and pin.placement
            and pin.placement.map==goal.map and pin.placement.x==goal.x and pin.placement.y==goal.y) then
            return false
        end
        if d.path and d.path~=path and not (d.selected and d.selected.map==goal.map
            and d.selected.x==goal.x and d.selected.y==goal.y) then return false end
    else
        if call(t.has)~=false or call(t.held,quest)~=true or call(AT.IsQuestTurnInNavigation,quest)~=false
            or not t.markerReceipt or call(ink.objectiveRows,t.log,quest,t.markerReceipt.rows)~=t.markerReceipt.rows then return false end
        local state,m,u,v=ink.markerCurrent(t,snap.selected,true)
        if state=="gap" then
            -- The same held quest and exact objective rows were independently
            -- verified; retain pixels only while native markers load.
            if d.path and d.path~=path then return false end
        elseif state~="current" then
            -- The quest has positively retargeted to another point on this
            -- same chart. Keep the former pixels only; the old provider is
            -- never treated as current. A missing/contradictory marker fails.
            if not (state=="changed" and m==p.map and frac(u,v)) then return false end
            if d.path and d.path~=path and not (d.selected and d.selected.map==m and d.selected.x==u and d.selected.y==v) then return false end
        elseif d.path and d.path~=path and not (d.selected and snap.selected and d.selected.map==snap.selected.map
            and d.selected.x==snap.selected.x and d.selected.y==snap.selected.y) then return false end
    end
    local ok,x,y,z,w=pcall(t.body,"player")
    if not (ok and finite(x) and finite(y) and finite(z) and z~=0 and w==t.world
        and finite(t.z) and math.abs(z-t.z)<=8) then return false end
    local D=t.atlas.Current71542Worlds[w]
    if not (D and D==t.terrain and D.navigationBuild==71542 and D.cells==67) then return false end
    local read=call(t.reader,w)
    if type(read)~="function" then return false end
    local step=(1600/3)/D.cells
    local mask,h=call(read,math.floor(x/step-D.tx*D.cells),math.floor(y/step-D.ty*D.cells))
    if not (finite(mask) and mask>0 and finite(h) and math.abs(z-h)<=4) then return false end
    local map=WorldMapFrame
    if not ordinary(map) or not map then return false end
    if call(map.IsVisible,map)~=false and call(AT.HasCommittedWorldPaint,snap,quest,nil,true)~=true then return false end
    -- Presentation only. The signed dry front remains the sole owner.
    if d.rawPlayerChart~=p.map then
        local inside,instance=call(IsIndoors),call(IsInInstance)
        if not (ordinary(inside) and inside==false and ordinary(instance) and instance==false
            and t.detourGround==AT.IsRecoveredWaypointOriginGround
            and call(t.detourGround,d.origin,w,x,y,z)==true and ink.outdoorChild(d)
            and ink.markerCurrent(t,snap.selected,false)=="current") then return false end
    end
    return p==ink.committed and ink.livePath==path and frame==t.frame and scopeQuest==quest
end

function watchedSwitch.ink.holdFront(p,d,quest,failedProjection)
    local ink=watchedSwitch.ink
    if ink.plan or AT.routeInkPair then return false end
    -- A replacement outside its entry corridor is not yet drawable. Keep only
    -- the validated layered front for the exact same chart and objective.
    if not ink.frontReady(p,d,quest,true) and not (d and (not d.path and d.reason=="planning"
        or failedProjection and d.path and d.reason=="routed" and p and p.snapshot and d.quest==quest
        and d.origin and d.origin.map==p.map and d.rawPlayerChart==p.map
        and d.selected and p.snapshot.selected and d.selected.map==p.snapshot.selected.map
        and d.selected.x==p.snapshot.selected.x and d.selected.y==p.snapshot.selected.y)
        and AT.db and AT.db.autoRouteRecalculate==true and p and p.snapshot and p.atomicInk and p.atomicInk.layeredNearbyGap
        and ink.livePath==p.snapshot.path and not ink.retiring and not AT.RoutePhysicalPending
        and ink.layeredOwnerGap(p,quest,true,nil,true)
        and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true
        and (call(WorldMapFrame.IsVisible,WorldMapFrame)==false or call(AT.HasCommittedWorldPaint,p.snapshot,quest,nil,true)==true)) then return false end
    painted=p
    mapRoute,travelDetail,distanceSource=nil,nil,nil
    watchedSwitch.frozenInk=true
    routeStatus="loading"
    return true
end

-- A transient renderer read or failure may not supply new projection
-- data. Recheck the *physical* previous bank against fresh player,
-- native chart/owner/objective and terrain. Its prior projection is
-- never used to calculate new vertices, distance or arrival.
function watchedSwitch.ink.holdLastFront(quest)
    local ink=watchedSwitch.ink
    local p=ink.committed
    if not p or not p.minimapData then return false end
    if ink.plan and not ink.abort() then return false end
    return ink.holdFront(p,p.minimapData,quest)
end

-- A displayed quest route and the asynchronous planner have different
-- lifetimes. Keep one independent *presentation* receipt. It never grants
-- a new route, distance, native objective, floor, pin or arrival authority.
-- In particular a new planner generation must not destroy the old ink.
function watchedSwitch.ink.questSource(source)
    return source=="selected" or source=="nearby" or source=="watched" or source=="hud"
        or source=="order" or source=="turn-in" or source=="nearby-turn-in"
end
-- The prior ordinary presentation captures a positive native body only
-- when it first publishes or its verified map position changes. During an
-- ordinary nil player-chart gap, that same body may hold old display ink
-- only inside the 10-yard/floor neighborhood. No new path/arrival/distance.
function watchedSwitch.ink.rememberPresentationBody(r,d)
    local o=d and d.origin
    if not o or not frac(o.x,o.y) or o.map~=r.map then return end
    if r.body==UnitPosition and r.bodyMapX==o.x and r.bodyMapY==o.y then return end
    local body=UnitPosition
    local ok,x,y,z,w=pcall(body,"player")
    if ok and finite(x) and finite(y) and finite(z) and z~=0 and finite(w)
        and body==UnitPosition and call(r.best,"player")==r.map and C_Map==r.maps then
        r.body,r.bodyX,r.bodyY,r.bodyZ,r.bodyWorld=body,x,y,z,w
        r.bodyMapX,r.bodyMapY=o.x,o.y
    else r.body=nil end
end
-- A prior private marker-gap presentation may outlast an ordinary nil
-- best-map read only if the existing signed terrain provider positively
-- proves this exact current zone, its parent continent hit, body and
-- ground. This is only a display receipt, never an inferred route origin.
function watchedSwitch.ink.privateChartCreditPoint(r,pinSwitch)
    local ink=watchedSwitch.ink
    local p=ink.committed
    local t=p and p.atomicInk
    local goal=p and p.snapshot and p.snapshot.selected
    local function readers()
        return t and t.maps==C_Map and t.best==C_Map.GetBestMapForUnit
            and t.position==C_Map.GetPlayerMapPosition and ordinary(t.maps.GetMapInfoAtPosition)
            and rawequal(t.chartHit,t.maps.GetMapInfoAtPosition) and ordinary(t.maps.GetMapInfo)
            and rawequal(t.info,t.maps.GetMapInfo) and ordinary(t.maps.GetMapPosFromWorldPos)
            and rawequal(t.inverse,t.maps.GetMapPosFromWorldPos) and ordinary(t.maps.GetWorldPosFromMapPos)
            and rawequal(t.forward,t.maps.GetWorldPosFromMapPos) and rawequal(t.body,UnitPosition)
            and rawequal(t.vector,CreateVector2D) and rawequal(t.detourGround,AT.IsRecoveredWaypointOriginGround)
            and ordinary(AT.GetRetainedDryChartInkAPI) and rawequal(t.chartProvider,AT.GetRetainedDryChartInkAPI)
            and type(t.chartProvider)=="function" and type(t.displayLease)=="function"
    end
    if not (r and r.nearbyGapHeld and p and t and goal and r.paint==p and r.path==p.snapshot.path
        and r.quest==p.snapshot.quest and r.map==p.map and readers()) then return end
    local chartOK,chart=pcall(t.best,"player")
    local posOK,pos=pcall(t.position,r.map,"player")
    if not (chartOK and ordinary(chart) and chart==nil and posOK and ordinary(pos)) then return end
    local u,v
    local xyGap=pos==nil
    if xyGap then u,v=ink.creditCorridorBodyXY(t,r.map)
    elseif pos then u,v=call(pos.GetXY,pos) end
    if not frac(u,v) then return end
    local from={map=r.map,x=u,y=v}
    if not ink.creditCorridor(p,from) then return end
    local saved=call(t.displayLease,r.path,r.quest,from,goal,nil,pinSwitch)
    if not (ordinary(saved) and type(saved)=="table" and saved.path==r.path and saved.quest==r.quest) then return end
    local api,version,physical=call(t.chartProvider,from,xyGap,false)
    if ordinary(api) and api and rawequal(api,saved.api) and ordinary(version) and version==saved.nav
        and ordinary(physical) and type(physical)=="function"
        and (not pinSwitch or ink.switchFront==pinSwitch and pinSwitch.r==r
            and call(ink.nativeSwitchPoint,r,pinSwitch)~=nil)
        and call(physical)==true and readers() and ink.presentation==r and ink.committed==p and p.atomicInk==t
        and r.paint==p and r.path==p.snapshot.path
        and (not pinSwitch or ink.nativeSwitchEpochCurrent(r,pinSwitch)) then return u,v end
end

function watchedSwitch.ink.presentationChart(r,allowBlank)
    local ok,chart=pcall(r.best,"player")
    if not ok or not ordinary(chart) then return false end
    if chart==r.map then return true,false end
    if chart==nil and r.nearbyGapHeld and frac(call(watchedSwitch.ink.privateChartCreditPoint,r)) then return true,true end
    if not allowBlank or chart~=nil or r.body~=UnitPosition or type(r.body)~="function" then return false end
    local got,x,y,z,w=pcall(r.body,"player")
    return got and finite(x) and finite(y) and finite(z) and z~=0 and finite(w)
        and w==r.bodyWorld and finite(r.bodyX) and finite(r.bodyY) and finite(r.bodyZ)
        and (x-r.bodyX)^2+(y-r.bodyY)^2<=100 and math.abs(z-r.bodyZ)<=4,true
end
-- A nearby census may privately hold the exact same measured rank while
-- withholding its public navigation ID because native marker/distance
-- are temporarily empty. Keep only actual prior pixels, with the same
-- native quest, owner, ordinary marker/credit and current signed corridor.
-- Only callers that already observed a successful ordinary nil scoped
-- position may recover this LOCAL body point. Both still repeat the
-- exact current ground/forward/10-yard creditCorridor proof. It never
-- supplies a new provider origin, route result, distance or ETA.
function watchedSwitch.ink.creditCorridorBodyXY(t,map)
    if not (t and t.maps==C_Map and rawequal(t.body,UnitPosition) and rawequal(t.vector,CreateVector2D)
        and type(t.inverse)=="function" and type(t.forward)=="function"
        and ordinary(t.maps.GetMapPosFromWorldPos) and rawequal(t.inverse,t.maps.GetMapPosFromWorldPos)
        and ordinary(t.maps.GetWorldPosFromMapPos) and rawequal(t.forward,t.maps.GetWorldPosFromMapPos)) then return end
    local known,x,y,z,w=pcall(t.body,"player")
    if not (known and finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and w==t.world) then return end
    local base=call(t.vector,x,y)
    if not ordinary(base) or not base then return end
    local chart,point=call(t.inverse,w,base,map)
    if not (finite(chart) and chart==map and ordinary(point) and point) then return end
    local u,v=call(point.GetXY,point)
    if frac(u,v) and not (u==0 and v==0) then return u,v end
end

function watchedSwitch.ink.nearbyCreditPresentation(r)
    local ink=watchedSwitch.ink
    local p=ink.committed
    local t=p and p.atomicInk
    local goal=p and p.snapshot and p.snapshot.selected
    if not (r and ink.presentation==r and p and r.paint and t and goal and t.markerReceipt
        and r.paint.snapshot and r.paint.snapshot.path==r.path and r.paint.snapshot.quest==r.quest
        and p.snapshot.path==r.path and p.snapshot.quest==r.quest and t.quest==r.quest
        and r.nav==AT.GetWalkingNavigationID and t.nav==r.nav and t.source=="nearby" and selectionSource=="nearby" and scopeQuest==r.quest
        and not (scopeTurnIn or scopeWaypoint or scopeGuide or exteriorWake)
        and type(t.nearbyUnmeasuredLease)=="function" and call(t.ownerLease)==true
        and t.maps==C_Map and t.best==C_Map.GetBestMapForUnit
        and t.position==C_Map.GetPlayerMapPosition
        and call(AT.HasPriorityWaypoint)==false
        and call(AT.IsCompletedNativeQuestObjectivePoint,r.quest,goal.map,goal.x,goal.y)==false) then return false end
    local function nativeEmpty()
        local ok,q,source=pcall(r.nav)
        return ok and ordinary(q) and ordinary(source) and q==nil and source==nil
    end
    if not nativeEmpty() then return false end
    local chartOK,chart=pcall(t.best,"player")
    if not chartOK or not ordinary(chart) then return false end
    local u,v
    local chartGap=chart==nil
    if chartGap then
        -- The already established private rank's ordinary nil-chart
        -- evidence may now come from the exact retained terrain proof,
        -- even before the ordinary census records its short chart gap.
        u,v=ink.privateChartCreditPoint(r)
    elseif chart==r.map and call(t.nearbyUnmeasuredLease)==true then
        local ok,pos=pcall(t.position,r.map,"player")
        if ok and ordinary(pos) and pos then u,v=call(pos.GetXY,pos)
        elseif ok and ordinary(pos) and pos==nil then u,v=ink.creditCorridorBodyXY(t,r.map) end
    else return false end
    if not frac(u,v) or not ink.creditCorridor(p,{map=r.map,x=u,y=v}) then return false end
    local marker=ink.markerCurrent(t,goal,true,true)
    -- Marker data can recover before the next ordinary auto census
    -- republishes navigation. The exact same objective remains display-
    -- only until that owner settles; a different marker or progress
    -- conflict cannot be admitted by this receipt.
    local sameRecovered=marker=="current" and (call(ink.objectiveRows,t.log,t.quest,t.markerReceipt.rows)==t.markerReceipt.rows
        or call(ink.partialObjectiveCredit,t.log,t.quest,t.markerReceipt.rows)==true)
    return (marker=="gap" or marker=="credit-gap" or sameRecovered) and ink.presentation==r and ink.committed==p
        and p.atomicInk==t and call(t.ownerLease)==true
        and (chartGap and frac(call(ink.privateChartCreditPoint,r)) or not chartGap and call(t.nearbyUnmeasuredLease)==true)
        and nativeEmpty()
end
function watchedSwitch.ink.presentationCurrent(record,allowBlank,logicalNativeGap)
    local ink=watchedSwitch.ink
    local r=record
    if not (r and ink.presentation==r and not ink.retiring and frame==r.frame and (logicalNativeGap or Minimap==r.host)
        and lines==r.bank and ink.livePath==r.path and AT.char==r.character and AT.db==r.settings
        and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false and not dunemaulDisplayMuted
        and scopeQuest==r.quest and not (scopeWaypoint or scopeGuide or exteriorWake)
        and C_Map==r.maps and C_Map.GetBestMapForUnit==r.best and C_QuestLog==r.log and AT.GetWalkingNavigationID==r.nav
        and ink.presentationChart(r,allowBlank)==true
        and (logicalNativeGap or call(frame.IsShown,frame)==true and call(frame.IsVisible,frame)==true) and (lines.used or 0)>0
        and routeFaction()==r.side) then return false end
    local q,source=call(r.nav)
    local nearbyGap=q==nil and source==nil and r.nearbyGapHeld==true
        and ink.nearbyCreditPresentation(r)
    if not nearbyGap and not (finite(q) and q==r.quest and ordinary(source) and ink.questSource(source)
        and scopeTurnIn==r.turnIn and call(r.log.IsOnQuest,q)==true
        and call(AT.IsQuestTurnInNavigation,q)==r.turnIn) then return false end
    -- Do not extend a route across transport, a different chart, an
    -- instance, or a deliberate target/role retirement. Ordinary nil from
    -- a travel boolean is not positive travel; opaque/error is rejected.
    local function stationaryMode(f,...)
        if type(f)~="function" then return false end
        local good,v=pcall(f,...)
        return good and ordinary(v) and (v==false or v==nil)
    end
    if not (stationaryMode(IsIndoors) and stationaryMode(IsInInstance)
        and stationaryMode(IsFlying) and stationaryMode(UnitOnTaxi,"player")
        and stationaryMode(UnitInVehicle,"player") and stationaryMode(UnitIsDeadOrGhost,"player")
        and call(AT.GetWalkingTravelSuspension)==nil and ink.presentationChart(r,allowBlank)==true) then return false end
    if logicalNativeGap then
        -- Logical ownership is only enough to retain the other old front.
        -- It never qualifies hidden/temporarily unavailable minimap pixels
        -- as a new visible replacement or authorizes any native write.
        if frame.nqtHost~=r.host or not ink.receipt(frame.GetParent,frame,r.host)
            or frame.IsForbidden and not ink.receipt(frame.IsForbidden,frame,false)
            or frame.CanBeAccessedInContext and not ink.receipt(frame.CanBeAccessedInContext,frame,true) then return false end
    elseif not (ink.pairVisible(frame) and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true) then return false end
    return ink.presentation==r and frame==r.frame and lines==r.bank and AT.char==r.character and AT.db==r.settings
        and (not nearbyGap or ink.nearbyCreditPresentation(r))
end
function watchedSwitch.ink.capturePresentation()
    local ink=watchedSwitch.ink
    local p,s=painted,mapRoute
    local d=p and p.minimapData
    local path=s and s.path
    -- Capture only completed ordinary outdoor quest paint. Specialized
    -- layered, transit, approach and supplemental metric paths retain their
    -- original stricter presentation/retirement contracts.
    if not (not watchedSwitch.frozenInk and not AT.routeInkPair and routeStatus=="routed"
        and p and s and p.snapshot==s and d and path and currentPath==path and d.rawPlayerChart==p.map
        and finite(s.quest) and s.quest>0 and scopeQuest==s.quest and ink.questSource(selectionSource)
        and not (scopeWaypoint or scopeGuide or path.caveLayered or path.sw71542 or path.explicit71427
            or path.transitLeg or path.genericApproach or path.freewindApproach or path.gromgolApproach
            or path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.signedAlternative
            or d.coldGround or d.recoveredOrigin or d.metricWitness or d.displayOnly or d.atomicPending)
        and s.selected and AT.char and AT.db and C_Map and C_QuestLog and type(AT.GetWalkingNavigationID)=="function"
        and frame and call(frame.IsShown,frame)==true and (lines.used or 0)>0) then return end
    local map=WorldMapFrame
    if map and call(map.IsVisible,map)==true and call(AT.HasWorldRouteBank,path,s.quest)~=true then return end
    if ink.switchFront and scopeQuest==ink.switchFront.quest and ink.livePath==path then ink.switchFront=nil end
    -- Reuse this lightweight receipt while the path and native pool remain
    -- identical. It is not the planner's strict committed paint lease.
    local r=ink.presentation
    if r and r.frame==frame and r.bank==lines and r.path==path and r.quest==s.quest and r.map==p.map
        and r.turnIn==scopeTurnIn and r.character==AT.char and r.settings==AT.db and r.maps==C_Map
        and r.log==C_QuestLog and r.nav==AT.GetWalkingNavigationID and r.best==C_Map.GetBestMapForUnit then
        r.paint=p;ink.rememberPresentationBody(r,d);r.blankChartHeld=nil;r.nearbyGapHeld=nil;r.privateMiniProjectionPending=nil;ink.presentationHeld=nil;return
    end
    ink.livePath=path
    ink.presentation={paint=p,path=path,quest=s.quest,map=p.map,turnIn=scopeTurnIn,side=routeFaction(),
        character=AT.char,settings=AT.db,frame=frame,host=Minimap,bank=lines,maps=C_Map,log=C_QuestLog,
        nav=AT.GetWalkingNavigationID,best=C_Map.GetBestMapForUnit}
    ink.rememberPresentationBody(ink.presentation,d)
    ink.presentationHeld=nil
end
-- A successful fast minimap trim can exchange its native pool when
-- rotation/zoom clips or reveals a tail stroke. Refresh only the existing
-- same-path presentation receipt at that actual committed painter boundary.
-- Otherwise the next pending planner poll would see a retired bank pointer
-- and withdraw both still-valid native fronts. No new route/ETA authority.
function watchedSwitch.ink.trimPresentation(p,previousBank)
    local ink=watchedSwitch.ink
    local r=ink.presentation
    local d=p and p.minimapData
    local origin=p and p.minimapOrigin
    if not (r and d and origin and frac(origin.x,origin.y) and previousBank~=lines and r.bank==previousBank and r.paint==p
        and p==painted and p.snapshot and p.snapshot.path==d.path and d.path==currentPath
        and ink.livePath==d.path and r.path==d.path and r.quest==d.quest and r.map==origin.map
        and scopeQuest==r.quest and scopeTurnIn==r.turnIn and AT.char==r.character and AT.db==r.settings
        and C_Map==r.maps and C_Map.GetBestMapForUnit==r.best and C_QuestLog==r.log
        and AT.GetWalkingNavigationID==r.nav and frame==r.frame and Minimap==r.host
        and not AT.routeInkPair and not ink.retiring and not ink.plan and (lines.used or 0)>0
        and padOpenWake.miniReady() and ink.receipt(frame.GetParent,frame,r.host)
        and ink.receipt(frame.IsVisible,frame,true) and ink.pairVisible(frame)
        and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true) then return end
    local q,source=call(r.nav)
    if q~=r.quest or source~=selectionSource or not ink.questSource(source)
        or call(r.log.IsOnQuest,q)~=true or call(AT.IsQuestTurnInNavigation,q)~=r.turnIn
        or ink.presentationChart(r,true)~=true then return end
    local map=WorldMapFrame
    if map and call(map.IsVisible,map)==true and call(AT.HasWorldRouteBank,d.path,d.quest)~=true then return end
    if ink.presentation~=r or painted~=p or r.bank~=previousBank or currentPath~=d.path
        or ink.livePath~=d.path or frame~=r.frame or Minimap~=r.host then return end
    r.bank=lines
    ink.rememberPresentationBody(r,{origin=origin})
    r.blankChartHeld=nil
end
-- A positive new quest gets its own planner scope immediately. The
-- former signed route may remain only as an untouched physical buffer
-- while both actual native fronts and the old 10-yard corridor are valid.
-- This never returns the old navigation ID, path, distance or ETA.
-- Only the actual positively placed same-chart stock native waypoint
-- can own a new display-only switch from a previous exact quest pair.
function watchedSwitch.ink.nativeSwitchPoint(r,s)
    local maps=r.maps
    local readers=AT.GetSignedOverviewPinEpoch
    local get,has=maps.GetUserWaypoint,maps.HasUserWaypoint
    local native=AT.GetNativeUserWaypoint
    if not (maps==C_Map and ordinary(readers) and type(readers)=="function"
        and ordinary(native) and type(native)=="function" and ordinary(get) and type(get)=="function"
        and ordinary(has) and type(has)=="function") then return end
    local owner,epoch=call(readers)
    if not (ordinary(owner) and type(owner)=="table" and finite(epoch) and epoch>0
        and owner.maps==maps and owner.owner==AT.char and owner.get==get and owner.has==has
        and ordinary(owner.placement) and ordinary(owner.epoch)
        and call(has)==true and call(AT.HasPriorityWaypoint)==true) then return end
    if s and not (s.pinOwner==owner and s.pinEpoch==epoch and s.pinReader==get and s.pinHas==has
        and s.pinNative==native and s.pinEpochReader==readers) then return end
    local p=call(native)
    if not (ordinary(p) and type(p)=="table" and p.map==r.map and frac(p.x,p.y)
        and call(has)==true and (not s or (s.x==p.x and s.y==p.y))) then return end
    -- A closed-map draw may consume the queued observation before the
    -- optional signed placement record is captured. This is no planner
    -- placement proof: actual positive raw native pin and exact current
    -- epoch/owner are sufficient for only the old display buffer.
    local placed=owner.placement
    if placed~=nil and not (type(placed)=="table" and owner.epoch==epoch
        and placed.map==p.map and placed.x==p.x and placed.y==p.y) then return end
    local confirmed=call(native)
    if not (ordinary(confirmed) and type(confirmed)=="table" and confirmed.map==p.map
        and confirmed.x==p.x and confirmed.y==p.y) then return end
    local current,revision=call(readers)
    if current~=owner or revision~=epoch or maps~=C_Map or maps.GetUserWaypoint~=get or maps.HasUserWaypoint~=has
        or AT.char~=r.character or AT.db~=r.settings or native~=AT.GetNativeUserWaypoint
        or readers~=AT.GetSignedOverviewPinEpoch then return end
    return p,owner,epoch,get,has,native,readers
end
function watchedSwitch.ink.nativeSwitchEpochCurrent(r,s)
    if not (s and s.pinOwner and s.r==r and C_Map==r.maps
        and r.character==AT.char and r.settings==AT.db and s.pinEpochReader==AT.GetSignedOverviewPinEpoch
        and s.pinNative==AT.GetNativeUserWaypoint and s.pinReader==r.maps.GetUserWaypoint
        and s.pinHas==r.maps.HasUserWaypoint) then return false end
    local owner,epoch=call(s.pinEpochReader)
    return owner==s.pinOwner and epoch==s.pinEpoch
        and watchedSwitch.ink.switchFront==s
end
-- An explicit native pin clear can reveal a positive held stock quest
-- already chosen by the user. Only a previously validated quest-origin
-- front (not a standalone native pin route) may survive that handoff,
-- under the exact cleared pin epoch and native selected quest readers,
-- never a mere disappearance or automatic guess.
function watchedSwitch.ink.pinClearQuestCurrent(s)
    local r,c=s and s.r,s and s.pinClearQuest
    local originalGap=r and s and c and s.completionGap==true and s.oldCompletionGap==true
        and s.quest==r.quest and s.source=="nearby" and c.source=="nearby"
    if not (r and finite(r.quest) and r.quest>0 and c and (s.source=="selected" or originalGap) and s.quest==c.quest
        and r.maps==C_Map and c.has==r.maps.HasUserWaypoint and c.get==r.maps.GetUserWaypoint
        and c.epochReader==AT.GetSignedOverviewPinEpoch and c.stock==C_SuperTrack
        and c.selected==c.stock.GetSuperTrackedQuestID and c.tracking==c.stock.IsSuperTrackingQuest
        and r.character==AT.char and r.settings==AT.db) then return false end
    local a,present=pcall(c.has)
    local b,raw=pcall(c.get)
    local owner,epoch=call(c.epochReader)
    if not (a and ordinary(present) and present==false and b and ordinary(raw) and raw==nil
        and ordinary(owner) and owner==nil and finite(epoch) and epoch==c.epoch) then return false end
    local selected,tracking,priority=call(c.selected),call(c.tracking),call(AT.HasPriorityWaypoint)
    local t=s.p and s.p.atomicInk
    local q,source=call(r.nav)
    local nativeOwner
    -- The original captured auto owner is distinct from manual stock
    -- selection. Its exact positive native navigation receipt and
    -- positively tracked stock quest still must agree.
    if originalGap then
        nativeOwner=t and finite(q) and q==r.quest and ordinary(source) and source=="nearby"
            and finite(selected) and selected==c.quest and ordinary(tracking) and tracking==true
    else nativeOwner=finite(selected) and selected==c.quest and ordinary(tracking) and tracking==true end
    return nativeOwner and ordinary(priority) and priority==false and r.maps==C_Map and c.stock==C_SuperTrack
        and c.has==r.maps.HasUserWaypoint and c.get==r.maps.GetUserWaypoint
        and c.epochReader==AT.GetSignedOverviewPinEpoch and c.selected==c.stock.GetSuperTrackedQuestID
        and c.tracking==c.stock.IsSuperTrackingQuest
end
function watchedSwitch.ink.movementSwitchCorridor(s,from)
    local r,p=s and s.r,s and s.p
    local data=p and p.minimapData
    local snap=p and p.snapshot
    if not (s and s.movementFront==true and not s.pinOwner and p and p.movementHold and r and snap and snap.path==r.path
        and data and finite(data.w) and data.w>0 and finite(data.h) and data.h>0
        and from and from.map==r.map and frac(from.x,from.y)) then return false end
    local center=p.minimapSegment or snap.segment
    local points=r.path.waypoints
    if not (ordinary(points) and type(points)=="table" and finite(center) and center>=1) then return false end
    local fit
    for i=math.max(1,center-32),math.min(#points-1,center+48) do
        local a,b=points[i],points[i+1]
        if a.map==r.map and b.map==r.map and frac(a.x,a.y) and frac(b.x,b.y) then
            local X,Y=(from.x-a.x)*data.w,(from.y-a.y)*data.h
            local dx,dy=(b.x-a.x)*data.w,(b.y-a.y)*data.h
            local n=dx*dx+dy*dy
            if n>0 then
                local f=math.max(0,math.min(1,(X*dx+Y*dy)/n))
                if (X-f*dx)^2+(Y-f*dy)^2<=50^2+.000001 then fit=true;break end
            end
        end
    end
    return fit==true and watchedSwitch.ink.detourCurrent(p,{quest=r.quest,path=r.path,selected=snap.selected,
        rawPlayerChart=r.map,origin=from},r.quest,true,true,s)
end
function watchedSwitch.ink.switchFrontCurrent(s,initial)
    local ink=watchedSwitch.ink
    local r,p=s and s.r,s and s.p
    local t=p and p.atomicInk
    local function chartCurrent()
        local ok,chart=pcall(t.best,"player")
        if not ok or not ordinary(chart) then return false end
        if chart==r.map then return true end
        -- Positive new owner may arrive while the exact old private
        -- chart is still independently proven but its best-map read is
        -- ordinarily nil. Reuse only that old display-only proof.
        if chart==nil and r.nearbyGapHeld then
            local pin=s.pinOwner and s or nil
            if frac(call(ink.privateChartCreditPoint,r,pin)) then return true end
            -- A positive native pin getter may see the player move during
            -- the independent old-chart receipt. Retry the WHOLE proof
            -- once for that exact still-current pin epoch; no saved pose.
            return pin and ink.nativeSwitchEpochCurrent(r,s)
                and frac(call(ink.privateChartCreditPoint,r,pin)) or false
        end
        return false
    end
    if not (s and ink.switchFront==s and r and t and ink.presentation==r and ink.committed==p
        and ink.livePath==r.path and p.snapshot.path==r.path and p.snapshot.quest==r.quest
        and r.bank==lines and r.frame==frame and r.host==Minimap and frame.nqtHost==Minimap
        and AT.char==r.character and AT.db==r.settings and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and not (scopeTurnIn or scopeGuide or exteriorWake or dunemaulDisplayMuted)
        and (not scopeWaypoint or s.source=="waypoint"
            or s.pendingScope==true and s.pinClearQuest and ink.pinClearQuestCurrent(s))
        and (scopeQuest==s.quest and selectionSource==s.source
            or initial and scopeQuest==s.from and selectionSource==s.source
            or s.pendingScope==true and scopeQuest==s.from and (selectionSource==s.fromSource
                or s.pinClearQuest and selectionSource==s.source))
        and C_Map==r.maps and C_QuestLog==r.log and AT.GetWalkingNavigationID==r.nav
        and t.best==C_Map.GetBestMapForUnit and t.position==C_Map.GetPlayerMapPosition
        and chartCurrent() and routeFaction()==r.side
        and not ink.retiring and (lines.used or 0)>0) then return false end
    local function owner()
        local ok,q,kind=pcall(r.nav)
        if not (ok and ordinary(q) and ordinary(kind)) then return false end
        if q==s.quest and kind==s.source then
            if s.pinClearQuest and not ink.pinClearQuestCurrent(s) then return false end
            return not s.pinOwner or call(ink.nativeSwitchPoint,r,s)~=nil
        end
        return s.retarget==true and (r.nearbyGapHeld==true or s.completionGap==true) and s.source=="nearby"
            and q==nil and kind==nil and call(t.ownerLease)==true and call(t.nearbyUnmeasuredLease)==true
    end
    local function incomplete(id)
        local log=r.log
        local ok,ready=pcall(log.ReadyForTurnIn,id)
        return ok and ordinary(ready) and (ready==false or ready==nil)
            and call(log.IsOnQuest,id)==true and call(log.IsComplete,id)==false
            and call(log.IsFailed,id)==false and call(log.IsQuestDisabledForSession,id)==false
    end
    local function off(fn,...)
        return call(fn,...)==false
    end
    if not (owner() and incomplete(r.quest) and (s.pinOwner or incomplete(s.quest))
        and off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying)
        and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
        and call(AT.GetWalkingTravelSuspension)==nil
        and (s.pinOwner or call(AT.HasPriorityWaypoint)==false)) then return false end
    local marker,mxMap,mx,my=ink.markerCurrent(t,p.snapshot.selected,true,true,s.completionGap==true or s.oldCompletionGap==true)
    local completedRetarget,completedMap,completedX,completedY
    -- Only an original positively captured completion-gap may carry its
    -- old signed display while a distinct positive new quest/pin owns
    -- the pending replacement. Its native completed/remaining rows are
    -- re-proved here, not inferred from the successor's marker.
    local emptyCompleted=(s.completionGap==true and s.quest==r.quest and not s.pinOwner
        or s.oldCompletionGap==true) and marker=="complete-gap"
    if s.retarget or s.oldRetarget then
        local receipt=t.markerReceipt
        local ordinaryRetarget=receipt and (call(ink.objectiveRows,t.log,t.quest,receipt.rows)==receipt.rows
            or call(ink.partialObjectiveCredit,t.log,t.quest,receipt.rows)==true)
            and call(AT.IsCompletedNativeQuestObjectivePoint,t.quest,p.snapshot.selected.map,
                p.snapshot.selected.x,p.snapshot.selected.y)==false
            and (marker=="current" or marker=="gap" or marker=="credit-gap"
                or marker=="changed" and mxMap==r.map and frac(mx,my))
        -- A positively selected successor quest/pin can arrive while
        -- the original completed-objective replacement is still pending.
        -- Only an original retarget front may carry the exact old proof;
        -- owner(), native pin epoch, current body/chart and both actual
        -- surfaces still prove the latest successor independently.
        completedRetarget=not ordinaryRetarget
            and (s.quest==r.quest and not s.pinOwner or s.oldRetarget==true)
            and (emptyCompleted or marker=="changed" and mxMap==r.map and frac(mx,my)
                and call(AT.IsCompletedNativeQuestObjectivePoint,t.quest,mxMap,mx,my)==false)
            and call(ink.completedObjectiveAdvance,t,receipt)==true
        if not (ordinaryRetarget or completedRetarget) then return false end
    elseif s.pinClearQuest and marker~="current" then return false
    elseif not (marker=="current" or marker=="gap" or marker=="credit-gap") then return false end
    local positiveSuccessor
    if not s.pinOwner then
        local a,G,X,Y=pcall(t.next,s.quest)
        local b,U,V=pcall(t.scoped,s.quest,r.map)
        local ok,kind,m,x,y=pcall(AT.ClassifyRouteObjectiveMarker,r.map,s.x,s.y,a,G,X,Y,b,U,V)
        positiveSuccessor=ok and (kind=="current" or kind=="changed" and m==r.map and frac(x,y))
        if s.movementReturn and (not positiveSuccessor or kind~="current"
            or marker~="current" or s.quest~=r.quest or s.x~=p.snapshot.selected.x or s.y~=p.snapshot.selected.y) then return false end
        if not ok or not (positiveSuccessor or kind=="empty") then return false end
    end
    local got,pos=pcall(t.position,r.map,"player")
    local u,v
    if got and ordinary(pos) and pos then u,v=call(pos.GetXY,pos)
    elseif got and ordinary(pos) and pos==nil then u,v=ink.creditCorridorBodyXY(t,r.map) end
    local from={map=r.map,x=u,y=v}
    local closeFit=not s.movementReturn and frac(u,v) and ink.creditCorridor(p,from)
    local widerFit=not closeFit and frac(u,v) and positiveSuccessor and s.movementFront
        and ink.movementSwitchCorridor(s,from)
    if not ((closeFit or widerFit)
        and ink.receipt(frame.GetParent,frame,Minimap) and ink.receipt(frame.IsVisible,frame,true)
        and ink.pairVisible(frame) and call(ink.privateLocalBodies,frame,lines,lines.used,false)==true
        and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true) then return false end
    local world=WorldMapFrame
    local closed=world and ink.receipt(world.IsShown,world,false) and ink.receipt(world.IsVisible,world,false)
    local visible,bank,closedReobserved
    s.worldVisible=false;s.worldParked=false
    if closed then
        -- The physical minimap remains a front while the world map is
        -- genuinely closed. A matching old hidden bank is optional.
        s.closedWorld=world
        local parked,prior=call(AT.HasParkedRouteSwitchWorldBank,p.snapshot,r.quest,s.worldBank)
        if parked==true and prior then s.worldBank=prior;s.worldParked=true end
    else
        visible,bank=call(AT.HasVisibleRouteSwitchWorldBank,p.snapshot,r.quest,s.worldBank)
        if visible==true and bank and (not s.worldBank or s.worldBank==bank) then
            s.worldBank=bank;s.worldVisible=true
        elseif s.movementFront==true and world and world==WorldMapFrame
            and ink.receipt(world.IsShown,world,false) and ink.receipt(world.IsVisible,world,false) then
            -- The original native visible-world read itself can close
            -- that exact map. Its previously proven old mini remains a
            -- real visible surface; never claim the world is visible or
            -- reveal a previously parked layer on this transition.
            s.closedWorld=world;closedReobserved=true
            local parked,prior=call(AT.HasParkedRouteSwitchWorldBank,p.snapshot,r.quest,s.worldBank)
            if parked==true and prior then s.worldBank=prior;s.worldParked=true end
        elseif s.closedWorld==world and world and ink.receipt(world.IsShown,world,true) then
            -- The chart reopened while the new solve was pending. Keep
            -- the already visible mini only; never Show old-owner world
            -- art. Its new pair must render if this is the target chart.
            local parked,prior=call(AT.HasParkedRouteSwitchWorldBank,p.snapshot,r.quest,s.worldBank)
            if parked==true and prior then s.worldBank=prior;s.worldParked=true end
        elseif world and ink.receipt(world.IsShown,world,true) then
            -- A new positive owner may arrive during the previously
            -- closed old world's first private draft. The old world
            -- is still actually parked; keep only the old visible mini
            -- under that exact native close receipt until a new pair.
            local parked,prior,closedWorld=call(AT.HasParkedRouteSwitchWorldBank,p.snapshot,r.quest,s.worldBank)
            if parked~=true or not prior or closedWorld~=world then return false end
            s.closedWorld,s.worldBank,s.worldParked=world,prior,true
        else return false end
    end
    -- A native parent/readback callback during the physical proof can
    -- supersede the completion target. Re-observe the same positive
    -- next-marker class before keeping these old display-only pixels.
    if completedRetarget then
        local kind,map,x,y=ink.markerCurrent(t,p.snapshot.selected,true,true,s.completionGap==true or s.oldCompletionGap==true)
        if not ((emptyCompleted and kind=="complete-gap" or not emptyCompleted and kind=="changed" and map==r.map and frac(x,y)
                and call(AT.IsCompletedNativeQuestObjectivePoint,t.quest,map,x,y)==false)
            and call(ink.completedObjectiveAdvance,t,t.markerReceipt)==true) then return false end
        completedMap,completedX,completedY=map,x,y
    elseif s.pinClearQuest and not (s.retarget or s.oldRetarget)
        and ink.markerCurrent(t,p.snapshot.selected,false,false)~="current" then return false end
    -- Only the wider ordinary movement lineage must re-prove its exact
    -- current body/ground/positive old and new native owner after all
    -- actual world/minimap readbacks. Never use that extension for a
    -- private marker gap or a body that crossed the 50-yard corridor.
    if widerFit then
        if not ink.movementSwitchCorridor(s,from) then return false end
        local a,G,X,Y=pcall(t.next,s.quest)
        local b,U,V=pcall(t.scoped,s.quest,r.map)
        local ok,kind,m,x,y=pcall(AT.ClassifyRouteObjectiveMarker,r.map,s.x,s.y,a,G,X,Y,b,U,V)
        if not (ok and (kind=="current" or not s.movementReturn and kind=="changed" and m==r.map and frac(x,y))) then return false end
    end
    if closedReobserved and not (world==WorldMapFrame and ink.receipt(world.IsShown,world,false)
        and ink.receipt(world.IsVisible,world,false)) then return false end
    local current=ink.switchFront==s and ink.presentation==r and ink.committed==p and ink.livePath==r.path
        and lines==r.bank and frame==r.frame and Minimap==r.host and owner()
        and incomplete(r.quest) and (s.pinOwner or incomplete(s.quest)) and chartCurrent() and (not s.pinOwner or ink.nativeSwitchEpochCurrent(r,s))
    -- The old route is deliberately only a visible buffer. Its prior
    -- cached destination must not masquerade as the current objective in
    -- the public display/travel-advice API during the positive retarget.
    -- Never refresh or touch another owner's cache; the next normal
    -- metadata consumer reads the live native point as before.
    if current and completedRetarget and metadata and metadata.quest==t.quest
        and (emptyCompleted or metadata.map~=completedMap or metadata.x~=completedX or metadata.y~=completedY) then metadata=nil end
    if current and s.completionGap then s.awaitingMarker=emptyCompleted==true end
    if current and s.oldCompletionGap then s.oldAwaitingMarker=emptyCompleted==true end
    return current
end
function watchedSwitch.ink.switchWorldNeedsPair(s)
    local map=WorldMapFrame
    if not (s and watchedSwitch.ink.switchFront==s and s.closedWorld==map and map
        and watchedSwitch.ink.receipt(map.IsShown,map,true)) then return false end
    local ok,chart=pcall(map.GetMapID,map)
    return ok and ordinary(chart) and (chart==nil or chart==s.r.map)
end
function watchedSwitch.ink.privateClosedDifferentChart(r,p)
    local receipt=r and r.privateWorldClose
    if not (receipt and receipt.map==WorldMapFrame and receipt.path==r.path and receipt.paint==p) then return end
    local shown=call(receipt.map.GetMapID,receipt.map)
    if finite(shown) and shown~=r.map and receipt.map==WorldMapFrame and r.privateWorldClose==receipt then return receipt.map end
end
function watchedSwitch.ink.captureSwitchFront(old,oldSource,new,source,pendingMovement)
    local ink=watchedSwitch.ink
    local prior=ink.switchFront
    local r=prior and prior.r or ink.presentation
    local p=prior and prior.p or ink.committed
    local movementPrior=prior and prior.movementFront==true or not prior and p and p.movementHold==true
    if pendingMovement and not (not prior and p and p.movementHold==true and r and r.quest==old
        and finite(new) and new>0 and new~=old and ink.questSource(source)) then return false end
    if not (r and p and p.atomicInk and p.snapshot and r.path==p.snapshot.path
        and (prior or r.quest==old and p.atomicInk.source==oldSource)
        and finite(new) and (new>0 and (prior or new~=r.quest) and ink.questSource(source)
            or new==-1 and source=="waypoint")
        and source~="turn-in" and source~="nearby-turn-in"
        and p.snapshot.path.current71542Graph==true and not p.snapshot.path.caveLayered) then
        ink.switchFront=nil;return false,nil,movementPrior==true
    end
    local t=p.atomicInk
    local x,y,pinOwner,pinEpoch,pinReader,pinHas,pinNative,pinEpochReader
    if new==-1 then
        local point
        point,pinOwner,pinEpoch,pinReader,pinHas,pinNative,pinEpochReader=ink.nativeSwitchPoint(r)
        if not point then ink.switchFront=nil;return false,nil,movementPrior==true end
        x,y=point.x,point.y
    else
        local a,G,X,Y=pcall(t.next,new)
        local b,U,V=pcall(t.scoped,new,r.map)
        local ok,kind,m,u,v=pcall(AT.ClassifyRouteObjectiveMarker,r.map,0,0,a,G,X,Y,b,U,V)
        if not (ok and kind=="changed" and m==r.map and frac(u,v)) then ink.switchFront=nil;return false,nil,movementPrior==true end
        x,y=u,v
    end
    local s={r=r,p=p,from=scopeQuest,quest=new,source=source,x=x,y=y,worldBank=prior and prior.worldBank,
        pendingScope=pendingMovement==true or nil,fromSource=pendingMovement and oldSource or nil,
        pinOwner=pinOwner,pinEpoch=pinEpoch,pinReader=pinReader,pinHas=pinHas,pinNative=pinNative,pinEpochReader=pinEpochReader,
        oldRetarget=prior and (prior.retarget or prior.oldRetarget),
        oldCompletionGap=prior and (prior.completionGap or prior.oldCompletionGap),
        movementFront=new>0 and (prior and prior.movementFront==true or not prior and p.movementHold==true) or nil,
        -- Returning from a distinct pending owner to the original held
        -- quest is positive native ownership, not a no-owner clear.
        -- Only inherit a genuinely admitted ordinary movement front;
        -- its original exact marker/body are re-proved below.
        movementReturn=prior and prior.movementFront==true and new==r.quest
            and (prior.quest~=r.quest or prior.movementReturn==true) or nil,
        closedWorld=prior and prior.closedWorld or ink.privateClosedDifferentChart(r,p)}
    ink.switchFront=s
    if ink.switchFrontCurrent(s,true) then return true end
    -- A genuine native selection may be delivered by one of the
    -- original world's readbacks. Never publish the now stale outer
    -- owner. One bounded latest positive movement receipt may retain
    -- the SAME original physical buffer and current ground proof.
    local latest=s.movementFront and ink.recheckMovementSuccessor(s)
    if latest then return true,latest end
    ink.switchFront=nil
    return false,nil,movementPrior==true
end
function watchedSwitch.ink.captureRetargetFront(quest,source,onlyCompletionGap)
    local ink=watchedSwitch.ink
    local prior=ink.switchFront
    local r,p=prior and prior.r or ink.presentation,prior and prior.p or ink.committed
    local t=p and p.atomicInk
    if not (r and t and r.quest==quest and p.snapshot and p.snapshot.path==r.path
        and t.source==source and not (scopeTurnIn or scopeGuide or scopeWaypoint)
        and t.markerReceipt and ink.questSource(source)
        and r.path.current71542Graph==true and not r.path.caveLayered) then return false end
    local marker,m,x,y=ink.markerCurrent(t,p.snapshot.selected,true,true,true)
    local completionGap=marker=="complete-gap"
    if not (completionGap or not onlyCompletionGap and marker=="changed" and m==r.map and frac(x,y)) then return false end
    local s={r=r,p=p,from=scopeQuest,quest=quest,source=source,x=x,y=y,retarget=true,
        completionGap=completionGap or prior and (prior.completionGap or prior.oldCompletionGap),
        worldBank=prior and prior.worldBank,
        closedWorld=prior and prior.closedWorld or ink.privateClosedDifferentChart(r,p)}
    ink.switchFront=s
    if ink.switchFrontCurrent(s,true) then return true end
    ink.switchFront=nil
    return false
end
-- A native selection can supersede the intermediate draft before its
-- scope callback is serviced. Keep the original physical buffer and bind
-- only the newest positively identified native quest for presentation.
-- A second positive native placement supersedes the pending pin's
-- epoch, but not the original quest pixels. This branch is only a
-- display buffer; normal Walking native event retirement still owns
-- all new solver, marker and arrival authority.
function watchedSwitch.ink.rebindPendingNativeSwitch(s)
    local ink=watchedSwitch.ink
    if not (s and s.pinOwner and ink.switchFront==s and scopeWaypoint
        and scopeQuest==-1 and selectionSource=="waypoint") then return false end
    local q,kind=call(s.r.nav)
    if q~=-1 or kind~="waypoint" then return false end
    local point,owner,epoch,get,has,native,readers=ink.nativeSwitchPoint(s.r)
    if not point or epoch==s.pinEpoch then return false end
    local current={r=s.r,p=s.p,from=scopeQuest,quest=-1,source="waypoint",
        x=point.x,y=point.y,pinOwner=owner,pinEpoch=epoch,pinReader=get,pinHas=has,
        pinNative=native,pinEpochReader=readers,worldBank=s.worldBank,closedWorld=s.closedWorld,
        oldRetarget=s.oldRetarget,oldCompletionGap=s.oldCompletionGap}
    ink.switchFront=current
    if ink.switchFrontCurrent(current) then
        if refreshing then
            -- Abort only the superseded draft. Keep its rollback authority
            -- until the outer native callback returns; no old authority.
            if ink.plan then ink.plan.ownerConflict=true end
            if AT.routeInkPair then AT.routeInkPair.ownerConflict=true end
            ink.pinSwitchWake=current
            call(AT.CancelQuestWalking)
            return true
        end
        call(AT.CancelQuestWalking)
        painted,currentPath,cursor,projected,currentProjectionMap=nil,nil,nil,nil,nil
        arrival,trimSegment,trimFraction,lastWalkAt,lastWalkMap=nil,nil,nil,nil,nil
        metadata,worldRetread,travelDetail,measure,mapRoute,distanceSource=nil,nil,nil,nil,nil,nil
        autoPaintPending,taskArrivalAt,projectionWaitAt=nil,nil,nil
        watchedSwitch.frozenInk=true;routeStatus="loading"
        if meter then call(meter.Hide,meter) end
        return true
    end
    ink.switchFront=s
    return false
end
function watchedSwitch.ink.advanceSwitchOwner(s,clearedPin,noMovementRetry)
    local ink=watchedSwitch.ink
    local r,p=s.r,s.p
    local t=p and p.atomicInk
    local read,q,source=pcall(r.nav)
    if not clearedPin and read and finite(q) and q==-1 and ordinary(source) and source=="waypoint"
        and (s.quest~=-1 or s.source~="waypoint") and t and ink.switchFront==s then
        local point,owner,epoch,get,has,native,readers=ink.nativeSwitchPoint(r)
        if not point then return false end
        local current={r=r,p=p,from=scopeQuest,fromSource=selectionSource,pendingScope=true,quest=-1,source=source,
            x=point.x,y=point.y,pinOwner=owner,pinEpoch=epoch,pinReader=get,pinHas=has,
            pinNative=native,pinEpochReader=readers,worldBank=s.worldBank,closedWorld=s.closedWorld,
            oldRetarget=s.retarget or s.oldRetarget,oldCompletionGap=s.completionGap or s.oldCompletionGap}
        ink.switchFront=current
        if ink.switchFrontCurrent(current) then return true end
        ink.switchFront=s
        return false
    end
    if not (read and finite(q) and q>0 and ordinary(source) and (q~=s.quest or source~=s.source) and ink.questSource(source)
        and source~="turn-in" and source~="nearby-turn-in" and call(AT.IsQuestTurnInNavigation,q)==false
        and t and C_QuestLog==t.log and ink.switchFront==s
        and (not clearedPin or q==clearedPin.quest and (source=="selected"
            or source=="nearby" and q==r.quest and s.oldCompletionGap==true))) then return false end
    -- A cleared native pin may first expose the original completed
    -- quest, then a latest positively selected quest before refresh has
    -- reconciled scope. Rebind the SAME cleared epoch/readers; its stock
    -- and native owner are independently re-proved for the new quest.
    if not clearedPin and scopeWaypoint and s.pinClearQuest and s.oldCompletionGap and source=="selected" then
        local prior=s.pinClearQuest
        clearedPin={quest=q,source=source,epoch=prior.epoch,epochReader=prior.epochReader,
            has=prior.has,get=prior.get,stock=prior.stock,selected=prior.selected,tracking=prior.tracking}
    end
    local a,G,X,Y=pcall(t.next,q)
    local b,U,V=pcall(t.scoped,q,r.map)
    local ok,kind,m,x,y=pcall(AT.ClassifyRouteObjectiveMarker,r.map,0,0,a,G,X,Y,b,U,V)
    local originalGap=clearedPin and q==r.quest and s.oldCompletionGap==true and ok and kind=="empty"
        and ink.markerCurrent(t,p.snapshot.selected,true,true,true)=="complete-gap"
    if not (originalGap or ok and kind=="changed" and m==r.map and frac(x,y)) then return false end
    local current={r=r,p=p,from=scopeQuest,fromSource=selectionSource,pendingScope=true,quest=q,source=source,
        x=x,y=y,worldBank=s.worldBank,retarget=q==r.quest and (originalGap or s.retarget or s.oldRetarget),
        completionGap=originalGap==true,
        oldRetarget=s.retarget or s.oldRetarget,oldCompletionGap=s.completionGap or s.oldCompletionGap,
        movementFront=not clearedPin and s.movementFront==true or nil,
        movementReturn=not clearedPin and s.movementFront==true and q==r.quest
            and (s.quest~=r.quest or s.movementReturn==true) or nil,
        closedWorld=s.closedWorld,pinClearQuest=clearedPin}
    ink.switchFront=current
    if ink.switchFrontCurrent(current) then return true end
    if current.movementFront and not noMovementRetry then
        local latest=ink.recheckMovementSuccessor(current)
        if latest then return true,latest end
    end
    ink.switchFront=s
    return false
end
-- No stale cached owner or recursive retry. Only a newly and positively
-- observed held quest can supersede an in-flight ordinary movement
-- receipt. The complete current signed old ground/marker and actual
-- both-surface proof is repeated by switchFrontCurrent before retention.
function watchedSwitch.ink.recheckMovementSuccessor(prior)
    local ink=watchedSwitch.ink
    local r,p=prior and prior.r,prior and prior.p
    local s=ink.switchFront
    if not (prior and prior.movementFront==true and not prior.pinOwner and s and s.movementFront==true
        and not s.pinOwner and r and p and p.movementHold==true and s.r==r and s.p==p
        and ink.presentation==r and ink.committed==p and ink.livePath==r.path) then return end
    local ok,q,source=pcall(r.nav)
    if not (ok and finite(q) and q>0 and ordinary(source) and ink.questSource(source)
        and source~="turn-in" and source~="nearby-turn-in") then return end
    if s~=prior then
        if q==s.quest and source==s.source and ink.switchFrontCurrent(s)==true then return s end
        return
    end
    if q==s.quest and source==s.source then return end
    if ink.advanceSwitchOwner(s,nil,true)==true then
        local current=ink.switchFront
        if current and current~=s and current.movementFront==true and current.r==r and current.p==p
            and current.quest==q and current.source==source then return current end
    end
end
function watchedSwitch.ink.rebindPendingPinClearToQuest(s)
    local ink=watchedSwitch.ink
    local r,p=s and s.r,s and s.p
    local t=p and p.atomicInk
    if not (not refreshing and s and s.pinOwner and r and finite(r.quest) and r.quest>0 and ink.switchFront==s
        and scopeWaypoint and scopeQuest==-1 and selectionSource=="waypoint" and t
        and r.maps==C_Map and s.pinHas==r.maps.HasUserWaypoint and s.pinReader==r.maps.GetUserWaypoint
        and s.pinEpochReader==AT.GetSignedOverviewPinEpoch and t.stock==C_SuperTrack) then return false end
    local owner,epoch=call(s.pinEpochReader)
    local q,source=call(r.nav)
    local stock=t.stock
    if not (ordinary(owner) and owner==nil and finite(epoch) and epoch==s.pinEpoch+1 and finite(q) and q>0
        and ordinary(source) and (source=="selected" or source=="nearby" and q==r.quest and s.oldCompletionGap==true)
        and ordinary(stock) and type(stock)=="table"
        and ordinary(stock.GetSuperTrackedQuestID) and type(stock.GetSuperTrackedQuestID)=="function"
        and ordinary(stock.IsSuperTrackingQuest) and type(stock.IsSuperTrackingQuest)=="function") then return false end
    local proof={quest=q,source=source,epoch=epoch,epochReader=s.pinEpochReader,has=s.pinHas,get=s.pinReader,
        stock=stock,selected=stock.GetSuperTrackedQuestID,tracking=stock.IsSuperTrackingQuest}
    if not ink.advanceSwitchOwner(s,proof) then return false end
    -- The normal scope reconciliation still owns the new planner. Only
    -- cancel the cleared pin's job and retire its local metric authority.
    call(AT.CancelQuestWalking)
    painted,currentPath,cursor,projected,currentProjectionMap=nil,nil,nil,nil,nil
    arrival,trimSegment,trimFraction,lastWalkAt,lastWalkMap=nil,nil,nil,nil,nil
    metadata,worldRetread,travelDetail,measure,mapRoute,distanceSource=nil,nil,nil,nil,nil,nil
    autoPaintPending,taskArrivalAt,projectionWaitAt=nil,nil,nil
    watchedSwitch.frozenInk=true;routeStatus="loading"
    if meter then call(meter.Hide,meter) end
    return true
end
-- A native getter callback may synchronously bind a newer pin while
-- the old switch predicate is on the stack. The new receipt still owns
-- the exact same original signed physical buffers, not the stale target.
function watchedSwitch.ink.switchSuccessorCurrent(prior)
    local ink=watchedSwitch.ink
    local s=ink.switchFront
    return s and s~=prior and (s.pinOwner or prior.movementFront==true and s.movementFront==true)
        and s.r==prior.r and s.p==prior.p and ink.switchFrontCurrent(s)==true
end
function watchedSwitch.ink.holdSwitchFront(reason,authority)
    local ink=watchedSwitch.ink
    local s=ink.switchFront
    if not s then return false end
    local transient=reason=="provider-no-path" or reason=="provider-no-data" or reason=="walk-projection-wait"
        or reason=="no-route-snapshot-after-walk" or reason=="no-minimap-projection"
        or reason=="atomic-commit-and-recovery-failed" or reason=="draw-exception"
        or reason=="replacement-before-paint" or reason=="native-objective-changed" and s.retarget
    if not transient or routeStatus=="position_conflict" or routeStatus=="arrival" or routeStatus=="disabled"
        or routeStatus=="not_walking" or routeStatus=="no_quest" or routeStatus=="interior"
        or routeStatus=="unreachable" or routeStatus=="offmesh" then return false end
    if ink.plan and not ink.abort() then return false end
    if not ink.switchFrontCurrent(s) and not ink.switchSuccessorCurrent(s) and not ink.advanceSwitchOwner(s) then return false end
    painted,mapRoute,travelDetail,distanceSource=nil,nil,nil,nil
    local current=ink.switchFront
    if current and current.completionGap and current.awaitingMarker then
        metadata,measure=nil,nil
        if meter then call(meter.Hide,meter) end
    end
    watchedSwitch.frozenInk=true;routeStatus="loading"
    return true
end

function watchedSwitch.ink.holdPresentation(reason,authority)
    local ink=watchedSwitch.ink
    local transient=reason=="provider-no-path" or reason=="provider-no-data" or reason=="walk-projection-wait"
        or reason=="no-route-snapshot-after-walk" or reason=="no-minimap-projection"
        or reason=="published-route-receipt-failed" or reason=="atomic-commit-and-recovery-failed"
        or reason=="draw-exception" or reason=="objective-credit-marker-gap"
    if not transient or authority~="unproved" and authority~="native or source failure" then return false end
    if routeStatus=="position_conflict" or routeStatus=="no_quest" or routeStatus=="disabled"
        or routeStatus=="arrival" or routeStatus=="not_walking" or routeStatus=="interior" then return false end
    local r=ink.presentation
    local current=ink.presentationCurrent(r)
    if not current and r and r.nearbyGapHeld then
        call(ink.restorePrivateMiniFront,r)
        current=ink.presentationCurrent(r)
    end
    if not current then
        local credit=reason=="objective-credit-marker-gap"
        local privateLocal=credit and r and r.nearbyGapHeld
            and call(ink.privateLocalBodies,r.frame,r.bank,r.bank.used,true)==true
        local logical=credit and r and (call(AT.RequiresWorldRouteReplacement,r.quest)==true or privateLocal)
        if not ((reason=="provider-no-data" or credit) and ink.presentationCurrent(r,true,logical)) then return false end
        r.blankChartHeld=true
    else r.blankChartHeld=nil end
    if ink.plan and not ink.abort() then return false end
    -- The previous native strokes remain intact; never publish this old
    -- snapshot as the current walking result or display its old distance.
    painted=r.paint
    mapRoute,travelDetail,distanceSource=nil,nil,nil
    watchedSwitch.frozenInk=true;ink.presentationHeld=true
    routeStatus="loading"
    local represented=r.nearbyGapHeld and call(AT.RepresentParkedQuestWorldInk,r.quest,r.path)==true
    if represented then r.privateWorldClose=nil end
    if r.nearbyGapHeld and not represented then
        local witness,host=call(AT.GetParkedQuestWorldReprojectReceipt,r.quest,r.path)
        local snap=r.paint and r.paint.snapshot
        if witness and snap and snap.path==r.path and not AT.routeInkPair and ink.presentationCurrent(r) then
            -- A native chart change inside the hidden old world draft
            -- may retire that incompatible world before scope capture.
            -- Retain only the real native close receipt of this exact
            -- private presentation until a current world publication.
            local parked,bank,closedWorld=call(AT.HasParkedRouteSwitchWorldBank,snap,r.quest)
            if parked==true and bank and closedWorld==WorldMapFrame then
                r.privateWorldClose={map=closedWorld,path=r.path,paint=r.paint}
            end
            local ticket=ink.preparePair(r.path,lines,lines.used)
            ticket.privateWorldWitness,ticket.privateWorldHost=witness,host
            local ready,visible=ticket.ready,ticket.frontVisible
            ticket.ready=function()return call(witness)==true and ready() and call(witness)==true end
            ticket.frontVisible=function()return call(witness)==true and visible() and call(witness)==true end
            local visual={quest=r.quest,path=r.path,selected=snap.selected,segment=snap.segment,fraction=snap.fraction,
                privateWorldWitness=witness,metricWitness=witness}
            call(AT.RenderWorldQuestRoute,"routed",r.quest,visual)
            ink.settlePair()
            if ticket.published and not ticket.revoked then r.privateWorldClose=nil end
        end
    end
    if r.nearbyGapHeld then call(ink.reprojectPrivateMinimap,r) end
    return true
end
-- WorldMap callbacks can run between ordinary movement polls. The
-- wider preference carries no saved player pose or inferred chart:
-- independently read the current body/UV, bound it to the exact signed
-- same-route corridor, and re-prove native owner/marker/ground. This
-- permits only retention/parking of old physical art, not new guidance.
function watchedSwitch.ink.movementPresentationCurrent(quest,path)
    local ink=watchedSwitch.ink
    local p,r=ink.committed,ink.presentation
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local data=p and p.minimapData
    if not (p and p.movementHold and p==painted and r and r.paint==p and r.path==path and r.quest==quest
        and snap and snap.path==path and snap.quest==quest and t and data and finite(data.w) and data.w>0
        and finite(data.h) and data.h>0 and t.maps==C_Map and call(t.best,"player")==r.map
        and t.position==t.maps.GetPlayerMapPosition and ink.presentation==r and lines==r.bank) then return false end
    local ok,pos=pcall(t.position,r.map,"player")
    local u,v
    if ok and ordinary(pos) and pos then u,v=call(pos.GetXY,pos) end
    if not frac(u,v) then return false end
    local center=p.minimapSegment or snap.segment
    local points=path.waypoints
    if not (ordinary(points) and type(points)=="table" and finite(center) and center>=1) then return false end
    local fit
    for i=math.max(1,center-32),math.min(#points-1,center+48) do
        local a,b=points[i],points[i+1]
        if a.map==r.map and b.map==r.map and frac(a.x,a.y) and frac(b.x,b.y) then
            local X,Y=(u-a.x)*data.w,(v-a.y)*data.h
            local dx,dy=(b.x-a.x)*data.w,(b.y-a.y)*data.h
            local n=dx*dx+dy*dy
            if n>0 then
                local f=math.max(0,math.min(1,(X*dx+Y*dy)/n))
                if (X-f*dx)^2+(Y-f*dy)^2<=50^2+.000001 then fit=true;break end
            end
        end
    end
    return fit==true and ink.detourCurrent(p,{quest=quest,path=path,selected=snap.selected,
        rawPlayerChart=r.map,origin={map=r.map,x=u,y=v}},quest,true,true)
        and call(ink.privateLocalBodies,frame,lines,lines.used,false)==true
        and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true
        and ink.presentation==r and ink.committed==p and lines==r.bank
end
function AT.ShouldParkStitchedMovementFront(quest,path)
    local ink=watchedSwitch.ink
    local p,r=ink.committed,ink.presentation
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local data=p and p.minimapData
    if not (p and not p.movementHold and routeStatus=="routed" and t and r and r.paint==p and snap and snap.path==path and snap.quest==quest
        and r.path==path and r.quest==quest and r.bank==lines and ink.livePath==path
        and scopeQuest==quest and (t.source=="selected" or t.source=="nearby")
        and not (scopeWaypoint or scopeTurnIn or scopeGuide or ink.plan or ink.retiring or ink.switchFront)
        and not AT.routeInkPair and data and finite(data.w) and data.w>0 and finite(data.h) and data.h>0
        and frame==r.frame and r.host==Minimap and ink.pairVisible(frame)) then return false end
    local pos=call(t.position,r.map,"player")
    local u,v;if ordinary(pos) and pos then u,v=call(pos.GetXY,pos) end
    local points,center=path.waypoints,p.minimapSegment or snap.segment
    if not (frac(u,v) and ordinary(points) and type(points)=="table" and finite(center) and center>=1) then return false end
    local best
    for i=math.max(1,center-32),math.min(#points-1,center+48) do
        local a,b=points[i],points[i+1]
        if a.map==r.map and b.map==r.map and frac(a.x,a.y) and frac(b.x,b.y) then
            local X,Y=(u-a.x)*data.w,(v-a.y)*data.h
            local dx,dy=(b.x-a.x)*data.w,(b.y-a.y)*data.h
            local n=dx*dx+dy*dy
            if n>0 then
                local f=math.max(0,math.min(1,(X*dx+Y*dy)/n))
                local d=(X-f*dx)^2+(Y-f*dy)^2
                if not best or d<best then best=d end
            end
        end
    end
    -- The tolerance is solely floating-point coordinate roundoff, not
    -- another movement threshold. The actual body is already off-line.
    return finite(best) and best>0.000001 and best<=50^2+.000001
        and ink.detourCurrent(p,{quest=quest,path=path,selected=snap.selected,
            rawPlayerChart=r.map,origin={map=r.map,x=u,y=v}},quest,true,true)
        and call(ink.privateLocalBodies,frame,lines,lines.used,false)==true
        and call(ink.visibleBodies,lines,lines.used,ink.pairVisible)==true
        and ink.presentation==r and ink.committed==p and lines==r.bank
end

function AT.ShouldKeepParkedQuestWorldInk(quest,path)
    local ink=watchedSwitch.ink
    local movement=ink.movementWorldWitness
    if movement and call(movement,quest,path)==true and ink.movementWorldWitness==movement then return true end
    if ink.movementPresentationCurrent(quest,path)==true then return true end
    local switch=ink.switchFront
    if switch and switch.r.quest==quest and switch.r.path==path then
        return ink.switchFrontCurrent(switch)==true and switch.worldParked==true
    end
    local r=ink.presentation
    return r and r.nearbyGapHeld==true and ink.presentationHeld==true and r.quest==quest and r.path==path
        and ink.presentationCurrent(r)==true or false
end
function AT.ShouldKeepQuestWorldInk(quest,path,nativeChartGap)
    local ink=watchedSwitch.ink
    local movement=ink.movementWorldWitness
    if movement and call(movement,quest,path)==true and ink.movementWorldWitness==movement then return true end
    if ink.movementPresentationCurrent(quest,path)==true then
        local p=ink.committed
        if p and call(AT.HasCommittedWorldPaint,p.snapshot,quest,nil,true)==true
            and ink.movementPresentationCurrent(quest,path)==true then return true end
    end
    local r=ink.presentation
    local switch=ink.switchFront
    if switch and switch.r.quest==quest and switch.r.path==path then
        return ink.switchFrontCurrent(switch)==true and switch.worldVisible==true
    end
    local logical=nativeChartGap==true and call(AT.RequiresWorldRouteReplacement,quest)==true
    if not (r and r.quest==quest and r.path==path and (ink.presentationHeld or watchedSwitch.frozenInk
        or AT.routeInkPair and not AT.routeInkPair.revoked and not AT.routeInkPair.published
        or logical)) then return false end
    return ink.presentationCurrent(r,r.blankChartHeld==true or logical,logical)
end

-- Do not independently promote the world while its previous minimap
-- partner is hidden/fading. Require a positive same-goal ordinary solve
-- and the currently owned visible map scope, not a stale pin/other chart.
function watchedSwitch.ink.holdHiddenPair(oldPaint,d,quest,old,oldSource,origin)
    local previous=oldPaint and oldPaint.snapshot
    local goal=previous and previous.selected
    if previous and goal and d.selected and old==quest and oldSource==origin
        and oldPaint.map==d.origin.map and previous.quest==quest
        and goal.map==d.selected.map and goal.x==d.selected.x and goal.y==d.selected.y
        and frame and lines and (lines.used or 0)>0 and watchedSwitch.ink.livePath==previous.path
        and (call(frame.IsVisible,frame)~=true or not watchedSwitch.ink.pairVisible(frame))
        and call(AT.RequiresWorldRouteReplacement,quest)==true then
        local ink=watchedSwitch.ink
        local host,parent,bank=frame,Minimap,lines
        local function ownVisibleParent()
            return host==frame and parent==Minimap and bank==lines and ink.livePath==previous.path
                and host.nqtHost==parent and not dunemaulDisplayMuted and watchedSwitch.miniReady()
                and (not host.IsForbidden or ink.receipt(host.IsForbidden,host,false))
                and (not host.CanBeAccessedInContext or ink.receipt(host.CanBeAccessedInContext,host,true))
                and ink.receipt(host.IsProtected,host,false) and ink.receipt(host.GetParent,host,parent)
                and ink.receipt(parent.IsVisible,parent,true) and ink.pairVisible(parent)
        end
        -- Restore our own known private frame only. Never Show/SetAlpha the
        -- native Minimap or an ancestor, and never undo intentional mute.
        if ownVisibleParent() then
            local alpha,shown=call(host.GetAlpha,host),call(host.IsShown,host)
            if finite(alpha) and alpha==0 and ownVisibleParent() then call(host.SetAlpha,host,1) end
            if not AT.RoutePhysicalPending and ordinary(shown) and shown==false and ownVisibleParent() then call(host.Show,host) end
            if ownVisibleParent() and call(host.IsVisible,host)==true and ink.pairVisible(host) then return false end
        end
        routeStatus="loading";watchedSwitch.frozenInk=true
        return true
    end
end

-- Ordinary cross-owner physical front. The captured bank is not the
-- legacy renderer's current frame after this function succeeds.
function watchedSwitch.ink.physicalMiniDescriptor(art,pool)
    if not (art and pool and (pool.used or 0)>0 and Minimap
        and watchedSwitch.ink.receipt(art.GetParent,art,Minimap)) then return end
    local desc={layer=art,host=Minimap,anchorHost=art,strokes={},extra={}}
    local expected={}
    local prior,run=nil,0
    for i=1,pool.used do
        local r=pool[i];local g=r and r.autoTrackGlow
        if not (r and g and finite(r.nqtX) and finite(r.nqtY) and finite(r.nqtEndX)
            and finite(r.nqtEndY) and r.nqtShown) then return end
        if not prior or math.abs(prior.u-r.nqtX)>.001 or math.abs(prior.v-r.nqtY)>.001 then run=run+1 end
        local width=call(r.GetThickness,r)
        if not finite(width) or math.abs(width-1.65)>.0001 then return end
        local p={region=r,anchor="CENTER",anchorHost=art,x=r.nqtX,y=r.nqtY,
            u=r.nqtEndX,v=r.nqtEndY,width=width,run=run}
        desc.strokes[#desc.strokes+1]=p;prior=p
        local e={shown=g.nqtShown==true,x=g.nqtX,y=g.nqtY,u=g.nqtEndX,v=g.nqtEndY}
        desc.extra[#desc.extra+1]=g;expected[g]=e
    end
    desc.extraCurrent=function(_,g,visible)
        local e=expected[g]
        if not e or not watchedSwitch.ink.receipt(g.GetParent,g,art)
            or not watchedSwitch.ink.receipt(g.IsShown,g,e.shown) then return false end
        if not e.shown then return true end
        return (not visible or call(g.IsVisible,g)==true)
            and pcall(watchedSwitch.ink.endpoint,g,g.GetStartPoint,"CENTER",art,e.x,e.y)
            and pcall(watchedSwitch.ink.endpoint,g,g.GetEndPoint,"CENTER",art,e.u,e.v)
    end
    local host=Minimap
    local function layout()
        return host==Minimap and watchedSwitch.ink.receipt(art.GetParent,art,host)
            and call(host.IsVisible,host)==true and watchedSwitch.ink.pairVisible(host)
    end
    desc.layout,desc.retainedLayout=layout,layout
    return desc
end
function watchedSwitch.ink.detachOrdinaryFront(old,oldSource,new,source,p,cleared)
    local ink=watchedSwitch.ink
    local r=ink.presentation
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local path=snap and snap.path
    local goal=snap and snap.selected
    local data=p and p.minimapData
    local layered=not cleared and t and path and path.caveLayered==true and type(t.layeredNearbyGap)=="function"
        and t.settings.autoRouteRecalculate==true and (oldSource=="selected" or oldSource=="nearby")
        and (source=="selected" or source=="nearby") and p==painted and t.frame==frame
    -- Outdoor submaps can update the committed sample before presentation catches up.
    -- Read the actual bank and revalidate both coordinate systems below.
    local child=not cleared and not layered and t and data and path and path.current71542Graph
        and p==painted and t.frame==frame and currentPath==path and finite(data.rawPlayerChart)
        and data.rawPlayerChart~=p.map and ink.outdoorChild(data)
    if layered or child then
        r={paint=p,bank=lines,host=t.host,frame=frame,map=p.map,maps=t.maps,nav=t.nav,character=t.character,settings=t.settings}
    end
    if cleared and old==-1 and oldSource=="waypoint" and scopeWaypoint and t and t.paintPin
        and source=="selected" and frame and p==painted and t.frame==frame and currentPath==path then
        r={paint=p,bank=lines,host=t.host,frame=frame,map=p.map,maps=t.maps,nav=t.nav,character=t.character,settings=t.settings}
    elseif cleared then return false end
    if AT.RoutePhysicalPending or not AT.NewRoutePhysicalFront or not (r and p and t and snap and path and goal and data
        and p==ink.committed and r.paint==p and r.bank==lines and ink.livePath==path
        and old==snap.quest and old~=new and finite(new) and new>0
        and t.source==oldSource and ink.questSource(source)
        and source~="turn-in" and source~="nearby-turn-in" and not (scopeGuide or scopeTurnIn or scopeWaypoint and not cleared)
        and (layered or path.current71542Graph==true and not path.caveLayered and path.roadAware==false)
        and not (path.signedAlternative or path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.nearbyApproach or path.freewindApproach or path.gromgolApproach)
        and not AT.routeInkPair and not ink.plan and not ink.retiring
        and finite(data.w) and data.w>0 and finite(data.h) and data.h>0
        and frame==r.frame and call(frame.IsVisible,frame)==true) then return false end
    local oldArt,oldPool=frame,lines
    local oldReceipt,transitionPin
    local oldPoints,oldCosts,oldYards=path.waypoints,path.cumulativeYards,path.yards
    local function successor()
        local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
        local ok,raw=pcall(t.get)
        local q,kind=call(t.nav)
        local m,u,v=call(t.next,new)
        local x,y=call(t.scoped,new,r.map)
        return ordinary(owner) and owner==nil and epoch==cleared.epoch and t.has==C_Map.HasUserWaypoint
            and t.get==C_Map.GetUserWaypoint and ok and ordinary(raw) and raw==nil and call(t.has)==false
            and call(AT.HasPriorityWaypoint)==false and t.nav==AT.GetWalkingNavigationID and q==new and kind=="selected"
            and t.stock==C_SuperTrack and call(t.stock.IsSuperTrackingQuest)==true and call(t.stock.GetSuperTrackedQuestID)==new
            and t.held==t.log.IsOnQuest and call(t.held,new)==true and call(t.log.IsComplete,new)==false
            and call(t.log.ReadyForTurnIn,new)==false and call(t.log.IsFailed,new)==false
            and call(t.log.IsQuestDisabledForSession,new)==false and call(AT.IsQuestTurnInNavigation,new)==false
            and t.next==t.log.GetNextWaypoint and t.scoped==t.log.GetNextWaypointForMap and m==r.map
            and frac(u,v) and u==x and v==y and u==cleared.x and v==cleared.y
    end
    local function oldSigned(from)
        if cleared then
            local pin=t.paintPin
            local placement=pin.placement
            local api=call(t.provider,from,false)
            return api and t.provider==AT.GetBundledWalkingAPI and call(api.NavVersion)==t.paintNav
                and t.paintNav==path.navVersion and t.paintPoints==path.waypoints and t.paintCosts==path.cumulativeYards
                and t.paintYards==path.yards and pin.owner==AT.char and pin.maps==t.maps and pin.epoch==t.epoch
                and pin.has==t.has and pin.get==t.get and placement and placement.map==goal.map and goal.map==r.map
                and placement.x==goal.x and placement.y==goal.y and t.epoch+1==cleared.epoch
        end
        if call(AT.CheckPersistentDryDisplayInk,path,old,from,goal,t.displayLease)==true then
            local saved=call(t.displayLease,path,old,from,goal)
            if not saved then return false end
            oldReceipt=oldReceipt or saved
            return oldReceipt==saved
        end
        if not oldReceipt then return false end
        local ok,pin,owner,epoch,get,has,native,reader=pcall(ink.nativeSwitchPoint,r)
        if ok and ordinary(pin) and pin and ordinary(owner) and owner and finite(epoch) then
            local switch={quest=-1,source="waypoint",pinOwner=owner,pinEpoch=epoch,pinReader=get,pinHas=has,
                pinNative=native,pinEpochReader=reader,x=pin.x,y=pin.y}
            local saved=call(t.displayLease,path,old,from,goal,nil,switch)
            if saved~=oldReceipt then return false end
            transitionPin=switch
        elseif transitionPin then
            local now,revision=call(AT.GetSignedOverviewPinEpoch)
            local q,source=call(AT.GetWalkingNavigationID)
            local m,x,y=call(C_QuestLog.GetNextWaypoint,q)
            local u,v=call(C_QuestLog.GetNextWaypointForMap,q,r.map)
            if not (now==nil and finite(revision) and revision==transitionPin.pinEpoch+1
                and call(C_Map.HasUserWaypoint)==false and call(C_Map.GetUserWaypoint)==nil
                and call(AT.HasPriorityWaypoint)==false and finite(q) and q>0 and source=="selected"
                and call(C_SuperTrack.IsSuperTrackingQuest)==true and call(C_SuperTrack.GetSuperTrackedQuestID)==q
                and call(C_QuestLog.IsOnQuest,q)==true and call(C_QuestLog.IsComplete,q)==false
                and call(C_QuestLog.ReadyForTurnIn,q)==false and finite(m) and m==r.map and frac(x,y) and u==x and v==y
                and transitionPin.pinHas==C_Map.HasUserWaypoint and transitionPin.pinReader==C_Map.GetUserWaypoint
                and transitionPin.pinEpochReader==AT.GetSignedOverviewPinEpoch) then return false end
        else return false end
        local api=call(AT.GetBundledWalkingAPI,from,false)
        return api and api==oldReceipt.api and call(api.NavVersion)==oldReceipt.nav
            and oldReceipt.path==path and oldReceipt.quest==old and oldReceipt.map==from.map
            and path.navVersion==oldReceipt.nav and AT.NQTDB==t.atlas
            and path.waypoints==oldPoints and path.cumulativeYards==oldCosts and path.yards==oldYards
    end
    local function compatible()
        if layered then
            return AT.db==t.settings and t.settings.enabled~=false and t.settings.showQuestRoute~=false
                and Minimap==t.host and call(oldArt.GetParent,oldArt)==t.host and call(t.best,"player")==r.map
                and t.reader==AT.GetCaveWorldReaders and t.atlas==AT.NQTDB and call(AT.GetWalkingTravelSuspension)==nil
                and call(UnitOnTaxi,"player")==false and call(IsInInstance)==false and call(IsIndoors)==false
                and call(IsFlying)==false and call(IsSwimming)==false and call(IsFalling)==false
                and call(UnitInVehicle,"player")==false and call(UnitIsDeadOrGhost,"player")==false
                and call(t.log.IsComplete,old)==false and call(t.log.ReadyForTurnIn,old)==false
                and call(t.log.IsFailed,old)==false and call(t.log.IsQuestDisabledForSession,old)==false
                and call(t.layeredNearbyGap,false,nil,nil,"handoff",true)~=nil
        end
        local raw=call(t.best,"player")
        if not (AT.char==t.character and AT.db==t.settings and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
            and Minimap==r.host and C_Map==t.maps and C_QuestLog==t.log and UnitPosition==t.body
            and t.best==t.maps.GetBestMapForUnit and t.position==t.maps.GetPlayerMapPosition
            and t.forward==t.maps.GetWorldPosFromMapPos and t.inverse==t.maps.GetMapPosFromWorldPos
            and t.detourGround==AT.IsRecoveredWaypointOriginGround and t.detourLayer==AT.GetNQTCaveLayerConnectivityReader
            and t.atlas==AT.NQTDB and routeFaction()==t.side and call(UnitGUID,"player")==t.guid
            and finite(raw) and (raw==r.map or not cleared and call(AT.GetOutdoorMicroRouteParent,raw)==r.map)
            and (cleared and successor() or not cleared and call(t.log.IsOnQuest,old)==true
            and call(t.log.ReadyForTurnIn,old)==false and call(t.log.IsComplete,old)==false
            and call(t.log.IsFailed,old)==false and call(t.log.IsQuestDisabledForSession,old)==false
            and (call(AT.HasPriorityWaypoint)==false or call(ink.nativeSwitchPoint,r)~=nil)
            and call(AT.IsQuestTurnInNavigation,old)==false and ink.markerCurrent(t,goal,false)=="current")
            and call(AT.GetWalkingTravelSuspension)==nil and call(UnitOnTaxi,"player")==false
            and call(IsInInstance)==false and call(IsIndoors)==false and call(IsFlying)==false
            and call(IsSwimming)==false and call(IsFalling)==false and call(UnitInVehicle,"player")==false
            and call(UnitIsDeadOrGhost,"player")==false) then return false end
        local pos=call(t.position,r.map,"player")
        local u,v;if ordinary(pos) and pos then u,v=call(pos.GetXY,pos) end
        local ok,x,y,z,w=pcall(t.body,"player")
        if not (frac(u,v) and ok and finite(x) and finite(y) and finite(z) and z~=0 and w==t.world) then return false end
        local world,point=call(t.forward,r.map,call(CreateVector2D,u,v))
        local X,Y;if ordinary(point) and point then X,Y=call(point.GetXY,point) end
        local backMap,back=call(t.inverse,w,call(CreateVector2D,x,y),r.map)
        local A,B;if ordinary(back) and back then A,B=call(back.GetXY,back) end
        local from={map=r.map,x=u,y=v}
        if not (world==w and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=1
            and backMap==r.map and frac(A,B) and math.abs(A-u)<=1e-6 and math.abs(B-v)<=1e-6
            and call(t.detourGround,from,w,x,y,z)==true
            and call(t.detourGround,t.movementBodyOrigin or data.origin,w,t.x,t.y,t.z)==true
            and (raw==r.map or ink.outdoorChild({rawPlayerChart=raw,origin=from})) and oldSigned(from)) then return false end
        local D=t.terrain
        local layer=call(t.detourLayer,w)
        if not (D and type(layer)=="function" and D.navigationBuild==71542 and D.cells==67
            and rawequal(t.atlas.Current71542Worlds[w],D)) then return false end
        local cell=(1600/3)/D.cells
        local a=call(layer,math.floor(t.x/cell-D.tx*D.cells),math.floor(t.y/cell-D.ty*D.cells),0)
        local b=call(layer,math.floor(x/cell-D.tx*D.cells),math.floor(y/cell-D.ty*D.cells),0)
        if not (finite(a) and a>0 and a==b) then return false end
        local best,points,center=nil,path.waypoints,p.minimapSegment or snap.segment
        if not finite(center) then return false end
        for i=math.max(1,center-32),math.min(#points-1,center+48) do
            local j,k=points[i],points[i+1]
            if j.map==r.map and k.map==r.map and frac(j.x,j.y) and frac(k.x,k.y) then
                local px,py=(u-j.x)*data.w,(v-j.y)*data.h
                local dx,dy=(k.x-j.x)*data.w,(k.y-j.y)*data.h
                local n=dx*dx+dy*dy
                if n>0 then
                    local f=math.max(0,math.min(1,(px*dx+py*dy)/n))
                    local d=(px-f*dx)^2+(py-f*dy)^2
                    if not best or d<best then best=d end
                end
            end
        end
        return finite(best) and best<=50^2+.000001 and call(t.best,"player")==raw
            and AT.char==t.character and AT.db==t.settings and Minimap==r.host
    end
    local function incompatible()
        if layered then return not compatible() end
        if AT.char~=t.character or AT.db~=t.settings then return true end
        if ordinary(Minimap) and Minimap and Minimap~=r.host then return true end
        local parent=call(oldArt.GetParent,oldArt)
        if ordinary(parent) and parent and parent~=r.host then return true end
        if not (C_Map==t.maps and C_QuestLog==t.log and UnitPosition==t.body
            and t.best==t.maps.GetBestMapForUnit and t.position==t.maps.GetPlayerMapPosition
            and t.detourGround==AT.IsRecoveredWaypointOriginGround) then return false end
        if call(IsInInstance)==true or call(IsIndoors)==true or call(IsSwimming)==true or call(IsFlying)==true or call(UnitInVehicle,"player")==true
            or call(UnitIsDeadOrGhost,"player")==true then return true end
        local chart=call(t.best,"player")
        if finite(chart) and chart~=r.map and (cleared or call(AT.GetOutdoorMicroRouteParent,chart)~=r.map) then return true end
        if cleared then
            local _,epoch=call(AT.GetSignedOverviewPinEpoch)
            local q,kind=call(AT.GetWalkingNavigationID)
            local m,u,v=call(t.next,new)
            if finite(epoch) and epoch~=cleared.epoch or finite(q) and (q~=new or kind~="selected")
                or finite(m) and frac(u,v) and (m~=r.map or u~=cleared.x or v~=cleared.y) then return true end
        elseif ink.markerCurrent(t,goal,false)=="changed" then return true end
        local pos=call(t.position,r.map,"player")
        local u,v;if ordinary(pos) and pos then u,v=call(pos.GetXY,pos) end
        local ok,x,y,z,w=pcall(t.body,"player")
        if not (finite(chart) and (chart==r.map or not cleared and frac(u,v)
            and ink.outdoorChild({rawPlayerChart=chart,origin={map=r.map,x=u,y=v}})) and frac(u,v) and ok and finite(x) and finite(y) and finite(z) and z~=0 and w==t.world
            and t.forward==t.maps.GetWorldPosFromMapPos and t.inverse==t.maps.GetMapPosFromWorldPos) then return false end
        local world,point=call(t.forward,r.map,call(CreateVector2D,u,v))
        local X,Y;if ordinary(point) and point then X,Y=call(point.GetXY,point) end
        local backMap,back=call(t.inverse,w,call(CreateVector2D,x,y),r.map)
        local A,B;if ordinary(back) and back then A,B=call(back.GetXY,back) end
        if not (world==w and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=1
            and backMap==r.map and frac(A,B) and math.abs(A-u)<=1e-6 and math.abs(B-v)<=1e-6) then return false end
        local ground=call(t.detourGround,{map=r.map,x=u,y=v},w,x,y,z)
        if ground==false then return true end
        if ground~=true then return false end
        local best
        for i=1,#path.waypoints-1 do
            local a,b=path.waypoints[i],path.waypoints[i+1]
            if a.map==r.map and b.map==r.map and frac(a.x,a.y) and frac(b.x,b.y) then
                local px,py=(u-a.x)*data.w,(v-a.y)*data.h
                local dx,dy=(b.x-a.x)*data.w,(b.y-a.y)*data.h
                local n=dx*dx+dy*dy
                if n>0 then
                    local f=math.max(0,math.min(1,(px*dx+py*dy)/n))
                    local d=(px-f*dx)^2+(py-f*dy)^2
                    if not best or d<best then best=d end
                end
            end
        end
        return finite(best) and best>50^2+.000001
    end
    if not compatible() then return false end
    local mini=ink.physicalMiniDescriptor(oldArt,oldPool)
    local world,detach,worldSaved=call(AT.CaptureOrdinaryWorldFront,old,path,layered and true)
    if not (mini and world and type(detach)=="function") then return false end
    local coord=AT.NewRoutePhysicalFront()
    local receipt={mini=mini,world=world,current=compatible,compatible=compatible,priorSigned=compatible}
    if not coord:adopt(receipt,true) then return false end
    local function blocked() return compatible() and "blocked" or false end
    local host=Minimap
    local alternate=ink.ordinaryAlternate
    local newArt,free,count,peak
    if alternate then
        if not alternate.coord:drain() then return blocked() end
        if not (ink.receipt(alternate.art.GetParent,alternate.art,alternate.host)
            and ink.receipt(alternate.art.IsShown,alternate.art,false)
            and call(ink.nativeWriteOwned,alternate.art,alternate.host)==true) then return blocked() end
        for _,r in ipairs(alternate.free) do
            local g=r.autoTrackGlow
            if not (g and call(ink.nativeWriteOwned,r,alternate.art)==true
                and call(ink.nativeWriteOwned,g,alternate.art)==true) then return blocked() end
            call(r.Hide,r);call(g.Hide,g)
            if not (ink.receipt(r.IsShown,r,false) and ink.receipt(g.IsShown,g,false)) then return blocked() end
            r.nqtShown,g.nqtShown=false,false
        end
        if alternate.host~=host then
            if call(InCombatLockdown)~=false or not watchedSwitch.miniReadable(host) then return blocked() end
            if call(ink.nativeWriteOwned,alternate.art,alternate.host)~=true then return blocked() end
            call(alternate.art.SetParent,alternate.art,host)
            if not ink.receipt(alternate.art.GetParent,alternate.art,host) then return blocked() end
            alternate.host=host
        end
        newArt,free,count,peak=alternate.art,alternate.free,alternate.count,alternate.peak
    else
        local reserved=ink.ordinaryAllocation
        if reserved and reserved.host~=host then return blocked() end
        newArt=reserved and reserved.art or call(CreateFrame,"Frame",nil,host)
        if newArt then ink.ordinaryAllocation={host=host,art=newArt} end
        free,count,peak={},0,0
    end
    if not newArt then return blocked() end
    if not ink.receipt(newArt.GetParent,newArt,host) or call(newArt.IsProtected,newArt)~=false then return blocked() end
    call(newArt.Hide,newArt)
    if not ink.receipt(newArt.IsShown,newArt,false) or not ink.receipt(newArt.GetParent,newArt,host) then return blocked() end
    if call(ink.nativeWriteOwned,newArt,host)~=true then return blocked() end
    call(newArt.SetAllPoints,newArt,host)
    local anchor,relative=call(newArt.GetPoint,newArt,1)
    if not ordinary(anchor) or anchor==nil or relative~=host then return blocked() end
    if call(ink.nativeWriteOwned,newArt,host)~=true then return blocked() end
    call(newArt.EnableMouse,newArt,false)
    local level=call(host.GetFrameLevel,host)
    if finite(level) and call(ink.nativeWriteOwned,newArt,host)==true then call(newArt.SetFrameLevel,newArt,level+1) end
    if not compatible() then return false end
    if not detach() then return blocked() end
    ink.ordinaryAllocation=nil
    AT.RoutePhysicalPending={coord=coord,oldMini=oldArt,oldPool=oldPool,oldWorld=worldSaved,
        -- A layered destination can follow a dry front as well as the reverse.
        -- Neither is a publication receipt for the other's solver.
        canStageLayered=not cleared and t.settings.autoRouteRecalculate==true
            and (source=="selected" or source=="nearby") and (oldSource=="selected" or oldSource=="nearby"),
        oldQuest=cleared and new or old,oldPath=path,compatible=compatible,incompatible=incompatible,newArt=newArt,quest=new,
        oldSpare=ink.spare,oldAllocated=ink.allocated,oldPeak=ink.peak,oldHost=host,
        nativePin=function() return call(ink.nativeSwitchPoint,r) end,
        observePin=function()
            if call(AT.HasPriorityWaypoint)~=true then return end
            local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
            if not finite(epoch) or transitionPin and transitionPin.pinEpoch==epoch then return end
            local pos=call(t.position,r.map,"player")
            if not ordinary(pos) or not pos then return end
            local u,v=call(pos.GetXY,pos)
            if frac(u,v) then oldSigned({map=r.map,x=u,y=v}) end
        end}
    ink.ordinaryAlternate=nil
    frame,lines=newArt,{}
    frame.nqtHost=host
    ink.committed,ink.presentation,ink.presentationHeld,ink.livePath,ink.switchFront=nil,nil,nil,nil,nil
    ink.host,ink.ownerPool,ink.spare=frame,lines,free
    ink.allocated,ink.peak,ink.poolDenied=count,peak,nil
    painted,currentPath,mapRoute,travelDetail,distanceSource=nil,nil,nil,nil,nil
    return true
end
function AT.PromoteOrdinaryRoutePhysicalFront(snapshot,world)
    local pending=AT.RoutePhysicalPending
    local p=painted
    local data=p and p.minimapData
    if not (pending and p and data and snapshot==mapRoute and p.snapshot==snapshot
        and snapshot.path==currentPath and snapshot.quest==scopeQuest
        and frame==pending.newArt and pending.compatible()) then return false end
    local mini=watchedSwitch.ink.physicalMiniDescriptor(frame,lines)
    if not mini then return false end
    local function current()
        local q,source=call(AT.GetWalkingNavigationID)
        local goal=snapshot.selected
        local function currentOwner()
            return AT.RoutePhysicalPending==pending and p==painted and snapshot==mapRoute
                and frame==pending.newArt and currentPath==snapshot.path and scopeQuest==q
                and q==snapshot.quest and source==selectionSource and goal~=nil
        end
        if not currentOwner() then return false end
        local exact
        if q==-1 and source=="waypoint" then
            local pin,owner,epoch=call(pending.nativePin)
            local selected,open,chart=call(AT.GetSelectedUserWaypoint)
            exact=pin and selected and open==nil and chart==goal.map
                and pin.map==goal.map and pin.x==goal.x and pin.y==goal.y
                and selected.map==goal.map and selected.x==goal.x and selected.y==goal.y
                and call(AT.DoesPublishedWaypointMatch,snapshot.path,open,chart)==true
            local again,own,rev=call(pending.nativePin)
            exact=exact and again and own==owner and rev==epoch
                and again.map==goal.map and again.x==goal.x and again.y==goal.y
        elseif finite(q) and q>0 and scopeGuide and source=="guide" then
            exact=sameGuideTarget(q,goal)
        elseif finite(q) and q>0 and scopeTurnIn then
            local m,x,y=call(AT.GetQuestTurnInPoint,q,goal.map)
            exact=call(AT.IsQuestTurnInNavigation,q)==true and call(C_QuestLog.IsOnQuest,q)==true
                and (call(C_QuestLog.ReadyForTurnIn,q)==true or call(C_QuestLog.IsComplete,q)==true)
                and finite(m) and finite(x) and finite(y) and m==goal.map and x==goal.x and y==goal.y
                and not heldTurnInReplaced(q,goal)
        elseif finite(q) and q>0 then
            local m,x,y=call(C_QuestLog.GetNextWaypoint,q)
            local u,v=call(C_QuestLog.GetNextWaypointForMap,q,goal.map)
            exact=finite(m) and finite(x) and finite(y) and finite(u) and finite(v)
                and m==goal.map and x==goal.x and y==goal.y and u==x and v==y
        end
        if pending.canStageLayered and snapshot.path.caveLayered then
            if not (AT.db and AT.db.autoRouteRecalculate==true and (source=="selected" or source=="nearby")
                and finite(q) and q>0 and call(C_QuestLog.IsOnQuest,q)==true
                and call(C_QuestLog.IsComplete,q)==false and call(C_QuestLog.ReadyForTurnIn,q)==false
                and call(C_QuestLog.IsFailed,q)==false and call(C_QuestLog.IsQuestDisabledForSession,q)==false
                and not scopeTurnIn and not scopeGuide and not scopeWaypoint) then return false end
            return exact and currentOwner() and call(AT.IsCavePathCurrent,snapshot.path)==true and currentOwner()
        end
        return exact and currentOwner() and call(AT.CheckPublishedDryWalk,snapshot.path,q,data.origin)==true and currentOwner() or false
    end
    if not world and not call(AT.IsOrdinaryRouteWorldClosed,pending.oldWorld) then return false end
    local receipt={mini=mini,world=world,current=current,compatible=current,
        closed=function() return not world and call(AT.IsOrdinaryRouteWorldClosed,pending.oldWorld)==true end}
    if not pending.coord:begin(receipt) or not pending.coord:commit() then return false end
    AT.RoutePhysicalPending=nil
    watchedSwitch.ink.recyclePhysicalFront(pending)
    watchedSwitch.ink.capture(p,data)
    watchedSwitch.ink.recordCommitted(p)
    return true
end
function AT.PromoteOrdinaryCityPhysicalFront(proof,world)
    local pending=AT.RoutePhysicalPending
    if not (pending and proof and watchedSwitch.cityApproach==proof and frame==pending.newArt
        and proof.status=="approach_only" and proof.arrivalAllowed==false and proof.finalConnectorVerified==false
        and pending.compatible()) then return false end
    local mini=watchedSwitch.ink.physicalMiniDescriptor(frame,lines)
    if not mini then return false end
    local function current()
        local q,source=call(AT.GetWalkingNavigationID)
        return AT.RoutePhysicalPending==pending and watchedSwitch.cityApproach==proof
            and frame==pending.newArt and scopeWaypoint and q==-1 and source=="waypoint"
            and call(proof.current)==true and call(AT.ReadCityApproachVisual)==proof
    end
    if not world and call(AT.IsOrdinaryRouteWorldClosed,pending.oldWorld)~=true then return false end
    local receipt={mini=mini,world=world,current=current,compatible=current,
        closed=function() return not world and call(AT.IsOrdinaryRouteWorldClosed,pending.oldWorld)==true end}
    if not pending.coord:begin(receipt) or not pending.coord:commit() then return false end
    AT.RoutePhysicalPending=nil
    watchedSwitch.ink.recyclePhysicalFront(pending)
    return true
end
function watchedSwitch.ink.recyclePhysicalFront(pending)
    local ink=watchedSwitch.ink
    local free,seen={},{}
    local function add(pool)
        for _,r in ipairs(pool or {}) do
            if not seen[r] then free[#free+1]=r;seen[r]=true end
        end
    end
    add(pending.oldPool);add(pending.oldSpare)
    ink.ordinaryAlternate={art=pending.oldMini,host=pending.oldHost,free=free,count=pending.oldAllocated,
        peak=pending.oldPeak,coord=pending.coord}
    call(AT.RecycleOrdinaryWorldFront,pending.oldWorld,pending.coord)
end

function watchedSwitch.ink.revokeOrdinaryFront(reason)
    local pending=AT.RoutePhysicalPending
    if not pending then return false end
    local function authority()
        if reason=="disabled" then return AT.db and (AT.db.enabled==false or AT.db.showQuestRoute==false)
        elseif reason=="taxi" then return call(UnitOnTaxi,"player")==true
        elseif reason=="incompatible" then return call(pending.incompatible)==true or call(AT.OrdinaryRouteWorldIncompatible,pending.oldWorld)==true
        elseif reason=="arrival" then return routeStatus=="arrival"
        elseif reason=="clear" then
            return AT.db and AT.db.autoFocus==false and call(AT.GetQuestNavigationID)==nil
                and call(C_SuperTrack.IsSuperTrackingQuest)==false
                and call(C_SuperTrack.GetSuperTrackedQuestID)==0
                and call(C_QuestLog.GetNumQuestWatches)==0 and call(AT.HasPriorityWaypoint)==false
        elseif reason=="owner-retired" then
            return call(C_QuestLog.IsOnQuest,pending.oldQuest)==false
                or call(C_QuestLog.IsComplete,pending.oldQuest)==true
                or call(C_QuestLog.ReadyForTurnIn,pending.oldQuest)==true
                or call(C_QuestLog.IsFailed,pending.oldQuest)==true
                or call(C_QuestLog.IsQuestDisabledForSession,pending.oldQuest)==true
        end
        return false
    end
    if not authority() then return false end
    local retired=pending.coord:retire(reason=="clear" and "owner-retired" or reason,authority)
    if not retired and not authority() then return false end
    AT.RoutePhysicalPending=nil
    watchedSwitch.ink.recyclePhysicalFront(pending)
    return true
end
function watchedSwitch.ink.blockOrdinaryHandoff(quest)
    routeStatus="loading";statusQuest=quest
    travelDetail,mapRoute,metadata,distanceSource=nil,nil,nil,nil
    if meter then call(meter.Hide,meter) end
end
function watchedSwitch.ink.retireUnsupportedFront(d,quest,source)
    local pending=AT.RoutePhysicalPending
    if not pending then return false end
    local function positiveTarget()
        if scopeGuide and source=="guide" and finite(quest) and quest>0 then
            local ok,qid,chart,x,y=pcall(AT.GetLevelGuideRoutePoint)
            if ok and qid==quest and finite(chart) and frac(x,y) then return {map=chart,x=x,y=y} end
        elseif scopeTurnIn and finite(quest) and quest>0 and call(AT.IsQuestTurnInNavigation,quest)==true
            and call(C_QuestLog.IsOnQuest,quest)==true
            and (call(C_QuestLog.ReadyForTurnIn,quest)==true or call(C_QuestLog.IsComplete,quest)==true) then
            local m,x,y=call(AT.GetQuestTurnInPoint,quest,d and d.origin and d.origin.map)
            if finite(m) and frac(x,y) and not heldTurnInReplaced(quest,{map=m,x=x,y=y}) then return {map=m,x=x,y=y} end
        elseif scopeWaypoint and source=="waypoint" and quest==-1 then
            local pin=call(pending.nativePin)
            if ordinary(pin) and pin and finite(pin.map) and frac(pin.x,pin.y) then return pin end
        end
    end
    local goal=positiveTarget()
    if not d or not goal or watchedSwitch.cityApproach
        or d.reason~="offmesh" and d.reason~="unreachable" then
        pending.unsupported=nil;return false
    end
    local function authority()
        local q,s=call(AT.GetWalkingNavigationID)
        local origin=d.origin
        local api=origin and call(AT.GetBundledWalkingAPI,origin,false)
        local live=positiveTarget()
        return AT.RoutePhysicalPending==pending and q==quest and s==source and live
            and live.map==goal.map and live.x==goal.x and live.y==goal.y
            and origin and origin.map==d.rawPlayerChart and goal.map==origin.map
            and call(C_Map.GetBestMapForUnit,"player")==origin.map
            and ordinary(api) and api~=nil and pending.compatible()
            and (d.reason=="offmesh" or d.reason=="unreachable")
    end
    if not authority() then pending.unsupported=nil;return false end
    local prior=pending.unsupported
    if not (prior and prior.quest==quest and prior.source==source and prior.map==goal.map
        and prior.x==goal.x and prior.y==goal.y and prior.reason==d.reason) then
        pending.unsupported={quest=quest,source=source,map=goal.map,x=goal.x,y=goal.y,reason=d.reason}
        return false
    end
    if not pending.coord:retire("incompatible",authority) and not authority() then return false end
    AT.RoutePhysicalPending=nil
    watchedSwitch.ink.recyclePhysicalFront(pending)
    return true
end
local function draw(diagnostic)
    if AT.RoutePhysicalPending then
        call(AT.RoutePhysicalPending.observePin)
        watchedSwitch.ink.revokeOrdinaryFront("disabled")
        watchedSwitch.ink.revokeOrdinaryFront("taxi")
        watchedSwitch.ink.revokeOrdinaryFront("owner-retired")
        watchedSwitch.ink.revokeOrdinaryFront("incompatible")
    end
    watchedSwitch.emptyCredit=nil
    if watchedSwitch.pending and not watchedSwitch.fresh(watchedSwitch.pending) then watchedSwitch.pending=nil end
    travelDetail,mapRoute=nil,nil
    watchedSwitch.cityApproach=nil
    if delayedTaxiChart then
        local now=call(GetTime)
        if not finite(now) or now<delayedTaxiChart.at or now-delayedTaxiChart.at>.8 then delayedTaxiChart=nil end
    end
    if delayedSelectedTaxi then
        local now=call(GetTime)
        local at=delayedSelectedTaxi.taxi.at
        if not finite(now) or now<at or now-at>.8 then delayedSelectedTaxi=nil end
    end
    -- The minimap global may briefly disappear during host recreation.
    -- Only the minimap painter loses authority; the verified world route
    -- still has its own player, target, chart and terrain witnesses.
    if not (AT.db and AT.db.enabled ~= false and AT.db.showQuestRoute ~= false) then
        worldRetread,delayedTaxiChart,delayedSelectedTaxi=nil,nil,nil
        watchedSwitch.clearAutoChartHold()
        if AT.CancelQuestWalking then AT.CancelQuestWalking() end
        arrival,scopeQuest,scopeTurnIn,scopeGuide,scopeWaypoint,positionLost = nil,nil,nil,nil,nil,nil
        lastWalkAt,lastWalkMap=nil,nil
        painted,taskArrivalAt,currentPath=nil,nil,nil
        routeStatus,statusQuest,newFocusPose="disabled",nil,nil
        watchedSwitch.pending,watchedSwitch.wake,watchedSwitch.list=nil,nil,nil
        indoorAuto,exteriorWake=nil,nil
        setTaxiRouteReceipts(nil)
        setIndoorPinReceipt(nil)
        setVehiclePinReceipt(nil)
        hide("route-disabled","settings disabled"); return
    end
    if watchedSwitch.ink.revokeMovementGround(painted) then return end
    -- The native minimap can be recreated without a route target changing.
    -- Existing line and meter parents belong to the old host, even when
    -- the replacement has the same dimensions, zoom and rotation.
    if frame and not watchedSwitch.miniReady() then
        local host=ordinary(Minimap) and Minimap or nil
        local moved=not rawequal(frame.nqtHost,host) and call(swNotice.moveOrdinaryFront,host)
        if moved=="held" then return nil,nil,nil,nil,nil,true end
        if moved~=true then
            call(hide,"minimap-host-before-read","host unavailable or replaced")
            if meter then call(meter.Hide,meter) end
            if Minimap and not rawequal(frame.nqtHost,Minimap) and watchedSwitch.miniReadable(Minimap) then
                call(swNotice.bind,Minimap)
            end
        end
        local presentation=watchedSwitch.ink.presentation
        if painted and not (moved==true and presentation and presentation.nearbyGapHeld
            and presentation.paint==painted and presentation.host==Minimap
            and not presentation.privateMiniProjectionPending and finite(painted.minimapAt)) then painted.minimapAt=nil end
    end
    local source=AT.GetWalkingNavigationID or AT.GetQuestNavigationID or AT.GetFocusedQuestID
    local navOK,quest,origin=pcall(source)
    local uncertain=ordinary(quest) and ordinary(origin) and (not navOK or quest==nil and origin==nil)
    navOK=navOK and ordinary(quest) and ordinary(origin)
    watchedSwitch.diag.nav(navOK,quest,origin)
    if not navOK then quest,origin=nil,nil end
    local inkSwitch=watchedSwitch.ink
    local priorSwitch=inkSwitch.switchFront
    if priorSwitch and not inkSwitch.switchFrontCurrent(priorSwitch) and not inkSwitch.switchSuccessorCurrent(priorSwitch) and not inkSwitch.advanceSwitchOwner(priorSwitch) then
        -- The old display is now positively invalid (completed/replaced
        -- objective, off-corridor or incompatible native geometry), or its
        -- actual physical witness is unavailable. Do not let the older
        -- same-quest hold paths silently reacquire this retired buffer.
        painted,mapRoute,travelDetail,currentPath=nil,nil,nil,nil
        hide("switch-front-invalid","display-only receipt revoked")
        call(AT.HideWorldQuestRoute,"switch-front-invalid")
        if priorSwitch.movementFront==true then
            -- Its unrendered successor solve may have sampled a marker
            -- which the invalidating native callback just revoked. Do
            -- not let that unpublished cached solve become new current
            -- geometry after the old physical front is withdrawn.
            call(AT.CancelQuestWalking)
            -- Actual native callbacks during the prior switch proof can
            -- invalidate its pixels AND supersede the earlier owner
            -- sample. Never start that old outer Walking scope after
            -- retirement. One ordinary current native observation is
            -- sufficient for planner reconciliation, not old display.
            local epoch=inkSwitch.nativeOwnerEpoch or 0
            local ok,q,kind=pcall(source)
            if ok and ordinary(q) and ordinary(kind) and epoch==(inkSwitch.nativeOwnerEpoch or 0)
                and (finite(q) and q>0 and inkSwitch.questSource(kind)
                    or q==-1 and kind=="waypoint" or finite(q) and q>0 and kind=="guide") then
                quest,origin,navOK,uncertain=q,kind,true,false
            else
                quest,origin,navOK,uncertain=nil,nil,false,false
            end
        end
    end
    local old,oldSource,oldPaint,oldPose=scopeQuest,selectionSource,painted,newFocusPose
    if navOK and oldPaint and finite(quest) and old~=quest then
        inkSwitch.ordinaryHandoff=inkSwitch.detachOrdinaryFront(old,oldSource,quest,origin,oldPaint)
        if inkSwitch.ordinaryHandoff=="blocked" then
            inkSwitch.ordinaryHandoff=nil
            inkSwitch.blockOrdinaryHandoff(quest)
            return nil,nil,nil,nil,nil,true
        elseif inkSwitch.ordinaryHandoff then oldPaint=nil end
        inkSwitch.ordinaryHandoff=nil
    end
    local retainedData
    local completionSwitch=inkSwitch.switchFront
    if navOK and completionSwitch and completionSwitch.completionGap and completionSwitch.quest==old
        and completionSwitch.source==oldSource and (quest==old and origin==oldSource or quest==nil and origin==nil and oldSource=="nearby") then
        local p=completionSwitch.p
        local marker=inkSwitch.markerCurrent(p.atomicInk,p.snapshot.selected,true,true,true)
        if (marker=="complete-gap" or quest==nil and marker=="changed")
            and inkSwitch.holdSwitchFront("native-objective-changed","positive target change") then return end
    end
    if navOK and quest==nil and origin==nil and oldSource=="nearby" then
        if not inkSwitch.switchFront and inkSwitch.captureRetargetFront(old,oldSource,true) then
            call(AT.CancelQuestWalking)
            painted,currentPath,mapRoute,travelDetail,arrival,lastWalkAt,lastWalkMap,metadata=nil,nil,nil,nil,nil,nil,nil,nil
            if inkSwitch.holdSwitchFront("native-objective-changed","positive target change") then return end
        end
        local ink=watchedSwitch.ink
        local r=ink.presentation
        if r and r.quest==old and ink.nearbyCreditPresentation(r) then
            r.nearbyGapHeld=true
            if ink.holdPresentation("objective-credit-marker-gap","unproved") then return end
            r.nearbyGapHeld=nil
        end
        -- A positively retargeted incomplete objective may recover its
        -- native marker one census before public nearby navigation.
        -- The old owner lease is still privately exact, never a new nav.
        if r and r.quest==old and r.nearbyGapHeld then
            if ink.switchFront and ink.switchFront.retarget
                and ink.holdSwitchFront("native-objective-changed","positive target change") then return end
            if ink.captureRetargetFront(old,oldSource) then
                call(AT.CancelQuestWalking)
                painted,currentPath,mapRoute,travelDetail,arrival,lastWalkAt,lastWalkMap,metadata=nil,nil,nil,nil,nil,nil,nil,nil
                if ink.holdSwitchFront("native-objective-changed","positive target change") then return end
            end
        end
    end
    if navOK and oldPaint and oldPaint.atomicInk and oldPaint.atomicInk.layeredNearbyGap
        and old==quest and oldSource=="selected" and origin=="watched"
        and watchedSwitch.ink.pendingPaint(oldPaint,quest,"tracking") then return nil,nil,nil,nil,nil,true end
    if uncertain and old and watchedSwitch.ink.committed then
        local bank=watchedSwitch.ink
        local p=bank.committed
        local ok,id,kind=bank.displayOwner(p.atomicInk)
        if ok and (id==old and kind==oldSource or id==nil and kind==nil) then
            local held,visual=bank.dryCommittedPaint(p,old,false,id==nil)
            if held then return nil,nil,nil,nil,visual end
        end
    end
    if navOK and quest==nil and origin==nil and oldSource=="nearby" and watchedSwitch.ink.committed then
        local p=watchedSwitch.ink.committed
        local t=p.atomicInk
        if t and t.quest==old and t.source==oldSource and C_Map==t.maps and t.best==t.maps.GetBestMapForUnit then
            local ok,raw=pcall(t.best,"player")
            if ok and ordinary(raw) and raw==nil then
                call(AT.GetAutomaticChartGapRouteOwner)
                -- A layered mini-only redraw cannot publish an ordinary
                -- world route while the nearby owner has no chart.
                -- Keep the committed pair until both can advance.
                if t.layeredNearbyGap and watchedSwitch.ink.pendingPaint(p,old,"chart") then
                    return nil,nil,nil,nil,nil,true
                end
            end
        end
        if watchedSwitch.ink.layeredOwnerGap(p,old) then return end
        local held,visual=watchedSwitch.ink.dryCommittedPaint(p,old,false,true)
        if held then return nil,nil,nil,nil,visual end
    end
    if navOK and quest==nil and origin==nil and oldPaint and oldPaint.atomicInk
        and (oldSource=="nearby" or oldSource=="watched")
        and oldPaint.atomicInk.quest==old and oldPaint.atomicInk.source==oldSource and call(oldPaint.atomicInk.ownerLease)==true then
        if watchedSwitch.ink.holdBlankChart(oldPaint,old) then return end
        retainedData=watchedSwitch.ink.blankChartData(oldPaint,old,true)
        if retainedData then quest,origin=old,oldSource
        elseif watchedSwitch.ink.freezeLast(oldPaint,old) then return end
    end
    local held,retireChartHold
    if navOK and not retainedData then held,retireChartHold=watchedSwitch.handleAutoChartHold(quest,origin,source,old,oldSource,oldPaint) end
    if held then return end
    -- The HUD can take and release the same ID without changing its role
    -- flags. Only the selected owner can supply a Stormwind objective.
    local swSwitch=finite(quest) and quest==scopeQuest and oldSource~=origin
        and (origin=="selected" or oldSource=="selected" or origin=="order" or oldSource=="order") and swNotice.inScope()
    selectionSource=origin
    if not finite(quest) then quest=nil end
    local waypoint=origin=="waypoint"
    local turnIn=not waypoint and quest and AT.IsQuestTurnInNavigation and AT.IsQuestTurnInNavigation(quest) or false
    local guide=origin=="guide"
    if retireChartHold or swSwitch or quest~=scopeQuest or turnIn~=scopeTurnIn or guide~=scopeGuide or waypoint~=scopeWaypoint then
        local keepMovementScope=false
        local clearedSwitch=scopeWaypoint and not (waypoint or turnIn or guide) and inkSwitch.switchFront
        clearedSwitch=clearedSwitch and clearedSwitch.pinClearQuest and clearedSwitch.quest==quest
            and clearedSwitch.source==origin and call(inkSwitch.switchFrontCurrent,clearedSwitch,true)==true and clearedSwitch or nil
        if not clearedSwitch then
            if navOK and quest~=scopeQuest and not (turnIn or guide or scopeTurnIn or scopeGuide or scopeWaypoint) then
                local captured,latest,movementRefused=inkSwitch.captureSwitchFront(old,oldSource,quest,origin)
                -- Never begin the superseded outer Walking scope after a
                -- verified current native selection arrived inside the
                -- physical old-world proof. Only that exact latest held
                -- positive receipt owns the next ordinary planner.
                if captured and latest and latest==inkSwitch.switchFront and latest.movementFront==true then
                    -- Keep the receipt's pending scope coherent through
                    -- the exact ordinary native source assignment; a
                    -- subsequent actual scope change still revokes it.
                    if latest.pendingScope==true and latest.from==scopeQuest then latest.fromSource=latest.source end
                    quest,origin,selectionSource=latest.quest,latest.source,latest.source
                    waypoint,turnIn,guide=false,false,false
                    -- Returning to the exact already active intermediate
                    -- owner did not change its Walking job. The confirmed
                    -- original display still has the current latest owner.
                    keepMovementScope=quest==scopeQuest and origin==oldSource and not retireChartHold and not swSwitch
                        and not (scopeWaypoint or scopeGuide or scopeTurnIn)
                elseif movementRefused and not captured then
                    -- The old movement pixels are no longer authorised.
                    -- A native callback can still have superseded the
                    -- OUTER selection while proving their retirement.
                    -- Reconcile the planner once from the actual ordinary
                    -- current owner, never from the old signed path.
                    local epoch=inkSwitch.nativeOwnerEpoch or 0
                    local ok,q,kind=pcall(source)
                    if not (ok and ordinary(q) and ordinary(kind) and q==quest and kind==origin
                        and epoch==(inkSwitch.nativeOwnerEpoch or 0)) then
                        local role
                        if ok and finite(q) and q>0 and ordinary(kind) and inkSwitch.questSource(kind)
                            and kind~="turn-in" and kind~="nearby-turn-in" then role=call(AT.IsQuestTurnInNavigation,q) end
                        if ordinary(role) and role==false and epoch==(inkSwitch.nativeOwnerEpoch or 0) then
                            quest,origin,selectionSource=q,kind,kind
                        else quest,origin,selectionSource=nil,nil,nil end
                        waypoint,turnIn,guide=false,false,false
                    end
                end
            else watchedSwitch.ink.switchFront=nil end
        end
        if not keepMovementScope then
        watchedSwitch.pending,watchedSwitch.wake,watchedSwitch.list=nil,nil,nil
        -- Only the exact new native selection can carry its own proof
        -- through retiring the old quest. Neither the old path nor its
        -- geometry is reused. data() rechecks the target and footing.
        local newSwitch=exteriorWake and exteriorWake.stockSwitch and exteriorWake.quest==quest
            and origin=="selected" and not (turnIn or guide or waypoint) and exteriorWake or nil
        newFocusPose,handedOffPose,indoorAuto,exteriorWake,delayedTaxiChart,delayedSelectedTaxi=nil,nil,nil,newSwitch,nil,nil
        -- One quest ID can transition from its Guide pickup to a different
        -- held objective. Never reuse the previous role's route or yards.
        metadata=nil
        if AT.BeginQuestWalkingScope then AT.BeginQuestWalkingScope(quest,origin=="nearby" and not turnIn)
        elseif AT.CancelQuestWalking then AT.CancelQuestWalking() end
        arrival,scopeQuest,scopeTurnIn,scopeGuide,scopeWaypoint,positionLost = nil,quest,turnIn,guide,waypoint,nil
        if clearedSwitch and inkSwitch.switchFront==clearedSwitch then
            clearedSwitch.pendingScope,clearedSwitch.pinClearQuest=nil,nil
        end
        lastWalkAt,lastWalkMap=nil,nil
        painted,taskArrivalAt,currentPath=nil,nil,nil
        end
    elseif exteriorWake and origin~=exteriorWake.source then
        -- A deliberate HUD/world selection of the same quest keeps its
        -- ID and role. Retire only the queued automatic job, then render
        -- the manual request normally now (not on the next route poll).
        exteriorWake=nil
        call(AT.CancelQuestWalking)
    end
    statusQuest=quest
    if delayedSelectedTaxi and (quest~=delayedSelectedTaxi.taxi.quest or origin~="selected") then delayedSelectedTaxi=nil end
    if not waypoint and (not finite(quest) or quest<=0) then
        worldRetread=nil
        setTaxiRouteReceipts(nil)
        setIndoorPinReceipt(nil)
        setVehiclePinReceipt(nil)
        routeStatus="no_quest"; hide("no-navigation-owner","ordinary missing or changed"); return
    end
    local pinOwner,pinEpoch,pinPoint
    if waypoint and quest==-1 then
        local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
        if ordinary(owner) and type(owner)=="table" and finite(epoch) and owner.epoch==epoch
            and worldRetreadPoint(owner.placement) and rawequal(owner.owner,AT.char)
            and rawequal(owner.maps,C_Map) then
            pinOwner,pinEpoch,pinPoint=owner,epoch,owner.placement
        end
    end
    if oldPaint and painted==oldPaint and watchedSwitch.ink.holdHeading(oldPaint,quest) then return end
    local replacementMap,replacementX,replacementY
    if oldPaint==painted and oldPaint and oldPaint.minimapData and oldPaint.minimapData.markerGap
        and (selectionSource=="selected" or selectionSource=="nearby" or selectionSource=="hud" or selectionSource=="order" or selectionSource=="watched") and oldPaint.atomicInk
        and oldPaint.atomicInk.source==selectionSource and oldPaint.snapshot.quest==quest then
        local marker,M,X,Y=watchedSwitch.ink.markerCurrent(oldPaint.atomicInk,oldPaint.snapshot.selected,true)
        if marker=="changed" and painted==oldPaint then
            replacementMap,replacementX,replacementY=M,X,Y
            local oldPath=oldPaint.snapshot.path
            watchedSwitch.ink.captureRetargetFront(quest,selectionSource)
            painted,currentPath,arrival,lastWalkAt,lastWalkMap,metadata=nil,nil,nil,nil,nil,nil
            hide("native-objective-changed","positive target change")
            call(AT.ReplanQuestWalking,oldPath)
            oldPaint=nil
        end
    end
    -- The signed cave solver cannot infer a current physical layer from
    -- an ordinary missing body component. Retain only the prior display
    -- transaction before requesting another solve; on the first fresh
    -- positive XYZ sample normal route resolution resumes immediately.
    if oldPaint and painted==oldPaint and oldPaint.atomicInk
        and oldPaint.snapshot.path.caveLayered and oldPaint.atomicInk.caveDisplayLease then
        local body,x,y,z,w=pcall(oldPaint.atomicInk.body,"player")
        if body and ordinary(x) and ordinary(y) and ordinary(z) and ordinary(w)
            and (x==nil or y==nil or z==nil or z==0 or w==nil)
            and watchedSwitch.ink.freezeLast(oldPaint,quest) then return end
    end
    local ok,d,reason,gapMap,pausedChart,observedTaxi,observedSeat
    if retainedData then ok,d=true,retainedData
    else ok,d,reason,gapMap,pausedChart,observedTaxi,observedSeat=pcall(data,quest,diagnostic) end
    if ok and not d and reason=="first_chart_transition" and painted==oldPaint
        and old==quest and oldSource==origin then return nil,nil,nil,nil,nil,true end
    if ok and (not d or not d.path) and waypoint and old==quest and oldSource==origin
        and (reason=="loading" or reason=="objective_missing" or d and (d.reason=="loading" or d.reason=="objective_missing"))
        and watchedSwitch.ink.pendingPaint(oldPaint,quest,"pin") then return nil,nil,nil,nil,nil,true end
    if ok and (not d or not d.path) and oldPaint and oldPaint.atomicInk and oldPaint.atomicInk.layeredNearbyGap
        and old==quest and oldSource==origin and not waypoint
        and watchedSwitch.ink.pendingPaint(oldPaint,quest,"rows") then return nil,nil,nil,nil,nil,true end
    if not ok and ordinary(d) and old==quest and oldSource==origin
        and watchedSwitch.ink.tryCommitted(quest) then return end
    if ok and d and replacementMap and d.path and (not d.selected or d.selected.map~=replacementMap
        or d.selected.x~=replacementX or d.selected.y~=replacementY) then
        d.path,d.selected,d.reason=nil,nil,"planning"
    end
    if ok and not d and (reason==nil or reason=="position") and painted==oldPaint
        and oldPaint and oldPaint.atomicInk and (oldPaint.atomicInk.source=="selected" or oldPaint.atomicInk.source=="nearby" or oldPaint.atomicInk.source=="hud" or oldPaint.atomicInk.source=="order" or oldPaint.atomicInk.source=="watched" or oldPaint.atomicInk.source=="waypoint" and scopeWaypoint)
        and not (scopeGuide or scopeTurnIn or exteriorWake) then
        if watchedSwitch.ink.holdBlank(oldPaint,quest) then return end
        local recovered,probe=watchedSwitch.ink.blankData(oldPaint,quest)
        if probe and watchedSwitch.ink.pendingPaint(oldPaint,quest,probe) then
            return nil,nil,nil,nil,nil,true
        end
        if not recovered then
            if watchedSwitch.ink.holdBlankChart(oldPaint,quest) then return end
            recovered=watchedSwitch.ink.blankChartData(oldPaint,quest)
        end
        if recovered then d,reason=recovered,nil end
    end
    if ok and d and watchedSwitch.routeChartConflict(d) then d,reason=nil,"position_conflict" end
    watchedSwitch.diag.data(ok,d,reason,gapMap,oldPaint)
    if not ok or not d then
        -- Only the ordinary blank-position case, not a provider error,
        -- floor conflict, changed owner or unknown body, can retain ink.
        if ok and (reason==nil or reason=="position") and painted==oldPaint
            and not (scopeGuide or scopeTurnIn or exteriorWake)
            and watchedSwitch.ink.holdBlank(oldPaint,quest) then return end
        if ok and (reason==nil or reason=="position" or reason=="projection" or reason=="replan") and painted==oldPaint
            and watchedSwitch.ink.freezeLast(oldPaint,quest) then return end
        if oldPaint then oldPaint.turn,oldPaint.turnBasis=nil,nil end
        worldRetread=nil
        if ok and gapMap and turnIn and origin=="nearby-turn-in" and finite(old) and old>0 and old~=quest
            and wasLocalReadyHandoffOrigin(oldPaint,old,oldSource,gapMap) then
            -- The new ready role was ranked before the map position
            -- disappeared. Its first receiver still needs the full
            -- native hand-in proof when the position returns.
            rememberNewReadyFocusPose(old,quest,gapMap)
        elseif ok and gapMap and origin=="nearby" and not turnIn and finite(old) and old>0 and old~=quest
            and (oldSource=="nearby" or oldSource=="nearby-turn-in") then
            if oldPaint and oldPaint.snapshot.quest==old and oldPaint.map==gapMap then
                local snap=oldPaint.snapshot
                rememberNewFocusPose(old,quest,gapMap,nil,snap.selected
                    and sameColdQuestPath(snap.path,snap.selected,snap.selected))
            elseif oldPose and oldPose.quest==old and oldPose.map==gapMap and rawequal(oldPose.char,AT.char)
                and rawequal(oldPose.settings,AT.db) and rawequal(oldPose.maps,C_Map)
                and rawequal(oldPose.log,C_QuestLog) and rawequal(oldPose.stock,C_SuperTrack) then
                -- Independently validate only the replacement. Repeated
                -- switches cannot prolong the first cold pose's deadline.
                rememberNewFocusPose(old,quest,gapMap,oldPose.at,oldPose.bodyReader
                    and rawequal(oldPose.bodyReader,UnitPosition)
                    and rawequal(oldPose.mapReader,oldPose.maps.GetPlayerMapPosition))
            end
        elseif newFocusPose and (not ok or gapMap~=newFocusPose.map) then
            newFocusPose=nil
        end
        routeStatus=reason or "position"
        if ok and routeStatus=="position" and old~=quest and oldSource=="watched" and origin=="watched"
            and not (turnIn or guide or waypoint or exteriorWake) then
            watchedSwitch.pending=watchedSwitch.capture(oldPaint,old,quest)
        elseif routeStatus~="position" or origin~="watched" then watchedSwitch.pending=nil end
        if delayedSelectedTaxi and (not ok or routeStatus~="position") then delayedSelectedTaxi=nil end
        if routeStatus=="not_walking" and observedTaxi and finite(pausedChart) then
            delayedTaxiChart,delayedSelectedTaxi=nil,nil
            if waypoint and quest==-1 then setTaxiRouteReceipts(nil,notePausedManualPin(pausedChart,taxiManual))
            else
                local prior=taxiAuto
                local current=notePausedAutomaticRoute(quest,origin,pausedChart,prior,true)
                if current and current.source=="selected" and not current.markerGoal and selectedTaxiEpoch(current) then
                    local snap=oldPaint and oldPaint.snapshot
                    local goal=snap and snap.selected
                    if oldSource=="selected" and snap and snap.quest==quest and oldPaint.status=="routed"
                        and oldPaint.faction==current.side and finite(oldPaint.at) and current.at>=oldPaint.at
                        and current.at-oldPaint.at<=.8 and sameColdQuestPath(snap.path,goal,goal)
                        and not (snap.path.verifiedDryFeeder or snap.path.durotarFloorArc or snap.path.teldrassilFloorArc)
                        and call(AT.IsBundledColdOutdoorPin,goal,current.parent==1415 and 0 or 1)==true then
                        current.markerGoal={map=goal.map,x=goal.x,y=goal.y}
                    elseif prior and prior.markerGoal and prior.quest==current.quest and prior.side==current.side
                        and prior.build==current.build and prior.parent==current.parent and prior.lateEpoch==current.lateEpoch
                        and rawequal(prior.pinOwner,current.pinOwner) and rawequal(prior.pinEpoch,current.pinEpoch)
                        and rawequal(prior.owner,current.owner) and rawequal(prior.maps,current.maps)
                        and rawequal(prior.log,current.log) and rawequal(prior.stock,current.stock)
                        and rawequal(prior.selectedReader,current.selectedReader)
                        and rawequal(prior.scoped,current.scoped) and rawequal(prior.general,current.general)
                        and rawequal(prior.poi,current.poi) and rawequal(prior.body,current.body) then
                        current.markerGoal=prior.markerGoal
                    end
                end
                setTaxiRouteReceipts(current)
            end
        else setTaxiRouteReceipts(nil) end
        if routeStatus=="not_walking" and observedSeat and waypoint and quest==-1 and finite(pausedChart) then
            setVehiclePinReceipt(notePausedManualPin(pausedChart,vehicleManual,false,true))
        else setVehiclePinReceipt(nil) end
        if routeStatus=="interior" and finite(pausedChart) then
            if waypoint and quest==-1 then
                indoorAuto=nil
                setIndoorPinReceipt(notePausedManualPin(pausedChart,indoorManual,true))
            else
                setIndoorPinReceipt(nil)
                indoorAuto=notePausedAutomaticRoute(quest,origin,pausedChart,indoorAuto,false)
            end
        else
            indoorAuto=nil
            setIndoorPinReceipt(nil)
        end
        if routeStatus=="interior" or routeStatus=="not_walking" then exteriorWake=nil end
        taskArrivalAt=nil
        local blocked=routeStatus=="interior" or routeStatus=="not_walking"
        if not blocked and routeStatus~="position_conflict" and not (painted and painted.snapshot.caveStaging)
            and holdPainted(quest) then return end
        if routeStatus=="position_conflict" then arrival=nil end
        if blocked then
            if AT.CancelQuestWalking then AT.CancelQuestWalking() end
            arrival,positionLost,handedOffPose=nil,nil,nil
            lastWalkAt,lastWalkMap=nil,nil
        else
            -- Quest and map are unchanged. Hide until we know where we are;
            -- a brief API gap should not throw away a valid route or async job.
            local now=GetTime and GetTime() or 0
            -- A certified path cannot outlive missing body evidence. Drop
            -- its solve and cached endpoint before the first fresh sample.
            if not positionLost and currentPath and currentPath.sw71542 then
                call(AT.CancelQuestWalking)
                lastWalkAt,lastWalkMap,arrival=nil,nil,nil
            end
            positionLost=positionLost or now
            -- An unresolved ordinary read is not a repeated cancellation
            -- request. The next genuinely changed owner/floor/target
            -- retires the solve through its actual scope event.
        end
        if ok and (routeStatus=="position" or routeStatus=="projection" or routeStatus=="replan")
            and watchedSwitch.ink.holdLastFront(quest) then return nil,nil,nil,nil,nil,true end
        painted=nil
        if ok and (routeStatus=="position" or routeStatus=="projection" or routeStatus=="replan")
            and watchedSwitch.ink.tryCommitted(quest) then return end
        hide("provider-no-data","unproved"); return
    end
    positionLost,indoorAuto,delayedSelectedTaxi=nil,nil,nil
    if waypoint and quest==-1 and d.rawPlayerChart==1439 and finite(d.freshX) then watchedSwitch.travelCardDraw=d end
    setTaxiRouteReceipts(nil)
    setIndoorPinReceipt(nil)
    setVehiclePinReceipt(nil)
    if not d.readyBody then newFocusPose=nil end
    watchedSwitch.pending=nil
    if d.caveStagingAt then
        painted,currentPath,arrival,taskArrivalAt=nil,nil,nil,nil
        if AT.CancelQuestWalking then AT.CancelQuestWalking() end
        routeStatus="cave_staging"
        worldRetread=nil
        mapRoute={quest=quest,selected=d.selected,caveStaging=true}
        hide("cave-staging","approach endpoint");return
    end
    if d.insideTaskArea then
        local now=call(GetTime) or 0
        taskArrivalAt=taskArrivalAt or now
        -- One boundary sample is not enough to discard a visible route.
        if now-taskArrivalAt<.6 and not (painted and painted.snapshot.caveStaging) and holdPainted(quest,d.origin) then return end
        painted,currentPath=nil,nil
        if AT.CancelQuestWalking then AT.CancelQuestWalking() end
        arrival=nil
        routeStatus="arrival"
        lastWalkAt,lastWalkMap=nil,nil
        hide("arrival-state","arrival"); return
    end
    taskArrivalAt=nil
    if arrival and (arrival.quest~=d.quest or arrival.map~=d.origin.map) then arrival=nil end
    local minimapScale,xLimit,yLimit,minimapMask,defaultRound
    if d.minimapProjection and watchedSwitch.miniReady() then
        local width,height=call(Minimap.GetWidth,Minimap),call(Minimap.GetHeight,Minimap)
        minimapScale,xLimit,yLimit,minimapMask,defaultRound=minimapBounds(width,height,viewYards(d.path and d.path.sw71542))
    end
    -- During a replacement calculation a still-current prior
    -- provider path can be re-trimmed through the normal walking
    -- projector. Never hold a frozen past-player line, and never retain
    -- an old path after authority/terrain/position changes.
    local atomic=watchedSwitch.ink
    -- A provider can repeat the accepted path for several polls after its native
    -- objective disappears. That is display authority only, never a fresh target.
    if d.path and not d.firstPath and atomic.nativeGap(d,quest) then
        if watchedSwitch.frozenInk and routeStatus=="loading" then return nil,nil,nil,nil,nil,true end
        return
    end
    if scopeWaypoint and d.path and (d.blankChart or d.blankXY) and oldPaint and oldPaint==atomic.committed
        and d.path==oldPaint.snapshot.path and call(AT.DoesPublishedWaypointMatch,d.path,nil,d.origin.map)==false
        and atomic.dryCommittedPaint(oldPaint,quest,false,false) then return end
    if not d.path and (d.reason=="planning" or d.reason=="loading" or d.reason=="objective_missing"
        or d.reason=="unreachable" or d.reason=="offmesh" or d.reason=="budget" or d.reason=="provider_missing" or d.reason=="replan") and oldPaint then
        d.atomicPending=true
        local ink=oldPaint.atomicInk
        if (d.reason=="loading" or d.reason=="objective_missing") and (selectionSource=="selected" or selectionSource=="nearby" or selectionSource=="hud" or selectionSource=="order" or selectionSource=="watched") and ink and ink.source==selectionSource and ink.markerReceipt
            and oldPaint.snapshot.path==currentPath and currentPath.current71542Graph==true and not currentPath.caveLayered
            and atomic.markerCurrent(ink,oldPaint.snapshot.selected,true)=="gap" then
            d.markerGap=ink.markerReceipt
        end
        if (d.reason~="objective_missing" or d.markerGap) and atomic.current(oldPaint,d,false) then
            -- The solver has no publication. Reproject the already certified
            -- display under its own lease without issuing travel metrics or
            -- overwriting the last committed snapshot with a pending job.
            if d.displayOnly and oldPaint==atomic.committed
                and atomic.dryCommittedPaint(oldPaint,quest,false,false) then return end
            -- If the committed child proof failed, leave this unresolved.
            -- Never promote display-only town ink to a measured route.
            if not (ink and ink.micro and d.displayOnly) then
                d.path,d.selected=oldPaint.snapshot.path,oldPaint.snapshot.selected
                if ink and ink.displayLease then d.displayLease=ink.displayLease end
            end
        else
            d.atomicPending,d.markerGap=nil,nil
            -- The ordinary marker-only admission is tried first. A
            -- layered provider may report loading with a valid origin
            -- but no path when both native marker and XY are clean nil.
            -- Re-trim only this old exact ordinary published path.
            if (d.reason=="loading" or d.reason=="objective_missing") and painted==oldPaint
                and oldPaint.atomicInk and oldPaint.atomicInk.markerReceipt then
                if oldPaint.minimapData and oldPaint.minimapData.dualGap
                    and atomic.holdBlank(oldPaint,quest) then return end
                local recovered=atomic.blankData(oldPaint,quest,true)
                if recovered and recovered.dualGap then d=recovered;d.atomicPending=true end
            end
        end
    end
    if not d.path and d.reason=="objective_credit_changed" then
        atomic.captureRetargetFront(quest,selectionSource)
        painted,mapRoute,travelDetail,currentPath=nil,nil,nil,nil
        routeStatus="objective_missing"
        hide("native-objective-changed","positive target change")
        return
    end
    -- A successful ordinary unavailable provider result is not itself
    -- a reason to erase committed display ink. No planner adoption or
    -- new geometry is authorized by this frozen display-only check.
    if not d.path and oldPaint and painted==oldPaint
        and (d.reason=="planning" or d.reason=="loading" or d.reason=="objective_missing"
            or d.reason=="replan" or d.reason=="position" or d.reason=="projection"
            or d.reason=="unreachable" or d.reason=="offmesh" or d.reason=="budget")
        and (atomic.freezeLast(oldPaint,quest) or atomic.holdDetour(oldPaint,d,quest)) then return end
    -- No verified route means no geometry.
    if AT.RoutePhysicalPending and d.path then AT.RoutePhysicalPending.unsupported=nil end
    if not d.path then
        worldRetread=nil
        -- A single display POI can be absent even when the walking planner
        -- found an exact or verified alternate hand-in. Only label it
        -- missing when the planner also has no objective. An estimate
        -- across a wall is not enough to prove arrival while planning.
        routeStatus=d.reason or (AT.GetFocusedQuestWalkingPath and "planning" or "provider_missing")
        if turnIn and (d.reason=="objective_missing" or not AT.GetFocusedQuestWalkingPath)
            and not metaFor(quest).map then routeStatus="turnin_missing" end
        routeStatus=steadyStatus(routeStatus,d.origin.map)
        if (routeStatus=="planning" or routeStatus=="loading" or routeStatus=="replan")
            and atomic.holdFront(atomic.committed or oldPaint,d,quest) then return nil,nil,nil,nil,nil,true end
        painted=nil
        if (routeStatus=="planning" or routeStatus=="loading" or routeStatus=="objective_missing" or routeStatus=="replan"
            or routeStatus=="unreachable" or routeStatus=="offmesh" or routeStatus=="budget" or routeStatus=="provider_missing" or d.reason=="forward-gap")
            and atomic.tryCommitted(quest) then return end
        hide("provider-no-path","unproved")
        watchedSwitch.paintCityApproach(d)
        if AT.RoutePhysicalPending then watchedSwitch.ink.retireUnsupportedFront(d,quest,selectionSource) end
        -- Only verified approach geometry may be drawn without a full
        -- walking path. An unreachable/offmesh goal has no route line.
        call(AT.NoteGenericApproachFailure,quest,selectionSource,d.selected,routeStatus)
        call(AT.NoteRouteNavigationResult,quest,d.origin.map,selectionSource,routeStatus=="floor_unknown" and "layer_mismatch" or routeStatus)
        if pinOwner and routeStatus=="hostile_settlement" and d.rawPlayerChart==d.origin.map
            and pinPoint.map==d.origin.map and rawequal(d.freshMaps,C_Map)
            and finite(d.freshX) and finite(d.freshY) and finite(d.freshZ)
            and (d.freshWorld==0 or d.freshWorld==1) then
            return d.origin,pinOwner,pinEpoch,pinPoint
        end
        return
    end
    -- A first generic approximation is not a complete same-chart lift
    -- route. Admit the exact guarded native pin comparison before showing
    -- that approximation, so the first visible ink is the certified dry
    -- approach. An already painted route keeps its ordinary lifecycle.
    if not oldPaint and not painted and waypoint and quest==-1 and selectionSource=="waypoint"
        and d.path.genericApproach==true and d.path.caveLayered==true
        and call(AT.IsCavePathCurrent,d.path)==true then
        local _,wait=call(AT.WakeVerifiedSameChartLift,quest,selectionSource,routeStatus,true,nil)
        if ordinary(wait) and wait==true and not painted then
            currentPath,mapRoute,travelDetail=nil,nil,nil
            routeStatus="planning"
            if frame and call(frame.IsShown,frame)==true then hide("fixed-lift-first-approach-pending","native transfer comparison") end
            return
        end
    end
    local published,publicationReason=true,nil
    if d.path.current71542Graph and not d.dualGap and not d.blankChart then
        published,publicationReason=call(AT.CheckPublishedDryWalk,d.path,d.quest,d.origin)
    end
    if (not ordinary(published) or published~=true) and not ((d.replacementInk or d.displayOnly) and atomic.current(oldPaint,d,false)) then
        -- A missing chart or an exact pose returning mid-check cannot
        -- publish a solve. Revalidate only the committed path for display.
        local front=atomic.committed
        if ordinary(publicationReason) and (publicationReason=="chart-gap" or publicationReason=="position-restored" or publicationReason=="inverse-gap" or publicationReason=="forward-gap")
            and front and front.snapshot and front.snapshot.path and front.snapshot.path.current71542Graph
            and front.map==d.origin.map and front.snapshot.selected and d.selected
            and ordinary(d.selected.map) and ordinary(d.selected.x) and ordinary(d.selected.y)
            and front.snapshot.selected.map==d.selected.map and front.snapshot.selected.x==d.selected.x
            and front.snapshot.selected.y==d.selected.y
            and front.atomicInk and front.atomicInk.source==origin and front.atomicInk.quest==quest then
            local t=front.atomicInk
            local marker=t.markerReceipt
            if atomic.holdFront(front,d,quest) then return nil,nil,nil,nil,nil,true end
            if (scopeWaypoint and t.source=="waypoint" or not scopeWaypoint and marker
                and rawequal(t.log.GetQuestObjectives,marker.reader)
                and call(atomic.objectiveRows,t.log,t.quest,marker.rows)==marker.rows)
                and atomic.tryCommitted(quest) then return end
        end
        painted,currentPath,routeStatus,arrival=nil,nil,"position",nil
        hide("published-route-receipt-failed","unproved")
        return
    end
    if d.path.sw71542 and call(AT.CheckSW71542,d.path,1453)~=true then
        painted,currentPath,routeStatus=nil,nil,"sw_stale"
        hide("surveyed-route-stale","unproved")
        return
    end
    if atomic.holdHiddenPair(oldPaint,d,quest,old,oldSource,origin) then return nil,nil,nil,nil,nil,true end
    if not watchedSwitch.miniReady() then
        -- A route is independent of the minimap that displays it. If the
        -- host changed during the full read, preserve both old fronts if
        -- their same ordinary owner and actual native old art still exist.
        -- Do not reparent or project from this partially read native host;
        -- the next complete refresh can establish its new positive pair.
        if frame and (not ordinary(Minimap) or not rawequal(frame.nqtHost,Minimap))
            and call(swNotice.moveOrdinaryFront,nil)=="held" then return nil,nil,nil,nil,nil,true end
        call(hide,"minimap-host-after-read","host unavailable or replaced")
        if meter then call(meter.Hide,meter) end
        minimapScale=nil
    end
    if not oldPaint and atomic.frontReady(atomic.committed,d,quest) then oldPaint=atomic.committed end
    local correction=oldPaint and oldPaint.snapshot and (d.atomicPending or d.path~=oldPaint.snapshot.path
        or oldPaint.minimapData and oldPaint.minimapData.origin
            and oldPaint.minimapData.origin.x==d.origin.x and oldPaint.minimapData.origin.y==d.origin.y)
    local retain=correction and minimapScale and atomic.current(oldPaint,d,false)
    local detour=not retain and correction and minimapScale and atomic.detourCurrent(oldPaint,d,quest)
    if detour then retain=true end
    local fixedLift=not retain and correction and minimapScale
        and oldPaint.snapshot.path and oldPaint.snapshot.path.genericApproach==true and d.path.transitLeg==true
        and atomic.fixedLiftReplacement(oldPaint,d,quest,pinOwner,pinEpoch,pinPoint,minimapScale,xLimit,yLimit,minimapMask,defaultRound)
    if fixedLift then retain=true end
    -- A recovered dual-gap route may never reach ordinary drawing
    -- without an independently validated atomic visual transaction.
    if (d.dualGap or d.blankChart or d.ownerGap) and not retain then
        if oldPaint and painted==oldPaint and atomic.freezeLast(oldPaint,quest) then return end
        if atomic.tryCommitted(quest) then return end
        painted,currentPath,mapRoute,travelDetail=nil,nil,nil,nil
        routeStatus=steadyStatus("position",d.origin.map)
        hide("gap-atomic-reproof-failed","unproved");return
    end
    -- A new, positively current signed same-goal result may be drawn into
    -- the spare pool even when its previous planner publication was
    -- withdrawn. The committed old receipt is independently revalidated.
    local committedReplacement,markerTransfer
    if not retain and minimapScale then
        committedReplacement,markerTransfer=atomic.committedReplacement(d,minimapScale,xLimit,yLimit,minimapMask,defaultRound)
        if committedReplacement then retain=true end
    end
    local frontReplacement=not retain and minimapScale and correction and oldPaint
        and oldPaint.snapshot.path~=d.path and d.path.current71542Graph==true and not d.path.caveLayered
        and d.selected and oldPaint.snapshot.selected and d.selected.map==d.origin.map
        and atomic.frontReady(oldPaint,d,quest) and call(AT.CheckPublishedDryWalk,d.path,quest,d.origin)==true
    if frontReplacement then retain=true end
    local persistentReplacement=not retain and minimapScale and atomic.presentation
        and atomic.presentation.path~=d.path and d.origin.map==atomic.presentation.map
        and d.path.current71542Graph==true and not d.path.caveLayered
        and call(AT.CheckPublishedDryWalk,d.path,quest,d.origin)==true
        and atomic.presentationCurrent(atomic.presentation)
    if persistentReplacement then retain=true end
    local switchReplacement=minimapScale and atomic.switchFront
        and d.origin.map==atomic.switchFront.r.map and d.path.current71542Graph==true and not d.path.caveLayered
        and call(AT.CheckPublishedDryWalk,d.path,quest,d.origin)==true
        and atomic.switchFrontCurrent(atomic.switchFront)
    if switchReplacement then retain=true end
    if retain then
        atomic.begin(d.path)
        if not (fixedLift or detour) and oldPaint and oldPaint.snapshot.path~=d.path then
            local previous,skipped=atomic.continuation(oldPaint,d)
            atomic.plan.previous=previous
            d.continues,d.skipped=previous,skipped
        end
    elseif correction and frame and call(frame.IsShown,frame)==true and oldPaint.snapshot.path~=d.path then
        local oldPath,oldGoal=oldPaint.snapshot.path,oldPaint.snapshot.selected
        -- A replacement can publish between the solver and the next usable
        -- minimap sample. Reprove the committed display BEFORE hide revokes
        -- its lease. This does not adopt the new path or publish a distance.
        if not minimapScale and oldPaint==atomic.committed and oldSource==origin
            and oldPaint.map==d.origin.map and oldGoal and d.selected
            and oldGoal.map==d.selected.map and oldGoal.x==d.selected.x and oldGoal.y==d.selected.y
            and oldPath and oldPath.current71542Graph and not oldPath.caveLayered
            and d.path.current71542Graph and not d.path.caveLayered
            and atomic.tryCommitted(quest) then return end
        -- Retire a replaced owner or known stale provider immediately.
        -- A layered suffix from the same source chain that cannot use the
        -- narrow atomic proof keeps the existing normal redraw behavior.
        local sameCave=oldPath and oldPath.caveLayered and d.path.caveLayered
            and oldPath.caveContext and rawequal(oldPath.caveContext,d.path.caveContext)
        if oldPaint.map~=d.origin.map or oldSource~=origin
            or not oldGoal or not d.selected or oldGoal.map~=d.selected.map
            or oldGoal.x~=d.selected.x or oldGoal.y~=d.selected.y
            or oldPath and oldPath.current71542Graph and not sameCave then
            hide("replacement-before-paint",(oldPaint.map~=d.origin.map or oldSource~=origin
                or oldGoal and d.selected and (oldGoal.map~=d.selected.map or oldGoal.x~=d.selected.x or oldGoal.y~=d.selected.y))
                and "positive owner/chart/target change" or "old dry proof unproved")
        end
    end
    -- Stage motion as well as route replacement. Unchanged strokes are shared
    -- read-only. Only the new projection is allowed to write spare regions.
    local progressBank=atomic.motionReady() and not atomic.plan and minimapScale and oldPaint and oldPaint.snapshot
        and oldPaint.snapshot.path==d.path and oldPaint.snapshot.quest==quest and oldPaint.map==d.origin.map
        and (d.path.current71542Graph or d.path.caveLayered) and not d.atomicPending
    if progressBank then atomic.begin(d.path) end
    local drawn,count,routeWait=pcall(walk,d,minimapScale,xLimit,yLimit,minimapMask)
    if not drawn then
        -- Ordinary progress updates reuse their existing strokes. A
        -- transient native write failure may safely retry that same
        -- current provider path in the same pulse, not clear it first.
        if not atomic.plan and oldPaint and d.path==oldPaint.snapshot.path
            and atomic.current(oldPaint,d,false) then
            drawn,count,routeWait=pcall(walk,d,minimapScale,xLimit,yLimit,minimapMask)
        end
        if not drawn then error(count) end
    end
    if d.blankXY and not atomic.plan and (painted~=oldPaint or currentPath~=d.path
        or not atomic.current(oldPaint,d,false,true)) then
        if painted==oldPaint then
            painted,mapRoute,travelDetail=nil,nil,nil
            routeStatus=steadyStatus("position",d.origin.map)
            hide("blank-xy-reproof-failed","unproved")
        end
        return
    end
    if routeWait=="corridor-hold" then
        if atomic.plan then atomic.abort() end
        if atomic.holdMovementDetour(oldPaint,d,quest) then return end
        -- Native owner/ground may have changed during the first proof.
        -- The wider movement preference never authorizes stale geometry.
        call(AT.ReplanQuestWalking,d.path)
        routeWait="corridor-replan"
    end
    if routeWait=="corridor-replan" or routeWait=="projection" then
        -- A solve request or unavailable new projection does not erase
        -- the existing route. The last physically valid pair is a
        -- front buffer only; the next signed solve must replace it.
        if atomic.plan then atomic.abort() end
        if atomic.holdFront(atomic.committed or oldPaint,d,quest,routeWait=="corridor-replan") then return nil,nil,nil,nil,nil,true end
        if oldPaint and atomic.holdDetour(oldPaint,d,quest) then return end
        painted=nil
        routeStatus=steadyStatus(routeWait,d.origin.map)
        if atomic.tryCommitted(quest) then return end
        hide("walk-projection-wait","unproved");return
    end
    if routeWait=="cave_end" then
        painted,currentPath,mapRoute,travelDetail,arrival=nil,nil,nil,nil,nil
        routeStatus=d.path.genericApproach and "objective_approach" or "cave_approach";hide("cave-approach-end","arrival");return
    end
    if routeWait=="sw_end" then
        painted,currentPath,mapRoute,travelDetail,arrival=nil,nil,nil,nil,nil
        routeStatus="sw_end"
        hide("surveyed-approach-end","arrival")
        return
    end
    if count==0 then
        painted,currentPath=nil,nil
        routeStatus=steadyStatus(d.path.gromgolApproach and "zeppelin_staging" or d.path.freewindApproach and "lift_staging" or d.caveStaging and "replan" or "arrival",d.origin.map)
        if routeStatus=="zeppelin_staging" and waypoint and d.selected and not d.recoveredOrigin
            and d.rawPlayerChart==d.origin.map then
            -- The first renderer decided the approach has ended. Tie
            -- that decision to its exact current manual placement; a
            -- same-point replacement cannot inherit this display scope.
            local p,o,chart=call(AT.GetSelectedUserWaypoint)
            local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
            if worldRetreadPoint(p) and p.map==d.selected.map and p.x==d.selected.x and p.y==d.selected.y
                and finite(epoch) and call(AT.DoesPublishedWaypointMatch,d.path,o,chart)==true then
                mapRoute={quest=quest,path=d.path,selected=d.selected,zeppelinStop={
                    maps=C_Map,character=AT.char,settings=AT.db,path=d.path,approach=d.path.gromgolApproach,
                    source=d.origin.map,goal={map=p.map,x=p.x,y=p.y},
                    epoch=epoch,nativeOwner=owner,openOwner=o,rawChart=chart}}
            end
        end
        hide("zero-walking-count","arrival or zero geometry"); return
    end
    if not mapRoute then
        if atomic.plan then atomic.abort() end
        if atomic.holdFront(atomic.committed or oldPaint,d,quest) then return nil,nil,nil,nil,nil,true end
        if oldPaint and atomic.holdDetour(oldPaint,d,quest) then return end
        painted=nil
        routeStatus=steadyStatus("replan",d.origin.map)
        if atomic.tryCommitted(quest) then return end
        hide("no-route-snapshot-after-walk","unproved"); return
    end
    routeStatus=steadyStatus(d.path.roadAware and "road" or "routed",d.origin.map)
    if not d.path.genericApproach and not d.blankChart and not d.ownerGap and not d.displayOnly then call(AT.NoteRouteNavigationResult,quest,d.origin.map,selectionSource,routeStatus) end
    local now=call(GetTime) or 0
    if not count and d.missingFacing and oldPaint and oldPaint==atomic.committed and atomic.pendingPaint(oldPaint,quest,"heading",d) then
        return nil,nil,nil,nil,nil,true
    end
    local minimapAt=count and now
    local pixelRotation,pixelCosine,pixelSine
    if count then pixelRotation,pixelCosine,pixelSine=d.rotating,d.cosine,d.sine end
    if not d.path.sw71542 and not count and not d.minimapProjection and painted and not (painted.bodyX or painted.cornerX or painted.shortVisible) and painted.snapshot.path==d.path
        and painted.map==d.origin.map and painted.minimapAt and now-painted.minimapAt<=1.25
        and heldMinimapProjectionMatches(painted) then
        pixelRotation,pixelCosine,pixelSine=painted.minimapRotating,painted.minimapCosine,painted.minimapSine
        minimapAt=painted.minimapAt
        minimapScale,xLimit,yLimit,minimapMask,defaultRound=painted.minimapScale,painted.xLimit,painted.yLimit,painted.minimapMask,painted.defaultRound
    end
    painted={snapshot=mapRoute,detail=travelDetail,status=routeStatus,map=d.origin.map,at=now,minimapAt=minimapAt,faction=routeFaction(),
        minimapScale=minimapScale,xLimit=xLimit,yLimit=yLimit,minimapMask=minimapMask,defaultRound=minimapAt and defaultRound==true or nil,minimapData=count and d or nil,
        coldGround=d.coldGround,minimapRotating=pixelRotation,minimapCosine=pixelCosine,minimapSine=pixelSine,
        bodyX=d.bodyPainted and d.bodyX or nil,bodyY=d.bodyPainted and d.bodyY or nil,
        minimapSegment=d.minimapSegment,minimapFraction=d.minimapFraction,minimapRecovering=d.minimapRecovering,
        shortCharacter=finite(d.freshX) and AT.char or nil,shortSettings=finite(d.freshX) and AT.db or nil,
        shortProven=d.shortProven,shortVisible=d.shortProven~=nil}
    if count then
        if waypoint then
            local _,epoch=call(AT.GetSignedOverviewPinEpoch)
            painted.minimapEpoch=epoch
            painted.pinClearSeed=watchedSwitch.pinClearSeed(d,oldPaint,epoch)
        elseif scopeTurnIn and selectionSource=="turn-in" then
            painted.readyItem=watchedSwitch.seedReadyItem(d,oldPaint,quest)
            painted.readyItemChecked=true
        end
        painted.turn,painted.turnBasis=localPinTurn(d,oldPaint,painted.faction)
        if painted.turn then painted.turnSeenAt=lastRefreshAt end
    end
    if d.metricWitness and not d.metricWitness() then
        mapRoute,painted,travelDetail=nil,nil,nil
        routeStatus="position_conflict"
        hide("metric-witness-failed","unproved");return
    end
    if not count then
        if oldPaint and atomic.holdDetour(oldPaint,d,quest) then return end
        atomic.abort()
        if atomic.holdFront(atomic.committed or oldPaint,d,quest) then return nil,nil,nil,nil,nil,true end
        -- World-map progress continues; retain the last minimap geometry
        -- only briefly when rotation data, not the whole path, drops out.
        if not minimapAt and not atomic.tryCommitted(quest) then
            -- A fresh camera sample is required. Keep the previous cadence for
            -- one beat only, without carrying over geometry or plan authority.
            if painted and oldPaint and oldPaint.minimapAt and oldPaint.snapshot
                and oldPaint.snapshot.path==d.path and oldPaint.snapshot.quest==quest
                and oldPaint.map==d.origin.map and not minimapScale then
                painted.recheckProjection=true
            end
            hide("no-minimap-projection","unproved")
        end
        return
    end
    if atomic.plan then
        local function valid()
            if progressBank then
                return scopeQuest==quest and currentPath==d.path and painted and painted.snapshot==mapRoute
                    and mapRoute and mapRoute.path==d.path and atomic.bankCurrent()
                    and (not d.blankXY or atomic.current(oldPaint,d,false,true))
            end
            if switchReplacement then
                return currentPath==d.path and painted and painted.snapshot==mapRoute and atomic.bankCurrent()
                    and atomic.switchFrontCurrent(atomic.switchFront)
                    and call(AT.CheckPublishedDryWalk,d.path,quest,d.origin)==true
            end
            if persistentReplacement then
                return currentPath==d.path and painted and painted.snapshot==mapRoute and atomic.bankCurrent()
                    and atomic.presentationCurrent(atomic.presentation)
                    and call(AT.CheckPublishedDryWalk,d.path,quest,d.origin)==true
            end
            if frontReplacement then
                return currentPath==d.path and atomic.frontReady(oldPaint,d,quest)
                    and call(AT.CheckPublishedDryWalk,d.path,quest,d.origin)==true
            end
            if committedReplacement then return call(committedReplacement)==true end
            if fixedLift then return call(fixedLift)==true end
            if detour then
                if not atomic.detourCurrent(oldPaint,d,quest) then return false end
                if d.path.caveLayered then return call(AT.IsCavePathCurrent,d.path)==true end
                return d.path.current71542Graph==true and call(AT.CheckPublishedDryWalk,d.path,d.quest,d.origin)==true
            end
            if not atomic.current(oldPaint,d,false) then return false end
            if d.path.caveLayered then return call(AT.IsCavePathCurrent,d.path)==true end
            return d.replacementInk~=nil or d.displayOnly==true or d.dualGap==true or d.blankChart~=nil or d.ownerGap~=nil or call(AT.CheckPublishedDryWalk,d.path,d.quest,d.origin)==true
        end
        local plan=atomic.plan
        local repeatDry=oldPaint and d.path==oldPaint.snapshot.path and d.path.current71542Graph==true
            and not d.path.caveLayered and (not d.atomicPending or d.markerGap~=nil or d.blankXY~=nil or d.blankChart~=nil or d.ownerGap~=nil)
        local ok,committed=pcall(atomic.commit,count,valid,repeatDry)
        if not ok or not committed then
            local retry=not atomic.retiring and valid()
            retry=atomic.abort() and retry
            if retry then
                -- Retry exactly the recorded draw, not the provider.
                -- The old ink stays visible throughout transient native
                -- anchor/style failures, even while the player advances.
                atomic.begin();atomic.plan=plan
                ok,committed=pcall(atomic.commit,count,valid)
            end
            if not ok or not committed then
                if detour and atomic.holdDetour(oldPaint,d,quest) then return end
                local canRetain=not atomic.retiring and atomic.current(oldPaint,d,true)
                canRetain=atomic.abort() and canRetain
                if markerTransfer and atomic.holdMarkerTransfer(oldPaint,quest,committedReplacement) then
                    return nil,nil,nil,nil,nil,true
                end
                if canRetain then
                    painted,mapRoute,travelDetail,routeStatus=oldPaint,oldPaint.snapshot,oldPaint.detail,oldPaint.status
                    return
                end
                if atomic.holdFront(atomic.committed or oldPaint,d,quest) then return nil,nil,nil,nil,nil,true end
                if progressBank and not atomic.retiring and oldPaint==atomic.committed
                    and painted and painted.minimapData==d and painted.snapshot==mapRoute
                    and currentPath==d.path and routeStatus=="routed" then
                    -- Reuse the untouched pair only as pixels. No distance, new trim or solve.
                    painted=oldPaint
                    if atomic.pendingPaint(oldPaint,quest,"motion",d) then return nil,nil,nil,nil,nil,true end
                end
                -- No surviving native projection can authorize a
                -- world snapshot after a failed mid-commit provider or
                -- owner check. Retire display state, not the private solve.
                painted,mapRoute,travelDetail=nil,nil,nil
                routeStatus=steadyStatus("position",d.origin.map)
                if atomic.tryCommitted(quest) then return end
                hide("atomic-commit-and-recovery-failed","unproved")
                return
            end
        end
    else
        clearLines(count+1)
        if not AT.RoutePhysicalPending and (not atomic.chartRoundoff or call(frame.IsShown,frame)~=true) then frame:Show() end
    end
    if markerTransfer and AT.routeInkPair and AT.routeInkPair.path==d.path then AT.routeInkPair.markerTransfer=true end
    if d.continues and mapRoute and mapRoute.path==d.path then mapRoute.previousInkPath=d.continues end
    if not AT.RoutePhysicalPending then atomic.capture(painted,d) end
    if AT.routeInkPair and switchReplacement and atomic.switchFront then
        AT.routeInkPair.frontPrevious,AT.routeInkPair.frontNext=atomic.switchFront.p,painted
        AT.routeInkPair.switchFront=atomic.switchFront
    elseif AT.routeInkPair and oldPaint and oldPaint==atomic.committed then
        AT.routeInkPair.frontPrevious,AT.routeInkPair.frontNext=oldPaint,painted
    elseif not AT.RoutePhysicalPending then
        atomic.recordCommitted(painted)
    end
    watchedSwitch.diag.show(count,d.path,"full",d.origin.map,d.selected,now)
end

-- A town waypoint near the other side of a wall is not an arrival if
-- an independently verified walking route still has a detour left.
function AT.GetWaypointWalkingDistance(point)
    if type(point)~="table" or not scopeWaypoint or not mapRoute or not travelDetail then return end
    if mapRoute.path.sw71542 or mapRoute.path.genericApproach then return end
    local p=mapRoute.selected
    if p and p.map==point.map and p.x==point.x and p.y==point.y and not mapRoute.path.freewindApproach and not mapRoute.path.gromgolApproach then
        return travelDetail.remain
    end
end

-- Read only at an accepted stitched quest click. A matching quest
-- choice without both currently published route surfaces is not enough.
function AT.GetStitchedQuestObjectivePaint(quest,map,u,v)
    local p=painted
    local s=p and p.snapshot
    local d=p and p.minimapData
    local goal=s and s.selected
    if not (finite(quest) and routeStatus=="routed" and statusQuest==quest and scopeQuest==quest
        and selectionSource=="hud" and not (scopeTurnIn or scopeGuide or scopeWaypoint or positionLost)
        and p and d and s==mapRoute and s.path~=nil and s.path==currentPath
        and p.map==map and d.rawPlayerChart==map and d.path==s.path
        and not (p.coldGround or d.coldGround or d.recoveredOrigin or d.metricWitness or s.caveStaging)
        and goal and goal.map==map and goal.x==u and goal.y==v
        and call(frame and frame.IsShown,frame)==true
        and call(AT.GetWorldRouteDisplayStatus)=="walking path (OpenMap)") then return end
    return s.path
end

local gpsDiagnosticKey={}
function AT.GetQuestRouteStatus(key,diagnostic)
    if AT.RoutePhysicalPending then
        local q=call(AT.GetWalkingNavigationID)
        return "loading",finite(q) and q or nil,"Route replacement pending"
    end
    if eventPending and routeStatus=="routed" and painted and painted.snapshot and painted.snapshot.path
        and painted.snapshot.path.current71542Graph then
        local q,source=call(AT.GetWalkingNavigationID)
        if finite(q) and q~=statusQuest and (q==-1 and source=="waypoint" or q>0 and watchedSwitch.ink.questSource(source)) then
            return "loading",q,"Route replacement pending"
        end
    end
    if padOpenWake.taxiPaused then return "not_walking",nil,"Taxi flight: route planning paused" end
    if key~=gpsDiagnosticKey then diagnostic=nil end
    local m=scopeWaypoint and metaFor(statusQuest) or metadata and metadata.quest==statusQuest and metadata or nil
    local location=m and (m.recordedArea and selectionSource=="selected" and routeStatus=="routed"
        and not (scopeWaypoint or scopeTurnIn or scopeGuide) and "recorded objective area" or m.source) or "unavailable"
    -- The explicit GPS read just refreshed the published route. Its accepted
    -- recorded backup can differ from the native metadata without moving it.
    if diagnostic and location=="native quest coordinates" and selectionSource=="selected" and routeStatus=="routed"
        and not (scopeWaypoint or scopeTurnIn or scopeGuide) and statusQuest==scopeQuest
        and mapRoute and mapRoute.quest==statusQuest and painted and painted.snapshot==mapRoute
        and painted.status=="routed" and mapRoute.path==currentPath and currentPath
        and currentPath.observedApproach==true and not currentPath.nearbyApproach and currentPath.roadAware==false then
        local receipt=diagnostic.recordedBackup
        local goal=mapRoute.selected
        if receipt and rawequal(receipt.path,currentPath) and receipt.quest==statusQuest
            and rawequal(receipt.character,AT.char) and rawequal(receipt.settings,AT.db) and rawequal(receipt.maps,C_Map)
            and goal and rawequal(goal,receipt.target) and m.map==receipt.native.map
            and m.x==receipt.native.x and m.y==receipt.native.y then
            location="recorded objective area (fallback)"
        end
    end
    local city=call(AT.ReadCityApproachVisual)
    local details=string.format("quest source: %s; location: %s; distance: %s; minimap: %s%s",
        selectionSource or "none",location,city and "verified city approach length; final connector unverified" or distanceSource or "unavailable",
        call(frame and frame.IsShown,frame)==true and (city and "city approach only" or "walking path") or "hidden",drawFailure and ("; rendering error: " .. drawFailure) or "")
    if routeStatus=="routed" and currentPath and currentPath.current71542Approach then
        details=details.."; final step to objective not verified"
    end
    local worldDisplay=call(AT.GetWorldRouteDisplayStatus)
    if ordinary(worldDisplay) and type(worldDisplay)=="string" then details=details.."; world map: "..worldDisplay end
    local input,rawChart,verified=call(AT.GetWaypointInputStatus,diagnostic)
    if ordinary(input) and type(input)=="string" then
        details=details.."; pin: "..input..(finite(rawChart) and (" #"..rawChart) or "")
        if scopeWaypoint and m and finite(m.map) and m.map~=rawChart then details=details.." Ã¢â€ â€™ #"..m.map end
    end
    if routeStatus=="routed" and scopeWaypoint and mapRoute and mapRoute.path and mapRoute.path.swApproach then
        return "sw_approach",nil,details,selectionSource
    end
    return routeStatus,not scopeWaypoint and statusQuest or nil,details,selectionSource,
        routeStatus=="provider_missing" and selectionSource=="waypoint" and verified==true and diagnostic and diagnostic.build or nil
end
-- Only the exposed quest-arrow artwork on the minimap is eligible. Do not
-- toggle quest tracking, replace a shared blip sheet, or touch the player arrow.
local hiddenQuestArrows=setmetatable({},{__mode="k"})
local function stockQuestArrow(art)
    if not ordinary(art) or not art or not ordinary(Minimap) then return end
    if call(art.GetParent,art)~=Minimap or call(Minimap.IsForbidden,Minimap)==true
        or call(art.IsForbidden,art)==true or call(art.IsProtected,art)==true then return end
    local atlas=call(art.GetAtlas,art)
    if ordinary(atlas) and type(atlas)=="string" and atlas:lower()=="minimap-questarrow" then return true end
    local path=call(art.GetTexture,art)
    if not ordinary(path) or type(path)~="string" then return false end
    path=path:lower():gsub(string.char(92),"/")
    return path=="interface/minimap/minimap-questarrow" or path=="interface/minimap/minimap-questarrow.blp"
end
local function updateStockQuestArrow()
    if not padOpenWake.miniReadable(Minimap) or call(InCombatLockdown)==true then return end
    local active=not watchedSwitch.frozenInk and not scopeWaypoint and not scopeGuide and finite(statusQuest) and
        (call(frame and frame.IsShown,frame)==true)
    for art,prior in pairs(hiddenQuestArrows) do
        if not active or not stockQuestArrow(art) then
            if call(art.IsForbidden,art)~=true and call(art.IsProtected,art)~=true and call(art.GetAlpha,art)==0 then
                call(art.SetAlpha,art,prior)
            end
            hiddenQuestArrows[art]=nil
        end
    end
    if not active or type(Minimap.GetRegions)~="function" or call(Minimap.IsForbidden,Minimap)==true then return end
    for _,art in ipairs({Minimap:GetRegions()}) do
        if stockQuestArrow(art) then
            local alpha=call(art.GetAlpha,art)
            if finite(alpha) and alpha>0 and type(art.SetAlpha)=="function" and pcall(art.SetAlpha,art,0)
                and call(art.GetAlpha,art)==0 then hiddenQuestArrows[art]=alpha end
        end
    end
end

-- Route painting may encounter a temporarily unavailable native region or
-- callback. Withdraw only the failed display; keep the solver and native
-- navigation owner intact for the next ordinary paced reconciliation.
function padOpenWake.routePaintFailed(err)
    refreshing=nil
    padOpenWake.taxiIdle=nil
    if ordinary(err) and call(watchedSwitch.ink.holdLastFront,scopeQuest)==true then
        if meter then call(meter.Hide,meter) end
        return
    end
    if ordinary(err) and not watchedSwitch.ink.retiring and scopeQuest and not watchedSwitch.ink.plan
        and call(watchedSwitch.ink.tryCommitted,scopeQuest)==true then
        local visual=watchedSwitch.displayGap
        watchedSwitch.displayGap=nil
        if meter then call(meter.Hide,meter) end
        if not visual or call(visual.metricWitness)==true then
            local bank=watchedSwitch.ink.committed
            if call(AT.HasCommittedWorldPaint,bank and bank.snapshot,scopeQuest)~=true then
                call(AT.HideWorldQuestRoute,"world chart unavailable after interrupted refresh")
            end
            return
        end
    end
    if ordinary(err) and watchedSwitch.ink.holdPresentation("draw-exception","native or source failure") then
        if meter then call(meter.Hide,meter) end
        return
    end
    painted,mapRoute,travelDetail,metadata=nil,nil,nil,nil
    routeStatus,distanceSource="position",nil
    dunemaulDisplayMuted=nil
    if ordinary(err) and type(err)=="string" then drawFailure=err:sub(1,140) end
    watchedSwitch.diag.drop("outer-refresh-failed","native or source failure")
    local function withdrawOwn(widget)
        if not widget then return end
        call(function() widget:Hide() end)
        -- A refusing own-region hide must not leave a stale route visible.
        -- This is the existing alpha property of our own painter only.
        if call(function() return widget:IsShown() end)~=false then
            call(function() widget:SetAlpha(0) end)
        end
    end
    withdrawOwn(frame);withdrawOwn(meter)
    call(AT.HideWorldQuestRoute,"position unavailable")
    call(AT.UpdateVisibleRouteModeLease,nil,padOpenWake.stockChartProof)
end
function padOpenWake.finishRetiredNativeRefresh(epoch,perf)
    if epoch==padOpenWake.nativeRetireEpoch then return false end
    -- A native update can be delivered by a native callback while a
    -- previous draw is on the stack. Never let that old stack restore
    -- its private path, overlay, meter, ferry card, or arrow afterward.
    call(AT.CancelIntegratedTransit)
    local ink=watchedSwitch.ink
    local wake=ink.pinSwitchWake
    ink.pinSwitchWake=nil
    if wake and ink.switchFront==wake then
        if AT.routeInkPair then ink.settlePair() end
        if ink.switchFrontCurrent(wake)==true then
            call(AT.CancelQuestWalking)
            painted,currentPath,cursor,projected,currentProjectionMap=nil,nil,nil,nil,nil
            mapRoute,travelDetail,distanceSource,arrival,metadata=nil,nil,nil,nil,nil
            lastWalkAt,lastWalkMap,autoPaintPending,taskArrivalAt,projectionWaitAt=nil,nil,nil,nil,nil
            watchedSwitch.frozenInk=true;routeStatus="loading"
            if meter then call(meter.Hide,meter) end
            if perf then call(AT.PerfEnd,"Quest route",perf) end
            return true
        end
    end
    stopRoute("native-pin-retired-during-refresh")
    routeStatus="position"
    if perf then call(AT.PerfEnd,"Quest route",perf) end
    return true
end
function padOpenWake.refreshBody(periodic,diagnostic)
    local nativeEpoch=padOpenWake.nativeRetireEpoch
    if padOpenWake.pending then padOpenWake.clear() end
    lastRefreshAt=call(GetTime)
    local perf=call(AT.PerfBegin)
    distanceSource,drawFailure,watchedSwitch.travelCardDraw,watchedSwitch.frozenInk=nil,nil,nil,nil
    watchedSwitch.displayGap=nil
    local ok,err,blockedOwner,blockedEpoch,blockedPin,gapVisual,holdPair = pcall(draw,diagnostic)
    gapVisual=gapVisual or watchedSwitch.displayGap
    watchedSwitch.displayGap=nil
    if watchedSwitch.ink.plan then watchedSwitch.ink.abort() end
    if padOpenWake.finishRetiredNativeRefresh(nativeEpoch,perf) then return end
    local cardDraw=ok and watchedSwitch.travelCardDraw
    watchedSwitch.travelCardDraw=nil
    if not ok then
        if ordinary(err) and type(err)=="string" then drawFailure=err:sub(1,140) end
        if ordinary(err) and call(watchedSwitch.ink.holdLastFront,scopeQuest)==true then
            ok,err,blockedOwner,blockedEpoch,blockedPin,holdPair=true,nil,nil,nil,nil,true
        elseif ordinary(err) and call(watchedSwitch.ink.tryCommitted,scopeQuest)==true then
            gapVisual=watchedSwitch.displayGap
            watchedSwitch.displayGap=nil
            ok,err,blockedOwner,blockedEpoch,blockedPin=true,nil,nil,nil,nil
        else
            routeStatus,mapRoute="position",nil; watchedSwitch.cityApproach=nil; hide("draw-exception","native or source failure")
        end
    end
    local headingBlocked
    local revoked=watchedSwitch.latestHeadingRevoked
    if revoked then
        local goal=mapRoute and mapRoute.selected
        local rotating=rotateEnabled()
        local ok,angle=pcall(GetPlayerFacing)
        if scopeQuest~=revoked.quest or selectionSource~=revoked.source
            or ordinary(goal) and type(goal)=="table" and finite(goal.map) and frac(goal.x,goal.y) and (goal.map~=revoked.map or goal.x~=revoked.x or goal.y~=revoked.y)
            or ordinary(rotating) and (rotating==false or rotating==true and ok and ordinary(angle) and finite(angle)) then
            watchedSwitch.latestHeadingRevoked=nil
        else
            -- Never republish the old same-goal distance/world trim
            -- while the last-render angle receipt is revoked.
            mapRoute,travelDetail=nil,nil
            headingBlocked=true
        end
    end
    local distanceOK,yards,estimated,direct,nearUnverified,blockedUnverified,serviceDirection=
        pcall(distanceStatus,err,blockedOwner,blockedEpoch,blockedPin)
    if not distanceOK or headingBlocked then yards=nil end
    local mute=routeStatus=="routed" and selectionSource=="selected" and statusQuest==5863
        and not (scopeTurnIn or scopeGuide or scopeWaypoint) and mapRoute
        and call(AT.IsDunemaulDisplayMuted,mapRoute.path)==true or false
    if dunemaulDisplayMuted==nil or mute~=(dunemaulDisplayMuted==true) then
        dunemaulDisplayMuted=mute
        if mute then watchedSwitch.diag.drop("dunemaul-display-muted","intentional native display mode") end
        if frame then frame:SetAlpha(mute and 0 or 1) end
        if meter then meter:SetAlpha(mute and 0 or 1) end
    end
    if meter and (AT.RoutePhysicalPending or not padOpenWake.miniReady()) then call(meter.Hide,meter)
    else pcall(drawMeter,yards,estimated,direct,nearUnverified,blockedUnverified,serviceDirection) end
    pcall(padOpenWake.meterCoexistence)
    pcall(updateStockQuestArrow)
    if padOpenWake.finishRetiredNativeRefresh(nativeEpoch,perf) then return end
    -- Share one same-pulse visibility read. Only terminal idle consumers
    -- can omit their otherwise unused quest fallback, not their pin reads.
    local idle=periodic and routeStatus=="no_quest" and statusQuest==nil and mapRoute==nil
        and call(AT.CaptureClosedIdleRouteLookup)
    if routeStatus=="position_conflict" then
        if AT.HidePinnedFerryCard then pcall(AT.HidePinnedFerryCard) end
    elseif AT.UpdatePinnedFerryCard then
        if idle then pcall(AT.UpdatePinnedFerryCard,routeStatus,statusQuest,idle)
        else pcall(AT.UpdatePinnedFerryCard,routeStatus,statusQuest,nil,cardDraw) end
    end
    local preservePair=ok and watchedSwitch.frozenInk and not mapRoute and not gapVisual
        and painted and painted.snapshot and (WorldMapFrame and call(WorldMapFrame.IsVisible,WorldMapFrame)==false
            or call(AT.HasWorldRouteBank,painted.snapshot.path,statusQuest)==true
            or call(AT.RequiresWorldRouteReplacement,statusQuest)==true)
    if not mapRoute and watchedSwitch.frozenInk and watchedSwitch.ink.switchFront
        and call(watchedSwitch.ink.switchFrontCurrent,watchedSwitch.ink.switchFront)==true then preservePair=true end
    if AT.RenderWorldQuestRoute and not (ok and holdPair) and not preservePair then
        local visual=mapRoute
        if not visual and ok and not headingBlocked and watchedSwitch.frozenInk and gapVisual
            and routeStatus=="routed" and gapVisual.quest==statusQuest then visual=gapVisual end
        local proof=mapRoute and mapRoute.worldRetread
        if proof and routeStatus=="routed" and call(worldRetreadPaint,mapRoute,proof)==true then
            visual={path=mapRoute.path,selected=mapRoute.selected,quest=mapRoute.quest,
                segment=proof.segment,fraction=proof.fraction,caveStaging=mapRoute.caveStaging,
                stockQuestSnapshot=proof.questOwner and mapRoute or nil}
        end
        local mapOK,mapError
        if idle then mapOK,mapError=pcall(AT.RenderWorldQuestRoute,routeStatus,statusQuest,visual,idle)
        else mapOK,mapError=pcall(AT.RenderWorldQuestRoute,routeStatus,statusQuest,visual) end
        if mapOK and mapError==false and visual and visual.metricWitness then
            -- A late ownership change detected by the world canvas must
            -- not leave its earlier supplemental-scale minimap visible.
            mapRoute,painted,travelDetail=nil,nil,nil
            routeStatus="position_conflict"
            hide("world-metric-witness-rejected","unproved")
        end
        if not mapOK and ordinary(mapError) and type(mapError)=="string" then
            drawFailure="world map: " .. mapError:sub(1,125)
        end
        if not mapOK and AT.HideWorldQuestRoute and not (AT.routeInkPair and AT.routeInkPair.rollback) then
            local held=false
            if ordinary(mapError) and routeStatus=="routed" and visual and visual.path and visual.path.current71542Graph then
                local positioned,x,y,z,world=pcall(UnitPosition,"player")
                if positioned and finite(x) and finite(y) and finite(z) and finite(world) then
                    held=call(AT.HasCommittedWorldPaint,visual,statusQuest)==true
                else
                    hide("world-error-unverified-position","position unavailable")
                end
            end
            if not held then pcall(AT.HideWorldQuestRoute) end
        end
    end
    if padOpenWake.finishRetiredNativeRefresh(nativeEpoch,perf) then return end
    local alternate=watchedSwitch.ink.ordinaryAlternate
    if alternate and alternate.coord:hasRetired() then alternate.coord:drain() end
    if AT.RoutePhysicalPending and call(AT.IsOrdinaryRouteWorldClosed,AT.RoutePhysicalPending.oldWorld)==true then
        if mapRoute then call(AT.PromoteOrdinaryRoutePhysicalFront,mapRoute,nil)
        elseif watchedSwitch.cityApproach then call(AT.PromoteOrdinaryCityPhysicalFront,watchedSwitch.cityApproach,nil) end
    end
    if AT.RoutePhysicalPending then
        routeStatus="loading";mapRoute,travelDetail,metadata,distanceSource=nil,nil,nil,nil
        if meter then call(meter.Hide,meter) end
    end
    watchedSwitch.finishCityApproach()
    if mapRoute and mapRoute.path and mapRoute.path.sw71542
        and call(AT.CheckSW71542,mapRoute.path,1453)~=true then
        mapRoute,painted,travelDetail,currentPath=nil,nil,nil,nil
        routeStatus,distanceSource="sw_stale",nil
        if meter then meter:Hide() end
        hide("surveyed-route-postdraw-stale","unproved")
        call(AT.HideWorldQuestRoute,"no walking geometry")
    end
    swNotice.watchBoarding(routeStatus=="routed" and currentPath and currentPath.sw71542
        and mapRoute and rawequal(mapRoute.path,currentPath) or false)
    if perf then call(AT.PerfEnd,"Quest route",perf) end
end
-- Current Forever has a separate flight timer/travel coordinator. Once
-- the ordinary route renderer has positively withdrawn walking ink on a
-- taxi, there is nothing to solve, trim or repaint every .3s. Retain an
-- exact native ride receipt for cheap poll-time checks; all explicit and
-- native event refreshes still execute normally, and landing/host/zone
-- changes fall through immediately. The legacy surveyed taxi receipts
-- are deliberately outside this current-build optimization.
function padOpenWake.taxiBuild()
    local version,build=call(GetBuildInfo)
    return ordinary(version) and ordinary(build) and version=="1.60.1"
        and (build=="71619" or build==71619)
end
function padOpenWake.airborneState()
    local taxi=call(UnitOnTaxi,"player")
    if not ordinary(taxi) then return end
    if taxi==true then return "taxi" end
    local flying=call(IsFlying)
    if not ordinary(flying) then return end
    if taxi==false and flying==true then return "flight" end
    if taxi==false and flying==false then return "ground" end
end
function padOpenWake.captureTaxiIdle()
    local mode=padOpenWake.airborneState()
    local old=padOpenWake.taxiMemoryRide
    if mode=="ground" or not padOpenWake.taxiBuild() then
        padOpenWake.taxiIdle,padOpenWake.taxiMemoryRide=nil,nil
        return
    end
    if (mode~="taxi" and mode~="flight") or (routeStatus~="not_walking" and routeStatus~="no_quest")
        or painted or mapRoute or not AT.char or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false then
        padOpenWake.taxiIdle=nil;return
    end
    local maps=C_Map
    if not ordinary(maps) or type(maps)~="table" or not ordinary(Minimap) or not ordinary(WorldMapFrame) then
        padOpenWake.taxiIdle=nil;return
    end
    local chart=call(maps.GetBestMapForUnit,"player")
    local now,guid=call(GetTime),call(UnitGUID,"player")
    if not finite(chart) or not finite(now) or not ordinary(guid) or type(guid)~="string" or guid=="" then
        padOpenWake.taxiIdle=nil;return
    end
    if not old or old.guid~=guid or old.owner~=AT.char or old.settings~=AT.db or old.mode~=mode then
        -- The ordinary renderer has just cancelled the walking solve.
        -- Release only derived walking state/caches, once per ride.
        currentPath=nil
        call(AT.ReleaseCaveWalkingCaches)
        call(AT.ReleaseBundledWalkingCaches)
        padOpenWake.taxiMemoryRide={guid=guid,owner=AT.char,settings=AT.db,mode=mode}
    end
    local open=WorldMapFrame and call(WorldMapFrame.IsVisible,WorldMapFrame)
    if not ordinary(open) then padOpenWake.taxiIdle=nil;return end
    padOpenWake.taxiIdle={at=now,guid=guid,owner=AT.char,settings=AT.db,maps=maps,chart=chart,
        taxi=UnitOnTaxi,flying=IsFlying,mode=mode,readChart=maps.GetBestMapForUnit,nav=AT.GetWalkingNavigationID,
        mini=Minimap,world=WorldMapFrame,visible=open==true,
        status=routeStatus,quest=statusQuest,source=selectionSource}
end
function padOpenWake.taxiIdleCurrent()
    local r=padOpenWake.taxiIdle
    if not r or eventPending or refreshing or padOpenWake.pending or not padOpenWake.taxiBuild()
        or not ordinary(C_Map) or not ordinary(Minimap) or not ordinary(WorldMapFrame)
        or not rawequal(r.owner,AT.char) or not rawequal(r.settings,AT.db)
        or not rawequal(r.maps,C_Map) or not rawequal(r.taxi,UnitOnTaxi) or not rawequal(r.flying,IsFlying)
        or not rawequal(r.readChart,C_Map and C_Map.GetBestMapForUnit)
        or not rawequal(r.nav,AT.GetWalkingNavigationID)
        or not rawequal(r.mini,Minimap) or not rawequal(r.world,WorldMapFrame)
        or r.status~=routeStatus or r.quest~=statusQuest or r.source~=selectionSource
        or painted or mapRoute then return false end
    local mode=padOpenWake.airborneState()
    local guid,chart=call(UnitGUID,"player"),call(r.readChart,"player")
    if mode~=r.mode or not ordinary(guid) or guid~=r.guid
        or not finite(chart) or chart~=r.chart then return false end
    local open=WorldMapFrame and call(WorldMapFrame.IsVisible,WorldMapFrame)
    if not ordinary(open) then return false end
    local visible=open==true
    local now=call(GetTime)
    return visible==r.visible and finite(now) and now>=r.at and now-r.at<(visible and 1.5 or 5)
end
refresh=function(periodic,diagnostic)
    if refreshing or padOpenWake.pauseTerrainRoute() or AT.routeInkPair then return end
    watchedSwitch.diag.phase=periodic and "poll" or "event-full"
    watchedSwitch.diag.guard,watchedSwitch.diag.guardFirst=nil,nil
    watchedSwitch.diag.bodyState,watchedSwitch.diag.stockState,watchedSwitch.diag.floorState=nil,nil,nil
    watchedSwitch.diag.nativeTarget,watchedSwitch.diag.pinEpoch,watchedSwitch.diag.targetConflict=nil,nil,nil
    refreshing=true
    local ok,err=pcall(padOpenWake.refreshBody,periodic,diagnostic)
    watchedSwitch.ink.settlePair()
    refreshing=nil
    if not ok then padOpenWake.routePaintFailed(err);return end
    call(watchedSwitch.ink.capturePresentation)
    call(AT.UpdateVisibleRouteModeLease,periodic==true and mapRoute or nil,padOpenWake.stockChartProof)
    call(padOpenWake.captureTaxiIdle)
end

local function enabled()
    return AT.db and AT.db.enabled~=false
end

local function wantRoute()
    return enabled() and AT.db.showQuestRoute~=false
end

stopRoute=function(reason)
    if AT.RoutePhysicalPending then
        watchedSwitch.ink.revokeOrdinaryFront("disabled")
        watchedSwitch.ink.revokeOrdinaryFront("taxi")
        watchedSwitch.ink.revokeOrdinaryFront("owner-retired")
        -- A positive instance transition stops normal draws before their
        -- incompatibility gate runs. Retire detached art here as well.
        if reason=="terrain context unavailable" and call(IsInInstance)==true then
            watchedSwitch.ink.revokeOrdinaryFront("incompatible")
        end
    end
    padOpenWake.taxiIdle,padOpenWake.taxiMemoryRide,padOpenWake.autoChartHold=nil,nil,nil
    swNotice.watchBoarding(false)
    if AT.RevokeSW71542 then AT.RevokeSW71542() end
    watchedSwitch.emptyCredit=nil
    watchedSwitch.pending,watchedSwitch.wake,watchedSwitch.list=nil,nil,nil
    autoPaintPending,handedOffPose,indoorAuto,exteriorWake,delayedTaxiChart,delayedSelectedTaxi=nil,nil,nil,nil,nil,nil
    setTaxiRouteReceipts(nil)
    setIndoorPinReceipt(nil)
    setVehiclePinReceipt(nil)
    if AT.ResetNativeWaypointArrival then AT.ResetNativeWaypointArrival() end
    if AT.CancelQuestWalking then AT.CancelQuestWalking() end
    if AT.ReleaseBundledWalkingCaches then AT.ReleaseBundledWalkingCaches() end
    call(AT.ReleaseCaveWalkingCaches)
    currentPath,cursor,projected,currentProjectionMap=nil,nil,nil,nil
    arrival,scopeQuest,scopeTurnIn,scopeGuide,scopeWaypoint,positionLost=nil,nil,nil,nil,nil,nil
    painted,trimSegment,trimFraction,taskArrivalAt,projectionWaitAt=nil,nil,nil,nil,nil
    lastWalkAt,lastWalkMap,metadata,travelDetail,measure,mapRoute=nil,nil,nil,nil,nil,nil
    statusQuest,selectionSource,distanceSource,drawFailure,newFocusPose,worldRetread=nil,nil,nil,nil,nil,nil
    routeStatus="disabled"
    lastRefreshAt=nil
    hide(reason or "route-stop","explicit route retirement")
    if meter then meter:Hide() end
    if dunemaulDisplayMuted then
        dunemaulDisplayMuted=false
        if frame then frame:SetAlpha(1) end
        if meter then meter:SetAlpha(1) end
    end
    pcall(updateStockQuestArrow)
    if AT.HidePinnedFerryCard then pcall(AT.HidePinnedFerryCard,true) end
    if AT.ReleaseWorldQuestRouteState then pcall(AT.ReleaseWorldQuestRouteState)
    elseif AT.HideWorldQuestRoute then pcall(AT.HideWorldQuestRoute)
    elseif AT.RenderWorldQuestRoute then pcall(AT.RenderWorldQuestRoute,"disabled") end
end

-- Current Forever: an actual taxi ride is a genuine suspension of walking
-- guidance, not an opportunity to plan the next leg from airborne poses.
-- Latch only ordinary native true; after boarding do not resume on an
-- unavailable/secret/error result. The next ordinary false revalidates
-- the live selection from scratch. This is separate from flight timing.
function padOpenWake.pauseTaxiRoute()
    if not padOpenWake.taxiBuild() or not wantRoute() and not padOpenWake.taxiPaused then return false end
    local taxi=call(UnitOnTaxi,"player")
    if not ordinary(taxi) or taxi~=true and taxi~=false then
        return padOpenWake.taxiPaused==true
    end
    if not taxi then
        local was=padOpenWake.taxiPaused==true
        padOpenWake.taxiPaused=nil
        return false,was
    end
    if not padOpenWake.taxiPaused then
        padOpenWake.taxiPaused=true
        if padOpenWake.discardTaxiEvents then padOpenWake.discardTaxiEvents() end
        padOpenWake.combatCanvas=nil
        local pending=autoPaintPending
        autoPaintPending=nil
        if pending then call(pending.discard) end
        if padOpenWake.clear then padOpenWake.clear() end
        call(AT.CancelIntegratedTransit)
        -- Genuine transport scope retirement, once per ride. In particular,
        -- cancel pending cooperative terrain work before releasing caches.
        stopRoute("taxi boarding")
        routeStatus="not_walking"
    end
    return true
end

-- Dungeon/raid/loading context retires only our route, never native
-- tracking preferences. The expensive cleanup happens once per pause.
function padOpenWake.pauseTerrainRoute()
    if AT.IsTerrainWorldAllowed and AT.IsTerrainWorldAllowed(true)~=true then
        if not padOpenWake.terrainPaused and wantRoute() then
            padOpenWake.terrainPaused=true
            local pending=autoPaintPending;autoPaintPending=nil
            if pending then call(pending.discard) end
            if padOpenWake.clear then padOpenWake.clear() end
            call(AT.CancelIntegratedTransit)
            stopRoute("terrain context unavailable")
            routeStatus="interior"
        end
        return true
    end
    padOpenWake.terrainPaused=nil
    return padOpenWake.pauseTaxiRoute()
end

-- Only the exact current signed ordinary route/owner receipt may
-- extend the normal full repaint interval. An open or unreadable world
-- canvas, special/layered route, or missing proof keeps its old cadence.
function padOpenWake.exactPacedInk(p)
    local d=p and p.minimapData
    local path=d and d.path
    return p and p.atomicInk and p.status=="routed" and path and path==currentPath
        and p.snapshot and p.snapshot.path==path and (path.current71542Graph==true or path.caveLayered==true)
        and not (scopeGuide or scopeTurnIn or positionLost or p.turn
            or p.bodyX or p.cornerX or p.shortVisible or p.minimapRecovering or d.coldGround
            or d.recoveredOrigin or d.metricWitness or d.caveStaging or d.microOrigin)
        and not (exteriorWake or delayedTaxiChart or delayedSelectedTaxi or autoPaintPending
            or watchedSwitch.pending or padOpenWake.pending or eventPending)
        and p.map==currentProjectionMap and padOpenWake.miniReady() and ordinary(C_Map) and type(C_Map)=="table"
end
function padOpenWake.pacedThirdPartyClosed()
    local api,addon,other=OpenMapAPI,OpenMap,MapWiseAPI
    if not ordinary(api) or not ordinary(addon) or not ordinary(other) or other~=nil then return false end
    if api==nil then return addon==nil end
    if type(api)~="table" then return false end
    local showing=call(padOpenWake.readMember,api,"Showing")
    return ordinary(showing) and call(showing)==false
end
function padOpenWake.canPaceDry(p)
    if not padOpenWake.exactPacedInk(p) or p.snapshot.path.caveLayered
        or not padOpenWake.pacedThirdPartyClosed() then return false end
    local host=WorldMapFrame
    if not ordinary(host) then return false end
    if host==nil then return true end
    local method=call(padOpenWake.readMember,host,"IsVisible")
    return ordinary(method) and call(method,host)==false
end
function padOpenWake.pacedDry(p)
    return p and p.pacedReady==true and padOpenWake.canPaceDry(p)
end
-- A tracking notification with no new native owner, goal, physical
-- pose, floor or projection does not need to repaint an already-visible
-- signed cave suffix. Only the separately proved active marker-gap
-- context is eligible; ordinary positive tracking, chart events, moving
-- poses and all other route lifecycles keep their existing rules.
function padOpenWake.quietCaveMarkerNotice(p,map,x,y)
    local t=p and p.atomicInk
    local d=p and p.minimapData
    local path=p and p.snapshot and p.snapshot.path
    local ctx=path and path.caveContext
    local pose=path and path.caveProgress
    if not (t and d and path and path.caveLayered==true and ctx and ctx.markerGapActive==true
        and not (scopeWaypoint or scopeGuide or scopeTurnIn or path.genericApproach or path.transitLeg or path.thirdChartLayered)
        and (t.source=="selected" or t.source=="nearby" or t.source=="hud" or t.source=="order" or t.source=="watched") and selectionSource==t.source and ctx.source==t.source and statusQuest==ctx.quest
        and d.origin and finite(map) and map==p.map and map==d.rawPlayerChart and map==ctx.raw
        and frac(x,y) and d.origin.x==x and d.origin.y==y
        and pose and finite(pose.x) and finite(pose.y) and finite(pose.z) and pose.z~=0
        and pose.x==t.x and pose.y==t.y and pose.z==t.z and frame==t.frame and Minimap==t.host
        and frame and rawequal(C_Map,t.maps)
        and rawequal(UnitPosition,t.body) and rawequal(AT.char,t.character) and rawequal(AT.db,t.settings)
        and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and rawequal(AT.GetWalkingNavigationID,t.nav) and ordinary(t.caveReader) and type(t.caveReader)=="function"
        and rawequal(AT.IsCavePathCurrent,t.caveReader) and routeFaction()==t.side
        and heldMinimapProjectionMatches(p,true)) then return false end
    local shown,pin=call(frame.IsShown,frame),call(AT.HasPriorityWaypoint)
    if not (ordinary(shown) and shown==true and ordinary(pin) and pin==false) then return false end
    local host=WorldMapFrame
    if not ordinary(host) then return false end
    if not padOpenWake.closedStockHost(host) then return false end
    local q,source=call(t.nav)
    if not finite(q) or q~=ctx.quest or not ordinary(source) or source~=t.source then return false end
    local ok,X,Y,Z,W=pcall(t.body,"player")
    if not (ok and finite(X) and finite(Y) and finite(Z) and finite(W) and W==t.world
        and X==pose.x and Y==pose.y and Z==pose.z) then return false end
    -- Take the exact complete provider/floor proof last. No new
    -- native getter may change scope between it and the owner check.
    local current=call(t.caveReader,path)
    if not ordinary(current) or current~=true then return false end
    return painted==p and currentPath==path and ctx.markerGapActive==true
        and frame==t.frame and ordinary(Minimap) and rawequal(Minimap,t.host)
        and ordinary(C_Map) and rawequal(C_Map,t.maps)
        and AT.char==t.character and AT.db==t.settings
        and ordinary(AT.IsCavePathCurrent) and rawequal(AT.IsCavePathCurrent,t.caveReader)
end
-- The duplicate notice path never assumes a zoom radius, minimap mask,
-- heading or visible frame. Existing ordinary painter tolerances remain
-- unchanged; only the optional event shortcut needs exact equality.
function padOpenWake.exactDryGapProjection(p)
    if not p or not padOpenWake.miniReady() or call(frame and frame.IsShown,frame)~=true then return false end
    local w,h=call(Minimap.GetWidth,Minimap),call(Minimap.GetHeight,Minimap)
    local yards,provider=viewYards(true),GetMinimapShape
    if not ordinary(provider) then return false end
    local defaultRound=provider==nil
    if defaultRound~=(p.defaultRound==true) then return false end
    local shape
    if defaultRound then
        if p.yLimit or p.minimapMask then return false end
        shape="ROUND"
    else shape=call(provider) end
    if not (finite(w) and finite(h) and math.min(w,h)>=42 and finite(yards) and yards>0
        and ordinary(shape) and type(shape)=="string" and (shape=="ROUND" or shape=="SQUARE" or masks[shape])) then return false end
    local radius=math.min(w,h)*.5
    local scale=radius/yards
    local mask=masks[shape]
    local a,b
    if mask or shape=="SQUARE" then a,b=(w*.5-1)/scale,(h*.5-1)/scale
    else a=(radius-1)/scale end
    if not (scale==p.minimapScale and a==p.xLimit and b==p.yLimit and mask==p.minimapMask) then return false end
    local rotating=rotateEnabled()
    if not ordinary(rotating) or type(rotating)~="boolean" or rotating~=p.minimapRotating then return false end
    if not rotating then return true end
    local heading=call(GetPlayerFacing)
    return finite(heading) and finite(p.minimapCosine) and finite(p.minimapSine)
        and math.cos(heading)==p.minimapCosine and math.sin(heading)==p.minimapSine
end
-- Coalesce only an already-accepted ordinary native marker gap at the
-- exact painted stationary pose, with current independent signed floor
-- and projection proof. A restored or changed marker takes reconciliation.
function padOpenWake.quietDryMarkerNotice(p,map,x,y)
    local d=p and p.minimapData
    local t=p and p.atomicInk
    local snap=p and p.snapshot
    local path=snap and snap.path
    local receipt=t and t.markerReceipt
    if not (d and t and path and path==currentPath and path.current71542Graph==true and not path.caveLayered
        and receipt and d.markerGap==receipt and d.atomicPending==true
        and not (scopeWaypoint or scopeGuide or scopeTurnIn or d.blankXY or d.coldGround or d.recoveredOrigin)
        and d.origin and finite(map) and p.map==map and d.origin.map==map and d.rawPlayerChart==map
        and frac(x,y) and x==d.origin.x and y==d.origin.y
        and t.source==selectionSource and t.quest==statusQuest and snap.quest==t.quest) then return false end
    local host=WorldMapFrame
    if not ordinary(host) then return false end
    if not padOpenWake.closedStockHost(host) then return false end
    local pathReader=AT.CheckPublishedDryWalk
    if not ordinary(pathReader) or type(pathReader)~="function"
        or not watchedSwitch.ink.current(p,d,true,false,true) then return false end
    -- Recheck the current exact target, owner and physical pose after
    -- native floor/projection work. Never renew the inherited receipt.
    if watchedSwitch.ink.markerCurrent(t,snap.selected,true)~="gap" then return false end
    -- Native objective rows may reenter the map or change the selected
    -- marker while returning an unchanged row. The final repaint decision
    -- requires ordinary current projection, readiness and both blank
    -- native marker tuples AFTER that row proof, with no receipt renewal.
    if not ordinary(WorldMapFrame) or not rawequal(WorldMapFrame,host)
        or not padOpenWake.pacedThirdPartyClosed() or not padOpenWake.exactDryGapProjection(p) then return false end
    if not padOpenWake.closedStockHost(host) then return false end
    if not ordinary(t.log.ReadyForTurnIn) or not rawequal(t.log.ReadyForTurnIn,receipt.ready)
        or not ordinary(t.log.IsComplete) or not rawequal(t.log.IsComplete,receipt.complete) then return false end
    local ready,complete=call(receipt.ready,t.quest),call(receipt.complete,t.quest)
    if not (ordinary(ready) and ordinary(complete) and ready==false and complete==false) then return false end
    local a,G,X1,Y1=pcall(t.next,t.quest)
    local b,U,V=pcall(t.scoped,t.quest,snap.selected.map)
    if not (a and b and ordinary(G) and ordinary(X1) and ordinary(Y1) and ordinary(U) and ordinary(V)
        and G==nil and X1==nil and Y1==nil and U==nil and V==nil) then return false end
    -- Travel/zone/character can also change inside a native row callback.
    -- Require a fresh ordinary walking state and native chart/XY for this
    -- exact old signed pose; dual missing marker/position never qualifies.
    local travel=AT.GetWalkingTravelSuspension
    if not ordinary(travel) or type(travel)~="function" then return false end
    local travelOK,suspended=pcall(travel)
    if not travelOK or not ordinary(suspended) or suspended~=nil or routeFaction()~=t.side
        or call(IsInInstance)~=false or call(IsIndoors)~=false or call(IsSwimming)~=false
        or call(IsFlying)~=false or call(IsFalling)~=false or call(UnitOnTaxi,"player")~=false
        or call(UnitInVehicle,"player")~=false or call(UnitIsDeadOrGhost,"player")~=false
        or call(AT.HasPriorityWaypoint)~=false then return false end
    local guid,chart=call(t.guidRead,"player"),call(t.best,"player")
    if not (ordinary(guid) and type(guid)=="string" and guid==t.guid and finite(chart) and chart==map) then return false end
    local posOK,pos=pcall(t.position,map,"player")
    if not posOK or not ordinary(pos) or pos==nil then return false end
    local u,v=call(call(padOpenWake.readMember,pos,"GetXY"),pos)
    if not (frac(u,v) and u==d.origin.x and v==d.origin.y) then return false end
    local q,source=call(t.nav)
    local body,X,Y,Z,W=pcall(t.body,"player")
    return finite(q) and q==t.quest and ordinary(source) and source==t.source
        and body and finite(X) and finite(Y) and finite(Z) and finite(W)
        and X==t.x and Y==t.y and Z==t.z and W==t.world
        and ordinary(AT.GetWalkingTravelSuspension) and rawequal(AT.GetWalkingTravelSuspension,travel)
        and ordinary(UnitGUID) and rawequal(UnitGUID,t.guidRead)
        and (p.defaultRound~=true or ordinary(GetMinimapShape) and GetMinimapShape==nil)
        and painted==p and currentPath==path and p.minimapData==d and d.markerGap==receipt
        and t.markerReceipt==receipt and p.atomicInk==t and scopeQuest==t.quest and selectionSource==t.source
        and not eventPending and not refreshing
        and rawequal(AT.char,t.character) and rawequal(AT.db,t.settings)
        and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and ordinary(C_Map) and rawequal(C_Map,t.maps) and ordinary(C_QuestLog) and rawequal(C_QuestLog,t.log)
        and ordinary(t.maps.GetBestMapForUnit) and rawequal(t.maps.GetBestMapForUnit,t.best)
        and ordinary(t.maps.GetPlayerMapPosition) and rawequal(t.maps.GetPlayerMapPosition,t.position)
        and ordinary(t.maps.GetWorldPosFromMapPos) and rawequal(t.maps.GetWorldPosFromMapPos,t.forward)
        and ordinary(t.maps.GetMapPosFromWorldPos) and rawequal(t.maps.GetMapPosFromWorldPos,t.inverse)
        and ordinary(t.log.GetNextWaypoint) and rawequal(t.log.GetNextWaypoint,t.next)
        and ordinary(t.log.GetNextWaypointForMap) and rawequal(t.log.GetNextWaypointForMap,t.scoped)
        and ordinary(t.log.ReadyForTurnIn) and rawequal(t.log.ReadyForTurnIn,receipt.ready)
        and ordinary(t.log.IsComplete) and rawequal(t.log.IsComplete,receipt.complete)
        and ordinary(UnitPosition) and rawequal(UnitPosition,t.body) and ordinary(AT.GetWalkingNavigationID) and rawequal(AT.GetWalkingNavigationID,t.nav)
        and ordinary(AT.CheckPublishedDryWalk) and rawequal(AT.CheckPublishedDryWalk,pathReader)
        and ordinary(AT.GetCaveWorldReaders) and rawequal(AT.GetCaveWorldReaders,t.reader)
        and rawequal(AT.NQTDB,t.atlas) and rawequal(frame,t.frame) and rawequal(Minimap,t.host)
end
function padOpenWake.pacedDryCurrent(p,map,x,y,raw,notice)
    if not ((notice and padOpenWake.exactPacedInk(p) or not notice and padOpenWake.canPaceDry(p))
        and finite(map) and raw==map and map==p.map
        and frac(x,y) and not (x==0 and y==0)) then return false end
    local read=AT.CheckPublishedDryWalk
    local valid,bx,by,bz,bw=watchedSwitch.ink.current(p,{quest=p.snapshot.quest,origin={map=map,x=x,y=y},
        rawPlayerChart=raw,minimapProjection=true,selected=p.snapshot.selected,path=p.snapshot.path,headingProbe=not notice},false)
    if valid and painted==p and currentPath==p.snapshot.path then
        return true,bx,by,bz,bw,read
    end
    return false
end
local function routeDelay()
    -- Lightweight positive taxi-state/landing check; the full walking
    -- renderer is not needed on every in-flight tick.
    if padOpenWake.terrainPaused or padOpenWake.taxiPaused or padOpenWake.taxiIdle then return .5 end
    if painted and painted.recheckProjection then return minimapPeriod end
    -- Detached prior display is never a current fast-trim receipt.
    -- Keep the same normal pending-solve cadence as a hidden old route.
    if painted and painted.detourHold then return refreshPeriod end
    -- The child-only sample requires a full origin check. Keep the normal
    -- full-refresh period instead of running that proof on fast minimap ticks.
    if painted and painted.minimapData and painted.minimapData.microOrigin then return refreshPeriod end
    -- Layered suffix progress is height-selected by CaveWalking. The
    -- ordinary 2-D fast painter cannot advance or retain it between
    -- full pose/owner checks, even on the outdoor part of a cave path.
    if painted and painted.minimapAt and trimSegment and not painted.snapshot.path.caveLayered
        and not painted.snapshot.path.explicit71427 and not painted.snapshot.path.sw71542 then
        return padOpenWake.pacedDry(painted) and stableMinimapPeriod or minimapPeriod
    end
    return statusQuest and refreshPeriod or .9
end

local function holdFastMinimapWithoutPosition(p,cached,nav,now)
    if not routeFloorCurrent(cached.path) or not heldMinimapProjectionMatches(p) then return false end
    -- A fast redraw can precede an objective credit or hand-in update
    -- during a map XY gap. Sample only the held quest's exact destination
    -- at most once per quarter second, never a guide target or map pin.
    if not scopeWaypoint and not scopeGuide
        and now-(p.fastQuestCheckAt or lastRefreshAt)>=.25 then
        p.fastQuestCheckAt=now
        if scopeTurnIn then
            if heldTurnInReplaced(nav,p.snapshot.selected) then return false end
        elseif heldObjectiveCompleted(nav,p.snapshot.selected) then return false end
    end
    return true
end

-- Render a proven small body lead, not a second route position. Both
-- points must lie on the same unique already-published ordinary edge.
function shortCorner.automaticBody(d,p,segment,pct,x,y,verify,scale,xLimit,yLimit,mask)
    local path=d.path
    local points,cost=path.waypoints,path.cumulativeYards
    local origin=d.origin
    local a,b=points[segment],points[segment+1]
    if not (a and b and a.map==origin.map and b.map==origin.map and
        frac(a.x,a.y) and frac(b.x,b.y) and finite(cost[segment]) and finite(cost[segment+1])
        and type(verify)=="function" and not d.minimapRecovering) then return end
    local function edge(i,u,v)
        local a,b=points[i],points[i+1]
        if not a or not b or a.map~=origin.map or b.map~=origin.map
            or not frac(a.x,a.y) or not frac(b.x,b.y) then return end
        local dx,dy=(b.x-a.x)*d.w,(b.y-a.y)*d.h
        local X,Y=(u-a.x)*d.w,(v-a.y)*d.h
        local L=dx*dx+dy*dy
        if L<=.25 then return end
        local f=math.max(0,math.min(1,(X*dx+Y*dy)/L))
        return f,(X-dx*f)^2+(Y-dy*f)^2,math.sqrt(L)
    end
    local f,fit,span=edge(segment,x,y)
    local before,oldFit=edge(segment,origin.x,origin.y)
    if not (f and before and fit<=.04^2 and oldFit<=.04^2 and (f-before)*span>=.20
        and (f-before)*span<=1.45 and math.abs(before-pct)*span<=.05 and (1-f)*span>=.15) then return end
    for i=math.max(1,segment-2),math.min(#points-1,segment+2) do
        if i~=segment then
            local _,neighbor=edge(i,x,y)
            if neighbor and neighbor<=.12^2 then return end
        end
    end
    local goal=p.snapshot.selected
    local authority=AT.ConfirmAutomaticObjectiveBodyPaint
    if not (path==currentPath and path==p.snapshot.path and d.quest==statusQuest and routeStatus=="routed"
        and selectionSource=="nearby" and call(authority,path,d.quest,origin.map,goal)==true
        and call(verify)==true and p==painted and path==currentPath and rawequal(authority,AT.ConfirmAutomaticObjectiveBodyPaint)
        and goal==p.snapshot.selected and routeFaction()==p.faction) then return end
    d.origin={map=origin.map,x=x,y=y}
    local shown=paintMinimap(d,scale,xLimit,yLimit,segment,f,mask)
    d.origin=origin
    if shown then d.bodyPainted=true end
    return shown
end

function watchedSwitch.ink.acceptHeadingPose(p,d,x,y,z,w,read)
    local t=p and p.atomicInk
    local path=p and p.snapshot and p.snapshot.path
    if not (t and path and d and p.minimapOrigin==d.origin and d.path==path and currentPath==path
        and painted==p and d.rotating==true and p.minimapRotating==true and d.rawPlayerChart==p.map
        and path.current71542Graph==true and not path.caveLayered and type(t.displayLease)=="function"
        and finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and w==t.world
        and ordinary(read) and type(read)=="function" and ordinary(AT.CheckPublishedDryWalk) and rawequal(read,AT.CheckPublishedDryWalk)
        and not (scopeGuide or scopeTurnIn or p.bodyX or p.cornerX or p.shortVisible or p.coldGround
            or p.minimapRecovering or d.recoveredOrigin or d.bodyX or d.caveStaging)) then return end
    local function identities(noFaction)
        return painted==p and p.atomicInk==t and currentPath==path and p.minimapOrigin==d.origin
            and frame==t.frame and ordinary(Minimap) and Minimap==t.host and ordinary(C_Map) and C_Map==t.maps and AT.NQTDB==t.atlas
            and ordinary(C_QuestLog) and C_QuestLog==t.log and ordinary(C_SuperTrack) and C_SuperTrack==t.stock
            and ordinary(UnitPosition) and UnitPosition==t.body
            and ordinary(AT.GetWalkingNavigationID) and AT.GetWalkingNavigationID==t.nav
            and ordinary(AT.GetCaveWorldReaders) and AT.GetCaveWorldReaders==t.reader
            and ordinary(AT.GetBundledWalkingAPI) and AT.GetBundledWalkingAPI==t.provider
            and ordinary(AT.CheckPublishedDryWalk) and AT.CheckPublishedDryWalk==read
            and ordinary(t.maps.GetBestMapForUnit) and t.maps.GetBestMapForUnit==t.best
            and ordinary(t.maps.GetPlayerMapPosition) and t.maps.GetPlayerMapPosition==t.position
            and scopeQuest==t.quest and selectionSource==t.source and (noFaction or routeFaction()==t.side)
            and AT.char==t.character and AT.db==t.settings
    end
    if not identities() then return end
    local current=call(read,path,t.quest,d.origin)
    if not ordinary(current) or current~=true or not identities() then return end
    local q,source=call(t.nav)
    if not finite(q) or q~=t.quest or not ordinary(source) or source~=t.source or not identities() then return end
    local goal=p.snapshot.selected
    if not (ordinary(goal) and type(goal)=="table" and finite(goal.map) and frac(goal.x,goal.y)) then return end
    if scopeWaypoint then
        local epochRead=AT.GetSignedOverviewPinEpoch
        if not (ordinary(epochRead) and type(epochRead)=="function" and ordinary(AT.GetSelectedUserWaypoint)
            and AT.GetSelectedUserWaypoint==t.rawPin and ordinary(t.maps.HasUserWaypoint) and t.maps.HasUserWaypoint==t.has) then return end
        local pin,owner=call(t.rawPin)
        local _,epoch=call(epochRead)
        local has=call(t.has)
        if not (ordinary(pin) and type(pin)=="table" and finite(pin.map) and frac(pin.x,pin.y)
            and pin.map==goal.map and pin.x==goal.x and pin.y==goal.y and ordinary(owner) and owner==nil
            and finite(epoch) and epoch==t.epoch and ordinary(has) and has==true and ordinary(AT.GetSignedOverviewPinEpoch) and AT.GetSignedOverviewPinEpoch==epochRead) then return end
    else
        local receipt=t.markerReceipt
        if not (receipt and ordinary(t.log.GetNextWaypoint) and t.log.GetNextWaypoint==t.next
            and ordinary(t.log.GetNextWaypointForMap) and t.log.GetNextWaypointForMap==t.scoped
            and ordinary(t.log.GetQuestObjectives) and t.log.GetQuestObjectives==receipt.reader
            and ordinary(t.log.ReadyForTurnIn) and t.log.ReadyForTurnIn==receipt.ready
            and ordinary(t.log.IsComplete) and t.log.IsComplete==receipt.complete
            and ordinary(t.log.IsOnQuest) and t.log.IsOnQuest==t.held) then return end
        local held,ready,complete=call(t.held,q),call(receipt.ready,q),call(receipt.complete,q)
        local pin=call(t.has)
        if not (ordinary(held) and held==true and ordinary(ready) and ready==false and ordinary(complete) and complete==false
            and ordinary(pin) and pin==false and call(watchedSwitch.ink.markerCurrent,t,goal,false)=="current"
            and call(watchedSwitch.ink.objectiveRows,t.log,q,receipt.rows)==receipt.rows) then return end
    end
    if not identities() then return end
    local chart=call(t.best,"player")
    local ok,stock=pcall(t.position,p.map,"player")
    local u,v
    if ok and ordinary(stock) and stock then u,v=call(stock.GetXY,stock) end
    if not finite(chart) or chart~=p.map or not (frac(u,v) and u==d.origin.x and v==d.origin.y) or not identities() then return end
    local body,a,b,c,e=pcall(t.body,"player")
    if not (body and finite(a) and finite(b) and finite(c) and finite(e)
        and a==x and b==y and c==z and e==w and identities()) then return end
    local rot=rotateEnabled()
    if not ordinary(rot) or rot~=true then return end
    local facing=call(t.facing)
    if not finite(facing) or math.abs(math.cos(facing)-d.cosine)>.000001
        or math.abs(math.sin(facing)-d.sine)>.000001 or not heldMinimapProjectionMatches(p) or not identities() then return end
    -- Final body sample is after every native callback above. Never
    -- reuse the earlier exact sample if the accepted painter moved.
    local q2,s2=call(t.nav)
    if not (finite(q2) and q2==q and ordinary(s2) and s2==source and identities()) then return end
    local current,A,B,C,W=pcall(t.body,"player")
    if not (current and finite(A) and finite(B) and finite(C) and finite(W)
        and A==x and B==y and C==z and W==w and identities(true)) then return end
    p.latestHeadingPose={receipt=t,path=path,origin=d.origin,x=x,y=y,z=z,world=w,provider=read}
end

local function fastMinimap()
    watchedSwitch.ink.chartRoundoff=nil
    local p,now=painted,call(GetTime)
    if watchedSwitch.ink.presentationHeld or p and p.detourHold then return false end
    local paced=padOpenWake.pacedDry(p)
    local deadline=paced and stableRefreshPeriod or refreshPeriod
    local pending=p and p.shortPending
    local accepted=p and p.shortProven
    if p then p.shortPending,p.shortProven=nil,nil end
    if not (p and p.minimapAt and p.minimapData and trimSegment and finite(now) and finite(lastRefreshAt)
        and now>=lastRefreshAt and now-lastRefreshAt<deadline-.001 and frame and call(frame.IsShown,frame)~=false
        and padOpenWake.miniReady()) then return false end
    local cached=p.minimapData
    -- Never infer progress from XY on a layered route. Its suffix and
    -- floor are current only through the full native-body solver receipt.
    -- This also protects event-driven/early pulses before the normal
    -- 300ms cadence, when the native indoor flag may still be unchanged.
    if cached.path.caveLayered or cached.path.sw71542 or cached.path.explicit71427 then return false end
    local paintedX,paintedY=p.bodyX or p.cornerX,p.bodyY or p.cornerY
    if p.turn and call(InCombatLockdown)~=false then clearTurnCue();p.turn=nil end
    if cached.path~=currentPath or cached.origin.map~=currentProjectionMap or not projected
        or p.faction~=routeFaction() or cached.metricWitness and not cached.metricWitness() then return false end
    local nav,source=call(AT.GetWalkingNavigationID or AT.GetQuestNavigationID or AT.GetFocusedQuestID)
    if not finite(nav) or nav~=statusQuest or not ordinary(source) or source~=selectionSource
        or call(AT.GetWalkingTravelSuspension) or call(IsIndoors)==true then return false end
    local turnIn=not scopeWaypoint and AT.IsQuestTurnInNavigation and call(AT.IsQuestTurnInNavigation,nav) or false
    if not ordinary(turnIn) or turnIn~=scopeTurnIn then return false end
    if scopeWaypoint then
        local target,openOwner,rawChart=call(AT.GetSelectedUserWaypoint)
        local old=p.snapshot.selected
        if not target or not old or target.map~=old.map or target.x~=old.x or target.y~=old.y
            or call(AT.DoesPublishedWaypointMatch,cached.path,openOwner,rawChart)==false then return false end
    elseif scopeGuide and not sameGuideTarget(nav,p.snapshot.selected) then
        return false
    end
    local maps=C_Map
    local map=call(maps and maps.GetBestMapForUnit,"player")
    if not finite(map) then return false end
    local rawMap=map
    if watchedSwitch.chartIdentityConflict(maps,p.snapshot.selected and p.snapshot.selected.map) then return false end
    map=walkingPlayerChart(maps,map)
    if map~=cached.origin.map then return false end
    -- A fast minimap paint can precede the next full refresh. Share the
    -- published pin's floor sampler, including when map XY is unreadable.
    if scopeWaypoint and call(AT.IsPublishedWaypointFloorCurrent,cached.path,map)==false then return false end
    local x,y,originReason,recovered,coldGround,bodyX,bodyY,coldGoal,bodyCurrent
    local freshX,freshY,freshZ,freshWorld,freshBody,freshPosition,freshForward,freshMaps
    local automaticBody
    if scopeWaypoint and AT.GetWaypointPlayerCoordinates then
        local capital,narrow
        x,y,originReason,recovered,coldGround,bodyX,bodyY,capital,narrow,bodyCurrent,
            freshX,freshY,freshZ,freshWorld,freshBody,freshPosition,freshForward,freshMaps=
            AT.GetWaypointPlayerCoordinates(map,true,nil,true)
        if originReason then return false end
    else
        local ignored,readyBody
        x,y,coldGoal,ignored,originReason,readyBody=nearbyQuestPosition(maps,map,nav,source)
        if originReason then return false end
        local bodyGoal=coldGoal or readyBody
        if bodyGoal then
            if not sameColdQuestPath(cached.path,p.snapshot.selected,bodyGoal) then return false end
            recovered,coldGround=true,true
        elseif source=="nearby" and not scopeTurnIn and not scopeGuide and rawMap==map and routeStatus=="routed"
            and frac(x,y) and (x~=0 or y~=0) and not positionLost and OpenMap==nil and OpenMapAPI==nil and MapWiseAPI==nil
            and call(AT.HasVerifiedPairedWatchAdvance,nav,map)==true
            and p.snapshot.selected and p.snapshot.selected.map==map and sameColdQuestPath(cached.path,p.snapshot.selected,p.snapshot.selected)
            and cached.path.roadAware==false and not cached.path.coldForwardWaypoint and not cached.path.verifiedDryFeeder
            and not cached.path.durotarFloorArc and not cached.path.teldrassilFloorArc
            and not cached.path.openMapCrossZoneProjection and not cached.path.continentProjectionCarrier
            and type(AT.GetWaypointPlayerCoordinates)=="function" then
            local ok,u0,v0,_,_,_,u,v,_,_,current=pcall(function()
                return AT.GetWaypointPlayerCoordinates(map,true,CreateVector2D(x,y),true)
            end)
            if ok and u0==x and v0==y and frac(u,v) and type(current)=="function" then
                bodyX,bodyY,bodyCurrent=u,v,current
                automaticBody=true
            end
        end
    end
    -- The longer interval is not a relaxation of the original owner,
    -- target, native inverse or signed floor proof. A fresh exact receipt
    -- is required on every extended trim, otherwise reconcile now.
    local headingX,headingY,headingZ,headingWorld,headingRead
    if paced or p.pacedReady==nil and padOpenWake.canPaceDry(p) then
        local proven
        if not (recovered or coldGround or frac(bodyX,bodyY)) then
            proven,headingX,headingY,headingZ,headingWorld,headingRead=padOpenWake.pacedDryCurrent(p,map,x,y,rawMap)
        end
        p.pacedReady=proven==true
        -- Admission failure must not select the new faster full-refresh
        -- loop. Only an already admitted path needs immediate full
        -- reconciliation on loss; otherwise keep the prior fast pulse.
        if paced and not proven then return false end
    end
    if not frac(x,y) or (x==0 and y==0) then
        clearTurnCue();p.turn,p.turnBasis=nil,nil
        if p.coldGround or paintedX or p.shortVisible then return false end
        return holdFastMinimapWithoutPosition(p,cached,nav,now)
    end
    p.coldGround=coldGround==true
    if (cached.path.signedAlternative or cached.path.measuredFloorOrigin or cached.path.freewindApproach or cached.path.gromgolApproach)
        and not routeFloorCurrent(cached.path,{map=map,x=x,y=y}) then return false end
    local rotating=rotateEnabled()
    if not ordinary(rotating) or type(rotating)~="boolean" then clearTurnCue();p.turn,p.turnBasis=nil,nil;return not paintedX and not p.shortVisible and heldMinimapProjectionMatches(p) end
    local heading=0
    if rotating then
        local ok,value=pcall(GetPlayerFacing)
        if ok and ordinary(value) then
            heading=value
            if value==nil and p.atomicInk and rawequal(p.atomicInk.facing,GetPlayerFacing) then
                return watchedSwitch.ink.holdHeading(p,nav)
            end
        else heading=nil end
    end
    if not finite(heading) then
        clearTurnCue();p.turn,p.turnBasis=nil,nil
        if p.latestHeadingPose then return watchedSwitch.ink.revokeLatestHeading(p) end
        return not paintedX and not p.shortVisible and heldMinimapProjectionMatches(p)
    end
    local cosine,sine=math.cos(heading),math.sin(heading)
    local prev=p.minimapOrigin or cached.origin
    local px,py=(x-prev.x)*cached.w,(y-prev.y)*cached.h
    if automaticBody then
        -- Defer the exact objective/owner read to a usable same-edge paint.
        local stableProjection=rotating==p.minimapRotating and minimapProjectionMatches(p)
            and math.abs(cosine-(p.minimapCosine or cached.cosine))<1e-8
            and math.abs(sine-(p.minimapSine or cached.sine))<1e-8
        if not stableProjection then automaticBody,bodyX,bodyY,bodyCurrent=nil,nil,nil,nil end
    elseif frac(bodyX,bodyY) then
        -- The native inverse was queried after the normal fast-paint
        -- ownership check. A repin in that interval must redraw normally.
        local goal,owner,rawChart=call(AT.GetSelectedUserWaypoint)
        local old=p.snapshot.selected
        if not goal or not old or goal.map~=old.map or goal.x~=old.x or goal.y~=old.y
            or call(AT.DoesPublishedWaypointMatch,cached.path,owner,rawChart)==false then return false end
    else bodyX,bodyY=nil,nil end
    local bodyChanged=automaticBody or bodyX and (not paintedX or ((bodyX-paintedX)*cached.w)^2+((bodyY-paintedY)*cached.h)^2>.035^2)
        or not bodyX and paintedX
    if not bodyChanged and not p.shortVisible and px*px+py*py<.04 and math.abs(cosine-(p.minimapCosine or cached.cosine))<.008
        and math.abs(sine-(p.minimapSine or cached.sine))<.008 and rotating==p.minimapRotating and minimapProjectionMatches(p) then return true end
    if not padOpenWake.miniReady() then return false end
    local scale,xLimit,yLimit,mask,defaultRound=minimapBounds(call(Minimap.GetWidth,Minimap),call(Minimap.GetHeight,Minimap),viewYards())
    if not scale then return false end
    local d={origin={map=map,x=x,y=y},path=cached.path,w=cached.w,h=cached.h,cosine=cosine,sine=sine,
        recoveredOrigin=recovered==true or coldGround==true,caveStaging=cached.caveStaging}
    d.bodyX,d.bodyY,d.bodyCurrent,d.selected=bodyX,bodyY,bodyCurrent,p.snapshot.selected
    d.minimapEpoch=p.minimapEpoch
    d.quest,d.rawPlayerChart,d.rotating=nav,rawMap,rotating
    d.freshX,d.freshY,d.freshZ,d.freshWorld=freshX,freshY,freshZ,freshWorld
    d.freshBody,d.freshPosition,d.freshForward,d.freshMaps=freshBody,freshPosition,freshForward,freshMaps
    local visualSegment,visualFraction=p.minimapSegment or trimSegment,p.minimapFraction or trimFraction
    local segment,pct,best=visualSegment,visualFraction
    local earlier,oldFraction,oldDistance
    local locked=watchedSwitch.keepPath(d.path) and not cached.caveStaging
    if locked then
        if not trimSegment or not trimFraction then return false end
        segment,pct=watchedSwitch.followHead(d,trimSegment,trimFraction)
        if not segment then return false end
    else
    local initialFraction,initialDistance
    -- Only follow consecutive, readable edges. Fast motion can pass more
    -- than four very short edges in a tick. Expand the local window only
    -- while the old window ends behind the player and the next verified
    -- edge actually gets closer within the observed movement budget.
    local last=math.min(visualSegment+3,#d.path.waypoints-1)
    local arc,lastDX,lastDY,lastScanned=0
    local movement=math.sqrt(px*px+py*py)
    for i=visualSegment,math.min(visualSegment+23,#d.path.waypoints-1) do
        local ax,ay=offset(d,i)
        local bx,by=offset(d,i+1)
        if not ax or not bx then break end
        local dx,dy=bx-ax,by-ay
        local len=dx*dx+dy*dy
        if i>last and (segment~=i-1 or pct<.999 or lastScanned~=i-1
            or len<=.001 or arc>movement+.75 or dx*lastDX+dy*lastDY<0) then break end
        if len>.001 then
            local floor=i==visualSegment and visualFraction or 0
            local u=math.max(floor,math.min(1,-(ax*dx+ay*dy)/len))
            local ex,ey=ax+u*dx,ay+u*dy
            local dist=ex*ex+ey*ey
            if i==visualSegment then initialFraction,initialDistance=u,dist end
            local distance=math.sqrt(len)
            if i>last and (arc+u*distance>movement+.75 or dist>=best-.000001) then break end
            -- A nearby parallel return leg can be closer in screen space
            -- without being reachable since the last minimap sample.
            -- Keep the local leg unless we actually traveled far enough
            -- around the bend, or are clearly no longer near that leg.
            local impossibleSkip=i>visualSegment+1 and initialDistance and initialDistance<=12^2
                and arc+u*distance>movement+6
            if not impossibleSkip and (not best or dist<best-(i>last and .000001 or .001)) then
                segment,pct,best=i,u,dist
            end
            arc=arc+(1-floor)*distance
            lastDX,lastDY,lastScanned=dx,dy,i
        end
    end
    -- Match the full refresh near-tie rule: a slightly closer parallel
    -- edge does not prove the player already rounded a tight switchback.
    if best and segment>visualSegment+1 and initialDistance and initialDistance<=9
        and math.sqrt(initialDistance)-math.sqrt(best)<=1 then
        segment,pct,best=visualSegment,initialFraction,initialDistance
    end
    -- Once back on a verified retread, use the unchanged world high-water
    -- point, not the last painted sub-edge, to keep following fine corners.
    -- The original same-chart, uniqueness and forward-fit checks still run.
    if p.minimapRecovering then
        earlier,oldFraction,oldDistance=minimapRetread(d,trimSegment,trimFraction)
    elseif best and best>=6^2-.000001 then
        earlier,oldFraction,oldDistance=minimapRetread(d,visualSegment,visualFraction)
    end
    if earlier then segment,pct,best=earlier,oldFraction,oldDistance end
    if not best or best>offPathYards^2+.000001 then return false end
    end
    d.minimapRecovering=earlier~=nil or p.minimapRecovering
    local proof=accepted or pending
    local count
    local bank=watchedSwitch.ink
    local staged=bank.motionReady() and not bank.plan and (d.path.current71542Graph or d.path.caveLayered)
    if staged then bank.begin(d.path) end
    if not locked and proof and not d.minimapRecovering and segment==trimSegment and pct==trimFraction then
        local leg,f=shortCorner.current(d,proof,now,trimSegment,trimFraction,scale,xLimit,yLimit,mask)
        if leg then
            count=paintMinimap(d,scale,xLimit,yLimit,leg,f,mask)
            if count then p.shortProven=proof end
        end
    end
    if not count then
        if not locked and finite(d.freshX) and not d.minimapRecovering and segment==trimSegment and pct==trimFraction then
            p.shortPending=shortCorner.note(d,p,now,trimSegment,trimFraction)
        end
        if not locked and automaticBody and segment==trimSegment and pct==trimFraction then
            count=shortCorner.automaticBody(d,p,segment,pct,bodyX,bodyY,bodyCurrent,scale,xLimit,yLimit,mask)
        end
        if not count then count=paintMinimapFromBody(d,scale,xLimit,yLimit,segment,pct,mask) end
    end
    if not count then if staged then bank.abort() end;return false end
    if staged then
        local function valid()
            return painted==p and currentPath==d.path and p.snapshot.path==d.path
                and bank.bankCurrent() and scopeQuest==p.snapshot.quest
        end
        local ok,done=pcall(bank.commit,count,valid,true)
        if not ok or not done then bank.abort();return false end
    end
    local nextPending,nextProven=p.shortPending,p.shortProven
    local function finish(committed)
        if painted~=p or currentPath~=d.path or p.snapshot.path~=d.path or scopeQuest~=p.snapshot.quest then return end
        if not committed then
            p.shortPending,p.shortProven=pending,accepted
            return
        end
        p.shortPending,p.shortProven=nextPending,nextProven
        p.shortVisible=p.shortProven~=nil
        p.bodyX,p.bodyY=d.bodyPainted and bodyX or nil,d.bodyPainted and bodyY or nil
        p.cornerX,p.cornerY=d.cornerPainted and bodyX or nil,d.cornerPainted and bodyY or nil
        if earlier then p.minimapRecovering=true end
        if not p.minimapRecovering then trimSegment,trimFraction=segment,pct end
        p.minimapSegment,p.minimapFraction=segment,pct
        if not staged then clearLines(count+1) end
        watchedSwitch.diag.show(count,d.path,"trim",map,p.snapshot.selected,now)
        p.minimapAt,p.minimapScale,p.xLimit,p.yLimit,p.minimapMask,p.defaultRound=now,scale,xLimit,yLimit,mask,defaultRound==true or nil
        p.minimapOrigin,p.minimapCosine,p.minimapSine,p.minimapRotating=d.origin,cosine,sine,rotating
        p.latestHeadingPose=nil
        if finite(headingX) and rotating then
            watchedSwitch.ink.acceptHeadingPose(p,d,headingX,headingY,headingZ,headingWorld,headingRead)
        end
        if p.turn then
            if d.minimapRecovering or p.bodyX or recovered or coldGround or best>4^2 then p.turn=nil end
            showTurnCue(p.turn,segment,pct,true)
        end
    end
    local ticket=AT.routeInkPair
    if staged and ticket then
        p.shortPending,p.shortProven=pending,accepted
        ticket.fastFinish=finish
    else finish(true) end
    return true
end

function watchedSwitch.subscribe(active)
    local objective=active and (swNotice.active or (selectionSource=="watched" or (selectionSource=="selected" or selectionSource=="order") and not scopeTurnIn)
        and (routeStatus=="routed" and painted~=nil or routeStatus=="arrival" and arrival and arrival.current71542Graph)
        or watchedSwitch.pending and routeStatus=="position" and selectionSource=="watched"
        or painted and painted.readyItem and routeStatus=="routed" and scopeTurnIn and selectionSource=="turn-in")
    -- Reconcile on publication, including routes completed by the poll.
    -- Stormwind's existing listener owns the event while it is active.
    -- A POI update can be the only signal between two objectives,
    -- including when arrival has already retired both painters.
    local dry=routeStatus=="routed" and painted and not painted.readyItem and currentPath and currentPath.current71542Graph
    -- An ordinary native QUEST_LOG_UPDATE can arrive before the tagged
    -- watch or POI receiver, especially with manual selection and automatic
    -- census disabled. Subscribe only while this exact ordinary outdoor
    -- publication owns a completed typed objective receipt. Its event
    -- checks rows; unchanged credit does not wake a new solve.
    local p=watchedSwitch.ink.committed
    local log=not not (active and not swNotice.active and dry and p==painted and p.atomicInk
        and p.atomicInk.markerReceipt and not currentPath.caveLayered
        and not (scopeTurnIn or scopeGuide or scopeWaypoint or exteriorWake)
        and p.atomicInk.quest==scopeQuest and p.atomicInk.source==selectionSource
        and watchedSwitch.ink.questSource(selectionSource))
    if not log then
        if watchedSwitch.completionLogWanted and not swNotice.active then
            call(observer.UnregisterEvent,observer,"QUEST_LOG_UPDATE")
        end
        watchedSwitch.completionLog,watchedSwitch.completionLogWanted,watchedSwitch.completionLogAttempts=false,false,nil
    elseif not watchedSwitch.completionLog then
        watchedSwitch.completionLogWanted=true
        local attempts=watchedSwitch.completionLogAttempts or 0
        if attempts<3 then
            watchedSwitch.completionLogAttempts=attempts+1
            local ok,registered=pcall(observer.RegisterEvent,observer,"QUEST_LOG_UPDATE")
            local read=observer.IsEventRegistered
            if ordinary(read) and type(read)=="function" then
                watchedSwitch.completionLog=call(read,observer,"QUEST_LOG_UPDATE")==true
            else
                -- Older frame adapters may only expose registration,
                -- returning no value. An explicit refusal never counts.
                watchedSwitch.completionLog=ok and ordinary(registered) and registered~=false
            end
        end
    end
    local endpoint=routeStatus=="arrival" and arrival and arrival.current71542Graph and arrival.quest==scopeQuest
    local waitingReady=active and scopeTurnIn and finite(scopeQuest) and scopeQuest==statusQuest
        and (routeStatus=="turnin_missing" or routeStatus=="projection" or routeStatus=="objective_missing")
        and (selectionSource=="hud" and call(AT.CaptureCurrentDirectQuestOwner,scopeQuest,"hud",true)
            or selectionSource=="turn-in" and (call(AT.CaptureCurrentDirectQuestOwner,scopeQuest,"order",true)
                or call(AT.CaptureCurrentDirectQuestOwner,scopeQuest,"selected",true)
                or call(AT.CaptureCurrentManualWatchOwner,scopeQuest,true)))
    local poi=not not (active and not swNotice.active and not (scopeGuide or scopeWaypoint or exteriorWake)
        and (not scopeTurnIn and (dry or endpoint)
            and (selectionSource=="selected" or selectionSource=="watched" or selectionSource=="hud" or selectionSource=="order")
            or dry and (selectionSource=="turn-in" or selectionSource=="hud") and scopeTurnIn or waitingReady))
    if poi~=watchedSwitch.poi then
        watchedSwitch.poi=poi
        if not swNotice.active then call(poi and observer.RegisterEvent or observer.UnregisterEvent,observer,"QUEST_POI_UPDATE") end
    end
    objective=not not (objective or poi)
    if objective~=watchingManualObjective then
        watchingManualObjective=objective
        if objective then call(observer.RegisterEvent,observer,"QUEST_WATCH_UPDATE")
        else call(observer.UnregisterEvent,observer,"QUEST_WATCH_UPDATE") end
    end
end

-- MapCanvas can replace its chart-change method without replacing the
-- root or dimensions. Compare only the method identity, not the chart or
-- its geometry, on the existing route pulse.
function padOpenWake.chartHookChanged(map)
    if not ordinary(map) or not map then return false end
    local installed=padOpenWake.mapHooks and padOpenWake.mapHooks[map]
    if not (installed and installed.chart and installed.chartSignature) then return false end
    local current=call(padOpenWake.readMember,map,"OnMapChanged")
    return ordinary(current) and type(current)=="function"
        and not rawequal(current,installed.chartSignature[1])
end

local function pulseRoute()
    if padOpenWake.pauseTerrainRoute() or AT.routeInkPair then return end
    if painted then painted.recheckProjection=nil end
    if padOpenWake.taxiIdleCurrent() then return end
    -- A native selection event may have a proved replacement queued for
    -- this same frame. Let the ordinary poll use that receipt before it
    -- retires the old snapshot; it still runs the normal reconciliation.
    -- Startup may finish after our native load notifications. The
    -- same route poll can acquire optional minimap art without changing
    -- the normal periodic world-route refresh or idle optimization.
    local chartChanged=WorldMapFrame and padOpenWake.chartHookChanged(WorldMapFrame)
    if not frame or WorldMapFrame and (padOpenWake.waitMap
        or not rawequal(mapHooked,WorldMapFrame) or rawequal(padOpenWake.mapHookPending,WorldMapFrame)
        or chartChanged) then
        call(padOpenWake.discoverRouteHosts)
    end
    -- One full repaint when a replaced callback was actually retired;
    -- do not keep stale world ink behind an otherwise valid fast minimap
    -- redraw. A still-forbidden method cannot force a fast-loop census.
    local repaintWorld=chartChanged and not padOpenWake.chartHookChanged(WorldMapFrame)
    local selectionPrepared=eventPending and watchedSwitch.beforeSelectedPoll and watchedSwitch.beforeSelectedPoll()
    local headingFrozen=painted and painted.headingFrozen
    if not selectionPrepared and not repaintWorld and headingFrozen
        and watchedSwitch.ink.holdHeading(painted,statusQuest) then return end
    if not selectionPrepared and not repaintWorld and not headingFrozen then
        local priorBank,priorPaint=lines,painted
        local ok,cached=pcall(fastMinimap)
        if AT.routeInkPair then
            local ticket=AT.routeInkPair
            if ok and cached and mapRoute and mapRoute.path==ticket.path then
                pcall(AT.RenderWorldQuestRoute,routeStatus,statusQuest,mapRoute)
            end
            watchedSwitch.ink.settlePair()
            if not ticket.published or ticket.revoked then
                if watchedSwitch.ink.plan then watchedSwitch.ink.abort() end
                -- Prior physical/clock receipt remains current; the next
                -- ordinary pulse retries instead of treating this as paint.
                return
            end
        end
        if not ok and watchedSwitch.ink.plan then watchedSwitch.ink.abort() end
        if ok and cached then
            if priorBank~=lines then call(watchedSwitch.ink.trimPresentation,priorPaint,priorBank) end
            pcall(padOpenWake.meterCoexistence);return
        end
    end
    local priorStatus,priorPath,priorQuest=routeStatus,currentPath,statusQuest
    local fixedDisplay=watchedSwitch.frozenInk and painted and painted.atomicInk and painted.atomicInk.fixedLiftPin
    refresh(true)
    if scopeWaypoint and statusQuest==-1 and selectionSource=="waypoint" then
        local remain=mapRoute and mapRoute.path and mapRoute.path.transitLeg and travelDetail and travelDetail.remain or nil
        if fixedDisplay and not watchedSwitch.frozenInk and finite(remain) and routeStatus=="routed" then
            call(AT.UpdateIntegratedTransit,statusQuest,selectionSource,remain,routeStatus,remain)
        elseif call(AT.PollVerifiedSameChartLift,statusQuest,selectionSource,routeStatus,remain)~=true
            and (routeStatus~=priorStatus or currentPath~=priorPath or statusQuest~=priorQuest) then
            call(AT.WakeVerifiedSameChartLift,statusQuest,selectionSource,routeStatus,
                mapRoute and mapRoute.path and mapRoute.path.genericApproach==true,remain)
        end
    end
    -- A cold chart can settle on a poll without an event-driven refresh.
    -- Subscribe the recovered objective before its next native change.
    if swNotice.boarding and not scopeWaypoint and (not swNotice.active or
        not swNotice.token and (selectionSource=="hud" or selectionSource=="order")) then
        swNotice.rearm()
    else
        -- A pending solve often publishes on a poll, after the event
        -- refresh returned. Reconcile only the watch subscription here.
        watchedSwitch.subscribe(routePolling)
    end
    if scopeWaypoint and AT.UpdateNativeWaypointArrival then pcall(AT.UpdateNativeWaypointArrival) end
end


local function tick(_,dt)
    if not wantRoute() then AT.RefreshQuestRoute();return end
    elapsed=elapsed+dt
    if elapsed>=((padOpenWake.terrainPaused or padOpenWake.taxiPaused) and .5 or minimapPeriod) and padOpenWake.pauseTerrainRoute() then elapsed=0;return end
    -- An empty destination needs only inexpensive, infrequent reconciliation
    -- for third-party pins; native selections wake immediately on events.
    if elapsed<routeDelay() then return end
    elapsed=0
    local ok,err=pcall(pulseRoute)
    if not ok then padOpenWake.routePaintFailed(err) end
end

function padOpenWake.cancelRouteTimer()
    local prior=routeTimer
    -- Retire callback authority before cancellation. A timer callback
    -- already dispatched must not clear another generation's timer.
    padOpenWake.routePollTicket,routeTimer=nil,nil
    if prior then call(call(padOpenWake.readMember,prior,"Cancel"),prior) end
end

-- This private observer has a single writer. A renewed timer already
-- owns polling, so there is no per-tick script to detach on renewal.
function padOpenWake.framePoll(enabled)
    if padOpenWake.frameDriven==enabled then return end
    observer:SetScript("OnUpdate",enabled and tick or nil)
    padOpenWake.frameDriven=enabled
end
local function queuePoll()
    if routeTimer or not routePolling or not wantRoute() then return end
    local factory=C_Timer and C_Timer.NewTimer
    if not ordinary(factory) or type(factory)~="function" then padOpenWake.framePoll(true);return end
    local ticket={}
    padOpenWake.routePollTicket=ticket
    local ok,timer=pcall(factory,routeDelay(),function()
        if padOpenWake.routePollTicket~=ticket then return end
        if not routeTimer then ticket.early=true;return end
        padOpenWake.routePollTicket,routeTimer=nil,nil
        if not routePolling or not wantRoute() then return end
        local ok,err=pcall(pulseRoute)
        if not ok then padOpenWake.routePaintFailed(err) end
        -- Native failure cannot strand the sole route-poll mechanism.
        -- queuePoll rechecks the current settings and generation itself.
        queuePoll()
    end)
    local cancel=ok and ordinary(timer) and timer and call(padOpenWake.readMember,timer,"Cancel")
    if ordinary(cancel) and type(cancel)=="function" and not ticket.early and padOpenWake.routePollTicket==ticket
        and routePolling and wantRoute() then
        routeTimer=timer
        padOpenWake.framePoll(false)
    else
        -- If the optional timer service is cold, use the existing
        -- paced frame poll. Never leave both poll mechanisms running.
        if padOpenWake.routePollTicket==ticket then padOpenWake.routePollTicket=nil end
        if ordinary(cancel) and type(cancel)=="function" then call(cancel,timer) end
        if routePolling and wantRoute() and not routeTimer then padOpenWake.framePoll(true) end
    end
end

local routeEvents={"PLAYER_REGEN_DISABLED","SUPER_TRACKING_CHANGED","SUPER_TRACKING_PATH_UPDATED","WAYPOINT_UPDATE","QUEST_WATCH_LIST_CHANGED","PLAYER_MAP_CHANGED","ZONE_CHANGED_NEW_AREA"}
local function updateObserver()
    if not observer then return end
    local active=not not wantRoute()
    if routePolling~=active then
        routePolling=active;elapsed=0
        padOpenWake.cancelRouteTimer()
        if active and C_Timer and C_Timer.NewTimer then
            padOpenWake.framePoll(false)
            queuePoll()
        else padOpenWake.framePoll(active) end
        for i=1,#routeEvents do
            if active then call(observer.RegisterEvent,observer,routeEvents[i])
            else call(observer.UnregisterEvent,observer,routeEvents[i]) end
        end
    end
    if not padOpenWake.taxiPaused then
        swNotice.subscribe(active)
        watchedSwitch.subscribe(active)
    end
    local controls=enabled() and true or false
    if controlEvents~=controls then
        controlEvents=controls
        if controls then call(observer.RegisterEvent,observer,"USER_WAYPOINT_UPDATED")
        else call(observer.UnregisterEvent,observer,"USER_WAYPOINT_UPDATED") end
    end
    -- A pending arrow reset can require the first out-of-combat event.
    if active or next(hiddenQuestArrows) then call(observer.RegisterEvent,observer,"PLAYER_REGEN_ENABLED")
    else call(observer.UnregisterEvent,observer,"PLAYER_REGEN_ENABLED") end
end

swNotice.rearm=updateObserver

local function refreshControl()
    if AT.UpdateWorldWaypointControl then pcall(AT.UpdateWorldWaypointControl) end
end

-- The map's OnShow can paint on Blizzard before OpenMap shows its own
-- controller host and makes Blizzard's canvas transparent. Only this
-- documented, settled handoff may immediately repaint already solved
-- geometry; keep ordinary routing and its timer as the fallback.
function padOpenWake.clear()
    local r=padOpenWake.pending
    if not r then return end
    padOpenWake.pending=nil
    pcall(r.unregister,r,"OpenMap_Showing")
end

function padOpenWake.owner(r)
    local checked,p,o,e,k=pcall(r.manual,r.goal.map)
    if not (checked and worldRetreadPoint(p) and p.map==r.goal.map and p.x==r.goal.x and p.y==r.goal.y
        and ordinary(o) and type(o)=="table" and finite(e) and ordinary(k)
        and (k=="native" or k=="openmap")
        and (not r.owner or rawequal(o,r.owner) and e==r.epoch and k==r.kind)
        and call(r.match,r.path,k=="openmap" and o or nil,k=="native" and p.map or nil)==true
        and rawequal(call(r.resolve,r.addon,"worldmap",true),r.module)
        and rawequal(r.read,r.module.WaypointPoint)) then return end
    local ok,i,x,y,own=pcall(r.read)
    if k=="native" then
        if call(r.echo,ok,i,x,y,own,p)~=true then return end
    elseif not (ok and finite(i) and i==p.map and frac(x,y) and x==p.x and y==p.y and ordinary(own) and own==true) then return end
    local native,epoch=call(r.epochRead)
    if epoch~=e or k=="native" and not rawequal(o,native) or k=="openmap" and native~=nil then return end
    return o,e,k
end

function padOpenWake.same(r)
    return mapRoute==r.snapshot and currentPath==r.path and routeStatus=="routed" and statusQuest==-1
        and scopeWaypoint and selectionSource=="waypoint" and rawequal(r.character,AT.char)
        and rawequal(r.settings,AT.db) and wantRoute() and rawequal(r.map,WorldMapFrame)
        and rawequal(r.visible,r.map.IsVisible) and call(r.visible,r.map)==true
        and rawequal(r.display,r.map.GetMapID) and call(r.display,r.map)==r.displayed
        and rawequal(r.api,OpenMapAPI) and finite(r.api.major) and r.api.major==1
        and finite(r.api.version) and r.api.version==r.version
        and rawequal(r.addon,OpenMap) and rawequal(r.resolve,r.addon.GetModule)
        and rawequal(r.show,r.api.Showing) and rawequal(r.getPad,r.api.GetPadMap)
        and rawequal(r.toWorld,r.api.WorldFromMap) and rawequal(r.fromWorld,r.api.MapFromWorld)
        and rawequal(r.padEnabled,r.module.PadViewOn) and call(r.padEnabled)==true
        and rawequal(r.register,r.api.RegisterCallback) and rawequal(r.unregister,r.api.UnregisterCallback)
        and rawequal(r.read,r.module.WaypointPoint)
        and rawequal(r.manual,AT.GetManualTaxiWalkingPin) and rawequal(r.match,AT.DoesPublishedWaypointMatch)
        and rawequal(r.echo,AT.IsNoncompetingOpenMapNativePin) and rawequal(r.epochRead,AT.GetSignedOverviewPinEpoch)
        and rawequal(r.renderer,AT.RenderWorldQuestRoute) and rawequal(C_Map,r.maps) and rawequal(UnitPosition,r.body)
        and rawequal(r.best,r.maps.GetBestMapForUnit) and rawequal(r.pose,r.maps.GetPlayerMapPosition)
        and rawequal(r.forward,r.maps.GetWorldPosFromMapPos) and rawequal(r.ground,AT.IsRecoveredWaypointOriginGround)
        and rawequal(r.info,r.maps.GetMapInfo) and rawequal(r.city,r.maps.IsCityMap)
        and rawequal(r.cell,AT.IsBundledRawStockWaypointCell) and rawequal(r.vector,CreateVector2D)
        and rawequal(r.terminal,r.points[#r.points]) and r.terminal.map==r.goal.map
        and r.terminal.x==r.tx and r.terminal.y==r.ty
        and rawequal(r.path.waypoints,r.points) and rawequal(r.path.cumulativeYards,r.costs)
        and r.path.yards==r.yards and r.path.roadAware==false
        and r.snapshot.segment==r.segment and r.snapshot.fraction==r.fraction
        and worldRetreadPoint(r.snapshot.selected) and r.goal.map==r.snapshot.selected.map
        and r.goal.x==r.snapshot.selected.x and r.goal.y==r.snapshot.selected.y
end

function padOpenWake.floor(r)
    local function off(fn,...)
        local v=call(fn,...)
        return ordinary(v) and v==false
    end
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    if not (ordinary(side) and (side=="Alliance" or side=="Horde") and ordinary(build)
        and (build=="71139" or build=="71309" or build=="71346")
        and (not r.side or side==r.side and build==r.build) and call(r.best,"player")==r.goal.map
        and off(r.city,r.goal.map) and off(InCombatLockdown) and off(IsIndoors) and off(IsInInstance)
        and off(IsSwimming) and off(IsFlying) and off(IsFalling)
        and off(UnitInVehicle,"player") and off(UnitOnTaxi,"player") and off(UnitIsDeadOrGhost,"player")
        and call(AT.GetWalkingTravelSuspension)==nil) then return end
    local chart=call(r.info,r.goal.map)
    if not (ordinary(chart) and type(chart)=="table" and finite(rawget(chart,"mapID"))
        and rawget(chart,"mapID")==r.goal.map and finite(rawget(chart,"mapType"))
        and rawget(chart,"mapType")== (Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)) then return end
    local pose=call(r.pose,r.goal.map,"player")
    local x,y
    if ordinary(pose) and pose then x,y=call(pose.GetXY,pose) end
    if not frac(x,y) or x==0 and y==0 then return end
    local p={map=r.goal.map,x=x,y=y}
    local ok,X,Y,Z,W=pcall(r.body,"player")
    if not (ok and finite(X) and finite(Y) and finite(Z) and finite(W) and (W==0 or W==1)
        and finite(rawget(chart,"parentMapID")) and rawget(chart,"parentMapID")== (W==0 and 1415 or 1414)
        and (not r.world or W==r.world and (X-r.x)^2+(Y-r.y)^2<=.10^2 and math.abs(Z-r.z)<=.12)) then return end
    local world,vec=call(r.forward,p.map,pose)
    local a,b
    if ordinary(vec) and vec then a,b=call(vec.GetXY,vec) end
    if not (finite(world) and world==W and finite(a) and finite(b) and (X-a)^2+(Y-b)^2<=.10^2
        and call(r.ground,p,W,X,Y,Z)==true) then return end
    return W,X,Y,Z,side,build
end


-- One already published, ordinary local pin may sponsor a world-only reveal
-- of its exact clipped pixels. The stitched callback never supplies a pin,
-- a walk, a floor, or motion evidence.
function AT.CaptureClippedStitchedPin(snapshot,map)
    local p=painted
    local v=call(GetUnitSpeed,"player")
    if not (rawequal(map,padOpenWake.stitchedHideMap) and rawequal(map,WorldMapFrame)
        and mapRoute==snapshot and p and p.snapshot==snapshot and p.minimapData
        and not (p.coldGround or positionLost) and finite(p.at) and finite(lastRefreshAt) and p.at>=lastRefreshAt
        and routeStatus=="routed" and statusQuest==-1 and selectionSource=="waypoint" and scopeWaypoint
        and wantRoute() and finite(v) and v==0) then return end
    local path,goal=snapshot.path,snapshot.selected
    local readGuide=AT.IsLevelGuideNativeWaypoint
    local guide=call(readGuide,goal)
    local api,addon,maps=OpenMapAPI,OpenMap,C_Map
    if not (path==currentPath and worldRetreadPoint(goal) and p.map==goal.map
        and p.minimapData.rawPlayerChart==goal.map and call(map.GetMapID,map)==goal.map
        and call(AT.IsActiveTownServiceWaypoint,goal)==false
        and ordinary(guide) and guide~=true
        and ordinary(api) and type(api)=="table" and ordinary(addon) and type(addon)=="table"
        and ordinary(maps) and type(maps)=="table") then return end
    local resolve=addon.GetModule
    local module=call(resolve,addon,"worldmap",true)
    if not (ordinary(module) and type(module)=="table" and call(module.OwnViewOn)==false
        and ordinary(module.WaypointPoint) and type(module.WaypointPoint)=="function") then return end
    local visible,display,side,settings,character=map.IsVisible,map.GetMapID,routeFaction(),AT.db,AT.char
    local speed,show,ownView=GetUnitSpeed,api.Showing,module.OwnViewOn
    local r={goal={map=goal.map,x=goal.x,y=goal.y},path=path,addon=addon,module=module,resolve=resolve,
        read=module.WaypointPoint,manual=AT.GetManualTaxiWalkingPin,match=AT.DoesPublishedWaypointMatch,
        echo=AT.IsNoncompetingOpenMapNativePin,epochRead=AT.GetSignedOverviewPinEpoch,
        maps=maps,best=maps.GetBestMapForUnit,pose=maps.GetPlayerMapPosition,forward=maps.GetWorldPosFromMapPos,
        body=UnitPosition,ground=AT.IsRecoveredWaypointOriginGround,info=maps.GetMapInfo,city=maps.IsCityMap}
    local sampled,points,costs,yards,seg,frac0=
        lastRefreshAt,path.waypoints,path.cumulativeYards,path.yards,snapshot.segment,snapshot.fraction
    local function same()
        local now,v=call(GetTime),call(speed,"player")
        local guide=call(readGuide,r.goal)
        return rawequal(readGuide,AT.IsLevelGuideNativeWaypoint) and ordinary(guide) and guide~=true and finite(v) and v==0 and finite(now) and finite(sampled) and now>=sampled and now-sampled<=refreshPeriod
            and lastRefreshAt==sampled and mapRoute==snapshot and currentPath==path and painted==p
            and routeStatus=="routed" and statusQuest==-1 and selectionSource=="waypoint" and scopeWaypoint
            and wantRoute() and rawequal(settings,AT.db) and rawequal(character,AT.char)
            and routeFaction()==side and rawequal(map,WorldMapFrame) and rawequal(visible,map.IsVisible)
            and call(visible,map)==true and rawequal(display,map.GetMapID) and call(display,map)==r.goal.map
            and rawequal(api,OpenMapAPI) and rawequal(show,api.Showing) and call(show)=="stitched"
            and rawequal(addon,OpenMap) and rawequal(resolve,addon.GetModule)
            and rawequal(ownView,module.OwnViewOn) and call(ownView)==false
            and rawequal(r.manual,AT.GetManualTaxiWalkingPin) and rawequal(r.match,AT.DoesPublishedWaypointMatch)
            and rawequal(r.echo,AT.IsNoncompetingOpenMapNativePin) and rawequal(r.epochRead,AT.GetSignedOverviewPinEpoch)
            and rawequal(maps,C_Map) and rawequal(r.best,maps.GetBestMapForUnit)
            and rawequal(r.pose,maps.GetPlayerMapPosition) and rawequal(r.forward,maps.GetWorldPosFromMapPos)
            and rawequal(r.info,maps.GetMapInfo) and rawequal(r.city,maps.IsCityMap)
            and rawequal(r.body,UnitPosition) and rawequal(r.ground,AT.IsRecoveredWaypointOriginGround)
            and rawequal(speed,GetUnitSpeed)
            and rawequal(path.waypoints,points) and rawequal(path.cumulativeYards,costs) and path.yards==yards
            and snapshot.segment==seg and snapshot.fraction==frac0 and worldRetreadPoint(snapshot.selected)
            and snapshot.selected.map==r.goal.map and snapshot.selected.x==r.goal.x and snapshot.selected.y==r.goal.y
    end
    if not same() then return end
    r.owner,r.epoch,r.kind=padOpenWake.owner(r)
    if not r.owner then return end
    r.world,r.x,r.y,r.z,r.side,r.build=padOpenWake.floor(r)
    if not r.world or not same() then return end
    return function()
        return same() and padOpenWake.floor(r)~=nil and padOpenWake.owner(r)~=nil and same()
    end
end

function padOpenWake.arm(map)
    if not (scopeWaypoint and statusQuest==-1 and selectionSource=="waypoint" and routeStatus=="routed"
        and call(AT.GetWorldRouteDisplayStatus)=="walking path (Blizzard)") then return end
    local snapshot,api,addon,maps=mapRoute,OpenMapAPI,OpenMap,C_Map
    if not (snapshot and snapshot.path==currentPath and worldRetreadPoint(snapshot.selected)
        and ordinary(api) and type(api)=="table" and finite(api.major) and api.major==1
        and finite(api.version) and api.version>=7 and call(api.Showing)==false
        and ordinary(addon) and type(addon)=="table" and ordinary(maps) and type(maps)=="table") then return end
    local path,goal=snapshot.path,snapshot.selected
    local points,costs=path.waypoints,path.cumulativeYards
    if not (type(points)=="table" and type(costs)=="table" and #points==#costs and #points>=2 and #points<=128
        and finite(path.yards) and finite(costs[#points]) and path.yards==costs[#points] and path.roadAware==false
        and not (path.verifiedDryFeeder or path.openMapCrossZoneProjection or path.coldForwardWaypoint
            or path.continentProjectionCarrier or path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.questSurveyPhase or path.signedAlternative or path.caveStaging or snapshot.caveStaging
            or path.freewindApproach or path.gromgolApproach or path.nearbyApproach or path.observedApproach
            or path.verifiedTurnInApproach or path.durotarFloorArc or path.teldrassilFloorArc
            or snapshot.metricWitness or snapshot.zeroAutoOrigin)) then return end
    local terminal=points[#points]
    if not (worldRetreadPoint(terminal) and terminal.map==goal.map) then return end
    for _,v in ipairs(points) do
        if not worldRetreadPoint(v) or v.map~=goal.map then return end
    end
    local resolve=addon.GetModule
    local module=call(resolve,addon,"worldmap",true)
    if not (ordinary(module) and type(module)=="table" and type(module.WaypointPoint)=="function"
        and ordinary(module.WaypointPoint) and type(api.GetPadMap)=="function"
        and ordinary(api.GetPadMap) and type(api.WorldFromMap)=="function" and ordinary(api.WorldFromMap)
        and type(api.MapFromWorld)=="function" and ordinary(api.MapFromWorld) and type(api.RegisterCallback)=="function" and ordinary(api.RegisterCallback)
        and type(api.UnregisterCallback)=="function" and ordinary(api.UnregisterCallback)) then return end
    local now,shown=call(GetTime),call(map.GetMapID,map)
    if not (finite(shown) and finite(now) and finite(lastRefreshAt) and now>=lastRefreshAt and now-lastRefreshAt<=.10) then return end
    local r={at=now,snapshot=snapshot,path=path,points=points,costs=costs,yards=path.yards,
        segment=snapshot.segment,fraction=snapshot.fraction,goal={map=goal.map,x=goal.x,y=goal.y},
        terminal=terminal,tx=terminal.x,ty=terminal.y,cell=AT.IsBundledRawStockWaypointCell,vector=CreateVector2D,
        character=AT.char,settings=AT.db,map=map,visible=map.IsVisible,display=map.GetMapID,displayed=shown,
        api=api,version=api.version,addon=addon,module=module,toWorld=api.WorldFromMap,fromWorld=api.MapFromWorld,padEnabled=module.PadViewOn,
        resolve=resolve,read=module.WaypointPoint,show=api.Showing,getPad=api.GetPadMap,
        register=api.RegisterCallback,unregister=api.UnregisterCallback,renderer=AT.RenderWorldQuestRoute,
        manual=AT.GetManualTaxiWalkingPin,match=AT.DoesPublishedWaypointMatch,
        echo=AT.IsNoncompetingOpenMapNativePin,epochRead=AT.GetSignedOverviewPinEpoch,
        maps=maps,best=maps.GetBestMapForUnit,pose=maps.GetPlayerMapPosition,forward=maps.GetWorldPosFromMapPos,
        body=UnitPosition,ground=AT.IsRecoveredWaypointOriginGround,info=maps.GetMapInfo,city=maps.IsCityMap}
    if not padOpenWake.same(r) then return end
    r.owner,r.epoch,r.kind=padOpenWake.owner(r)
    if not r.owner then return end
    r.world,r.x,r.y,r.z,r.side,r.build=padOpenWake.floor(r)
    if not r.world or not padOpenWake.same(r) then return end
    local w,v=call(r.forward,goal.map,call(r.vector,goal.x,goal.y))
    local x,y
    if ordinary(v) and v then x,y=call(v.GetXY,v) end
    if not (finite(w) and w==r.world and finite(x) and finite(y) and call(r.cell,terminal,w,x,y)==true
        and padOpenWake.same(r) and padOpenWake.owner(r)) then return end
    padOpenWake.pending=r
    local ok=pcall(r.register,r,"OpenMap_Showing",function(event,view)
        if padOpenWake.pending~=r then return end
        padOpenWake.clear()
        local t=call(GetTime)
        if event~="OpenMap_Showing" or not ordinary(view) or view~="pad"
            or not finite(t) or t<r.at or t-r.at>.10 or refreshing or not padOpenWake.same(r)
            or call(r.show)~="pad" then return end
        local host,id,u=call(r.getPad)
        if not ordinary(host) or not host or not finite(id) or id~=947 or not finite(u)
            or (type(host)~="table" and type(host)~="userdata") or call(host.IsVisible,host)~=true or not padOpenWake.floor(r) or not padOpenWake.owner(r)
            or not padOpenWake.same(r) or call(r.show)~="pad" then return end
        -- The normal controller renderer still verifies both transforms,
        -- chart, viewport, visible host and owner before keeping any pixels.
        pcall(r.renderer,"routed",-1,r.snapshot)
    end)
    if not ok then padOpenWake.clear() end
end

-- The OpenMap mode notice can move a literal signed cross-zone path to
-- another host, not create a route or take either provider's waypoint.
function padOpenWake.crossAtlasModeProof(s,openRead,r)
    local p=painted
    local d=p and p.minimapData
    local path,goal=s.path,s.selected
    local maps,body,speed=C_Map,UnitPosition,GetUnitSpeed
    local owner,match,epochRead=AT.GetManualTaxiWalkingPin,AT.DoesPublishedWaypointMatch,AT.GetSignedOverviewPinEpoch
    local echo,proof=AT.IsNoncompetingOpenMapNativePin,AT.GetSignedCrossAtlasPaintProof
    local buildRead,city,vec=GetBuildInfo,maps and maps.IsCityMap,CreateVector2D
    local sampled,character,settings=lastRefreshAt,AT.char,AT.db
    if not (d and mapRoute==s and p.snapshot==s and p.status=="routed" and finite(sampled)
        and path==currentPath and ordinary(maps) and type(maps)=="table" and worldRetreadPoint(goal)
        and p.map==r.map and d.rawPlayerChart==r.map and r.map~=goal.map and d.path==path and finite(p.minimapEpoch)
        and not (p.coldGround or d.recoveredOrigin or positionLost or s.metricWitness or s.caveStaging)
        and finite(d.freshX) and finite(d.freshY) and finite(d.freshZ) and d.freshWorld==r.world
        and rawequal(d.freshMaps,maps) and rawequal(d.freshBody,body)
        and rawequal(d.freshPosition,r.pose) and rawequal(d.freshForward,r.forward)
        and worldRetreadPoint(r.goal) and r.goal.map==goal.map and r.goal.x==goal.x and r.goal.y==goal.y
        and (d.freshX-r.x)^2+(d.freshY-r.y)^2<=.03^2 and math.abs(d.freshZ-r.z)<=.12) then return end
    local points,costs,seg,pct,yards=path.waypoints,path.cumulativeYards,s.segment,s.fraction,path.yards
    if not (rawequal(points,r.vertices) and rawequal(costs,r.costs) and yards==r.yards
        and sameColdQuestPath(path,goal,goal) and #points<=128 and #points==#r.points
        and not (path.verifiedDryFeeder or path.openMapCrossZoneProjection or path.coldForwardWaypoint
            or path.continentProjectionCarrier or path.durotarFloorArc or path.teldrassilFloorArc)) then return end
    local source,kind=maps.GetBestMapForUnit,Enum and Enum.UIMapType
    local root=r.world==0 and 1415 or 1414
    local function typed(map,t,parent)
        local row=call(r.info,map)
        return ordinary(row) and type(row)=="table" and finite(rawget(row,"mapID")) and rawget(row,"mapID")==map
            and finite(rawget(row,"mapType")) and rawget(row,"mapType")==t
            and finite(rawget(row,"parentMapID")) and rawget(row,"parentMapID")==parent
    end
    local function off(fn,...)
        local v=call(fn,...)
        return ordinary(v) and v==false
    end
    local tokenBefore,ownerKind
    local function current()
        local now,vel=call(GetTime),call(speed,"player")
        local _,build=call(buildRead)
        return not refreshing and finite(now) and now>=sampled and now-sampled<refreshPeriod
            and finite(vel) and vel==0 and wantRoute() and rawequal(speed,GetUnitSpeed)
            and ordinary(build) and (build=="71139" or build=="71309" or build=="71346")
            and lastRefreshAt==sampled and selectionSource=="waypoint" and statusQuest==-1
            and scopeWaypoint and routeStatus=="routed" and painted==p and mapRoute==s and currentPath==path
            and rawequal(character,AT.char) and rawequal(settings,AT.db) and routeFaction()==p.faction
            and rawequal(maps,C_Map) and rawequal(body,UnitPosition) and rawequal(city,maps.IsCityMap)
            and rawequal(vec,CreateVector2D) and rawequal(buildRead,GetBuildInfo)
            and rawequal(owner,AT.GetManualTaxiWalkingPin) and rawequal(match,AT.DoesPublishedWaypointMatch)
            and rawequal(epochRead,AT.GetSignedOverviewPinEpoch) and rawequal(echo,AT.IsNoncompetingOpenMapNativePin)
            and rawequal(proof,AT.GetSignedCrossAtlasPaintProof) and rawequal(call(proof,path),r)
            and call(r.current)==true and rawequal(source,maps.GetBestMapForUnit)
            and call(source,"player")==r.map and call(AT.GetWalkingTravelSuspension)==nil
            and off(city,r.map) and off(city,goal.map) and off(InCombatLockdown) and off(IsIndoors)
            and off(IsInInstance) and off(IsSwimming) and off(IsFlying) and off(IsFalling)
            and off(UnitInVehicle,"player") and off(UnitOnTaxi,"player") and off(UnitIsDeadOrGhost,"player")
            and rawequal(path.waypoints,points) and rawequal(path.cumulativeYards,costs) and path.yards==yards
            and s.segment==seg and s.fraction==pct and worldRetreadPoint(s.selected)
            and s.selected.map==r.goal.map and s.selected.x==r.goal.x and s.selected.y==r.goal.y
    end
    local function verified()
        if not current() or not typed(root,kind and kind.Continent or 2,947)
            or not typed(r.map,kind and kind.Zone or 3,root) or not typed(goal.map,kind and kind.Zone or 3,root) then return false end
        local readBody,x,y,z,w=pcall(body,"player")
        local pos=call(r.pose,r.map,"player")
        local u,v
        if ordinary(pos) and pos then u,v=call(pos.GetXY,pos) end
        if not (readBody and finite(x) and finite(y) and finite(z) and finite(w) and w==r.world
            and (r.x-x)^2+(r.y-y)^2<=.03^2 and math.abs(r.z-z)<=.12
            and frac(u,v) and (u~=0 or v~=0)) then return false end
        local W,forward=call(r.forward,r.map,pos)
        local X,Y
        if ordinary(forward) and forward then X,Y=call(forward.GetXY,forward) end
        local backID,back=call(r.inverse,w,call(vec,x,y),r.map)
        local a,b
        if ordinary(back) and back then a,b=call(back.GetXY,back) end
        if not (finite(W) and W==w and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=.03^2
            and finite(backID) and backID==r.map and frac(a,b)
            and math.abs(a-u)<=1e-7 and math.abs(b-v)<=1e-7) then return false end
        local ok,g,o,epoch,mode=pcall(owner,goal.map)
        if not (ok and worldRetreadPoint(g) and g.map==goal.map and g.x==goal.x and g.y==goal.y
            and ordinary(o) and type(o)=="table" and finite(epoch) and epoch==p.minimapEpoch
            and ordinary(mode) and (mode=="native" or mode=="openmap")
            and (not tokenBefore or rawequal(o,tokenBefore) and ownerKind==mode)
            and call(match,path,mode=="openmap" and o or nil,mode=="native" and g.map or nil)==true) then return false end
        local read,id,gx,gy,owns=pcall(openRead)
        if mode=="native" then
            if openRead==nil then
                if not (ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
                    and ordinary(MapWiseAPI) and MapWiseAPI==nil) then return false end
            elseif call(echo,read,id,gx,gy,owns,g)~=true then return false end
        elseif not (read and ordinary(owns) and owns==true and finite(id) and id==g.map
            and frac(gx,gy) and gx==g.x and gy==g.y) then return false end
        local n,e=call(epochRead)
        if not (finite(e) and e==epoch and (mode=="native" and rawequal(n,o)
            or mode=="openmap" and ordinary(n) and n==nil) and current()) then return false end
        tokenBefore,ownerKind=o,mode
        return true
    end
    return verified
end

-- The stock atlas can change chart without changing either the player or
-- pin. The native callback may repaint only an extant signed local walk.
function padOpenWake.stockChartProof(s,openRead,cross)
    if cross then return padOpenWake.crossAtlasModeProof(s,openRead,cross) end
    local p=painted
    local d=p and p.minimapData
    local path,goal=s.path,s.selected
    local maps,body,speed=C_Map,UnitPosition,GetUnitSpeed
    local owner,match,epochRead=AT.GetManualTaxiWalkingPin,AT.DoesPublishedWaypointMatch,AT.GetSignedOverviewPinEpoch
    local echo,ground=AT.IsNoncompetingOpenMapNativePin,AT.IsRecoveredWaypointOriginGround
    local sampled,character,settings=lastRefreshAt,AT.char,AT.db
    if not (d and mapRoute==s and p.snapshot==s and p.status=="routed" and finite(sampled)
        and path==currentPath and ordinary(maps) and type(maps)=="table" and worldRetreadPoint(goal)
        and p.map==goal.map and d.rawPlayerChart==goal.map and d.path==path and finite(p.minimapEpoch)
        and not (p.coldGround or d.recoveredOrigin or positionLost or s.metricWitness or s.caveStaging)
        and finite(d.freshX) and finite(d.freshY) and finite(d.freshZ) and finite(d.freshWorld)
        and rawequal(d.freshMaps,maps) and rawequal(d.freshBody,body)
        and rawequal(d.freshPosition,maps.GetPlayerMapPosition) and rawequal(d.freshForward,maps.GetWorldPosFromMapPos)) then return end
    local points,costs,seg,pct,yards=path.waypoints,path.cumulativeYards,s.segment,s.fraction,path.yards
    if not (ordinary(points) and type(points)=="table" and ordinary(costs) and type(costs)=="table"
        and #points>=2 and #points<=128 and #points==#costs and finite(yards) and costs[#points]==yards
        and path.roadAware==false and not (path.verifiedDryFeeder or path.openMapCrossZoneProjection
            or path.coldForwardWaypoint or path.continentProjectionCarrier or path.measuredFloorOrigin
            or path.surveyedNarrowOrigin or path.questSurveyPhase or path.signedAlternative or path.caveStaging
            or path.freewindApproach or path.gromgolApproach or path.nearbyApproach or path.observedApproach
            or path.verifiedTurnInApproach or path.durotarFloorArc or path.teldrassilFloorArc)) then return end
    local terminal=points[#points]
    if not (worldRetreadPoint(terminal) and terminal.map==goal.map and sameColdQuestPath(path,goal,goal)) then return end
    local r={goal={map=goal.map,x=goal.x,y=goal.y},world=d.freshWorld,x=d.freshX,y=d.freshY,z=d.freshZ,
        maps=maps,body=body,ground=ground,best=maps.GetBestMapForUnit,pose=maps.GetPlayerMapPosition,
        forward=maps.GetWorldPosFromMapPos,info=maps.GetMapInfo,city=maps.IsCityMap}
    local cell,vector=AT.IsBundledRawStockWaypointCell,CreateVector2D
    local w,pos=call(r.forward,r.goal.map,call(vector,r.goal.x,r.goal.y))
    local gx,gy
    if ordinary(pos) and pos then gx,gy=call(pos.GetXY,pos) end
    if not (finite(w) and w==r.world and finite(gx) and finite(gy) and call(cell,terminal,w,gx,gy)==true) then return end
    local tx,ty=terminal.x,terminal.y
    local pinToken,pinKind
    local function current()
        local now,v=call(GetTime),call(speed,"player")
        return not refreshing and finite(now) and now>=sampled and now-sampled<refreshPeriod
            and finite(v) and v==0 and wantRoute() and rawequal(speed,GetUnitSpeed)
            and lastRefreshAt==sampled and selectionSource=="waypoint" and statusQuest==-1
            and scopeWaypoint and routeStatus=="routed" and painted==p and mapRoute==s and currentPath==path
            and rawequal(character,AT.char) and rawequal(settings,AT.db) and routeFaction()==p.faction
            and rawequal(maps,C_Map) and rawequal(body,UnitPosition) and rawequal(r.best,maps.GetBestMapForUnit)
            and rawequal(r.pose,maps.GetPlayerMapPosition) and rawequal(r.forward,maps.GetWorldPosFromMapPos)
            and rawequal(r.info,maps.GetMapInfo) and rawequal(r.city,maps.IsCityMap) and rawequal(ground,AT.IsRecoveredWaypointOriginGround)
            and rawequal(cell,AT.IsBundledRawStockWaypointCell) and rawequal(vector,CreateVector2D)
            and rawequal(owner,AT.GetManualTaxiWalkingPin) and rawequal(match,AT.DoesPublishedWaypointMatch)
            and rawequal(epochRead,AT.GetSignedOverviewPinEpoch) and rawequal(echo,AT.IsNoncompetingOpenMapNativePin)
            and rawequal(path.waypoints,points) and rawequal(path.cumulativeYards,costs) and path.yards==yards
            and rawequal(points[#points],terminal) and terminal.x==tx and terminal.y==ty and terminal.map==r.goal.map
            and s.segment==seg and s.fraction==pct and worldRetreadPoint(s.selected)
            and s.selected.map==r.goal.map and s.selected.x==r.goal.x and s.selected.y==r.goal.y
    end
    return function()
        if not current() or not padOpenWake.floor(r) then return false end
        local ok,point,token,epoch,kind=pcall(owner,r.goal.map)
        if not (ok and worldRetreadPoint(point) and point.map==r.goal.map and point.x==r.goal.x and point.y==r.goal.y
            and ordinary(token) and type(token)=="table" and finite(epoch) and epoch==p.minimapEpoch
            and (kind=="native" or kind=="openmap" and openRead)
            and (not pinToken or rawequal(pinToken,token) and pinKind==kind)
            and call(match,path,kind=="openmap" and token or nil,kind=="native" and point.map or nil)==true) then return false end
        if openRead then
            local ok,id,x,y,owns=pcall(openRead)
            if kind=="native" then
                if call(echo,ok,id,x,y,owns,point)~=true then return false end
            elseif not (ok and ordinary(owns) and owns==true and finite(id) and id==point.map
                and frac(x,y) and x==point.x and y==point.y) then return false end
        end
        local native,liveEpoch=call(epochRead)
        if not (liveEpoch==epoch and (kind=="native" and rawequal(native,token) or kind=="openmap" and native==nil)
            and current()) then return false end
        pinToken,pinKind=token,kind
        return true
    end
end


-- The ordinary native pin may hide a different, already selected quest.
-- Observe that exact objective once per published pin; never set focus.
-- Bind the observed host, not an event's chart or a mode guess.
function watchedSwitch.pinClearSurface(chart)
    local map,api,addon=WorldMapFrame,OpenMapAPI,OpenMap
    if not (ordinary(map) and type(map)=="table" and call(map.IsVisible,map)==true
        and call(map.GetMapID,map)==chart and ordinary(MapWiseAPI) and MapWiseAPI==nil) then return end
    local visible,display,scroll=map.IsVisible,map.GetMapID,map.ScrollContainer
    local mode,read,host,hostVisible,scope,resolve,dungeon,ownView
    if api~=nil or addon~=nil then
        if not (ordinary(api) and type(api)=="table" and finite(api.major) and api.major==1
            and finite(api.version) and api.version==7 and ordinary(addon) and type(addon)=="table") then return end
        mode=call(api.Showing)
        resolve=addon.GetModule
        scope=call(resolve,addon,"worldmap",true)
        if not (ordinary(mode) and ordinary(scope) and type(scope)=="table") then return end
        dungeon,ownView=scope.DungeonViewShown,scope.OwnViewOn
        if not (call(dungeon)==false and call(ownView)==false) then return end
        if mode=="pad" then
            read=api.GetPadMap
            local id
            host,id=call(read)
            if not (ordinary(host) and type(host)=="table" and finite(id) and id==947
                and call(host.IsVisible,host)==true) then return end
            hostVisible=host.IsVisible
        elseif not (ordinary(mode) and mode==false) then return end
    end
    local world=mode=="pad" and "walking path (OpenMap controller)" or "walking path (Blizzard)"
    local show=api and api.Showing
    return function()
        if not (rawequal(map,WorldMapFrame) and rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
            and ordinary(MapWiseAPI) and MapWiseAPI==nil
            and rawequal(map.IsVisible,visible) and call(visible,map)==true
            and rawequal(map.GetMapID,display) and call(display,map)==chart and rawequal(scroll,map.ScrollContainer)) then return false end
        if api then
            local currentMode=call(show)
            if not (rawequal(show,api.Showing) and ordinary(currentMode) and currentMode==mode
                and rawequal(resolve,addon.GetModule) and rawequal(scope,call(resolve,addon,"worldmap",true))
                and rawequal(dungeon,scope.DungeonViewShown) and rawequal(ownView,scope.OwnViewOn)
                and call(dungeon)==false and call(ownView)==false) then return false end
        end
        if not read then return true end
        local frame,id=call(read)
        return rawequal(api.GetPadMap,read) and ordinary(frame) and rawequal(host,frame) and finite(id) and id==947
            and rawequal(host.IsVisible,hostVisible) and call(hostVisible,host)==true
    end,world
end

-- The ready case is still an underlying native selection. Pin removal
-- does not name a recipient, and an archived-only receiver cannot seed it.
function watchedSwitch.seedPinClearReady(d,id,epoch)
    local log,maps,stock=C_QuestLog,C_Map,C_SuperTrack
    local map=d.origin.map
    local endpoint=AT.IsBundledColdOutdoorPin
    local global,scoped=log and log.GetNextWaypoint,log and log.GetNextWaypointForMap
    local area,x,y=call(global,id)
    local ax,ay=call(scoped,id,map)
    if not (finite(area) and area==map and frac(x,y) and (x~=0 or y~=0)
        and finite(ax) and finite(ay) and ax==x and ay==y and call(log.ReadyForTurnIn,id)==true) then return end
    local point={map=map,x=x,y=y}
    local capture=AT.CaptureExplicitOpenMapReadyScope
    local authority=call(capture,id,point,true)
    if not (ordinary(authority) and type(authority)=="table" and authority.watchOnly==false
        and authority.awaitingNative==nil and call(authority.scene)==true) then return end
    local _,build=call(GetBuildInfo)
    local r={quest=id,map=map,goal=point,maps=maps,stock=stock,log=log,db=AT.db,char=AT.char,
        body=UnitPosition,best=maps.GetBestMapForUnit,pose=maps.GetPlayerMapPosition,
        forward=maps.GetWorldPosFromMapPos,info=maps.GetMapInfo,city=maps.IsCityMap,ground=AT.IsRecoveredWaypointOriginGround,
        openAPI=OpenMapAPI,openAddon=OpenMap,nativeRead=maps.GetUserWaypoint,nativeHas=maps.HasUserWaypoint,
        side=routeFaction(),build=build,epoch=epoch,epochRead=AT.GetSignedOverviewPinEpoch}
    r.world,r.x,r.y,r.z=padOpenWake.floor(r)
    if not finite(r.world) or call(endpoint,point,r.world)~=true
        or call(AT.IsFactionWalkSegmentSafe,point,point)~=true then return end
    if not ordinary(r.openAddon) or not ordinary(r.openAPI) then return end
    if r.openAddon~=nil then
        if type(r.openAddon)~="table" then return end
        r.openResolve=r.openAddon.GetModule
        r.openModule=call(r.openResolve,r.openAddon,"worldmap",true)
        if not ordinary(r.openModule) or type(r.openModule)~="table" then return end
        r.openRead=r.openModule.WaypointPoint
        if type(r.openRead)~="function" then return end
    elseif r.openAPI~=nil then return end
    local safeSegment=AT.IsFactionWalkSegmentSafe
    local scene=authority.scene
    local guide=AT.IsLevelGuideNativeWaypoint
    if guide~=nil and call(guide,d.selected)~=false then return end
    function r.current(at)
        local now=call(GetTime)
        if not (finite(now) and finite(at) and now>=at and now-at<=.8 and wantRoute() and AT.db.autoFocus==false
            and rawequal(r.char,AT.char) and rawequal(r.db,AT.db) and rawequal(log,C_QuestLog)
            and rawequal(maps,C_Map) and rawequal(stock,C_SuperTrack) and rawequal(r.body,UnitPosition)
            and rawequal(r.best,maps.GetBestMapForUnit) and rawequal(r.pose,maps.GetPlayerMapPosition)
            and rawequal(r.forward,maps.GetWorldPosFromMapPos) and rawequal(r.info,maps.GetMapInfo)
            and rawequal(r.city,maps.IsCityMap) and rawequal(r.ground,AT.IsRecoveredWaypointOriginGround)
            and rawequal(r.epochRead,AT.GetSignedOverviewPinEpoch) and rawequal(capture,AT.CaptureExplicitOpenMapReadyScope)
            and rawequal(scene,authority.scene) and rawequal(global,log.GetNextWaypoint)
            and rawequal(scoped,log.GetNextWaypointForMap) and rawequal(endpoint,AT.IsBundledColdOutdoorPin)
            and rawequal(safeSegment,AT.IsFactionWalkSegmentSafe) and rawequal(guide,AT.IsLevelGuideNativeWaypoint)
            and point.map==map and point.x==x and point.y==y and selectedTaxiNoPin(r)
            and call(AT.HasPriorityWaypoint)==false and padOpenWake.floor(r)==r.world) then return false end
        local q,role=call(AT.GetWalkingNavigationID)
        local m,u,v=call(global,id)
        local a,b=call(scoped,id,map)
        if not (finite(q) and q==id and ordinary(role) and role=="turn-in" and finite(m) and m==map
            and frac(u,v) and u==x and v==y and frac(a,b) and a==x and b==y and call(scene)==true
            and call(endpoint,point,r.world)==true and call(safeSegment,point,point)==true) then return false end
        local owner,rev=call(r.epochRead)
        return ordinary(owner) and owner==nil and finite(rev) and rev==epoch+1 and selectedTaxiNoPin(r)
    end
    return r
end

function watchedSwitch.pinClearSeed(d,old,epoch)
    if old and old.snapshot.path==d.path and old.minimapEpoch==epoch then return old.pinClearSeed end
    local goal,path=d.selected,d.path
    if not (AT.db and AT.db.autoFocus==false and finite(epoch) and worldRetreadPoint(goal)
        and d.rawPlayerChart==goal.map and d.origin.map==goal.map and not (d.recoveredOrigin or d.coldGround
            or d.bodyX or d.metricWitness or d.caveStaging) and sameColdQuestPath(path,goal,goal)
        and not (path.verifiedDryFeeder or path.continentProjectionCarrier or path.coldForwardWaypoint
            or path.durotarFloorArc or path.teldrassilFloorArc)
        and call(AT.IsActiveTownServiceWaypoint,goal)==false) then return end
    local pin=AT.GetManualTaxiWalkingPin
    local ok,p,owner,revision,source=pcall(pin,goal.map)
    if not (ok and worldRetreadPoint(p) and p.map==goal.map and p.x==goal.x and p.y==goal.y
        and ordinary(owner) and type(owner)=="table" and finite(revision) and revision==epoch
        and ordinary(source) and source=="native" and call(AT.DoesPublishedWaypointMatch,path,nil,p.map)==true) then return end
    local reader=AT.ReadSelectedTaxiObjective
    local nav,role=call(AT.GetQuestNavigationID)
    local stock=C_SuperTrack
    local kind=Enum and Enum.SuperTrackingType and Enum.SuperTrackingType.Quest
    if not (finite(nav) and nav>0 and ordinary(role) and (role=="selected" or role=="turn-in") and stock
        and finite(kind) and call(stock.GetHighestPrioritySuperTrackingType)==kind) then return end
    local ready
    local target
    if role=="selected" then target=call(reader,nav,goal.map)
    else
        ready=watchedSwitch.seedPinClearReady(d,nav,epoch)
        target=ready and ready.goal
    end
    if not (worldRetreadPoint(target) and target.map==goal.map and (target.x~=goal.x or target.y~=goal.y)) then return end
    local nowOwner,nowEpoch=call(AT.GetSignedOverviewPinEpoch)
    if not (ordinary(nowOwner) and rawequal(nowOwner,owner) and finite(nowEpoch) and nowEpoch==epoch
        and call(AT.DoesPublishedWaypointMatch,path,nil,p.map)==true) then return end
    local surface,world=watchedSwitch.pinClearSurface(goal.map)
    if not surface then return end
    return {path=path,owner=owner,epoch=epoch,quest=nav,map=goal.map,surface=surface,world=world,
        goal={map=target.map,x=target.x,y=target.y},reader=reader,db=AT.db,char=AT.char,maps=C_Map,stock=stock,log=C_QuestLog,
        api=OpenMapAPI,addon=OpenMap,ready=ready}
end

function watchedSwitch.notePinClear(first,second)
    -- An extra notification can stand for a different placement/clear.
    -- Keep its ordinary reconciliation, not the earlier paint authority.
    if watchedSwitch.pinClear~=nil then watchedSwitch.pinClear=false;return end
    local p=painted
    local r=p and p.pinClearSeed
    if not (r and scopeWaypoint and selectionSource=="waypoint" and routeStatus=="routed"
        and statusQuest==-1 and p.snapshot==mapRoute and p.snapshot.path==r.path
        and currentPath==r.path and p.minimapEpoch==r.epoch and p.minimapData
        and call(r.surface)==true and call(AT.GetWorldRouteDisplayStatus)==r.world
        and ordinary(first) and first==nil and ordinary(second) and second==nil) then return end
    local _,before=call(AT.GetSignedOverviewPinEpoch)
    local now=call(GetTime)
    if not (finite(before) and before==r.epoch and finite(now) and finite(p.at)
        and now>=p.at and now-p.at<=.8) then return end
    watchedSwitch.pinClear={r=r,paint=p,at=now}
end

function watchedSwitch.consumePinClear()
    local request=watchedSwitch.pinClear
    watchedSwitch.pinClear=nil
    local r=request and request.r
    local now=call(GetTime)
    if not (r and request.paint==painted and painted.snapshot==mapRoute and mapRoute.path==r.path
        and routeStatus=="routed" and selectionSource=="waypoint" and scopeWaypoint
        and rawequal(r.reader,AT.ReadSelectedTaxiObjective) and rawequal(r.db,AT.db) and rawequal(r.char,AT.char)
        and rawequal(r.maps,C_Map) and rawequal(r.log,C_QuestLog) and rawequal(r.stock,C_SuperTrack)
        and rawequal(r.api,OpenMapAPI) and rawequal(r.addon,OpenMap)
        and finite(now) and now>=request.at and now-request.at<=.8
        and call(r.maps.GetBestMapForUnit,"player")==r.map and call(r.surface)==true) then return end
    local q,kind=call(AT.GetWalkingNavigationID)
    local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
    if not (finite(q) and q==r.quest and ordinary(kind) and kind==(r.ready and "turn-in" or "selected")
        and ordinary(owner) and owner==nil and finite(epoch) and epoch==r.epoch+1) then return end
    if r.ready then
        local function current()
            return call(r.surface)==true and call(r.ready.current,request.at)==true and call(r.surface)==true
        end
        if current() then return {quest=q,map=r.map,goal=r.ready.goal,world=r.ready.world,current=current,ready=true} end
        return
    end
    local t=notePausedAutomaticRoute(q,"selected",r.map,nil,false,true)
    if not (t and t.epoch==epoch and t.side==painted.faction) then return end
    local pose=exteriorProof(t,true)
    if not pose then return end
    t.markerPose=pose
    t.stockSwitch,t.switchX,t.switchY,t.pinOwner=true,pose.x,pose.y,nil
    local g=exteriorProof(t)
    if not (g and g.map==r.map and g.x==r.goal.x and g.y==r.goal.y) then return end
    local function current()
        local a,b,c=exteriorProof(t)
        return a~=nil and a.map==r.map and a.x==r.goal.x and a.y==r.goal.y
            and b==pose.x and c==pose.y and call(r.surface)==true
    end
    return {quest=q,map=r.map,goal=r.goal,current=current}
end


-- A ready path can stop being relevant while the same native quest is still
-- watched. A tagged notice only wakes the exact, newly short item objective.
function watchedSwitch.readyItemRead(quest,completed)
    local log=C_QuestLog
    local data=AT.NQTDB
    local facts=AT.ForeverQuestFacts and AT.ForeverQuestFacts[quest]
    local refs=data and data.ObjectiveSpots and data.ObjectiveSpots[quest]
    if not (log and ordinary(facts) and type(facts)=="table" and rawget(facts,4)==nil
        and ordinary(refs) and type(refs)=="table" and #refs==1 and next(refs,1)==nil) then return end
    local f,r=rawget(facts,3),rawget(refs,1)
    if not (ordinary(f) and type(f)=="table" and ordinary(r) and type(r)=="table"
        and rawget(r,1)=="item") then return end
    local item,required,record=rawget(r,2),rawget(r,3),rawget(r,6)
    if not (finite(item) and item>0 and item%1==0 and finite(required) and required>0 and required%1==0
        and rawget(f,1)==item and rawget(f,2)==required) then return end
    local list=call(log.GetQuestObjectives,quest)
    if not (ordinary(list) and type(list)=="table" and #list==1 and next(list,1)==nil) then return end
    local o=rawget(list,1)
    if not (ordinary(o) and type(o)=="table") then return end
    local kind,count,have,done=rawget(o,"type"),rawget(o,"numRequired"),rawget(o,"numFulfilled"),rawget(o,"finished")
    local ready=call(log.ReadyForTurnIn,quest)
    if not (ordinary(kind) and kind=="item" and finite(count) and count==required
        and finite(have) and have%1==0 and have>=0 and ordinary(done) and done==completed
        and (completed and have==required or not completed and have<required)
        and ordinary(ready) and ready==completed) then return end
    for _,key in ipairs({"itemID","itemId","objectiveID","objectiveId"}) do
        local value=rawget(o,key)
        if not ordinary(value) or value~=nil and (not finite(value)
            or value~=((key=="itemID" or key=="itemId") and item or record)) then return end
    end
    local seen=rawget(o,"itemID") or rawget(o,"itemId")
    local finishedText=rawget(o,"text")
    if not ordinary(finishedText) or finishedText~=nil and type(finishedText)~="string" then return end
    if not seen or finishedText and finishedText~="" then
        local locale=call(GetLocale)
        local names=AT.ForeverQuestItemNames
        local label=names and names[item]
        if ordinary(label) and type(label)=="string" and label~=""
            and (locale=="enUS" or locale=="enGB") and finishedText and #finishedText<=220 then
            local plain,n,d=finishedText:match("^%s*(.-)%s*:%s*(%d+)%s*/%s*(%d+)%s*$")
            if not plain then n,d,plain=finishedText:match("^%s*(%d+)%s*/%s*(%d+)%s+(.-)%s*$") end
            if not plain then plain,n,d=finishedText:match("^%s*(.-)%s+(%d+)%s*/%s*(%d+)%s*$") end
            if not plain or plain~=label or tonumber(n)~=have or tonumber(d)~=required then return end
        else return end
    end
    return item,required,have
end

function watchedSwitch.readyItemManual(r)
    local log,stock=r.log,r.stock
    local nav,role=call(AT.GetWalkingNavigationID)
    local types=Enum and Enum.QuestWatchType
    local tracks=Enum and Enum.SuperTrackingType
    if not (rawequal(log,C_QuestLog) and rawequal(stock,C_SuperTrack) and rawequal(r.db,AT.db)
        and rawequal(r.character,AT.char) and AT.db and AT.db.autoFocus==false and wantRoute()
        and finite(nav) and nav==r.quest and ordinary(role) and (role=="turn-in" or role=="selected")
        and finite(types and types.Manual) and finite(tracks and tracks.Quest)
        and rawequal(r.watch,log.GetQuestWatchType) and rawequal(r.index,log.GetQuestIDForQuestWatchIndex)
        and rawequal(r.count,log.GetNumQuestWatches) and rawequal(r.objectives,log.GetQuestObjectives)
        and rawequal(r.ready,log.ReadyForTurnIn) and rawequal(r.reader,AT.ReadSelectedTaxiObjective)
        and rawequal(r.epochRead,AT.GetSignedOverviewPinEpoch)) then return end
    local count,id,mode=call(r.count),call(r.index,1),call(r.watch,r.quest)
    local priority,tracking,selected=call(stock.GetHighestPrioritySuperTrackingType),
        call(stock.IsSuperTrackingQuest),call(stock.GetSuperTrackedQuestID)
    local held,hasPin=call(log.IsOnQuest,r.quest),call(AT.HasPriorityWaypoint)
    if not (finite(count) and count==1 and finite(id) and id==r.quest and finite(mode) and mode==types.Manual
        and finite(priority) and priority==tracks.Quest and ordinary(tracking) and tracking==true
        and finite(selected) and selected==r.quest and ordinary(held) and held==true
        and ordinary(hasPin) and hasPin==false) then return end
    local owner,epoch=call(r.epochRead)
    if ordinary(owner) and owner==nil and finite(epoch) and epoch==r.epoch then return role end
end

function watchedSwitch.seedReadyItem(d,old,quest)
    local log,maps,stock=C_QuestLog,C_Map,C_SuperTrack
    local path,goal=d.path,d.selected
    if not (finite(quest) and quest>0 and routeStatus=="routed" and worldRetreadPoint(goal)
        and goal.map==d.origin.map and d.rawPlayerChart==goal.map and log and maps and stock
        and AT.db and AT.db.autoFocus==false and (AT.ForeverQuestFacts and AT.ForeverQuestFacts[quest])
        and not (d.recoveredOrigin or d.coldGround or d.metricWitness or d.bodyX or d.bodyY or d.caveStaging)
        and sameColdQuestPath(path,goal,goal) and not (path.verifiedDryFeeder or path.continentProjectionCarrier
            or path.durotarFloorArc or path.teldrassilFloorArc or path.gromgolApproach or path.freewindApproach)) then return end
    if old and old.snapshot.path==path and old.readyItemChecked then return old.readyItem end
    local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
    if not (ordinary(owner) and owner==nil and finite(epoch)) then return end
    local r={quest=quest,path=path,goal={map=goal.map,x=goal.x,y=goal.y},maps=maps,log=log,stock=stock,
        watch=log.GetQuestWatchType,index=log.GetQuestIDForQuestWatchIndex,count=log.GetNumQuestWatches,
        ready=log.ReadyForTurnIn,objectives=log.GetQuestObjectives,epochRead=AT.GetSignedOverviewPinEpoch,epoch=epoch,
        reader=AT.ReadSelectedTaxiObjective,character=AT.char,db=AT.db}
    if watchedSwitch.readyItemManual(r)~="turn-in" then return end
    local ready=call(AT.CaptureExplicitOpenMapReadyScope,quest,goal,true)
    if not (ordinary(ready) and type(ready)=="table" and ready.watchOnly==false
        and ready.awaitingNative==nil and call(ready.scene)==true) then return end
    local item,limit=watchedSwitch.readyItemRead(quest,true)
    if not item then return end
    local surface,world=watchedSwitch.pinClearSurface(goal.map)
    if not surface then return end
    r.item,r.limit,r.surface,r.world=item,limit,surface,world
    return r
end

function watchedSwitch.noteReadyItem(quest,tag)
    local p=painted
    local r=p and p.readyItem
    if not (r and finite(quest) and quest==r.quest and ordinary(tag) and tag==nil
        and selectionSource=="turn-in" and scopeTurnIn and scopeQuest==quest and statusQuest==quest
        and routeStatus=="routed" and p.snapshot==mapRoute and currentPath==r.path
        and call(r.surface)==true and call(AT.GetWorldRouteDisplayStatus)==r.world) then return end
    local now=call(GetTime)
    if not (finite(now) and finite(p.at) and now>=p.at and now-p.at<=.8
        and watchedSwitch.readyItemManual(r)=="selected") then return end
    local item,n,have=watchedSwitch.readyItemRead(quest,false)
    if item~=r.item or n~=r.limit then return end
    local pending=watchedSwitch.readyItemPending
    if pending==false then return end
    if pending then
        if pending.r~=r or pending.have~=have or pending.paint~=p then watchedSwitch.readyItemPending=false end
    else watchedSwitch.readyItemPending={r=r,paint=p,have=have,at=now} end
    return true
end

function watchedSwitch.consumeReadyItem()
    local pending=watchedSwitch.readyItemPending
    watchedSwitch.readyItemPending=nil
    local r=pending and pending.r
    local now=call(GetTime)
    if not (r and pending.paint==painted and painted.snapshot==mapRoute and mapRoute.path==r.path
        and scopeTurnIn and selectionSource=="turn-in" and statusQuest==r.quest
        and rawequal(r.maps,C_Map) and call(r.surface)==true and finite(now) and now>=pending.at
        and now-pending.at<=.8 and watchedSwitch.readyItemManual(r)=="selected") then return end
    local q,map=r.quest,r.goal.map
    local t=notePausedAutomaticRoute(q,"selected",map,nil,false,true)
    if not (t and t.epoch==r.epoch and t.side==painted.faction) then return end
    local pose=exteriorProof(t,true)
    if not pose then return end
    t.markerPose=pose
    t.stockSwitch,t.switchX,t.switchY,t.pinOwner=true,pose.x,pose.y,nil
    local g=exteriorProof(t)
    if not (g and g.map==map and (g.x~=r.goal.x or g.y~=r.goal.y)
        and call(AT.IsBundledColdOutdoorPin,r.goal,pose.world)==true) then return end
    local item,n,have=watchedSwitch.readyItemRead(q,false)
    if item~=r.item or n~=r.limit or have~=pending.have then return end
    local wanted={map=map,x=g.x,y=g.y}
    local function current()
        if watchedSwitch.readyItemManual(r)~="selected" or call(r.surface)~=true then return false end
        local point,x,y=exteriorProof(t)
        local id,count,held=watchedSwitch.readyItemRead(q,false)
        return point~=nil and point.map==map and point.x==wanted.x and point.y==wanted.y
            and x==pose.x and y==pose.y and id==item and count==n and held==have
    end
    return {quest=q,map=map,goal=wanted,current=current}
end

-- A tagged manual watch can complete the exact stock-selected objective.
-- No recorded-only or newly inferred recipient grants that one-shot wake.
function watchedSwitch.captureReadyRole(quest,paint)
    local snap=paint and paint.snapshot
    local data=paint and paint.minimapData
    local old=snap and snap.selected
    local path=snap and snap.path
    local log,maps,stock=C_QuestLog,C_Map,C_SuperTrack
    local now=call(GetTime)
    if not (log and maps and stock and AT.db and AT.db.autoFocus==false and snap==mapRoute
        and snap.quest==quest and data and data.path==path and worldRetreadPoint(old) and old.map==paint.map
        and data.rawPlayerChart==old.map and not (paint.coldGround or data.recoveredOrigin or positionLost)
        and sameColdQuestPath(path,old,old) and not (path.verifiedDryFeeder or path.durotarFloorArc or path.teldrassilFloorArc)
        and finite(now) and finite(paint.at) and now>=paint.at and now-paint.at<=.8
        and call(log.ReadyForTurnIn,quest)==true) then return end
    local count,index,watch=log.GetNumQuestWatches,log.GetQuestIDForQuestWatchIndex,log.GetQuestWatchType
    local types=Enum and Enum.QuestWatchType
    local manual=types and types.Manual
    if not (finite(manual) and call(count)==1 and call(index,1)==quest and call(watch,quest)==manual) then return end
    local global,scoped=log.GetNextWaypoint,log.GetNextWaypointForMap
    local id,x,y=call(global,quest)
    local u,v=call(scoped,quest,old.map)
    if not (finite(id) and id==old.map and frac(x,y) and (x~=0 or y~=0) and u==x and v==y
        and (old.x~=x or old.y~=y)) then return end
    local goal={map=id,x=x,y=y}
    local capture=AT.CaptureExplicitOpenMapReadyScope
    local authority=call(capture,quest,goal,true)
    if not (ordinary(authority) and type(authority)=="table" and authority.watchOnly==false
        and authority.awaitingNative==nil and type(authority.scene)=="function") then return end
    local t={quest=quest,goal=goal,at=now,paint=paint,side=paint.faction,maps=maps,stock=stock,log=log,
        best=maps.GetBestMapForUnit,pose=maps.GetPlayerMapPosition,forward=maps.GetWorldPosFromMapPos,
        info=maps.GetMapInfo,city=maps.IsCityMap,body=UnitPosition,ground=AT.IsRecoveredWaypointOriginGround,
        nativeHas=maps.HasUserWaypoint,nativeRead=maps.GetUserWaypoint,openAddon=OpenMap,openAPI=OpenMapAPI}
    local _,build=call(GetBuildInfo)
    t.build=build
    if not (ordinary(t.openAddon) and ordinary(t.openAPI)) then return end
    if t.openAddon then
        if type(t.openAddon)~="table" or type(t.openAPI)~="table" or not finite(t.openAPI.major) or t.openAPI.major~=1
            or not finite(t.openAPI.version) or t.openAPI.version<5 or t.openAPI.version>7 then return end
        t.openResolve=t.openAddon.GetModule
        t.openModule=call(t.openResolve,t.openAddon,"worldmap",true)
        if not ordinary(t.openModule) or type(t.openModule)~="table" then return end
        t.openRead=t.openModule.WaypointPoint
    elseif t.openAPI~=nil then return end
    local owner,settings,vector=AT.char,AT.db,CreateVector2D
    local epochRead,nav,endpoint=AT.GetSignedOverviewPinEpoch,AT.GetWalkingNavigationID,AT.IsBundledColdOutdoorPin
    local pin,epoch=call(epochRead)
    if not (ordinary(pin) and pin==nil and finite(epoch)) then return end
    t.world,t.x,t.y,t.z=padOpenWake.floor(t)
    if t.world==nil or call(endpoint,goal,t.world)~=true or call(endpoint,old,t.world)~=true then return end
    local w,vec=call(t.forward,goal.map,call(vector,goal.x,goal.y))
    local gx,gy
    if ordinary(vec) and vec then gx,gy=call(vec.GetXY,vec) end
    if not (finite(w) and w==t.world and finite(gx) and finite(gy)
        and (gx-t.x)^2+(gy-t.y)^2>35^2 and call(AT.IsFactionWalkSegmentSafe,goal,goal)==true) then return end
    local scene=authority.scene
    function t.current()
        if not (wantRoute() and rawequal(owner,AT.char) and rawequal(settings,AT.db) and settings.autoFocus==false
            and rawequal(log,C_QuestLog) and rawequal(stock,C_SuperTrack) and rawequal(maps,C_Map)
            and rawequal(log.GetNumQuestWatches,count) and rawequal(log.GetQuestIDForQuestWatchIndex,index)
            and rawequal(log.GetQuestWatchType,watch) and rawequal(types,Enum and Enum.QuestWatchType)
            and ordinary(types.Manual) and types.Manual==manual and call(count)==1 and call(index,1)==quest and call(watch,quest)==manual
            and rawequal(t.body,UnitPosition) and rawequal(t.ground,AT.IsRecoveredWaypointOriginGround)
            and rawequal(t.best,maps.GetBestMapForUnit) and rawequal(t.pose,maps.GetPlayerMapPosition)
            and rawequal(t.forward,maps.GetWorldPosFromMapPos) and rawequal(t.info,maps.GetMapInfo)
            and rawequal(t.city,maps.IsCityMap) and rawequal(vector,CreateVector2D)
            and rawequal(capture,AT.CaptureExplicitOpenMapReadyScope) and rawequal(scene,authority.scene)
            and rawequal(nav,AT.GetWalkingNavigationID) and rawequal(epochRead,AT.GetSignedOverviewPinEpoch)
            and rawequal(global,log.GetNextWaypoint) and rawequal(scoped,log.GetNextWaypointForMap)
            and rawequal(endpoint,AT.IsBundledColdOutdoorPin)
            and goal.map==id and goal.x==x and goal.y==y and selectedTaxiNoPin(t)
            and call(AT.HasPriorityWaypoint)==false and padOpenWake.floor(t)~=nil) then return false end
        local q,source=call(nav)
        local a,b,c=call(global,quest)
        local e,f=call(scoped,quest,id)
        if not (finite(q) and q==quest and ordinary(source) and source=="turn-in"
            and finite(a) and a==id and frac(b,c) and b==x and c==y
            and frac(e,f) and e==x and f==y and call(scene)==true) then return false end
        local live,rev=call(epochRead)
        return ordinary(live) and live==nil and finite(rev) and rev==epoch and selectedTaxiNoPin(t)
            and call(endpoint,goal,t.world)==true and call(AT.IsFactionWalkSegmentSafe,goal,goal)==true
    end
    if t.current() then return t end
end

function watchedSwitch.armReadyRole(t)
    if not t then padOpenWake.readyRoleWake=nil;return end
    local now=call(GetTime)
    if painted==t.paint and mapRoute==painted.snapshot and selectionSource=="selected"
        and statusQuest==t.quest and scopeQuest==t.quest and finite(now)
        and now>=t.at and now-t.at<=.8 and call(t.current)==true then
        padOpenWake.readyRoleWake=t
        return true
    end
end

-- Event-driven paint only: a closing stock map/taxi pane does not ask
-- for a new route or use a fallback when the current turn-in is not proved.
function AT.RefreshReadyQuestFlightCardFromRoute(q)
    if finite(q) and statusQuest==q and selectionSource=="turn-in" and scopeTurnIn
        and routeStatus=="offmesh" and wantRoute() then
        call(AT.ShowClosedReadyQuestFlightCard,routeStatus,q)
    end
end

local function hookMap()
    local map=WorldMapFrame
    if not map or not ordinary(map) or rawequal(map,mapHooked) and not rawequal(map,padOpenWake.mapHookPending)
        and not padOpenWake.chartHookChanged(map)
        or type(map.IsForbidden)=="function" and call(map.IsForbidden,map)~=false
        or type(map.CanBeAccessedInContext)=="function" and call(map.CanBeAccessedInContext,map)~=true
        or type(map.IsAnchoringRestricted)=="function" and call(map.IsAnchoringRestricted,map)~=false then return end
    if type(map.HookScript)~="function" then return end
    -- MapCanvas roots may be recreated or temporarily swapped by a map
    -- provider. Remember successful native hooks independently for each
    -- root; never attach a duplicate when a previous root returns.
    local hooks=padOpenWake.mapHooks
    if not hooks then hooks=setmetatable({},{__mode="k"});padOpenWake.mapHooks=hooks end
    local installed=hooks[map]
    if not installed then installed={};hooks[map]=installed end
    if not installed.show then
        installed.show=pcall(map.HookScript,map,"OnShow",function(self)
        if not rawequal(self,map) or not rawequal(map,WorldMapFrame) or not enabled() then return end
        if padOpenWake.pauseTerrainRoute() then return end
        call(AT.InvalidateStitchedQuestClickLease,map)
        -- OpenMap can close and reopen between route polls. The map's
        -- own entry point still has to reproject from its live atlas.
        if AT.InvalidateWorldRouteProjection then AT.InvalidateWorldRouteProjection() end
        if wantRoute() then
            AT.RefreshQuestRoute()
            pcall(padOpenWake.arm,map)
        else refreshControl() end
        end)
    end
    if installed.show then
        mapHooked=map
        if padOpenWake.chartHookChanged(map) then
            -- Do not let the previous post-hook run if an addon's new
            -- wrapper still calls it. An opaque or failed registration
            -- cannot own the next chart-change generation.
            installed.chart,installed.chartToken,installed.chartSignature=nil,nil,nil
            call(AT.InvalidateWorldRouteProjection)
        end
        if not installed.chart and type(hooksecurefunc)=="function" and type(map.OnMapChanged)=="function" then
            local token={}
            local ok=pcall(hooksecurefunc,map,"OnMapChanged",function(self)
                if not rawequal(self,map) or not rawequal(map,WorldMapFrame)
                    or installed.chartToken~=token or not installed.chartSignature then return end
                local current=call(padOpenWake.readMember,map,"OnMapChanged")
                if not ordinary(current) or type(current)~="function"
                    or not rawequal(current,installed.chartSignature[1]) then return end
                if padOpenWake.pauseTerrainRoute() then return end
                if rawequal(self,map) then
                    call(AT.InvalidateStitchedQuestClickLease,map)
                    -- The wider ordinary movement display is not a
                    -- routed snapshot. Still process actual native chart
                    -- changes immediately, before wrong pixels can remain
                    -- on a different chart until the next scheduled poll.
                    if not refreshing and painted and painted.movementHold and wantRoute() then
                        AT.RefreshQuestRoute()
                        return
                    end
                    -- Drop only the old native overlay. The normal refresh
                    -- checks the new surface and reuses the solved walk.
                    if rawequal(map,WorldMapFrame) and not refreshing and routeStatus=="routed"
                        and currentPath and currentPath.current71542Graph then
                        call(AT.WithdrawChangedWorldChart,map,currentPath)
                        if wantRoute() and mapRoute and mapRoute.path==currentPath
                            and call(AT.HasCurrentWorldRouteResize,map,currentPath)==true then
                            AT.RefreshQuestRoute()
                        end
                    end
                    if statusQuest==4290 or statusQuest==3881 then call(AT.RevokeStockItemWatchOnDifferentChart,map) end
                end
                -- The local path is tied to a single chart. Never carry its
                -- projected pixels across a chart switch, even between polls.
                if rawequal(self,map) and rawequal(map,WorldMapFrame) and not refreshing and wantRoute()
                    and routeStatus=="routed" and currentPath and currentPath.sw71542
                    and mapRoute and rawequal(mapRoute.path,currentPath) then
                    local chart=mapRoute.selected and mapRoute.selected.map
                    call(AT.HideWorldQuestRoute,"chart changed")
                    call(AT.InvalidateWorldRouteProjection)
                    local shown=call(map.GetMapID,map)
                    if not finite(chart) or call(AT.CheckSW71542,currentPath,chart)~=true then
                        AT.WithdrawSW71542(not scopeWaypoint)
                    elseif finite(shown) and shown==chart and call(map.IsVisible,map)==true then
                        AT.RefreshQuestRoute()
                    end
                    return
                end
                if rawequal(self,map) and rawequal(map,WorldMapFrame) and AT.db and AT.db.enabled~=false
                    and AT.db.showQuestRoute~=false and scopeWaypoint and routeStatus=="routed" and statusQuest==-1
                    and not refreshing and mapRoute and mapRoute.path==currentPath then
                    call(AT.RefreshStockChartRouteInk,map,mapRoute,padOpenWake.stockChartProof)
                elseif rawequal(self,map) and rawequal(map,WorldMapFrame) then
                    call(AT.InvalidateStockRouteReturn,map)
                    if AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
                        and (selectionSource=="nearby" and AT.db.autoFocus==true or selectionSource=="hud")
                        and routeStatus=="routed" and not (refreshing
                            or scopeWaypoint or scopeGuide or scopeTurnIn) and mapRoute and mapRoute.quest==statusQuest
                        and mapRoute.path==currentPath and mapRoute.selected and
                            sameColdQuestPath(currentPath,mapRoute.selected,mapRoute.selected) then
                        call(AT.WithdrawOldStockQuestInk,map,mapRoute)
                    end
                end
            end)
            local current=call(padOpenWake.readMember,map,"OnMapChanged")
            if ok and ordinary(current) and type(current)=="function" then
                installed.chart,installed.chartToken=true,token
                -- Weak signature does not keep an abandoned native root
                -- alive through the wrapper that captures its callbacks.
                installed.chartSignature=setmetatable({current},{__mode="v"})
            end
        end
        if not installed.hide and type(AT.ClearClippedStitchedPin)=="function" then
            installed.hide=pcall(map.HookScript,map,"OnHide",function(self)
            if not rawequal(self,map) or not rawequal(map,WorldMapFrame) then return end
            if padOpenWake.pauseTerrainRoute() then return end
            call(AT.InvalidateStitchedQuestClickLease,map)
            call(AT.InvalidateStockRouteReturn,map)
            call(AT.ParkClosedRouteBank,map)
            if rawequal(padOpenWake.stitchedHideMap,map) then
                pcall(AT.ClearClippedStitchedPin)
                call(AT.ClearVisibleRouteModeLease)
                if rawequal(map,WorldMapFrame) and selectionSource=="hud" and wantRoute() then
                    call(AT.OnStockQuestVoyageMapHidden,routeStatus,statusQuest)
                elseif rawequal(map,WorldMapFrame) and selectionSource=="turn-in" then
                    call(AT.RefreshReadyQuestFlightCardFromRoute,statusQuest)
                end
            end
            end)
        end
        if installed.hide then padOpenWake.stitchedHideMap=map end
    end
    -- If the native root is only partly constructed, reuse the existing
    -- route pulse to finish missing hooks without repeating successful ones.
    padOpenWake.mapHookPending=not (installed.show and installed.chart and installed.hide) and map or nil
end

local function ensureRouteArt()
    local host=Minimap
    if not (wantRoute() and not frame and ordinary(host) and host and CreateFrame) then return end
    if type(host.IsForbidden)=="function" and call(host.IsForbidden,host)~=false
        or type(host.CanBeAccessedInContext)=="function" and call(host.CanBeAccessedInContext,host)~=true
        or type(host.IsAnchoringRestricted)=="function" and call(host.IsAnchoringRestricted,host)~=false then return end
    local level=call(host.GetFrameLevel,host)
    if not finite(level) then return end
    -- A partial initial frame must not allocate another hidden frame on
    -- each route poll. Reuse our one unpainted candidate on this host.
    local art=padOpenWake.initialMini
    if not art or not rawequal(art.host,host) then
        local overlay=call(CreateFrame,"Frame",nil,host)
        if not overlay then return end
        art={host=host,overlay=overlay}
        padOpenWake.initialMini=art
    end
    local overlay=art.overlay
    if type(overlay.CreateLine)~="function" then call(overlay.Hide,overlay);return end
    local ok=pcall(function()
        overlay:SetAllPoints(host)
        overlay:EnableMouse(false)
        overlay:SetFrameLevel(level+1)
    end)
    if not ok or not rawequal(host,Minimap) or not rawequal(call(overlay.GetParent,overlay),host) then
        call(overlay.Hide,overlay);return
    end
    frame,lines=overlay,{}
    local bank=watchedSwitch.ink
    bank.allocated,bank.peak,bank.poolDenied=0,0,nil
    frame.nqtHost=host
    padOpenWake.initialMini=nil
    pcall(makeMeter)
    if dunemaulDisplayMuted then
        call(frame.SetAlpha,frame,0)
        if meter then call(meter.SetAlpha,meter,0) end
    end
end
function padOpenWake.discoverRouteHosts()
    hookMap()
    ensureRouteArt()
    local waiting=padOpenWake.waitMini or padOpenWake.waitMap
    if frame then padOpenWake.waitMini=nil end
    if mapHooked and rawequal(mapHooked,WorldMapFrame) then padOpenWake.waitMap=nil end
    if waiting and not (padOpenWake.waitMini or padOpenWake.waitMap) then
        call(observer.UnregisterEvent,observer,"ADDON_LOADED")
        call(observer.UnregisterEvent,observer,"PLAYER_ENTERING_WORLD")
    end
end

-- Walking finishes cooperatively. Give the exact current job one shared
-- minimap/world-map repaint instead of waiting for an unrelated poll.
function AT.QueueCurrentAutoQuestPaint(path,stillCurrent,discard,verifyScopedPaint)
    if padOpenWake.pauseTerrainRoute() then call(discard);return end
    if not (observer and wantRoute() and type(stillCurrent)=="function"
        and type(path)=="table" and C_Timer and type(C_Timer.After)=="function") then call(discard);return end
    if autoPaintPending then
        if autoPaintPending.path~=path then call(autoPaintPending.discard) end
        autoPaintPending.valid,autoPaintPending.path,autoPaintPending.discard=stillCurrent,path,discard
        autoPaintPending.verifyScopedPaint=verifyScopedPaint==true
        return
    end
    local pending={valid=stillCurrent,path=path,discard=discard,verifyScopedPaint=verifyScopedPaint==true}
    autoPaintPending=pending
    local ok=pcall(C_Timer.After,0,function()
        if autoPaintPending~=pending or padOpenWake.pauseTerrainRoute() then return end
        autoPaintPending=nil
        if mapRoute and mapRoute.path==pending.path then return end
        if not refreshing and wantRoute() and call(InCombatLockdown)~=true and call(pending.valid)==true then
            AT.RefreshQuestRoute()
            if pending.verifyScopedPaint and mapRoute and mapRoute.path==pending.path and call(pending.valid)~=true then
                -- Suppress only this obsolete early paint. No pin, quest,
                -- solver state, or scheduled reconciliation is changed.
                painted,mapRoute,travelDetail=nil,nil,nil
                routeStatus="position"
                hide("selected-objective-early-paint-retired","unproved")
                call(AT.HideWorldQuestRoute,"selected objective changed")
            end
        else
            -- The scoped taxi-cell solve may not survive a withheld paint,
            -- even when combat stops us before its live read can run.
            call(pending.discard)
        end
    end)
    if not ok and autoPaintPending==pending then
        -- The optional deferred transport failed; release only this scoped
        -- solve and let the existing ordinary route poll reconcile. A late
        -- dispatched callback can no longer paint or discard newer work.
        autoPaintPending=nil
        call(pending.discard)
    end
end

function AT.RefreshQuestRoute(key,diagnostic)
    local ink=watchedSwitch.ink
    if AT.routeInkPair or ink.plan then ink.nativeOwnerEpoch=(ink.nativeOwnerEpoch or 0)+1 end
    if key~=gpsDiagnosticKey then diagnostic=nil end
    if observer and padOpenWake.pauseTerrainRoute() then
        if routePolling~=(not not wantRoute()) then updateObserver() end
        return
    end
    if AT.InitFlightRoutes then AT.InitFlightRoutes() end
    if not observer then return end
    hookMap()
    ensureRouteArt()
    if wantRoute() then
        local hadTarget=statusQuest~=nil
        refresh(nil,diagnostic)
        local fixed=scopeWaypoint and statusQuest==-1 and selectionSource=="waypoint"
            and mapRoute and mapRoute.path and mapRoute.path.genericApproach==true
            and call(AT.WakeVerifiedSameChartLift,statusQuest,selectionSource,routeStatus,true,
                mapRoute.path.transitLeg and travelDetail and travelDetail.remain or nil)==true
        local frozenLift=watchedSwitch.frozenInk and painted and painted.atomicInk and painted.atomicInk.fixedLiftPin
        if not fixed and not frozenLift then
            if call(AT.DeferGenericApproachTransit,statusQuest,selectionSource)==true then
                if not (scopeWaypoint and statusQuest==-1 and selectionSource=="waypoint"
                    and call(AT.WakeVerifiedSameChartLift,statusQuest,selectionSource,routeStatus,true,
                        mapRoute and mapRoute.path and mapRoute.path.transitLeg and travelDetail and travelDetail.remain or nil)==true) then
                    call(AT.CancelIntegratedTransit)
                end
            else
                call(AT.UpdateIntegratedTransit,statusQuest,selectionSource,mapRoute and mapRoute.path and mapRoute.path.transitLeg and travelDetail and travelDetail.remain or nil,routeStatus,travelDetail and travelDetail.remain)
            end
        end
        if routePolling and routeTimer and hadTarget~=(statusQuest~=nil) then
            padOpenWake.cancelRouteTimer();queuePoll()
        end
    else
        call(AT.CancelIntegratedTransit)
        padOpenWake.clear()
        if routeStatus~="disabled" or next(hiddenQuestArrows) then stopRoute() end
        refreshControl()
    end
    updateObserver()
end

function AT.GetOnDemandGpsStatus()
    local diagnostic={}
    AT.RefreshQuestRoute(gpsDiagnosticKey,diagnostic)
    local status,quest,details,source,build=AT.GetQuestRouteStatus(gpsDiagnosticKey,diagnostic)
    -- The retained solver path is not guidance while its completed marker
    -- is hidden. Keep this distinction local to the explicit GPS report.
    if dunemaulDisplayMuted==true and status=="routed" and quest==5863 and source=="selected" then
        return "objective_missing",quest,
            "quest source: selected; location: unavailable; distance: unavailable; minimap: hidden; world map: no walking geometry",source
    end
    return status,quest,details,source,build
end

-- One read at an explicit order click, before changing navigation source.
-- Check the published selection through the live terrain lease. No path
-- object or native tracking authority is transferred to the priority list.
function AT.IsCurrentSelectedSW71542(id)
    local p,s=painted,mapRoute
    return finite(id) and id>0 and routeStatus=="routed" and selectionSource=="selected"
        and scopeQuest==id and statusQuest==id and not (scopeWaypoint or scopeGuide or scopeTurnIn or positionLost)
        and p and p.status=="routed" and p.map==1453 and s and s.quest==id and p.snapshot==s
        and currentPath and currentPath.sw71542 and s.path==currentPath
        and call(AT.CheckSW71542,currentPath,1453)==true and painted==p and mapRoute==s and currentPath==s.path
end

function AT.WithdrawSW71542(questChanged,boarding)
    swNotice.watchBoarding(false)
    if currentPath and currentPath.sw71542 then
        painted,mapRoute,currentPath,travelDetail=nil,nil,nil,nil
        routeStatus,distanceSource=boarding and "not_walking" or questChanged and "sw_stale" or "sw_pin",nil
        if meter then meter:Hide() end
        hide("surveyed-scope-withdrawn","explicit scope change")
        call(AT.HideWorldQuestRoute,boarding and "travel in progress" or questChanged and "quest target changed" or "waypoint changed")
    end
end

function watchedSwitch.ink.retirePinForReplacement()
    if refreshing or not scopeWaypoint or statusQuest~=-1 then return false end
    local ink=watchedSwitch.ink
    local p=ink.committed
    local t=p and p.atomicInk
    local handed=false
    if t and t.paintPin and finite(t.epoch) and call(t.has)==false and t.stock==C_SuperTrack and t.stock then
        local q=call(t.stock.GetSuperTrackedQuestID)
        if finite(q) and q>0 and call(t.stock.IsSuperTrackingQuest)==true then
            local m,u,v=call(t.next,q)
            if m==p.map and frac(u,v) then
                handed=ink.detachOrdinaryFront(-1,selectionSource,q,"selected",p,{epoch=t.epoch+1,x=u,y=v})==true
            end
        end
    end
    if not handed and call(ink.holdLastFront,-1)~=true then return false end
    call(AT.CancelQuestWalking)
    currentPath,cursor,projected,currentProjectionMap=nil,nil,nil,nil
    arrival,trimSegment,trimFraction,lastWalkAt,lastWalkMap=nil,nil,nil,nil,nil
    metadata,worldRetread,travelDetail,measure,mapRoute,distanceSource=nil,nil,nil,nil,nil,nil
    if handed then routeStatus="loading";statusQuest=nil end
    autoPaintPending,taskArrivalAt,projectionWaitAt=nil,nil,nil
    if meter then call(meter.Hide,meter) end
    return true
end

function AT.InitQuestRoute()
    if observer or not CreateFrame then return end
    ensureRouteArt()
    observer=CreateFrame("Frame")
    padOpenWake.frameDriven=nil
    local nativeChanged,nativePathUpdated,warmPath,normalEvent,positionWake,movingReady,firstReady,visibleReady,visiblePacket,questWaypoint
    local interiorWake,manualWake,selectedEndpointWake,indoorPinWake
    local manualChartWake,otherNormalEvent,vehicleExitWake,vehicleChartWake
    local selectedTaxiEvents={await=awaitingSelectedTaxiChart,awaitMarker=awaitingSelectedTaxiMarker,
        exterior=exteriorProof,captureSwitch=selectedQuestSwitch,applySwitch=currentSelectedQuestSwitch,watch=watchedSwitch}
    function selectedTaxiEvents.retireNativePin()
        if scopeWaypoint or scopeGuide or statusQuest==-1 then
            padOpenWake.nativeRetireEpoch=(padOpenWake.nativeRetireEpoch or 0)+1
            call(AT.CancelIntegratedTransit)
            -- Do not restore an obsolete draw on a reentrant native
            -- callback. An ordinary same-chart placement, outside drawing,
            -- can preserve the pixels while immediately retiring ownership.
            local ink=watchedSwitch.ink
            if ink.rebindPendingNativeSwitch(ink.switchFront) then return end
            if ink.rebindPendingPinClearToQuest(ink.switchFront) then return end
            if watchedSwitch.ink.retirePinForReplacement() then return end
            stopRoute("native-pin-retired-event")
            routeStatus="position"
        end
    end
    function selectedTaxiEvents.canSettleNativePin()
    return scopeWaypoint and selectionSource=="waypoint" and statusQuest==-1
        and (routeStatus=="provider_missing" or routeStatus=="objective_missing") and not painted and not currentPath
    end
    function selectedTaxiEvents.finishEmptyCredit(event,first,second,pending)
        local r=watchedSwitch.emptyCredit
        if not r then return end
        watchedSwitch.emptyCredit=nil
        if event=="WAYPOINT_UPDATE" and ordinary(first) and first==nil
            and ordinary(second) and second==nil and not (pending or refreshing or exteriorWake
                or scopeTurnIn or scopeGuide or scopeWaypoint)
            and wantRoute() and painted==r.paint and routeStatus=="routed" and selectionSource=="nearby"
            and scopeQuest==r.quest and statusQuest==r.quest and call(r.consume)==true then
            -- The registered callback already has exact new authority.
            -- Reuse the normal refresh, without a new timer/census.
            painted=nil
            AT.RefreshQuestRoute()
            return true
        end
    end
    function selectedTaxiEvents.armEmptyCredit(sampling,at)
        if not (painted and not painted.emptyCreditSeen
            and not (scopeTurnIn or scopeGuide or scopeWaypoint or exteriorWake)
            and routeStatus=="routed" and selectionSource=="nearby" and scopeQuest==sampling.quest
            and statusQuest==scopeQuest and painted.snapshot and painted.snapshot.path==currentPath) then return end
        local consume=call(AT.CaptureEmptyTypedCreditWatch,sampling,currentPath,at)
        if type(consume)=="function" then
            painted.emptyCreditSeen=true
            watchedSwitch.emptyCredit={paint=painted,quest=scopeQuest,consume=consume}
        end
    end
    function selectedTaxiEvents.queueObjectiveWatch(first,second)
        -- A tagged update can arrive before PATH for the same stock
        -- selection. This is a wake, not new objective or pin authority.
        if not (finite(first) and first==scopeQuest and first==statusQuest
            and ordinary(second) and second==nil and not (exteriorWake or scopeTurnIn or scopeGuide or scopeWaypoint)
            and painted and routeStatus=="routed" and AT.db and AT.db.autoFocus==false) then return end
        if not selectedEndpointWake then
            local read=AT.GetSignedOverviewPinEpoch
            local ok,owner,epoch=pcall(read)
            if not (ok and ordinary(owner) and owner==nil and finite(epoch)) then return end
            selectedEndpointWake={paint=painted,at=call(GetTime),selectedWatch={reader=read,epoch=epoch,
                char=AT.char,settings=AT.db,maps=C_Map,stock=C_SuperTrack,log=C_QuestLog,open=OpenMap,api=OpenMapAPI}}
        end
        if selectedTaxiEvents.readyRole==nil then
            selectedTaxiEvents.readyRole=selectedTaxiEvents.watch.captureReadyRole(first,painted) or false
        end
        return true
    end
    -- A tagged dry-chart notice can only corroborate a previously
    -- observed manual taxi with the same exact destination-zone pin.
    -- The tag is not a position or evidence of boarding or arrival.
    function selectedTaxiEvents.noteManualTag(event,from,to)
        if event~="PLAYER_MAP_CHANGED" or not (finite(from) and finite(to) and to>0 and to%1==0 and from~=to) then return end
        local t=routeStatus=="not_walking" and taxiManual
        if not t and (routeStatus=="not_walking" or routeStatus=="position") then t=delayedTaxiChart end
        if not (t and t.taxiPinProvider and t.map==from and t.goal.map==to) then return end
        local prior=selectedTaxiEvents.manualNotice
        if prior and (not rawequal(prior.t,t) or prior.map~=to) then return end
        selectedTaxiEvents.manualNotice=prior or {t=t,map=to}
        return t
    end
    -- Stock's two separate signals can describe one selection on a new
    -- chart. Only remember the exact coalesced pair, never a position or
    -- a means of reaching that chart. Ordinary reconciliation still runs.
    function selectedTaxiEvents.noteChartSwitch(event,first,second,seenMap)
        if selectedTaxiEvents.chartSwitchBlocked then return end
        local old=painted
        if not (AT.db and AT.db.autoFocus==false and old and old.minimapData
            and old.minimapData.rawPlayerChart==old.map and selectionSource=="selected" and routeStatus=="routed"
            and not (scopeTurnIn or scopeGuide or scopeWaypoint or exteriorWake)) then return end
        local selected=event=="SUPER_TRACKING_CHANGED" and ordinary(first) and first==nil
            and ordinary(second) and second==nil
        local tagged=event=="PLAYER_MAP_CHANGED" and finite(first) and first==old.map
            and finite(second) and second>0 and second%1==0 and second~=first
        local pending=selectedTaxiEvents.chartSwitch
        local zone=pending and event=="ZONE_CHANGED_NEW_AREA" and ordinary(first) and first==nil
            and ordinary(second) and second==nil
        if not (selected or tagged or zone) then selectedTaxiEvents.chartSwitchBlocked=true;return end
        if selected and not (pending or seenMap) then return end
        local maps=C_Map
        local map=seenMap or call(maps and maps.GetBestMapForUnit,"player")
        if not finite(map) or map<=0 or map%1~=0 or map==old.map or tagged and map~=second then
            selectedTaxiEvents.chartSwitchBlocked=true;return
        end
        if zone then
            if pending.to~=map or not rawequal(pending.paint,old) or not rawequal(pending.maps,maps)
                or not rawequal(pending.char,AT.char) then selectedTaxiEvents.chartSwitchBlocked=true end
            return
        end
        local r=pending
        if not r then
            local read=AT.GetSignedOverviewPinEpoch
            local owner,epoch=call(read)
            if not ordinary(owner) or not finite(epoch) then selectedTaxiEvents.chartSwitchBlocked=true;return end
            r={paint=old,from=old.map,to=map,epochReader=read,owner=owner,epoch=epoch,maps=maps,char=AT.char}
            selectedTaxiEvents.chartSwitch=r
        elseif not rawequal(r.paint,old) or r.to~=map or not rawequal(r.maps,maps) or not rawequal(r.char,AT.char) then
            selectedTaxiEvents.chartSwitchBlocked=true;return
        end
        if tagged then r.tagged=true;return end
        local quest,source=call(AT.GetWalkingNavigationID)
        if not finite(quest) or quest<=0 or quest==scopeQuest or not ordinary(source) or source~="selected"
            or r.quest and r.quest~=quest then selectedTaxiEvents.chartSwitchBlocked=true;return end
        r.quest=quest
    end
    local function plottedReadyFinisher()
        local snapshot=painted and painted.snapshot
        if scopeTurnIn and selectionSource=="nearby-turn-in" and snapshot and snapshot.path
            and painted.faction==routeFaction() and snapshot.quest==statusQuest and snapshot.selected
            and snapshot.selected.liveFinisher==true then return snapshot.selected end
        return nil
    end
    function selectedTaxiEvents.noteStockItemWatch(event,questID,nextMap)
        if (statusQuest==4290 or statusQuest==3881) and currentPath then
            call(AT.NoteStockItemWatchTransition,event,questID,nextMap,currentPath)
        end
    end
    function watchedSwitch.beforeSelectedPoll()
        local r=selectedTaxiEvents.questSwitch
        local p=r and r.poll
        if not (eventPending and normalEvent and p and not selectedTaxiEvents.switchBlocked
            and not selectedTaxiEvents.mixedSwitch and wantRoute() and not refreshing
            and rawequal(r.old,painted) and p()) then return end
        local replacement=selectedTaxiEvents.applySwitch(r)
        if not replacement then return end
        selectedTaxiEvents.questSwitch=nil
        selectedTaxiEvents.switchBlocked=true
        exteriorWake=replacement
        return true
    end
    selectedTaxiEvents.sw=swNotice
    function selectedTaxiEvents.frameReady()
        if not (padOpenWake.waitMini and Minimap or padOpenWake.waitMap and WorldMapFrame) then return end
        if Minimap then padOpenWake.waitMini=nil end
        if WorldMapFrame then padOpenWake.waitMap=nil end
        if not (padOpenWake.waitMini or padOpenWake.waitMap) then
            observer:UnregisterEvent("ADDON_LOADED")
            observer:UnregisterEvent("PLAYER_ENTERING_WORLD")
        end
        AT.RefreshQuestRoute()
    end
    function selectedTaxiEvents.placed(placement,update)
        -- Consume the ordinary placement token inside this event even
        -- when neither painter is ready. Never synthesize one at login.
        if frame or not padOpenWake.waitMini or not wantRoute() then return placement(update) end
        return placement(function()
            call(AT.GetSelectedUserWaypoint)
            return update()
        end)
    end
    function selectedTaxiEvents.retireObjective()
        painted,metadata,arrival=nil,nil,nil
        -- The previous objective cannot lend its replan grace period to a different destination.
        lastWalkAt,lastWalkMap=nil,nil
    end
    function selectedTaxiEvents.keepFirst()
        local s=painted and painted.snapshot
        if not (s and s.path==currentPath and s.quest==scopeQuest and watchedSwitch.keepPath(currentPath)
            and not (scopeTurnIn or scopeWaypoint or scopeGuide or currentPath.caveLayered)
            and call(C_QuestLog and C_QuestLog.IsOnQuest,scopeQuest)==true
            and call(AT.IsQuestTurnInNavigation,scopeQuest)==false) then return false end
        local quest,owner=call(AT.GetWalkingNavigationID)
        return finite(quest) and quest==scopeQuest and ordinary(owner) and owner==selectionSource
    end
    function selectedTaxiEvents.completedGap(event,id,arg)
        local ink=watchedSwitch.ink
        local p=ink.committed
        local t=p and p.atomicInk
        if not (not refreshing and not ink.plan and not AT.routeInkPair and not ink.switchFront
            and routeStatus=="routed" and painted and p==painted and t and t.markerReceipt
            and finite(scopeQuest) and scopeQuest==statusQuest and t.quest==scopeQuest and t.source==selectionSource
            and not (scopeTurnIn or scopeWaypoint or scopeGuide or exteriorWake)
            and ordinary(arg) and arg==nil
            and (event=="QUEST_WATCH_UPDATE" and finite(id) and id==scopeQuest
                or event=="QUEST_POI_UPDATE" and watchedSwitch.poi and ordinary(id) and id==nil
                or event=="SUPER_TRACKING_PATH_UPDATED" and ordinary(id) and id==nil
                or event=="QUEST_LOG_UPDATE" and watchedSwitch.completionLog and ordinary(id) and id==nil)
            and call(ink.completedObjectiveAdvance,t,t.markerReceipt)==true
            and not selectedTaxiEvents.keepFirst()
            and ink.captureRetargetFront(scopeQuest,selectionSource,true)) then return false end
        if not ink.holdSwitchFront("native-objective-changed","positive target change") then return false end
        call(AT.CancelQuestWalking)
        currentPath,arrival,lastWalkAt,lastWalkMap,metadata=nil,nil,nil,nil,nil
        return true
    end
    function selectedTaxiEvents.changedObjective(event,id,arg)
        if ordinary(arg) and arg==nil and finite(scopeQuest) and scopeQuest==statusQuest
            and (event=="QUEST_WATCH_UPDATE" and finite(id) and id==scopeQuest
                or (event=="QUEST_POI_UPDATE" or event=="SUPER_TRACKING_PATH_UPDATED") and ordinary(id) and id==nil)
            and (routeStatus=="routed" and painted or routeStatus=="arrival" and arrival and arrival.current71542Graph
                or scopeTurnIn and (routeStatus=="turnin_missing" or routeStatus=="projection" or routeStatus=="objective_missing"))
            and not (scopeWaypoint or scopeGuide or exteriorWake or refreshing) then
            if not selectedTaxiEvents.recheck then
                if scopeTurnIn and (routeStatus=="turnin_missing" or routeStatus=="projection" or routeStatus=="objective_missing") then
                    selectedTaxiEvents.recheck=call(AT.CaptureExplicitReadyRecovery,scopeQuest,selectionSource)
                else
                    selectedTaxiEvents.recheck=call(AT.CaptureExplicitReadyDryChange,scopeQuest,selectionSource)
                end
            end
            if selectedTaxiEvents.recheck then return true end
        end
        if not (ordinary(arg) and arg==nil and finite(scopeQuest) and scopeQuest==statusQuest
            and (event=="QUEST_WATCH_UPDATE" and finite(id) and id==scopeQuest
                or event=="QUEST_POI_UPDATE" and watchedSwitch.poi and ordinary(id) and id==nil
                or event=="SUPER_TRACKING_PATH_UPDATED" and selectionSource~="nearby" and ordinary(id) and id==nil)
            and (routeStatus=="routed" and painted or routeStatus=="arrival" and arrival and arrival.current71542Graph)
            and not (scopeWaypoint or scopeGuide or exteriorWake or refreshing)
            and (not scopeTurnIn and (selectionSource=="selected" or selectionSource=="watched" or selectionSource=="nearby"
                or selectionSource=="order"
                or selectionSource=="hud" and watchedSwitch.poi and (event~="SUPER_TRACKING_PATH_UPDATED"
                    or call(AT.CaptureCurrentDirectQuestOwner,scopeQuest,"hud")))
                or scopeTurnIn and selectionSource=="turn-in" and watchedSwitch.poi)) then return end
        if not selectedTaxiEvents.recheck then
            selectedTaxiEvents.recheck=call(AT.CaptureDryObjectiveChange,scopeQuest,selectionSource)
        end
        return selectedTaxiEvents.recheck~=nil
    end
    function selectedTaxiEvents.ignorePacedNotice(event,questID,nextMap)
        -- Duplicate ordinary native notices used to run the complete
        -- draw/transit/world refresh every frame. Only suppress an
        -- unchanged destination and positively current physical receipt;
        -- actual target, pin, chart, floor and lifecycle changes still
        -- take the existing synchronous/coalesced invalidation path.
        if not refreshing and not eventPending and (event=="SUPER_TRACKING_CHANGED" or event=="PLAYER_MAP_CHANGED")
            and not (selectedTaxiEvents.sampling or selectedTaxiEvents.readyRole or selectedTaxiEvents.recheck
                or selectedTaxiEvents.watch.pending or selectedTaxiEvents.watch.list or selectedTaxiEvents.watch.pinClear
                or selectedTaxiEvents.watch.readyItemPending or selectedTaxiEvents.nativePinSettlement
                or selectedTaxiEvents.settled or selectedTaxiEvents.notice or selectedTaxiEvents.questSwitch
                or selectedTaxiEvents.chartSwitch or selectedTaxiEvents.withNativePinPlacement)
            and ordinary(questID) and questID==nil and ordinary(nextMap) and nextMap==nil
            and padOpenWake.exactPacedInk(painted) and padOpenWake.pacedThirdPartyClosed() then
            local p=painted
            local maps=C_Map
            local map=call(call(padOpenWake.readMember,maps,"GetBestMapForUnit"),"player")
            local pos=finite(map) and call(call(padOpenWake.readMember,maps,"GetPlayerMapPosition"),map,"player")
            if ordinary(pos) and pos then
                local x,y=call(call(padOpenWake.readMember,pos,"GetXY"),pos)
                if event=="SUPER_TRACKING_CHANGED" and padOpenWake.quietCaveMarkerNotice(p,map,x,y) then return true end
                if event=="SUPER_TRACKING_CHANGED" and p.minimapData and p.minimapData.markerGap
                    and padOpenWake.quietDryMarkerNotice(p,map,x,y) then return true end
                if padOpenWake.pacedDryCurrent(p,map,x,y,map,true) then
                    if padOpenWake.canPaceDry(p) then p.pacedReady=true end
                    return true
                end
            end
        end
    end
    function selectedTaxiEvents.combatEntry()
        -- The provider can switch the visible canvas later in this
        -- same dispatch. Wake the normal checked refresh only after
        -- a real handoff, without changing the quest-event batch.
        if routePolling and C_Timer
            and call(AT.GetWorldRouteDisplayStatus)=="walking path (OpenMap)" then
            local ticket={}
            local function checkCanvas()
                if padOpenWake.combatCanvas~=ticket or padOpenWake.pauseTerrainRoute() then return end
                padOpenWake.combatCanvas=nil
                if routePolling and wantRoute() and call(AT.IsStitchedCombatCanvasPending)==true then
                    AT.RefreshQuestRoute()
                end
            end
            padOpenWake.combatCanvas=ticket
            if not pcall(C_Timer.After,0,checkCanvas) then padOpenWake.combatCanvas=nil end
        end
    end
    selectedTaxiEvents.pauseTaxi=padOpenWake.pauseTerrainRoute
    function padOpenWake.discardTaxiEvents()
        eventPending=nil
        nativeChanged,nativePathUpdated,warmPath,normalEvent,positionWake,movingReady,firstReady,visibleReady,visiblePacket,questWaypoint=nil,nil,nil,nil,nil,nil,nil,nil,nil,nil
        interiorWake,manualWake,selectedEndpointWake,indoorPinWake,manualChartWake,otherNormalEvent,vehicleExitWake,vehicleChartWake=nil,nil,nil,nil,nil,nil,nil,nil
        selectedTaxiEvents.withNativePinPlacement,selectedTaxiEvents.sw.pending=nil,nil
        selectedTaxiEvents.sampling,selectedTaxiEvents.samplingAt,selectedTaxiEvents.readyRole,selectedTaxiEvents.nativePinSettlement,selectedTaxiEvents.recheck=nil,nil,nil,nil,nil
        selectedTaxiEvents.notice,selectedTaxiEvents.conflict,selectedTaxiEvents.settled,selectedTaxiEvents.mixedSwitch=nil,nil,nil,nil
        selectedTaxiEvents.questSwitch,selectedTaxiEvents.switchBlocked,selectedTaxiEvents.chartSwitch,selectedTaxiEvents.chartSwitchBlocked=nil,nil,nil,nil
        selectedTaxiEvents.manualNotice,selectedTaxiEvents.manualNoticeBlocked=nil,nil
        selectedTaxiEvents.watch.readyItemPending,selectedTaxiEvents.watch.pinClear=nil,nil
    end
    function selectedTaxiEvents.noteOwnerEpoch(event)
        if event=="SUPER_TRACKING_CHANGED" or event=="SUPER_TRACKING_PATH_UPDATED"
            or event=="QUEST_WATCH_LIST_CHANGED" or event=="QUEST_WATCH_UPDATE"
            or event=="QUEST_LOG_UPDATE" or event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN"
            or event=="USER_WAYPOINT_UPDATED" or event=="WAYPOINT_UPDATE" or event=="QUEST_POI_UPDATE" then
            local ink=watchedSwitch.ink
            ink.nativeOwnerEpoch=(ink.nativeOwnerEpoch or 0)+1
        end
    end
    local function onEvent(_,event,questID,nextMap)
        selectedTaxiEvents.noteOwnerEpoch(event)
        -- An actual native event delivered during the narrow selected /
        -- sole-watched planner reuse proof revokes that source handoff.
        -- Normal route events touch no new native reader or allocation.
        local manualHandoff=AT.nativeSelectedWatchedHandoff
        if type(manualHandoff)=="table" then manualHandoff.revoked=true end
        local paused,landed=selectedTaxiEvents.pauseTaxi()
        if paused then return end
        if landed then AT.RefreshQuestRoute();return end
        if event=="PLAYER_REGEN_DISABLED" then return selectedTaxiEvents.combatEntry() end
        if event=="ZONE_CHANGED_NEW_AREA" then call(AT.TrimDungeonCaveCells) end
        selectedTaxiEvents.watch.diag.event=selectedTaxiEvents.watch.diag.text(event)
        if event=="ADDON_LOADED" or event=="PLAYER_ENTERING_WORLD" then return selectedTaxiEvents.frameReady() end
        if selectedTaxiEvents.ignorePacedNotice(event,questID,nextMap) then return end
        local sw=selectedTaxiEvents.sw
        if event=="MINIMAP_UPDATE_ZOOM" then return sw.zoom() end
        if event=="PLAYER_CONTROL_LOST" or event=="UNIT_ENTERED_VEHICLE" and sw.boarding then
            return sw.board(event,questID)
        end
        -- A tagged native completion event must retire stale current
        -- metrics even if the normal selected route poll is coalesced.
        -- This does not calculate new geometry or a target.
        if selectedTaxiEvents.completedGap(event,questID,nextMap) then return end
        if sw.extra[event] and not sw.active then
            if event~="QUEST_POI_UPDATE" or not selectedTaxiEvents.watch.poi
                or not selectedTaxiEvents.changedObjective(event,questID,nextMap) then return end
        end
        local plainSwitch=(event=="SUPER_TRACKING_CHANGED" or event=="SUPER_TRACKING_PATH_UPDATED")
            and ordinary(questID) and questID==nil and ordinary(nextMap) and nextMap==nil
        selectedTaxiEvents.mixedSwitch=not plainSwitch or (eventPending and selectedTaxiEvents.mixedSwitch) or nil
        selectedTaxiEvents.noteStockItemWatch(event,questID,nextMap)
        if selectedTaxiEvents.finishEmptyCredit(event,questID,nextMap,eventPending) then return end
        local item=selectedTaxiEvents.watch.readyItemPending
        if item and not (event=="QUEST_WATCH_UPDATE" and finite(questID) and questID==item.r.quest
            and ordinary(nextMap) and nextMap==nil or event=="SUPER_TRACKING_PATH_UPDATED"
                and ordinary(questID) and questID==nil and ordinary(nextMap) and nextMap==nil) then
            selectedTaxiEvents.watch.readyItemPending=false
        end
        if selectedTaxiEvents.watch.pinClear and event~="USER_WAYPOINT_UPDATED"
            and not (event=="SUPER_TRACKING_CHANGED" and ordinary(questID) and questID==nil
                and ordinary(nextMap) and nextMap==nil) then selectedTaxiEvents.watch.pinClear=false end
        local readyRole=selectedTaxiEvents.readyRole
        if readyRole and event~="SUPER_TRACKING_PATH_UPDATED"
            and not (event=="QUEST_WATCH_UPDATE" and finite(questID) and questID==readyRole.quest
                and ordinary(nextMap) and nextMap==nil) then selectedTaxiEvents.readyRole=false end
        if selectedTaxiEvents.watch.pending and event~="QUEST_WATCH_UPDATE" and event~="SUPER_TRACKING_PATH_UPDATED" then
            selectedTaxiEvents.watch.pending,selectedTaxiEvents.watch.wake=nil,nil
            updateObserver()
        end
        if event=="QUEST_WATCH_LIST_CHANGED" and selectionSource=="watched" and routeStatus=="routed"
            and painted and ordinary(questID) and ordinary(nextMap) then
            if questID==nil and nextMap==nil or finite(questID) and nextMap==true then
                local list=selectedTaxiEvents.watch.list
                if list==nil then selectedTaxiEvents.watch.list={paint=painted,quest=questID,at=call(GetTime)}
                elseif list and (list.quest~=questID or not rawequal(list.paint,painted)) then selectedTaxiEvents.watch.list=false end
            elseif not (questID==scopeQuest and nextMap==false) then selectedTaxiEvents.watch.list=false end
        elseif selectedTaxiEvents.watch.list~=nil and event~="QUEST_WATCH_UPDATE" and event~="SUPER_TRACKING_PATH_UPDATED" then
            selectedTaxiEvents.watch.list=false
        end
        local held=delayedSelectedTaxi
        if held and held.marker then
            local empty=ordinary(questID) and questID==nil and ordinary(nextMap) and nextMap==nil
            if empty and event=="SUPER_TRACKING_PATH_UPDATED" then selectedTaxiEvents.settled=held
            else
                local map=empty and event=="ZONE_CHANGED_NEW_AREA" and call(held.taxi.chart,"player")
                if not finite(map) or map~=held.goal.map then delayedSelectedTaxi,selectedTaxiEvents.settled=nil,nil end
            end
        elseif held then
            local tagged=event=="PLAYER_MAP_CHANGED" and finite(questID) and questID==held.taxi.map
                and finite(nextMap) and nextMap==held.goal.map
            local zone=event=="ZONE_CHANGED_NEW_AREA" and ordinary(questID) and questID==nil
                and ordinary(nextMap) and nextMap==nil and call(held.taxi.chart,"player")
            if tagged or finite(zone) and zone==held.goal.map then selectedTaxiEvents.settled=held
            else delayedSelectedTaxi,selectedTaxiEvents.settled=nil,nil end
        end
        if sw.active and (sw.extra[event] or sw.existing[event]) and sw.inScope() then
            sw.note()
            if event=="SUPER_TRACKING_CHANGED" or event=="QUEST_WATCH_LIST_CHANGED" then normalEvent=true end
        elseif sw.extra[event] then
            if event~="QUEST_POI_UPDATE" or not selectedTaxiEvents.recheck then return end
        elseif event=="ZONE_CHANGED_INDOORS" then
            local phase=call(IsIndoors)
            if interiorWake or indoorPinWake or not (ordinary(questID) and questID==nil and routeStatus=="interior"
                and not exteriorWake and ordinary(phase) and phase==false) then return end
            if indoorManual and scopeWaypoint then indoorPinWake=indoorManual
            elseif indoorAuto then interiorWake=indoorAuto
            else return end
        elseif event=="UNIT_ENTERED_VEHICLE" then
            if ordinary(questID) and questID=="player" then
                vehicleExitWake=nil
                setVehiclePinReceipt(nil)
            end
            return
        elseif event=="UNIT_EXITED_VEHICLE" then
            local t=vehicleManual
            if vehicleExitWake or not (t and scopeWaypoint and routeStatus=="not_walking"
                and ordinary(questID) and questID=="player" and rawequal(t.seatReader,UnitInVehicle)) then return end
            local seat,taxi=call(t.seatReader,"player"),call(t.taxi,"player")
            if not (ordinary(seat) and seat==false and ordinary(taxi) and taxi==false) then return end
            vehicleExitWake=t
        elseif event=="PLAYER_CONTROL_GAINED" then
            if manualWake and not (ordinary(questID) and questID==nil
                and ordinary(nextMap) and nextMap==nil) then manualWake.signedTaxiControl=nil end
            -- This is a generic control event, not native evidence of a
            -- flight or a landing. A currently owned, actually observed
            -- taxi phase must precede a positive native off-taxi read.
            if interiorWake or manualWake or not (ordinary(questID) and questID==nil and (taxiAuto or taxiManual)
                and routeStatus=="not_walking" and not exteriorWake) then return end
            local taxi=call(UnitOnTaxi,"player")
            if not ordinary(taxi) or taxi~=false then return end
            if taxiManual then
                manualWake=taxiManual
                manualWake.signedTaxiControl=ordinary(nextMap) and nextMap==nil or nil
            else interiorWake=taxiAuto end
        elseif event=="SUPER_TRACKING_PATH_UPDATED" and selectedTaxiEvents.settled and selectedTaxiEvents.settled.marker then
            -- The one scoped settlement below will validate this wake.
        elseif selectedTaxiEvents.changedObjective(event,questID,nextMap) then
            -- Consume once after coalescing. The final marker must stand on its own.
        elseif event=="SUPER_TRACKING_PATH_UPDATED" then
            local cold=call(AT.HasColdAutomaticNativeQuestRoute,false,true)==true
            local warm=not cold and call(AT.GetWarmAutomaticNativeQuestRouteToken)
            if cold then nativePathUpdated=true
            elseif warm then warmPath=warm
            elseif newFocusPose then positionWake=newFocusPose
            elseif finite(statusQuest) and selectionSource=="selected" and not scopeTurnIn
                and painted and not exteriorWake then
                -- PATH already owns this handoff when both notices coalesce.
                if not selectedEndpointWake or selectedEndpointWake.selectedWatch then
                    selectedEndpointWake={paint=painted,at=call(GetTime)}
                end
            elseif scopeTurnIn and selectionSource=="nearby-turn-in" then
                if routeStatus=="turnin_missing" then
                    firstReady=firstReady or call(AT.GetAwaitingNativeTurnInRouteToken)
                end
                if not firstReady then movingReady=movingReady or call(AT.GetMovingReadyNativeRouteToken) end
                if not firstReady and not movingReady and not (visibleReady or visiblePacket) then
                    -- R120 has already certified B but the ordinary nearby
                    -- scan has not yet settled it as a native-only ready leg.
                    visiblePacket=call(AT.GetLiveFinisherNativeContinuationToken)
                    local prior=not visiblePacket and plottedReadyFinisher()
                    if prior then visibleReady=call(AT.GetLiveFinisherNativeHandoffToken,prior) end
                end
                if not (firstReady or movingReady or visibleReady or visiblePacket) then return end
            else return end
        elseif event=="QUEST_WATCH_UPDATE" and selectedTaxiEvents.watch.pending then
            local t=selectedTaxiEvents.watch.pending
            if not (finite(questID) and questID==t.quest and ordinary(nextMap) and nextMap==nil
                and selectedTaxiEvents.watch.fresh(t)) then
                selectedTaxiEvents.watch.pending,selectedTaxiEvents.watch.wake=nil,nil
                updateObserver()
                return
            end
            selectedTaxiEvents.watch.wake=t
        elseif event=="QUEST_WATCH_UPDATE" and selectionSource=="watched" then
            -- Only the currently painted native watch may consume its
            -- tagged objective update, coalesced with the current frame.
            if not (finite(questID) and questID==scopeQuest and questID==statusQuest and painted
                and not exteriorWake and not scopeTurnIn and routeStatus=="routed") then return end
            selectedEndpointWake=selectedEndpointWake or {paint=painted,at=call(GetTime),source="watched"}
        elseif event=="QUEST_WATCH_UPDATE" and selectionSource=="selected" then
            if not selectedTaxiEvents.queueObjectiveWatch(questID,nextMap) then return end
        elseif event=="QUEST_WATCH_UPDATE" and selectionSource=="turn-in" and scopeTurnIn then
            if not selectedTaxiEvents.watch.noteReadyItem(questID,nextMap) then
                if item then selectedTaxiEvents.watch.readyItemPending=false end
                return
            end
        elseif event=="WAYPOINT_UPDATE" and selectedTaxiEvents.canSettleNativePin()
            and ordinary(questID) and questID==nil and ordinary(nextMap) and nextMap==nil then
            selectedTaxiEvents.nativePinSettlement=selectedTaxiEvents.nativePinSettlement or call(AT.TakePendingLiteralStockSurvey)
            if not selectedTaxiEvents.nativePinSettlement then return end
        elseif event=="WAYPOINT_UPDATE" or event=="QUEST_WATCH_UPDATE" then
            -- These QuestLog signals cannot provide a map pin, objective
            -- point, or turn-in recipient. They only wake existing proof.
            local token=call(AT.GetWarmAutomaticNativeQuestRouteToken,true)
            if not token and event=="QUEST_WATCH_UPDATE" and finite(questID)
                and (questID==654 or call(AT.HasVerifiedPairedWatchAdvance,questID)==true) and ordinary(nextMap) and nextMap==nil
                and scopeQuest==questID and statusQuest==questID and routeStatus=="routed" and painted
                and selectionSource=="nearby" and not (scopeTurnIn or exteriorWake) then
                if not selectedTaxiEvents.sampling then
                    selectedTaxiEvents.sampling=call(AT.GetWarmAutomaticNativeQuestRouteToken)
                    selectedTaxiEvents.samplingAt=call(GetTime)
                end
                if not selectedTaxiEvents.sampling then return end
            else
            local tagged=event=="QUEST_WATCH_UPDATE"
            local matches=tagged and finite(questID) and questID==scopeQuest
            local currentSignal=matches or not tagged and ordinary(questID) and questID==nil
            if token and (not tagged or matches and questID==token.quest) then
                questWaypoint=token
            elseif currentSignal and newFocusPose and (newFocusPose.empty or newFocusPose.ready)
                and newFocusPose.quest==scopeQuest then
                -- The same bounded PATH handoff owns the exact missing
                -- position, whether the current leg is objective or ready.
                positionWake=newFocusPose
            elseif currentSignal and scopeTurnIn and selectionSource=="nearby-turn-in"
                and routeStatus=="turnin_missing" and not painted then
                -- A real first receiver for the current ready quest uses
                -- the existing exact packet and first-publication proof.
                local ready=firstReady or call(AT.GetAwaitingNativeTurnInRouteToken)
                if not ready or ready.quest~=scopeQuest then return end
                firstReady=ready
            else return end
            end
        else
            normalEvent=true
            local switchChart
            if event=="SUPER_TRACKING_CHANGED" and ordinary(questID) and questID==nil and ordinary(nextMap) and nextMap==nil then
                if not selectedTaxiEvents.switchBlocked and AT.db and AT.db.autoFocus==false then
                    local pending=selectedTaxiEvents.questSwitch
                    if pending then
                        local quest,source=call(AT.GetWalkingNavigationID)
                        if not finite(quest) or quest~=pending.scope.quest or not ordinary(source) or source~="selected" then
                            selectedTaxiEvents.switchBlocked=true
                        end
                    else
                        selectedTaxiEvents.questSwitch,switchChart=selectedTaxiEvents.captureSwitch()
                        local r=selectedTaxiEvents.questSwitch
                        if not r then selectedTaxiEvents.switchBlocked=true
                        elseif not selectedTaxiEvents.mixedSwitch then
                            local map,api=WorldMapFrame,r.scope.openAPI
                            if ordinary(map) and map and ordinary(MapWiseAPI) and MapWiseAPI==nil then
                                local visible,chart,statusRead=map.IsVisible,map.GetMapID,AT.GetWorldRouteDisplayStatus
                                local showing=api and api.Showing
                                local mode=call(showing)
                                if not api or ordinary(mode) and (mode=="pad" or mode==false) then
                                    local pad=api and mode=="pad"
                                    local status=pad and "walking path (OpenMap controller)" or "walking path (Blizzard)"
                                    local function same()
                                        if not (rawequal(map,WorldMapFrame) and rawequal(visible,map.IsVisible)
                                            and rawequal(chart,map.GetMapID) and rawequal(statusRead,AT.GetWorldRouteDisplayStatus)
                                            and rawequal(api,OpenMapAPI) and ordinary(MapWiseAPI) and MapWiseAPI==nil) then return false end
                                        local shown,id,display=call(visible,map),call(chart,map),call(statusRead)
                                        if not (ordinary(shown) and shown==true and finite(id) and id==r.scope.map
                                            and ordinary(display) and display==status) then return false end
                                        if not api then return true end
                                        if not rawequal(showing,api.Showing) then return false end
                                        local current=call(showing)
                                        return ordinary(current) and current==mode
                                    end
                                    if same() then r.poll=same end
                                end
                            end
                        end
                    end
                end
            else selectedTaxiEvents.switchBlocked=true end
            selectedTaxiEvents.noteChartSwitch(event,questID,nextMap,switchChart)
            local selected=taxiAuto
            if selected and selected.source=="selected" and routeStatus=="not_walking" then
                -- A chart event can share the return frame. It only
                -- corroborates the already observed selected taxi, not
                -- landing or a target. Contradictory/other events still
                -- leave their own ordinary route reconciliation alone.
                local tagged=event=="PLAYER_MAP_CHANGED" and finite(questID) and questID==selected.map
                    and finite(nextMap) and nextMap>0 and nextMap%1==0 and nextMap~=questID
                local zone=event=="ZONE_CHANGED_NEW_AREA" and ordinary(questID) and questID==nil
                    and ordinary(nextMap) and nextMap==nil
                local chart=tagged and nextMap or zone and call(selected.chart,"player")
                if finite(chart) and chart>0 and chart%1==0 and chart~=selected.map
                    and (not selectedTaxiEvents.notice or rawequal(selectedTaxiEvents.notice.t,selected)
                        and selectedTaxiEvents.notice.map==chart) then
                    selectedTaxiEvents.notice=selectedTaxiEvents.notice or {t=selected,map=chart}
                else selectedTaxiEvents.conflict=true end
            end
            local manualTag=selectedTaxiEvents.noteManualTag(event,questID,nextMap)
            if manualTag then
                -- Classify as an ordinary tagged event for every other
                -- route owner. Only this exact taxi receipt can use it.
                otherNormalEvent=true
                manualChartWake=manualTag
            elseif (event=="PLAYER_MAP_CHANGED" or event=="ZONE_CHANGED_NEW_AREA")
                and ordinary(questID) and questID==nil then
                if (taxiManual and routeStatus=="not_walking" or delayedTaxiChart)
                    and not (ordinary(nextMap) and nextMap==nil) then
                    otherNormalEvent=true
                    selectedTaxiEvents.manualNoticeBlocked=true
                    delayedTaxiChart=nil
                elseif taxiManual and routeStatus=="not_walking" then manualChartWake=taxiManual
                elseif indoorManual and routeStatus=="interior" then manualChartWake=indoorManual
                elseif delayedTaxiChart then manualChartWake=delayedTaxiChart end
                if vehicleManual and routeStatus=="not_walking" then vehicleChartWake=vehicleManual end
            else
                otherNormalEvent=true
                selectedTaxiEvents.manualNoticeBlocked=true
                delayedTaxiChart=nil
            end
            if event=="SUPER_TRACKING_CHANGED" and call(AT.HasColdAutomaticNativeQuestRoute,true,false)==true then
                nativeChanged=true
            end
        end
        -- A manual clear/re-pin at the same coordinates is still a new
        -- destination. Invalidate synchronously, before coalescing paint.
        if event=="PLAYER_MAP_CHANGED" or event=="ZONE_CHANGED_NEW_AREA" then
            call(AT.NoteDismissedStockFerryTransferChart,event,questID,nextMap)
        end
        if event=="PLAYER_MAP_CHANGED" or event=="ZONE_CHANGED_NEW_AREA" or event=="USER_WAYPOINT_UPDATED" then
            clearTurnCue()
            if painted then painted.turn,painted.turnBasis=nil,nil end
        end
        if event=="USER_WAYPOINT_UPDATED" then
            AT.WithdrawSW71542()
            selectedTaxiEvents.watch.notePinClear(questID,nextMap)
            call(AT.InvalidateStockRouteReturn,WorldMapFrame)
            call(AT.ClearClippedStitchedPin)
            delayedTaxiChart=nil
            if taxiManual then setTaxiRouteReceipts(taxiAuto,nil) end
            if indoorManual then setIndoorPinReceipt(nil) end
            if vehicleManual then setVehiclePinReceipt(nil) end
            local placement,retire=call(AT.RevokeStationaryNativePinHold,
                ordinary(questID) and questID==nil and ordinary(nextMap) and nextMap==nil)
            selectedTaxiEvents.withNativePinPlacement=placement
            if retire==true then
                -- Retire old route ownership and every drawable/callback
                -- synchronously, before yielding to the coalesced paint.
                -- This is internal visual/solver state only; never clear a
                -- native pin. A fresh pin/quest must prove its own route.
                selectedTaxiEvents.retireNativePin()
            end
            if AT.ResetNativeWaypointArrival then AT.ResetNativeWaypointArrival() end
            call(AT.OnPinnedTravelNativeWaypointChanged)
        end
        if event=="PLAYER_REGEN_ENABLED" and not wantRoute() then
            if not eventPending then
                normalEvent,manualChartWake,otherNormalEvent,vehicleChartWake=nil,nil,nil,nil
                selectedTaxiEvents.notice,selectedTaxiEvents.conflict,selectedTaxiEvents.settled=nil,nil,nil
                selectedTaxiEvents.questSwitch,selectedTaxiEvents.switchBlocked=nil,nil
                selectedTaxiEvents.chartSwitch,selectedTaxiEvents.chartSwitchBlocked,selectedTaxiEvents.manualNotice,selectedTaxiEvents.manualNoticeBlocked=nil,nil,nil,nil
            end
            pcall(updateStockQuestArrow);updateObserver();return
        end
        if eventPending then return end
        local ticket={}
        eventPending=ticket
        local function update()
            if eventPending~=ticket or selectedTaxiEvents.pauseTaxi() then return end
            local placement=selectedTaxiEvents.withNativePinPlacement
            selectedTaxiEvents.withNativePinPlacement=nil
            if placement then return selectedTaxiEvents.placed(placement,update) end
            eventPending=nil
            local swPending=selectedTaxiEvents.sw.pending
            selectedTaxiEvents.sw.pending=nil
            local normal,changed,path,previous,pose,ready,initial,visible,packet=normalEvent,nativeChanged,nativePathUpdated,warmPath,positionWake,movingReady,firstReady,visibleReady,visiblePacket
            local pendingWaypoint,interior=questWaypoint,interiorWake
            local sampling,samplingAt=selectedTaxiEvents.sampling,selectedTaxiEvents.samplingAt
            selectedTaxiEvents.sampling,selectedTaxiEvents.samplingAt=nil,nil
            local readyRole=selectedTaxiEvents.readyRole
            selectedTaxiEvents.readyRole=nil
            local selectedNotice=not selectedTaxiEvents.conflict and selectedTaxiEvents.notice
            local settled=selectedTaxiEvents.settled
            local questSwitch=not selectedTaxiEvents.switchBlocked and selectedTaxiEvents.questSwitch
            local chartSwitch=not selectedTaxiEvents.chartSwitchBlocked and selectedTaxiEvents.chartSwitch
            local manualTag=not selectedTaxiEvents.manualNoticeBlocked and selectedTaxiEvents.manualNotice
            selectedTaxiEvents.manualNotice,selectedTaxiEvents.manualNoticeBlocked=nil,nil
            selectedTaxiEvents.notice,selectedTaxiEvents.conflict,selectedTaxiEvents.settled=nil,nil,nil
            selectedTaxiEvents.questSwitch,selectedTaxiEvents.switchBlocked=nil,nil
            selectedTaxiEvents.chartSwitch,selectedTaxiEvents.chartSwitchBlocked=nil,nil
            local manual,endpoint,leftInterior=manualWake,selectedEndpointWake,indoorPinWake
            local vehicle=vehicleExitWake
            local vehicleChart=vehicle and rawequal(vehicleChartWake,vehicle) and not otherNormalEvent
            vehicleExitWake,vehicleChartWake=nil,nil
            local chartManual=manual and rawequal(manualChartWake,manual)
                and (not otherNormalEvent or manualTag and rawequal(manualTag.t,manual))
            -- A tagged sole-manual-watch objective has its own strict
            -- current stock and watch proof, even when this same batch
            -- contains an untagged notice for the unchanged player chart.
            local chartEndpoint=normal and not otherNormalEvent and endpoint
                and (endpoint.source==nil or endpoint.source=="watched")
            local indoorChart=leftInterior and rawequal(manualChartWake,leftInterior) and not otherNormalEvent
            local laterChart=delayedTaxiChart and rawequal(manualChartWake,delayedTaxiChart)
                and (not otherNormalEvent or manualTag and rawequal(manualTag.t,delayedTaxiChart)) and delayedTaxiChart
            interiorWake,manualWake,selectedEndpointWake,indoorPinWake=nil,nil,nil,nil
            manualChartWake,otherNormalEvent=nil,nil
            normalEvent,nativeChanged,nativePathUpdated,warmPath,positionWake,movingReady,firstReady,visibleReady,visiblePacket,questWaypoint=nil,nil,nil,nil,nil,nil,nil,nil,nil,nil
            local watched,list=selectedTaxiEvents.watch.wake,selectedTaxiEvents.watch.list
            selectedTaxiEvents.watch.wake,selectedTaxiEvents.watch.list=nil,nil
            if watched and selectedTaxiEvents.watch.pending==watched then selectedTaxiEvents.watch.pending=nil else watched=nil end
            local nativePinSettlement=selectedTaxiEvents.nativePinSettlement
            selectedTaxiEvents.nativePinSettlement=nil
            local pinClear=selectedTaxiEvents.watch.consumePinClear()
            local readyItem=selectedTaxiEvents.watch.consumeReadyItem()
            local recheck=selectedTaxiEvents.recheck
            selectedTaxiEvents.recheck=nil
            if wantRoute() then
                if selectedTaxiEvents.sw.consume(swPending) then normal=true end
                if recheck and not selectedTaxiEvents.keepFirst() and call(recheck)==true then
                    selectedTaxiEvents.retireObjective()
                    normal=true
                end
                local watchResumed=watched and not normal and selectedTaxiEvents.watch.resume(watched)
                if watchResumed then exteriorWake=watchResumed end
                local wake=(changed or path) and call(AT.WakeColdAutomaticNativeQuestRoute,changed,path)==true
                local advanced=not wake and previous and call(AT.WakeWarmAutomaticNativeQuestRoute,previous)==true
                if not wake and not advanced and pendingWaypoint
                    and call(AT.WakeWarmAutomaticNativeQuestRoute,pendingWaypoint,true)==true then
                    advanced,previous=true,pendingWaypoint
                end
                if not (normal or wake or advanced or watched or interior or endpoint) and sampling then
                    if call(AT.WakeTypedCreditWatchRoute,sampling)==true then
                        advanced=true
                    else selectedTaxiEvents.armEmptyCredit(sampling,samplingAt)
                    end
                end
                -- Never hold the old path across a just-proven goal change,
                -- including when player coordinates briefly aren't readable.
                local moved=ready and call(AT.WakeMovingReadyNativeRoute,ready)==true
                    or visible and rawequal(visible.previous,plottedReadyFinisher()) and call(AT.WakeLiveFinisherNativeHandoff,visible)==true
                    or packet and call(AT.WakeLiveFinisherNativeContinuation,packet)==true
                local first=initial and routeStatus=="turnin_missing" and not painted
                    and call(AT.WakeAwaitingNativeTurnInRoute,initial)==true
                if moved or first then
                    call(AT.CancelQuestWalking)
                    metadata=nil
                end
                if advanced then noteHandedOffPose(previous) end
                if advanced or moved then painted=nil end
                local outside
                if interior and interior.source=="selected" then
                    if interior.taxi and taxiAuto==interior and routeStatus=="not_walking" then
                        -- A generic control event consumes the confirmed
                        -- taxi receipt. Permit a compatible chart notice
                        -- only if the currently dry chart actually changed;
                        -- every other normal event keeps ordinary priority.
                        setTaxiRouteReceipts(nil)
                        local chart=normal and selectedNotice and rawequal(selectedNotice.t,interior) and selectedNotice.map
                        local ground=(not normal or chart) and currentSelectedTaxiGround(interior,chart or nil)
                        if ground then exteriorWake,outside=ground,true
                        elseif not normal then
                            delayedSelectedTaxi=selectedTaxiEvents.await(interior) or selectedTaxiEvents.awaitMarker(interior)
                        end
                    end
                elseif settled and rawequal(settled,delayedSelectedTaxi) then
                    -- This one native wake consumes the receipt regardless of
                    -- result. No stored origin, arrival or second load attempt.
                    delayedSelectedTaxi=nil
                    if (routeStatus=="not_walking" or routeStatus=="position") and not exteriorWake
                        and not (wake or advanced or moved or first) then
                        local ground
                        if settled.marker then
                            if selectedTaxiEvents.exterior(settled.taxi) then ground=settled.taxi end
                        else
                            ground=currentSelectedTaxiGround(settled.taxi,settled.goal.map,settled.goal)
                        end
                        if ground then exteriorWake,outside=ground,true end
                    end
                else
                    outside=interior and (interior.taxi and taxiAuto==interior and routeStatus=="not_walking"
                        or not interior.taxi and indoorAuto==interior and routeStatus=="interior")
                        and exteriorScope(interior,false)
                    if outside then
                        indoorAuto,exteriorWake=nil,interior
                        setTaxiRouteReceipts(nil)
                    end
                end
                local wakingManual
                if vehicle and rawequal(vehicleManual,vehicle) and routeStatus=="not_walking" then
                    -- One-shot. No valid dry pose means the ordinary route
                    -- stays withheld; never wait for a guessed exit chart.
                    setVehiclePinReceipt(nil)
                    if not normal or vehicleChart then wakingManual=currentManualTaxiGround(vehicle) end
                    if wakingManual then manualTaxiWake=wakingManual end
                elseif manual and taxiManual==manual and routeStatus=="not_walking" then
                    -- Consume the observed taxi. Only a clean missing
                    -- chart can defer the same authority to a later event.
                    setTaxiRouteReceipts(taxiAuto,nil)
                    -- Zone notifications often share this control signal.
                    -- They may wake the usual route poll, but only this
                    -- same one-shot pin receipt can paint on completion.
                    local chart=chartManual and call(manual.best,"player")
                    local waitingPoseMap
                    if not normal or finite(chart) and chart~=manual.map
                        and (not manualTag or rawequal(manualTag.t,manual) and manualTag.map==chart) then
                        wakingManual,waitingPoseMap=currentManualTaxiGround(manual,not normal,manualTag and manualTag.map)
                        if normal and wakingManual and not wakingManual.changedTaxiChart then wakingManual=nil end
                    end
                    if wakingManual then
                        -- A literal local landing witnesses only the wake;
                        -- re-enter the normal solver/renderer exactly once.
                        if not wakingManual.signedRefreshOnly then manualTaxiWake=wakingManual end
                    elseif waitingPoseMap then
                        manual.waitingPoseMap=waitingPoseMap
                        delayedTaxiChart=manual
                    elseif not normal and awaitingManualTaxiChart(manual) then delayedTaxiChart=manual end
                elseif laterChart and (routeStatus=="not_walking" or routeStatus=="position") then
                    -- The first settled chart has to prove a new ordinary
                    -- dry pose, unchanged pin and original world on its own.
                    -- Do not consume a second still-clean loading sample
                    -- or schedule a retry while awaiting native settlement.
                    local ok,chart=pcall(laterChart.best,"player")
                    local waitingPoseMap=laterChart.waitingPoseMap
                    if waitingPoseMap
                        or not (not manualTag and ok and ordinary(chart) and chart==nil and awaitingManualTaxiChart(laterChart)) then
                        delayedTaxiChart=nil
                        -- A known chart with a missing vector gets only one
                        -- exact typed settlement, never another loading wait.
                        local land=ok and finite(chart) and chart>0 and chart%1==0 and chart~=laterChart.map
                            and (not waitingPoseMap or chart==waitingPoseMap and manualTag)
                            and (not manualTag or rawequal(manualTag.t,laterChart) and manualTag.map==chart)
                            and currentManualTaxiGround(laterChart,nil,manualTag and manualTag.map)
                        if land and land.map==chart and land.changedTaxiChart then
                            wakingManual,manualTaxiWake=land,land
                        end
                    end
                elseif laterChart then delayedTaxiChart=nil
                elseif leftInterior and indoorManual==leftInterior and routeStatus=="interior" then
                    -- Consume this one observation. The event alone does
                    -- not identify a cave mouth or supply any coordinate.
                    setIndoorPinReceipt(nil)
                    -- Ordinary untagged map notices do not invalidate a
                    -- same-chart indoor exit. The event still supplies no
                    -- position: prove the exact pin and current dry body.
                    wakingManual=(not normal or indoorChart) and manualTaxiPose(leftInterior,true) and leftInterior
                    if wakingManual then
                        wakingManual.coalescedIndoor=normal and indoorChart or nil
                        manualTaxiWake=wakingManual
                    end
                end
                -- Untagged map notices can share the current frame with
                -- the selected quest's new stock objective. Let that exact
                -- same-chart receipt prove itself before the ordinary poll.
                -- Other events, real chart changes and manual owners do not
                -- gain any endpoint authority from the map notification.
                local confirmed=endpoint and (not normal or chartEndpoint)
                    and not (wake or advanced or moved or first or outside or wakingManual)
                    and selectedEndpointAdvance(endpoint)
                if confirmed then
                    exteriorWake=confirmed
                    painted,metadata=nil,nil
                    call(AT.CancelQuestWalking)
                elseif questSwitch and not (wake or advanced or moved or first or outside or wakingManual) then
                    local replacement=selectedTaxiEvents.applySwitch(questSwitch)
                    if replacement then exteriorWake=replacement end
                elseif chartSwitch and chartSwitch.tagged and chartSwitch.quest
                    and not (wake or advanced or moved or first or outside or wakingManual or exteriorWake) then
                    local replacement=selectedTaxiEvents.captureSwitch(chartSwitch)
                    if replacement then exteriorWake=replacement.scope end
                end
                local roleWake=readyRole and not (normal or wake or advanced or moved or first or outside or wakingManual
                    or confirmed or watchResumed or exteriorWake or scopeTurnIn)
                    and selectedTaxiEvents.watch.armReadyRole(readyRole)
                local itemWake=readyItem and not (normal or roleWake or wake or advanced or moved or first or outside
                    or wakingManual or confirmed or watchResumed or exteriorWake or pinClear)
                local settledPin=nativePinSettlement and not (normal or scopeTurnIn or exteriorWake
                    or roleWake or wake or advanced or moved or first or outside or wakingManual or confirmed or watchResumed)
                    and selectedTaxiEvents.canSettleNativePin()
                    and call(nativePinSettlement)==true
                if settledPin or itemWake or roleWake or normal or wake or advanced or moved or first or outside or wakingManual or confirmed
                    or watchResumed or pose and wakeNewFocusPose(pose) then
                    selectedTaxiEvents.watch.renderList=normal and list or nil
                    if normal and not (roleWake or wake or advanced or moved or first or outside or wakingManual
                        or confirmed or watchResumed or exteriorWake) then selectedTaxiEvents.watch.pinClearPaint=pinClear end
                    if itemWake then selectedTaxiEvents.watch.readyItemPaint=readyItem end
                    AT.RefreshQuestRoute()
                    selectedTaxiEvents.watch.pinClearPaint,selectedTaxiEvents.watch.readyItemPaint,selectedTaxiEvents.watch.renderList=nil,nil,nil
                elseif watched then updateObserver() end
                manualTaxiWake=nil
                selectedTaxiEvents.watch.armReadyRole(nil)
            elseif normal and enabled() then refreshControl() end
        end
        if not (C_Timer and type(C_Timer.After)=="function" and pcall(C_Timer.After,0,update)) then update() end
    end
    observer:SetScript("OnEvent",onEvent)
    -- Independent control lifecycle: the surveyed/arrival subscribers may
    -- deregister the main observer and never own this ordinary taxi wake.
    if padOpenWake.taxiBuild() then
        local taxiObserver=CreateFrame("Frame")
        taxiObserver:RegisterEvent("PLAYER_CONTROL_LOST")
        taxiObserver:RegisterEvent("PLAYER_CONTROL_GAINED")
        taxiObserver:SetScript("OnEvent",function()
            if not wantRoute() and not padOpenWake.taxiPaused then return end
            local paused,landed=padOpenWake.pauseTerrainRoute()
            if landed and not paused then AT.RefreshQuestRoute() end
        end)
        padOpenWake.taxiObserver=taxiObserver
    end
    padOpenWake.waitMini,padOpenWake.waitMap=not Minimap,not WorldMapFrame
    if padOpenWake.waitMini or padOpenWake.waitMap then
        observer:RegisterEvent("ADDON_LOADED")
        observer:RegisterEvent("PLAYER_ENTERING_WORLD")
    end
    function AT.ObserveAutomaticExteriorRoute(id)
        if routePolling and wantRoute() then onEvent(observer,"ZONE_CHANGED_INDOORS",id) end
    end
    function AT.ObserveQuestWatchRouteUpdate(id)
        -- Quests already owns this event; do not subscribe twice or run
        -- the proximity scan just to wake an exact, currently held route.
        if routePolling and wantRoute() and finite(id) and id==scopeQuest
            and (selectionSource=="nearby" and not scopeTurnIn
                or scopeTurnIn and selectionSource=="nearby-turn-in" and not painted
                    and (routeStatus=="turnin_missing"
                        or routeStatus=="position" and newFocusPose and newFocusPose.ready)) then
            onEvent(observer,"QUEST_WATCH_UPDATE",id)
        end
    end
    AT.RefreshQuestRoute()
end


-- Display only; callers cannot acquire route authority from this receipt.
function AT.ReadCityApproachVisual()
    local proof=watchedSwitch.cityApproach
    if scopeWaypoint and (routeStatus=="provider_missing" or routeStatus=="offmesh" or routeStatus=="unreachable")
        and proof and call(proof.current)==true then return proof end
end

if ordinary(SlashCmdList) and type(SlashCmdList)=="table" then
    SLASH_NQTROUTEDIAG1="/nqtroutediag"
    SlashCmdList.NQTROUTEDIAG=watchedSwitch.diag.report
end
