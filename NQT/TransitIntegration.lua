-- NQT's one-session journey coordinator. It never sets or replaces a pin,
-- accepts a quest, boards a vehicle, or invokes movement. Native target
-- ownership survives map transitions only while the exact objective does.
local _,AT=...
local sequence,active,lastCheck,nativeWitness=0,nil,nil,nil
local function clean(v)return not issecretvalue or not issecretvalue(v) end
local function finite(v)return clean(v) and type(v)=="number" and v==v and math.abs(v)<math.huge end
local function call(f,...) if type(f)=="function" then local ok,a,b,c,d,e=pcall(f,...);if ok and clean(a) and clean(b) and clean(c) and clean(d) and clean(e) then return a,b,c,d,e end end end
local function point(map,x,y)
    if finite(map) and map>0 and finite(x) and finite(y) and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0) then return {map=map,x=x,y=y} end
end
local function same(a,b)return a and b and a.map==b.map and a.x==b.x and a.y==b.y and a.z==b.z end
local function position()
    local map=call(C_Map and C_Map.GetBestMapForUnit,"player")
    if not finite(map) then return end
    local p=call(C_Map.GetPlayerMapPosition,map,"player")
    local x,y=call(p and p.GetXY,p)
    local result=point(map,x,y)
    if result and CreateVector2D then
        local w,v=call(C_Map.GetWorldPosFromMapPos,map,CreateVector2D(x,y))
        local X,Y=call(v and v.GetXY,v)
        local bx,by,z,bw=call(UnitPosition,"player")
        -- A readable native physical body and contradictory native chart
        -- is a positive rejection, not a missing height hint. Never let
        -- this discrepancy board or complete a transport leg.
        if finite(w) and finite(bw) and finite(X) and finite(Y) and finite(bx) and finite(by) then
            if w~=bw or (X-bx)^2+(Y-by)^2>1 then return nil,"position_conflict" end
            if finite(z) and z~=0 then result.z=z end
        end
    end
    return result
end
local function project(p)
    if not p or not CreateVector2D then return end
    local w,v=call(C_Map and C_Map.GetWorldPosFromMapPos,p.map,CreateVector2D(p.x,p.y))
    local x,y=call(v and v.GetXY,v)
    if finite(w) and finite(x) and finite(y) then return w,x,y end
end
local function phase(id,source)
    return source=="waypoint" and "pin" or source=="guide" and "pickup"
        or call(AT.IsQuestTurnInNavigation,id)==true and "turn-in" or "objective"
end
-- Exact character/session identity is required even when AT.char is
-- the same table after a character transition. Native provider identity
-- must remain the same, not just a same-coordinate historical backup.
local function scope(id,source,which)
    local guid=call(UnitGUID,"player")
    local side=call(UnitFactionGroup,"player")
    if type(guid)~="string" or guid=="" or (side~="Horde" and side~="Alliance") then return end
    return {id=id,source=source,phase=which,guid=guid,side=side,character=AT.char,settings=AT.db,
        maps=C_Map,log=C_QuestLog,stock=C_SuperTrack,nav=AT.GetWalkingNavigationID,
        nativeRead=C_QuestLog and C_QuestLog.GetNextWaypoint,
        scopedRead=C_QuestLog and C_QuestLog.GetNextWaypointForMap}
end
local function sameScope(a,b)
    return a and b and a.id==b.id and a.source==b.source and a.phase==b.phase and a.guid==b.guid
        and a.side==b.side and a.character==b.character and a.settings==b.settings
        and a.maps==b.maps and a.log==b.log and a.stock==b.stock and a.nav==b.nav
        and a.nativeRead==b.nativeRead and a.scopedRead==b.scopedRead
