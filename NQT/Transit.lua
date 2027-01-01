local _, AT = ...
local watcher, watching, volatile
local open, openGeneration, discoveryEpoch = false, 0, 0
local liveBoard, taxiCue, taxiText, taxiMark
local manualCueGeneration,manualCueBoard,manualCueLanding,manualCuePending
local manualBoardOpening
-- Short-lived evidence from an actual native taxi-map observation. It
-- never persists learned slots or claims that a closed board is selectable.
local readyQuestFlight,readyQuestFlightAttempt
local shownReadyFlight,dismissedReadyFlight
local refreshTaxiCue, liveFlightChain, liveLandingButton
local MAX_BOARDS, MAX_LANDS = 64, 320
local flightEvents={"TAXIMAP_OPENED","TAXIMAP_CLOSED","TAXI_NODE_STATUS_CHANGED"}
local function transitEnabled()
    return AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false and AT.db.showQuestFlightAdvice~=false
end

local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end
local function num(v)
    return ordinary(v) and type(v)=="number" and v==v and v>-math.huge and v<math.huge
end
local function positiveID(v)
    return num(v) and v>0 and v%1==0
end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if ok then return a,b,c,d end
end
local function field(obj,key)
    if ordinary(obj) and type(obj)=="table" then
        local v=obj[key]
        if ordinary(v) then return v end
    end
end
local function coordinates(vec)
    if not ordinary(vec) or not vec then return end
    local x,y=safe(vec.GetXY,vec)
    if num(x) and num(y) and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0) then return x,y end
end
local function location(map, row)
    local nodeID,name=field(row,"nodeID"),field(row,"name")
    local x,y=coordinates(field(row,"position"))
    if positiveID(nodeID) and x and type(name)=="string" and #name>0 and #name<=180 and not name:find("[%c|]") then
        return {map=map,x=x,y=y,id=nodeID,name=name}
    end
end
local function buildEpoch()
    local _,build=safe(GetBuildInfo)
    if ordinary(build) and (type(build)=="string" or num(build)) then return tostring(build) end
end
-- Current native boards are arrays. A truncated or ambiguous capture is
-- not a new observation of which routes are no longer reachable.
local function checkedNativeBoard()
    local build=buildEpoch()
    return (build=="71542" or build=="71619") and safe(GetBuildInfo)=="1.60.1"
end
local function boardArray(rows,state,map)
    if not ordinary(rows) or type(rows)~="table" then return false end
    local size,count=#rows,0
    if size>1024 then return false end
    for k in pairs(rows) do
        count=count+1
        if count>size or not positiveID(k) or k>size then return false end
    end
    if count~=size then return false end
    local ids,slots,current={},{},0
    for _,row in ipairs(rows) do
        if not ordinary(row) or type(row)~="table" then return false end
        local id,slot,kind=field(row,"nodeID"),field(row,"slotIndex"),field(row,"state")
        local transition=field(row,"isMapLayerTransition")
        if not positiveID(id) or ids[id] or not num(kind)
            or kind~=state.Current and kind~=state.Reachable and kind~=state.Unreachable
            or type(transition)~="boolean" then return false end
        ids[id]=true
        if positiveID(slot) then
            if slots[slot] then return false end
            slots[slot]=true
        end
        if kind==state.Current then
            current=current+1
            if current>1 or not location(map,row) then return false end
        elseif kind==state.Reachable and transition==false and not location(map,row) then return false end
    end
    return true
end
local function evidence(write)
    local build=buildEpoch()
    if not build or not AT.char then
        if write and not volatile then volatile={} end
        return volatile
    end
    local saved=AT.char.flightObservations
    if type(saved)=="table" and saved.build==build and type(saved.boards)=="table" then return saved.boards end
    if not write then return end
    saved={build=build,boards={}}
    AT.char.flightObservations=saved
    return saved.boards
end
local function fromMap(map,p)
    local m=C_Map
    if not m then return end
    local vector=safe(CreateVector2D,p.x,p.y)
    local world,v=safe(m.GetWorldPosFromMapPos,map,vector)
    if not num(world) or not ordinary(v) or not v then return end
    local x,y=safe(v.GetXY,v)
    if num(x) and num(y) then return world,x,y end
end
local function checkedPoint(point)
    return positiveID(field(point,"map")) and num(field(point,"x")) and num(field(point,"y"))
        and point.x>=0 and point.x<=1 and point.y>=0 and point.y<=1 and (point.x~=0 or point.y~=0)
end
local function distance(a,b)
    if a.map==b.map and C_Map then
        local w,h=safe(C_Map.GetMapWorldSize,a.map)
        if num(w) and num(h) and w>0 and h>0 then
            local dx,dy=(a.x-b.x)*w,(a.y-b.y)*h
            return math.sqrt(dx*dx+dy*dy)
        end
    end
    local i,ax,ay=fromMap(a.map,a)
    local j,bx,by=fromMap(b.map,b)
    if i==nil or i~=j then return end
    return math.sqrt((ax-bx)^2+(ay-by)^2)
end
local function discovered(map,wantNew,rowLimit)
    local faction=safe(UnitFactionGroup,"player")
    if not ordinary(faction) then return {} end
    local f=Enum and Enum.FlightPathFaction
    if not f then return {} end
    local side=(faction=="Alliance" and f.Alliance) or (faction=="Horde" and f.Horde)
    local nodes=safe(C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap,map)
    local byID={}
    local seen,duplicate
    if wantNew then seen,duplicate={},{} end
    if ordinary(nodes) and type(nodes)=="table" and (not rowLimit or #nodes<=rowLimit) then
        for _,node in ipairs(nodes) do
            if seen then
                local id=field(node,"nodeID")
                if positiveID(id) then
                    if seen[id] then duplicate[id]=true end
                    seen[id]=true
                end
            end
            local who=field(node,"faction")
            if field(node,"isUndiscovered")==false and who~=nil and (who==f.Neutral or who==side) then
                local point=location(map,node)
                if point then byID[point.id]=point end
            end
        end
    end
    return byID,duplicate
end
-- Two native scopes can initially expose the exact same reachable stops.
-- Prefer the continent only when it can stand in for every local choice.
-- This is captured once on the ordinary event, not by polling a second map.
local function equivalentTaxiScopes(localScope,worldScope,board,ids,state)
    local localMap,worldMap=localScope.map,worldScope.map
    local build=buildEpoch()
    if build~="71139" and build~="71309" and build~="71346" or #ids>=MAX_LANDS then return false end
    local mapAPI,taxiAPI,character=C_Map,C_TaxiMap,AT.char
    local side=safe(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" then return false end
    local function scopedRows(scope)
        local picked,allIDs,slots={},{},{}
        if type(scope.rows)~="table" or #scope.rows>1024 then return end
        for _,row in ipairs(scope.rows) do
            local id,slot=field(row,"nodeID"),field(row,"slotIndex")
            if positiveID(id) then
                if allIDs[id] then return end
                allIDs[id]=true
            end
            if positiveID(slot) then
                if slots[slot] then return end
                slots[slot]=true
            end
            local kind=field(row,"state")
            if kind==state.Current or kind==state.Reachable then
                local p=location(scope.map,row)
                if not p or not positiveID(slot) or field(row,"isMapLayerTransition")~=false then return end
                picked[id]={p=p,slot=slot,state=kind}
            end
        end
        return picked
    end
    local a,b=scopedRows(localScope),scopedRows(worldScope)
    if not a or not b then return false end
    local function same(a,b,tolerance)
        if not a or not b or a.id~=b.id or a.name~=b.name then return false end
        local gap=distance(a,b)
        return gap~=nil and gap<=tolerance
    end
    local function equalChoice(id,kind)
        local p,q=a[id],b[id]
        return p and q and p.state==kind and q.state==kind and p.slot==q.slot
            and same(p.p,q.p,.10)
    end
    if not equalChoice(board,state.Current) then return false end
    for _,id in ipairs(ids) do if not equalChoice(id,state.Reachable) then return false end end
    -- Each accepted native stop must refer to the same unique known
    -- station in both faction-filtered map directories. In particular,
    -- do not substitute a nearby node of the same name.
    local c,cdup=discovered(localMap,true,1024)
    local d,ddup=discovered(worldMap,true,1024)
    local function corroborated(id)
        return not cdup[id] and not ddup[id] and same(c[id],a[id].p,.10) and same(d[id],b[id].p,.10)
    end
    if not corroborated(board) then return false end
    for _,id in ipairs(ids) do if not corroborated(id) then return false end end
    return rawequal(C_Map,mapAPI) and rawequal(C_TaxiMap,taxiAPI) and rawequal(AT.char,character)
        and buildEpoch()==build and safe(UnitFactionGroup,"player")==side
end
-- A fallback board is a live read-only native alternative, not an
-- additional learned route. The exact raw stock pin ties it to this opening.
local function taxiFlag(reader,wanted,...)
    local actual=safe(reader,...)
    return ordinary(actual) and actual==wanted
end
local function rawTaxiPin()
    local nav,kind=safe(AT.GetWalkingNavigationID)
    if not num(nav) or nav~=-1 or not ordinary(kind) or kind~="waypoint"
        or not taxiFlag(C_Map and C_Map.HasUserWaypoint,true) then return end
    local raw=safe(AT.GetNativeUserWaypoint)
    if checkedPoint(raw) then return raw end
end
local function taxiGroundPose()
    if not taxiFlag(IsIndoors,false) or not taxiFlag(IsInInstance,false)
        or not taxiFlag(IsFlying,false) or not taxiFlag(IsSwimming,false) or not taxiFlag(IsFalling,false)
        or not taxiFlag(UnitOnTaxi,false,"player") or not taxiFlag(InCombatLockdown,false)
        or not taxiFlag(UnitInVehicle,false,"player") or not taxiFlag(UnitIsDeadOrGhost,false,"player") then return end
    local x,y,z,w=safe(UnitPosition,"player")
    if num(x) and num(y) and num(z) and num(w) and (w==0 or w==1) then return w,x,y,z end
end
-- An exact OpenMap v7 placement can sponsor a matching instruction
-- on the current native taxi board. It is not a native pin, does not
-- enter the stock fallback, and never changes the map destination.
local function openTaxiPinScope(origin)
    local maps,api=C_Map,OpenMapAPI
    local binder=AT.GetDirectOpenMapWalkProjectionOwner
    if not (maps and ordinary(api) and type(api)=="table" and field(api,"major")==1
        and num(field(api,"version")) and api.version>=7 and ordinary(binder) and type(binder)=="function") then return end
    local nav,source=safe(AT.GetWalkingNavigationID)
    if not num(nav) or nav~=-1 or not ordinary(source) or source~="waypoint" then return end
    local p,owner,raw=safe(AT.GetSelectedUserWaypoint)
    if not (checkedPoint(p) and ordinary(owner) and type(owner)=="table" and ordinary(raw) and raw==nil
        and not (p.x==0 and p.y==0)) then return end
    local info,inverse,forward,city,hit,vector,ground=maps.GetMapInfo,maps.GetMapPosFromWorldPos,
        maps.GetWorldPosFromMapPos,maps.IsCityMap,maps.GetMapInfoAtPosition,CreateVector2D,AT.IsRecoveredWaypointOriginGround
    local function readable(fn)
        return ordinary(fn) and type(fn)=="function"
    end
    if not (readable(info) and readable(inverse) and readable(forward) and readable(city)
        and readable(hit) and readable(vector) and readable(ground)) then return end
    local target={map=p.map,x=p.x,y=p.y}
    local verify,still=safe(binder,target)
    if not (ordinary(verify) and type(verify)=="function" and ordinary(still) and type(still)=="function") then return end
    local world=fromMap(target.map,target)
    local kinds=Enum and Enum.UIMapType
    local zone,cont=kinds and kinds.Zone or 3,kinds and kinds.Continent or 2
    local parent=world==0 and 1415 or world==1 and 1414
    local function typed(row,id,kind,up)
        return field(row,"mapID")==id and field(row,"mapType")==kind and field(row,"parentMapID")==up
    end
    local function current(o,g,w,x,y,z)
        local nav,source=safe(AT.GetWalkingNavigationID)
        if not (parent and w==world and o.map==origin.map and num(nav) and nav==-1
            and ordinary(source) and source=="waypoint"
            and checkedPoint(g) and g.map==target.map and g.x==target.x and g.y==target.y
            and rawequal(maps,C_Map) and rawequal(api,OpenMapAPI) and rawequal(binder,AT.GetDirectOpenMapWalkProjectionOwner)
            and rawequal(info,maps.GetMapInfo) and rawequal(inverse,maps.GetMapPosFromWorldPos)
            and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(city,maps.IsCityMap)
            and rawequal(hit,maps.GetMapInfoAtPosition) and rawequal(vector,CreateVector2D)
            and rawequal(ground,AT.IsRecoveredWaypointOriginGround)
            and taxiFlag(city,false,o.map) and taxiFlag(city,false,g.map)
            and typed(safe(info,o.map),o.map,zone,parent) and typed(safe(info,g.map),g.map,zone,parent)
            and typed(safe(info,parent),parent,cont,947) and safe(verify)==true) then return end
        local id,pos=safe(inverse,w,safe(vector,x,y),parent)
        local a,b=coordinates(pos)
        if not (num(id) and id==parent and a) then return end
        local W,p=safe(forward,parent,pos)
        local X,Y
        if ordinary(p) and p then X,Y=safe(p.GetXY,p) end
        if not num(W) or W~=w or not num(X) or not num(Y) or (X-x)^2+(Y-y)^2>.10^2
            or not typed(safe(hit,parent,a,b),o.map,zone,parent) or safe(ground,o,w,x,y,z)~=true then return end
        local pW,pX,pY=fromMap(target.map,target)
        if not num(pW) or pW~=w or not num(pX) or not num(pY) then return end
        local gid,gv=safe(inverse,w,safe(vector,pX,pY),target.map)
        local u,v=coordinates(gv)
        if not (num(gid) and gid==target.map and u and math.abs(u-target.x)<=1e-6 and math.abs(v-target.y)<=1e-6
            and rawequal(maps,C_Map) and rawequal(hit,maps.GetMapInfoAtPosition)
            and safe(verify)==true and safe(still)==true) then return end
        local W,A,B,Z=taxiGroundPose()
        return W==w and (A-x)^2+(B-y)^2<=.03^2 and math.abs(Z-z)<=.20
            and rawequal(maps,C_Map) and rawequal(hit,maps.GetMapInfoAtPosition) and safe(still)==true
    end
    return {goal=target,world=world,current=current}
end
local function sameTaxiPose(expected,actual,M,x,y)
    if not expected or not actual or expected.id~=actual.id or expected.name~=actual.name then return false end
    local w,X,Y=fromMap(actual.map,actual)
    if w~=M or not num(X) or not num(Y) then return false end
    local W,A,B=fromMap(expected.map,expected)
    return W==M and (X-A)^2+(Y-B)^2<=.10^2 and (X-x)^2+(Y-y)^2<=150^2
end
local function rememberSecondaryTaxiBoard(result,root,origin,state)
    local build=buildEpoch()
    if build~="71139" and build~="71309" and build~="71346"
        or root.localBoard~=result or result.map~=origin.map
        or type(root.rows)~="table" or #root.rows>1024
        or type(result.rows)~="table" or #result.rows>1024
        or not taxiFlag(TaxiFrame and TaxiFrame.IsVisible,true,TaxiFrame) then return end
    local raw=rawTaxiPin()
    if not raw then return end
    local w,x,y,z=taxiGroundPose()
    if w==nil or root.map~=(w==0 and 1415 or 1414) then return end
    local W,A,B=fromMap(origin.map,origin)
    if W~=w or (x-A)^2+(y-B)^2>.10^2
        or not sameTaxiPose(result.current,root.current,w,x,y) then return end
    local function master(rows,id)
        local slot
        for _,r in ipairs(rows) do
            local token,kind=field(r,"nodeID"),field(r,"state")
            if kind==state.Current then
                if slot or token~=id or field(r,"isMapLayerTransition")~=false then return end
                slot=field(r,"slotIndex")
                if not positiveID(slot) then return end
            end
        end
        return slot
    end
    local slot=master(root.rows,result.id)
    if not slot or master(result.rows,result.id)~=slot then return end
    local side=safe(UnitFactionGroup,"player")
    if not ordinary(side) or (side~="Alliance" and side~="Horde") then return end
    local api,taxi=C_Map,C_TaxiMap
    return {map=root.map,world=w,origin=origin.map,board=root.current,slot=slot,
        raw={map=raw.map,x=raw.x,y=raw.y},x=x,y=y,z=z,side=side,
        api=api,best=api.GetBestMapForUnit,position=api.GetPlayerMapPosition,info=api.GetMapInfo,
        forward=api.GetWorldPosFromMapPos,has=api.HasUserWaypoint,rawReader=AT.GetNativeUserWaypoint,
        body=UnitPosition,taxi=taxi,all=taxi.GetAllTaxiNodes,directory=taxi.GetTaxiNodesForMap}
end
-- Freeze only positive directed records when the shipped data has loaded.
-- The active board still has to prove every slot and hop independently.
local stormwindSamples
local function rememberStormwindSamples()
    local build=field(AT.ForeverTaxiPooled,"71542")
    local rows=field(build,2)
    if type(rows)~="table" then return end
    local samples={pool=AT.ForeverTaxiPooled,build=build,rows=rows}
    local count=0
    for land,row in pairs(rows) do
        count=count+1
        if count>MAX_LANDS then return end
        local chain,rides=field(row,"chain"),field(row,"rides")
        if positiveID(land) and field(row,"pooled")==true and positiveID(rides)
            and type(chain)=="string" and #chain>0 and #chain<=1024 then
            samples[land]={row=row,chain=chain,rides=rides,seconds=field(row,"seconds")}
        end
    end
    return samples
end
local function stormwindBoardReaders()
    local function readers(...)
        local t={...}
        for i=1,select("#",...) do
            if not ordinary(t[i]) or t[i]==nil or i>4 and type(t[i])~="function" then return end
        end
        return t
    end
    return readers(C_Map,C_TaxiMap,TaxiFrame,AT.db,AT.GetNativeUserWaypoint,AT.GetSelectedUserWaypoint,
        AT.GetSignedOverviewPinEpoch,AT.GetWalkingNavigationID,AT.GetQuestRouteStatus,
        C_Map.GetMapInfo,C_Map.GetBestMapForUnit,C_Map.GetPlayerMapPosition,
        C_Map.GetWorldPosFromMapPos,C_Map.GetMapPosFromWorldPos,C_TaxiMap.GetAllTaxiNodes,
        C_TaxiMap.GetTaxiNodesForMap,UnitPosition,UnitFactionGroup,NumTaxiNodes,TaxiNodeName,
        TaxiNodeGetType,GetNumRoutes,TaxiGetNodeSlot,AT.IsFactionWalkSegmentSafe,GetBuildInfo,
        C_Map.GetUserWaypoint,C_Map.HasUserWaypoint,C_Map.GetMapWorldSize,C_Map.IsCityMap,AT.GetWalkingTravelSuspension,
        C_Map.GetMapInfoAtPosition,CreateVector2D,IsIndoors,IsInInstance,IsFlying,IsSwimming,IsFalling,
        UnitOnTaxi,InCombatLockdown,UnitInVehicle,UnitIsDeadOrGhost,TaxiFrame.IsVisible,issecretvalue,
        AT.IsKnownCrossingCapital,AT.GetTravelAdvicePoints)
end
-- A city-only opening is not a flight list. Remember just a single
-- corroborated current master while waiting for the existing parent retry.
local function cityMaster(result,origin,state)
    if not stormwindSamples or result.id~=2 or result.map~=1453 or origin.map~=1453
        or not result.isStop or #result.rows~=1 or #result.land~=0 or buildEpoch()~="71542"
        or not taxiFlag(GetBuildInfo,"1.60.1") or not taxiFlag(UnitFactionGroup,"Alliance","player")
        or field(result.info,"mapID")~=1453 or field(result.info,"parentMapID")~=1415
        or field(result.info,"mapType")~=3 or not taxiFlag(TaxiFrame and TaxiFrame.IsVisible,true,TaxiFrame)
        or OpenMap~=nil or OpenMapAPI~=nil or MapWiseAPI~=nil then return end
    local row=result.rows[1]
    local slot=field(row,"slotIndex")
    local p=result.current
    local gap=distance(origin,p)
    if not positiveID(slot) or slot>512 or not gap or gap>40 or field(row,"state")~=state.Current
        or not taxiFlag(TaxiNodeGetType,"CURRENT",slot) or not taxiFlag(TaxiNodeName,p.name,slot) then return end
    local places,duplicates=discovered(result.map,true,1024)
    local master=places[result.id]
    if not master or not duplicates or duplicates[result.id] or master.name~=p.name
        or (distance(master,p) or math.huge)>.10 then return end
    local w,x,y=fromMap(p.map,p)
    if w==0 then return {point=p,slot=slot,x=x,y=y} end
end
local function capture(openedAt,probe)
    liveBoard=nil
    local city,emptyParent
    if not transitEnabled() then return false end
    local state=Enum and Enum.FlightPathState
    local m=C_Map
    if not state or not m then return false end
    local map=safe(m.GetBestMapForUnit,"player")
    if not positiveID(map) then return false end
    local x,y=coordinates(safe(m.GetPlayerMapPosition,map,"player"))
    if not x then return false end
    local origin={map=map,x=x,y=y}
    local result,visited,secondary=nil,{},nil
    local checked=checkedNativeBoard()
    -- The native API projects onto the map queried. Check current zone then
    -- parent maps so a map-wide flight list can expose inter-zone destinations.
    for _=1,6 do
        if not positiveID(map) or visited[map] then break end
        visited[map]=true
        local rows
        if checked then
            local reader=C_TaxiMap and C_TaxiMap.GetAllTaxiNodes
            if not ordinary(reader) or type(reader)~="function" then return false end
            local ok,value=pcall(reader,map)
            if not ok or not ordinary(value) or value~=nil and not boardArray(value,state,map) then return false end
            rows=value
        else rows=safe(C_TaxiMap and C_TaxiMap.GetAllTaxiNodes,map) end
        local mapInfo=safe(m.GetMapInfo,map)
        local count,current,currentIsStop,land,contents,distinct=0,nil,false,{},{},{}
        if ordinary(rows) and type(rows)=="table" then
            for _,row in ipairs(rows) do
                local info=field(row,"state")
                local p=location(map,row)
                if p then
                    if info==state.Current then
                        current=p;count=count+1
                        currentIsStop=field(row,"isMapLayerTransition")==false
                    end
                    if info==state.Reachable and field(row,"isMapLayerTransition")==false and not distinct[p.id] and #contents<MAX_LANDS then
                        distinct[p.id]=true; contents[#contents+1]=p.id
                    end
                end
            end
        end
        local gap=count==1 and current and distance(current,origin)
        -- Two empty samples are not equivalent if the native continent
        -- carries other zones' rows that can arrive late. Prefer that
        -- already queried chart on an exact same-master empty tie only.
        local continent=Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
        local emptyTie
        if gap and gap<=150 and currentIsStop and result and result.isStop
            and #contents==0 and #result.land==0 and result.id==current.id
            and field(mapInfo,"mapType")==continent and field(mapInfo,"mapID")==map then
            local cross=distance(result.current,current)
            emptyTie=cross and cross<=5
        end
        local sameRiders
        if gap and gap<=150 and currentIsStop and result and result.isStop and current.id==result.id
            and #contents>0 and #contents==#result.land and (map==1414 or map==1415)
            and field(mapInfo,"mapType")==continent and field(mapInfo,"mapID")==map
            and field(result.info,"mapID")==result.map and field(result.info,"parentMapID")==map
            and field(result.info,"mapType")==(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3) then
            local id,source=safe(AT.GetWalkingNavigationID)
            if num(id) and id==-1 and ordinary(source) and source=="waypoint" then
                local start,goal=safe(AT.GetTravelAdvicePoints,id,source)
                if checkedPoint(start) and checkedPoint(goal) then
                    sameRiders=equivalentTaxiScopes(result,{map=map,rows=rows},current.id,contents,state)
                end
            end
        end
        if gap and gap<=150 and currentIsStop and result and result.isStop and current.id==result.id
            and #contents>0 and #contents<#result.land and (map==1414 or map==1415)
            and field(mapInfo,"mapType")==continent and field(mapInfo,"mapID")==map
            and field(result.info,"mapID")==result.map and field(result.info,"parentMapID")==map
            and field(result.info,"mapType")==(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3) then
            secondary={map=map,rows=rows,current=current,localBoard=result}
        end
        if gap and gap<=150 and (not result or #contents>#result.land or emptyTie or sameRiders) then
            -- A proven tie preserves the exact order of the learned set.
            if sameRiders then land=result.land
            else for _,id in ipairs(contents) do if id~=current.id then land[#land+1]=id end end end
            result={id=current.id,map=map,land=land,current=current,isStop=currentIsStop,rows=rows,info=mapInfo}
        end
        if result and result.map==1453 and result.id==2 and map==1453 then
            city=safe(cityMaster,result,origin,state)
        elseif city and map==1415 and field(mapInfo,"mapID")==1415 and field(mapInfo,"mapType")==2 then
            emptyParent=ordinary(rows) and (rows==nil or type(rows)=="table" and next(rows)==nil)
        end
        map=field(mapInfo,"parentMapID")
    end
    if not result then return false end
    if probe and (not open or not rawequal(probe,manualBoardOpening) or probe.generation~=openGeneration
        or not rawequal(probe.character,AT.char) or result.map~=1415 or result.id~=probe.id
        or not city or city.slot~=probe.city.slot or (city.x-probe.city.x)^2+(city.y-probe.city.y)^2>.10^2
        or #result.land==0) then return false end
    local cache=evidence(true)
    local n=0
    for _ in pairs(cache) do n=n+1 end
    if n>=MAX_BOARDS and not cache[result.id] then return false end
    -- Replace, don't union: a fresh, explicitly opened map supersedes
    -- its prior availability. No player names or travel history are stored.
    -- A readable single current master is a cold opening, not evidence
    -- that earlier known landings were removed. Keep the ephemeral live
    -- board for the existing refresh; ordinary advice remains unconfirmed.
    local old=cache[result.id]
    if not (checked and #result.rows==1 and #result.land==0 and old
        and type(old.land)=="table" and #old.land>0) then
        cache[result.id]={map=result.map,land=result.land}
    end
    local known={}
    for _,id in ipairs(result.land) do known[id]=true end
    local alternative=secondary and rememberSecondaryTaxiBoard(result,secondary,origin,state)
    if not manualBoardOpening or manualBoardOpening.generation~=openGeneration then
        local raw=rawTaxiPin()
        if taxiFlag(TaxiFrame and TaxiFrame.IsVisible,true,TaxiFrame) then
            local scoped=not raw and openTaxiPinScope(origin)
            local pin=raw or scoped and scoped.goal
            if pin then
                local world,X,Y,z=taxiGroundPose()
                local w,a,b=fromMap(origin.map,origin)
                if num(world) and w==world and (X-a)^2+(Y-b)^2<=.10^2
                    and (not scoped or scoped.current(origin,pin,world,X,Y,z)) then
                    local _,epoch=safe(AT.GetSignedOverviewPinEpoch)
                    manualBoardOpening={generation=openGeneration,id=result.id,character=AT.char,
                        map=pin.map,x=pin.x,y=pin.y,world=world,bodyZ=z,bodyX=X,bodyY=Y,
                        terminalEpoch=not scoped and num(epoch) and epoch or nil,openScope=scoped or nil,
                        swReaders=stormwindSamples and not scoped and result.id==2 and result.map==1415
                            and buildEpoch()=="71542" and safe(stormwindBoardReaders) or nil}
                    -- A single matching continent master has no destination yet.
                    -- Keep its identity separate from the empty-parent retry.
                    if num(openedAt) and city and manualBoardOpening.swReaders and result.isStop
                        and next(result.rows)==1 and next(result.rows,1)==nil
                        and field(result.rows[1],"slotIndex")==city.slot
                        and safe(sameTaxiPose,city.point,result.current,world,X,Y) then
                        local owner=safe(AT.GetSignedOverviewPinEpoch)
                        if owner and num(epoch) and epoch>0 and owner.epoch==epoch and rawequal(owner.owner,AT.char) then
                            manualBoardOpening.master=city
                            manualBoardOpening.pinOwner=owner
                        end
                    end
                    if city and emptyParent and result.map==1453 and not scoped and world==0 and num(epoch) then
                        local owner=safe(AT.GetSignedOverviewPinEpoch)
                        if owner and owner.epoch==epoch and epoch>0 and rawequal(owner.owner,AT.char) then
                            manualBoardOpening.city=city
                            manualBoardOpening.pinOwner=owner
                            manualBoardOpening.waitAt=openedAt
                            manualBoardOpening.waitClock=GetTime
                            manualBoardOpening.swReaders=safe(stormwindBoardReaders)
                        end
                    end
                end
            end
        end
    end
    liveBoard={id=result.id,map=result.map,generation=openGeneration,known=known,city=city,emptyParent=emptyParent,
        faction=safe(UnitFactionGroup,"player"),character=AT.char,build=buildEpoch(),alternative=alternative}
    safe(AT.InvalidateTravelAdvice)
    return true
end

-- Native taxi visibility/discovery events invalidate only a completed
-- negative journey comparison. Active certified routes do not replan
-- merely because the player opens or updates a flight master board.
function AT.GetTransitDiscoveryEpoch() return discoveryEpoch end

function AT.InitFlightRoutes()
    -- Transit.lua initializes once before ForeverTaxiMeasured.lua is loaded.
    if stormwindSamples==nil and type(AT.ForeverTaxiPooled)=="table" then
        stormwindSamples=safe(rememberStormwindSamples) or false
    end
    if not transitEnabled() then
        if watching then
            watching=false
            readyQuestFlight,readyQuestFlightAttempt=nil,nil
            open=false
            openGeneration=openGeneration+1
            liveBoard=nil
            volatile=nil
            for _,event in ipairs(flightEvents) do watcher:UnregisterEvent(event) end
            if taxiCue then taxiCue:Hide() end
            safe(AT.HidePinnedFerryCard,true)
            safe(AT.InvalidateTravelAdvice)
        end
        return
    end
    if watching or not CreateFrame then return end
    if not watcher then
        watcher=CreateFrame("Frame")
        watcher:SetScript("OnEvent",function(_,event)
            if not watching or not transitEnabled() then return end
            if event=="TAXIMAP_OPENED" or event=="TAXI_NODE_STATUS_CHANGED" then
                discoveryEpoch=discoveryEpoch+1
            end
            -- Advice changes with native reachability and taxi-map visibility.
            if event~="TAXI_NODE_STATUS_CHANGED" or open then safe(AT.InvalidateTravelAdvice) end
            if event=="TAXIMAP_CLOSED" then
                if open and readyQuestFlight and not readyQuestFlight.closed then
                    local stamp=safe(GetTime)
                    local t=readyQuestFlight
                    if t.generation==openGeneration and num(stamp) and num(t.seen)
                        and stamp>=t.seen and stamp-t.seen<=1.25 then t.closed=stamp
                    else readyQuestFlight=nil end
                end
                open=false
                liveBoard=nil
                if taxiCue then taxiCue:Hide() end
                local closed=readyQuestFlight
                if closed and closed.closed then safe(AT.RefreshReadyQuestFlightCardFromRoute,closed.quest) end
                return
            end
            if event=="TAXIMAP_OPENED" then
                if shownReadyFlight then safe(AT.HidePinnedFerryCard) end
                readyQuestFlight,readyQuestFlightAttempt,dismissedReadyFlight=nil,nil,nil
                open=true
                liveBoard=nil
                openGeneration=openGeneration+1
                local generation=openGeneration
                safe(capture,safe(GetTime))
                safe(refreshTaxiCue)
                -- Classic data can follow the UI event. Only retry during the same
                -- manually opened taxi screen; no UI or movement action is taken.
                if C_Timer and C_Timer.After then
                    C_Timer.After(.35,function()
                        if watching and transitEnabled() and open and generation==openGeneration then safe(capture); safe(refreshTaxiCue) end
                    end)
                end
            elseif event=="TAXI_NODE_STATUS_CHANGED" and open then
                liveBoard=nil
                safe(capture)
                safe(refreshTaxiCue)
            end
        end)
    end
    watching=true
    for _,event in ipairs(flightEvents) do watcher:RegisterEvent(event) end
end

-- The exact slots captured for this open map can become unavailable
-- before a fresh C_TaxiMap snapshot. Unknown legacy state remains advisory.
-- Taxi button indices are reassigned when the screen's native nodes
-- rebuild. The saved observation proves only directed reachability seen
-- at the earlier opening; it cannot identify an on-screen control now.
-- One positive native snapshot per cue refresh; never cache its slots.
local function taxiSnapshot(map,state,known,originMap,x,y,scout)
    local expected=liveBoard.id
    local rows=safe(C_TaxiMap and C_TaxiMap.GetAllTaxiNodes,map)
    if not ordinary(rows) or type(rows)~="table" or #rows>1024
        or checkedNativeBoard() and not boardArray(rows,state,map) then return end
    local current,currentCount,ids,reverse,duplicate,slotConflict=nil,0,{},{},{},{}
    local cleanMissing=true
    for _,row in ipairs(rows) do
        local id,kind=field(row,"nodeID"),field(row,"state")
        if scout and (not positiveID(id) or id==expected or not num(kind)
            or kind~=state.Current and kind~=state.Reachable and kind~=state.Unreachable) then cleanMissing=false end
        if kind==state.Current then
            currentCount=currentCount+1
            if id==expected and field(row,"isMapLayerTransition")==false then current=location(map,row) end
        end
        if positiveID(id) then
            local slot=field(row,"slotIndex")
            if ids[id] then duplicate[id]=true else ids[id]=row end
            if positiveID(slot) then
                if reverse[slot] then slotConflict[slot]=true else reverse[slot]=id end
            end
        end
    end
    local approach=currentCount==1 and current and not duplicate[expected]
        and distance(current,{map=originMap,x=x,y=y})
    if not approach or approach>150 then
        return nil,scout and currentCount==0 and cleanMissing and not next(duplicate) and not next(slotConflict)
    end
    local slots,available={},nil
    for id,rec in pairs(ids) do
        if duplicate[id] then ids[id]=nil
        else
            local slot=field(rec,"slotIndex")
            if positiveID(slot) and not slotConflict[slot] then slots[id]=slot end
            if id~=expected and not (known and known[id]) and field(rec,"state")==state.Reachable
                and field(rec,"isMapLayerTransition")==false then
                available=available or {}
                available[#available+1]=id
            end
        end
    end
    -- A normal eligible catalog already fits the comparison budget.
    -- A larger one needs deterministic overflow without displacing
    -- still-valid previously observed landings.
    if available and #available>MAX_LANDS then table.sort(available) end
    return {board=expected,map=map,generation=openGeneration,nodes=ids,slots=slots,current=current,reachable=state.Reachable,available=available}
end

local function usableSecondaryTaxiBoard(p,m,originMap,x,y,refresh)
    if not p or originMap~=p.origin or not rawequal(m,p.api) or not rawequal(C_TaxiMap,p.taxi)
        or not rawequal(m.GetBestMapForUnit,p.best) or not rawequal(m.GetPlayerMapPosition,p.position)
        or not rawequal(m.GetMapInfo,p.info) or not rawequal(m.GetWorldPosFromMapPos,p.forward)
        or not rawequal(m.HasUserWaypoint,p.has) or not rawequal(UnitPosition,p.body)
        or not rawequal(AT.GetNativeUserWaypoint,p.rawReader)
        or not rawequal(C_TaxiMap.GetAllTaxiNodes,p.all) or not rawequal(C_TaxiMap.GetTaxiNodesForMap,p.directory)
        or not taxiFlag(UnitFactionGroup,p.side,"player")
        or not taxiFlag(TaxiFrame and TaxiFrame.IsVisible,true,TaxiFrame) then return end
    local from,root=safe(m.GetMapInfo,p.origin),safe(m.GetMapInfo,p.map)
    local types=Enum and Enum.UIMapType
    if field(from,"mapID")~=p.origin or field(from,"mapType")~=(types and types.Zone or 3)
        or field(from,"parentMapID")~=p.map or field(root,"mapID")~=p.map
        or field(root,"mapType")~=(types and types.Continent or 2) then return end
    local raw=rawTaxiPin()
    if not raw or raw.map~=p.raw.map or raw.x~=p.raw.x or raw.y~=p.raw.y then return end
    if refresh then
        if not taxiFlag(m.GetBestMapForUnit,originMap,"player") then return end
        x,y=coordinates(safe(m.GetPlayerMapPosition,originMap,"player"))
        if not x then return end
    end
    local w,X,Y,z=taxiGroundPose()
    local W,A,B=fromMap(originMap,{map=originMap,x=x,y=y})
    if w~=p.world or W~=w or (X-A)^2+(Y-B)^2>.10^2 or math.abs(z-p.z)>3
        or (p.x-X)^2+(p.y-Y)^2>150^2 then return end
    return w,X,Y
end
local function currentTaxiSnapshot()
    if not open or not liveBoard or liveBoard.generation~=openGeneration
        or safe(InCombatLockdown)==true or not rawequal(liveBoard.character,AT.char)
        or not liveBoard.build or buildEpoch()~=liveBoard.build then return end
    local side=safe(UnitFactionGroup,"player")
    if not ordinary(side) or (side~="Alliance" and side~="Horde")
        or not ordinary(liveBoard.faction) or side~=liveBoard.faction then return end
    local map,state=liveBoard.map,Enum and Enum.FlightPathState
    local m=C_Map
    if not state or not num(state.Current) or not num(state.Reachable) or not m then return end
    local originMap=safe(m.GetBestMapForUnit,"player")
    if not positiveID(originMap) then return end
    local x,y=coordinates(safe(m.GetPlayerMapPosition,originMap,"player"))
    if not x then return end
    local board,alt=liveBoard,liveBoard.alternative
    local current,missing=taxiSnapshot(map,state,board.known,originMap,x,y,alt)
    if current or not missing or not alt then return current end
    local world,X,Y=usableSecondaryTaxiBoard(alt,m,originMap,x,y)
    if world==nil then return end
    local other=taxiSnapshot(alt.map,state,nil,originMap,x,y)
    local slot=other and other.slots[board.id]
    local count=safe(NumTaxiNodes)
    if not slot or slot~=alt.slot or not positiveID(count) or count>1024 or slot>count
        or not sameTaxiPose(alt.board,other.current,world,X,Y)
        or not taxiFlag(TaxiNodeGetType,"CURRENT",slot) or not taxiFlag(TaxiNodeName,alt.board.name,slot)
        or not rawequal(board,liveBoard) or not open or board.generation~=openGeneration
        or not rawequal(board.character,AT.char) or board.build~=buildEpoch()
        or not usableSecondaryTaxiBoard(alt,m,originMap,x,y,true) then return end
    other.alternate=true
    return other
end

local function liveTaxiReachable(snapshot,id)
    local row=snapshot and snapshot.nodes[id]
    return row and field(row,"state")==snapshot.reachable
        and field(row,"isMapLayerTransition")==false
end

local function stockTaxiNodeData(button)
    return button.taxiNodeData
end

local function liveTaxiSlot(snapshot,id)
    if not snapshot or not open or snapshot.generation~=openGeneration then return end
    local slot=snapshot.slots[id]
    local count=safe(NumTaxiNodes)
    if not positiveID(slot) or not positiveID(count) or count>1024 or slot>count then return end
    local kind=safe(TaxiNodeGetType,slot)
    -- The stock controls may lag the fresh C_TaxiMap rows. Where the
    -- legacy API exposes a positive name, it must corroborate this slot.
    local expected=field(snapshot.nodes[id],"name")
    local name=safe(TaxiNodeName,slot)
    local conflict=type(name)=="string" and ordinary(name) and name~=""
        and type(expected)=="string" and expected~=name
    local button=_G["TaxiButton"..slot]
    if ordinary(button) and button and safe(button.IsVisible,button)==true then
        -- Some stock controls expose a native node token as well as the
        -- reused button ID. A positively different token wins.
        local token=field(safe(stockTaxiNodeData,button),"nodeID")
        if positiveID(token) and token~=id then conflict=true end
    end
    return slot,ordinary(kind) and kind or nil,conflict
end

local function unavailableTaxiState(kind)
    return kind=="UNREACHABLE" or kind=="DISTANT" or kind=="CURRENT" or kind=="NONE"
end

local function visibleFlightCandidates(learned,snapshot)
    local selection,old,seen={},{},{}
    for index,id in ipairs(learned) do
        if index>MAX_LANDS then break end
        if positiveID(id) and liveTaxiReachable(snapshot,id) and not seen[id] then
            selection[#selection+1]=id;seen[id]=true;old[id]=true
        end
    end
    for _,id in ipairs(snapshot.available) do
        if #selection>=MAX_LANDS then break end
        if not seen[id] then selection[#selection+1]=id;seen[id]=true end
    end
    return selection,old
end
local function freshLandingMatches(map,row,known)
    local live=location(map,row)
    -- A state change alone is not a new discovered destination. The
    -- faction-filtered map directory must identify the same physical node.
    return live and live.id==known.id and live.name==known.name
        and math.abs(live.x-known.x)<=.00001 and math.abs(live.y-known.y)<=.00001
end
-- Only a proven native choice under the currently open, manual stock pin
-- may displace a competing saved station. Offline estimates stay estimates.
local function rawPinCoversGoal(goal)
    local raw=rawTaxiPin()
    if not raw then return end
    local w,x,y=fromMap(raw.map,raw)
    local W,X,Y=fromMap(goal.map,goal)
    if num(w) and W==w and (x-X)^2+(y-Y)^2<=.10^2 then return raw,w end
end
local function manualFlightWitness(origin,goal,snapshot,allowOpen)
    local board,m,taxi,character=liveBoard,C_Map,C_TaxiMap,AT.char
    local opening=manualBoardOpening
    if not open or not board or not opening or opening.generation~=openGeneration or opening.id~=board.id
        or not rawequal(opening.character,character) or not snapshot or snapshot.generation~=openGeneration
        or not rawequal(board.character,character) or not taxiFlag(TaxiFrame and TaxiFrame.IsVisible,true,TaxiFrame)
        or not m or not taxi or not taxiFlag(m.GetBestMapForUnit,origin.map,"player") then return end
    local build=buildEpoch()
    if build~="71139" and build~="71309" and build~="71346" or board.build~=build
        or not taxiFlag(UnitFactionGroup,board.faction,"player") then return end
    local raw,pinWorld
    local scoped=opening.openScope
    if scoped then
        if not allowOpen then return end
        raw,pinWorld=scoped.goal,scoped.world
    else raw,pinWorld=rawPinCoversGoal(goal) end
    if not raw or opening.map~=raw.map or opening.x~=raw.x or opening.y~=raw.y then return end
    local w,x,y,z=taxiGroundPose()
    if w~=pinWorld or w~=opening.world or math.abs(z-opening.bodyZ)>3
        or (x-opening.bodyX)^2+(y-opening.bodyY)^2>150^2 then return end
    local active=safe(m.GetMapInfo,origin.map)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if field(active,"mapID")~=origin.map or field(active,"mapType")~=zone then return end
    local u,v=coordinates(safe(m.GetPlayerMapPosition,origin.map,"player"))
    if not u then return end
    local A,X,Y=fromMap(origin.map,origin)
    local B,px,py=fromMap(origin.map,{x=u,y=v})
    if A~=w or B~=w or (X-x)^2+(Y-y)^2>.10^2 or (px-x)^2+(py-y)^2>.10^2
        or scoped and not scoped.current(origin,goal,w,x,y,z) then return end
    return {map=raw.map,x=raw.x,y=raw.y,world=w,bodyX=x,bodyY=y,bodyZ=z,openScope=scoped,
        character=character,board=board,api=m,taxi=taxi,best=m.GetBestMapForUnit,
        position=m.GetPlayerMapPosition,forward=m.GetWorldPosFromMapPos,info=m.GetMapInfo,
        all=taxi.GetAllTaxiNodes,directory=taxi.GetTaxiNodesForMap,native=AT.GetNativeUserWaypoint,
        has=m.HasUserWaypoint,body=UnitPosition,generation=openGeneration,
        stockCount=NumTaxiNodes,stockType=TaxiNodeGetType,stockName=TaxiNodeName,
        stockHops=GetNumRoutes,stockSlot=TaxiGetNodeSlot}
end
local function sameManualFlightWitness(a,b)
    return b and rawequal(a.openScope,b.openScope) and a.map==b.map and a.x==b.x and a.y==b.y and a.world==b.world
        and (a.bodyX-b.bodyX)^2+(a.bodyY-b.bodyY)^2<=.10^2 and math.abs(a.bodyZ-b.bodyZ)<=1
        and a.generation==b.generation and rawequal(a.character,b.character) and rawequal(a.board,b.board)
        and rawequal(a.api,b.api) and rawequal(a.taxi,b.taxi) and rawequal(a.best,b.best)
        and rawequal(a.position,b.position) and rawequal(a.forward,b.forward) and rawequal(a.info,b.info)
        and rawequal(a.all,b.all) and rawequal(a.directory,b.directory) and rawequal(a.native,b.native)
        and rawequal(a.has,b.has) and rawequal(a.body,b.body) and rawequal(a.stockCount,b.stockCount)
        and rawequal(a.stockType,b.stockType) and rawequal(a.stockName,b.stockName)
        and rawequal(a.stockHops,b.stockHops) and rawequal(a.stockSlot,b.stockSlot)
end
-- R94 already covers a competing master. At the same master the
-- world card must not favor an unconfirmed slot over the selected native
-- overlay winner. Verify that particular stock button and directed
-- chain under the same open board and exact stock pin.
local function confirmedSameBoardChoice(origin,goal,incumbent,choice,snapshot)
    local proof=manualFlightWitness(origin,goal,snapshot)
    local button=proof and safe(liveLandingButton,choice.land,snapshot)
    if not ordinary(button) or not button then return end
    local board,land=choice.board.id,choice.land.id
    local chain=liveFlightChain(board,land,snapshot)
    if not chain then return end
    local latest=currentTaxiSnapshot()
    if not latest or latest.board~=board or latest.generation~=snapshot.generation
        or latest.map~=snapshot.map or latest.slots[board]~=snapshot.slots[board]
        or latest.slots[land]~=snapshot.slots[land]
        or not freshLandingMatches(latest.map,latest.nodes[board],choice.board)
        or not freshLandingMatches(latest.map,latest.nodes[land],choice.land) then return end
    local _,nowSelectable=liveTaxiSlot(latest,incumbent.land.id)
    if nowSelectable=="REACHABLE" or not rawequal(safe(liveLandingButton,choice.land,latest),button) then return end
    local current=liveFlightChain(board,land,latest)
    if not current or #current~=#chain then return end
    for i=1,#chain do if chain[i]~=current[i] then return end end
    if not rawequal(safe(liveLandingButton,choice.land,latest),button)
        or not sameManualFlightWitness(proof,manualFlightWitness(origin,goal,latest)) then return end
    if open and openGeneration==proof.generation and rawequal(liveBoard,proof.board)
        and transitEnabled() then return current end
end
 
-- A positive contradiction is narrower than a missing flight chain. Only
-- change the existing choice when the ordered stock route actually names
-- another current terminal, and the next ranked option can be read twice.
local function manualTerminalFallback(origin,goal,first,second,snapshot)
    local slot=snapshot.slots[first.land.id]
    local count=safe(NumTaxiNodes)
    if snapshot.alternate or not positiveID(slot) or not positiveID(count) or count>1024 or slot>count then return end
    local hops=safe(GetNumRoutes,slot)
    if not positiveID(hops) or hops>math.min(count-1,64) then return end
    local last=safe(TaxiGetNodeSlot,slot,hops,false)
    if not positiveID(last) or last>count or last==slot then return end
    local board,lead,other=first.board.id,first.land.id,second and second.land.id
    local _,wrong,firstTrace=liveFlightChain(board,lead,snapshot,true)
    if not wrong then return end
    local proof=manualFlightWitness(origin,goal,snapshot)
    if not proof then return end
    local selectPin,pinEpoch=AT.GetSelectedUserWaypoint,AT.GetSignedOverviewPinEpoch
    local settings=AT.db
    local _,generation=safe(pinEpoch)
    if not num(generation) or not manualBoardOpening or generation~=manualBoardOpening.terminalEpoch then return end
    local function stillSelected()
        local selected,owner,raw=safe(selectPin)
        local _,same=safe(pinEpoch)
        return ordinary(owner) and owner==nil and num(raw) and raw==proof.map
            and checkedPoint(selected) and selected.map==goal.map and selected.x==goal.x and selected.y==goal.y
            and num(same) and same==generation and rawequal(settings,AT.db)
            and rawequal(selectPin,AT.GetSelectedUserWaypoint) and rawequal(pinEpoch,AT.GetSignedOverviewPinEpoch)
    end
    if not stillSelected() then return end
    local left=safe(liveLandingButton,first.land,snapshot)
    if not ordinary(left) or not left then return end
    local function sameChain(a,b)
        if not a or not b or #a~=#b then return false end
        for i=1,#a do if a[i]~=b[i] then return false end end
        return true
    end
    local function conflict()
        -- A verified mismatch is not an alternate itinerary. Remove the
        -- actionable marker only while both the original button and its
        -- different native last stop are witnessed on this exact board.
        local contradictory=location(snapshot.map,snapshot.nodes[wrong])
        if not contradictory then return end
        local terminal=safe(liveLandingButton,contradictory,snapshot)
        if not ordinary(terminal) or not terminal or rawequal(terminal,left) then return end
        local function current()
            if not transitEnabled() or not open or openGeneration~=proof.generation
                or not rawequal(proof.board,liveBoard) or not stillSelected() then return end
            local latest=currentTaxiSnapshot()
            if not latest or latest.alternate or latest.board~=board or latest.map~=snapshot.map
                or latest.generation~=snapshot.generation then return end
            local _,ending,trace=liveFlightChain(board,lead,latest,true)
            if ending~=wrong or not sameChain(firstTrace,trace) or not taxiFlag(GetNumRoutes,hops,slot)
                or not taxiFlag(TaxiGetNodeSlot,last,slot,hops,false) then return end
            -- The hop read itself may refresh the board or stale a slot.
            -- Re-bind directory, buttons, actor, phase and pin afterwards.
            local directory,dup=discovered(snapshot.map,true,1024)
            if not dup then return end
            for _,p in ipairs({first.board,first.land,contradictory}) do
                local d=directory[p.id]
                if dup[p.id] or not d or d.name~=p.name or d.x~=p.x or d.y~=p.y
                    or latest.slots[p.id]~=snapshot.slots[p.id]
                    or not freshLandingMatches(snapshot.map,latest.nodes[p.id],p) then return end
            end
            return rawequal(left,safe(liveLandingButton,first.land,latest))
                and rawequal(terminal,safe(liveLandingButton,contradictory,latest))
                and sameManualFlightWitness(proof,manualFlightWitness(origin,goal,latest))
                and stillSelected() and open and openGeneration==proof.generation
                and rawequal(proof.character,AT.char) and rawequal(proof.board,liveBoard)
        end
        if current() then return nil,nil,nil,current end
    end
    if not second then return conflict() end
    local right=safe(liveLandingButton,second.land,snapshot)
    if not ordinary(right) or not right or rawequal(left,right) then return conflict() end
    local chain=liveFlightChain(board,other,snapshot)
    if not chain then return conflict() end
    local latest=currentTaxiSnapshot()
    if not latest or latest.alternate or latest.board~=board or latest.map~=snapshot.map
        or latest.generation~=snapshot.generation then return end
    local directory,dup=discovered(snapshot.map,true,1024)
    if not dup then return end
    local function sameNode(p)
        local d=directory[p.id]
        return not dup[p.id] and d and d.name==p.name and d.x==p.x and d.y==p.y
            and latest.slots[p.id]==snapshot.slots[p.id]
            and freshLandingMatches(snapshot.map,snapshot.nodes[p.id],p)
            and freshLandingMatches(latest.map,latest.nodes[p.id],p)
    end
    if not sameNode(first.board) or not sameNode(first.land) or not sameNode(second.land) then return end
    local function currentChoice()
        -- The caller still needs to anchor/wrap the advice. Check once
        -- more at publication, not on a timer or after the board closes.
        if not transitEnabled() or not open or openGeneration~=proof.generation
            or not rawequal(proof.board,liveBoard) then return end
        local _,terminal,contradiction=liveFlightChain(board,lead,latest,true)
        return terminal==wrong and sameChain(firstTrace,contradiction)
            and sameChain(chain,liveFlightChain(board,other,latest))
            and rawequal(left,safe(liveLandingButton,first.land,latest))
            and rawequal(right,safe(liveLandingButton,second.land,latest))
            and sameManualFlightWitness(proof,manualFlightWitness(origin,goal,latest))
            and stillSelected()
            -- Reading the second stock route can replace a reused first
            -- slot's native terminal during a taxi-map refresh.
            and taxiFlag(GetNumRoutes,hops,slot)
            and taxiFlag(TaxiGetNodeSlot,last,slot,hops,false)
            and stillSelected() and open and openGeneration==proof.generation and rawequal(proof.board,liveBoard)
    end
    return second,chain,currentChoice
end

-- The normal native overlay already has this choice. Match its
-- actionable chain only for the active, independently verified v7
-- point and the actual button that was offered on this same open board.
local function confirmedOpenBoardChoice(origin,goal,choice,snapshot)
    if not (manualBoardOpening and manualBoardOpening.openScope and not snapshot.alternate) then return end
    local proof=manualFlightWitness(origin,goal,snapshot,true)
    local button=proof and safe(liveLandingButton,choice.land,snapshot)
    if not ordinary(button) or not button then return end
    local board,land=choice.board.id,choice.land.id
    local chain=liveFlightChain(board,land,snapshot)
    if not chain then return end
    local function current()
        local latest=currentTaxiSnapshot()
        if not latest or latest.alternate or latest.board~=board or latest.map~=snapshot.map
            or latest.generation~=snapshot.generation or latest.slots[board]~=snapshot.slots[board]
            or latest.slots[land]~=snapshot.slots[land] then return end
        local actual=liveFlightChain(board,land,latest)
        if not actual or #actual~=#chain then return end
        for i=1,#chain do if chain[i]~=actual[i] then return end end
        local directory,dups=discovered(snapshot.map,true,1024)
        if not dups then return end
        for _,node in ipairs({choice.board,choice.land}) do
            local other=directory[node.id]
            if dups[node.id] or not other or other.name~=node.name or other.x~=node.x or other.y~=node.y
                or not freshLandingMatches(latest.map,latest.nodes[node.id],node) then return end
        end
        return rawequal(safe(liveLandingButton,choice.land,latest),button)
            and sameManualFlightWitness(proof,manualFlightWitness(origin,goal,latest,true))
            and rawequal(safe(liveLandingButton,choice.land,latest),button)
            and open and openGeneration==proof.generation and rawequal(liveBoard,proof.board)
    end
    if current() then return chain,current end
end

local function flightAdvice(origin,goal,currentOnly,snapshot)
    if not transitEnabled() then return end
    if not checkedPoint(origin) or not checkedPoint(goal) then return end
    currentOnly=currentOnly==true
    if currentOnly and not snapshot then return end
    local cache=evidence(false)
    if not cache then return end
    local direct=distance(origin,goal)
    if not direct or direct<1200 then return end
    local best,bestLive,bestActionable,lookup,approaches,directoryDuplicates=nil,nil,nil,{},{},{}
    local bestSelectable,overlayLanding,overlayYards
    local firstCurrent,nextCurrent
    local compareTerminal=snapshot and not snapshot.alternate and manualBoardOpening
        and manualBoardOpening.generation==snapshot.generation and num(manualBoardOpening.terminalEpoch)
    local allowPreference=not currentOnly and snapshot~=nil
    for id,entry in pairs(cache) do
        local map,landing=field(entry,"map"),field(entry,"land")
        local alternate=snapshot and snapshot.alternate and snapshot.board==id
        if alternate then map,landing=snapshot.map,{} end
        if positiveID(id) and positiveID(map) and type(landing)=="table" and (not currentOnly or id==snapshot.board) then
            if not lookup[map] then
                local wantNew=snapshot and snapshot.map==map and (snapshot.available~=nil or allowPreference)
                lookup[map],directoryDuplicates[map]=discovered(map,wantNew,alternate and 1024 or nil)
            end
            approaches[map]=approaches[map] or {}
            local board=lookup[map][id]
            if alternate and board then
                local observed=snapshot.current
                local disagreement=distance(observed,board)
                if not directoryDuplicates[map] or directoryDuplicates[map][id] or observed.name~=board.name
                    or not disagreement or disagreement>.10 then board=nil end
            end
            local departure=board and distance(origin,board)
            if departure then
                local candidates,old=landing,nil
                if snapshot and snapshot.available and snapshot.board==id and snapshot.map==map then
                    -- Current observed reachability is enough to suggest
                    -- a newly readable landing during this open screen.
                    -- Neither this list nor its slots enter saved history.
                    candidates,old=visibleFlightCandidates(landing,snapshot)
                end
                for index,landID in ipairs(candidates) do
                    if index>MAX_LANDS then break end
                    local land=positiveID(landID) and id~=landID and lookup[map][landID]
                    if land and old and not old[landID] and (not directoryDuplicates[map] or directoryDuplicates[map][landID]
                        or not freshLandingMatches(map,snapshot.nodes[landID],land)) then
                        land=nil
                    end
                    local liveKind
                    if land and open and liveBoard and liveBoard.id==id and liveBoard.generation==openGeneration then
                        if not liveTaxiReachable(snapshot,landID) then land=nil
                        else
                            local _,kind,conflict=liveTaxiSlot(snapshot,landID)
                            liveKind=kind
                            if conflict or unavailableTaxiState(liveKind)
                                or alternate and liveKind~="REACHABLE" then land=nil end
                        end
                    end
                    local arrival=land and approaches[map][landID]
                    if land and arrival==nil then
                        arrival=distance(land,goal) or false
                        approaches[map][landID]=arrival
                    end
                    if arrival then
                        local yards=departure+arrival
                        local improvement=direct-yards
                        if improvement>=math.max(450,direct*.25) then
                            -- On the open board a selectable stock slot is
                            -- more useful than a closer unconfirmed text cue.
                            -- Preserve the ordinary distance rank if no slot
                            -- is confirmed, or when planning off the board.
                            local live=currentOnly and liveKind=="REACHABLE"
                            local better=live and bestLive or best
                            local oldWinner=(live and not bestLive) or not better or yards<better.groundYards
                                or yards==better.groundYards and (id<better.board.id or id==better.board.id and landID<better.land.id)
                            local duplicates=allowPreference and directoryDuplicates[map]
                            if allowPreference and snapshot.board==id and snapshot.map==map and liveKind=="REACHABLE"
                                and (not overlayYards or yards<overlayYards
                                    or yards==overlayYards and landID<overlayLanding) then
                                overlayLanding,overlayYards=landID,yards
                            end
                            local actionWinner=duplicates and snapshot.board==id and snapshot.map==map
                                and liveKind=="REACHABLE" and not duplicates[id] and not duplicates[landID]
                                and (not bestActionable or yards<bestActionable.groundYards
                                    or yards==bestActionable.groundYards and landID<bestActionable.land.id)
                                and freshLandingMatches(map,snapshot.nodes[id],board)
                                and freshLandingMatches(map,snapshot.nodes[landID],land)
                            local nextRank=compareTerminal and snapshot.board==id and snapshot.map==map
                                and liveKind=="REACHABLE" and (not nextCurrent or yards<nextCurrent.groundYards
                                    or yards==nextCurrent.groundYards and landID<nextCurrent.land.id)
                            if oldWinner or actionWinner or nextRank then
                                local option={board=board,land=land,groundYards=yards,improvement=improvement,
                                    metric="straight-line ground access",alternate=alternate==true or nil,
                                    detail="Open the flight map at "..board.name.." and confirm "..land.name.." is available."}
                                if oldWinner then
                                    if live then bestLive=option
                                    else best,bestSelectable=option,liveKind=="REACHABLE" end
                                end
                                if actionWinner then bestActionable=option end
                                if nextRank then
                                    if not firstCurrent or yards<firstCurrent.groundYards
                                        or yards==firstCurrent.groundYards and landID<firstCurrent.land.id then
                                        nextCurrent,firstCurrent=firstCurrent,option
                                    else nextCurrent=option end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    best=bestLive or best
    if not best then return end
    if bestActionable and best.board.id~=bestActionable.board.id then
        if manualBoardOpening and manualBoardOpening.openScope then
            if bestActionable.land.id==overlayLanding then
                local chain,current=confirmedOpenBoardChoice(origin,goal,bestActionable,snapshot)
                if chain then best=bestActionable;best.liveChain=chain;best.liveOpenChoice=current end
            end
        else
            local proof=manualFlightWitness(origin,goal,snapshot)
            local chain=proof and liveFlightChain(bestActionable.board.id,bestActionable.land.id,snapshot)
            if chain and sameManualFlightWitness(proof,manualFlightWitness(origin,goal,snapshot)) then
                best=bestActionable;best.liveChain=chain
            end
        end
    elseif bestActionable and not bestSelectable and best.land.id~=bestActionable.land.id
        and bestActionable.land.id==overlayLanding then
        local chain=confirmedSameBoardChoice(origin,goal,best,bestActionable,snapshot)
        if chain then best=bestActionable;best.liveChain=chain end
    end
    local liveConflict
    if firstCurrent and best.board.id==firstCurrent.board.id and best.land.id==firstCurrent.land.id then
        local alternate,chain,stillCurrent,contradiction=manualTerminalFallback(origin,goal,firstCurrent,nextCurrent,snapshot)
        if alternate then best=alternate;best.liveChain=chain;best.liveTerminal=stillCurrent
        else liveConflict=contradiction end
    end
    -- A recovered screen must expose the actual ordered stock route.
    -- Never backfill missing hops from local or previously learned topology.
    if best.alternate then
        best.liveChain=best.liveChain or liveFlightChain(best.board.id,best.land.id,snapshot)
        if not best.liveChain then return end
    end
    local gap=distance(origin,best.board)
    if snapshot and snapshot.board==best.board.id and gap and gap<=150 then
        if liveConflict then
            return {instruction="Flight not confirmed: the game reports a different last stop. Check the flight map.",
                stage="confirm_flight",liveConflict=liveConflict}
        end
        best.instruction="Optional flight: select "..best.land.name.." on the flight map."
        best.stage="choose_flight"
    elseif gap and gap<=40 then
        best.instruction="Optional flight: speak to the flight master at "..best.board.name.." and select "..best.land.name.."."
        best.stage="open_flight_map"
    else
        local area=field(safe(C_Map and C_Map.GetMapInfo,best.board.map),"name")
        local where=""
        if type(area)=="string" and #area>0 and #area<=180 and not area:find("[%c|]") then
            where=string.format(" (%s %.1f, %.1f)",area,best.board.x*100,best.board.y*100)
        end
        best.instruction="Optional flight: go to "..best.board.name..where..", then fly to "..best.land.name.."."
        best.stage="approach"
    end
    return best
end

function AT.GetFlightRouteAdvice(origin,goal,currentOnly)
    if not transitEnabled() or not checkedPoint(origin) or not checkedPoint(goal) then return end
    local snapshot=currentTaxiSnapshot()
    if not snapshot and currentOnly~=true and open and liveBoard
        and taxiFlag(TaxiFrame and TaxiFrame.IsVisible,true,TaxiFrame) and rawPinCoversGoal(goal) then
        -- A world-card read may have seen the dropout before the cue.
        -- Allow one invalidation when the still-open native route returns.
        manualCuePending=openGeneration
    end
    local advice=flightAdvice(origin,goal,currentOnly,snapshot)
    if advice and advice.liveConflict and not advice.liveConflict() then return end
    if not advice or advice.stage~="choose_flight" then return advice end
    -- Reachable directory rows do not by themselves identify a selectable
    -- button on the open stock board. The private overlay keeps its
    -- existing landing precedence; only the actionable wording is gated.
    local view,board,character=TaxiFrame,liveBoard,AT.char
    local visible=ordinary(view) and view and view.IsVisible
    local button
    if snapshot and taxiFlag(visible,true,view) then
        button=safe(liveLandingButton,advice.land,snapshot)
    end
    if not (ordinary(button) and button and open and board and openGeneration==snapshot.generation
        and rawequal(board,liveBoard) and rawequal(character,AT.char) and rawequal(view,TaxiFrame)
        and taxiFlag(UnitFactionGroup,board.faction,"player")
        and rawequal(visible,view.IsVisible) and taxiFlag(visible,true,view)) then
        advice.instruction="Flight option: check whether "..advice.land.name.." is available. Its button is not confirmed."
        advice.stage="confirm_flight"
    end
    if advice.liveTerminal and (advice.stage~="choose_flight" or not advice.liveTerminal()) then return end
    if advice.liveOpenChoice and (advice.stage~="choose_flight" or not advice.liveOpenChoice()) then return end
    return advice
end

-- Exact quest IDs and endpoints, never quest titles or a broad zone category.
-- Dock coordinates are advisory, not walkable mesh anchors.
-- https://worldofwarcraft.blizzard.com/en-gb/news/24304071/world-of-warcraft-forever-found-photos-panel-recap
-- https://guildloot.de/en/quest/forever/95296-shipping-and-handling/
-- https://db.icy-veins.com/wow-forever/quests/95472
-- https://www.wowhead.com/forever/guide/flight-points-zeppelins-and-ships
local steam={map=1446,x=.686,y=.230,name="Steamwheedle Port"}
local powder={map=2548,x=.806,y=.546,name="Powderfuse Port"}
local friz={map=2548,x=.7707,y=.5297}
local wharfmaster={map=1446,x=.6756,y=.2314}
local ferryTrips={
    [95144]={board=steam,land=powder,goal=friz,ready=true},
    [95296]={board=powder,land=steam,goal=wharfmaster},
    [95472]={board=steam,land=powder,goal=friz},
}

local skycutterTrips,projectShipStop
local function verifiedTransportBuild()
    -- 71346 TaxiNodes, TaxiPath and TaxiPathNode match the previously
    -- verified 71309 exports. Every stop still needs native chart proof.
    local build=buildEpoch()
    return build=="71139" or build=="71309" or build=="71346"
end
local function activeTrip(origin,quest)
    if not transitEnabled() then return end
    if not positiveID(quest) or not checkedPoint(origin)
        or safe(UnitOnTaxi,"player")==true or safe(InCombatLockdown)==true then return end
    local trip=ferryTrips[quest] or skycutterTrips and skycutterTrips[quest]
    if not trip or origin.map~=trip.board.map or safe(C_QuestLog and C_QuestLog.IsOnQuest,quest)~=true
        or trip.ready and safe(AT.IsQuestTurnInNavigation,quest)~=true then return end
    if trip.mode=="skycutter" then
        local _,_,race=safe(UnitRace,"player")
        local side=safe(UnitFactionGroup,"player")
        if not ordinary(race) or race~=trip.race or not ordinary(side) or side~=trip.side
            or not verifiedTransportBuild() then return end
    end
    return trip
end

-- The customs objective can lack a native point before arrival. This point
-- is for displaying transit advice only, not for changing readiness or GPS.
function AT.GetFerryRouteAdviceGoal(origin,quest)
    local trip=activeTrip(origin,quest)
    if not trip then return end
    return {map=trip.goal.map,x=trip.goal.x,y=trip.goal.y}
end

-- Tower map coordinates alone cannot distinguish the ground from the
-- boarding platform. Only ferry advice uses the dock proximity stage.
function AT.IsAtFerryAdviceDock(origin,board)
    return board and origin.map==board.map
        and math.abs(origin.x-board.x)<=.008 and math.abs(origin.y-board.y)<=.008
end

local function describeFerry(origin,board,land,mode)
    mode=mode or "ferry"
    local atDock=AT.IsAtFerryAdviceDock(origin,board)
    -- Proximity is a map-plane check only. Even over the exact tower
    -- coordinates, this does not establish the upper boarding platform.
    local platform=(mode=="zeppelin" or mode=="skycutter") and
        (" from the boarding platform at "..board.name..".") or ""
    local suffix="take the "..mode.." to "..land.name
    local coords=origin.map==1454 and board.map==1411 and mode=="zeppelin"
        and string.format(" (Durotar %.1f, %.1f)",board.x*100,board.y*100)
        or string.format(" (%.1f, %.1f)",board.x*100,board.y*100)
    return {mode=mode,instruction=atDock and ("Take the "..mode.." to "..land.name..platform)
        or ("Go to "..board.name..coords..", then "..suffix),
        board={map=board.map,x=board.x,y=board.y},land={map=land.map,x=land.x,y=land.y}}
end

function AT.GetFerryRouteAdvice(origin,goal,quest)
    local trip=activeTrip(origin,quest)
    if not trip or not checkedPoint(goal) or goal.map~=trip.goal.map
        or math.abs(goal.x-trip.goal.x)>.006 or math.abs(goal.y-trip.goal.y)>.006 then return end
    if trip.mode=="skycutter" then
        local board,land=projectShipStop(trip.board),projectShipStop(trip.land)
        if not board or not land then return end
        return describeFerry(origin,board,land,trip.mode)
    end
    return describeFerry(origin,trip.board,trip.land)
end

-- Native Forever TaxiPathNode stops, path 241, build 1.60.1.71139.
-- The paired neutral route is documented by Blizzard's Classic travel guide.
-- Independent data check: Shortest Path Forever v1.51.3, Data/Routes.lua.
-- These are ship stop anchors for advice only, never walking endpoints.
local ratchetDock={map=1413,world=1,wx=-1005.6,wy=-3841.6,x=.638,y=.388,name="Ratchet"}
local bootyDock={map=1434,world=0,wx=-14277.7,wy=582.9,x=.257,y=.731,name="Booty Bay"}
-- Two-stop Alliance routes: TaxiPathNode paths 292 and 11616, same build.
-- Do not treat Menethil's other pier or Auberdine's other boats as endpoints.
-- Alliance path 11167 runs in this order, not as three round trips.
-- Stop anchors cross-checked against the archived 71139 TaxiPathNode export.
local menethilLoop={map=1437,world=0,wx=-3709.5,wy=-575.1,x=.045,y=.567,name="Menethil Harbor"}
local southshoreLoop={map=1424,world=0,wx=-1102.6,wy=-554.7,x=.507,y=.704,name="Southshore"}
local auberdineLoop={map=1439,world=1,wx=6406.2,wy=823.1,x=.323,y=.441,name="Auberdine"}
local southshoreCircuit={menethilLoop,southshoreLoop,auberdineLoop}
-- Shared dock evidence for manual pins and the two exact hand-in quests.
local hordeSkyBoard={map=2521,world=2991,wx=1952.1,wy=1017.1,x=.578,y=.810,name="Windshapers Dock"}
local hordeSkyLand={map=1412,world=1,wx=-802,wy=366.5,x=.343,y=.261,name="Skywatch Plateau"}
local allianceSkyBoard={map=2521,world=2991,wx=1848.3,wy=569.1,x=.658,y=.838,name="Valanaar east dock"}
local allianceSkyLand={map=1416,world=0,wx=544.8,wy=424.2,x=.128,y=.512,name="Dalaran skycutter dock"}
skycutterTrips={
    [94946]={board=allianceSkyBoard,land=allianceSkyLand,goal={map=1416,x=.123,y=.563},ready=true,mode="skycutter",side="Alliance",race=95},
    [95349]={board=hordeSkyBoard,land=hordeSkyLand,goal={map=1412,x=.3342,y=.2246},ready=true,mode="skycutter",side="Horde",race=96},
}
-- Path 285's Orgrimmar arrival is inside the city chart. The separate
-- Undercity tower sits outside that chart and must not use this alias.
local orgrimmarFromGromgol={map=1411,world=1,wx=1360.9,wy=-4631.3,x=.505,y=.127,name="Orgrimmar zeppelin tower"}
local gromgolToOrgrimmar={map=1434,world=0,wx=-12464,wy=231.6,x=.312,y=.304,name="Grom'gol zeppelin tower"}
-- Path 301 is a different pair of platforms on the same continent.
local gromgolToUndercity={map=1434,world=0,wx=-12406.9,wy=211.8,x=.315,y=.291,name="Grom'gol zeppelin tower"}
local undercityToGromgol={map=1420,world=0,wx=2062.6,wy=235.3,x=.619,y=.589,name="Undercity zeppelin tower"}
-- Path 293. Do not conflate its Auberdine pier with another ferry.
local ruttheranDock={map=1438,world=1,wx=8532.0,wy=1023.7,x=.548,y=.972,name="Rut'theran Village"}
local auberdineRuttheran={map=1439,world=1,wx=6594.4,wy=759.8,x=.333,y=.398,name="Auberdine"}
-- Native TaxiPathNode path 302. Distinct from the nearby Grom'gol-service towers.
local orgrimmarToUndercity={map=1411,world=1,wx=1318.1,wy=-4658,x=.510,y=.139,name="Orgrimmar zeppelin tower"}
local undercityToOrgrimmar={map=1420,world=0,wx=2062.4,wy=293,x=.606,y=.589,name="Undercity zeppelin tower"}
local knownShipPairs={
    {menethilLoop,southshoreLoop,"Alliance","ferry",true},
    {southshoreLoop,auberdineLoop,"Alliance","ferry",true},
    {auberdineLoop,menethilLoop,"Alliance","ferry",true},
    {ratchetDock,bootyDock},
    -- TaxiPathNode 11457; Horde Skyborne skycutter documented by quest
    -- 95349. The archived height belongs to the vehicle, not the platform.
    {hordeSkyBoard,hordeSkyLand,"Horde","skycutter",false,96},
    -- TaxiPathNode 11398; this dock is not the quest recipient.
    {allianceSkyBoard,allianceSkyLand,"Alliance","skycutter",false,95},
    -- Path 293: Rut'theran uses a different Auberdine pier from Stormwind
    -- and the Southshore circuit. The stop coordinates are ship anchors.
    {ruttheranDock,auberdineRuttheran,"Alliance"},
    {{map=1437,world=0,wx=-3905.2,wy=-585.8,x=.047,y=.638,name="Menethil Harbor"},
     {map=1445,world=1,wx=-4016.4,wy=-4740.6,x=.717,y=.567,name="Theramore"},"Alliance"},
    {{map=1439,world=1,wx=6548.3,wy=942.2,x=.305,y=.409,name="Auberdine"},
     {map=1453,world=0,wx=-8654.5,wy=1344.4,x=.218,y=.569,name="Stormwind Harbor"},"Alliance"},
    -- Horde zeppelin paths 285, 302 and 301. Town labels are distinct
    -- from the two adjacent platform positions for each taxi path.
    {orgrimmarFromGromgol,gromgolToOrgrimmar,"Horde","zeppelin"},
    {orgrimmarToUndercity,undercityToOrgrimmar,"Horde","zeppelin"},
    {gromgolToUndercity,undercityToGromgol,"Horde","zeppelin"},
}
-- TaxiPathNode 303: both 71139 Feralas stops share one chart.
-- Ship-stop anchors are for guidance only, never as walking vertices.
local moonDock={map=1444,world=1,wx=-4197.3,wy=3286.6,x=.31008,y=.39510,name="Feathermoon Stronghold"}
local coastDock={map=1444,world=1,wx=-4347.8,wy=2444.4,x=.43126,y=.42758,name="The Forgotten Coast"}
local function dockMatch(point,dock)
    return math.abs(point.x-dock.x)<=.002 and math.abs(point.y-dock.y)<=.002
end
function AT.GetFeralasFerryDeparture(origin,goal)
    if not checkedPoint(origin) or not checkedPoint(goal) or origin.map~=1444 or goal.map~=1444 then return end
    if dockMatch(origin,moonDock) and dockMatch(goal,coastDock) then return 1 end
    if dockMatch(origin,coastDock) and dockMatch(goal,moonDock) then return 2 end
end
projectShipStop=function(dock)
    -- Still require each exact endpoint to round-trip through the live chart.
    if not verifiedTransportBuild() or not C_Map then return end
    local point=safe(CreateVector2D,dock.wx,dock.wy)
    if not ordinary(point) or not point then return end
    local chart,p=safe(C_Map.GetMapPosFromWorldPos,dock.world,point,dock.map)
    if not ordinary(chart) or chart~=dock.map then return end
    local x,y=coordinates(p)
    if not x or math.abs(x-dock.x)>.015 or math.abs(y-dock.y)>.015 then return end
    local actual={map=chart,x=x,y=y,name=dock.name}
    local world,wx,wy=fromMap(chart,actual)
    if world~=dock.world or (wx-dock.wx)^2+(wy-dock.wy)^2>2^2 then return end
    return actual
end

-- Retire only the old boarding prompt while the stock map is still
-- reporting the departure but the independent body has verified dry
-- ground at the authored final shore. A berth itself has no floor
-- certificate; this never proves arrival, a vessel, or any walking leg.
function AT.HasStaleGroundedLocalFerryDeparture(origin,goal)
    if not (checkedPoint(origin) and checkedPoint(goal)) then return false end
    local from,to,shore,via
    if origin.map==menethilLoop.map and goal.map==southshoreLoop.map then
        from,to=menethilLoop,southshoreLoop
    elseif origin.map==southshoreLoop.map and goal.map==menethilLoop.map then
        from,to,via=southshoreLoop,menethilLoop,auberdineLoop
    elseif origin.map==moonDock.map and goal.map==coastDock.map then
        local direction=AT.GetFeralasFerryDeparture(origin,goal)
        if direction==1 then from,to,shore=moonDock,coastDock,5422
        elseif direction==2 then from,to,shore=coastDock,moonDock,6651 end
    end
    if not from or not to or not dockMatch(origin,from) or not dockMatch(goal,to) then return false end
    local maps,settings,character=C_Map,AT.db,AT.char
    local body,build=UnitPosition,buildEpoch()
    if not (maps and settings and character and verifiedTransportBuild()
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil) then return false end
    local best,info,pose=maps.GetBestMapForUnit,maps.GetMapInfo,maps.GetPlayerMapPosition
    local fwd,inv,vector=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,CreateVector2D
    local read,nav,epochRead=AT.GetNativeUserWaypoint,AT.GetWalkingNavigationID,AT.GetSignedOverviewPinEpoch
    local ground,landShore=AT.IsRecoveredWaypointOriginGround,AT.GetFeathermoonDryShore
    local has,get=maps.HasUserWaypoint,maps.GetUserWaypoint
    local function nilAddon(v) return ordinary(v) and v==nil end
    local function same(a,b)
        return checkedPoint(a) and checkedPoint(b) and a.map==b.map and a.x==b.x and a.y==b.y
    end
    local function phase()
        return C_Map==maps and AT.db==settings and AT.char==character and transitEnabled()
            and nilAddon(OpenMap) and nilAddon(OpenMapAPI) and nilAddon(MapWiseAPI)
            and buildEpoch()==build and safe(UnitFactionGroup,"player")=="Alliance"
            and safe(InCombatLockdown)==false and safe(IsIndoors)==false and safe(IsInInstance)==false
            and safe(IsSwimming)==false and safe(IsFlying)==false and safe(IsFalling)==false
            and safe(UnitOnTaxi,"player")==false and safe(UnitInVehicle,"player")==false
            and safe(UnitIsDeadOrGhost,"player")==false and nilAddon(safe(AT.GetWalkingTravelSuspension))
            and rawequal(body,UnitPosition) and rawequal(maps.GetBestMapForUnit,best) and safe(best,"player")==origin.map
            and rawequal(maps.GetMapInfo,info) and rawequal(maps.GetPlayerMapPosition,pose)
            and rawequal(maps.GetWorldPosFromMapPos,fwd) and rawequal(maps.GetMapPosFromWorldPos,inv)
            and rawequal(CreateVector2D,vector) and rawequal(AT.GetNativeUserWaypoint,read)
            and rawequal(maps.HasUserWaypoint,has) and rawequal(maps.GetUserWaypoint,get)
            and rawequal(AT.GetWalkingNavigationID,nav) and rawequal(AT.GetSignedOverviewPinEpoch,epochRead)
            and rawequal(AT.IsRecoveredWaypointOriginGround,ground) and rawequal(AT.GetFeathermoonDryShore,landShore)
    end
    local function pin()
        local q,k=safe(nav)
        return num(q) and q==-1 and ordinary(k) and k=="waypoint" and safe(has)==true and same(safe(read),goal)
            and (type(AT.IsLevelGuideNativeWaypoint)~="function" or safe(AT.IsLevelGuideNativeWaypoint,goal)==false)
            and (type(AT.IsActiveTownServiceWaypoint)~="function" or safe(AT.IsActiveTownServiceWaypoint,goal)==false)
    end
    local function typed(id,t,parent)
        local row=safe(info,id)
        return field(row,"mapID")==id and field(row,"mapType")==t and field(row,"parentMapID")==parent
    end
    if not phase() then return false end
    local X,Y,Z,W=safe(body,"player")
    if not (num(X) and num(Y) and num(Z) and num(W) and W==to.world
        and (X-to.wx)^2+(Y-to.wy)^2<=128^2 and (X-from.wx)^2+(Y-from.wy)^2>128^2) then return false end
    local k=Enum and Enum.UIMapType
    local root=W==0 and 1415 or 1414
    if not (typed(root,k and k.Continent or 2,947) and typed(from.map,k and k.Zone or 3,root)
        and typed(to.map,k and k.Zone or 3,root) and pin() and projectShipStop(from)
        and projectShipStop(to) and (not via or projectShipStop(via))) then return false end
    local token,epoch=safe(epochRead)
    if not (ordinary(token) and type(token)=="table" and num(epoch)) then return false end
    local u,v=coordinates(safe(pose,origin.map,"player"))
    if not u or u~=origin.x or v~=origin.y then return false end
    local w,a,b=fromMap(origin.map,origin)
    local area,g,h=fromMap(goal.map,goal)
    local id,dest=safe(inv,W,safe(vector,X,Y),to.map)
    local U,V=coordinates(dest)
    if not (w==W and area==W and num(a) and num(b) and num(g) and num(h)
        and (a-from.wx)^2+(b-from.wy)^2<=2^2 and (g-to.wx)^2+(h-to.wy)^2<=.10^2
        and id==to.map and U) then return false end
    local landing={map=id,x=U,y=V}
    local W2,x,y=fromMap(id,landing)
    if not (W2==W and num(x) and num(y) and (x-X)^2+(y-Y)^2<=.10^2
        and safe(ground,landing,W,X,Y,Z)==true and (not shore or safe(landShore,landing,false)==shore)) then return false end
    if not phase() or not pin() then return false end
    local A,B,C,D=safe(body,"player")
    local p,q=coordinates(safe(pose,origin.map,"player"))
    local n,e=safe(epochRead)
    return phase() and rawequal(n,token) and num(e) and e==epoch and p==u and q==v
        and num(A) and num(B) and num(C) and num(D) and D==W and (A-X)^2+(B-Y)^2<=.10^2 and math.abs(C-Z)<=.20
end

-- The opposite stop must be independently proved, with each native
-- chart on its own continent. Platforms are not interchangeable and
-- transport anchors never become walk goals.
local function zeppelinDryStageWitness(origin,goal,from,to,openAllowed,directOnly)
    local maps,character,db=C_Map,AT.char,AT.db
    if not maps or not transitEnabled() or not verifiedTransportBuild()
        or not checkedPoint(origin) or not checkedPoint(goal) then return end
    if not directOnly and origin.map==to.map then from,to=to,from end
    if origin.map~=from.map or goal.map~=to.map then return end
    local read,has,best,info,city,position,forward,inverse=maps.GetUserWaypoint,maps.HasUserWaypoint,
        maps.GetBestMapForUnit,maps.GetMapInfo,maps.IsCityMap,maps.GetPlayerMapPosition,
        maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
    local direct=AT.GetManualTaxiWalkingPin
    local function current()
        if not rawequal(maps,C_Map) or not rawequal(character,AT.char) or not rawequal(db,AT.db)
            or not transitEnabled() or not verifiedTransportBuild() or directOnly and buildEpoch()~="71346"
            or safe(UnitFactionGroup,"player")~="Horde"
            or not rawequal(read,maps.GetUserWaypoint) or not rawequal(has,maps.HasUserWaypoint)
            or not rawequal(best,maps.GetBestMapForUnit) or not rawequal(info,maps.GetMapInfo)
            or not rawequal(city,maps.IsCityMap) or not rawequal(position,maps.GetPlayerMapPosition)
            or not rawequal(forward,maps.GetWorldPosFromMapPos) or not rawequal(inverse,maps.GetMapPosFromWorldPos)
            or safe(best,"player")~=from.map then return end
        local present=safe(has)
        if not ordinary(present) or directOnly and present~=false
            or present~=true and (not openAllowed or present~=false) then return end
        local nav,kind=safe(AT.GetWalkingNavigationID)
        if not num(nav) or nav~=-1 or not ordinary(kind) or kind~="waypoint" then return end
        if present==true then
            local raw=safe(AT.GetNativeUserWaypoint)
            if checkedPoint(raw) and raw.map==goal.map and raw.x==goal.x and raw.y==goal.y
                and safe(AT.IsActiveTownServiceWaypoint,raw)~=true then return raw end
        elseif present==false and openAllowed and rawequal(direct,AT.GetManualTaxiWalkingPin) then
            -- This reader checks both stock APIs before and after reading
            -- the active OpenMap point. A coordinate-only, overview or
            -- provider-replaced read is not authority for the signed walk.
            local raw,owner,epoch,source=safe(direct,goal.map)
            if ordinary(source) and source=="openmap" and ordinary(owner) and type(owner)=="table" and num(epoch)
                and checkedPoint(raw) and raw.map==goal.map and raw.x==goal.x and raw.y==goal.y
                and rawequal(maps,C_Map) and rawequal(character,AT.char) and rawequal(db,AT.db)
                and rawequal(read,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
                and rawequal(direct,AT.GetManualTaxiWalkingPin) then
                return {map=raw.map,x=raw.x,y=raw.y,stageOpenOwner=owner,stageOpenEpoch=epoch,stageOpenReader=direct}
            end
        end
    end
    local initial=current()
    if not initial then return end
    local kinds=Enum and Enum.UIMapType
    local zone,continent=kinds and kinds.Zone or 3,kinds and kinds.Continent or 2
    local checkedRoot
    for _,p in ipairs({from,to}) do
        local parent=p.world==0 and 1415 or 1414
        if checkedRoot~=parent then
            local root=safe(info,parent)
            if field(root,"mapID")~=parent or field(root,"mapType")~=continent or field(root,"parentMapID")~=947 then return end
            checkedRoot=parent
        end
        local row=safe(info,p.map)
        if field(row,"mapID")~=p.map or field(row,"mapType")~=zone or field(row,"parentMapID")~=parent
            or safe(city,p.map)~=false then return end
        local stop=projectShipStop(p)
        if not stop then return end
        local w,x,y=fromMap(p.map,stop)
        if w~=p.world or (x-p.wx)^2+(y-p.wy)^2>.10^2 then return end
    end
    local w,x,y=fromMap(goal.map,goal)
    if w~=to.world or (x-to.wx)^2+(y-to.wy)^2>.10^2 then return end
    if from.world~=to.world then
        -- A cross-continent stage must survive a second native metadata
        -- sample after both stop transforms; no trust in the browsed map.
        for _,p in ipairs({from,to}) do
            local parent=p.world==0 and 1415 or 1414
            local row,root=safe(info,p.map),safe(info,parent)
            if field(row,"mapID")~=p.map or field(row,"mapType")~=zone or field(row,"parentMapID")~=parent
                or field(root,"mapID")~=parent or field(root,"mapType")~=continent
                or field(root,"parentMapID")~=947 or safe(city,p.map)~=false then return end
        end
    end
    local latest=current()
    if not latest then return end
    if initial.stageOpenOwner or latest.stageOpenOwner then
        if not rawequal(initial.stageOpenOwner,latest.stageOpenOwner)
            or initial.stageOpenEpoch~=latest.stageOpenEpoch
            or not rawequal(initial.stageOpenReader,latest.stageOpenReader) then return end
    end
    return latest
end

function AT.GetGromgolUndercityStageWitness(origin,goal)
    -- Path 301 has its own two signed dry approaches. Require the
    -- same exact active OpenMap owner/epoch proof as path 302, never
    -- an overview coordinate, competing stock pin, or boarding path.
    return zeppelinDryStageWitness(origin,goal,gromgolToUndercity,undercityToGromgol,true)
end
function AT.GetOrgrimmarUndercityStageWitness(origin,goal)
    return zeppelinDryStageWitness(origin,goal,orgrimmarToUndercity,undercityToOrgrimmar,true)
end

-- Path 285's outbound stop is distinct from the Undercity tower.
-- This adds only an actively owned, exact OpenMap berth on Durotar's
-- typed chart. The old stock and inland decisions stay separate.
function AT.GetGromgolOrgrimmarDirectStageWitness(origin,goal)
    return zeppelinDryStageWitness(origin,goal,gromgolToOrgrimmar,orgrimmarFromGromgol,true,true)
end

-- Exact native outbound path-285 witness for the separate Grom'gol
-- ordinary ground stage. The berth points are not walking destinations.
function AT.GetGromgolStagePinWitness(goal,origin,inland)
    local maps,character,settings=C_Map,AT.char,AT.db
    local function observed(fn,want,...)
        local v=safe(fn,...)
        return ordinary(v) and v==want
    end
    if not transitEnabled() or buildEpoch()~="71346" or not maps or not checkedPoint(goal)
        or (not inland and goal.map~=1411) or not observed(UnitFactionGroup,"Horde","player") then return end
    local direct,has,get=AT.GetManualTaxiWalkingPin,maps.HasUserWaypoint,maps.GetUserWaypoint
    local function exact(raw)
        return checkedPoint(raw) and raw.map==goal.map and raw.x==goal.x and raw.y==goal.y
    end
    local function owns()
        if not rawequal(maps,C_Map) or not rawequal(character,AT.char) then return end
        local present=safe(maps.HasUserWaypoint)
        if not ordinary(present) or present~=true and (not inland or present~=false) then return end
        local nav,kind=safe(AT.GetWalkingNavigationID)
        if not num(nav) or nav~=-1 or not ordinary(kind) or kind~="waypoint" then return end
        if present==true then
            local raw=safe(AT.GetNativeUserWaypoint)
            if exact(raw) and (not inland or safe(AT.IsActiveTownServiceWaypoint,raw)~=true) then return raw end
        elseif rawequal(direct,AT.GetManualTaxiWalkingPin)
            and rawequal(has,maps.HasUserWaypoint) and rawequal(get,maps.GetUserWaypoint) then
            -- Only the already-admitted inland path 285 option can add
            -- a direct OpenMap owner. A chart-derived pin or hidden
            -- stock claimant cannot supply the selected destination.
            local raw,owner,epoch,source=safe(direct,goal.map)
            if ordinary(source) and source=="openmap" and ordinary(owner) and type(owner)=="table"
                and num(epoch) and exact(raw) and observed(maps.IsCityMap,false,goal.map)
                and observed(maps.GetBestMapForUnit,1434,"player")
                and observed(UnitFactionGroup,"Horde","player") and buildEpoch()=="71346" and transitEnabled()
                and rawequal(maps,C_Map) and rawequal(character,AT.char) and rawequal(settings,AT.db)
                and rawequal(direct,AT.GetManualTaxiWalkingPin)
                and rawequal(has,maps.HasUserWaypoint) and rawequal(get,maps.GetUserWaypoint) then
                return {map=raw.map,x=raw.x,y=raw.y,stageOpenOwner=owner,stageOpenEpoch=epoch,stageOpenReader=direct}
            end
        end
    end
    local original=owns()
    if not original then return end
    local bw,bx,by=fromMap(goal.map,goal)
    if bw~=1 or (not inland and (bx-orgrimmarFromGromgol.wx)^2+(by-orgrimmarFromGromgol.wy)^2>.10^2) then return end
    if inland then
        -- The new case ends at the same signed pre-tower point, NOT the
        -- inland destination. Withhold if the other local departure is
        -- preferred by the existing coverage/ground-access ordering.
        if not checkedPoint(origin) or origin.map~=1434 then return end
        local a,b=coordinates(safe(maps.GetPlayerMapPosition,1434,"player"))
        if not a or math.abs(a-origin.x)>1e-7 or math.abs(b-origin.y)>1e-7 then return end
        local startWorld,px,py=fromMap(1434,origin)
        if startWorld~=0 then return end
        local info=safe(maps.GetMapInfo,goal.map)
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        if field(info,"mapID")~=goal.map or field(info,"mapType")~=zone
            or field(info,"parentMapID")~=1414 then return end
        if type(maps.IsCityMap)=="function" and not observed(maps.IsCityMap,false,goal.map) then return end
        local id,position=safe(maps.GetMapPosFromWorldPos,bw,safe(CreateVector2D,bx,by),goal.map)
        local u,v=coordinates(position)
        if not positiveID(id) or id~=goal.map or not u
            or math.abs(u-goal.x)>1e-7 or math.abs(v-goal.y)>1e-7 then return end
        local w,X,Y=fromMap(id,{x=u,y=v})
        if w~=bw or (X-bx)^2+(Y-by)^2>.10^2 then return end
        -- Of the supported Horde crossings, only this zeppelin and
        -- Booty Bay's boat originate in this zone. An exact Durotar
        -- destination prefers the same-zone arrival; otherwise compare
        -- the same geometric ground-access bound, not duration or ETA.
        local function gap(a,b,p)
            return math.sqrt((a-p.wx)^2+(b-p.wy)^2)
        end
        if goal.map==1413 or (goal.map~=1411 and gap(px,py,gromgolToOrgrimmar)+gap(bx,by,orgrimmarFromGromgol)
            >=gap(px,py,bootyDock)+gap(bx,by,ratchetDock)) then return end
    end
    local depart,land=projectShipStop(gromgolToOrgrimmar),projectShipStop(orgrimmarFromGromgol)
    if not depart or not land then return end
    local w,x,y=fromMap(1434,depart)
    local W,X,Y=fromMap(1411,land)
    if w~=0 or W~=1 or (x-gromgolToOrgrimmar.wx)^2+(y-gromgolToOrgrimmar.wy)^2>.10^2
        or (X-orgrimmarFromGromgol.wx)^2+(Y-orgrimmarFromGromgol.wy)^2>.10^2
        or (not inland and (X-bx)^2+(Y-by)^2>.10^2) then return end
    if inland and (not observed(maps.GetBestMapForUnit,1434,"player") or buildEpoch()~="71346"
        or not observed(UnitFactionGroup,"Horde","player")) then return end
    local latest=owns()
    if not latest then return end
    -- Preserve the same pin placement through the independent route
    -- and stop lookups. A matching replacement may solve separately.
    if original.stageOpenOwner or latest.stageOpenOwner then
        if not rawequal(original.stageOpenOwner,latest.stageOpenOwner)
            or original.stageOpenEpoch~=latest.stageOpenEpoch
            or not rawequal(original.stageOpenReader,latest.stageOpenReader) then return end
    end
    return latest
end

-- The verified neutral ferry can also advise a manual pin at the opposite
-- dock. This does not infer any route onward from the dock or draw over water.
-- Blizzard: https://news.blizzard.com/en-gb/article/24304071/world-of-warcraft-forever-found-photos-panel-recap
local function knownInterior()
    return safe(IsIndoors)==true or safe(IsInInstance)==true
end
-- Exact arrival-stop pins may get an option from another outdoor zone on
-- the departure continent. This is not a dry approach or a ranking claim.
local remoteStopArea={[1413]="The Barrens",[1434]="Stranglethorn Vale",
    [1437]="Wetlands",[1445]="Dustwallow Marsh",[1411]="Durotar",
    [1420]="Tirisfal Glades",[1424]="Hillsbrad Foothills",[1439]="Darkshore",[1453]="Stormwind City"}
-- Path 11167 is directional. From a different zone, prefer a direct ship
-- leg when it exists; this makes no claim about the fastest land approach.
local remoteCircuit={
    {auberdineLoop,menethilLoop},{auberdineLoop,southshoreLoop,menethilLoop},
    {southshoreLoop,auberdineLoop},
}
local function remoteTransport(origin,goal,side)
    if not verifiedTransportBuild() or safe(IsIndoors)~=false or safe(IsInInstance)~=false
        or safe(IsSwimming)==true or safe(IsFlying)==true then return end
    if not C_Map or not remoteStopArea[goal.map] then return end
    local candidates={}
    for _,pair in ipairs(knownShipPairs) do
        local from,to,faction,mode=pair[1],pair[2],pair[3],pair[4]
        -- Audited, bidirectional trips only. The race-limited skycutters
        -- and directed circuit still need their own departure evidence.
        local audited=(from==ratchetDock and to==bootyDock)
            or (from.map==1437 and to.map==1445 and faction=="Alliance")
            or (from.map==1411 and (to.map==1434 or to.map==1420) and faction=="Horde" and mode=="zeppelin")
            or (from.map==1439 and to.map==1453 and faction=="Alliance" and not mode)
        if audited and (not faction or faction==side) then
            if goal.map==from.map then from,to=to,from end
            if goal.map==to.map and origin.map~=from.map
                and math.abs(goal.x-to.x)<=.017 and math.abs(goal.y-to.y)<=.017 then
                candidates[#candidates+1]={from,to,mode}
            end
        end
    end
    if side=="Alliance" and origin.map~=menethilLoop.map and origin.map~=southshoreLoop.map
        and origin.map~=auberdineLoop.map then
        for _,trip in ipairs(remoteCircuit) do
            local from,to,via=trip[1],trip[2],trip[3]
            if goal.map==to.map and math.abs(goal.x-to.x)<=.017 and math.abs(goal.y-to.y)<=.017 then
                candidates[#candidates+1]={from,to,"ferry",via}
            end
        end
    end
    if #candidates==0 then return end
    local current=safe(C_Map.GetBestMapForUnit,"player")
    local chart=safe(C_Map.GetMapInfo,origin.map)
    if not positiveID(current) or current~=origin.map
        or field(chart,"mapType")~=(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3) then return end
    local world,x,y=fromMap(origin.map,origin)
    if not world then return end
    local id,position=safe(C_Map.GetMapPosFromWorldPos,world,safe(CreateVector2D,x,y),origin.map)
    local u,v=coordinates(position)
    if not positiveID(id) or id~=origin.map or not u then return end
    local w,X,Y=fromMap(id,{x=u,y=v})
    if w~=world or (X-x)^2+(Y-y)^2>2^2 then return end
    local option
    for _,pair in ipairs(candidates) do
        local from,to,mode,via=pair[1],pair[2],pair[3],pair[4]
        if world==from.world and world~=to.world then
            local board,land=projectShipStop(from),projectShipStop(to)
            local viaStop=via and projectShipStop(via)
            if board and land and (not via or viaStop) and dockMatch(goal,land) then
                if option then return end -- overlapping stops do not pick a trip for the player
                option={mode=mode=="zeppelin" and "zeppelin_option" or "ferry_option",
                    instruction=("%s (%s %.1f, %.1f) to %s%s. Walking approach not verified."):format(
                        board.name,remoteStopArea[from.map],board.x*100,board.y*100,land.name,
                        viaStop and (" via "..viaStop.name.."; stay aboard there") or "")}
            end
        end
    end
    return option
end
-- Classic/Forever capitals are narrow transit-chart witnesses, not permission
-- to treat any City, phased copy, interior or hostile chart as outdoor terrain.
-- Blizzard's Classic capital/faction mapping: news/23090134.
local crossingCapitals={
    [1453]={"Alliance",0},[1455]={"Alliance",0},[1457]={"Alliance",1},
    [1454]={"Horde",1},[1456]={"Horde",1},[1458]={"Horde",0},
}
function AT.IsKnownCrossingCapital(map)
    return positiveID(map) and crossingCapitals[map]~=nil
end
function AT.GetFriendlyCrossingCapitalWorld(map,side)
    local row=positiveID(map) and crossingCapitals[map]
    if not row or not ordinary(side) or row[1]~=side or not verifiedTransportBuild() or not C_Map then return end
    local info=safe(C_Map.GetMapInfo,map)
    local types=Enum and Enum.UIMapType
    local kind=field(info,"mapType")
    local zone,city=types and types.Zone or 3,types and types.City or 2
    if field(info,"mapID")~=map or (kind~=city and kind~=zone) then return end
    -- Match the native capital ancestry as well as its independently
    -- checked world coordinates. A UI parent or zoom alone never qualifies.
    local continent=row[2]==0 and 1415 or 1414
    local cursor,seen=field(info,"parentMapID"),{[map]=true}
    for _=1,4 do
        if not positiveID(cursor) or seen[cursor] then return end
        local parent=safe(C_Map.GetMapInfo,cursor)
        if field(parent,"mapID")~=cursor then return end
        local parentKind=field(parent,"mapType")
        if cursor==continent then
            if parentKind==(types and types.Continent or 2) then return row[2] end
            return
        end
        if parentKind~=zone then return end
        seen[cursor]=true
        cursor=field(parent,"parentMapID")
    end
end
function AT.IsKnownSameWorldCapitalTaxi(origin,goal,side)
    if not checkedPoint(origin) or not checkedPoint(goal) or not ordinary(side)
        or (side~="Alliance" and side~="Horde") then return false end
    local a,b=fromMap(origin.map,origin),fromMap(goal.map,goal)
    if (a~=0 and a~=1) or b~=a then return false end
    return (not AT.IsKnownCrossingCapital(origin.map) or AT.GetFriendlyCrossingCapitalWorld(origin.map,side)==a)
        and (not AT.IsKnownCrossingCapital(goal.map) or AT.GetFriendlyCrossingCapitalWorld(goal.map,side)==a)
end
function AT.IsTeldrassilTravelChart(id)
    return positiveID(id) and (id==1438 or id==1457)
end
-- Scope one island ferry to native Kalimdor / Eastern Kingdoms charts.
-- A hit on a UI map or a nearby coordinate cannot attest a different map.
local function classicTravelChart(map,world,isCapital)
    local types=Enum and Enum.UIMapType
    local zone,continent=types and types.Zone or 3,types and types.Continent or 2
    local mapInfo=safe(C_Map.GetMapInfo,map)
    if field(mapInfo,"mapID")~=map or (not isCapital and field(mapInfo,"mapType")~=zone) then return false end
    local continentMap=world==0 and 1415 or 1414
    local cursor,seen=field(mapInfo,"parentMapID"),{[map]=true}
    for _=1,4 do
        if not positiveID(cursor) or seen[cursor] then return false end
        local parent=safe(C_Map.GetMapInfo,cursor)
        if field(parent,"mapID")~=cursor then return false end
        local kind=field(parent,"mapType")
        if cursor==continentMap then return kind==continent end
        if kind~=zone then return false end
        seen[cursor]=true
        cursor=field(parent,"parentMapID")
    end
    return false
end
-- Blizzard names this crossing, and the shipped direct dock/quest
-- instructions already use it in both directions. No exact 71139 ship
-- stop is attested in this lane. Expose the ports as names in their zone,
-- not as point destinations, a boarding radius or a timed network edge.
local tanarisRegion={[1446]=true,[1449]=true,[1441]=true}
-- Broader manual pins deliberately get an egress option, not the existing
-- exact-dock/quest instruction, return authorization, or a route from shore.
-- Native quest 94946 (High Order) and 95349 (Windshapers) explicitly assign
-- these directed trips. The above native path 11398/11457 anchors are reused
-- verbatim. A pin across the wrong mainland never implies a second ship.
function AT.GetZephrasSkycutterOption(origin,goal)
    if not transitEnabled() or not verifiedTransportBuild() or not C_Map
        or not checkedPoint(origin) or not checkedPoint(goal) or origin.map~=2521 or goal.map==2521 then return end
    local side=safe(UnitFactionGroup,"player")
    local _,_,race=safe(UnitRace,"player")
    if not ordinary(side) or not num(race) then return end
    local id=side=="Alliance" and race==95 and 94946 or side=="Horde" and race==96 and 95349
    if not id then return end
    local trip=skycutterTrips[id]
    local maps,character,db=C_Map,AT.char,AT.db
    local function eligibleNow()
        local _,_,r=safe(UnitRace,"player")
        if not rawequal(maps,C_Map) or not rawequal(character,AT.char) or not rawequal(db,AT.db)
            or not transitEnabled() or not verifiedTransportBuild() or not num(r) or r~=race
            or safe(UnitFactionGroup,"player")~=side or safe(maps.GetBestMapForUnit,"player")~=origin.map
            or safe(IsIndoors)~=false or safe(IsInInstance)~=false or safe(IsSwimming)~=false
            or safe(IsFlying)~=false or safe(InCombatLockdown)~=false or safe(UnitOnTaxi,"player")~=false
            or type(IsFalling)=="function" and safe(IsFalling)~=false
            or type(UnitInVehicle)=="function" and safe(UnitInVehicle,"player")~=false
            or type(UnitIsDeadOrGhost)=="function" and safe(UnitIsDeadOrGhost,"player")~=false then return false end
        local q=C_QuestLog
        return q and (safe(q.IsQuestFlaggedCompleted,id)==true
            or safe(q.IsOnQuest,id)==true and safe(AT.IsQuestReadyForTurnIn,id)==true)
    end
    if not eligibleNow() then return end
    local function same(a,b)
        return checkedPoint(a) and checkedPoint(b) and a.map==b.map and a.x==b.x and a.y==b.y
    end
    local _,kind=safe(AT.GetWalkingNavigationID)
    if not ordinary(kind) or kind~="waypoint" then return end
    local selected,owner,rawChart=safe(AT.GetSelectedUserWaypoint)
    if not same(selected,goal) then return end
    local native
    if positiveID(rawChart) then
        native=safe(AT.GetNativeUserWaypoint)
        if not checkedPoint(native) or native.map~=rawChart
            or safe(maps.HasUserWaypoint)~=true then return end
    elseif not ordinary(owner) or type(owner)~="table" then return end
    local function coords(p,expected)
        local w,x,y=fromMap(p.map,p)
        if w~=expected or not num(x) or not num(y) or x==0 and y==0 then return end
        local m,v=safe(maps.GetMapPosFromWorldPos,w,safe(CreateVector2D,x,y),p.map)
        if not positiveID(m) or m~=p.map then return end
        local u,V=coordinates(v)
        if not u or math.abs(u-p.x)>.0001 or math.abs(V-p.y)>.0001 then return end
        local W,a,b=fromMap(m,{x=u,y=V})
        if W==w and (x-a)^2+(y-b)^2<=.50^2 then return x,y end
    end
    local function chartPair()
        local t=Enum and Enum.UIMapType
        local zone,root=t and t.Zone or 3,t and t.World or 1
        local src,rootInfo=safe(maps.GetMapInfo,2521),safe(maps.GetMapInfo,947)
        return field(src,"mapID")==2521 and field(src,"mapType")==zone and field(src,"parentMapID")==947
            and field(rootInfo,"mapID")==947 and field(rootInfo,"mapType")==root
            and not AT.IsKnownCrossingCapital(goal.map)
            and classicTravelChart(goal.map,trip.land.world,false)
    end
    if not chartPair() then return end
    local x,y=coords(origin,trip.board.world)
    local tx,ty=coords(goal,trip.land.world)
    if not x or not tx or safe(AT.IsBundledColdOutdoorPin,goal,trip.land.world)~=true then return end
    local function grounded()
        local u,v=coordinates(safe(maps.GetPlayerMapPosition,origin.map,"player"))
        if not u or math.abs(u-origin.x)>.0001 or math.abs(v-origin.y)>.0001 then return false end
        local a,b,z,w=safe(UnitPosition,"player")
        return num(a) and num(b) and num(z) and num(w) and w==trip.board.world
            and (a-x)^2+(b-y)^2<=.50^2 and safe(AT.IsZephrasSkycutterGround,origin,a,b,z)==true
    end
    if not grounded() then return end
    local depart,arrive=projectShipStop(trip.board),projectShipStop(trip.land)
    if not depart or not arrive then return end
    if not eligibleNow() or not chartPair() or not grounded() then return end
    local _,source=safe(AT.GetWalkingNavigationID)
    local current,finalOwner,finalRaw=safe(AT.GetSelectedUserWaypoint)
    if not ordinary(source) or source~="waypoint" or not same(current,goal)
        or not ordinary(finalRaw) or not rawequal(finalRaw,rawChart) or not rawequal(finalOwner,owner) then return end
    if native and (safe(maps.HasUserWaypoint)~=true or not same(native,safe(AT.GetNativeUserWaypoint))) then return end
    local zoneName=field(safe(maps.GetMapInfo,goal.map),"name")
    if type(zoneName)~="string" or #zoneName==0 or #zoneName>90 or zoneName:find("[%c|]") then zoneName="" end
    return {mode="skycutter_option",stage="verified_skycutter_option",complete=false,
        board=depart,land=arrive,goal={map=goal.map,x=goal.x,y=goal.y},
        instruction=("Take the Skycutter from %s (%.1f, %.1f) to %s. Recheck %s after landing. Walking approaches unverified."):format(
            depart.name,depart.x*100,depart.y*100,arrive.name,zoneName=="" and "your pin" or "the "..zoneName.." pin")}
end

local function rivergladesCrossing(origin,goal,startWorld,endWorld,x,y,side,stock)
    local outgoing=startWorld==1 and endWorld==0 and tanarisRegion[origin.map] and goal.map==powder.map
    local incoming=startWorld==0 and endWorld==1 and origin.map==powder.map and tanarisRegion[goal.map]
    if not (outgoing or incoming) then return end
    if not classicTravelChart(origin.map,startWorld,false) or not classicTravelChart(goal.map,endWorld,false)
        or type(IsFalling)=="function" and safe(IsFalling)~=false
        or type(UnitInVehicle)=="function" and safe(UnitInVehicle,"player")~=false
        or type(UnitIsDeadOrGhost)=="function" and safe(UnitIsDeadOrGhost,"player")~=false then return end
    local px,py,z,world=safe(UnitPosition,"player")
    if not (num(px) and num(py) and num(z) and num(world) and world==startWorld
        and (x-px)^2+(y-py)^2<=2^2)
        or safe(AT.IsRecoveredWaypointOriginGround,origin,startWorld,px,py,z)~=true
        or safe(AT.IsBundledColdOutdoorPin,goal,endWorld)~=true then return end
    local _,kind=safe(AT.GetWalkingNavigationID)
    if kind~="waypoint" then return end
    -- Whether read from stock or OpenMap, the user's current exact pin
    -- must still own this choice. No virtual quest/services destination.
    if stock then
        local observed=safe(AT.GetNativeUserWaypoint)
        local original=field(stock,"native")
        if not checkedPoint(observed) or not checkedPoint(original)
            or observed.map~=original.map or observed.x~=original.x or observed.y~=original.y
            or not rawequal(field(stock,"character"),AT.char)
            or safe(C_Map.HasUserWaypoint)~=true then return end
    else
        local current,owner,chart=safe(AT.GetSelectedUserWaypoint)
        if not checkedPoint(current) or current.map~=goal.map or current.x~=goal.x or current.y~=goal.y
            or not positiveID(chart) and not (ordinary(owner) and type(owner)=="table") then return end
    end
    if safe(UnitFactionGroup,"player")~=side then return end
    local a,b=outgoing and steam or powder,outgoing and powder or steam
    local an,bn=outgoing and " in Tanaris" or " in the Riverglades",outgoing and " in the Riverglades" or " in Tanaris"
    return {id=outgoing and "steamwheedle-powderfuse" or "powderfuse-steamwheedle",
        mode="ferry_option",stage="named_crossing_option",complete=false,
        board={map=a.map,name=a.name},land={map=b.map,name=b.name},goal={map=goal.map,x=goal.x,y=goal.y},
        instruction=("Take the ferry from %s%s to %s%s. Recheck your pin after landing. Walking approaches unverified."):format(
            a.name,an,b.name,bn)}
end
local function recoveredStockPose(origin)
    local ok,value=pcall(C_Map.GetPlayerMapPosition,origin.map,"player")
    if not ok or not ordinary(value) then return false end
    if value==nil then return true end
    local u,v=safe(value.GetXY,value)
    return num(u) and num(v) and u>=0 and u<=1 and v>=0 and v<=1
        and (u==0 and v==0 or math.abs(u-origin.x)<=.0001 and math.abs(v-origin.y)<=.0001)
end
local function recoveredDryPose(origin,startWorld,x,y)
    if safe(IsIndoors)~=false or safe(IsInInstance)~=false
        or safe(IsSwimming)~=false or safe(IsFlying)~=false
        or safe(InCombatLockdown)~=false or safe(UnitOnTaxi,"player")~=false
        or type(IsFalling)=="function" and safe(IsFalling)~=false
        or type(UnitInVehicle)=="function" and safe(UnitInVehicle,"player")~=false
        or type(UnitIsDeadOrGhost)=="function" and safe(UnitIsDeadOrGhost,"player")~=false then return false end
    local a,b,z,world=safe(UnitPosition,"player")
    return num(a) and num(b) and num(z) and num(world) and world==startWorld
        and (a-x)^2+(b-y)^2<=.50^2 and safe(AT.IsRecoveredWaypointOriginGround,origin,world,a,b,z)==true
end
-- Typed handoff for a final pin, not a walk to a dock or an arrival/ETA
-- claim. Retain original goal and expose both unverified ground legs.
-- Only existing witnessed ship/zeppelin stops are candidates here.
-- Path 11167's exact Auberdine terminus is not the other Auberdine
-- pier. A Wetlands pin journey can stay on the same ferry at Southshore.
-- Require the current dry player and exact raw user pin; no dock walks.
local function menethilThroughPin(origin,goal,x,y,tx,ty,side)
    local maps,character,db=C_Map,AT.char,AT.db
    if side~="Alliance" or origin.map~=1437 or goal.map~=1439
        or not maps or not character or not db then return end
    local inland=(tx-auberdineLoop.wx)^2+(ty-auberdineLoop.wy)^2>.10^2
    local endpoint,hit=AT.IsBundledColdOutdoorPin,maps.GetMapInfoAtPosition
    if inland then
        -- Keep the separate exact pier products unchanged. A nearby
        -- click without a reliable stop projection is not an inland pin.
        for _,pair in ipairs(knownShipPairs) do
            for i=1,2 do
                local p=pair[i]
                if p.map==goal.map and math.abs(goal.x-p.x)<=.017 and math.abs(goal.y-p.y)<=.017 then
                    local port=projectShipStop(p)
                    if not port or dockMatch(goal,port) then return end
                end
            end
        end
    end
    local best,pose,forward,inverse,body=maps.GetBestMapForUnit,maps.GetPlayerMapPosition,
        maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,UnitPosition
    local get,has,info,city,vec=maps.GetUserWaypoint,maps.HasUserWaypoint,maps.GetMapInfo,maps.IsCityMap,CreateVector2D
    local pin,selectNav,ground=AT.GetManualTaxiWalkingPin,AT.GetWalkingNavigationID,AT.IsRecoveredWaypointOriginGround
    local native=AT.GetNativeUserWaypoint
    local build=buildEpoch()
    local api,addon=OpenMapAPI,OpenMap
    local resolve=ordinary(addon) and type(addon)=="table" and addon.GetModule
    local module=safe(resolve,addon,"worldmap",true)
    local openRead=ordinary(module) and type(module)=="table" and module.WaypointPoint
    local a,owner,epoch,kind=safe(pin,goal.map)
    local function same(p)
        return checkedPoint(p) and p.map==goal.map and p.x==goal.x and p.y==goal.y
    end
    if not (same(a) and owner and num(epoch) and (kind=="native" or kind=="openmap")) then return end
    local function provenance()
        return rawequal(maps,C_Map) and rawequal(character,AT.char) and rawequal(db,AT.db)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(pose,maps.GetPlayerMapPosition)
            and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(inverse,maps.GetMapPosFromWorldPos)
            and rawequal(get,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
            and rawequal(info,maps.GetMapInfo) and rawequal(city,maps.IsCityMap)
            and rawequal(body,UnitPosition) and rawequal(vec,CreateVector2D)
            and rawequal(pin,AT.GetManualTaxiWalkingPin) and rawequal(selectNav,AT.GetWalkingNavigationID)
            and rawequal(ground,AT.IsRecoveredWaypointOriginGround) and rawequal(native,AT.GetNativeUserWaypoint)
            and (not inland or rawequal(endpoint,AT.IsBundledColdOutdoorPin) and rawequal(hit,maps.GetMapInfoAtPosition))
            and rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
            and (addon==nil and api==nil or type(addon)=="table" and ordinary(addon)
                and rawequal(addon.GetModule,resolve) and ordinary(module) and type(module)=="table"
                and rawequal(module.WaypointPoint,openRead))
    end
    local function ownerNow()
        local q,mode=safe(selectNav)
        local p,w,e,k=safe(pin,goal.map)
        if not (num(q) and q==-1 and ordinary(mode) and mode=="waypoint" and same(p)
            and rawequal(w,owner) and num(e) and e==epoch and ordinary(k) and k==kind) then return false end
        if module then
            if not rawequal(safe(resolve,addon,"worldmap",true),module) or type(openRead)~="function"
                or not ordinary(openRead) then return false end
            local ok,chart,u,v,owns=pcall(openRead)
            if not (ok and ordinary(chart) and ordinary(u) and ordinary(v) and ordinary(owns)) then return false end
            if kind=="openmap" then
                local readable,stock=pcall(get)
                return readable and ordinary(stock) and stock==nil and safe(has)==false
                    and num(chart) and chart==goal.map and num(u) and u==goal.x and num(v) and v==goal.y and owns==true
            end
            if safe(AT.IsNoncompetingOpenMapNativePin,ok,chart,u,v,owns,goal)~=true then return false end
        elseif kind~="native" then return false end
        return safe(has)==true and same(safe(native))
    end
    local function nativeZone(w,x,y,expected)
        local parent=w==0 and 1415 or 1414
        local kinds=Enum and Enum.UIMapType
        local root=safe(info,parent)
        if field(root,"mapID")~=parent or field(root,"mapType")~=(kinds and kinds.Continent or 2)
            or field(root,"parentMapID")~=947 then return false end
        local id,v=safe(inverse,w,safe(vec,x,y),parent)
        local u,k=coordinates(v)
        if not (num(id) and id==parent and u and checkedPoint({map=id,x=u,y=k}) and (u~=0 or k~=0)) then return false end
        local W,p=safe(forward,parent,v)
        if not ordinary(p) or not p then return false end
        local a,b=safe(p.GetXY,p)
        if not (num(W) and W==w and num(a) and num(b) and (a-x)^2+(b-y)^2<=.10^2) then return false end
        local live=safe(hit,parent,u,k)
        return field(live,"mapID")==expected and field(live,"mapType")== (kinds and kinds.Zone or 3)
            and field(live,"parentMapID")==parent
    end
    local function current()
        if not (provenance() and transitEnabled() and verifiedTransportBuild() and buildEpoch()==build
            and safe(UnitFactionGroup,"player")=="Alliance" and safe(best,"player")==origin.map
            and safe(IsIndoors)==false and safe(IsInInstance)==false and safe(IsSwimming)==false
            and safe(IsFalling)==false and safe(IsFlying)==false and safe(InCombatLockdown)==false
            and safe(UnitOnTaxi,"player")==false and safe(UnitInVehicle,"player")==false
            and safe(UnitIsDeadOrGhost,"player")==false and safe(city,origin.map)==false
            and safe(city,goal.map)==false and classicTravelChart(origin.map,0,false)
            and classicTravelChart(goal.map,1,false) and ownerNow()) then return false end
        local a,b=coordinates(safe(pose,origin.map,"player"))
        local X,Y,Z,w=safe(body,"player")
        if a~=origin.x or b~=origin.y or not (num(X) and num(Y) and num(Z) and num(w)
            and w==0 and (X-x)^2+(Y-y)^2<=.10^2 and safe(ground,origin,0,X,Y,Z)==true) then return false end
        local area,gx,gy=fromMap(goal.map,goal)
        if area~=1 or (gx-tx)^2+(gy-ty)^2>1e-10 then return false end
        local id,v=safe(inverse,area,safe(vec,gx,gy),goal.map)
        local u,k=coordinates(v)
        return num(id) and id==goal.map and u and math.abs(u-goal.x)<=1e-7 and math.abs(k-goal.y)<=1e-7
            and (not inland or safe(endpoint,goal,1)==true and nativeZone(0,X,Y,origin.map)
                and nativeZone(1,gx,gy,goal.map))
            and provenance() and ownerNow()
    end
    if current() then return current,inland end
end
-- Retain only these existing directed options when a verified dry
-- player pose temporarily has no stock map vector. The checked pin is
-- the original transport stop, not a boarding or walking destination.
local function recoveredLocalVessel(origin,goal,x,y,tx,ty,side,owns)
    local from,to,via,mode
    if side=="Alliance" and origin.map==1437 and goal.map==1424 then
        from,to,mode=menethilLoop,southshoreLoop,"ferry"
    elseif side=="Alliance" and origin.map==1424 and goal.map==1437 then
        from,to,via,mode=southshoreLoop,menethilLoop,auberdineLoop,"ferry"
    elseif side=="Horde" and origin.map==1434 and goal.map==1420 then
        from,to,mode=gromgolToUndercity,undercityToGromgol,"zeppelin"
    elseif side=="Horde" and origin.map==1420 and goal.map==1434 then
        from,to,mode=undercityToGromgol,gromgolToUndercity,"zeppelin"
    else return end
    if (tx-to.wx)^2+(ty-to.wy)^2>.10^2 then return end
    local maps,db,character,api,addon=C_Map,AT.db,AT.char,OpenMapAPI,OpenMap
    local info,best,position,forward,inverse,city,hit=maps.GetMapInfo,maps.GetBestMapForUnit,
        maps.GetPlayerMapPosition,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,maps.IsCityMap,maps.GetMapInfoAtPosition
    local get,has,vector,body,ground=maps.GetUserWaypoint,maps.HasUserWaypoint,
        CreateVector2D,UnitPosition,AT.IsRecoveredWaypointOriginGround
    local read,nav=AT.GetManualTaxiWalkingPin,AT.GetWalkingNavigationID
    local build,atlas=buildEpoch(),AT.NQTDB
    local pin,owner,epoch,source=safe(read,goal.map)
    local function exact(p)
        return checkedPoint(p) and p.map==goal.map and p.x==goal.x and p.y==goal.y
    end
    if not (ordinary(hit) and type(hit)=="function" and exact(pin) and ordinary(owner)
        and type(owner)=="table" and num(epoch) and ordinary(source) and (source=="native" or source=="openmap")
        and ordinary(api) and ordinary(addon) and atlas) then return end
    local resolve,module,waypoint,noncompeting
    if api~=nil or addon~=nil then
        if not (ordinary(api) and type(api)=="table" and field(api,"major")==1
            and num(field(api,"version")) and api.version>=7 and ordinary(addon) and type(addon)=="table") then return end
        resolve=field(addon,"GetModule")
        module=safe(resolve,addon,"worldmap",true)
        waypoint=field(module,"WaypointPoint")
        noncompeting=AT.IsNoncompetingOpenMapNativePin
        if not (ordinary(waypoint) and type(waypoint)=="function") then return end
    elseif source~="native" then return end
    local kinds=Enum and Enum.UIMapType
    local zone,continent=kinds and kinds.Zone or 3,kinds and kinds.Continent or 2
    local function typed(row,id,kind,parent)
        return field(row,"mapID")==id and field(row,"mapType")==kind and field(row,"parentMapID")==parent
    end
    local function readers()
        return rawequal(maps,C_Map) and rawequal(db,AT.db) and rawequal(character,AT.char)
            and rawequal(atlas,AT.NQTDB) and rawequal(api,OpenMapAPI) and rawequal(addon,OpenMap)
            and rawequal(read,AT.GetManualTaxiWalkingPin) and rawequal(nav,AT.GetWalkingNavigationID)
            and rawequal(info,maps.GetMapInfo) and rawequal(hit,maps.GetMapInfoAtPosition)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(position,maps.GetPlayerMapPosition)
            and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(inverse,maps.GetMapPosFromWorldPos)
            and rawequal(city,maps.IsCityMap) and rawequal(get,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
            and rawequal(body,UnitPosition) and rawequal(vector,CreateVector2D)
            and rawequal(ground,AT.IsRecoveredWaypointOriginGround)
            and (not module or rawequal(addon.GetModule,resolve) and rawequal(module.WaypointPoint,waypoint)
                and rawequal(noncompeting,AT.IsNoncompetingOpenMapNativePin))
    end
    local function pinNow()
        local q,kind=safe(nav)
        if not (num(q) and q==-1 and ordinary(kind) and kind=="waypoint"
            and (not module or field(api,"major")==1 and num(field(api,"version")) and api.version>=7
                and rawequal(safe(resolve,addon,"worldmap",true),module))) then return false end
        if module and source=="native" then
            local ok,m,a,b,active=pcall(waypoint)
            if safe(noncompeting,ok,m,a,b,active,pin)~=true then return false end
        end
        local p,o,e,k=safe(read,goal.map)
        return exact(p) and rawequal(o,owner) and num(e) and e==epoch and ordinary(k) and k==source and owns() and readers()
    end
    local function phaseNow()
        return readers() and transitEnabled() and buildEpoch()==build
            and taxiFlag(UnitFactionGroup,side,"player") and taxiFlag(best,origin.map,"player")
            and taxiFlag(UnitInVehicle,false,"player") and taxiFlag(IsFalling,false)
            and taxiFlag(UnitIsDeadOrGhost,false,"player") and taxiFlag(IsIndoors,false) and taxiFlag(IsInInstance,false)
            and taxiFlag(IsSwimming,false) and taxiFlag(IsFlying,false) and taxiFlag(InCombatLockdown,false)
            and taxiFlag(UnitOnTaxi,false,"player")
    end
    local sampledZ
    local function bodyNow()
        local a,b,z,w=safe(body,"player")
        if not (num(a) and num(b) and num(z) and num(w) and w==0
            and (a-x)^2+(b-y)^2<=.10^2 and (not sampledZ or math.abs(z-sampledZ)<=.20)
            and safe(ground,origin,0,a,b,z)==true) then return false end
        sampledZ=sampledZ or z
        return readers()
    end
    local function dryNow()
        local ok,p=pcall(position,origin.map,"player")
        if not ok or not ordinary(p) then return false end
        if p~=nil then
            local u,v=safe(function()return p:GetXY()end)
            if not num(u) or not num(v) or u~=0 or v~=0 then return false end
        end
        if not (phaseNow() and bodyNow()
            and typed(safe(info,1415),1415,continent,947) and typed(safe(info,origin.map),origin.map,zone,1415)
            and typed(safe(info,goal.map),goal.map,zone,1415)
            and taxiFlag(city,false,origin.map) and taxiFlag(city,false,goal.map)) then return false end
        local m,v=safe(inverse,0,safe(vector,x,y),1415)
        local u,k=coordinates(v)
        if not (num(m) and m==1415 and u and (u~=0 or k~=0)) then return false end
        local w,p=safe(forward,1415,v)
        local a,b
        if ordinary(p) and p then a,b=safe(p.GetXY,p) end
        return num(w) and w==0 and num(a) and num(b) and (a-x)^2+(b-y)^2<=.10^2
            and typed(safe(hit,1415,u,k),origin.map,zone,1415) and bodyNow() and phaseNow()
    end
    if not (pinNow() and dryNow()) then return end
    local board,land=projectShipStop(from),projectShipStop(to)
    local middle=via and projectShipStop(via)
    if not (board and land and (not via or middle and classicTravelChart(middle.map,1,false))) then return end
    local function stop(p,s)
        local w,x,y=fromMap(p.map,p)
        return num(w) and w==s.world and num(x) and num(y) and (x-s.wx)^2+(y-s.wy)^2<=.10^2
    end
    if not (stop(board,from) and stop(land,to) and (not via or stop(middle,via))
        and pinNow() and dryNow() and pinNow() and bodyNow() and phaseNow()) then return end
    local instruction=("At %s (%.1f, %.1f), look for the %s to %s%s. Walking and boarding paths are unverified."):format(
        from.name,board.x*100,board.y*100,mode,to.name,middle and (" via "..via.name.."; stay aboard there") or "")
    return {{id=("local-verified-%d>%d"):format(from.map,to.map),stage="recovered_local_vessel",
        mode=mode.."_option",complete=false,board=board,land=land,via=middle,
        goal={map=goal.map,x=goal.x,y=goal.y},instruction=instruction}}
end
function AT.GetOverseasPinCrossings(origin,goal)
    if not transitEnabled() or not verifiedTransportBuild() or not checkedPoint(origin) or not checkedPoint(goal)
        or safe(IsIndoors)~=false or safe(IsInInstance)~=false or safe(IsSwimming)~=false
        or safe(IsFlying)~=false or safe(InCombatLockdown)~=false or safe(UnitOnTaxi,"player")~=false
        or not C_Map or safe(C_Map.GetBestMapForUnit,"player")~=origin.map then return end
    local side=safe(UnitFactionGroup,"player")
    if not ordinary(side) or side~="Alliance" and side~="Horde" then return end
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local function chart(map)
        return field(safe(C_Map.GetMapInfo,map),"mapType")==zone
    end
    local originIsland,goalIsland=AT.IsTeldrassilTravelChart(origin.map),AT.IsTeldrassilTravelChart(goal.map)
    local island=originIsland or goalIsland
    if island and (side~="Alliance" or originIsland==goalIsland) then return end
    local originCapital,goalCapital=AT.IsKnownCrossingCapital(origin.map),AT.IsKnownCrossingCapital(goal.map)
    local originCapitalWorld=originCapital and AT.GetFriendlyCrossingCapitalWorld(origin.map,side)
    local goalCapitalWorld=goalCapital and AT.GetFriendlyCrossingCapitalWorld(goal.map,side)
    if (originCapital and originCapitalWorld==nil) or (goalCapital and goalCapitalWorld==nil)
        or (not originCapital and not chart(origin.map)) or (not goalCapital and not chart(goal.map)) then return end
    local ownsOrigin,requiredOrigin=safe(AT.TakeScopedCrossingOrigin,origin,goal,side)
    if requiredOrigin and not ownsOrigin then return end
    local targetStock,requiredStock=safe(AT.TakeScopedCapitalStock,origin,goal)
    -- A revoked synchronous scope may not silently fall back to another
    -- pin or to an unscoped old-world advice decision.
    if requiredStock and not targetStock then return end
    local scopedZone=field(targetStock,"ordinaryZone")==true
    if targetStock and not (goalCapital or scopedZone) then return end
    if island or originCapital or goalCapital or scopedZone then
        -- Typed crossing authority is for the actively selected manual pin only.
        -- Verify source ownership again here, not a panned chart or old card.
        local _,source=safe(AT.GetWalkingNavigationID)
        local stock=targetStock
        local current,openOwner,rawChart
        if stock then
            current,rawChart=goal,field(field(stock,"native"),"map")
        else
            local chooser=(goalCapital and AT.GetWaypointForTravelAdvice) or AT.GetSelectedUserWaypoint
            current,openOwner,rawChart,stock=safe(chooser)
        end
        if source~="waypoint" or not checkedPoint(current) or current.map~=goal.map
            or current.x~=goal.x or current.y~=goal.y then return end
        -- Native pins carry the raw chart; an Open Map selection carries its
        -- registered owner. A nearby-services preview is not a manual pin.
        if not positiveID(rawChart) and not (ordinary(openOwner) and type(openOwner)=="table") then return end
        if goalCapital and ordinary(stock) and type(stock)=="table" then targetStock=stock end
        if island and positiveID(rawChart) and not targetStock then
            local native=safe(AT.GetNativeUserWaypoint)
            if not checkedPoint(native) or native.map~=rawChart then return end
        end
    end
    local function checkedWorld(p,capitalWorld)
        local world,x,y=fromMap(p.map,p)
        if world~=0 and world~=1 or num(capitalWorld) and capitalWorld~=world
            or x==0 and y==0 then return end
        local m,v=safe(C_Map.GetMapPosFromWorldPos,world,safe(CreateVector2D,x,y),p.map)
        if not ordinary(m) or m~=p.map then return end
        local u,w=coordinates(v)
        if not u or math.abs(u-p.x)>.0001 or math.abs(w-p.y)>.0001 then return end
        local back,bx,by=fromMap(m,{x=u,y=w})
        if back~=world or (bx-x)^2+(by-y)^2>2^2 then return end
        return world,x,y
    end
    if ownsOrigin then
        if not recoveredStockPose(origin) then return end
    else
        local liveX,liveY=coordinates(safe(C_Map.GetPlayerMapPosition,origin.map,"player"))
        if not liveX or math.abs(liveX-origin.x)>.0001 or math.abs(liveY-origin.y)>.0001 then return end
    end
    local startWorld,x,y=checkedWorld(origin,originCapitalWorld)
    local endWorld,tx,ty
    if targetStock then
        -- Matching current native raw waypoint and exact scoped stock
        -- location were re-read above. No relaxed inference for this
        -- arrival port, the player's position, or any walking geometry.
        local w,x,y=field(targetStock,"world"),field(targetStock,"x"),field(targetStock,"y")
        if (w~=0 and w~=1) or not num(x) or not num(y) then return end
        if scopedZone then
            if startWorld==w or not classicTravelChart(goal.map,w,false)
                or not classicTravelChart(origin.map,startWorld,originCapital) then return end
        elseif w~=goalCapitalWorld then return end
        endWorld,tx,ty=w,x,y
    else endWorld,tx,ty=checkedWorld(goal,goalCapitalWorld) end
    if startWorld==nil or endWorld==nil then return end
    if not island and startWorld==endWorld then
        if ownsOrigin and startWorld==0 and not (originCapital or goalCapital or targetStock) then
            return recoveredLocalVessel(origin,goal,x,y,tx,ty,side,ownsOrigin)
        end
        return
    end
    if ownsOrigin and (startWorld==endWorld or originCapital
        or not recoveredDryPose(origin,startWorld,x,y)) then return end
    if island and ((originIsland and startWorld~=1) or (goalIsland and endWorld~=1)
        or not classicTravelChart(origin.map,startWorld,originCapital)
        or not classicTravelChart(goal.map,endWorld,goalCapital)) then return end
    if island or originCapital or goalCapital or scopedZone then
        local px,py,z,world=safe(UnitPosition,"player")
        if not (num(px) and num(py) and num(z) and num(world)) or world~=startWorld
            or (px-x)^2+(py-y)^2>2^2 then return end
        if scopedZone and (field(targetStock,"side")~=side
            or type(IsFalling)=="function" and safe(IsFalling)~=false
            or type(UnitInVehicle)=="function" and safe(UnitInVehicle,"player")~=false
            or type(UnitIsDeadOrGhost)=="function" and safe(UnitIsDeadOrGhost,"player")~=false
            or safe(AT.IsRecoveredWaypointOriginGround,origin,startWorld,x,y,z)~=true) then return end
    end
    local choices,seen={},{}
    local function stopKey(stop) return ("%d:%0.1f:%0.1f"):format(stop.map,stop.wx,stop.wy) end
    local projected={}
    local function stopPoint(stop)
        -- Memoize only within this observation; the next refresh requires
        -- all relevant piers to independently round-trip again.
        if projected[stop]==nil then projected[stop]=projectShipStop(stop) or false end
        return projected[stop] or nil
    end
    local function add(from,to,mode,via,afterFrom,afterTo,afterVia)
        local final=afterTo or to
        if from.world~=startWorld or final.world~=endWorld then return end
        local id=stopKey(from)..">"..stopKey(to)
        if afterFrom then id=id..">"..stopKey(afterFrom)..">"..stopKey(final) end
        if seen[id] then return end
        if afterFrom and (mode and mode~="ferry" or to.map~=1439 or afterFrom.map~=1439
            or to.world~=afterFrom.world or stopKey(to)==stopKey(afterFrom)) then return end
        local departure,arrival=stopPoint(from),stopPoint(to)
        local middle=via and stopPoint(via)
        if not (departure and arrival and (not via or middle)) then return end
        local transfer
        if afterFrom then
            local a,b=stopPoint(afterFrom),stopPoint(afterTo)
            local v=afterVia and stopPoint(afterVia)
            if not (a and b and (not afterVia or v)) then return end
            transfer={board=a,land=b,via=v}
        end
        seen[id]=true
        mode=mode or "ferry"
        -- Estimate only a geometric lower bound for ranking the alternatives.
        -- It is not a total walking distance, ride time, or fastest trip.
        local lowerBound=math.sqrt((x-from.wx)^2+(y-from.wy)^2)+math.sqrt((tx-final.wx)^2+(ty-final.wy)^2)
        if afterFrom then lowerBound=lowerBound+math.sqrt((to.wx-afterFrom.wx)^2+(to.wy-afterFrom.wy)^2) end
        local targetName=field(safe(C_Map.GetMapInfo,goal.map),"name")
        if type(targetName)~="string" or #targetName==0 or #targetName>90 or targetName:find("[%c|]") then
            targetName="your pin"
        else targetName=targetName.." pin" end
        local instruction=("Board at %s (%.1f, %.1f)%s; get off at %s. Recheck the route to the %s after landing. Walks unverified."):format(
            departure.name,departure.x*100,departure.y*100,
            middle and ("; stay aboard at "..middle.name) or "",arrival.name,targetName)
        local stage="crossing_option"
        if island then
            stage=transfer and "ferry_transfer_option" or "island_ferry_option"
            if transfer then
                instruction=("Take the ferry from %s (%.1f, %.1f) to %s%s. Once ashore, board the ferry to %s%s at a different Auberdine pier (%.1f, %.1f). Walks unverified."):format(
                    departure.name,departure.x*100,departure.y*100,arrival.name,
                    middle and ("; stay aboard at "..middle.name) or "",transfer.land.name,
                    transfer.via and (" via "..transfer.via.name.." (stay aboard there)") or "",
                    transfer.board.x*100,transfer.board.y*100)
            end
        end
        choices[#choices+1]={id=id,mode=mode.."_option",stage=stage,complete=false,
            board=departure,land=arrival,via=middle,transfer=transfer,goal={map=goal.map,x=goal.x,y=goal.y},
            groundAccessLowerBound=lowerBound, departureLocal=from.map==origin.map, arrivalLocal=final.map==goal.map,
            instruction=instruction}
    end
    local function crossing(from,to,mode,via)
        if not island then add(from,to,mode,via)
        elseif startWorld~=endWorld and (mode==nil or mode=="ferry") then
            -- The only supported island interchange is the two distinct
            -- Auberdine piers of existing voyages. No fictitious shortcut
            -- from Rut'theran to Eastern Kingdoms, or same-boat assumption.
            if originIsland and from.map==1439 and to.world==0 then
                add(ruttheranDock,auberdineRuttheran,"ferry",nil,from,to,via)
            elseif goalIsland and to.map==1439 and from.world==0 then
                add(from,to,"ferry",via,auberdineRuttheran,ruttheranDock)
            end
        end
    end
    if island and startWorld==endWorld then
        if originIsland then add(ruttheranDock,auberdineRuttheran,"ferry")
        else add(auberdineRuttheran,ruttheranDock,"ferry") end
    else
        for _,pair in ipairs(knownShipPairs) do
            local a,b,sideOnly,mode,directed,race=pair[1],pair[2],pair[3],pair[4],pair[5],pair[6]
            if not race and (not sideOnly or sideOnly==side) then
                crossing(a,b,mode)
                if not directed then crossing(b,a,mode) end
            end
        end
        if side=="Alliance" then
            for _,trip in ipairs(remoteCircuit) do crossing(trip[1],trip[2],"ferry",trip[3]) end
        end
    end
    local through,current,inland
    if not targetStock and not ownsOrigin and startWorld==0 and endWorld==1 and side=="Alliance"
        and origin.map==menethilLoop.map and goal.map==auberdineLoop.map then
        current,inland=menethilThroughPin(origin,goal,x,y,tx,ty,side)
        if current then
            local n=#choices
            add(menethilLoop,auberdineLoop,"ferry",southshoreLoop)
            if #choices>n then
                through=table.remove(choices)
                through.menethilThrough=true
                if inland then
                    through.stage="menethil_through_inland_option"
                    through.instruction=("Ferry option: Board at Menethil Harbor (%.1f, %.1f). Stay aboard at Southshore. Get off at Auberdine, then recheck your Darkshore pin. Walking approaches not verified."):format(
                        through.board.x*100,through.board.y*100)
                else
                    through.instruction=("Board at Menethil Harbor (%.1f, %.1f). Stay aboard at Southshore. Get off at Auberdine. Walking approaches not verified."):format(
                        through.board.x*100,through.board.y*100)
                end
            end
        end
    end
    table.sort(choices,function(a,b)
        local aLocal=(a.departureLocal and 1 or 0)+(a.arrivalLocal and 1 or 0)
        local bLocal=(b.departureLocal and 1 or 0)+(b.arrivalLocal and 1 or 0)
        if aLocal~=bLocal then return aLocal>bLocal end
        if a.groundAccessLowerBound~=b.groundAccessLowerBound then return a.groundAccessLowerBound<b.groundAccessLowerBound end
        return a.id<b.id
    end)
    local named=rivergladesCrossing(origin,goal,startWorld,endWorld,x,y,side,targetStock)
    -- This named crossing connects the selected regions directly. Preserve
    -- all previous alternatives in their existing order; do not pretend
    -- the name-only option has an elapsed time or a measured walking cost.
    if named then table.insert(choices,1,named) end
    if through and current() then table.insert(choices,1,through) end
    -- The synchronous witness is not a cross-frame lease. Revalidate at
    -- the last possible point, after the known harbor transforms.
    if #choices>0 and (not ownsOrigin or recoveredStockPose(origin)
        and classicTravelChart(origin.map,startWorld,false) and classicTravelChart(goal.map,endWorld,goalCapital)
        and (type(C_Map.IsCityMap)~="function" or safe(C_Map.IsCityMap,origin.map)==false)
        and recoveredDryPose(origin,startWorld,x,y) and ownsOrigin()) then return choices end
end

-- 71346 ADT tile 42,36 places Freewind's lift (WMO 112647, placement
-- 399190) between these disconnected surveyed dry terrain components.
-- These are replay endpoints, not lift boarding coordinates or mesh edges.
-- Audited static approach samples on build 71346. These only recognize the
-- current stage for the help card; they must not be emitted as walking geometry.
local freewindLowerApproach={
    {-5170.20,-2567.30,-50.49},{-5176.00,-2570.00,-50.67},{-5178.00,-2570.00,-50.75},{-5180.00,-2570.00,-50.84},
    {-5182.00,-2570.00,-50.95},{-5184.00,-2572.00,-51.06},{-5186.00,-2572.00,-51.15},{-5188.00,-2572.00,-51.22},
    {-5190.00,-2572.00,-51.18},{-5192.00,-2572.00,-51.14},{-5194.00,-2572.00,-50.77},{-5196.00,-2572.00,-50.06},
    {-5198.00,-2574.00,-50.65},{-5200.00,-2574.00,-50.82},{-5202.00,-2574.00,-50.64},{-5204.00,-2574.00,-50.42},
    {-5206.00,-2574.00,-50.19},{-5208.00,-2574.00,-49.83},{-5210.00,-2574.00,-49.41},{-5212.00,-2574.00,-48.65},
    {-5214.00,-2574.00,-47.96},{-5216.00,-2574.00,-47.23},{-5218.00,-2574.00,-46.57},{-5220.00,-2574.00,-45.81},
    {-5222.00,-2572.00,-46.00},{-5224.00,-2570.00,-46.31},{-5226.00,-2568.00,-46.67},{-5228.00,-2566.00,-47.07},
    {-5230.00,-2566.00,-46.61},{-5232.00,-2566.00,-46.07},{-5234.00,-2566.00,-45.38},{-5236.00,-2566.00,-44.60},
    {-5238.00,-2566.00,-43.71},{-5240.00,-2566.00,-42.85},{-5242.00,-2568.00,-41.76},{-5244.00,-2568.00,-40.81},
    {-5246.00,-2568.00,-39.76},{-5248.00,-2568.00,-39.29},{-5250.00,-2568.00,-38.78},{-5252.00,-2568.00,-38.86},
    {-5254.00,-2568.00,-38.96},{-5256.00,-2568.00,-39.21},{-5258.00,-2568.00,-39.26},{-5260.00,-2568.00,-39.56},
    {-5262.00,-2568.00,-39.73},{-5264.00,-2568.00,-39.90},{-5266.00,-2568.00,-40.02},{-5268.00,-2568.00,-40.23},
    {-5270.00,-2566.00,-40.41},{-5272.00,-2566.00,-40.56},{-5274.00,-2566.00,-40.70},{-5276.00,-2566.00,-40.77},
    {-5278.00,-2566.00,-40.55},{-5280.00,-2566.00,-40.62},{-5282.00,-2566.00,-41.09},{-5284.00,-2566.00,-41.32},
    {-5286.00,-2566.00,-41.23},{-5288.00,-2566.00,-41.23},{-5290.00,-2566.00,-41.53},{-5292.00,-2566.00,-41.73},
    {-5294.00,-2566.00,-41.76},{-5296.00,-2566.00,-41.79},{-5298.00,-2566.00,-41.93},{-5300.00,-2566.00,-42.19},
    {-5302.00,-2566.00,-42.74},{-5304.00,-2566.00,-43.35},{-5306.00,-2566.00,-44.15},{-5308.00,-2566.00,-44.94},
    {-5310.00,-2566.00,-45.75},{-5312.00,-2566.00,-46.45},{-5314.00,-2566.00,-46.89},{-5316.00,-2566.00,-47.32},
    {-5318.00,-2566.00,-47.76},{-5320.00,-2568.00,-47.94},{-5322.00,-2570.00,-48.55},{-5324.00,-2572.00,-49.40},
    {-5324.00,-2574.00,-49.82},{-5322.00,-2576.00,-48.36},{-5324.00,-2576.00,-49.40},{-5326.00,-2578.00,-48.48},
    {-5328.00,-2580.00,-47.53},{-5330.00,-2580.00,-47.85},{-5332.00,-2580.00,-48.17},{-5334.00,-2580.00,-48.50},
    {-5336.00,-2580.00,-48.79},{-5338.00,-2582.00,-48.29},{-5340.00,-2584.00,-47.97},{-5342.00,-2584.00,-48.23},
    {-5344.00,-2586.00,-47.98},{-5346.00,-2588.00,-47.93},{-5348.00,-2588.00,-48.83},{-5350.00,-2588.00,-49.50},
    {-5352.00,-2586.00,-50.13},{-5354.00,-2584.00,-50.84},{-5356.00,-2582.00,-51.37},{-5358.00,-2580.00,-51.61},
    {-5360.00,-2578.00,-51.57},{-5360.00,-2576.00,-51.99},{-5360.00,-2574.00,-52.32},{-5360.00,-2572.00,-52.63},
    {-5362.00,-2570.00,-51.96},{-5364.00,-2568.00,-51.37},{-5366.00,-2566.00,-50.77},{-5366.00,-2564.00,-51.31},
    {-5366.00,-2562.00,-51.82},{-5368.00,-2560.00,-51.60},{-5370.00,-2558.00,-51.71},{-5372.00,-2556.00,-51.71},
    {-5374.00,-2554.00,-51.66},{-5376.00,-2552.00,-51.52},{-5378.00,-2550.00,-51.30},{-5380.00,-2548.00,-51.04},
    {-5382.00,-2546.00,-50.90},{-5384.00,-2544.00,-50.57},{-5386.00,-2542.00,-50.29},{-5388.00,-2540.00,-50.04},
    {-5390.00,-2538.00,-49.91},{-5392.00,-2536.00,-49.71},{-5394.00,-2534.00,-49.58},{-5396.00,-2534.00,-49.37},
    {-5398.00,-2534.00,-49.13},{-5400.00,-2534.00,-48.86},{-5402.00,-2534.00,-48.70},{-5404.00,-2532.00,-48.51},
    {-5404.00,-2530.00,-47.90},{-5404.00,-2528.00,-46.82},{-5403.00,-2526.00,-45.61},{-5403.00,-2525.50,-45.34},
    {-5403.00,-2525.00,-45.07},{-5403.00,-2524.50,-44.80},{-5403.00,-2524.00,-44.53},{-5403.00,-2523.50,-44.26},
    {-5403.00,-2523.00,-43.99},{-5403.00,-2522.50,-43.72},{-5403.00,-2522.00,-43.45},{-5403.00,-2521.50,-43.18},
    {-5403.00,-2521.00,-42.91},{-5403.00,-2520.50,-42.64},{-5403.00,-2520.00,-42.37},{-5403.00,-2519.50,-42.10},
    {-5403.00,-2519.00,-41.83},{-5403.00,-2518.50,-41.56},{-5403.00,-2518.00,-41.29},{-5403.00,-2517.50,-41.02},
    {-5403.00,-2517.00,-40.75},{-5403.00,-2516.50,-40.56},{-5403.00,-2516.00,-40.56},{-5403.00,-2515.50,-40.56},
    {-5403.00,-2515.00,-40.56},{-5402.50,-2514.50,-40.56},{-5402.00,-2514.00,-40.56},
}
local freewindUpperApproach={
    {-5403.90,-2411.50,89.58},{-5406.00,-2416.00,90.02},{-5408.00,-2418.00,89.94},{-5410.00,-2420.00,89.62},
    {-5412.00,-2422.00,89.55},{-5414.00,-2424.00,89.58},{-5414.00,-2426.00,89.54},{-5414.00,-2428.00,89.69},
    {-5414.00,-2430.00,89.97},{-5414.00,-2432.00,90.08},{-5414.00,-2434.00,90.03},{-5414.00,-2436.00,89.70},
    {-5414.00,-2438.00,89.38},{-5416.00,-2440.00,89.34},{-5416.00,-2442.00,89.28},{-5416.00,-2444.00,89.28},
    {-5416.00,-2446.00,89.26},{-5418.00,-2448.00,89.26},{-5420.00,-2450.00,89.26},{-5422.00,-2452.00,89.26},
    {-5424.00,-2454.00,89.25},{-5426.00,-2456.00,89.25},{-5428.00,-2458.00,89.21},{-5428.00,-2460.00,89.17},
    {-5428.00,-2462.00,89.06},{-5426.00,-2464.00,88.94},{-5426.00,-2466.00,88.94},{-5424.00,-2468.00,88.94},
    {-5422.00,-2470.00,88.94},{-5420.00,-2472.00,88.94},{-5420.00,-2474.00,88.94},{-5418.00,-2476.00,88.94},
    {-5416.00,-2478.00,88.94},{-5416.00,-2480.00,88.94},{-5414.00,-2482.00,88.94},{-5412.00,-2484.00,88.94},
    {-5412.00,-2486.00,88.94},{-5410.00,-2488.00,88.94},{-5408.00,-2490.00,88.94},{-5408.00,-2492.00,88.94},
    {-5406.00,-2494.00,88.94},{-5404.00,-2496.00,88.94},
}
local function onFreewindLiftApproach(x,y,z,up)
    if up then
        if z< -55 or z> -37 or x< -5430 or x> -5165 or y< -2610 or y> -2510 then return false end
    elseif z<84 or z>95 or x< -5450 or x> -5385 or y< -2500 or y> -2405 then return false end
    local lane=up and freewindLowerApproach or freewindUpperApproach
    for i=2,#lane do
        local a,b=lane[i-1],lane[i]
        local dx,dy=b[1]-a[1],b[2]-a[2]
        local denom=dx*dx+dy*dy
        if denom>0 then
            local u=math.max(0,math.min(1,((x-a[1])*dx+(y-a[2])*dy)/denom))
            if (x-a[1]-u*dx)^2+(y-a[2]-u*dy)^2<=1.5^2
                and math.abs(z-a[3]-u*(b[3]-a[3]))<=.85 then return true end
        end
    end
    return false
end
function AT.GetFreewindLiftPinAdvice(origin,goal,status)
    if not transitEnabled() or buildEpoch()~="71346" or not C_Map
        or safe(UnitFactionGroup,"player")~="Horde" or safe(IsIndoors)~=false
        or safe(IsInInstance)~=false or safe(IsSwimming)==true or safe(IsFlying)==true
        or safe(InCombatLockdown)==true or safe(UnitOnTaxi,"player")==true
        or not checkedPoint(origin) or not checkedPoint(goal)
        or origin.map~=1441 or goal.map~=1441 or safe(C_Map.GetBestMapForUnit,"player")~=1441
        or field(safe(C_Map.GetMapInfo,1441),"mapType")~=(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3) then return end
    local function worldPoint(p)
        local world,x,y=fromMap(1441,p)
        if world~=1 then return end
        local id,position=safe(C_Map.GetMapPosFromWorldPos,world,safe(CreateVector2D,x,y),1441)
        local u,v=coordinates(position)
        if not ordinary(id) or id~=1441 or not u then return end
        local w,X,Y=fromMap(1441,{x=u,y=v})
        if w==world and (X-x)^2+(Y-y)^2<=2^2 then return x,y end
    end
    local function replaySide(x,y)
        if (x+5403.9)^2+(y+2411.5)^2<=8^2 then return 1 end
        if (x+5170.2)^2+(y+2567.3)^2<=8^2 then return -1 end
    end
    local tx,ty=worldPoint(goal)
    local b=tx and replaySide(tx,ty)
    if not b then return end
    local x,y=worldPoint(origin)
    if not x then return end
    -- Separate verified static standing points at car 11898, not the
    -- moving platform. XY alone cannot distinguish elevated cliff floors.
    local ax,ay,az
    if b==1 then ax,ay,az=-5402,-2514,-40.562396 else ax,ay,az=-5404,-2496,88.935265 end
    if safe(IsFalling)==false and (status=="unreachable" or status=="offmesh" or status=="projection"
        or status=="provider_missing") then
        local px,py,z,w=safe(UnitPosition,"player")
        if status=="provider_missing" then
            -- The verified static stand is layered and intentionally has
            -- no stock walking provider. Do not reuse another addon's pin.
            local raw=safe(AT.GetNativeUserWaypoint)
            if not ordinary(raw) or type(raw)~="table" or not ordinary(raw.map) or raw.map~=1441
                or not num(raw.x) or not num(raw.y) or raw.x~=goal.x or raw.y~=goal.y
                or safe(C_Map.HasUserWaypoint)~=true or safe(UnitInVehicle,"player")==true or safe(UnitIsDeadOrGhost,"player")==true
                or field(safe(C_Map.GetMapInfo,1441),"parentMapID")~=1414
                or field(safe(C_Map.GetMapInfo,1441),"mapID")~=1441
                or safe(AT.IsBundledColdOutdoorPin,goal,1)~=true then return end
        end
        if num(px) and num(py) and num(z) and num(w) and w==1 and (px-x)^2+(py-y)^2<=1^2 then
            if (x-ax)^2+(y-ay)^2<=2^2 and math.abs(z-az)<=1.25 then
                return {mode="lift_board",instruction="Wait for the Freewind Post lift. Step on when it is level with you, then ride "
                    ..(b==1 and "up." or "down.")}
            end
            if status~="provider_missing" and onFreewindLiftApproach(px,py,z,b==1) then
                return {mode="lift_approach",instruction="Head toward the "..(b==1 and "lower" or "upper")
                    .." Freewind Post lift landing. Wait for the platform there."}
            end
        end
    end
    local verified
    if status=="unreachable" or status=="offmesh" or status=="lift_staging" then
        verified=safe(AT.GetFreewindWalkStageAt,origin,goal)
    end
    if verified then
        return {mode="lift_approach",instruction=("Continue on foot toward the %s Freewind Post lift landing. The verified walking line ends here, before the platform."):format(verified)}
    end
    local a=replaySide(x,y)
    if status~="unreachable" or not a or b~=-a then return end
    local instruction=a==1 and "If you're above the canyon, take the Freewind Post lift down."
        or "If you're below the outpost, take the Freewind Post lift up."
    return {mode="lift_option",instruction=instruction.." Walking approach not verified."}
end

function AT.GetPinnedFerryRouteAdvice(origin,goal)
    if not transitEnabled() or knownInterior()
        or safe(InCombatLockdown)==true or safe(UnitOnTaxi,"player")==true
        or not checkedPoint(origin) or not checkedPoint(goal) then return end
    local side=safe(UnitFactionGroup,"player")
    if not ordinary(side) or side~="Alliance" and side~="Horde" then return end
    if goal.map==1454 then
        local localDeparture=origin.map==1434
        -- Tirisfal boards at the separate Undercity tower. Do not
        -- send this origin to Grom'gol for the other arrival platform.
        if side~="Horde" or origin.map==1420 or safe(IsIndoors)~=false or safe(IsInInstance)~=false
            or not verifiedTransportBuild() then return end
        local to=orgrimmarFromGromgol
        local world,wx,wy=fromMap(goal.map,goal)
        if world~=to.world or (wx-to.wx)^2+(wy-to.wy)^2>2^2 then return end
        -- Validate the exact city coordinate as well as both native stops.
        local map,point=safe(C_Map.GetMapPosFromWorldPos,world,safe(CreateVector2D,to.wx,to.wy),1454)
        local x,y=coordinates(point)
        if not ordinary(map) or map~=1454 or not x or not dockMatch(goal,{x=x,y=y}) then return end
        local w,u,v=fromMap(map,{x=x,y=y})
        if w~=to.world or (u-to.wx)^2+(v-to.wy)^2>2^2 then return end
        local board,land=projectShipStop(gromgolToOrgrimmar),projectShipStop(to)
        if board and land then
            if localDeparture then return describeFerry(origin,board,land,"zeppelin") end
            -- The audited Durotar alias is for advice only. The ordinary
            -- remote resolver must still verify the player's live chart.
            return remoteTransport(origin,land,side)
        end
        return
    end
    -- Orgrimmar and Durotar's native chart bounds overlap near the
    -- zeppelin towers. Require the current outdoor point to genuinely
    -- round-trip through Durotar before offering an approach from the city.
    local orgrimmarApproach
    if side=="Horde" and origin.map==1454 and (goal.map==1434 or goal.map==1420)
        and safe(IsIndoors)==false and safe(IsInInstance)==false and C_Map then
        local world,x,y=fromMap(origin.map,origin)
        if world==1 then
            local map,point=safe(C_Map.GetMapPosFromWorldPos,world,safe(CreateVector2D,x,y),1411)
            local px,py=coordinates(point)
            if ordinary(map) and map==1411 and px then
                local w,u,v=fromMap(map,{x=px,y=py})
                orgrimmarApproach=w==world and (u-x)^2+(v-y)^2<=2^2
            end
        end
    end
    local remote=remoteTransport(origin,goal,side)
    if remote then return remote end
    local board,land,mode
    if origin.map==steam.map and goal.map==powder.map then board,land=steam,powder
    elseif origin.map==powder.map and goal.map==steam.map then board,land=powder,steam
    elseif side=="Alliance" and origin.map==moonDock.map and goal.map==coastDock.map then
        -- The chart alone never proves which side of the channel the
        -- player is on. Require the audited departure and opposite pin.
        local direction=AT.GetFeralasFerryDeparture(origin,goal)
        if not direction then return end
        local from,to=moonDock,coastDock
        if direction==2 then from,to=coastDock,moonDock end
        board,land=projectShipStop(from),projectShipStop(to)
        if not (board and land and dockMatch(origin,board)) then return end
    else
        for _,pair in ipairs(knownShipPairs) do
            local from,to,faction=pair[1],pair[2],pair[3]
            local eligible=not faction or faction==side
            if eligible and pair[6] then
                local _,_,race=safe(UnitRace,"player")
                eligible=ordinary(race) and race==pair[6]
            end
            if eligible then
                if not pair[5] and origin.map==to.map and goal.map==from.map then from,to=to,from end
                if (origin.map==from.map or orgrimmarApproach and from.map==1411 and pair[4]=="zeppelin")
                    and goal.map==to.map and math.abs(goal.x-to.x)<=.017 and math.abs(goal.y-to.y)<=.017 then
                    board,land=projectShipStop(from),projectShipStop(to)
                    if board and land then mode=pair[4];break end
                end
            end
        end
        -- An audited pin one stop past the next dock stays on the same
        -- directed vessel. Verify the intermediate stop as well, and name
        -- it so a shared pier cannot imply that any boat is the intended one.
        if not board and side=="Alliance" then
            for i,stop in ipairs(southshoreCircuit) do
                local via=southshoreCircuit[i%3+1]
                local final=southshoreCircuit[(i+1)%3+1]
                if origin.map==stop.map and goal.map==final.map
                    and math.abs(goal.x-final.x)<=.017 and math.abs(goal.y-final.y)<=.017 then
                    local depart,intermediate,arrive=projectShipStop(stop),projectShipStop(via),projectShipStop(final)
                    if depart and intermediate and arrive
                        and math.abs(goal.x-arrive.x)<=.002 and math.abs(goal.y-arrive.y)<=.002 then
                        local advice=describeFerry(origin,depart,arrive)
                        advice.instruction=advice.instruction.." via "..intermediate.name.."; stay aboard there."
                        -- Expose the one verified same-continent through
                        -- trip to the controller, not a new route or stop.
                        if stop==southshoreLoop and via==auberdineLoop and final==menethilLoop then
                            advice.via=intermediate
                        end
                        return advice
                    end
                    break
                end
            end
        end
        if not board or not land then return end
    end
    -- Allow only clicks at the audited dock marker, not the surrounding zone.
    if math.abs(goal.x-land.x)>.002 or math.abs(goal.y-land.y)>.002 then return end
    return describeFerry(origin,board,land,mode)
end


-- Do not turn a native ship stop into a walking destination. The
-- packed dry footprints only establish which side would need a ferry.
function AT.GetFeathermoonFerryOption(origin,goal)
    if not transitEnabled() or buildEpoch()~="71346" or not C_Map
        or safe(IsIndoors)~=false or safe(IsInInstance)~=false or safe(IsSwimming)~=false
        or safe(IsFlying)~=false or safe(InCombatLockdown)==true or safe(UnitOnTaxi,"player")==true
        or safe(UnitFactionGroup,"player")~="Alliance" or not checkedPoint(origin) or not checkedPoint(goal)
        or origin.map~=1444 or goal.map~=1444 then return end
    local a,b=safe(AT.GetFeathermoonDryShore,origin,true),safe(AT.GetFeathermoonDryShore,goal,false)
    local from,to
    if a==5422 and b==6651 then from,to=coastDock,moonDock
    elseif a==6651 and b==5422 then from,to=moonDock,coastDock
    else return end
    local board,land=projectShipStop(from),projectShipStop(to)
    if not board or not land then return end
    return {mode="ferry_option",instruction=("Ferry from %s (%.1f, %.1f) to %s. Walking to the dock is not verified."):format(
        board.name,board.x*100,board.y*100,land.name)}
end

-- The canonical berth is deliberately not a dry-shore cell. When a
-- precise stock pin is on the opposite audited berth, positive dry shore
-- membership can name the ferry without claiming a walk or a landing.
function AT.GetFeathermoonCanonicalPinOption(origin,goal,status)
    local maps,character=C_Map,AT.char
    if not (status=="unreachable" or status=="offmesh" or status=="provider_missing")
        or not transitEnabled() or buildEpoch()~="71346" or not maps
        or safe(UnitFactionGroup,"player")~="Alliance" or safe(IsIndoors)~=false
        or safe(IsInInstance)~=false or safe(IsSwimming)~=false or safe(IsFlying)~=false
        or safe(IsFalling)~=false or safe(UnitOnTaxi,"player")~=false or safe(InCombatLockdown)~=false
        or type(UnitInVehicle)=="function" and safe(UnitInVehicle,"player")~=false
        or type(UnitIsDeadOrGhost)=="function" and safe(UnitIsDeadOrGhost,"player")~=false
        or not checkedPoint(origin) or not checkedPoint(goal) or origin.map~=1444 or goal.map~=1444
        or safe(maps.GetBestMapForUnit,"player")~=1444 then return end
    local info=safe(maps.GetMapInfo,1444)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if field(info,"mapID")~=1444 or field(info,"mapType")~=zone or field(info,"parentMapID")~=1414 then return end
    local function owns()
        if not rawequal(C_Map,maps) or not rawequal(AT.char,character)
            or safe(maps.HasUserWaypoint)~=true then return false end
        local nav,kind=safe(AT.GetWalkingNavigationID)
        if not num(nav) or nav~=-1 or not ordinary(kind) or kind~="waypoint" then return false end
        local raw=safe(AT.GetNativeUserWaypoint)
        return checkedPoint(raw) and raw.map==1444 and raw.x==goal.x and raw.y==goal.y
    end
    if not owns() then return end
    local world,X,Y=fromMap(1444,goal)
    if world~=1 then return end
    local from,to,required
    -- A merely nearby sea pin is not the audited stop.
    if (X-moonDock.wx)^2+(Y-moonDock.wy)^2<=.10^2 then
        from,to,required=coastDock,moonDock,5422
    elseif (X-coastDock.wx)^2+(Y-coastDock.wy)^2<=.10^2 then
        from,to,required=moonDock,coastDock,6651
    else return end
    local w,x,y=fromMap(1444,origin)
    local p=safe(maps.GetPlayerMapPosition,1444,"player")
    local u,v=coordinates(p)
    if w~=1 or not u or u~=origin.x or v~=origin.y then return end
    local id,pos=safe(maps.GetMapPosFromWorldPos,w,safe(CreateVector2D,x,y),1444)
    local a,b=coordinates(pos)
    if not ordinary(id) or id~=1444 or not a then return end
    local W,A,B=fromMap(1444,{x=a,y=b})
    if W~=w or (A-x)^2+(B-y)^2>.10^2
        or safe(AT.GetFeathermoonDryShore,origin,true)~=required then return end
    local board,land=projectShipStop(from),projectShipStop(to)
    if not board or not land then return end
    local BW,BX,BY=fromMap(1444,board)
    local LW,LX,LY=fromMap(1444,land)
    if BW~=world or (BX-from.wx)^2+(BY-from.wy)^2>.10^2
        or LW~=world or (LX-X)^2+(LY-Y)^2>.10^2 or not owns()
        or safe(UnitFactionGroup,"player")~="Alliance" or safe(maps.GetBestMapForUnit,"player")~=1444 then return end
    return {mode="ferry_option",stage="named_crossing_option",
        instruction=("Ferry option: %s to %s. No verified walking line to the dock."):format(board.name,land.name)}
end

local pinCard,pinCardText,pinCardKey,pinCardDismissed,pinCardInstruction,pinCardVisible
local pinCardTitle,pinCardTitleText,pinCardCharacter
local pinCardDismissedNative,pinCardStock,pinCardVehicleProof,pinCardStockLegend
local nativeDismissal
local transferCard={}
local questVoyage,questVoyageDismissed

local function dismissalContext(r)
    local maps=C_Map
    return r and rawequal(r.maps,maps) and rawequal(r.character,AT.char)
        and rawequal(r.settings,AT.db) and rawequal(r.reader,maps.GetUserWaypoint)
        and rawequal(r.has,maps.HasUserWaypoint) and rawequal(r.raw,AT.GetNativeUserWaypoint)
        and OpenMap==nil and OpenMapAPI==nil and buildEpoch()==r.build
        and safe(UnitFactionGroup,"player")==r.side
end

local function dismissalPointMatches(r,p)
    return checkedPoint(p) and p.map==r.map and p.x==r.x and p.y==r.y
end

local function dismissalNativeEmpty(r)
    local ok,present=pcall(r.has)
    if not ok or not ordinary(present) or present~=false then return false end
    local readable,pin=pcall(r.reader)
    return readable and ordinary(pin) and pin==nil
end
function AT.HidePinnedFerryCard(reset)
    if pinCardVisible then pinCard:Hide();pinCardVisible=nil end
    pinCardStock,pinCardVehicleProof,pinCardStockLegend,questVoyage,shownReadyFlight=nil,nil,nil,nil,nil
    transferCard.offered=nil
    if reset then
        pinCardKey,pinCardDismissed,pinCardCharacter=nil,nil,nil
        pinCardDismissedNative,nativeDismissal=nil,nil
    end
end
function AT.OnPinnedTravelNativeWaypointChanged()
    -- A fresh placement (even at identical coordinates) ends the old
    -- advice immediately. Do not move a board receipt to another pin.
    local receipt=manualBoardOpening
    if open and receipt and receipt.generation==openGeneration and receipt.swReaders then
        receipt.waitAt=nil
        if receipt.flight then receipt.flight.seen=nil end
        if taxiMark then taxiMark:Hide() end
        if taxiText then taxiText:SetText("") end
    end
    if shownReadyFlight then AT.HidePinnedFerryCard() end
    pinCardVehicleProof=nil
    local r=nativeDismissal
    nativeDismissal=nil
    if dismissalContext(r) then
        -- A readable waypoint on an explicit placement notification is
        -- a new action even if the player picked exactly the same spot.
        local placed=safe(r.raw)
        if dismissalContext(r) and (checkedPoint(placed) and safe(r.has)==true
            or dismissalNativeEmpty(r)) then
            AT.HidePinnedFerryCard(true)
            return
        end
    end
    if not pinCardDismissedNative or not C_Map then return end
    local has,get=C_Map.HasUserWaypoint,C_Map.GetUserWaypoint
    if type(has)~="function" or type(get)~="function" then return end
    local ok,present=pcall(has)
    if not ok or not ordinary(present) or present~=false then return end
    local readable,native=pcall(get)
    if readable and ordinary(native) and native==nil then AT.HidePinnedFerryCard(true) end
end
local function createPinCard()
    local card=CreateFrame("Button",nil,UIParent,"BackdropTemplate")
    card:SetSize(340,98)
    card:SetPoint("TOP",UIParent,"TOP",0,-136)
    card:SetFrameStrata("MEDIUM")
    card:RegisterForClicks("RightButtonUp")
    card:SetScript("OnClick",function(_,button)
        if button=="RightButton" then
            if shownReadyFlight then
                dismissedReadyFlight=shownReadyFlight
                AT.HidePinnedFerryCard()
                return
            end
            if questVoyage then
                questVoyageDismissed=questVoyage
                AT.HidePinnedFerryCard()
                return
            end
            pinCardDismissed=pinCardKey
            local native=safe(AT.GetNativeUserWaypoint)
            pinCardDismissedNative=checkedPoint(native)
                and (("%d:%.9f:%.9f"):format(native.map,native.x,native.y)==pinCardKey
                    or checkedPoint(pinCardStock) and pinCardStock.map==native.map
                        and pinCardStock.x==native.x and pinCardStock.y==native.y) or nil
            local maps=C_Map
            local side=safe(UnitFactionGroup,"player")
            if pinCardDismissedNative and maps and verifiedTransportBuild()
                and (side=="Alliance" or side=="Horde") and AT.char
                and OpenMap==nil and OpenMapAPI==nil and type(maps.GetUserWaypoint)=="function"
                and type(maps.HasUserWaypoint)=="function"
                and safe(maps.HasUserWaypoint)==true
                and ("%d:%.9f:%.9f"):format(native.map,native.x,native.y)==pinCardKey then
                nativeDismissal={maps=maps,character=AT.char,settings=AT.db,reader=maps.GetUserWaypoint,
                    has=maps.HasUserWaypoint,raw=AT.GetNativeUserWaypoint,build=buildEpoch(),side=side,
                    map=native.map,x=native.x,y=native.y,legend=pinCardStockLegend}
                transferCard.onDismiss(nativeDismissal)
                safe(AT.HideDismissedStockTravelLegend)
            end
            AT.HidePinnedFerryCard()
            safe(AT.HideOpenMapCrossingNotice)
        end
    end)
    local title=card:CreateFontString(nil,"ARTWORK","GameFontNormal")
    title:SetPoint("TOP",0,-28);title:SetWidth(316);title:SetJustifyH("CENTER");title:SetTextColor(1,.82,.07)
    local glyph=CreateFrame("Frame",nil,card)
    glyph:SetSize(24,24);glyph:SetPoint("TOP",0,-1);glyph:EnableMouse(false)
    card.transportGlyph=glyph
    local text=card:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall")
    text:SetPoint("TOPLEFT",12,-48);text:SetPoint("TOPRIGHT",-12,-48);text:SetJustifyH("CENTER")
    if text.SetNonSpaceWrap then text:SetNonSpaceWrap(true) end
    local hint=card:CreateFontString(nil,"ARTWORK","GameFontDisableSmall")
    hint:SetPoint("BOTTOM",0,5);hint:SetText("Right-click to dismiss")
    for _,v in ipairs({title,text,hint}) do
        local face,size=v:GetFont()
        if type(face)=="string" and num(size) then v:SetFont(face,size,"OUTLINE") end
    end
    card:Hide()
    pinCard,pinCardText,pinCardTitle=card,text,title
end
function transferCard.position()
    local x,y=safe(AT.GetTravelHeaderAnchor,340,safe(pinCard.GetHeight,pinCard))
    if not num(x) or not num(y) then x,y=nil,nil end
    if pinCard.headerX==x and pinCard.headerY==y then return end
    pinCard:ClearAllPoints()
    if x then pinCard:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,y)
    else pinCard:SetPoint("TOP",UIParent,"TOP",0,-136) end
    pinCard.headerX,pinCard.headerY=x,y
end
function transferCard.heading(heading,q)
    local host=pinCard.transportGlyph
    local kind=heading:find("Ferry") and "boat" or heading:find("Zeppelin") and "zeppelin"
        or heading:find("Skycutter") and "skycutter" or heading:find("Lift") and "lift" or "flight"
    if host.kindKey~=kind then
        if host.activeGlyph then host.activeGlyph:Hide() end
        host[kind]=host[kind] or safe(AT.CreateTransitGlyph,host,kind)
        host.activeGlyph,host.kindKey=host[kind],kind
        if host.activeGlyph then host.activeGlyph:Show() end
    end
    if q and safe(AT.GetWalkingNavigationID)==q then
        local name=safe(AT.GetTransitDisplayTitle)
        if ordinary(name) and type(name)=="string" and name~="" then heading=name end
    end
    if pinCardTitleText~=heading then
        pinCardTitleText=heading;pinCardTitle:SetText(heading)
        local h=safe(pinCardTitle.GetStringHeight,pinCardTitle)
        pinCard.offset=32+(num(h) and h>0 and h<=1024 and math.max(16,math.ceil(h)) or 16)
        pinCardText:ClearAllPoints()
        pinCardText:SetPoint("TOPLEFT",12,-pinCard.offset);pinCardText:SetPoint("TOPRIGHT",-12,-pinCard.offset)
        pinCardInstruction=nil
    end
end
local function acceptPinCardGoal(goal)
    if not checkedPoint(goal) then return false end
    local key=("%d:%.9f:%.9f"):format(goal.map,goal.x,goal.y)
    local character=AT.char
    if pinCardKey~=key or not rawequal(pinCardCharacter,character) then
        pinCardKey,pinCardDismissed,pinCardCharacter=key,nil,character
        pinCardDismissedNative,nativeDismissal=nil,nil
    end
    return pinCardDismissed~=key
end
-- The controller notice shares the floating card's explicit dismissal.
-- A read alone must not replace card ownership or clear the dismissal.
function AT.IsPinnedTravelNoticeDismissed(goal)
    if not checkedPoint(goal) or not rawequal(pinCardCharacter,AT.char) then return false end
    return pinCardDismissed==("%d:%.9f:%.9f"):format(goal.map,goal.x,goal.y)
end
local function samePinPoint(a,b)
    return checkedPoint(a) and checkedPoint(b) and a.map==b.map and a.x==b.x and a.y==b.y
end
local function exactCardKey(goal)
    if checkedPoint(goal) then return ("%d:%.9f:%.9f"):format(goal.map,goal.x,goal.y) end
end
-- The two Stock surfaces match the same already-drawn direct leg. No
-- position, pin or provider calls here: the normal paint has those reads.
function AT.IsStockTravelLegDismissed(leg)
    local r=nativeDismissal
    local p=r and r.legend
    local m=C_Map
    return p and leg and r.maps==m and r.character==AT.char and r.settings==AT.db
        and r.reader==m.GetUserWaypoint and r.has==m.HasUserWaypoint and r.raw==AT.GetNativeUserWaypoint
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil and transitEnabled()
        and leg.side==r.side and p.side==r.side and leg.build==r.build and p.build==r.build
        and leg.origin==p.origin and leg.mode==p.mode and leg.text==p.text
        and dismissalPointMatches(r,leg.goal) and dismissalPointMatches(r,p.goal)
        and samePinPoint(leg.board,p.board) and samePinPoint(leg.land,p.land)
        and pinCardDismissed==exactCardKey(leg.goal)
end
local function namedVehicleCue(mode)
    return mode=="ferry" or mode=="zeppelin" or mode=="skycutter"
        or mode=="ferry_option" or mode=="zeppelin_option" or mode=="skycutter_option"
end
local function vehicleCardFlag(fn,want,...)
    local value=safe(fn,...)
    return ordinary(value) and value==want
end

-- A dismissed two-boat card is not a dismissal of a later, separately
-- authenticated boarding step. Pin identity and both choices stay read-only.
function transferCard.remember(origin,goal,option)
    if not (num(origin and origin.map) and checkedPoint(goal) and type(option)=="table"
        and option.stage=="ferry_transfer_option" and option.mode=="ferry_option" and option.complete==false
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil and verifiedTransportBuild()
        and type(option.transfer)=="table" and not (option.eta or option.waypoints or option.transfer.eta
            or option.transfer.waypoints or option.via) and samePinPoint(option.goal,goal)) then return end
    local a,b,c,d=option.board,option.land,option.transfer.board,option.transfer.land
    local via=option.transfer.via
    local outbound=origin.map==1438 and goal.map==1424
    local inbound=origin.map==1424 and goal.map==1438
    if not (checkedPoint(a) and checkedPoint(b) and checkedPoint(c) and checkedPoint(d)
        and a.map==origin.map and b.map==1439 and c.map==1439 and d.map==goal.map
        and not samePinPoint(b,c) and (outbound and checkedPoint(via) and via.map==1437
            or inbound and via==nil)) then return end
    -- Reuse the pair's already audited trip identity, not arbitrary pier
    -- coordinates or a localized instruction string.
    local forward="1438:8532.0:1023.7>1439:6594.4:759.8>1439:6406.2:823.1>1424:-1102.6:-554.7"
    local reverse="1424:-1102.6:-554.7>1439:6406.2:823.1>1439:6594.4:759.8>1438:8532.0:1023.7"
    if option.id~=(outbound and forward or reverse) then return end
    local function point(p) return {map=p.map,x=p.x,y=p.y} end
    return {source=origin.map,goal=point(goal),board=point(c),land=point(d),via=via and point(via) or nil,
        x=outbound and auberdineRuttheran.wx or auberdineLoop.wx,
        y=outbound and auberdineRuttheran.wy or auberdineLoop.wy,
        maps=C_Map,character=AT.char,settings=AT.db,build=buildEpoch(),atlas=AT.NQTDB,
        decision=AT.GetPinnedTravelCardDecision,choice=AT.GetOverseasPinCrossings,
        readEpoch=AT.GetSignedOverviewPinEpoch,select=AT.GetSelectedUserWaypoint,
        body=UnitPosition,proj=C_Map and C_Map.GetWorldPosFromMapPos,
        inverse=C_Map and C_Map.GetMapPosFromWorldPos,best=C_Map and C_Map.GetBestMapForUnit,
        info=C_Map and C_Map.GetMapInfo,pose=C_Map and C_Map.GetPlayerMapPosition,
        ground=AT.IsRecoveredWaypointOriginGround,nav=AT.GetWalkingNavigationID,
        service=AT.IsActiveTownServiceWaypoint,guide=AT.IsLevelGuideNativeWaypoint}
end

function transferCard.context(r,x)
    local m=C_Map
    return r and x and r==nativeDismissal and dismissalContext(r) and r.side=="Alliance"
        and ordinary(MapWiseAPI) and MapWiseAPI==nil and transitEnabled() and verifiedTransportBuild()
        and m==x.maps and x.character==AT.char and x.settings==AT.db and x.atlas==AT.NQTDB and x.build==r.build
        and x.decision==AT.GetPinnedTravelCardDecision and x.choice==AT.GetOverseasPinCrossings
        and x.readEpoch==AT.GetSignedOverviewPinEpoch and x.select==AT.GetSelectedUserWaypoint
        and x.body==UnitPosition and x.proj==m.GetWorldPosFromMapPos and x.inverse==m.GetMapPosFromWorldPos
        and x.best==m.GetBestMapForUnit and x.info==m.GetMapInfo and x.pose==m.GetPlayerMapPosition
        and x.ground==AT.IsRecoveredWaypointOriginGround and x.nav==AT.GetWalkingNavigationID
        and x.service==AT.IsActiveTownServiceWaypoint and x.guide==AT.IsLevelGuideNativeWaypoint
        and dismissalPointMatches(r,x.goal) and pinCardDismissed==exactCardKey(x.goal)
end

function transferCard.onDismiss(r)
    local x=transferCard.offered
    if not transferCard.context(r,x) then return end
    local owner,epoch=safe(x.readEpoch)
    if not (ordinary(owner) and type(owner)=="table" and num(epoch)) then return end
    x.owner,x.epoch=owner,epoch
    r.transfer=x
end

function AT.NoteDismissedStockFerryTransferChart(event,a,b)
    local r=nativeDismissal
    local x=r and r.transfer
    if not x then return end
    if not transferCard.context(r,x) then r.transfer=nil;return end
    local tagged=event=="PLAYER_MAP_CHANGED" and num(a) and num(b)
    local untagged=ordinary(a) and a==nil and ordinary(b) and b==nil
    if x.noticeAt then
        if tagged and a==1439 and b~=1439 or x.provenAt and untagged and safe(x.best,"player")~=1439 then
            r.transfer=nil
        end
        return
    end
    if not (tagged and a==x.source and b==1439 or untagged and safe(x.best,"player")==1439) then return end
    local now=safe(GetTime)
    if num(now) then x.noticeAt=now end
end

function transferCard.ready(r,x,d,settled)
    if not transferCard.context(r,x) then if r then r.transfer=nil end; return false end
    local now,inNotice
    if not x.active then
        now=safe(GetTime)
        if not (num(x.noticeAt) and num(now) and now>=x.noticeAt and not x.consumed) then return false end
        inNotice=now-x.noticeAt<=.8
        if not inNotice and not (settled and num(x.provenAt) and now>=x.provenAt and now-x.provenAt<=.45) then
            if not x.provenAt or now-x.provenAt>.45 then r.transfer=nil end
            return false
        end
    end
    if not (ordinary(d) and type(d)=="table" and d.rawPlayerChart==1439 and d.freshWorld==1
        and d.origin and d.origin.map==1439 and d.freshMaps==x.maps and d.freshBody==x.body
        and d.freshPosition==x.pose and d.freshForward==x.proj and not (d.recoveredOrigin or d.coldGround)
        and num(d.freshX) and num(d.freshY) and num(d.freshZ)
        and (d.freshX-x.x)^2+(d.freshY-x.y)^2<=250^2
        and vehicleCardFlag(IsIndoors,false) and vehicleCardFlag(IsInInstance,false)
        and vehicleCardFlag(IsSwimming,false) and vehicleCardFlag(IsFlying,false) and vehicleCardFlag(IsFalling,false)
        and vehicleCardFlag(InCombatLockdown,false) and vehicleCardFlag(UnitOnTaxi,false,"player")
        and vehicleCardFlag(UnitInVehicle,false,"player") and vehicleCardFlag(UnitIsDeadOrGhost,false,"player")
        and safe(AT.GetWalkingTravelSuspension)==nil) then return false end
    local owner,epoch=safe(x.readEpoch)
    if not (rawequal(owner,x.owner) and num(epoch) and epoch==x.epoch and safe(x.service,x.goal)==false
        and (type(x.guide)~="function" or safe(x.guide,x.goal)==false)) then return false end
    local g=x.signed
    if not (g and d.freshX==g.x and d.freshY==g.y and d.freshZ==g.z) then
        if safe(x.ground,d.origin,1,d.freshX,d.freshY,d.freshZ)~=true then return false end
        x.signed={x=d.freshX,y=d.freshY,z=d.freshZ}
    end
    -- Cooperatively planning can precede the first terminal draw by one
    -- existing pulse. Only the first freshly authenticated pose can bridge it.
    if not settled then
        if inNotice and not x.provenAt then x.provenAt=now end
        return false
    end
    return true
end

function transferCard.matches(x,o,g,v,d)
    return checkedPoint(o) and samePinPoint(o,d.origin) and samePinPoint(g,x.goal)
        and type(v)=="table" and v.mode=="ferry_option" and v.complete==false
        and (v.stage=="crossing_option" or v.stage=="island_ferry_option")
        and not (v.transfer or v.eta or v.waypoints) and samePinPoint(v.goal,g)
        and samePinPoint(v.board,x.board) and samePinPoint(v.land,x.land)
        and (x.via==nil and v.via==nil or samePinPoint(v.via,x.via))
end
-- OpenMap-only pins cannot borrow a native ownership gap. A direct raw
-- OpenMap point can retain the SAME previously visible voyage notice, but
-- only while Blizzard positively has no competing pin and the previously
-- verified read-only owner is unchanged. Nothing infers which craft was
-- boarded, where it will land, or any walking terrain.
local function openVehiclePin(key,expected)
    local selected,prior=expected,nil
    if not selected then
        local chart
        selected,prior,chart=safe(AT.GetSelectedUserWaypoint)
        if not (checkedPoint(selected) and ordinary(prior) and type(prior)=="table"
            and ordinary(chart) and chart==nil and exactCardKey(selected)==key) then return end
    end
    -- This direct-reader source tag itself positively checks both stock
    -- readers, before and after reading the exact live OpenMap point.
    local raw,owner,epoch,source=safe(AT.GetManualTaxiWalkingPin,selected.map)
    if ordinary(source) and source=="openmap" and ordinary(owner) and type(owner)=="table"
        and (not prior or rawequal(prior,owner)) and num(epoch)
        and samePinPoint(raw,selected) and exactCardKey(raw)==key then return raw,owner,epoch end
end
local function holdCurrentVehicleCard(quest)
    local proof,maps=pinCardVehicleProof,C_Map
    local function current()
        local side=safe(UnitFactionGroup,"player")
        if not (proof and maps and pinCardVisible and proof.status and proof.key==pinCardKey and pinCardDismissed~=proof.key
            and rawequal(proof.character,AT.char) and rawequal(proof.maps,maps) and rawequal(C_Map,maps)
            and rawequal(proof.reader,maps.GetUserWaypoint) and rawequal(proof.has,maps.HasUserWaypoint)
            and vehicleCardFlag(InCombatLockdown,false) and vehicleCardFlag(UnitOnTaxi,false,"player")
            and vehicleCardFlag(IsFlying,false) and vehicleCardFlag(IsSwimming,false)
            and vehicleCardFlag(AT.IsWalkingVehicleSuspended,true) and ordinary(side) and side==proof.side
            and buildEpoch()==proof.build) then return false end
        if proof.openOwner then
            if not (rawequal(AT.db,proof.settings) and transitEnabled()
                and rawequal(AT.GetSelectedUserWaypoint,proof.selected)
                and rawequal(AT.GetManualTaxiWalkingPin,proof.direct)
                and rawequal(AT.GetPinnedTravelCardDecision,proof.bookend)) then return false end
            local raw,owner,epoch=openVehiclePin(proof.key,proof.raw)
            return rawequal(owner,proof.openOwner) and epoch==proof.epoch and samePinPoint(raw,proof.raw)
                and rawequal(AT.char,proof.character) and rawequal(AT.db,proof.settings)
                and rawequal(C_Map,maps) and vehicleCardFlag(AT.IsWalkingVehicleSuspended,true)
                and vehicleCardFlag(UnitOnTaxi,false,"player") and vehicleCardFlag(InCombatLockdown,false)
        end
        return vehicleCardFlag(maps.HasUserWaypoint,true) and samePinPoint(safe(AT.GetNativeUserWaypoint),proof.raw)
            and safe(AT.IsActiveTownServiceWaypoint,proof.raw)~=true
    end
    if not current() then return false end
    -- Keep only the visible notice for the same independently verified
    -- journey. A vehicle seat is not proof of vessel, position or ride.
    -- Never display a new instruction in this blocked walking phase.
    local instruction,_,mode=safe(AT.GetPinnedTravelCardDecision,proof.status,quest,function(goal)
        return exactCardKey(goal)==proof.key
    end)
    return ordinary(instruction) and instruction==pinCardInstruction and ordinary(mode) and mode==proof.mode
        and current()
end
local function captureVehicleCard(status,mode,stock)
    if not ordinary(mode) or not namedVehicleCue(mode) or not C_Map then return end
    local maps=C_Map
    local side=safe(UnitFactionGroup,"player")
    local build=buildEpoch()
    if not ordinary(side) or (side~="Alliance" and side~="Horde") or not build then return end
    if not vehicleCardFlag(maps.HasUserWaypoint,true) then
        if not verifiedTransportBuild() or not AT.char or type(AT.GetPinnedTravelCardDecision)~="function" then return end
        local character,settings=AT.char,AT.db
        local selected,direct,decision=AT.GetSelectedUserWaypoint,AT.GetManualTaxiWalkingPin,AT.GetPinnedTravelCardDecision
        local raw,owner,epoch=openVehiclePin(pinCardKey)
        if not (raw and rawequal(character,AT.char) and rawequal(settings,AT.db)
            and rawequal(maps,C_Map) and rawequal(selected,AT.GetSelectedUserWaypoint)
            and rawequal(direct,AT.GetManualTaxiWalkingPin)
            and rawequal(decision,AT.GetPinnedTravelCardDecision)) then return end
        return {status=status,mode=mode,key=pinCardKey,raw={map=raw.map,x=raw.x,y=raw.y},side=side,
            build=build,maps=maps,character=character,reader=maps.GetUserWaypoint,has=maps.HasUserWaypoint,
            bookend=decision,settings=settings,openOwner=owner,epoch=epoch,selected=selected,direct=direct}
    end
    local raw=safe(AT.GetNativeUserWaypoint)
    if not checkedPoint(raw) or safe(AT.IsActiveTownServiceWaypoint,raw)==true then return end
    if not samePinPoint(raw,stock) then
        local selected,openOwner,rawChart=safe(AT.GetSelectedUserWaypoint)
        if not ordinary(openOwner) or openOwner~=nil or not positiveID(rawChart) or rawChart~=raw.map
            or exactCardKey(selected)~=pinCardKey then return end
    end
    return {status=status,mode=mode,key=pinCardKey,raw={map=raw.map,x=raw.x,y=raw.y},side=side,
        build=build,maps=maps,character=AT.char,
        reader=maps.GetUserWaypoint,has=maps.HasUserWaypoint}
end
-- This card is a projection of the existing exact quest ferry hint.
-- It never supplies a walking endpoint, observes a boat, or chooses a flight.
local function questVoyageCard(status,q)
    local trip=positiveID(q) and ferryTrips[q]
    local view,maps,log=WorldMapFrame,C_Map,C_QuestLog
    if not (status=="objective_missing" and trip and verifiedTransportBuild()
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil and view and maps and log
        and vehicleCardFlag(view.IsVisible,false,view) and transitEnabled() and AT.char
        and AT.db.showQuestFlightAdvice~=false) then return end
    local explicit,nav=AT.GetExplicitStockHUDTravelProof,AT.GetWalkingNavigationID
    local proof=safe(explicit,q)
    local side=safe(UnitFactionGroup,"player")
    if not (ordinary(proof) and type(proof)=="function" and ordinary(side) and (side=="Alliance" or side=="Horde")) then return end
    local character,settings=AT.char,AT.db
    local function current()
        local id,kind=safe(nav)
        if not num(id) or id~=q or not ordinary(kind) or kind~="hud" or not rawequal(safe(explicit,q),proof) or not rawequal(explicit,AT.GetExplicitStockHUDTravelProof)
            or not rawequal(nav,AT.GetWalkingNavigationID) or not rawequal(character,AT.char)
            or not rawequal(settings,AT.db) or not rawequal(view,WorldMapFrame)
            or not rawequal(maps,C_Map) or not rawequal(log,C_QuestLog)
            or not vehicleCardFlag(view.IsVisible,false,view) or not transitEnabled() or settings.showQuestFlightAdvice==false
            or not ordinary(OpenMap) or OpenMap~=nil or not ordinary(OpenMapAPI) or OpenMapAPI~=nil
            or not ordinary(MapWiseAPI) or MapWiseAPI~=nil or not vehicleCardFlag(UnitFactionGroup,side,"player")
            or not vehicleCardFlag(maps.GetBestMapForUnit,trip.board.map,"player") or not vehicleCardFlag(maps.HasUserWaypoint,false)
            or not vehicleCardFlag(IsIndoors,false) or not vehicleCardFlag(IsInInstance,false) or not vehicleCardFlag(IsSwimming,false)
            or not vehicleCardFlag(IsFalling,false) or not vehicleCardFlag(IsFlying,false) or not vehicleCardFlag(InCombatLockdown,false)
            or not vehicleCardFlag(UnitOnTaxi,false,"player") or not vehicleCardFlag(UnitInVehicle,false,"player")
            or not vehicleCardFlag(UnitIsDeadOrGhost,false,"player") or not vehicleCardFlag(log.IsOnQuest,true,q)
            or not vehicleCardFlag(log.IsFailed,false,q) or not vehicleCardFlag(log.IsQuestDisabledForSession,false,q)
            or not vehicleCardFlag(AT.IsQuestExcluded,false,q) or not vehicleCardFlag(log.ReadyForTurnIn,trip.ready==true,q)
            or not vehicleCardFlag(AT.IsQuestTurnInNavigation,trip.ready==true,q) then return false end
        local ok,raw=pcall(maps.GetUserWaypoint)
        if not ok or not ordinary(raw) or raw~=nil then return false end
        if q==95296 then
            local n=safe(C_Item and C_Item.GetItemCount,268811,false,false,false)
            if not num(n) or n<1 then return false end
        end
        return true
    end
    if not current() then return end
    local origin,goal=safe(AT.GetTravelAdvicePoints,q,"hud")
    if not checkedPoint(origin) or not samePinPoint(goal,trip.goal) or origin.map~=trip.board.map then return end
    local readable,map,u,v=pcall(log.GetNextWaypoint,q)
    if not readable or not ordinary(map) or not ordinary(u) or not ordinary(v)
        or ((map~=nil or u~=nil or v~=nil) and not samePinPoint({map=map,x=u,y=v},goal)) then return end
    local from=trip.board.map==steam.map and 1 or 0
    local dest=1-from
    local w,x,y=fromMap(origin.map,origin)
    local targetWorld,tx,ty=fromMap(goal.map,goal)
    local X,Y,Z,W=safe(UnitPosition,"player")
    if not num(w) or w~=from or not num(targetWorld) or targetWorld~=dest or not num(x) or not num(y) or not num(tx) or not num(ty)
        or not num(X) or not num(Y) or not num(Z) or not num(W) or W~=w
        or (x-X)^2+(y-Y)^2>.50^2 or safe(AT.IsRecoveredWaypointOriginGround,origin,w,X,Y,Z)~=true then return end
    local zones=Enum and Enum.UIMapType
    for _,loc in ipairs({origin,goal}) do
        local a=loc==origin and from or dest
        local px,py=loc==origin and x or tx,loc==origin and y or ty
        local parent=a==1 and 1414 or 1415
        local chart=safe(maps.GetMapInfo,loc.map)
        local id,point=safe(maps.GetMapPosFromWorldPos,a,safe(CreateVector2D,px,py),loc.map)
        local j,k=coordinates(point)
        if field(chart,"mapID")~=loc.map or field(chart,"mapType")~=(zones and zones.Zone or 3)
            or field(chart,"parentMapID")~=parent or not num(id) or id~=loc.map or not j
            or math.abs(j-loc.x)>1e-7 or math.abs(k-loc.y)>1e-7 then return end
    end
    local advice=safe(AT.GetFerryRouteAdvice,origin,goal,q)
    if not (advice and advice.mode=="ferry" and advice.board.map==origin.map and advice.land.map==goal.map
        and current() and rawequal(proof,safe(explicit,q))) then return end
    local prior=questVoyageDismissed
    if prior and prior.proof==proof and prior.q==q and prior.character==character and prior.settings==settings
        and prior.side==side and prior.from==from and samePinPoint(prior.goal,goal) then return end
    if not questVoyage then AT.HidePinnedFerryCard(true) end
    if not pinCard then
        if not (CreateFrame and UIParent) then return end
        createPinCard()
    end
    questVoyage={proof=proof,q=q,character=character,settings=settings,side=side,from=from,goal=goal}
    local heading="Next step: Ferry"
    transferCard.heading(heading,q)
    local text=advice.instruction..". Walking to the dock is not verified."
    if pinCardInstruction~=text then
        pinCardInstruction=text;pinCardText:SetText(text)
        local height=safe(pinCardText.GetStringHeight,pinCardText)
        if num(height) and height>0 and height<=350 then safe(pinCard.SetHeight,pinCard,math.max(98,math.ceil(height)+(pinCard.offset or 48)+26)) end
    end
    transferCard.position()
    if not pinCardVisible then pinCard:Show();pinCardVisible=true end
    return true
end

function AT.OnStockQuestVoyageMapHidden(status,q)
    if positiveID(q) and ferryTrips[q] then safe(questVoyageCard,status,q) end
end

-- This renders only the existing closed native Ready-flight receipt.
-- Closing the board is not evidence that today's flight is still selectable.
function AT.ShowClosedReadyQuestFlightCard(status,q)
    if AT.IsTransitPopupOwned and AT.IsTransitPopupOwned() then AT.HidePinnedFerryCard();return end
    local receipt=readyQuestFlight
    local map,taxi=WorldMapFrame,TaxiFrame
    if not (status=="offmesh" and positiveID(q) and receipt and receipt.quest==q and receipt.closed
        and not rawequal(dismissedReadyFlight,receipt) and transitEnabled() and verifiedTransportBuild()
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil and map and taxi
        and taxiFlag(map.IsVisible,false,map) and taxiFlag(taxi.IsVisible,false,taxi)
        and taxiFlag(UnitFactionGroup,"Horde","player")) then return end
    if not rawequal(safe(AT.ReadReadyQuestFlightCue,q),receipt)
        or not rawequal(map,WorldMapFrame) or not taxiFlag(map.IsVisible,false,map)
        or not rawequal(taxi,TaxiFrame) or not taxiFlag(taxi.IsVisible,false,taxi) then return end
    if not shownReadyFlight then AT.HidePinnedFerryCard(true) end
    if not pinCard then
        if not (CreateFrame and UIParent) then return end
        createPinCard()
    end
    shownReadyFlight=receipt
    local heading="Flight option"
    transferCard.heading(heading,q)
    local text="Optional flight: ask the flight master at Everlook whether Gadgetzan is available."
    if pinCardInstruction~=text then
        pinCardInstruction=text;pinCardText:SetText(text)
        local height=safe(pinCardText.GetStringHeight,pinCardText)
        if num(height) and height>0 and height<=350 then safe(pinCard.SetHeight,pinCard,math.max(98,math.ceil(height)+(pinCard.offset or 48)+26)) end
    end
    transferCard.position()
    if not pinCardVisible then pinCard:Show();pinCardVisible=true end
    return true
end

function AT.UpdatePinnedFerryCard(status,quest,idle,draw)
    if AT.IsTransitPopupOwned and AT.IsTransitPopupOwned() then
        AT.HidePinnedFerryCard()
        return
    end
    local nav,kind
    if idle and status=="no_quest" and quest==nil and type(AT.ReadIdleWalkingNavigationID)=="function" then
        nav,kind=safe(AT.ReadIdleWalkingNavigationID,idle)
    else
        nav,kind=safe(AT.GetWalkingNavigationID or AT.GetQuestNavigationID)
    end
    if not transitEnabled() then
        AT.HidePinnedFerryCard(true)
        return
    end
    if kind~="waypoint" or not num(nav) or nav~=quest then
        local r=nativeDismissal
        if r then r.transfer=nil end
        if dismissalContext(r) and not dismissalNativeEmpty(r) then
            local p=safe(r.raw)
            if (not checkedPoint(p) or dismissalPointMatches(r,p)) and dismissalContext(r) then
                -- Retain only the user's hide choice during this gap.
                -- This does not retain a pin, route, or visible prompt.
                r.waiting=true
                AT.HidePinnedFerryCard()
                return
            end
        end
        if kind=="hud" and nav==quest and safe(questVoyageCard,status,quest)==true then return end
        if kind=="turn-in" and nav==quest and safe(AT.ShowClosedReadyQuestFlightCard,status,quest)==true then return end
        AT.HidePinnedFerryCard(true)
        return
    end
    if questVoyage or shownReadyFlight then AT.HidePinnedFerryCard() end
    local r=nativeDismissal
    if r and r.waiting then
        local p=dismissalContext(r) and safe(r.raw)
        if not dismissalContext(r) or checkedPoint(p) and not dismissalPointMatches(r,p)
            or dismissalNativeEmpty(r) then
            AT.HidePinnedFerryCard(true)
        elseif not dismissalPointMatches(r,p) or safe(r.has)~=true then
            -- No different owner may inherit this opt-out while the
            -- original stock waypoint is still unreadable.
            return
        else
            r.waiting=nil
        end
    end
    if status=="not_walking" and not knownInterior() and vehicleCardFlag(AT.IsWalkingVehicleSuspended,true)
        and holdCurrentVehicleCard(quest) then return end
    if knownInterior() or status=="interior" or status=="hostile_settlement" or status=="cave_staging" or status=="routed" or status=="road" or status=="not_walking" or status=="arrival"
        or safe(InCombatLockdown)==true or safe(UnitOnTaxi,"player")==true then
        AT.HidePinnedFerryCard()
        return
    end
    local instruction,isFerry,mode,stockNative,stockLegend
    local x=r and r.transfer
    local allow,choice=acceptPinCardGoal,nil
    local settled=status=="offmesh" or status=="unreachable"
    local nextLeg=x and (settled or status=="planning" and not x.active)
        and (x.active or x.noticeAt and not x.consumed) and transferCard.ready(r,x,draw,settled)
    if x and x.active and not nextLeg then r.transfer=nil end
    if nextLeg then
        allow=function(goal)
            if not samePinPoint(goal,x.goal) then return acceptPinCardGoal(goal) end
            return transferCard.context(r,x)
        end
    end
    if AT.GetPinnedTravelCardDecision then
        local sink=settled and function(o,g,v) choice={origin=o,goal=g,value=v} end or nil
        instruction,isFerry,mode,stockNative=safe(AT.GetPinnedTravelCardDecision,status,quest,allow,sink,nextLeg and not x.active or nil,
            not nextLeg and function(leg)stockLegend=leg end or nil)
        if nextLeg then
            x.consumed=true
            if not (ordinary(instruction) and type(instruction)=="string" and instruction~="" and choice
                and transferCard.context(r,x) and transferCard.matches(x,choice.origin,choice.goal,choice.value,draw)) then
                if not (choice and not samePinPoint(choice.goal,x.goal)) then instruction=nil end
                if r==nativeDismissal then r.transfer=nil end
            else
                x.active=true
            end
        end
    else
        local origin,goal,stock=safe(AT.GetTravelAdvicePoints,quest,kind)
        if not acceptPinCardGoal(goal) or not checkedPoint(origin) then AT.HidePinnedFerryCard();return end
        if AT.GetPinnedTravelCardInstruction then
            instruction,isFerry,mode=safe(AT.GetPinnedTravelCardInstruction,status,quest,origin,goal)
        else
            local advice=AT.GetPinnedFerryRouteAdvice(origin,goal)
            instruction,isFerry,mode=advice and advice.instruction,advice~=nil,advice and advice.mode
        end
        stockNative=field(stock,"native")
    end
    if not ordinary(instruction) or type(instruction)~="string" or instruction=="" then AT.HidePinnedFerryCard();return end
    if not pinCard then
        if not (CreateFrame and UIParent) then return end
        createPinCard()
    end
    local heading=(mode=="lift_board" or mode=="lift_approach") and "Next step: Lift" or mode=="lift_option" and "Lift option" or mode=="zeppelin" and "Next step: Zeppelin" or mode=="skycutter" and "Next step: Skycutter" or mode=="skycutter_option" and "Skycutter option" or mode=="zeppelin_option" and "Zeppelin option" or mode=="ferry_option" and "Ferry option" or isFerry and "Next step: Ferry" or "Flight option"
    transferCard.heading(heading)
    if pinCardInstruction~=instruction then
        pinCardInstruction=instruction
        pinCardText:SetText(pinCardInstruction)
        local height=safe(pinCardText.GetStringHeight,pinCardText)
        if num(height) and height>0 and height<=350 then safe(pinCard.SetHeight,pinCard,math.max(98,math.ceil(height)+(pinCard.offset or 48)+26)) end
    end
    transferCard.offered=not nextLeg and choice
        and transferCard.remember(choice.origin,choice.goal,choice.value) or nil
    pinCardStock=stockNative
    pinCardStockLegend=nil
    pinCardVehicleProof=captureVehicleCard(status,mode,stockNative)
    if pinCardVehicleProof and not pinCardVehicleProof.openOwner then pinCardStockLegend=stockLegend end
    transferCard.position()
    if not pinCardVisible then pinCard:Show();pinCardVisible=true end
end


liveFlightChain=function(boardID,landID,snapshot,terminalProof)
    if not open or not snapshot or snapshot.generation~=openGeneration
        or boardID~=snapshot.board or safe(InCombatLockdown)==true then return end
    if not liveTaxiReachable(snapshot,landID) then return end
    local slots=snapshot.slots
    local boardSlot,landSlot=slots[boardID],slots[landID]
    local count=safe(NumTaxiNodes)
    if not positiveID(count) or count>1024 or not positiveID(boardSlot)
        or not positiveID(landSlot) or boardSlot>count or landSlot>count or boardSlot==landSlot then return end
    local _,startType,startConflict=liveTaxiSlot(snapshot,boardID)
    local _,endType,endConflict=liveTaxiSlot(snapshot,landID)
    if startConflict or endConflict or startType~="CURRENT" or endType~="REACHABLE" then return end
    local hops=safe(GetNumRoutes,landSlot)
    if not positiveID(hops) or hops>math.min(count-1,64) then return end
    local ids={}
    for id,slot in pairs(slots) do
        if ids[slot] then return end
        ids[slot]=id
    end
    local chain,seen,previous={boardID},{[boardSlot]=true},boardSlot
    for hop=1,hops do
        local src=safe(TaxiGetNodeSlot,landSlot,hop,true)
        local dst=safe(TaxiGetNodeSlot,landSlot,hop,false)
        if not positiveID(src) or not positiveID(dst) or src~=previous or dst>count
            or not ids[dst] or seen[dst] or dst==landSlot and hop~=hops
            or not terminalProof and hop==hops and dst~=landSlot then return end
        local _,kind,conflict=liveTaxiSlot(snapshot,ids[dst])
        if conflict or (kind~="DISTANT" and kind~="REACHABLE") then return end
        seen[dst]=true
        chain[#chain+1]=ids[dst]
        -- A fully readable chain ending at another corroborated live
        -- landing is positive inconsistency. Unknown or locked is not.
        if hop==hops and dst~=landSlot then
            if kind=="REACHABLE" and liveTaxiReachable(snapshot,ids[dst]) then return nil,ids[dst],chain end
            return
        end
        previous=dst
    end
    return chain
end

-- This is the game's selected directed chain, not an estimate assembled
-- from separately observed destinations. Only valid on this open taxi map.
function AT.GetLiveFlightRouteChain(boardID,landID)
    if not transitEnabled()
        or not positiveID(boardID) or not positiveID(landID) then return end
    local chain=liveFlightChain(boardID,landID,currentTaxiSnapshot())
    if chain then return chain end
end


-- By design these are our own noninteractive regions, not hooks to stock
-- buttons. Name or raw coordinate matching is unsafe on the legacy taxi map.
liveLandingButton=function(land,snapshot)
    local slot,kind,conflict=liveTaxiSlot(snapshot,land.id)
    if conflict or unavailableTaxiState(kind) then return nil,true end
    if not slot or kind~="REACHABLE" then return end
    local button=_G["TaxiButton"..slot]
    if ordinary(button) and button and taxiFlag(button.IsVisible,true,button) and taxiFlag(button.GetID,slot,button) then
        local enabled=button.IsEnabled
        if ordinary(enabled) and (enabled==nil or taxiFlag(enabled,true,button))
            and taxiFlag(button.IsVisible,true,button) and rawequal(button,_G["TaxiButton"..slot]) then return button end
    end
end

local function syncManualTaxiCue(snapshot,flight,chain,button,quest,kind,goal)
    -- Invalidate only when a manual cue is actually added/replaced or lost.
    -- Keep the existing repaint timer; world refresh is not a new route solve.
    local generation,board,land
    if snapshot and flight and chain and button and num(quest) and quest==-1
        and ordinary(kind) and kind=="waypoint" then
        generation,board,land=snapshot.generation,flight.board.id,flight.land.id
        if generation==manualCueGeneration and board==manualCueBoard and land==manualCueLanding
            and manualCuePending~=generation then return end
        if not rawPinCoversGoal(goal) then generation,board,land=nil,nil,nil end
    end
    if generation~=manualCueGeneration or board~=manualCueBoard or land~=manualCueLanding
        or generation~=nil and manualCuePending==generation then
        if generation then manualCuePending=nil end
        manualCueGeneration,manualCueBoard,manualCueLanding=generation,board,land
        safe(AT.InvalidateTravelAdvice)
    end
end

local readyQuestFlights={[94277]=true,[94289]=true,[94313]=true}
local function noteReadyQuestFlight(snapshot,flight,chain,button,quest,kind,origin,goal)
    local active=readyQuestFlight
    local matches=positiveID(quest) and readyQuestFlights[quest]==true and ordinary(kind) and kind=="turn-in" and snapshot and flight and button
        and snapshot.generation==openGeneration and snapshot.board==53
        and flight.board.id==53 and flight.board.name=="Everlook"
        and flight.land.id==40 and flight.land.name=="Gadgetzan"
        and type(chain)=="table" and #chain>=2 and #chain<=65 and chain[1]==53 and chain[#chain]==40
    local stamp=safe(GetTime)
    if not matches or not num(stamp) then readyQuestFlight=nil;return end
    if active then
        if active.quest~=quest or active.generation~=snapshot.generation or active.button~=button
            or #active.chain~=#chain or not samePinPoint(active.goal,goal)
            or not samePinPoint(active.origin,origin) then readyQuestFlight=nil;return end
        for i,id in ipairs(chain) do if active.chain[i]~=id then readyQuestFlight=nil;return end end
        active.seen=stamp
        return
    end
    if readyQuestFlightAttempt==openGeneration then return end
    readyQuestFlightAttempt=openGeneration
    local bind=AT.CaptureReadyQuestFlightEndpoint
    local proof=safe(bind,quest,origin,goal)
    if type(proof)~="function" or safe(proof)~=true then return end
    local copy={}
    for i,id in ipairs(chain) do copy[i]=id end
    readyQuestFlight={quest=quest,goal=goal,origin=origin,button=button,chain=copy,seen=stamp,
        generation=snapshot.generation,character=AT.char,settings=AT.db,build=buildEpoch(),bind=bind,proof=proof}
end

function AT.ObserveReadyQuestFlightScope(quest,kind,status)
    local t=readyQuestFlight
    if t and (quest~=t.quest or kind~="turn-in" or status=="arrival" or status=="interior"
        or status=="not_walking" or status=="hostile_settlement" or status=="disabled" or status=="no_quest"
        or t.closed and status~="offmesh" and status~="planning" and status~="replan") then
        readyQuestFlight=nil
    end
end

function AT.ReadReadyQuestFlightCue(quest)
    local t=readyQuestFlight
    if not t or open or not t.closed then return end
    local stamp=safe(GetTime)
    local saved=evidence(false)
    local board=saved and saved[53]
    local lands=board and board.land
    local learned
    if type(lands)=="table" and #lands<=MAX_LANDS then
        for _,id in ipairs(lands) do if id==40 then learned=true;break end end
    end
    if quest~=t.quest or not learned or not num(stamp) or stamp<t.closed or stamp-t.closed>45
        or not rawequal(t.character,AT.char) or not rawequal(t.settings,AT.db) or t.build~=buildEpoch()
        or not transitEnabled() or not taxiFlag(TaxiFrame and TaxiFrame.IsVisible,false,TaxiFrame)
        or not rawequal(t.bind,AT.CaptureReadyQuestFlightEndpoint) or safe(t.proof)~=true
        or not rawequal(readyQuestFlight,t) then
        readyQuestFlight=nil;return
    end
    return t
end

-- Only the open native board can sponsor this Stormwind pin cue.
-- No authority for ferries, walking, off-board advice or travel time.
local function stormwindBoardCue(retry)
    local receipt,board,m,api,view=manualBoardOpening,liveBoard,C_Map,C_TaxiMap,TaxiFrame
    if not receipt or not board or not open or board.id~=2 or board.build~="71542"
        or board.faction~="Alliance" or receipt.id~=2 or receipt.world~=0 or receipt.openScope
        or not receipt.swReaders or not (m and api and view and AT.char and AT.db)
        or not positiveID(receipt.map) or receipt.map==1453 or not stormwindSamples then return end
    -- The city master can still be the only row at the initial .35s
    -- retry. Use the existing cue refresh for at most two later samples
    -- inside the countdown's original opening window. Never adopt a
    -- different pin, master or taxi screen, or extend a closed receipt.
    local waiting=board.map~=1415
    if waiting then
        if not retry or not num(receipt.waitAt) or not rawequal(receipt.waitClock,GetTime)
            or board.map~=1453 or not board.emptyParent or not board.city or not receipt.city
            or (receipt.attempts or 0)>=2 then return end
        local t=safe(GetTime)
        if not num(t) or t<receipt.waitAt or t-receipt.waitAt>1.5 then receipt.waitAt=nil;return end
        if t-receipt.waitAt<.35 then return end
        receipt.attempts=(receipt.attempts or 0)+1
    end
    local owner,epoch=AT.GetSignedOverviewPinEpoch()
    local function record(land)
        local pool=stormwindSamples
        local sample=pool[land]
        if not sample or not rawequal(AT.ForeverTaxiPooled,pool.pool)
            or not rawequal(field(pool.pool,board.build),pool.build)
            or not rawequal(field(pool.build,board.id),pool.rows)
            or not rawequal(field(pool.rows,land),sample.row)
            or field(sample.row,"chain")~=sample.chain or field(sample.row,"pooled")~=true
            or field(sample.row,"rides")~=sample.rides then return end
        return sample.chain
    end
    local function zone(id)
        local info=m.GetMapInfo(id)
        local flags,name=field(info,"flags"),field(info,"name")
        if field(info,"mapID")~=id or field(info,"mapType")~=3 or field(info,"parentMapID")~=1415
            or type(name)~="string" or name=="" or not num(flags) or flags<0 or flags>=2^22
            or flags%1~=0 or math.floor(flags/128)%2~=0 then return end
        local city=m.IsCityMap(id)
        local width,height=m.GetMapWorldSize(id)
        if not num(width) or not num(height) or width<=0 or height<=0 then return end
        if id~=1453 then
            return ordinary(city) and city==false and math.floor(flags/1048576)%2==0
                and AT.IsKnownCrossingCapital(id)==false
        end
        local w,x,y=fromMap(id,{x=.42,y=.44})
        return ordinary(city) and type(city)=="boolean" and (flags==0 or city and math.floor(flags/1048576)%2==1)
            and w==0 and num(width) and num(height) and math.abs(width-1737.504)<=.08 and math.abs(height-1158.34)<=.08
            and math.abs(x+.44*height+7995.83)<=.08 and math.abs(y+.42*width-1722.92)<=.08
    end
    -- Both points must independently hit the actual Zone on its parent.
    -- A rectangle overlap, a matching name or a timing sample cannot do this.
    local function contains(point)
        local w,x,y=fromMap(point.map,point)
        if w~=0 or x==0 and y==0 then return end
        for _,map in ipairs({1415,receipt.map}) do
            local id,v=m.GetMapPosFromWorldPos(w,CreateVector2D(x,y),map)
            local a,b=coordinates(v)
            if not positiveID(id) or id~=map or not a or a<=0 or a>=1 or b<=0 or b>=1 then return end
            local p={map=id,x=a,y=b}
            local W,X,Y=fromMap(id,p)
            if W~=w or (X-x)^2+(Y-y)^2>.10^2 then return end
            if map==1415 then
                local hit=m.GetMapInfoAtPosition(map,a,b)
                if field(hit,"mapID")~=receipt.map or field(hit,"mapType")~=3
                    or field(hit,"parentMapID")~=1415 then return end
            elseif AT.IsFactionWalkSegmentSafe(p,p)~=true then return end
        end
        return x,y
    end
    local function current()
        local version,build=GetBuildInfo()
        if not open or not rawequal(receipt,manualBoardOpening) or receipt.generation~=openGeneration
            or not rawequal(board,liveBoard) or board.generation~=openGeneration
            or not rawequal(receipt.character,AT.char) or not rawequal(board.character,AT.char)
            or not transitEnabled() or not taxiFlag(view.IsVisible,true,view) or not rawequal(taxiCue:GetParent(),view)
            or not ordinary(version) or version~="1.60.1" or not ordinary(build) or (build~="71542" and build~=71542)
            or not taxiFlag(UnitFactionGroup,"Alliance","player") or AT.char.townServicePin
            or OpenMap~=nil or OpenMapAPI~=nil or MapWiseAPI~=nil
            or not taxiFlag(m.GetBestMapForUnit,1453,"player") or AT.GetWalkingTravelSuspension()
            or AT.GetQuestRouteStatus()~="provider_missing" then return end
        local list=stormwindBoardReaders()
        if not list then return end
        for k,v in pairs(receipt.swReaders) do if not rawequal(v,list[k]) then return end end
        local world,x,y,z=taxiGroundPose()
        local parent=m.GetMapInfo(1415)
        if world~=0 or math.abs(z-receipt.bodyZ)>3 or (x-receipt.bodyX)^2+(y-receipt.bodyY)^2>40^2
            or field(parent,"mapID")~=1415 or field(parent,"mapType")~=2
            or not zone(1453) or not zone(receipt.map) then return end
        local raw=rawTaxiPin()
        local point,external,chart=AT.GetSelectedUserWaypoint()
        local active,e=AT.GetSignedOverviewPinEpoch()
        local p=owner and owner.placement
        if not p or not rawequal(active,owner) or not num(epoch) or epoch<=0 or e~=epoch
            or receipt.terminalEpoch~=epoch or owner.epoch~=epoch or not rawequal(owner.owner,AT.char)
            or not rawequal(owner.maps,m) or not rawequal(owner.get,m.GetUserWaypoint)
            or not rawequal(owner.has,m.HasUserWaypoint) or external~=nil or chart~=receipt.map
            or not raw or not checkedPoint(point) or raw.map~=chart or point.map~=chart or p.map~=chart
            or p.x~=raw.x or p.y~=raw.y or point.x~=raw.x or point.y~=raw.y
            or raw.x~=receipt.x or raw.y~=receipt.y then return end
        local u,v=coordinates(m.GetPlayerMapPosition(1453,"player"))
        local origin={map=1453,x=u,y=v}
        local function check(a)
            local w,X,Y=fromMap(a.map,a)
            if w~=0 or AT.IsFactionWalkSegmentSafe(a,a)~=true then return end
            local id,pos=m.GetMapPosFromWorldPos(0,CreateVector2D(X,Y),a.map)
            local i,j=coordinates(pos)
            if not i or id~=a.map or math.abs(i-a.x)>.00001 or math.abs(j-a.y)>.00001 then return end
            return X,Y
        end
        if not u then return end
        local X,Y=check(origin)
        if X and (x-X)^2+(y-Y)^2<=.10^2 and math.abs(X+7995.83+1158.34*v)<=.12
            and math.abs(Y-1722.92+1737.504*u)<=.12 and check(raw) then return origin,raw end
    end
    local origin,goal=current()
    if not origin then return end
    if waiting then
        local city=receipt.city
        if not rawequal(owner,receipt.pinOwner) or city.slot~=board.city.slot
            or (board.city.x-city.x)^2+(board.city.y-city.y)^2>.10^2 then return end
        local state=Enum and Enum.FlightPathState
        if not state or not num(state.Current) or not num(state.Reachable) then return end
        local fresh=taxiSnapshot(1415,state,nil,origin.map,origin.x,origin.y)
        if not fresh or not fresh.available or fresh.slots[board.id]~=city.slot
            or not sameTaxiPose(city.point,fresh.current,0,receipt.bodyX,receipt.bodyY)
            or not current() then return end
        receipt.waitAt=nil
        -- Rebuild by the normal native-board path. The probe is never
        -- itself a source of a landing, slot, itinerary or duration.
        if not capture(nil,receipt) then return end
        board=liveBoard
        if not board or board.id~=receipt.id or board.map~=1415 or board.build~="71542"
            or board.faction~="Alliance" or not current() then return end
    end
    local faction=Enum and Enum.FlightPathFaction
    if not faction or not num(faction.Alliance) or not num(faction.Horde) or not num(faction.Neutral)
        or faction.Alliance==faction.Horde or faction.Alliance==faction.Neutral or faction.Horde==faction.Neutral then return end
    local snapshot=currentTaxiSnapshot()
    if not snapshot or snapshot.alternate or snapshot.map~=1415 or snapshot.board~=2 then return end
    local initial=receipt.city
    if initial then
        local active=board.city
        if not active or not rawequal(owner,receipt.pinOwner) or active.slot~=initial.slot
            or snapshot.slots[board.id]~=initial.slot
            or (active.x-initial.x)^2+(active.y-initial.y)^2>.10^2
            or not sameTaxiPose(initial.point,active.point,0,receipt.bodyX,receipt.bodyY)
            or not sameTaxiPose(initial.point,snapshot.current,0,receipt.bodyX,receipt.bodyY) then return end
    end
    local choice=flightAdvice(origin,goal,true,snapshot)
    if not choice or choice.stage~="choose_flight" or choice.board.id~=board.id then return end
    local land=choice.land.id
    local expected=record(land)
    if not expected
        or not freshLandingMatches(1415,snapshot.nodes[2],choice.board)
        or not freshLandingMatches(1415,snapshot.nodes[land],choice.land)
        or (distance(origin,choice.board) or math.huge)>40 then return end
    local gx,gy=contains(goal)
    local lx,ly=contains(choice.land)
    if not gx or not lx or (gx-lx)^2+(gy-ly)^2>100^2 then return end
    local chain=liveFlightChain(board.id,land,snapshot)
    if not chain or table.concat(chain,">")~=expected then return end
    local directory,duplicates=discovered(1415,true,1024)
    local via,seen={},{}
    for i,id in ipairs(chain) do
        local node,row=directory[id],snapshot.nodes[id]
        if seen[id] or not node or not duplicates or duplicates[id] or not freshLandingMatches(1415,row,node)
            or field(row,"isMapLayerTransition")~=false or i>1 and not liveTaxiReachable(snapshot,id)
            or not taxiFlag(TaxiNodeName,node.name,snapshot.slots[id]) then return end
        seen[id]=true
        if i>1 and i<#chain then via[#via+1]=node.name end
    end
    local button=liveLandingButton(choice.land,snapshot)
    if not button or not taxiFlag(button.IsEnabled,true,button) then return end
    local again=liveFlightChain(board.id,land,snapshot)
    if not again or table.concat(again,">")~=expected or not rawequal(button,liveLandingButton(choice.land,snapshot))
        or not taxiFlag(button.IsEnabled,true,button) then return end
    local G,H=contains(goal)
    local L,M=contains(choice.land)
    if G~=gx or H~=gy or L~=lx or M~=ly or not current() or record(land)~=expected then return end
    -- A master-only opening may settle the countdown only while both
    -- projections still agree. Never change the ordinary landing cue.
    local master=receipt.master
    if initial or master and board.city and rawequal(owner,receipt.pinOwner)
        and board.city.slot==master.slot and snapshot.slots[board.id]==master.slot
        and safe(sameTaxiPose,master.point,board.city.point,receipt.world,receipt.bodyX,receipt.bodyY)
        and safe(sameTaxiPose,master.point,snapshot.current,receipt.world,receipt.bodyX,receipt.bodyY) then
        -- This receipt can refresh only the exact independently read slot.
        -- A subsequent negative cue, even on the same screen, revokes it.
        local proof=receipt.flight
        if not proof then
            local sample=stormwindSamples[land]
            local function valid()
                if not rawequal(manualBoardOpening,receipt) or receipt.generation~=openGeneration
                    or not transitEnabled() or not rawequal(receipt.character,AT.char)
                    or OpenMap~=nil or OpenMapAPI~=nil or MapWiseAPI~=nil or AT.char.townServicePin
                    or buildEpoch()~="71542" or not taxiFlag(GetBuildInfo,"1.60.1") then return end
                local list=stormwindBoardReaders()
                if not list then return end
                for k,v in pairs(receipt.swReaders) do if not rawequal(v,list[k]) then return end end
                local raw=AT.GetNativeUserWaypoint()
                local active,e=AT.GetSignedOverviewPinEpoch()
                return rawequal(active,owner) and e==epoch and checkedPoint(raw)
                    and raw.map==receipt.map and raw.x==receipt.x and raw.y==receipt.y
                    and taxiFlag(m.HasUserWaypoint,true) and record(land)==expected
                    and num(sample.seconds) and field(sample.row,"seconds")==sample.seconds
            end
            proof={map=board.map,from=board.id,to=land,slot=snapshot.slots[land],chain=expected,
                masterSlot=master and master.slot,masterName=master and master.point.name,
                sample=sample.row,valid=valid}
            receipt.flight=proof
            safe(AT.SettleLateFlightBoard,proof)
            if not current() or record(land)~=expected or not rawequal(button,liveLandingButton(choice.land,snapshot))
                or not taxiFlag(button.IsEnabled,true,button) then return end
        end
        if proof.to==land and proof.slot==snapshot.slots[land] and proof.chain==expected then
            proof.seen=safe(GetTime)
        end
    end
    local transfer=#via>0 and " via "..table.concat(via,", ") or ""
    if #transfer>120 then transfer=" ("..(#chain-1).." legs)" end
    return "Flight option: "..directory[land].name..transfer..". Walking route unavailable.",button
end

local function updateTaxiCue(retry)
    if manualBoardOpening and manualBoardOpening.flight then manualBoardOpening.flight.seen=nil end
    local prior=readyQuestFlight
    if prior then
        -- If this existing refresh loses the confirmed route, discard
        -- its receipt. Do not ask the native taxi map a second time.
        prior.seen=nil
    end
    taxiText:SetText("")
    taxiMark:Hide()
    if not transitEnabled() or not open or not liveBoard or safe(InCombatLockdown)==true then return syncManualTaxiCue() end
    local quest,kind=safe(AT.GetWalkingNavigationID or AT.GetQuestNavigationID)
    local ok,origin,goal=pcall(AT.GetTravelAdvicePoints,quest,kind)
    if not ok or not origin or not goal then
        syncManualTaxiCue()
        if ok and origin==nil and goal==nil and quest==-1 and kind=="waypoint" then
            local text,button=safe(stormwindBoardCue,retry)
            if text and button then
                taxiMark:ClearAllPoints()
                taxiMark:SetPoint("BOTTOM",button,"TOP",0,1)
                taxiText:SetText(text)
                taxiMark:Show()
            end
        end
        return
    end
    if kind~="waypoint" and kind~="guide" and safe(AT.GetFerryRouteAdvice,origin,goal,quest) then return syncManualTaxiCue() end
    local snapshot=currentTaxiSnapshot()
    local flight=flightAdvice(origin,goal,true,snapshot)
    if flight and flight.liveConflict then
        syncManualTaxiCue()
        if flight.liveConflict() then taxiText:SetText(flight.instruction) end
        return
    end
    if not flight or flight.stage~="choose_flight" then return syncManualTaxiCue() end
    local button,unavailable=liveLandingButton(flight.land,snapshot)
    if unavailable then return syncManualTaxiCue() end
    local title="NQT suggested landing: "..flight.land.name
    local chain=flight.liveChain or liveFlightChain(flight.board.id,flight.land.id,snapshot)
    if flight.liveTerminal and not flight.liveTerminal() then return syncManualTaxiCue() end
    if readyQuestFlight or (positiveID(quest) and readyQuestFlights[quest]) then
        noteReadyQuestFlight(snapshot,flight,chain,button,quest,kind,origin,goal)
    end
    syncManualTaxiCue(snapshot,flight,chain,button,quest,kind,goal)
    if chain and #chain>2 then title=title.." ("..(#chain-1).." legs; stay on)" end
    taxiText:SetText(title)
    if button then
        taxiMark:ClearAllPoints()
        taxiMark:SetPoint("BOTTOM",button,"TOP",0,1)
        taxiMark:Show()
    end
end

refreshTaxiCue=function()
    local map=TaxiFrame
    if not open or not map or safe(map.IsVisible,map)~=true then return end
    if not taxiCue then
        taxiCue=CreateFrame("Frame",nil,map)
        taxiCue:SetAllPoints(map)
        taxiCue:EnableMouse(false)
        taxiText=taxiCue:CreateFontString(nil,"OVERLAY","GameFontNormal")
        taxiText:SetPoint("BOTTOM",taxiCue,"BOTTOM",0,15)
        taxiText:SetWidth(420)
        taxiMark=taxiCue:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        taxiMark:SetText("v")
        local elapsed=0
        taxiCue:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed>=.5 then elapsed=0; safe(updateTaxiCue,true) end
        end)
        taxiCue:SetScript("OnHide",function()
            taxiText:SetText("")
            taxiMark:Hide()
        end)
    end
    taxiCue:Show()
    safe(updateTaxiCue)
end


-- On-demand diagnostic for testing station transitions. Use current player
-- data only, never the browsed map, a previous sample, or raw coordinates.
local function describeTravelProbe()
    local build=buildEpoch()
    if not build or not build:match("^%d+$") then build="unknown" end
    local world=safe(function() return select(8,GetInstanceInfo()) end)
    if not num(world) or world<0 or world%1~=0 then world="unknown" end
    local mapAPI=C_Map
    local map=safe(mapAPI and mapAPI.GetBestMapForUnit,"player")
    local x
    if positiveID(map) then
        x=coordinates(safe(mapAPI.GetPlayerMapPosition,map,"player"))
    else
        map="unknown"
    end
    return ("NQT travel | build %s | world %s | player map %s | coordinates %s"):format(
        build,tostring(world),tostring(map),x and "readable" or "unavailable")
end
if type(SlashCmdList)=="table" then
    SLASH_NQTTRAVELPROBE1="/nqttravelprobe"
    SlashCmdList.NQTTRAVELPROBE=function()
        print(describeTravelProbe())
    end
end


AT.InitFlightRoutes()

-- High-level, read-only multimodal journey planner.
-- A transport stop is not proof of walkable terrain. The walking provider
-- must independently verify all ground legs, including hypothetical landing
-- starts, with current layer/faction context. No Euclidean ground-cost
-- substitution. Existing advisory travel remains available if this fails.
;(function()
local MAX_NODES,MAX_WALK_PAIRS=120,512
local active,lastJob,skipKey,skipConnection,pendingAdmission=nil,0,nil,nil,nil
local nativeMaps={
    [2]=1453,[4]=1436,[5]=1433,[6]=1455,[7]=1437,[8]=1432,[10]=1421,[11]=1458,[12]=1431,[13]=1424,
    [14]=1424,[16]=1417,[17]=1417,[18]=1434,[19]=1434,[20]=1434,[21]=1418,[22]=1456,[23]=1454,
    [25]=1413,[26]=1439,[27]=1438,[28]=1440,[29]=1442,[30]=1441,[31]=1444,[32]=1445,[33]=1442,
    [37]=1443,[38]=1443,[39]=1446,[40]=1446,[41]=1444,[42]=1444,[43]=1425,[44]=1447,[45]=1419,
    [48]=1448,[49]=1450,[52]=1452,[53]=1452,[55]=1445,[56]=1435,[58]=1440,[61]=1440,[64]=1447,
    [65]=1448,[66]=1422,[67]=1423,[68]=1423,[69]=1450,[70]=1428,[71]=1428,[72]=1451,[73]=1451,
    [74]=1427,[75]=1427,[76]=1425,[77]=1413,[79]=1449,[80]=1413,[559]=2482,[3242]=2482,
    [3203]=2548,[3276]=2548,
}
-- Exact alternate parent charts for capital stations. A taxi observation must
-- have a unique typed map and reciprocal coordinates, not just a matching name.
local parentTaxiMap={[2]=1429,[6]=1426,[11]=1420,[22]=1412,[23]=1411}
-- Durations: client-path model from https://maxdps.com/forever/travel
-- (1.60.1.71542), not a stopwatch or current-server countdown. Topology for
-- 71619 was verified byte-identical in ForeverTaxiMeasured.lua. Stop
-- identities/directions cross-checked against current
-- https://www.wowhead.com/forever/guide/flight-points-zeppelins-and-ships
-- and existing independently recorded native TaxiPathNode anchors.
-- [out seconds, reverse seconds (false for circuit), maximum wait/cycle]
local shipTimes={
    {111,false,416},{65,false,416},{59,false,416},{93,101,314},
    {128,false,322},{110,false,321},{74,77,271},{81,85,286},
    {52,42,215},{54,81,255},{110,80,310},{91,75,285},
}
local function copyPoint(p)
    if not checkedPoint(p) then return end
    local v={map=p.map,x=p.x,y=p.y}
    if num(field(p,"z")) then v.z=p.z end
    if num(field(p,"layer")) then v.layer=p.layer end
    if num(field(p,"world")) then v.world=p.world end
    if positiveID(field(p,"id")) then v.id=p.id end
    local name=field(p,"name")
    if type(name)=="string" and #name<=180 and #name>0 and not name:find("[%c|]") then v.name=name end
    return v
end
local function positive(v) return num(v) and v>0 end
local function pointWorld(p)
    local w,x,y=fromMap(p.map,p)
    if num(w) and num(x) and num(y) and (x~=0 or y~=0) then return w,x,y end
end
local function roundPoint(map,world,x,y,name,z)
    if not C_Map or not positiveID(map) or not num(world) or not num(x) or not num(y) then return end
    local info=safe(C_Map.GetMapInfo,map)
    local typ=field(info,"mapType")
    local types=Enum and Enum.UIMapType
    if field(info,"mapID")~=map or (typ~=(types and types.Zone or 3) and not (types and types.City and typ==types.City)) then return end
    local id,pos=safe(C_Map.GetMapPosFromWorldPos,world,safe(CreateVector2D,x,y),map)
    local u,v=coordinates(pos)
    if id~=map or not u then return end
    local p={map=map,x=u,y=v,name=name,world=world,z=z}
    local w,a,b=pointWorld(p)
    if w~=world or not a or (x-a)^2+(y-b)^2>2^2 then return end
    return p
end
local function confirmedStop(dock)
    if dock.wx then
        local p=roundPoint(dock.map,dock.world,dock.wx,dock.wy,dock.name,dock.z)
        if p and math.abs(p.x-dock.x)<=.015 and math.abs(p.y-dock.y)<=.015 then return p end
    elseif checkedPoint(dock) then
        local w,x,y=pointWorld(dock)
        local p=w and (dock.world==nil or dock.world==w) and roundPoint(dock.map,w,x,y,dock.name,dock.z)
        if p and math.abs(p.x-dock.x)<=.00001 and math.abs(p.y-dock.y)<=.00001 then return p end
    end
end
local function samePoint(a,b)
    return checkedPoint(a) and checkedPoint(b) and a.map==b.map and a.x==b.x and a.y==b.y
        and field(a,"z")==field(b,"z")
end
-- Nearby public transport may sit across an ordinary native zone chart
-- boundary. Both local endpoint charts must independently round-trip
-- into the same respective world, with a strict local physical bound.
-- This is not a continent-wide alternate transport search.
local ADJACENT_DOCK_YARDS=1600
local function boundedDockEndpoint(p,anchor)
    if not checkedPoint(p) or not checkedPoint(anchor) then return false end
    local maps=C_Map
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local info,other=safe(maps and maps.GetMapInfo,p.map),safe(maps and maps.GetMapInfo,anchor.map)
    if field(info,"mapID")~=p.map or field(other,"mapID")~=anchor.map
        or field(info,"mapType")~=zone or field(other,"mapType")~=zone then return false end
    local w,x,y=pointWorld(p)
    local W,X,Y=pointWorld(anchor)
    if w==nil or W~=w or (X-x)^2+(Y-y)^2>ADJACENT_DOCK_YARDS^2 then return false end
    local q=roundPoint(p.map,w,x,y,p.name,p.z)
    return q and math.abs(q.x-p.x)<=.00001 and math.abs(q.y-p.y)<=.00001 or false
end
local function actualAdjacentOrigin(p)
    if not checkedPoint(p) or not C_Map or safe(C_Map.GetBestMapForUnit,"player")~=p.map then return false end
    local u,v=coordinates(safe(C_Map.GetPlayerMapPosition,p.map,"player"))
    local w,x,y=pointWorld(p)
    local X,Y,Z,W=safe(UnitPosition,"player")
    return num(u) and num(v) and math.abs(u-p.x)<=.00001 and math.abs(v-p.y)<=.00001
        and num(W) and W==w and num(X) and num(Y) and (X-x)^2+(Y-y)^2<=1 or false
end
local function gap(a,b)
    if not checkedPoint(a) or not checkedPoint(b) then return end
    local w,x,y=pointWorld(a)
    local v,X,Y=pointWorld(b)
    if w==nil or v~=w then return end
    local z,Z=field(a,"z"),field(b,"z")
    local dz=num(z) and num(Z) and z-Z or 0
    return math.sqrt((x-X)^2+(y-Y)^2+dz^2)
end
local function schedule(fn)
    if C_Timer and type(C_Timer.After)=="function" then C_Timer.After(0,fn)
    else fn() end
end
local function sameActor(s)
    local guid=safe(UnitGUID,"player")
    return s and active==s and not s.cancelled and AT.char==s.character and AT.db==s.settings and C_Map==s.maps
        and buildEpoch()==s.build and transitEnabled() and safe(UnitFactionGroup,"player")==s.side
        and ordinary(guid) and type(s.guid)=="string" and s.guid~="" and guid==s.guid
end
local function exactZephrasOwner(id,source,side,goal)
    if not positiveID(id) or not ordinary(source) or type(source)~="string" then return false end
    local trip=skycutterTrips[id]
    local _,_,race=safe(UnitRace,"player")
    local q,kind=safe(AT.GetWalkingNavigationID)
    local held,ready,turnIn=safe(C_QuestLog and C_QuestLog.IsOnQuest,id),
        safe(AT.IsQuestReadyForTurnIn,id),safe(AT.IsQuestTurnInNavigation,id)
    if not trip or trip.side~=side or not num(race) or race~=trip.race or not positiveID(q) or q~=id
        or not ordinary(kind) or kind~=source or not ordinary(held) or held~=true
        or not ordinary(ready) or ready~=true or not ordinary(turnIn) or turnIn~=true then return false end
    local Q,m,x,y=safe(AT.GetFocusedQuestRoutePoint)
    return positiveID(Q) and Q==id and positiveID(m) and m==trip.goal.map and m==goal.map
        and num(x) and num(y) and x==goal.x and y==goal.y
end
local function sameOwner(s)
    return (not AT.IsTerrainWorkAllowed or AT.IsTerrainWorkAllowed()==true) and sameActor(s) and (not s.request.isCurrent or safe(s.request.isCurrent)==true)
        and (not s.zephrasQuest or exactZephrasOwner(s.zephrasQuest,s.zephrasSource,s.side,s.request.goal))
        and (not s.fixedTransferSourceCurrent or safe(s.fixedTransferSourceCurrent)==true)
        and active==s and not s.cancelled
end
local function completePopup(s)
    if not s or not s.popup then return end
    local p=s.popup
    local terminal={}
    for k,v in pairs(p) do terminal[k]=v end
    terminal.stage,terminal.distanceYards,terminal.etaSeconds="complete",nil,nil
    safe(AT.UpdateTransitPopup,terminal)
    s.popup,s.popupStamp=nil,nil
end
local function clearPopup(s)
    if s then s.suspendedVisual,s.displayInkOnly,s.displayInkConfirmed=nil,nil,nil end
    if s and (s.popup or s.popupPublished) then
        s.popup=nil;s.popupStamp=nil;s.popupPublished=nil;s.unprovedPopup=nil
        safe(AT.UpdateTransitPopup,nil,s.jobID)
    end
end
local function stop(s,reason,notify)
    if not s or s.cancelled then return end
    -- A cooperative callback may discover a transient missing native
    -- target before the coordinator sees it. Retire only this private
    -- undelivered owner so the next exact observation can retry.
    local retiredPending=active==s and reason=="stale" and not s.delivered
    s.cancelled=true
    if type(s.cancelWalk)=="function" then safe(s.cancelWalk) end
    s.cancelWalk=nil
    clearPopup(s)
    if active==s then active=nil end
    if notify and not s.delivered and type(s.callback)=="function" then
        s.delivered=true;safe(s.callback,nil,reason)
    elseif retiredPending then
        safe(s.request.onPendingRetired,s.routeKey,s.jobID,reason)
    end
end
local function addNode(g,key,p,boarding)
    if g.byKey[key] then return g.byKey[key] end
    if #g.nodes>=MAX_NODES then g.incomplete=true;return end
    local w,x,y=pointWorld(p)
    if not w then return end
    local n={key=key,point=copyPoint(p),world=w,wx=x,wy=y,boarding=boarding==true,edges={}}
    g.nodes[#g.nodes+1]=n;g.byKey[key]=n
    return n
end
local function addEdge(g,from,to,kind,seconds,maxSeconds,edgeKey)
    if not from or not to or from==to or not positive(seconds) or not positive(maxSeconds)
        or g.edgeKeys[edgeKey] then return end
    g.edgeKeys[edgeKey]=true
    from.boarding=true
    from.edges[#from.edges+1]={kind=kind,from=from,to=to,seconds=seconds,maxSeconds=maxSeconds,edgeKey=edgeKey}
end
local function currentKnownTaxiMap(id,native)
    local map=nativeMaps[id]
    if not map then return end
    local w,x,y=pointWorld(native)
    if w==nil then return end
    local p=roundPoint(map,w,x,y,native.name)
    if not p and parentTaxiMap[id] then p=roundPoint(parentTaxiMap[id],w,x,y,native.name) end
    if p then p.id=id end
    return p
end
local function taxiGraph(s,g,yieldStep)
    local times=AT.ForeverTaxiLegEstimates and AT.ForeverTaxiLegEstimates[s.build]
    if type(times)~="table" then return end
    local native,contradictory,known={}, {}, {}
    local maps,seen={1414,1415,s.request.origin.map,s.request.goal.map},{[1414]=true,[1415]=true}
    -- Include observed native-board scopes where available. Do not invent
    -- discoveries from the static topology or retain an undiscovered node.
    local observed=evidence(false)
    if type(observed)=="table" then
        for _,board in pairs(observed) do
            local map=field(board,"map")
            if positiveID(map) and not seen[map] and #maps<12 then maps[#maps+1]=map;seen[map]=true end
        end
    end
    local scanned={}
    for _,m in ipairs(maps) do
        if not scanned[m] then
            scanned[m]=true
            local directory,duplicate=discovered(m,true,1024)
            for id in pairs(duplicate or {}) do contradictory[id]=true;yieldStep() end
            for id,n in pairs(directory) do
                if not duplicate[id] and nativeMaps[id] then
                    local old=native[id]
                    if old then
                        local d=gap(old,n)
                        if not d or d>2 or old.name~=n.name then contradictory[id]=true end
                    else native[id]=n end
                elseif duplicate[id] then contradictory[id]=true end
                yieldStep()
            end
        end
    end
    for id,n in pairs(native) do
        if not contradictory[id] then
            local p=currentKnownTaxiMap(id,n)
            if p then known[id]=addNode(g,"taxi:"..id,p,true) end
        end
        yieldStep()
    end
    local snap=currentTaxiSnapshot()
    for id,from in pairs(known) do
        local list=times[id]
        if type(list)=="table" then
            for landID,seconds in pairs(list) do
                local to=known[landID]
                -- Exact current directory faction/discovery is required on
                -- both ends. A live board's negative reachability wins.
                if to and (not snap or snap.board~=id or liveTaxiReachable(snap,landID)) and positive(seconds)
                    and seconds<=7200 then
                    -- Frequent Flier increases speed (not subtracting 20%
                    -- of the time). The route uses the exact known native
                    -- perk while fixed boarding/wait allowances stay fixed.
                    local factor=s.taxiFactor or 1
                    local flyingSeconds=seconds*factor
                    addEdge(g,from,to,"flight",flyingSeconds+10,flyingSeconds*1.20+25,"flight:"..id..":"..landID)
                end
                yieldStep()
            end
        end
    end
end
-- Explicit signed dry approach endpoints from the earlier audited stage
-- tables (NQTDBWalking.lua, 71139/71346), independently revalidated against
-- the 71619 static graph. These are NOT the moving ship stop anchors.
local signedApproachCells={
    [gromgolToUndercity]={-1558,26},
    [undercityToGromgol]={259,28},
    [orgrimmarToUndercity]={164,-586},
    [undercityToOrgrimmar]={260,37},
    [gromgolToOrgrimmar]={-1566,24},
}
local function signedWalkStand(dock)
    local ij=signedApproachCells[dock]
    if not ij then return end
    local step=(1600/3)/67
    return roundPoint(dock.map,dock.world,(ij[1]+.5)*step,(ij[2]+.5)*step,
        dock.name.." dry approach")
end
local function recordApproach(g,key,a,b,kind,from,to)
    if (kind~="boat" and kind~="zeppelin") or not from or not to then return end
    g.approaches[#g.approaches+1]={edgeKey=key,kind=kind,board=copyPoint(from),land=copyPoint(to),
        walkStand=signedWalkStand(a),arrivalStand=signedWalkStand(b)}
end
local function publicGraph(s,g,yieldStep)
    local function route(key,a,b,side,kind,ride,returnRide,cycle)
        if side and side~=s.side then return end
        local from,to=confirmedStop(a),confirmedStop(b)
        if not from or not to then return end
        local A,B=addNode(g,key..":a",from,true),addNode(g,key..":b",to,returnRide~=false)
        -- A time estimate, not an exact live departure. Bias toward walking
        -- if the full possible waiting time could erase its advantage.
        local function add(X,Y,seconds,dir)
            if positive(seconds) then
                addEdge(g,X,Y,kind,seconds+cycle*.5,seconds*1.25+cycle+20,key..":"..dir)
                if dir=="ab" then recordApproach(g,key..":"..dir,a,b,kind,from,to)
                else recordApproach(g,key..":"..dir,b,a,kind,to,from) end
            end
        end
        add(A,B,ride,"ab");add(B,A,returnRide,"ba")
    end
    -- Canonical circuit hubs must be shared so continuing over the
    -- Menethil -> Southshore -> Auberdine direction is possible.
    if s.side=="Alliance" then
        local hubs={}
        for i,p in ipairs(southshoreCircuit) do
            p=confirmedStop(p)
            if p then hubs[i]=addNode(g,"boat:circuit:"..i,p,true) end
        end
        for i=1,3 do
            local j=i%3+1
            local ride,cycle=shipTimes[i][1],shipTimes[i][3]
            addEdge(g,hubs[i],hubs[j],"boat",ride+cycle*.5,ride*1.25+cycle+20,"boat:circuit:"..i..":"..j)
            if hubs[i] and hubs[j] then recordApproach(g,"boat:circuit:"..i..":"..j,southshoreCircuit[i],southshoreCircuit[j],
                "boat",hubs[i].point,hubs[j].point) end
        end
        -- Staying aboard avoids charging another full wait at the middle
        -- stop. Dwell is retained; no reverse direct link is invented.
        for i=1,3 do
            local j=i%3+1
            local k=j%3+1
            local ride=shipTimes[i][1]+60+shipTimes[j][1]
            local cycle=shipTimes[i][3]
            addEdge(g,hubs[i],hubs[k],"boat",ride+cycle*.5,ride*1.25+cycle+20,"boat:circuit:"..i..":"..k..":stay")
            if hubs[i] and hubs[k] then recordApproach(g,"boat:circuit:"..i..":"..k..":stay",southshoreCircuit[i],southshoreCircuit[k],
                "boat",hubs[i].point,hubs[k].point) end
        end
    end
    for i=4,#knownShipPairs do
        local pair,t=knownShipPairs[i],shipTimes[i]
        if t then
            if pair[4]=="skycutter" then
                -- Preserve existing race + current quest unlock proof; do not
                -- infer a return or admission just from the route directory.
                local _,_,r=safe(UnitRace,"player")
                local q=pair[6]==95 and 94946 or 95349
                local allowed=r==pair[6] and s.side==pair[3] and (safe(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted,q)==true
                    or safe(C_QuestLog and C_QuestLog.IsOnQuest,q)==true and safe(AT.IsQuestReadyForTurnIn,q)==true)
                if allowed then route("skycutter:"..i,pair[1],pair[2],pair[3],"skycutter",t[1],false,t[3]) end
            else route((pair[4]=="zeppelin" and "zeppelin:" or "boat:")..i,pair[1],pair[2],pair[3],
                pair[4]=="zeppelin" and "zeppelin" or "boat",t[1],t[2],t[3]) end
        end
        yieldStep()
    end
    route("boat:feralas",moonDock,coastDock,"Alliance","boat",30,106,283)
    route("boat:steamwheedle",{map=steam.map,x=steam.x,y=steam.y,name=steam.name,world=1},
        {map=powder.map,x=powder.x,y=powder.y,name=powder.name,world=0},nil,"boat",52,53,225)
    -- Exact current Forever guide entrance points. The ground solver
    -- remains responsible for admitting the typed city/zone floor.
    route("tram:deeprun",{map=1426,x=.636,y=.293,name="Ironforge tram entrance",world=0},
        {map=1453,x=.696,y=.303,name="Stormwind tram entrance",world=0},"Alliance","tram",59,59,143)
    -- Freewind has two exact same-chart dry floor vicinities below.
    -- The prior generic timed edge could recommend an unobserved car
    -- crossing and leave the user without a valid lift popup.
end
local function buildGraph(s,ready)
    local g={nodes={},byKey={},edgeKeys={},approaches={}}
    local co
    local count,started=0,nil
    local function yieldStep()
        count=count+1
        local t=safe(debugprofilestop)
        if count>=12 or num(t) and num(started) and t-started>=1.0 then
            count=0;coroutine.yield()
        end
    end
    co=coroutine.create(function()
        g.start=addNode(g,"start",s.request.origin,false)
        g.goal=addNode(g,"goal",s.request.goal,false)
        if g.start and g.goal and not s.groundOnly then taxiGraph(s,g,yieldStep);publicGraph(s,g,yieldStep) end
    end)
    local function step()
        if not sameOwner(s) then stop(s,"stale",false);return end
        started=safe(debugprofilestop)
        local ok=coroutine.resume(co)
        if not ok then stop(s,"graph_error",true);return end
        if coroutine.status(co)=="dead" then ready(g) else schedule(step) end
    end
    step()
end
local function publicLeg(e)
    local leg={kind=e.kind,from=copyPoint(e.from.point),to=copyPoint(e.to.point),
        seconds=e.seconds,maxSeconds=e.maxSeconds,edgeKey=e.edgeKey,distanceYards=e.yards}
    -- Freewind's sourced XYZ values are stationary dry landings, not
    -- independently measured moving-car coordinates.
    if e.kind=="lift" then leg.walkStand=copyPoint(leg.from);leg.arrivalStand=copyPoint(leg.to) end
    if e.kind=="boat" or e.kind=="zeppelin" then
        leg.vehicleAnchor=copyPoint(leg.from);leg.arrivalVehicleAnchor=copyPoint(leg.to)
    end
    return leg
end
local function publish(s,position,remainingWalkYards)
    if not sameOwner(s) then stop(s,"stale",false);return end
    s.suspendedVisual,s.displayInkOnly,s.displayInkConfirmed=nil,nil,nil
    local leg=s.result and s.result.legs[s.legIndex]
    if not leg then clearPopup(s);return end
    local later=leg
    if leg.kind=="walk" then later=s.result.legs[s.legIndex+1] end
    local k=later and later.kind
    if not s.result.recommended and not s.result.approachOnly then clearPopup(s);return end
    if not later or (k~="flight" and k~="boat" and k~="zeppelin" and k~="skycutter"
        and not ((k=="lift" or k=="portal") and s.result.fixedTransferVicinity==true)) then completePopup(s);return end
    local stage=leg.kind=="walk" and "approach" or s.phase or "boarding"
    local d=gap(position or s.request.origin,later.from)
    -- No false precision: the moving route owner can supply the exact
    -- validated remaining walking distance. Otherwise display only
    -- spatial separation; do not keep the original full-leg ETA.
    local eta
    if leg.kind=="walk" then
        local remaining=num(remainingWalkYards) and remainingWalkYards>=0 and remainingWalkYards<=1000000 and remainingWalkYards
            or samePoint(position,leg.from) and leg.distanceYards
        if num(remaining) then d,eta=remaining,remaining/s.speed end
    end
    if stage=="aboard" then d,eta=nil,nil end
    local payload={routeKey=s.routeKey,jobID=s.jobID,legKey=later.edgeKey,kind=k,stage=stage,
        board=copyPoint(later.from),land=copyPoint(later.to),legIndex=s.legIndex,
        distanceYards=d,etaSeconds=eta,faction=s.side}
    if s.result.approachOnly then
        payload.approachOnly=true
        payload.connectionOnly=s.result.connectionOnly==true
        payload.walkStand=copyPoint(later.walkStand)
        payload.vehicleAnchor=copyPoint(later.vehicleAnchor)
        payload.arrivalStand=copyPoint(later.arrivalStand)
        payload.arrivalVehicleAnchor=copyPoint(later.arrivalVehicleAnchor)
        -- Only the known approach-walk metric is legitimate. No modeled
        -- boarding or disembarkation path, waiting time or whole-trip ETA.
        if stage~="approach" or not eta then payload.distanceYards,payload.etaSeconds=nil,nil end
        if s.result.departureOnly then payload.etaSeconds=nil end
    end
    local stamp=stage..":"..later.edgeKey..":"..tostring(d and math.floor(d/5) or -1)..":"..tostring(eta and math.floor(eta) or -1)
    s.popup=payload;s.unprovedPopup=nil
    if s.popupStamp~=stamp then
        s.popupStamp=stamp
        safe(AT.HidePinnedFerryCard)
        safe(AT.HideOpenMapCrossingNotice)
        safe(AT.UpdateTransitPopup,payload);s.popupPublished=true
    end
end
-- Bounded fallback: a static cell near a sourced berth does not prove
-- boarding access. Only offer a separately labeled walk to a dry stand
-- if the current provider can certify both local ground portions.
local APPROACH_RADIUS,APPROACH_CANDIDATES=150,8
local function candidateStands(s,anchor,explicit,done,reference)
    if explicit then done({explicit});return end
    local provider=AT.RequestTransportApproachCandidates
    if type(provider)~="function" then done({});return end
    local world=pointWorld(anchor)
    local replied=false
    local function current()return sameOwner(s) end
    local function reply(rows,backup)
        if replied then return end
        replied=true;s.cancelWalk=nil
        if not current() then stop(s,"stale",false);return end
        local result,ranks={},{}
        local function admit(list)
            if not ordinary(list) or type(list)~="table" then return end
            for i=1,APPROACH_CANDIDATES do
                local p=field(list,i)
                if checkedPoint(p) and p.map==anchor.map and num(field(p,"z"))
                    and field(p,"approachOnly")==true then
                    local w,x,y=pointWorld(p)
                    local d=gap(p,anchor)
                    local q=w==world and d and d<=APPROACH_RADIUS and roundPoint(p.map,w,x,y,
                        anchor.name.." dry approach",p.z)
                    if q and math.abs(q.x-p.x)<=.00001 and math.abs(q.y-p.y)<=.00001 then
                        if num(field(p,"layer")) then q.layer=p.layer end
                        local duplicate=false
                        for _,old in ipairs(result) do
                            if samePoint(old,q) and old.layer==q.layer then duplicate=true;break end
                        end
                        if not duplicate then
                            local at=#result+1
                            while at>1 and ranks[at-1]>d do
                                ranks[at],result[at]=ranks[at-1],result[at-1];at=at-1
                            end
                            ranks[at],result[at]=d,q
                        end
                    end
                end
            end
        end
        admit(rows);admit(backup)
        schedule(function()
            if current() then done(result) else stop(s,"stale",false) end
        end)
    end
    local ok,cancel=pcall(provider,copyPoint(anchor),APPROACH_RADIUS,reply,current,copyPoint(reference),true)
    if not ok then reply({})
    elseif not replied then
        if type(cancel)=="function" then s.cancelWalk=cancel else reply({}) end
    end
end
-- The exact ready outbound race quest establishes a single required
-- skycutter crossing. Only the departure walk is certified here. The
-- opposite berth remains a vehicle anchor, not an arrival walking node.
local function planZephrasDeparture(s)
    local trip=skycutterTrips[s.zephrasQuest]
    local board,land=confirmedStop(trip.board),confirmedStop(trip.land)
    if not board or not land then stop(s,"incomplete_ground_evidence",true);return end
    local function current()return sameOwner(s) end
    candidateStands(s,board,nil,function(stands)
        if #stands==0 then stop(s,"incomplete_ground_evidence",true);return end
        local replied=false
        local function reply(rows)
            if replied then return end
            replied=true;s.cancelWalk=nil
            if not current() then stop(s,"stale",false);return end
            local stand,yards
            for i,p in ipairs(stands) do
                local cost=field(rows,i)
                -- The provider orders certified dry cells by distance
                -- to the real berth. Prefer the nearest positively
                -- reachable stand, not the cheapest walk (which could
                -- select the player's current cell far from boarding).
                if num(cost) and cost>=0 and cost<=1000000 then stand,yards=p,cost;break end
            end
            if not stand then stop(s,"incomplete_ground_evidence",true);return end
            local legs={{kind="walk",from=copyPoint(s.request.origin),to=copyPoint(stand),
                distanceYards=yards,seconds=yards/s.speed,maxSeconds=yards/s.speed},
                {kind="skycutter",from=copyPoint(stand),to=copyPoint(land),edgeKey="skycutter:quest:"..s.zephrasQuest,
                walkStand=copyPoint(stand),vehicleAnchor=copyPoint(board),arrivalVehicleAnchor=copyPoint(land),approachOnly=true}}
            s.result={routeKey=s.routeKey,jobID=s.jobID,legs=legs,recommended=false,hasTransit=true,
                approachOnly=true,departureOnly=true,comparisonComplete=false,boardingGapUnmapped=true,
                arrivalGapUnmapped=true,groundSeconds=false}
            s.legIndex=1;s.phase="boarding";s.delivered=true
            publish(s,s.request.origin);safe(s.callback,s.result)
        end
        local ok,cancel=pcall(s.walkCost,copyPoint(s.request.origin),stands,reply,current)
        if not ok then reply({}) elseif not replied then
            if type(cancel)=="function" then s.cancelWalk=cancel else reply({}) end
        end
    end,s.request.origin)
end
local function currentDirectedFlight(s,g,edge)
    local from,to=edge.from.point,edge.to.point
    local native,seen={},{}
    local faction=Enum and Enum.FlightPathFaction
    local side
    if faction then if s.side=="Alliance" then side=faction.Alliance else side=faction.Horde end end
    if not faction or not num(side) or not num(faction.Neutral) or C_TaxiMap~=s.taxiAPI
        or not C_TaxiMap or C_TaxiMap.GetTaxiNodesForMap~=s.taxiDirectory then return false end
    local charts={g.start.world==0 and 1415 or 1414,from.map,to.map}
    for _,map in ipairs(charts) do
        if not seen[map] then
            seen[map]=true
            local directory=safe(s.taxiDirectory,map)
            if ordinary(directory) and type(directory)=="table" and #directory<=1024 then
                local seenIDs={}
                for _,row in ipairs(directory) do
                    local id=field(row,"nodeID")
                    if id==from.id or id==to.id then
                        local p=id==from.id and from or to
                        local who=field(row,"faction")
                        if seenIDs[id] or field(row,"isUndiscovered")~=false
                            or who==nil or (who~=side and who~=faction.Neutral) then return false end
                        seenIDs[id]=true
                        local nativePoint=location(map,row)
                        local checked=nativePoint and currentKnownTaxiMap(id,nativePoint)
                        local d=checked and gap(p,checked)
                        if not d or d>1 or checked.name~=p.name then return false end
                        native[id]=true
                    end
                end
            end
        end
    end
    local board=currentTaxiSnapshot()
    local times=AT.ForeverTaxiLegEstimates and AT.ForeverTaxiLegEstimates[s.build]
    local duration=times and times[from.id] and times[from.id][to.id]
    local factor,rank=safe(AT.GetForeverTaxiSpeedFactor)
    if not (num(factor) and num(rank) and (factor==1 and rank==0 or factor==1/1.2 and rank==1)) then factor=1 end
    return native[from.id] and native[to.id] and positive(duration)
        and (not board or board.board~=from.id or liveTaxiReachable(board,to.id))
        and math.abs(duration*factor+10-edge.seconds)<.0001
        and math.abs(duration*factor*1.20+25-edge.maxSeconds)<.0001 or false
end

local function fallbackApproach(s,g,reason,ground)
    if s.groundOnly or not g.start or not g.goal then stop(s,reason,true);return end
    local sameWorld=g.start.world==g.goal.world
    -- A same-continent ferry can bridge a genuinely disconnected pair
    -- (island vs mainland). Only an exhaustive false direct walking
    -- result is eligible, never an unknown provider/budget or merely
    -- inconvenient path. Do not claim an optimal travel time.
    if sameWorld and ground~=false then stop(s,reason,true);return end
    local exactOptions,nearbyOptions={},{}
    local hasAdjacent=false
    for _,a in ipairs(g.approaches) do
        if pointWorld(a.board)==g.start.world and pointWorld(a.land)==g.goal.world then
            local exact=a.board.map==s.request.origin.map and a.land.map==s.request.goal.map
            if exact then exactOptions[#exactOptions+1]=a end
            -- Cross-continent only for adjacent-chart expansion. The
            -- existing same-world exhaustive disconnection and direction
            -- comparisons remain unchanged.
            if not sameWorld and s.request.adjacentTransfer
                and boundedDockEndpoint(s.request.origin,a.board)
                and boundedDockEndpoint(s.request.goal,a.land) then
                nearbyOptions[#nearbyOptions+1]=a
                if not exact then hasAdjacent=true end
            end
        end
    end
    local options,fallbackOptions=exactOptions,nil
    -- A single identified local direction can be independently tested
    -- even if an old exact-chart route is much farther from either
    -- berth. Never choose between multiple nearby directions, and never
    -- claim this partial route is the optimal full journey.
    if hasAdjacent and #nearbyOptions==1 then
        options=nearbyOptions
        if #exactOptions==1 and exactOptions[1]~=nearbyOptions[1] then fallbackOptions=exactOptions end
    end
    if #options==0 or not sameWorld and #options~=1 or sameWorld and #options>4 then stop(s,reason,true);return end
    local function current() return sameOwner(s) end
    local begin=safe(GetTime)
    local function timedOut()
        local now=safe(GetTime)
        return sameWorld and num(begin) and num(now) and now>=begin and now-begin>=8
    end
    local function costs(from,targets,done,provider)
        if #targets==0 then done({});return end
        if timedOut() then done({});return end
        local replied=false
        local function reply(rows)
            if replied then return end
            replied=true;s.cancelWalk=nil
            if not current() then stop(s,"stale",false);return end
            schedule(function()
                if current() then done(rows or {}) else stop(s,"stale",false) end
            end)
        end
        local ok,cancel=pcall(provider or s.walkCost,copyPoint(from),targets,reply,current)
        if not ok then reply({})
        elseif not replied then
            if type(cancel)=="function" then s.cancelWalk=cancel else reply({}) end
        end
    end
    local function evaluate(a,done)
        local function boardAttempt(explicit)
            if timedOut() then done(nil,nil);return end
            candidateStands(s,a.board,explicit,function(boards)
                if #boards==0 then done(nil,nil);return end
                costs(s.request.origin,boards,function(rows)
                    local stand,yards,rank,unknown
                    local W,X,Y=pointWorld(a.board)
                    for i,p in ipairs(boards) do
                        local cost=field(rows,i)
                        if num(cost) and cost>=0 and cost<=1000000 then
                            local w,x,y=pointWorld(p)
                            if w==W and num(x) and num(y) and num(X) and num(Y) then
                                local d=(x-X)^2+(y-Y)^2
                                -- Prefer proximity to the actual vehicle
                                -- berth among proven reachable dry stands.
                                if not rank or d<rank or d==rank and cost<yards then stand,yards,rank=p,cost,d end
                            else unknown=true end
                        elseif cost~=false then unknown=true end
                    end
                    if not stand then
                        -- Keep a signed surveyed stand first. Only its
                        -- positively disconnected ground proof permits a
                        -- bounded alternative source scan; a transient
                        -- unreadable/budget result proves neither.
                        if explicit and not unknown then boardAttempt(nil)
                        elseif unknown then done(nil,nil) else done(nil,true) end
                        return
                    end
                    local function landAttempt(explicitLand)
                        if timedOut() then done(nil,nil);return end
                        candidateStands(s,a.land,explicitLand,function(lands)
                            if #lands==0 then done(nil,nil);return end
                            if not explicitLand and type(s.arrivalCost)=="function" then
                                -- A default exact reciprocal terrain
                                -- provider can prove all forward local
                                -- arrival routes in one reverse search.
                                -- Unknown results neither exclude a
                                -- direction nor fabricate arrival.
                                costs(s.request.goal,lands,function(rows)
                                    local unknown
                                    for i,land in ipairs(lands) do
                                        local onward=field(rows,i)
                                        if num(onward) and onward>=0 and onward<=1000000 then
                                            done({a=a,stand=stand,yards=yards,land=land},false);return
                                        elseif onward~=false then unknown=true end
                                    end
                                    if unknown then done(nil,nil) else done(nil,true) end
                                end,s.arrivalCost)
                                return
                            end
                            local index,unproven=0,false
                            local function nextLanding()
                                index=index+1
                                local land=lands[index]
                                if not land then
                                    if explicitLand and not unproven then landAttempt(nil)
                                    elseif unproven then done(nil,nil) else done(nil,true) end
                                    return
                                end
                                if timedOut() then done(nil,nil);return end
                                costs(land,{s.request.goal},function(landRows)
                                    local onward=field(landRows,1)
                                    if not num(onward) or onward<0 or onward>1000000 then
                                        if onward~=false then unproven=true end
                                        nextLanding();return
                                    end
                                    done({a=a,stand=stand,yards=yards,land=land},false)
                                end)
                            end
                            nextLanding()
                        end,s.request.goal)
                    end
                    landAttempt(a.arrivalStand)
                end)
            end,s.request.origin)
        end
        boardAttempt(a.walkStand)
    end
    -- Once a specific public crossing and both dry approaches are
    -- positively established, a known directed *single taxi flight* can
    -- replace the long walk to that very same departure stand. Compare
    -- only this local approach, including conservative booking/wait time,
    -- not an invented complete vessel journey or global optimum.
    local function connectionFlight(chosen,done)
        local resolve=AT.GetTransitTaxiDryStand
        local function exactBody()
            local _,_,z=safe(UnitPosition,"player")
            return actualAdjacentOrigin(s.request.origin) and num(s.request.origin.z)
                and s.request.origin.z~=0 and num(z) and z~=0 and math.abs(z-s.request.origin.z)<=1
        end
        if sameWorld or skipConnection and skipConnection.routeKey==s.routeKey
            or not s.request.adjacentTransfer or not exactBody()
            or type(resolve)~="function" or chosen.yards<=0 then done();return end
        local direct=chosen.yards/s.speed
        local candidates={}
        for _,from in ipairs(g.nodes) do
            if from.world==g.start.world and positiveID(from.point.id) then
                local d1=gap(s.request.origin,from.point)
                if d1 and d1<=500 then
                    for _,edge in ipairs(from.edges) do
                        local to=edge.to
                        if edge.kind=="flight" and to.world==from.world and positiveID(to.point.id) then
                            local d2=gap(to.point,chosen.stand)
                            if d2 and d2<=500 then
                                local lower=(d1+d2)/s.speed+edge.maxSeconds
                                if lower<direct then candidates[#candidates+1]={edge=edge,lower=lower} end
                            end
                        end
                    end
                end
            end
        end
        table.sort(candidates,function(a,b) return a.lower==b.lower and a.edge.edgeKey<b.edge.edgeKey or a.lower<b.lower end)
        local i,best=0,nil
        local function nextFlight()
            if not current() then stop(s,"stale",false);return end
            i=i+1
            local c=i<=3 and candidates[i]
            if not c or best and c.lower>=best.upper then
                local board=best and safe(resolve,best.edge.from.point)
                local land=best and safe(resolve,best.edge.to.point)
                if best and exactBody() and currentDirectedFlight(s,g,best.edge)
                    and samePoint(board,best.board) and board.layer==best.board.layer
                    and samePoint(land,best.land) and land.layer==best.land.layer then done(best) else done() end
                return
            end
            local edge=c.edge
            if not currentDirectedFlight(s,g,edge) then nextFlight();return end
            local board,land=safe(resolve,edge.from.point),safe(resolve,edge.to.point)
            if not checkedPoint(board) or not checkedPoint(land) or not num(board.z) or not num(land.z)
                or not num(board.layer) or not num(land.layer) then nextFlight();return end
            costs(s.request.origin,{board},function(rows)
                local a=field(rows,1)
                if not num(a) or a<0 or a>1000000 or a/s.speed+edge.maxSeconds>=direct then nextFlight();return end
                costs(land,{chosen.stand},function(rows)
                    local b=field(rows,1)
                    if num(b) and b>=0 and b<=1000000 then
                        local upper=(a+b)/s.speed+edge.maxSeconds
                        if upper<direct and (not best or upper<best.upper) then
                            best={edge=edge,board=board,land=land,walk=a,upper=upper}
                        end
                    end
                    nextFlight()
                end)
            end)
        end
        nextFlight()
    end
    local index,chosen,ambiguous=0,nil,false
    local function nextOption()
        index=index+1
        local option=options[index]
        if not option then
            if not chosen or ambiguous then
                if fallbackOptions then
                    options,fallbackOptions=fallbackOptions,nil
                    index,chosen,ambiguous=0,nil,false
                    nextOption();return
                end
                stop(s,reason,true);return
            end
            local a,stand,yards,land=chosen.a,chosen.stand,chosen.yards,chosen.land
            connectionFlight(chosen,function(connection)
                if not current() then stop(s,"stale",false);return end
                local legs,connectionOnly
                if connection then
                    local edge=connection.edge
                    legs={{kind="walk",from=copyPoint(s.request.origin),to=copyPoint(connection.board),
                        seconds=connection.walk/s.speed,maxSeconds=connection.walk/s.speed,distanceYards=connection.walk},
                        {kind="flight",from=copyPoint(connection.board),to=copyPoint(edge.to.point),edgeKey=edge.edgeKey,
                        walkStand=copyPoint(connection.board),vehicleAnchor=copyPoint(edge.from.point),
                        arrivalStand=copyPoint(connection.land),arrivalVehicleAnchor=copyPoint(edge.to.point)}}
                    connectionOnly=true
                else
                    legs={{kind="walk",from=copyPoint(s.request.origin),to=copyPoint(stand),
                        seconds=yards/s.speed,maxSeconds=yards/s.speed,distanceYards=yards},
                        {kind=a.kind,from=copyPoint(stand),to=copyPoint(a.land),edgeKey=a.edgeKey,
                        walkStand=copyPoint(stand),vehicleAnchor=copyPoint(a.board),
                        arrivalStand=copyPoint(land),arrivalVehicleAnchor=copyPoint(a.land),approachOnly=true}}
                end
                s.result={routeKey=s.routeKey,jobID=s.jobID,legs=legs,recommended=false,
                    hasTransit=true,approachOnly=true,comparisonComplete=false,boardingGapUnmapped=true,
                    arrivalGapUnmapped=true,groundSeconds=false,sameWorldDisconnected=sameWorld,
                    connectionOnly=connectionOnly,
                    connectionSavingsSeconds=connection and yards/s.speed-connection.upper or nil}
                s.legIndex=1;s.phase="boarding";s.delivered=true
                publish(s,s.request.origin);safe(s.callback,s.result)
            end)
            return
        end
        evaluate(option,function(value,disproved)
            if value then
                if chosen then ambiguous=true else chosen=value end
            elseif disproved~=true then ambiguous=true end
            -- Must positively rule out every competing direction, not
            -- use a nearer dock, a symmetric name or incomplete search.
            nextOption()
        end)
    end
    nextOption()
end

-- An exact direct terrain search may exhaust its budget even though
-- a single known player flight has both short local walking portions.
-- Compare that verified local *model* against a mathematical lower
-- bound between the actual dry source graph nodes, not an invented
-- straight walking route. The public result remains a first-flight
-- approach only; after observed dismount its owner replans from the
-- real body and unchanged native destination.
local function sameWorldFlightBound(s,g,done)
    local resolve=AT.GetTransitTaxiDryStand
    if s.groundOnly or not s.nativeGround or not s.request.adjacentTransfer
        or skipConnection and skipConnection.routeKey==s.routeKey
        or g.start.world~=g.goal.world or (g.start.world~=0 and g.start.world~=1)
        or type(resolve)~="function" or AT.RequestTransitGroundCosts~=s.walkCost then done();return end
    local origin,goalPoint=s.request.origin,s.request.goal
    local function exactOrigin()
        local w,x,y,z=taxiGroundPose()
        local _,speed=safe(GetUnitSpeed,"player")
        return num(w) and w==g.start.world and num(z) and z~=0 and num(origin.z) and origin.z~=0
            and math.abs(z-origin.z)<=1 and num(speed) and math.abs(speed-s.speed)<.01
            and actualAdjacentOrigin(origin) and AT.GetTransitTaxiDryStand==resolve
            and AT.RequestTransitGroundCosts==s.walkCost
    end
    local function dry(p)
        local q=safe(resolve,p)
        if checkedPoint(q) and num(q.z) and num(q.layer) then return q end
    end
    local function sameDry(a,b)
        return samePoint(a,b) and a.layer==b.layer
    end
    if not exactOrigin() then done();return end
    local originStand,goalStand=dry(origin),dry(goalPoint)
    if not originStand or not goalStand then done();return end
    -- The default visible-body source snap uses the same single dry
    -- cell (horizontal <=6yd, height <=3yd); the resolver's reciprocal
    -- projection can differ by at most 1yd. Require <=5yd to leave
    -- that margin. Separately the static goal has one represented row.
    local w,x,y,z=taxiGroundPose()
    local W,X,Y=pointWorld(originStand)
    local V,U,J=pointWorld(goalStand)
    if not num(w) or not num(x) or not num(y) or not num(z) or w~=W or W~=V
        or not num(X) or not num(Y) or not num(U) or not num(J)
        or (X-x)^2+(Y-y)^2>5^2 or math.abs(originStand.z-z)>3 then done();return end
    -- Two possible <=1yd reciprocal errors cannot inflate the bound.
    -- Horizontal only: no unknown altitude, terrain or connector is
    -- assigned distance. Every source path between these cells is at
    -- least this long for the same observed constant walking speed.
    local lower=math.max(0,math.sqrt((X-U)^2+(Y-J)^2)-2)/s.speed
    if lower<=0 then done();return end
    local candidates={}
    for _,from in ipairs(g.nodes) do
        if from.world==W and positiveID(from.point.id) then
            local a=gap(origin,from.point)
            if a and a<=500 then
                for _,edge in ipairs(from.edges) do
                    if edge.kind=="flight" and edge.to.world==W and positiveID(edge.to.point.id)
                        and positive(edge.maxSeconds) and edge.maxSeconds<lower then
                        local b=gap(edge.to.point,goalPoint)
                        if b and b<=500 then
                            candidates[#candidates+1]={edge=edge,rank=a+b+edge.maxSeconds*s.speed}
                        end
                    end
                end
            end
        end
    end
    table.sort(candidates,function(a,b)return a.rank==b.rank and a.edge.edgeKey<b.edge.edgeKey or a.rank<b.rank end)
    if #candidates==0 then done();return end
    local started=safe(GetTime)
    if not num(started) then done();return end
    local i=0
    local function within()
        local now=safe(GetTime)
        return num(now) and now>=started and now-started<3
    end
    local function current()return sameOwner(s) end
    local function costs(from,target,reply)
        local replied=false
        local function finish(rows)
            if replied then return end
            replied=true;s.cancelWalk=nil
            if not current() then stop(s,"stale",false);return end
            schedule(function()
                if current() then reply(field(rows,1)) else stop(s,"stale",false) end
            end)
        end
        local ok,cancel=pcall(s.walkCost,copyPoint(from),{copyPoint(target)},finish,current)
        if not ok then finish(nil)
        elseif not replied then
            if type(cancel)=="function" then s.cancelWalk=cancel else finish(nil) end
        end
    end
    local function nextFlight()
        if not current() then stop(s,"stale",false);return end
        if not within() or not exactOrigin() then done();return end
        i=i+1
        local c=i<=3 and candidates[i]
        if not c then done();return end
        local edge=c.edge
        if not currentDirectedFlight(s,g,edge) then nextFlight();return end
        local board,land=dry(edge.from.point),dry(edge.to.point)
        if not board or not land then nextFlight();return end
        costs(origin,board,function(a)
            if not within() or not exactOrigin() then done();return end
            if not num(a) or a<0 or a>1000000 or a/s.speed+edge.maxSeconds>=lower then nextFlight();return end
            costs(land,goalPoint,function(b)
                if not within() or not exactOrigin() then done();return end
                if not num(b) or b<0 or b>1000000 then nextFlight();return end
                local upper=(a+b)/s.speed+edge.maxSeconds
                -- The local graph walks and conservative flight estimate
                -- are positive receipts. No whole-route time is published.
                if upper>=lower or not currentDirectedFlight(s,g,edge)
                    or not sameDry(originStand,dry(origin)) or not sameDry(goalStand,dry(goalPoint))
                    or not sameDry(board,dry(edge.from.point)) or not sameDry(land,dry(edge.to.point)) then
                    nextFlight();return
                end
                s.result={routeKey=s.routeKey,jobID=s.jobID,
                    legs={{kind="walk",from=copyPoint(origin),to=copyPoint(board),seconds=a/s.speed,
                        maxSeconds=a/s.speed,distanceYards=a},
                        {kind="flight",from=copyPoint(board),to=copyPoint(edge.to.point),edgeKey=edge.edgeKey,
                        walkStand=copyPoint(board),vehicleAnchor=copyPoint(edge.from.point),
                        arrivalStand=copyPoint(land),arrivalVehicleAnchor=copyPoint(edge.to.point)}},
                    recommended=false,hasTransit=true,approachOnly=true,connectionOnly=true,
                    comparisonComplete=false,boardingGapUnmapped=true,arrivalGapUnmapped=true}
                s.legIndex=1;s.phase="boarding";s.delivered=true
                publish(s,s.request.origin);safe(s.callback,s.result)
            end)
        end)
    end
    nextFlight()
end

-- Fixed dry vicinities of independently sourced public lifts/portals.
-- Keep moving-platform and actual trigger geometry out of the path;
-- unknown final access/ride/teleport segments have no route or ETA.
local transferPointFields={"map","wx","wy","z","layer","name","i","j","component",
    "triggerID","triggerWX","triggerWY","triggerZ","triggerRadius"}
local function transferPointReceipt(p)
    if not ordinary(p) or type(p)~="table" then return end
    local r={source=p}
    for _,k in ipairs(transferPointFields) do r[k]=field(p,k) end
    return r
end
local function captureTransferSource(kind,key,side)
    local data=AT[key]
    local entries=field(data,"pairs")
    local receipt={}
    if ordinary(entries) and type(entries)=="table" and #entries<=4 then
        for i=1,#entries do
            local row=field(entries,i)
            receipt[i]={source=row,id=field(row,"id"),name=field(row,"name"),sameChart=field(row,"sameChart"),
                lower=transferPointReceipt(field(row,"lower")),upper=transferPointReceipt(field(row,"upper"))}
        end
    end
    return {kind=kind,key=key,side=side,data=data,entries=entries,receipt=receipt}
end
local publicTransferSources={
    captureTransferSource("lift","NQTPublicLiftApproaches","Horde"),
    captureTransferSource("portal","NQTPublicPortalApproaches","Alliance"),
}
local function publicTransferSourceCurrent(src)
    local data,entries,receipt=src.data,src.entries,src.receipt
    if not ordinary(data) or type(data)~="table" or AT[src.key]~=data or field(data,"pairs")~=entries
        or field(data,"build")~=71619 or field(data,"world")~=1 or field(data,"side")~=src.side
        or #receipt==0 or #entries~=#receipt then return false end
    for i,r in ipairs(receipt) do
        local row=field(entries,i)
        if row~=r.source or field(row,"id")~=r.id or field(row,"name")~=r.name or field(row,"sameChart")~=r.sameChart then return false end
        for _,k in ipairs({"lower","upper"}) do
            local a,b=field(row,k),r[k]
            if not b or a~=b.source then return false end
            for _,v in ipairs(transferPointFields) do if field(a,v)~=b[v] then return false end end
        end
    end
    return true
end
-- The coordinator may privately wait for a lost fixed-transfer input.
-- Readiness does not admit a route, position, floor, trigger or movement.
-- The next exact native-owned request must still verify both dry paths.
function AT.IsFixedTransitSourceReady(kind)
    if not transitEnabled() or buildEpoch()~="71619" or safe(GetBuildInfo)~="1.60.1"
        or not ordinary(AT.GetTransitTaxiDryStand) or type(AT.GetTransitTaxiDryStand)~="function"
        or not ordinary(AT.RequestTransitGroundCosts) or type(AT.RequestTransitGroundCosts)~="function"
        or not ordinary(AT.RequestTransitArrivalCosts) or type(AT.RequestTransitArrivalCosts)~="function" then return false end
    local side=safe(UnitFactionGroup,"player")
    if not ordinary(side) or side~="Horde" and side~="Alliance" then return false end
    for _,src in ipairs(publicTransferSources) do
        if src.kind==kind and src.side==side and publicTransferSourceCurrent(src) then return true end
    end
    return false
end
-- Cheap chart/source screen for the native manual-pin coordinator.
-- Only exact current public same-chart lift source data is eligible.
function AT.HasPublicSameChartLiftMap(map)
    if not positiveID(map) then return false end
    local side=safe(UnitFactionGroup,"player")
    if not ordinary(side) then return false end
    for _,src in ipairs(publicTransferSources) do
        if src.kind=="lift" and src.side==side and publicTransferSourceCurrent(src) then
            for _,row in ipairs(src.entries) do
                if field(row,"sameChart")==true and field(field(row,"lower"),"map")==map
                    and field(field(row,"upper"),"map")==map then return true end
            end
        end
    end
    return false
end
-- Admission for a *comparison* only. The ordinary publicTransferVicinity
-- planner still must independently solve both actual dry walk legs and
-- check exact current manual boarding and far-side observations.
function AT.HasVerifiedSameChartPublicLift(origin,goalPoint)
    if not checkedPoint(origin) or not checkedPoint(goalPoint) or origin.map~=goalPoint.map
        or not num(origin.z) or origin.z==0 or not AT.HasPublicSameChartLiftMap(origin.map)
        or not AT.IsFixedTransitSourceReady("lift") then return false end
    local side=safe(UnitFactionGroup,"player")
    local resolver,pose=AT.GetTransitTaxiDryStand,AT.IsFixedTransferDryPose
    if not ordinary(side) or type(resolver)~="function" or type(pose)~="function" or safe(pose,origin)~=true then return false end
    local function dry(p)
        local q=safe(resolver,p,true)
        if checkedPoint(q) and num(q.z) and num(q.layer) and positiveID(field(q,"component")) then return q end
    end
    local from,to=dry(origin),dry(goalPoint)
    if not from or not to or from.map~=origin.map or to.map~=goalPoint.map
        or from.component==to.component or math.abs(origin.z-from.z)>3 then return false end
    local function exactStand(raw)
        local m,x,y,z,layer=field(raw,"map"),field(raw,"wx"),field(raw,"wy"),field(raw,"z"),field(raw,"layer")
        local p=roundPoint(m,1,x,y,field(raw,"name"),z)
        local q=p and dry(p)
        if not (q and q.map==m and q.z==z and q.layer==layer and q.component==field(raw,"component")) then return end
        local W,X,Y=pointWorld(q)
        if W==1 and num(X) and num(Y) and (X-x)^2+(Y-y)^2<=1 then return q end
    end
    for _,src in ipairs(publicTransferSources) do
        if src.kind=="lift" and src.side==side and publicTransferSourceCurrent(src) then
            for _,row in ipairs(src.entries) do
                local low,high=field(row,"lower"),field(row,"upper")
                if field(row,"sameChart")==true and field(low,"map")==origin.map and field(high,"map")==goalPoint.map then
                    local a,b=field(low,"component"),field(high,"component")
                    if positiveID(a) and positiveID(b) and a~=b
                        and (from.component==a and to.component==b or from.component==b and to.component==a) then
                        local lower,upper=exactStand(low),exactStand(high)
                        if lower and upper then
                            return publicTransferSourceCurrent(src) and AT.GetTransitTaxiDryStand==resolver
                                and AT.IsFixedTransferDryPose==pose and safe(pose,origin)==true
                                and safe(UnitFactionGroup,"player")==side and AT.IsFixedTransitSourceReady("lift")
                        end
                    end
                end
            end
        end
    end
    return false
end
local function publicTransferVicinity(s,g,done)
    local src
    for _,source in ipairs(publicTransferSources) do
        if source.side==s.side and publicTransferSourceCurrent(source) then src=source;break end
    end
    if not src then done();return end
    local pairs,kind=src.entries,src.kind
    local resolve,reverse=AT.GetTransitTaxiDryStand,AT.RequestTransitArrivalCosts
    local origin,goalPoint=s.request.origin,s.request.goal
    local sameChart=origin.map==goalPoint.map
    if s.groundOnly or not s.nativeGround or not s.request.adjacentTransfer
        or g.start.world~=1 or g.goal.world~=1 or sameChart and kind~="lift"
        or type(resolve)~="function" or type(reverse)~="function" or reverse~=s.arrivalCost
        or s.walkCost~=AT.RequestTransitGroundCosts or not publicTransferSourceCurrent(src) then done();return end
    if sameChart then
        -- Ordinary disconnected same-zone targets outside a sourced lift
        -- chart do not need additional exact-component reads.
        local matching=false
        for i=1,#pairs do
            local row=field(pairs,i)
            if field(row,"sameChart")==true and field(field(row,"lower"),"map")==origin.map
                and field(field(row,"upper"),"map")==goalPoint.map then matching=true;break end
        end
        if not matching then done();return end
    end
    local factories={AT.GetNQTCaveConnectivityReaders,AT.GetNQTCaveConnectivityReader,AT.GetNQTCaveLayerConnectivityReader,
        AT.GetCaveWorldReaders,AT.ReadNQTCaveBaseNode,AT.IsSameChartLiftWalkingPose,AT.IsTransitApproachPositionChanged,AT.IsFixedTransferDryPose}
    local maps=C_Map
    local mapRead={maps and maps.GetBestMapForUnit,maps and maps.GetPlayerMapPosition,maps and maps.GetWorldPosFromMapPos,
        maps and maps.GetMapPosFromWorldPos,maps and maps.GetMapInfo,UnitPosition,CreateVector2D}
    local layers,bases=AT.NQTCaveWorlds,AT.NQTDB and AT.NQTDB.Current71542Worlds
    local layer,base=layers and layers[1],bases and bases[1]
    local tiles,index,baseTiles=layer and layer.tiles,layer and layer.index,base and base.tiles
    local function sameChartSourcesCurrent()
        return not sameChart or type(factories[1])=="function" and type(factories[2])=="function"
            and AT.GetNQTCaveConnectivityReaders==factories[1] and AT.GetNQTCaveConnectivityReader==factories[2]
            and AT.GetNQTCaveLayerConnectivityReader==factories[3] and AT.GetCaveWorldReaders==factories[4]
            and AT.ReadNQTCaveBaseNode==factories[5] and type(factories[6])=="function" and AT.IsSameChartLiftWalkingPose==factories[6]
            and type(factories[7])=="function" and AT.IsTransitApproachPositionChanged==factories[7]
            and type(factories[8])=="function" and AT.IsFixedTransferDryPose==factories[8]
            and C_Map==maps and maps.GetBestMapForUnit==mapRead[1] and maps.GetPlayerMapPosition==mapRead[2]
            and maps.GetWorldPosFromMapPos==mapRead[3] and maps.GetMapPosFromWorldPos==mapRead[4]
            and maps.GetMapInfo==mapRead[5] and UnitPosition==mapRead[6] and CreateVector2D==mapRead[7]
            and AT.NQTCaveWorlds==layers and layers and layers[1]==layer
            and AT.NQTDB and AT.NQTDB.Current71542Worlds==bases and bases and bases[1]==base
            and layer and layer.tiles==tiles and layer.index==index and base and base.tiles==baseTiles or false
    end
    if not sameChartSourcesCurrent() then done();return end
    local function dry(p,wantComponent)
        local q=safe(resolve,p,wantComponent==true)
        if checkedPoint(q) and num(q.z) and num(q.layer)
            and (not wantComponent or positiveID(field(q,"component"))) then return q end
    end
    local function sameDry(a,b) return samePoint(a,b) and a.layer==b.layer
        and (not sameChart or a.component==b.component) end
    local function fixed(raw,wantComponent)
        local m,x,y,z,layer,name=field(raw,"map"),field(raw,"wx"),field(raw,"wy"),
            field(raw,"z"),field(raw,"layer"),field(raw,"name")
        if not positiveID(m) or not num(x) or not num(y) or not num(z) or not num(layer)
            or layer<0 or layer>63 or layer%1~=0 or type(name)~="string"
            or #name<1 or #name>180 or name:find("[%c|]") then return end
        local p=roundPoint(m,1,x,y,name,z)
        local q=p and dry(p,wantComponent)
        if not q or q.map~=m or q.z~=z or q.layer~=layer
            or wantComponent and q.component~=field(raw,"component") then return end
        local w,X,Y=pointWorld(q)
        if w~=1 or (x-X)^2+(y-Y)^2>1 then return end
        if kind=="portal" then
            -- The sampled dry node is deliberately outside the exact
            -- native trigger radius. It is not a teleport endpoint or a
            -- fabricated access edge through an unmodeled threshold.
            local id,tx,ty,tz,r=field(raw,"triggerID"),field(raw,"triggerWX"),field(raw,"triggerWY"),
                field(raw,"triggerZ"),field(raw,"triggerRadius")
            if not positiveID(id) or not num(tx) or not num(ty) or not num(tz)
                or not num(r) or r<=0 or r>30 or math.abs(z-tz)>3 then return end
            local gap=(x-tx)^2+(y-ty)^2
            if gap<=(r+1)^2 or gap>30^2 then return end
        end
        return q
    end
    local actualOrigin,actualGoal=dry(origin,sameChart),dry(goalPoint,sameChart)
    if not actualOrigin or not actualGoal or not num(origin.z) or origin.z==0
        or math.abs(origin.z-actualOrigin.z)>3 then done();return end
    local function body()
        if safe(C_Map and C_Map.GetBestMapForUnit,"player")~=origin.map
            or safe(IsInInstance)~=false or safe(IsIndoors)~=false or safe(IsFalling)~=false or safe(IsSwimming)~=false
            or safe(IsFlying)~=false or safe(UnitOnTaxi,"player")~=false
            or safe(UnitInVehicle,"player")~=false or safe(UnitIsDeadOrGhost,"player")~=false then return end
        local x,y,z,w=safe(UnitPosition,"player")
        local u,v=coordinates(safe(C_Map.GetPlayerMapPosition,origin.map,"player"))
        if not num(x) or not num(y) or not num(z) or z==0 or w~=1 or not num(u) or not num(v) then return end
        local p={map=origin.map,x=u,y=v,z=z,world=1}
        if not checkedPoint(p) then return end
        local W,X,Y=pointWorld(p)
        if W~=1 or (X-x)^2+(Y-y)^2>1 then return end
        local n=dry(p,sameChart)
        local nw,nx,ny
        if n then nw,nx,ny=pointWorld(n) end
        if nw~=1 or (nx-x)^2+(ny-y)^2>6^2 or math.abs(z-n.z)>3 then return end
        return p,n
    end
    local function current()
        if not sameOwner(s) or not publicTransferSourceCurrent(src) or not sameChartSourcesCurrent()
            or AT.GetTransitTaxiDryStand~=resolve or AT.RequestTransitGroundCosts~=s.walkCost
            or AT.RequestTransitArrivalCosts~=reverse then return end
        local p,n=body()
        -- Ordinary sub-cell motion still has exactly the same source
        -- ground-cost endpoint. A new dry cell requires a new route.
        if p and sameDry(n,actualOrigin) then return p end
    end
    local function unavailable()
        if not sameOwner(s) then stop(s,"stale",false);return end
        local p,n=body()
        if p and not sameDry(n,actualOrigin) and type(s.request.onReplan)=="function" then
            local replan=s.request.onReplan
            local reason=kind.."_origin_changed"
            stop(s,reason,false);safe(replan,s.routeKey,s.jobID,reason)
        else done() end
    end
    if not current() then unavailable();return end
    local function pair(row)
        local id=field(row,"id")
        if type(id)~="string" or #id<1 or #id>100 or not id:match("^[a-z0-9%-]+$") then return end
        local rowSame=field(row,"sameChart")==true
        if rowSame~=sameChart or rowSame and kind~="lift" then return end
        local low,up=fixed(field(row,"lower"),rowSame),fixed(field(row,"upper"),rowSame)
        if not low or not up or (low.map==up.map)~=rowSame or kind=="lift" and up.z-low.z<15 then return end
        if kind=="portal" and field(field(row,"lower"),"triggerID")==field(field(row,"upper"),"triggerID") then return end
        local ab,ba=kind=="lift" and "up" or "lower-to-upper",kind=="lift" and "down" or "upper-to-lower"
        if rowSame then
            if low.map~=origin.map or low.map~=goalPoint.map or low.component==up.component then return end
            -- Native chart cannot select a direction here: both current
            -- unambiguous dry endpoints must match opposite exact source
            -- connectivity labels before either directional walk is tried.
            if actualOrigin.component==low.component and actualGoal.component==up.component then return low,up,kind..":"..id..":"..ab
            elseif actualOrigin.component==up.component and actualGoal.component==low.component then return up,low,kind..":"..id..":"..ba end
        elseif origin.map==low.map and goalPoint.map==up.map then return low,up,kind..":"..id..":"..ab
        elseif origin.map==up.map and goalPoint.map==low.map then return up,low,kind..":"..id..":"..ba end
    end
    local options,boards,seen={},{},{}
    for i=1,#pairs do
        local row=field(pairs,i)
        local a,b,key=pair(row)
        if a and b then
            if seen[key] then done();return end
            seen[key]=true
            local d1,d2=gap(actualOrigin,a),gap(actualGoal,b)
            if d1 and d2 and d1<=650 and d2<=650 then
                options[#options+1]={row=row,a=a,b=b,key=key};boards[#boards+1]=a
            end
        end
    end
    if #options==0 then done();return end
    local prepareRead=s.request.prepareFixedLiftDry
    local prepare=sameChart and kind=="lift" and s.nativeGround and type(prepareRead)=="function" and safe(prepareRead)==true
    local function costs(provider,from,targets,callback,preparePath,strictPath)
        local replied=false
        local function reply(rows,prepared)
            if replied then return end
            replied=true;s.cancelWalk=nil
            if not sameOwner(s) then stop(s,"stale",false);return end
            schedule(function()
                if current() then callback(rows or {},prepared) else unavailable() end
            end)
        end
        local ok,cancel
        local guard=function()return sameOwner(s)end
        if preparePath then ok,cancel=pcall(provider,copyPoint(from),targets,reply,guard,true,strictPath==true)
        else ok,cancel=pcall(provider,copyPoint(from),targets,reply,guard) end
        if not ok then reply({})
        elseif not replied then
            if type(cancel)=="function" then s.cancelWalk=cancel else reply({}) end
        end
    end
    costs(s.walkCost,origin,boards,function(rows,prepared)
        local proven,arrival={},{}
        for i,v in ipairs(options) do
            local cost=field(rows,i)
            if num(cost) and cost>=0 and cost<=2000 then
                v.yards=cost;if prepare then v.preparedIndex=i end;proven[#proven+1]=v;arrival[#arrival+1]=v.b
            end
        end
        if #proven==0 then done();return end
        -- The default reverse provider verifies the original forward
        -- arrival-to-goal edge policy. No reverse path is fabricated.
        costs(reverse,goalPoint,arrival,function(rows2)
            local chosen,best
            for i,v in ipairs(proven) do
                local cost=field(rows2,i)
                if num(cost) and cost>=0 and cost<=2000 then
                    local sum=v.yards+cost
                    if not best or sum<best or sum==best and v.key<chosen.key then chosen,best=v,sum end
                end
            end
            local live=current()
            if not live then unavailable();return end
            if not chosen or not sameDry(actualOrigin,dry(origin,sameChart))
                or not sameDry(actualGoal,dry(goalPoint,sameChart)) then done();return end
            local function finalize(yards,witness,provedLive)
            local live=provedLive or current()
            if not live then unavailable();return end
            local a,b,key=pair(chosen.row)
            -- Preserve the original numeric stand/direction selection.
            -- A privately prepared strict alternate can change only the
            -- exact source-certified walk length to that same stand.
            local present=false
            for i=1,#pairs do if field(pairs,i)==chosen.row then present=true;break end end
            if not present or key~=chosen.key or not sameDry(a,chosen.a) or not sameDry(b,chosen.b) then done();return end
            if type(witness)=="function" then s.fixedDryPrepared=witness end
            s.fixedTransferSourceCurrent=function()
                return publicTransferSourceCurrent(src) and sameChartSourcesCurrent() and AT.GetTransitTaxiDryStand==resolve
                    and AT.RequestTransitGroundCosts==s.walkCost and AT.RequestTransitArrivalCosts==reverse
            end
            s.result={routeKey=s.routeKey,jobID=s.jobID,
                legs={{kind="walk",from=copyPoint(live),to=copyPoint(a),seconds=yards/s.speed,
                    maxSeconds=yards/s.speed,distanceYards=yards},
                    {kind=kind,from=copyPoint(a),to=copyPoint(b),edgeKey=key,
                        walkStand=copyPoint(a),arrivalStand=copyPoint(b),approachOnly=true}},
                recommended=false,hasTransit=true,approachOnly=true,fixedTransferVicinity=true,
                sameChartLift=sameChart and kind=="lift",liftVicinity=kind=="lift",portalVicinity=kind=="portal",
                comparisonComplete=false,boardingGapUnmapped=true,arrivalGapUnmapped=true,
                groundSeconds=false,sameWorldDisconnected=true}
            s.legIndex=1;s.phase="boarding";s.delivered=true
            publish(s,live);safe(s.callback,s.result)
            end
            if not prepare then finalize(chosen.yards,nil,live);return end
            local canPrepare=safe(prepareRead)==true
            local witness=canPrepare and type(prepared)=="function" and safe(prepared,chosen.preparedIndex)
            if not current() then unavailable();return end
            if type(witness)=="function" then finalize(chosen.yards,witness);return end
            if not canPrepare then finalize(chosen.yards);return end
            -- The faster numeric chain may include an advisory edge.
            -- Verify one bounded strict alternate to the SAME selected
            -- stand before promotion, instead of running a second visible
            -- route job after retirement. If it cannot be proven, retain
            -- the original ordinary authority/invalidation lifecycle.
            costs(s.walkCost,live,{chosen.a},function(strictRows,choose)
                local yards=field(strictRows,1)
                local path=num(yards) and yards>=0 and yards<=2000 and safe(prepareRead)==true
                    and type(choose)=="function" and safe(choose,1)
                if not current() then unavailable();return end
                if type(path)=="function" then finalize(yards,path) else finalize(chosen.yards) end
            end,true,true)
        end)
    end,prepare)
end

local function finish(s,g,best,parents,unknown,ground)
    if not sameOwner(s) then stop(s,"stale",false);return end
    local goal=g.goal
    if not goal or not best[goal] then fallbackApproach(s,g,unknown and "incomplete_ground_evidence" or "unreachable",ground);return end
    local reversed,n,max,expected,travel={},goal,0,0,false
    while n~=g.start do
        local e=parents[n]
        if not e then stop(s,"incomplete_path",true);return end
        reversed[#reversed+1]=publicLeg(e);max=max+e.maxSeconds
        if e.kind~="walk" then travel=true end
        n=e.from
        if #reversed>MAX_NODES then stop(s,"path_cycle",true);return end
    end
    local legs={}
    for i=#reversed,1,-1 do legs[#legs+1]=reversed[i];expected=expected+reversed[i].seconds end
    local recommended=travel and (ground==false or num(ground) and max<ground)
    -- If transit is not demonstrably faster even under the conservative
    -- wait allowance, retain the complete verified direct walking path.
    if travel and not recommended then
        if num(ground) then
            legs={{kind="walk",from=copyPoint(g.start.point),to=copyPoint(g.goal.point),
                seconds=ground,maxSeconds=ground,distanceYards=ground*s.speed}}
            expected,max,travel=ground,ground,false
        else stop(s,"unknown_direct_ground_comparison",true);return end
    end
    s.result={routeKey=s.routeKey,jobID=s.jobID,legs=legs,totalSeconds=expected,
        upperEstimateSeconds=max,groundSeconds=ground,comparisonComplete=not unknown and not g.incomplete,
        recommended=recommended==true,hasTransit=travel}
    s.legIndex=1;s.phase="boarding";s.delivered=true
    publish(s,s.request.origin)
    safe(s.callback,s.result)
end
local function solve(s,g)
    if not(g.start and g.goal) then stop(s,"projection_unavailable",true);return end
    local best,parents,closed={[g.start]=0},{},{}
    local unknown,ground,pairsUsed=false,nil,0
    local conservative=false
    -- Keep only directed already-queried costs for this one job. The
    -- fallback must not replay an expensive terrain solve or infer a
    -- reverse path; nil (unknown) is distinct from proven disconnected.
    local groundCache={}
    local maps=C_Map
    local mapForward,mapInverse,mapInfo=maps and maps.GetWorldPosFromMapPos,maps and maps.GetMapPosFromWorldPos,maps and maps.GetMapInfo
    local vector,body,chart,pose=CreateVector2D,UnitPosition,maps and maps.GetBestMapForUnit,maps and maps.GetPlayerMapPosition
    local groundProvider,reader,worlds=AT.RequestTransitGroundCosts,AT.GetCaveWorldReaders,AT.NQTCaveWorlds
    local taxiAPI,taxiDirectory=C_TaxiMap,C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap
    local function sameSources()
        return sameOwner(s) and C_Map==maps and maps.GetWorldPosFromMapPos==mapForward
            and maps.GetMapPosFromWorldPos==mapInverse and maps.GetMapInfo==mapInfo
            and CreateVector2D==vector and UnitPosition==body and maps.GetBestMapForUnit==chart and maps.GetPlayerMapPosition==pose
            and AT.RequestTransitGroundCosts==groundProvider and AT.GetCaveWorldReaders==reader and AT.NQTCaveWorlds==worlds
            and C_TaxiMap==taxiAPI and (not taxiAPI or taxiAPI.GetTaxiNodesForMap==taxiDirectory)
    end
    local function sameProjection(node)
        local w,x,y=pointWorld(node.point)
        return num(w) and w==node.world and num(x) and num(y) and (x-node.wx)^2+(y-node.wy)^2<=.01^2
    end
    local function cachedCurrent(from,node,prior)
        return prior and sameSources() and sameProjection(from) and sameProjection(node)
    end
    local function relax(e)
        local v=best[e.from]+(conservative and e.maxSeconds or e.seconds)
        local old=best[e.to]
        if not closed[e.to] and (not old or v<old) then best[e.to],parents[e.to]=v,e end
    end
    local function walk(from,to,yards)
        if num(yards) and yards>=0 and yards<=1000000 then
            local seconds=yards/s.speed
            relax({kind="walk",from=from,to=to,seconds=seconds,maxSeconds=seconds,yards=yards})
            if from==g.start and to==g.goal then ground=seconds end
        elseif from==g.start and to==g.goal and yards==false then ground=false
        elseif yards~=false then unknown=true end
    end
    local nextNode
    local function costs(from,targets,after)
        if #targets==0 then schedule(after);return end
        local cache=groundCache[from]
        if not cache then cache={};groundCache[from]=cache end
        local pts,missing={},{}
        for _,node in ipairs(targets) do
            local prior=cache[node]
            if prior then
                if conservative and not cachedCurrent(from,node,prior) then stop(s,"stale",false);return end
                walk(from,node,prior.value)
            else pts[#pts+1]=copyPoint(node.point);missing[#missing+1]=node end
        end
        if #missing==0 then schedule(after);return end
        local replied=false
        local function current() return conservative and sameSources() or not conservative and sameOwner(s) end
        local function done(rows)
            if replied then return end
            replied=true;s.cancelWalk=nil
            if not current() then stop(s,"stale",false);return end
            for i,node in ipairs(missing) do
                -- Array values and holes have different meanings.
                local value=field(rows,i)
                if value==nil then unknown=true end
                cache[node]={value=value}
                walk(from,node,value)
            end
            schedule(after)
        end
        pairsUsed=pairsUsed+#missing
        local ok,cancel=pcall(s.walkCost,copyPoint(from.point),pts,done,current)
        if not ok then done(nil)
        elseif not replied then
            if type(cancel)=="function" then s.cancelWalk=cancel else done(nil) end
        end
    end
    -- Keep the fastest expected itinerary whenever its full upper bound
    -- beats the proven direct walk. Otherwise, try the best upper-bound
    -- itinerary before abandoning all transport. An expected-time-only
    -- winner can have a larger waiting allowance than another route.
    local function retryConservative()
        if conservative or not num(ground) or not best[g.goal] then return false end
        local n,upper,travel,steps=g.goal,0,false,0
        while n~=g.start do
            local e=parents[n]
            if not e or steps>=MAX_NODES then return false end
            upper=upper+e.maxSeconds;travel=travel or e.kind~="walk";n=e.from;steps=steps+1
        end
        if not travel or upper<ground then return false end
        -- The direct walking proof and all reused ground results belong
        -- exclusively to their original native source and projections.
        local prior=groundCache[g.start] and groundCache[g.start][g.goal]
        if not cachedCurrent(g.start,g.goal,prior) then stop(s,"stale",false);return true end
        conservative=true
        best,parents,closed={[g.start]=0,[g.goal]=ground},{},{}
        parents[g.goal]={kind="walk",from=g.start,to=g.goal,seconds=ground,maxSeconds=ground,yards=ground*s.speed}
        schedule(nextNode)
        return true
    end
    local function deliverResult(incomplete)
        if conservative then
            -- Re-prove every selected node before the result may leave
            -- this job, including taxi-only intermediates that never
            -- needed a cached walking edge during the second pass.
            local n,steps=g.goal,0
            if not sameSources() or not sameProjection(n) then stop(s,"stale",false);return end
            while n~=g.start do
                local e=parents[n]
                if not e or steps>=MAX_NODES or not sameProjection(e.from) then stop(s,"stale",false);return end
                n=e.from;steps=steps+1
            end
        end
        finish(s,g,best,parents,incomplete or unknown,ground)
    end
    nextNode=function()
        if not sameOwner(s) or conservative and not sameSources() then stop(s,"stale",false);return end
        local now=safe(GetTime)
        if num(now) and num(s.startedAt) and now>=s.startedAt and now-s.startedAt>=10 then
            g.incomplete=true
            deliverResult(true);return
        end
        local n
        for _,node in ipairs(g.nodes) do
            if best[node]~=nil and not closed[node] and (not n or best[node]<best[n]
                or best[node]==best[n] and node.key<n.key) then n=node end
        end
        if not n or n==g.goal then
            if retryConservative() then return end
            deliverResult(false);return
        end
        closed[n]=true
        for _,edge in ipairs(n.edges) do relax(edge) end
        if s.groundOnly then schedule(nextNode);return end
        local targets,uncached={},0
        local cache=groundCache[n]
        for _,node in ipairs(g.nodes) do
            if node~=n and node~=g.start and not closed[node] and (node==g.goal or node.boarding)
                and n.world==node.world and not (n==g.start and node==g.goal) then
                local d=gap(n.point,node.point)
                if d and (not best[node] or best[n]+d/s.speed<best[node])
                    and (not best[g.goal] or best[n]+d/s.speed<best[g.goal]) then
                    if cache and cache[node] then targets[#targets+1]=node
                    elseif pairsUsed+uncached<MAX_WALK_PAIRS then
                        targets[#targets+1]=node;uncached=uncached+1
                    else unknown=true;g.incomplete=true end
                end
            end
        end
        costs(n,targets,nextNode)
    end
    -- Direct comparison first. Different independently projected worlds
    -- have no ground-only link, even if their UiMap chart positions overlap.
    if g.start.world~=g.goal.world then ground=false;nextNode()
    else
        costs(g.start,{g.goal},function()
            if ground==nil then sameWorldFlightBound(s,g,nextNode)
            elseif ground==false then publicTransferVicinity(s,g,nextNode)
            else nextNode() end
        end)
    end
end
-- While the native admission is between synchronous API reads, reserve
-- only its exact monotonic job. A nested newer journey or explicit
-- cancellation can retire this token before the old graph is published.
local function admitting(a)
    return pendingAdmission==a and lastJob==a.jobID and active==nil
end
local function rejectAdmission(a)
    if pendingAdmission==a then pendingAdmission=nil end
    return nil,"stale"
end
function AT.RequestTransitJourney(request,callback)
    if AT.IsTerrainWorkAllowed and safe(AT.IsTerrainWorkAllowed)~=true then return nil,"loading" end
    local previousJob,previousActive=lastJob,active
    if type(request)~="table" or type(callback)~="function" or not transitEnabled()
        or buildEpoch()~="71619" or safe(GetBuildInfo)~="1.60.1"
        or not ordinary(request.routeKey) or type(request.routeKey)~="string" and not num(request.routeKey)
        or not positiveID(request.jobID) or request.jobID<=lastJob
        or not checkedPoint(request.origin) or not checkedPoint(request.goal) then return nil,"invalid_request" end
    local side=safe(UnitFactionGroup,"player")
    if side~="Horde" and side~="Alliance" then return nil,"faction_unavailable" end
    local guid=safe(UnitGUID,"player")
    if not ordinary(guid) or type(guid)~="string" or guid=="" then return nil,"character_unavailable" end
    if AT.EnsureTerrainLoaded and not (AT.IsTerrainLoaded and AT.IsTerrainLoaded()) then
        if request.isCurrent and safe(request.isCurrent)~=true then return nil,"stale" end
        local ready,why=AT.EnsureTerrainLoaded()
        if not ready then return nil,why or "ground_provider_missing" end
        if previousJob~=lastJob or previousActive~=active or request.jobID<=lastJob
            or request.isCurrent and safe(request.isCurrent)~=true then return nil,"stale" end
    end
    local walkCost=request.walkCost or AT.RequestTransitGroundCosts
    if type(walkCost)~="function" then return nil,"ground_provider_missing" end
    local speed=request.speedYardsPerSecond
    if not positive(speed) then
        local _,run=safe(GetUnitSpeed,"player")
        speed=positive(run) and run or nil
    end
    if not positive(speed) or speed>30 then return nil,"speed_unavailable" end
    if request.isCurrent and safe(request.isCurrent)~=true then return nil,"stale" end
    if previousJob~=lastJob or previousActive~=active or request.jobID<=lastJob then return nil,"stale" end
    local admission={routeKey=request.routeKey,jobID=request.jobID}
    pendingAdmission=admission;lastJob=admission.jobID
    if active then stop(active,"superseded",false) end
    if not admitting(admission) then return rejectAdmission(admission) end
    if skipKey~=request.routeKey then skipKey=nil end
    if skipConnection and (skipConnection.routeKey~=request.routeKey or skipConnection.character~=AT.char
        or skipConnection.settings~=AT.db or skipConnection.guid~=guid or skipConnection.side~=side
        or skipConnection.maps~=C_Map) then skipConnection=nil end
    -- Snapshot points, never allow caller table mutation to move an
    -- existing request's target without a new monotonic owner job.
    local r={origin=copyPoint(request.origin),goal=copyPoint(request.goal),isCurrent=request.isCurrent,
        onReplan=request.onReplan,onSkip=request.onSkip,onFocus=request.onFocus,
        onPendingRetired=request.onPendingRetired,
        prepareFixedLiftDry=type(request.prepareFixedLiftDry)=="function" and request.prepareFixedLiftDry or nil,
        adjacentTransfer=request.adjacentTransfer==true and type(request.isCurrent)=="function"
            and actualAdjacentOrigin(request.origin)}
    if not admitting(admission) then return rejectAdmission(admission) end
    local factor,rank=safe(AT.GetForeverTaxiSpeedFactor)
    if not admitting(admission) then return rejectAdmission(admission) end
    if not (num(factor) and num(rank) and (factor==1 and rank==0 or factor==1/1.2 and rank==1)) then factor=nil end
    local s={request=r,callback=callback,routeKey=request.routeKey,jobID=request.jobID,character=AT.char,settings=AT.db,
        maps=C_Map,taxiAPI=C_TaxiMap,taxiDirectory=C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap,
        build=buildEpoch(),side=side,guid=guid,speed=speed,taxiFactor=factor,walkCost=walkCost,
        nativeGround=request.walkCost==nil and request.speedYardsPerSecond==nil,
        startedAt=safe(GetTime),groundOnly=request.groundOnly==true or skipKey==request.routeKey}
    if not admitting(admission) or request.jobID~=admission.jobID or request.routeKey~=admission.routeKey then
        return rejectAdmission(admission)
    end
    -- Do not reverse a caller-supplied custom/directional ground model.
    -- The default source helper proves its own reverse-edge policy.
    if request.walkCost==nil and type(AT.RequestTransitArrivalCosts)=="function" then
        s.arrivalCost=AT.RequestTransitArrivalCosts
    end
    pendingAdmission=nil;active=s
    local q,kind=safe(AT.GetWalkingNavigationID)
    if active~=s or s.cancelled or lastJob~=s.jobID then return nil,"stale" end
    -- The ordinary graph does not know the moving skycutter platforms or
    -- the mainland turn-in floor. No general cross-world shortcut from
    -- world 2991 is allowed through the generic hypothetical planner.
    local world=pointWorld(r.origin)
    if active~=s or s.cancelled or lastJob~=s.jobID then return nil,"stale" end
    if world==2991 then
        local eligible=not s.groundOnly and r.origin.map==2521 and positiveID(q) and skycutterTrips[q]
            and exactZephrasOwner(q,kind,side,r.goal)
        if active~=s or s.cancelled or lastJob~=s.jobID then return nil,"stale" end
        if eligible then
            s.zephrasQuest,s.zephrasSource=q,kind
            planZephrasDeparture(s)
        else stop(s,"incomplete_ground_evidence",true) end
    else buildGraph(s,function(g) solve(s,g) end) end
    if lastJob~=s.jobID then return nil,"stale" end
    return function() if active==s then stop(s,"cancelled",false) end end
end
-- A read-only leg observation may reject the current fixed-lift owner
-- before the coordinator can run its ordinary journey update. Withdraw
-- only this exact old UI receipt; preserve the private planner/leg state.
function AT.SuspendUnprovedSameChartLiftPopup(routeKey,jobID)
    local s=active
    local r=s and s.result
    local p=s and s.popup
    if not (s and s.routeKey==routeKey and s.jobID==jobID and r and r.fixedTransferVicinity==true
        and r.sameChartLift==true and r.liftVicinity==true and r.approachOnly==true
        and s.legIndex==1 and not s.armed and p and p.kind=="lift" and p.stage=="approach"
        and p.routeKey==routeKey and p.jobID==jobID and not s.suspendedVisual and not s.displayInkOnly) then return false end
    if s.unprovedPopup==p then return false end
    if sameOwner(s) or active~=s or s.cancelled or s.result~=r or s.popup~=p
        or s.legIndex~=1 or s.armed or s.suspendedVisual or s.displayInkOnly
        or s.unprovedPopup==p then return false end
    local hide=AT.SuspendTransitPopup
    if not ordinary(hide) or type(hide)~="function" then return false end
    s.unprovedPopup=p
    local hidden=safe(hide,routeKey,jobID,p.legKey)
    -- A later ordinary current publish can restore this exact payload.
    -- A nested newer owner or publication wins instead of the old stamp.
    if active==s and s.result==r and s.popup==p then s.popupStamp=nil end
    return ordinary(hidden) and hidden==true or false
end
function AT.GetActiveTransitPopup()
    local s=active
    if s and not s.suspendedVisual and not s.displayInkOnly and sameOwner(s) then return s.popup end
end
function AT.IsTransitPopupOwned()
    local s=active
    -- Private pause still suppresses legacy ferry/flight advisories.
    -- It supplies no active popup, position, or actionable control.
    return s and (s.suspendedVisual==true or s.displayInkOnly==true) and sameActor(s) or AT.GetActiveTransitPopup()~=nil
end
-- Display-only receipt for an already committed unarmed current
-- same-chart fixed-lift walk. This grants no route, motion, boarding or
-- arrival authority. An ordinary observation gap may withdraw its old
-- estimates without destroying the exact owned dry walking job.
function AT.CaptureFixedLiftApproachInk(routeKey,jobID,stand,pin)
    local s=active
    local r=s and s.result
    local legs=r and r.legs
    local walk=legs and legs[1]
    local lift=legs and legs[2]
    if not (s and s.routeKey==routeKey and s.jobID==jobID and r and r.fixedTransferVicinity==true
        and r.liftVicinity==true and r.sameChartLift==true and r.approachOnly==true
        and s.legIndex==1 and not s.armed and not s.suspendedVisual and walk and walk.kind=="walk"
        and lift and lift.kind=="lift" and samePoint(walk.to,stand)
        and samePoint(lift.from,stand) and samePoint(lift.walkStand,stand)
        and samePoint(s.request.goal,pin) and type(s.fixedTransferSourceCurrent)=="function"
        and sameOwner(s)) then return end
    local goal,board,land=copyPoint(pin),copyPoint(stand),copyPoint(lift.arrivalStand)
    local key,source=lift.edgeKey,s.fixedTransferSourceCurrent
    local hidePopup=AT.SuspendTransitPopup
    if not ordinary(hidePopup) or type(hidePopup)~="function" then return end
    local function identity()
        return active==s and s.result==r and r.legs==legs and legs[1]==walk and legs[2]==lift
            and s.routeKey==routeKey and s.jobID==jobID and s.legIndex==1 and not s.armed
            and not s.suspendedVisual and r.fixedTransferVicinity==true and r.sameChartLift==true
            and r.liftVicinity==true and r.approachOnly==true
            and walk.kind=="walk" and lift.kind=="lift" and lift.edgeKey==key
            and samePoint(s.request.goal,goal) and samePoint(walk.to,board)
            and samePoint(lift.from,board) and samePoint(lift.walkStand,board)
            and samePoint(lift.to,land) and samePoint(lift.arrivalStand,land)
            and s.fixedTransferSourceCurrent==source and AT.SuspendTransitPopup==hidePopup
    end
    local function current() return identity() and sameOwner(s) and identity() end
    if not current() then return end
    local function mute()
        if not current() then return false end
        if s.displayInkOnly then return s.displayInkConfirmed==true end
        s.displayInkOnly=true
        s.popupStamp=nil
        local hidden=not s.popup or safe(hidePopup,routeKey,jobID,s.popup.legKey)==true
        if not current() then return false end
        s.displayInkConfirmed=hidden==true
        return s.displayInkConfirmed
    end
    return current,mute
end
-- Only the currently committed, unarmed same-chart signed lift may
-- consume its own already verified private outbound source chain once.
function AT.TakeFixedLiftPreparedDryPath(routeKey,jobID,stand)
    local s=active
    local r=s and s.result
    local legs=r and r.legs
    local walk=legs and legs[1]
    local witness=s and s.fixedDryPrepared
    if not (s and s.routeKey==routeKey and s.jobID==jobID and r and r.sameChartLift==true
        and r.fixedTransferVicinity==true and r.liftVicinity==true and r.approachOnly==true
        and s.legIndex==1 and not s.armed and not s.suspendedVisual and walk and walk.kind=="walk"
        and samePoint(walk.to,stand) and type(witness)=="function"
        and sameOwner(s) and active==s and s.fixedDryPrepared==witness and s.result==r) then return end
    s.fixedDryPrepared=nil
    return witness
end
function AT.GetTransitWalkingGoal(routeKey,jobID)
    local s=active
    if not s or not sameOwner(s) or s.routeKey~=routeKey or s.jobID~=jobID or not s.result
        or (not s.result.recommended and not s.result.approachOnly) then return end
    local leg=s.result.legs[s.legIndex]
    if s.result.fixedTransferVicinity and s.suspendedVisual then return end
    if leg and leg.kind=="walk" then return copyPoint(leg.to),s.legIndex,#s.result.legs end
end
function AT.GetTransitLegState(routeKey,jobID)
    local s=active
    if not s or s.routeKey~=routeKey or s.jobID~=jobID or not sameOwner(s) or not s.result then return end
    local leg=s.result.legs[s.legIndex]
    if leg then return {kind=leg.kind,stage=s.phase,index=s.legIndex,armed=s.armed==true,from=copyPoint(leg.from),
        to=copyPoint(leg.to),approachOnly=s.result.approachOnly==true,vehicleAnchor=copyPoint(leg.vehicleAnchor)} end
end
function AT.SuspendTransitJourney(routeKey,jobID)
    local s=active
    local guid=safe(UnitGUID,"player")
    if not s or s.routeKey~=routeKey or s.jobID~=jobID or not s.result
        or AT.char~=s.character or AT.db~=s.settings or C_Map~=s.maps
        or buildEpoch()~=s.build or safe(UnitFactionGroup,"player")~=s.side or not ordinary(guid) or guid~=s.guid then return false end
    s.suspendedVisual=true
    safe(AT.HidePinnedFerryCard);safe(AT.HideOpenMapCrossingNotice)
    if s.popup then
        safe(AT.SuspendTransitPopup,routeKey,jobID,s.popup.legKey)
        s.popupStamp=nil -- next exact, verified positioning republishes
    end
    return true
end
function AT.CancelTransitJourney(routeKey,jobID)
    local s,a=active,pendingAdmission
    local cancelled=false
    if a and (routeKey==nil or a.routeKey==routeKey and a.jobID==jobID) then
        pendingAdmission=nil;cancelled=true
    end
    if s and (routeKey==nil or s.routeKey==routeKey and s.jobID==jobID) then stop(s,"cancelled",false);return true end
    return cancelled
end
-- A fixed transfer's far-side observation must be an actual current
-- dry source floor, not a native zero/secret altitude placeholder.
function AT.IsFixedTransferDryPose(position)
    if not checkedPoint(position) or not num(position.z) or position.z==0
        or safe(IsInInstance)~=false or safe(IsIndoors)~=false or safe(IsFalling)~=false or safe(IsSwimming)~=false
        or safe(IsFlying)~=false or safe(UnitOnTaxi,"player")~=false
        or safe(UnitInVehicle,"player")~=false or safe(UnitIsDeadOrGhost,"player")~=false
        or safe(C_Map and C_Map.GetBestMapForUnit,"player")~=position.map then return false end
    local u,v=coordinates(safe(C_Map.GetPlayerMapPosition,position.map,"player"))
    if not num(u) or not num(v) or math.abs(u-position.x)>.00001 or math.abs(v-position.y)>.00001 then return false end
    local x,y,z,w=safe(UnitPosition,"player")
    local W,X,Y=pointWorld(position)
    local dry=safe(AT.GetTransitTaxiDryStand,position)
    local V,U,J
    if checkedPoint(dry) then V,U,J=pointWorld(dry) end
    return num(x) and num(y) and num(z) and z~=0 and num(w) and W==w and V==w
        and math.abs(z-position.z)<=.10 and (x-X)^2+(y-Y)^2<=1
        and num(dry.z) and math.abs(z-dry.z)<=3 and (x-U)^2+(y-J)^2<=6^2 or false
end
function AT.RefreshTransitJourneyPosition(routeKey,jobID,position,observation)
    if AT.IsTerrainWorkAllowed and safe(AT.IsTerrainWorkAllowed)~=true then return end
    local s=active
    if not s or s.routeKey~=routeKey or s.jobID~=jobID then return nil,"stale" end
    if not sameOwner(s) then stop(s,"stale",false);return nil,"stale" end
    if not checkedPoint(position) or not s.result then return end
    local leg=s.result.legs[s.legIndex]
    if not leg then clearPopup(s);return "complete" end
    local taxi=field(observation,"taxi")
    if taxi==nil then taxi=safe(UnitOnTaxi,"player") end
    if s.result.connectionOnly and (not ordinary(taxi) or taxi~=true and taxi~=false) then
        if s.taxiLandingHold then return "position",s.legIndex end
        return
    end
    local exactTransport=field(observation,"transportKey")
    local moving=taxi==true or exactTransport~=nil
    local d=gap(position,leg.to)
    local at=gap(position,leg.from)
    local function fixedFarSide(transfer)
        return s.result.fixedTransferVicinity and transfer and transfer.walkStand and transfer.arrivalStand
            and position.map==transfer.arrivalStand.map and position.map~=transfer.walkStand.map
    end
    local function waitFixedFloor()
        local now=safe(GetTime)
        if not num(now) or s.fixedFarSideAt and (now<s.fixedFarSideAt or now-s.fixedFarSideAt>=12) then
            -- Retire the old private journey, not the native marker.
            -- The coordinator holds only the exact owner until a new
            -- readable physical floor can initiate a fresh job.
            stop(s,"fixed_transfer_floor_unknown",false)
            return "position_timeout"
        end
        s.fixedFarSideAt=s.fixedFarSideAt or now
        if not s.suspendedVisual then safe(AT.SuspendTransitJourney,routeKey,jobID) end
        return "position",s.legIndex
    end
    local function fixedFarSideState(transfer)
        if not fixedFarSide(transfer) then return end
        -- An independently observed dry body elsewhere in the actual
        -- destination chart may also be a manual relocation. Replan
        -- from that positive location, never infer a portal/lift ride.
        if not moving and safe(AT.IsFixedTransferDryPose,position)==true then
            local replan=s.request.onReplan
            stop(s,"fixed_transfer_relocation",false);safe(replan,routeKey,jobID,"fixed_transfer_relocation")
            return "replan"
        end
        -- A different chart is not physical height/floor evidence.
        return waitFixedFloor()
    end
    -- A transient observation may return to the original chart. Restore
    -- the same private journey only on a newly positive dry body; an
    -- unreadable floor cannot resurrect its former UI.
    if s.fixedFarSideAt and safe(AT.IsFixedTransferDryPose,position)~=true then
        return waitFixedFloor()
    end
    local transfer=leg.kind=="walk" and s.result.legs[s.legIndex+1] or leg
    if s.result.sameChartLift and transfer and transfer.walkStand and transfer.arrivalStand
        and position.map==transfer.walkStand.map then
        -- Both levels occupy the same native chart. A moving car or
        -- zero/unknown/conflicting Z must not reveal the old departure
        -- or count as arrival. Only a new grounded source floor can
        -- restore/replan; do not use planar distance as floor evidence.
        local exactWalk=leg.kind=="walk" and not moving and num(position.z) and position.z~=0
            and safe(AT.IsSameChartLiftWalkingPose,leg.to,routeKey,jobID)==true
        if moving or not exactWalk and safe(AT.IsFixedTransferDryPose,position)~=true then
            return waitFixedFloor()
        end
    end
    if s.result.fixedTransferVicinity and transfer and transfer.walkStand and transfer.arrivalStand
        and position.map~=transfer.walkStand.map and position.map~=transfer.arrivalStand.map then
        -- A positively observed unrelated chart also retires an obsolete
        -- departure without pretending that the fixed transfer occurred.
        if not moving and safe(AT.IsFixedTransferDryPose,position)==true then
            local replan=s.request.onReplan
            stop(s,"fixed_transfer_relocation",false);safe(replan,routeKey,jobID,"fixed_transfer_relocation")
            return "replan"
        end
        return waitFixedFloor()
    end
    if leg.kind=="walk" then
        local fromWorld,nowWorld=pointWorld(leg.from),pointWorld(position)
        if fromWorld~=nil and nowWorld~=nil and nowWorld~=fromWorld then
            -- A real world change during an ordinary walking leg (e.g.
            -- hearthstone/portal used manually) invalidates its departure
            -- plan even for fully modeled journeys. Unknown world is not
            -- a reason to assume relocation.
            local replan=s.request.onReplan
            stop(s,"walk_world_changed",false);safe(replan,routeKey,jobID,"walk_world_changed")
            return "replan"
        end
        local nextLeg=s.result.legs[s.legIndex+1]
        -- An unobserved manual crossing may relocate the player before
        -- the first boarding-stand refresh. Only an independently proven
        -- opposite-shore body location can retire this same-world walk.
        if s.result.sameWorldDisconnected and s.result.approachOnly and nextLeg
            and (nextLeg.kind=="boat" or nextLeg.kind=="zeppelin" or (nextLeg.kind=="lift" or nextLeg.kind=="portal") and s.result.fixedTransferVicinity) and not moving
            and safe(AT.IsTransitApproachPositionChanged,nextLeg.walkStand,nextLeg.arrivalStand,
                s.result.fixedTransferVicinity and nextLeg.arrivalStand or nextLeg.arrivalVehicleAnchor,s.result.sameChartLift)==true then
            local replan=s.request.onReplan
            stop(s,"approach_position_changed",false);safe(replan,routeKey,jobID,"approach_position_changed")
            return "replan"
        end
        if fixedFarSide(nextLeg) then return fixedFarSideState(nextLeg) end
        local boardingNow=not s.result.fixedTransferVicinity and nextLeg and d and d<=35 and
            (nextLeg.kind=="flight" and taxi==true or exactTransport~=nil and exactTransport==nextLeg.edgeKey)
        local reached
        if s.result.departureOnly then
            reached=not moving and safe(AT.IsZephrasTransitStandReached,leg.to,function()return sameOwner(s)end)==true
        elseif s.result.approachOnly then
            reached=d and d<=15 and not moving and safe(AT.IsTransitDryStandReached,leg.to)==true
        else reached=d and d<=15 and not moving end
        if boardingNow or reached then
            s.legIndex=s.legIndex+1;s.phase=boardingNow and "aboard" or "boarding"
            if nextLeg and nextLeg.kind~="walk" then s.armed=true end
            if boardingNow then s.sawBoard=true end
        end
    else
        local nearOrigin=at and at<=35
        if nearOrigin then s.armed=true end
        -- Taxi phase and explicit transport-identity observation are
        -- positive evidence. UnitInVehicle by itself is not boat identity.
        local aboard=not s.result.fixedTransferVicinity and (leg.kind=="flight" and taxi==true or exactTransport~=nil and exactTransport==leg.edgeKey)
        if s.armed and aboard then s.phase="aboard";s.sawBoard=true end
        if leg.kind=="flight" and not s.sawBoard and taxi==false and at and at>150 then s.armed=nil end
        local worldA=pointWorld(leg.from)
        local worldB=pointWorld(leg.to)
        local worldNow=pointWorld(position)
        -- A positive taxi dismount plus an unavailable current/landing
        -- projection is not evidence of a different landing. Preserve
        -- only the private exact flight; no popup, walking goal or
        -- terminal arrival until both projections are readable.
        if leg.kind=="flight" and s.sawBoard and (s.taxiLandingHold or taxi==false) then
            if taxi~=false or worldB==nil or worldNow==nil then
                s.taxiLandingHold=true
                if not s.suspendedVisual then safe(AT.SuspendTransitJourney,routeKey,jobID) end
                return "position",s.legIndex
            end
            s.taxiLandingHold=nil
        end
        local mapArrival=worldA~=nil and worldB~=nil and worldA~=worldB and worldNow==worldB
        local arrived=not s.result.fixedTransferVicinity and d and d<=35 and s.armed and not moving and
            (s.sawBoard or mapArrival and (leg.kind=="boat" or leg.kind=="zeppelin" or leg.kind=="skycutter" or leg.kind=="portal")
                or leg.kind=="tram" and position.map==leg.to.map and position.map~=leg.from.map)
        if s.result.sameWorldDisconnected and s.armed and not moving
            and safe(AT.IsTransitApproachPositionChanged,leg.walkStand,leg.arrivalStand,
                s.result.fixedTransferVicinity and leg.arrivalStand or leg.arrivalVehicleAnchor,s.result.sameChartLift)==true then
            local replan=s.request.onReplan
            stop(s,"approach_position_changed",false);safe(replan,routeKey,jobID,"approach_position_changed")
            return "replan"
        end
        if fixedFarSide(leg) then return fixedFarSideState(leg) end
        if s.result.departureOnly and worldNow~=nil and worldA~=nil and worldNow~=worldA and not moving then
            local replan=s.request.onReplan
            stop(s,"approach_position_changed",false);safe(replan,routeKey,jobID,"approach_position_changed")
            return "replan"
        end
        if arrived then
            if s.result.approachOnly then
                -- Neither the final boarding gap nor the arrival gap is
                -- modeled. After positive crossing evidence, ask the
                -- owner to replan from its actual new position and the
                -- unchanged native target, never a synthetic landing pin.
                local replan=s.request.onReplan
                stop(s,"approach_arrival",false);safe(replan,routeKey,jobID,"approach_arrival")
                return "replan"
            end
            completePopup(s)
            s.legIndex=s.legIndex+1;s.phase="boarding";s.sawBoard=nil;s.armed=nil
        elseif s.result.approachOnly and worldNow~=nil and worldA~=nil and worldNow~=worldA and not moving then
            local replan=s.request.onReplan
            stop(s,"approach_position_changed",false);safe(replan,routeKey,jobID,"approach_position_changed")
            return "replan"
        elseif s.sawBoard and leg.kind=="flight" and taxi==false and not (d and d<=35) then
            local replan=s.request.onReplan
            stop(s,"different_taxi_landing",false);safe(replan,routeKey,jobID,"different_taxi_landing")
            return "replan"
        end
    end
    if not s.result.legs[s.legIndex] then clearPopup(s);return "complete" end
    s.fixedFarSideAt=nil
    publish(s,position,field(observation,"walkingDistanceYards"))
    return s.phase,s.legIndex
end
function AT.FocusTransitBoardingPoint(routeKey,jobID,legKey,boardMap,x,y)
    local s,p=active,AT.GetActiveTransitPopup()
    local locked=safe(InCombatLockdown)
    if not s or not p or p.routeKey~=routeKey or p.jobID~=jobID or p.legKey~=legKey or
        p.stage=="aboard" or p.board.map~=boardMap or p.board.x~=x or p.board.y~=y
        or not ordinary(locked) or locked~=false then return false end
    if type(s.request.onFocus)=="function" then return safe(s.request.onFocus,copyPoint(p.board),routeKey,jobID)==true end
    -- Visual focus only, never C_Map.SetUserWaypoint or a new quest watch.
    if not positiveID(boardMap) then return false end
    local opener=field(C_Map,"OpenWorldMap")
    if type(opener)=="function" then
        local ok,result=pcall(opener,boardMap)
        if not ok or not ordinary(result) or result==false then return false end
        local map=WorldMapFrame
        if ordinary(map) and map then
            local shown,chart=safe(map.IsShown,map),safe(map.GetMapID,map)
            if ordinary(shown) and shown==true and positiveID(chart) and chart==boardMap then return true end
        end
        -- The native void-returning request may finish after the click.
        -- Do not treat this as evidence of a new route, pin or exact chart.
        return true,"pending"
    end
    -- No direct frame fallback on current/unknown clients or after a
    -- native opening fails. Only older readable Forever builds use it.
    local version,build=safe(GetBuildInfo)
    build=ordinary(build) and tonumber(build)
    if not ordinary(version) or version~="1.60.1" or not build or build<=0 or build%1~=0 or build>=71542
        or rawget(_G,"OpenMap")~=nil or rawget(_G,"OpenMapAPI")~=nil or rawget(_G,"MapWiseAPI")~=nil then return false end
    local map=WorldMapFrame
    local forbidden=ordinary(map) and map and safe(map.IsForbidden,map)
    local protected=ordinary(map) and map and safe(map.IsProtected,map)
    if ordinary(map) and map and ordinary(forbidden) and forbidden==false
        and ordinary(protected) and protected==false
        and type(map.SetMapID)=="function" and type(map.Show)=="function" then
        local ok,result=pcall(map.SetMapID,map,boardMap)
        if ok and ordinary(result) and result~=false then
            local opened=pcall(map.Show,map)
            local shown,chart=safe(map.IsShown,map),safe(map.GetMapID,map)
            return opened and ordinary(shown) and shown==true and positiveID(chart) and chart==boardMap
        end
    end
    return false
end
function AT.SkipTransitForRoute(routeKey,jobID,legKey)
    local s,p=active,AT.GetActiveTransitPopup()
    if not s or not p or p.routeKey~=routeKey or p.jobID~=jobID or p.legKey~=legKey or p.stage=="aboard" then return false end
    if s.result and s.result.connectionOnly then
        -- This flight is optional; the proven public crossing is still
        -- required. Keep the walk-to-vessel alternative for this owner.
        skipConnection={routeKey=routeKey,character=s.character,settings=s.settings,
            guid=s.guid,side=s.side,maps=s.maps}
    else skipKey=routeKey end
    local fn=s.request.onSkip
    stop(s,"transit_skipped",false)
    safe(fn,routeKey,jobID,legKey)
    return true
end
end)()
