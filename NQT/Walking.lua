local _, AT = ...
local OWNER = "AutoTrack.QuestWalking"
local BATCH_SIZE, SAMPLE_SECONDS, REPLAN_YARDS = 256, 0.70, 80
local candidateCache, state, currentTargets, lastPublished, lastGoodTargets
local lastRouteProgress, lastSignedRefusal
local providerBackoff=setmetatable({},{__mode="k"})
local autoProjectionBackoff
local coldAutoNativeWake, retiredObjectiveGap, switchedNativeGap
local wakeSwitchedPOI
local clear
local warmNativeGeneration=0
local routeJobID=0
local NO_CANCEL = function() end

local function finite(n)
    return (not issecretvalue or not issecretvalue(n)) and type(n) == "number"
        and n == n and n > -math.huge and n < math.huge
end

local function goodPlace(p)
    return type(p) == "table" and finite(p.map) and p.map > 0 and p.map % 1 == 0
        and finite(p.x) and finite(p.y) and p.x >= 0 and p.x <= 1 and p.y >= 0 and p.y <= 1
end

local WAYPOINT_ID = -1 -- Internal navigation key; never passed to native quest APIs.
local function clean(v)
    return not issecretvalue or not issecretvalue(v)
end

local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if ok then return a,b,c,d end
end

local function isExactWorldOrigin(maps,world,pos,map,x,y)
    local id,origin=safe(maps.GetMapPosFromWorldPos,world,pos,map)
    if not finite(id) or id~=map or not clean(origin) or not origin then return false end
    local u,v=safe(function()return origin:GetXY()end)
    return goodPlace({map=id,x=u,y=v}) and math.abs(u-x)<=.000001 and math.abs(v-y)<=.000001
end

-- Only a currently positive seat report suspends ordinary walking.
-- Unknown frames are not proof of a ride; they cannot clear a native
-- pin when the seat API is present but does not positively say off-seat.
local function vehiclePhase()
    local read=UnitInVehicle
    if type(read)~="function" then return false,true end
    local value=safe(read,"player")
    if not clean(value) then return false,false end
    return value==true,value==false
end
function AT.IsWalkingVehicleSuspended()
    local seated=vehiclePhase()
    return seated
end

local function travelSuspension()
    local function yes(fn,...)
        local v=safe(fn,...)
        return clean(v) and v==true
    end
    if AT.IsTerrainWorldAllowed then
        if AT.IsTerrainWorldAllowed()~=true then return "interior" end
    elseif yes(IsInInstance) then return "interior" end
    if yes(IsSwimming) or yes(IsFlying) or yes(UnitOnTaxi,"player") or AT.IsWalkingVehicleSuspended() then return "not_walking" end
end
AT.GetWalkingTravelSuspension=travelSuspension

local function verifiedOutdoors()
    local indoors=safe(IsIndoors)
    if not clean(indoors) or indoors~=false then return false end
    if AT.IsTerrainWorldAllowed then return AT.IsTerrainWorldAllowed()==true end
    local instance=safe(IsInInstance)
    return clean(instance) and instance==false
end

-- A native outdoor town micro-chart may provide the player's position in
-- its parent zone. Do not reinterpret the town chart or admit cave floors.
function AT.GetOutdoorMicroRouteParent(id)
    local maps=C_Map
    if not maps or not finite(id) or id<=0 or id%1~=0 then return end
    if not verifiedOutdoors() then return end
    local types=Enum and Enum.UIMapType
    local micro,zone=types and types.Micro or 5,types and types.Zone or 3
    local seen={}
    for i=1,7 do
        local info=safe(maps.GetMapInfo,id)
        local kind=clean(info) and type(info)=="table" and rawget(info,"mapType")
        if not finite(kind) then return end
        if kind==zone then return i>1 and id or nil end
        local parent=rawget(info,"parentMapID")
        if kind~=micro or not finite(parent) or parent<=0 or parent%1~=0 or parent==id or seen[parent] then return end
        seen[id]=true
        id=parent
    end
end

-- On Forever a native pin can still be placed after Blizzard switches which
-- thing is super-tracked. Placement, not super-tracking, owns navigation.
-- A missing pin is common during quest travel. Keep the read protected
-- and live, without creating a per-read closure or an empty point.
local function readNativePinXY(pin)
    local pos=pin.position
    if not clean(pos) or not pos then return end
    local x,y=pos:GetXY()
    return x,y
end
local function readNativePin()
    local pin=C_Map and C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
    if not clean(pin) then return nil,nil,true end
    if not pin then return nil,nil,nil,pin==nil end
    local chart=pin.uiMapID
    -- Preserve a known chart even when a later position getter throws.
    local ok,x,y=pcall(readNativePinXY,pin)
    if not finite(chart) or chart<=0 or chart%1~=0 then return nil,nil,true end
    if not ok or not finite(x) or not finite(y) or x<0 or x>1 or y<0 or y>1 or (x==0 and y==0) then
        return nil,chart
    end
    return {map=chart,x=x,y=y}
end
local function rawNativeWaypoint()
    local ok,point,chart,hidden,definiteNil=pcall(readNativePin)
    if not ok then return nil,nil,true,nil end
    if point then return point end
    if chart then return nil,chart end
    return nil,nil,hidden,definiteNil
end

local nativeEventGuard,nativeClearedReceipt
local nativePinPlacementRevision,claimedPinRevision=0,0
function AT.GetNativeUserWaypoint()
    local event=nativeEventGuard
    local epoch=nativePinPlacementRevision
    local maps=C_Map
    local get,has=maps and maps.GetUserWaypoint,maps and maps.HasUserWaypoint
    local point=rawNativeWaypoint()
    if event or nativeEventGuard or epoch~=nativePinPlacementRevision then
        local guidReader=UnitGUID
        local guid=safe(guidReader,"player")
        local ok,present
        if type(has)=="function" then ok,present=pcall(has) end
        if not (event and nativeEventGuard==event and epoch==nativePinPlacementRevision and ok and clean(present) and present==true
            and clean(guid) and type(guid)=="string" and guid~="" and guid==event.guid
            and rawequal(guidReader,UnitGUID) and rawequal(event.character,AT.char) and rawequal(event.db,AT.db) and rawequal(maps,C_Map)
            and rawequal(get,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)) then return end
    end
    return point
end

local function nativePresent(point,chart)
    return point~=nil or chart~=nil or safe(C_Map and C_Map.HasUserWaypoint)==true
end

-- A transient interruption of both native waypoint reads must not hand
-- navigation to a quest or service. This cache keeps priority only.
local openMapOwner,openMapReader,openMapCharacter,openMapSeenAt
local openMapAPISeen,openMapAddonSeen,openMapResolverSeen
local nativeRoutingOwner,nativePendingOwner,nativeBudgetOwner
local nativePlacementPending,nativePlacementReading,nativeWaitingSurvey
local explicit71427={}
function explicit71427.stop()
    local r=explicit71427.held
    explicit71427.held=nil
    if not explicit71427.pending then AT.ReadExplicit71427Route=nil end
    if r and r.cancel then safe(r.cancel) end
end

-- The explicit native placement returned a clean loading nil, not an
-- empty or unowned pin. Keep only that receipt and independent body/map
-- pose until one untagged settlement signal. The signal supplies no XY.
do
local function emptyAddons()
    return clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
        and clean(MapWiseAPI) and MapWiseAPI==nil
end
local function off(fn,...)
    local v=safe(fn,...)
    return clean(v) and v==false
end
function AT.NotePendingLiteralStockSurvey(placement,owner,now)
    local maps,body=C_Map,UnitPosition
    local db,char=AT.db,AT.char
    local buildReader,sideReader=GetBuildInfo,UnitFactionGroup
    local _,build=safe(buildReader)
    local side=safe(sideReader,"player")
    if not (placement and owner and owner==nativeRoutingOwner and maps and char and db and finite(now)
        and placement.epoch==nativePinPlacementRevision and emptyAddons()
        and clean(side) and clean(build) and (side=="Alliance" or side=="Horde") and (build=="71139" or build=="71309" or build=="71346")
        and verifiedOutdoors() and type(body)=="function") then return end
    local atlas=AT.NQTDB
    if not (atlas and atlas.RouteWorlds) then return end
    local chart,info,pose,forward,inverse,vector,city=maps.GetBestMapForUnit,maps.GetMapInfo,maps.GetPlayerMapPosition,
        maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,CreateVector2D,maps.IsCityMap
    local speed,clock,proof=GetUnitSpeed,GetTime,AT.CanSettleLiteralNativeSurveyPin
    local map=safe(chart,"player")
    local types=Enum and Enum.UIMapType
    local zone,continent=types and types.Zone or 3,types and types.Continent or 2
    if not finite(map) or not off(city,map) then return end
    local function typed(id,k,parent)
        local m=safe(info,id)
        return clean(m) and type(m)=="table" and finite(rawget(m,"mapID")) and rawget(m,"mapID")==id
            and finite(rawget(m,"mapType")) and rawget(m,"mapType")==k
            and finite(rawget(m,"parentMapID")) and rawget(m,"parentMapID")==parent
    end
    local X,Y,Z,W=safe(body,"player")
    if not (finite(X) and finite(Y) and finite(Z) and finite(W) and (W==0 or W==1)) then return end
    local worlds,terrain=atlas.RouteWorlds,atlas.RouteWorlds[W]
    local root=W==0 and 1415 or 1414
    if not typed(root,continent,947) or not typed(map,zone,root) then return end
    local suspension=AT.GetWalkingTravelSuspension
    local function basis()
        local t,v=safe(clock),safe(speed,"player")
        local _,version=safe(buildReader)
        local actor=safe(sideReader,"player")
        local ready,phase=pcall(suspension)
        return AT.db==db and db.enabled~=false and db.showQuestRoute~=false and AT.char==char and C_Map==maps
            and emptyAddons() and nativePinPlacementRevision==placement.epoch and nativeRoutingOwner==owner
            and rawequal(placement.get,maps.GetUserWaypoint) and rawequal(placement.has,maps.HasUserWaypoint)
            and type(placement.get)=="function" and type(placement.has)=="function"
            and rawequal(atlas,AT.NQTDB) and rawequal(atlas.RouteWorlds,worlds) and rawequal(worlds[W],terrain)
            and rawequal(chart,maps.GetBestMapForUnit) and rawequal(info,maps.GetMapInfo)
            and rawequal(pose,maps.GetPlayerMapPosition) and rawequal(forward,maps.GetWorldPosFromMapPos)
            and rawequal(inverse,maps.GetMapPosFromWorldPos) and rawequal(vector,CreateVector2D)
            and rawequal(body,UnitPosition) and rawequal(proof,AT.CanSettleLiteralNativeSurveyPin)
            and rawequal(city,maps.IsCityMap) and rawequal(clock,GetTime) and rawequal(speed,GetUnitSpeed)
            and finite(t) and t>=now and t-now<=.55 and finite(v) and v==0
            and safe(chart,"player")==map and rawequal(buildReader,GetBuildInfo) and clean(version) and version==build
            and rawequal(sideReader,UnitFactionGroup) and clean(actor) and actor==side
            and verifiedOutdoors() and off(IsSwimming) and off(IsFlying) and off(IsFalling) and off(InCombatLockdown)
            and off(UnitInVehicle,"player") and off(UnitOnTaxi,"player") and off(UnitIsDeadOrGhost,"player")
            and rawequal(suspension,AT.GetWalkingTravelSuspension) and ready and clean(phase) and phase==nil and off(city,map)
    end
    local function coords(p,m)
        local a,b
        if clean(p) and p then a,b=safe(p.GetXY,p) end
        local q={map=m,x=a,y=b}
        if goodPlace(q) and (a~=0 or b~=0) then return q end
    end
    local function round(q,x,y)
        local id,r=safe(inverse,W,safe(vector,x,y),q.map)
        local n=coords(r,q.map)
        return finite(id) and id==q.map and n and math.abs(n.x-q.x)<=1e-7 and math.abs(n.y-q.y)<=1e-7
    end
    local function nativePose()
        local x,y,z,w=safe(body,"player")
        if not (finite(x) and finite(y) and finite(z) and finite(w) and w==W
            and (x-X)^2+(y-Y)^2<=.02^2 and math.abs(z-Z)<=.12) then return end
        local q=coords(safe(pose,map,"player"),map)
        if not q then return end
        local area,v=safe(forward,map,safe(vector,q.x,q.y))
        local a,b
        if clean(v) and v then a,b=safe(v.GetXY,v) end
        if finite(area) and area==W and finite(a) and finite(b)
            and (a-x)^2+(b-y)^2<=.02^2 and round(q,x,y) then return q end
    end
    local function same(q,g)
        return goodPlace(q) and goodPlace(g) and q.map==g.map and q.x==g.x and q.y==g.y
    end
    local observed=basis() and nativePose()
    if not observed then return end
    return {basis=basis,authorize=function(goal)
        if not (basis() and goodPlace(goal) and goal.map~=map and typed(goal.map,zone,root)
            and typed(map,zone,root) and typed(root,continent,947) and off(city,goal.map)
            and safe(placement.has)==true and same(safe(AT.GetNativeUserWaypoint),goal)) then return false end
        local nav,kind=safe(AT.GetWalkingNavigationID)
        if not (finite(nav) and nav==-1 and clean(kind) and kind=="waypoint"
            and safe(AT.IsActiveTownServiceWaypoint,goal)==false
            and (type(AT.IsLevelGuideNativeWaypoint)~="function" or safe(AT.IsLevelGuideNativeWaypoint,goal)==false)) then return false end
        local w,p=safe(forward,goal.map,safe(vector,goal.x,goal.y))
        local a,b
        if clean(p) and p then a,b=safe(p.GetXY,p) end
        return finite(w) and w==W and finite(a) and finite(b) and round(goal,a,b)
            and same(nativePose(),observed) and safe(proof,observed,goal)==true and basis()
            and safe(placement.has)==true and same(safe(AT.GetNativeUserWaypoint),goal)
    end,has=placement.has}
end

function AT.TakePendingLiteralStockSurvey()
    local t=nativeWaitingSurvey
    if not t then return end
    if not t.basis() or safe(t.has)~=true then nativeWaitingSurvey=nil;return end
    local point,chart,fault,missing=rawNativeWaypoint()
    if not point and not chart and not fault and missing==true then return end
    nativeWaitingSurvey=nil
    if not (point and t.basis()) then return end
    return function()return t.authorize(point) end
end
end

-- Shortest Path Forever v1.59.5 API 2.18 can put its next bend in the
-- user waypoint slot. An exact overlap does not establish who placed it.
-- Keep native priority but never adopt or clear that ambiguous placement.
local sharedPin={}
do
    local watch,held,reading
    local function field(t,k)
        if clean(t) and type(t)=="table" then
            local v=rawget(t,k)
            if clean(v) then return v end
        end
    end
    local function match(p,q)
        return p and q and p.map==q.map and p.x==q.x and p.y==q.y
    end
    local function point(t)
        local p={map=field(t,"map"),x=field(t,"x"),y=field(t,"y")}
        if goodPlace(p) and (p.x~=0 or p.y~=0) then return p end
    end
    local function current(t)
        return t and rawequal(watch,t) and rawequal(t.char,AT.char) and rawequal(t.maps,C_Map)
            and rawequal(t.build,GetBuildInfo) and rawequal(t.get,field(C_Map,"GetUserWaypoint"))
            and rawequal(t.has,field(C_Map,"HasUserWaypoint")) and clean(ShortestPathForever)
            and rawequal(t.addon,ShortestPathForever) and rawequal(t.api,field(t.addon,"API"))
            and field(t.api,"version")==2 and field(t.api,"minor")==18
            and rawequal(t.active,field(t.api,"Active")) and rawequal(t.read,field(t.api,"Guidance"))
            and rawequal(t.subscribe,field(t.api,"Subscribe"))
    end
    local function detach()
        local old=watch
        watch=nil
        if old then safe(old.stop) end
    end
    function sharedPin.empty()
        held=nil
        if watch then detach() end
    end
    local function connect()
        local addon=ShortestPathForever
        local api=field(addon,"API")
        if field(api,"version")~=2 or field(api,"minor")~=18 then return end
        local version,build=safe(GetBuildInfo)
        if not (clean(version) and version=="1.60.1" and clean(build) and (build=="71542" or build==71542 or build=="71619" or build==71619)) then return end
        local t={api=api,addon=addon,maps=C_Map,char=AT.char,active=field(api,"Active"),
            build=GetBuildInfo,get=field(C_Map,"GetUserWaypoint"),has=field(C_Map,"HasUserWaypoint"),
            read=field(api,"Guidance"),subscribe=field(api,"Subscribe")}
        if type(t.active)~="function" or type(t.read)~="function" or type(t.subscribe)~="function" then return end
        watch=t
        local stop=safe(t.subscribe,function(changes)
            if reading or not current(t) then return end
            if field(changes,"active")~=true and field(changes,"guidance")~=true then return end
            t.sample=nil
            local db=AT.db
            if db and db.enabled~=false and db.showQuestRoute~=false then
                local pin=rawNativeWaypoint()
                local before=held
                if pin and sharedPin.check(pin) and held and held~=before then safe(AT.RefreshQuestRoute) end
            end
        end)
        if clean(stop) and type(stop)=="function" then t.stop=stop end
        return t
    end
    local function inspect(t,pin,epoch)
        local active=safe(t.active)
        if not clean(active) or type(active)~="boolean" then return end
        if not active then return false end
        local g=safe(t.read)
        local index,leg=field(g,"index"),field(g,"leg")
        if not (finite(index) and index>=1 and index%1==0 and finite(leg) and leg>=1 and leg%1==0) then return end
        local p=point(field(g,"point"))
        if not match(p,point(field(field(g,"waypoints"),index))) then return end
        if not match(p,pin) then return false end
        local still=safe(t.active)
        local has=safe(C_Map and C_Map.HasUserWaypoint)
        if clean(still) and still==true and clean(has) and has==true
            and match(pin,rawNativeWaypoint()) and epoch==nativePinPlacementRevision then return true end
    end
    function sharedPin.check(pin,clearing)
        local epoch=nativePinPlacementRevision
        if held then
            if held.epoch==epoch and (not pin or match(pin,held)) then return true end
            held=nil
        end
        if reading then return clearing end
        if watch and not current(watch) then detach() end
        if not clean(ShortestPathForever) or not ShortestPathForever then return end
        local t=watch
        if not pin then return clearing and t~=nil end
        if not clearing and t and t.epoch==epoch and match(pin,t.sample) then
            if not t.retry then return end
            local now=safe(GetTime)
            if finite(now) and now>=t.retry and now-t.retry<.5 then return end
        end
        reading=true
        t=t or connect()
        local answer
        if current(t) then
            answer=safe(inspect,t,pin,epoch)
            -- Never authorize a clear across a foreign call that changed
            -- the native point, even before its update event arrives.
            if clearing and answer==false then
                local present=safe(t.has)
                if not (clean(present) and present==true and match(pin,rawNativeWaypoint())) then answer=nil end
            end
        end
        reading=nil
        if not t then return end
        if not current(t) or epoch~=nativePinPlacementRevision then return clearing end
        if answer then
            held={map=pin.map,x=pin.x,y=pin.y,epoch=epoch}
            t.sample=nil
            return true
        end
        -- Active/Guidance can copy a full leg. On steady state use the
        -- documented change stream. Retry transient failures only on the
        -- existing reads. Destructive operations always inspect afresh.
        t.sample,t.epoch,t.retry={map=pin.map,x=pin.x,y=pin.y},epoch,nil
        if answer==nil or not t.stop then
            local now=safe(GetTime)
            if finite(now) then t.retry=now else t.sample=nil end
        end
        return clearing and answer==nil
    end
end

-- Reuse the existing SPF ownership guard before any service watcher
-- attempts a destructive native clear. A changed or unreadable
-- marker is not permission to clear the old one.
function AT.IsNativeWaypointClearVeto(point)
    if nativeEventGuard then return true end
    if not clean(point) or not goodPlace(point) then return true end
    local current=rawNativeWaypoint()
    if not current or current.map~=point.map or current.x~=point.x or current.y~=point.y then return true end
    return sharedPin.check(current,true)==true
end

local function nativeForRouting(proveEmpty,paintPoint)
    local expectedMaps,expectedGet,expectedHas
    if proveEmpty or paintPoint then
        expectedMaps=C_Map
        if clean(expectedMaps) and expectedMaps then
            expectedGet,expectedHas=expectedMaps.GetUserWaypoint,expectedMaps.HasUserWaypoint
        end
    end
    -- Seal and consume just this native update before either existing read.
    -- An old, contradictory or reentrant read cannot donate a new receipt.
    local placement,reading=nativePlacementPending,nativePlacementReading
    nativePlacementPending=nil
    if reading then reading.reentered=true;placement=nil end
    if placement then nativePlacementReading=placement end
    local event=nativeEventGuard
    local beforeEpoch=nativePinPlacementRevision
    local paintOwner=paintPoint and nativeRoutingOwner
    local paintDB=paintPoint and AT.db
    local eventMaps,eventGet,eventHas,eventGuid
    if event then
        eventMaps=C_Map
        eventGet,eventHas=eventMaps and eventMaps.GetUserWaypoint,eventMaps and eventMaps.HasUserWaypoint
        eventGuid=UnitGUID
    end
    local pin,chart,getterFault,definiteNil=rawNativeWaypoint()
    -- Only the world painter revalidating an already selected native point
    -- may confirm a single ordinary empty read. Never supply cached coordinates.
    if paintOwner and definiteNil and not getterFault and not event and not placement and not reading
        and not nativePendingOwner and not explicit71427.held and not nativeBudgetOwner
        and clean(expectedHas) and type(expectedHas)=="function" and clean(expectedGet) and type(expectedGet)=="function"
        and rawequal(paintOwner.maps,expectedMaps) and rawequal(paintOwner.get,expectedGet)
        and rawequal(paintOwner.has,expectedHas) and rawequal(paintOwner.owner,AT.char) then
        local function stable()
            return beforeEpoch==nativePinPlacementRevision and not nativeEventGuard and not nativePlacementPending
                and rawequal(nativeRoutingOwner,paintOwner) and rawequal(paintOwner.owner,AT.char)
                and rawequal(AT.db,paintDB) and paintDB and paintDB.enabled~=false and paintDB.showQuestRoute~=false
                and rawequal(C_Map,expectedMaps) and rawequal(expectedMaps.GetUserWaypoint,expectedGet)
                and rawequal(expectedMaps.HasUserWaypoint,expectedHas)
        end
        local function placed()
            if not stable() then return false end
            local value=safe(expectedHas)
            return clean(value) and value==true and stable()
        end
        if not placed() then return nil,nil,true,true end
        local fresh=rawNativeWaypoint()
        if not fresh or fresh.map~=paintPoint.map or fresh.x~=paintPoint.x or fresh.y~=paintPoint.y
            or not placed() then return nil,nil,true,true end
        pin,definiteNil=fresh,nil
    end
    local explicit=explicit71427.held
    if explicit and not explicit.exact(pin) then explicit71427.stop() end
    local maps=C_Map
    local has=maps and maps.HasUserWaypoint
    local get=maps and maps.GetUserWaypoint
    local now=safe(GetTime)
    local present,unknown
    if pin or chart then present=true
    elseif clean(has) and type(has)=="function" then
        local ok,value=pcall(has)
        if ok and clean(value) and type(value)=="boolean" then
            -- A temporary false presence flag cannot confirm a clear when
            -- the raw getter itself threw or returned a restricted value.
            if value==false and getterFault then unknown=true else present=value end
        else unknown=true end
    elseif getterFault then
        -- Some integrations expose GetUserWaypoint without a presence
        -- probe. A fault is not a clear; ordinary nil remains authoritative.
        unknown=true
    end
    -- On the current native client an explicit map-pin update can report
    -- HasUserWaypoint=false before the raw getter drops the old object.
    -- That contradiction is not a valid pin or absence receipt. Never
    -- let the old raw point or a projected historical marker repaint
    -- after the update. Only a concordant fresh native read ends it.
    if beforeEpoch~=nativePinPlacementRevision or nativeEventGuard~=event and nativeEventGuard then
        if placement then nativePlacementReading=nil end
        return nil,nil,true,true
    end
    if event and nativeEventGuard==event then
        local guid=safe(eventGuid,"player")
        local guidOK=clean(guid) and type(guid)=="string" and guid~=""
        if event.epoch~=nativePinPlacementRevision or not rawequal(event.character,AT.char)
            or guidOK and event.guid and guid~=event.guid
            or not rawequal(event.db,AT.db) or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false then
            nativeEventGuard=nil
        else
            local ok,value
            if type(has)=="function" then ok,value=pcall(has) end
            local stable=guidOK and (not event.guid or guid==event.guid) and rawequal(eventGuid,UnitGUID)
                and ok and clean(value) and type(value)=="boolean" and rawequal(maps,C_Map) and rawequal(eventMaps,maps)
                and rawequal(eventGet,get) and rawequal(eventHas,has)
                and rawequal(get,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
                and nativeEventGuard==event and nativePinPlacementRevision==event.epoch and rawequal(event.character,AT.char) and rawequal(event.db,AT.db)
            if stable and (value==true and pin or value==false and definiteNil==true and not pin and not chart and not getterFault) then
                nativeEventGuard=nil;present=value;unknown=nil
            else
                if placement then nativePlacementReading=nil end
                return nil,nil,true,true
            end
        end
    end
    local previous=nativeRoutingOwner
    local usable=finite(now) and clean(maps) and clean(has) and clean(get) and type(get)=="function"
    local same=usable and previous and rawequal(previous.maps,maps)
        and rawequal(previous.owner,AT.char) and rawequal(previous.has,has)
        and rawequal(previous.get,get)
    if placement then nativePlacementReading=nil end
    local reservation=nativePendingOwner
    if (unknown or present==false and definiteNil~=true) and not reservation and same and now>=previous.stamp then
        local published=lastPublished
        local proof=published and published.stationaryStock
        if proof and proof.pinPriorityEpoch==nativePinPlacementRevision and rawequal(published.nativeOwner,previous)
            and rawequal(proof.db,AT.db) and rawequal(proof.character,AT.char)
            and rawequal(proof.maps,maps) and rawequal(proof.has,has) and rawequal(proof.get,get)
            and rawequal(proof.buildReader,GetBuildInfo) and openMapOwner and openMapReader
            and rawequal(openMapCharacter,AT.char) and rawequal(openMapAddonSeen,OpenMap)
            and openMapAPISeen and openMapAPISeen.version==7
            and rawequal(openMapAPISeen,OpenMapAPI) and openMapResolverSeen
            and rawequal(openMapAddonSeen.GetModule,openMapResolverSeen)
            and rawequal(openMapOwner.WaypointPoint,openMapReader) then
            reservation={character=AT.char,db=AT.db,maps=maps,has=has,get=get,
                buildReader=GetBuildInfo,epoch=nativePinPlacementRevision,stamp=now,
                add=openMapAddonSeen,api=openMapAPISeen,resolver=openMapResolverSeen,
                mod=openMapOwner,reader=openMapReader,map=proof.pinMap,x=proof.pinX,y=proof.pinY}
            nativePendingOwner=reservation
        end
    end
    if reservation then
        local db,add=AT.db,OpenMap
        if not (usable and now>=reservation.stamp and reservation.epoch==nativePinPlacementRevision
            and rawequal(reservation.db,db) and db.enabled~=false and db.showQuestRoute~=false
            and rawequal(reservation.character,AT.char) and rawequal(reservation.maps,maps)
            and rawequal(reservation.has,has) and rawequal(reservation.get,get)
            and rawequal(reservation.buildReader,GetBuildInfo) and rawequal(reservation.add,add)
            and rawequal(reservation.api,OpenMapAPI) and reservation.api.version==7
            and rawequal(reservation.resolver,add.GetModule)
            and rawequal(reservation.reader,reservation.mod.WaypointPoint)
            and (not pin or pin.map==reservation.map and pin.x==reservation.x and pin.y==reservation.y)) then
            nativePendingOwner,reservation=nil,nil
        else reservation.stamp=now end
    end
    -- Only a plain native nil accompanied by explicit false confirms
    -- withdrawal of this witnessed manual owner.
    if reservation and present==false and definiteNil~=true then present,unknown=nil,true end
    local placementCurrent=placement and not placement.reentered and placement.epoch==nativePinPlacementRevision
        and rawequal(placement.maps,maps) and rawequal(placement.character,AT.char) and rawequal(placement.db,AT.db)
        and rawequal(placement.has,has) and rawequal(placement.get,get)
    local exhausted=nativeBudgetOwner
    if exhausted then
        local old=exhausted.failure.nativeOwner
        local db=AT.db
        local direct=pin and pin.map==exhausted.map and pin.x==exhausted.x and pin.y==exhausted.y
        if not (usable and now>=exhausted.at and now<exhausted.failure.untilTime and rawequal(db,exhausted.db)
            and db.enabled~=false and db.showQuestRoute~=false and OpenMap==nil and OpenMapAPI==nil
            and old.owner and old.owner.townServicePin==nil and rawequal(exhausted.resolver,AT.GetBundledWalkingAPI)
            and rawequal(C_Map,maps) and rawequal(old.maps,maps) and rawequal(old.owner,AT.char)
            and rawequal(old.has,has) and rawequal(old.get,get)
            and rawequal(maps.HasUserWaypoint,has) and rawequal(maps.GetUserWaypoint,get)
            and rawequal(exhausted.buildReader,GetBuildInfo) and rawequal(exhausted.body,UnitPosition)
            and rawequal(exhausted.atlas,AT.NQTDB) and rawequal(exhausted.worlds,exhausted.atlas.RouteWorlds)) then
            nativeBudgetOwner=nil
        elseif exhausted.next then
            if not (direct and previous==exhausted.next and exhausted.epoch==nativePinPlacementRevision) then
                nativeBudgetOwner=nil
            end
        elseif present==false and definiteNil==true then
            if placementCurrent and previous==old then exhausted.cleared=nativePinPlacementRevision
            elseif previous or exhausted.cleared~=nativePinPlacementRevision then nativeBudgetOwner=nil end
        elseif direct and exhausted.cleared and not previous and placementCurrent
            and nativePinPlacementRevision==exhausted.cleared+1 then
            exhausted.epoch=nativePinPlacementRevision
        elseif not (direct and previous==old and not exhausted.cleared) then nativeBudgetOwner=nil end
    end
    if present then
        nativeClearedReceipt=nil
        if same then previous.stamp=now
        elseif usable then nativeRoutingOwner={maps=maps,has=has,get=get,owner=AT.char,stamp=now}
        else nativeRoutingOwner=nil end
        local owner=nativeRoutingOwner
        if placementCurrent and not previous and owner and not pin and not chart and not getterFault and definiteNil==true then
            nativeWaitingSurvey=safe(AT.NotePendingLiteralStockSurvey,placement,owner,now)
        end
        if owner and pin then
            local prior=owner.placement
            if prior and (owner.epoch~=nativePinPlacementRevision or prior.map~=pin.map or prior.x~=pin.x or prior.y~=pin.y) then
                owner.placement,owner.epoch=nil,nil
            end
            if placementCurrent then
                owner.placement,owner.epoch=pin,nativePinPlacementRevision
                if exhausted and nativeBudgetOwner==exhausted and exhausted.cleared and not exhausted.next
                    and exhausted.epoch==owner.epoch then exhausted.next=owner end
            end
        end
        if sharedPin.check(pin) then return nil,pin and pin.map or chart,true,true,nil,true end
        return pin,chart,true
    end
    if present==false and definiteNil then
        sharedPin.empty()
        -- Quests or another renderer may observe the same native clear
        -- before Route receives the event. Keep only a short exact old
        -- actor/epoch receipt for retirement, never the removed point.
        if same then nativeClearedReceipt={character=AT.char,db=AT.db,epoch=nativePinPlacementRevision,at=now} end
    end
    -- A successful read returning nil is not a confirmed clear.
    if unknown and same and now>=previous.stamp
        and now-previous.stamp<=1.25 then return nil,nil,true,true end
    nativeRoutingOwner,nativeWaitingSurvey=nil,nil
    -- The exact observed manual pin still owns priority, not geometry or a
    -- clear target. An unreadable native state is not an OpenMap takeover.
    if unknown and reservation then return nil,nil,true,true end
    nativePendingOwner=nil
    -- Only the explicit lower-owner clear caller asks for this receipt.
    -- Reuse the existing raw read, then typed Has read; fault is not absence.
    local empty=proveEmpty and usable and present==false and definiteNil==true
        and type(has)=="function" and rawequal(expectedMaps,maps) and rawequal(C_Map,maps)
        and rawequal(expectedGet,get) and rawequal(expectedHas,has)
        and rawequal(maps.GetUserWaypoint,get) and rawequal(maps.HasUserWaypoint,has)
    return nil,nil,false,nil,empty
end
local function nativePriority()
    local _,_,has=nativeForRouting()
    return has
end

-- Prefer a positively reported destination chart when native coordinates
-- are unavailable. Keep the player-chart fallback only for an untyped pin.
local function liveWaypointMicroParent(id)
    local maps=C_Map
    local current=safe(maps and maps.GetBestMapForUnit,"player")
    -- A chart's name/type and a horizontal projection cannot determine
    -- whether a remote micro-map is a cave. Only the active outdoor map
    -- can provide this evidence.
    if finite(current) and current==id then return AT.GetOutdoorMicroRouteParent(id) end
end
local function projectedNativeWaypoint(chart,zeppelinArrival)
    local map=C_Map
    -- The caller just established native ownership. Some clients return
    -- no pin until the chart-scoped getter warms the position. Validate
    -- the current pin after that projection, not with a redundant read
    -- before it; a real clear or a replacement still wins.
    if not map or safe(IsInInstance)==true then return end
    local id=chart or safe(map.GetBestMapForUnit,"player")
    if not finite(id) then return end
    local info=safe(map.GetMapInfo,id)
    local kinds=Enum and Enum.UIMapType
    local kind=clean(info) and type(info)=="table" and rawget(info,"mapType")
    if not finite(kind) then return end
    local zone=kind==(kinds and kinds.Zone or 3)
    local overview=chart and (kind==(kinds and kinds.World or 1)
        or kind==(kinds and kinds.Continent or 2))
    local outdoorMicro=chart and kind==(kinds and kinds.Micro or 5) and liveWaypointMicroParent(id)
    -- Stormwind and Orgrimmar City can share an overview's numeric kind.
    -- Its scoped native waypoint is in city coordinates, not a continent
    -- footprint. The ferry resolver still requires the exact dock and a
    -- native cross-world round trip; do not reinterpret this City as a zone.
    local harborCity=(chart==1453 or zeppelinArrival and chart==1454) and kind==(kinds and kinds.City or 2)
    if not zone and not overview and not outdoorMicro and not harborCity then return end
    local v=safe(map.GetUserWaypointPositionForMap,id)
    if not clean(v) or not v then return end
    local x,y=safe(function() return v:GetXY() end)
    local p={map=id,x=x,y=y}
    -- (0,0) is used for unavailable projections on some client charts.
    -- Recheck after the projection. A newly readable pin wins even if
    -- the original sample was untyped or the replacement is on another chart.
    local current,currentChart=rawNativeWaypoint()
    if current then return current,nil,current.map end
    if chart~=currentChart or not nativePresent(current,currentChart) then return end
    if goodPlace(p) and (x~=0 or y~=0) then
        return p,not harborCity and (overview or outdoorMicro~=nil and outdoorMicro~=false),chart,harborCity
    end
end

-- OpenMap can draw its own manual waypoint even when Blizzard never
-- receives one. Read only that exact active destination, not its POI pins.
local lastRoutingPin,openMapWalkOwner
local function forgetOpenMapOwner()
    openMapWalkOwner=nil
    if lastRoutingPin and lastRoutingPin.source=="openmap" then lastRoutingPin=nil end
    openMapOwner,openMapReader,openMapCharacter,openMapSeenAt=nil,nil,nil,nil
    openMapAPISeen,openMapAddonSeen,openMapResolverSeen=nil,nil,nil
end
local function openMapWaypoint()
    local api,addon=OpenMapAPI,OpenMap
    if not clean(api) or type(api)~="table" or not clean(api.major) or api.major~=1
        or not finite(api.version) or api.version<5 or not clean(addon) or type(addon)~="table" then
        forgetOpenMapOwner();return
    end
    local resolver,now=addon.GetModule,safe(GetTime)
    if not clean(resolver) or type(resolver)~="function" then forgetOpenMapOwner();return end
    local sameSource=rawequal(api,openMapAPISeen) and rawequal(addon,openMapAddonSeen)
        and rawequal(resolver,openMapResolverSeen) and rawequal(AT.char,openMapCharacter)
    local withinReadGap=sameSource and finite(now) and finite(openMapSeenAt)
        and now>=openMapSeenAt and now-openMapSeenAt<=1.25
    local resolved,mod=pcall(resolver,addon,"worldmap",true)
    if not resolved or not clean(mod) then
        -- Resolver interruption is not a registered-module removal. Hold
        -- priority only, with no module reference or coordinates to clear.
        if withinReadGap then return nil,nil,true end
        forgetOpenMapOwner();return
    end
    if type(mod)~="table" or not clean(mod.WaypointPoint) or type(mod.WaypointPoint)~="function" then
        forgetOpenMapOwner();return
    end
    local reader=mod.WaypointPoint
    local ok,id,x,y,own=pcall(reader)
    if not ok or not clean(own) then
        -- A brief getter failure is not an explicit clear. Retain priority
        -- only, never old coordinates, a route, or permission to clear it.
        if withinReadGap and rawequal(mod,openMapOwner) and rawequal(reader,openMapReader) then return nil,mod,true end
        forgetOpenMapOwner();return
    end
    if own~=true then forgetOpenMapOwner();return end
    -- A fresh, positive read can still identify the exact original pin after
    -- a slow cooperative solve. Only unreadable ownership has the time limit.
    if not sameSource or not rawequal(mod,openMapOwner) or not rawequal(reader,openMapReader) then openMapWalkOwner=nil end
    openMapOwner,openMapReader,openMapCharacter,openMapSeenAt=mod,reader,AT.char,finite(now) and now or nil
    openMapAPISeen,openMapAddonSeen,openMapResolverSeen=api,addon,resolver
    local p={map=id,x=x,y=y}
    if goodPlace(p) and (x~=0 or y~=0) then
        if not openMapWalkOwner or openMapWalkOwner.map~=id or openMapWalkOwner.x~=x or openMapWalkOwner.y~=y then
            openMapWalkOwner={map=id,x=x,y=y}
        end
        return p,mod,true
    end
    -- Like a native pin, positively known ownership survives a position gap.
    return nil,mod,true,finite(id) and id or nil
end

-- OpenMap's WaypointPoint reports a live Blizzard marker with owned=false,
-- as well as its own marker with owned=true. This classifies a provider read
-- only; callers must still prove the current native owner independently.
-- A pending controller placement can also report false, but its point
-- cannot authorize anything unless it is the exact currently owned raw pin.
function AT.IsNoncompetingOpenMapNativePin(ok,id,x,y,owned,raw)
    if not (ok==true and clean(id) and clean(x) and clean(y) and clean(owned)) then return false end
    if id==nil and x==nil and y==nil then return owned==nil or owned==false end
    return owned==false and clean(raw) and goodPlace(raw)
        and finite(id) and id==raw.map and finite(x) and finite(y) and x==raw.x and y==raw.y
end

local function openMapPresent()
    local _,_,owns=openMapWaypoint()
    return owns==true
end

local function townWaypoint()
    local p=safe(AT.GetTownServiceWaypoint)
    if goodPlace(p) then return p end
end

function AT.IsActiveTownServiceWaypoint(point)
    local town=townWaypoint()
    return point and town and point.map==town.map
        and math.abs(point.x-town.x)<.0001 and math.abs(point.y-town.y)<.0001 or false
end

-- A pin placed while zoomed out can carry a world or continent chart instead of
-- the outdoor zone. Resolve the same physical point through the client's own
-- zone selection, never a guessed containing rectangle or another world.
local coldAxis,stockAxis,forwardPinProof={},{},setmetatable({},{__mode="k"})
function AT.IsNavigationColdForwardPin(point)
    return forwardPinProof[point]==true
end

local function routingPin(point,source,arrival)
    if not point then lastRoutingPin=nil;return end
    local maps=C_Map
    local now=safe(GetTime)
    local cached=lastRoutingPin
    local sameOpenMap=source~="openmap" or cached and rawequal(cached.openOwner,openMapOwner)
        and rawequal(cached.openReader,openMapReader) and rawequal(cached.openAPI,openMapAPISeen)
        and rawequal(cached.openAddon,openMapAddonSeen) and rawequal(cached.openResolver,openMapResolverSeen)
    local same=sameOpenMap and cached and rawequal(cached.maps,maps) and rawequal(cached.character,AT.char)
        and (source~="native" or nativeRoutingOwner~=nil and rawequal(cached.nativeOwner,nativeRoutingOwner))
        and cached.source==source and rawequal(cached.inverse,maps and maps.GetMapPosFromWorldPos)
        and rawequal(cached.hit,maps and maps.GetMapInfoAtPosition)
        and rawequal(cached.forward,maps and maps.GetWorldPosFromMapPos)
        and rawequal(cached.info,maps and maps.GetMapInfo)
        and rawequal(cached.get,maps and maps.GetUserWaypoint)
        and finite(now) and now>=cached.at and point.map==cached.map and point.x==cached.x and point.y==cached.y
    if not arrival and same and now-cached.at<.6 and (not cached.positionZone or verifiedOutdoors()) then
        return {map=cached.child.map,x=cached.child.x,y=cached.child.y}
    end
    if not arrival then lastRoutingPin=nil end
    local types=Enum and Enum.UIMapType
    local worldOverview=types and types.World or 1
    local continent,zone=types and types.Continent or 2,types and types.Zone or 3
    local function info(id)
        local v=safe(maps and maps.GetMapInfo,id)
        if clean(v) and type(v)=="table" then
            if getmetatable(v)==nil then return v end
            return {mapType=rawget(v,"mapType"),parentMapID=rawget(v,"parentMapID")}
        end
    end
    local raw=info(point.map)
    if not raw or not finite(raw.mapType) or type(CreateVector2D)~="function" then return point end
    local micro=types and types.Micro or 5
    local parent=not arrival and raw.mapType==micro and liveWaypointMicroParent(point.map)
    if raw.mapType~=continent and raw.mapType~=worldOverview and not parent then return point end
    local function world(p)
        local vec=safe(CreateVector2D,p.x,p.y)
        if not clean(vec) or not vec then return end
        local ok,w,pos=pcall(maps.GetWorldPosFromMapPos,p.map,vec)
        if ok and clean(w) and (w==nil or finite(w)) and clean(pos) and pos==nil then
            return w,nil,nil,nil,true
        end
        if not ok or not finite(w) or not clean(pos) or not pos then return end
        local x,y=safe(function() return pos:GetXY() end)
        if finite(x) and finite(y) then return w,x,y,pos end
    end
    local w,x,y,pos,forwardPending=world(point)
    -- Some client chart swaps return a zero vector rather than nil.
    -- A proven world origin remains a real coordinate. An unproven
    -- zero pair can retain exact private work, but cannot render it.
    local zeroPending=pos and x==0 and y==0
        and not isExactWorldOrigin(maps,w,pos,point.map,point.x,point.y)
    if not pos or zeroPending then
        -- The unchanged overview pin still belongs to its reader, but
        -- its missing forward vector cannot prove a destination. Retain
        -- only the previous child as a scheduler hint, not a drawable point.
        if (forwardPending or zeroPending) and not arrival and same
            and (source=="native" or source=="openmap") and now-cached.at<=1.25
            and raw.mapType==cached.rawType and (w==nil or w==cached.world)
            and verifiedOutdoors() then
            lastRoutingPin=cached
            return point,cached.child
        end
        return point
    end
    local function below(id,ancestor)
        local cursor,chain=id,""
        for _=1,5 do
            local node=info(cursor)
            local parent=node and node.parentMapID
            if not finite(parent) or parent<=0 or parent==cursor or parent==id then return false end
            chain=chain..":"..parent
            if parent==ancestor then return true,chain end
            cursor=parent
        end
        return false
    end
    local function exactPoint(id,projected)
        if not clean(projected) or not projected then return end
        local u,v=safe(function() return projected:GetXY() end)
        local p={map=id,x=u,y=v}
        if not goodPlace(p) or (u==0 and v==0) then return end
        local other,X,Y=world(p)
        if other==w and (X-x)^2+(Y-y)^2<=.10^2 then return p end
    end
    if parent then
        -- Route through the exact parent-zone projection, never move the
        -- pin or clear it on arrival from this less-specific chart.
        local id,projected=safe(maps.GetMapPosFromWorldPos,w,pos,parent)
        if not finite(id) or id~=parent then return point end
        local child=exactPoint(parent,projected)
        if child and liveWaypointMicroParent(point.map)==parent
            and safe(AT.IsBundledWaypointEndpointLayered,child)~=true then return child end
        return point
    end
    local function chartAt(p)
        local ok,picked=pcall(maps.GetMapInfoAtPosition,p.map,p.x,p.y)
        if not ok then return end
        if clean(picked) and picked==nil then return nil,true end
        if clean(picked) and type(picked)=="table" and finite(picked.mapType) and finite(picked.mapID)
            and picked.mapID>0 and picked.mapID%1==0 and picked.mapID~=p.map then
            local own=info(picked.mapID)
            if own and finite(own.mapType) and own.mapType==picked.mapType then return picked end
        end
    end
    local function preserveExactChild(branch)
        if (source~="native" and source~="openmap") or not same or now-cached.at>1.25 then return end
        local leaf=info(cached.child.map)
        local under,ancestry=below(cached.child.map,point.map)
        local cw,cx,cy=world(cached.child)
        if under and ancestry==cached.ancestry and leaf and finite(leaf.mapType) and leaf.mapType==zone
            and (not branch or below(cached.child.map,branch))
            and cw==w and (cx-x)^2+(cy-y)^2<=.10^2 then
            lastRoutingPin=cached -- no renewal when intermediate data are unavailable
            return true
        end
    end
    local inverseOK,id,projected=pcall(maps.GetMapPosFromWorldPos,w,pos)
    if not inverseOK then id,projected=nil,nil end
    -- The unscoped inverse can be empty while the explicit zone
    -- projection is ready. Treat only an empty answer as missing.
    local missingDefault=clean(id) and clean(projected) and id==nil and projected==nil
    if not missingDefault and (not finite(id) or id<=0 or id%1~=0) then return point end
    local pickedAtPosition,branch
    local defaultInfo=not missingDefault and info(id)
    -- Some refreshes return the zone ID before its position. Retry the
    -- scoped projection only if native hit-testing independently names
    -- that same zone; an opaque or conflicting zone is not missing data.
    local function loadingProjection(v)
        if not clean(v) then return false end
        if v==nil then return true end
        local u,w=safe(function() return v:GetXY() end)
        return finite(u) and finite(w) and u==0 and w==0
    end
    local leafHint=defaultInfo and finite(defaultInfo.mapType) and defaultInfo.mapType==zone
        and loadingProjection(projected) and id or nil
    local continentOnly=raw.mapType==worldOverview and defaultInfo
        and finite(defaultInfo.mapType) and defaultInfo.mapType==continent
    if (missingDefault or id==point.map or continentOnly or leafHint) and verifiedOutdoors() then
        -- Rectangles can overlap; derive the destination zone from the
        -- native position lookup, not the player's chart or nearby bounds.
        local overViewOnly=id==point.map
        local picked,blank=chartAt(point)
        -- With two explicitly empty lookups, keep the already witnessed
        -- destination briefly, only if its chart ancestry and exact
        -- physical point still round-trip. Never extend the proof clock.
        if inverseOK and missingDefault and blank and preserveExactChild() then
            if arrival then return end -- incomplete readings never authorize clearing
            return {map=cached.child.map,x=cached.child.x,y=cached.child.y}
        end
        if continentOnly and blank then
            -- The native inverse can supply the exact continent before
            -- hit testing on the world chart has populated. Use only a
            -- round-tripping continent point and its own exact zone hit.
            -- Exceptions and contradictory chart responses aren't blanks.
            if not inverseOK or not below(id,point.map) then return point end
            local intermediate=exactPoint(id,projected)
            if not intermediate and not arrival and loadingProjection(projected) then
                local scopeOK,map,v=pcall(maps.GetMapPosFromWorldPos,w,pos,id)
                if scopeOK and finite(map) and map==id then
                    intermediate=exactPoint(id,v)
                end
                if not intermediate and scopeOK and clean(map) and loadingProjection(v)
                    and (finite(map) and map==id or map==nil and v==nil)
                    and preserveExactChild(id) then
                    return {map=cached.child.map,x=cached.child.x,y=cached.child.y}
                end
            end
            if not intermediate then return point end
            branch=id
            picked=chartAt(intermediate)
        elseif raw.mapType==worldOverview and picked and picked.mapType==continent then
            branch=picked.mapID
            if (continentOnly and id~=branch) or not below(branch,point.map) then return point end
            local branchOK,map,v=pcall(maps.GetMapPosFromWorldPos,w,pos,branch)
            local intermediate=branchOK and finite(map) and map==branch and exactPoint(map,v)
            if not intermediate then
                -- The default inverse and hit test agree on this continent.
                -- Accept temporarily absent scoped coordinates, never a contradiction.
                local unresolved=branchOK and clean(map) and loadingProjection(v)
                    and (finite(map) and map==branch or map==nil and v==nil)
                if unresolved and not arrival and continentOnly then
                    -- The default inverse already supplied this exact continent
                    -- coordinate. A matching, still-loading scoped read cannot
                    -- disprove it; confirm the zone by independent hit testing.
                    intermediate=exactPoint(branch,projected)
                end
                if not intermediate then
                    if (continentOnly or inverseOK and missingDefault)
                        and unresolved and preserveExactChild(branch) then
                        if arrival then return end
                        return {map=cached.child.map,x=cached.child.x,y=cached.child.y}
                    end
                    return point
                end
            end
            picked=chartAt(intermediate)
        elseif continentOnly then
            branch=id -- direct zone answer must agree with the default branch
        end
        if not picked or picked.mapType~=zone then return point end
        local childID=picked.mapID
        if leafHint and childID~=leafHint then return point end
        -- A world chart can return a precise continent from the default inverse
        -- while hit-testing already identifies its zone. Preserve only the
        -- previously verified child when all of that evidence still agrees.
        local agreeingContinent=continentOnly and branch==id and exactPoint(id,projected)
        local leafOK
        leafOK,id,projected=pcall(maps.GetMapPosFromWorldPos,w,pos,childID)
        -- Only a matching native zone ID plus exact, unchanged proof can
        -- bridge a briefly incomplete scoped read. Refuse mismatches/errors.
        local missingLeafPosition=leafOK and clean(id) and loadingProjection(projected)
            and (finite(id) and id==childID or id==nil and projected==nil)
        -- The unscoped inverse may be entirely empty although native hit-testing
        -- still independently identifies the same cached zone. This is retention
        -- only; never grant a new pin location or renew the proof window.
        if (leafHint==childID or inverseOK and missingDefault or agreeingContinent) and missingLeafPosition
            and same and cached.child.map==childID
            and preserveExactChild(branch) then
            if arrival then return end
            return {map=cached.child.map,x=cached.child.x,y=cached.child.y}
        end
        if not arrival and inverseOK and missingLeafPosition and not exactPoint(childID,projected)
            and (source=="native" or source=="openmap") and verifiedOutdoors()
            and (missingDefault or leafHint==childID or agreeingContinent or overViewOnly)
            and below(childID,point.map) and (not branch or below(childID,branch))
            and not travelSuspension() then
            local useStock=source=="native" and (w==0 and point.map==1415 or w==1 and point.map==1414)
                and not branch and (missingDefault or leafHint==childID)
            local child,reason=safe(AT.ProjectExactColdWalkChart,w,pos,childID,useStock and stockAxis or coldAxis,nil,useStock)
            if not child and useStock and reason=="stock_axis_blank" then
                -- Validate a genuine stock position, not an estimated
                -- replacement and not a partial/cached chart projection.
                local owner,character,settings,side=nativeRoutingOwner,AT.char,AT.db,safe(UnitFactionGroup,"player")
                local stock,best,reader,index=maps.GetUserWaypointPositionForMap,maps.GetBestMapForUnit,
                    maps.GetUserWaypoint,maps.GetMapInfoAtPosition
                local inverse,forward,meta,pose=maps.GetMapPosFromWorldPos,maps.GetWorldPosFromMapPos,
                    maps.GetMapInfo,maps.GetPlayerMapPosition
                local city,has,body=maps.IsCityMap,maps.HasUserWaypoint,UnitPosition
                local from=safe(best,"player")
                local function typed(row,key,t,parent)
                    if not clean(row) or type(row)~="table" then return false end
                    local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
                    return finite(a) and a==key and finite(b) and b==t and finite(c) and c==parent
                end
                local function off(fn,...)
                    local v=safe(fn,...)
                    return clean(v) and v==false
                end
                local function exactOwner()
                    if not rawequal(C_Map,maps) or not rawequal(character,AT.char) or not rawequal(settings,AT.db)
                        or not settings or settings.enabled==false or settings.showQuestRoute==false
                        or not rawequal(nativeRoutingOwner,owner) or not rawequal(stock,maps.GetUserWaypointPositionForMap)
                        or not rawequal(best,maps.GetBestMapForUnit) or not rawequal(reader,maps.GetUserWaypoint)
                        or not rawequal(index,maps.GetMapInfoAtPosition) or not rawequal(inverse,maps.GetMapPosFromWorldPos)
                        or not rawequal(forward,maps.GetWorldPosFromMapPos) or not rawequal(meta,maps.GetMapInfo)
                        or not rawequal(pose,maps.GetPlayerMapPosition) or not rawequal(city,maps.IsCityMap)
                        or not rawequal(has,maps.HasUserWaypoint) or not rawequal(body,UnitPosition)
                        or safe(best,"player")~=from or safe(UnitFactionGroup,"player")~=side or not verifiedOutdoors()
                        or not off(IsSwimming) or not off(IsFlying) or not off(UnitInVehicle,"player")
                        or not off(UnitOnTaxi,"player") or not off(UnitIsDeadOrGhost,"player")
                        or not off(InCombatLockdown) or not off(IsFalling) or safe(has)~=true then return false end
                    local n,kind=safe(AT.GetWalkingNavigationID)
                    if not finite(n) or n~=-1 or not clean(kind) or kind~="waypoint" then return false end
                    local raw=rawNativeWaypoint()
                    return goodPlace(raw) and raw.map==point.map and raw.x==point.x and raw.y==point.y
                        and rawequal(nativeRoutingOwner,owner) and safe(AT.IsActiveTownServiceWaypoint,raw)~=true
                end
                if owner and finite(from) and clean(side) and (side=="Alliance" or side=="Horde") and exactOwner()
                    and typed(safe(meta,point.map),point.map,continent,947)
                    and typed(picked,childID,zone,point.map) and typed(safe(meta,childID),childID,zone,point.map)
                    and typed(safe(meta,from),from,zone,point.map) and off(city,childID) and off(city,from) then
                    local sample=safe(pose,from,"player")
                    local u,v
                    if clean(sample) and sample then u,v=safe(function()return sample:GetXY()end) end
                    local origin={map=from,x=u,y=v}
                    local pw,a,b
                    if goodPlace(origin) and (u~=0 or v~=0) then pw,a,b=world(origin) end
                    local X,Y,Z,W=safe(body,"player")
                    if pw==w and finite(a) and finite(b) and finite(X) and finite(Y) and finite(Z)
                        and finite(W) and W==w and (a-X)^2+(b-Y)^2<=.10^2
                        and safe(AT.IsRecoveredWaypointOriginGround,origin,w,X,Y,Z)==true then
                        local sourceVector=safe(CreateVector2D,X,Y)
                        local sourceMap,sourcePosition=safe(inverse,w,sourceVector,from)
                        local A,B
                        if finite(sourceMap) and sourceMap==from and clean(sourcePosition) and sourcePosition then
                            A,B=safe(function()return sourcePosition:GetXY()end)
                        end
                        local p=goodPlace({map=from,x=A,y=B}) and math.abs(u-A)<=1e-7 and math.abs(v-B)<=1e-7
                            and exactPoint(childID,safe(stock,childID))
                        if p and safe(AT.IsBundledRawStockWaypointCell,p,w,x,y)==true then
                            local valid,id,raw=pcall(inverse,w,pos,childID)
                            local q,r,h,area=safe(body,"player")
                            if valid and clean(id) and (id==nil and raw==nil or finite(id) and id==childID and loadingProjection(raw))
                                and finite(q) and finite(r) and finite(h) and finite(area) and area==w
                                and (q-X)^2+(r-Y)^2<=.03^2 and math.abs(h-Z)<=.20
                                and typed(safe(index,point.map,point.x,point.y),childID,zone,point.map)
                                and typed(safe(meta,point.map),point.map,continent,947)
                                and typed(safe(meta,from),from,zone,point.map) and typed(safe(meta,childID),childID,zone,point.map)
                                and off(city,from) and off(city,childID) and exactOwner() then child=p end
                        end
                    end
                end
            end
            if child and safe(AT.IsBundledColdOutdoorPin,child,w)==true then
                -- This is per-read route proof only. Do not put it in the
                -- last-good native inverse cache or authorize arrival from it.
                forwardPinProof[child]=true
                return child
            end
        end
        if not leafOK or not finite(id) or id~=childID then return point end
        pickedAtPosition=true
    end
    -- Require exact ancestry, both through the validated intermediate
    -- continent when present and back to the original overview.
    local leaf=finite(id) and info(id)
    local under,ancestry
    if leaf then under,ancestry=below(id,point.map) end
    if not leaf or not finite(leaf.mapType) or leaf.mapType~=zone or not under
        or branch and (not below(branch,point.map) or not below(id,branch)) then return point end
    local child=exactPoint(id,projected)
    if not child then return point end
    if not arrival and finite(now) then
        lastRoutingPin={maps=maps,at=now,map=point.map,x=point.x,y=point.y,
            child=child,rawType=raw.mapType,world=w,positionZone=pickedAtPosition,source=source,character=AT.char,ancestry=ancestry,
            inverse=maps.GetMapPosFromWorldPos,hit=maps.GetMapInfoAtPosition,forward=maps.GetWorldPosFromMapPos,
            info=maps.GetMapInfo,get=maps.GetUserWaypoint,nativeOwner=source=="native" and nativeRoutingOwner or nil,
            openOwner=source=="openmap" and openMapOwner or nil,openReader=source=="openmap" and openMapReader or nil,
            openAPI=source=="openmap" and openMapAPISeen or nil,openAddon=source=="openmap" and openMapAddonSeen or nil,
            openResolver=source=="openmap" and openMapResolverSeen or nil,
            openNativeHas=source=="openmap" and maps.HasUserWaypoint or nil,
            openSettings=source=="openmap" and AT.db or nil,
            openBest=source=="openmap" and maps.GetBestMapForUnit or nil,
            openPose=source=="openmap" and maps.GetPlayerMapPosition or nil,
            openBody=source=="openmap" and UnitPosition or nil,
            openBuild=source=="openmap" and select(2,safe(GetBuildInfo)) or nil}
        return {map=child.map,x=child.x,y=child.y}
    end
    return child
end

function AT.GetSelectedUserWaypoint(zeppelinArrival,paintPoint)
    if not (clean(paintPoint) and type(paintPoint)=="table" and goodPlace(paintPoint)) then paintPoint=nil end
    local pin,chart,present,held=nativeForRouting(nil,paintPoint)
    if held then return end
    -- Placement owns priority even while its coordinates cannot be read.
    -- Do not substitute an older service or OpenMap target for a new pin.
    if present then
        openMapWalkOwner=nil
        if pin then
            if zeppelinArrival and pin.map==1454 then
                local types=Enum and Enum.UIMapType
                local info=safe(C_Map and C_Map.GetMapInfo,pin.map)
                if clean(info) and type(info)=="table" and rawget(info,"mapType")== (types and types.City or 2) then
                    return pin,nil,pin.map
                end
            end
            local resolved,gapTarget=routingPin(pin,"native")
            return resolved,nil,pin.map,gapTarget,pin
        end
        local projection,needsOutdoorResolution,rawChart,harborCity=projectedNativeWaypoint(chart,zeppelinArrival)
        if projection then
            if harborCity then return projection,nil,rawChart end
            -- This scoped projection still belongs to the native pin.
            local pathPoint=routingPin(projection,"native")
            -- Overview and micro fallbacks are eligible only after exact
            -- conversion to a usable outdoor zone at the same position.
            if not needsOutdoorResolution or pathPoint.map~=projection.map then return pathPoint,nil,rawChart end
            return
        end
        local town=safe(AT.GetConfirmedTownServiceNativeWaypoint)
        if goodPlace(town) and (town.x~=0 or town.y~=0) and (not chart or town.map==chart) then return town,nil,chart end
        return
    end
    local own,_,owns=openMapWaypoint()
    if owns then
        local resolved,gapTarget=routingPin(own,"openmap")
        return resolved,own and openMapWalkOwner or nil,nil,gapTarget,own
    end
    return townWaypoint()
end

function AT.HasNavigationWaypoint(captureNearbyOpenMap)
    if nativePriority() then return true end
    local point,owner,owns=openMapWaypoint()
    if owns~=true then return townWaypoint()~=nil or safe(AT.GetLevelGuideRoutePoint)~=nil end
    if captureNearbyOpenMap~=true then return true end
    local api=OpenMapAPI
    local version=clean(api) and api and api.version
    if not point or not owner or not finite(version) or (version~=5 and version~=7)
        or not rawequal(api,openMapAPISeen) then return true,nil,true end
    point.kind,point.owner="openmap",owner
    point.api,point.version,point.addon,point.resolver=api,version,openMapAddonSeen,openMapResolverSeen
    point.reader,point.clear=owner.WaypointPoint,owner.ClearPin
    point.maps,point.character=C_Map,AT.char
    return true,point,true
end

function AT.HasPriorityWaypoint(ignoreNative)
    return (ignoreNative~=true and nativePriority()) or openMapPresent() or townWaypoint()~=nil
end

-- On-demand only: distinguish active pins from saved markers, without
-- printing coordinates or taking ownership of any pin.
function AT.GetWaypointInputStatus(diagnostic)
    local pin,chart,present,_,_,shared=nativeForRouting()
    if shared then return "shared with Shortest Path Forever",chart end
    if present then
        local raw=type(diagnostic)=="table" and diagnostic.raw
        local verified=pin and raw and diagnostic.build=="71427"
            and rawequal(diagnostic.owner,nativeRoutingOwner) and diagnostic.epoch==nativePinPlacementRevision
            and pin.map==raw.map and pin.x==raw.x and pin.y==raw.y
        return pin and "Blizzard" or "Blizzard (position loading)",pin and pin.map or chart,verified
    end
    local own,_,owns=openMapWaypoint()
    if owns then return own and "OpenMap" or "OpenMap (position loading)",own and own.map end
    local town=townWaypoint()
    if town then return "Nearby Services",town.map end
    return "no active waypoint"
end

do
local questAtLoad=AT.GetQuestNavigationID
local fullNavigation
local function walkingNavigation(idle)
    local pin,_,present,held,_,shared=nativeForRouting()
    if shared then return nil,"shared waypoint" end
    local source=AT.GetQuestNavigationID or AT.GetFocusedQuestID
    if present then
        if held then return WAYPOINT_ID,"waypoint" end
        local guide=safe(AT.IsLevelGuideNativeWaypoint,pin)
        if guide then
            local id=safe(AT.GetLevelGuideRoutePoint)
            if finite(id) and id>0 then return id,"guide" end
        end
        return WAYPOINT_ID,"waypoint"
    end
    if openMapPresent() or townWaypoint() then return WAYPOINT_ID,"waypoint" end
    if source then
        if idle then
            local character,order=safe(AT.GetIdleWalkingOrder)
            if character and safe(AT.IsClosedIdleRouteLookupCurrent,idle,character,order)==true
                and rawequal(source,questAtLoad) then return end
        end
        local id,kind=source()
        local failed=AT.IsConfirmedFailedSelectedQuestRoute
        if clean(kind) and kind=="selected" and rawequal(source,questAtLoad)
            and failed and failed(id,kind) then return end
        return id,kind
    end
end

fullNavigation=function() return walkingNavigation() end
AT.GetWalkingNavigationID=fullNavigation

function AT.GetIdleWalkingOrder()
    if type(questAtLoad)~="function" or not rawequal(AT.GetQuestNavigationID,questAtLoad)
        or not rawequal(AT.GetWalkingNavigationID,fullNavigation) then return end
    local character=AT.char
    if not clean(character) or type(character)~="table" or getmetatable(character)~=nil then return end
    local order=rawget(character,"trackingOrder")
    -- Quest resolution still owns normalization, and any saved order.
    if clean(order) and type(order)=="table" and getmetatable(order)==nil and next(order)==nil then
        return character,order
    end
end

function AT.ReadIdleWalkingNavigationID(idle)
    if not rawequal(AT.GetWalkingNavigationID,fullNavigation) then
        return safe(AT.GetWalkingNavigationID or AT.GetQuestNavigationID)
    end
    return walkingNavigation(idle)
end
end

-- Capture the positively identified owner and location displayed by the
-- world-map clear button. It must not act on a later, undisplayed pin.
local function worldClearTarget(native,hasNative)
    if hasNative then
        if not native then return {kind="native-unreadable"} end
        -- A fresh placement at the same coordinates is not this action.
        return {kind="native",map=native.map,x=native.x,y=native.y,revision=nativePinPlacementRevision}
    end
    local p,owner,owns=openMapWaypoint()
    if p then return {kind="openmap",map=p.map,x=p.x,y=p.y,owner=owner} end
    if owns then return end
    p=townWaypoint()
    if p then return {kind="town",map=p.map,x=p.x,y=p.y,owner=p} end
    local ok,id,map,x,y=pcall(AT.GetLevelGuideRoutePoint)
    if ok and finite(id) and goodPlace({map=map,x=x,y=y}) then
        return {kind="guide",map=map,x=x,y=y,id=id}
    end
end

function AT.GetWorldWaypointClearTarget()
    local native,_,present,held=nativeForRouting()
    if not held then return worldClearTarget(native,present) end
end

local function sameClearTarget(a,b)
    return a and b and a.kind~="native-unreadable" and a.kind==b.kind and a.map==b.map and a.x==b.x and a.y==b.y
        and a.id==b.id and rawequal(a.owner,b.owner)
        and (a.kind~="native" or a.revision==b.revision)
end

-- Read-only waypoint witness for layered consumers. A native placement
-- event increments this epoch even for a replacement at the same XY. The
-- existing OpenMap and Nearby Services owner objects remain authoritative.
function AT.CaptureNavigationWaypointOwner()
    local read,clearTarget=AT.GetSelectedUserWaypoint,AT.GetWorldWaypointClearTarget
    local point,op=safe(read)
    local target=safe(clearTarget)
    if not (goodPlace(point) and type(target)=="table" and
        (target.kind=="native" or target.kind=="openmap" or target.kind=="town")) then return end
    local db,character,maps=AT.db,AT.char,C_Map
    local epoch,native,open,town=nativePinPlacementRevision,nativeRoutingOwner,openMapWalkOwner,
        target.kind=="town" and target.owner or nil
    local api,addon,reader=OpenMapAPI,OpenMap,openMapReader
    local identity=target.kind=="native" and native or target.kind=="openmap" and open or town
    if not identity or target.kind=="openmap" and op~=open then return end
    local goal={map=point.map,x=point.x,y=point.y,destinationEvidence=
        target.kind=="native" and "native-pin" or target.kind=="openmap" and "openmap-pin" or "service-pin"}
    local function current()
        if not (db==AT.db and character==AT.char and maps==C_Map and db and db.enabled~=false
            and db.showQuestRoute~=false and read==AT.GetSelectedUserWaypoint and clearTarget==AT.GetWorldWaypointClearTarget
            and epoch==nativePinPlacementRevision and api==OpenMapAPI and addon==OpenMap) then return false end
        local now,scope=safe(read)
        local currentTarget=safe(clearTarget)
        return goodPlace(now) and now.map==goal.map and now.x==goal.x and now.y==goal.y
            and sameClearTarget(target,currentTarget) and native==nativeRoutingOwner
            and open==openMapWalkOwner and reader==openMapReader
            and (target.kind~="openmap" or scope==open)
            and epoch==nativePinPlacementRevision
    end
    if current() then return goal,current,identity end
end

-- A directly numbered Stock zone on the other world is a separate
-- destination only while the local Journey is standing on verified ground.
-- This receipt lives inside a single world-map Clear click, never a route tick.
local function remoteStockJourneyScene(maps,map,native)
    local info,pose,forward,body=maps.GetMapInfo,maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos,UnitPosition
    local best,back,make=maps.GetBestMapForUnit,maps.GetMapPosFromWorldPos,CreateVector2D
    local ground,cold=AT.IsRecoveredWaypointOriginGround,AT.IsBundledColdOutdoorPin
    local get,has,drop=maps.GetUserWaypoint,maps.HasUserWaypoint,maps.ClearUserWaypoint
    local stock,rev,frame=nativeRoutingOwner,nativePinPlacementRevision,WorldMapFrame
    local buildReader,sideReader=GetBuildInfo,UnitFactionGroup
    local _,build=safe(buildReader)
    local side=safe(sideReader,"player")
    if not (stock and rawequal(stock.maps,maps) and rawequal(stock.owner,AT.char)
        and rawequal(stock.get,get) and rawequal(stock.has,has)
        and type(get)=="function" and type(has)=="function" and type(drop)=="function"
        and frame and safe(frame.IsVisible,frame)==true and safe(frame.GetMapID,frame)==native.map
        and clean(build) and (build=="71139" or build=="71309" or build=="71346")
        and clean(side) and (side=="Horde" or side=="Alliance")) then return end
    local types=Enum and Enum.UIMapType
    local zone,continent=types and types.Zone or 3,types and types.Continent or 2
    local function metadata(id,kind)
        local m=safe(info,id)
        local i,t,p
        if clean(m) and type(m)=="table" then
            i,t,p=rawget(m,"mapID"),rawget(m,"mapType"),rawget(m,"parentMapID")
        end
        if finite(i) and i==id and finite(t) and t==kind and finite(p) then return p end
    end
    local root,other=metadata(map,zone),metadata(native.map,zone)
    if not (root==1414 and other==1415 or root==1415 and other==1414) then return end
    local world,remote=root==1415 and 0 or 1,other==1415 and 0 or 1
    local function off(reader,...)
        local v=safe(reader,...)
        return clean(v) and v==false
    end
    local function current(after,expectedBody)
        if not (rawequal(C_Map,maps) and rawequal(frame,WorldMapFrame)
            and rawequal(body,UnitPosition) and rawequal(make,CreateVector2D)
            and rawequal(maps.GetMapInfo,info) and rawequal(maps.GetBestMapForUnit,best)
            and rawequal(maps.GetPlayerMapPosition,pose) and rawequal(maps.GetWorldPosFromMapPos,forward)
            and rawequal(maps.GetMapPosFromWorldPos,back) and rawequal(maps.GetUserWaypoint,get)
            and rawequal(maps.HasUserWaypoint,has) and rawequal(maps.ClearUserWaypoint,drop)
            and rawequal(ground,AT.IsRecoveredWaypointOriginGround) and rawequal(cold,AT.IsBundledColdOutdoorPin)
            and rawequal(buildReader,GetBuildInfo) and rawequal(sideReader,UnitFactionGroup)
            and rawequal(stock.owner,AT.char)
            and (not after and rev==nativePinPlacementRevision and rawequal(stock,nativeRoutingOwner)
                or after and nativeRoutingOwner==nil
                    and (rev==nativePinPlacementRevision or rev+1==nativePinPlacementRevision))) then return end
        local _,version=safe(buildReader)
        local faction,chart,view=safe(sideReader,"player"),safe(best,"player"),safe(frame.GetMapID,frame)
        if not (clean(version) and version==build and clean(faction) and faction==side
            and safe(frame.IsVisible,frame)==true and finite(view) and view==native.map
            and verifiedOutdoors() and off(InCombatLockdown) and off(UnitOnTaxi,"player")
            and off(IsSwimming) and off(IsFlying) and off(IsFalling)
            and off(UnitIsDeadOrGhost,"player") and off(UnitInVehicle,"player")
            and finite(chart) and chart==map and metadata(map,zone)==root and metadata(native.map,zone)==other
            and metadata(root,continent)==947 and metadata(other,continent)==947) then return end
        local px,py,pz,area=safe(body,"player")
        if not (finite(px) and finite(py) and finite(pz) and finite(area) and area==world
            and (not expectedBody or (px-expectedBody.x)^2+(py-expectedBody.y)^2<=.10^2
                and math.abs(pz-expectedBody.z)<=.10)) then return end
        local p=safe(pose,map,"player")
        local u,v
        if clean(p) and p then u,v=safe(function()return p:GetXY()end) end
        local origin={map=map,x=u,y=v}
        if not goodPlace(origin) or u==0 and v==0 then return end
        local w,o=safe(forward,map,p)
        local x,y
        if clean(o) and o then x,y=safe(function()return o:GetXY()end) end
        if not (finite(w) and w==world and finite(x) and finite(y)
            and (x-px)^2+(y-py)^2<=.10^2 and isExactWorldOrigin(maps,world,o,map,u,v)
            and safe(ground,origin,world,px,py,pz)==true) then return end
        if not after then
            local dst,point=safe(forward,native.map,safe(make,native.x,native.y))
            if not (finite(dst) and dst==remote and clean(point) and point
                and isExactWorldOrigin(maps,remote,point,native.map,native.x,native.y)
                and safe(cold,native,remote)==true) then return end
        end
        return {x=px,y=py,z=pz}
    end
    local initial=current(false)
    if initial then return function()return current(true,initial)~=nil end end
end

local function separateJourneyBehindStockPin(native)
    local char,db,maps=AT.char,AT.db,C_Map
    local current=maps and maps.GetBestMapForUnit
    local capture=AT.CaptureLevelGuideJourneyWalk
    local function stockOnly()
        return clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
            and clean(MapWiseAPI) and MapWiseAPI==nil
    end
    if not (db and db.enabled~=false and db.showQuestRoute~=false
        and clean(char) and type(char)=="table" and rawget(char,"townServicePin")==nil
        and type(current)=="function" and type(capture)=="function" and stockOnly()) then return end
    local id,map,x,y=safe(AT.GetLevelGuideRoutePoint)
    local guide={map=map,x=x,y=y}
    local function currentScene()
        local chart,combat=safe(current,"player"),safe(InCombatLockdown)
        return finite(chart) and chart==map and verifiedOutdoors() and clean(combat) and combat==false
    end
    if not (finite(id) and id>0 and goodPlace(guide)) then return end
    local remote,recheck
    if map==native.map then
        if not ((math.abs(x-native.x)>=.0001 or math.abs(y-native.y)>=.0001) and currentScene()) then return end
    else
        local epoch,owner,get,has,drop=nativePinPlacementRevision,nativeRoutingOwner,
            maps.GetUserWaypoint,maps.HasUserWaypoint,maps.ClearUserWaypoint
        local function sameButtonOwner()
            return nativePinPlacementRevision==epoch and rawequal(nativeRoutingOwner,owner)
                and rawequal(C_Map,maps) and rawequal(AT.char,char)
                and rawequal(maps.GetUserWaypoint,get) and rawequal(maps.HasUserWaypoint,has)
                and rawequal(maps.ClearUserWaypoint,drop)
        end
        remote=safe(remoteStockJourneyScene,maps,map,native)
        if not remote then return end
        recheck=function()
            if not sameButtonOwner() then return false end
            -- Click-only recheck: a pin can change before its native event
            -- arrives while external map readers certify the old context.
            local raw=rawNativeWaypoint()
            return raw and raw.map==native.map and raw.x==native.x and raw.y==native.y and sameButtonOwner()
        end
    end
    local town=safe(AT.IsActiveTownServiceWaypoint,native)
    if not clean(town) or town~=false then return end
    local witness=safe(capture,id,guide)
    if not clean(witness) or type(witness)~="function" then return end
    return function()
        if not (rawequal(char,AT.char) and rawequal(db,AT.db) and db.enabled~=false and db.showQuestRoute~=false
            and rawequal(maps,C_Map) and rawequal(current,maps.GetBestMapForUnit) and stockOnly()
            and rawequal(capture,AT.CaptureLevelGuideJourneyWalk)
            and (remote and remote() or not remote and currentScene())) then return end
        local valid=safe(witness)
        return clean(valid) and valid==true
    end,recheck
end

local function canClearOpenMapPin(owner)
    local api,addon=OpenMapAPI,OpenMap
    if not (clean(api) and type(api)=="table" and finite(api.version) and api.version==7) then
        return not nativePriority()
    end
    -- This provider's ClearPin can clear the Blizzard pin as well as its
    -- own. In particular, an unreadable native marker must not be removed.
    local resolver,reader,clear,character=openMapResolverSeen,openMapReader,owner.ClearPin,AT.char
    local _,_,_,_,empty=nativeForRouting(true)
    return empty==true and rawequal(api,OpenMapAPI) and rawequal(api,openMapAPISeen)
        and finite(api.version) and api.version==7
        and rawequal(character,AT.char) and rawequal(character,openMapCharacter)
        and rawequal(addon,OpenMap) and rawequal(addon,openMapAddonSeen)
        and rawequal(owner,openMapOwner) and rawequal(resolver,openMapResolverSeen)
        and rawequal(resolver,addon.GetModule)
        and rawequal(reader,openMapReader) and rawequal(reader,owner.WaypointPoint)
        and rawequal(clear,owner.ClearPin)
end

local clearing,arrivalPin,arrivalAt
function AT.ResetNativeWaypointArrival()
    arrivalPin,arrivalAt=nil,nil
end

local function currentNearbyOpenMapClear(p)
    return p and p.kind=="openmap" and clean(OpenMapAPI) and rawequal(p.api,OpenMapAPI)
        and finite(p.api.version) and p.api.version==p.version
        and clean(OpenMap) and rawequal(p.addon,OpenMap) and rawequal(p.resolver,OpenMap.GetModule)
        and rawequal(p.maps,C_Map) and rawequal(p.character,AT.char)
        and type(p.reader)=="function" and rawequal(p.reader,p.owner.WaypointPoint)
        and type(p.clear)=="function" and rawequal(p.clear,p.owner.ClearPin)
end

function AT.ClearNavigationWaypoint(expectedNative,allowOpenMap,displayedTarget,nearbyOpenMap)
    local nearby=nearbyOpenMap==true
    if clearing or nearby and (expectedNative or allowOpenMap~=true
        or not currentNearbyOpenMapClear(displayedTarget)) then return false end
    local native,_,hasNative,held,empty=nativeForRouting(nearby)
    if held or nearby and (hasNative or empty~=true) then return false end
    if expectedNative and (not native or native.map~=expectedNative.map
        or native.x~=expectedNative.x or native.y~=expectedNative.y) then return false end
    if displayedTarget and not sameClearTarget(displayedTarget,worldClearTarget(native,hasNative)) then return false end
    clearing=true
    local keepGuide
    if hasNative then
        -- Clear the displayed, different stock pin. An independently
        -- tracked local Journey pickup was only paused by that pin.
        local journey,recheck
        if allowOpenMap==true and not expectedNative and displayedTarget and displayedTarget.kind=="native" and native then
            journey,recheck=separateJourneyBehindStockPin(native)
        end
        if recheck and safe(recheck)~=true
            or sharedPin.check(native,true)
            or displayedTarget and displayedTarget.kind=="native" and displayedTarget.revision~=nativePinPlacementRevision then
            clearing=nil
            return false
        end
        safe(C_Map and C_Map.ClearUserWaypoint)
        local present,empty
        if journey then
            local _,_,placed,_,provedEmpty=nativeForRouting(true)
            present,empty=placed,provedEmpty
        else present=nativePriority() end
        if present then
            clearing=nil
            return false
        end
        if empty==true then keepGuide=safe(journey)==true end
    elseif allowOpenMap==true and not expectedNative then
        -- A native clear must not recurse into an OpenMap pin that becomes
        -- visible after Blizzard removes its own waypoint.
        local own,owner,owns=openMapWaypoint()
        if not own and (owns or displayedTarget and displayedTarget.kind=="openmap") then
            clearing=nil
            return false
        end
        if own then
            local current,mod=openMapWaypoint()
            if not current or not rawequal(mod,owner)
                or displayedTarget and not sameClearTarget(displayedTarget,
                    {kind="openmap",map=current.map,x=current.x,y=current.y,owner=mod})
                or current.map~=own.map or current.x~=own.x or current.y~=own.y
                or not canClearOpenMapPin(owner) or type(owner.ClearPin)~="function"
                or nearby and not currentNearbyOpenMapClear(displayedTarget) then
                clearing=nil
                return false
            end
            local ok,result=pcall(owner.ClearPin)
            local readable,mapID,x,y,localPin=pcall(owner.WaypointPoint)
            if not ok or not clean(result) or result==false or not readable
                or not clean(mapID) or not clean(x) or not clean(y) or not clean(localPin)
                or mapID~=nil or x~=nil or y~=nil or localPin~=nil
                or nativePriority() or openMapWaypoint() then
                clearing=nil
                return false
            end
        end
    end
    if not nearby then
        safe(AT.UntrackTownService,true)
        if not keepGuide then safe(AT.UntrackLevelGuideWaypoint) end
        arrivalPin,arrivalAt=nil,nil
    end
    clearing=nil
    safe(AT.RefreshQuests)
    safe(AT.RefreshQuestRoute)
    return true
end

local function verifiedArrivalChart(maps,id)
    local reader=maps and maps.GetMapInfo
    local info=safe(reader,id)
    if not clean(info) or type(info)~="table" then return false end
    local actual,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
    local types=Enum and Enum.UIMapType
    -- A raw map overview is enough to keep a pin visible, not to prove
    -- the floor beneath it. An overview pin must freshly resolve to its
    -- exact underlying zone before the native watcher can auto-clear it.
    -- Require a positively identified zone, not just a type outside
    -- today's denylist. An orphan or new chart type may expose valid XY.
    -- A partially loaded or contradictory zone row is not a receipt
    -- for this exact chart. Zephras has an independently known root;
    -- an unrelated parent cannot select its source mask or permit XY
    -- fallback to clear a vertically ambiguous native pin.
    if not finite(actual) or actual~=id or not finite(kind)
        or kind~=(types and types.Zone or 3) or not finite(parent)
        or parent<=0 or parent%1~=0 or parent==id
        or id==2521 and parent~=947 or C_Map~=maps
        or not rawequal(reader,maps.GetMapInfo) then return false end
    return true,parent
end

-- Exact player-chart reconstruction for a simultaneous native player
-- map vector and scoped inverse loading gap. It does not prove a vehicle
-- arrival, change walking geometry, or grant waypoint-clear authority.
local coldPlayerAxis={}
-- A blank overview inverse is not a contradiction. After transfers the
-- independent stock overview player sample can already agree with the
-- live body before either inverse or the direct Zone vector populates.
-- This is renderer-only evidence for a current raw native waypoint.
local function overviewStockWalkWitness(maps,map,continent,world,point,wx,wy,wz)
    local owner,character,db=nativeRoutingOwner,AT.char,AT.db
    local get,has,best,position,meta,inverse,forward,hit,city,body=
        maps.GetUserWaypoint,maps.HasUserWaypoint,maps.GetBestMapForUnit,maps.GetPlayerMapPosition,
        maps.GetMapInfo,maps.GetMapPosFromWorldPos,maps.GetWorldPosFromMapPos,
        maps.GetMapInfoAtPosition,maps.IsCityMap,UnitPosition
    local faction=safe(UnitFactionGroup,"player")
    local _,build=safe(GetBuildInfo)
    local epoch=clean(build) and tostring(build)
    if not db or not clean(faction)
        or faction~="Alliance" and faction~="Horde"
        or epoch~="71139" and epoch~="71309" and epoch~="71346" then return end
    local pin=rawNativeWaypoint()
    local openPoint,openModule,openToken
    local function stockPinAbsent()
        if not rawequal(C_Map,maps) or not rawequal(maps.GetUserWaypoint,get)
            or not rawequal(maps.HasUserWaypoint,has) or nativeRoutingOwner~=nil
            or not clean(get) or not clean(has) or type(get)~="function" or type(has)~="function" then return false end
        local checked,placed=pcall(has)
        if not checked or not clean(placed) or placed~=false then return false end
        local readable,raw=pcall(get)
        return readable and clean(raw) and raw==nil and rawequal(C_Map,maps)
            and rawequal(maps.GetUserWaypoint,get) and rawequal(maps.HasUserWaypoint,has) and nativeRoutingOwner==nil
    end
    if not owner then
        -- Route origin can be corroborated independently of the placement
        -- provider. Strictly local active OpenMap manual pins only; a native
        -- placement or uncertain native read must never fall through.
        if pin or not stockPinAbsent() then return end
        openPoint,openModule=openMapWaypoint()
        if not goodPlace(openPoint) or not openModule then return end
        openToken=openMapWalkOwner
        if not openToken or not stockPinAbsent() then return end
        pin=openPoint
    end
    if not goodPlace(pin) or safe(AT.IsActiveTownServiceWaypoint,pin)==true then return end
    local function off(fn,...)
        local value=safe(fn,...)
        return clean(value) and value==false
    end
    local types=Enum and Enum.UIMapType
    local zone,root=types and types.Zone or 3,types and types.Continent or 2
    local function typed(id,kind,parent)
        local row=safe(meta,id)
        if not clean(row) or type(row)~="table" then return false end
        local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
        return finite(a) and a==id and finite(b) and b==kind and finite(c) and c==parent
    end
    local function openOwns()
        if not openToken or not rawequal(openMapWalkOwner,openToken)
            or not rawequal(character,AT.char) or not rawequal(db,AT.db)
            or not stockPinAbsent() then return false end
        local point,mod=openMapWaypoint()
        return goodPlace(point) and rawequal(mod,openModule) and rawequal(openToken,openMapWalkOwner)
            and point.map==pin.map and point.x==pin.x and point.y==pin.y
            and safe(AT.IsActiveTownServiceWaypoint,point)~=true
            and rawequal(character,AT.char) and rawequal(db,AT.db) and stockPinAbsent()
    end
    local function owns()
        if not rawequal(C_Map,maps) or not rawequal(owner,nativeRoutingOwner)
            or not rawequal(character,AT.char) or not rawequal(db,AT.db)
            or db.enabled==false or db.showQuestRoute==false
            or not rawequal(get,maps.GetUserWaypoint) or not rawequal(has,maps.HasUserWaypoint)
            or not rawequal(best,maps.GetBestMapForUnit) or not rawequal(position,maps.GetPlayerMapPosition)
            or not rawequal(meta,maps.GetMapInfo) or not rawequal(inverse,maps.GetMapPosFromWorldPos)
            or not rawequal(forward,maps.GetWorldPosFromMapPos) or not rawequal(hit,maps.GetMapInfoAtPosition)
            or not rawequal(city,maps.IsCityMap) or not rawequal(body,UnitPosition) then return false end
        local current,side=safe(best,"player"),safe(UnitFactionGroup,"player")
        local _,currentBuild=safe(GetBuildInfo)
        if not finite(current) or current~=map or not clean(side) or side~=faction
            or not clean(currentBuild) or tostring(currentBuild)~=epoch or not verifiedOutdoors()
            or not typed(map,zone,continent) or not typed(continent,root,947) or not off(city,map)
            or not off(IsSwimming) or not off(IsFlying) or not off(UnitOnTaxi,"player")
            or not off(UnitInVehicle,"player") or not off(IsFalling) or not off(UnitIsDeadOrGhost,"player")
            or not off(InCombatLockdown) then return false end
        if openToken then return typed(pin.map,zone,continent) and off(city,pin.map) and openOwns() end
        local observed=safe(has)
        if not clean(observed) or observed~=true then return false end
        local id,kind=safe(AT.GetWalkingNavigationID)
        if not finite(id) or id~=WAYPOINT_ID or not clean(kind) or kind~="waypoint" then return false end
        local raw=rawNativeWaypoint()
        return goodPlace(raw) and raw.map==pin.map and raw.x==pin.x and raw.y==pin.y
            and rawequal(owner,nativeRoutingOwner) and safe(AT.IsActiveTownServiceWaypoint,raw)~=true
    end
    if not owns() then return end
    local ok,v=pcall(position,continent,"player")
    if not ok or not clean(v) or not v then return end
    local function currentBody()
        local x,y,z,w=safe(body,"player")
        return finite(x) and finite(y) and finite(z) and finite(w) and w==world
            and (x-wx)^2+(y-wy)^2<=.03^2 and math.abs(z-wz)<=.20
    end
    if not currentBody() then return end
    local function xy(vector)
        if clean(vector) and vector then return safe(vector.GetXY,vector) end
    end
    local u,vcoord=xy(v)
    if not goodPlace({map=continent,x=u,y=vcoord}) or u==0 and vcoord==0 then return end
    local function blankVector(v)
        if not clean(v) then return false end
        if v==nil then return true end
        local a,b=xy(v)
        return finite(a) and finite(b) and a==0 and b==0
    end
    return v,function()
        -- A new positive/contradictory native zone or overview inverse
        -- gets the next normal solve; do not supersede it with this read.
        local ok,near=pcall(position,map,"player")
        if not ok or not blankVector(near) then return false end
        local readable,id,back=pcall(inverse,world,point,continent)
        if not readable or not clean(id) or not clean(back)
            or not (id==nil and back==nil or finite(id) and id==continent and blankVector(back)) then return false end
        local success,again=pcall(position,continent,"player")
        local a,b=xy(again)
        local here=safe(hit,continent,u,vcoord)
        local active=clean(here) and type(here)=="table" and rawget(here,"mapID")
        local kind=clean(here) and type(here)=="table" and rawget(here,"mapType")
        return success and finite(a) and finite(b) and math.abs(a-u)<=1e-7 and math.abs(b-vcoord)<=1e-7
            and finite(active) and active==map and finite(kind) and kind==zone
            and (openToken and currentBody() and owns() or not openToken and owns() and currentBody())
    end,openToken and function()
        return safe(AT.IsBundledColdOutdoorPin,pin,world)==true and currentBody() and owns()
    end or nil
end
local function coldLandedOrigin(maps,map,current,info,world,point,wx,wy,wz,manualVisual)
    local declared=rawget(info,"mapID")
    if current~=map or finite(declared) and declared~=map then return nil,nil,"position_conflict" end
    if not finite(declared) or (world~=0 and world~=1)
        or safe(AT.IsKnownCrossingCapital,map)==true then return end
    local side=safe(UnitFactionGroup,"player")
    if not clean(side) or side~="Alliance" and side~="Horde" then return end
    local swim,fly,taxi=safe(IsSwimming),safe(IsFlying),safe(UnitOnTaxi,"player")
    local falling,ghost=safe(IsFalling),safe(UnitIsDeadOrGhost,"player")
    local vehicle=type(UnitInVehicle)=="function" and safe(UnitInVehicle,"player")
    if not (clean(swim) and clean(fly) and clean(taxi) and clean(falling) and clean(ghost) and clean(vehicle)) then return end
    if swim==true or fly==true or taxi==true or falling==true or ghost==true or vehicle==true then
        return nil,nil,"not_walking"
    end
    if swim~=false or fly~=false or taxi~=false or falling~=false or ghost~=false
        or (type(UnitInVehicle)=="function" and vehicle~=false) then return end

    -- Recheck with pcall only on the cold path: a throw, hidden vector,
    -- malformed sample, or newly readable value is not a clean blank.
    local ok,sample=pcall(maps.GetPlayerMapPosition,map,"player")
    if not ok or not clean(sample) then return end
    if sample~=nil then
        local a,b=safe(function()return sample:GetXY()end)
        if not finite(a) or not finite(b) then return end
        if a~=0 or b~=0 then
            local w,back=safe(maps.GetWorldPosFromMapPos,map,sample)
            local X,Y
            if clean(back) and back then X,Y=safe(function()return back:GetXY()end) end
            if finite(w) and finite(X) and finite(Y) and (w~=world or (X-wx)^2+(Y-wy)^2>5^2) then
                return nil,nil,"position_conflict"
            end
            return
        end
    end

    -- Independent native containment, not a matching chart rectangle:
    -- the broad native inverse must describe this exact world point,
    -- and native hit-testing there must still name our actual player Zone.
    local continent=world==0 and 1415 or 1414
    local readOK,id,location=pcall(maps.GetMapPosFromWorldPos,world,point,continent)
    if not readOK or not clean(id) or not clean(location) then return end
    local finalStockWitness,openAuthority
    if manualVisual then
        local placeholder
        if finite(id) and id==continent and location then
            local u,v=safe(function()return location:GetXY()end)
            placeholder=finite(u) and finite(v) and u==0 and v==0
        end
        if id==nil and location==nil or finite(id) and id==continent and (location==nil or placeholder) then
            location,finalStockWitness,openAuthority=overviewStockWalkWitness(maps,map,continent,world,point,wx,wy,wz)
            if not finalStockWitness then return end
            id=continent
        end
    end
    if not finite(id) or not location then return end
    if id~=continent then return nil,nil,"position_conflict" end
    local u,v=safe(function()return location:GetXY()end)
    if not goodPlace({map=continent,x=u,y=v}) or (u==0 and v==0) then return end
    local w,q=safe(maps.GetWorldPosFromMapPos,continent,location)
    local X,Y
    if clean(q) and q then X,Y=safe(function()return q:GetXY()end) end
    if not finite(w) or not finite(X) or not finite(Y) then return end
    if w~=world or (X-wx)^2+(Y-wy)^2>.10^2 then return nil,nil,"position_conflict" end
    local hit=safe(maps.GetMapInfoAtPosition,continent,u,v)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not clean(hit) or type(hit)~="table" then return end
    local hitMap,hitKind=rawget(hit,"mapID"),rawget(hit,"mapType")
    if not finite(hitMap) or not finite(hitKind) then return end
    if hitMap~=map or hitKind~=zone then return nil,nil,"position_conflict" end

    local exact=safe(AT.ProjectExactColdWalkChart,world,point,map,coldPlayerAxis,false)
    if exact and (not finalStockWitness or finalStockWitness()) then return exact.x,exact.y,nil,finalStockWitness~=nil,openAuthority end
end

-- The signed ordinary Zephras tiles are available but world 2991 has no
-- faction-settlement table. Reuse only the existing exact physical island
-- footprint proof for a live, faction-matched Skyborne in the native chart.
-- This is not new chart coverage, a general hazard exemption or authority
-- to finish arrival. A positive independent native inverse is mandatory.
local function zephrasWarmInverseGround(maps,map,current,info,blank,x,y,wx,wy,wz)
    if map~=2521 or current~=map or not blank or not rawequal(C_Map,maps) then return false end
    local id,parent=rawget(info,"mapID"),rawget(info,"parentMapID")
    if not finite(id) or id~=map or not finite(parent) or parent~=947 then return false end
    local root=safe(maps.GetMapInfo,947)
    local worldKind=Enum and Enum.UIMapType and Enum.UIMapType.World or 1
    if not clean(root) or type(root)~="table" then return false end
    local rootID,kind=rawget(root,"mapID"),rawget(root,"mapType")
    if not finite(rootID) or rootID~=947 or not finite(kind) or kind~=worldKind then return false end
    local side=safe(UnitFactionGroup,"player")
    local _,_,race=safe(UnitRace,"player")
    if not clean(side) or not finite(race)
        or not (side=="Alliance" and race==95 or side=="Horde" and race==96) then return false end
    local function off(fn,...)
        local v=safe(fn,...)
        return clean(v) and v==false
    end
    local active=safe(maps.GetBestMapForUnit,"player")
    if not verifiedOutdoors() or not finite(active) or active~=map
        or not off(IsSwimming) or not off(IsFlying) or not off(UnitOnTaxi,"player")
        or not off(IsFalling) or not off(UnitIsDeadOrGhost,"player")
        or (type(UnitInVehicle)=="function" and not off(UnitInVehicle,"player")) then return false end
    -- A late positive, protected or malformed stock result is not a
    -- continuing loading state. The next healthy update can own it again.
    local ok,p=pcall(maps.GetPlayerMapPosition,map,"player")
    if not ok or not clean(p) then return false end
    if p~=nil then
        local a,b=safe(function()return p:GetXY()end)
        if not finite(a) or not finite(b) or a~=0 or b~=0 then return false end
    end
    local a,b,z,w=safe(UnitPosition,"player")
    return finite(a) and finite(b) and finite(z) and finite(w) and w==2991
        and (a-wx)^2+(b-wy)^2<=.50^2 and math.abs(z-wz)<=.5
        and safe(AT.IsZephrasSkycutterGround,{map=map,x=x,y=y},a,b,z)==true
end

-- Capital charts can lose only their stock position vector on a
-- chart/transport transition. A positive city-scoped inverse may own
-- walking XY, but not arrival, a layered berth or an inferred landing.
local function capitalInversePhase(maps,map,world)
    if not rawequal(C_Map,maps) or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false
        or not verifiedOutdoors() or safe(maps.IsCityMap,map)~=true then return end
    local active=safe(maps.GetBestMapForUnit,"player")
    if not finite(active) or active~=map then return end
    local side=safe(UnitFactionGroup,"player")
    local cityWorld=safe(AT.GetFriendlyCrossingCapitalWorld,map,side)
    if not finite(cityWorld) or cityWorld~=world then return end
    local function off(fn,...)
        local v=safe(fn,...)
        return clean(v) and v==false
    end
    if not off(IsSwimming) or not off(IsFlying) or not off(UnitOnTaxi,"player")
        or not off(IsFalling) or not off(UnitIsDeadOrGhost,"player") or not off(InCombatLockdown)
        or type(UnitInVehicle)=="function" and not off(UnitInVehicle,"player") then return end
    return side
end

local function capitalInverseStillBlank(maps,map,world,side,wx,wy,z,character,db)
    local ok,p=pcall(maps.GetPlayerMapPosition,map,"player")
    if not ok or not clean(p) then return end
    if p~=nil then
        local u,v=safe(function()return p:GetXY()end)
        if not finite(u) or not finite(v) then return end
        if u~=0 or v~=0 then
            -- Never turn a now-readable native frame into inferred
            -- state. If it contradicts live world XY, withhold outright.
            local w,vect=safe(maps.GetWorldPosFromMapPos,map,p)
            local X,Y
            if clean(vect) and vect then X,Y=safe(function()return vect:GetXY()end) end
            if finite(w) and finite(X) and finite(Y) and (w~=world or (X-wx)^2+(Y-wy)^2>.10^2) then
                return nil,"position_conflict"
            end
            return
        end
    end
    if not rawequal(AT.char,character) or not rawequal(AT.db,db) or capitalInversePhase(maps,map,world)~=side then return end
    local a,b,h,w=safe(UnitPosition,"player")
    if not (finite(a) and finite(b) and finite(h) and finite(w) and w==world
        and (a-wx)^2+(b-wy)^2<=.10^2 and math.abs(h-z)<=.50) then return nil,"position_conflict" end
    return true
end

-- A known current capital can lose its own position read and the
-- scoped inverse together. Only a live parent player read, precise
-- native City containment and a native City forward round trip may
-- supply those fractions. A map rectangle by itself proves nothing.
local function capitalColdCoordinates(maps,map,info,kind,world,point,wx,wy)
    local function fact(t,k)
        if clean(t) and type(t)=="table" then
            local v=rawget(t,k)
            if clean(v) then return v end
        end
    end
    local function xy(v)
        if clean(v) and v then return safe(function() return v:GetXY() end) end
    end
    local parent=fact(info,"parentMapID")
    local types=Enum and Enum.UIMapType
    local continent=world==0 and 1415 or world==1 and 1414
    -- The six signed native capital charts are direct children of
    -- their classic continent. An orphan or unexpected phase is not it.
    if not continent or parent~=continent then return end
    local parentInfo=safe(maps.GetMapInfo,parent)
    if fact(parentInfo,"mapID")~=parent
        or fact(parentInfo,"mapType")~=(types and types.Continent or 2) then return end
    local v=safe(maps.GetPlayerMapPosition,parent,"player")
    local u,w=xy(v)
    if not goodPlace({map=parent,x=u,y=w}) or u==0 and w==0 then return end
    local area,p=safe(maps.GetWorldPosFromMapPos,parent,v)
    local X,Y=xy(p)
    if not (finite(area) and finite(X) and finite(Y)) then return end
    if area~=world or (X-wx)^2+(Y-wy)^2>.10^2 then return nil,nil,"position_conflict" end
    local hit=safe(maps.GetMapInfoAtPosition,parent,u,w)
    local id,k,parentHit=fact(hit,"mapID"),fact(hit,"mapType"),fact(hit,"parentMapID")
    if not (finite(id) and finite(k) and finite(parentHit)) then return end
    if id~=map or k~=kind or parentHit~=parent then return nil,nil,"position_conflict" end
    local a,b,c,d=safe(maps.GetMapRectOnMap,map,parent)
    if not (finite(a) and finite(b) and finite(c) and finite(d) and 0<=a and a<b and b<=1
        and 0<=c and c<d and d<=1 and u>=a and u<=b and w>=c and w<=d) then return end
    local x,y=(u-a)/(b-a),(w-c)/(d-c)
    if not goodPlace({map=map,x=x,y=y}) or x==0 and y==0 then return end
    local mapped,q=safe(maps.GetWorldPosFromMapPos,map,safe(CreateVector2D,x,y))
    local A,B=xy(q)
    if not (finite(mapped) and finite(A) and finite(B)) then return end
    if mapped~=world or (A-wx)^2+(B-wy)^2>.10^2 then return nil,nil,"position_conflict" end
    local current=safe(maps.GetMapInfo,map)
    if fact(current,"mapID")~=map or fact(current,"mapType")~=kind or fact(current,"parentMapID")~=parent then return end
    -- Do not use derived geometry after the normal scoped inverse wakes
    -- or changes phase while we are assembling this one observation.
    local ok,scoped,position=pcall(maps.GetMapPosFromWorldPos,world,point,map)
    if not ok or not clean(scoped) or not clean(position) then return end
    if (scoped~=nil and scoped~=map) or (scoped==nil and position~=nil) then return nil,nil,"position_conflict" end
    if position~=nil then
        local g,h=xy(position)
        if not (finite(g) and finite(h)) then return end
        if g~=0 or h~=0 then
            local nativeWorld,raw=safe(maps.GetWorldPosFromMapPos,map,position)
            local nx,ny=xy(raw)
            if finite(nativeWorld) and finite(nx) and finite(ny)
                and (nativeWorld~=world or (nx-wx)^2+(ny-wy)^2>.10^2) then
                return nil,nil,"position_conflict"
            end
            return
        end
    end
    return x,y
end

-- The existing stock map vector stays authoritative for route planning,
-- world progress and pin arrival. Return a separate, tightly corroborated
-- pose only when two ordinary ground observations narrowly disagree.
local function waypointMinimapBody(maps,map,wx,wy,z,world,x,y,sx,sy,body,pose)
    local best,forward,inverse=maps.GetBestMapForUnit,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
    local character,db=AT.char,AT.db
    if (world~=0 and world~=1) or not verifiedOutdoors() or not C_Map or not rawequal(C_Map,maps)
        or safe(maps.GetBestMapForUnit,"player")~=map or safe(AT.IsKnownCrossingCapital,map)==true then return end
    local info=safe(maps.GetMapInfo,map)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not clean(info) or type(info)~="table" then return end
    local id,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
    if not finite(id) or id~=map or not finite(kind) or kind~=zone or not finite(parent)
        or parent~=(world==0 and 1415 or 1414) then return end
    local side=safe(UnitFactionGroup,"player")
    if not clean(side) or side~="Alliance" and side~="Horde" then return end
    local function off(fn,...)
        local v=safe(fn,...)
        return clean(v) and v==false
    end
    local function phase()
        return off(IsFalling) and off(IsFlying) and off(IsSwimming) and off(UnitOnTaxi,"player")
            and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
            and (type(UnitInVehicle)~="function" or off(UnitInVehicle,"player"))
    end
    if not phase() then return end
    local vector=safe(CreateVector2D,wx,wy)
    if not clean(vector) or not vector then return end
    local chart,p=safe(maps.GetMapPosFromWorldPos,world,vector,map)
    if not finite(chart) or chart~=map or not clean(p) or not p then return end
    local u,v=safe(function()return p:GetXY()end)
    local actual={map=map,x=u,y=v}
    if not goodPlace(actual) or u==0 and v==0 then return end
    local w,position=safe(maps.GetWorldPosFromMapPos,map,p)
    local a,b
    if clean(position) and position then a,b=safe(function()return position:GetXY()end) end
    if not (finite(w) and w==world and finite(a) and finite(b) and (a-wx)^2+(b-wy)^2<=.08^2
        and safe(AT.IsRecoveredWaypointOriginGround,actual,world,wx,wy,z)==true) then return end
    if rawequal(C_Map,maps)
        and safe(AT.IsRecoveredWaypointOriginGround,{map=map,x=x,y=y},world,sx,sy,z)==true
        and safe(maps.GetBestMapForUnit,"player")==map and safe(UnitFactionGroup,"player")==side then
        -- A trailing pose is useful only on this paint, after the
        -- renderer has confirmed the unchanged route/pin authority.
        return u,v,function()
            if not rawequal(maps,C_Map) or not rawequal(body,UnitPosition) or not rawequal(best,maps.GetBestMapForUnit)
                or not rawequal(pose,maps.GetPlayerMapPosition) or not rawequal(forward,maps.GetWorldPosFromMapPos) or not rawequal(inverse,maps.GetMapPosFromWorldPos)
                or not rawequal(character,AT.char) or not rawequal(db,AT.db) or not db
                or db.enabled==false or db.showQuestRoute==false or not verifiedOutdoors() or not phase()
                or not off(UnitInVehicle,"player") or safe(best,"player")~=map
                or safe(UnitFactionGroup,"player")~=side then return false end
            local p=safe(pose,map,"player")
            local U,V
            if clean(p) and p then U,V=safe(function()return p:GetXY()end) end
            if not finite(U) or not finite(V) or U~=x or V~=y then return false end
            local X,Y,Z,W=safe(body,"player")
            return finite(X) and finite(Y) and finite(Z) and finite(W) and W==world and math.abs(Z-z)<=.10
                and (X-wx)^2+(Y-wy)^2<=.03^2 and rawequal(C_Map,maps) and rawequal(UnitPosition,body)
        end
    end
end

-- Shared by map-pin progress and near-pin arrival. A healthy map sample
-- remains the default. UnitPosition is not a vote to choose between two
-- plausible but contradictory positions; that state cannot advance a route.
function AT.GetWaypointPlayerCoordinates(map, allowRecovery,rawSample,minimapVisual,narrowTarget)
    local maps=C_Map
    if not maps or not finite(map) then return end
    local function vectorXY(v)
        if clean(v) and v then return safe(function() return v:GetXY() end) end
    end
    local pos,stockOK=rawSample,true
    local pose=maps.GetPlayerMapPosition
    local knownCity=map>=1453 and map<=1458
    if (map==2521 or knownCity or minimapVisual==true) and allowRecovery then
        if not clean(pos) then return end
        if not pos then
            stockOK,pos=pcall(pose,map,"player")
            if not stockOK then pos=nil end
        end
    else pos=rawSample or safe(pose,map,"player") end
    local x,y=vectorXY(pos)
    local posx,posy=x,y
    local blankStock=(map==2521 or knownCity) and stockOK and clean(pos)
        and (pos==nil or finite(x) and finite(y) and x==0 and y==0)
    local readable=finite(x) and finite(y) and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0)
    local body=UnitPosition
    local wx,wy,z,world=safe(body,"player")
    local hasWorld=finite(wx) and finite(wy) and finite(z) and finite(world) and (wx~=0 or wy~=0)
    if readable then
        if hasWorld then
            local forward=maps.GetWorldPosFromMapPos
            local area,raw=safe(forward,map,pos)
            local u,v=vectorXY(raw)
            -- Ignore an unproved transform, not a positive contradiction.
            if finite(area) and finite(u) and finite(v) and (u~=0 or v~=0)
                and (area~=world or (u-wx)^2+(v-wy)^2>5^2) then
                return nil,nil,"position_conflict"
            end
            if minimapVisual and allowRecovery and finite(area) and area==world and finite(u) and finite(v) then
                local d=(u-wx)^2+(v-wy)^2
                if AT.ReadExplicit71427Route and d<=.20^2 and (map==1418 or map==1447)
                    and rawequal(C_Map,maps) and rawequal(UnitPosition,body)
                    and rawequal(maps.GetPlayerMapPosition,pose) and rawequal(maps.GetWorldPosFromMapPos,forward) then
                    return x,y,nil,nil,nil,nil,nil,nil,nil,nil,wx,wy,z,world,body,pose,forward,maps
                elseif d>.20^2 and d<=1.75^2 then
                    local a,b,current=waypointMinimapBody(maps,map,wx,wy,z,world,x,y,u,v,body,pose)
                    if a then return x,y,nil,nil,nil,a,b,nil,nil,current end
                elseif d<=.03^2 and rawequal(C_Map,maps) and rawequal(UnitPosition,body)
                    and rawequal(maps.GetPlayerMapPosition,pose) and rawequal(maps.GetWorldPosFromMapPos,forward) then
                    -- Preserve the already-read agreement for the minimap
                    -- only. It cannot change the ordinary provider's XY.
                    return x,y,nil,nil,nil,nil,nil,nil,nil,nil,wx,wy,z,world,body,pose,forward,maps
                end
            end
        end
        return x,y
    end
    if not allowRecovery or not hasWorld or not verifiedOutdoors() then return end
    local function clearIfExposed(fn,...)
        return fn==nil or safe(fn,...)==false
    end
    if not clearIfExposed(IsSwimming) or not clearIfExposed(IsFlying) or not clearIfExposed(UnitOnTaxi,"player")
        or not clearIfExposed(IsFalling) or not clearIfExposed(UnitIsDeadOrGhost,"player") then return end
    -- The best live player chart (or a proven outdoor micro-chart's zone)
    -- owns this sample, never the map opened by the user or a hint alone.
    local current=safe(maps.GetBestMapForUnit,"player")
    if not finite(current) or current~=map and AT.GetOutdoorMicroRouteParent(current)~=map then return end
    local info=safe(maps.GetMapInfo,map)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local kind=clean(info) and type(info)=="table" and rawget(info,"mapType")
    local city=Enum and Enum.UIMapType and Enum.UIMapType.City or 2
    local capital=knownCity and finite(kind) and kind==city
    local phase,character,db
    if capital then
        if not blankStock or current~=map then return end
        character,db=AT.char,AT.db
        phase=capitalInversePhase(maps,map,world)
        if not phase then return end
    elseif not finite(kind) or kind~=zone then return end
    local point=safe(CreateVector2D,wx,wy)
    if not clean(point) or not point then return end
    local ok,id,result=pcall(maps.GetMapPosFromWorldPos,world,point,map)
    if not ok or not clean(id) or not clean(result) then return end
    x,y=vectorXY(result)
    local blank=(id==nil and result==nil) or id==map and (result==nil or finite(x) and finite(y) and x==0 and y==0)
    local stockOverview,openAuthority
    if blank then
        local reason
        if capital then
            x,y,reason=capitalColdCoordinates(maps,map,info,kind,world,point,wx,wy)
        else
            x,y,reason,stockOverview,openAuthority=coldLandedOrigin(maps,map,current,info,world,point,wx,wy,z,minimapVisual==true)
        end
        if not finite(x) or not finite(y) then return nil,nil,reason end
    else
        if not finite(id) or id~=map or not goodPlace({map=map,x=x,y=y}) or (x==0 and y==0) then return end
        local area,raw=safe(maps.GetWorldPosFromMapPos,map,result)
        local u,v=vectorXY(raw)
        if not (finite(area) and area==world and finite(u) and finite(v)
            and (u-wx)^2+(v-wy)^2<=(capital and .10^2 or .5^2)) then return end
    end
    local origin={map=map,x=x,y=y}
    -- A round trip gives a coordinate, not evidence of a ground floor
    -- under it. Require the admitted native atlas cell and current height.
    if world==2991 and map==2521 then
        if blank then return end
        if not zephrasWarmInverseGround(maps,map,current,info,blankStock,x,y,wx,wy,z) then
            return nil,nil,"position_conflict"
        end
        -- This source is still ground-derived. Both renderers must drop
        -- the recovered pixels if a later proof is unreadable; the fifth
        -- result follows that render contract even with a positive inverse.
        return x,y,nil,true,true
    elseif capital then
        local still,reason=capitalInverseStillBlank(maps,map,world,phase,wx,wy,z,character,db)
        if not still then return nil,nil,reason end
        if safe(AT.IsRecoveredWaypointOriginGround,origin,world,wx,wy,z)~=true then
            return nil,nil,"position_conflict"
        end
        -- Ground-derived even though a scoped native inverse was positive:
        -- both the map and fast minimap must discard stale proof/pixels.
        return x,y,nil,true,true,nil,nil,blank
    elseif safe(AT.IsRecoveredWaypointOriginGround,origin,world,wx,wy,z)~=true then
        if stockOverview then return nil,nil,"position_conflict" end
        -- Renderer-only narrow stand proof. Do not give it to travel
        -- advice, arrival or callers without an explicitly blank stock
        -- read. Always invalidate cached paint when this proof expires.
        local cleanBlank=stockOK and clean(pos) and (pos==nil or posx==0 and posy==0)
        if minimapVisual==true and cleanBlank
            and safe(AT.IsRecoveredSurveyedPinOrigin,origin,world,wx,wy,z,narrowTarget)==true then
            return x,y,nil,true,true,nil,nil,nil,true
        end
        return nil,nil,"position_conflict"
    end
    if openAuthority and not openAuthority() then return nil,nil,"position_conflict" end
    return x,y,nil,true,blank,nil,nil,nil,nil,stockOverview
end

-- Reuse the fully guarded stock-overview origin for the source endpoint
-- of this surveyed Silverpine -> Tirisfal chart alias only. The raw
-- Blizzard destination remains the live, positively observed pin.
function AT.GetManualStockGatewayOriginWitness(from,to)
    if not goodPlace(from) or not goodPlace(to) or from.map~=1421 or to.map~=1420 then return end
    local owner,maps,character,settings=nativeRoutingOwner,C_Map,AT.char,AT.db
    if not owner or not maps or not settings then return end
    local get,has=maps.GetUserWaypoint,maps.HasUserWaypoint
    local side=safe(UnitFactionGroup,"player")
    local goalX,goalY=to.x,to.y
    local x,y=from.x,from.y
    local function witness()
        local currentSide=safe(UnitFactionGroup,"player")
        if not rawequal(owner,nativeRoutingOwner) or not rawequal(maps,C_Map) or not rawequal(character,AT.char)
            or not rawequal(settings,AT.db) or not rawequal(get,maps.GetUserWaypoint) or not rawequal(has,maps.HasUserWaypoint)
            or not clean(side) or not clean(currentSide) or side~=currentSide then return false end
        local pin=rawNativeWaypoint()
        if not goodPlace(pin) or pin.map~=1420 or pin.x~=goalX or pin.y~=goalY then return false end
        local u,v,_,ground,_,_,_,_,_,overview=AT.GetWaypointPlayerCoordinates(1421,true,nil,true)
        return overview==true and ground==true and finite(u) and finite(v)
            and math.abs(u-x)<=1e-7 and math.abs(v-y)<=1e-7
    end
    if witness() then return witness end
end

local function waypointDistance(pin)
    local map=C_Map
    local id=safe(map and map.GetBestMapForUnit,"player")
    if not finite(id) then return end
    local me=safe(map.GetPlayerMapPosition,id,"player")
    if not me or not clean(me) then return end
    local x,y=safe(function() return me:GetXY() end)
    -- A loading (0,0) sample cannot prove arrival. A real point on just
    -- one edge remains valid, as it does for the manual pin itself.
    if not goodPlace({map=id,x=x,y=y}) or (x==0 and y==0) then return end
    if id==pin.map then
        local w,h=safe(map.GetMapWorldSize,id)
        if finite(w) and finite(h) and w>0 and h>0 then
            local yards=math.sqrt(((x-pin.x)*w)^2+((y-pin.y)*h)^2)
            if yards<=8 and not finite(AT.GetWaypointPlayerCoordinates(id,false,me)) then return end
            return yards
        end
    end
    -- The player's raw map may still be a cave or dungeon while the
    -- transition flags already say outdoors. Cross-chart XY cannot prove
    -- arrival without readable map metadata on both ends.
    if id~=pin.map and not verifiedArrivalChart(map,id) then return end
    if not CreateVector2D then return end
    local w1,p1=safe(map.GetWorldPosFromMapPos,id,me)
    local w2,p2=safe(map.GetWorldPosFromMapPos,pin.map,CreateVector2D(pin.x,pin.y))
    if not finite(w1) or not finite(w2) or w1~=w2 then return end
    local ax,ay=safe(p1 and clean(p1) and p1.GetXY,p1)
    local bx,by=safe(p2 and clean(p2) and p2.GetXY,p2)
    if finite(ax) and finite(ay) and finite(bx) and finite(by) then
        local yards=math.sqrt((ax-bx)^2+(ay-by)^2)
        -- Two loading placeholders can look like a perfect arrival on
        -- different charts. Only corroborate unusual samples near the pin.
        if yards<=8 and (not finite(AT.GetWaypointPlayerCoordinates(id,false,me))
            or ax==0 and ay==0 and not isExactWorldOrigin(map,w1,p1,id,x,y)
            or bx==0 and by==0 and not isExactWorldOrigin(map,w2,p2,pin.map,pin.x,pin.y)) then return end
        return yards
    end
end

local function arrivalStateFalse(fn,...)
    if type(fn)~="function" then return true end
    local v=safe(fn,...)
    return clean(v) and v==false
end

-- A cross-wall detour is not arrival, even if the pin is close in a straight
-- line. Without a verified path, require the player to reach the pin itself.
function AT.WaypointArrivalReached(point,yards,native)
    if safe(AT.IsCityApproachArrivalUnverified,point)==true then return false end
    if not finite(yards) or yards>8 then return false end
    if native==true and safe(AT.IsGenericApproachPinOutstanding,point)==true then return false end
    if safe(AT.IsCurrentDryWaypointHeightContradicted,point)==true then return false end
    local arrivalMaps,arrivalInfo,arrivalParent
    local function currentArrivalChart()
        if native~=true then return true end
        if C_Map~=arrivalMaps or not rawequal(arrivalInfo,arrivalMaps.GetMapInfo) then return false end
        local valid,parent=verifiedArrivalChart(arrivalMaps,point.map)
        return valid and parent==arrivalParent and C_Map==arrivalMaps
            and rawequal(arrivalInfo,arrivalMaps.GetMapInfo)
    end
    if native==true then
        -- Clearance changes the user's saved destination. Passing over the
        -- same horizontal position in the air (or as a ghost) is not proof
        -- of arrival. An unreadable present API also cannot prove safe footing.
        if not arrivalStateFalse(IsIndoors) or not arrivalStateFalse(IsInInstance)
            or not arrivalStateFalse(IsSwimming) or not arrivalStateFalse(IsFlying)
            or not arrivalStateFalse(UnitOnTaxi,"player") or not arrivalStateFalse(IsFalling)
            or not arrivalStateFalse(UnitIsDeadOrGhost,"player") then return false end
        local _,clearSeat=vehiclePhase()
        if not clearSeat then return false end
        -- Some cave entrances briefly report outdoor flags even when the
        -- selected pin belongs to an interior micro/dungeon chart. A close
        -- position, or a prior surface distance, cannot prove that floor.
        if not goodPlace(point) then return false end
        local maps=C_Map
        arrivalMaps,arrivalInfo=maps,maps and maps.GetMapInfo
        local verified,parent=verifiedArrivalChart(maps,point.map)
        if not verified then return false end
        arrivalParent=parent
        local expected=point.map==2521 and 2991 or parent==1414 and 1 or parent==1415 and 0
        if finite(expected) then
            -- A positively contradictory continent/world cannot select
            -- the floor. A missing forward transform retains the
            -- established same-chart body witness; never use it to
            -- override a positive projection to a different world.
            local forward,best,body=maps.GetWorldPosFromMapPos,maps.GetBestMapForUnit,UnitPosition
            local vec=safe(CreateVector2D,point.x,point.y)
            local w=clean(vec) and vec and safe(forward,point.map,vec)
            if finite(w) and w~=expected then return false end
            local chart=safe(best,"player")
            if finite(chart) and chart==point.map then
                local _,_,_,world=safe(body,"player")
                if finite(world) and world~=expected then return false end
            end
            if C_Map~=maps or not rawequal(forward,maps.GetWorldPosFromMapPos)
                or not rawequal(best,maps.GetBestMapForUnit) or not rawequal(body,UnitPosition) then return false end
        end
        -- Current native waypoints carry only XY; even a cached walking
        -- distance cannot prove which represented stacked floor the
        -- player selected. Withhold auto-clear, never select a floor.
        local layered,raisedUnproved=safe(AT.IsCurrentLayeredWaypointArrivalAmbiguous,point)
        if layered==true or raisedUnproved==true then return false end
        -- Stormwind 71542/71619 have no independent proof of the clicked floor.
        -- Neither an approach nor a coincident XY may clear a stock pin.
        if point.map==1453 then
            local version,build=safe(GetBuildInfo)
            if not clean(version) or not clean(build) or version==nil or build==nil
                or version=="1.60.1" and (build=="71542" or build==71542
                    or build=="71619" or build==71619) then return false end
        end
    elseif travelSuspension() then
        -- Nearby Services retains its existing travel/arrival policy.
        return false
    end
    local remaining=safe(AT.GetWaypointWalkingDistance,point)
    local known=clean(remaining) and type(remaining)=="number" and remaining==remaining
    if known then return remaining>=0 and remaining<=10 and currentArrivalChart() end
    -- A close XY sample cannot establish which floor an explicitly layered
    -- native endpoint is on. Nearby Services keeps its separate arrival policy.
    if yards>3 then return false end
    if native~=true then return true end
    local layered,unverified=safe(AT.IsBundledWaypointEndpointLayered,point)
    return layered~=true and not (clean(unverified) and unverified=="unverified_build_71427")
        and currentArrivalChart()
end

function AT.UpdateNativeWaypointArrival()
    if not AT.db or AT.db.enabled==false or clearing then
        arrivalPin,arrivalAt=nil,nil
        return
    end
    local pin=AT.GetNativeUserWaypoint()
    -- An active service owns its arrival timer; do not race it or clear a
    -- coincident manual pin through the native watcher while it is active.
    local yards=pin and not AT.IsActiveTownServiceWaypoint(pin) and waypointDistance(pin)
    -- Only verify the fresh zone near the pin. A routine pulse on the
    -- way there must not run the extra inverse-chart lookup.
    if finite(yards) and yards<=8
        and AT.WaypointArrivalReached(routingPin(pin,"native",true),yards,true) then
        local now=safe(GetTime)
        if finite(now) then
            local recent=arrivalAt and now>=arrivalAt and now-arrivalAt<=1.25
            if recent and arrivalPin and pin.map==arrivalPin.map and pin.x==arrivalPin.x and pin.y==arrivalPin.y then
                arrivalPin,arrivalAt=nil,nil
                return AT.ClearNavigationWaypoint(pin)
            end
            arrivalPin,arrivalAt=pin,now
            return
        end
    end
    arrivalPin,arrivalAt=nil,nil
end

local function time()
    return GetTime and GetTime() or 0
end

local function isTurnIn(quest)
    return quest~=WAYPOINT_ID and AT.IsQuestTurnInNavigation and AT.IsQuestTurnInNavigation(quest)==true or false
end

local spatialFailure={offmesh=true,unreachable=true,projection=true,budget=true}
local floorSensitiveFailure={offmesh=true,unreachable=true,projection=true}
local RETRY_FLOOR_YARDS=8
local function currentFloorSample()
    local px,py,z,world=safe(UnitPosition,"player")
    -- Zero is a real world elevation. Reject an entirely zero XYZ loading
    -- placeholder, not a sea-level sample with known horizontal position.
    if finite(px) and finite(py) and finite(z) and finite(world)
        and (px~=0 or py~=0 or z~=0) then
        return z,world,px,py
    end
end
local function pinChangedFloor(job)
    if job.quest~=WAYPOINT_ID then return false end
    local z,world,px,py=currentFloorSample()
    if z==nil then return false end
    -- A route calculated before any real world position was available
    -- needs a fresh solve as soon as its floor can actually be checked.
    if job.originZ==nil or world~=job.originWorld then return true end
    -- A short horizontal move with a large vertical jump is a floor
    -- transition, not the ordinary approach along an inclined route.
    return math.abs(z-job.originZ)>=RETRY_FLOOR_YARDS
        and (px-job.originWorldX)^2+(py-job.originWorldY)^2<=10^2
end
-- Track only the active map pin. Both renderers share the quarter-second
-- floor sample; position-gap refreshes do not restart the clock.
-- A published ordinary walk can have a raw OpenMap continent
-- placement only when it already resolved to a precise outdoor target.
-- This is observation of ownership, not an arrival or route permit.
local function overviewOpenSeamReceipt(s)
    local raw,r,goal,open=s.rawPin,s.nativeProjection,s.target,s.openOwner
    if s.road~=false or s.nativeOwner or s.nativeRawChart~=nil
        or not goodPlace(raw) or (raw.map~=1414 and raw.map~=1415)
        or not goodPlace(goal) or not goodPlace(open) or open.map~=raw.map or open.x~=raw.x or open.y~=raw.y
        or not r or r.source~="openmap" or r.rawType~=(Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2)
        or r.map~=raw.map or r.x~=raw.x or r.y~=raw.y
        or not goodPlace(r.child) or r.child.map~=goal.map or r.child.x~=goal.x or r.child.y~=goal.y
        or not rawequal(r.maps,C_Map)
        or not rawequal(r.character,AT.char) or not rawequal(r.openSettings,AT.db)
        or not rawequal(r.openOwner,openMapOwner) or not rawequal(r.openReader,openMapReader)
        or not rawequal(r.openAPI,openMapAPISeen) or not rawequal(r.openAddon,openMapAddonSeen)
        or not rawequal(r.openResolver,openMapResolverSeen) then return end
    return raw,r
end
local function publishedPinChangedFloor(saved,quest,map)
    if quest~=WAYPOINT_ID or saved.quest~=quest then return false end
    local now=time()
    -- A chart transition can change floor at the same world XY. Check
    -- before the boundary carry path can reuse the previous floor.
    if not finite(now) or saved.map==map and saved.floorAt and now>=saved.floorAt
        and now-saved.floorAt<.25 then return false end
    saved.floorAt=now
    local open,goal=saved.openOwner,saved.target
    local liveScope=open and goal and saved.road==false and not saved.nativeOwner
        and saved.nativeRawChart==nil and saved.map==map and goal.map~=map
        and (open.map==goal.map and open.x==goal.x and open.y==goal.y or overviewOpenSeamReceipt(saved))
    local stock=saved.stockOverview
    local nativeScope=not open and goal and saved.road==false and saved.nativeOwner
        and rawequal(saved.nativeOwner,nativeRoutingOwner) and saved.map==map and goal.map~=map
        and (saved.nativeRawChart==goal.map or stock
            and stock.root==saved.nativeRawChart and stock.epoch==nativePinPlacementRevision
            and (stock.root==1414 or stock.root==1415) and rawequal(stock.owner,saved.nativeOwner)
            and rawequal(stock.maps,C_Map) and rawequal(stock.body,UnitPosition)
            and rawequal(stock.character,AT.char) and rawequal(stock.settings,AT.db)
            and rawequal(stock.stock,C_Map.GetUserWaypointPositionForMap))
    local body,ownerMaps=(liveScope or nativeScope) and UnitPosition,(liveScope or nativeScope) and C_Map
    local pose,get,has
    if nativeScope and ownerMaps then pose,get,has=ownerMaps.GetPlayerMapPosition,ownerMaps.GetUserWaypoint,ownerMaps.HasUserWaypoint end
    local epoch,character,settings=nativeScope and nativePinPlacementRevision,AT.char,AT.db
    local z,world,px,py=currentFloorSample()
    -- The small-pocket anchor below intentionally keeps an older XY to
    -- detect vertical motion. Do not mistake it for this paint's body.
    saved.openPaintAt=nil
    saved.nativeSeamPaint=nil
    if nativeScope and z~=nil and rawequal(C_Map,ownerMaps) and rawequal(UnitPosition,body)
        and rawequal(saved.nativeOwner,nativeRoutingOwner) and epoch==nativePinPlacementRevision then
        -- Keep the current body sample separate from the small-pocket
        -- floor anchor below. An overview sample also carries the
        -- original independently verified stock child receipt.
        saved.nativeSeamPaint={at=now,x=px,y=py,z=z,world=world,map=map,maps=ownerMaps,body=body,
            pose=pose,get=get,has=has,epoch=epoch,owner=saved.nativeOwner,char=character,db=settings,
            overview=stock}
    end
    if liveScope and z~=nil and rawequal(body,UnitPosition) and rawequal(ownerMaps,C_Map) then
        saved.openPaintAt,saved.openPaintBody,saved.openPaintMaps=now,body,ownerMaps
        saved.openPaintX,saved.openPaintY,saved.openPaintZ,saved.openPaintWorld=px,py,z,world
    end
    if z==nil then return false end
    if saved.startedWithoutFloor then return true end
    if saved.floorZ~=nil then
        if world~=saved.floorWorld then return true end
        -- A lift can move only a few yards per sample. Keep the signed
        -- height reference within one small ground pocket instead of
        -- throwing away accumulated vertical motion on every paint.
        if (px-saved.floorX)^2+(py-saved.floorY)^2<=3^2 then
            return math.abs(z-saved.floorZ)>=RETRY_FLOOR_YARDS
        end
    end
    -- Horizontal movement starts a new reference; a hillside is not
    -- a floor change just because the total elevation difference is large.
    saved.floorZ,saved.floorWorld,saved.floorX,saved.floorY=z,world,px,py
    return false
end
local function sameFailedStart(failure,from,key)
    if key~=failure.key then return false end
    if not spatialFailure[failure.reason] then return true end
    local dx=(from.x-failure.from.x)*failure.width
    local dy=(from.y-failure.from.y)*failure.height
    if dx*dx+dy*dy>24^2 then return false end
    -- Search budget is tied to the old start surface for a manual pin.
    -- Keep the cooldown on the same floor, but retry a verified new floor.
    if failure.reason=="budget" and pinChangedFloor(failure) then return false end
    if floorSensitiveFailure[failure.reason] and (failure.originZ~=nil or failure.quest==WAYPOINT_ID) then
        local z,world=currentFloorSample()
        -- A refusal during loading used no known floor. Once the first
        -- real position arrives, retry this pin rather than waiting 18s.
        -- The new sample permits a fresh solve, not an unverified route.
        if z~=nil and (failure.originZ==nil and failure.quest==WAYPOINT_ID
            or failure.originZ~=nil and (world~=failure.originWorld
                or math.abs(z-failure.originZ)>=RETRY_FLOOR_YARDS)) then return false end
    end
    return true
end

local function walkingFaction(api)
    local side=safe(api and api.GetFactionContext)
    if finite(side) and (side==0 or side==1 or side==2) then return side end
end

local function sameRetryFaction(failure,api)
    return failure.faction==walkingFaction(api)
end

local function sameWaypointOwner(a,b)
    return rawequal(a.nativeOwner,b.nativeOwner) and rawequal(a.openOwner,b.openOwner)
        and a.nativeRawChart==b.nativeRawChart
end

-- A positively identified new waypoint source can recover from a stale
-- coordinate projection once. It is not evidence of a new walking surface
-- and does not bypass refusals such as unreachable, offmesh or budget.
local function retriesProjection(failure,owner,now)
    if not (failure and failure.quest==WAYPOINT_ID and failure.reason=="projection" and not failure.retriedProjection
        and owner and (owner.nativeOwner or owner.openOwner) and (failure.nativeOwner or failure.openOwner)) then return false end
    local scoped=failure.surveyedProjectionEpoch
    if scoped and scoped~=nativePinPlacementRevision then return false end
    if not rawequal(owner.nativeOwner,failure.nativeOwner) or not rawequal(owner.openOwner,failure.openOwner) then
        return not scoped
    end
    -- Same pin, same owner: release the cooldown once only after a
    -- positive round trip at the exact failed vertex. No blind solve and
    -- no repeated API scan while the client is still returning no chart.
    if owner.nativeRawChart~=failure.nativeRawChart then return false end
    local z,world,x,y=currentFloorSample()
    if z==nil or failure.originZ==nil or world~=failure.originWorld or math.abs(z-failure.originZ)>=RETRY_FLOOR_YARDS then
        return false
    end
    if failure.probeReady then return true end
    if type(failure.projectionReady)~="function" then return false end
    local at=failure.probeAt
    if not finite(now) or not finite(at) or now<at or now-at<.25 then return false end
    failure.probeAt=now
    if safe(failure.projectionReady,x,y,z,world,owner)==true then
        failure.probeReady,failure.projectionReady=true,nil
        return true
    end
    return false
end

local function exactDryRetryGoal(a,b)
    return a and b and a.map==b.map and a.x==b.x and a.y==b.y
end

local function ownsAutoDryPoint(quest,goal,owner)
    if not (owner and not owner.turnIn and not owner.stale
        and exactDryRetryGoal(owner.autoAuthority,goal) and AT.db and AT.db.enabled~=false
        and AT.db.autoFocus==true and AT.db.showQuestRoute~=false) then return false end
    local id,source=safe(AT.GetWalkingNavigationID)
    local seated=safe(UnitInVehicle,"player")
    return finite(id) and id==quest and clean(source) and source=="nearby"
        and clean(seated) and seated~=true and safe(InCombatLockdown)~=true
end

-- One bounded retry on a newly proved component with the same exact goal.
-- An automatic objective needs its own current sole native marker, never
-- another candidate drawn from the recorded backup list or a manual focus.
local function dryRetryScope(failure,from,goal,owner)
    if not (failure and failure.reason=="unreachable" and from and goal and owner
        and from.map==failure.map and goal.map==from.map) then return false end
    if failure.quest==WAYPOINT_ID then
        return (owner.nativeOwner or owner.openOwner) and sameWaypointOwner(failure,owner)
            and (not owner.nativeOwner or owner.nativeRawChart==goal.map)
    end
    return not failure.turnIn and exactDryRetryGoal(failure.autoAuthority,goal)
        and ownsAutoDryPoint(failure.quest,goal,owner)
end

local function readyDryRetry(failure,from,goal,owner)
    local ready=failure and failure.dryRetry
    if from and goal and ready and not ready.finished and (not ready.started or state and state.dryRetry==ready)
        and exactDryRetryGoal(ready.target,goal) then
        local dx=(ready.from.x-from.x)*failure.width
        local dy=(ready.from.y-from.y)*failure.height
        if dx*dx+dy*dy<=.1^2 and dryRetryScope(failure,from,goal,owner) then return ready end
    end
end

local function retriesDrySurface(failure,from,goal,owner,api,snapshot,now)
    if readyDryRetry(failure,from,goal,owner) then return true end
    if snapshot or not failure or failure.dryRetryUsed or not from
        or type(api.ObservePinnedDrySurface)~="function" then return false end
    local dx=(from.x-failure.from.x)*failure.width
    local dy=(from.y-failure.from.y)*failure.height
    if dx*dx+dy*dy<=4^2 or (failure.dryRetryProbes or 0)>=2 then return false end
    local last=failure.dryRetryAt or failure.probeAt
    -- Stay purely cached while the player is stationary or the proof quota
    -- is exhausted, before reading automatic focus, seat or combat again.
    if not finite(now) or not finite(last) or now-last<.25
        or not dryRetryScope(failure,from,goal,owner) then return false end
    failure.dryRetryAt,failure.dryRetryProbes=now,(failure.dryRetryProbes or 0)+1
    local check=safe(api.ObservePinnedDrySurface,failure,from,goal)
    if type(check)=="function" and failure.quest~=WAYPOINT_ID then
        local live=currentTargets(failure.quest,from.map,true)
        if live.key~=failure.key or #live.points~=1 or not ownsAutoDryPoint(failure.quest,goal,live) then return false end
    end
    if type(check)~="function" then return false end
    failure.dryRetryUsed=true
    failure.dryRetry={from=from,target=goal,current=check}
    return true
end

-- A native POI update can revalidate the one exact interrupted graph
-- vertex. Never try a new search because of a lookup gap, a clock tick,
-- an inferred goal, a hard terrain failure, or normal paint alone.
local function retriesAutoProjection(failure,from,goal,owner,snapshot)
    local proof=failure and failure.autoProjection
    if not proof or not from or not goal or proof.owner~=AT.char or C_Map~=proof.maps
        or from.map~=failure.map or goal.map~=from.map or not exactDryRetryGoal(failure.autoAuthority,goal)
        or not (proof.wake or proof.ready) then return false end
    local dx=(from.x-failure.from.x)*failure.width
    local dy=(from.y-failure.from.y)*failure.height
    if dx*dx+dy*dy>.20^2 or not ownsAutoDryPoint(failure.quest,goal,owner) then return false end
    local z,w,x,y=currentFloorSample()
    if not (finite(z) and finite(w) and finite(x) and finite(y)
        and w==failure.originWorld and z==failure.originZ
        and (x-failure.originWorldX)^2+(y-failure.originWorldY)^2<=.20^2) then return false end
    if proof.ready then return not proof.started or state and state.autoProjectionRetry==proof end
    if snapshot or (proof.probes or 0)>=2 then return false end
    proof.wake,proof.probes=nil,(proof.probes or 0)+1
    if safe(proof.current)~=true then return false end
    proof.current,proof.ready=nil,true
    return true
end

local function apiForWalking(from, quest, snapshot, key, targets, owner, diagnostic)
    local now=time()
    local lastFailure
    local function checked(api, road)
        if type(api) ~= "table" or api.version ~= 2 or not finite(api.minor) or api.minor < 7
            or type(api.EstimateWalks) ~= "function" or type(api.WalkPath) ~= "function"
            or type(api.NavVersion) ~= "function" then return end
        local failure=providerBackoff[api]
        if failure and failure.quest==quest and failure.map==from.map and failure.turnIn==isTurnIn(quest) and now<failure.untilTime and sameRetryFaction(failure,api) and sameFailedStart(failure,from,key)
            and not retriesProjection(failure,owner,now)
            and not (not road and targets and #targets==1 and retriesAutoProjection(failure,from,targets[1],owner,snapshot))
            and not (not road and targets and #targets==1 and retriesDrySurface(failure,from,targets[1],owner,api,snapshot,now)) then
            local fresh=nativeBudgetOwner
            local raw=owner and owner.directManualRaw
            if not diagnostic and not road and fresh and fresh.failure==failure and fresh.next and raw and owner.nativeOwner==fresh.next
                and nativeRoutingOwner==fresh.next and fresh.epoch==nativePinPlacementRevision
                and not (owner.stale or owner.openOwner or owner.nativeProjection)
                and owner.nativeRawChart==fresh.map and raw.map==fresh.map and raw.x==fresh.x and raw.y==fresh.y then
                -- This is a newly placed native pin, not a retry of the old one.
                -- Verify the same provider revision before retiring its old refusal.
                local ok, nav = pcall(api.NavVersion)
                local observed=nativeBudgetOwner==fresh
                if observed then nativeBudgetOwner=nil end
                if observed and ok and nav==fresh.nav and providerBackoff[api]==failure and nativeRoutingOwner==fresh.next
                    and fresh.epoch==nativePinPlacementRevision then
                    providerBackoff[api]=nil
                    return api,nav,road
                end
            end
            lastFailure=lastFailure or failure.reason
            return
        end
        local ok, nav = pcall(api.NavVersion)
        if ok and type(nav) == "string" and nav ~= "" then return api, nav, road end
    end
    local bundled,unverified
    if AT.GetBundledWalkingAPI then
        local goal=targets and #targets==1 and targets[1] or nil
        local raw=quest==WAYPOINT_ID and from and from.map==1444 and goal and goal.map==1444
            and owner and owner.nativeOwner and rawequal(owner.nativeOwner,nativeRoutingOwner)
            and not (owner.openOwner or owner.nativeProjection or owner.stale)
            and (snapshot and owner.directRestartEpoch==nativePinPlacementRevision and owner.directRestartRaw
                or not snapshot and owner.nativeRawChart==1444 and owner.directManualRaw)
        local prefix=raw and raw.map==1444 and raw.x==goal.x and raw.y==goal.y
        bundled,unverified=AT.GetBundledWalkingAPI(from,snapshot,goal,quest==WAYPOINT_ID,diagnostic,prefix)
    end
    local api,nav,road=checked(bundled,false)
    if api then return api,nav,road end
    if from.surveyedNarrowOrigin or from.autoReadyBody or from.autoExactExitGoal or from.manualTaxiPaint then return nil,nil,nil,lastFailure end
    if AT.GetRoadWalkingAPI then
        api,nav,road=checked(AT.GetRoadWalkingAPI(from),true)
        return api,nav,road,lastFailure
    end
    return api,nav,road,lastFailure,unverified
end

local function active(quest)
    return AT.db and AT.db.enabled ~= false and AT.db.showQuestRoute ~= false
        and AT.GetWalkingNavigationID()==quest
end

local function ownAutoQuest(quest,source)
    local id,mode=safe(AT.GetWalkingNavigationID)
    return finite(id) and id==quest and clean(mode) and mode==source
        and (mode=="nearby" or mode=="nearby-turn-in")
        and AT.db and AT.db.enabled~=false and AT.db.autoFocus==true and AT.db.showQuestRoute~=false
end

-- Stock tracking can acknowledge a new automatic quest before the native
-- waypoint exists. Wake only a cold entry, never refresh a healthy or
-- pending route because an unrelated stock tracker changed.
local function coldNativeScope(changed,updated)
    local cache=candidateCache
    local scope=cache and cache.coldNative
    if not scope or #cache.points~=0 or cache.stale or cache.turnIn
        or cache.quest==WAYPOINT_ID or state or lastPublished
        or scope.owner~=AT.char or scope.maps~=C_Map or scope.stock~=C_SuperTrack then return end
    local attempted=coldAutoNativeWake
    if attempted and attempted.quest==cache.quest and attempted.map==cache.map and attempted.owner==scope.owner then
        if attempted.spent or not ((changed and not attempted.changed) or (updated and not attempted.updated)) then return end
    end
    local now=time()
    if not finite(now) or now<cache.at or now-cache.at>2 then return end
    local stock=scope.stock
    local tracking=safe(stock and stock.IsSuperTrackingQuest)
    local id=safe(stock and stock.GetSuperTrackedQuestID)
    if not clean(tracking) or tracking~=true or not finite(id) or id~=cache.quest then return end
    return cache,scope
end

function AT.HasColdAutomaticNativeQuestRoute(changed,updated)
    return coldNativeScope(changed,updated)~=nil
end

function AT.WakeColdAutomaticNativeQuestRoute(changed,updated)
    local cache,scope=coldNativeScope(changed,updated)
    if not cache or not ownAutoQuest(cache.quest,"nearby") or travelSuspension()
        or safe(InCombatLockdown)==true or not verifiedOutdoors()
        or safe(C_Map.GetBestMapForUnit,"player")~=cache.map then return false end
    local q=C_QuestLog
    if not q or safe(q.IsOnQuest,cache.quest)~=true
        or safe(AT.IsQuestReadyForTurnIn,cache.quest)~=false then return false end
    if not coldAutoNativeWake or coldAutoNativeWake.quest~=cache.quest or coldAutoNativeWake.map~=cache.map
        or coldAutoNativeWake.owner~=scope.owner then
        coldAutoNativeWake={quest=cache.quest,map=cache.map,owner=scope.owner}
    end
    local attempted=coldAutoNativeWake
    attempted.changed,attempted.updated=attempted.changed or changed,attempted.updated or updated
    local function place(x,y)
        return finite(x) and finite(y) and x>=0 and y>=0 and x<=1 and y<=1 and (x~=0 or y~=0)
    end
    local x,y=safe(q.GetNextWaypointForMap,cache.quest,cache.map)
    local m,u,v=safe(q.GetNextWaypoint,cache.quest)
    if not (clean(x) and clean(y) and clean(m) and clean(u) and clean(v)) then return false end
    local localPoint,other=place(x,y),place(u,v)
    if not (localPoint or other) then
        -- A complete ordinary objective row can settle before either
        -- waypoint reader, but only for the authenticated first empty B.
        if updated and x==nil and y==nil and m==nil and u==nil and v==nil and switchedNativeGap then
            local receipt=switchedNativeGap
            local admitted,empty=wakeSwitchedPOI(receipt)
            if admitted then
                attempted.spent=true
                return true
            end
            if empty=="empty" and switchedNativeGap==receipt then attempted.emptySwitch=receipt end
        end
        return false
    end
    if other and (not finite(m) or m~=cache.map or localPoint and (math.abs(x-u)>.000001 or math.abs(y-v)>.000001))
        or candidateCache~=cache then return false end
    attempted.spent=true
    candidateCache=nil
    return true
end

-- A PATH_UPDATED with the same stock quest can name a new native goal while
-- the old one is still painted or solving. Scope the event to that exact
-- automatic job and let the existing authority/solver verify the replacement.
-- Credit can briefly leave only the independently verified recorded
-- alternatives. Their route has no warm native owner; keep one short
-- receipt for the exact retired native primary, not a fallback position.
local postCreditStockConflicts={"IsSuperTrackingCorpse","IsSuperTrackingUserWaypoint","IsSuperTrackingMapPin","IsSuperTrackingContent"}
local function postCreditContext(token,admitted,emptyPose,allowBody)
    local old=token and token.warmNative
    local now=time()
    if not old or old.generation~=warmNativeGeneration or not rawequal(old.owner,AT.char)
        or not rawequal(old.settings,AT.db) or not rawequal(old.maps,C_Map)
        or not rawequal(old.stock,C_SuperTrack) or not rawequal(old.log,C_QuestLog)
        or not finite(now) or now<token.at or (not admitted and now-token.at>.8)
        or not ownAutoQuest(token.quest,"nearby") or not verifiedOutdoors() or travelSuspension() then return end
    local _,build=safe(GetBuildInfo)
    local raw=safe(old.maps.GetBestMapForUnit,"player")
    local info=safe(old.maps.GetMapInfo,token.map)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not clean(build) or build~=old.build or not finite(raw) or raw~=token.map
        or not clean(info) or type(info)~="table" then return end
    local chart,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
    local side=safe(UnitFactionGroup,"player")
    if not finite(chart) or chart~=raw or not finite(kind) or kind~=zone
        or not finite(parent) or parent~=old.parent or not clean(side) or side~=old.side then return end
    local function off(fn,...)
        local v=safe(fn,...);return clean(v) and v==false
    end
    if not (off(IsSwimming) and off(IsFlying) and off(IsFalling) and off(UnitOnTaxi,"player")
        and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)) then return end
    local track,id=safe(old.stock.IsSuperTrackingQuest),safe(old.stock.GetSuperTrackedQuestID)
    local held,ready=safe(old.log.IsOnQuest,token.quest),safe(AT.IsQuestReadyForTurnIn,token.quest)
    if not clean(track) or track~=true or not finite(id) or id~=token.quest or not clean(held) or held~=true
        or not clean(ready) or ready~=false then return end
    local types=Enum and Enum.SuperTrackingType
    if types and types.Quest~=nil then
        local kind=safe(old.stock.GetHighestPrioritySuperTrackingType)
        if not clean(kind) or kind~=types.Quest then return end
    end
    for _,name in ipairs(postCreditStockConflicts) do
        local read=rawget(old.stock,name)
        if not clean(read) or type(read)=="function" and not off(read) then return end
    end
    local ok,pos=pcall(old.maps.GetPlayerMapPosition,raw,"player")
    if emptyPose then
        if not ok or not clean(pos) or pos~=nil then return end
        local read,x,y,z,w=pcall(UnitPosition,"player")
        return read and clean(x) and clean(y) and clean(z) and clean(w)
            and x==nil and y==nil and z==nil and w==nil or nil
    end
    if not ok or not clean(pos) then return end
    local bodyPos
    if pos==nil and allowBody and rawequal(token.latePoseBody,UnitPosition) then
        local city=safe(old.maps.IsCityMap,raw)
        if not clean(city) or city~=false then return end
        local _,world,x,y=currentFloorSample()
        if world~=(parent==1415 and 0 or 1) or not finite(x) or not finite(y) or x==0 and y==0 then return end
        local m,mapped=safe(old.maps.GetMapPosFromWorldPos,world,safe(CreateVector2D,x,y),raw)
        if not finite(m) or m~=raw or not clean(mapped) then return end
        pos,bodyPos=mapped,true
    end
    if not pos then return end
    local x,y=safe(function()return pos:GetXY()end)
    if goodPlace({map=raw,x=x,y=y}) and (x~=0 or y~=0) then return true,x,y,bodyPos end
end

local function rememberPostCredit(cache,primary)
    if not cache or cache.turnIn or cache.stale or cache.autoAuthority or cache.liveUnit or #cache.points==0
        or not primary or primary.map~=cache.map then return end
    local maps,stock,log=C_Map,C_SuperTrack,C_QuestLog
    if not maps or not stock or not log then return end
    local _,build=safe(GetBuildInfo)
    local side=safe(UnitFactionGroup,"player")
    local info=safe(maps.GetMapInfo,cache.map)
    local parent=clean(info) and type(info)=="table" and rawget(info,"parentMapID")
    if not clean(build) or build~="71139" and build~="71309" and build~="71346"
        or not clean(side) or side~="Alliance" and side~="Horde"
        or not finite(parent) or parent~=1414 and parent~=1415 then return end
    local token={postCredit=true,quest=cache.quest,map=cache.map,autoAuthority=primary,at=time(),
        warmNative={generation=warmNativeGeneration,owner=AT.char,settings=AT.db,maps=maps,
            stock=stock,log=log,build=build,parent=parent,side=side}}
    if not postCreditContext(token) then return end
    -- A failed/hidden reader or mixed native markers are not the explicit
    -- destination gap. The normal quest observer handles those states.
    local localOK,x,y=pcall(log.GetNextWaypointForMap,cache.quest,cache.map)
    local globalOK,m,u,v=pcall(log.GetNextWaypoint,cache.quest)
    local points=safe(log.GetQuestsOnMap,cache.map)
    if not (localOK and globalOK and clean(x) and clean(y) and clean(m) and clean(u) and clean(v)
        and x==nil and y==nil and m==nil and u==nil and v==nil
        and clean(points) and type(points)=="table" and #points<=256) then return end
    for _,p in ipairs(points) do
        if not clean(p) or type(p)~="table" then return end
        local id,starter=rawget(p,"questID"),rawget(p,"isQuestStart")
        if not finite(id) or not clean(starter) or id==cache.quest and starter~=true then return end
    end
    if candidateCache==cache then retiredObjectiveGap=token end
end

local function postCreditJob(job,token)
    return not job or job.quest==token.quest and (job.map or job.from and job.from.map)==token.map
        and not job.turnIn and not job.road and (not job.source or job.source=="nearby")
        and not exactDryRetryGoal(job.autoAuthority,token.autoAuthority)
end

-- Different-ID handoff: remember the first already loaded ordinary
-- objective list only if stock has not yet issued any native point for B.
local function switchedReadersMatch(t)
    local log,maps,stock=t.warmNative.log,t.warmNative.maps,t.warmNative.stock
    return rawequal(t.scoped,log.GetNextWaypointForMap) and rawequal(t.global,log.GetNextWaypoint)
        and rawequal(t.poi,log.GetQuestsOnMap) and rawequal(t.mapReader,maps.GetPlayerMapPosition)
        and rawequal(t.forward,maps.GetWorldPosFromMapPos) and rawequal(t.inverse,maps.GetMapPosFromWorldPos)
        and rawequal(t.ownerRead,stock.GetSuperTrackedQuestID) and rawequal(t.readyRead,log.ReadyForTurnIn)
end

local function switchedStockPoints(t,available)
    if not switchedReadersMatch(t) then return false end
    local localOK,x,y=pcall(t.scoped,t.quest,t.map)
    local globalOK,m,u,v=pcall(t.global,t.quest)
    if not (localOK and globalOK and clean(x) and clean(y) and clean(m) and clean(u) and clean(v)) then return false end
    local goal,packet,seen
    local empty=x==nil and y==nil and m==nil and u==nil and v==nil
    local initialList=available=="initial-list"
    local needsPOI=available=="poi" or available=="paired" or available=="either" or (initialList and empty)
    if available==true or available=="paired" or ((available=="either" or initialList) and not empty) then
        goal={map=m,x=x,y=y}
        if m~=t.map or x~=u or y~=v or not goodPlace(goal) or x==0 and y==0 then return false end
        packet="paired"
    elseif not empty then return false end
    local rows=safe(t.poi,t.map)
    if not clean(rows) or type(rows)~="table" or #rows>256 then return false end
    for _,p in ipairs(rows) do
        if not clean(p) or type(p)~="table" then return false end
        local id,start=rawget(p,"questID"),rawget(p,"isQuestStart")
        if not finite(id) or not clean(start) then return false end
        if id==t.quest and start~=true then
            local progress=rawget(p,"inProgress")
            local px,py=rawget(p,"x"),rawget(p,"y")
            if (not goal and not needsPOI) or start~=false or not clean(progress) or progress~=true
                or not finite(rawget(p,"mapID")) or rawget(p,"mapID")~=t.map
                or not finite(px) or not finite(py) then return false end
            for _,field in ipairs({"isHidden","isMapTransition","isMapIndicatorQuest","uiMapID"}) do
                local value=rawget(p,field)
                if not clean(value) or value~=nil and value~=(field=="uiMapID" and t.map or false) then return false end
            end
            if needsPOI then
                -- Only the documented stock objective marker, not a
                -- map indicator, starter, ambiguous projection or hint.
                if rawget(p,"isMapIndicatorQuest")~=false or t.uniquePOI and seen then return false end
                if not goal then goal={map=t.map,x=px,y=py};packet="poi" end
                seen=true
            end
            if px~=goal.x or py~=goal.y or not goodPlace(goal) or px==0 and py==0 then return false end
        end
    end
    if needsPOI then
        if seen then return goal,packet end
        if empty then return nil,"empty" end
        return false
    end
    return goal or true,packet
end

local function noteSwitchedFallback(c)
    local t=switchedNativeGap
    if not t then return end
    local now=time()
    if not finite(now) or now<t.at or now-t.at>.8 then switchedNativeGap=nil;return end
    if t.initial or t.empty then return end
    if c.quest~=t.quest or c.map~=t.map or c.turnIn or c.stale or c.autoAuthority
        or c.liveUnit or #c.points>48
        or not postCreditContext(t) or not switchedStockPoints(t,false) then switchedNativeGap=nil;return end
    if #c.points==0 and c.coldNative then t.empty=c
    elseif #c.points>0 then t.initial=c.points end
end

local function switchedDryGround(t,goal,admitted,allowBody)
    local scene,x,y,bodyPos=postCreditContext(t,admitted,false,allowBody)
    local z,world,bx,by=currentFloorSample()
    if not scene or world~=(t.warmNative.parent==1415 and 0 or 1) then return false end
    local maps=t.warmNative.maps
    local function reciprocal(p)
        local w,pos=safe(maps.GetWorldPosFromMapPos,t.map,safe(CreateVector2D,p.x,p.y))
        local a,b=safe(function()return pos:GetXY()end)
        if not finite(w) or w~=world or not finite(a) or not finite(b) then return end
        local m,back=safe(maps.GetMapPosFromWorldPos,w,pos,t.map)
        local u,v=safe(function()return back:GetXY()end)
        if not finite(m) or m~=t.map or not finite(u) or not finite(v) or math.abs(u-p.x)>.000001 or math.abs(v-p.y)>.000001 then return end
        return a,b
    end
    local from={map=t.map,x=x,y=y}
    local u,v=reciprocal(from)
    local confirmed=u and (u-bx)^2+(v-by)^2<=(bodyPos and .1 or .5)^2 and reciprocal(goal)~=nil
        and safe(AT.IsRecoveredWaypointOriginGround,from,world,bx,by,z)==true
        and safe(AT.IsBundledColdOutdoorPin,goal,world)==true
    if confirmed and bodyPos then
        -- Don't mix a newly readable direct vector into this exact
        -- body projection; normal walking may then revalidate it.
        local ok,current=pcall(maps.GetPlayerMapPosition,t.map,"player")
        if not ok or not clean(current) or current~=nil then return false end
    end
    return confirmed
end

local function switchCanonicalObjective(t,goal)
    local observed=safe(AT.GetObservedQuestObjectiveSpots,t.quest,t.map,false,false,true)
    if not clean(observed) or type(observed)~="table" or #observed>48 then return false end
    for _,p in ipairs(observed) do
        if p[1]==t.map and p[2]==goal.x and p[3]==goal.y then return true end
    end
    return false
end

-- An ordinary tracking callback may already have consumed the empty
-- waypoint probe. A first scoped stock POI is separate positive evidence,
-- not a retry of that prior waypoint reader or a departure guess.
local function switchedQuestUsable(t)
    local log=t.warmNative.log
    return safe(log.IsFailed,t.quest)==false and safe(log.IsQuestDisabledForSession,t.quest)==false
end

wakeSwitchedPOI=function(t,allowPaired,waypointOnly)
    local c=candidateCache
    if t~=switchedNativeGap or not c or t.empty~=c or not c.coldNative or c.stale or c.turnIn
        or #c.points~=0 or state or lastPublished or not postCreditContext(t) then return false end
    if not switchedQuestUsable(t) then return false end
    local goal,packet=switchedStockPoints(t,waypointOnly and "paired" or allowPaired and "either" or "poi")
    if not goal then return false,packet end
    if not switchedDryGround(t,goal) or not switchCanonicalObjective(t,goal)
        or switchedNativeGap~=t or candidateCache~=c then return false end
    local function still()
        return switchedNativeGap==t and not state and not lastPublished and postCreditContext(t) and switchedQuestUsable(t)
            and exactDryRetryGoal(switchedStockPoints(t,packet),goal) and switchedDryGround(t,goal)
            and switchCanonicalObjective(t,goal)
    end
    local fresh=currentTargets(t.quest,t.map,true,{cache=c,point=goal,revalidate=still})
    if fresh then fresh.firstSwitchPOI={scope=t,point=goal,packet=packet} end
    switchedNativeGap=nil
    return fresh~=nil
end

local function wakeSwitchedNative(t,waypointOnly)
    local c=candidateCache
    if t~=switchedNativeGap or not t.initial or not c or c.quest~=t.quest or c.map~=t.map
        or c.turnIn or c.stale or c.liveUnit or not postCreditContext(t) then return false end
    -- An already available authored list can also precede Blizzard's first
    -- typed objective. Absent waypoint readers cannot authorize this
    -- replacement without that exact current, non-projected POI.
    local readMode=waypointOnly and "paired" or "initial-list"
    local goal,packet=switchedStockPoints(t,readMode)
    if not goal then return false end
    local poiOnly=packet=="poi"
    local certificate=waypointOnly and "paired" or poiOnly and "initial-list-poi"
    if certificate and not switchedQuestUsable(t) then return false end
    if c.autoAuthority and not exactDryRetryGoal(c.autoAuthority,goal) then return false end
    local wasObserved
    for _,p in ipairs(t.initial) do
        if exactDryRetryGoal(p,goal) then wasObserved=true;break end
    end
    if not wasObserved or not switchedDryGround(t,goal) then return false end
    if not switchCanonicalObjective(t,goal) or switchedNativeGap~=t or candidateCache~=c then return false end
    if lastPublished and exactDryRetryGoal(lastPublished.target,goal) and state and state.path==lastPublished.path then
        switchedNativeGap=nil -- the exact current goal already has a signed route
        return false
    end
    local function still()
        if switchedNativeGap~=t or not postCreditContext(t) then return false end
        return (not certificate or switchedQuestUsable(t))
            and exactDryRetryGoal(switchedStockPoints(t,waypointOnly and "paired" or poiOnly and "poi" or true),goal)
    end
    local fresh=currentTargets(t.quest,t.map,true,{cache=c,point=goal,revalidate=still})
    if not fresh then
        switchedNativeGap=nil
        return false
    end
    if certificate then fresh.firstSwitchPOI={scope=t,point=goal,packet=certificate} end
    -- The authored fallback may also be a backup in the native shortlist.
    -- Do not reuse that older in-flight or completed job for the new goal.
    switchedNativeGap=nil
    clear()
    lastPublished,lastRouteProgress=nil,nil
    return true
end

-- Neither position nor the new native destination existed while Auto
-- switched, so no ordinary target census could claim this handoff.
function AT.GetEmptyAutomaticFocusPoseToken(prior,quest,map)
    local t=switchedNativeGap
    if not t or t.prior~=prior or t.quest~=quest or t.map~=map or t.initial or t.empty
        or candidateCache or state or lastPublished or not switchedQuestUsable(t)
        or not postCreditContext(t,false,true) then return end
    local point,why=switchedStockPoints(t,"poi")
    if not point and why=="empty" and switchedNativeGap==t then
        t.latePoseBody=UnitPosition
        return t
    end
end

function AT.PrimeLateAutomaticFocusPoseTarget(t,point,bodyOnly)
    if not t or switchedNativeGap~=t or candidateCache or state or lastPublished or t.initial or t.empty then return false end
    local function still()
        return switchedNativeGap==t and rawequal(t.latePoseBody,UnitPosition)
            and not candidateCache and not state and not lastPublished and switchedQuestUsable(t) and exactDryRetryGoal(switchedStockPoints(t,"paired"),point)
            and switchedDryGround(t,point,false,bodyOnly) and switchCanonicalObjective(t,point)
    end
    if not still() then return false end
    local fresh=currentTargets(t.quest,t.map,true,{point=point,revalidate=still})
    switchedNativeGap=nil
    if not fresh then return false end
    fresh.firstSwitchPOI={scope=t,point=point,packet="paired",latePose=true,bodyOnly=bodyOnly==true or nil}
    return true
end

function AT.GetWarmAutomaticNativeQuestRouteToken(waypointOnly)
    local c=candidateCache
    if not waypointOnly then
        local job=state or lastPublished
        if c and c.warmNative and job and not job.turnIn and not job.road and job.quest==c.quest
            and exactDryRetryGoal(job.autoAuthority,c.autoAuthority) then return c end
        local token=retiredObjectiveGap
        if token and c and job and not token.attempted and not c.turnIn and not c.stale
            and c.quest==token.quest and c.map==token.map and postCreditJob(job,token) then
            local now=time()
            if finite(now) and now>=token.at and now-token.at<=.8 then return token end
            retiredObjectiveGap=nil
        end
    end
    local switch=switchedNativeGap
    if switch and c and c.quest==switch.quest and c.map==switch.map and not c.turnIn and not c.stale
        and (switch.initial or switch.empty==c and not state and not lastPublished) then
        local now=time()
        if finite(now) and now>=switch.at and now-switch.at<=.8 then return switch end
        switchedNativeGap=nil
    end
end

-- Same automatic quest, new objective. A typed native POI can settle
-- before either waypoint reader. Do not extend cold/different-ID, manual,
-- cross-chart, credit-retired or pending-job authority to this case.
local function wakeWarmPOI(expected,current,job)
    local old=expected.autoAuthority
    local claim=expected.warmNative
    local maps,log,stock=claim.maps,claim.log,claim.stock
    local now=time()
    local p=job and job.path
    if not (expected==current and not expected.stale and not expected.turnIn and old and old.map==expected.map
        and finite(now) and now>=expected.at and now-expected.at<=.8 and job and job==state and not job.cancel
        and job.source=="nearby" and p and lastPublished and lastPublished.path==p and not job.road and not job.turnIn
        and exactDryRetryGoal(job.best,old) and exactDryRetryGoal(lastPublished.target,old)
        and p.roadAware==false and not (p.signedAlternative or p.surveyedNarrowOrigin or p.measuredFloorOrigin
            or p.verifiedDryFeeder or p.caveStaging or p.questSurveyPhase or p.verifiedTurnInApproach
            or p.durotarFloorArc or p.teldrassilFloorArc or p.observedApproach or p.nearbyApproach
            or p.gromgolApproach or p.freewindApproach)) then return false end
    local _,build=safe(GetBuildInfo)
    local world=job.originWorld
    if not (clean(build) and (build=="71139" or build=="71309" or build=="71346")
        and (world==0 or world==1) and (claim.side=="Alliance" or claim.side=="Horde")) then return false end
    local root=world==0 and 1415 or 1414
    local t={quest=expected.quest,map=expected.map,at=now,uniquePOI=true,warmNative={
        generation=claim.generation,owner=claim.owner,settings=claim.settings,
        maps=maps,stock=stock,log=log,side=claim.side,build=build,parent=root},
        scoped=log.GetNextWaypointForMap,global=log.GetNextWaypoint,poi=log.GetQuestsOnMap,
        mapReader=maps.GetPlayerMapPosition,forward=maps.GetWorldPosFromMapPos,inverse=maps.GetMapPosFromWorldPos,
        ownerRead=stock.GetSuperTrackedQuestID,readyRead=log.ReadyForTurnIn}
    local api,addon=OpenMapAPI,OpenMap
    if not clean(api) or not clean(addon) then return false end
    local resolve,module,read,version
    if api~=nil or addon~=nil then
        if type(api)~="table" or type(addon)~="table" or not finite(api.version) or api.version<7
            or not clean(api.major) or api.major~=1 then return false end
        version,resolve=api.version,addon.GetModule
        module=safe(resolve,addon,"worldmap",true)
        if not clean(module) or type(module)~="table" then return false end
        read=module.WaypointPoint
        if not clean(read) or type(read)~="function" then return false end
    end
    local has,get=maps.HasUserWaypoint,maps.GetUserWaypoint
    local best,body,hit,info,city,vector=maps.GetBestMapForUnit,UnitPosition,maps.GetMapInfoAtPosition,
        maps.GetMapInfo,maps.IsCityMap,CreateVector2D
    local generation=nativePinPlacementRevision
    local function identities()
        return rawequal(maps,C_Map) and generation==nativePinPlacementRevision
            and rawequal(has,maps.HasUserWaypoint) and rawequal(get,maps.GetUserWaypoint)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(body,UnitPosition)
            and rawequal(hit,maps.GetMapInfoAtPosition) and rawequal(info,maps.GetMapInfo)
            and rawequal(city,maps.IsCityMap) and rawequal(vector,CreateVector2D)
            and rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
            and (not module or finite(api.version) and api.version==version and clean(api.major) and api.major==1
                and rawequal(resolve,addon.GetModule) and rawequal(read,module.WaypointPoint))
            and rawequal(claim.owner,AT.char) and rawequal(claim.settings,AT.db) and switchedReadersMatch(t)
    end
    local function freePin()
        if not identities() then return false end
        if module then
            if not rawequal(safe(resolve,addon,"worldmap",true),module) then return false end
            local ok,m,x,y,owns=pcall(read)
            if not (ok and clean(m) and m==nil and clean(x) and x==nil and clean(y) and y==nil
                and clean(owns) and (owns==nil or owns==false)) then return false end
        end
        local ok,seen=pcall(has)
        local clear,raw=pcall(get)
        return ok and clean(seen) and seen==false and clear and clean(raw) and raw==nil and identities()
    end
    local function typed(row,id,kind,up)
        local a,b,c
        if clean(row) and type(row)=="table" then a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID") end
        return finite(a) and a==id and finite(b) and b==kind and finite(c) and c==up
    end
    local function currentGround()
        local kinds=Enum and Enum.UIMapType
        local urban=safe(city,t.map)
        local bx,by,z,w=safe(body,"player")
        if not (clean(urban) and urban==false and finite(bx) and finite(by) and finite(z) and finite(w) and w==world
            and typed(safe(info,root),root,kinds and kinds.Continent or 2,947)) then return false end
        local id,v=safe(t.inverse,w,safe(vector,bx,by),root)
        local u,k=safe(function()return v:GetXY()end)
        if not (finite(id) and id==root and goodPlace({map=id,x=u,y=k}) and (u~=0 or k~=0)) then return false end
        local W,r=safe(t.forward,root,v)
        local x,y=safe(function()return r:GetXY()end)
        return finite(W) and W==w and finite(x) and finite(y) and (x-bx)^2+(y-by)^2<=.10^2
            and typed(safe(hit,root,u,k),t.map,kinds and kinds.Zone or 3,root)
    end
    local function current(goal)
        if not (freePin() and switchedQuestUsable(t) and switchedDryGround(t,goal)
            and currentGround() and switchCanonicalObjective(t,goal)
            and exactDryRetryGoal(switchedStockPoints(t,"poi"),goal)) then return false end
        return freePin() and postCreditContext(t)
    end
    if not (freePin() and postCreditContext(t) and switchedQuestUsable(t)) then return false end
    local goal=switchedStockPoints(t,"poi")
    if not goal or exactDryRetryGoal(goal,old)
        or candidateCache~=expected or state~=job or job.path~=p then return false end
    local function revalidate()
        return candidateCache==expected and state==job and job.path==p and current(goal)
    end
    local fresh=currentTargets(t.quest,t.map,true,{cache=expected,point=goal,revalidate=revalidate})
    if not fresh then return false end
    fresh.firstSwitchPOI={scope=t,point=goal,packet="poi",warmPOI=current}
    clear()
    lastPublished,lastRouteProgress=nil,nil
    return true
end

-- No extra sampling on ordinary polls. Only the tagged credit callback
-- can wake the exact published stock-owned route ahead of the usual census.
function AT.WakeTypedCreditWatchRoute(c)
    local id,map=c and c.quest,c and c.map
    local tanaris=id==654 and map==1446
    if not tanaris and safe(AT.HasVerifiedPairedWatchAdvance,id,map)~=true then return false end
    local old=c and c.autoAuthority
    local job=lastPublished
    local claim=c and c.warmNative
    local now=time()
    if not (c and c==candidateCache and not (c.turnIn or c.stale)
        and old and old.map==map and job and job.path and not job.road and job.quest==id
        and exactDryRetryGoal(job.autoAuthority,old) and exactDryRetryGoal(job.target,old)
        and claim and claim.generation==warmNativeGeneration and rawequal(claim.owner,AT.char)
        and rawequal(claim.settings,AT.db) and rawequal(claim.maps,C_Map)
        and rawequal(claim.stock,C_SuperTrack) and rawequal(claim.log,C_QuestLog)
        and finite(now) and now>=c.at and now-c.at<=.8) then return false end
    local scope,method=state,tanaris and AT.ReadTanarisSamplingAdvance or AT.ReadVerifiedPairedWatchAdvance
    local function currentMethod()
        return tanaris and AT.ReadTanarisSamplingAdvance or AT.ReadVerifiedPairedWatchAdvance
    end
    local function current()
        local _,build=safe(GetBuildInfo)
        local side=safe(UnitFactionGroup,"player")
        if not clean(C_SuperTrack) or type(C_SuperTrack)~="table" then return false end
        for _,name in ipairs(postCreditStockConflicts) do
            local reader=rawget(C_SuperTrack,name)
            if not clean(reader) or type(reader)=="function" and safe(reader)~=false then return false end
        end
        local types=Enum and Enum.SuperTrackingType
        if types and types.Quest~=nil then
            local kind=safe(C_SuperTrack.GetHighestPrioritySuperTrackingType)
            if not clean(kind) or kind~=types.Quest then return false end
        end
        return rawequal(candidateCache,c) and rawequal(lastPublished,job) and rawequal(state,scope)
            and rawequal(method,currentMethod())
            and rawequal(claim.owner,AT.char) and rawequal(claim.settings,AT.db)
            and rawequal(claim.maps,C_Map) and rawequal(claim.stock,C_SuperTrack) and rawequal(claim.log,C_QuestLog)
            and warmNativeGeneration==claim.generation and ownAutoQuest(id,"nearby")
            and clean(build) and (build=="71139" or build=="71309" or build=="71346")
            and clean(side) and side==claim.side and (side=="Horde" or side=="Alliance")
            and safe(C_Map.GetBestMapForUnit,"player")==map and verifiedOutdoors()
            and safe(InCombatLockdown)==false and not travelSuspension()
            and clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
            and clean(MapWiseAPI) and MapWiseAPI==nil and safe(AT.HasPriorityWaypoint)==false
    end
    if not current() then return false end
    if tanaris then
        local point=safe(method,old)
        if not point or safe(AT.IsBundledColdOutdoorPin,point,1)~=true or not current() then return false end
        return currentTargets(id,map,true,{cache=c,point=point,revalidate=current})~=nil
    end
    local maps=C_Map
    local pos,forward,inv,vector=maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,CreateVector2D
    local body,info,ground,endpoint=UnitPosition,maps.GetMapInfo,AT.IsRecoveredWaypointOriginGround,AT.IsBundledColdOutdoorPin
    local read,has=maps.GetUserWaypoint,maps.HasUserWaypoint
    local z,w,bx,by=currentFloorSample()
    if not finite(z) or (w~=0 and w~=1) then return false end
    local xy=safe(pos,map,"player")
    local u,v=safe(function()return xy:GetXY() end)
    local from={map=map,x=u,y=v}
    if not goodPlace(from) or u==0 and v==0 then return false end
    local function off(fn,...)
        local value=safe(fn,...)
        return clean(value) and value==false
    end
    local function floorCurrent(goal)
        if not current() or not rawequal(pos,maps.GetPlayerMapPosition) or not rawequal(forward,maps.GetWorldPosFromMapPos)
            or not rawequal(inv,maps.GetMapPosFromWorldPos) or not rawequal(vector,CreateVector2D)
            or not rawequal(body,UnitPosition) or not rawequal(info,maps.GetMapInfo)
            or not rawequal(ground,AT.IsRecoveredWaypointOriginGround) or not rawequal(endpoint,AT.IsBundledColdOutdoorPin)
            or not rawequal(read,maps.GetUserWaypoint) or not rawequal(has,maps.HasUserWaypoint)
            or not off(IsSwimming) or not off(IsFlying) or not off(IsFalling)
            or not off(UnitInVehicle,"player") or not off(UnitOnTaxi,"player")
            or not off(UnitIsDeadOrGhost,"player") then return false end
        local readable,native=pcall(read)
        if not readable or not clean(native) or native~=nil or not off(has) then return false end
        local p=safe(pos,map,"player")
        local a,b=safe(function()return p:GetXY() end)
        local zz,ww,xx,yy=currentFloorSample()
        if not (finite(a) and finite(b) and a==u and b==v and finite(zz) and finite(ww) and ww==w and math.abs(zz-z)<=.12
            and (xx-bx)^2+(yy-by)^2<=.10^2) then return false end
        local row=safe(info,map)
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        if not (clean(row) and type(row)=="table" and finite(rawget(row,"mapID")) and rawget(row,"mapID")==map
            and finite(rawget(row,"mapType")) and rawget(row,"mapType")==zone and finite(rawget(row,"parentMapID"))
            and rawget(row,"parentMapID")== (w==0 and 1415 or 1414)) then return false end
        local W,at=safe(forward,map,p)
        local x,y=safe(function()return at:GetXY() end)
        local m,back=safe(inv,w,safe(vector,bx,by),map)
        local ix,iy=safe(function()return back:GetXY() end)
        return finite(x) and finite(y) and finite(W) and W==w and (x-bx)^2+(y-by)^2<=.10^2
            and finite(m) and m==map and finite(ix) and finite(iy) and math.abs(ix-u)<=1e-6 and math.abs(iy-v)<=1e-6
            and safe(ground,from,w,bx,by,z)==true and safe(endpoint,goal,w)==true and current()
            and rawequal(read,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
    end
    local point=safe(method,id,old)
    if not point or not floorCurrent(point) then return false end
    local function revalidate()
        return floorCurrent(point) and exactDryRetryGoal(safe(method,id,old),point) and current()
    end
    return currentTargets(id,map,true,{cache=c,point=point,revalidate=revalidate})~=nil
end

-- Borrow no destination from the WATCH notification. This receipt only
-- allows a subsequent ordinary WAYPOINT notice to use the existing
-- signed credit proof while the same painted native route still owns it.
function AT.CaptureEmptyTypedCreditWatch(c,path,at)
    local id,map=c and c.quest,c and c.map
    local tanaris=id==654 and map==1446
    if not tanaris and safe(AT.HasVerifiedPairedWatchAdvance,id,map)~=true then return end
    local claim=c and c.warmNative
    local old=c and c.autoAuthority
    local job,last=state,lastPublished
    if not (claim and old and old.map==map and path and path.roadAware==false
        and job and not job.road and not job.turnIn and job.quest==id and job.path==path
        and last and last.path==path and last.quest==id
        and exactDryRetryGoal(job.autoAuthority,old) and exactDryRetryGoal(last.target,old)
        and not (c.turnIn or c.stale) and c==candidateCache and finite(at)) then return end
    local maps,log,stock=claim.maps,claim.log,claim.stock
    local _,build=safe(GetBuildInfo)
    local info=safe(maps.GetMapInfo,map)
    local parent=clean(info) and type(info)=="table" and rawget(info,"parentMapID")
    if not (clean(build) and (build=="71139" or build=="71309" or build=="71346")
        and finite(parent) and (parent==1414 or parent==1415)) then return end
    local t={quest=id,map=map,at=at,warmNative={generation=claim.generation,owner=claim.owner,
        settings=claim.settings,maps=maps,stock=stock,log=log,side=claim.side,build=build,parent=parent},
        scoped=log.GetNextWaypointForMap,global=log.GetNextWaypoint,poi=log.GetQuestsOnMap,
        mapReader=maps.GetPlayerMapPosition,forward=maps.GetWorldPosFromMapPos,inverse=maps.GetMapPosFromWorldPos,
        ownerRead=stock.GetSuperTrackedQuestID,readyRead=log.ReadyForTurnIn}
    local pose,read,has,body,vector=maps.GetBestMapForUnit,maps.GetUserWaypoint,maps.HasUserWaypoint,UnitPosition,CreateVector2D
    local infoRead,ground,method,epoch=maps.GetMapInfo,AT.IsRecoveredWaypointOriginGround,
        AT.WakeTypedCreditWatchRoute,nativePinPlacementRevision
    local function current()
        local now=time()
        if not (candidateCache==c and state==job and job.path==path and lastPublished==last and last.path==path
            and c.autoAuthority==old and exactDryRetryGoal(last.target,old)
            and finite(now) and now>=at and now-at<.22 and now>=c.at and now-c.at<=.8
            and epoch==nativePinPlacementRevision and clean(nativeRoutingOwner) and nativeRoutingOwner==nil
            and clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
            and clean(MapWiseAPI) and MapWiseAPI==nil and rawequal(infoRead,maps.GetMapInfo)
            and rawequal(body,UnitPosition) and rawequal(vector,CreateVector2D) and rawequal(pose,maps.GetBestMapForUnit)
            and rawequal(read,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
            and rawequal(ground,AT.IsRecoveredWaypointOriginGround) and rawequal(method,AT.WakeTypedCreditWatchRoute)
            and switchedReadersMatch(t) and postCreditContext(t)) then return false end
        local ok,p=pcall(read)
        local present=safe(has)
        return ok and clean(p) and p==nil and clean(present) and present==false
            and epoch==nativePinPlacementRevision and safe(AT.HasPriorityWaypoint)==false
    end
    local function supportedBody()
        local pos=safe(t.mapReader,map,"player")
        local u,v=safe(function()return pos:GetXY() end)
        local x,y,z,w=safe(body,"player")
        if not (goodPlace({map=map,x=u,y=v}) and (u~=0 or v~=0)
            and finite(x) and finite(y) and finite(z) and finite(w) and w==(parent==1415 and 0 or 1)) then return false end
        local W,p=safe(t.forward,map,pos)
        local a,b=safe(function()return p:GetXY()end)
        local m,q=safe(t.inverse,w,safe(vector,x,y),map)
        local qx,qy=safe(function()return q:GetXY()end)
        if not (finite(W) and W==w and finite(a) and finite(b) and (a-x)^2+(b-y)^2<=.10^2
            and finite(m) and m==map and finite(qx) and finite(qy)
            and math.abs(qx-u)<=1e-6 and math.abs(qy-v)<=1e-6
            and safe(ground,{map=map,x=u,y=v},w,x,y,z)==true) then return false end
        local X,Y,Z,world=safe(body,"player")
        return finite(X) and finite(Y) and finite(Z) and finite(world) and world==w
            and (X-x)^2+(Y-y)^2<=.10^2 and math.abs(Z-z)<=.20
    end
    if not current() or not supportedBody() then return end
    local localOK,x,y=pcall(t.scoped,id,map)
    local globalOK,m,u,v=pcall(t.global,id)
    local poiOK,rows=pcall(t.poi,map)
    if not (localOK and globalOK and poiOK and clean(x) and x==nil and clean(y) and y==nil
        and clean(m) and m==nil and clean(u) and u==nil and clean(v) and v==nil
        and clean(rows) and type(rows)=="table" and #rows<=256) then return end
    for _,p in ipairs(rows) do
        if not clean(p) or type(p)~="table" then return end
        local quest,starter=rawget(p,"questID"),rawget(p,"isQuestStart")
        if not finite(quest) or not clean(starter) or quest==id and starter~=true then return end
    end
    if not current() then return end
    local used
    return function()
        if used then return false end
        used=true
        if not current() or not supportedBody() or not current() then return false end
        -- The existing exact typed reader independently checks A credit
        -- and the currently paired, still-pending B before any commit.
        return safe(method,c)==true
    end
end

-- Keep the pre-existing private entry point for the Field Sampling fixtures.
function AT.WakeTanarisSamplingWatchRoute(c)
    return c and c.quest==654 and AT.WakeTypedCreditWatchRoute(c) or false
end

function AT.WakeWarmAutomaticNativeQuestRoute(expected,waypointOnly)
    if waypointOnly then
        -- The QuestLog notification carries no owner or point. Its only
        -- accepted authority is the exact live different-ID receipt and
        -- agreement of both waypoint readers with the typed B objective.
        if not expected or expected~=switchedNativeGap or not expected.newFocus then return false end
        if expected.empty then return wakeSwitchedPOI(expected,false,true) end
        return wakeSwitchedNative(expected,true)
    end
    if expected and expected.newFocus then
        if expected.empty then
            -- An empty PATH event may have already used the one ordinary
            -- reader wake. Let one later complete paired packet establish
            -- this same still-cold focus; never retry merely missing data.
            local tried=coldAutoNativeWake
            return wakeSwitchedPOI(expected,tried and not tried.spent and tried.emptySwitch==expected)
        end
        return wakeSwitchedNative(expected)
    end
    local scope=expected and expected.warmNative
    local resumed=expected and expected.postCredit
    if not scope or scope.generation~=warmNativeGeneration or scope.owner~=AT.char or scope.settings~=AT.db
        or scope.maps~=C_Map or scope.stock~=C_SuperTrack or scope.log~=C_QuestLog then
        if resumed and retiredObjectiveGap==expected then retiredObjectiveGap=nil end
        return false
    end
    local current=candidateCache
    local job=state or lastPublished
    local q,stock,id=scope.log,scope.stock,expected.quest
    local now=time()
    if not current or (not resumed and not current.autoAuthority) or current.quest~=id or current.map~=expected.map
        or not finite(now) or now<expected.at or now-expected.at>2 or not q then return false end
    if resumed then
        if retiredObjectiveGap~=expected or expected.attempted then return false end
        if not ownAutoQuest(id,"nearby") then retiredObjectiveGap=nil;return false end
    end
    local tracking,selected=safe(stock and stock.IsSuperTrackingQuest),safe(stock and stock.GetSuperTrackedQuestID)
    if not clean(tracking) or tracking~=true or not finite(selected) or selected~=id then
        if resumed then retiredObjectiveGap=nil end
        return false
    end
    local exposed,mx,my=pcall(q.GetNextWaypointForMap,id,expected.map)
    if not exposed or not clean(mx) or not clean(my) then return false end
    local globalOnly=mx==nil and my==nil
    local m,x,y
    local function readGlobal()
        if resumed then return pcall(q.GetNextWaypoint,id) end
        return true,safe(q.GetNextWaypoint,id)
    end
    if globalOnly then
        -- The chart reader may return nothing while stock already names
        -- the next waypoint on that same chart. Don't treat an error,
        -- partial, hidden, sentinel or cross-chart sample as that gap.
        local ok
        ok,m,x,y=readGlobal()
        if not resumed and ok and clean(m) and m==nil and clean(x) and x==nil and clean(y) and y==nil then
            return wakeWarmPOI(expected,current,job)
        end
        if not ok or not finite(m) or m~=expected.map then return false end
        mx,my=x,y
    end
    local old=expected.autoAuthority
    if not finite(mx) or not finite(my) or mx<0 or my<0 or mx>1 or my>1 or mx==0 and my==0
        or mx==old.x and my==old.y then return false end
    -- A stable chart point still stops before the global/candidate queries.
    if not ownAutoQuest(id,"nearby") or travelSuspension() or safe(InCombatLockdown)~=false
        or not verifiedOutdoors() or safe(C_Map.GetBestMapForUnit,"player")~=expected.map then return false end
    local held,ready=safe(q.IsOnQuest,id),safe(AT.IsQuestReadyForTurnIn,id)
    if not clean(held) or held~=true or not clean(ready) or ready~=false then return false end
    local point={map=expected.map,x=mx,y=my}
    if not globalOnly then
        local ok
        ok,m,x,y=readGlobal()
        if not ok then return false end
    end
    if not (clean(m) and clean(x) and clean(y)) or (m~=nil or x~=nil or y~=nil)
        and not exactDryRetryGoal(point,{map=m,x=x,y=y}) then return false end
    if safe(UnitFactionGroup,"player")~=scope.side or (scope.side~="Alliance" and scope.side~="Horde") then return false end
    if candidateCache~=current or not ownAutoQuest(id,"nearby") then return false end
    if resumed then
        if not postCreditContext(expected) or not postCreditJob(state,expected)
            or not postCreditJob(lastPublished,expected) then retiredObjectiveGap=nil;return false end
        -- Credit must still be current. Never return to the retired leg,
        -- or make an unrelated stock projection into route authority.
        local credit=safe(AT.IsCompletedNativeQuestObjectivePoint,id,old.map,old.x,old.y)
        if not clean(credit) or credit~=true then retiredObjectiveGap=nil;return false end
        if current.autoAuthority and not exactDryRetryGoal(current.autoAuthority,point) then return false end
        -- At most one full current-source inspection for this handoff.
        -- The ordinary POI observer remains responsible for ambiguous data.
        expected.attempted=true
        local function revalidate()
            return retiredObjectiveGap==expected and postCreditContext(expected)
                and postCreditJob(state,expected) and postCreditJob(lastPublished,expected)
        end
        if not currentTargets(id,expected.map,true,{cache=current,point=point,revalidate=revalidate}) then return false end
        retiredObjectiveGap=nil
        if lastPublished and exactDryRetryGoal(lastPublished.target,point)
            and (not state or state.path==lastPublished.path) then return false end
        -- The verified fallback can still be part of the solver's candidate
        -- list. Once B is proved, do not reuse its older solved/pending job.
        clear()
        lastPublished,lastRouteProgress=nil,nil
        return true
    end
    -- An old callback may already have read the replacement, rejected its
    -- own goal, and left precisely this duplicate observation in the cache.
    if current~=expected then
        local newer=current.warmNative
        if not newer or newer.generation~=scope.generation or newer.owner~=scope.owner
            or newer.maps~=scope.maps or newer.stock~=scope.stock or newer.log~=scope.log
            or newer.settings~=scope.settings or newer.side~=scope.side then return false end
        if exactDryRetryGoal(current.autoAuthority,point) then
            return not (job and (job.quest~=id or job.turnIn or exactDryRetryGoal(job.autoAuthority,point)))
        end
        if not exactDryRetryGoal(current.autoAuthority,expected.autoAuthority) then return false end
    end
    -- A matching local waypoint alone is insufficient: reject an old or
    -- conflicting native map POI before replacing a visible path.
    return currentTargets(id,expected.map,true,{cache=current,point=point})~=nil
end

-- A new automatic focus had no readable player pose before its first
-- target sample. Prime only the exact ordinary target its renderer can
-- now request, so that render does not need a duplicate target census.
function AT.PrimeNewAutomaticFocusTarget(quest,map,point)
    if candidateCache or state or lastPublished or not ownAutoQuest(quest,"nearby")
        or travelSuspension() or not verifiedOutdoors() then return false end
    local c=currentTargets(quest,map,true,{point=point})
    if not c then return false end
    if not ownAutoQuest(quest,"nearby") then
        if candidateCache==c then candidateCache=nil end
        if lastGoodTargets==c then lastGoodTargets=nil end
        return false
    end
    return true
end

-- A currently chosen native quest can change from doing objectives to
-- ready-to-hand-in before the normal log poll. Its old objective is no
-- longer guidance, even if the unique recipient has not loaded yet.
function AT.CaptureExplicitReadyDryChange(quest,source)
    local saved,c=lastPublished,candidateCache
    if not (source=="selected" or source=="watched" or source=="hud" or source=="turn-in" or source=="order")
        or not (saved and c and saved.quest==quest and c.quest==quest and c.map==saved.map
        and c.key==saved.key and c.turnIn==saved.turnIn and saved.road==false
        and saved.path.current71542Graph==true and not (c.stale or c.liveUnit)
        and #c.points==1 and #c.backups==0 and exactDryRetryGoal(c.points[1],saved.target)
        and clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
        and clean(MapWiseAPI) and MapWiseAPI==nil) then return end
    local origin,parent,raw=safe(AT.GetCurrentOrdinaryReadyMainland)
    if not (finite(origin) and origin==saved.map and finite(raw) and (parent==1414 or parent==1415)) then return end
    -- Observe the current numbered head first: its objective-to-ready
    -- transition can happen before the native quest-log event settles.
    if source=="order" then
        local id,mode=safe(AT.GetWalkingNavigationID)
        if not finite(id) or not clean(mode) or id~=quest or mode~="turn-in" then
            -- The existing order policy advances a later active objective
            -- before a ready hand-in. A positive old ready bit plus exact
            -- new numbered owner can retire old ink before the next poll.
            -- The event contributes no destination or route authority.
            if not (finite(id) and id>0 and id~=quest and clean(mode) and mode=="order" and not saved.turnIn) then return end
            local owner,db,log,maps,epoch,at=AT.char,AT.db,C_QuestLog,C_Map,nativePinPlacementRevision,time()
            local guid,side=safe(UnitGUID,"player"),safe(UnitFactionGroup,"player")
            local position,nav=AT.GetQuestOrderPosition,AT.GetWalkingNavigationID
            local index,info=log.GetLogIndexForQuestID,log.GetInfo
            local from,to=safe(position,quest),safe(position,id)
            local oldSlot,newSlot=safe(index,quest),safe(index,id)
            local oldRow=finite(oldSlot) and oldSlot>=1 and oldSlot<=128 and oldSlot%1==0 and safe(info,oldSlot)
            local newRow=finite(newSlot) and newSlot>=1 and newSlot<=128 and newSlot%1==0 and safe(info,newSlot)
            local oldTitle=clean(oldRow) and type(oldRow)=="table" and oldRow.title
            local newTitle=clean(newRow) and type(newRow)=="table" and newRow.title
            if not (finite(from) and from>=1 and from<=10 and from%1==0 and finite(to) and to>=from and to<=10 and to%1==0
                and clean(oldTitle) and type(oldTitle)=="string" and oldTitle~=""
                and clean(newTitle) and type(newTitle)=="string" and newTitle~=""
                and clean(guid) and type(guid)=="string" and clean(side) and (side=="Alliance" or side=="Horde")) then return end
            local function bit(fn,want,...)
                local value=safe(fn,...)
                return clean(value) and value==want
            end
            local function active(q,slot,title,ready)
                local entry=safe(info,slot)
                return clean(entry) and type(entry)=="table" and finite(entry.questID) and entry.questID==q
                    and clean(entry.title) and entry.title==title and clean(entry.isHeader) and entry.isHeader==false
                    and clean(entry.isHidden) and entry.isHidden==false and clean(entry.isTask) and entry.isTask==false
                    and clean(entry.questLogIndex) and (entry.questLogIndex==nil or entry.questLogIndex==slot)
                    and bit(index,slot,q) and bit(log.IsOnQuest,true,q) and bit(log.ReadyForTurnIn,ready,q)
                    and bit(log.IsFailed,false,q) and bit(log.IsQuestDisabledForSession,false,q)
                    and (ready or bit(log.IsComplete,false,q))
            end
            local function current()
                local now=time()
                local q,kind=safe(nav)
                return finite(now) and finite(at) and now>=at and now-at<=SAMPLE_SECONDS
                    and owner==AT.char and db==AT.db and epoch==nativePinPlacementRevision
                    and rawequal(log,C_QuestLog) and rawequal(maps,C_Map) and rawequal(position,AT.GetQuestOrderPosition)
                    and rawequal(nav,AT.GetWalkingNavigationID) and rawequal(index,log.GetLogIndexForQuestID) and rawequal(info,log.GetInfo)
                    and lastPublished==saved and candidateCache==c and bit(UnitGUID,guid,"player") and bit(UnitFactionGroup,side,"player")
                    and finite(q) and q==id and clean(kind) and kind=="order" and bit(position,from,quest) and bit(position,to,id)
                    and bit(maps.GetBestMapForUnit,raw,"player") and bit(AT.GetCurrentOrdinaryReadyMainland,saved.map)
                    and bit(maps.HasUserWaypoint,false)
                    and bit(InCombatLockdown,false) and not travelSuspension() and verifiedOutdoors()
                    and (saved.faction==1 or saved.faction==2) and walkingFaction(saved.api)==saved.faction
                    and active(quest,oldSlot,oldTitle,true) and active(id,newSlot,newTitle,false)
            end
            if not current() then return end
            return function()
                if not current() then return end
                candidateCache,lastGoodTargets=nil,nil
                return true
            end
        end
    end
    local kind=source
    if source=="turn-in" then
        kind=safe(AT.CaptureCurrentDirectQuestOwner,quest,"order",true) and "order"
            or safe(AT.CaptureCurrentDirectQuestOwner,quest,"selected",true) and "selected" or "watched"
    end
    local owner=safe(AT.CaptureCurrentDirectQuestOwner,quest,kind,true)
    if not owner then return end
    local receipt=safe(AT.CaptureCurrentReadyNativeRecipient,quest,kind)
    local prior=saved.readyNativeReceipt
    if not receipt and kind~="order" then
        -- A missing receiver must not extend this mainland-only wake to
        -- a positively different continent/capital/instance hint. A real
        -- independently verified recipient always outranks such a hint.
        local hint=safe(C_QuestLog and C_QuestLog.GetNextWaypoint,quest)
        if finite(hint) and hint>0 then
            local row=safe(C_Map and C_Map.GetMapInfo,hint)
            if clean(row) and type(row)=="table" then
                local k,p=rawget(row,"mapType"),rawget(row,"parentMapID")
                local retiringChild=hint==raw and raw~=origin and prior and prior.rawChild==raw
                    and prior.id==quest and prior.source==kind and exactDryRetryGoal(prior,saved.target)
                    and finite(k) and k==5 and p==origin
                if not retiringChild and (finite(k) and k~=3 or finite(p) and p~=parent
                    or hint>=1453 and hint<=1458) then return end
            end
        end
    end
    local lost=saved.turnIn and not receipt and prior and prior.id==quest and prior.source==kind
        and exactDryRetryGoal(prior,saved.target) and (safe(prior.owner)==true or raw~=origin and safe(owner)==true)
        and safe(prior.current)~=true
    if saved.turnIn and not lost and (not receipt or exactDryRetryGoal(receipt,saved.target)) then return end
    local char,db,maps,log,epoch,at=AT.char,AT.db,C_Map,C_QuestLog,nativePinPlacementRevision,time()
    local expected=kind=="hud" and "hud" or "turn-in"
    return function()
        local q,mode=safe(AT.GetWalkingNavigationID)
        local now=time()
        if not (finite(now) and finite(at) and now>=at and now-at<=SAMPLE_SECONDS
            and rawequal(char,AT.char) and rawequal(db,AT.db) and rawequal(maps,C_Map) and rawequal(log,C_QuestLog)
            and epoch==nativePinPlacementRevision and lastPublished==saved and candidateCache==c
            and safe(InCombatLockdown)==false and not travelSuspension()
            and safe(maps.GetBestMapForUnit,"player")==raw
            and safe(AT.GetCurrentOrdinaryReadyMainland)==saved.map and safe(maps.HasUserWaypoint)==false
            and finite(q) and q==quest and clean(mode) and mode==expected
            and safe(AT.IsQuestTurnInNavigation,quest)==true and safe(owner)==true) then return end
        if saved.turnIn and not (receipt and safe(receipt.current)==true
            or lost and (safe(prior.owner)==true or raw~=origin and safe(owner)==true) and safe(prior.current)~=true) then return end
        -- On a proven role change an unavailable recipient does not
        -- justify keeping the obsolete objective's route. A fresh solve
        -- still needs the normal resolver and terrain validation.
        candidateCache,lastGoodTargets=nil,nil
        if not saved.turnIn then
            -- Keep only the fact that a native ready phase replaced the
            -- old objective. Missing receiver data is not a destination.
            AT.currentExplicitReadyRecipient={id=quest,source=kind,owner=owner}
        end
        return true
    end
end

-- Missing recipient does not mean the explicit held ready owner went
-- away. A newly verified native recipient may wake its normal solve.
function AT.CaptureExplicitReadyRecovery(quest,source)
    if source~="turn-in" and source~="hud" then return end
    local kind=source=="hud" and "hud"
        or (safe(AT.CaptureCurrentDirectQuestOwner,quest,"order",true) and "order"
            or safe(AT.CaptureCurrentDirectQuestOwner,quest,"selected",true) and "selected" or "watched")
    local receipt=safe(AT.CaptureCurrentReadyNativeRecipient,quest,kind)
    if not receipt then return end
    local char,db,maps,log,epoch,at=AT.char,AT.db,C_Map,C_QuestLog,nativePinPlacementRevision,time()
    return function()
        local q,mode=safe(AT.GetWalkingNavigationID)
        local now=time()
        if not (finite(now) and finite(at) and now>=at and now-at<=SAMPLE_SECONDS
            and rawequal(char,AT.char) and rawequal(db,AT.db) and rawequal(maps,C_Map) and rawequal(log,C_QuestLog)
            and epoch==nativePinPlacementRevision and finite(q) and q==quest and clean(mode) and mode==source
            and safe(InCombatLockdown)==false and not travelSuspension() and safe(maps.HasUserWaypoint)==false
            and safe(AT.IsQuestTurnInNavigation,quest)==true and safe(receipt.current)==true) then return end
        candidateCache,lastGoodTargets=nil,nil
        return true
    end
end

-- A watch, POI or path signal can precede the next target sample. It grants
-- no coordinates. Expire just one changed, published target and let
-- the ordinary resolver and planner choose and validate the next walk.
function AT.CaptureDryObjectiveChange(quest,source)
    local saved,c=lastPublished,candidateCache
    local ready=source=="turn-in"
    local manual=source=="hud" and AT.GetQuestHUDManualFocus
    local ordered=source=="order" and AT.GetQuestOrderPosition
    local direct=not ready and not ordered and safe(AT.CaptureCurrentDirectQuestOwner,quest,source)
    if not (saved and saved.quest==quest and saved.turnIn==ready and saved.road==false
        and saved.path.current71542Graph==true
        and c and c.quest==quest and c.map==saved.map and c.key==saved.key
        and c.turnIn==ready and not (c.stale or c.liveUnit) and #c.points==1 and #c.backups==0
        and exactDryRetryGoal(c.points[1],saved.target)
        and (ready or source=="selected" or source=="watched" or source=="nearby" and c.autoAuthority
            or manual and saved.map==saved.target.map
            or (ordered or direct) and (saved.map==saved.target.map or saved.remoteChart))
        and clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
        and clean(MapWiseAPI) and MapWiseAPI==nil) then return end
    local log,maps,stock=C_QuestLog,C_Map,C_SuperTrack
    local raw=safe(maps.GetBestMapForUnit,"player")
    local scoped,general=log.GetNextWaypointForMap,log.GetNextWaypoint
    local childRead=not ready and raw~=saved.map and AT.ReadCurrentChildObjectivePoint
    local rawMap,rawX,rawY,childGoal
    if type(childRead)=="function" then
        rawMap,rawX,rawY=safe(general,quest)
        if rawMap==raw then childGoal=safe(childRead,quest,saved.map,source,rawMap,rawX,rawY) end
    end
    local function sameOrigin()
        if not finite(raw) or safe(maps.GetBestMapForUnit,"player")~=raw then return false end
        if raw==saved.map then return true end
        if ready or not (ordered or direct or childGoal and source=="nearby" and ownAutoQuest(quest,source)) then return false end
        local map,_,actual=safe(AT.GetCurrentOrdinaryReadyMainland)
        return map==saved.map and actual==raw
    end
    if not sameOrigin() then return end
    local old=saved.target
    -- A selected outdoor objective can be on the next chart. Consult
    -- the destination's scoped waypoint, never the origin's exit hint.
    local world=(ready or source=="selected" or ordered or direct)
        and (saved.nav=="NQTDB-world0-71542-strict-1" and 0
        or saved.nav=="NQTDB-world1-71542-strict-1" and 1)
    if ready and not (world and saved.primary and exactDryRetryGoal(saved.primary,old)
        and not (c.points[1].liveFinisher or c.firstNativeReady) and AT.db and AT.db.autoFocus==false) then return end
    local remote=saved.remoteChart
    if remote or old.map~=saved.map then
        if not (world and remote and remote.world==world and exactDryRetryGoal(old,remote)) then return end
    end
    local chart=saved.map
    if world then chart=safe(general,quest) end
    if not (finite(chart) and chart>0 and chart%1==0) then return end
    local x,y
    if childGoal then chart,x,y=childGoal.map,childGoal.x,childGoal.y
    else x,y=safe(scoped,quest,chart) end
    if not (finite(x) and finite(y) and (chart~=old.map or x~=old.x or y~=old.y)) then return end
    local owner,db,epoch,at=AT.char,AT.db,nativePinPlacementRevision,time()
    local resolve=AT.GetFocusedQuestRouteTargets
    local pins=ready and log.GetQuestsOnMap
    local index,info=log.GetLogIndexForQuestID,log.GetInfo
    -- A manual HUD click or the active numbered priority can own the
    -- walk without Blizzard super-tracking it. Require the same active,
    -- visible log entry and, for priority, the same numbered owner.
    local slot=(manual or ordered) and safe(index,quest)
    local orderPosition=ordered and safe(ordered,quest)
    local orderEntry=ordered and finite(slot) and slot<=128 and safe(info,slot)
    local orderTitle=clean(orderEntry) and type(orderEntry)=="table" and orderEntry.title
    if ordered then
        local id,kind=safe(AT.GetWalkingNavigationID)
        if not (finite(orderPosition) and orderPosition>=1 and orderPosition<=10 and orderPosition%1==0
            and finite(slot) and slot>=1 and slot<=128 and slot%1==0
            and finite(id) and id==quest and clean(kind) and kind=="order"
            and clean(orderTitle) and type(orderTitle)=="string" and orderTitle~="") then return end
    end
    if manual then
        local focus=safe(manual)
        if not (finite(focus) and focus==quest and finite(slot) and slot>0 and slot%1==0) then return end
    end
    local function heldManual()
        if not (manual or ordered) then return true end
        local focus,atSlot=manual and safe(manual),safe(index,quest)
        if ordered then
            local id,kind=safe(AT.GetWalkingNavigationID)
            local position,disabled=safe(ordered,quest),safe(log.IsQuestDisabledForSession,quest)
            if not (rawequal(ordered,AT.GetQuestOrderPosition) and finite(position) and position==orderPosition
                and finite(id) and id==quest and clean(kind) and kind=="order"
                and clean(disabled) and disabled==false) then return false end
            focus=id
        end
        local held,failed=safe(log.IsOnQuest,quest),safe(log.IsFailed,quest)
        local done,turn=safe(log.IsComplete,quest),safe(log.ReadyForTurnIn,quest)
        if not ((not manual or rawequal(manual,AT.GetQuestHUDManualFocus)) and finite(focus) and focus==quest
            and rawequal(index,log.GetLogIndexForQuestID) and rawequal(info,log.GetInfo)
            and finite(atSlot) and atSlot==slot and clean(held) and held==true and clean(failed) and failed==false
            and clean(done) and done==false and clean(turn) and turn==false
            and (saved.faction==1 or saved.faction==2) and walkingFaction(saved.api)==saved.faction) then return false end
        local row=safe(info,slot)
        return clean(row) and type(row)=="table" and finite(row.questID) and row.questID==quest
            and clean(row.isHidden) and row.isHidden==false and clean(row.isHeader) and row.isHeader==false
            and (not ordered or clean(row.title) and row.title==orderTitle
                and clean(row.isTask) and row.isTask==false
                and clean(row.questLogIndex) and (row.questLogIndex==nil or row.questLogIndex==slot))
    end
    -- The generic waypoint may only hint at an exit. Require an exact,
    -- unique ready POI and the normal resolver's independent agreement.
    -- An old chart still claiming a receiver vetoes a cross-chart change.
    local function receiver(m,a,b)
        local slot=safe(index,quest)
        local entry=finite(slot) and slot>0 and slot%1==0 and safe(info,slot)
        if not (clean(entry) and type(entry)=="table" and finite(entry.questID) and entry.questID==quest
            and clean(entry.isHidden) and entry.isHidden==false and clean(entry.isHeader) and entry.isHeader==false
            and db.autoFocus==false and rawequal(log.GetQuestsOnMap,pins)
            and rawequal(index,log.GetLogIndexForQuestID) and rawequal(info,log.GetInfo)
            and safe(stock.IsSuperTrackingQuest)==true and safe(stock.GetSuperTrackedQuestID)==quest
            and safe(log.IsOnQuest,quest)==true and safe(log.ReadyForTurnIn,quest)==true
            and safe(log.IsComplete,quest)==true and safe(log.IsFailed,quest)==false
            and walkingFaction(saved.api)==saved.faction and safe(maps.HasUserWaypoint)==false) then return false end
        local function unique(map,wanted)
            local rows=safe(pins,map)
            if not (clean(rows) and type(rows)=="table" and #rows<=256) then return false end
            local seen=false
            for _,row in ipairs(rows) do
                if not (clean(row) and type(row)=="table" and finite(row.questID)) then return false end
                if row.questID==quest then
                    if not (wanted and not seen and finite(row.mapID) and row.mapID==map
                        and clean(row.inProgress) and row.inProgress==false
                        and clean(row.isQuestStart) and row.isQuestStart==false
                        and clean(row.isMapIndicatorQuest) and row.isMapIndicatorQuest==false
                        and clean(row.childDepth) and (row.childDepth==nil or finite(row.childDepth) and row.childDepth==0)
                        and finite(row.x) and row.x==a and finite(row.y) and row.y==b) then return false end
                    seen=true
                end
            end
            return seen==wanted
        end
        return unique(m,true) and (m==old.map or unique(old.map,false))
            and rawequal(pins,log.GetQuestsOnMap) and safe(stock.GetSuperTrackedQuestID)==quest
            and safe(maps.HasUserWaypoint)==false and safe(AT.IsQuestTurnInNavigation,quest)==true
    end
    return function()
        local now=time()
        local function current()
            return heldManual() and (not direct or safe(direct)==true)
                and lastPublished==saved and candidateCache==c and epoch==nativePinPlacementRevision
                and owner and db and rawequal(owner,AT.char) and rawequal(db,AT.db)
                and rawequal(log,C_QuestLog) and rawequal(maps,C_Map) and rawequal(stock,C_SuperTrack)
                and rawequal(scoped,log.GetNextWaypointForMap) and rawequal(general,log.GetNextWaypoint)
                and rawequal(resolve,AT.GetFocusedQuestRouteTargets)
                and clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
                and clean(MapWiseAPI) and MapWiseAPI==nil
        end
        if not (current() and finite(now) and finite(at) and now>=at and now-at<=SAMPLE_SECONDS
            and safe(InCombatLockdown)==false and not travelSuspension()
            and sameOrigin() and safe(maps.HasUserWaypoint)==false
            and safe(log.IsOnQuest,quest)==true and safe(AT.IsQuestTurnInNavigation,quest)==ready) then return end
        local version,build=safe(GetBuildInfo)
        if not (clean(version) and version=="1.60.1" and clean(build) and (build=="71542" or build==71542 or build=="71619" or build==71619)) then return end
        local function changed()
            local id,kind=safe(AT.GetWalkingNavigationID)
            local m,a,b=safe(general,quest)
            if childGoal then
                -- Re-read the native raw pair at the same grounded child;
                -- the normalized point is only a planner wake, not geometry.
                local next=rawequal(childRead,AT.ReadCurrentChildObjectivePoint) and m==rawMap
                    and a==rawX and b==rawY and safe(childRead,quest,saved.map,source,m,a,b)
                if finite(id) and id==quest and clean(kind) and kind==source and exactDryRetryGoal(childGoal,next)
                    and not exactDryRetryGoal(old,next) then return next end
                return
            end
            local u,v=safe(scoped,quest,chart)
            if finite(id) and id==quest and clean(kind) and kind==source and finite(m) and m==chart
                and finite(a) and finite(b) and finite(u) and finite(v) and u==a and v==b
                and a>=0 and b>=0 and a<=1 and b<=1 and (a~=0 or b~=0)
                and (m~=old.map or a~=old.x or b~=old.y)
                and (not ready or receiver(m,a,b)) then return {map=m,x=a,y=b} end
        end
        local nextGoal=changed()
        if not nextGoal then return end
        -- This check may expire a stale target observation only. A new
        -- walk still requires the ordinary resolver and terrain provider.
        if remote and not AT.ReadRemoteDryChart(old,world,remote) and not (ordered or direct) then return end
        local proof
        if ready or chart~=saved.map then
            proof=AT.ReadRemoteDryChart(nextGoal,world)
            -- An exact explicit owner and the paired native goal can
            -- withdraw obsolete guidance even if the new ordinary
            -- destination chart is currently unreadable. This is not
            -- permission to solve: the new job must obtain its own
            -- positive reciprocal projection before any terrain call.
            -- Unsupported charts keep their separate transit/instance
            -- resolution path; a changed native pair may only retire
            -- the old numbered walk, never turn such a chart into ink.
            if not proof and not (ordered or direct) then return end
        end
        local id,list,other=safe(resolve,saved.map)
        local empty=(ordered or direct) and chart~=saved.map and not proof and clean(list)
            and type(list)=="table" and #list==0
        if not (finite(id) and id==quest and clean(list) and type(list)=="table"
            and clean(other) and type(other)=="table" and #other==0
            and (empty or #list==1 and exactDryRetryGoal(list[1],nextGoal)
                and not (ready and list[1].liveFinisher))
            and (not proof or AT.ReadRemoteDryChart(nextGoal,world,proof))
            and exactDryRetryGoal(changed(),nextGoal) and current() and sameOrigin()) then return end
        candidateCache,lastGoodTargets=nil,nil
        if direct then
            AT.pendingDirectDryObjectiveWake={quest=quest,source=source,goal=nextGoal,owner=direct,
                character=owner,db=db,epoch=epoch,at=now}
        end
        return true
    end
end

function AT.InvalidateAutoQuestRouteTargets(quest,source,nativePOI)
    if not ownAutoQuest(quest,source) then return end
    -- Expire only the target observation. Same fingerprint means reuse
    -- the existing in-flight or solved route, not restart the provider.
    if candidateCache and candidateCache.quest==quest then candidateCache=nil end
    local failed=autoProjectionBackoff
    local proof=failed and failed.autoProjection
    if nativePOI and source=="nearby" and failed and failed.quest==quest and time()<failed.untilTime
        and proof and proof.owner==AT.char and not proof.ready and (proof.probes or 0)<2 then proof.wake=true end
    return true
end

clear=function()
    local old = state
    state = nil
    routeJobID=routeJobID+1
    if old and old.cancel then pcall(old.cancel) end
    return routeJobID
end

-- Cached Lua-only diagnostic, no native queries, solve or provider calls.
function AT.GetRouteDiagnosticWalkingState()
    local phase=lastPublished and lastPublished.path and (state and not state.path and "published+pending" or "published")
        or state and state.path and "solved" or state and "pending" or "none"
    return routeJobID,phase,lastPublished and lastPublished.quest or state and state.quest
end

function AT.CancelQuestWalking()
    if AT.CancelGenericQuestApproach then AT.CancelGenericQuestApproach() end
    AT.pendingDirectDryObjectiveWake=nil
    if AT.StopSW71542 then AT.StopSW71542() end
    explicit71427.stop()
    local db=AT.db
    if not db or db.enabled==false or db.showQuestRoute==false then
        nativePendingOwner,nativePlacementPending,nativeBudgetOwner,nativeEventGuard,nativeClearedReceipt=nil,nil,nil,nil,nil
    end
    clear()
    candidateCache, lastGoodTargets, lastPublished, lastRouteProgress = nil, nil, nil, nil
    lastSignedRefusal,autoProjectionBackoff,coldAutoNativeWake,retiredObjectiveGap,switchedNativeGap=nil,nil,nil,nil,nil
    warmNativeGeneration=warmNativeGeneration+1
end

-- A genuine alternate has already solved and revalidated the new exact
-- objective. An ordinary renderer scope change must not discard that one
-- result; every other GetWalkingNavigationID transition cancels as before.
function AT.BeginQuestWalkingScope(quest,automatic)
    if automatic and state and state.autoHandoff and state.path and state.quest==quest
        and ownAutoQuest(quest,"nearby") and not travelSuspension() then
        state.autoHandoff=nil
        return
    end
    local old,c=lastPublished,candidateCache
    local previous=c and c.warmNative
    local stamp
    if automatic and old and old.path and old.quest~=quest and finite(old.quest) and old.quest>0
        and not old.turnIn and not old.road and previous and old.quest==c.quest and old.map==c.map
        and exactDryRetryGoal(old.target,c.autoAuthority) and rawequal(previous.owner,AT.char)
        and rawequal(previous.settings,AT.db) and rawequal(previous.maps,C_Map)
        and rawequal(previous.log,C_QuestLog) and rawequal(previous.stock,C_SuperTrack) then
        local map,log=C_Map,C_QuestLog
        local info=safe(map.GetMapInfo,old.map)
        local parent=clean(info) and type(info)=="table" and rawget(info,"parentMapID")
        local _,build=safe(GetBuildInfo)
        local now=time()
        if finite(now) and (build=="71139" or build=="71309" or build=="71346") and (parent==1414 or parent==1415) then
            stamp={newFocus=true,quest=quest,prior=old.quest,map=old.map,at=now,
                scoped=log.GetNextWaypointForMap,global=log.GetNextWaypoint,poi=log.GetQuestsOnMap,mapReader=map.GetPlayerMapPosition,
                forward=map.GetWorldPosFromMapPos,inverse=map.GetMapPosFromWorldPos,
                ownerRead=previous.stock.GetSuperTrackedQuestID,readyRead=log.ReadyForTurnIn,
                warmNative={generation=warmNativeGeneration+1,owner=AT.char,settings=AT.db,maps=map,log=log,stock=C_SuperTrack,
                    side=previous.side,parent=parent,build=build}}
        end
    end
    AT.CancelQuestWalking()
    switchedNativeGap=stamp
end


-- A continent-scoped native pin can keep an already-authenticated
-- reciprocal walking crossing only if its exact raw placement and live
-- independently projected stock child remain the same. No arrival
-- authority is derived from a world map or from an old terrain cache.
function AT.CaptureNativeOverviewSeamAuthority(s)
    local maps,raw,goal,r=C_Map,s.rawPin,s.target,s.nativeProjection
    local owner=s.nativeOwner
    if not (maps and owner and not s.openOwner and s.road==false and goodPlace(raw) and goodPlace(goal)
        and s.map~=goal.map and (raw.map==1414 or raw.map==1415) and s.nativeRawChart==raw.map
        and r and r.source=="native" and r.rawType==(Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2)
        and r.world==(raw.map==1414 and 1 or 0) and exactDryRetryGoal(raw,r)
        and exactDryRetryGoal(goal,r.child) and rawequal(r.nativeOwner,owner)
        and rawequal(r.maps,maps) and rawequal(r.character,AT.char)
        and rawequal(owner,nativeRoutingOwner) and rawequal(owner.has,maps.HasUserWaypoint)
        and rawequal(owner.get,maps.GetUserWaypoint)) then return end
    local atlas,stock=AT.NQTDB,maps.GetUserWaypointPositionForMap
    local worlds=atlas and atlas.RouteWorlds
    local terrain=worlds and worlds[r.world]
    local _,build=safe(GetBuildInfo)
    if not (terrain and terrain.tiles and clean(stock) and type(stock)=="function" and clean(build)
        and (build=="71139" or build=="71309" or build=="71346")) then return end
    return {maps=maps,stock=stock,owner=owner,settings=AT.db,character=AT.char,epoch=nativePinPlacementRevision,
        build=build,faction=s.faction,atlas=atlas,worlds=worlds,terrain=terrain,tiles=terrain.tiles,
        cell=AT.IsBundledRawStockWaypointCell,body=UnitPosition,vector=CreateVector2D,root=raw.map,
        feederReader=s.path.verifiedDryFeeder and AT.GetVerifiedStockDryFeederSeamProof or nil,
        feeder=s.path.verifiedDryFeeder and safe(AT.GetVerifiedStockDryFeederSeamProof,s.path) or nil,
        raw={map=raw.map,x=raw.x,y=raw.y},goal={map=goal.map,x=goal.x,y=goal.y}}
end

function AT.NoteQuestWalkingProgress(path, from, yards, segment)
    if lastPublished and path==lastPublished.path and goodPlace(from) and finite(yards) and yards<=8 then
        lastRouteProgress={path=path, from=from, at=time(), segment=segment}
        local s=lastPublished
        -- A source-verified cross-zone walk may pause briefly while the
        -- current client switches native charts. Capture only the old
        -- physical observation, exact actor/providers and route arrays;
        -- no second solve and no guessed connector are introduced.
        if path.current71542Graph==true and s.road==false and not s.turnIn and s.target
            and (s.target.map~=from.map or s.remoteChart) and not (path.measuredFloorOrigin
                or path.surveyedNarrowOrigin or path.signedAlternative or path.verifiedDryFeeder
                or path.continentProjectionCarrier or path.coldForwardWaypoint or path.openMapCrossZoneProjection
                or path.nearbyApproach or path.current71542Approach or path.caveLayered) then
            local maps=C_Map
            local version,build=safe(GetBuildInfo)
            local guid=safe(UnitGUID,"player")
            local z,w,x,y=currentFloorSample()
            if maps and clean(version) and version=="1.60.1" and clean(build)
                and (build==71619 or build=="71619") and clean(guid) and type(guid)=="string" and guid~=""
                and finite(x) and finite(y) and finite(z) and z~=0 and (w==0 or w==1) then
                lastRouteProgress.currentStrict={saved=s,points=path.waypoints,costs=path.cumulativeYards,yards=path.yards,
                    char=AT.char,db=AT.db,guid=guid,guidRead=UnitGUID,maps=maps,log=C_QuestLog,stock=C_SuperTrack,
                    best=maps.GetBestMapForUnit,pose=maps.GetPlayerMapPosition,forward=maps.GetWorldPosFromMapPos,
                    inverse=maps.GetMapPosFromWorldPos,info=maps.GetMapInfo,city=maps.IsCityMap,body=UnitPosition,
                    vector=CreateVector2D,buildRead=GetBuildInfo,navRead=AT.GetWalkingNavigationID,
                    reader=AT.GetCaveWorldReaders,atlas=AT.NQTDB,epoch=nativePinPlacementRevision,
                    terrain=AT.NQTDB and AT.NQTDB.Current71542Worlds and AT.NQTDB.Current71542Worlds[w],
                    remoteRead=AT.ReadRemoteDryChart,has=maps.HasUserWaypoint,get=maps.GetUserWaypoint,
                    rawRead=AT.GetNativeUserWaypoint,priority=AT.HasPriorityWaypoint,
                    town=AT.IsActiveTownServiceWaypoint,guide=AT.IsLevelGuideNativeWaypoint,
                    held=C_QuestLog and C_QuestLog.IsOnQuest,goal=C_QuestLog and C_QuestLog.GetNextWaypoint,
                    scoped=C_QuestLog and C_QuestLog.GetNextWaypointForMap,ready=AT.IsQuestTurnInNavigation,
                    done=AT.IsCompletedNativeQuestObjectivePoint,
                    x=x,y=y,z=z,world=w}
            end
        end
        local open=lastPublished.openOwner
        local directOpen=open and not lastPublished.nativeOwner and lastPublished.nativeRawChart==nil
            and lastPublished.road==false
            and (exactDryRetryGoal(open,lastPublished.target) or overviewOpenSeamReceipt(lastPublished))
        if lastPublished.quest==WAYPOINT_ID and lastPublished.target and lastPublished.target.map~=from.map
            and (not open and (lastPublished.nativeRawChart==lastPublished.target.map or lastPublished.stockOverview) or directOpen)
            and finite(lastPublished.floorZ) then
            local r=lastRouteProgress
            r.floorX,r.floorY,r.floorZ,r.floorWorld=lastPublished.floorX,lastPublished.floorY,lastPublished.floorZ,lastPublished.floorWorld
            r.stockOverview=lastPublished.stockOverview
            local body=lastPublished.nativeSeamPaint
            if body and finite(r.at) and r.at>=body.at and r.at-body.at<.25 and body.map==from.map
                and rawequal(body.maps,C_Map) and rawequal(body.body,UnitPosition)
                and rawequal(body.owner,lastPublished.nativeOwner) and body.epoch==nativePinPlacementRevision then
                r.nativeSeamPaint=body
            end
            if directOpen then
                r.openOwner,r.openEpoch=open,nativePinPlacementRevision
                r.openMap,r.openReader=openMapOwner,openMapReader
                r.openAPI,r.openAddon,r.openResolver=openMapAPISeen,openMapAddonSeen,openMapResolverSeen
                r.openCharacter,r.openSettings=AT.char,AT.db
                if finite(lastPublished.openPaintAt) and finite(r.at) and r.at>=lastPublished.openPaintAt
                    and r.at-lastPublished.openPaintAt<.25 and from.map==lastPublished.map
                    and rawequal(lastPublished.openPaintBody,UnitPosition)
                    and rawequal(lastPublished.openPaintMaps,C_Map) then
                    r.openPaintAt=lastPublished.openPaintAt
                    r.openPaintX,r.openPaintY=lastPublished.openPaintX,lastPublished.openPaintY
                    r.openPaintZ,r.openPaintWorld=lastPublished.openPaintZ,lastPublished.openPaintWorld
                    r.openPaintBody,r.openPaintMaps=lastPublished.openPaintBody,lastPublished.openPaintMaps
                end
            end
        end
    else
        lastRouteProgress=nil
    end
end

-- A blank parent position during a town transition is not itself a
-- coordinate. Require a live held quest, the same outdoor child, a native
-- body inverse on ordinary mainland ground, and the provider's independent
-- child-to-parent round trip. This supplies only the origin, never a goal.
function AT.ReadOutdoorMicroQuestOrigin(maps,raw,map,quest)
    local epoch=nativePinPlacementRevision
    local version,build=safe(GetBuildInfo)
    local held=safe(C_QuestLog and C_QuestLog.IsOnQuest,quest)
    if not (clean(version) and version=="1.60.1" and clean(build) and (build=="71542" or build==71542 or build=="71619" or build==71619)
        and raw~=map and maps==C_Map and AT.GetOutdoorMicroRouteParent(raw)==map
        and clean(held) and held==true) then return end
    local child=safe(maps.GetMapInfo,raw)
    if not clean(child) or type(child)~="table" then return end
    local id,flags=rawget(child,"mapID"),rawget(child,"flags")
    if not (finite(id) and id==raw and clean(flags) and (flags==nil or finite(flags)
        and flags>=0 and flags%1==0 and math.floor(flags/128)%2==0 and math.floor(flags/1048576)%2==0)) then return end
    local x,y,z,w=safe(UnitPosition,"player")
    if not (finite(x) and finite(y) and finite(z) and z~=0 and finite(w) and (w==0 or w==1)) then return end
    local u,v,why,recovered,cold=AT.GetWaypointPlayerCoordinates(map,true)
    if why or recovered~=true or cold~=false then return end
    local point={map=map,x=u,y=v}
    local api=safe(AT.GetBundledWalkingAPI,point,false)
    local current=safe(maps.GetBestMapForUnit,"player")
    if not (clean(api) and api and finite(current) and current==raw and maps==C_Map and nativePinPlacementRevision==epoch
        and AT.GetOutdoorMicroRouteParent(raw)==map) then return end
    return u,v
end

-- A current explicitly tracked native raw-child pickup can recover its
-- same grounded parent body just like an exact held objective. Keep the
-- unheld authority independent of ReadOutdoorMicroQuestOrigin.
function AT.ReadOutdoorMicroGuideOrigin(maps,raw,map,quest)
    local reader=AT.ReadLevelGuideOwnedChildPickup
    local witness=safe(reader,quest,raw,map)
    if type(witness)~="function" or safe(witness)~=true then return end
    local epoch=nativePinPlacementRevision
    local z,r,c=safe(AT.GetCurrentOrdinaryReadyMainland)
    if not (maps==C_Map and z==map and c==raw and (r==1414 or r==1415)) then return end
    local u,v,why,recovered,cold=AT.GetWaypointPlayerCoordinates(map,true)
    if why or recovered~=true or cold~=false then return end
    local api=safe(AT.GetBundledWalkingAPI,{map=map,x=u,y=v},false)
    if clean(api) and api and maps==C_Map and nativePinPlacementRevision==epoch
        and rawequal(reader,AT.ReadLevelGuideOwnedChildPickup)
        and safe(witness)==true and safe(maps.GetBestMapForUnit,"player")==raw
        and AT.GetOutdoorMicroRouteParent(raw)==map then return u,v end
end

-- A single remote outdoor target can be readable before its native
-- transforms. Do not turn a missing chart into an 18-second terrain
-- refusal. Only the ordinary planner can approve a walk or approach.
-- Nil leaves other map types to the provider. False waits for the chart.
function AT.ReadRemoteDryChart(point,world,prior)
    if not goodPlace(point) then return false end
    local maps,vector=C_Map,CreateVector2D
    if not maps then return false end
    local info,forward,inverse=maps.GetMapInfo,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
    local id=point.map
    local row=safe(info,id)
    if not clean(row) or type(row)~="table" then return false end
    local chart,kind,parent,flags=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID"),rawget(row,"flags")
    if not (finite(chart) and chart==id and finite(kind) and finite(parent)) then return false end
    if kind~=(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
        or parent~=(world==0 and 1415 or 1414) or id>=1453 and id<=1458 then return end
    if not clean(flags) or flags~=nil and not (finite(flags) and flags>=0 and flags%1==0
        and math.floor(flags/128)%2==0 and math.floor(flags/1048576)%2==0) then return false end
    local v=safe(vector,point.x,point.y)
    if not clean(v) or not v then return false end
    local w,pos=safe(forward,id,v)
    if not (finite(w) and w==world and clean(pos) and pos) then return false end
    local x,y=safe(function()return pos:GetXY()end)
    if not (finite(x) and finite(y) and (x~=0 or y~=0)
        and isExactWorldOrigin(maps,world,pos,id,point.x,point.y)
        and rawequal(maps,C_Map) and rawequal(vector,CreateVector2D) and rawequal(info,maps.GetMapInfo)
        and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(inverse,maps.GetMapPosFromWorldPos)) then return false end
    if prior then
        return exactDryRetryGoal(point,prior) and prior.wx==x and prior.wy==y
            and rawequal(maps,prior.maps) and rawequal(info,prior.info) and rawequal(vector,prior.vector)
            and rawequal(forward,prior.forward) and rawequal(inverse,prior.inverse),true
    end
    return {map=id,x=point.x,y=point.y,world=world,wx=x,wy=y,
        maps=maps,info=info,vector=vector,forward=forward,inverse=inverse}
end

-- A published dry route can survive a short map gap. Before another
-- full paint, check its actual provider, chart, faction and live origin
-- with the same admission used for a new solve. Never start a search here.
function AT.CheckPublishedDryWalk(path,quest,from,remoteGoal,remoteWorld,readyWitness)
    local saved,epoch=lastPublished,nativePinPlacementRevision
    if not (saved and saved.path==path and path.current71542Graph==true and saved.quest==quest
        and saved.map==from.map and saved.road==false and saved.api and saved.nav==path.navVersion
        and (saved.faction==1 or saved.faction==2)) then return false end
    local positionMaps=C_Map
    local api,_,missingReader,projectionGap=safe(AT.GetBundledWalkingAPI,from,false,nil,nil,nil,nil,true)
    if clean(api) and api==nil and not (path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.signedAlternative
        or path.nearbyApproach or path.genericApproach or path.gromgolApproach or path.freewindApproach
        or path.continentProjectionCarrier or path.verifiedDryFeeder) then
        -- A live dry native body can survive a clean blank map XY.
        -- This branch can validate only the already-published path;
        -- the normal new-plan API remains unchanged.
        local function ownerCurrent()
            local q,source=safe(AT.GetWalkingNavigationID)
            if not finite(q) or q~=quest or not clean(source) or source~=saved.source or saved.turnIn then return false end
            local target=saved.target
            if not goodPlace(target) then return false end
            if quest==WAYPOINT_ID then
                local has=safe(C_Map and C_Map.HasUserWaypoint)
                return clean(has) and has==true and source=="waypoint" and saved.openOwner==nil and not saved.nativeProjection
                    and saved.nativeRawChart==target.map and rawequal(saved.nativeOwner,nativeRoutingOwner)
                    and exactDryRetryGoal(rawNativeWaypoint(),target)
            end
            local log=C_QuestLog
            local held=log and safe(log.IsOnQuest,quest)
            local pin=safe(AT.HasPriorityWaypoint)
            local turn=safe(AT.IsQuestTurnInNavigation,quest)
            local completed=safe(AT.IsCompletedNativeQuestObjectivePoint,quest,target.map,target.x,target.y)
            if not log or not (source=="selected" or source=="watched" or source=="hud" or source=="nearby" or source=="order")
                or not clean(held) or held~=true or not clean(pin) or pin~=false
                or not clean(turn) or turn~=false or not clean(completed) or completed~=false then return false end
            local m,x,y=safe(log.GetNextWaypoint,quest)
            local u,v=safe(log.GetNextWaypointForMap,quest,target.map)
            return finite(m) and finite(x) and finite(y) and finite(u) and finite(v)
                and m==target.map and x==target.x and y==target.y and u==x and v==y
        end
        if ownerCurrent() then
            if clean(projectionGap) and (projectionGap=="inverse-gap" or projectionGap=="forward-gap") and not remoteGoal and not readyWitness
                and not saved.remoteChart and rawequal(positionMaps,C_Map)
                and lastPublished==saved and nativePinPlacementRevision==epoch then
                return false,projectionGap
            end
            local retained=AT.GetRetainedDryWalkAPI
            local receipt
            api,receipt=safe(retained,from)
            if not ownerCurrent() then api=nil
            elseif clean(receipt) and receipt=="position-restored" and clean(api) and api==nil
                and clean(missingReader) and type(missingReader)=="function"
                and clean(positionMaps) and positionMaps and rawequal(positionMaps,C_Map)
                and rawequal(missingReader,positionMaps.GetPlayerMapPosition)
                and not remoteGoal and not readyWitness and not saved.remoteChart
                and rawequal(retained,AT.GetRetainedDryWalkAPI) and walkingFaction(saved.api)==saved.faction
                and lastPublished==saved and nativePinPlacementRevision==epoch then
                return false,receipt
            end
        end
    end
    if not clean(api) or not rawequal(api,saved.api) then return false end
    local proof=saved.remoteChart
    -- A town view can show the local part of a walk to another zone
    -- only with the exact destination chart witnessed at solve time.
    if remoteGoal and not (proof and proof.world==remoteWorld
        and (not saved.turnIn or type(readyWitness)=="function" and safe(readyWitness)==true
            and exactDryRetryGoal(saved.primary,remoteGoal))
        and exactDryRetryGoal(remoteGoal,saved.target) and exactDryRetryGoal(remoteGoal,proof)) then return false end
    if proof then
        local same,readable=AT.ReadRemoteDryChart(saved.target,proof.world,proof)
        if not same then
            -- A gap hides both overlays. A different positive projection
            -- also retires the old solve before the next regular refresh.
            if readable and lastPublished==saved then AT.ReplanQuestWalking(path) end
            return false
        end
    end
    local nav,reason,zone=safe(api.NavVersion)
    if clean(reason) and (reason=="chart-gap" or reason=="zone-gap" and finite(zone) and zone==saved.map)
        and clean(nav) and nav=="NQTDB-dry-multiworld-faction-1"
        and nav~=saved.nav and walkingFaction(api)==saved.faction
        and not remoteGoal and not readyWitness and not proof and lastPublished==saved
        and nativePinPlacementRevision==epoch then return false,"chart-gap" end
    return clean(nav) and nav==saved.nav and walkingFaction(api)==saved.faction and lastPublished==saved
        and nativePinPlacementRevision==epoch and (readyWitness==nil or safe(readyWitness)==true)
end

-- Pin events can coalesce before the walking reader takes ownership.
-- A quest-only display may survive those revisions only when no event
-- revoked an owner and both original readers now prove an empty pin.
local function displayPlacementCurrent(epoch,waypoint,maps,has,get)
    local revision=nativePinPlacementRevision
    if revision==epoch then return true end
    if waypoint or claimedPinRevision>epoch or nativeRoutingOwner or nativePendingOwner or nativeEventGuard
        or not clean(has) or not clean(get) or type(has)~="function" or type(get)~="function"
        or not rawequal(maps.HasUserWaypoint,has) or not rawequal(maps.GetUserWaypoint,get) then return false end
    local ok,present=pcall(has)
    if not ok or not clean(present) or present~=false or not rawequal(C_Map,maps)
        or not rawequal(maps.GetUserWaypoint,get) then return false end
    local read,pin=pcall(get)
    return read and clean(pin) and pin==nil and revision==nativePinPlacementRevision
        and not nativeRoutingOwner and not nativePendingOwner and not nativeEventGuard
        and rawequal(C_Map,maps) and rawequal(maps.HasUserWaypoint,has) and rawequal(maps.GetUserWaypoint,get)
end

-- Immutable renderer-only receipt for a positively published local dry
-- path. Solver generations and subsequent request results are not display
-- ownership. This closure is never used to plan, advance or commit a path.
function explicit71427.displaySwitchPlacementCurrent(epoch,maps,has,get,s,chart)
    if not (clean(s) and type(s)=="table" and clean(s.pinOwner)
        and type(s.pinOwner)=="table" and finite(s.pinEpoch) and s.pinEpoch>epoch
        and s.pinEpoch==nativePinPlacementRevision and rawequal(s.pinOwner,nativeRoutingOwner)
        and rawequal(s.pinOwner.maps,maps) and rawequal(s.pinOwner.owner,AT.char)
        and rawequal(s.pinOwner.has,has) and rawequal(s.pinOwner.get,get)
        and rawequal(s.pinHas,has) and rawequal(s.pinReader,get)
        and rawequal(s.pinNative,AT.GetNativeUserWaypoint)
        and rawequal(s.pinEpochReader,AT.GetSignedOverviewPinEpoch)
        and finite(s.x) and finite(s.y) and s.source=="waypoint" and s.quest==WAYPOINT_ID
        and not nativeEventGuard and not nativePendingOwner
        and rawequal(C_Map,maps) and rawequal(maps.GetUserWaypoint,get) and rawequal(maps.HasUserWaypoint,has)
        and safe(has)==true) then return false end
    local pin=rawNativeWaypoint()
    local goal={map=chart,x=s.x,y=s.y}
    return exactDryRetryGoal(pin,goal) and safe(has)==true and exactDryRetryGoal(rawNativeWaypoint(),goal)
        and s.pinEpoch==nativePinPlacementRevision and rawequal(s.pinOwner,nativeRoutingOwner)
        and rawequal(C_Map,maps) and rawequal(maps.GetUserWaypoint,get) and rawequal(maps.HasUserWaypoint,has)
        and rawequal(s.pinOwner.owner,AT.char) and not nativeEventGuard and not nativePendingOwner
end
function AT.CapturePersistentDryDisplayInk(path,quest,from,goal)
    local saved=lastPublished
    local waypoint=quest==WAYPOINT_ID
    if not (saved and saved.path==path and saved.quest==quest and (waypoint or quest>0)
        and goodPlace(from) and goodPlace(goal) and saved.map==from.map and goal.map==from.map
        and exactDryRetryGoal(saved.target,goal) and saved.road==false and not saved.turnIn
        and not saved.remoteChart and not saved.openOwner
        and (waypoint and saved.source=="waypoint" and not saved.nativeProjection
            and saved.nativeRawChart==goal.map and rawequal(saved.nativeOwner,nativeRoutingOwner)
            or not waypoint and not saved.nativeOwner)
        and path.current71542Graph==true and not path.caveLayered and saved.api and saved.nav==path.navVersion
        and (saved.faction==1 or saved.faction==2)
        and not (path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.signedAlternative
            or path.nearbyApproach or path.genericApproach or path.gromgolApproach or path.freewindApproach
            or path.continentProjectionCarrier or path.verifiedDryFeeder)) then return end
    local owner,settings,epoch=AT.char,AT.db,nativePinPlacementRevision
    if not clean(C_Map) or not C_Map then return end
    local has,get=C_Map.HasUserWaypoint,C_Map.GetUserWaypoint
    goal={map=goal.map,x=goal.x,y=goal.y}
    local points,costs,yards=path.waypoints,path.cumulativeYards,path.yards
    local zoneInk=AT.CheckCommittedZoneInk
    local provider,chartProvider,xyProvider=AT.GetBundledWalkingAPI,AT.GetRetainedDryChartInkAPI,AT.GetRetainedDryWalkAPI
    local maps,atlas=C_Map,AT.NQTDB
    return function(candidate,id,pose,target,holdPlacement,pinSwitch)
        if not (candidate==path and id==quest and goodPlace(pose) and pose.map==saved.map
            and goodPlace(target) and exactDryRetryGoal(target,goal)
            and rawequal(points,path.waypoints) and rawequal(costs,path.cumulativeYards) and yards==path.yards
            and path.navVersion==saved.nav and rawequal(AT.char,owner) and rawequal(AT.db,settings)
            and settings and settings.enabled~=false and settings.showQuestRoute~=false
            and rawequal(C_Map,maps) and (displayPlacementCurrent(epoch,waypoint,maps,has,get)
                or not waypoint and explicit71427.displaySwitchPlacementCurrent(epoch,maps,has,get,pinSwitch,saved.map))
            and rawequal(AT.NQTDB,atlas)
            and rawequal(AT.GetBundledWalkingAPI,provider) and rawequal(AT.GetRetainedDryChartInkAPI,chartProvider)
            and rawequal(AT.CheckCommittedZoneInk,zoneInk)
            and rawequal(AT.GetRetainedDryWalkAPI,xyProvider) and walkingFaction(saved.api)==saved.faction) then return end
        if pinSwitch~=nil and not (not waypoint and explicit71427.displaySwitchPlacementCurrent(epoch,maps,has,get,pinSwitch,saved.map)) then return end
        if waypoint then
            if not rawequal(saved.nativeOwner,nativeRoutingOwner) or safe(maps.HasUserWaypoint)~=true then return end
            if holdPlacement then
                -- Read-only existing paint. This placement must have been
                -- witnessed on its synchronous USER_WAYPOINT_UPDATED.
                local pin,chart,fault,absent=rawNativeWaypoint()
                if pin or chart or fault or not absent or nativeEventGuard or nativePendingOwner
                    or not nativeRoutingOwner or not rawequal(nativeRoutingOwner.placement,holdPlacement)
                    or nativeRoutingOwner.epoch~=epoch or nativePinPlacementRevision~=epoch
                    or not exactDryRetryGoal(holdPlacement,goal) then return end
            elseif not exactDryRetryGoal(rawNativeWaypoint(),goal) then return end
        end
        return saved
    end
end
local function displayPublication(path,quest,from,goal,lease)
    local saved=lastPublished
    if saved and saved.path==path then return saved end
    return safe(lease,path,quest,from,goal)
end
function AT.CheckPersistentDryDisplayInk(path,quest,from,goal,lease,inverseGap,forwardGap)
    local saved=safe(lease,path,quest,from,goal)
    if not saved then return false end
    local api
    if inverseGap or forwardGap then
        if safe(AT.CheckCommittedZoneInk,from,saved.api,forwardGap)~=true then return false end
        api=saved.api
    else api=safe(AT.GetBundledWalkingAPI,from,false) end
    local nav=clean(api) and rawequal(api,saved.api) and safe(api.NavVersion)
    return clean(nav) and nav==saved.nav and safe(lease,path,quest,from,goal)==saved
end

-- Retain the same local dry path when player UV is missing and the
-- native marker is either cleanly missing or positively unchanged.
-- The renderer must retain unrenewed prior-positive receipts for both;
-- this read-only check never authorizes a new solve or movement.
-- Both display-only readers separately require IsComplete false and
-- the original objective-row proof. Preserve explicit nil vs no result.
local function retainedTurnInClear(ok,...)
    if not ok or select("#",...)~=1 then return false end
    local value=...
    return clean(value) and (value==nil or value==false)
end
function AT.CheckRetainedDualGapInk(path,quest,from,goal,proof,ownerLease,displayLease,confirmedMarker)
    local saved,epoch,generation=displayPublication(path,quest,from,goal,displayLease),nativePinPlacementRevision,warmNativeGeneration
    local maps,log=C_Map,C_QuestLog
    local owner,settings=AT.char,AT.db
    local retained=AT.GetRetainedDryWalkAPI
    if not (saved and saved.path==path and saved.quest==quest and quest>0
        and saved.map==from.map and saved.road==false and not saved.turnIn
        and not saved.remoteChart and not saved.nativeOwner and not saved.openOwner
        and path.current71542Graph==true and not path.caveLayered and saved.api and saved.nav==path.navVersion
        and (saved.faction==1 or saved.faction==2)
        and goodPlace(goal) and goal.map==from.map and exactDryRetryGoal(saved.target,goal)
        and not (path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.signedAlternative
            or path.nearbyApproach or path.genericApproach or path.gromgolApproach or path.freewindApproach
            or path.continentProjectionCarrier or path.verifiedDryFeeder)
        and clean(maps) and type(maps)=="table" and clean(log) and type(log)=="table"
        and clean(retained) and type(retained)=="function" and type(proof)=="function") then return false end
    local nav,held,ready,complete=AT.GetWalkingNavigationID,log.IsOnQuest,log.ReadyForTurnIn,log.IsComplete
    local priority,turn,current=AT.HasPriorityWaypoint,AT.IsQuestTurnInNavigation,AT.IsCompletedNativeQuestObjectivePoint
    local best,position,has=maps.GetBestMapForUnit,maps.GetPlayerMapPosition,maps.HasUserWaypoint
    local nextMarker,scoped=log.GetNextWaypoint,log.GetNextWaypointForMap
    local function readable(f)return clean(f) and type(f)=="function" end
    if not (readable(nav) and readable(held) and readable(ready) and readable(complete)
        and readable(priority) and readable(turn) and readable(current) and readable(best)
        and readable(position) and readable(has) and readable(nextMarker) and readable(scoped)) then return false end
    local function flag(fn,expected,...)
        local value=safe(fn,...)
        return clean(value) and value==expected
    end
    local function exactOwner()
        local navOK,q,source=pcall(nav)
        if not navOK or not clean(q) or not clean(source) then return false end
        if q==nil and source==nil and readable(ownerLease)
            and safe(ownerLease)==true then q,source=quest,saved.source end
        local chart=safe(best,"player")
        if not finite(q) or q~=quest or not clean(source) or source~=saved.source
            or (source~="selected" and source~="nearby" and source~="hud" and source~="order" and source~="watched")
            or not flag(held,true,quest) or not retainedTurnInClear(pcall(ready,quest)) or not flag(complete,false,quest)
            or not flag(priority,false) or not flag(turn,false,quest) or not flag(current,false,quest,goal.map,goal.x,goal.y)
            or not flag(has,false) or not finite(chart) or chart~=from.map then return false end
        local a,pos=pcall(position,from.map,"player")
        local b,M,X,Y=pcall(nextMarker,quest)
        local c,U,V=pcall(scoped,quest,goal.map)
        local same
        if confirmedMarker then
            -- The body still resolves against the retained provider even when
            -- player UV is cold and the native objective marker is current.
            local marker=safe(AT.ClassifyRouteObjectiveMarker,goal.map,goal.x,goal.y,b,M,X,Y,c,U,V)
            same=clean(marker) and marker=="current"
        else
            same=b and c and clean(M) and clean(X) and clean(Y) and clean(U) and clean(V)
                and M==nil and X==nil and Y==nil and U==nil and V==nil
        end
        return a and clean(pos) and pos==nil and same
            and rawequal(C_Map,maps) and rawequal(C_QuestLog,log)
            and rawequal(maps.GetBestMapForUnit,best) and rawequal(maps.GetPlayerMapPosition,position)
            and rawequal(maps.HasUserWaypoint,has) and rawequal(log.GetNextWaypoint,nextMarker)
            and rawequal(log.GetNextWaypointForMap,scoped) and rawequal(log.IsOnQuest,held)
            and rawequal(log.ReadyForTurnIn,ready) and rawequal(log.IsComplete,complete)
            and rawequal(AT.GetWalkingNavigationID,nav) and rawequal(AT.HasPriorityWaypoint,priority)
            and rawequal(AT.IsQuestTurnInNavigation,turn) and rawequal(AT.IsCompletedNativeQuestObjectivePoint,current)
            and (lastPublished==saved or safe(displayLease,path,quest,from,goal)==saved) and nativePinPlacementRevision==epoch and warmNativeGeneration==generation
            and rawequal(AT.char,owner) and rawequal(AT.db,settings)
    end
    if not exactOwner() or safe(proof)~=true then return false end
    local api=safe(retained,from)
    if not clean(api) or not rawequal(api,saved.api) then return false end
    local version=safe(api.NavVersion)
    if not (clean(version) and version==saved.nav and walkingFaction(api)==saved.faction
        and rawequal(AT.GetRetainedDryWalkAPI,retained) and safe(proof)==true and exactOwner()) then return false end
    return true,function()
        return rawequal(AT.GetRetainedDryWalkAPI,retained) and safe(proof)==true and exactOwner()
    end
end

-- The same strict local ownership, now for a clean nil best-map sample
-- with current positive scoped XY and marker and an independent native
-- parent-zone proof supplied by the retained-only provider.
function AT.CheckRetainedDryChartInk(path,quest,from,goal,proof,ownerLease,xyGap,markerGap,displayLease,inverseGap)
    local saved,epoch,generation=displayPublication(path,quest,from,goal,displayLease),nativePinPlacementRevision,warmNativeGeneration
    local maps,log=C_Map,C_QuestLog
    local owner,settings=AT.char,AT.db
    local retained=AT.GetRetainedDryChartInkAPI
    local waypoint=quest==WAYPOINT_ID
    if not (saved and saved.path==path and saved.quest==quest and (waypoint or quest>0)
        and saved.map==from.map and saved.road==false and not saved.turnIn
        and not saved.remoteChart and not saved.openOwner and goodPlace(goal)
        and (waypoint and saved.source=="waypoint" and not saved.nativeProjection
            and saved.nativeRawChart==goal.map and rawequal(saved.nativeOwner,nativeRoutingOwner)
            or not waypoint and not saved.nativeOwner)
        and path.current71542Graph==true and not path.caveLayered and saved.api and saved.nav==path.navVersion
        and (saved.faction==1 or saved.faction==2)
        and goodPlace(goal) and goal.map==from.map and exactDryRetryGoal(saved.target,goal)
        and not (path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.signedAlternative
            or path.nearbyApproach or path.genericApproach or path.gromgolApproach or path.freewindApproach
            or path.continentProjectionCarrier or path.verifiedDryFeeder)
        and clean(maps) and type(maps)=="table" and clean(log) and type(log)=="table"
        and clean(retained) and type(retained)=="function" and type(proof)=="function") then return false end
    local nav,held,ready,complete=AT.GetWalkingNavigationID,log.IsOnQuest,log.ReadyForTurnIn,log.IsComplete
    local priority,turn,current=AT.HasPriorityWaypoint,AT.IsQuestTurnInNavigation,AT.IsCompletedNativeQuestObjectivePoint
    local best,position,has=maps.GetBestMapForUnit,maps.GetPlayerMapPosition,maps.HasUserWaypoint
    local nextMarker,scoped,get=log.GetNextWaypoint,log.GetNextWaypointForMap,maps.GetUserWaypoint
    local classify=AT.ClassifyRouteObjectiveMarker
    local function readable(f)return clean(f) and type(f)=="function" end
    if not (readable(nav) and readable(held) and readable(ready) and readable(complete)
        and readable(priority) and readable(turn) and readable(current) and readable(best)
        and readable(position) and readable(has) and (not waypoint or readable(get))
        and readable(nextMarker) and readable(scoped)) then return false end
    local function flag(fn,expected,...)
        local value=safe(fn,...)
        return clean(value) and value==expected
    end
    local function exactOwner()
        local navOK,q,source=pcall(nav)
        if not navOK or not clean(q) or not clean(source) then return false end
        if q==nil and source==nil and readable(ownerLease)
            and safe(ownerLease)==true then q,source=quest,saved.source end
        local readableChart,chart=pcall(best,"player")
        if waypoint then
            if not (finite(q) and q==quest and clean(source) and source=="waypoint"
                and readableChart and clean(chart) and chart==nil and flag(has,true)
                and rawequal(maps.GetUserWaypoint,get) and exactDryRetryGoal(rawNativeWaypoint(),goal)) then return false end
            local a,pos=pcall(position,from.map,"player")
            local px,py
            if a and clean(pos) and pos then px,py=safe(function()return pos:GetXY()end) end
            return (xyGap==true and a and clean(pos) and pos==nil
                    or xyGap~=true and finite(px) and finite(py) and px==from.x and py==from.y)
                and markerGap~=true and rawequal(C_Map,maps) and rawequal(maps.GetBestMapForUnit,best)
                and rawequal(maps.GetPlayerMapPosition,position) and rawequal(maps.HasUserWaypoint,has)
                and rawequal(maps.GetUserWaypoint,get) and rawequal(AT.GetWalkingNavigationID,nav)
                and (lastPublished==saved or safe(displayLease,path,quest,from,goal)==saved) and nativePinPlacementRevision==epoch and warmNativeGeneration==generation
                and rawequal(saved.nativeOwner,nativeRoutingOwner) and rawequal(AT.char,owner) and rawequal(AT.db,settings)
        end
        if not finite(q) or q~=quest or not clean(source) or source~=saved.source
            or (source~="selected" and source~="nearby" and source~="hud" and source~="order" and source~="watched")
            or not flag(held,true,quest) or not retainedTurnInClear(pcall(ready,quest)) or not flag(complete,false,quest)
            or not flag(priority,false) or not flag(turn,false,quest) or not flag(current,false,quest,goal.map,goal.x,goal.y)
            or not flag(has,false) or not readableChart or not clean(chart) or chart~=nil then return false end
        local a,pos=pcall(position,from.map,"player")
        local b,M,X,Y=pcall(nextMarker,quest)
        local c,U,V=pcall(scoped,quest,goal.map)
        local px,py
        if a and clean(pos) and pos then px,py=safe(function()return pos:GetXY()end) end
        local marker=AT.ClassifyRouteObjectiveMarker==classify and safe(classify,goal.map,goal.x,goal.y,b,M,X,Y,c,U,V)
        return a and b and c
            and (xyGap==true and clean(pos) and pos==nil
                or xyGap~=true and finite(px) and finite(py) and px==from.x and py==from.y)
            and (markerGap==true and marker=="empty" or markerGap~=true and marker=="current")
            and rawequal(C_Map,maps) and rawequal(C_QuestLog,log)
            and rawequal(maps.GetBestMapForUnit,best) and rawequal(maps.GetPlayerMapPosition,position)
            and rawequal(maps.HasUserWaypoint,has) and rawequal(log.GetNextWaypoint,nextMarker)
            and rawequal(log.GetNextWaypointForMap,scoped) and rawequal(log.IsOnQuest,held)
            and rawequal(log.ReadyForTurnIn,ready) and rawequal(log.IsComplete,complete)
            and rawequal(AT.GetWalkingNavigationID,nav) and rawequal(AT.HasPriorityWaypoint,priority)
            and rawequal(AT.IsQuestTurnInNavigation,turn) and rawequal(AT.IsCompletedNativeQuestObjectivePoint,current)
            and (lastPublished==saved or safe(displayLease,path,quest,from,goal)==saved) and nativePinPlacementRevision==epoch and warmNativeGeneration==generation
            and rawequal(AT.char,owner) and rawequal(AT.db,settings)
    end
    if not exactOwner() or safe(proof)~=true then return false end
    if inverseGap and (xyGap or markerGap or safe(displayLease,path,quest,from,goal)~=saved) then return false end
    local api,version,physical=safe(retained,from,xyGap==true,inverseGap==true)
    if not clean(api) or not rawequal(api,saved.api) or not readable(physical) then return false end
    if not (clean(version) and version==saved.nav and walkingFaction(api)==saved.faction
        and rawequal(AT.GetRetainedDryChartInkAPI,retained) and safe(proof)==true and exactOwner()) then return false end
    return true,function()
        return rawequal(AT.GetRetainedDryChartInkAPI,retained) and safe(physical)==true
            and safe(proof)==true and exactOwner()
    end
end

-- Minimap-only replacement receipt. A rejected solver publication is
-- not a new navigation owner. The renderer still has to prove the exact
-- native objective, current chart/floor and the old signed corridor.
function AT.CaptureDryReplacementInk(path,quest,from)
    local old=lastPublished
    if not (old and old.path==path and old.quest==quest and quest>0
        and old.map==from.map and old.road==false and not old.turnIn
        and not old.remoteChart and not old.nativeOwner and not old.openOwner
        and path.current71542Graph==true and old.target and old.target.map==from.map
        and not (path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.signedAlternative
            or path.nearbyApproach or path.genericApproach or path.gromgolApproach or path.freewindApproach
            or path.continentProjectionCarrier or path.verifiedDryFeeder)) then return end
    local generation,epoch=warmNativeGeneration,nativePinPlacementRevision
    local owner,settings=AT.char,AT.db
    local goal={map=old.target.map,x=old.target.x,y=old.target.y}
    local points=path.waypoints
    return function(origin,goalNow)
        local job,cache=state,candidateCache
        local published=lastPublished
        local function contains(list)
            for _,p in ipairs(list or {}) do if exactDryRetryGoal(p,goal) then return true end end
        end
        if not (old.visualReplan and job and cache and job.quest==quest and job.source==old.source
            and job.from.map==old.map and origin.map==old.map and job.api==old.api and job.nav==old.nav
            and job.road==false and not job.turnIn and not job.retry
            and job.faction==old.faction and cache.quest==quest and not cache.turnIn
            and (contains(cache.points) or contains(cache.backups)) and exactDryRetryGoal(goalNow,goal)
            and rawequal(path.waypoints,points) and rawequal(AT.char,owner) and rawequal(AT.db,settings)
            and warmNativeGeneration==generation and nativePinPlacementRevision==epoch
            and (not published and job.cancel or published and published.path==job.path
                and published.source==old.source and exactDryRetryGoal(published.target,goal))) then return false end
        local api=safe(AT.GetBundledWalkingAPI,origin,false)
        if not clean(api) or not rawequal(api,old.api) then return false end
        local nav=safe(api.NavVersion)
        return clean(nav) and nav==old.nav and walkingFaction(api)==old.faction
            and state==job and candidateCache==cache and lastPublished==published
            and warmNativeGeneration==generation and nativePinPlacementRevision==epoch
    end
end

function AT.ReplanQuestWalking(path)
    if path and path.sw71542 then AT.StopSW71542();return end
    if path and path.explicit71427 and explicit71427.held and explicit71427.held.path==path then
        explicit71427.stop()
        return
    end
    -- Drop rejected published geometry, not a useful replacement already
    -- being calculated for the same navigation job.
    if not lastPublished or lastPublished.path~=path then return end
    lastPublished.visualReplan=true
    lastPublished,lastRouteProgress=nil,nil
    if state and state.path==path then clear() end
end

-- Renderers already resolved the selected pin this paint. Match the
-- same owner as well as coordinates without a second native waypoint read.
-- This is a draw receipt only for the currently published owned quest.
-- Neither this check nor its caller can move the walking cursor.
function AT.ConfirmAutomaticObjectiveBodyPaint(path,quest,map,goal)
    local saved=lastPublished
    local maps=C_Map
    local char,db=AT.char,AT.db
    local read=AT.ReadAutomaticExteriorPoint
    local faction=safe(UnitFactionGroup,"player")
    local _,build=safe(GetBuildInfo)
    if not (saved and path and saved.path==path and saved.quest==quest and saved.map==map
        and saved.road==false and not saved.turnIn and not saved.nativeOwner and not saved.openOwner
        and exactDryRetryGoal(saved.target,goal) and goal.map==map and ownAutoQuest(quest,"nearby")
        and (build=="71139" or build=="71309" or build=="71346")
        and (faction=="Alliance" and saved.faction==1 or faction=="Horde" and saved.faction==2)
        and maps and char and safe(maps.GetBestMapForUnit,"player")==map
        and safe(maps.HasUserWaypoint)==false and type(maps.GetUserWaypoint)=="function"
        and verifiedOutdoors() and travelSuspension()==nil
        and OpenMap==nil and OpenMapAPI==nil and MapWiseAPI==nil) then return false end
    local get,has=maps.GetUserWaypoint,maps.HasUserWaypoint
    local ok,waypoint=pcall(get)
    if not ok or not clean(waypoint) or waypoint~=nil then return false end
    local point=safe(read,quest,map,"nearby")
    return exactDryRetryGoal(point,goal) and lastPublished==saved and rawequal(maps,C_Map)
        and OpenMap==nil and OpenMapAPI==nil and MapWiseAPI==nil
        and rawequal(get,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
        and rawequal(char,AT.char) and rawequal(db,AT.db) and rawequal(read,AT.ReadAutomaticExteriorPoint)
        and safe(UnitFactionGroup,"player")==faction and safe(maps.HasUserWaypoint)==false
        and ownAutoQuest(quest,"nearby")
end

function AT.DoesPublishedWaypointMatch(path,openOwner,rawChart)
    if path and path.sw71542 then
        return openOwner==nil and safe(AT.CheckSW71542,path,rawChart)==true
    end
    if path and path.explicit71427 then
        return openOwner==nil and AT.CanPaintExplicit71427Waypoint(path,rawChart)==true
    end
    local saved=lastPublished
    return saved~=nil and saved.path==path and saved.quest==WAYPOINT_ID
        and rawequal(saved.nativeOwner,nativeRoutingOwner)
        and rawequal(saved.openOwner,openOwner) and saved.nativeRawChart==rawChart
end

-- Reuse the existing quarter-second cross-zone body receipt. A paint
-- witness never asks the player position API again or changes the pin.
function AT.CaptureNativeAuthoredStandPaint(path,goal,epoch,side)
    local s=lastPublished
    local body=s and s.nativeSeamPaint
    local maps,read=C_Map,AT.IsBundledNativeAuthoredStandPaint
    local owner=nativeRoutingOwner
    local function current()
        local t=time()
        return s and rawequal(lastPublished,s) and rawequal(s.path,path)
            and s.quest==WAYPOINT_ID and s.map==1446 and s.road==false and not s.openOwner
            and s.nativeRawChart==1449 and not s.stockOverview and s.nativeProjection==nil
            and not s.startedWithoutFloor and s.floorWorld==1 and rawequal(s.nativeOwner,owner)
            and (not s.rawPin or exactDryRetryGoal(s.rawPin,goal)) and exactDryRetryGoal(s.target,goal)
            and owner and exactDryRetryGoal(owner.placement,goal)
            and rawequal(owner,nativeRoutingOwner) and nativePinPlacementRevision==epoch and owner.epoch==epoch
            and body and rawequal(s.nativeSeamPaint,body) and body.map==1446 and body.world==1
            and finite(t) and finite(body.at) and t>=body.at and t-body.at<.25
            and not body.overview and body.epoch==epoch and rawequal(body.owner,owner)
            and rawequal(maps,C_Map) and rawequal(body.maps,maps) and rawequal(body.body,UnitPosition)
            and rawequal(body.pose,maps.GetPlayerMapPosition) and rawequal(body.has,maps.HasUserWaypoint)
            and rawequal(body.get,maps.GetUserWaypoint) and rawequal(body.char,AT.char) and rawequal(body.db,AT.db)
            and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
            and (side=="Alliance" and s.faction==1 or side=="Horde" and s.faction==2)
            and rawequal(read,AT.IsBundledNativeAuthoredStandPaint)
    end
    if not (current() and safe(read,path,goal,body.x,body.y,body.z)==true and current()) then return end
    return current
end

-- The projection retry may complete only an original terminal edge
-- of the current ordinary directly owned manual pin. This proof does
-- not choose a different pin, re-run walking, or authorize arrival.
function AT.IsExactPublishedTerminalPinEdge(path,goal)
    local saved=lastPublished
    if not (saved and saved.path==path and saved.quest==WAYPOINT_ID and saved.road==false
        and clean(path) and type(path)=="table" and path.roadAware==false
        and exactDryRetryGoal(saved.target,goal) and goal.map==saved.map) then return false end
    local open=saved.openOwner
    local token=open and saved.stationaryOpen or not open and saved.stationaryStock
    local proof=token and token.cellTail
    local side=safe(UnitFactionGroup,"player")
    local faction=saved.faction==1 and "Alliance" or saved.faction==2 and "Horde"
    local _,build=safe(GetBuildInfo)
    if not (proof and faction and clean(side) and side==faction and clean(build) and build==token.build
        and proof.epoch==nativePinPlacementRevision and token.maps==C_Map
        and rawequal(token.character,AT.char) and rawequal(token.db,AT.db)
        and rawequal(proof.atlas,AT.NQTDB) and rawequal(proof.atlas.RouteWorlds,proof.worlds)
        and (saved.floorWorld==0 or saved.floorWorld==1) and rawequal(proof.worlds[saved.floorWorld],proof.terrain)
        and rawequal(proof.terrain.tiles,proof.tiles) and rawequal(proof.cell,AT.IsBundledRawStockWaypointCell)
        and rawequal(token.forward,C_Map.GetWorldPosFromMapPos) and rawequal(token.vector,CreateVector2D)
        and (open and exactDryRetryGoal(token.open,goal) and rawequal(open,openMapWalkOwner)
            or not open and token.scopedPin and exactDryRetryGoal(token.scopedPin,goal)
                and rawequal(token.scopedPin.owner,nativeRoutingOwner))
        and AT.DoesPublishedWaypointMatch(path,open,saved.nativeRawChart)
        and not (path.verifiedDryFeeder or path.openMapCrossZoneProjection or path.coldForwardWaypoint
            or path.continentProjectionCarrier or path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.questSurveyPhase or path.signedAlternative or path.caveStaging
            or path.gromgolApproach or path.freewindApproach or path.durotarFloorArc or path.teldrassilFloorArc)) then return false end
    local points,costs=proof.points,proof.costs
    local n=#proof.trace
    if not (n>=2 and n<=128 and rawequal(points,path.waypoints) and rawequal(costs,path.cumulativeYards)
        and #points==n and #costs==n and finite(path.yards) and path.yards==proof.yards) then return false end
    local function unchanged()
        for i=n-1,n do
            local p,r=points[i],proof.trace[i]
            if not (rawequal(p,r[1]) and goodPlace(p) and p.map==goal.map and p.map==r[2]
                and p.x==r[3] and p.y==r[4] and finite(costs[i]) and costs[i]==r[5]) then return false end
        end
        return true
    end
    if not unchanged() then return false end
    local w,vec=safe(token.forward,goal.map,safe(token.vector,goal.x,goal.y))
    local x,y
    if clean(vec) and vec then x,y=safe(function() return vec:GetXY() end) end
    return finite(w) and w==saved.floorWorld and finite(x) and finite(y)
        and safe(proof.cell,points[n],w,x,y)==true and unchanged()
        and lastPublished==saved and nativePinPlacementRevision==proof.epoch
end

-- A controller service line cannot reuse a route solved for another
-- character, build, faction, physical world, or unowned native marker.
function AT.IsPublishedNativeTownWalk(path,goal,service,side,build,world)
    local saved=lastPublished
    local t=saved and saved.townPaint
    return t~=nil and rawequal(t.service,service) and t.build==build and t.world==world
        and rawequal(t.maps,C_Map) and rawequal(t.character,AT.char) and rawequal(t.db,AT.db)
        and (side=="Alliance" and saved.faction==1 or side=="Horde" and saved.faction==2)
        and goal.map==saved.map and exactDryRetryGoal(saved.target,goal)
        and AT.DoesPublishedWaypointMatch(path,nil,goal.map)==true
end

-- Read-only paint authority for an already solved local Journey walk
-- or an exact NPC bookmark placed by Quest Search. Neither supplies a
-- replacement target or confirms quest availability.
function AT.CaptureOpenMapGuideWalk(path,quest,goal,module)
    local saved,job,c=lastPublished,state,candidateCache
    local offered=job and job.guideController
    local search=job and job.guideSearch==true
    local checkGuide=search and AT.CaptureLevelGuideSearchWalk or not search and AT.CaptureLevelGuideJourneyWalk
    if not (saved and job and c and type(offered)=="function" and rawequal(job.guideReader,checkGuide)
        and clean(path) and type(path)=="table" and job.path==path and saved.path==path and saved.quest==quest
        and job.quest==quest and job.source=="guide" and job.road==false and saved.road==false and path.roadAware==false
        and not (job.turnIn or job.usingBackup or c.stale or c.turnIn or path.caveStaging
            or path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.signedAlternative or path.verifiedDryFeeder
            or path.questSurveyPhase or path.nearbyApproach or path.observedApproach or path.verifiedTurnInApproach
            or path.durotarFloorArc or path.teldrassilFloorArc or path.gromgolApproach or path.freewindApproach)
        and c.quest==quest and c.key==job.key and c.key==saved.key and #c.points==1 and goodPlace(goal)
        and exactDryRetryGoal(c.points[1],goal) and exactDryRetryGoal(saved.target,goal)
        and goal.map==saved.map and c.map==goal.map and job.from.map==goal.map
        and path.navVersion==job.nav) then return end
    local way,dist=path.waypoints,path.cumulativeYards
    if not (clean(way) and type(way)=="table" and clean(dist) and type(dist)=="table"
        and #way==#dist and #way>=2 and #way<=128 and finite(path.yards) and path.yards>0 and dist[#way]==path.yards) then return end
    local maps,api,provider=C_Map,OpenMapAPI,OpenMap
    local character,settings=AT.char,AT.db
    local _,build=safe(GetBuildInfo)
    local issued=job.guideScope
    local world,map,gx,gy=job.originWorld,goal.map,goal.x,goal.y
    local side=job.faction==1 and "Alliance" or job.faction==2 and "Horde"
    local atlas=AT.NQTDB
    local worlds=atlas and atlas.RouteWorlds
    local terrain=worlds and (world==0 or world==1) and worlds[world]
    -- The native placement announcement may arrive after the Search
    -- route started. Only Search proves the current raw pin on every
    -- paint; the per-paint epoch still rejects changes during a draw.
    if not (issued and rawequal(issued.atlas,atlas) and rawequal(issued.maps,maps)
        and rawequal(issued.character,character) and rawequal(issued.settings,settings)
        and issued.build==build and (search or issued.epoch==nativePinPlacementRevision)
        and terrain and terrain.tiles and side and clean(build) and
        (build=="71139" or build=="71309" or build=="71346") and character and settings and maps
        and clean(module) and type(module)=="table" and clean(api) and type(api)=="table"
        and clean(provider) and type(provider)=="table") then return end
    local tiles=terrain.tiles
    local resolve,pin=provider.GetModule,module.WaypointPoint
    local best,pose,info,city=maps.GetBestMapForUnit,maps.GetPlayerMapPosition,maps.GetMapInfo,maps.IsCityMap
    local fwd,inv,vector,body=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,CreateVector2D,UnitPosition
    local present,read=maps.HasUserWaypoint,maps.GetUserWaypoint
    local ground,endpoint,cell=AT.IsRecoveredWaypointOriginGround,AT.IsBundledColdOutdoorPin,AT.IsBundledRawStockWaypointCell
    local nav,service=AT.GetWalkingNavigationID,AT.GetTownServiceWaypoint
    local epoch,yards=nativePinPlacementRevision,path.yards
    local identity={}
    local function value(fn,...)
        if not clean(fn) or type(fn)~="function" then return false end
        local ok,a,b,c,d=pcall(fn,...)
        return ok and clean(a) and clean(b) and clean(c) and clean(d),a,b,c,d
    end
    local function currentOwners()
        local ok,id,x,y,v=value(pin)
        local checked,stock=value(read)
        local checkedHas,has=value(present)
        local townChecked,town=value(service)
        return AT.IsNoncompetingOpenMapNativePin(ok,id,x,y,v,search and goal or nil)
            and checked and checkedHas and (search and stock~=nil and has==true or not search and stock==nil and has==false)
            and (service==nil or townChecked and town==nil)
            and rawequal(safe(resolve,provider,"worldmap",true),module)
    end
    local function same()
        return rawequal(state,job) and rawequal(lastPublished,saved) and rawequal(candidateCache,c)
            and rawequal(job.path,path) and rawequal(path.waypoints,way) and rawequal(path.cumulativeYards,dist)
            and path.yards==yards and rawequal(AT.char,character) and rawequal(AT.db,settings)
            and settings.enabled~=false and settings.showQuestRoute~=false and epoch==nativePinPlacementRevision
            and rawequal(AT.NQTDB,atlas) and rawequal(atlas.RouteWorlds,worlds) and rawequal(worlds[world],terrain)
            and rawequal(terrain.tiles,tiles) and rawequal(OpenMapAPI,api) and rawequal(OpenMap,provider)
            and rawequal(provider.GetModule,resolve) and rawequal(module.WaypointPoint,pin)
            and rawequal(C_Map,maps) and rawequal(maps.GetBestMapForUnit,best)
            and rawequal(maps.GetPlayerMapPosition,pose) and rawequal(maps.GetMapInfo,info)
            and rawequal(maps.IsCityMap,city) and rawequal(maps.GetWorldPosFromMapPos,fwd)
            and rawequal(maps.GetMapPosFromWorldPos,inv) and rawequal(maps.HasUserWaypoint,present)
            and rawequal(maps.GetUserWaypoint,read) and rawequal(CreateVector2D,vector) and rawequal(UnitPosition,body)
            and rawequal(AT.GetWalkingNavigationID,nav) and rawequal(AT.GetTownServiceWaypoint,service)
            and (search and rawequal(AT.CaptureLevelGuideSearchWalk,checkGuide)
                or not search and rawequal(AT.CaptureLevelGuideJourneyWalk,checkGuide))
            and rawequal(AT.IsRecoveredWaypointOriginGround,ground) and rawequal(AT.IsBundledColdOutdoorPin,endpoint)
            and rawequal(AT.IsBundledRawStockWaypointCell,cell) and goal.map==map and goal.x==gx and goal.y==gy
    end
    local function worldPoint(p)
        local w,v=safe(fwd,p.map,safe(vector,p.x,p.y))
        if finite(w) and w==world and clean(v) and v then
            local x,y=safe(function()return v:GetXY()end)
            if finite(x) and finite(y) then return x,y,v end
        end
    end
    local function searchPhase()
        return safe(IsSwimming)==false and safe(IsFlying)==false and safe(IsFalling)==false
            and safe(UnitOnTaxi,"player")==false and safe(UnitInVehicle,"player")==false
            and safe(UnitIsDeadOrGhost,"player")==false and safe(InCombatLockdown)==false and verifiedOutdoors()
    end
    local function dry()
        if search and not searchPhase() then return end
        local report=safe(info,map)
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        local _,version=safe(GetBuildInfo)
        local f=safe(UnitFactionGroup,"player")
        local id,source=safe(nav)
        if not (finite(id) and id==quest and clean(source) and source=="guide"
            and clean(f) and f==side and clean(version) and version==build and verifiedOutdoors()
            and safe(InCombatLockdown)==false and safe(best,"player")==map and safe(city,map)==false
            and clean(report) and type(report)=="table") then return end
        local mk,kind,parent=rawget(report,"mapID"),rawget(report,"mapType"),rawget(report,"parentMapID")
        if not (finite(mk) and mk==map and finite(kind) and kind==zone and finite(parent)
            and parent==(world==0 and 1415 or 1414)) then return end
        local p=safe(pose,map,"player")
        local u,v
        if clean(p) and p then u,v=safe(function()return p:GetXY()end) end
        local from={map=map,x=u,y=v}
        if not goodPlace(from) or u==0 and v==0 then return end
        local x,y,vec=worldPoint(from)
        local a,b,z,w=safe(body,"player")
        if not (finite(x) and finite(y) and finite(a) and finite(b) and finite(z) and finite(w) and w==world
            and (x-a)^2+(y-b)^2<=.02^2 and isExactWorldOrigin(maps,world,vec,map,u,v)
            and safe(ground,from,world,a,b,z)==true) then return end
        return a,b,z
    end
    if not (same() and currentOwners() and safe(offered)==true) then return end
    local startX,startY,startZ=dry()
    local goalX,goalY,vec=worldPoint(goal)
    if not (startX and finite(goalX) and finite(goalY) and isExactWorldOrigin(maps,world,vec,map,gx,gy)
        and safe(endpoint,goal,world)==true and safe(cell,way[#way],world,goalX,goalY)==true) then return end
    local previous=-1
    for i=1,#way do
        local p,d=way[i],dist[i]
        if not (clean(p) and goodPlace(p) and p.map==map and finite(d) and d>=0 and d>=previous) then return end
        identity[i]={p,p.x,p.y,d}
        previous=d
    end
    return function()
        if not (same() and currentOwners() and safe(offered)==true and #identity==#way and #way==#dist
            and path.roadAware==false and path.navVersion==job.nav) then return false end
        for i=1,#way do
            local p,w=way[i],identity[i]
            if not (clean(p) and rawequal(p,w[1]) and goodPlace(p) and p.map==map and p.x==w[2] and p.y==w[3]
                and finite(dist[i]) and dist[i]==w[4]) then return false end
        end
        local a,b,z=dry()
        local X,Y,point=worldPoint(goal)
        return a==startX and b==startY and z==startZ and X==goalX and Y==goalY
            and isExactWorldOrigin(maps,world,point,map,gx,gy)
            and (not search or searchPhase() and currentOwners() and safe(offered)==true) and same()
    end,search
end

-- Only the existing signed outdoor Scrimshank staging leg. The live
-- cave objective stays selected; neither its floor nor arrival is inferred.
function AT.CaptureOpenMapScrimshankApproach(path,goal,module,source)
    local saved,job=lastPublished,state
    local maps,log,stock,character,settings=C_Map,C_QuestLog,C_SuperTrack,AT.char,AT.db
    local stage=AT.GetScrimshankStagingTarget
    if source~="selected" or not (saved and job and saved.path==path and job.path==path
        and saved.quest==10 and saved.map==1446 and saved.road==false and not saved.turnIn
        and job.quest==10 and job.source==source and not job.turnIn and job.key=="scrimshank-exterior-71139"
        and job.key==saved.key and exactDryRetryGoal(saved.target,job.best) and goodPlace(goal) and goal.map==1446
        and maps and log and stock and character and settings and clean(module) and type(module)=="table"
        and clean(stage) and type(stage)=="function" and clean(path) and type(path)=="table"
        and path.roadAware==false and not (path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.signedAlternative or path.nearbyApproach or path.observedApproach or path.verifiedDryFeeder
            or path.gromgolApproach or path.freewindApproach or path.durotarFloorArc or path.teldrassilFloorArc)) then return end
    local points,cost=path.waypoints,path.cumulativeYards
    if not (clean(points) and type(points)=="table" and #points>=2 and #points<=512
        and clean(cost) and type(cost)=="table" and #cost==#points and cost[1]==0
        and finite(path.yards) and path.yards>0 and cost[#points]==path.yards
        and goodPlace(points[#points]) and points[#points].map==1446) then return end
    local trace,last={},-1
    for i,p in ipairs(points) do
        local d=cost[i]
        if not goodPlace(p) or p.map~=1446 or not finite(d) or d<=last then return end
        trace[i]={p,p.x,p.y,d}
        last=d
    end

    local api,addon,side,buildRead=OpenMapAPI,OpenMap,safe(UnitFactionGroup,"player"),GetBuildInfo
    local _,build=safe(buildRead)
    local resolve,read=addon and addon.GetModule,module.WaypointPoint
    local get,has,best,pose=maps.GetUserWaypoint,maps.HasUserWaypoint,maps.GetBestMapForUnit,maps.GetPlayerMapPosition
    local info,city,forward,inverse=maps.GetMapInfo,maps.IsCityMap,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
    local body,vec,ground,cell=UnitPosition,CreateVector2D,AT.IsRecoveredWaypointOriginGround,AT.IsBundledRawStockWaypointCell
    local scoped,global,obj,held,ready=log.GetNextWaypointForMap,log.GetNextWaypoint,log.GetQuestObjectives,log.IsOnQuest,log.ReadyForTurnIn
    local tracked,track,priority=stock.GetSuperTrackedQuestID,stock.IsSuperTrackingQuest,stock.GetHighestPrioritySuperTrackingType
    local epoch,goalX,goalY=nativePinPlacementRevision,goal.x,goal.y
    local db=AT.NQTDB
    local terrain=db and db.RouteWorlds and db.RouteWorlds[1]
    local tiles=terrain and terrain.tiles
    local items=db and db.ObjectPickupApproaches
    local named=db and db.NamedObjectPickups
    local targetMap=1446
    if not (clean(build) and (build=="71139" or build=="71309" or build=="71346")
        and (side=="Alliance" and saved.faction==1 or side=="Horde" and saved.faction==2)
        and clean(resolve) and type(resolve)=="function" and clean(read) and type(read)=="function"
        and terrain and tiles and items and named) then return end
    local function off(fn,...)
        local x=safe(fn,...);return clean(x) and x==false
    end
    local function xy(p)
        if clean(p) and p then return safe(p.GetXY,p) end
    end
    local function typed(i,k,p)
        local t=safe(info,i)
        if not clean(t) or type(t)~="table" then return false end
        local a,b,c=rawget(t,"mapID"),rawget(t,"mapType"),rawget(t,"parentMapID")
        return finite(a) and a==i and finite(b) and b==k and finite(c) and c==p
    end
    local function identities()
        local _,b=safe(buildRead)
        return clean(b) and b==build and rawequal(GetBuildInfo,buildRead) and rawequal(lastPublished,saved)
            and rawequal(state,job) and rawequal(job.path,path) and rawequal(saved.path,path) and rawequal(path.waypoints,points)
            and rawequal(path.cumulativeYards,cost) and #points==#trace and #cost==#trace
            and path.yards==trace[#trace][4] and goal.map==targetMap and goal.x==goalX and goal.y==goalY
            and rawequal(maps,C_Map) and rawequal(log,C_QuestLog) and rawequal(stock,C_SuperTrack)
            and rawequal(character,AT.char) and rawequal(settings,AT.db) and settings.enabled~=false and settings.showQuestRoute~=false
            and rawequal(AT.GetScrimshankStagingTarget,stage) and rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
            and rawequal(addon.GetModule,resolve) and rawequal(module.WaypointPoint,read)
            and rawequal(maps.GetUserWaypoint,get) and rawequal(maps.HasUserWaypoint,has)
            and rawequal(maps.GetBestMapForUnit,best) and rawequal(maps.GetPlayerMapPosition,pose)
            and rawequal(maps.GetMapInfo,info) and rawequal(maps.IsCityMap,city)
            and rawequal(maps.GetWorldPosFromMapPos,forward) and rawequal(maps.GetMapPosFromWorldPos,inverse)
            and rawequal(UnitPosition,body) and rawequal(CreateVector2D,vec)
            and rawequal(AT.IsRecoveredWaypointOriginGround,ground) and rawequal(AT.IsBundledRawStockWaypointCell,cell)
            and rawequal(log.GetNextWaypointForMap,scoped) and rawequal(log.GetNextWaypoint,global)
            and rawequal(log.GetQuestObjectives,obj) and rawequal(log.IsOnQuest,held) and rawequal(log.ReadyForTurnIn,ready)
            and rawequal(stock.GetSuperTrackedQuestID,tracked) and rawequal(stock.IsSuperTrackingQuest,track)
            and rawequal(stock.GetHighestPrioritySuperTrackingType,priority) and epoch==nativePinPlacementRevision
            and rawequal(AT.NQTDB,db) and rawequal(db.RouteWorlds and db.RouteWorlds[1],terrain)
            and rawequal(terrain.tiles,tiles) and rawequal(db.ObjectPickupApproaches,items) and rawequal(db.NamedObjectPickups,named)
    end
    local function noPin()
        local a,p=pcall(get)
        local b,i,x,y,own=pcall(read)
        return a and clean(p) and p==nil and off(has) and b and clean(i) and i==nil and clean(x) and x==nil
            and clean(y) and y==nil and clean(own) and (own==nil or own==false)
            and rawequal(safe(resolve,addon,"worldmap",true),module)
    end
    local function phase()
        local q,s=safe(AT.GetWalkingNavigationID)
        return finite(q) and q==10 and clean(s) and s==source and safe(UnitFactionGroup,"player")==side
            and safe(best,"player")==targetMap and off(city,targetMap) and verifiedOutdoors()
            and off(IsSwimming) and off(IsFlying) and off(IsFalling) and off(UnitOnTaxi,"player")
            and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
    end
    local function current()
        if not (identities() and phase() and noPin()
            and typed(1414,Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2,947)
            and typed(targetMap,Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3,1414)
            and safe(held,10)==true and off(ready,10) and safe(track)==true and safe(tracked)==10) then return false end
        local questPriority=Enum and Enum.SuperTrackingType and Enum.SuperTrackingType.Quest
        if questPriority~=nil and safe(priority)~=questPriority then return false end
        for _,k in ipairs(postCreditStockConflicts) do
            local f=rawget(stock,k)
            if not clean(f) or type(f)=="function" and not off(f) then return false end
        end
        local u,v=safe(scoped,10,targetMap)
        local id,a,b=safe(global,10)
        if not finite(u) or not finite(v) or not finite(a) or not finite(b) or id~=targetMap
            or u~=goalX or v~=goalY or a~=u or b~=v then return false end
        local rows=safe(obj,10)
        local item=clean(rows) and type(rows)=="table" and #rows==1 and rawget(rows,1)
        if not (clean(item) and type(item)=="table" and rawget(item,"finished")==false
            and rawget(item,"type")=="item" and rawget(item,"numFulfilled")==0 and rawget(item,"numRequired")==1) then return false end
        local itemID,oid=rawget(item,"itemID"),rawget(item,"objectiveID")
        if not clean(itemID) or not clean(oid) or itemID~=nil and itemID~=8593 or oid~=nil and oid~=380049
            or itemID~=8593 and oid~=380049 then return false end
        local stop,selected=safe(stage,10,targetMap)
        if not exactDryRetryGoal(stop,saved.target) or not exactDryRetryGoal(selected,goal) then return false end
        -- The ordinary dry solver can end at the signed cell center.
        -- Require both points on that same vetted cell, within the
        -- renderer's existing quarter-yard staging limit.
        local finish=points[#points]
        local w,p=safe(forward,targetMap,safe(vec,stop.x,stop.y))
        local W,q=safe(forward,targetMap,safe(vec,finish.x,finish.y))
        local x,y=xy(p)
        local X,Y=xy(q)
        if not (finite(w) and w==1 and finite(W) and W==1 and finite(x) and finite(y) and finite(X) and finite(Y)
            and (x-X)^2+(y-Y)^2<=.24^2 and safe(cell,stop,1,X,Y)==true and safe(cell,finish,1,x,y)==true) then return false end
        for i,r in ipairs(trace) do
            local p=points[i]
            if not rawequal(p,r[1]) or not goodPlace(p) or p.map~=targetMap or p.x~=r[2] or p.y~=r[3] or cost[i]~=r[4] then return false end
        end
        local native=safe(pose,targetMap,"player")
        local x,y=xy(native)
        if not goodPlace({map=targetMap,x=x,y=y}) or x==0 and y==0 then return false end
        local w,p=safe(forward,targetMap,native)
        local X,Y=xy(p)
        local bx,by,z,area=safe(body,"player")
        if not (finite(w) and w==1 and finite(area) and area==w and finite(X) and finite(Y)
            and finite(bx) and finite(by) and finite(z) and (bx-X)^2+(by-Y)^2<=.10^2) then return false end
        local id,q=safe(inverse,w,p,targetMap)
        local a,b=xy(q)
        if not (finite(id) and id==targetMap and finite(a) and finite(b)
            and math.abs(a-x)<=1e-7 and math.abs(b-y)<=1e-7
            and safe(ground,{map=targetMap,x=x,y=y},w,bx,by,z)==true
            and noPin() and phase()) then return false end
        local A,B,Z,W=safe(body,"player")
        return finite(A) and finite(B) and finite(Z) and finite(W) and W==w
            and (A-bx)^2+(B-by)^2<=.03^2 and math.abs(Z-z)<=.10 and identities()
    end
    if current() then return current end
end

-- Present only the already-solved native nearby objective on the active
-- OpenMap controller. A rendered line is not a new target, tracking,
-- route solve, pin/arrival authority, or permission to use recorded-only
-- or protected positions.
-- Only the already-admitted item routes measured under both native roles
-- may keep their proven OpenMap geometry when the player clears supertrack
-- but keeps the sole manual quest watch. This does not select or track it.
local function selectedWatchItemSite(quest,goal)
    if not goodPlace(goal) or goal.map~=1449 then return end
    if quest==4290 and goal.x==.6843 and goal.y==.5684 then return 383350
    elseif quest==3881 and goal.x==.6840 and goal.y==.3657 then return 382969
    elseif quest==3881 and goal.x==.3849 and goal.y==.6624 then return 382970 end
end

local function selectedWatchItemStamp(live,site)
    local single=site==383350
    if not clean(live) or type(live)~="table" or #live~=(single and 1 or 2) then return end
    local seen={}
    for i=1,#live do
        local row=rawget(live,i)
        if not clean(row) or type(row)~="table" then return end
        local id,item,kind=rawget(row,"objectiveID"),rawget(row,"itemID"),rawget(row,"type")
        local rid,other=rawget(row,"objectiveId"),rawget(row,"itemId")
        local quota,n,done=rawget(row,"numRequired"),rawget(row,"numFulfilled"),rawget(row,"finished")
        if not (finite(id) and finite(item) and clean(kind) and kind=="item"
            and clean(rid) and (rid==nil or rid==id) and clean(other) and (other==nil or other==item)
            and finite(quota) and quota==1 and finite(n) and clean(done) and type(done)=="boolean"
            and done==(id~=site) and n==(done and 1 or 0) and not seen[id]
            and (single and id==383350 and item==11504 or not single
                and (id==382969 and item==11113 or id==382970 and item==11112))) then return end
        seen[id]=true
    end
    return seen[site] and site or nil
end


-- Record a short exact selected item path only after it actually drew on
-- Stock with this already-installed controller dormant. It can later
-- carry geometry, never an old selection or a provider's paint permission.
function AT.RecordStockItemWatchPrior(snapshot,frame,canvas)
    local s,c=lastPublished,candidateCache
    local goal=snapshot.selected
    local site=selectedWatchItemSite(snapshot.quest,goal)
    local issued=site and s and s.nativeSelectedController
    if not (issued and issued.stockItemWatch==nil and snapshot.path==s.path and snapshot.quest==s.quest
        and c and not c.stale and c.quest==s.quest and c.key==s.key and not c.turnIn and #c.points==1
        and exactDryRetryGoal(c.points[1],goal) and exactDryRetryGoal(s.target,goal)) then return end
    -- One bounded attempt per newly published path, not on every redraw.
    issued.stockItemWatch=false
    local p,path,quest=issued.owner,s.path,s.quest
    local api,addon,aim=OpenMapAPI,OpenMap,MapWiseAPI
    local maps,log,stock=C_Map,C_QuestLog,C_SuperTrack
    if not (p and s.road==false and clean(api) and type(api)=="table" and finite(api.major) and api.major==1
        and finite(api.version) and api.version==7 and clean(addon) and type(addon)=="table"
        and clean(aim) and aim==nil and p.maps==maps and p.log==log and p.stock==stock
        and safe(issued.current)==true and issued.world==1 and path.roadAware==false
        and path.navVersion=="NQTDB-dry-multiworld-faction-1" and not (path.verifiedDryFeeder
            or path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.signedAlternative
            or path.questSurveyPhase or path.caveStaging or path.nearbyApproach or path.observedApproach
            or path.verifiedTurnInApproach or path.durotarFloorArc or path.teldrassilFloorArc
            or path.gromgolApproach or path.freewindApproach)) then return end
    local r={site=site,path=path,epoch=nativePinPlacementRevision,provider=api,addon=addon,frame=frame,
        chart=frame.GetMapID,canvas=canvas,getCanvas=frame.GetCanvas,visible=frame.IsVisible,alpha=canvas.GetAlpha,
        points=path.waypoints,distances=path.cumulativeYards,yards=path.yards,trace={},stage="selected"}
    local chart,visible,getCanvas,alpha=r.chart,r.visible,r.getCanvas,r.alpha
    if not (safe(visible,frame)==true and rawequal(safe(getCanvas,frame),canvas) and safe(alpha,canvas)==1
        and type(r.points)=="table" and clean(r.points) and #r.points>=2 and #r.points<=128
        and clean(r.distances) and type(r.distances)=="table" and #r.distances==#r.points
        and finite(r.yards) and r.yards>0 and r.distances[#r.points]==r.yards) then return end
    local a,b=goal.x,goal.y
    local resolve,mode,stitched=addon.GetModule,api.Showing,api.IsStitched
    local getPad,toWorld,fromWorld=api.GetPadMap,api.WorldFromMap,api.MapFromWorld
    local mod=safe(resolve,addon,"worldmap",true)
    if not clean(mod) or type(mod)~="table" then return end
    r.module=mod
    local pin,pad,own,dungeon=mod.WaypointPoint,mod.PadViewOn,mod.OwnViewOn,mod.DungeonViewShown
    local has,get=maps.HasUserWaypoint,maps.GetUserWaypoint
    local objective,localRead,globalRead=log.GetQuestObjectives,log.GetNextWaypointForMap,log.GetNextWaypoint
    local types=Enum and Enum.QuestWatchType
    local manual=clean(types) and type(types)=="table" and rawget(types,"Manual")
    local count,index,watch=log.GetNumQuestWatches,log.GetQuestIDForQuestWatchIndex,log.GetQuestWatchType
    local ground,body,best=AT.IsRecoveredWaypointOriginGround,UnitPosition,maps.GetBestMapForUnit
    local pos=maps.GetPlayerMapPosition
    local z,w,X,Y=currentFloorSample()
    if not (finite(z) and w==1) then return end
    local point=safe(pos,1449,"player")
    local u,v
    if clean(point) and point then u,v=safe(point.GetXY,point) end
    if not (goodPlace({map=1449,x=u,y=v}) and safe(ground,{map=1449,x=u,y=v},w,X,Y,z)==true) then return end
    r.floor={z,w,X,Y}
    function r.basis(expected,bound)
        local cur=candidateCache
        return rawequal(lastPublished,s) and rawequal(s.nativeSelectedController,issued)
            and rawequal(issued.stockItemWatch,r) and cur and cur.quest==quest and cur.key==s.key
            and not cur.stale and not cur.turnIn and #cur.points==1 and exactDryRetryGoal(cur.points[1],goal)
            and nativePinPlacementRevision==r.epoch and p.owner==AT.char and p.settings==AT.db
            and AT.db.enabled==true and AT.db.autoFocus==false and AT.db.showQuestRoute~=false
            and rawequal(AT.NQTDB,issued.atlas) and rawequal(issued.atlas.RouteWorlds,issued.worlds)
            and rawequal(issued.worlds[1],issued.terrain) and rawequal(issued.terrain.tiles,issued.tiles)
            and rawequal(r.points,path.waypoints) and rawequal(r.distances,path.cumulativeYards) and r.yards==path.yards
            and rawequal(C_Map,maps) and rawequal(C_QuestLog,log) and rawequal(C_SuperTrack,stock)
            and rawequal(frame,WorldMapFrame) and rawequal(frame.GetMapID,chart) and safe(chart,frame)==1449
            and rawequal(frame.GetCanvas,getCanvas) and rawequal(frame.IsVisible,visible)
            and rawequal(canvas.GetAlpha,alpha) and rawequal(safe(getCanvas,frame),canvas)
            and clean(MapWiseAPI) and MapWiseAPI==nil and rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon)
            and finite(api.major) and api.major==1 and finite(api.version) and api.version==7
            and rawequal(api.Showing,mode) and (bound or safe(mode)==expected)
            and rawequal(api.IsStitched,stitched) and safe(stitched)==false
            and rawequal(api.GetPadMap,getPad) and rawequal(api.WorldFromMap,toWorld) and rawequal(api.MapFromWorld,fromWorld)
            and rawequal(addon.GetModule,resolve) and (bound or rawequal(safe(resolve,addon,"worldmap",true),mod))
            and rawequal(mod.WaypointPoint,pin) and rawequal(mod.PadViewOn,pad) and safe(pad)==(expected=="pad")
            and rawequal(mod.OwnViewOn,own) and safe(own)==false
            and rawequal(mod.DungeonViewShown,dungeon) and safe(dungeon)==false
            and rawequal(maps.HasUserWaypoint,has) and rawequal(maps.GetUserWaypoint,get)
            and rawequal(log.GetQuestObjectives,objective) and rawequal(log.GetNextWaypointForMap,localRead)
            and rawequal(log.GetNextWaypoint,globalRead) and rawequal(maps.GetPlayerMapPosition,pos)
            and rawequal(maps.GetBestMapForUnit,best) and (bound or safe(best,"player")==1449)
            and rawequal(UnitPosition,body) and rawequal(AT.IsRecoveredWaypointOriginGround,ground)
    end
    local function noPin()
        if safe(has)~=false then return false end
        local yes,q=pcall(get)
        local ok,i,u,v,owner=pcall(pin)
        return yes and clean(q) and q==nil and ok and clean(i) and i==nil and clean(u) and u==nil
            and clean(v) and v==nil and clean(owner) and (owner==nil or owner==false)
    end
    function r.sole()
        return finite(manual) and rawequal(Enum and Enum.QuestWatchType,types) and rawget(types,"Manual")==manual
            and rawequal(log.GetNumQuestWatches,count) and rawequal(log.GetQuestIDForQuestWatchIndex,index)
            and rawequal(log.GetQuestWatchType,watch) and safe(count)==1 and safe(index,1)==quest and safe(watch,quest)==manual
    end
    for i,q in ipairs(r.points) do
        local d=r.distances[i]
        if not (clean(q) and goodPlace(q) and q.map==1449 and finite(d)
            and (i==1 and d==0 or i>1 and d>r.distances[i-1])) then return end
        r.trace[i]={q,q.map,q.x,q.y,d}
    end
    issued.stockItemWatch=r
    local x,y=safe(localRead,quest,1449)
    local chartID,u,v=safe(globalRead,quest)
    if not (r.basis(false) and verifiedOutdoors() and not travelSuspension() and r.sole()
        and noPin() and finite(x) and finite(y) and x==a and y==b and finite(chartID) and chartID==1449
        and finite(u) and finite(v) and u==a and v==b
        and selectedWatchItemStamp(safe(objective,quest),site)==site
        and safe(issued.current)==true and rawequal(lastPublished,s) and rawequal(candidateCache,c)) then
        issued.stockItemWatch=false
    end
end

function AT.NoteStockItemWatchTransition(event,first,second,path)
    local s=lastPublished
    local issued=s and s.nativeSelectedController
    local r=issued and issued.stockItemWatch
    if not r then return end
    if event=="USER_WAYPOINT_UPDATED" or event=="PLAYER_MAP_CHANGED" or event=="ZONE_CHANGED_NEW_AREA"
        or event=="PLAYER_ENTERING_WORLD" or event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN" then
        issued.stockItemWatch=false
        return
    elseif event=="QUEST_WATCH_LIST_CHANGED" then
        if finite(first) and first==s.quest or not r.sole() then issued.stockItemWatch=false end
        return
    elseif event~="SUPER_TRACKING_CHANGED" then return end
    if r.stage~="selected" then
        if not clean(first) or first~=nil or not clean(second) or second~=nil
            or not r.watcher or safe(r.watcher)~=true then issued.stockItemWatch=false end
        return
    end
    if clean(first) and first==nil and clean(second) and second==nil and safe(issued.current)==true then return end
    local a,b,c,d=currentFloorSample()
    local f=r.floor
    local read=AT.CaptureOpenMapNativeWatchedScope
    local current=clean(first) and first==nil and clean(second) and second==nil and path==r.path
        and finite(a) and b==f[2] and (c-f[3])^2+(d-f[4])^2<=.10^2 and math.abs(a-f[1])<=.20
        and r.basis(false) and safe(read,s.quest)
    if type(current)=="function" and not travelSuspension() then
        r.stage,r.watcher,r.watcherRead="transition",current,read
    else issued.stockItemWatch=false end
end

function AT.RevokeStockItemWatchOnDifferentChart(frame)
    local s=lastPublished
    local issued=s and s.nativeSelectedController
    local r=issued and issued.stockItemWatch
    if r and (not rawequal(frame,r.frame) or not rawequal(frame.GetMapID,r.chart) or safe(r.chart,frame)~=1449) then
        issued.stockItemWatch=false
    end
end

function AT.CaptureOpenMapNativeObjectivePaint(path,quest,goal,module,turnIn,explicit,nativeSelected,nativeReady,nativeWatched,host)
    local nativeTraced=nativeSelected or nativeWatched
    local saved,c=lastPublished,candidateCache
    local warm=c and c.warmNative
    local explicitReady=explicit and turnIn
    local issued
    if saved then
        if nativeReady then issued=explicitReady and saved.nativeReadyController
        elseif nativeWatched then issued=saved.nativeWatchedController
        elseif nativeSelected then issued=saved.nativeSelectedController
        elseif explicit then issued=turnIn and saved.explicitReadyController or not turnIn and saved.explicitController
        else issued=turnIn and saved.readyController or not turnIn and saved.autoController end
    end
    -- A retained solve still belongs to its original selected job. The
    -- current watch must authenticate itself before we even try its paint.
    local site=selectedWatchItemSite(quest,goal)
    local carries,priorInk,rebinding,drawFrame,chartRead,stockCarry
    if site and (nativeSelected or nativeWatched) then
        drawFrame=WorldMapFrame
        chartRead=clean(drawFrame) and drawFrame and drawFrame.GetMapID
    end
    local function sameChart()
        return clean(drawFrame) and drawFrame and rawequal(WorldMapFrame,drawFrame)
            and rawequal(drawFrame.GetMapID,chartRead) and safe(chartRead,drawFrame)==goal.map
    end
    if not issued and saved and nativeWatched and explicit and not turnIn and site then
        carries=saved.nativeSelectedController
        priorInk=carries and carries.watchItemPaint
        local prospective=not priorInk and carries and carries.stockItemWatch
        if prospective then
            if (prospective.stage=="transition" and prospective.host==nil and not prospective.attempted or prospective.stage=="painted" and rawequal(prospective.host,host))
                and rawequal(prospective.watcherRead,AT.CaptureOpenMapNativeWatchedScope)
                and clean(host) and host and prospective.basis("pad",prospective.stage=="painted") then
                priorInk,stockCarry=prospective,prospective
            else
                carries.stockItemWatch=false
            end
        end
        if priorInk and priorInk.site==site and priorInk.path==path and priorInk.epoch==nativePinPlacementRevision
            and priorInk.provider==OpenMapAPI and priorInk.addon==OpenMap and rawequal(priorInk.module,module)
            and (stockCarry or rawequal(priorInk.host,host)) and rawequal(priorInk.frame,drawFrame)
            and rawequal(priorInk.chart,chartRead) and sameChart() then
            local receipt=AT.CaptureOpenMapNativeWatchedScope
            local watcher=stockCarry and stockCarry.watcher or safe(receipt,quest)
            if type(watcher)=="function" then
                rebinding=receipt
                issued={build=carries.build,atlas=carries.atlas,worlds=carries.worlds,terrain=carries.terrain,
                    world=carries.world,tiles=carries.tiles,owner=carries.owner,current=watcher,
                    trace=priorInk.trace,points=priorInk.points,distances=priorInk.distances,yards=priorInk.yards}
            end
        end
        if priorInk and not rebinding then
            if stockCarry and rawequal(carries.stockItemWatch,stockCarry) then carries.stockItemWatch=false
            elseif rawequal(carries.watchItemPaint,priorInk) then carries.watchItemPaint=nil end
        end
    end
    local function discardReboundInk()
        if rebinding and stockCarry and rawequal(carries.stockItemWatch,stockCarry) then carries.stockItemWatch=false
        elseif rebinding and rawequal(carries.watchItemPaint,priorInk) then carries.watchItemPaint=nil end
    end
    if site and nativeSelected and issued then
        issued.watchItemPaint=nil
        if issued.stockItemWatch then issued.stockItemWatch=false end
    end
    local maps,log,stock,settings,character=C_Map,C_QuestLog,C_SuperTrack,AT.db,AT.char
    if not (saved and c and issued and finite(quest) and quest>0 and goodPlace(goal)
        and saved.path==path and saved.quest==quest and saved.map==goal.map and not saved.road
        and c.quest==quest and c.map==goal.map and c.key==saved.key and not c.stale
        and exactDryRetryGoal(saved.target,goal) and clean(path) and type(path)=="table" and path.roadAware==false
        and not (path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.signedAlternative
            or path.questSurveyPhase or path.nearbyApproach or path.observedApproach or path.verifiedTurnInApproach
            or path.durotarFloorArc or path.teldrassilFloorArc or path.gromgolApproach or path.freewindApproach)) then
        discardReboundInk();return
    end
    if explicit and not turnIn then
        warm=issued.owner
        if not (warm and safe(issued.current)==true and not saved.turnIn and not c.turnIn
            and #c.points==1 and exactDryRetryGoal(c.points[1],goal)) then discardReboundInk();return end
    elseif turnIn then
        warm=issued.owner
        if not (saved.turnIn and c.turnIn and not c.liveUnit and #c.points==1
            and exactDryRetryGoal(saved.primary,goal) and exactDryRetryGoal(c.points[1],goal)) then return end
    elseif not (warm and not saved.turnIn and not c.turnIn and exactDryRetryGoal(saved.autoAuthority,goal)
        and exactDryRetryGoal(c.autoAuthority,goal)) then return end
    local bound=nativeReady and issued.readyBinding
    local authority=bound or issued
    local revalidateReadyTrace=bound and issued.readyRebound
    local scene=turnIn and (explicitReady and authority.scene or not explicit and safe(AT.CaptureOpenMapStaticReadyPaint,quest,goal))
    if not warm or turnIn and type(scene)~="function" then return end
    local points=path.waypoints
    if not clean(points) or type(points)~="table" or #points<2 or #points>((turnIn or nativeTraced) and 128 or 512) then return end
    local trace=revalidateReadyTrace and issued.readyTrace or (turnIn or nativeTraced) and {} or nil
    local fencedCost=explicitReady or nativeTraced
    local distances,yards=fencedCost and path.cumulativeYards,path.yards
    if nativeWatched then
        trace=issued.trace
        if not (trace and #trace==#points and rawequal(points,issued.points)
            and rawequal(distances,issued.distances) and yards==issued.yards) then return end
    end
    if fencedCost and not (clean(distances) and type(distances)=="table" and #distances==#points
        and finite(yards) and yards>0 and distances[#points]==yards and not path.verifiedDryFeeder and not path.caveStaging) then return end
    for i=1,#points do
        local p=points[i]
        if not goodPlace(p) or p.map~=goal.map then return end
        local d=distances and distances[i]
        if fencedCost and not finite(d) then return end
        if nativeWatched or revalidateReadyTrace then
            local r=trace[i]
            if not r or not rawequal(p,r[1]) or p.map~=r[2] or p.x~=r[3] or p.y~=r[4] or d~=r[5] then return end
        elseif trace then trace[i]={p,p.map,p.x,p.y,d} end
    end
    local side=warm.side
    local api,addon=OpenMapAPI,OpenMap
    if not (clean(api) and type(api)=="table" and clean(addon) and type(addon)=="table"
        and clean(module) and type(module)=="table" and (side=="Alliance" and saved.faction==1 or side=="Horde" and saved.faction==2)
        and maps and log and stock and settings and character) then return end

    local resolve,pinRead=addon.GetModule,module.WaypointPoint
    local localRead,globalRead,held,ready,objectives=log.GetNextWaypointForMap,log.GetNextWaypoint,log.IsOnQuest,
        log.ReadyForTurnIn,log.GetQuestObjectives
    local watch,tracking=stock.GetSuperTrackedQuestID,stock.IsSuperTrackingQuest
    local poi,failed,disabled,observed=log.GetQuestsOnMap,log.IsFailed,log.IsQuestDisabledForSession,AT.GetObservedQuestObjectiveSpots
    local goalMap,goalX,goalY=goal.map,goal.x,goal.y
    local evidence,poiTrace,itemStamp
    local parentX,parentY
    local mapHit=maps.GetMapInfoAtPosition
    local forward,inverse,pose,best,info,city=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,maps.GetPlayerMapPosition,
        maps.GetBestMapForUnit,maps.GetMapInfo,maps.IsCityMap
    local get,has=maps.GetUserWaypoint,maps.HasUserWaypoint
    local cell=AT.IsBundledRawStockWaypointCell
    local vec,body,ground,endpoint=CreateVector2D,UnitPosition,AT.IsRecoveredWaypointOriginGround,AT.IsBundledColdOutdoorPin
    local build,atlas,worlds,terrain,tiles=issued.build,issued.atlas,issued.worlds,issued.terrain,issued.tiles
    local epoch=nativePinPlacementRevision
    local startX,startY,startZ,startWorld
    local zeroReader=AT.ReadExactAutoFocusZeroPose
    local sourceMode=nativeReady and "turn-in" or nativeWatched and "watched" or nativeSelected and "selected"
        or explicit and "hud" or turnIn and "nearby-turn-in" or "nearby"
    local function same()
        return rawequal(lastPublished,saved) and rawequal(candidateCache,c) and rawequal(path.waypoints,points)
            and rawequal(AT.NQTDB,atlas) and rawequal(atlas.RouteWorlds,worlds)
            and rawequal(worlds[issued.world],terrain) and rawequal(terrain.tiles,tiles)
            and rawequal(C_Map,maps) and rawequal(C_QuestLog,log) and rawequal(C_SuperTrack,stock)
            and rawequal(AT.char,character) and rawequal(AT.db,settings) and settings.enabled~=false
            and settings.showQuestRoute~=false
            and (not bound or rawequal(issued.readyBinding,bound))
            and (not rebinding or rawequal(AT.CaptureOpenMapNativeWatchedScope,rebinding)
                and rawequal(saved.nativeSelectedController,carries) and sameChart()
                and (stockCarry and rawequal(carries.stockItemWatch,stockCarry)
                    and (stockCarry.stage=="transition" or stockCarry.stage=="painted" and rawequal(stockCarry.host,host))
                    or not stockCarry and rawequal(carries.watchItemPaint,priorInk) and rawequal(priorInk.host,host)))
            and (explicit and safe(authority.current)==true
                or not explicit and settings.autoFocus==true and warm.generation==warmNativeGeneration)
            and rawequal(warm.maps,maps) and rawequal(warm.owner,character) and rawequal(warm.settings,settings)
            and rawequal(warm.stock,stock) and rawequal(warm.log,log) and epoch==nativePinPlacementRevision
            and rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon) and rawequal(addon.GetModule,resolve)
            and rawequal(module.WaypointPoint,pinRead) and rawequal(maps.GetUserWaypoint,get) and rawequal(maps.HasUserWaypoint,has)
            and rawequal(maps.GetWorldPosFromMapPos,forward) and rawequal(maps.GetMapPosFromWorldPos,inverse)
            and rawequal(maps.GetPlayerMapPosition,pose) and rawequal(maps.GetBestMapForUnit,best)
            and rawequal(maps.GetMapInfo,info) and rawequal(maps.IsCityMap,city) and rawequal(UnitPosition,body)
            and rawequal(CreateVector2D,vec) and rawequal(AT.IsRecoveredWaypointOriginGround,ground)
            and rawequal(AT.IsBundledColdOutdoorPin,endpoint) and rawequal(AT.IsBundledRawStockWaypointCell,cell)
            and rawequal(log.GetNextWaypointForMap,localRead)
            and rawequal(log.GetNextWaypoint,globalRead) and rawequal(log.IsOnQuest,held)
            and rawequal(log.ReadyForTurnIn,ready) and rawequal(log.GetQuestObjectives,objectives)
            and rawequal(stock.GetSuperTrackedQuestID,watch) and rawequal(stock.IsSuperTrackingQuest,tracking)
    end
    local function off(fn,...)
        local x=safe(fn,...)
        return clean(x) and x==false
    end
    local function noPin()
        if not clean(get) or type(get)~="function" or not clean(pinRead) or type(pinRead)~="function"
            or not rawequal(safe(resolve,addon,"worldmap",true),module) or not off(has) then return false end
        local ok,p=pcall(get)
        local read,id,x,y,own=pcall(pinRead)
        return ok and clean(p) and p==nil and read and clean(id) and clean(x) and clean(y) and clean(own)
            and id==nil and x==nil and y==nil and (own==nil or own==false)
    end
    local objectFrame=nativeSelected and (quest==953 or quest==905) and WorldMapFrame
    local objectChart=clean(objectFrame) and objectFrame and objectFrame.GetMapID
    local function currentOrdinaryPOI(directNativeSelected)
        if not (rawequal(poi,log.GetQuestsOnMap) and rawequal(failed,log.IsFailed)
            and rawequal(disabled,log.IsQuestDisabledForSession) and rawequal(observed,AT.GetObservedQuestObjectiveSpots)
            and goal.map==goalMap and goal.x==goalX and goal.y==goalY and #points<=128
            and off(failed,quest) and off(disabled,quest)) then return false end
        local kind=Enum and Enum.SuperTrackingType and Enum.SuperTrackingType.Quest
        if kind~=nil then
            if explicit and not nativeSelected then
                local ok,priority=pcall(stock.GetHighestPrioritySuperTrackingType)
                if not ok or not clean(priority) or (priority~=nil and priority~=kind) then return false end
            elseif safe(stock.GetHighestPrioritySuperTrackingType)~=kind then return false end
        end
        for _,name in ipairs(postCreditStockConflicts) do
            local read=rawget(stock,name)
            if not clean(read) or type(read)=="function" and not off(read) then return false end
        end
        local rows=safe(poi,goalMap)
        if not clean(rows) or type(rows)~="table" or #rows<1 or #rows>256 then return false end
        local witnessed
        for i=1,#rows do
            local row=rawget(rows,i)
            if not clean(row) or type(row)~="table" then return false end
            local id=rawget(row,"questID")
            if not finite(id) then return false end
            if id==quest then
                if witnessed then return false end
                local m,x,y=rawget(row,"mapID"),rawget(row,"x"),rawget(row,"y")
                local progress,starter,indicator=rawget(row,"inProgress"),rawget(row,"isQuestStart"),rawget(row,"isMapIndicatorQuest")
                local hidden,transition,ui=rawget(row,"isHidden"),rawget(row,"isMapTransition"),rawget(row,"uiMapID")
                if not (finite(m) and m==goalMap and finite(x) and x==goalX and finite(y) and y==goalY
                    and clean(progress) and progress==true and clean(starter) and starter==false
                    and clean(indicator) and indicator==false and clean(hidden) and (hidden==nil or hidden==false)
                    and clean(transition) and (transition==nil or transition==false) and clean(ui) and (ui==nil or ui==goalMap)) then return false end
                witnessed=true
            end
        end
        if not witnessed then return false end
        local live=safe(objectives,quest)
        if not clean(live) or type(live)~="table" or #live<1 or #live>64 then return false end
        if site and (nativeSelected or rebinding) then
            itemStamp=selectedWatchItemStamp(live,site)
            if rebinding and itemStamp~=site then return false end
        end
        -- Only these measured native credit families may reuse an already
        -- published ordinary trace. Both waypoint readings must name the
        -- same zone point; no parent alias or POI-only object is admitted.
        local first,count
        if directNativeSelected then
            if quest==953 and goalMap==1439 and side=="Alliance" then first,count=381131,2
            elseif quest==905 and goalMap==1413 and side=="Horde" then first,count=380716,3 end
        end
        local objectRows,pending,used
        for i=1,#live do
            local row=rawget(live,i)
            if not clean(row) or type(row)~="table" then return false end
            local n,N,done=rawget(row,"numFulfilled"),rawget(row,"numRequired"),rawget(row,"finished")
            local objective=rawget(row,"type")
            if not (finite(n) and n>=0 and finite(N) and N>0 and n<=N and clean(done) and type(done)=="boolean"
                and clean(objective)) then return false end
            if objective~="item" and objective~="monster" then
                if not (first and #live==count and (objective=="object" or objective=="gameObject")
                    and N==1 and n==(done and 1 or 0)) then return false end
                local rid,object=rawget(row,"objectiveID"),rawget(row,"objectID")
                local recordAlias,objectAlias=rawget(row,"objectiveId"),rawget(row,"objectId")
                if not (finite(rid) and rid%1==0 and rid>=first and rid<first+count and finite(object)
                    and clean(recordAlias) and (recordAlias==nil or recordAlias==rid)
                    and clean(objectAlias) and (objectAlias==nil or objectAlias==object)) then return false end
                local pool=atlas.ExactDuplicateApproaches and atlas.ExactDuplicateApproaches[quest]
                local proof=pool and rawget(pool,rid-first+1)
                local sites=proof and proof[4]
                if not (proof and proof[1]=="object" and proof[2]==object and proof[3]==1 and proof[6]==rid
                    and type(sites)=="table" and #sites==1 and sites[1][1]==goalMap) then return false end
                used=used or {}
                if used[rid] then return false end
                used[rid]=true
                objectRows=(objectRows or 0)+1
                if not done then
                    if pending or sites[1][2]~=goalX or sites[1][3]~=goalY then return false end
                    pending={x=goalX,y=goalY}
                end
            end
        end
        if objectRows and (objectRows~=#live or not pending or not clean(objectFrame)
            or not objectFrame or not rawequal(objectFrame,WorldMapFrame)
            or not rawequal(objectChart,objectFrame.GetMapID) or safe(objectChart,objectFrame)~=goalMap) then return false end
        -- A catalog spot can corroborate this live POI only for the
        -- exact still-needed slot. It can never supply a missing POI.
        local spots=safe(observed,quest,goalMap,false,false,true,live,true,nil,pending)
        if not clean(spots) or type(spots)~="table" or #spots>48
            or pending and (pending.matched~=1 or #spots~=1) then return false end
        local matched
        for _,spot in ipairs(spots) do
            if rawget(spot,1)==goalMap and rawget(spot,2)==goalX and rawget(spot,3)==goalY then matched=true;break end
        end
        if not matched then return false end
        if poiTrace then
            if #poiTrace~=#points then return false end
            for i=1,#poiTrace do
                local r,p=poiTrace[i],points[i]
                if not rawequal(p,r[1]) or not goodPlace(p) or p.map~=r[2] or p.x~=r[3] or p.y~=r[4] then return false end
            end
        else
            poiTrace={}
            for i=1,#points do local p=points[i];poiTrace[i]={p,p.map,p.x,p.y} end
        end
        return true
    end
    -- The global quest waypoint can use the exact parent chart while
    -- the stock zone waypoint names the same already-solved objective.
    -- A sibling, loading map or nearby point is not equivalent.
    local function sameParentPoint(parent,u,v)
        local w=issued.world
        local root=w==0 and 1415 or 1414
        if parent~=root or not goodPlace({map=root,x=u,y=v}) or (u==0 and v==0)
            or not clean(mapHit) or type(mapHit)~="function" or not rawequal(mapHit,maps.GetMapInfoAtPosition) then return false end
        local kind=Enum and Enum.UIMapType
        local continent,zone=kind and kind.Continent or 2,kind and kind.Zone or 3
        local function typed(p,id,t,ancestor)
            if not clean(p) or type(p)~="table" then return false end
            local a,b,c=rawget(p,"mapID"),rawget(p,"mapType"),rawget(p,"parentMapID")
            return finite(a) and a==id and finite(b) and b==t and finite(c) and c==ancestor
        end
        local function xy(p)
            if clean(p) and p then return safe(p.GetXY,p) end
        end
        if not typed(safe(info,root),root,continent,947) or not typed(safe(info,goalMap),goalMap,zone,root)
            or not typed(safe(mapHit,root,u,v),goalMap,zone,root) then return false end
        local a,p=safe(forward,root,safe(vec,u,v))
        local b,q=safe(forward,goalMap,safe(vec,goalX,goalY))
        local X,Y=xy(p)
        local x,y=xy(q)
        if not (finite(a) and a==w and finite(b) and b==w and finite(X) and finite(Y)
            and finite(x) and finite(y) and (X-x)^2+(Y-y)^2<=1e-10) then return false end
        local c,r=safe(inverse,w,p,root)
        local d,t=safe(inverse,w,p,goalMap)
        local U,V=xy(r)
        local A,B=xy(t)
        return finite(c) and c==root and finite(d) and d==goalMap and finite(U) and finite(V)
            and finite(A) and finite(B) and math.abs(U-u)<=1e-7 and math.abs(V-v)<=1e-7
            and math.abs(A-goalX)<=1e-7 and math.abs(B-goalY)<=1e-7
            and safe(cell,goal,w,X,Y)==true and rawequal(mapHit,maps.GetMapInfoAtPosition)
    end
    local function frozenReadyTrace()
        local signed=issued.readyTrace
        return signed and epoch==issued.readyEpoch and path.yards==issued.readyYards
            and rawequal(path.waypoints,issued.readyPoints) and rawequal(path.cumulativeYards,issued.readyDistances)
            and #signed==#points and distances and #distances==#points
    end
    local function pointCurrent()
        if turnIn or nativeTraced then
            if revalidateReadyTrace and not frozenReadyTrace() then return false end
            if turnIn and safe(scene)~=true or #trace~=#points or fencedCost and (not rawequal(path.cumulativeYards,distances)
                or path.yards~=yards or #distances~=#trace or path.roadAware~=false) then return false end
            for i=1,#trace do
                local p,issued=points[i],trace[i]
                if not rawequal(p,issued[1]) or not goodPlace(p)
                    or p.map~=issued[2] or p.x~=issued[3] or p.y~=issued[4]
                    or fencedCost and (not finite(distances[i]) or distances[i]~=issued[5]) then return false end
            end
            if turnIn then return true end
        end
        local map=goal.map
        local lok,a,b=pcall(localRead,quest,map)
        local gok,m,u,v=pcall(globalRead,quest)
        if not (lok and gok and clean(a) and clean(b) and clean(m) and clean(u) and clean(v)) then return false end
        -- A stock-selected local objective can publish its identical
        -- global point on the continent. Only this owner can reach the
        -- existing typed parent/child round-trip below; a watched or
        -- explicitly chosen HUD objective still needs the direct pair.
        if explicit and not (finite(m) and finite(a) and finite(b) and finite(u) and finite(v)
            and a==goalX and b==goalY
            and (m==map and u==goalX and v==goalY
                or nativeSelected and m~=map and (m==1414 or m==1415))
            and currentOrdinaryPOI(nativeSelected and m==map)) then return false end
        if a==nil and b==nil and m==nil and u==nil and v==nil then
            -- The stock map can load an exact typed objective before
            -- either waypoint accessor. A throw/partial answer never
            -- counts as this successful simultaneous absence.
            if evidence and evidence~="poi" or not currentOrdinaryPOI()
                or safe(AT.IsCompletedNativeQuestObjectivePoint,quest,map,goalX,goalY)~=false then return false end
            evidence="poi"
            return true
        end
        if finite(m) and m~=map then
            if evidence and evidence~="parent" or not (finite(a) and finite(b) and a==goalX and b==goalY)
                or evidence=="parent" and (u~=parentX or v~=parentY) or not sameParentPoint(m,u,v) then return false end
            evidence,parentX,parentY="parent",u,v
            return true
        end
        if evidence and evidence~="paired" or not (finite(m) and m==map and finite(a) and finite(b) and finite(u) and finite(v)
            and a==goal.x and b==goal.y and u==goal.x and v==goal.y)
            or safe(AT.IsCompletedNativeQuestObjectivePoint,quest,map,a,b)~=false then return false end
        evidence="paired"
        local rows=safe(objectives,quest)
        if not clean(rows) or type(rows)~="table" or #rows<1 or #rows>64 then return false end
        for i=1,#rows do
            local r=rawget(rows,i)
            if clean(r) and type(r)=="table" then
                local done,n,N=rawget(r,"finished"),rawget(r,"numFulfilled"),rawget(r,"numRequired")
                if clean(done) and done==false and finite(n) and finite(N) and n>=0 and n<N then return true end
            end
        end
        return false
    end
    local function check()
        local id,source=safe(AT.GetWalkingNavigationID)
        local active=safe(best,"player")
        local _,stamp=safe(GetBuildInfo)
        local playerSide=safe(UnitFactionGroup,"player")
        local tracked=safe(watch)
        if not (same() and clean(stamp) and stamp==build and clean(playerSide) and playerSide==side
            and finite(id) and id==quest and clean(source) and source==sourceMode
            and (explicit or finite(tracked) and tracked==quest and safe(tracking)==true)
            and safe(held,quest)==true
            and (turnIn and safe(ready,quest)==true or not turnIn and off(ready,quest))
            and finite(active) and active==goal.map and off(city,active) and verifiedOutdoors()
            and off(IsSwimming) and off(IsFlying) and off(IsFalling) and off(UnitOnTaxi,"player")
            and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
            and noPin() and pointCurrent()) then return false end

        local z,world,x,y=currentFloorSample()
        if not finite(z) or world~=issued.world then return false end
        if stockCarry and stockCarry.stage=="transition" then
            local old=stockCarry.floor
            if world~=old[2] or (x-old[3])^2+(y-old[4])^2>.10^2 or math.abs(z-old[1])>.20 then return false end
        end
        if startX and (world~=startWorld or (x-startX)^2+(y-startY)^2>.10^2 or math.abs(z-startZ)>.20) then return false end
        local root=world==0 and 1415 or 1414
        local kinds=Enum and Enum.UIMapType
        local function typed(map,kind,parent)
            local row=safe(info,map)
            if not clean(row) or type(row)~="table" then return false end
            local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
            return finite(a) and a==map and finite(b) and b==kind and finite(c) and c==parent
        end
        local function xy(v) if clean(v) and v then return safe(v.GetXY,v) end end
        if not typed(root,kinds and kinds.Continent or 2,947) or not typed(active,kinds and kinds.Zone or 3,root) then return false end
        local v=safe(pose,active,"player")
        local a,b=xy(v)
        local zero=sourceMode=="nearby" and evidence=="paired" and finite(a) and finite(b) and a==0 and b==0
        if zero then
            -- The direct origin is absent, not an authoritative corner.
            -- Verify the same exact held destination on this paint only.
            local u,w,objective=safe(zeroReader,quest,active)
            if not finite(u) or not finite(w) or not exactDryRetryGoal(objective,goal)
                or not rawequal(zeroReader,AT.ReadExactAutoFocusZeroPose) then return false end
            a,b,v=u,w,safe(vec,u,w)
        end
        local p={map=active,x=a,y=b}
        if not goodPlace(p) or a==0 and b==0 then return false end
        local area,position=safe(forward,active,v)
        local X,Y=xy(position)
        local rm,back=safe(inverse,world,safe(vec,x,y),active)
        local u,w=xy(back)
        local targetWorld,target=safe(forward,active,safe(vec,goal.x,goal.y))
        local gx,gy=xy(target)
        if not (finite(area) and area==world and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=.10^2
            and finite(rm) and rm==active and finite(u) and finite(w) and math.abs(u-a)<=1e-7 and math.abs(w-b)<=1e-7
            and finite(targetWorld) and targetWorld==world and finite(gx) and finite(gy)
            -- The existing bundled path ends at a surveyed cell center;
            -- do not invent a final line to the exact native marker.
            and safe(ground,p,world,x,y,z)==true and safe(endpoint,goal,world)==true
            and safe(cell,points[#points],world,gx,gy)==true and noPin() and same()) then return false end
        if evidence=="parent" then
            if not currentOrdinaryPOI() or safe(AT.IsCompletedNativeQuestObjectivePoint,quest,goalMap,goalX,goalY)~=false then return false end
            -- Re-read both real markers after transforms/viewport work.
            -- This does not move or replace a configured navigation source.
            local ok,U,V=pcall(localRead,quest,goalMap)
            local found,m,A,B=pcall(globalRead,quest)
            local new,mode=safe(AT.GetWalkingNavigationID)
            if not (ok and found and finite(U) and finite(V) and U==goalX and V==goalY
                and finite(m) and m==root and finite(A) and finite(B) and A==parentX and B==parentY
                and finite(new) and new==quest and clean(mode) and mode==sourceMode
                and safe(watch)==quest and safe(tracking)==true and safe(held,quest)==true
                and off(ready,quest) and noPin() and safe(best,"player")==goalMap) then return false end
            local Z,W,X,Y=currentFloorSample()
            if not (finite(Z) and W==world and (X-x)^2+(Y-y)^2<=.03^2 and math.abs(Z-z)<=.20
                and rawequal(mapHit,maps.GetMapInfoAtPosition) and same()) then return false end
        end
        if explicit or zero then
            local a,k=safe(AT.GetWalkingNavigationID)
            local Z,W,X,Y=currentFloorSample()
            if a~=quest or not clean(k) or k~=sourceMode or not finite(Z) or W~=world
                or (X-x)^2+(Y-y)^2>.03^2 or math.abs(Z-z)>.20
                or not noPin() or not pointCurrent() or not same() then return false end
        end
        startX,startY,startZ,startWorld=x,y,z,world
        return true
    end
    if check() then
        if rebinding then
            local function current()
                if check() then return true end
                discardReboundInk()
                return false
            end
            if stockCarry and stockCarry.stage=="transition" then
                stockCarry.attempted=true
                return current,function()
                    -- The first live Pad host now owns positive paint only.
                    -- A failed first paint may not be retried and a
                    -- different later host cannot reuse this binding.
                    if rawequal(carries.stockItemWatch,stockCarry) and stockCarry.stage=="transition"
                        and rawequal(lastPublished,saved) and rawequal(candidateCache,c) then
                        stockCarry.stage,stockCarry.host="painted",host
                    end
                end
            end
            return current
        end
        if nativeSelected and site and itemStamp==site and evidence=="paired" and sameChart() then
            -- Commit only after the actual controller accepted this exact
            -- visible paint, so a failed projection can't seed a later role.
            return check,function()
                if itemStamp==site and evidence=="paired" and sameChart()
                    and rawequal(lastPublished,saved) and rawequal(candidateCache,c)
                    and rawequal(saved.nativeSelectedController,issued) and rawequal(path.waypoints,points)
                    and rawequal(path.cumulativeYards,distances) and path.yards==yards
                    and rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon)
                    and rawequal(AT.char,character) and rawequal(AT.db,settings)
                    and epoch==nativePinPlacementRevision then
                    issued.watchItemPaint={site=site,path=path,epoch=epoch,provider=api,addon=addon,module=module,host=host,
                        frame=drawFrame,chart=chartRead,trace=trace,points=points,distances=distances,yards=yards}
                end
            end
        end
        return check
    end
    discardReboundInk()
    -- The same quest can stay "turn-in" as Blizzard changes its native
    -- selection. Accept another receipt, never a replacement route or pin.
    if not (bound and issued.readyScope and rawequal(issued.readyBinding,bound)
        and frozenReadyTrace() and noPin()) then return end
    local nextRole=safe(issued.readyScope.alternate,bound.watchOnly)
    if not (nextRole and nextRole.watchOnly~=bound.watchOnly
        and type(nextRole.current)=="function" and type(nextRole.scene)=="function") then return end
    authority,scene,revalidateReadyTrace,trace=nextRole,nextRole.scene,true,issued.readyTrace
    if not check() then return end
    issued.readyBinding,issued.readyRebound,bound=nextRole,true,nextRole
    return check
end

-- This is a read-only draw of the one already-solved measured exterior
-- hand-in. A recorded recipient alone is not a live ready map marker.
function AT.CaptureOpenMapMeasuredReadyPaint(path,quest,goal,module)
    local saved,c=lastPublished,candidateCache
    local issued=saved and saved.measuredReadyController
    if not (issued and quest==98407 and saved.path==path and saved.turnIn and saved.road==false
        and c and c.turnIn and not c.stale and c.key==saved.key and c.quest==quest and not c.liveUnit
        and exactDryRetryGoal(goal,saved.target) and goodPlace(goal) and goal.map==1433) then return end
    local maps,log,stock=C_Map,C_QuestLog,C_SuperTrack
    local settings,character,atlas=AT.db,AT.char,AT.NQTDB
    if not (maps and log and stock and settings and character and atlas) then return end
    local pose,forward,inverse,best,info,city=maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos,
        maps.GetMapPosFromWorldPos,maps.GetBestMapForUnit,maps.GetMapInfo,maps.IsCityMap
    local held,ready,poi,failed,disabled=log.IsOnQuest,log.ReadyForTurnIn,log.GetQuestsOnMap,log.IsFailed,log.IsQuestDisabledForSession
    local read,watch=stock.GetSuperTrackedQuestID,stock.IsSuperTrackingQuest
    local has,get,pin=maps.HasUserWaypoint,maps.GetUserWaypoint,module.WaypointPoint
    local body,vec,floor=UnitPosition,CreateVector2D,AT.IsOpenMapMeasuredReadyFloor
    local api,addon=OpenMapAPI,OpenMap
    if not clean(addon) or type(addon)~="table" or type(has)~="function" or type(get)~="function" or type(pin)~="function" then return end
    local resolve,nav=addon.GetModule,AT.GetWalkingNavigationID
    local epoch=nativePinPlacementRevision
    local absentFields={"isQuestStart","inProgress","isMapIndicatorQuest","isHidden","isMapTransition"}
    local function same()
        return rawequal(lastPublished,saved) and rawequal(candidateCache,c) and rawequal(issued.path,path)
            and rawequal(path.measuredFloorOrigin,issued.witness) and rawequal(path.waypoints,issued.points)
            and issued.yards==path.yards and rawequal(path.cumulativeYards,issued.distances)
            and exactDryRetryGoal(goal,issued.goal)
            and rawequal(AT.db,settings) and rawequal(AT.char,character) and settings.enabled~=false
            and settings.autoFocus~=true and settings.showQuestRoute~=false
            and rawequal(issued.settings,settings) and rawequal(issued.character,character)
            and rawequal(issued.maps,maps) and rawequal(issued.log,log) and rawequal(issued.stock,stock)
            and rawequal(C_Map,maps) and rawequal(C_QuestLog,log) and rawequal(C_SuperTrack,stock)
            and rawequal(AT.NQTDB,atlas) and rawequal(issued.atlas,atlas) and rawequal(atlas.RouteWorlds,issued.worlds)
            and rawequal(issued.worlds[0],issued.terrain) and rawequal(issued.terrain.tiles,issued.tiles)
            and nativePinPlacementRevision==epoch and rawequal(nav,AT.GetWalkingNavigationID)
            and rawequal(pose,maps.GetPlayerMapPosition) and rawequal(forward,maps.GetWorldPosFromMapPos)
            and rawequal(inverse,maps.GetMapPosFromWorldPos) and rawequal(best,maps.GetBestMapForUnit)
            and rawequal(info,maps.GetMapInfo) and rawequal(city,maps.IsCityMap)
            and rawequal(body,UnitPosition) and rawequal(vec,CreateVector2D) and rawequal(floor,AT.IsOpenMapMeasuredReadyFloor)
            and rawequal(held,log.IsOnQuest) and rawequal(ready,log.ReadyForTurnIn) and rawequal(poi,log.GetQuestsOnMap)
            and rawequal(failed,log.IsFailed) and rawequal(disabled,log.IsQuestDisabledForSession)
            and rawequal(read,stock.GetSuperTrackedQuestID) and rawequal(watch,stock.IsSuperTrackingQuest)
            and rawequal(has,maps.HasUserWaypoint) and rawequal(get,maps.GetUserWaypoint)
            and rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon) and rawequal(resolve,addon.GetModule)
            and rawequal(pin,module.WaypointPoint)
    end
    local function off(fn,...)
        local r=safe(fn,...)
        return clean(r) and r==false
    end
    local function ownership()
        local q,kind=safe(nav)
        local _,build=safe(GetBuildInfo)
        local f=safe(UnitFactionGroup,"player")
        local tracked,tracking=safe(read),safe(watch)
        local alive,turnIn=safe(held,quest),safe(ready,quest)
        if not (finite(q) and q==quest and clean(kind) and kind=="turn-in" and clean(build) and build=="71139"
            and clean(f) and f=="Alliance" and finite(tracked) and tracked==quest and clean(tracking) and tracking==true
            and clean(alive) and alive==true and clean(turnIn) and turnIn==true and off(failed,quest) and off(disabled,quest)
            and off(has) and rawequal(safe(resolve,addon,"worldmap",true),module)) then return false end
        for _,name in ipairs(postCreditStockConflicts) do
            local fn=rawget(stock,name)
            if not clean(fn) or fn~=nil and (type(fn)~="function" or not off(fn)) then return false end
        end
        local ok,p=pcall(get)
        local read,a,b,d,o=pcall(pin)
        return ok and clean(p) and p==nil and read and clean(a) and clean(b) and clean(d) and clean(o)
            and a==nil and b==nil and d==nil and (o==nil or o==false) and same()
    end
    local function typed(id,kind,parent)
        local row=safe(info,id)
        if not clean(row) or type(row)~="table" then return false end
        local a,b,d=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
        return finite(a) and a==id and finite(b) and b==kind and finite(d) and d==parent
    end
    local function marker()
        local rows=safe(poi,1433)
        if not clean(rows) or type(rows)~="table" or #rows<1 or #rows>256 then return false end
        local found
        for i=1,#rows do
            local p=rawget(rows,i)
            if not clean(p) or type(p)~="table" or not finite(rawget(p,"questID")) then return false end
            if p.questID==quest then
                local m,u,x,y=rawget(p,"mapID"),rawget(p,"uiMapID"),rawget(p,"x"),rawget(p,"y")
                if found or not (finite(x) and finite(y) and x==goal.x and y==goal.y
                    and clean(m) and (m==nil or m==1433) and clean(u) and (u==nil or u==1433)) then return false end
                for _,field in ipairs(absentFields) do
                    local flags=rawget(p,field)
                    if not clean(flags) or flags~=nil and flags~=false
                        or field=="inProgress" and flags~=false then return false end
                end
                found=true
            end
        end
        return found==true
    end
    local function xy(v)
        if clean(v) and v then return safe(v.GetXY,v) end
    end
    local ox,oy,oz
    local function current()
        if not same() or not ownership() or not marker() or not verifiedOutdoors()
            or not off(InCombatLockdown) or not off(IsSwimming) or not off(IsFlying) or not off(IsFalling)
            or not off(UnitOnTaxi,"player") or not off(UnitInVehicle,"player") or not off(UnitIsDeadOrGhost,"player")
            or not off(city,1433) or safe(best,"player")~=1433 then return false end
        local types=Enum and Enum.UIMapType
        if not typed(1433,types and types.Zone or 3,1415)
            or not typed(1415,types and types.Continent or 2,947) then return false end
        local z,world,x,y=currentFloorSample()
        if not finite(z) or world~=0 or ox and ((x-ox)^2+(y-oy)^2>.10^2 or math.abs(z-oz)>.20) then return false end
        local sample=safe(pose,1433,"player")
        local u,v=xy(sample)
        local point={map=1433,x=u,y=v}
        if not goodPlace(point) or u==0 and v==0 then return false end
        local w,pos=safe(forward,1433,sample)
        local X,Y=xy(pos)
        local m,inverted=safe(inverse,world,safe(vec,x,y),1433)
        local U,V=xy(inverted)
        if not (finite(w) and w==0 and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=.10^2
            and finite(m) and m==1433 and finite(U) and finite(V) and math.abs(u-U)<=1e-7 and math.abs(v-V)<=1e-7
            and safe(floor,path,point,world,x,y,z)==true) then return false end
        local gw,gp=safe(forward,1433,safe(vec,goal.x,goal.y))
        local gx,gy=xy(gp)
        if not (finite(gw) and gw==0 and finite(gx) and finite(gy)
            and (gx-issued.goalX)^2+(gy-issued.goalY)^2<=1e-10) then return false end
        local points,trace=issued.points,issued.trace
        if #points~=#trace then return false end
        local onPath
        for i=1,#trace do
            local r,p=trace[i],points[i]
            if not rawequal(r[1],p) or not goodPlace(p) or r[2]~=p.map or r[3]~=p.x or r[4]~=p.y
                or r[5]~=issued.distances[i] then return false end
            if i>1 then
                local prev=trace[i-1]
                local vx,vy,dx,dy=r[6]-prev[6],r[7]-prev[7],x-prev[6],y-prev[7]
                local ss=vx*vx+vy*vy
                if ss>0 then
                    local f=math.max(0,math.min(1,(dx*vx+dy*vy)/ss))
                    if (dx-f*vx)^2+(dy-f*vy)^2<=.75^2 then onPath=true end
                end
            end
        end
        if not onPath or not ownership() or not marker() or not verifiedOutdoors() or not off(InCombatLockdown)
            or not off(IsSwimming) or not off(IsFlying) or not off(IsFalling) or not off(UnitOnTaxi,"player")
            or not off(UnitInVehicle,"player") or not off(UnitIsDeadOrGhost,"player") then return false end
        local Z,W,P,Q=currentFloorSample()
        if not (finite(Z) and W==0 and (P-x)^2+(Q-y)^2<=.03^2 and math.abs(Z-z)<=.20 and same()) then return false end
        ox,oy,oz=x,y,z
        return true
    end
    if current() then return current end
end

-- A solve-time stock overview proof cannot survive even a same-point
-- USER_WAYPOINT_UPDATED. Keep the token separate from arrival and paint.
function AT.GetSignedOverviewPinEpoch()
    return nativeRoutingOwner,nativePinPlacementRevision
end


-- Observation only. Direct outdoor pins can sponsor a taxi handoff; a
-- separate destination chart must positively share the outdoor world.
-- Provider replacement, hidden stock priority and a raw
-- position/projection gap cannot. No map, focus, or pin is written here.
function AT.GetManualTaxiWalkingPin(map)
    local maps=C_Map
    local pin,_,placed,held=nativeForRouting()
    if held or not maps or not finite(map) then return end
    local presence,reader=maps.HasUserWaypoint,maps.GetUserWaypoint
    if not clean(presence) or not clean(reader) or type(presence)~="function" or type(reader)~="function" then return end
    local function stockPlaced()
        local v=safe(presence)
        return clean(v) and v==true
    end
    local function noStock()
        local a,b=pcall(presence)
        local c,d=pcall(reader)
        return a and c and clean(b) and b==false and clean(d) and d==nil
            and rawequal(maps,C_Map) and rawequal(maps.HasUserWaypoint,presence)
            and rawequal(maps.GetUserWaypoint,reader) and nativeRoutingOwner==nil
    end
    local native,open,now=nativeRoutingOwner,nil,nativePinPlacementRevision
    if placed then
        if not native or not stockPlaced() then return end
    else
        if not noStock() then return end
        local owns
        pin,_,owns=openMapWaypoint()
        open=openMapWalkOwner
        if owns~=true or not open or not noStock() then return end
    end
    if not goodPlace(pin) or (pin.x==0 and pin.y==0) then return end
    local chartOK
    if pin.map~=map then
        local info,city=maps.GetMapInfo,maps.IsCityMap
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        local function parent(id)
            local row,urban=safe(info,id),safe(city,id)
            if not (clean(row) and type(row)=="table" and clean(urban) and urban==false) then return end
            local mapID,kind,root=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
            if finite(mapID) and mapID==id and finite(kind) and kind==zone
                and finite(root) and (root==1414 or root==1415) then return root end
        end
        chartOK=function()
            local old,new=parent(map),parent(pin.map)
            return old~=nil and old==new and rawequal(C_Map,maps)
                and rawequal(maps.GetMapInfo,info) and rawequal(maps.IsCityMap,city)
        end
        if not chartOK() then return end
    end
    local town,guide=AT.IsActiveTownServiceWaypoint,AT.IsLevelGuideNativeWaypoint
    if not clean(guide) or not clean(town) then return end
    local service,giver=safe(town,pin),safe(guide,pin)
    if not clean(service) or service~=false
        or not clean(giver) or (guide~=nil and giver~=false)
        or not rawequal(C_Map,maps) or not rawequal(maps.HasUserWaypoint,presence)
        or not rawequal(maps.GetUserWaypoint,reader) or now~=nativePinPlacementRevision then return end
    if native then
        local live=rawNativeWaypoint()
        if not goodPlace(live) or live.map~=pin.map or live.x~=pin.x or live.y~=pin.y
            or not rawequal(nativeRoutingOwner,native) or not stockPlaced() or now~=nativePinPlacementRevision then return end
    elseif not rawequal(open,openMapWalkOwner) or not noStock() then return end
    if chartOK then
        if not chartOK() or now~=nativePinPlacementRevision then return end
        local live
        if native then
            live=rawNativeWaypoint()
            if not stockPlaced() or not rawequal(nativeRoutingOwner,native) then return end
        else
            local owns
            live,_,owns=openMapWaypoint()
            if owns~=true or not rawequal(open,openMapWalkOwner) or not noStock() then return end
        end
        if not exactDryRetryGoal(live,pin) or not rawequal(C_Map,maps)
            or not rawequal(maps.HasUserWaypoint,presence) or not rawequal(maps.GetUserWaypoint,reader)
            or now~=nativePinPlacementRevision then return end
    end
    return pin,native or open,now,native and "native" or "openmap"
end

-- OpenMap may paint an already solved, directly placed stock zone pin
-- when only the raw position object is empty. The still-readable current
-- stock chart scope must independently name the exact original pin.
-- No pin normalization, selection, geo lookup, or arrival uses this proof.
function AT.CaptureOpenMapScopedStockPin(path,goal,rawChart,module)
    local saved,job=lastPublished,state
    local token=saved and saved.stationaryStock
    local pin,proof=token and token.scopedPin,token and token.cellTail
    if not (pin and proof and saved.path==path and saved.quest==WAYPOINT_ID and saved.road==false
        and job and job.quest==WAYPOINT_ID and rawequal(job.path,path) and job.key==saved.key
        and not saved.openOwner and not job.openOwner and saved.nativeRawChart==rawChart and job.nativeRawChart==rawChart
        and saved.map==rawChart and exactDryRetryGoal(saved.target,goal) and exactDryRetryGoal(job.best,goal)
        and exactDryRetryGoal(pin,goal) and pin.map==rawChart and (saved.floorWorld==0 or saved.floorWorld==1)
        and finite(saved.floorX) and finite(saved.floorY) and finite(saved.floorZ)
        and rawequal(saved.nativeOwner,pin.owner) and rawequal(job.nativeOwner,pin.owner)
        and clean(path) and type(path)=="table" and path.roadAware==false
        and not (path.verifiedDryFeeder or path.openMapCrossZoneProjection or path.coldForwardWaypoint
            or path.continentProjectionCarrier or path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.questSurveyPhase or path.signedAlternative or path.caveStaging or path.freewindApproach
            or path.gromgolApproach or path.nearbyApproach or path.observedApproach or path.verifiedTurnInApproach
            or path.durotarFloorArc or path.teldrassilFloorArc)) then return end
    local maps,api,addon=C_Map,OpenMapAPI,OpenMap
    if not (rawequal(token.maps,maps) and clean(api) and type(api)=="table"
        and clean(addon) and type(addon)=="table" and clean(module) and type(module)=="table") then return end
    local resolve,read=addon.GetModule,module.WaypointPoint
    local side=saved.faction==1 and "Alliance" or saved.faction==2 and "Horde"
    local world=saved.floorWorld
    local points,costs=proof.points,proof.costs
    local best,pose,info,city,body,vector=token.best,token.pose,token.info,proof.city,token.body,token.vector
    local forward,inverse,get,has=token.forward,token.inverse,token.get,token.has
    local function stateCurrent()
        return rawequal(lastPublished,saved) and rawequal(state,job)
            and rawequal(saved.stationaryStock,token) and rawequal(nativeRoutingOwner,pin.owner)
            and rawequal(C_Map,maps) and rawequal(AT.char,token.character) and rawequal(AT.db,token.db)
            and token.db and token.db.enabled==true and token.db.showQuestRoute~=false
            and proof.epoch==nativePinPlacementRevision and rawequal(pin.reader,maps.GetUserWaypointPositionForMap)
            and rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon) and rawequal(addon.GetModule,resolve)
            and rawequal(module.WaypointPoint,read) and rawequal(best,maps.GetBestMapForUnit)
            and rawequal(pose,maps.GetPlayerMapPosition) and rawequal(info,maps.GetMapInfo)
            and rawequal(city,maps.IsCityMap) and rawequal(forward,maps.GetWorldPosFromMapPos)
            and rawequal(inverse,maps.GetMapPosFromWorldPos) and rawequal(get,maps.GetUserWaypoint)
            and rawequal(has,maps.HasUserWaypoint) and rawequal(body,UnitPosition) and rawequal(vector,CreateVector2D)
            and rawequal(AT.NQTDB,proof.atlas) and rawequal(proof.atlas.RouteWorlds,proof.worlds)
            and rawequal(proof.worlds[world],proof.terrain) and rawequal(proof.terrain.tiles,proof.tiles)
            and rawequal(proof.ground,AT.IsRecoveredWaypointOriginGround)
            and rawequal(proof.endpoint,AT.IsBundledColdOutdoorPin)
            and rawequal(proof.cell,AT.IsBundledRawStockWaypointCell)
            and rawequal(path.waypoints,points) and rawequal(path.cumulativeYards,costs)
            and #points==#proof.trace and #costs==#points and path.yards==proof.yards and path.roadAware==false
            and exactDryRetryGoal(pin,goal) and safe(AT.IsActiveTownServiceWaypoint,goal)==false
            and (not AT.IsLevelGuideNativeWaypoint or safe(AT.IsLevelGuideNativeWaypoint,goal)==false)
    end
    local function header()
        local ok,raw=pcall(get)
        if not ok or not clean(raw) or type(raw)~="table" then return false end
        local id,pos=rawget(raw,"uiMapID"),rawget(raw,"position")
        return finite(id) and id==rawChart and clean(pos) and pos==nil and safe(has)==true
    end
    local function xy(v)
        if clean(v) and v then return safe(function() return v:GetXY() end) end
    end
    local function scope()
        if not header() or not rawequal(safe(resolve,addon,"worldmap",true),module) then return false end
        local ok,id,u,v,own=pcall(read)
        if not AT.IsNoncompetingOpenMapNativePin(ok,id,u,v,own,pin) then return false end
        local found,point=pcall(pin.reader,rawChart)
        local x,y
        if found then x,y=xy(point) end
        return finite(x) and finite(y) and x==pin.x and y==pin.y and header()
    end
    local function roundTrip(x,y)
        local w,p=safe(forward,rawChart,safe(vector,x,y))
        local X,Y=xy(p)
        if not finite(w) or w~=world or not finite(X) or not finite(Y) then return end
        local id,result=safe(inverse,w,p,rawChart)
        local a,b=xy(result)
        if finite(id) and id==rawChart and finite(a) and finite(b)
            and math.abs(a-x)<=1e-7 and math.abs(b-y)<=1e-7 then return X,Y end
    end
    local function typed(id,kind,parent)
        local row=safe(info,id)
        if not clean(row) or type(row)~="table" then return false end
        local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
        return finite(a) and a==id and finite(b) and b==kind and finite(c) and c==parent
    end
    local function phase()
        local function off(fn,...)
            local value=safe(fn,...)
            return clean(value) and value==false
        end
        local _,build=safe(GetBuildInfo)
        local faction=safe(UnitFactionGroup,"player")
        local current=safe(best,"player")
        return clean(build) and build==token.build and side and clean(faction) and faction==side
            and finite(current) and current==rawChart and off(city,rawChart) and verifiedOutdoors()
            and off(IsSwimming) and off(IsFlying) and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player")
            and off(UnitIsDeadOrGhost,"player") and off(IsFalling) and off(InCombatLockdown)
    end
    local px,py,pz
    local function current()
        local id,source=safe(AT.GetWalkingNavigationID)
        if not (stateCurrent() and finite(id) and id==WAYPOINT_ID and clean(source) and source=="waypoint"
            and phase() and scope()) then return false end
        local parent=world==0 and 1415 or 1414
        local kinds=Enum and Enum.UIMapType
        local zc,cont=kinds and kinds.Zone or 3,kinds and kinds.Continent or 2
        if not typed(rawChart,zc,parent) or not typed(parent,cont,947) then return false end
        local x,y=xy(safe(pose,rawChart,"player"))
        if not goodPlace({map=rawChart,x=x,y=y}) or x==0 and y==0 then return false end
        local X,Y=roundTrip(x,y)
        local gx,gy=roundTrip(pin.x,pin.y)
        local a,b,z,w=safe(body,"player")
        if not (finite(a) and finite(b) and finite(z) and finite(w) and w==world and finite(X) and finite(Y)
            and finite(gx) and finite(gy) and (X-a)^2+(Y-b)^2<=.10^2
            and (not ((a-saved.floorX)^2+(b-saved.floorY)^2<=3^2) or math.abs(z-saved.floorZ)<RETRY_FLOOR_YARDS)
            and (not px or (a-px)^2+(b-py)^2<=.03^2 and math.abs(z-pz)<=.20)
            and safe(proof.ground,{map=rawChart,x=x,y=y},w,a,b,z)==true
            and safe(proof.endpoint,goal,w)==true and safe(proof.cell,points[#points],w,gx,gy)==true) then return false end
        if not scope() or not phase() or not typed(rawChart,zc,parent) or not typed(parent,cont,947)
            or not stateCurrent() then return false end
        local A,B,Z,W=safe(body,"player")
        if not (finite(A) and finite(B) and finite(Z) and finite(W) and W==w
            and (A-a)^2+(B-b)^2<=.03^2 and math.abs(Z-z)<=.20) then return false end
        for i=1,#points do
            local p,r=points[i],proof.trace[i]
            if not (r and rawequal(p,r[1]) and goodPlace(p) and p.map==rawChart and p.map==r[2]
                and p.x==r[3] and p.y==r[4] and finite(costs[i]) and costs[i]==r[5]) then return false end
        end
        px,py,pz=a,b,z
        return true
    end
    if current() then return current end
end

-- Exact manual OpenMap placement authority for an already searched
-- ordinary path with clean inverse gaps, never for arrival, normalizing
-- an overview pin, or selecting a different endpoint.
function AT.GetDirectOpenMapWalkProjectionOwner(goal)
    if not goodPlace(goal) then return end
    local maps,character,db=C_Map,AT.char,AT.db
    local read=AT.GetManualTaxiWalkingPin
    local pin,owner,epoch,kind=safe(read,goal.map)
    if not (clean(kind) and kind=="openmap" and owner and exactDryRetryGoal(pin,goal)) then return end
    local api,addon,resolver=openMapAPISeen,openMapAddonSeen,openMapResolverSeen
    local mod,waypoint=openMapOwner,openMapReader
    local get,has=maps.GetUserWaypoint,maps.HasUserWaypoint
    local function unchanged()
        return rawequal(C_Map,maps) and rawequal(AT.char,character) and rawequal(AT.db,db)
            and db and db.enabled~=false and db.showQuestRoute~=false and epoch==nativePinPlacementRevision
            and rawequal(AT.GetManualTaxiWalkingPin,read) and rawequal(maps.GetUserWaypoint,get)
            and rawequal(maps.HasUserWaypoint,has) and nativeRoutingOwner==nil
            and rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon) and rawequal(addon.GetModule,resolver)
            and rawequal(openMapOwner,mod) and rawequal(openMapReader,waypoint)
            and rawequal(mod.WaypointPoint,waypoint) and rawequal(openMapWalkOwner,owner)
    end
    local function verified()
        if not unchanged() then return false end
        local live,observed,revision,source=safe(read,goal.map)
        if not (clean(source) and source=="openmap" and rawequal(observed,owner)
            and revision==epoch and exactDryRetryGoal(live,goal) and unchanged()) then return false end
        local point,provider,present=openMapWaypoint()
        local a,b=pcall(has)
        local c,d=pcall(get)
        return present==true and rawequal(provider,mod) and exactDryRetryGoal(point,goal)
            and a and c and clean(b) and b==false and clean(d) and d==nil and unchanged()
    end
    if verified() then return verified,unchanged end
end

function AT.RevokeStationaryNativePinHold(explicit)
    if AT.StopSW71542 then AT.StopSW71542() end
    local cleared,now=nativeClearedReceipt,safe(GetTime)
    local recent=cleared and rawequal(cleared.character,AT.char) and rawequal(cleared.db,AT.db)
        and cleared.epoch==nativePinPlacementRevision and finite(now) and now>=cleared.at and now-cleared.at<=1.25
    local hadNative=nativeRoutingOwner or nativePendingOwner or nativeEventGuard
        or lastPublished and lastPublished.nativeOwner or state and state.nativeOwner or recent and cleared or nil
    nativeClearedReceipt=nil
    nativePinPlacementRevision=nativePinPlacementRevision+1
    if hadNative or explicit~=true then claimedPinRevision=nativePinPlacementRevision end
    local version,build=safe(GetBuildInfo)
    local retire=hadNative~=nil and clean(version) and clean(build)
        and version=="1.60.1" and (build=="71619" or build==71619)
    -- A second update (clear/re-pin at identical coordinates included)
    -- supersedes the previous event's native ownership, not its geometry.
    local guid=retire and safe(UnitGUID,"player")
    if not clean(guid) or type(guid)~="string" or guid=="" then guid=nil end
    nativeEventGuard=retire and {epoch=nativePinPlacementRevision,character=AT.char,db=AT.db,guid=guid,guidRead=UnitGUID} or nil
    if retire then nativeRoutingOwner,nativePendingOwner,nativeBudgetOwner=nil,nil,nil end
    explicit71427.stop()
    nativeWaitingSurvey=nil
    if lastPublished and lastPublished.quest==WAYPOINT_ID then
        lastPublished.stationaryStock,lastPublished.stationaryOpen=nil,nil
    end
    local db,maps=AT.db,C_Map
    if explicit~=true or not db or db.enabled==false or db.showQuestRoute==false or not maps then return nil,retire end
    local token={epoch=nativePinPlacementRevision,db=db,maps=maps,character=AT.char,
        has=maps.HasUserWaypoint,get=maps.GetUserWaypoint}
    -- The already queued native wake may read zero, one or several times.
    -- This receipt belongs only to its first read and never outlives it.
    return function(run)
        if token.epoch~=nativePinPlacementRevision then return run() end
        nativePlacementPending=token
        local ok,err=pcall(run)
        if rawequal(nativePlacementPending,token) then nativePlacementPending=nil end
        if not ok then error(err,0) end
        if token.epoch==nativePinPlacementRevision then safe(AT.SettleGuidePickupPlacement,token.epoch) end
    end,retire
end

-- Do not substitute a guessed zone when the best-map reader is blank.
-- This verifies only a stationary, previously published manual pin. It
-- never publishes, advances, clears or starts a route. OpenMap can claim
-- the same hold only through a separate, exact direct-owner receipt.
function AT.CanHoldStationaryNativePin(path,origin,goal,rawChart,openOwner)
    local saved=lastPublished
    local open=clean(openOwner) and type(openOwner)=="table"
    if not clean(openOwner) or openOwner~=nil and not open then return false end
    local token=saved and (open and saved.stationaryOpen or not open and saved.stationaryStock)
    local maps=C_Map
    if not (token and maps and goodPlace(origin) and goodPlace(goal)
        and saved.path==path and saved.map==origin.map and saved.quest==WAYPOINT_ID
        and saved.road==false and path.roadAware==false and rawequal(saved.openOwner,openOwner)
        and saved.nativeRawChart==rawChart
        and (open and rawChart==nil and not saved.nativeOwner and exactDryRetryGoal(openOwner,goal)
            or not open and rawChart==goal.map)
        and not path.measuredFloorOrigin and not path.surveyedNarrowOrigin
        and not path.freewindApproach and not path.gromgolApproach
        and not path.durotarFloorArc and not path.teldrassilFloorArc
        and not path.signedAlternative and not path.nearbyApproach
        and not path.observedApproach and not path.verifiedTurnInApproach
        and saved.target and saved.target.map==goal.map
        and saved.target.x==goal.x and saved.target.y==goal.y
        and finite(saved.floorX) and finite(saved.floorY) and finite(saved.floorZ)
        and (saved.floorWorld==0 or saved.floorWorld==1)) then return false end
    local points=path.waypoints
    local last=type(points)=="table" and points[#points]
    if not (clean(last) and goodPlace(last) and last.map==goal.map) then return false end
    -- The ordinary graph often ends at the signed cell center rather
    -- than the original pin's exact XY. This is not an approximate
    -- arrival: both exact points must still name the same dry cell.
    local costs=path.cumulativeYards
    local coincident=math.abs(last.x-goal.x)<=.000001 and math.abs(last.y-goal.y)<=.000001
    local proof=not coincident and token.cellTail or nil
    if not coincident and not proof then return false end
    local function traceCurrent()
        if not proof then return true end
        if not clean(costs) or type(costs)~="table" or #points~=#proof.trace or #costs~=#points or not rawequal(path.waypoints,points)
            or not rawequal(path.cumulativeYards,costs) or not rawequal(proof.points,points)
            or not rawequal(proof.costs,costs) or path.yards~=proof.yards or path.roadAware~=false
            or path.verifiedDryFeeder or path.coldForwardWaypoint or path.continentProjectionCarrier
            or path.openMapCrossZoneProjection or path.questSurveyPhase or path.caveStaging then return false end
        for i=1,#points do
            local p,r=points[i],proof.trace[i]
            if not (clean(p) and rawequal(p,r[1]) and goodPlace(p) and p.map==r[2] and p.x==r[3]
                and p.y==r[4] and finite(costs[i]) and costs[i]==r[5]) then return false end
        end
        return true
    end
    local function atlasCurrent()
        return not proof or rawequal(AT.NQTDB,proof.atlas)
            and rawequal(proof.atlas.RouteWorlds,proof.worlds)
            and rawequal(proof.worlds[saved.floorWorld],proof.terrain)
            and rawequal(proof.terrain.tiles,proof.tiles)
            and rawequal(proof.ground,AT.IsRecoveredWaypointOriginGround)
            and rawequal(proof.endpoint,AT.IsBundledColdOutdoorPin)
            and rawequal(proof.cell,AT.IsBundledRawStockWaypointCell)
            and rawequal(proof.city,maps.IsCityMap) and rawequal(proof.epoch,nativePinPlacementRevision)
    end
    local side=saved.faction==1 and "Alliance" or saved.faction==2 and "Horde"
    if not side then return false end
    local function providerCurrent()
        return lastPublished==saved and atlasCurrent() and rawequal(token.maps,C_Map)
            and (open and saved.stationaryOpen==token and token.epoch==nativePinPlacementRevision
                and rawequal(token.open,openMapWalkOwner) and rawequal(token.module,openMapOwner)
                and rawequal(token.reader,openMapReader) and rawequal(token.api,OpenMapAPI)
                and rawequal(token.addon,OpenMap) and rawequal(token.resolver,openMapResolverSeen)
                and rawequal(token.city,maps.IsCityMap) and rawequal(token.atlas,AT.NQTDB)
                and rawequal(token.ground,AT.IsRecoveredWaypointOriginGround)
                and rawequal(token.endpoint,AT.IsBundledColdOutdoorPin)
                and rawequal(token.pinProof,AT.GetDirectOpenMapWalkProjectionOwner)
                and rawequal(token.worlds,token.atlas.RouteWorlds)
                and rawequal(token.terrain,token.worlds[saved.floorWorld])
                and rawequal(token.tiles,token.terrain.tiles)
                and rawequal(token.components,token.atlas.DryComponents)
                and rawequal(token.hazards,token.atlas.FactionSettlementHazards)
                or not open and saved.stationaryStock==token)
            and rawequal(token.maps,maps) and rawequal(token.db,AT.db)
            and rawequal(token.character,AT.char)
            and rawequal(token.best,maps.GetBestMapForUnit)
            and rawequal(token.pose,maps.GetPlayerMapPosition)
            and rawequal(token.forward,maps.GetWorldPosFromMapPos)
            and rawequal(token.inverse,maps.GetMapPosFromWorldPos)
            and rawequal(token.info,maps.GetMapInfo)
            and rawequal(token.body,UnitPosition)
            and rawequal(token.get,maps.GetUserWaypoint)
            and rawequal(token.has,maps.HasUserWaypoint)
            and rawequal(token.vector,CreateVector2D)
            and AT.DoesPublishedWaypointMatch(path,openOwner,rawChart)==true
    end
    local function context()
        if not providerCurrent() then return false end
        local _,build=safe(GetBuildInfo)
        local currentSide=safe(UnitFactionGroup,"player")
        return clean(build) and build==token.build and clean(currentSide) and currentSide==side
    end
    local function bestAbsent()
        if type(token.best)~="function" then return false end
        local ok,chart=pcall(token.best,"player")
        return ok and clean(chart) and chart==nil
    end
    local function onGround()
        local function off(fn,...)
            local value=safe(fn,...)
            return clean(value) and value==false
        end
        return verifiedOutdoors() and off(IsSwimming) and off(IsFlying) and off(IsFalling)
            and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player")
            and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
    end
    local openCheck
    local function noOpenCompetitor(raw)
        local api,add=OpenMapAPI,OpenMap
        if api==nil and add==nil then return true end
        if not (clean(api) and type(api)=="table" and api.major==1 and finite(api.version) and api.version>=5
            and clean(add) and type(add)=="table" and clean(add.GetModule) and type(add.GetModule)=="function") then return false end
        local resolve=add.GetModule
        local mod=safe(resolve,add,"worldmap",true)
        if not (clean(mod) and type(mod)=="table" and clean(mod.WaypointPoint)
            and type(mod.WaypointPoint)=="function") then return false end
        local read=mod.WaypointPoint
        local ok,id,x,y,owned=pcall(read)
        return AT.IsNoncompetingOpenMapNativePin(ok,id,x,y,owned,raw) and rawequal(OpenMapAPI,api)
            and rawequal(OpenMap,add) and rawequal(add.GetModule,resolve) and rawequal(mod.WaypointPoint,read)
    end
    local function pinCurrent()
        if open then
            openCheck=openCheck or safe(token.pinProof,goal)
            return type(openCheck)=="function" and safe(openCheck)==true and providerCurrent()
        end
        local exists=safe(token.has)
        local service=safe(AT.IsActiveTownServiceWaypoint,goal)
        if not clean(exists) or exists~=true or not clean(service) or service==true then return false end
        local raw=rawNativeWaypoint()
        if not (clean(raw) and goodPlace(raw) and raw.map==rawChart and raw.x==goal.x and raw.y==goal.y) then return false end
        if not proof then return true end
        return noOpenCompetitor(raw) and safe(token.has)==true
            and exactDryRetryGoal(rawNativeWaypoint(),raw) and providerCurrent()
    end
    if not (context() and bestAbsent() and onGround() and pinCurrent()) then return false end
    local world=saved.floorWorld
    local parent=world==0 and 1415 or 1414
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local function ordinaryZone(id)
        local info=safe(token.info,id)
        return clean(info) and type(info)=="table" and finite(rawget(info,"mapID"))
            and rawget(info,"mapID")==id and finite(rawget(info,"mapType"))
            and rawget(info,"mapType")==zone and finite(rawget(info,"parentMapID"))
            and rawget(info,"parentMapID")==parent
    end
    if not ordinaryZone(origin.map) or not ordinaryZone(open and goal.map or rawChart) then return false end
    if open then
        local root=safe(token.info,parent)
        local continent=Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
        if not clean(root) or type(root)~="table" or not finite(rawget(root,"mapID")) or rawget(root,"mapID")~=parent
            or not finite(rawget(root,"mapType")) or rawget(root,"mapType")~=continent
            or not finite(rawget(root,"parentMapID")) or rawget(root,"parentMapID")~=947
            or safe(token.city,origin.map)~=false or safe(token.city,goal.map)~=false
            or safe(token.endpoint,goal,world)~=true then return false end
    end
    if proof then
        local function projected(p)
            local W,v=safe(token.forward,p.map,safe(token.vector,p.x,p.y))
            if not clean(v) or not v or not finite(W) or W~=world
                or not isExactWorldOrigin(maps,W,v,p.map,p.x,p.y) then return end
            local X,Y=safe(function() return v:GetXY()end)
            if finite(X) and finite(Y) then return X,Y end
        end
        local X,Y=projected(goal)
        if not (finite(X) and finite(Y) and projected(last)
            and atlasCurrent() and traceCurrent() and safe(proof.city,origin.map)==false
            and safe(proof.city,goal.map)==false and safe(proof.endpoint,goal,world)==true
            and safe(proof.cell,last,world,X,Y)==true and atlasCurrent()) then return false end
    end
    local z,w,x,y=currentFloorSample()
    if not (finite(z) and w==world and (x-saved.floorX)^2+(y-saved.floorY)^2<=.03^2
        and math.abs(z-saved.floorZ)<=.10) then return false end
    local function coords(pos)
        if clean(pos) and pos then return safe(function()return pos:GetXY()end) end
    end
    local vec=safe(token.pose,origin.map,"player")
    local u,v=coords(vec)
    local point={map=origin.map,x=u,y=v}
    if not (goodPlace(point) and (u~=0 or v~=0)
        and math.abs(u-origin.x)<=.000001 and math.abs(v-origin.y)<=.000001) then return false end
    local W,position=safe(token.forward,origin.map,vec)
    local X,Y=coords(position)
    if not (finite(W) and W==world and finite(X) and finite(Y) and (X-x)^2+(Y-y)^2<=.03^2) then return false end
    local worldPoint=safe(CreateVector2D,x,y)
    if not clean(worldPoint) or not worldPoint then return false end
    local chart,inverse=safe(token.inverse,world,worldPoint,origin.map)
    local a,b=coords(inverse)
    if not (finite(chart) and chart==origin.map and finite(a) and finite(b)
        and math.abs(a-u)<=.000001 and math.abs(b-v)<=.000001
        and safe(AT.IsRecoveredWaypointOriginGround,point,world,x,y,z)==true) then return false end
    local zz,ww,xx,yy=currentFloorSample()
    return finite(zz) and ww==world and math.abs(zz-z)<=.01
        and (xx-x)^2+(yy-y)^2<=.01^2 and onGround() and bestAbsent()
        and context() and pinCurrent() and providerCurrent() and traceCurrent()
end

-- A held paint can outlive map coordinates briefly, but not positive
-- evidence that its current pin path belongs to a different floor.
local leavesSurveyedNarrowOrigin
local function sameExactSurvey(a,b)
    return a and b and a.map==b.map and a.x==b.x and a.y==b.y
end
function AT.IsPublishedWaypointFloorCurrent(path,map)
    local saved=lastPublished
    if path and path.surveyedNarrowOrigin then
        if not saved or saved.path~=path or saved.quest~=WAYPOINT_ID then return false end
        local original=path.surveyedNarrowOrigin
        local target,owner,chart=AT.GetSelectedUserWaypoint()
        if not sameExactSurvey(path.surveyedNarrowTarget,target)
            or AT.DoesPublishedWaypointMatch(path,owner,chart)~=true then
            AT.ReplanQuestWalking(path)
            return false
        end
        local x,y,_,_,_,_,_,_,scoped=AT.GetWaypointPlayerCoordinates(original.map,true,nil,true,path.surveyedNarrowTarget)
        if scoped~=true or x~=original.x or y~=original.y then
            -- A fast draw should give the full renderer a chance to
            -- verify clean departure onto ordinary ground without
            -- first erasing the unchanged signed path.
            if finite(x) and finite(y) and leavesSurveyedNarrowOrigin(saved,{map=original.map,x=x,y=y}) then
                return false
            end
            AT.ReplanQuestWalking(path)
            return false
        end
    end
    if saved and saved.path==path and saved.quest==WAYPOINT_ID
        and ((path.durotarFloorArc or path.teldrassilFloorArc)
            and (not AT.IsCertifiedCoastArcCurrent or not AT.IsCertifiedCoastArcCurrent(path))
            or publishedPinChangedFloor(saved,WAYPOINT_ID,finite(map) and map or saved.map)) then
        AT.ReplanQuestWalking(path)
        return false
    end
    return true
end

local function valid(job)
    if state ~= job or job.routeJobID~=routeJobID
        or not (AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false) then return false end
    local id,source=safe(AT.GetWalkingNavigationID)
    if id~=job.quest or source~=job.source or isTurnIn(job.quest)~=job.turnIn or travelSuspension() then return false end
    local api, nav = apiForWalking(job.from, job.quest,true,job.key,job.targets,job)
    if api ~= job.api or nav ~= job.nav or job.faction~=walkingFaction(api) then return false end
    local proof=job.remoteChart
    if proof and not AT.ReadRemoteDryChart(job.targets[1],proof.world,proof) then return false end
    if C_Map and C_Map.GetBestMapForUnit then
        local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
        if not ok or (finite(map) and map~=job.from.map and AT.GetOutdoorMicroRouteParent(map)~=job.from.map) then return false end
    end
    -- Native provider/map readers may synchronously replace navigation.
    -- A positive read cannot restore ownership that changed on its stack.
    return state==job and job.routeJobID==routeJobID
end

-- Current 71542 manual pins need the actual current native placement,
-- normalized outdoor chart, and unmodified strict terrain job. The old
-- first-paint receipt is intentionally limited to its older graph.
function AT.CaptureCurrent71542NativePinPaint(job,cache)
    local maps=C_Map
    local version,build=safe(GetBuildInfo)
    local raw=rawNativeWaypoint()
    local goal=cache.points[1]
    local function bit(f,want,...)
        local v=safe(f,...)
        return clean(v) and v==want
    end
    local function unowned(f,p)
        local v=safe(f,p)
        return clean(v) and v~=true
    end
    if not (clean(version) and clean(build) and version=="1.60.1" and (build=="71542" or build==71542 or build=="71619" or build==71619) and job.quest==WAYPOINT_ID
        and job.source=="waypoint" and not (job.road or job.turnIn or job.openOwner)
        and (job.nav=="NQTDB-world0-71542-strict-1" or job.nav=="NQTDB-world1-71542-strict-1"
            or job.nav=="NQTDB-zephras71542-strict-1")
        and job.nativeOwner and rawequal(job.nativeOwner,nativeRoutingOwner)
        and #cache.points==1 and #cache.backups==0 and goodPlace(raw) and goodPlace(goal)
        and raw.map==job.nativeRawChart and bit(maps.HasUserWaypoint,true)
        and (exactDryRetryGoal(raw,goal) or AT.GetOutdoorMicroRouteParent(raw.map)==goal.map)
        and not (job.from.manualTaxiPaint or job.from.surveyedNarrowOrigin or job.from.coldCapitalSource
            or job.from.autoReadyBody) and unowned(AT.IsActiveTownServiceWaypoint,goal)
        and unowned(AT.IsLevelGuideNativeWaypoint,goal)) then return end
    local rawOrigin=safe(maps.GetBestMapForUnit,"player")
    local guid=safe(UnitGUID,"player")
    if not finite(rawOrigin) or not clean(guid) or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$") then return end
    local r={owner=job.nativeOwner,raw=raw,goal={map=goal.map,x=goal.x,y=goal.y},rawOrigin=rawOrigin,
        character=AT.char,db=AT.db,guid=guid,guidRead=UnitGUID,epoch=nativePinPlacementRevision,maps=maps,
        body=UnitPosition,best=maps.GetBestMapForUnit,position=maps.GetPlayerMapPosition,
        has=maps.HasUserWaypoint,read=maps.GetUserWaypoint,info=maps.GetMapInfo,
        fwd=maps.GetWorldPosFromMapPos,inv=maps.GetMapPosFromWorldPos,vector=CreateVector2D,
        normal=AT.GetCurrentOrdinaryReadyMainland,terminal=AT.CaptureCurrent71542PinTerminal,
        resolve=AT.GetSelectedUserWaypoint,navReader=AT.GetWalkingNavigationID,
        rawParent=AT.GetOutdoorMicroRouteParent,buildReader=GetBuildInfo,city=maps.IsCityMap,
        atlas=AT.NQTDB,api=job.api,walk=job.api.WalkPinnedPath,nav=job.nav}
    local function rawChartCurrent()
        if r.raw.map==r.goal.map then return true end
        local row=safe(r.info,r.raw.map)
        if not clean(row) or type(row)~="table" then return false end
        local id,kind,parent,flags=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID"),rawget(row,"flags")
        return finite(id) and id==r.raw.map and finite(kind) and kind==5
            and finite(parent) and parent==r.goal.map and clean(flags)
            and (flags==nil or finite(flags) and flags>=0 and flags%1==0
                and math.floor(flags/128)%2==0 and math.floor(flags/1048576)%2==0)
            and safe(r.rawParent,r.raw.map)==r.goal.map
    end
    local open,addon=OpenMapAPI,OpenMap
    local resolve,mod,reader
    if not clean(open) or not clean(addon) then return end
    if open~=nil or addon~=nil then
        if type(open)~="table" or not finite(open.major) or open.major~=1 or not finite(open.version) or open.version<5
            or type(addon)~="table" then return end
        resolve=addon.GetModule
        mod=safe(resolve,addon,"worldmap",true)
        if not clean(mod) or type(mod)~="table" or type(mod.WaypointPoint)~="function" then return end
        reader=mod.WaypointPoint
    end
    local noncompeting=AT.IsNoncompetingOpenMapNativePin
    local function openCurrent()
        if not (rawequal(open,OpenMapAPI) and rawequal(addon,OpenMap)
            and rawequal(noncompeting,AT.IsNoncompetingOpenMapNativePin)) then return false end
        if not mod then return true end
        if not (rawequal(addon.GetModule,resolve) and rawequal(safe(resolve,addon,"worldmap",true),mod)
            and rawequal(mod.WaypointPoint,reader)) then return false end
        local ok,id,x,y,owns=pcall(reader)
        return safe(noncompeting,ok,id,x,y,owns,r.raw)==true
            and rawequal(open,OpenMapAPI) and rawequal(addon,OpenMap) and rawequal(reader,mod.WaypointPoint)
    end
    local function reciprocal(p)
        local w,v=safe(r.fwd,p.map,safe(r.vector,p.x,p.y))
        local x,y=safe(function()return v:GetXY()end)
        if not (finite(w) and w==job.originWorld and finite(x) and finite(y)
            and isExactWorldOrigin(maps,w,v,p.map,p.x,p.y)) then return end
        return x,y
    end
    local function stable()
        local who=safe(r.guidRead,"player")
        return clean(who) and who==r.guid and state==job and r.epoch==nativePinPlacementRevision and rawequal(r.owner,nativeRoutingOwner)
            and rawequal(r.character,AT.char) and rawequal(r.db,AT.db) and rawequal(r.maps,C_Map)
            and rawequal(r.guidRead,UnitGUID)
            and rawequal(r.atlas,AT.NQTDB) and rawequal(r.api,job.api) and rawequal(r.walk,job.api.WalkPinnedPath)
            and rawequal(r.body,UnitPosition) and rawequal(r.best,maps.GetBestMapForUnit)
            and rawequal(r.position,maps.GetPlayerMapPosition) and rawequal(r.has,maps.HasUserWaypoint)
            and rawequal(r.read,maps.GetUserWaypoint) and rawequal(r.info,maps.GetMapInfo)
            and rawequal(r.fwd,maps.GetWorldPosFromMapPos) and rawequal(r.inv,maps.GetMapPosFromWorldPos)
            and rawequal(r.vector,CreateVector2D) and rawequal(r.normal,AT.GetCurrentOrdinaryReadyMainland)
            and rawequal(r.terminal,AT.CaptureCurrent71542PinTerminal)
            and rawequal(r.resolve,AT.GetSelectedUserWaypoint) and rawequal(r.navReader,AT.GetWalkingNavigationID)
            and rawequal(r.rawParent,AT.GetOutdoorMicroRouteParent) and rawequal(r.buildReader,GetBuildInfo)
            and rawequal(r.city,maps.IsCityMap)
            and r.db and r.db.enabled~=false and r.db.showQuestRoute~=false and job.nav==r.nav
    end
    function r.current()
        if not (stable() and bit(InCombatLockdown,false) and not travelSuspension() and verifiedOutdoors()
            and bit(IsSwimming,false) and bit(IsFlying,false) and bit(IsFalling,false)
            and bit(UnitOnTaxi,false,"player") and bit(UnitInVehicle,false,"player")
            and bit(UnitIsDeadOrGhost,false,"player") and rawChartCurrent()
            and bit(r.city,false,job.from.map) and bit(r.city,false,r.goal.map) and bit(r.has,true) and exactDryRetryGoal(rawNativeWaypoint(),r.raw) and openCurrent()) then return false end
        local id,source=safe(r.navReader)
        if not (finite(id) and id==WAYPOINT_ID and clean(source) and source=="waypoint") then return false end
        local ok,p,other,chart,_,nowRaw=pcall(r.resolve)
        if not (ok and clean(other) and other==nil and finite(chart) and chart==r.raw.map
            and clean(p) and goodPlace(p) and exactDryRetryGoal(p,r.goal)
            and clean(nowRaw) and goodPlace(nowRaw) and exactDryRetryGoal(nowRaw,r.raw) and stable()) then return false end
        local a,b=reciprocal(r.raw)
        local x,y=reciprocal(r.goal)
        if not (a and x and (a-x)^2+(b-y)^2<=.02^2) then return false end
        local parent,root,actual
        if job.originWorld==2991 then
            parent,actual=safe(r.best,"player"),safe(r.best,"player")
            if not finite(parent) or parent~=2521 then return false end
        else
            parent,root,actual=safe(r.normal)
            if not finite(root) or root~=(job.originWorld==0 and 1415 or 1414) then return false end
        end
        if not (finite(parent) and parent==job.from.map and finite(actual) and actual==r.rawOrigin) then return false end
        local z,w,X,Y=currentFloorSample()
        local u,v=reciprocal(job.from)
        if not (finite(z) and w==job.originWorld and finite(X) and finite(Y) and finite(job.originZ)
            and math.abs(z-job.originZ)<=.20 and finite(job.originWorldX) and finite(job.originWorldY)
            and (X-job.originWorldX)^2+(Y-job.originWorldY)^2<=.10^2 and u
            and (X-u)^2+(Y-v)^2<=.10^2 and valid(job)) then return false end
        return stable() and openCurrent() and bit(r.has,true) and exactDryRetryGoal(rawNativeWaypoint(),r.raw)
    end
    if r.current() then return r end
end

local function fail(job, reason, projectionReady)
    job.cancel = nil
    job.failure = type(reason) == "string" and reason or "unavailable"
    local now=time()
    job.retry = now + ((reason == "loading" or reason == "combat") and 3 or 18)
    local prior=providerBackoff[job.api]
    -- Repeated replacements cannot keep forcing failed projections. The
    -- second refusal for the same start/goal keeps the regular cooldown.
    local retriedProjection=reason=="projection" and job.quest==WAYPOINT_ID and prior
        and prior.map==job.from.map and now<prior.untilTime and sameRetryFaction(prior,job.api)
        and sameFailedStart(prior,job.from,job.key) and retriesProjection(prior,job,now) or nil
    local usedDryRetry=job.dryRetry~=nil or prior and prior.dryRetryUsed and prior.untilTime>now
        and prior.quest==job.quest and prior.turnIn==job.turnIn and prior.key==job.key
        and sameWaypointOwner(prior,job) and prior.map==job.from.map and prior.faction==job.faction
    job.backoff={quest=job.quest,map=job.from.map,turnIn=job.turnIn,untilTime=job.retry,reason=job.failure,
        dryRetryUsed=usedDryRetry or nil,
        from=job.from,width=job.width,height=job.height,key=job.key,
        nativeOwner=job.nativeOwner,openOwner=job.openOwner,nativeRawChart=job.nativeRawChart,
        autoAuthority=job.autoAuthority,
        retriedProjection=retriedProjection,probeAt=now,
        projectionReady=reason=="projection" and not job.road and type(projectionReady)=="function" and projectionReady or nil,
        surveyedProjectionEpoch=reason=="projection" and type(projectionReady)=="function"
            and job.surveyedChartRaw and rawequal(job.surveyedChartRaw.projectionReady,projectionReady)
            and nativePinPlacementRevision or nil,
        -- A provider refusal is evidence only for the settlement rules
        -- that were known when that solve began.
        faction=job.faction,originZ=job.originZ,originWorld=job.originWorld,
        originWorldX=job.originWorldX,originWorldY=job.originWorldY}
    if reason=="projection" and not job.autoProjectionRetry and type(job.autoProjectionReceipt)=="function"
        and ownsAutoDryPoint(job.quest,job.autoAuthority,job)
        and finite(job.originWorld) and finite(job.originWorldX) and finite(job.originWorldY) and finite(job.originZ)
        and (job.originWorld==0 or job.originWorld==1) then
        job.backoff.autoAuthority=job.autoAuthority
        job.backoff.autoProjection={owner=AT.char,maps=C_Map,current=job.autoProjectionReceipt}
        autoProjectionBackoff=job.backoff
    end
    providerBackoff[job.api] = job.backoff
    local proof,point,owner=job.manualFirstPaint,job.targets[1],job.nativeOwner
    if reason=="budget" and job.source=="waypoint" and not job.road and not job.openOwner
        and not job.nativeProjection and owner and owner==nativeRoutingOwner and proof and not proof.crossing
        and proof.db==AT.db and proof.maps==C_Map and proof.atlas==AT.NQTDB and proof.atlas and proof.atlas.RouteWorlds
        and point and #job.targets==1 and point.map==job.from.map and job.nativeRawChart==point.map
        and OpenMap==nil and OpenMapAPI==nil and AT.char and AT.char.townServicePin==nil then
        nativeBudgetOwner={failure=job.backoff,db=proof.db,map=point.map,x=point.x,y=point.y,at=now,nav=job.nav,
            atlas=proof.atlas,worlds=proof.atlas.RouteWorlds,body=proof.body,buildReader=GetBuildInfo,resolver=AT.GetBundledWalkingAPI}
    end
end

local function request(job, method, target, callback, refused)
    if not valid(job) then
        if state==job then clear() end
        return
    end
    job.phase = job.phase + 1
    local phase = job.phase
    job.cancel = NO_CANCEL
    local function completed(result, why, _, projectionReady)
        if state~=job or job.phase~=phase then return end
        if not valid(job) then
            -- This solve actually completed but cannot be published. Do
            -- not leave a dead job marked pending until its 35s timeout.
            if state==job and job.phase==phase and job.routeJobID==routeJobID then
                job.cancel=nil
                state=nil
            end
            return
        end
        -- A nested native read can also advance this same job's phase.
        if state~=job or job.phase~=phase or job.routeJobID~=routeJobID then return end
        local cooperative=job.cancel~=NO_CANCEL
        job.phase = job.phase + 1
        job.cancel = nil
        callback(result, why, projectionReady, cooperative)
    end
    local ok,cancel,reason
    if not job.road and job.api.progressCallbacks==true then
        job.lastWork=time()
        ok,cancel,reason=pcall(method,OWNER,job.from,target,completed,function()
            if state==job and job.phase==phase then job.lastWork=time() end
        end)
    else
        ok,cancel,reason=pcall(method,OWNER,job.from,target,completed)
    end
    if not valid(job) or job.phase ~= phase then
        if state==job and job.phase==phase then
            job.cancel=nil
            state=nil
        end
        if ok and type(cancel) == "function" then pcall(cancel) end
        return
    end
    if ok and type(cancel) == "function" then
        job.cancel = cancel
    else
        job.phase = job.phase + 1
        if not refused or not refused(reason) then fail(job, reason) end
    end
end

-- Preserve completed work during a bounded native read failure. This is
-- still not proof of coordinates: neither renderer receives that path now.
local function nativeWaypointReadGap(job)
    if not job or job.quest~=WAYPOINT_ID or not job.nativeOwner then return false end
    local point,chart,present=nativeForRouting()
    if not rawequal(job.nativeOwner,nativeRoutingOwner) then return false end
    -- Presence and coordinates are separate native signals. Positive
    -- presence alone cannot keep renewing permission to retain old work.
    -- Stop immediately when even the partial chart reports a different pin.
    local now,seen=safe(GetTime),job.nativeOwner.lastResolvedAt
    -- The pin's actual placement chart can be an overview; job.best
    -- is its solved zone endpoint, not proof of where Blizzard stored it.
    local placement=job.nativeRawChart or job.best and job.best.map
    return present==true and point==nil and (chart==nil or chart==placement)
        and finite(now) and finite(seen) and now>=seen and now-seen<=1.25
end

-- Temporarily keep completed OpenMap work private, just as for a native
-- pin. The module, reader and raw point must match before either map draws.
local function waypointReadGap(job)
    if not job.openOwner then return nativeWaypointReadGap(job) end
    local _,_,native=nativeForRouting()
    if native then openMapWalkOwner=nil;return false end
    local point,_,owns,chart=openMapWaypoint()
    local now,seen=safe(GetTime),job.openOwner.lastResolvedAt
    return owns==true and point==nil and rawequal(job.openOwner,openMapWalkOwner)
        and (chart==nil or chart==job.openOwner.map)
        and finite(now) and finite(seen) and now>=seen and now-seen<=1.25
end

local function waypointMetadataGap(job,cache)
    if not job or job.quest~=WAYPOINT_ID or not cache.metadataGap then return false end
    local gap=cache.metadataGap
    local owner=gap.openOwner or gap.nativeOwner
    if not owner or job.key~=gap.key or not sameWaypointOwner(job,gap) then return false end
    local now,seen=safe(GetTime),owner.lastResolvedAt
    return finite(now) and finite(seen) and now>=seen and now-seen<=1.25
end

local canCarryNativeGoalChart

local function bindSolvedNativeGoal(job,cache)
    job.key,job.best,job.targets,job.primaryTargets=cache.key,cache.points[1],cache.points,cache.points
    job.rawPin,job.nativeProjection=cache.rawPin,cache.nativeProjection
end

local tryAutomaticAlternate
local function failActiveDestination(job,why,projectionReady)
    if not tryAutomaticAlternate or not tryAutomaticAlternate(job,why) then fail(job,why,projectionReady) end
end

-- Give one cooperative current-graph native-pin solve the existing
-- two-surface paint queue. This is not a new solve or pin mutation.
function AT.QueueCurrent71542NativePinPaint(job,path,latest)
    local r=job.current71542PinPaint
    job.current71542PinPaint=nil
    if not (r and AT.QueueCurrentAutoQuestPaint and not job.dryRetry
        and path.current71542Graph==true and path.roadAware==false and not job.usingBackup
        and not (path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.verifiedDryFeeder
            or path.questSurveyPhase or path.observedApproach or path.verifiedTurnInApproach
            or path.signedAlternative or path.gromgolApproach or path.freewindApproach
            or path.durotarFloorArc or path.teldrassilFloorArc or path.caveStaging
            or path.continentProjectionCarrier or path.openMapCrossZoneProjection or path.coldForwardWaypoint)
        and (not path.nearbyApproach or path.current71542Approach==true)
        and #latest.points==1 and #latest.backups==0 and not latest.stale and not latest.liveUnit
        and exactDryRetryGoal(latest.points[1],r.goal) and exactDryRetryGoal(job.best,r.goal)
        and sameWaypointOwner(job,latest) and safe(r.current)==true) then return end
    local points,costs=path.waypoints,path.cumulativeYards
    local n,yards,nav=#points,path.yards,path.navVersion
    if not (n>=2 and n<=512 and finite(yards) and yards>12 and nav==job.nav
        and clean(costs) and type(costs)=="table" and #costs==n and costs[n]==yards) then return end
    local trace={}
    for i,p in ipairs(points) do
        local c=costs[i]
        if not (goodPlace(p) and (p.map==job.from.map or p.map==r.goal.map) and finite(c)
            and (i==1 and c==0 or i>1 and c>costs[i-1])) then return end
        trace[i]={p,p.map,p.x,p.y,c}
    end
    local terminal=safe(r.terminal,job.from,r.goal,points[n],job.originWorld)
    if type(terminal)~="function" then return end
    local ended=time()
    local function shape()
        if not (state==job and job.path==path and rawequal(points,path.waypoints)
            and rawequal(costs,path.cumulativeYards) and #points==n and #costs==n
            and path.yards==yards and path.navVersion==nav and costs[n]==yards
            and exactDryRetryGoal(job.best,r.goal)) then return false end
        for i,p in ipairs(points) do
            local t=trace[i]
            if not (rawequal(t[1],p) and goodPlace(p) and t[2]==p.map and t[3]==p.x
                and t[4]==p.y and finite(costs[i]) and t[5]==costs[i]) then return false end
        end
        return true
    end
    local function current()
        local now=time()
        return finite(now) and finite(ended) and now>=ended and now-ended<=.25 and shape()
            and safe(r.current)==true and safe(terminal)==true and shape() and safe(r.current)==true
    end
    if current() then
        AT.QueueCurrentAutoQuestPaint(path,current,function()
            if state==job and job.path==path and not shape() then clear() end
        end,true)
    end
end

local function firstSwitchStillCurrent(first,cache)
    if first.warmPOI then
        return exactDryRetryGoal(cache.autoAuthority,first.point) and safe(first.warmPOI,first.point)==true
    end
    return (not first.latePose or rawequal(first.scope.latePoseBody,UnitPosition))
        and exactDryRetryGoal(cache.autoAuthority,first.point) and switchedReadersMatch(first.scope) and switchedQuestUsable(first.scope)
        and switchedDryGround(first.scope,first.point,true,first.bodyOnly) and switchCanonicalObjective(first.scope,first.point)
        and (first.packet~="paired" or exactDryRetryGoal(switchedStockPoints(first.scope,"paired"),first.point))
        and (first.packet~="initial-list-poi" or exactDryRetryGoal(switchedStockPoints(first.scope,"either"),first.point))
end

local function rejectLatePoseCache(cache,first)
    if candidateCache==cache and exactDryRetryGoal(cache.autoAuthority,first.point) then
        candidateCache=nil
        if lastGoodTargets==cache then lastGoodTargets=nil end
    end
end

-- The unmodified provider completed a direct manual walk cooperatively.
-- Request one paint only; the initial pending state is not proof and no
-- marker, solver or arrival state is changed here. A synchronous completion
-- already belongs to the current draw, so it does not need a timer.
local function queueManualFirstPaint(job,path,latest)
    local r=job.manualFirstPaint
    job.manualFirstPaint=nil
    local finish=path.waypoints[#path.waypoints]
    local crossing=r and r.crossing
    local literal=goodPlace(finish) and finish.map==job.best.map and math.abs(finish.x-job.best.x)<=1e-10
        and math.abs(finish.y-job.best.y)<=1e-10
    if not (r and not job.dryRetry and AT.QueueCurrentAutoQuestPaint and path.roadAware==false
        and #path.waypoints>=2 and path.yards>12
        and not (path.measuredFloorOrigin or path.surveyedNarrowOrigin or path.verifiedDryFeeder
            or path.questSurveyPhase or path.nearbyApproach or path.observedApproach
            or path.verifiedTurnInApproach or path.signedAlternative or path.gromgolApproach
            or path.freewindApproach or path.durotarFloorArc or path.teldrassilFloorArc or path.caveStaging)
        and exactDryRetryGoal(job.best,latest.directManualRaw) and latest.key==job.key
        and goodPlace(finish) and (finish.map==job.best.map or crossing and finish.map==job.from.map)
        and latest.points[1] and exactDryRetryGoal(latest.points[1],job.best) and #latest.points==1
        and (not crossing or not latest.nativeProjection and not path.continentProjectionCarrier
            and not path.openMapCrossZoneProjection and not path.coldForwardWaypoint)
        and nativePinPlacementRevision==r.epoch and rawequal(AT.char,r.character)
        and rawequal(AT.db,r.db) and rawequal(C_Map,r.maps)) then return end
    local ended=time()
    if not finite(ended) then return end
    local function off(fn,...)
        local v=safe(fn,...)
        return clean(v) and v==false
    end
    local function owner()
        return state==job and job.path==path and job.quest==WAYPOINT_ID
            and rawequal(AT.char,r.character) and rawequal(AT.db,r.db)
            and AT.db.enabled~=false and AT.db.showQuestRoute~=false
            and rawequal(C_Map,r.maps) and nativePinPlacementRevision==r.epoch
            and rawequal(UnitPosition,r.body) and rawequal(r.maps.GetBestMapForUnit,r.best)
            and rawequal(r.maps.GetPlayerMapPosition,r.position) and rawequal(r.maps.GetMapInfo,r.info)
            and rawequal(r.maps.GetWorldPosFromMapPos,r.forward) and rawequal(r.maps.GetMapPosFromWorldPos,r.inverse)
            and rawequal(r.maps.IsCityMap,r.city) and rawequal(r.maps.GetUserWaypoint,r.pinRead)
            and rawequal(r.maps.HasUserWaypoint,r.pinHas) and rawequal(CreateVector2D,r.vector)
            and rawequal(AT.IsRecoveredWaypointOriginGround,r.ground) and rawequal(AT.IsBundledColdOutdoorPin,r.endpoint)
    end
    local function readXY(v)
        if clean(v) and v then return safe(function()return v:GetXY() end) end
    end
    -- A moving first paint may only refer to the existing first two
    -- samples of the same local ordinary cell-terminal walk.
    local motion,motionProviderCurrent
    if not crossing and not literal and job.from.map==job.best.map
        and clean(r.step) and type(r.step)=="function" then
        local points,costs=path.waypoints,path.cumulativeYards
        local a,b=points[1],points[2]
        local c,d=clean(costs) and type(costs)=="table" and costs[1],clean(costs) and type(costs)=="table" and costs[2]
        if goodPlace(a) and goodPlace(b) and a.map==job.from.map and b.map==a.map
            and finite(c) and finite(d) and d>c and d<=path.yards then
            local ax,ay,bx,by=a.x,a.y,b.x,b.y
            motion=function()
                return rawequal(path.waypoints,points) and rawequal(path.cumulativeYards,costs)
                    and rawequal(points[1],a) and rawequal(points[2],b)
                    and a.map==job.from.map and b.map==job.from.map
                    and a.x==ax and a.y==ay and b.x==bx and b.y==by and costs[1]==c and costs[2]==d
                    and rawequal(r.step,AT.IsReciprocalWaypointSeamStep)
            end
        end
    end
    local function pose()
        local nav,source=safe(AT.GetWalkingNavigationID)
        local _,build=safe(GetBuildInfo)
        local chart=safe(r.best,"player")
        if not finite(nav) or nav~=WAYPOINT_ID or not clean(source) or source~="waypoint"
            or not clean(build) or build~=r.build or (job.faction~=1 and job.faction~=2)
            or walkingFaction(job.api)~=job.faction or not finite(chart) or chart~=job.from.map
            or not off(r.city,job.from.map) or not off(IsIndoors) or not off(IsInInstance)
            or not off(IsSwimming) or not off(IsFlying) or not off(IsFalling)
            or not off(UnitOnTaxi,"player") or not off(UnitInVehicle,"player")
            or not off(UnitIsDeadOrGhost,"player") or not off(InCombatLockdown) then return end
        local z,w,x,y=currentFloorSample()
        if not (finite(z) and finite(x) and finite(y) and w==job.originWorld
            and finite(job.originZ) and finite(job.originWorldX) and finite(job.originWorldY)
            and math.abs(z-job.originZ)<=.20) then return end
        local delta=(x-job.originWorldX)^2+(y-job.originWorldY)^2
        local advancing=delta>.10^2
        if advancing and not (motion and delta>=.50^2 and delta<=1.5^2) then return end
        return x,y,z,w,advancing
    end
    local terminalCurrent,contourCurrent,crossTraceCurrent
    if crossing or not literal then
        -- A bundled ordinary walk can finish at the center of the exact
        -- dry cell clicked by the user. This fills its first paint only:
        -- never move the pin, add a terminal stroke, or grant arrival.
        local cell,atlas=r.cell,r.atlas
        if not (clean(cell) and type(cell)=="function" and rawequal(cell,AT.IsBundledRawStockWaypointCell)
            and rawequal(atlas,AT.NQTDB) and (job.originWorld==0 or job.originWorld==1) and owner()) then return end
        local points,costs,goal=path.waypoints,path.cumulativeYards,job.best
        local n,yards,nav=#points,path.yards,path.navVersion
        local gm,gx,gy=goal.map,goal.x,goal.y
        local fm,fx,fy=finish.map,finish.x,finish.y
        if not (clean(costs) and type(costs)=="table" and #costs==n and costs[n]==yards) then return end
        local api,addon=OpenMapAPI,OpenMap
        local resolve,mod,read
        local noncompeting=AT.IsNoncompetingOpenMapNativePin
        if crossing and (not rawequal(r.crossAPI,api) or not rawequal(r.crossAddon,addon)
            or not rawequal(r.crossRead,AT.GetManualTaxiWalkingPin) or not rawequal(r.crossNoncompeting,noncompeting)) then return end
        if not clean(api) or not clean(addon) then return end
        if addon~=nil or api~=nil then
            if type(api)~="table" or not finite(api.version) or api.version<7 or not clean(api.major)
                or api.major~=1 or type(addon)~="table" then return end
            resolve=addon.GetModule
            mod=safe(resolve,addon,"worldmap",true)
            if not clean(mod) or type(mod)~="table" then return end
            read=mod.WaypointPoint
            if not clean(read) or type(read)~="function" then return end
        elseif not job.nativeOwner then return end
        if crossing and (not rawequal(r.crossModule,mod) or not rawequal(r.crossResolver,resolve)
            or not rawequal(r.crossWaypoint,read)) then return end
        local function authority()
            if not (rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
                and rawequal(noncompeting,AT.IsNoncompetingOpenMapNativePin)) then return false end
            if not mod then return not job.openOwner end
            if not (rawequal(resolve,addon.GetModule) and rawequal(safe(resolve,addon,"worldmap",true),mod)
                and rawequal(read,mod.WaypointPoint)) then return false end
            local ok,id,x,y,owns=pcall(read)
            if not (rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap) and rawequal(read,mod.WaypointPoint)) then return false end
            if job.nativeOwner then return safe(noncompeting,ok,id,x,y,owns,goal)==true end
            return ok and finite(id) and id==gm and finite(x) and x==gx and finite(y) and y==gy and clean(owns) and owns==true
        end
        if motion then motionProviderCurrent=authority end
        contourCurrent=function()
            return rawequal(path.waypoints,points) and rawequal(path.cumulativeYards,costs)
                and #points==n and #costs==n and costs[n]==yards and path.yards==yards and path.navVersion==nav
                and rawequal(points[n],finish) and goodPlace(finish) and finish.map==fm and finish.x==fx and finish.y==fy
                and rawequal(job.best,goal) and goodPlace(goal) and goal.map==gm and goal.x==gx and goal.y==gy
        end
        local world=job.originWorld
        if crossing then
            -- A cooperative solve has not yet reached either renderer.
            -- Bind only this ordinary trace and its entire cost prefix;
            -- never repair, append, or retry a different cross-zone path.
            if n>512 or not clean(points[1]) or not goodPlace(points[1]) or points[1].map~=job.from.map
                or not rawequal(atlas.RouteWorlds,r.crossWorlds) or not rawequal(r.crossWorlds[world],r.crossTerrain)
                or not rawequal(r.crossTerrain.tiles,r.crossTiles) then return end
            local trace,previous={},nil
            for i=1,n do
                local p,c=points[i],costs[i]
                if not clean(p) or not goodPlace(p) or (p.map~=job.from.map and p.map~=gm) or not finite(c)
                    or (previous and c<previous) then return end
                trace[i]={p,p.map,p.x,p.y,c}
                previous=c
            end
            crossTraceCurrent=function()
                if not contourCurrent() or not rawequal(r.crossRead,AT.GetManualTaxiWalkingPin)
                    or not rawequal(atlas.RouteWorlds,r.crossWorlds) or not rawequal(r.crossWorlds[world],r.crossTerrain)
                    or not rawequal(r.crossTerrain.tiles,r.crossTiles) then return false end
                for i,t in ipairs(trace) do
                    local p,c=points[i],costs[i]
                    if not rawequal(p,t[1]) or not clean(p) or not goodPlace(p) or p.map~=t[2] or p.x~=t[3] or p.y~=t[4]
                        or not finite(c) or c~=t[5] then return false end
                end
                return true
            end
        end
        local priorX,priorY
        terminalCurrent=function()
            if not (owner() and contourCurrent() and rawequal(atlas,AT.NQTDB) and rawequal(cell,AT.IsBundledRawStockWaypointCell)) then return false end
            local w,p=safe(r.forward,fm,safe(r.vector,fx,fy))
            local x,y=readXY(p)
            if not (finite(w) and w==world and finite(x) and finite(y)
                and (not priorX or (x-priorX)^2+(y-priorY)^2<=1e-10)) then return false end
            local id,v=safe(r.inverse,w,safe(r.vector,x,y),fm)
            local u,k=readXY(v)
            if not (finite(id) and id==fm and finite(u) and finite(k)
                and math.abs(u-fx)<=1e-6 and math.abs(k-fy)<=1e-6
                and (crossing or safe(r.endpoint,finish,w)==true) and safe(cell,goal,w,x,y)==true and authority()
                and owner() and contourCurrent() and rawequal(atlas,AT.NQTDB) and rawequal(cell,AT.IsBundledRawStockWaypointCell)) then return false end
            if crossing then
                local W,v=safe(r.forward,gm,safe(r.vector,gx,gy))
                local A,B=readXY(v)
                if not (finite(W) and W==w and finite(A) and finite(B)
                    and safe(r.endpoint,goal,w)==true and safe(cell,goal,w,A,B)==true
                    and (fm==gm or safe(cell,finish,w,A,B)==true)) then return false end
            end
            priorX,priorY=x,y
            return true
        end
        if not terminalCurrent() then return end
    end
    AT.QueueCurrentAutoQuestPaint(path,function()
        local at=time()
        if not (finite(at) and at>=ended and at-ended<=.25 and owner()) then return false end
        local x,y,z,w,advancing=pose()
        if not x or (w~=0 and w~=1) then return false end
        local chart=safe(r.info,job.from.map)
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        if not clean(chart) or type(chart)~="table" then return false end
        local id,kind,parent=rawget(chart,"mapID"),rawget(chart,"mapType"),rawget(chart,"parentMapID")
        if not (finite(id) and id==job.from.map and finite(kind) and kind==zone
            and finite(parent) and parent==(w==0 and 1415 or 1414)) then return false end
        local u,v=readXY(safe(r.position,job.from.map,"player"))
        if not (finite(u) and finite(v) and (advancing or u==job.from.x and v==job.from.y)) then return false end
        local function exact(p)
            local W,pos=safe(r.forward,p.map,safe(r.vector,p.x,p.y))
            local X,Y=readXY(pos)
            if not (finite(W) and W==w and finite(X) and finite(Y)) then return end
            local id,q=safe(r.inverse,w,safe(r.vector,X,Y),p.map)
            local a,b=readXY(q)
            if finite(id) and id==p.map and finite(a) and finite(b)
                and math.abs(a-p.x)<=1e-6 and math.abs(b-p.y)<=1e-6 then return X,Y end
        end
        local a,b=exact(job.from)
        local g,h=exact(job.best)
        if not (a and g and (x-g)^2+(y-h)^2>12^2) then return false end
        if advancing then
            -- Reconcile only measured forward movement on the returned
            -- prefix. This grants no origin snap, arrival or new search.
            if not (terminalCurrent and motion() and (a-job.originWorldX)^2+(b-job.originWorldY)^2<=.03^2) then return false end
            local current={map=job.from.map,x=u,y=v}
            if not goodPlace(current) or u==0 and v==0 then return false end
            local px,py=exact(current)
            if not px or (px-x)^2+(py-y)^2>.03^2 then return false end
            local first,next=path.waypoints[1],path.waypoints[2]
            if math.abs(first.x-job.from.x)>1e-8 or math.abs(first.y-job.from.y)>1e-8 then return false end
            local C,D=exact(next)
            if not C then return false end
            local dx,dy=C-a,D-b
            local ss=dx*dx+dy*dy
            if ss<=.50^2 or ss>18^2 then return false end
            local ratio=((x-a)*dx+(y-b)*dy)/ss
            if ratio<=0 or ratio>=1 or (x-a-ratio*dx)^2+(y-b-ratio*dy)^2>.03^2
                or not motion()
                or safe(r.step,job.from,w,job.originWorldX,job.originWorldY,job.originZ,x,y,z,"direct-stock-cell")~=true then return false end
        elseif (x-a)^2+(y-b)^2>.10^2 or safe(r.ground,job.from,w,x,y,z)~=true then return false end
        if safe(r.endpoint,job.best,w)~=true then return false end
        if terminalCurrent then
            -- Require the live native point-in-zone read too. An affine
            -- transform through two overlapping boxes cannot establish
            -- which outdoor chart currently owns the player's feet.
            local parent=w==0 and 1415 or 1414
            local kinds=Enum and Enum.UIMapType
            local function typed(row,id,kind,up)
                if not clean(row) or type(row)~="table" then return false end
                local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
                return finite(a) and a==id and finite(b) and b==kind and finite(c) and c==up
            end
            if not (clean(r.hit) and type(r.hit)=="function" and rawequal(r.hit,r.maps.GetMapInfoAtPosition)
                and typed(safe(r.info,parent),parent,kinds and kinds.Continent or 2,947)) then return false end
            local id,v=safe(r.inverse,w,safe(r.vector,x,y),parent)
            local U,V=readXY(v)
            if not (finite(id) and id==parent and goodPlace({map=id,x=U,y=V}) and (U~=0 or V~=0)) then return false end
            local W,b=safe(r.forward,parent,v)
            local A,B=readXY(b)
            if not (finite(W) and W==w and finite(A) and finite(B) and (A-x)^2+(B-y)^2<=.10^2
                and typed(safe(r.hit,parent,U,V),job.from.map,zone,parent) and terminalCurrent()) then return false end
            if crossing then
                local gm=job.best.map
                local map,pos=safe(r.inverse,w,safe(r.vector,g,h),parent)
                local X,Y=readXY(pos)
                if not (typed(safe(r.info,gm),gm,zone,parent) and off(r.city,gm)
                    and finite(map) and map==parent and goodPlace({map=map,x=X,y=Y}) and (X~=0 or Y~=0)) then return false end
                local bw,q=safe(r.forward,parent,pos)
                local gx,gy=readXY(q)
                if not (finite(bw) and bw==w and finite(gx) and finite(gy) and (gx-g)^2+(gy-h)^2<=.10^2
                    and typed(safe(r.hit,parent,X,Y),gm,zone,parent)) then return false end
            end
        end
        if advancing then
            local U,V=readXY(safe(r.position,job.from.map,"player"))
            if not (finite(U) and finite(V) and U==u and V==v) then return false end
        end
        local p,actualOwner,epoch=safe(AT.GetManualTaxiWalkingPin,job.from.map)
        local X,Y,Z,_,stillAdvancing=pose()
        at=time()
        if advancing and not (stillAdvancing and (X-x)^2+(Y-y)^2<=.03^2
            and math.abs(Z-z)<=.03 and motionProviderCurrent() and motion()) then return false end
        return X~=nil and (X-x)^2+(Y-y)^2<=.10^2 and math.abs(Z-z)<=.20
            and finite(at) and at>=ended and at-ended<=.25 and owner() and epoch==r.epoch
            and rawequal(actualOwner,job.nativeOwner or job.openOwner) and exactDryRetryGoal(p,job.best)
            and (not contourCurrent or contourCurrent() and rawequal(r.cell,AT.IsBundledRawStockWaypointCell)
                and rawequal(r.atlas,AT.NQTDB) and rawequal(r.hit,r.maps.GetMapInfoAtPosition))
            and (not crossTraceCurrent or crossTraceCurrent())
    end,contourCurrent and function()
        -- A lost native witness alone may still use the ordinary later
        -- poll. Discard only altered result geometry or terrain provenance.
        if state==job and job.path==path and (not contourCurrent() or crossTraceCurrent and not crossTraceCurrent()) then clear() end
    end or nil)
end

local function acceptPath(job,path,why,projectionReady,cooperative)
        local phase=job.phase
        local function current()
            return state==job and job.routeJobID==routeJobID and job.phase==phase
        end
        if not current() then return end
        local changedFloor=not why and type(path)=="table" and pinChangedFloor(job)
        if not current() then return end
        if changedFloor then
            clear()
            return
        end
        -- Quest progress can replace objective POIs without changing the quest ID.
        local latest = currentTargets(job.quest, job.from.map, true)
        -- The fresh native target query can clear or replace the pin and
        -- start a newer solve. Do not retire that job from this old result.
        if not current() then return end
        if not why and type(path)=="table" and path.directZoneSecondRestart
            and (not job.directRestartRaw or job.directRestartEpoch~=nativePinPlacementRevision
                or not rawequal(job.nativeOwner,latest.nativeOwner) or latest.openOwner or latest.nativeProjection
                or latest.nativeRawChart~=job.from.map
                or not exactDryRetryGoal(latest.directManualRaw,job.directRestartRaw)) then
            clear()
            return
        end
        local first=job.firstSwitchPOI
        local firstCurrent=not first or firstSwitchStillCurrent(first,latest)
        if not current() then return end
        if not firstCurrent then
            if first.latePose then rejectLatePoseCache(latest,first) end
            -- A sole recorded fallback can keep the same signature after
            -- stock withdraws its authority. For the late paired wake,
            -- insist that both readers and the typed marker still agree.
            -- Don't retry or perform another full target census.
            clear()
            return
        end
        if job.quest==WAYPOINT_ID and not why and type(path)=="table"
            and latest.key~=job.key and canCarryNativeGoalChart(job,job.from,latest,path) then
            -- The queued ordinary solve finished at this same physical
            -- pin. Publish it against the new native chart, not its former
            -- display representation or an unnecessary fresh search.
            if not current() then return end
            bindSolvedNativeGoal(job,latest)
        end
        if not current() then return end
        local loadingPin=not why and type(path)=="table" and latest.key=="W:"
            and (waypointMetadataGap(job,latest) or waypointReadGap(job))
        if not current() then return end
        if latest.key ~= job.key and not loadingPin then clear(); return end
        local wrongOwner=job.quest==WAYPOINT_ID and not loadingPin and not sameWaypointOwner(job,latest)
        if not current() then return end
        if wrongOwner then
            clear()
            return
        end
        if why or type(path) ~= "table" or type(path.waypoints) ~= "table"
            or #path.waypoints < 1 or not finite(path.yards) or path.yards < 0
            or path.navVersion ~= job.nav then failActiveDestination(job, why, projectionReady); return end
        for _, point in ipairs(path.waypoints) do
            if not goodPlace(point) then fail(job, "invalid"); return end
        end
        if job.road and AT.IsFactionWalkSegmentSafe then
            local previous=job.from
            for _,point in ipairs(path.waypoints) do
                if not AT.IsFactionWalkSegmentSafe(previous,point) then fail(job,"hostile_settlement");return end
                previous=point
            end
            if job.best and not AT.IsFactionWalkSegmentSafe(previous,job.best) then fail(job,"hostile_settlement");return end
        end

        local tail = job.usingBackup and job.best and job.best.handInTail
        if tail then
            local last=path.waypoints[#path.waypoints]
            if job.road or not job.turnIn or path.nearbyApproach or not tail.anchor
                or last.map~=tail.anchor.map or math.abs(last.x-tail.anchor.x)>0.000001
                or math.abs(last.y-tail.anchor.y)>0.000001 or type(path.cumulativeYards)~="table"
                or path.cumulativeYards[#path.waypoints]~=path.yards then fail(job,"offmesh");return end
            local base=path.yards
            for _,hop in ipairs(tail) do
                if not goodPlace(hop.point) or not AT.IsFactionWalkSegmentSafe
                    or not AT.IsFactionWalkSegmentSafe(last,hop.point) then fail(job,"hostile_settlement");return end
                path.waypoints[#path.waypoints+1]=hop.point
                path.yards=base+hop.distance
                path.cumulativeYards[#path.waypoints]=path.yards
                last=hop.point
            end
            path.nearbyApproach=true
            job.best=job.primaryTargets[1]
        end
        path.roadAware = job.road == true and path.roadAware == true
        if job.usingBackup then
            if job.turnIn then
                path.verifiedTurnInApproach=true
                -- The solver ends at the witnessed stand. Keep the original
                -- destination in the render snapshot, without appending a line.
                if job.best and job.best.keepTurnInMarker then job.best=job.primaryTargets[1] end
            else path.observedApproach=true end
        end
        if not current() then return end
        if latest.stale or loadingPin then
            job.waitingPath=path
            local receipt=job.waitingManualChart
            if loadingPin and receipt and receipt.epoch==nativePinPlacementRevision then
                receipt.parked=time()
            end
        else
            local ready=job.from.selectedReadyPaint
            local wrongReady=ready and (not job.turnIn or job.source~="turn-in" or job.usingBackup or job.road
                or not exactDryRetryGoal(job.best,ready.goal) or safe(ready.current)~=true)
            if not current() then return end
            if wrongReady then
                clear()
                return
            end
            job.path=path
            local paintOnly=job.from.pinClearReadyPaint
            job.from.pinClearReadyPaint=nil
            if ready or not ready and paintOnly and cooperative and job.turnIn and job.source=="turn-in"
                and not (job.usingBackup or job.road or latest.stale or latest.liveUnit)
                and latest.turnIn and #latest.points==1 and exactDryRetryGoal(latest.points[1],paintOnly.goal)
                and exactDryRetryGoal(job.best,paintOnly.goal) and safe(paintOnly.current)==true then
                if ready then paintOnly=nil else ready=paintOnly end
                job.from.selectedReadyPaint=nil
                local points,costs=path.waypoints,path.cumulativeYards
                local n,yards,version=#points,path.yards,path.navVersion
                local last=points[n]
                local m,x,y=last.map,last.x,last.y
                local forward=C_Map and C_Map.GetWorldPosFromMapPos
                local vector,cell=CreateVector2D,AT.IsBundledRawStockWaypointCell
                local function exactTerminal()
                    if not (state==job and job.path==path and n>=2 and n<=128 and path.roadAware==false
                        and not (path.verifiedDryFeeder or path.questSurveyPhase or path.nearbyApproach
                            or path.verifiedTurnInApproach or path.observedApproach or path.caveStaging
                            or path.signedAlternative or path.measuredFloorOrigin or path.surveyedNarrowOrigin
                            or path.durotarFloorArc or path.teldrassilFloorArc or path.freewindApproach or path.gromgolApproach)
                        and m==ready.goal.map and path.yards==yards and path.navVersion==version
                        and rawequal(points,path.waypoints) and rawequal(costs,path.cumulativeYards)
                        and rawequal(last,points[n]) and last.x==x and last.y==y and last.map==m
                        and clean(costs) and type(costs)=="table" and #costs==n and costs[n]==yards
                        and rawequal(forward,C_Map and C_Map.GetWorldPosFromMapPos)
                        and rawequal(vector,CreateVector2D) and rawequal(cell,AT.IsBundledRawStockWaypointCell)
                        and exactDryRetryGoal(job.best,ready.goal)) then return false end
                    local w,p=safe(forward,m,safe(vector,x,y))
                    local u,v=safe(function()return p:GetXY()end)
                    return finite(w) and w==ready.world and finite(u) and finite(v)
                        and safe(cell,ready.goal,w,u,v)==true
                end
                if cooperative and AT.QueueCurrentAutoQuestPaint and exactTerminal() then
                    local trace
                    if paintOnly then
                        trace={}
                        for i=1,n do
                            local p,c=points[i],costs[i]
                            if not goodPlace(p) or p.map~=m or not finite(c) then return end
                            trace[i]={p,p.x,p.y,c}
                        end
                    end
                    local function sameTrace()
                        if trace then
                            if #points~=n or #costs~=n then return false end
                            for i=1,n do
                                local r,p,c=trace[i],points[i],costs[i]
                                if not rawequal(r[1],p) or not goodPlace(p) or p.map~=m or r[2]~=p.x
                                    or r[3]~=p.y or not finite(c) or r[4]~=c then return false end
                            end
                        end
                        return true
                    end
                    AT.QueueCurrentAutoQuestPaint(path,function()
                        return exactTerminal() and sameTrace() and safe(ready.current)==true and exactTerminal() and sameTrace()
                    end,not paintOnly and function()
                        if state==job and job.path==path then clear() end
                    end or nil,paintOnly~=nil)
                end
            elseif job.turnIn and (job.source=="turn-in" or job.source=="hud") and AT.QueueCurrentAutoQuestPaint
                and path.current71542Graph==true and not (job.road or job.usingBackup or latest.stale or latest.liveUnit
                    or job.from.selectedTaxiPaint or job.from.scopedSelectedPaint)
                and #latest.points==1 and #latest.backups==0 and exactDryRetryGoal(latest.points[1],job.best)
                and (job.best.map==job.from.map or job.remoteChart and exactDryRetryGoal(job.best,job.remoteChart)) then
                local q=job.quest
                local kind=job.source=="hud" and "hud"
                    or (safe(AT.CaptureCurrentDirectQuestOwner,q,"order",true) and "order"
                        or safe(AT.CaptureCurrentDirectQuestOwner,q,"selected",true) and "selected" or "watched")
                local receipt=safe(AT.CaptureCurrentReadyNativeRecipient,q,kind)
                if receipt and exactDryRetryGoal(receipt,job.best) then
                    job.readyNativeReceipt=receipt
                    local char,db,epoch=AT.char,AT.db,nativePinPlacementRevision
                    local function current()
                        local id,source=safe(AT.GetWalkingNavigationID)
                        return char==AT.char and db==AT.db and epoch==nativePinPlacementRevision
                            and state==job and job.path==path and finite(id) and id==q
                            and clean(source) and source==job.source and safe(AT.IsQuestTurnInNavigation,q)==true
                            and safe(InCombatLockdown)==false and not travelSuspension() and verifiedOutdoors()
                            and exactDryRetryGoal(receipt,job.best) and safe(receipt.current)==true
                            and valid(job) and safe(receipt.current)==true
                    end
                    if current() then AT.QueueCurrentAutoQuestPaint(path,current,nil,true) end
                end
            elseif job.source=="order" and AT.QueueCurrentAutoQuestPaint and path.current71542Graph==true
                and not (job.turnIn or job.road or job.usingBackup or latest.stale or latest.liveUnit)
                and #latest.points==1 and #latest.backups==0 and exactDryRetryGoal(latest.points[1],job.best)
                and (job.best.map==job.from.map
                    or job.remoteChart and exactDryRetryGoal(job.best,job.remoteChart)) then
                -- A solved same-world priority objective is ready for the
                -- ordinary painter. A foreign chart needs the exact
                -- reciprocal receipt already bound to this terrain solve.
                -- Do not wait for the next full poll merely because the
                -- owner is a numbered priority. Recheck its active slot,
                -- exact native destination and original owner before paint.
                local q,owner,db,epoch=job.quest,AT.char,AT.db,nativePinPlacementRevision
                local goal={map=job.best.map,x=job.best.x,y=job.best.y}
                local log,maps=C_QuestLog,C_Map
                local navigation,position=AT.GetWalkingNavigationID,AT.GetQuestOrderPosition
                local index,info=log.GetLogIndexForQuestID,log.GetInfo
                local general,scoped=log.GetNextWaypoint,log.GetNextWaypointForMap
                local order,slot=safe(position,q),safe(index,q)
                local raw=safe(maps.GetBestMapForUnit,"player")
                local function sameOrigin()
                    if not finite(raw) or safe(maps.GetBestMapForUnit,"player")~=raw then return false end
                    if raw==job.from.map then return true end
                    local map,_,actual=safe(AT.GetCurrentOrdinaryReadyMainland)
                    return map==job.from.map and actual==raw
                end
                local entry=finite(slot) and slot>=1 and slot<=128 and safe(info,slot)
                local title=clean(entry) and type(entry)=="table" and entry.title
                if finite(order) and order>=1 and order<=10 and order%1==0 and finite(slot) and slot>=1
                    and slot<=128 and slot%1==0 and clean(title) and type(title)=="string" and title~="" then
                    local function bit(fn,want,...)
                        local value=safe(fn,...)
                        return clean(value) and value==want
                    end
                    local function current()
                        local map,rank,atSlot=safe(maps.GetBestMapForUnit,"player"),safe(position,q),safe(index,q)
                        if not (state==job and job.path==path and owner==AT.char and db==AT.db
                            and epoch==nativePinPlacementRevision and rawequal(log,C_QuestLog) and rawequal(maps,C_Map)
                            and rawequal(navigation,AT.GetWalkingNavigationID) and rawequal(position,AT.GetQuestOrderPosition)
                            and rawequal(index,log.GetLogIndexForQuestID) and rawequal(info,log.GetInfo)
                            and rawequal(general,log.GetNextWaypoint) and rawequal(scoped,log.GetNextWaypointForMap)
                            and bit(InCombatLockdown,false) and not travelSuspension() and verifiedOutdoors()
                            and finite(map) and sameOrigin() and bit(maps.HasUserWaypoint,false)
                            and finite(rank) and rank==order and finite(atSlot) and atSlot==slot and exactDryRetryGoal(job.best,goal)
                            and bit(log.IsOnQuest,true,q) and bit(log.IsFailed,false,q)
                            and bit(log.IsQuestDisabledForSession,false,q) and bit(log.IsComplete,false,q)
                            and bit(log.ReadyForTurnIn,false,q)) then return false end
                        local id,kind=safe(navigation)
                        local row=safe(info,slot)
                        local m,u,v=safe(general,q);local x,y=safe(scoped,q,goal.map)
                        local rawPoint
                        if m==raw and raw~=goal.map then
                            rawPoint=safe(AT.ReadCurrentChildObjectivePoint,q,goal.map,"order",m,u,v)
                        end
                        return finite(id) and id==q and clean(kind) and kind=="order"
                            and clean(row) and type(row)=="table" and finite(row.questID) and row.questID==q
                            and clean(row.title) and row.title==title and clean(row.isHeader) and row.isHeader==false
                            and clean(row.isHidden) and row.isHidden==false and clean(row.isTask) and row.isTask==false
                            and clean(row.questLogIndex) and (row.questLogIndex==nil or row.questLogIndex==slot)
                            and (finite(m) and m==goal.map and finite(u) and u==goal.x and finite(v) and v==goal.y
                                and finite(x) and x==u and finite(y) and y==v or exactDryRetryGoal(rawPoint,goal))
                            and valid(job) and sameOrigin()
                    end
                    if current() then AT.QueueCurrentAutoQuestPaint(path,current,nil,true) end
                end
            elseif AT.pendingDirectDryObjectiveWake and AT.QueueCurrentAutoQuestPaint and path.current71542Graph==true
                and (job.source=="selected" or job.source=="watched" or job.source=="hud")
                and not (job.turnIn or job.road or job.usingBackup or latest.stale or latest.liveUnit
                    or job.from.selectedTaxiPaint or job.from.scopedSelectedPaint or job.from.pinClearReadyPaint)
                and #latest.points==1 and #latest.backups==0 and exactDryRetryGoal(latest.points[1],job.best)
                and (job.best.map==job.from.map or job.remoteChart and exactDryRetryGoal(job.best,job.remoteChart)) then
                local wake=AT.pendingDirectDryObjectiveWake
                local q,source=job.quest,job.source
                AT.pendingDirectDryObjectiveWake=nil
                if wake.quest==q and wake.source==source and exactDryRetryGoal(wake.goal,job.best) then
                    local log,maps=C_QuestLog,C_Map
                    local general,scoped=log.GetNextWaypoint,log.GetNextWaypointForMap
                    local function current()
                        local now=time()
                        if not (state==job and job.path==path and wake.character==AT.char and wake.db==AT.db
                            and wake.epoch==nativePinPlacementRevision and finite(now) and finite(wake.at)
                            and now>=wake.at and now-wake.at<=2 and rawequal(log,C_QuestLog) and rawequal(maps,C_Map)
                            and rawequal(general,log.GetNextWaypoint) and rawequal(scoped,log.GetNextWaypointForMap)
                            and safe(InCombatLockdown)==false and not travelSuspension() and verifiedOutdoors()
                            and safe(wake.owner)==true and exactDryRetryGoal(wake.goal,job.best)) then return false end
                        local raw=safe(maps.GetBestMapForUnit,"player")
                        if raw~=job.from.map then
                            local parent,_,actual=safe(AT.GetCurrentOrdinaryReadyMainland)
                            if parent~=job.from.map or actual~=raw then return false end
                        end
                        local m,x,y=safe(general,q)
                        local u,v=safe(scoped,q,wake.goal.map)
                        local id,kind=safe(AT.GetWalkingNavigationID)
                        local rawPoint
                        if m==raw and raw~=wake.goal.map then
                            rawPoint=safe(AT.ReadCurrentChildObjectivePoint,q,wake.goal.map,source,m,x,y)
                        end
                        return finite(id) and id==q and clean(kind) and kind==source
                            and (finite(m) and m==wake.goal.map and finite(x) and finite(y)
                                and x==wake.goal.x and y==wake.goal.y and finite(u) and finite(v) and u==x and v==y
                                or exactDryRetryGoal(rawPoint,wake.goal))
                            and valid(job) and safe(wake.owner)==true
                    end
                    if current() then AT.QueueCurrentAutoQuestPaint(path,current,nil,true) end
                end
            elseif ownAutoQuest(job.quest,job.source) and AT.QueueCurrentAutoQuestPaint then
                local owner=AT.char
                local childWitness
                local childRecord=job.best.nativeChildObjective or #latest.points==1 and latest.points[1].nativeChildObjective
                if job.source=="nearby" and childRecord and not job.turnIn then
                    local childRead=AT.ReadCurrentChildObjectivePoint
                    local log,maps=C_QuestLog,C_Map
                    local m,x,y=childRecord.map,childRecord.x,childRecord.y
                    childWitness=function()
                        return not job.usingBackup and #latest.points==1 and #latest.backups==0
                            and exactDryRetryGoal(latest.points[1],job.best)
                            and rawequal(childRead,AT.ReadCurrentChildObjectivePoint)
                            and rawequal(log,C_QuestLog) and rawequal(maps,C_Map)
                            and exactDryRetryGoal(safe(childRead,job.quest,job.best.map,job.source,m,x,y),job.best)
                    end
                end
                local checkPOI
                if first and first.warmPOI then
                    local last=path.waypoints[#path.waypoints]
                    local cell=AT.IsBundledRawStockWaypointCell
                    local n,yards=#path.waypoints,path.yards
                    local points,costs,nav=path.waypoints,path.cumulativeYards,path.navVersion
                    local map,x,y=last.map,last.x,last.y
                    checkPOI=function(geometryOnly)
                        if not (path.roadAware==false and not job.usingBackup and not (path.signedAlternative
                            or path.verifiedDryFeeder or path.measuredFloorOrigin or path.surveyedNarrowOrigin
                            or path.questSurveyPhase or path.caveStaging or path.verifiedTurnInApproach
                            or path.nearbyApproach or path.observedApproach or path.gromgolApproach or path.freewindApproach
                            or path.durotarFloorArc or path.teldrassilFloorArc)
                            and exactDryRetryGoal(job.best,first.point) and map==first.point.map
                            and rawequal(points,path.waypoints) and rawequal(costs,path.cumulativeYards)
                            and #points==n and rawequal(points[n],last) and goodPlace(last)
                            and last.map==map and last.x==x and last.y==y and path.yards==yards and path.navVersion==nav
                            and clean(costs) and type(costs)=="table" and #costs==n and costs[n]==yards
                            and rawequal(cell,AT.IsBundledRawStockWaypointCell)) then return false end
                        local w,v=safe(first.scope.forward,map,safe(CreateVector2D,x,y))
                        local u,k=safe(function()return v:GetXY()end)
                        return finite(w) and w==job.originWorld and finite(u) and finite(k)
                            and safe(cell,first.point,w,u,k)==true
                            and (geometryOnly or safe(first.warmPOI,first.point)==true)
                            and rawequal(cell,AT.IsBundledRawStockWaypointCell)
                    end
                    local poiCurrent=checkPOI(true)
                    if not current() then return end
                    if not poiCurrent then clear();return end
                end
                AT.QueueCurrentAutoQuestPaint(path,function()
                    return owner==AT.char and state==job and job.path==path and ownAutoQuest(job.quest,job.source)
                        and isTurnIn(job.quest)==job.turnIn and not travelSuspension() and (not checkPOI or checkPOI())
                        and (not childWitness or childWitness())
                end,checkPOI and function()
                    if state==job and job.path==path then clear() end
                end or nil)
            elseif cooperative and (job.source=="selected" or job.source=="watched" and job.from.selectedTaxiPaint
                and job.from.selectedTaxiPaint.watched) and not job.road
                and (job.from.selectedTaxiPaint or job.from.scopedSelectedPaint) and AT.QueueCurrentAutoQuestPaint then
                local released=job.from.scopedSelectedPaint
                local taxi=job.from.selectedTaxiPaint or released
                job.from.selectedTaxiPaint,job.from.scopedSelectedPaint=nil,nil
                local last=path.waypoints[#path.waypoints]
                local map=C_Map
                local world,point
                if map and goodPlace(last) and last.map==taxi.goal.map then
                    world,point=safe(map.GetWorldPosFromMapPos,last.map,safe(CreateVector2D,last.x,last.y))
                end
                local x,y=safe(function()return point:GetXY()end)
                if not job.turnIn and not path.roadAware and not path.verifiedDryFeeder and not path.questSurveyPhase
                    and not path.caveStaging and not path.signedAlternative and path.yards>35
                    and exactDryRetryGoal(job.best,taxi.goal) and finite(world) and world==job.originWorld
                    and finite(x) and finite(y) and safe(AT.IsBundledRawStockWaypointCell,taxi.goal,world,x,y)==true then
                    local shape
                    if released then
                        local points,cost,yards=path.waypoints,path.cumulativeYards,path.yards
                        if not (clean(points) and type(points)=="table" and clean(cost) and type(cost)=="table"
                            and #points>=2 and #points<=128 and #points==#cost and cost[#cost]==yards
                            and not (job.usingBackup or path.measuredFloorOrigin or path.surveyedNarrowOrigin
                                or path.nearbyApproach or path.observedApproach or path.verifiedTurnInApproach
                                or path.durotarFloorArc or path.teldrassilFloorArc or path.gromgolApproach or path.freewindApproach)) then return end
                        local trace={}
                        for i,v in ipairs(points) do
                            if not goodPlace(v) or v.map~=taxi.goal.map or not finite(cost[i]) then return end
                            trace[i]={v,v.x,v.y,cost[i]}
                        end
                        shape=function()
                            if not (rawequal(points,path.waypoints) and rawequal(cost,path.cumulativeYards)
                                and #points==#trace and #cost==#trace and path.yards==yards) then return false end
                            for i,v in ipairs(points) do
                                local r=trace[i]
                                if not (rawequal(r[1],v) and goodPlace(v) and v.map==taxi.goal.map
                                    and r[2]==v.x and r[3]==v.y and finite(cost[i]) and r[4]==cost[i]) then return false end
                            end
                            return true
                        end
                    end
                    if not shape or shape() then
                        AT.QueueCurrentAutoQuestPaint(path,function()
                            return state==job and job.path==path and safe(taxi.current)==true and (not shape or shape())
                        end,not released and (taxi.watched or taxi.late) and function()
                            if state==job and job.path==path then clear() end
                        end or nil,released~=nil)
                    end
                end
            elseif job.quest==WAYPOINT_ID and not job.road and job.from.manualTaxiPaint and AT.QueueCurrentAutoQuestPaint then
                local taxi=job.from.manualTaxiPaint
                job.from.manualTaxiPaint=nil
                local last=path.waypoints[#path.waypoints]
                local endpoint=last.map==taxi.goal.map and math.abs(last.x-taxi.goal.x)<=1e-10
                    and math.abs(last.y-taxi.goal.y)<=1e-10
                local recheckTaxiCell
                if (taxi.strict or taxi.changedTaxiChart) and not endpoint and last.map==taxi.goal.map then
                    -- A plain signed walk may end at the clicked cell's
                    -- center. This permits paint, never clearing the pin.
                    local map=C_Map
                    local forward=map and map.GetWorldPosFromMapPos
                    local vector,cell=CreateVector2D,AT.IsBundledRawStockWaypointCell
                    local world,point=safe(forward,last.map,safe(vector,last.x,last.y))
                    local x,y=safe(function()return point:GetXY()end)
                    endpoint=finite(world) and world==job.originWorld and finite(x) and finite(y)
                        and safe(cell,taxi.goal,world,x,y)==true
                    if endpoint and (taxi.changedTaxiChart or taxi.boundTerminal) then
                        local atlas,points,distances=AT.NQTDB,path.waypoints,path.cumulativeYards
                        local l,m,n=last.map,last.x,last.y
                        local count,yards,nav=#points,path.yards,path.navVersion
                        recheckTaxiCell=function()
                            if not (rawequal(C_Map,map) and rawequal(map.GetWorldPosFromMapPos,forward)
                                and rawequal(CreateVector2D,vector) and rawequal(AT.NQTDB,atlas)
                                and rawequal(AT.IsBundledRawStockWaypointCell,cell)
                                and rawequal(path.waypoints,points) and rawequal(path.cumulativeYards,distances)
                                and #points==count and path.yards==yards and path.navVersion==nav
                                and (not taxi.boundTerminal or finite(yards) and clean(distances) and type(distances)=="table"
                                    and #distances==count and distances[count]==yards)
                                and rawequal(points[count],last) and last.map==l and last.x==m and last.y==n
                                and exactDryRetryGoal(job.best,taxi.goal)) then return false end
                            local w,v=safe(forward,l,safe(vector,m,n))
                            local a,b=safe(function()return v:GetXY()end)
                            return finite(w) and w==world and finite(a) and finite(b)
                                and (a-x)^2+(b-y)^2<=1e-10 and safe(cell,taxi.goal,w,a,b)==true
                        end
                    end
                end
                if endpoint and taxi.boundTerminal and not recheckTaxiCell then
                    -- Strict exit wakes bind even an exact endpoint. A later
                    -- callback cannot substitute the path, cost or target.
                    local points,costs=path.waypoints,path.cumulativeYards
                    local count,yards,version=#points,path.yards,path.navVersion
                    local l,m,n=last.map,last.x,last.y
                    recheckTaxiCell=function()
                        return rawequal(path.waypoints,points) and rawequal(path.cumulativeYards,costs)
                            and path.yards==yards and path.navVersion==version and #points==count
                            and rawequal(points[count],last) and last.map==l and last.x==m and last.y==n
                            and finite(yards) and clean(costs) and type(costs)=="table"
                            and #costs==count and costs[count]==yards and exactDryRetryGoal(job.best,taxi.goal)
                    end
                end
                if not path.roadAware and not path.nearbyApproach and not path.observedApproach
                    and not path.gromgolApproach and not path.freewindApproach and not path.durotarFloorArc
                    and not path.teldrassilFloorArc and not path.measuredFloorOrigin and not path.surveyedNarrowOrigin
                    and (not (taxi.crossChart or taxi.strict or recheckTaxiCell) or not (path.verifiedDryFeeder or path.questSurveyPhase
                        or path.signedAlternative or path.verifiedTurnInApproach or path.caveStaging))
                    and exactDryRetryGoal(job.best,taxi.goal) and endpoint then
                    local function discard()
                        if state==job and job.path==path then clear() end
                    end
                    AT.QueueCurrentAutoQuestPaint(path,function()
                        return state==job and job.path==path and safe(taxi.current)==true
                            and (not recheckTaxiCell or safe(recheckTaxiCell)==true and safe(taxi.current)==true)
                    end,recheckTaxiCell and discard or nil)
                end
            elseif cooperative and job.quest==WAYPOINT_ID and job.current71542PinPaint then
                AT.QueueCurrent71542NativePinPaint(job,path,latest)
            elseif cooperative and job.quest==WAYPOINT_ID and job.manualFirstPaint then
                queueManualFirstPaint(job,path,latest)
            end
        end
end
local chooseWalkingPath
local function tryNearbyApproach(job,why)
    if job.from.autoReadyBody or job.from.autoExactExitGoal then return false end
    if job.key=="scrimshank-exterior-71139" or job.nearbyTried or job.road or type(job.api.WalkApproachPath)~="function"
        or (why~="offmesh" and why~="unreachable") then return false end
    job.nearbyTried=true
    local function approach(points,backup)
        local function failed(reason)
            if not backup and #job.backups>0 and (reason=="offmesh" or reason=="unreachable") then
                -- An exact observed/verified pin can itself be just off the
                -- grid. Apply the SAME endpoint guards and 16-yard limit to
                -- that identity, only after the native approach has failed.
                approach(job.backups,true)
            else
                -- If an exact endpoint was on the grid but disconnected,
                -- an empty nearby search must not mislabel it as off-grid.
                local cause=reason=="offmesh" and why=="unreachable" and why or reason or why
                failActiveDestination(job,cause)
            end
            return true
        end
        request(job,job.api.WalkApproachPath,points,function(path,reason)
            job.best=type(path)=="table" and finite(path.targetIndex) and points[path.targetIndex] or nil
            if not job.best then failed(reason);return end
            -- The line stops at the graph cell. Preserve the source marker.
            job.usingBackup=backup
            acceptPath(job,path,reason)
        end,failed)
    end
    approach(job.primaryTargets,false)
    return true
end
local function tryVerifiedBackup(job,why)
    if job.from.autoReadyBody or job.from.autoExactExitGoal then return false end
    if job.usingBackup or #job.backups==0
        or (why~="offmesh" and why~="unreachable" and why~="projection" and why~="hostile_settlement") then return false end
    job.usingBackup=true
    job.targets=job.backups
    job.best,job.cost=nil,nil
    chooseWalkingPath(job)
    return true
end

local function tryTanarisCoastObjective(job,why)
    if job.from.autoExactExitGoal or why~="unreachable" or job.coastTried or job.quest~=8366 or job.turnIn or job.road
        or type(job.api.WalkTanarisCoastObjective)~="function" then return false end
    local _,source=safe(AT.GetWalkingNavigationID)
    if not clean(source) or source=="guide" or source=="waypoint" then return false end
    local goal
    for _,point in ipairs(job.targets) do
        if safe(job.api.IsTanarisCoastObjective,job.from,point)==true then goal=point;break end
    end
    if not goal then return false end
    job.coastTried,job.best=true,goal
    request(job,job.api.WalkTanarisCoastObjective,goal,function(path,reason)
        if not tryNearbyApproach(job,reason) then acceptPath(job,path,reason) end
    end,function(reason) if not tryNearbyApproach(job,reason) then fail(job,reason) end;return true end)
    return true
end

-- The ordinary same-quest target set already refused. Only the one exact
-- runner-up from the same automatic scan gets a bounded solve. Keep the
-- old native selection until a genuine ordinary path and fresh proof exist.
tryAutomaticAlternate=function(job,why)
    if job.from.autoColdGoal or job.from.autoExactExitGoal then return end -- recovery cannot switch quest ownership
    if (why~="unreachable" and why~="offmesh") or job.autoAlternateTried or job.road
        or job.turnIn or job.source~="nearby" or not job.autoAuthority
        or not AT.GetAutomaticQuestRouteAlternative or not AT.CommitAutomaticQuestRouteAlternative
        or not ownAutoQuest(job.quest,job.source) or not verifiedOutdoors()
        or not AT.GetAutomaticDryAlternativeWitness or not C_Timer or not C_Timer.After then return false end
    job.autoAlternateTried=true
    local function pose()
        local z,w,x,y=currentFloorSample()
        if finite(z) and finite(w) and finite(x) and finite(y) and (w==0 or w==1)
            and z==job.originZ and w==job.originWorld
            and (x-job.originWorldX)^2+(y-job.originWorldY)^2<=.02^2 then return x,y,z,w end
    end
    local px,py,pz,world=pose()
    if not px then return false end
    local choice=safe(AT.GetAutomaticQuestRouteAlternative,job.quest,job.from,job.autoAuthority)
    if not clean(choice) or type(choice)~="table" or not goodPlace(choice.alternatePoint) then return false end
    local goal=choice.alternatePoint
    local sameGround=safe(AT.GetAutomaticDryAlternativeWitness,job.from,job.autoAuthority,goal,world,px,py,pz)
    if type(sameGround)~="function" then return false end
    request(job,job.api.WalkPath,goal,function(path,reason)
        local x,y,z,w=pose()
        if not x or reason or type(path)~="table" or type(path.waypoints)~="table" or #path.waypoints<2
            or path.navVersion~=job.nav or not finite(path.yards) or path.yards<=0
            or path.questSurveyPhase or path.nearbyApproach or path.observedApproach or path.roadAware then
            fail(job,why);return
        end
        for _,p in ipairs(path.waypoints) do if not goodPlace(p) or p.map~=goal.map then fail(job,why);return end end
        -- No proxy terminal or manual-only provider leg authorizes changing
        -- focus. This is the originally requested objective's ordinary floor.
        local last=path.waypoints[#path.waypoints]
        local dx,dy=(last.x-goal.x)*job.width,(last.y-goal.y)*job.height
        if dx*dx+dy*dy>8^2 then fail(job,why);return end
        -- The provider can finish during the renderer's old-ID paint.
        -- Commit on the next UI pulse before either map republishes.
        local stopped=false
        job.lastWork=time()
        job.cancel=function()stopped=true end
        C_Timer.After(0,function()
            if stopped or state~=job then return end
            job.cancel=nil
            if not valid(job) then clear();return end
            local X,Y,Z,W=pose()
            if not X then fail(job,why);return end
            local id=safe(AT.CommitAutomaticQuestRouteAlternative,choice,job.from,X,Y,Z,W,sameGround)
            if not finite(id) or id~=choice.alternate then fail(job,why);return end
            if state~=job or not active(id) then return end
            local cache=currentTargets(id,job.from.map,true)
            if not cache.autoAuthority or not sameExactSurvey(cache.autoAuthority,goal) or cache.stale then clear();return end
            routeJobID=routeJobID+1
            job.routeJobID=routeJobID
            job.quest,job.key,job.best,job.autoAuthority=id,cache.key,cache.autoAuthority,cache.autoAuthority
            job.targets,job.primaryTargets,job.backups=cache.points,cache.points,cache.backups
            job.usingBackup,job.nearbyTried=nil,nil
            acceptPath(job,path)
            if state==job and job.path==path then job.autoHandoff=true end
        end)
    end,function()fail(job,why);return true end)
    return true
end

local function failDestination(job,why)
    if not tryVerifiedBackup(job,why) and not tryTanarisCoastObjective(job,why) and not tryNearbyApproach(job,why) then failActiveDestination(job,why) end
    return true -- request() must not apply its default failure a second time.
end

local function requestPath(job)
    if not job.best then failDestination(job,"unreachable"); return end
    local method=job.quest==WAYPOINT_ID and not job.road and job.api.WalkPinnedPath or job.api.WalkPath
    local surveyed=job.surveyedChartRaw
    if surveyed and exactDryRetryGoal(surveyed,job.best)
        and AT.IsBundledSurveyedPinProjectionMethod and AT.IsBundledSurveyedPinProjectionMethod(method) then
        local original,chart=C_Map,job.nativeRawChart
        local place,native=method,job.nativeOwner
        local px,py,pz,pw=job.originWorldX,job.originWorldY,job.originZ,job.originWorld
        local db,character,epoch=AT.db,AT.char,nativePinPlacementRevision
        local forward,inverse=original.GetWorldPosFromMapPos,original.GetMapPosFromWorldPos
        local function current(owner,x,y,z,world)
            if C_Map~=original or AT.db~=db or AT.char~=character
                or db.enabled==false or db.showQuestRoute==false
                or original.GetWorldPosFromMapPos~=forward or original.GetMapPosFromWorldPos~=inverse
                or nativePinPlacementRevision~=epoch or not rawequal(nativeRoutingOwner,native) then return false end
            if not owner then
                if type(x)=="function" then surveyed.projectionReady=x end
                return true
            end
            return rawequal(owner.nativeOwner,native) and not owner.openOwner and not owner.nativeProjection
                and owner.nativeRawChart==chart and exactDryRetryGoal(owner.directManualRaw,surveyed)
                and finite(x) and finite(y) and finite(z) and world==pw
                and math.abs(z-pz)<=.10
                and (x-px)^2+(y-py)^2<=.20^2
        end
        method=function(owner,from,target,done,onWork)
            return place(owner,from,target,done,onWork,nil,current)
        end
    end
    local raw=job.directRestartRaw
    if raw and method==job.api.WalkPinnedPath and exactDryRetryGoal(raw,job.best) then
        local original=method
        method=function(owner,from,target,done,onWork)
            local direct=job.directRestartEpoch==nativePinPlacementRevision
                and rawequal(job.nativeOwner,nativeRoutingOwner) and raw or nil
            return original(owner,from,target,done,onWork,direct)
        end
    end
    request(job,method,job.best,function(path,why,projectionReady,cooperative)
        if why=="projection" and not job.road and not job.usingBackup and not job.turnIn
            and job.source=="nearby" and exactDryRetryGoal(job.best,job.autoAuthority)
            and type(projectionReady)=="function" then job.autoProjectionReceipt=projectionReady end
        if job.autoProjectionRetry and why then fail(job,why);return end
        if job.from.selectedReadyPaint and why then clear();return end
        if not tryVerifiedBackup(job,why) and not tryTanarisCoastObjective(job,why) and not tryNearbyApproach(job,why) then
            acceptPath(job,path,why,projectionReady,cooperative)
        end
    end,function(why)
        if job.from.selectedReadyPaint then clear();return true end
        if job.autoProjectionRetry then fail(job,why);return true end
        return failDestination(job,why)
    end)
end

local function estimateNext(job, first)
    if first > #job.targets then requestPath(job); return end
    local batch, final = {}, first-1
    local targetMap=job.targets[first].map
    for i=first,math.min(first+BATCH_SIZE-1,#job.targets) do
        if job.targets[i].map~=targetMap then break end
        final=i
        batch[#batch+1]=job.targets[i]
    end
    local function skipCrossMap(why)
        if targetMap ~= job.from.map and (why=="invalid" or why=="outside" or why=="nodata" or why=="offmesh") then
            estimateNext(job,final+1)
            return true
        end
    end
    request(job, job.api.EstimateWalks, batch, function(costs, why)
        if why or type(costs) ~= "table" then
            if not skipCrossMap(why) then failDestination(job,why) end
            return
        end
        for i, target in ipairs(batch) do
            local yards = costs[i]
            if yards ~= false and (not finite(yards) or yards < 0) then fail(job, "invalid"); return end
            if finite(yards) and (not job.cost or yards < job.cost) then
                job.best, job.cost = target, yards
            end
        end
        estimateNext(job, final + 1)
    end, function(why) return skipCrossMap(why) or failDestination(job,why) end)
end

chooseWalkingPath = function(job)
    if job.from.selectedReadyPaint and not (#job.targets==1 and not job.road and job.api.exactSingleGoal==true) then
        clear()
        return
    end
    if #job.targets==1 and not job.road and job.api.exactSingleGoal==true then
        -- The standalone graph's single-target search is identical to a
        -- singleton multi-goal query. Do not estimate the same censored
        -- search a second time after exhausting its search budget.
        job.best=job.targets[1]
        requestPath(job)
        return
    end
    if type(job.api.WalkBestPath)~="function" then estimateNext(job,1); return end
    local function budget(why)
        if why~="budget" then return false end
        estimateNext(job,1)
        return true
    end
    request(job,job.api.WalkBestPath,job.targets,function(path,why,_,cooperative)
        if budget(why) or tryVerifiedBackup(job,why) or tryTanarisCoastObjective(job,why) or tryNearbyApproach(job,why) then return end
        if type(path)=="table" and finite(path.targetIndex) then job.best=job.targets[path.targetIndex] end
        if not job.best then failActiveDestination(job,why);return end
        acceptPath(job,path,why,nil,(job.from.selectedTaxiPaint or job.from.scopedSelectedPaint) and cooperative)
    end,function(why) return budget(why) or tryVerifiedBackup(job,why) or tryTanarisCoastObjective(job,why) or tryNearbyApproach(job,why) or tryAutomaticAlternate(job,why) end)
end

local function positivelyCompletedNativeTarget(quest,point)
    if not goodPlace(point) then return false end
    local completed=safe(AT.IsCompletedNativeQuestObjectivePoint,quest,point.map,point.x,point.y)
    if not clean(completed) or completed~=true then return false end
    local active,source=safe(AT.GetWalkingNavigationID)
    return finite(active) and active==quest and clean(source) and source~="guide" and source~="waypoint"
end

local function superseded(quest,turnIn,point)
    if not goodPlace(point) then return false end
    if not turnIn then return positivelyCompletedNativeTarget(quest,point) end
    local changed=safe(AT.HasReplacedNativeQuestTurnInPoint,quest,point.map,point.x,point.y,true)
    return clean(changed) and changed==true
end
currentTargets = function(quest, map, force, warm, priorDunemaul)
    if quest==WAYPOINT_ID then
        -- Read on every waypoint job validation so replacement/clear never
        -- publishes geometry for the previous pin or reuses quest POIs.
        local p,openOwner,rawChart,gapTarget,rawPin=AT.GetSelectedUserWaypoint()
        local direct=exactDryRetryGoal(p,rawPin) and rawPin or nil
        local projection=rawPin and lastRoutingPin
        -- A warm path may only carry the same exact physical placement.
        -- The separately verified OpenMap branch never promotes a read
        -- gap, a non-owned pin, or a projected stock substitute.
        local ownProjection=projection and (projection.source=="native" and projection.nativeOwner==nativeRoutingOwner
            or projection.source=="openmap" and openOwner and rawequal(openOwner,openMapWalkOwner)
                and rawequal(projection.openOwner,openMapOwner) and rawequal(projection.openReader,openMapReader)
                and rawequal(projection.openAPI,openMapAPISeen) and rawequal(projection.openAddon,openMapAddonSeen)
                and rawequal(projection.openResolver,openMapResolverSeen))
        if not (ownProjection and projection.map==rawPin.map and projection.x==rawPin.x and projection.y==rawPin.y
            and p and p.map==projection.child.map and p.x==projection.child.x and p.y==projection.child.y) then
            rawPin,projection=nil,nil
        end
        local metadataGap
        if p and IsInInstance then
            local ok,inInstance=pcall(IsInInstance)
            if not ok or not clean(inInstance) or inInstance==true then p=nil end
        end
        if p and gapTarget then
            metadataGap={key="W:"..gapTarget.map..":"..gapTarget.x..":"..gapTarget.y,
                nativeOwner=nativeRoutingOwner,openOwner=openOwner,nativeRawChart=rawChart}
            p=nil
        end
        if p and C_Map.GetMapInfo then
            local ok,info=pcall(C_Map.GetMapInfo,p.map)
            -- A map provider can briefly return a non-record or a table with
            -- an unavailable property during chart swaps. Do not run arbitrary
            -- field access and leave the previous line stranded on either map.
            local kind=ok and clean(info) and type(info)=="table" and rawget(info,"mapType")
            local types=Enum and Enum.UIMapType
            if not finite(kind) or kind%1~=0 or kind<0 or kind>(types and types.Orphan or 6) then
                -- An identified destination is not a routeable chart until
                -- its metadata reports a valid UI map type. Retain only same-pin work,
                -- privately and without extending the last good read.
                metadataGap={key="W:"..p.map..":"..p.x..":"..p.y,
                    nativeOwner=nativeRoutingOwner,openOwner=openOwner,nativeRawChart=rawChart}
                p=nil
            elseif kind==(types and types.Dungeon or 4) or kind==(types and types.Micro or 5)
                or kind==(types and types.Orphan or 6) then p=nil end
        end
        local key=p and ("W:"..p.map..":"..p.x..":"..p.y) or "W:"
        if p and nativeRoutingOwner then nativeRoutingOwner.lastResolvedAt=safe(GetTime) end
        if p and openOwner then openOwner.lastResolvedAt=safe(GetTime) end
        return {quest=quest,map=map,turnIn=false,points=p and {p} or {},backups={},key=key,
            nativeOwner=p and nativeRoutingOwner or nil,openOwner=p and openOwner or nil,nativeRawChart=p and rawChart or nil,
            metadataGap=metadataGap,rawPin=p and rawPin or nil,nativeProjection=p and projection or nil,
            directManualRaw=p and direct or nil}
    end
    local staging=AT.GetScrimshankStagingTarget and AT.GetScrimshankStagingTarget(quest,map)
    if staging then
        return {quest=quest,map=map,at=time(),turnIn=false,points={staging},backups={},key="scrimshank-exterior-71139"}
    end
    local turnIn=isTurnIn(quest)
    local _,source=safe(AT.GetWalkingNavigationID)
    -- The same quest ID (even at identical coordinates) can change stage
    -- while a path is being calculated. Never show the old objective route.
    if not force and candidateCache and not candidateCache.liveUnit and candidateCache.source==source and candidateCache.turnIn==turnIn and candidateCache.quest == quest and candidateCache.map == map
        and time() < candidateCache.at + SAMPLE_SECONDS then return candidateCache end
    local ok,id,points,backup,authority,split,firstReady,retiredDunemaul
    if priorDunemaul then
        ok,id,points,backup,authority,split,firstReady,retiredDunemaul=pcall(AT.GetFocusedQuestRouteTargets,map,priorDunemaul)
    else
        ok,id,points,backup,authority,split,firstReady=pcall(AT.GetFocusedQuestRouteTargets,map)
    end
    if not ok or id~=quest or type(points)~="table" then points,backup,authority,firstReady,retiredDunemaul={},nil,nil,nil,nil end
    local list,signature,backups={},{turnIn and "turn-in" or "objective"},{}
    for _, point in ipairs(points) do
        if goodPlace(point) then
            list[#list+1] = point
            signature[#signature+1] = point.map .. ":" .. point.x .. ":" .. point.y
        end
    end
    for _,point in ipairs(type(backup)=="table" and backup or {}) do
        if goodPlace(point) then
            backups[#backups+1]=point
            signature[#signature+1]="B:"..point.map..":"..point.x..":"..point.y..(point.keepTurnInMarker and ":stand" or "")
        end
    end
    if warm and (candidateCache~=warm.cache or #list~=1 or list[1]~=authority
        or not exactDryRetryGoal(authority,warm.point) or warm.revalidate and not warm.revalidate()
        or candidateCache~=warm.cache) then return end
    local now=time()
    local mutedDunemaul
    if priorDunemaul and rawequal(retiredDunemaul,priorDunemaul) and #list==0 and #backups==0
        and lastGoodTargets and lastGoodTargets.quest==quest and lastGoodTargets.map==map
        and #lastGoodTargets.points==1
        and exactDryRetryGoal(lastGoodTargets.points[1],priorDunemaul) then
        local a,b=lastGoodTargets.points[1].dunemaulSelected,priorDunemaul.dunemaulSelected
        if a and b and rawequal(a.char,b.char) and rawequal(a.db,b.db) and a.epoch==b.epoch
            and rawequal(a.scoped,b.scoped) and rawequal(a.general,b.general) and rawequal(a.stockRead,b.stockRead) then
            mutedDunemaul=priorDunemaul
        end
    end
    if split==true and #list==0 and lastGoodTargets and lastGoodTargets.quest==quest and lastGoodTargets.map==map then
        lastGoodTargets=nil -- a formerly admitted split is no longer authenticated
    end
    if #list==0 and lastGoodTargets and not lastGoodTargets.liveUnit and lastGoodTargets.quest==quest and lastGoodTargets.map==map and lastGoodTargets.source==source and lastGoodTargets.turnIn==turnIn
        and now-lastGoodTargets.at < 2 then
        if not turnIn then
            for _,p in ipairs(lastGoodTargets.points) do
                if positivelyCompletedNativeTarget(quest,p) then lastGoodTargets=nil;break end
            end
        end
        if lastGoodTargets then
            candidateCache={quest=quest,source=source,map=map,at=now,turnIn=turnIn,points=lastGoodTargets.points,backups=lastGoodTargets.backups,key=lastGoodTargets.key,stale=true,mutedDunemaul=mutedDunemaul}
            return candidateCache
        end
    end
    candidateCache = {quest=quest, source=source, map=map, at=now, turnIn=turnIn, points=list, backups=backups, key=table.concat(signature, "|"),
        autoAuthority=not turnIn and #list==1 and list[1]==authority and authority or nil,
        firstNativeReady=turnIn and #list==1 and firstReady or nil,mutedDunemaul=mutedDunemaul}
    if candidateCache.autoAuthority then
        candidateCache.warmNative={generation=warmNativeGeneration,owner=AT.char,settings=AT.db,
            maps=C_Map,stock=C_SuperTrack,log=C_QuestLog,side=safe(UnitFactionGroup,"player")}
    end
    candidateCache.liveUnit=#list==1 and (list[1].liveFinisher==true or list[1].liveObjective==true)
    if #list>0 then lastGoodTargets=candidateCache
    elseif not turnIn then candidateCache.coldNative={owner=AT.char,maps=C_Map,stock=C_SuperTrack} end
    if switchedNativeGap then noteSwitchedFallback(candidateCache) end
    return candidateCache,ok and id==quest and #list>0 and #backups>0
end

local function carryCenterline(quest,from,width,height)
    local saved=lastPublished
    if not saved or saved.quest~=quest or saved.map~=from.map
        or not AT.CanCarryBundledCenterline or not AT.CanCarryBundledCenterline(from) then return end
    local c=currentTargets(quest,from.map)
    if c.stale or c.key~=saved.key or (quest==WAYPOINT_ID and not sameWaypointOwner(saved,c)) then return end
    local points=saved.path.waypoints
    local function nearby(first,last)
        for i=first,last do
            local a,b=points[i],points[i+1]
            if a.map==from.map and b.map==from.map then
                local px,py=(from.x-a.x)*width,(from.y-a.y)*height
                local vx,vy=(b.x-a.x)*width,(b.y-a.y)*height
                local length=vx*vx+vy*vy
                if length>0 then
                    local t=math.max(0,math.min(1,(px*vx+py*vy)/length))
                    if (px-t*vx)^2+(py-t*vy)^2<=3.5^2 then
                        saved.centerlineIndex=i
                        return saved.path,saved.target,"routed"
                    end
                end
            end
        end
    end
    if saved.centerlineIndex then
        return nearby(math.max(1,saved.centerlineIndex-8),math.min(#points-1,saved.centerlineIndex+20))
    end
    return nearby(1,math.min(#points-1,1600))
end

local function canCarryRouteBoundary(from,now)
    local recent=lastRouteProgress
    if not recent or recent.path~=lastPublished.path or recent.from.map~=lastPublished.map
        or now<recent.at or now-recent.at>1.2 or not finite(recent.segment) then return false end
    local function world(p)
        if not CreateVector2D or not C_Map or not C_Map.GetWorldPosFromMapPos then return end
        local ok,w,x,y=pcall(function()
            local w,v=C_Map.GetWorldPosFromMapPos(p.map,CreateVector2D(p.x,p.y))
            if not clean(v) or not v then return end
            local x,y=v:GetXY()
            return w,x,y
        end)
        if ok and finite(w) and finite(x) and finite(y) then return w,x,y end
    end
    local w,x,y=world(from)
    local old,px,py=world(recent.from)
    if not w or w~=old or (x-px)^2+(y-py)^2>18^2 then return false end
    local points=lastPublished.path.waypoints
    for i=recent.segment,math.min(#points-1,recent.segment+7) do
        local a,ax,ay=world(points[i])
        local b,bx,by=world(points[i+1])
        if a==w and b==w then
            local dx,dy=bx-ax,by-ay
            local squared=dx*dx+dy*dy
            if squared>0 then
                local t=math.max(0,math.min(1,((x-ax)*dx+(y-ay)*dy)/squared))
                if (x-ax-t*dx)^2+(y-ay-t*dy)^2<=8^2 then return true end
            end
        end
    end
    return false
end

-- Exact 71619 strict-graph seam recovery. The old short age gate is
-- intentionally left alone. A slow native chart refresh may retain the
-- immutable walk only after independently re-proving both physical
-- poses, unchanged target/owner, current exact reciprocal source cells,
-- and bounded movement along the SAME original signed path.
function AT.CanCarryCurrentStrictSeam(saved,from,cache,now,api,nav)
    local r,maps=lastRouteProgress,C_Map
    local t=r and r.currentStrict
    local path=saved and saved.path
    if not (t and t.saved==saved and path and r.path==path and path.current71542Graph==true and path.roadAware==false
        and saved.map==r.from.map and from.map~=r.from.map and finite(now) and finite(r.at)
        and now-r.at>1.2 and now-r.at<=3 and finite(r.segment) and r.segment>=1 and r.segment%1==0
        and saved.api==api and saved.nav==nav and not cache.stale and not cache.turnIn and not saved.turnIn
        and #cache.points==1 and exactDryRetryGoal(cache.points[1],saved.target)
        and rawequal(t.points,path.waypoints) and rawequal(t.costs,path.cumulativeYards) and t.yards==path.yards
        and #t.points==#t.costs and finite(t.yards) and t.yards>0 and maps and t.world~=2991) then return false end
    local root=t.world==0 and 1415 or 1414
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local function off(f,...)
        local v=safe(f,...);return clean(v) and v==false
    end
    local function current()
        local v,b=safe(GetBuildInfo)
        local id,source=safe(t.navRead)
        local guid=safe(t.guidRead,"player")
        return rawequal(lastPublished,saved) and state and state.path==path and rawequal(AT.char,t.char)
            and rawequal(AT.db,t.db) and t.db and t.db.enabled~=false and t.db.showQuestRoute~=false
            and rawequal(maps,C_Map) and rawequal(maps,t.maps) and rawequal(C_QuestLog,t.log) and rawequal(C_SuperTrack,t.stock)
            and rawequal(t.best,maps.GetBestMapForUnit) and rawequal(t.pose,maps.GetPlayerMapPosition)
            and rawequal(t.forward,maps.GetWorldPosFromMapPos) and rawequal(t.inverse,maps.GetMapPosFromWorldPos)
            and rawequal(t.info,maps.GetMapInfo) and rawequal(t.city,maps.IsCityMap) and rawequal(t.vector,CreateVector2D)
            and rawequal(t.body,UnitPosition) and rawequal(t.guidRead,UnitGUID) and clean(guid) and guid==t.guid
            and rawequal(t.buildRead,GetBuildInfo) and clean(v) and clean(b) and v=="1.60.1" and (b==71619 or b=="71619")
            and rawequal(t.navRead,AT.GetWalkingNavigationID) and finite(id) and id==saved.quest and clean(source) and source==saved.source
            and rawequal(t.reader,AT.GetCaveWorldReaders) and rawequal(t.atlas,AT.NQTDB)
            and rawequal(t.terrain,t.atlas and t.atlas.Current71542Worlds and t.atlas.Current71542Worlds[t.world])
            and rawequal(t.remoteRead,AT.ReadRemoteDryChart) and rawequal(t.has,maps.HasUserWaypoint)
            and rawequal(t.get,maps.GetUserWaypoint) and rawequal(t.rawRead,AT.GetNativeUserWaypoint)
            and rawequal(t.priority,AT.HasPriorityWaypoint) and rawequal(t.town,AT.IsActiveTownServiceWaypoint)
            and rawequal(t.guide,AT.IsLevelGuideNativeWaypoint) and rawequal(t.ready,AT.IsQuestTurnInNavigation)
            and rawequal(t.done,AT.IsCompletedNativeQuestObjectivePoint)
            and (not t.log or rawequal(t.held,t.log.IsOnQuest) and rawequal(t.goal,t.log.GetNextWaypoint)
                and rawequal(t.scoped,t.log.GetNextWaypointForMap)) and walkingFaction(api)==saved.faction
            and (saved.faction==1 or saved.faction==2) and nativePinPlacementRevision==t.epoch
            and safe(t.best,"player")==from.map and verifiedOutdoors() and off(IsSwimming) and off(IsFlying)
            and off(IsFalling) and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
    end
    local function typed(m)
        local info=safe(t.info,m)
        return clean(info) and type(info)=="table" and rawget(info,"mapID")==m and rawget(info,"mapType")==zone
            and rawget(info,"parentMapID")==root and off(t.city,m)
    end
    local function owner()
        local goal=cache.points[1]
        if saved.quest==WAYPOINT_ID then
            local raw=safe(AT.GetNativeUserWaypoint)
            return saved.source=="waypoint" and saved.nativeOwner and not saved.openOwner
                and sameWaypointOwner(saved,cache) and rawequal(saved.nativeOwner,nativeRoutingOwner)
                and saved.nativeRawChart==goal.map and not cache.nativeProjection and not saved.nativeProjection
                and exactDryRetryGoal(raw,goal) and safe(maps.HasUserWaypoint)==true
                and off(AT.IsActiveTownServiceWaypoint,goal) and (not AT.IsLevelGuideNativeWaypoint or off(AT.IsLevelGuideNativeWaypoint,goal))
        end
        if not (saved.quest>0 and (saved.source=="selected" or saved.source=="watched" or saved.source=="hud"
            or saved.source=="order" or saved.source=="nearby") and saved.target.destinationEvidence=="native-objective"
            and goal.destinationEvidence=="native-objective" and off(AT.HasPriorityWaypoint)
            and safe(t.log.IsOnQuest,saved.quest)==true and off(AT.IsQuestTurnInNavigation,saved.quest)) then return false end
        local m,x,y=safe(t.log.GetNextWaypoint,saved.quest)
        local a,b=safe(t.log.GetNextWaypointForMap,saved.quest,goal.map)
        return finite(m) and m==goal.map and finite(x) and x==goal.x and finite(y) and y==goal.y
            and finite(a) and a==x and finite(b) and b==y and off(AT.IsCompletedNativeQuestObjectivePoint,saved.quest,m,x,y)
    end
    if not current() or not typed(r.from.map) or not typed(from.map) or not owner() then return false end
    local function physical(p)
        if not goodPlace(p) then return end
        local w,v=safe(t.forward,p.map,safe(t.vector,p.x,p.y))
        local x,y;if clean(v) and v then x,y=safe(function()return v:GetXY()end) end
        if finite(w) and w==t.world and finite(x) and finite(y) then return x,y end
    end
    local function reciprocal(p,x,y)
        local m,v=safe(t.inverse,t.world,safe(t.vector,x,y),p.map)
        local u,vv;if clean(v) and v then u,vv=safe(function()return v:GetXY()end) end
        return finite(m) and m==p.map and finite(u) and finite(vv) and math.abs(u-p.x)<=.000001 and math.abs(vv-p.y)<=.000001
    end
    local X,Y=physical(from);local ox,oy=physical(r.from)
    local x,y,z,w=safe(t.body,"player")
    local p=safe(t.pose,from.map,"player")
    local u,v;if clean(p) and p then u,v=safe(function()return p:GetXY()end) end
    if not (X and ox and finite(x) and finite(y) and finite(z) and z~=0 and w==t.world
        and (x-X)^2+(y-Y)^2<=1 and (ox-t.x)^2+(oy-t.y)^2<=1 and finite(u) and finite(v)
        and u==from.x and v==from.y and reciprocal(from,X,Y) and reciprocal(r.from,ox,oy)) then return false end
    local D=t.atlas and t.atlas.Current71542Worlds and t.atlas.Current71542Worlds[t.world]
    if not (D and D.navigationBuild==71542 and D.cells==67) then return false end
    local read,policy=safe(t.reader,t.world)
    if type(read)~="function" or type(policy)~="function" then return false end
    local step=(1600/3)/D.cells
    local function cell(x,y)
        return math.floor(x/step-D.tx*D.cells),math.floor(y/step-D.ty*D.cells)
    end
    local function center(i,j)return (D.tx+(i+.5)/D.cells)*(1600/3),(D.ty+(j+.5)/D.cells)*(1600/3)end
    local function ordinary(i,j)
        local mask,h=safe(read,i,j)
        if finite(mask) and mask>0 and finite(h) then return mask,h end
    end
    local oldI,oldJ=cell(t.x,t.y);local newI,newJ=cell(x,y)
    local oldMask,oldH=ordinary(oldI,oldJ);local newMask,newH=ordinary(newI,newJ)
    if not oldMask or not newMask or math.abs(t.z-oldH)>4 or math.abs(z-newH)>4 then return false end
    local maxTravel=math.min(48,(now-r.at)*16+8)
    if (x-t.x)^2+(y-t.y)^2>maxTravel^2 then return false end
    local localPoints={}
    local function vertex(i)
        local q=localPoints[i]
        if q then return q end
        local a,b=physical(t.points[i]);if not a then return end
        local I,J=cell(a,b);local cx,cy=center(I,J)
        if (a-cx)^2+(b-cy)^2>1 then return end
        local m,h=ordinary(I,J)
        if not m then return end
        q={x=cx,y=cy,i=I,j=J,mask=m,z=h};localPoints[i]=q;return q
    end
    local function fit(px,py)
        local best,arc,edge
        for k=math.max(1,r.segment-3),math.min(#t.points-1,r.segment+8) do
            local a,b=vertex(k),vertex(k+1)
            if not a or not b then return end
            local dx,dy=b.x-a.x,b.y-a.y;local len=dx*dx+dy*dy
            local A,B=t.costs[k],t.costs[k+1]
            if len<=0 or not finite(A) or not finite(B) or B<=A or math.abs(math.sqrt(len)-(B-A))>.25 then return end
            local f=math.max(0,math.min(1,((px-a.x)*dx+(py-a.y)*dy)/len))
            local d=(px-a.x-dx*f)^2+(py-a.y-dy*f)^2
            if d<=3.5^2 then
                local at=A+(B-A)*f
                if arc and math.abs(at-arc)>1 then return end -- ambiguous parallel path
                if not best or d<best then best,arc,edge=d,at,k end
            end
        end
        return arc,edge
    end
    local before,first=fit(t.x,t.y);local after,last=fit(x,y)
    if not before or not after or math.abs(after-before)>maxTravel then return false end
    local dx,dy={1,-1,0,0,1,1,-1,-1},{0,0,1,-1,1,-1,1,-1}
    local opposite={2,1,4,3,8,7,6,5}
    local function bit(mask,d)return math.floor(mask/2^(d-1))%2==1 end
    local oldOn,newOn,work=false,false,0
    local function seen(i,j)
        if i==oldI and j==oldJ then oldOn=true end
        if i==newI and j==newJ then newOn=true end
    end
    for k=math.min(first,last),math.max(first,last) do
        local a,b=vertex(k),vertex(k+1)
        local I,J=b.i-a.i,b.j-a.j;local n=math.max(math.abs(I),math.abs(J))
        if n<1 or n>48 or I~=0 and J~=0 and math.abs(I)~=math.abs(J) then return false end
        local sx,sy=I/n,J/n;local dir
        for d=1,8 do if dx[d]==sx and dy[d]==sy then dir=d;break end end
        if not dir then return false end
        local i,j=a.i,a.j;local m,h=a.mask,a.z;seen(i,j)
        for _=1,n do
            work=work+1;if work>128 then return false end
            local ni,nj=i+sx,j+sy;local nm,nh=ordinary(ni,nj)
            if not nm or not bit(m,dir) or not bit(nm,opposite[dir]) then return false end
            local ax,ay=center(i,j);local bx,by=center(ni,nj)
            if safe(policy,ax,ay,bx,by)~=true then return false end
            i,j,m,h=ni,nj,nm,nh;seen(i,j)
        end
    end
    if not oldOn or not newOn then return false end
    if saved.remoteChart and not AT.ReadRemoteDryChart(saved.target,saved.remoteChart.world,saved.remoteChart) then return false end
    return current() and owner() and rawequal(t.points,path.waypoints) and rawequal(t.costs,path.cumulativeYards)
        and path.yards==t.yards or false
end

-- A single slow chart refresh can age out the ordinary boundary hold even
-- when the player physically follows the next already signed walk edge.
-- Keep the general timeout. Prove the exact manual owner, charts, body and
-- reciprocal dry crossing independently before reusing a solved tail.
local function canCarryProvenWaypointSeam(saved,from,cache,now)
    local r,maps=lastRouteProgress,C_Map
    if not maps or not r or r.path~=saved.path or r.from.map~=saved.map or r.from.map==from.map
        or not finite(r.floorZ) or not finite(r.floorWorld) or not finite(now) or not finite(r.at)
        or now-r.at<=1.2 or now-r.at>2.25 or not finite(r.segment) or r.segment%1~=0 or r.segment<1
        or saved.quest~=WAYPOINT_ID or saved.road
        or #cache.points~=1 or saved.key~=cache.key or not sameWaypointOwner(saved,cache)
        or not sameExactSurvey(saved.target,cache.points[1])
        or saved.path.measuredFloorOrigin or saved.path.surveyedNarrowOrigin or saved.path.freewindApproach
        or saved.path.gromgolApproach or saved.path.durotarFloorArc or saved.path.teldrassilFloorArc
        or saved.path.signedAlternative or saved.path.nearbyApproach then return false end
    local open,openRead=saved.openOwner,AT.GetManualTaxiWalkingPin
    local aliasEnd
    local overview,scope,stockOverview
    if open then
        -- A direct placement still uses the original proof. An exact
        -- continent placement needs its own fresh positive native child
        -- and full route endpoint evidence below; no cached blank.
        local raw=cache.directManualRaw
        if not raw then
            overview,scope=overviewOpenSeamReceipt(saved)
            raw=overview
            local c=cache.nativeProjection
            if not overview or not exactDryRetryGoal(cache.rawPin,overview) or not c or c.source~="openmap"
                or not exactDryRetryGoal(c.child,saved.target) or not rawequal(c.maps,scope.maps)
                or not rawequal(c.openOwner,scope.openOwner) or not rawequal(c.openReader,scope.openReader)
                or not rawequal(c.openAPI,scope.openAPI) or not rawequal(c.openAddon,scope.openAddon)
                or not rawequal(c.openResolver,scope.openResolver) then return false end
        end
        if saved.nativeOwner or saved.nativeRawChart~=nil or nativeRoutingOwner
            or saved.road~=false or saved.path.roadAware~=false or saved.path.observedApproach
            or saved.path.verifiedTurnInApproach or not finite(r.openEpoch) or r.openEpoch~=nativePinPlacementRevision
            or not rawequal(r.openOwner,open) or not exactDryRetryGoal(open,raw)
            or (not overview and not exactDryRetryGoal(raw,saved.target)) or saved.target.map~=from.map
            or not clean(openRead) or type(openRead)~="function" then return false end
        local terminal=saved.path.waypoints[#saved.path.waypoints]
        local goal=overview and saved.target or raw
        if not sameExactSurvey(goal,terminal) then
            if overview or not goodPlace(terminal) or terminal.map==raw.map then return false end
            aliasEnd=terminal
        end
    elseif not saved.nativeOwner then return false
    elseif saved.nativeRawChart~=from.map then
        stockOverview=r.stockOverview
        local raw,goal=cache.rawPin,cache.points[1]
        local old,current=saved.nativeProjection,cache.nativeProjection
        local terminal=saved.path.waypoints[#saved.path.waypoints]
        if not (stockOverview and rawequal(stockOverview,saved.stockOverview)
            and saved.road==false and saved.path.roadAware==false and not saved.path.observedApproach
            and not saved.path.verifiedTurnInApproach and not saved.path.questSurveyPhase
            and (not saved.path.verifiedDryFeeder or clean(stockOverview.feeder)
                and type(stockOverview.feeder)=="function" and rawequal(stockOverview.feederReader,AT.GetVerifiedStockDryFeederSeamProof)
                and rawequal(stockOverview.feeder,safe(stockOverview.feederReader,saved.path)))
            and stockOverview.epoch==nativePinPlacementRevision and saved.nativeRawChart==stockOverview.root
            and exactDryRetryGoal(saved.rawPin,stockOverview.raw) and exactDryRetryGoal(raw,stockOverview.raw)
            and exactDryRetryGoal(goal,stockOverview.goal) and exactDryRetryGoal(goal,terminal) and goal.map==from.map
            and old and current and old.source=="native" and current.source=="native"
            and rawequal(old.nativeOwner,stockOverview.owner) and rawequal(current.nativeOwner,stockOverview.owner)
            and exactDryRetryGoal(old,raw) and exactDryRetryGoal(current,raw)
            and exactDryRetryGoal(old.child,goal) and exactDryRetryGoal(current.child,goal)
            and rawequal(old.maps,maps) and rawequal(current.maps,maps)
            and rawequal(old.character,AT.char) and rawequal(current.character,AT.char)) then return false end
    end
    local world=r.floorWorld
    if world~=0 and world~=1 then return false end
    local character,settings,side=AT.char,AT.db,safe(UnitFactionGroup,"player")
    local _,build=safe(GetBuildInfo)
    if not clean(build) or build~="71139" and build~="71309" and build~="71346" then return false end
    if not clean(side) or side~="Alliance" and side~="Horde" then return false end
    local root,id=world==0 and 1415 or 1414,from.map
    local kind=Enum and Enum.UIMapType
    local function off(fn,...)
        local v=safe(fn,...)
        return clean(v) and v==false
    end
    local function current()
        local _,b=safe(GetBuildInfo)
        return clean(b) and b==build and rawequal(maps,C_Map) and rawequal(character,AT.char) and rawequal(settings,AT.db)
            and settings and settings.enabled~=false and settings.showQuestRoute~=false
            and safe(maps.GetBestMapForUnit,"player")==id
            and (open and off(maps.HasUserWaypoint) or not open and safe(maps.HasUserWaypoint)==true)
            and safe(UnitFactionGroup,"player")==side and verifiedOutdoors()
            and off(IsSwimming) and off(IsFlying) and off(IsFalling) and off(UnitOnTaxi,"player")
            and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
    end
    local function typed(record,key,t,parent)
        if not clean(record) or type(record)~="table" then return false end
        local a,b,c=rawget(record,"mapID"),rawget(record,"mapType"),rawget(record,"parentMapID")
        return finite(a) and a==key and finite(b) and b==t and finite(c) and c==parent
    end
    local zone=kind and kind.Zone or 3
    local function zoneChart(key)
        return typed(safe(maps.GetMapInfo,key),key,zone,root) and off(maps.IsCityMap,key)
    end
    local function xy(pos)
        if clean(pos) and pos then return safe(function()return pos:GetXY()end) end
    end
    local function toWorld(p)
        if not goodPlace(p) or not CreateVector2D then return end
        local w,v=safe(maps.GetWorldPosFromMapPos,p.map,safe(CreateVector2D,p.x,p.y))
        local u,h=xy(v)
        if finite(w) and w==world and finite(u) and finite(h) then return u,h end
    end
    local function inverse(key,x,y)
        local map,v=safe(maps.GetMapPosFromWorldPos,world,safe(CreateVector2D,x,y),key)
        local u,h=xy(v)
        if finite(map) and map==key and goodPlace({map=key,x=u,y=h}) and (u~=0 or h~=0) then
            local X,Y=toWorld({map=key,x=u,y=h})
            if X and (X-x)^2+(Y-y)^2<=.10^2 then return u,h end
        end
    end
    local get,has,best,pose,forward,back,hit=maps.GetUserWaypoint,maps.HasUserWaypoint,maps.GetBestMapForUnit,
        maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,maps.GetMapInfoAtPosition
    local info,city,body=maps.GetMapInfo,maps.IsCityMap,UnitPosition
    local function liveOverview()
        if not overview then return true end
        local c=cache.nativeProjection
        local goal=saved.target
        local cell=AT.IsBundledRawStockWaypointCell
        local function providers()
            return rawequal(back,maps.GetMapPosFromWorldPos) and rawequal(forward,maps.GetWorldPosFromMapPos)
                and rawequal(hit,maps.GetMapInfoAtPosition) and rawequal(info,maps.GetMapInfo)
                and rawequal(city,maps.IsCityMap) and rawequal(cell,AT.IsBundledRawStockWaypointCell)
        end
        if overview.map~=root or not zoneChart(goal.map) or not providers()
            or not rawequal(scope.forward,forward) or not rawequal(scope.inverse,back)
            or not rawequal(scope.hit,hit) or not rawequal(scope.info,info)
            or not rawequal(c.forward,forward) or not rawequal(c.inverse,back)
            or not rawequal(c.hit,hit) or not rawequal(c.info,info)
            or scope.world~=world or c.world~=world or scope.openBuild~=build or c.openBuild~=build
            or not rawequal(scope.get,get) or not rawequal(c.get,get)
            or not rawequal(scope.openNativeHas,has) or not rawequal(c.openNativeHas,has)
            or not rawequal(scope.openBest,best) or not rawequal(c.openBest,best)
            or not rawequal(scope.openPose,pose) or not rawequal(c.openPose,pose)
            or not rawequal(scope.openBody,body) or not rawequal(c.openBody,body) then return false end
        local x,y=toWorld(overview)
        local X,Y=toWorld(goal)
        if not x or not X or (x-X)^2+(y-Y)^2>1e-10 then return false end
        local u,v=inverse(root,x,y)
        local U,V=inverse(goal.map,x,y)
        return u and U and math.abs(u-overview.x)<=1e-10 and math.abs(v-overview.y)<=1e-10
            and math.abs(U-goal.x)<=1e-10 and math.abs(V-goal.y)<=1e-10
            and typed(safe(hit,root,u,v),goal.map,zone,root) and safe(cell,goal,world,x,y)==true
            and typed(safe(info,root),root,kind and kind.Continent or 2,947) and zoneChart(goal.map)
            and providers()
    end
    local function stockOverviewProviders()
        local t=stockOverview
        return t and rawequal(t.maps,maps) and rawequal(C_Map,maps)
            and rawequal(t.owner,nativeRoutingOwner) and rawequal(t.owner,saved.nativeOwner)
            and t.epoch==nativePinPlacementRevision and t.root==root and t.build==build
            and t.faction==saved.faction and (t.faction==1 and side=="Alliance" or t.faction==2 and side=="Horde")
            and rawequal(t.character,AT.char) and rawequal(t.settings,AT.db)
            and rawequal(t.atlas,AT.NQTDB) and rawequal(t.worlds,t.atlas.RouteWorlds)
            and rawequal(t.terrain,t.worlds[world]) and rawequal(t.tiles,t.terrain.tiles)
            and rawequal(t.cell,AT.IsBundledRawStockWaypointCell) and rawequal(t.stock,maps.GetUserWaypointPositionForMap)
            and rawequal(t.owner.get,get) and rawequal(t.owner.has,has)
            and rawequal(t.body,UnitPosition) and rawequal(t.vector,CreateVector2D)
            and rawequal(back,maps.GetMapPosFromWorldPos) and rawequal(forward,maps.GetWorldPosFromMapPos)
            and rawequal(hit,maps.GetMapInfoAtPosition) and rawequal(info,maps.GetMapInfo)
            and rawequal(city,maps.IsCityMap)
    end
    local function exactStockOverview()
        if not stockOverviewProviders() then return false end
        local t=stockOverview
        local raw,goal=t.raw,t.goal
        for _,p in ipairs({saved.nativeProjection,cache.nativeProjection}) do
            if p.world~=world or not rawequal(p.get,get) or not rawequal(p.hit,hit) or not rawequal(p.info,info)
                or not rawequal(p.forward,forward) or not rawequal(p.inverse,back) then return false end
        end
        local x,y=toWorld(raw)
        local X,Y=toWorld(goal)
        if not x or not X or (X-x)^2+(Y-y)^2>1e-10 then return false end
        local a,b=inverse(root,x,y)
        local u,v=inverse(goal.map,x,y)
        local U,V=xy(safe(t.stock,goal.map))
        local function owned()
            return safe(has)==true and exactDryRetryGoal(safe(AT.GetNativeUserWaypoint),raw)
                and off(AT.IsActiveTownServiceWaypoint,raw)
                and (not AT.IsLevelGuideNativeWaypoint or off(AT.IsLevelGuideNativeWaypoint,raw))
                and stockOverviewProviders()
        end
        return a and u and finite(U) and finite(V) and math.abs(a-raw.x)<=1e-10 and math.abs(b-raw.y)<=1e-10
            and math.abs(u-goal.x)<=1e-10 and math.abs(v-goal.y)<=1e-10
            and math.abs(U-goal.x)<=1e-7 and math.abs(V-goal.y)<=1e-7
            and typed(safe(hit,root,a,b),goal.map,zone,root)
            and zoneChart(goal.map) and typed(safe(info,root),root,kind and kind.Continent or 2,947)
            and safe(t.cell,goal,world,x,y)==true and owned()
    end
    local function samePin()
        local q,source=safe(AT.GetWalkingNavigationID)
        if stockOverview then
            return finite(q) and q==WAYPOINT_ID and clean(source) and source=="waypoint" and exactStockOverview()
        end
        if open then
            if not (finite(q) and q==WAYPOINT_ID and clean(source) and source=="waypoint") then return false end
            local p,owner,epoch,kind=safe(openRead,overview and root or id)
            return clean(p) and goodPlace(p) and exactDryRetryGoal(p,overview or saved.target)
                and liveOverview()
                and clean(kind) and kind=="openmap" and rawequal(owner,open) and rawequal(openMapWalkOwner,open)
                and finite(epoch) and epoch==r.openEpoch and epoch==nativePinPlacementRevision
                and not nativeRoutingOwner and rawequal(openRead,AT.GetManualTaxiWalkingPin)
                and rawequal(r.openAPI,OpenMapAPI) and rawequal(r.openAddon,OpenMap)
                and rawequal(r.openAPI,openMapAPISeen) and rawequal(r.openAddon,openMapAddonSeen)
                and rawequal(r.openMap,openMapOwner) and rawequal(r.openReader,openMapReader)
                and rawequal(r.openResolver,openMapResolverSeen)
                and rawequal(r.openCharacter,AT.char) and rawequal(r.openSettings,AT.db)
        end
        local raw=safe(AT.GetNativeUserWaypoint)
        return finite(q) and q==WAYPOINT_ID and clean(source) and source=="waypoint"
            and clean(raw) and goodPlace(raw) and sameExactSurvey(raw,saved.target)
            and safe(AT.IsActiveTownServiceWaypoint,raw)~=true and rawequal(saved.nativeOwner,nativeRoutingOwner)
    end
    if not current() or not samePin()
        or not typed(safe(maps.GetMapInfo,root),root,kind and kind.Continent or 2,947)
        or not zoneChart(r.from.map) or not zoneChart(id) then return false end
    local aliasMatches
    if aliasEnd then
        -- Different charts may encode the same signed terminal. This must
        -- still be the original exact pin, on the same single dry cell.
        local goal=saved.target
        local cell=AT.IsBundledRawStockWaypointCell
        aliasMatches=function()
            if not zoneChart(goal.map) or not zoneChart(aliasEnd.map)
                or not rawequal(cell,AT.IsBundledRawStockWaypointCell) then return false end
            local gx,gy=toWorld(goal)
            local ex,ey=toWorld(aliasEnd)
            if not gx or not ex or (gx-ex)^2+(gy-ey)^2>1e-10 then return false end
            local gx1,gy1=inverse(goal.map,gx,gy)
            local ex1,ey1=inverse(aliasEnd.map,gx,gy)
            if not gx1 or not ex1 or math.abs(gx1-goal.x)>1e-10 or math.abs(gy1-goal.y)>1e-10
                or math.abs(ex1-aliasEnd.x)>1e-10 or math.abs(ey1-aliasEnd.y)>1e-10 then return false end
            local u,v=inverse(root,gx,gy)
            local native=u and safe(hit,root,u,v)
            return (typed(native,goal.map,zone,root) or typed(native,aliasEnd.map,zone,root))
                and safe(cell,goal,world,ex,ey)==true and safe(cell,aliasEnd,world,gx,gy)==true
                and rawequal(cell,AT.IsBundledRawStockWaypointCell)
        end
        if not aliasMatches() then return false end
    end
    local x,y=toWorld(r.from)
    local X,Y=toWorld(from)
    local h,w,p,q=currentFloorSample()
    local u,v=xy(safe(pose,id,"player"))
    local floorX,floorY,floorZ=r.floorX,r.floorY,r.floorZ
    local latest=r.nativeSeamPaint
    local function sameNativeSample()
        return latest and not open and r.from.map==latest.map
            and finite(now-latest.at) and now>=latest.at and now-latest.at<=2.25
            and finite(latest.x) and finite(latest.y) and finite(latest.z) and latest.world==world
            and rawequal(latest.maps,maps) and rawequal(latest.body,body) and rawequal(latest.pose,pose)
            and rawequal(latest.get,get) and rawequal(latest.has,has)
            and rawequal(latest.owner,saved.nativeOwner) and rawequal(latest.owner,nativeRoutingOwner)
            and rawequal(latest.char,character) and rawequal(latest.db,settings)
            and latest.epoch==nativePinPlacementRevision
            and (not stockOverview and not latest.overview and saved.nativeRawChart==id
                or stockOverview and rawequal(stockOverview,latest.overview) and stockOverviewProviders())
    end
    local usedNativeSample=x and (floorX-x)^2+(floorY-y)^2>.15^2 and sameNativeSample()
    if usedNativeSample then floorX,floorY,floorZ=latest.x,latest.y,latest.z end
    if open and x and (floorX-x)^2+(floorY-y)^2>.15^2 and r.openPaintWorld==world
        and finite(r.openPaintAt) and now-r.openPaintAt<=2.25
        and finite(r.openPaintX) and finite(r.openPaintY) and finite(r.openPaintZ)
        and rawequal(r.openPaintBody,body) and rawequal(r.openPaintMaps,maps) then
        -- Use only an on-chart body sample from the existing paint cadence,
        -- with its own original age. Never replace a current native read.
        floorX,floorY,floorZ=r.openPaintX,r.openPaintY,r.openPaintZ
    end
    if not (x and X and h and w==world and (p-X)^2+(q-Y)^2<=.10^2 and (floorX-x)^2+(floorY-y)^2<=.15^2
        and finite(u) and u==from.x and finite(v) and v==from.y
        and inverse(r.from.map,x,y) and inverse(id,X,Y)) then return false end
    local a,b=inverse(root,X,Y)
    if not a or not typed(safe(hit,root,a,b),id,zone,root) then return false end
    local points,costs=saved.path.waypoints,saved.path.cumulativeYards
    local function match(k,px,py)
        local ax,ay=toWorld(points[k])
        local bx,by=toWorld(points[k+1])
        if not (ax and bx) then return end
        local dx,dy=bx-ax,by-ay
        local l=dx*dx+dy*dy
        if l<=0 then return end
        local t=math.max(0,math.min(1,((px-ax)*dx+(py-ay)*dy)/l))
        if (px-ax-t*dx)^2+(py-ay-t*dy)^2<=.15^2 then return t end
    end
    local found
    for k=r.segment,math.min(r.segment+1,#points-1) do
        local t,s=match(k,x,y),match(k,X,Y)
        if t and s and s>t and (s-t)*(costs[k+1]-costs[k])<=18.01 then found=found or k end
    end
    local turnStill,turnReader,turnEpoch
    local turnFeedRead,turnFeed,turnStockOtherPin
    if not found and (overview or stockOverview) and saved.path.verifiedDryFeeder==true then
        turnFeedRead=overview and AT.GetVerifiedOpenMapDryFeederSeamProof or AT.GetVerifiedStockDryFeederSeamProof
        turnFeed=safe(turnFeedRead,saved.path)
        if not (clean(turnFeed) and type(turnFeed)=="function" and safe(turnFeed,saved.path,true)==true
            and (not stockOverview or rawequal(turnFeed,stockOverview.feeder))) then turnFeed=nil end
        if turnFeed and stockOverview then
            local noncompeting=AT.IsNoncompetingOpenMapNativePin
            local api,addon=OpenMapAPI,OpenMap
            local resolve,module,read
            if clean(api) and clean(addon) and clean(noncompeting) and type(noncompeting)=="function" then
                if api==nil and addon==nil then
                    turnStockOtherPin=function()return OpenMapAPI==nil and OpenMap==nil end
                elseif type(api)=="table" and finite(api.version) and api.version>=7
                    and clean(api.major) and api.major==1 and type(addon)=="table"
                    and clean(addon.GetModule) and type(addon.GetModule)=="function" then
                    resolve=addon.GetModule
                    module=safe(resolve,addon,"worldmap",true)
                    read=clean(module) and type(module)=="table" and module.WaypointPoint
                    if clean(read) and type(read)=="function" then
                        turnStockOtherPin=function()
                            if not (rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
                                and clean(api.major) and api.major==1 and finite(api.version) and api.version>=7
                                and rawequal(resolve,addon.GetModule) and rawequal(module,safe(resolve,addon,"worldmap",true))
                                and rawequal(read,module.WaypointPoint) and rawequal(noncompeting,AT.IsNoncompetingOpenMapNativePin)) then return false end
                            local ok,m,x,y,owns=pcall(read)
                            return safe(noncompeting,ok,m,x,y,owns,stockOverview.raw)==true
                                and rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
                                and rawequal(read,module.WaypointPoint)
                        end
                    end
                end
            end
            if not turnStockOtherPin or not turnStockOtherPin() then turnFeed=nil end
        end
    end
    if not found and (not overview and not stockOverview or turnFeed) and not aliasEnd
        and not saved.path.observedApproach and not saved.path.verifiedTurnInApproach
        and not saved.path.questSurveyPhase then
        local k=r.segment
        local a,b,c=points[k],points[k+1],points[k+2]
        local t,s=match(k,x,y),c and match(k+1,X,Y)
        local A,V,B=costs[k],costs[k+1],costs[k+2]
        local gx,gy=toWorld(saved.target)
        if gx and (gx-X)^2+(gy-Y)^2>12^2 and finite(B) and finite(saved.path.yards)
            and saved.path.yards-B>12 and t and s and t>0 and t<1 and s>0 and s<1 and not match(k+1,x,y) and not match(k,X,Y)
            and finite(A) and finite(V) and finite(B) and A<V and V<B
            and (1-t)*(V-A)+s*(B-V)<=18.01 then
            local ax,ay=toWorld(a)
            local vx,vy=toWorld(b)
            local cx,cy=toWorld(c)
            if ax and vx and cx then
                local dx,dy,DX,DY=vx-ax,vy-ay,cx-vx,cy-vy
                local scale=math.sqrt((dx*dx+dy*dy)*(DX*DX+DY*DY))
                local dot=dx*DX+dy*DY
                if scale>0 and dot>-.5*scale and dot<.95*scale
                    and inverse(r.from.map,vx,vy) and inverse(id,vx,vy) then
                    turnReader,turnEpoch=AT.ProveReciprocalWaypointSeamTurn,nativePinPlacementRevision
                    turnStill=safe(turnReader,from,world,x,y,floorZ,b,vx,vy,X,Y,h)
                    if clean(turnStill) and type(turnStill)=="function" then found=k+1
                    else turnStill=nil end
                end
            end
        end
    end
    if not found then return false end
    for k=math.max(1,found-3),math.min(#points-1,found+3) do
        local t=math.abs(k-found)>1 and match(k,X,Y)
        if t then return false end
        if turnStill and k~=found-1 and match(k,x,y) then return false end
        if turnStill and k~=found and match(k,X,Y) then return false end
    end
    -- A Zone boundary may settle within one ordinary packed dry cell.
    -- Keep the established crossing proof first. The stock-only fallback
    -- requires the exact published feeder, the prior native paint's body,
    -- and the same literal pin with no competing controller placement.
    local stockCell,stockTrace,stockEcho,stockProof,stockStep
    if not turnStill and safe(AT.IsReciprocalWaypointSeamStep,from,world,x,y,floorZ,X,Y,h,open and true or false)~=true then
        local goal=saved.target
        local terminal=points[#points]
        if open or stockOverview or saved.nativeRawChart~=id or aliasEnd
            or not sameNativeSample() or (latest.x-x)^2+(latest.y-y)^2>.15^2
            or saved.path.verifiedDryFeeder~=true or saved.path.roadAware~=false
            or saved.path.observedApproach or saved.path.verifiedTurnInApproach or saved.path.questSurveyPhase
            or not sameExactSurvey(cache.directManualRaw,goal)
            or not sameExactSurvey(terminal,goal) or not finite(costs[found+1]) or not finite(saved.path.yards)
            or saved.path.yards-costs[found+1]<=12 then return false end
        local gx,gy=toWorld(goal)
        if not gx or (gx-X)^2+(gy-Y)^2<=12^2
            or not off(AT.IsActiveTownServiceWaypoint,goal)
            or AT.IsLevelGuideNativeWaypoint and not off(AT.IsLevelGuideNativeWaypoint,goal) then return false end
        local api,addon=OpenMapAPI,OpenMap
        local classifier=AT.IsNoncompetingOpenMapNativePin
        if api==nil and addon==nil then stockEcho=function()return OpenMapAPI==nil and OpenMap==nil end
        elseif clean(api) and type(api)=="table" and clean(api.major) and api.major==1 and finite(api.version) and api.version>=7
            and clean(addon) and type(addon)=="table" and clean(classifier) and type(classifier)=="function" then
            local resolve=addon.GetModule
            local mod=safe(resolve,addon,"worldmap",true)
            local read=clean(mod) and type(mod)=="table" and mod.WaypointPoint
            if clean(read) and type(read)=="function" then
                stockEcho=function()
                    if not (rawequal(OpenMapAPI,api) and rawequal(OpenMap,addon) and clean(api.major) and api.major==1
                        and finite(api.version) and api.version>=7 and rawequal(resolve,addon.GetModule)
                        and rawequal(mod,safe(resolve,addon,"worldmap",true)) and rawequal(read,mod.WaypointPoint)
                        and rawequal(classifier,AT.IsNoncompetingOpenMapNativePin)) then return false end
                    local ok,a,b,c,o=pcall(read)
                    return safe(classifier,ok,a,b,c,o,goal)==true and rawequal(read,mod.WaypointPoint)
                end
            end
        end
        stockProof,stockStep=AT.GetVerifiedStockDryFeederSeamProof,AT.IsReciprocalWaypointSeamStep
        stockTrace=safe(stockProof,saved.path,true)
        if not (stockEcho and stockEcho() and safe(stockTrace,saved.path)==true
            and safe(stockStep,from,world,x,y,latest.z,X,Y,h,"direct-stock-cell")==true) then return false end
        stockCell=true
    end
    local function providers()
        return rawequal(get,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint) and rawequal(best,maps.GetBestMapForUnit)
            and rawequal(pose,maps.GetPlayerMapPosition) and rawequal(forward,maps.GetWorldPosFromMapPos)
            and rawequal(back,maps.GetMapPosFromWorldPos) and rawequal(hit,maps.GetMapInfoAtPosition)
            and rawequal(info,maps.GetMapInfo) and rawequal(city,maps.IsCityMap) and rawequal(body,UnitPosition)
    end
    local z,W,P,Q=currentFloorSample()
    if not (finite(z) and W==world and (P-p)^2+(Q-q)^2<=.03^2 and math.abs(z-h)<=.20
        and current() and providers() and samePin()) then return false end
    if turnStill then
        -- Never turn two live samples into a durable navigation grant.
        -- A continent pin additionally needs its original signed trace
        -- and both independent provider/child-chart checks above.
        if turnEpoch~=nativePinPlacementRevision or not rawequal(turnReader,AT.ProveReciprocalWaypointSeamTurn)
            or safe(turnStill)~=true or not off(AT.IsActiveTownServiceWaypoint,saved.target)
            or AT.IsLevelGuideNativeWaypoint and not off(AT.IsLevelGuideNativeWaypoint,saved.target)
            or not current() then return false end
        local U,V=inverse(root,X,Y)
        if not U or not typed(safe(hit,root,U,V),id,zone,root)
            or not zoneChart(r.from.map) or not zoneChart(id)
            or not typed(safe(info,root),root,kind and kind.Continent or 2,947)
            or turnFeed and (safe(turnFeed,saved.path,true)~=true or turnStockOtherPin and not turnStockOtherPin())
            or not samePin() or not current() then return false end
        local Z,J,X2,Y2=currentFloorSample()
        return finite(Z) and J==world and (X2-p)^2+(Y2-q)^2<=.03^2 and math.abs(Z-h)<=.20
            and providers() and turnEpoch==nativePinPlacementRevision
            and rawequal(turnReader,AT.ProveReciprocalWaypointSeamTurn) and safe(turnStill)==true
            and (not turnFeed or rawequal(turnFeedRead,overview and AT.GetVerifiedOpenMapDryFeederSeamProof or AT.GetVerifiedStockDryFeederSeamProof)
                and rawequal(turnFeed,safe(turnFeedRead,saved.path)) and safe(turnFeed,saved.path,false)==true)
    end
    if stockOverview then
        -- The final hit/scoped stock projection can itself be followed
        -- by a floor or phase change. Never retag the solved ground until
        -- the live body and same raw owner have both been read again.
        if saved.path.verifiedDryFeeder
            and safe(stockOverview.feeder,saved.path,true)~=true then return false end
        if not exactDryRetryGoal(safe(AT.GetNativeUserWaypoint),stockOverview.raw)
            or safe(has)~=true or not current() then return false end
        if usedNativeSample and (not sameNativeSample() or not exactStockOverview() or not current()) then
            return false
        end
        local Z,J,X,Y=currentFloorSample()
        return finite(Z) and J==world and (X-p)^2+(Y-q)^2<=.03^2 and math.abs(Z-h)<=.20
            and providers() and stockOverviewProviders() and (not usedNativeSample or sameNativeSample())
            and (not stockOverview.feeder or rawequal(stockOverview.feederReader,AT.GetVerifiedStockDryFeederSeamProof)
                and rawequal(stockOverview.feeder,safe(stockOverview.feederReader,saved.path))
                and safe(stockOverview.feeder,saved.path,false)==true)
    end
    if not open then
        if stockCell then
            -- Callback reads above cannot grant inherited ownership. Drop
            -- the old path on a late raw pin, faction, pose or floor change.
            local a,b=inverse(root,X,Y)
            if not (a and typed(safe(hit,root,a,b),id,zone,root) and zoneChart(r.from.map)
                and zoneChart(id) and typed(safe(info,root),root,kind and kind.Continent or 2,947)
                and stockEcho() and samePin() and current() and providers() and sameNativeSample()
                and off(AT.IsActiveTownServiceWaypoint,saved.target)
                and (not AT.IsLevelGuideNativeWaypoint or off(AT.IsLevelGuideNativeWaypoint,saved.target))) then return false end
            local u,v=xy(safe(pose,id,"player"))
            local z,w,X2,Y2=currentFloorSample()
            local clock=time()
            return finite(clock) and clock>=now and clock-r.at<=2.25 and clock-latest.at<=2.25
                and finite(u) and u==from.x and finite(v) and v==from.y
                and finite(z) and w==world and (X2-p)^2+(Y2-q)^2<=.03^2 and math.abs(z-h)<=.20
                and providers() and sameNativeSample() and rawequal(stockStep,AT.IsReciprocalWaypointSeamStep)
                and rawequal(stockProof,AT.GetVerifiedStockDryFeederSeamProof)
                and rawequal(stockTrace,safe(stockProof,saved.path,true)) and safe(stockTrace,saved.path)==true
        end
        if not usedNativeSample then return true end
        -- No extra solve or inherited map authority. Recheck the actual
        -- direct placement and fresh body after the ordinary seam proof.
        if not providers() or not sameNativeSample() or not samePin()
            or safe(AT.IsActiveTownServiceWaypoint,saved.target)~=false
            or AT.IsLevelGuideNativeWaypoint and safe(AT.IsLevelGuideNativeWaypoint,saved.target)~=false
            or not current() then return false end
        local Z,J,X,Y=currentFloorSample()
        return finite(Z) and J==world and (X-p)^2+(Y-q)^2<=.03^2 and math.abs(Z-h)<=.20
            and providers() and sameNativeSample()
    end
    if aliasMatches and (not aliasMatches() or not providers()) then return false end
    -- The addon reader is a separate provider. A late change while it is
    -- answering must not authorize painting the old ground segment.
    local readable,native=pcall(get)
    if not readable or not clean(native) or native~=nil then return false end
    if overview then
        -- The final metadata checks above run after a provider read.
        -- Reconfirm the exact raw point after them, not just the same
        -- reader function, before permitting the old suffix to paint.
        local latest,owner,epoch,mode=safe(openRead,root)
        if not goodPlace(latest) or not exactDryRetryGoal(latest,overview)
            or not rawequal(owner,open) or not finite(epoch) or epoch~=r.openEpoch
            or not clean(mode) or mode~="openmap" then return false end
    end
    local Z,J,X,Y=currentFloorSample()
    return finite(Z) and J==world and (X-p)^2+(Y-q)^2<=.03^2 and math.abs(Z-h)<=.20
        and current() and providers() and r.openEpoch==nativePinPlacementRevision
        and rawequal(OpenMapAPI,r.openAPI) and rawequal(OpenMap,r.openAddon)
        and rawequal(OpenMap.GetModule,r.openResolver) and rawequal(r.openMap.WaypointPoint,r.openReader)
        and rawequal(r.openReader,openMapReader) and rawequal(openMapWalkOwner,open)
        and rawequal(openRead,AT.GetManualTaxiWalkingPin)
end

-- Extra POIs and backup points can appear or disappear as the map updates.
-- Keep the verified path if its actual destination is still supplied, so an
-- async refresh of the surrounding candidates does not replace it with a bearing.
local function includesTarget(cache,target)
    if not target then return false end
    local function inList(points)
        for _,p in ipairs(points) do
            if p.map==target.map and p.x==target.x and p.y==target.y then return true end
        end
    end
    return inList(cache.points) or inList(cache.backups)
end

-- Normalize the active zone representation of an unchanged manual pin.
-- OpenMap can reuse only a complete existing ordinary walk; the stock
-- path also has a separate provisional in-flight search contract.
-- No new chart can create a path, change a floor, inherit a moved pin,
-- or authorize clearing the raw placement.
canCarryNativeGoalChart = function(s,from,cache,finished,pending)
    local job=finished~=nil or pending==true
    local old,goal=job and s.best or s.target,cache.points[1]
    local path=finished or s.path
    local raw,original=cache.rawPin,s.rawPin
    local prior,current=s.nativeProjection,cache.nativeProjection
    local open=not job and s.openOwner and not s.nativeOwner and not cache.nativeOwner
        and prior and current and prior.source=="openmap" and current.source=="openmap"
    if not (s.quest==WAYPOINT_ID and s.road==false and (job and s.from.map or s.map)==from.map
        and (pending or type(path)=="table" and type(path.waypoints)=="table"
            and path.roadAware==false and not path.measuredFloorOrigin)
        and prior and current and raw and original and (s.nativeOwner or open)
        and old and goal and old.map~=goal.map and #cache.points==1
        and s.nativeRawChart==cache.nativeRawChart and sameWaypointOwner(s,cache)
        and raw.map==original.map and raw.x==original.x and raw.y==original.y
        and (raw.map==947 or raw.map==1414 or raw.map==1415)
        and prior.world==current.world and (current.world==0 or current.world==1) and verifiedOutdoors()) then return false end
    local maps=C_Map
    if not maps or not (rawequal(prior.maps,maps) and rawequal(current.maps,maps)
        and rawequal(prior.inverse,current.inverse) and rawequal(prior.forward,current.forward)
        and rawequal(prior.info,current.info) and rawequal(prior.hit,current.hit)
        and rawequal(prior.get,current.get)) then return false end
    local function worldPoint(p)
        local vec=safe(CreateVector2D,p.x,p.y)
        if not clean(vec) or not vec then return end
        local w,v=safe(maps.GetWorldPosFromMapPos,p.map,vec)
        if not finite(w) or not clean(v) or not v then return end
        local x,y=safe(function()return v:GetXY()end)
        if finite(x) and finite(y) then return w,x,y,v end
    end
    local w,x,y,vec=worldPoint(raw)
    if w~=current.world then return false end
    local function samePoint(point)
        local other,u,v=worldPoint(point)
        return other==w and (x-u)^2+(y-v)^2<=.10^2
    end
    local function chart(point)
        local info=safe(maps.GetMapInfo,point.map)
        if not clean(info) or type(info)~="table" then return end
        local id,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        if not (finite(id) and id==point.map and finite(kind) and kind==zone
            and finite(parent) and (parent==1414 and w==1 or parent==1415 and w==0)
            and (raw.map==parent or raw.map==947)) then return end
        local scope,p=safe(maps.GetMapPosFromWorldPos,w,vec,point.map)
        if not finite(scope) or scope~=point.map or not clean(p) or not p then return end
        local a,b=safe(function()return p:GetXY()end)
        if not (finite(a) and finite(b) and math.abs(a-point.x)<1e-7 and math.abs(b-point.y)<1e-7
            and samePoint(point)) then return end
        return parent
    end
    local parent=chart(old)
    if not parent or chart(goal)~=parent then return false end
    if not pending then
        local last=path.waypoints[#path.waypoints]
        if not goodPlace(last) or not samePoint(last) then return false end
    end
    local character=job and AT.char
    local settings=job and AT.db
    if job then
        if (s.faction~=1 and s.faction~=2) or not rawequal(s.nativeOwner.owner,character)
            or not settings or settings.enabled==false
            or settings.showQuestRoute==false or s.turnIn or s.dryRetry
            or path and (path.roadAware or path.measuredFloorOrigin
            or path.freewindApproach or path.gromgolApproach or path.signedAlternative or path.surveyedNarrowOrigin
            or path.verifiedTurnInApproach or path.nearbyApproach or path.observedApproach
            or path.durotarFloorArc or path.teldrassilFloorArc)
            or safe(maps.GetBestMapForUnit,"player")~=from.map then return false end
        local function outside(fn,...)
            local v=safe(fn,...)
            return type(fn)~="function" or clean(v) and v==false
        end
        if not (outside(InCombatLockdown) and outside(IsFalling) and outside(IsSwimming)
            and outside(IsFlying) and outside(UnitOnTaxi,"player")
            and outside(UnitInVehicle,"player") and outside(UnitIsDeadOrGhost,"player")) then return false end
        local v=safe(maps.GetPlayerMapPosition,from.map,"player")
        local u,b
        if clean(v) and v then u,b=safe(function()return v:GetXY()end) end
        from={map=from.map,x=u,y=b}
        if not goodPlace(from) or u==0 and b==0 then return false end
    end
    local z,playerWorld,X,Y=currentFloorSample()
    if not finite(z) or playerWorld~=w then return false end
    local Z,A,B=worldPoint(from)
    if not (Z==w and (X-A)^2+(Y-B)^2<=.10^2
        and safe(AT.IsRecoveredWaypointOriginGround,from,w,X,Y,z)==true
        and safe(AT.IsBundledColdOutdoorPin,goal,w)==true
        and safe(AT.IsBundledColdOutdoorPin,old,w)==true) then return false end
    if open then
        local character,settings=AT.char,AT.db
        local has,get,best,pose,body=maps.HasUserWaypoint,maps.GetUserWaypoint,maps.GetBestMapForUnit,
            maps.GetPlayerMapPosition,UnitPosition
        local faction=safe(UnitFactionGroup,"player")
        local _,build=safe(GetBuildInfo)
        local types=Enum and Enum.UIMapType
        local cont,zone=types and types.Continent or 2,types and types.Zone or 3
        local function typed(id,kind,parent)
            local row=safe(maps.GetMapInfo,id)
            if not clean(row) or type(row)~="table" then return false end
            local a,b,c=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
            return finite(a) and finite(b) and finite(c) and a==id and b==kind and c==parent
        end
        local function off(fn,...)
            local value=safe(fn,...)
            return clean(value) and value==false
        end
        local function absent()
            if nativeRoutingOwner or not clean(has) or type(has)~="function"
                or not clean(get) or type(get)~="function" then return false end
            local ok,value=pcall(has)
            if not ok or not clean(value) or value~=false then return false end
            local readable,point=pcall(get)
            return readable and clean(point) and point==nil and not nativeRoutingOwner
        end
        local function currentPhase()
            local _,stamp=safe(GetBuildInfo)
            local side=safe(UnitFactionGroup,"player")
            local active=safe(best,"player")
            return rawequal(C_Map,maps) and rawequal(character,AT.char) and rawequal(settings,AT.db)
                and rawequal(maps.HasUserWaypoint,has) and rawequal(maps.GetUserWaypoint,get)
                and rawequal(maps.GetBestMapForUnit,best) and rawequal(maps.GetPlayerMapPosition,pose)
                and rawequal(UnitPosition,body) and rawequal(maps.GetMapInfo,prior.info)
                and rawequal(maps.GetWorldPosFromMapPos,prior.forward)
                and rawequal(maps.GetMapPosFromWorldPos,prior.inverse) and rawequal(maps.GetMapInfoAtPosition,prior.hit)
                and settings and settings.enabled~=false and settings.showQuestRoute~=false
                and clean(stamp) and stamp==build and clean(side) and side==faction
                and finite(active) and active==from.map and verifiedOutdoors()
                and off(IsSwimming) and off(IsFlying) and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player")
                and off(IsFalling) and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
        end
        if raw.map~=parent or prior.rawType~=cont or current.rawType~=cont
            or not clean(build) or build~="71139" and build~="71309" and build~="71346"
            or not clean(faction) or (faction=="Alliance" and s.faction~=1 or faction=="Horde" and s.faction~=2
                or faction~="Alliance" and faction~="Horde")
            or not rawequal(prior.character,character) or not rawequal(current.character,character)
            or not rawequal(prior.openSettings,settings) or not rawequal(current.openSettings,settings)
            or not rawequal(prior.openNativeHas,has) or not rawequal(current.openNativeHas,has)
            or not rawequal(prior.openBest,best) or not rawequal(current.openBest,best)
            or not rawequal(prior.openPose,pose) or not rawequal(current.openPose,pose)
            or not rawequal(prior.openBody,body) or not rawequal(current.openBody,body)
            or not clean(prior.openBuild) or prior.openBuild~=build
            or not clean(current.openBuild) or current.openBuild~=build
            or path.freewindApproach or path.gromgolApproach or path.nearbyApproach or path.observedApproach
            or path.verifiedTurnInApproach or path.signedAlternative or path.surveyedNarrowOrigin
            or path.questSurveyPhase or path.durotarFloorArc or path.teldrassilFloorArc or path.verifiedDryFeeder
            or not currentPhase() or not absent() then return false end
        if not typed(parent,cont,947) or not typed(from.map,zone,parent)
            or not off(maps.IsCityMap,from.map) or not off(maps.IsCityMap,old.map) or not off(maps.IsCityMap,goal.map)
            or safe(AT.GetBundledWalkingAPI,from,true)~=s.api or walkingFaction(s.api)~=s.faction
            or safe(AT.IsActiveTownServiceWaypoint,raw)==true then return false end
        local v=safe(pose,from.map,"player")
        local u,b
        if clean(v) and v then u,b=safe(v.GetXY,v) end
        if not (finite(u) and finite(b) and math.abs(u-from.x)<=1e-7 and math.abs(b-from.y)<=1e-7) then return false end
        local pid,round=safe(prior.inverse,w,safe(CreateVector2D,X,Y),from.map)
        local U,V
        if clean(round) and round then U,V=safe(round.GetXY,round) end
        if not (finite(pid) and pid==from.map and finite(U) and finite(V)
            and math.abs(U-u)<=1e-7 and math.abs(V-b)<=1e-7) then return false end
        local rawOpen,provider,owns=openMapWaypoint()
        if owns~=true or not goodPlace(rawOpen) or rawOpen.map~=raw.map
            or rawOpen.x~=raw.x or rawOpen.y~=raw.y or not rawequal(s.openOwner,openMapWalkOwner)
            or not rawequal(provider,openMapOwner) then return false end
        for _,p in ipairs({prior,current}) do
            if not rawequal(p.openOwner,provider) or not rawequal(p.openReader,openMapReader)
                or not rawequal(p.openAPI,openMapAPISeen) or not rawequal(p.openAddon,openMapAddonSeen)
                or not rawequal(p.openResolver,openMapResolverSeen) then return false end
        end
        local h,world,P,Q=currentFloorSample()
        return finite(h) and world==w and (P-X)^2+(Q-Y)^2<=.03^2 and math.abs(z-h)<=.20
            and currentPhase() and absent() and rawequal(s.openOwner,openMapWalkOwner)
    end
    if job then
        if not (s.originWorld==w and finite(s.originZ) and finite(s.originWorldX) and finite(s.originWorldY)
            and math.abs(z-s.originZ)<=2 and (X-s.originWorldX)^2+(Y-s.originWorldY)^2<=24^2
            and rawequal(C_Map,maps) and rawequal(nativeRoutingOwner,s.nativeOwner)
            and rawequal(maps.GetUserWaypoint,prior.get) and rawequal(maps.GetMapInfo,prior.info)
            and rawequal(maps.GetWorldPosFromMapPos,prior.forward) and rawequal(maps.GetMapPosFromWorldPos,prior.inverse)
            and rawequal(maps.GetMapInfoAtPosition,prior.hit) and walkingFaction(s.api)==s.faction) then return false end
        local pinned=rawNativeWaypoint()
        if not pinned or pinned.map~=raw.map or pinned.x~=raw.x or pinned.y~=raw.y
            or not rawequal(character,AT.char) or not rawequal(settings,AT.db)
            or not rawequal(C_Map,maps) or safe(maps.GetBestMapForUnit,"player")~=from.map then return false end
    end
    return true
end

-- A finished ordinary solve can park privately for a short raw-pin read
-- gap. When the same placement next resolves through a different truthful
-- chart, apply the original chart-carry authority before first publication.
-- A new pin at the same XY, missing floor, or an expired receipt is not a
-- witness. Nothing here extends the gap clock or schedules another job.
local function carryWaitingManualChart(job,from,cache,now)
    local receipt,path=job.waitingManualChart,job.waitingPath
    local maps=C_Map
    if not (receipt and path and job.quest==WAYPOINT_ID and job.road==false
        and not job.cancel and not job.path and not job.dryRetry and #cache.points==1
        and path.roadAware==false and not (path.measuredFloorOrigin or path.verifiedDryFeeder
            or path.surveyedNarrowOrigin or path.questSurveyPhase or path.nearbyApproach or path.observedApproach
            or path.verifiedTurnInApproach or path.signedAlternative or path.gromgolApproach or path.freewindApproach
            or path.durotarFloorArc or path.teldrassilFloorArc)
        and finite(now) and finite(receipt.parked) and now>=receipt.parked and now-receipt.parked<=1.25
        and finite(receipt.resolvedAt) and now>=receipt.resolvedAt and now-receipt.resolvedAt<=1.25
        and maps and rawequal(maps,receipt.maps) and rawequal(receipt.owner,AT.char)
        and rawequal(receipt.settings,AT.db) and receipt.epoch==nativePinPlacementRevision
        and rawequal(receipt.body,UnitPosition) and rawequal(receipt.best,maps.GetBestMapForUnit)
        and rawequal(receipt.position,maps.GetPlayerMapPosition)
        and rawequal(receipt.city,maps.IsCityMap) and from.map==job.from.map
        and sameWaypointOwner(job,cache)) then return false end
    local function off(fn,...)
        local x=safe(fn,...)
        return clean(x) and x==false
    end
    local function station()
        local _,build=safe(GetBuildInfo)
        if not clean(build) or build~=receipt.build or safe(receipt.best,"player")~=from.map
            or not off(receipt.city,from.map) or not off(IsIndoors) or not off(IsInInstance)
            or not off(IsSwimming) or not off(IsFlying) or not off(IsFalling)
            or not off(UnitOnTaxi,"player") or not off(UnitInVehicle,"player")
            or not off(UnitIsDeadOrGhost,"player") or not off(InCombatLockdown) then return false end
        local z,w,x,y=currentFloorSample()
        return finite(z) and finite(x) and finite(y) and w==job.originWorld
            and finite(job.originZ) and finite(job.originWorldX) and finite(job.originWorldY)
            and math.abs(z-job.originZ)<=.20
            and (x-job.originWorldX)^2+(y-job.originWorldY)^2<=.10^2
    end
    if not (station() and walkingFaction(job.api)==job.faction
        and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false) then return false end
    local proved
    if job.nativeOwner then
        proved=canCarryNativeGoalChart(job,from,cache,path)
    elseif job.openOwner then
        -- The complete-walk OpenMap policy is stricter than the pending
        -- stock-job branch. Present the waiting solution as read-only
        -- input to that checker, never as an already published route.
        proved=canCarryNativeGoalChart({quest=job.quest,map=job.from.map,api=job.api,
            road=job.road,faction=job.faction,path=path,target=job.best,
            nativeRawChart=job.nativeRawChart,openOwner=job.openOwner,
            rawPin=job.rawPin,nativeProjection=job.nativeProjection},from,cache)
    end
    if not proved or not station() or state~=job or job.waitingPath~=path
        or not rawequal(C_Map,maps) or not rawequal(AT.char,receipt.owner)
        or not rawequal(AT.db,receipt.settings) or receipt.epoch~=nativePinPlacementRevision then return false end
    local fresh=currentTargets(job.quest,from.map,true)
    local original=fresh.rawPin
    local wanted=cache.rawPin
    local finalTime=time()
    local scope=job.nativeProjection
    if not (finite(finalTime) and finalTime>=now and finalTime-receipt.parked<=1.25
        and finalTime-receipt.resolvedAt<=1.25 and station() and walkingFaction(job.api)==job.faction
        and state==job and job.waitingPath==path and rawequal(C_Map,maps) and rawequal(AT.char,receipt.owner)
        and rawequal(AT.db,receipt.settings) and rawequal(UnitPosition,receipt.body)
        and rawequal(maps.GetBestMapForUnit,receipt.best) and rawequal(maps.GetPlayerMapPosition,receipt.position)
        and rawequal(maps.IsCityMap,receipt.city) and scope and rawequal(maps.GetMapInfo,scope.info)
        and rawequal(maps.GetMapInfoAtPosition,scope.hit) and rawequal(maps.GetWorldPosFromMapPos,scope.forward)
        and rawequal(maps.GetMapPosFromWorldPos,scope.inverse) and rawequal(maps.GetUserWaypoint,scope.get)
        and fresh.key==cache.key and #fresh.points==1 and exactDryRetryGoal(fresh.points[1],cache.points[1])
        and sameWaypointOwner(job,fresh) and original and wanted and original.map==wanted.map
        and original.x==wanted.x and original.y==wanted.y and receipt.epoch==nativePinPlacementRevision) then return false end
    bindSolvedNativeGoal(job,fresh)
    job.waitingManualChart=nil
    return true
end

local function surveyPhaseExpired(path)
    return path and path.questSurveyPhase and safe(AT.IsQuestSurveyPhaseCurrent,path)~=true
end

-- Leave the special origin contract only at an independently observed
-- ordinary dry point on the already signed line. Readable stock XY alone
-- is not proof of the floor, nor authorization to snap to another line.
leavesSurveyedNarrowOrigin=function(saved,from)
    local mark=saved.path.surveyedNarrowOrigin
    if not mark or from.surveyedNarrowOrigin or from.map~=mark.map then return false end
    local maps=C_Map
    local z,w,x,y=currentFloorSample()
    if not maps or (w~=0 and w~=1) or safe(maps.GetBestMapForUnit,"player")~=from.map
        or not verifiedOutdoors() or not CreateVector2D then return false end
    local function off(fn,...)
        local value=safe(fn,...)
        return clean(value) and value==false
    end
    if not (off(IsSwimming) and off(IsFlying) and off(UnitOnTaxi,"player") and off(IsFalling)
        and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)) then return false end
    local function point(p)
        local world,pos=safe(maps.GetWorldPosFromMapPos,p.map,safe(CreateVector2D,p.x,p.y))
        local X,Y
        if clean(pos) and pos then X,Y=safe(pos.GetXY,pos) end
        if world==w and finite(X) and finite(Y) then return X,Y end
    end
    local X,Y=point(from)
    if not X or (x-X)^2+(y-Y)^2>.10^2 or safe(AT.IsRecoveredWaypointOriginGround,from,w,x,y,z)~=true then return false end
    local A,B
    for _,p in ipairs(saved.path.waypoints) do
        local U,V=point(p)
        if U and A then
            local dx,dy=U-A,V-B
            local n=dx*dx+dy*dy
            if n>0 then
                local s=math.max(0,math.min(1,((x-A)*dx+(y-B)*dy)/n))
                if (x-A-s*dx)^2+(y-B-s*dy)^2<=.15^2 and rawequal(maps,C_Map) then return true end
            end
        end
        A,B=U,V
    end
    return false
end

local function sameRouteGoal(a,b)
    return a and b and a.map==b.map and a.x==b.x and a.y==b.y
end
local function replacedAutoAuthority(quest,to,old,goal)
    return old and old.quest==quest and not old.turnIn and old.autoAuthority
        and not sameRouteGoal(old.autoAuthority,to) and not sameRouteGoal(goal,to)
end

-- Keep the solver's existing grace lease and mute only the old view.
function AT.IsDunemaulDisplayMuted(path)
    local saved,cache=lastPublished,candidateCache
    local old=cache and cache.mutedDunemaul
    local tag=old and old.dunemaulSelected
    if not (tag and saved and rawequal(saved.path,path) and saved.quest==5863
        and saved.road==false and saved.nav=="NQTDB-dry-multiworld-faction-1"
        and exactDryRetryGoal(saved.target,old)
        and rawequal(tag.char,AT.char) and rawequal(tag.db,AT.db)
        and rawequal(tag.log,C_QuestLog) and rawequal(tag.maps,C_Map) and rawequal(tag.stock,C_SuperTrack)
        and rawequal(tag.scoped,C_QuestLog.GetNextWaypointForMap) and rawequal(tag.general,C_QuestLog.GetNextWaypoint)
        and rawequal(tag.stockRead,C_SuperTrack.GetSuperTrackedQuestID)
        and clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
        and clean(MapWiseAPI) and MapWiseAPI==nil) then return false end
    return nativeRoutingOwner==nil and tag.epoch==nativePinPlacementRevision
end

function AT.CanUseExactObjectPointArrival(p,c,from)
    local point,owner=c.autoAuthority,c.warmNative
    local path=p.path
    return not (c.stale or c.turnIn) and point and point.exactObjectPoint==true and owner
        and owner.generation==warmNativeGeneration and rawequal(owner.owner,AT.char)
        and rawequal(owner.settings,AT.db) and rawequal(owner.maps,C_Map)
        and rawequal(owner.stock,C_SuperTrack) and rawequal(owner.log,C_QuestLog)
        and (owner.side=="Alliance" and p.faction==1 or owner.side=="Horde" and p.faction==2)
        and clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
        and clean(MapWiseAPI) and MapWiseAPI==nil
        and p.quest==c.quest and p.map==from.map and c.map==from.map and exactDryRetryGoal(point,p.target)
        and p.road==false and p.nav=="NQTDB-dry-multiworld-faction-1" and path.roadAware==false
        and path.navVersion==p.nav and not (path.nearbyApproach or path.observedApproach or path.signedAlternative
            or path.verifiedDryFeeder or path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.caveStaging or path.freewindApproach or path.gromgolApproach)
end

-- Transfer arrival precision only, never an alternate target, route
-- authority, or an excuse to continue a failed/stale route.
function AT.ReadStockStaticItemPointArrival(p,c,from)
    local target=#c.points==1 and c.points[1]
    local r=target and target.stockStaticItemPoint
    local path=p.path
    if not (r and not (c.stale or c.turnIn or c.liveUnit) and p.quest==r.quest and c.quest==r.quest
        and c.map==1449 and p.map==from.map and from.map==1449 and p.key==c.key
        and target.x==r.x and target.y==r.y and exactDryRetryGoal(target,p.target)
        and p.road==false and p.nav=="NQTDB-dry-multiworld-faction-1" and path.roadAware==false
        and path.navVersion==p.nav and not (path.nearbyApproach or path.observedApproach or path.signedAlternative
            or path.verifiedDryFeeder or path.measuredFloorOrigin or path.surveyedNarrowOrigin
            or path.questSurveyPhase or path.caveStaging or path.freewindApproach or path.gromgolApproach)
        and rawequal(r.character,AT.char) and rawequal(r.settings,AT.db) and rawequal(r.maps,C_Map)
        and rawequal(r.stock,C_SuperTrack) and rawequal(r.log,C_QuestLog)
        and rawequal(r.scoped,r.log.GetNextWaypointForMap) and rawequal(r.general,r.log.GetNextWaypoint)
        and rawequal(r.live,r.log.GetQuestObjectives) and r.epoch==nativePinPlacementRevision and nativeRoutingOwner==nil
        and clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
        and clean(MapWiseAPI) and MapWiseAPI==nil) then return end
    return r
end

do
local function readIs(fn,expected,...)
    local v=safe(fn,...)
    return clean(v) and v==expected
end
local function off(fn,...) return readIs(fn,false,...) end
local function stock()
    return clean(OpenMap) and OpenMap==nil and clean(OpenMapAPI) and OpenMapAPI==nil
        and clean(MapWiseAPI) and MapWiseAPI==nil and not AT.GetRoadWalkingAPI
end
local function phase()
    return verifiedOutdoors() and off(IsSwimming) and off(IsFlying) and off(IsFalling)
        and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
        and off(InCombatLockdown)
end
local function typed(id,kind,parent,info)
    local m=safe(info,id)
    if not clean(m) or type(m)~="table" then return false end
    local a,b,c=rawget(m,"mapID"),rawget(m,"mapType"),rawget(m,"parentMapID")
    return finite(a) and a==id and finite(b) and b==kind and finite(c) and c==parent
end
local function drawn(map,p)
    if not clean(map) or not map or not readIs(map.IsVisible,true,map) or not off(map.IsForbidden,map)
        or not readIs(map.GetMapID,p.map,map) then return false end
    local template="WaypointLocationPinTemplate"
    if not readIs(map.GetNumActivePinsByTemplate,1,map,template) then return false end
    local nextPin,pool,key=safe(map.EnumeratePinsByTemplate,map,template)
    local pin=safe(nextPin,pool,key)
    if not clean(pin) or not pin or not readIs(pin.IsVisible,true,pin)
        or not off(pin.IsForbidden,pin) or not rawequal(safe(pin.GetMap,pin),map) then return false end
    local x,y,inset=safe(pin.GetPosition,pin)
    if not (clean(inset) and inset==nil and finite(x) and finite(y) and math.abs(x-p.x)<=1e-7 and math.abs(y-p.y)<=1e-7) then return false end
    -- IsVisible alone also accepts a zoomed, clipped map pin.
    local viewport=map.ScrollContainer
    if not clean(viewport) or not viewport or not readIs(viewport.IsVisible,true,viewport) then return false end
    local a,b=safe(pin.GetCenter,pin)
    local ps,vs=safe(pin.GetEffectiveScale,pin),safe(viewport.GetEffectiveScale,viewport)
    local l,bot,w,h=safe(viewport.GetRect,viewport)
    return finite(a) and finite(b) and finite(ps) and ps>0 and finite(vs) and vs>0
        and finite(l) and finite(bot) and finite(w) and w>0 and finite(h) and h>0
        and a*ps>l*vs and a*ps<(l+w)*vs and b*ps>bot*vs and b*ps<(bot+h)*vs
end
local function unclaimed(pin)
    return safe(AT.IsActiveTownServiceWaypoint,pin)==false
        and (not AT.IsLevelGuideNativeWaypoint or safe(AT.IsLevelGuideNativeWaypoint,pin)==false)
end
function AT.RequestExplicit71427Waypoint()
    if explicit71427.pending then return end
    local version,build=safe(GetBuildInfo)
    if not clean(version) or version~="1.60.1" or not clean(build) or build~="71427" then return "build" end
    local settings,character,maps,map=AT.db,AT.char,C_Map,WorldMapFrame
    if not settings or settings.enabled==false or settings.showQuestRoute==false then return "disabled" end
    if not (maps and character and stock() and phase() and type(AT.SolveExplicit71427Waypoint)=="function"
        and type(AT.RefreshQuestRoute)=="function") then return end
    local r={maps=maps,map=map,settings=settings,character=character,auto=settings.autoFocus,
        build=GetBuildInfo,unit=UnitPosition,vector=CreateVector2D,get=maps.GetUserWaypoint,has=maps.HasUserWaypoint,best=maps.GetBestMapForUnit,
        forward=maps.GetWorldPosFromMapPos,inverse=maps.GetMapPosFromWorldPos,info=maps.GetMapInfo,
        pose=maps.GetPlayerMapPosition,sideReader=UnitFactionGroup,solve=AT.SolveExplicit71427Waypoint}
    if not readIs(r.has,true) then return end
    local pin,_,placed,held=nativeForRouting()
    local id=pin and pin.map
    if not (placed and not held and nativeRoutingOwner and (id==1418 or id==1447)) then return end
    r.pin,r.owner,r.epoch=pin,nativeRoutingOwner,nativePinPlacementRevision
    r.side=safe(r.sideReader,"player")
    r.world=id==1418 and 0 or 1
    local parent=id==1418 and 1415 or 1414
    if not (clean(r.side) and (r.side=="Alliance" or r.side=="Horde")
        and readIs(r.best,id,"player") and typed(id,3,parent,r.info) and typed(parent,2,947,r.info)
        and drawn(map,pin) and unclaimed(pin)) then return end
    function r.exact(p) return p and p.map==id and p.x==pin.x and p.y==pin.y end
    function r.current()
        return nativePinPlacementRevision==r.epoch and rawequal(nativeRoutingOwner,r.owner)
            and rawequal(AT.char,character) and rawequal(AT.db,settings) and rawequal(C_Map,maps)
            and settings.enabled~=false and settings.showQuestRoute~=false and settings.autoFocus==r.auto
            and stock() and rawequal(WorldMapFrame,map)
            and rawequal(GetBuildInfo,r.build) and rawequal(UnitPosition,r.unit) and rawequal(CreateVector2D,r.vector)
            and rawequal(UnitFactionGroup,r.sideReader)
            and rawequal(maps.GetUserWaypoint,r.get) and rawequal(maps.HasUserWaypoint,r.has)
            and rawequal(maps.GetBestMapForUnit,r.best) and rawequal(maps.GetPlayerMapPosition,r.pose)
            and rawequal(maps.GetWorldPosFromMapPos,r.forward) and rawequal(maps.GetMapPosFromWorldPos,r.inverse)
            and rawequal(maps.GetMapInfo,r.info) and rawequal(AT.SolveExplicit71427Waypoint,r.solve)
    end
    if not r.current() then return end
    explicit71427.stop()
    explicit71427.pending=r
    AT.ReadExplicit71427Route=explicit71427.route
    local ok=pcall(AT.RefreshQuestRoute)
    explicit71427.pending=nil
    if not explicit71427.held then AT.ReadExplicit71427Route=nil end
    if not ok then
        if explicit71427.held==r then explicit71427.stop() end
        return
    end
    if r.accepted then return "started" end
end

function AT.CanPaintExplicit71427Waypoint(path,id)
    local r=explicit71427.held
    return r~=nil and r.path==path and r.pin.map==id and r.current() and off(InCombatLockdown)
end

function explicit71427.route(quest,from,X,Y,Z,W)
    local pending,r=explicit71427.pending,explicit71427.held
    if not (pending or r) then return false end
    r=pending or r
    local function stationaryOrMoving()
        local s=safe(r.sideReader,"player")
        return clean(s) and s==r.side and r.current()
    end
    local id=r.pin.map
    if quest~=WAYPOINT_ID or not from or from.map~=id or W~=r.world
        or not finite(X) or not finite(Y) or not finite(Z) or not phase() or not stationaryOrMoving() then
        if not pending then explicit71427.stop() end
        return false
    end
    if pending then
        explicit71427.pending=nil
        if not readIs(r.has,true) or not r.exact(rawNativeWaypoint()) or not r.current()
            or not readIs(r.best,id,"player") or not drawn(r.map,r.pin) then return false end
        r.accepted=true
        explicit71427.held=r
        local function work()
            return explicit71427.held==r and r.current() and off(InCombatLockdown)
        end
        r.cancel,r.ground=r.solve(from,r.pin,X,Y,Z,W,r.side,work,function(path,reason)
            if explicit71427.held~=r then return end
            r.cancel=nil
            if not work() or not phase() or not stationaryOrMoving() or not unclaimed(r.pin)
                or not r.exact(rawNativeWaypoint()) or not r.current() then
                explicit71427.stop()
            else
                r.path,r.reason=path,reason
            end
            AT.RefreshQuestRoute()
        end)
        if not r.cancel then
            r.reason="unreachable"
        end
        if explicit71427.held~=r then return false end
    elseif r.ground and not r.ground(X,Y,Z) then
        explicit71427.stop()
        return false
    end
    return true,r.path,r.pin,r.reason or (not r.path and "planning" or nil)
end
end

-- Stock can transiently drop/reaffirm its supertracked selection while
-- its sole manual watch still owns the identical local native objective.
-- Do not cancel/relaunch a complete ordinary dry job for that exact
-- selected<->watched ownership handoff. Re-read both native markers
-- and the new source's real target list; all other source/role changes
-- retain the existing strict retirement path below.
function AT.WithdrawNativeCreditPath(path,quest,goal)
    local saved=lastPublished
    if not (saved and saved.path==path and saved.quest==quest and not saved.turnIn and saved.road==false
        and goodPlace(goal) and exactDryRetryGoal(saved.target,goal)) then return false end
    if candidateCache and candidateCache.quest==quest and candidateCache.map==saved.map
        and (candidateCache.key==saved.key or candidateCache.stale or #candidateCache.points==0) then candidateCache=nil end
    if lastGoodTargets and lastGoodTargets.quest==quest and lastGoodTargets.map==saved.map
        and lastGoodTargets.key==saved.key then lastGoodTargets=nil end
    lastPublished,lastRouteProgress=nil,nil
    if state and state.path==path then clear() end
    return true
end

function AT.TryRetainNativeSelectedWatchedWalk(saved,quest,from,source)
    if not clean(source) or type(source)~="string" then return end
    local prior=saved and saved.source
    local job,path=saved and state,saved and saved.path
    local target=saved and saved.target
    if ((prior=="selected" and source=="watched") or (prior=="watched" and source=="selected"))
        and saved.quest==quest and saved.map==from.map and not saved.turnIn and saved.road==false
        and not saved.remoteChart and not saved.autoAuthority and saved.faction==walkingFaction(saved.api)
        and goodPlace(target) and target.map==from.map and target.destinationEvidence=="native-objective"
        and job and job.path==path and job.quest==quest and job.source==prior and job.key==saved.key
        and not (job.cancel or job.waitingPath or job.turnIn or job.road or job.autoAuthority)
        and path and path.current71542Graph==true and path.roadAware==false
        and not (path.caveLayered or path.caveStaging or path.transitLeg or path.genericApproach
            or path.freewindApproach or path.gromgolApproach or path.surveyedNarrowOrigin or path.measuredFloorOrigin
            or path.signedAlternative or path.observedApproach or path.nearbyApproach or path.continentProjectionCarrier
            or path.verifiedDryFeeder or path.coldForwardWaypoint or path.sw71542 or path.explicit71427
            or path.durotarFloorArc or path.teldrassilFloorArc) then
        local character,settings,maps,log,stock=AT.char,AT.db,C_Map,C_QuestLog,C_SuperTrack
        if not (clean(maps) and type(maps)=="table" and clean(log) and type(log)=="table"
            and clean(stock) and type(stock)=="table") then return end
        if AT.nativeSelectedWatchedHandoff then return end
        local token={}
        AT.nativeSelectedWatchedHandoff=token
        local epoch=nativePinPlacementRevision
        local navRead,questRead=AT.GetWalkingNavigationID,AT.GetQuestNavigationID
        local goalRead,scopedRead=log and log.GetNextWaypoint,log and log.GetNextWaypointForMap
        local selectedRead=stock and stock.GetSuperTrackedQuestID
        local function expect(fn,want,...)
            if type(fn)~="function" then return false end
            local ok,value=pcall(fn,...)
            return ok and clean(value) and value==want
        end
        local function markersCurrent()
            local m,x,y=safe(goalRead,quest)
            local u,v=safe(scopedRead,quest,target.map)
            return finite(m) and m==target.map and finite(x) and x==target.x and finite(y) and y==target.y
                and finite(u) and u==x and finite(v) and v==y
        end
        local function nativeCurrent(confirmMarkers)
            if token.revoked or AT.nativeSelectedWatchedHandoff~=token then return false end
            local q,kind=safe(navRead)
            local id,nativeKind=safe(questRead)
            if not (finite(q) and q==quest and clean(kind) and kind==source and finite(id) and id==quest and clean(nativeKind) and nativeKind==source
                and character==AT.char and settings==AT.db and settings and settings.enabled~=false and settings.showQuestRoute~=false
                and maps==C_Map and log==C_QuestLog and stock==C_SuperTrack and log and stock
                and navRead==AT.GetWalkingNavigationID and questRead==AT.GetQuestNavigationID
                and goalRead==log.GetNextWaypoint and scopedRead==log.GetNextWaypointForMap
                and selectedRead==stock.GetSuperTrackedQuestID and epoch==nativePinPlacementRevision
                and lastPublished==saved and state==job and job.path==path and job.source==prior
                and expect(maps.GetBestMapForUnit,from.map,"player") and expect(maps.HasUserWaypoint,false)
                and expect(AT.HasPriorityWaypoint,false) and expect(log.IsOnQuest,true,quest)
                and expect(AT.IsQuestTurnInNavigation,false,quest) and expect(log.ReadyForTurnIn,false,quest)
                and expect(AT.IsCompletedNativeQuestObjectivePoint,false,quest,target.map,target.x,target.y)
                and verifiedOutdoors() and not travelSuspension() and expect(UnitOnTaxi,false,"player")
                and expect(UnitInVehicle,false,"player") and expect(UnitIsDeadOrGhost,false,"player")
                and expect(IsSwimming,false) and expect(IsFlying,false) and expect(IsFalling,false)) then return false end
            local selectedOK,selected=pcall(selectedRead)
            if not selectedOK or not clean(selected) or (source=="selected" and selected~=quest)
                or (source=="watched" and ((selected~=nil and selected~=0) or not expect(log.GetNumQuestWatches,1)
                    or not expect(log.GetQuestIDForQuestWatchIndex,quest,1))) then return false end
            if not (markersCurrent() and (not confirmMarkers or markersCurrent()) and expect(log.IsOnQuest,true,quest)
                and expect(AT.IsQuestTurnInNavigation,false,quest) and expect(log.ReadyForTurnIn,false,quest)) then return false end
            -- Native marker reads can synchronously retire or change the
            -- actual quest owner. Confirm the final owner after those reads,
            -- not just before requesting the markers and new target list.
            local final,finalKind=safe(navRead)
            local finalQuest,finalNativeKind=safe(questRead)
            return finite(final) and final==quest and clean(finalKind) and finalKind==source
                and finite(finalQuest) and finalQuest==quest and clean(finalNativeKind) and finalNativeKind==source
                and state==job and job.path==path and job.source==prior and saved.source==prior and lastPublished==saved
                and epoch==nativePinPlacementRevision and character==AT.char and settings==AT.db
                and settings.enabled~=false and settings.showQuestRoute~=false and maps==C_Map and log==C_QuestLog and stock==C_SuperTrack
                and navRead==AT.GetWalkingNavigationID and questRead==AT.GetQuestNavigationID
                and goalRead==log.GetNextWaypoint and scopedRead==log.GetNextWaypointForMap and selectedRead==stock.GetSuperTrackedQuestID
                and not token.revoked and AT.nativeSelectedWatchedHandoff==token
        end
        local resolved,accepted
        pcall(function()
        if nativeCurrent() then
            resolved=currentTargets(quest,from.map,true)
            local point=resolved and #resolved.points==1 and resolved.points[1]
            if resolved and resolved==candidateCache and resolved.source==source and not (resolved.turnIn or resolved.stale or resolved.liveUnit or resolved.autoAuthority)
                and #resolved.backups==0 and resolved.key==saved.key and point and point.destinationEvidence=="native-objective"
                and exactDryRetryGoal(point,target) and expect(AT.CheckPublishedDryWalk,true,path,quest,from)
                and nativeCurrent(true) and resolved==candidateCache then
                saved.source,job.source=source,source
                accepted=true
            end
        end
        end)
        if AT.nativeSelectedWatchedHandoff==token then AT.nativeSelectedWatchedHandoff=nil end
        if not accepted and resolved and resolved==candidateCache then
            -- A reentrant native event/marker/owner change invalidates this
            -- just-read cache. Ordinary planning must freshly resolve it.
            candidateCache=nil
        end
    end
end

function AT.GetFocusedQuestWalkingPath(quest, from, width, height, diagnostic,X,Y,Z,W)
    if AT.IsTerrainWorldAllowed and AT.IsTerrainWorldAllowed()~=true then return nil,nil,"interior" end
    if not active(quest) or not goodPlace(from) or not (finite(width) and width > 0 and finite(height) and height > 0)
        or (quest~=WAYPOINT_ID and not AT.GetFocusedQuestRouteTargets) then
        AT.CancelQuestWalking()
        return nil,nil,"position"
    end
    if AT.EnsureTerrainLoaded and not (AT.IsTerrainLoaded and AT.IsTerrainLoaded()) then
        local suspended=travelSuspension()
        if suspended then return nil,nil,suspended end
        local ready,reason=AT.EnsureTerrainLoaded()
        if not ready then return nil,nil,reason or "loading" end
        if not active(quest) then return nil,nil,"position" end
    end
    if AT.ReadExplicit71427Route then
        local handled,path,pin,reason=AT.ReadExplicit71427Route(quest,from,X,Y,Z,W)
        if handled then return path,pin,reason end
    end
    local suspended=travelSuspension()
    if suspended then
        AT.CancelQuestWalking()
        return nil,nil,suspended
    end
    if AT.IsFactionWalkSegmentSafe then
        local clear,reason=AT.IsFactionWalkSegmentSafe(from,from)
        if not clear then
            AT.CancelQuestWalking()
            if clean(reason) and reason=="forward-gap" then return nil,nil,"forward-gap" end
            return nil,nil,"hostile_settlement"
        end
    end
    local saved=lastPublished
    local _,source=safe(AT.GetWalkingNavigationID)
    AT.TryRetainNativeSelectedWatchedWalk(saved,quest,from,source)
    -- An explicit owner can select the same quest ID during a queued
    -- solve. Its admissible candidates can differ even on the same chart.
    -- Revoke prior owner geometry before fetching the fresh candidates.
    if quest~=WAYPOINT_ID then
        if saved and saved.source~=nil and saved.source~=source then
            lastPublished,lastRouteProgress,saved=nil,nil,nil
        end
        if state and state.quest==quest and state.source~=source then clear() end
    end
    -- Do not hold or publish a route based on a different settlement
    -- policy, even if the coordinates and provider version are identical.
    if saved and saved.faction~=walkingFaction(saved.api) then
        if saved.target and saved.target.dunemaulSelected then
            saved.target.dunemaulSelected=nil
            local good=lastGoodTargets and lastGoodTargets.quest==5863 and lastGoodTargets.points[1]
            if good then good.dunemaulSelected=nil end
            if candidateCache then candidateCache.mutedDunemaul=nil end
        end
        lastPublished,lastRouteProgress,saved=nil,nil,nil
    end
    if state and state.faction~=walkingFaction(state.api) then clear() end
    -- A still-published native POI is not proof that its exact surveyed
    -- objective is still pending. Revoke only the path gated on that phase.
    if surveyPhaseExpired(saved and saved.path) or surveyPhaseExpired(state and (state.path or state.waitingPath)) then
        AT.CancelQuestWalking()
        saved=nil
    end
    local priorDunemaul=quest==5863 and saved and saved.quest==quest and saved.map==1446
        and saved.road==false and saved.nav=="NQTDB-dry-multiworld-faction-1" and not saved.turnIn
        and saved.target and saved.target.dunemaulSelected and saved.target or nil
    local cache, freshBackup = currentTargets(quest, from.map,nil,nil,priorDunemaul)
    -- A current ordinary quest marker can briefly disappear while credit
    -- changes. Do not launch a new terrain job or return the old path as
    -- current on the stale-cache gap: keep its solved job private until
    -- the native marker and ordinary target resolver positively recover.
    if saved and state and state.path==saved.path and not (state.cancel or state.waitingPath or saved.turnIn)
        and saved.quest==quest and saved.map==from.map and saved.source==source and saved.road==false
        and saved.target and saved.target.destinationEvidence=="native-objective" and not saved.remoteChart
        and (cache.stale or #cache.points==0) then
        local marker=safe(AT.GetOrdinaryCreditWalkMarkerState,saved.path,quest,from,saved.target)
        if clean(marker) and marker=="gap" and lastPublished==saved and state and state.path==saved.path then
            return nil,nil,"loading"
        end
        if clean(marker) and marker=="credit-conflict" and lastPublished==saved then
            AT.WithdrawNativeCreditPath(saved.path,quest,saved.target)
            return nil,nil,"objective_credit_changed"
        end
        if clean(marker) and marker=="gap-off-corridor" and lastPublished==saved and state and state.path==saved.path then
            clear()
            lastPublished,lastRouteProgress=nil,nil
            return nil,nil,"loading"
        end
        if clean(marker) and (marker=="current" or marker=="changed") then
            cache,freshBackup=currentTargets(quest,from.map,true,nil,priorDunemaul)
        end
    end
    local ready=from.selectedReadyPaint
    if ready and (cache.stale or not cache.turnIn or #cache.points~=1 or cache.liveUnit
        or not exactDryRetryGoal(cache.points[1],ready.goal) or safe(ready.current)~=true) then return nil,nil,"position" end
    if from.autoReadyBody and (cache.stale or not cache.turnIn or #cache.points~=1
        or not exactDryRetryGoal(cache.points[1],from.autoReadyBody)) then return nil,nil,"position" end
    local selectedExit=from.selectedTaxiPaint
    if from.autoExactExitGoal and (cache.stale or #cache.points~=1 or
        not exactDryRetryGoal(cache.points[1],from.autoExactExitGoal)
        or selectedExit and (cache.turnIn or safe(selectedExit.current)~=true)
        or not selectedExit and not cache.turnIn and not exactDryRetryGoal(cache.autoAuthority,from.autoExactExitGoal)) then
        return nil,nil,"position"
    end
    if from.autoColdGoal and (cache.stale or cache.turnIn or not exactDryRetryGoal(cache.autoAuthority,from.autoColdGoal)) then
        return nil,nil,"position"
    end
    if cache.autoAuthority and (saved or state) then
        local retirePublished=replacedAutoAuthority(quest,cache.autoAuthority,saved,saved and saved.target)
        local retirePending=replacedAutoAuthority(quest,cache.autoAuthority,state,state and state.best)
        if (retirePublished or retirePending) and ownAutoQuest(quest,"nearby") then
            -- A prior native endpoint can remain in the historical backup
            -- pool. That is not permission to keep the path with its old
            -- authority. An actual new solve may still verify a fallback.
            if retirePublished then lastPublished,lastRouteProgress,saved=nil,nil,nil end
            if retirePending then clear() end
        end
    end
    if quest==WAYPOINT_ID and cache.key=="W:" and state and state.from.map==from.map
        and (waypointMetadataGap(state,cache) or waypointReadGap(state)) then
        if pinChangedFloor(state) then AT.CancelQuestWalking() end
        return nil,nil,"loading"
    end
    -- A newly readable pin can coincide with the old destination even
    -- though the native/OpenMap reader was replaced. Do not reuse a path
    -- across that ownership boundary; transient gaps above are separate.
    if quest==WAYPOINT_ID and #cache.points>0 and saved and saved.quest==WAYPOINT_ID
        and not sameWaypointOwner(saved,cache) then
        lastPublished,lastRouteProgress,saved=nil,nil,nil
    end
    if quest==WAYPOINT_ID and saved and saved.path.surveyedNarrowOrigin
        and #cache.points==1 and saved.key==cache.key and sameWaypointOwner(saved,cache)
        and sameExactSurvey(saved.path.surveyedNarrowTarget,cache.points[1])
        and saved.faction==walkingFaction(saved.api) and leavesSurveyedNarrowOrigin(saved,from) then
        saved.path.surveyedNarrowOrigin,saved.path.surveyedNarrowTarget=nil,nil
        if state and state.path==saved.path then state.from=from end
    end
    if from.surveyedNarrowOrigin or saved and saved.path.surveyedNarrowOrigin
        or state and state.from.surveyedNarrowOrigin then
        local function same(p,target,owner)
            return p and from.surveyedNarrowOrigin and p.surveyedNarrowOrigin and sameExactSurvey(from,p)
                and #cache.points==1 and sameExactSurvey(target,cache.points[1]) and sameWaypointOwner(owner,cache)
        end
        if saved and not same(saved.path.surveyedNarrowOrigin,saved.path.surveyedNarrowTarget,saved) then
            lastPublished,lastRouteProgress,saved=nil,nil,nil
        end
        if state and not same(state.from,state.best,state) then clear() end
    end
    -- Native objective credit can land inside the sampling interval even
    -- with a healthy player position. Drop only a proven completed target,
    -- and never reuse it while the fresh remaining-objective query runs.
    local published=saved and saved.quest==quest and saved.map==from.map and (saved.turnIn and saved.primary or saved.target)
    local queued=state and state.quest==quest and state.from.map==from.map and (state.turnIn and state.primaryTargets and state.primaryTargets[1] or state.best)
    local retiredPublished=quest~=WAYPOINT_ID and superseded(quest,cache.turnIn,published)
    local retiredQueued=quest~=WAYPOINT_ID and not retiredPublished and queued~=published and superseded(quest,cache.turnIn,queued)
    if retiredPublished or retiredQueued then
        local owner,goal
        if retiredPublished then owner,goal=saved,published else owner,goal=state,queued end
        local primary=not cache.turnIn and owner and not owner.road
            and exactDryRetryGoal(owner.autoAuthority,goal) and owner.autoAuthority or nil
        AT.CancelQuestWalking()
        cache=currentTargets(quest,from.map,true)
        if primary then rememberPostCredit(cache,primary) end
        saved=nil
    end
    if saved and saved.path.signedAlternative then
        local _,source=AT.GetWalkingNavigationID()
        local onQuest=safe(C_QuestLog and C_QuestLog.IsOnQuest,quest)
        if saved.key~=cache.key or source=="guide" or source=="waypoint" or not clean(onQuest) or onQuest~=true
            or not AT.IsBundledSignedObjectiveAlternativeCurrent(saved.path,from) then
            lastPublished,lastRouteProgress,saved=nil,nil,nil
        end
    end
    if saved and publishedPinChangedFloor(saved,quest,from.map) then
        AT.ReplanQuestWalking(saved.path)
        saved=nil
    end
    -- A native pin solve can spend several seconds on cooperative work
    -- before its next result. Retire the old-floor job as soon as the
    -- new floor is known instead of waiting for that callback or timeout.
    if not saved and quest==WAYPOINT_ID and state and state.cancel
        and state.quest==quest and state.from.map==from.map and state.key==cache.key then
        local now=time()
        local checked=state.pendingFloorAt or state.started
        if finite(now) and (now<checked or now-checked>=.25) then
            state.pendingFloorAt=now
            if pinChangedFloor(state) then clear() end
        end
    end
    if saved and ((saved.path.durotarFloorArc or saved.path.teldrassilFloorArc)
            and safe(AT.IsCertifiedCoastArcCurrent,saved.path,from)~=true
        or saved.path.freewindApproach and safe(AT.IsFreewindWalkStageCurrent,saved.path,from)~=true
        or saved.path.gromgolApproach and safe(AT.IsGromgolWalkStageCurrent,saved.path,from)~=true) then
        AT.CancelQuestWalking()
        saved=nil
    end
    if saved and AT.IsMeasuredFloorOriginCurrent and not AT.IsMeasuredFloorOriginCurrent(saved.path,from) then
        AT.CancelQuestWalking()
        saved=nil
    end
    if quest==WAYPOINT_ID and saved and state and state.path==saved.path and not state.cancel
        and saved.key~=cache.key and canCarryNativeGoalChart(saved,from,cache) then
        local target=cache.points[1]
        saved.key,saved.target=cache.key,target
        saved.rawPin,saved.nativeProjection=cache.rawPin,cache.nativeProjection
        bindSolvedNativeGoal(state,cache)
        return saved.path,target,"routed"
    end
    -- Keep the solved path while its destination is unchanged. The
    -- renderer checks cross-track distance before continuing or replanning.
    -- Rechecking terrain availability under the player every tick used to
    -- swap between the graph and direct bearing at tile seams/off-mesh.
    if saved and saved.quest==quest and saved.map==from.map and saved.turnIn==cache.turnIn
        and #cache.points>0 and (saved.key==cache.key or includesTarget(cache,saved.target)) then
        -- This receipt is for the explicit report only. A cache hit
        -- or a changed backup is intentionally not positive evidence.
        if type(diagnostic)=="table" and freshBackup==true and quest~=WAYPOINT_ID
            and not (cache.stale or cache.turnIn) and saved.path.observedApproach==true
            and not saved.path.nearbyApproach and saved.path.roadAware==false
            and #cache.points==1 and #cache.backups<=64 and cache.key==saved.key
            and goodPlace(saved.target) and saved.target.map==from.map
            and cache.points[1].map==from.map and not exactDryRetryGoal(cache.points[1],saved.target) then
            for _,p in ipairs(cache.backups) do
                if exactDryRetryGoal(p,saved.target) then
                    diagnostic.recordedBackup={quest=quest,path=saved.path,target=saved.target,native=cache.points[1],
                        character=AT.char,settings=AT.db,maps=C_Map}
                    break
                end
            end
        end
        return saved.path,saved.target,"routed",AT.CanUseExactObjectPointArrival(saved,cache,from),AT.ReadStockStaticItemPointArrival(saved,cache,from)
    end
    local directAudit=type(diagnostic)=="table" and quest==WAYPOINT_ID and #cache.points==1 and cache.nativeOwner
        and not cache.openOwner and not cache.nativeProjection and cache.directManualRaw
        and cache.nativeRawChart==cache.directManualRaw.map and not cache.stale
    local api,nav,road,why,unverified=apiForWalking(from,quest,nil,cache.key,cache.points,cache,directAudit)
    if not api then
        if not why and from.map==1453 and AT.WalkSW71542 and not cache.stale
            and not cache.turnIn and not cache.liveUnit and #cache.points==1
            and cache.points[1].map==1453 and not from.manualTaxiPaint and not from.autoExactExitGoal
            and not from.autoReadyBody and not from.autoColdGoal and not from.surveyedNarrowOrigin
            and (quest>0 or quest==WAYPOINT_ID and cache.nativeOwner and not cache.openOwner
                and not cache.nativeProjection and cache.nativeRawChart==1453 and cache.directManualRaw) then
            local handled,path,goal,reason=AT.WalkSW71542(quest,from,width,height,cache.points[1])
            if handled then
                clear()
                lastPublished,lastRouteProgress=nil,nil
                return path,goal,reason
            end
        end
        local carried,target,status=carryCenterline(quest,from,width,height)
        if carried then return carried,target,status end
        clear()
        lastPublished=nil
        -- Only a presently held objective, after both ordinary providers
        -- decline, can use the already-signed local alternative. Dense lists
        -- preserve only the authoritative typed location, not a bigger scan
        -- of unsigned alternatives. Cache refusals for the same sample.
        if not why and not cache.turnIn and not cache.stale and #cache.points>=2 and #cache.points<=256
            and AT.GetBundledSignedObjectiveAlternative then
            local _,source=AT.GetWalkingNavigationID()
            local attempted=lastSignedRefusal
            local now=time()
            local side=safe(UnitFactionGroup,"player")
            local currentSide=clean(side) and (side=="Alliance" or side=="Horde")
            local knownTime=finite(now) and now>0
            local px,py,pz,world=safe(UnitPosition,"player")
            local hasFloorSample=finite(px) and finite(py) and finite(pz) and finite(world)
            -- A refusal on one floor is not evidence about the same map XY on another.
            local repeatRefusal=currentSide and knownTime and hasFloorSample and attempted
                and now>=attempted.at and now-attempted.at<2
                and attempted.quest==quest and attempted.map==from.map and attempted.key==cache.key
                and attempted.side==side and attempted.x==from.x and attempted.y==from.y
                and attempted.px==px and attempted.py==py and attempted.pz==pz and attempted.world==world
            local onQuest=safe(C_QuestLog and C_QuestLog.IsOnQuest,quest)
            if quest>0 and source~="guide" and source~="waypoint" and clean(onQuest) and onQuest==true
                and not repeatRefusal then
                lastSignedRefusal=nil
                local path,point
                if #cache.points<=8 then path,point=AT.GetBundledSignedObjectiveAlternative(from,cache.points)
                elseif AT.GetBundledPairedSignedObjectiveAlternative then
                    path,point=AT.GetBundledPairedSignedObjectiveAlternative(quest,from,cache.points)
                end
                if path then
                    lastPublished={path=path,target=point,quest=quest,source=source,map=from.map,key=cache.key,turnIn=false}
                    return path,point,"routed"
                end
                if currentSide and knownTime and hasFloorSample then
                    lastSignedRefusal={quest=quest,map=from.map,key=cache.key,side=side,x=from.x,y=from.y,
                        px=px,py=py,pz=pz,world=world,at=now}
                end
            end
        end
        if directAudit and unverified=="71427" and not why then
            diagnostic.build,diagnostic.raw=unverified,cache.directManualRaw
            diagnostic.owner,diagnostic.epoch=cache.nativeOwner,nativePinPlacementRevision
        end
        return nil,nil,why or "provider_missing"
    end
    if #cache.points == 0 then
        clear()
        lastPublished=nil
        return nil,nil,"objective_missing"
    end
    local now = time()
    if lastPublished and (lastPublished.quest~=quest or lastPublished.turnIn~=cache.turnIn
        or lastPublished.api~=api or lastPublished.nav~=nav
        or (lastPublished.key~=cache.key and not includesTarget(cache,lastPublished.target))) then
        lastPublished=nil
    end
    if lastPublished and lastPublished.map~=from.map then
        if not road and state and state.path==lastPublished.path
            and not state.cancel and (canCarryRouteBoundary(from,now)
                or canCarryProvenWaypointSeam(lastPublished,from,cache,now)
                or AT.CanCarryCurrentStrictSeam(lastPublished,from,cache,now,api,nav)) then
            -- A verified dry origin and unchanged destination can keep its
            -- already-planned suffix when only the UI map changes.
            state.from,state.width,state.height=from,width,height
            -- The active endpoint was revalidated above. A chart-specific POI
            -- can enter/leave the candidate list without changing this walk.
            state.key,lastPublished.key=cache.key,cache.key
            lastPublished.map=from.map
        else
            lastPublished=nil
        end
    end
    if state then
        local old = state.from
        local dx, dy = (from.x-old.x)*width, (from.y-old.y)*height
        local limit = state.cancel and 160 or REPLAN_YARDS
        local moved=dx*dx+dy*dy>limit*limit
        local recent=lastRouteProgress
        if moved and state.path and recent and recent.path==state.path
            and recent.from.map==from.map and now>=recent.at and now-recent.at<=1.2 then
            local px,py=(from.x-recent.from.x)*width,(from.y-recent.from.y)*height
            if px*px+py*py<=18^2 then moved=false end
        end
        local changed=state.key~=cache.key
        if changed and state.waitingPath and not moved and state.api==api and state.nav==nav
            and carryWaitingManualChart(state,from,cache,now) then changed=false end
        local keepPending=changed and state.cancel and not state.path and not state.waitingPath
            and quest==WAYPOINT_ID and state.quest==quest and old.map==from.map and not moved
            and state.api==api and state.nav==nav and not pinChangedFloor(state)
            and canCarryNativeGoalChart(state,from,cache,nil,true)
        -- A matching chart observation is not a new target. Keep the
        -- old job's inputs until its returned endpoint is also verified.
        if state.quest ~= quest or old.map ~= from.map or state.api ~= api or state.nav ~= nav
            or (changed and not keepPending) or moved
            or (quest==WAYPOINT_ID and not sameWaypointOwner(state,cache))
            -- Stop a silent job, not a long search still consuming bounded frames.
            or (state.cancel and now - (state.lastWork or state.started) > 35)
            or (state.retry and (now >= state.retry or not sameRetryFaction(state.backoff,state.api)
                or not sameFailedStart(state.backoff,from,cache.key) or retriesProjection(state.backoff,cache,now)
                or (#cache.points==1 and retriesAutoProjection(state.backoff,from,cache.points[1],cache,true))
                or readyDryRetry(state.backoff,from,#cache.points==1 and cache.points[1],cache))) then clear() end
    end
    if not state and not cache.stale then
        local turnIn=cache.turnIn
        local originZ,originWorld,originWorldX,originWorldY=currentFloorSample()
        local _,source=safe(AT.GetWalkingNavigationID)
        local remote
        -- A resolved static hand-in also needs a current destination
        -- chart. A loading inverse is not an off-mesh terrain result.
        -- A native continent/world hit can resolve the child before
        -- that zone's scoped inverse is ready. Treat that gap like a
        -- direct pin on the same chart, retaining the original owner.
        local projection=cache.nativeProjection
        local overview=projection and projection.source=="native" and cache.rawPin
            and (cache.nativeRawChart==1414 or cache.nativeRawChart==1415 or cache.nativeRawChart==947)
            and cache.rawPin.map==cache.nativeRawChart and rawequal(projection.nativeOwner,cache.nativeOwner)
            and exactDryRetryGoal(projection.child,cache.points[1])
        if not road and #cache.points==1 and #cache.backups==0 and cache.points[1].map~=from.map
            and (not turnIn and (quest==WAYPOINT_ID and cache.nativeOwner and not cache.openOwner
                and (overview or not projection and cache.nativeRawChart==cache.points[1].map)
                or quest>0 and (source=="selected" or source=="watched" or source=="hud" or source=="order"))
                or turnIn and quest>0 and not cache.liveUnit and (source=="turn-in" or source=="hud")) then
            local world=nav=="NQTDB-world0-71542-strict-1" and 0 or nav=="NQTDB-world1-71542-strict-1" and 1
            if world then
                remote=AT.ReadRemoteDryChart(cache.points[1],world)
                if remote==false then return nil,nil,"projection" end
                if remote==nil and (source=="order" or safe(AT.CaptureCurrentDirectQuestOwner,quest,source)) then
                    local destination=cache.points[1].map
                    local chart=safe(C_Map and C_Map.GetMapInfo,destination)
                    -- A normal foreign outdoor chart cannot lend this
                    -- continent's dry graph an unsupported parent or
                    -- other missing proof. Keep capital/instance special
                    -- handling and the separate transit resolver intact.
                    local kind=clean(chart) and type(chart)=="table" and rawget(chart,"mapType")
                    if finite(kind) and kind==(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
                        and not (destination>=1453 and destination<=1458) then return nil,nil,"projection" end
                end
            end
        end
        local newJobID=clear()
        state = {quest=quest, source=source, routeJobID=newJobID, from=from, api=api, nav=nav, targets=cache.points, backups=cache.backups, key=cache.key, turnIn=turnIn,
            remoteChart=remote,
            started=now, phase=0, road=road,width=width,height=height,primaryTargets=cache.points,faction=walkingFaction(api),
            originZ=originZ,originWorld=originWorld,originWorldX=originWorldX,originWorldY=originWorldY,
            nativeOwner=cache.nativeOwner,openOwner=cache.openOwner,nativeRawChart=cache.nativeRawChart,
            rawPin=cache.rawPin,nativeProjection=cache.nativeProjection,autoAuthority=cache.autoAuthority,
            firstSwitchPOI=cache.firstSwitchPOI,firstNativeReady=cache.firstNativeReady}
        if quest==WAYPOINT_ID and cache.nativeOwner and not cache.openOwner then
            state.current71542PinPaint=safe(AT.CaptureCurrent71542NativePinPaint,state,cache)
        end
        local nativeRestart=cache.directManualRaw
        if quest==WAYPOINT_ID and source=="waypoint" and not road and nativeRestart
            and cache.nativeOwner and not cache.openOwner and not cache.nativeProjection
            and cache.nativeRawChart==nativeRestart.map
            and finite(originZ) and finite(originWorldX) and finite(originWorldY)
            and not (from.surveyedNarrowOrigin or from.manualTaxiPaint or from.coldCapitalSource)
            and ((originWorld==1 and ((from.map==1444 and nativeRestart.map==1443)
                    or (from.map==1443 and nativeRestart.map==1444)
                    or (from.map==1441 and nativeRestart.map==1446)
                    or (from.map==1446 and nativeRestart.map==1441)
                    or (from.map==1411 and nativeRestart.map==1413)
                    or (from.map==1413 and nativeRestart.map==1411)))
                or (originWorld==0 and ((from.map==1425 and nativeRestart.map==1424)
                    or (from.map==1429 and nativeRestart.map==1436)
                    or (from.map==1437 and nativeRestart.map==1417)))) then
            state.surveyedChartRaw={map=nativeRestart.map,x=nativeRestart.x,y=nativeRestart.y}
        end
        if quest==WAYPOINT_ID and not road and (from.map==1442 or from.map==1445 or from.map==1444)
            and cache.nativeOwner and not cache.openOwner and not cache.nativeProjection
            and cache.nativeRawChart==from.map and nativeRestart and nativeRestart.map==from.map then
            state.directRestartRaw={map=nativeRestart.map,x=nativeRestart.x,y=nativeRestart.y}
            state.directRestartEpoch=nativePinPlacementRevision
        end
        if not road and source=="guide" and not turnIn and #cache.points==1 and cache.points[1].map==from.map then
            local reader=AT.CaptureLevelGuideJourneyWalk
            local _,build=safe(GetBuildInfo)
            state.guideController=safe(reader,quest,cache.points[1])
            if not state.guideController then
                reader=AT.CaptureLevelGuideSearchWalk
                state.guideController=safe(reader,quest,cache.points[1])
                state.guideSearch=type(state.guideController)=="function"
            end
            state.guideReader=reader
            if state.guideController then
                state.guideScope={character=AT.char,settings=AT.db,maps=C_Map,atlas=AT.NQTDB,
                    build=build,epoch=nativePinPlacementRevision}
            end
        end
        if not road and (source=="selected" or source=="watched") and not turnIn
            and #cache.points==1 and cache.points[1].map==from.map then
            local receipt=source=="watched" and AT.CaptureOpenMapNativeWatchedScope or AT.CaptureOpenMapNativeSelectedScope
            state.explicitOpenMapObjective=safe(receipt,quest)
        end
        if not road and #cache.points==1 and (source=="hud" or source=="turn-in") then
            if turnIn and cache.points[1].map==from.map then
                local epoch=nativePinPlacementRevision
                state.explicitOpenMapReady=safe(AT.CaptureExplicitOpenMapReadyScope,quest,cache.points[1],source=="turn-in")
                if state.explicitOpenMapReady and state.explicitOpenMapReady.awaitingNative then
                    state.explicitOpenMapReady.solveEpoch=epoch
                end
            elseif not turnIn and source=="hud" then
                state.explicitOpenMapObjective=safe(AT.CaptureExplicitOpenMapObjectiveScope,quest)
            end
        end
        if quest==WAYPOINT_ID and not road and cache.nativeProjection and cache.rawPin
            and (cache.nativeOwner or cache.openOwner) and C_Map
            and (cache.rawPin.map==947 or cache.rawPin.map==1414 or cache.rawPin.map==1415) then
            local _,build=safe(GetBuildInfo)
            if clean(build) and (build=="71139" or build=="71309" or build=="71346") then
                state.waitingManualChart={owner=AT.char,settings=AT.db,maps=C_Map,build=build,
                    body=UnitPosition,best=C_Map.GetBestMapForUnit,position=C_Map.GetPlayerMapPosition,
                    city=C_Map.IsCityMap,epoch=nativePinPlacementRevision,
                    resolvedAt=(cache.openOwner or cache.nativeOwner).lastResolvedAt}
            end
        end
        -- Only capture a receipt for an ordinary, literal outdoor pin on
        -- this chart. All positive native reads happen once after its async
        -- solve; hidden/overview/quest/taxi and steady-state paths stay put.
        local raw=cache.directManualRaw
        local crossFirst=raw and raw.map~=from.map and not cache.nativeProjection
            and (cache.nativeOwner and not cache.openOwner and cache.nativeRawChart==raw.map
                or cache.openOwner and not cache.nativeOwner and cache.nativeRawChart==nil)
        if quest==WAYPOINT_ID and not road and (cache.nativeOwner or cache.openOwner)
            and not (from.manualTaxiPaint or from.surveyedNarrowOrigin or from.coldCapitalSource or from.autoReadyBody)
            and raw and #cache.points==1 and (raw.map==from.map or crossFirst) and C_Map then
            local _,build=safe(GetBuildInfo)
            if clean(build) and (build=="71139" or build=="71309" or build=="71346") then
                local maps=C_Map
                state.manualFirstPaint={character=AT.char,db=AT.db,maps=maps,epoch=nativePinPlacementRevision,
                    build=build,body=UnitPosition,best=maps.GetBestMapForUnit,position=maps.GetPlayerMapPosition,
                    info=maps.GetMapInfo,forward=maps.GetWorldPosFromMapPos,inverse=maps.GetMapPosFromWorldPos,
                    city=maps.IsCityMap,pinRead=maps.GetUserWaypoint,pinHas=maps.HasUserWaypoint,vector=CreateVector2D,
                    ground=AT.IsRecoveredWaypointOriginGround,endpoint=AT.IsBundledColdOutdoorPin,
                    step=not crossFirst and AT.IsReciprocalWaypointSeamStep or nil,
                    cell=AT.IsBundledRawStockWaypointCell,atlas=AT.NQTDB,hit=maps.GetMapInfoAtPosition}
                if crossFirst then
                    local r=state.manualFirstPaint
                    local worlds=r.atlas and r.atlas.RouteWorlds
                    local terrain=worlds and worlds[state.originWorld]
                    local api,addon=OpenMapAPI,OpenMap
                    local resolver,mod,read
                    if clean(addon) and type(addon)=="table" then
                        resolver=addon.GetModule
                        mod=safe(resolver,addon,"worldmap",true)
                        if clean(mod) and type(mod)=="table" then read=mod.WaypointPoint end
                    end
                    if terrain and terrain.tiles and clean(addon) and clean(api) and (addon==nil and api==nil and cache.nativeOwner
                        or clean(api) and type(api)=="table" and finite(api.version) and api.version>=7
                            and clean(api.major) and api.major==1 and clean(mod) and type(mod)=="table"
                            and clean(read) and type(read)=="function") then
                        r.crossing,r.crossWorlds,r.crossTerrain,r.crossTiles=true,worlds,terrain,terrain.tiles
                        r.crossAddon,r.crossAPI,r.crossResolver,r.crossModule,r.crossWaypoint=addon,api,resolver,mod,read
                        r.crossRead,r.crossNoncompeting=AT.GetManualTaxiWalkingPin,AT.IsNoncompetingOpenMapNativePin
                    else state.manualFirstPaint=nil end
                end
            end
        end
        local prior=providerBackoff[api]
        if prior and now<prior.untilTime and not road and #cache.points==1 and prior.quest==quest
            and prior.key==cache.key and retriesAutoProjection(prior,from,cache.points[1],cache,true) then
            state.autoProjectionRetry=prior.autoProjection
            state.autoProjectionRetry.started=true
        end
        if prior and now<prior.untilTime and not road and #cache.points==1 then
            local ready=readyDryRetry(prior,from,cache.points[1],cache)
            if ready and not ready.started then state.dryRetry,ready.started=ready,true end
        end
        if #cache.points==1 and (turnIn or quest==WAYPOINT_ID)
            and (from.autoReadyBody or from.autoExactExitGoal or #cache.backups==0 or type(api.WalkBestPath)~="function") then
            state.best=cache.points[1]
            requestPath(state)
        elseif type(api.WalkBestPath)=="function" then
            chooseWalkingPath(state)
        else
            estimateNext(state, 1)
        end
    end
    if state and state.waitingPath and not cache.stale then
        state.path,state.waitingPath=state.waitingPath,nil
    end
    if state and state.path and (not lastPublished or lastPublished.path~=state.path) then
        -- A floor can change at the same XY during a cooperative solve.
        if pinChangedFloor(state) or state.path.measuredFloorOrigin and AT.IsMeasuredFloorOriginCurrent
            and not AT.IsMeasuredFloorOriginCurrent(state.path,from) then
            AT.CancelQuestWalking()
            return nil,nil,"replan"
        end
        if state.dryRetry then
            local ready=state.dryRetry
            local grounded=safe(ready.current)==true
            if grounded and quest~=WAYPOINT_ID then
                local live=currentTargets(quest,from.map,true)
                grounded=live.key==state.key and #live.points==1
                    and exactDryRetryGoal(ready.target,state.best)
                    and exactDryRetryGoal(ready.target,live.points[1])
                    and ownsAutoDryPoint(quest,ready.target,live)
            end
            ready.finished,ready.current=true,nil
            if not grounded then
                state.path=nil
                fail(state,"offmesh")
                return nil,nil,"offmesh"
            end
        end
        local first=state.firstSwitchPOI
        if first and first.latePose then
            -- Stock can withdraw an objective after the callback but
            -- before either renderer reads this first solved geometry.
            if not firstSwitchStillCurrent(first,cache) then
                rejectLatePoseCache(cache,first)
                clear()
                return nil,nil,"replan"
            end
            state.firstSwitchPOI=nil
            if cache.firstSwitchPOI==first then cache.firstSwitchPOI=nil end
        end
        local firstReady=state.firstNativeReady
        if firstReady then
            local confirmed,awaiting=safe(AT.ConfirmFirstNativeReadyRoute,firstReady)
            if confirmed~=true then
                clear()
                candidateCache,lastGoodTargets=nil,nil
                return nil,nil,awaiting==true and "turnin_missing" or "replan"
            end
            -- Ordinary same-route redraws no longer need this first-paint proof.
            state.firstNativeReady=nil
            if candidateCache and candidateCache.firstNativeReady==firstReady then candidateCache.firstNativeReady=nil end
            if lastGoodTargets and lastGoodTargets.firstNativeReady==firstReady then lastGoodTargets.firstNativeReady=nil end
        end
        lastPublished={path=state.path,target=state.best,primary=state.turnIn and state.primaryTargets[1] or nil,quest=quest,source=state.source,map=from.map,key=cache.key,turnIn=cache.turnIn,api=api,nav=nav,faction=state.faction,
            remoteChart=state.remoteChart,readyNativeReceipt=state.readyNativeReceipt,
            startedWithoutFloor=quest==WAYPOINT_ID and state.originZ==nil or nil,
            nativeOwner=state.nativeOwner,openOwner=state.openOwner,nativeRawChart=state.nativeRawChart,
            rawPin=state.rawPin,nativeProjection=state.nativeProjection,road=state.road,autoAuthority=state.autoAuthority}
        if state.readyNativeReceipt and safe(state.readyNativeReceipt.current)==true then
            AT.currentExplicitReadyRecipient=state.readyNativeReceipt
        end
        if quest==WAYPOINT_ID and state.road==false and state.best then
            if state.nativeRawChart==1414 or state.nativeRawChart==1415 then
                lastPublished.stockOverview=safe(AT.CaptureNativeOverviewSeamAuthority,lastPublished)
            end
            local open=state.openOwner and not state.nativeOwner and state.nativeRawChart==nil
                and exactDryRetryGoal(cache.directManualRaw,state.best) and exactDryRetryGoal(state.openOwner,state.best)
                and rawequal(state.openOwner,openMapWalkOwner) and not state.nativeProjection
            local stock=state.nativeOwner and not state.openOwner and state.nativeRawChart==state.best.map
            if open or stock then
                local maps=C_Map
                local _,build=safe(GetBuildInfo)
                if maps and clean(build) and (build=="71139" or build=="71309" or build=="71346") then
                    local token={maps=maps,db=AT.db,character=AT.char,build=build,
                        best=maps.GetBestMapForUnit,pose=maps.GetPlayerMapPosition,info=maps.GetMapInfo,
                        forward=maps.GetWorldPosFromMapPos,inverse=maps.GetMapPosFromWorldPos,
                        body=UnitPosition,vector=CreateVector2D,has=maps.HasUserWaypoint,get=maps.GetUserWaypoint}
                    -- Keep immutable geometry for this one prospective
                    -- stationary best-map gap. No additional solve or cast.
                    local points,costs=state.path.waypoints,state.path.cumulativeYards
                    local n=type(points)=="table" and #points or 0
                    local last=n>=2 and points[n]
                    local ordinaryManual=state.from.map==state.best.map
                        and safe(AT.IsActiveTownServiceWaypoint,state.best)==false
                    if ordinaryManual and n>=2 and n<=128 and clean(last) and goodPlace(last) and last.map==state.best.map
                        and (math.abs(last.x-state.best.x)>.000001 or math.abs(last.y-state.best.y)>.000001)
                        and clean(costs) and type(costs)=="table" and #costs==n
                        and finite(state.path.yards) and costs[n]==state.path.yards
                        and not (state.path.verifiedDryFeeder or state.path.coldForwardWaypoint
                            or state.path.continentProjectionCarrier or state.path.openMapCrossZoneProjection
                            or state.path.measuredFloorOrigin or state.path.surveyedNarrowOrigin
                            or state.path.questSurveyPhase or state.path.signedAlternative or state.path.caveStaging
                            or state.path.nearbyApproach or state.path.observedApproach or state.path.verifiedTurnInApproach
                            or state.path.durotarFloorArc or state.path.teldrassilFloorArc
                            or state.path.gromgolApproach or state.path.freewindApproach) then
                        local a=AT.NQTDB
                        local worlds=a and a.RouteWorlds
                        local w=state.originWorld
                        local terrain=worlds and (w==0 or w==1) and worlds[w]
                        if terrain and terrain.tiles then
                            local trace={}
                            for i=1,n do
                                local p,d=points[i],costs[i]
                                if not (clean(p) and goodPlace(p) and (p.map==state.from.map or p.map==state.best.map)
                                    and finite(d) and d>=0 and (i==1 or d>=costs[i-1])) then break end
                                trace[i]={p,p.map,p.x,p.y,d}
                            end
                            if #trace==n then
                                token.cellTail={atlas=a,worlds=worlds,terrain=terrain,tiles=terrain.tiles,city=maps.IsCityMap,
                                    endpoint=AT.IsBundledColdOutdoorPin,cell=AT.IsBundledRawStockWaypointCell,ground=AT.IsRecoveredWaypointOriginGround,
                                    points=points,costs=costs,yards=state.path.yards,trace=trace,epoch=nativePinPlacementRevision}
                            end
                        end
                    end
                    if stock then
                        local owner=state.nativeOwner
                        if ordinaryManual and owner.epoch==nativePinPlacementRevision and not state.nativeProjection
                            and exactDryRetryGoal(cache.directManualRaw,state.best)
                            and exactDryRetryGoal(owner.placement,cache.directManualRaw)
                            and rawequal(owner,cache.nativeOwner) then
                            local direct=cache.directManualRaw
                            token.pinPriorityEpoch,token.buildReader=nativePinPlacementRevision,GetBuildInfo
                            token.pinMap,token.pinX,token.pinY=direct.map,direct.x,direct.y
                        end
                        lastPublished.stationaryStock=token
                        if token.cellTail and clean(maps.GetUserWaypointPositionForMap)
                            and type(maps.GetUserWaypointPositionForMap)=="function"
                            and exactDryRetryGoal(cache.directManualRaw,state.best)
                            and rawequal(state.nativeOwner,cache.nativeOwner) then
                            token.scopedPin={map=state.best.map,x=state.best.x,y=state.best.y,
                                reader=maps.GetUserWaypointPositionForMap,owner=state.nativeOwner}
                        end
                        local service=safe(AT.GetConfirmedTownServiceNativeWaypoint)
                        if clean(service) and goodPlace(service) and exactDryRetryGoal(service,state.best)
                            and state.from.map==service.map and (state.originWorld==0 or state.originWorld==1) then
                            token.service,token.world=service,state.originWorld
                            lastPublished.townPaint=token
                        end
                    else
                        token.open,token.epoch,token.module,token.reader=state.openOwner,nativePinPlacementRevision,openMapOwner,openMapReader
                        token.api,token.addon,token.resolver=OpenMapAPI,OpenMap,openMapResolverSeen
                        local atlas=AT.NQTDB
                        local worlds=atlas and atlas.RouteWorlds
                        local terrain=worlds and finite(state.originWorld) and worlds[state.originWorld]
                        if terrain then
                            token.atlas,token.worlds,token.terrain,token.tiles=atlas,worlds,terrain,terrain.tiles
                            token.components,token.hazards=atlas.DryComponents,atlas.FactionSettlementHazards
                            token.city,token.ground,token.endpoint=maps.IsCityMap,AT.IsRecoveredWaypointOriginGround,AT.IsBundledColdOutdoorPin
                            token.pinProof=AT.GetDirectOpenMapWalkProjectionOwner
                            lastPublished.stationaryOpen=token
                        end
                    end
                end
            end
        end
        local objectiveProof=not state.turnIn and exactDryRetryGoal(state.autoAuthority,state.best)
        local readyProof=state.turnIn and not cache.liveUnit and #cache.points==1
            and not state.path.nearbyApproach and not state.path.verifiedTurnInApproach
            and exactDryRetryGoal(state.primaryTargets[1],state.best)
        if quest==98407 and state.path.measuredFloorOrigin and state.faction==1 and state.originWorld==0
            and not state.road and readyProof then
            local proof=state.measuredReadyController
            if proof==nil then
                local p,a,goal=state.path,AT.NQTDB,state.best
                local _,build=safe(GetBuildInfo)
                local rows=a and a.Q1WitnessOrigins and a.Q1WitnessOrigins[196815]
                local terrain=a and a.RouteWorlds and a.RouteWorlds[0]
                local points,dist=p.waypoints,p.cumulativeYards
                local function worldForWalkingPoint(q)
                    local w,v=safe(C_Map.GetWorldPosFromMapPos,q.map,safe(CreateVector2D,q.x,q.y))
                    local x,y
                    if clean(v) and v then x,y=safe(v.GetXY,v) end
                    return w,x,y
                end
                local world,px,py=worldForWalkingPoint(goal)
                local endpoint=AT.IsBundledColdOutdoorPin
                proof=false
                if build=="71139" and goal.map==1433 and rows and rawequal(rows[1],p.measuredFloorOrigin)
                    and terrain and terrain.tiles and #points>=2 and #points<=128 and #points==#dist
                    and world==0 and finite(px) and finite(py)
                    and safe(endpoint,goal,world)==true
                    and safe(AT.IsBundledRawStockWaypointCell,points[#points],world,px,py)==true then
                    local trace={}
                    for i,q in ipairs(points) do
                        local w,x,y=worldForWalkingPoint(q)
                        if not (w==0 and finite(x) and finite(y) and q.map==1433 and finite(dist[i])) then break end
                        trace[i]={q,q.map,q.x,q.y,dist[i],x,y}
                    end
                    if #trace==#points then
                        proof={path=p,points=points,distances=dist,yards=p.yards,trace=trace,witness=rows[1],
                            goal={map=1433,x=goal.x,y=goal.y},goalX=px,goalY=py,atlas=a,worlds=a.RouteWorlds,terrain=terrain,tiles=terrain.tiles,
                            maps=C_Map,log=C_QuestLog,stock=C_SuperTrack,character=AT.char,settings=AT.db}
                    end
                end
                state.measuredReadyController=proof
            end
            lastPublished.measuredReadyController=proof or nil
        end
        local explicitProof=type(state.explicitOpenMapObjective)=="function" and not state.turnIn
            and not cache.stale and #cache.points==1 and #state.primaryTargets==1
            and exactDryRetryGoal(state.primaryTargets[1],state.best)
            and exactDryRetryGoal(cache.points[1],state.best) and safe(state.explicitOpenMapObjective)==true
        local explicitReady=readyProof and state.explicitOpenMapReady
        if explicitReady and explicitReady.awaitingNative and explicitReady.solveEpoch~=nativePinPlacementRevision then
            explicitReady=nil
        end
        if not state.road and (objectiveProof or readyProof or explicitProof) then
            -- Only remember the original build, character and atlas of
            -- the ordinary path. This is not a native marker or new authority.
            local atlas,world=AT.NQTDB,state.originWorld
            local worlds=atlas and atlas.RouteWorlds
            local terrain=worlds and (world==0 or world==1) and worlds[world]
            if terrain and terrain.tiles then
                local _,build=safe(GetBuildInfo)
                if clean(build) and (build=="71139" or build=="71309" or build=="71346") then
                    local issued={build=build,atlas=atlas,worlds=worlds,world=world,terrain=terrain,tiles=terrain.tiles}
                    if objectiveProof then lastPublished.autoController=issued end
                    if explicitProof or readyProof then
                        issued.owner={generation=warmNativeGeneration,owner=AT.char,settings=AT.db,maps=C_Map,
                            log=C_QuestLog,stock=C_SuperTrack,side=state.faction==1 and "Alliance" or state.faction==2 and "Horde"}
                        if explicitProof then
                            issued.current=state.explicitOpenMapObjective
                            if state.source=="selected" then lastPublished.nativeSelectedController=issued
                            elseif state.source=="watched" then
                                -- Snapshot the verified solver output once. Opening a
                                -- map does not let a stale or altered polyline qualify.
                                local p=state.path
                                local points,dist=p.waypoints,p.cumulativeYards
                                if clean(points) and type(points)=="table" and #points>=2 and #points<=128
                                    and clean(dist) and type(dist)=="table" and #dist==#points
                                    and finite(p.yards) and dist[#dist]==p.yards then
                                    local trace={}
                                    for i=1,#points do
                                        local v,n=points[i],dist[i]
                                        if not goodPlace(v) or v.map~=state.from.map or not finite(n)
                                            or n<0 or i>1 and n<dist[i-1] then break end
                                        trace[i]={v,v.map,v.x,v.y,n}
                                    end
                                    if #trace==#points then
                                        issued.trace,issued.points,issued.distances,issued.yards=trace,points,dist,p.yards
                                        lastPublished.nativeWatchedController=issued
                                    end
                                end
                            else lastPublished.explicitController=issued end
                        else
                            lastPublished.readyController=issued
                            if explicitReady and type(explicitReady.current)=="function" and type(explicitReady.scene)=="function"
                                and safe(explicitReady.current)==true then
                                issued.current,issued.scene=explicitReady.current,explicitReady.scene
                                if state.source=="turn-in" then
                                    if not explicitReady.awaitingNative then lastPublished.nativeReadyController=issued end
                                    local p=state.path
                                    local points,dist=p.waypoints,p.cumulativeYards
                                    if type(explicitReady.alternate)=="function" and clean(points) and type(points)=="table"
                                        and #points>=2 and #points<=128 and clean(dist) and type(dist)=="table"
                                        and #dist==#points and finite(p.yards) and dist[#points]==p.yards then
                                        local trace={}
                                        for i=1,#points do
                                            local v,n=points[i],dist[i]
                                            if not goodPlace(v) or v.map~=state.from.map or not finite(n)
                                                or n<0 or i>1 and n<dist[i-1] then break end
                                            trace[i]={v,v.map,v.x,v.y,n}
                                        end
                                        if #trace==#points then
                                            issued.readyScope,issued.readyBinding=explicitReady,explicitReady
                                            issued.readyTrace,issued.readyPoints,issued.readyDistances=trace,points,dist
                                            issued.readyYards,issued.readyEpoch=p.yards,nativePinPlacementRevision
                                            if explicitReady.awaitingNative
                                                and explicitReady.solveEpoch==nativePinPlacementRevision then
                                                -- A stale recorded pin cannot present itself
                                                -- as a recovered controller route. The initial
                                                -- packet must complete against this exact trace.
                                                issued.readyRebound=true
                                                lastPublished.nativeReadyController=issued
                                            end
                                        end
                                    end
                                else lastPublished.explicitReadyController=issued end
                            end
                        end
                    end
                end
            end
            if objectiveProof then safe(AT.NoteSolvedNativeObjectiveChart,quest,state.best) end
        end
        publishedPinChangedFloor(lastPublished,quest,from.map) -- initialize the current floor, not the dispatch floor
    end
    if lastPublished then
        return lastPublished.path,lastPublished.target,"routed",AT.CanUseExactObjectPointArrival(lastPublished,cache,from),
            AT.ReadStockStaticItemPointArrival(lastPublished,cache,from)
    end
    return nil,nil,state and state.failure or "planning"
end





-- Last route result only: bounded, memory-only telemetry; no chat spam,
-- coordinates, or claim about a missing graph layer. Layered providers can
-- report a positively known layer mismatch using the same code vocabulary.
do
    local solve=AT.GetFocusedQuestWalkingPath
    local last,sequence=nil,0
    local codes={objective_missing="NO_TARGET",objective_credit_changed="NO_TARGET",turnin_missing="NO_TARGET",no_quest="NO_TARGET",
        offmesh="OFF_MESH",unreachable="UNREACHABLE",budget="BUDGET_EXCEEDED",
        projection="PROJECTION_UNAVAILABLE",position="POSITION_UNAVAILABLE",
        position_conflict="POSITION_CONFLICT",layer_mismatch="LAYER_MISMATCH",
        hostile_settlement="FACTION_BLOCKED",provider_missing="PROVIDER_UNAVAILABLE",
        loading="LOADING",planning="PLANNING",replan="REPLANNING",routed="ROUTED"}
    function AT.NoteRouteNavigationResult(id,map,source,reason)
        if not clean(reason) or type(reason)~="string" then return end
        local code=codes[reason] or codes[string.lower(reason)] or "UNAVAILABLE"
        id,map=finite(id) and id or nil,finite(map) and map or nil
        source=clean(source) and type(source)=="string" and source or nil
        local job=state and state.quest==id and state.routeJobID or nil
        if not last or last.id~=id or last.map~=map or last.source~=source
            or last.code~=code or last.reason~=reason or last.routeJobID~=job then
            sequence=sequence+1
            last={id=finite(id) and id or nil,map=finite(map) and map or nil,
                source=clean(source) and type(source)=="string" and source or nil,
                reason=reason,code=code,sequence=sequence,at=time(),
                routeJobID=job}
        end
    end
    function AT.GetRouteFailureTelemetry()
        if not last then return end
        return {id=last.id,map=last.map,source=last.source,reason=last.reason,code=last.code,
            sequence=last.sequence,at=last.at,routeJobID=last.routeJobID}
    end
    function AT.GetFocusedQuestWalkingPath(quest,from,...)
        local path,target,why,a,b,c=solve(quest,from,...)
        local id,source=safe(AT.GetWalkingNavigationID)
        if id==quest then
            AT.NoteRouteNavigationResult(quest,type(from)=="table" and from.map or nil,source,why or (path and "routed" or "unavailable"))
        end
        return path,target,why,a,b,c
    end
end

-- Only the exact, freshly witnessed City origin may stand in for its
-- absent scoped inverse while serializing a verified manual route. No
-- other vertex, floor, endpoint or owner takes this capability.
function AT.GetExactColdCapitalRouteVertex(from,world,x,y)
    if not from or not finite(from.map) or from.map<1453 or from.map>1458
        or not finite(x) or not finite(y) then return end
    local maps=C_Map
    if not maps then return end
    local projected,q=safe(maps.GetWorldPosFromMapPos,from.map,safe(CreateVector2D,from.x,from.y))
    if not clean(q) or not q then return end
    local a,b=safe(function() return q:GetXY() end)
    if not (finite(projected) and projected==world and finite(a) and finite(b)
        and (a-x)^2+(b-y)^2<=.000001^2) then return end
    local u,v,why,verified,_,_,_,cold=AT.GetWaypointPlayerCoordinates(from.map,true)
    if not why and verified==true and cold==true and rawequal(maps,C_Map) and finite(u) and finite(v)
        and math.abs(u-from.x)<=1e-9 and math.abs(v-from.y)<=1e-9 then return from end
end