end
local function resolve(id,source,which,priorMap,forbidFallback)
    if which=="pin" then
        local p,guard,key=call(AT.CaptureNavigationWaypointOwner)
        if p and type(guard)=="function" and call(guard)==true and point(p.map,p.x,p.y) then return point(p.map,p.x,p.y),guard,key,"pin" end
    elseif which=="pickup" then
        local q,m,x,y=call(AT.GetLevelGuideRoutePoint)
        if q==id then return point(m,x,y),nil,nil,"pickup" end
    elseif which=="turn-in" then
        local q,m,x,y=call(AT.GetFocusedQuestRoutePoint)
        if q==id then return point(m,x,y),nil,nil,"turn-in" end
    else
        local Q=C_QuestLog
        if Q and call(Q.IsOnQuest,id)==false then return end
        local m,x,y=call(Q and Q.GetNextWaypoint,id)
        local p=point(m,x,y)
        if p and call(AT.IsCompletedNativeQuestObjectivePoint,id,m,x,y)~=true then return p,nil,nil,"native-objective" end
        -- During a missing global POI, a positive current-chart native
        -- objective must supersede the historical chart. The previously
        -- identified exact native chart is only a fallback if the new
        -- scoped reader has no eligible point. Never use a recorded
        -- alternative to replace a missing authoritative native target.
        if not p then
            local current=call(C_Map and C_Map.GetBestMapForUnit,"player")
            local function scoped(chart)
                if not finite(chart) then return end
                local u,v=call(Q and Q.GetNextWaypointForMap,id,chart)
                local q=point(chart,u,v)
                if q and call(AT.IsCompletedNativeQuestObjectivePoint,id,chart,u,v)~=true then return q end
            end
            local q=scoped(current)
            if not q and priorMap~=current then q=scoped(priorMap) end
            if q then return q,nil,nil,"native-objective" end
        end
        if forbidFallback then return end
        local q,M,X,Y,evidence=call(AT.GetFocusedQuestRoutePoint)
        if q==id and point(M,X,Y) and evidence~="observed objective area" then
            -- A broad recorded objective area does not establish a precise
            -- destination hub or the final walking cost. Prefer native.
            local a,b,c,d=call(AT.GetQuestRouteDisplayPoint,id)
            if a==M and b==X and c==Y and d~="observed objective area" then return point(M,X,Y),nil,nil,"recorded-objective" end
        end
    end
end
local function activeOwner(s,full,ignoreSuspension)
    if active~=s or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false or AT.db.showQuestFlightAdvice==false then return false end
    local id,source=call(AT.GetWalkingNavigationID)
    if not id or not source or not sameScope(s,scope(id,source,phase(id,source))) then return false end
    if s.guard and call(s.guard)~=true then return false end
    if full then
        if s.suspended and not ignoreSuspension then return false end
        local native=s.authority=="native-objective"
        local p,_,k,authority=resolve(id,source,s.phase,native and s.goal.map or nil,native)
        return same(p,s.goal) and (not s.guard or k==s.pinKey)
            and (not native or authority=="native-objective")
    end
    return true
end
local function stop()
    local s=active;active=nil
    if s and type(s.cancel)=="function" then call(s.cancel) end
    if s then call(AT.CancelTransitJourney,s.key,s.job) end
end
function AT.GetIntegratedTransitGoal(id,source)
    local s=active
    if not s or id~=s.id or source~=s.source or not s.recommended or not activeOwner(s,false) then return end
    -- A transient exact-native gap still owns the private journey, but
    -- provides no destination/floor/arrival authority. Signal a loading
    -- state so the layered renderer hides pixels without dropping its
    -- previously certified boarding chain or choosing a historical pin.
    if s.suspended or s.fixedFloorHold or s.positionHold then return nil,true,s.key,s.job,"loading" end
    if not activeOwner(s,true) then
        if s.departureOnly and s.phase=="turn-in"
            and not resolve(id,source,s.phase,s.goal.map,true)
            and call(C_QuestLog and C_QuestLog.IsOnQuest,id)==true
            and call(AT.IsQuestReadyForTurnIn,id)==true and call(AT.IsQuestTurnInNavigation,id)==true then
            return nil,true,s.key,s.job,"loading"
        end
        if s.authority=="native-objective" then
            local goal=resolve(id,source,s.phase,s.goal.map,true)
            if not goal and call(C_QuestLog and C_QuestLog.IsOnQuest,id)~=false
                and call(AT.IsCompletedNativeQuestObjectivePoint,id,s.goal.map,s.goal.x,s.goal.y)~=true then
                return nil,true,s.key,s.job,"loading"
            end
        end
        return
    end
    local p=call(AT.GetTransitWalkingGoal,s.key,s.job)
    if p then return p,true,s.key,s.job end
    return nil,true,s.key,s.job
