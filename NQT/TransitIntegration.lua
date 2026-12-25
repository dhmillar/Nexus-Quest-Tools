-- NQT's one-session journey coordinator. It never sets or replaces a pin,
-- accepts a quest, boards a vehicle, or invokes movement. Native target
-- ownership survives map transitions only while the exact objective does.
local _,AT=...
local sequence,active,lastCheck=0,nil,nil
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
        if finite(w) and w==bw and finite(X) and finite(Y) and finite(bx) and finite(by)
            and (X-bx)^2+(Y-by)^2<=1 and finite(z) and z~=0 then result.z=z end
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
local function resolve(id,source,which)
    if which=="pin" then
        local p,guard,key=call(AT.CaptureNavigationWaypointOwner)
        if p and type(guard)=="function" and call(guard)==true and point(p.map,p.x,p.y) then return point(p.map,p.x,p.y),guard,key end
    elseif which=="pickup" then
        local q,m,x,y=call(AT.GetLevelGuideRoutePoint)
        if q==id then return point(m,x,y) end
    elseif which=="turn-in" then
        local q,m,x,y=call(AT.GetFocusedQuestRoutePoint)
        if q==id then return point(m,x,y) end
    else
        local m,x,y=call(C_QuestLog and C_QuestLog.GetNextWaypoint,id)
        local p=point(m,x,y)
        if p and call(AT.IsCompletedNativeQuestObjectivePoint,id,m,x,y)~=true then return p end
        local q,M,X,Y,evidence=call(AT.GetFocusedQuestRoutePoint)
        if q==id and point(M,X,Y) and evidence~="observed objective area" then
            -- A broad recorded objective area does not establish a precise
            -- destination hub or the final walking cost. Prefer the native pin.
            local a,b,c,d=call(AT.GetQuestRouteDisplayPoint,id)
            if a==M and b==X and c==Y and d~="observed objective area" then return point(M,X,Y) end
        end
    end
end
local function activeOwner(s,full)
    if active~=s or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false or AT.db.showQuestFlightAdvice==false
        or AT.char~=s.character or AT.db~=s.settings or C_Map~=s.maps then return false end
    local id,source=call(AT.GetWalkingNavigationID)
    if id~=s.id or source~=s.source or phase(id,source)~=s.phase
        or call(UnitFactionGroup,"player")~=s.side then return false end
    if s.guard and call(s.guard)~=true then return false end
    if full then
        local p,_,k=resolve(id,source,s.phase)
        return same(p,s.goal) and (not s.guard or k==s.pinKey)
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
    if not s or id~=s.id or source~=s.source or not s.recommended or not activeOwner(s,true) then return end
    local p=call(AT.GetTransitWalkingGoal,s.key,s.job)
    if p then return p,true,s.key,s.job end
    return nil,true,s.key,s.job
end
function AT.IsIntegratedTransitGoalCurrent(id,source,p,key,job)
    local q,owns,k,j=AT.GetIntegratedTransitGoal(id,source)
    return owns==true and k==key and j==job and same(q,p) or false
end
function AT.UpdateIntegratedTransit(id,source,remaining,status,walkYards)
    if not id or not source or not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false or AT.db.showQuestFlightAdvice==false
        or not AT.RequestTransitJourney then stop();return end
    if call(IsInInstance)==true then
        local leg=active and call(AT.GetTransitLegState,active.key,active.job)
        if not leg or leg.kind~="tram" or not leg.armed then stop() end
        return -- ordinary instance walking remains suspended
    end
    local p=position()
    if active and (id~=active.id or source~=active.source or not activeOwner(active,false)) then stop() end
    if not p then return end
    local now=call(GetTime)
    local s=active
    if s and s.recommended then
        if not activeOwner(s,true) then stop();s=nil
        else
            local board=call(AT.GetTransitWalkingGoal,s.key,s.job)
            local metric=same(board,s.lastBoard) and finite(remaining) and remaining or nil
            s.lastBoard=board
            local stage=call(AT.RefreshTransitJourneyPosition,s.key,s.job,p,{taxi=call(UnitOnTaxi,"player"),walkingDistanceYards=metric})
            if stage=="complete" then s.recommended=false;s.complete=true
            elseif stage=="replan" or stage=="stale" then stop();s=nil end
            if s then return end
        end
    end
    if s and not activeOwner(s,true) then stop();s=nil end
    if s and not s.complete and not s.recommended and s.origin then
        local w,x,y=project(p);local W,X,Y=project(s.origin)
        if finite(w) and finite(W) and (w~=W or (x-X)^2+(y-Y)^2>100^2) then stop();s=nil;lastCheck=nil end
    end
    if s then return end
    if call(UnitOnTaxi,"player")==true or call(IsSwimming)==true or call(IsFlying)==true or call(UnitInVehicle,"player")==true then return end
    if finite(now) and finite(lastCheck) and now>=lastCheck and now-lastCheck<.8 then return end
    lastCheck=now
    local which=phase(id,source)
    local goal,guard,pinKey=resolve(id,source,which)
    local w,x,y=project(p);local W,X,Y=project(goal)
    if not finite(w) or not finite(W) then return end
    local distance=w==W and math.sqrt((x-X)^2+(y-Y)^2) or math.huge
    -- Nearby routine quest routes should not spin a continent-scale search
    -- for a flight option that costs more time than a short walk.
    if distance<1200 and not (status=="unreachable" or status=="offmesh" or status=="provider_missing" or status=="budget" or finite(walkYards) and walkYards>=1200) then return end
    local side=call(UnitFactionGroup,"player")
    if side~="Horde" and side~="Alliance" then return end
    sequence=sequence+1
    local key=table.concat({tostring(id),source,which,tostring(goal.map),tostring(goal.x),tostring(goal.y),tostring(pinKey or "")},":")
    s={id=id,source=source,phase=which,origin=p,goal=goal,guard=guard,pinKey=pinKey,key=key,job=sequence,side=side,character=AT.char,settings=AT.db,maps=C_Map}
    active=s
    local function current() return activeOwner(s,true) end
    local function replan() if active==s then stop();lastCheck=nil end end
    local request={routeKey=key,jobID=sequence,origin=p,goal=goal,isCurrent=current,
        onSkip=replan,onReplan=replan}
    local cancel=call(AT.RequestTransitJourney,request,function(result)
        if not current() then return end
        s.recommended=type(result)=="table" and (result.recommended==true or result.approachOnly==true)
        s.approachOnly=type(result)=="table" and result.approachOnly==true
        s.complete=not s.recommended
    end)
    if type(cancel)=="function" then s.cancel=cancel else s.complete=true end
end
function AT.CancelIntegratedTransit() stop();lastCheck=nil end