end
function AT.IsIntegratedTransitGoalCurrent(id,source,p,key,job)
    local q,owns,k,j=AT.GetIntegratedTransitGoal(id,source)
    return owns==true and k==key and j==job and same(q,p) or false
end
local function suspend(s,reason)
    if not s or not s.recommended or not activeOwner(s,false) then return false end
    if not s.suspended then
        s.suspended=reason
        call(AT.SuspendTransitJourney,s.key,s.job)
    end
    return true
end
function AT.UpdateIntegratedTransit(id,source,remaining,status,walkYards)
    if not id or not source or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false or AT.db.showQuestFlightAdvice==false
        or not AT.RequestTransitJourney then stop();nativeWitness=nil;lastCheck=nil;return end
    local nav,navSource=call(AT.GetWalkingNavigationID)
    local which=phase(id,source)
    local owner=nav==id and navSource==source and scope(id,source,which)
    if not owner then stop();nativeWitness=nil;lastCheck=nil;return end
    if nativeWitness and not sameScope(nativeWitness,owner) then nativeWitness=nil end
    if active and not activeOwner(active,false) then stop();lastCheck=nil end
    if call(IsInInstance)==true then
        local leg=active and call(AT.GetTransitLegState,active.key,active.job)
        if not leg or leg.kind~="tram" or not leg.armed then stop() end
        return -- ordinary instance walking remains suspended
    end
    local p,poseReason=position()
    if poseReason=="position_conflict" or status=="position_conflict" then stop();lastCheck=nil;return end
    local s=active
    local nativePrior=nativeWitness and nativeWitness.goal
    local goal,guard,pinKey,authority=resolve(id,source,which,nativePrior and nativePrior.map or nil,
        nativePrior~=nil or status=="loading" or status=="objective_missing" or status=="position_conflict")
    if goal and authority=="native-objective" then
        nativeWitness=scope(id,source,which)
        if nativeWitness then nativeWitness.goal=goal end
    end
    -- Keep only the private already verified trip on a temporary target
    -- or position gap. Do not refresh its pixels, start another job,
    -- or route to the historical fallback. Positive changes retire it.
    if not goal then
        local zephrasReadyGap=s and s.departureOnly and which=="turn-in"
            and call(C_QuestLog and C_QuestLog.IsOnQuest,id)==true
            and call(AT.IsQuestReadyForTurnIn,id)==true and call(AT.IsQuestTurnInNavigation,id)==true
        if zephrasReadyGap or nativePrior and which=="objective" and call(C_QuestLog and C_QuestLog.IsOnQuest,id)~=false
            and call(AT.IsCompletedNativeQuestObjectivePoint,id,nativePrior.map,nativePrior.x,nativePrior.y)~=true then
            if not suspend(s,"target") then stop();lastCheck=nil end
        else stop();lastCheck=nil end
        return
    end
    if not p then
        if s and activeOwner(s,true,true) then suspend(s,"position") else stop();lastCheck=nil end
        return
    end
    if s and (not same(goal,s.goal) or s.guard and pinKey~=s.pinKey or s.authority=="native-objective" and authority~="native-objective") then
        stop();s=nil;lastCheck=nil
    end
    if s and nativeWitness and authority=="native-objective" and same(goal,s.goal) then
        -- Exact native confirmation supersedes the prior same-coordinate
        -- recorded marker without discarding a committed valid itinerary.
        s.authority="native-objective"
    end
    if s and not activeOwner(s,true,true) then stop();s=nil;lastCheck=nil end
    if s and s.suspended then s.suspended=nil end
    local now=call(GetTime)
    if s and s.fixedFloorHold then
        -- The old transfer job has expired. Do not replan from a
        -- zero/unknown/contradictory altitude or show its old direction.
        -- A fresh positive current floor starts a new native-owned job.
        if call(AT.IsFixedTransferDryPose,p)~=true then return end
        if s.fixedSourceHold and (p.map==s.fixedBoardMap or p.map==s.fixedLandMap) then
            if call(AT.IsFixedTransitSourceReady,s.fixedTransferKind)~=true then return end
            -- A same-chart lift also requires a restored exact-layer
            -- source label; availability of the ordinary dry resolver
            -- alone cannot trigger repeated failed probes.
            if s.fixedSameChartLift then
                local dry=call(AT.GetTransitTaxiDryStand,p,true)
                if not dry or not finite(dry.component) or dry.component<=0 then return end
            end
        end
        stop();s=nil;lastCheck=nil
    end
    -- A committed approach remains immutable during normal path trim.
    -- Only positive terminal walking disconnection after material
    -- displacement can justify reconsidering the high-level departure.
    if s and s.recommended and status=="unreachable" and not finite(walkYards) then
        local leg=call(AT.GetTransitLegState,s.key,s.job)
        local popup=call(AT.GetActiveTransitPopup)
        local w,x,y=project(p);local W,X,Y=project(s.origin)
        local moved=finite(w) and finite(W) and (w~=W or finite(x) and finite(y) and finite(X) and finite(Y) and (x-X)^2+(y-Y)^2>100^2)
        -- A matching opposite native chart on a typed fixed lift or
        -- portal approach does not by itself prove the new physical
        -- floor. Let the transfer's exact body/height guard retire or
        -- privately suspend the old departure, rather than treating a
        -- zero-Z placeholder as an ordinary route displacement.
        local fixedArrival=popup and popup.approachOnly and (popup.kind=="lift" or popup.kind=="portal")
            and popup.land and popup.board and p.map==popup.land.map and (p.map~=popup.board.map
                or s.fixedSameChartLift and call(AT.IsFixedTransferDryPose,p)~=true)
        if moved and leg and leg.kind=="walk" and popup and popup.stage=="approach" and not fixedArrival then
            stop();s=nil;lastCheck=nil
        end
    end
    if s and s.recommended then
        local board=call(AT.GetTransitWalkingGoal,s.key,s.job)
        local metric=same(board,s.lastBoard) and finite(remaining) and remaining or nil
        s.lastBoard=board
        local stage,reason=call(AT.RefreshTransitJourneyPosition,s.key,s.job,p,{taxi=call(UnitOnTaxi,"player"),walkingDistanceYards=metric})
        s.positionHold=stage=="position"
        if stage=="complete" then s.recommended=false;s.arrived=true
        elseif stage=="position_timeout" then s.fixedFloorHold=true
        elseif stage==nil and reason=="stale" and s.fixedTransferKind then
            -- The planner already retired the invalid source. Keep only
            -- the exact native owner while the provider/floor is missing.
            -- It cannot display the old path or create repeated probes.
            s.fixedFloorHold=true;s.fixedSourceHold=true
        elseif stage=="replan" or stage=="stale" or stage==nil and reason=="stale" then stop();s=nil;lastCheck=nil end
        if s then return end
    end
    -- A synchronous missing input is not a completed walking comparison.
    -- Retry the same owner only when that exact input has become usable;
    -- no new attempts while the provider/speed is still unavailable.
    if s and s.evaluated and not s.arrived and not s.recommended and s.refused then
        local recovered=false
        if s.refused=="ground_provider_missing" then
            recovered=clean(AT.RequestTransitGroundCosts) and type(AT.RequestTransitGroundCosts)=="function"
        elseif s.refused=="speed_unavailable" then
            local _,speed=call(GetUnitSpeed,"player")
            recovered=finite(speed) and speed>0 and speed<=30
        end
        if recovered then stop();s=nil;lastCheck=nil end
    end
    -- A completed negative is only evidence for its original start.
    -- Re-evaluate after a material body/chart or discovery change,
    -- not every refresh and not after actual arrival.
    local discovery=call(AT.GetTransitDiscoveryEpoch)
    if s and s.evaluated and not s.arrived and not s.recommended
        and finite(discovery) and discovery~=s.discovery then
        stop();s=nil;lastCheck=nil
    end
    if s and not s.arrived and not s.recommended and s.origin then
        local w,x,y=project(p);local W,X,Y=project(s.origin)
        if p.map~=s.origin.map or finite(w) and finite(W) and (w~=W or finite(x) and finite(y) and finite(X) and finite(Y) and (x-X)^2+(y-Y)^2>100^2) then
            stop();s=nil;lastCheck=nil
        end
    end
    if s then return end
    if call(UnitOnTaxi,"player")==true or call(IsSwimming)==true or call(IsFlying)==true or call(UnitInVehicle,"player")==true then return end
    if finite(now) and finite(lastCheck) and now>=lastCheck and now-lastCheck<.8 then return end
    lastCheck=now
    local w,x,y=project(p);local W,X,Y=project(goal)
    if not finite(w) or not finite(W) then return end
    local distance=w==W and math.sqrt((x-X)^2+(y-Y)^2) or math.huge
    -- Nearby routine quest routes should not spin a continent-scale search
    -- for a flight option that costs more time than a short walk.
    if distance<1200 and not (status=="unreachable" or status=="offmesh" or status=="provider_missing" or status=="budget" or finite(walkYards) and walkYards>=1200) then return end
    sequence=sequence+1
    local key=table.concat({tostring(id),source,which,tostring(goal.map),tostring(goal.x),tostring(goal.y),tostring(pinKey or "")},":")
    s=owner;s.origin=p;s.goal=goal;s.guard=guard;s.pinKey=pinKey;s.key=key;s.job=sequence;s.authority=authority;s.discovery=discovery
    active=s
    local function current() return activeOwner(s,true) end
    local function replan() if active==s then stop();lastCheck=nil end end
    local function pendingRetired(k,j)
        if active==s and not s.evaluated and k==s.key and j==s.job then stop();lastCheck=nil end
    end
    local request={routeKey=key,jobID=sequence,origin=p,goal=goal,isCurrent=current,
        onSkip=replan,onReplan=replan,onPendingRetired=pendingRetired,
        -- Broader nearby chart matching requires the exact current native
        -- objective or guarded native/OpenMap pin, not a recorded fallback
        -- or an unverified hypothetical destination.
        adjacentTransfer=authority=="native-objective" or authority=="pin"}
    local cancel,refused=call(AT.RequestTransitJourney,request,function(result)
        if not current() then return end
        s.recommended=type(result)=="table" and (result.recommended==true or result.approachOnly==true)
        s.approachOnly=type(result)=="table" and result.approachOnly==true
        s.departureOnly=s.approachOnly and result.departureOnly==true
        if s.approachOnly and result.fixedTransferVicinity==true then
            local transfer=type(result.legs)=="table" and result.legs[2]
            if type(transfer)=="table" and (transfer.kind=="lift" or transfer.kind=="portal") then
                s.fixedTransferKind=transfer.kind
                s.fixedSameChartLift=result.sameChartLift==true
                s.fixedBoardMap=transfer.from and transfer.from.map
                s.fixedLandMap=transfer.to and transfer.to.map
            end
        end
        s.evaluated=true
    end)
    if type(cancel)=="function" then s.cancel=cancel
    else s.evaluated=true;s.refused=refused end
end
function AT.CancelIntegratedTransit() stop();nativeWitness=nil;lastCheck=nil end
