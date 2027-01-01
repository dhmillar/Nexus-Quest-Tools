local _, AT = ...
local Q, M, S = C_QuestLog, C_Map, C_SuperTrack
local ENTER_YARDS, EXIT_YARDS, ORDER_LIMIT = 100, 125, 10
local focus, ownedWatch, ownedSuper, lastNear, focusFromOrder, running, queued, initialized
local manualHUDQuest, manualWasReady, retiringManual, manualFromMap
local restoreMapQuestOnce, reassertMapQuestOnce
local focusTurnIn, observedTurnIn, resolveTurnInPoint, recordedTurnInPoint
local autoFocusArea, darkmoonTurnIn, bridgeScopedAutoObjective
local movingReadyHold
local runtime={}
local exactAutomaticObjective, liveMovingHandIn, readPairedOutdoorObjective, combatResumeScope
local crossArrivalScene, earlyCensusScope, crossArrivalRoundTrip
local payoutCensusScope, readPaidSuccessorPoint

local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end

local function isType(v, t)
    return ordinary(v) and type(v) == t
end

-- Keep table access inside pcall without capturing each quest row and key.
local function readField(value, key) return value[key] end

local function field(value, key)
    if not isType(value, "table") then return end
    local ok, result = pcall(readField, value, key)
    if ok and ordinary(result) then return result end
end

local function call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c = pcall(fn, ...)
    if ok then
        if not ordinary(a) then a = nil end
        if not ordinary(b) then b = nil end
        if not ordinary(c) then c = nil end
        return a, b, c
    end
end

local function validID(id)
    return isType(id, "number") and id > 0 and id % 1 == 0
end

function AT.IsQuestExcluded(id)
    local excluded = type(AT.char) == "table" and AT.char.excludedQuests
    return validID(id) and type(excluded) == "table" and excluded[id] == true or false
end

function AT.SetQuestExcluded(id, value)
    if not validID(id) or type(AT.char) ~= "table" then return false end
    if type(AT.char.excludedQuests) ~= "table" then AT.char.excludedQuests = {} end
    AT.char.excludedQuests[id] = value == true and true or nil
    AT.RefreshQuests()
    return true
end

function AT.ToggleQuestExcluded(id)
    return AT.SetQuestExcluded(id, not AT.IsQuestExcluded(id))
end
local function finite(n)
    return isType(n, "number") and n == n and n > -math.huge and n < math.huge
end

local function watched(id)
    return isType(call(Q.GetQuestWatchType, id), "number")
end
-- 71619 native watch/supertrack events can dirty the shared ObjectiveTracker
-- scenario layout. A failed/opaque combat or aura permission is not an
-- ordinary unlocked receipt. Never inspect an aura or invoke native layout.
-- Blizzard-generated RestrictedActions/SecretPredicate documentation,
-- Gethe wow-ui-source 2b3f09328bec9bc7ccc08aa3a15090d0307d86ac.
runtime.watchRestrictionNames={"Combat","Encounter","ChallengeMode","PvPMatch","Map"}
function runtime.watchRestrictionsClear()
    local restricted=C_RestrictedActions
    if not ordinary(restricted) then return false end
    if restricted==nil then
        local version,build=call(GetBuildInfo)
        local legacy=(isType(build,"number") or isType(build,"string")) and tonumber(build)
        if not (version=="1.60.1" and finite(legacy) and legacy>0 and legacy%1==0 and legacy<71542) then return false end
    else
        if not isType(restricted,"table") then return false end
        local get=field(restricted,"GetAddOnRestrictionState")
        local inactive=field(field(Enum,"AddOnRestrictionState"),"Inactive")
        local kinds=field(Enum,"AddOnRestrictionType")
        if not isType(get,"function") or not isType(inactive,"number") then return false end
        -- The boolean restriction API reports false during activation events;
        -- the full enum state distinguishes Activating from Inactive.
        for _,name in ipairs(runtime.watchRestrictionNames) do
            local kind=field(kinds,name)
            if not isType(kind,"number") or call(get,kind)~=inactive then return false end
        end
    end
    return true
end
function runtime.nativeWatchAllowed()
    if call(InCombatLockdown)~=false or not runtime.watchRestrictionsClear() then return false end
    local secrets=C_Secrets
    if not ordinary(secrets) or secrets~=nil and not isType(secrets,"table") then return false end
    if isType(secrets,"table") then
        local restrictions=call(field(secrets,"HasSecretRestrictions"))
        if restrictions~=false and (restrictions~=true or call(field(secrets,"ShouldAurasBeSecret"))~=false) then return false end
        -- Aura/permission queries can synchronously notify restriction
        -- activation. Check the full current enum after those reads too.
        return runtime.watchRestrictionsClear() and call(InCombatLockdown)==false
    end
    local version,build=call(GetBuildInfo)
    local n=(isType(build,"number") or isType(build,"string")) and tonumber(build)
    return version=="1.60.1" and finite(n) and n>0 and n%1==0 and n<71542 and runtime.watchRestrictionsClear() and call(InCombatLockdown)==false
end
function runtime.autoWorldAllowed(fresh)
    return not AT.IsTerrainWorldAllowed or AT.IsTerrainWorldAllowed(fresh)==true
end
function runtime.nativeWatchWrite(super,key,id,userAction)
    if not userAction and not runtime.autoWorldAllowed(true) then return false end
    local api,current
    if super then api,current=S,C_SuperTrack else api,current=Q,C_QuestLog end
    if not isType(api,"table") or not ordinary(current) or api~=current or not ordinary(id)
        or not (validID(id) or super and id==0) then return false end
    local fn=field(api,key)
    if not isType(fn,"function") or not runtime.nativeWatchAllowed() then return false end
    if super then current=C_SuperTrack else current=C_QuestLog end
    if not ordinary(current) or api~=current or field(api,key)~=fn
        or not userAction and not runtime.autoWorldAllowed(true) then return false end
    local ok,result=pcall(fn,id)
    return true,ok and ordinary(result) and result or nil
end
-- Both native getters have a documented nilable ordinary result. Keep
-- opaque/refused reads distinct from a genuine absent watch/selection.
function runtime.readNativeWatch(id)
    local method=field(Q,"GetQuestWatchType")
    if not isType(Q,"table") or not ordinary(C_QuestLog) or Q~=C_QuestLog or not isType(method,"function") then return false end
    local ok,value=pcall(method,id)
    if not ok or not ordinary(value) or value~=nil and not isType(value,"number") then return false end
    return true,value~=nil
end
-- Explicit HUD menu untrack shares the same native restriction/identity
-- authority as automatic watches. Never queue an unowned stock removal:
-- by the time restrictions clear a different user watch may exist.
function AT.RemoveNativeQuestWatchFromHUD(id,provider)
    if not (validID(id) and ordinary(provider) and provider==Q and provider==C_QuestLog) then return false end
    local known,present=runtime.readNativeWatch(id)
    if not known then return false end
    if not present then return true end
    if not runtime.nativeWatchWrite(false,"RemoveQuestWatch",id,true) then return false end
    known,present=runtime.readNativeWatch(id)
    return known and not present or false
end
function runtime.readNativeSuper()
    local method=field(S,"GetSuperTrackedQuestID")
    if not isType(S,"table") or not ordinary(C_SuperTrack) or S~=C_SuperTrack or not isType(method,"function") then return false end
    local ok,value=pcall(method)
    if not ok or not ordinary(value) or value~=nil and value~=0 and not validID(value) then return false end
    return true,value
end
function runtime.stockLease(id)
    return {quest=id,owner=AT.char,db=AT.db,log=Q,super=S,
        add=field(Q,"AddQuestWatch"),remove=field(Q,"RemoveQuestWatch"),watch=field(Q,"GetQuestWatchType"),
        set=field(S,"SetSuperTrackedQuestID"),get=field(S,"GetSuperTrackedQuestID")}
end
function runtime.currentStockLease(l)
    return l and isType(Q,"table") and ordinary(S) and ordinary(C_QuestLog) and ordinary(C_SuperTrack)
        and l.owner==AT.char and l.db==AT.db and l.log==Q and Q==C_QuestLog and l.super==S and S==C_SuperTrack
        and l.add==field(Q,"AddQuestWatch") and l.remove==field(Q,"RemoveQuestWatch")
        and l.watch==field(Q,"GetQuestWatchType") and l.set==field(S,"SetSuperTrackedQuestID")
        and l.get==field(S,"GetSuperTrackedQuestID")
end
function runtime.retireStockLease(l)
    if not runtime.currentStockLease(l) then return true end
    local id=l.quest
    if l.clearSuper then
        local known,selected=runtime.readNativeSuper()
        if not known then return false end
        if selected==id then
            if not runtime.nativeWatchWrite(true,"SetSuperTrackedQuestID",0) then return false end
            known,selected=runtime.readNativeSuper()
            if not known or selected==id and not runtime.nativeWatchAllowed() then return false end
        end
        l.clearSuper=nil
    end
    -- A native clear may synchronously hand control to a different
    -- character, profile or tracker. Never remove its watch.
    if not runtime.currentStockLease(l) then return true end
    if l.clearWatch then
        local known,present=runtime.readNativeWatch(id)
        if not known then return false end
        if present then
            if not runtime.nativeWatchWrite(false,"RemoveQuestWatch",id) then return false end
            known,present=runtime.readNativeWatch(id)
            if not known or present and not runtime.nativeWatchAllowed() then return false end
        end
        l.clearWatch=nil
    end
    return true
end
function runtime.drainRetiredWatch()
    local l=runtime.retiredWatch
    if not l then return true end
    if not runtime.retireStockLease(l) then return false end
    if runtime.retiredWatch==l then runtime.retiredWatch=nil end
    return true
end
function runtime.restoreOldWatch(l)
    if not runtime.currentStockLease(l) or focus~=l.quest or ownedWatch~=l.quest then return true end
    local known,present=runtime.readNativeWatch(l.quest)
    if not known then return false end
    if present and not l.restored then
        ownedWatch=nil
        if AT.char then AT.char.questWatchOwned=nil end
        return true
    end
    if not present then
        local attempted,result=runtime.nativeWatchWrite(false,"AddQuestWatch",l.quest)
        if not attempted then return false end
        known,present=runtime.readNativeWatch(l.quest)
        if result==true or known and present then l.restored=true end
        if not known then return false end
        if not present then
            if not runtime.nativeWatchAllowed() then return false end
            ownedWatch=nil
            if AT.char then AT.char.questWatchOwned=nil end
            if runtime.releaseNativeFocus then runtime.releaseNativeFocus() end
            return true
        end
    end
    if not runtime.currentStockLease(l) then return true end
    if l.restoreSuper then
        local read,selected=runtime.readNativeSuper()
        if not read then return false end
        if selected~=l.quest and selected==l.afterRemove then
            if not runtime.nativeWatchWrite(true,"SetSuperTrackedQuestID",l.quest) then return false end
        end
    end
    return true
end
function runtime.drainOldWatch()
    local l=runtime.oldWatchRestore
    if not l then return true end
    if not runtime.restoreOldWatch(l) then return false end
    if runtime.oldWatchRestore==l then runtime.oldWatchRestore=nil end
    return true
end
function runtime.retryOwnedSuper(id)
    local l=runtime.pendingOwnedSuper
    if not l then return end
    if not runtime.currentStockLease(l) or l.quest~=id or focus~=id then runtime.pendingOwnedSuper=nil;return end
    local known,selected=runtime.readNativeSuper()
    if not known then return end
    if selected~=l.before then runtime.pendingOwnedSuper=nil;return end
    if runtime.nativeWatchWrite(true,"SetSuperTrackedQuestID",id) then
        runtime.pendingOwnedSuper=nil
        local observed,value=runtime.readNativeSuper()
        if observed and value==id then ownedSuper=id;if AT.char then AT.char.questSuperOwned=id end end
    end
end

local function completed(id,wantStockReady)
    if not Q or not validID(id) then return false end
    local ready = call(Q.ReadyForTurnIn, id)
    if ready == true or ready == 1 then
        if wantStockReady==true and ready==true then return true,true end
        return true
    end
    local state = call(Q.IsComplete, id)
    if state == true or state == 1 then return true end
    -- Some Forever quests appear Ready in the quest log before the dedicated
    -- query updates. Trust only a current log row for this exact quest.
    local index=call(Q.GetLogIndexForQuestID,id)
    if not validID(index) then return false end
    local info=call(Q.GetInfo,index)
    if field(info,"questID")~=id then return false end
    local logState=field(info,"isComplete")
    return logState==true or logState==1
end

AT.IsQuestReadyForTurnIn = completed

function AT.ShouldHideCompletedQuest(id)
    local db=AT.db
    if not (db and db.enabled and db.hideCompleted and not AT.IsQuestExcluded(id)
        and manualHUDQuest~=id and not (focus==id and focusTurnIn) and completed(id)) then return false end
    -- With automatic focus disabled, the user's current native quest is a
    -- navigation choice, not an automatic watch to discard. Final objective
    -- credit (including loot) must advance it to its actual hand-in. Never
    -- preserve a stale supertracked ID if the native tracking kind differs.
    if db.autoFocus==false and db.showQuestRoute~=false and id~=ownedSuper
        and call(Q.IsOnQuest,id)==true and S then
        if call(S.GetSuperTrackedQuestID)==id and call(S.IsSuperTrackingQuest)==true then return false end
        -- An exact sole manual watch without any active supertrack likewise
        -- retains its existing ready-route ownership, when proven natively.
        if AT.CaptureCurrentManualWatchOwner and AT.CaptureCurrentManualWatchOwner(id,true) then return false end
    end
    return true
end

local function trackingOrder()
    if type(AT.char) ~= "table" then return end
    if type(AT.char.trackingOrder) ~= "table" then AT.char.trackingOrder = {} end
    return AT.char.trackingOrder
end

-- The dense array remains the route order (and stays readable by older
-- releases). Separate numbers stop a different chain's removal from
-- renumbering the surviving chains. Untrusted/old numbering falls back.
local function stableOrderNumbers(order)
    local saved=field(AT.char,"trackingOrderNumbers")
    if type(saved)~="table" then return end
    local previous=0
    for i=1,math.min(#order,ORDER_LIMIT) do
        local anchor=order[i]
        local position=validID(anchor) and field(saved,anchor)
        if not validID(position) or position<=previous or position>ORDER_LIMIT then return end
        previous=position
    end
    return saved
end

local function rememberOrderNumbers(order)
    local saved=stableOrderNumbers(order)
    local numbers={}
    for i=1,math.min(#order,ORDER_LIMIT) do
        local anchor=order[i]
        if validID(anchor) then numbers[anchor]=saved and saved[anchor] or i end
    end
    AT.char.trackingOrderNumbers=numbers
    return numbers
end

local function orderFamily(anchor)
    local side=call(UnitFactionGroup,"player")
    if runtime.orderOwner~=AT.char or runtime.orderSide~=side then
        runtime.orderOwner,runtime.orderSide,runtime.orderFamilies=AT.char,side,{}
    end
    local family=runtime.orderFamilies[anchor]
    if family and family[2] then return family[1],true end
    local now=call(GetTime)
    local usableTime=finite(now) and now>=0
    if family and usableTime and family[3] and now>=family[3] and now-family[3]<2 then
        return family[1],false
    end
    local list,closed=call(AT.GetTrackingOrderChain,anchor)
    local valid=type(list)=="table" and list[1]==anchor and #list<=32
    if valid then for _,q in ipairs(list) do if not validID(q) then valid=false;break end end end
    if not valid then list,closed={anchor},false end
    -- Missing class/race evidence can resolve after login. Memoize incomplete
    -- chains only briefly so they can gain newly proven steps without relogging.
    runtime.orderFamilies[anchor]={list,closed==true,usableTime and now or nil}
    return list,closed==true
end

local function orderTurnedIn(q,onQuest)
    if onQuest~=false then return false end
    local paid=field(AT.char,"trackingOrderPaid")
    return field(paid,q)==true or call(Q and Q.IsQuestFlaggedCompleted,q)==true
end

-- Explicit historical pins can use the same native bulk completion source
-- as Quest Search. A positive applies to this exact unheld, one-time quest
-- only, never to an unlisted ID or to an in-progress repeat. No bulk read
-- is added to the normal tracking/HUD refresh.
function runtime.orderHistoricalPin(anchor,held)
    if held~=false then return nil,"invalid" end
    local owner=AT.char
    local guid=call(UnitGUID,"player")
    local faction=call(UnitFactionGroup,"player")
    if not isType(guid,"string") or not guid:match("^Player%-%d+%-%x+$")
        or faction~="Alliance" and faction~="Horde" then return nil,"unverified" end
    local paid,history,readHistory={}
    local chain,closed=orderFamily(anchor)
    local function capture(q,on)
        if on~=false then return false end
        if orderTurnedIn(q,on) then return true end
        local exact=call(Q and Q.IsQuestFlaggedCompleted,q)
        if exact~=nil or call(Q and Q.IsRepeatableQuest,q)~=false then return false end
        local replay=Q and Q.IsQuestReplayable
        if type(replay)=="function" and call(replay,q)~=false then return false end
        if not readHistory then
            history=call(AT.ReadLevelGuideQuestSearchHistory)
            readHistory=true
        end
        if field(history,q)==true then paid[q]=true;return true end
        return false
    end
    if not capture(anchor,held) then return nil,"invalid" end
    local unfinished,knownPaid=false,1
    for i=2,#chain do
        local q=chain[i]
        local on=call(Q and Q.IsOnQuest,q)
        if capture(q,on) then knownPaid=knownPaid+1
        elseif not AT.IsQuestExcluded(q) and call(Q and Q.IsFailed,q)~=true
            and (on==true or on==false and call(Q and Q.IsQuestFlaggedCompleted,q)==false
                and call(Q and Q.IsRepeatableQuest,q)==false and field(history,q)~=true) then
            unfinished=true
        end
    end
    if owner~=AT.char or guid~=call(UnitGUID,"player") or faction~=call(UnitFactionGroup,"player")
        or Q~=C_QuestLog or call(Q and Q.IsOnQuest,anchor)~=false then return nil,"invalid" end
    if not unfinished then return nil,closed and knownPaid==#chain and "complete" or "unverified" end
    return paid
end

function runtime.questRouteBlocked(id)
    -- A failed or session-disabled held quest still belongs to its
    -- numbered chain, but cannot own an objective walking destination.
    -- Only a positive native answer blocks older/unavailable API readers.
    return call(Q and Q.IsFailed,id)==true or call(Q and Q.IsQuestDisabledForSession,id)==true
end

local function orderSlot(anchor,wantDisplay,recovery,watchMembers)
    local ids,closed=orderFamily(anchor)
    local nextID,routeID,done,active,members= nil,nil,0,wantDisplay and {} or nil,watchMembers and {} or nil
    for _,q in ipairs(ids) do
        local held=call(Q and Q.IsOnQuest,q)
        local paid=orderTurnedIn(q,held)
        if members then members[#members+1]={id=q,held=held,paid=paid,excluded=AT.IsQuestExcluded(q)} end
        if paid then done=done+1
        else
            nextID=nextID or q
            if held==true and not AT.IsQuestExcluded(q) then
                if active then active[#active+1]=q end
                if not routeID then
                    local finished=completed(q)
                    if not finished and not runtime.questRouteBlocked(q) then routeID=q
                    elseif recovery then
                        local ready=finished and call(Q.ReadyForTurnIn,q)==true and not runtime.questRouteBlocked(q)
                        recovery[#recovery+1]={id=q,held=true,ready=ready or nil}
                    end
                end
            elseif recovery and not routeID and not AT.IsQuestExcluded(q) then
                -- An earlier unresolved family member may become held
                -- before the native event or indexed log settles.
                recovery[#recovery+1]={id=q,held=false}
            end
        end
    end
    return closed and done==#ids,routeID,nextID,done,#ids,active,members
end

local function orderIndexForQuest(order,id)
    for i=1,math.min(#order,ORDER_LIMIT) do
        local anchor=order[i]
        if anchor==id then return i end
        if validID(anchor) then
            for _,q in ipairs(orderFamily(anchor)) do if q==id then return i end end
        end
    end
end

function AT.GetQuestOrderPosition(id)
    local order=trackingOrder()
    if not order or not validID(id) then return end
    local index=orderIndexForQuest(order,id)
    if not index then return end
    local numbers=stableOrderNumbers(order)
    return numbers and numbers[order[index]] or index
end

function AT.GetTrackingOrderCount()
    local order=trackingOrder()
    return order and math.min(#order,ORDER_LIMIT) or 0
end

-- HUD-only recovery after reload. Preserve ordinary priority advancement,
-- persistence and Options; history only corrects the visible checked step.
function runtime.visibleOrderHistory()
    local owner=AT.char
    local guid,side=call(UnitGUID,"player"),call(UnitFactionGroup,"player")
    local now=call(GetTime)
    if not isType(owner,"table") or not isType(guid,"string") or not guid:match("^Player%-%d+%-%x+$")
        or side~="Alliance" and side~="Horde" or Q~=C_QuestLog or not finite(now) or now<0
        then return end
    if call(InCombatLockdown)==true then return end
    local h=runtime.orderHUDHistory
    if not h or h.owner~=owner or h.guid~=guid or h.side~=side then
        h={owner=owner,guid=guid,side=side,paid={},contradicted={},reads=0}
        runtime.orderHUDHistory=h
    end
    return h,now
end

function runtime.orderHUDEligible(q,h)
    local held=call(Q and Q.IsOnQuest,q)
    local flag=call(Q and Q.IsQuestFlaggedCompleted,q)
    if held==true or flag==false then h.contradicted[q]=true end
    if h.contradicted[q] or held~=false or flag~=nil
        or call(Q and Q.IsRepeatableQuest,q)~=false
        or type(Q.IsQuestReplayable)=="function" and call(Q.IsQuestReplayable,q)~=false
        or call(Q and Q.IsFailed,q)~=false or AT.IsQuestExcluded(q) then
        return false
    end
    return true
end

function runtime.orderHUDRead(h,now,order,n)
    if h.reads>=2 or h.at and now-h.at<2
        or type(AT.ReadLevelGuideQuestSearchHistory)~="function" then return end
    h.at,h.reads=now,h.reads+1
    local history=call(AT.ReadLevelGuideQuestSearchHistory)
    if h~=runtime.visibleOrderHistory() then return end
    for i=1,n do
        local anchor=order[i]
        if validID(anchor) then
            for _,q in ipairs(orderFamily(anchor)) do
                if field(history,q)==true and runtime.orderHUDEligible(q,h) then h.paid[q]=true end
            end
        end
    end
end

function AT.GetTrackingOrderSlots(visibleHUD)
    local rows,order={},trackingOrder()
    local roster=visibleHUD==true and {} or nil
    local numbers=order and stableOrderNumbers(order)
    local n=order and math.min(#order,ORDER_LIMIT) or 0
    local h,now
    if visibleHUD==true and n>0 then h,now=runtime.visibleOrderHistory() end
    local admitted
    for i=1,n do
        local anchor=order[i]
        if validID(anchor) then
            local finished,_,nextID,done,total,active,members=orderSlot(anchor,true,nil,roster~=nil)
            if roster then roster[#roster+1]={anchor=anchor,members=members} end
            if not finished then
                if h then
                    for _,q in ipairs(active) do
                        if h.paid[q] then h.paid[q],h.contradicted[q]=nil,true end
                    end
                    if nextID and nextID~=active[1] and not h.paid[nextID]
                        and not admitted and runtime.orderHUDEligible(nextID,h) then
                        admitted=true
                        runtime.orderHUDRead(h,now,order,n)
                        if runtime.orderHUDHistory~=h then h=nil end
                    end
                    if h and nextID and nextID~=active[1] and h.paid[nextID] then
                        local checked,first=0,nil
                        for _,q in ipairs(orderFamily(anchor)) do
                            local historical=h.paid[q] and runtime.orderHUDEligible(q,h)
                            if h.contradicted[q] then h.paid[q]=nil end
                            if historical or orderTurnedIn(q,call(Q and Q.IsOnQuest,q)) then checked=checked+1
                            else first=first or q end
                        end
                        nextID,done=first,checked
                    end
                end
                rows[#rows+1]={position=numbers and numbers[anchor] or i,anchor=anchor,nextID=nextID,done=done,total=total,active=active}
            end
        end
    end
    if roster then return rows,roster end
    return rows
end

-- A persisted order still controls ranking. Only this session's explicit
-- menu/HUD action may also supply a local objective owner.
runtime.orderKey={}
runtime.orderClicks={}
runtime.orderIssuers={menu=true,hud=true}
runtime.orderReaders={"GetNextWaypoint","GetNextWaypointForMap","GetQuestObjectives","IsOnQuest",
    "GetInfo","GetLogIndexForQuestID","IsFailed","ReadyForTurnIn","IsComplete","IsQuestFlaggedCompleted",
    "IsQuestDisabledForSession","IsRepeatableQuest","IsQuestReplayable","GetQuestWatchType"}
function runtime.rememberOrderClick(order,anchor,pos,key)
    runtime.orderClicks[pos]=nil
    if not rawequal(key,runtime.orderKey) or not (AT.db and AT.db.enabled and AT.db.showQuestRoute~=false)
        or manualHUDQuest or call(InCombatLockdown)~=false then return end
    local version,build=call(GetBuildInfo)
    local guid=call(UnitGUID,"player")
    local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
    if not (version=="1.60.1" and (build=="71542" or build==71542) and Q==C_QuestLog and M==C_Map and S==C_SuperTrack
        and isType(guid,"string") and guid:match("^Player%-%d+%-%x+$") and call(UnitFactionGroup,"player")=="Alliance"
        and call(M.GetBestMapForUnit,"player")==1453 and owner==nil and finite(epoch)
        and call(M.HasUserWaypoint)==false and call(AT.HasPriorityWaypoint)==false
        and isType(AT.GetTrackingOrderChain,"function") and isType(AT.GetSignedOverviewPinEpoch,"function")) then return end
    local r={order=order,anchor=anchor,pos=pos,owner=AT.char,db=AT.db,guid=guid,epoch=epoch,
        generation=AT.GetSignedOverviewPinEpoch,chain=AT.GetTrackingOrderChain,atlas=AT.NQTDB,
        prior=AT.NQTDB.RecordedStartPrerequisites,selected=S.GetSuperTrackedQuestID,
        tracking=S.IsSuperTrackingQuest,has=M.HasUserWaypoint,get=M.GetUserWaypoint,nonce={}}
    for _,n in ipairs(runtime.orderReaders) do
        if type(Q[n])~="function" then return end
        r[n]=Q[n]
    end
    -- A Ctrl-click can promote the already painted native selection.
    -- Observe that same manual watch only. Never adopt it for release().
    if AT.db.autoFocus==false and not (focus or ownedWatch or ownedSuper)
        and call(r.selected)==anchor and call(r.tracking)==true then
        local types=field(Enum,"QuestWatchType")
        local manual=field(types,"Manual")
        if finite(manual) and call(r.GetQuestWatchType,anchor)==manual
            and rawequal(runtime.selectedPaint,AT.IsCurrentSelectedSW71542)
            and rawequal(runtime.selectedCheck,AT.CheckSW71542)
            and call(runtime.selectedPaint,anchor)==true then
            r.nativeTypes,r.nativeManual=types,manual
        end
    end
    runtime.orderClicks[pos]=r
end

-- Display links, shared titles and a missing parent never prove an unlock.
-- Require a chain of recorded mandatory predecessors back to the clicked
-- anchor and positive payments for all of them. The child must itself be held.
function runtime.paidOrderPath(r,id)
    for i=1,32 do
        if id==r.anchor then return true end
        local list=field(r.prior,id)
        if type(list)~="table" or #list~=1 then return false end
        id=list[1]
        if not validID(id) or not orderTurnedIn(id,call(Q.IsOnQuest,id))
            or call(Q.IsRepeatableQuest,id)~=false or call(Q.IsQuestReplayable,id)~=false then return false end
    end
    return false
end

function AT.ReadOrderObjectiveFocus(id)
    if not (validID(id) and id==runtime.orderNav and id==focus and focusFromOrder
        and not (manualHUDQuest or retiringManual or focusTurnIn or AT.IsQuestExcluded(id))
        and AT.char and not AT.char.questOrderPaused and runtime.orderOwner==AT.char and runtime.orderSide=="Alliance"
        and Q==C_QuestLog and S==C_SuperTrack and M==C_Map and AT.db and AT.db.enabled and AT.db.showQuestRoute~=false) then return end
    local order=AT.char.trackingOrder
    if type(order)~="table" then return end
    local index=orderIndexForQuest(order,id)
    local pos=index and field(AT.char.trackingOrderNumbers,order[index])
    local r=validID(pos) and runtime.orderClicks[pos]
    if not r then return end
    local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
    if not (r.owner==AT.char and r.db==AT.db and r.order==AT.char.trackingOrder and r.guid==call(UnitGUID,"player")
        and owner==nil and epoch==r.epoch and r.generation==AT.GetSignedOverviewPinEpoch and r.chain==AT.GetTrackingOrderChain
        and r.atlas==AT.NQTDB and r.prior==r.atlas.RecordedStartPrerequisites and r.selected==S.GetSuperTrackedQuestID
        and r.tracking==S.IsSuperTrackingQuest and r.has==M.HasUserWaypoint and r.get==M.GetUserWaypoint
        and call(UnitFactionGroup,"player")=="Alliance") then runtime.orderClicks[pos]=nil;return end
    for _,n in ipairs(runtime.orderReaders) do
        if r[n]~=Q[n] then runtime.orderClicks[pos]=nil;return end
    end
    if id~=ownedSuper then
        if not r.nativeTypes or id~=r.anchor then return end
        if ownedWatch or ownedSuper or not (AT.db.autoFocus==false
            and rawequal(runtime.selectedPaint,AT.IsCurrentSelectedSW71542)
            and rawequal(r.nativeTypes,field(Enum,"QuestWatchType"))
            and field(r.nativeTypes,"Manual")==r.nativeManual
            and call(Q.GetQuestWatchType,id)==r.nativeManual
            and call(S.GetSuperTrackedQuestID)==id and call(S.IsSuperTrackingQuest)==true) then
            r.nativeTypes=nil
            return
        end
    end
    local _,closed=orderFamily(r.anchor)
    if not (closed and r.order[index]==r.anchor and stableOrderNumbers(order) and call(r.selected)==id and call(r.tracking)==true
        and call(r.has)==false and call(AT.HasPriorityWaypoint)==false and watched(id) and call(Q.IsOnQuest,id)==true
        and call(Q.IsFailed,id)==false and call(Q.ReadyForTurnIn,id)==false and call(Q.IsComplete,id)==false
        and call(Q.IsQuestDisabledForSession,id)==false and call(Q.IsQuestFlaggedCompleted,id)==false
        and call(Q.IsRepeatableQuest,id)==false and call(Q.IsQuestReplayable,id)==false
        and field(AT.char.trackingOrderPaid,id)~=true and runtime.paidOrderPath(r,id)) then return end
    local i=call(Q.GetLogIndexForQuestID,id)
    local entry=validID(i) and call(Q.GetInfo,i)
    if field(entry,"questID")==id and field(entry,"isHeader")==false and field(entry,"isHidden")==false
        and not completed(id) and runtime.orderClicks[pos]==r then return r.nonce end
end

local function orderChanged(explicit)
    if explicit then
        AT.RefreshQuests()
        if runtime.wakeOrderedRoute then runtime.wakeOrderedRoute() end
    end
    if AT.RefreshQuestOrderBadges then AT.RefreshQuestOrderBadges() end
    if AT.RefreshTrackingOrderHUD then AT.RefreshTrackingOrderHUD() end
end

local function clearUnusedPaid()
    local paid=field(AT.char,"trackingOrderPaid")
    if type(paid)~="table" then return end
    for q in pairs(paid) do if not AT.GetQuestOrderPosition(q) then paid[q]=nil end end
end

function AT.ResetTrackingOrder()
    if type(AT.char) ~= "table" then return false end
    AT.char.trackingOrder={}
    runtime.orderClicks={}
    AT.char.trackingOrderNumbers=nil
    AT.char.trackingOrderPaid=nil
    AT.char.questOrderPaused=nil
    orderChanged(true)
    return true
end

function AT.RemoveQuestTrackingOrderSlot(anchor,position)
    local order=trackingOrder()
    if not order or not validID(anchor) or not validID(position) or position>ORDER_LIMIT then return false end
    local saved=stableOrderNumbers(order)
    local index
    for i=1,math.min(#order,ORDER_LIMIT) do
        if order[i]==anchor and (saved and saved[anchor] or i)==position then index=i;break end
    end
    if not index then return false end
    local numbers=rememberOrderNumbers(order)
    table.remove(order,index)
    runtime.orderClicks[position]=nil
    numbers[anchor]=nil
    AT.char.questOrderPaused=nil
    clearUnusedPaid()
    orderChanged(true)
    return true
end

function AT.ToggleQuestTrackingOrder(id,key)
    local order = trackingOrder()
    if not order or not validID(id) then return false,"invalid" end
    local index=orderIndexForQuest(order,id)
    if index then
        local saved=stableOrderNumbers(order)
        local anchor=order[index]
        return AT.RemoveQuestTrackingOrderSlot(anchor,saved and saved[anchor] or index),"removed"
    end
    if AT.IsQuestExcluded(id) then return false,"excluded" end
    local held=call(Q and Q.IsOnQuest,id)
    local historical
    if held~=true then
        local reason
        historical,reason=runtime.orderHistoricalPin(id,held)
        if not historical then return false,reason end
    end
    local covered={}
    for _,q in ipairs(orderFamily(id)) do covered[q]=true end
    local existing
    for i=1,math.min(#order,ORDER_LIMIT) do
        if covered[order[i]] then
            if existing then return false,"linked" end
            existing=i
        end
    end
    if not existing and #order>=ORDER_LIMIT then return false,"full" end
    local numbers=rememberOrderNumbers(order)
    if existing then
        local before=order[existing]
        numbers[id],numbers[before]=numbers[before],nil
        order[existing]=id
    else
        -- Append after the last named slot if possible. When the tail is
        -- occupied, reuse the first open number without moving any chain.
        local after=order[#order]
        local position=(after and numbers[after] or 0)+1
        local at=#order+1
        if position>ORDER_LIMIT then
            position=1
            for i=1,#order do
                if numbers[order[i]]==position then position=position+1
                else at=i;break end
            end
        end
        if position>ORDER_LIMIT then return false,"full" end
        numbers[id]=position
        table.insert(order,at,id)
    end
    if historical and next(historical) then
        if type(AT.char.trackingOrderPaid)~="table" then AT.char.trackingOrderPaid={} end
        for q in pairs(historical) do AT.char.trackingOrderPaid[q]=true end
    end
    AT.char.questOrderPaused=nil
    call(runtime.rememberOrderClick,order,id,numbers[id],key)
    orderChanged(true)
    return true,"added",AT.GetQuestOrderPosition(id)
end

function AT.TakeOrderClick(issuer)
    if not runtime.orderIssuers[issuer] then return end
    runtime.orderIssuers[issuer]=nil
    if not next(runtime.orderIssuers) then AT.TakeOrderClick=nil end
    local toggle=AT.ToggleQuestTrackingOrder
    return function(id)
        if rawequal(toggle,AT.ToggleQuestTrackingOrder) then return toggle(id,runtime.orderKey) end
        return false,"invalid"
    end
end

-- Retain only IDs that could preempt the current eligible order head.
-- This is read-only session evidence; it cannot move a slot, change a
-- watch, supertrack a quest, or use another character's order.
function runtime.rememberOrderRecovery(order,head,slots)
    runtime.orderRecovery=nil
    if not order or #order==0 or AT.char.questOrderPaused or Q~=C_QuestLog then return end
    local guid,side,now=call(UnitGUID,"player"),runtime.orderSide,call(GetTime)
    if not isType(guid,"string") or not guid:match("^Player%-%d+%-%x+$")
        or (side~="Alliance" and side~="Horde") or not finite(now) or now<0 then return end
    local anchors,known,later,seen,readySeen={}, {},{},{},{}
    local reached
    for i=1,math.min(#order,ORDER_LIMIT) do
        local anchor=order[i]
        anchors[i]=anchor
        local r=not reached and slots[anchor]
        if r then
            for _,candidate in ipairs(r.probes) do
                if not seen[candidate.id] then
                    local list=candidate.held and known or later
                    list[#list+1]=candidate.id;seen[candidate.id]=true
                    if candidate.ready then readySeen[candidate.id]=true end
                end
            end
            if r.route then reached=true end
        end
    end
    local heldCount=#known
    local fixed=heldCount<=2 and math.max(1,heldCount) or 1
    for _,id in ipairs(later) do known[#known+1]=id end
    if #known==0 then return end
    runtime.orderRecovery={owner=AT.char,guid=guid,side=side,order=order,anchors=anchors,
        head=head,ids=known,at=now,heldCount=heldCount,fixed=fixed,heldCursor=fixed+1,
        laterCursor=math.max(heldCount,fixed)+1,rejected={},readySeen=readySeen,reader=AT.GetTrackingOrderChain}
end

function runtime.scanOrderHead(order)
    local slots,head={}
    for i=1,math.min(#order,ORDER_LIMIT) do
        local anchor=order[i]
        if validID(anchor) then
            local probes={}
            local _,route=orderSlot(anchor,false,probes)
            slots[anchor]={route=route,probes=probes}
            if route then head=route;break end
        end
    end
    return head,slots
end

function runtime.orderRecoveryCurrent(w,order)
    if not (w and w==runtime.orderRecovery and rawequal(order,w.order) and rawequal(AT.char,w.owner)
        and not AT.char.questOrderPaused and rawequal(runtime.orderOwner,w.owner)
        and w.guid==call(UnitGUID,"player") and w.side==call(UnitFactionGroup,"player")
        and w.head==runtime.orderNav and Q==C_QuestLog and rawequal(w.reader,AT.GetTrackingOrderChain)
        and #w.anchors==math.min(#order,ORDER_LIMIT)) then return false end
    for i,anchor in ipairs(w.anchors) do if order[i]~=anchor then return false end end
    return true
end

function runtime.readOrderRecoveryPhase(q)
    local heldReader,readyReader,failedReader,disabledReader=Q.IsOnQuest,Q.ReadyForTurnIn,Q.IsFailed,Q.IsQuestDisabledForSession
    local held=call(heldReader,q)
    if held~=true then
        return false,held==false and Q==C_QuestLog and rawequal(heldReader,Q.IsOnQuest)
    end
    local ready,failed,disabled=call(readyReader,q),call(failedReader,q),call(disabledReader,q)
    local excluded=AT.IsQuestExcluded(q)
    local finished=completed(q)
    if Q~=C_QuestLog or not rawequal(heldReader,Q.IsOnQuest)
        or not rawequal(readyReader,Q.ReadyForTurnIn) or not rawequal(failedReader,Q.IsFailed)
        or not rawequal(disabledReader,Q.IsQuestDisabledForSession) then return false,false end
    return (ready==false or ready==0) and failed==false and disabled==false and not excluded and not finished,
        ready==true or ready==1 or failed==true or disabled==true or excluded or finished,
        ready==true and failed==false and disabled==false and not excluded
end

function runtime.recoverOrderHead(order)
    local w=runtime.orderRecovery
    if not w or w.head~=runtime.orderNav or not rawequal(w.owner,AT.char) or not rawequal(w.order,order) then return end
    local now=call(GetTime)
    if not finite(now) or now<0 then return end
    if now<w.at then w.at=now;return end
    if now-w.at<.25 then return end
    w.at=now
    if not runtime.orderRecoveryCurrent(w,order) then runtime.orderRecovery=nil;return end
    -- Preserve the earliest previously blocked candidate and spend the
    -- remaining shared four-ID budget on separate held and unresolved
    -- rotations. A long unaccepted chain must not starve a blocked
    -- visible quest in another numbered slot.
    local count=#w.ids
    local indices={}
    for i=1,math.min(w.fixed,count) do indices[#indices+1]=i end
    local heldRemaining=math.max(0,w.heldCount-w.fixed)
    local laterFirst=math.max(w.heldCount,w.fixed)+1
    local laterCount=math.max(0,count-laterFirst+1)
    local heldBudget=math.min(heldRemaining,4-#indices-(laterCount>0 and 1 or 0))
    for _=1,heldBudget do
        indices[#indices+1]=w.heldCursor
        w.heldCursor=w.heldCursor>=w.heldCount and w.fixed+1 or w.heldCursor+1
    end
    for _=1,math.min(laterCount,4-#indices) do
        indices[#indices+1]=w.laterCursor
        w.laterCursor=w.laterCursor>=count and laterFirst or w.laterCursor+1
    end
    local checked={}
    for _,index in ipairs(indices) do
        local q=w.ids[index]
        if q and not checked[q] then
            checked[q]=true
            local eligible,ended,ready=runtime.readOrderRecoveryPhase(q)
            -- The existing bounded native recovery probe already read the
            -- ready bit. Recover only this known held member, without a
            -- second full-log or family scan.
            if index<=w.heldCount and w.readySeen then
                local prior=w.readySeen[q]
                if ready and not prior then w.readySeen[q]=true;w.readyAt=nil
                elseif not ready and prior then w.readySeen[q]=nil;w.readyAt=nil end
            end
            if eligible and not w.rejected[q] and runtime.orderRecoveryCurrent(w,order)
                and AT.GetQuestOrderPosition(q) then
                local head,slots=runtime.scanOrderHead(order)
                if not runtime.orderRecoveryCurrent(w,order) then return end
                if head and head~=w.head and runtime.readOrderRecoveryPhase(head)==true
                    and runtime.orderRecoveryCurrent(w,order) then
                    runtime.orderNav=head
                    runtime.rememberOrderRecovery(order,head,slots)
                    return true
                end
                -- A contradictory full read must not create a repeating
                -- expensive census. A changed native phase or ordinary
                -- order reconciliation clears this one receipt.
                w.rejected[q]=true
            elseif ended then
                w.rejected[q]=nil
            end
        end
    end
end

-- A numbered priority remains held after its objectives finish. Preserve
-- the existing active-objective-first policy, but do not drop navigation
-- when the only remaining numbered work is a native ready hand-in.
function runtime.orderReadyCandidate()
    local order=trackingOrder()
    local w=runtime.orderRecovery
    if not (order and #order>0 and not runtime.orderNav and w and not w.head
        and w.readySeen and next(w.readySeen) and runtime.orderRecoveryCurrent(w,order)
        and finite(w.heldCount) and w.heldCount>=1 and w.heldCount<=32) then return end
    local version,build=call(GetBuildInfo)
    if not (version=="1.60.1" and (build=="71542" or build==71542 or build=="71619" or build==71619)
        and AT.GetCurrentOrdinaryReadyMainland()) then return end
    local function eligible(id)
        local position=validID(id) and AT.GetQuestOrderPosition(id)
        return finite(position) and position>=1 and position<=10 and position%1==0
            and not AT.IsQuestExcluded(id) and call(Q.IsOnQuest,id)==true
            and call(Q.ReadyForTurnIn,id)==true and call(Q.IsFailed,id)==false
            and call(Q.IsQuestDisabledForSession,id)==false
    end
    -- Reuse the already bounded recovery roster. Never rescan every quest
    -- or borrow an unaccepted chain entry for a ready route.
    local now=call(GetTime)
    if not finite(now) then return end
    if w.readyAt and now>=w.readyAt and now-w.readyAt<.25 then
        if not w.readyHead then return end
        if eligible(w.readyHead) then return w.readyHead end
    end
    w.readyAt,w.readyHead=now,nil
    for i=1,w.heldCount do
        local id=w.ids[i]
        if w.readySeen[id] then
            if eligible(id) then w.readyHead=id;return id end
            w.readySeen[id]=nil
        end
    end
end
local function nextOrderedQuest()
    local order=trackingOrder()
    if not order then runtime.orderRecovery=nil;return end
    local changed,head,numbers
    local slots={}
    for i=math.min(#order,ORDER_LIMIT),1,-1 do
        local anchor=order[i]
        local done,active
        if validID(anchor) then
            local probes={}
            done,active=orderSlot(anchor,false,probes)
            slots[anchor]={route=active,probes=probes}
        end
        if not validID(anchor) or done then
            numbers=numbers or rememberOrderNumbers(order)
            if validID(anchor) then
                if numbers[anchor] then runtime.orderClicks[numbers[anchor]]=nil end
                numbers[anchor]=nil
            end
            table.remove(order,i);changed=true
        elseif active then head=active end
    end
    if changed then clearUnusedPaid();orderChanged() end
    if not order[1] then AT.char.questOrderPaused=nil end
    runtime.orderNav=head
    runtime.rememberOrderRecovery(order,head,slots)
    if not AT.char.questOrderPaused then return head end
end
local function getSuper()
    return S and call(S.GetSuperTrackedQuestID)
end

local function save()
    if type(AT.char) ~= "table" then return end
    AT.char.questFocus = focus
    AT.char.questWatchOwned = ownedWatch
    AT.char.questSuperOwned = ownedSuper
    AT.char.questLastNear = lastNear
    AT.char.questFocusFromOrder = focusFromOrder
end

local function release()
    runtime.zoneArrival,runtime.zoneFirstWalk,runtime.autoRank,runtime.autoUnmeasured=nil,nil,nil,nil
    local id = focus
    if not id then return end
    if focusFromOrder then
        for _,click in pairs(runtime.orderClicks) do
            if click.anchor==id then click.nativeTypes=nil end
        end
    end
    local lease=runtime.stockLease(id)
    lease.clearSuper=ownedSuper==id
    lease.clearWatch=ownedWatch==id
    if runtime.pendingOwnedSuper and runtime.pendingOwnedSuper.quest==id then runtime.pendingOwnedSuper=nil end
    if (lease.clearSuper or lease.clearWatch) and not runtime.retireStockLease(lease) then
        runtime.retiredWatch=lease
    end
    focus, ownedWatch, ownedSuper, lastNear, focusFromOrder, focusTurnIn = nil, nil, nil, nil, nil, nil
    autoFocusArea,movingReadyHold=nil,nil
    runtime.solvedNativeChart,runtime.splitNativeChart=nil,nil
    if AT.char==lease.owner and AT.db==lease.db then save() end
end
runtime.releaseNativeFocus=release

local function acquire(id,turnIn)
    local owner,profile=AT.char,AT.db
    if not runtime.nativeWatchAllowed() or not runtime.drainRetiredWatch() or not runtime.drainOldWatch() then return false end
    if owner~=AT.char or profile~=AT.db then return false end
    local known,present=runtime.readNativeWatch(id)
    if not known then return false end
    local added = not present
    if added then
        local attempted,result=runtime.nativeWatchWrite(false,"AddQuestWatch",id)
        if not attempted then return false end
        if owner~=AT.char or profile~=AT.db then return false end
        local read,nowWatched=runtime.readNativeWatch(id)
        if not read and result~=true then return false end
        if result ~= true and not nowWatched and turnIn then
            -- Some clients need a watch before accepting native super-tracking;
            -- others reject watches on completed quests. Keep local focus either way.
            added=false
        elseif result ~= true and not nowWatched then
            -- A full native tracker can block an otherwise valid switch.
            -- Only free the previous watch if this addon added that watch.
            local old = focus
            if not old or ownedWatch ~= old or not watched(old) then return false end
            local superKnown,previousSuper=runtime.readNativeSuper()
            if S and not superKnown then return false end
            local restore=runtime.stockLease(old)
            if not runtime.nativeWatchWrite(false,"RemoveQuestWatch",old) then return false end
            if owner~=AT.char or profile~=AT.db then return false end
            local oldKnown,oldPresent=runtime.readNativeWatch(old)
            if not oldKnown then runtime.oldWatchRestore=restore;return false end
            if oldPresent then return false end
            local afterKnown,afterRemove=runtime.readNativeSuper()
            -- A different nonzero selection is already someone else's
            -- choice, even if it appeared inside RemoveQuestWatch.
            restore.restoreSuper=superKnown and previousSuper==old and afterKnown
                and (afterRemove==nil or afterRemove==0)
            restore.afterRemove=afterRemove
            attempted,result=runtime.nativeWatchWrite(false,"AddQuestWatch",id)
            if owner~=AT.char or profile~=AT.db then return false end
            local newKnown,newPresent=runtime.readNativeWatch(id)
            if not attempted or result~=true and not newPresent then
                if not runtime.restoreOldWatch(restore) then runtime.oldWatchRestore=restore end
                return false
            end
        end
    end
    release()
    if owner~=AT.char or profile~=AT.db then return false end
    focus, focusTurnIn = id, turnIn
    ownedWatch = added and id or nil
    if S then
        local known,before=runtime.readNativeSuper()
        if known and before ~= id then
            if runtime.nativeWatchWrite(true,"SetSuperTrackedQuestID",id) then
                if owner~=AT.char or profile~=AT.db then return false end
                if getSuper()==id then ownedSuper=id end
            else
                local pending=runtime.stockLease(id);pending.before=before
                runtime.pendingOwnedSuper=pending
            end
        elseif known and added then
            -- AddQuestWatch itself may select the new watch.
            ownedSuper = id
        end
    end
    save()
    return true
end

local function xyValid(x, y)
    return finite(x) and finite(y) and x >= 0 and x <= 1 and y >= 0 and y <= 1
        and (x ~= 0 or y ~= 0)
end

local function mapContext(routeMap)
    if not M then return end
    local ok,id=pcall(M.GetBestMapForUnit,"player")
    if not ok or not ordinary(id) then return end
    if not validID(id) then return nil,id==nil and "nil-map" or nil end
    -- Routing already normalizes a positively outdoor child chart to its
    -- zone. Use the same live proof for its objective query, never an
    -- arbitrary requested map or an interior/dungeon floor.
    if validID(routeMap) and routeMap~=id and call(AT.GetOutdoorMicroRouteParent,id)==routeMap then
        id=routeMap
    end
    local ctx = { id = id }
    local points = call(Q.GetQuestsOnMap, id)
    if isType(points, "table") then ctx.points = points end
    return ctx
end

local function mapPlayer(ctx)
    if ctx.playerChecked then return ctx.px, ctx.py end
    ctx.playerChecked = true
    local w, h = call(M.GetMapWorldSize, ctx.id)
    if not finite(w) or not finite(h) or w <= 0 or h <= 0 then return end
    local pos = call(M.GetPlayerMapPosition, ctx.id, "player")
    local ok, x, y = pcall(function() return pos:GetXY() end)
    if ok and xyValid(x, y) then
        ctx.px, ctx.py, ctx.w, ctx.h = x, y, w, h
        return x, y
    end
end

-- Zone proof is only used when a quest previously had measurable distance
-- and suddenly has none. Child maps and dungeon floors aren't new zones.
local function zoneID(id)
    if not M then return end
    local mapTypes = Enum and Enum.UIMapType
    local zoneType = mapTypes and mapTypes.Zone or 3
    local dungeonType = mapTypes and mapTypes.Dungeon or 4
    for _ = 1, 12 do
        if not validID(id) then return end
        local reader=M.GetMapInfo
        local ok,info=pcall(reader,id)
        if not ok or not ordinary(info) then return end
        if info==nil then return nil,"nil-info" end
        local kind = field(info, "mapType")
        if kind == zoneType then return id,nil,info,reader end
        if kind == dungeonType then return end
        id = field(info, "parentMapID")
    end
end

-- Exact ordinary mainland chart, including a positively grounded outdoor
-- child standing on the same zone. A displayed child, a cave or an inferred
-- transform is not a player origin. Return the actual raw chart separately.
function AT.GetCurrentOrdinaryReadyMainland(includePosition)
    local map=call(M and M.GetBestMapForUnit,"player")
    local row=validID(map) and call(M and M.GetMapInfo,map)
    local parent=field(row,"parentMapID")
    if validID(map) and not (map>=1453 and map<=1458) and field(row,"mapID")==map
        and field(row,"mapType")==3 and (parent==1414 or parent==1415) then return map,parent,map end
    local version,build=call(GetBuildInfo)
    local flags=field(row,"flags")
    if not (version=="1.60.1" and (build=="71542" or build==71542 or build=="71619" or build==71619)
        and validID(map) and field(row,"mapID")==map and field(row,"mapType")==5
        and ordinary(row.flags) and (flags==nil or finite(flags) and flags>=0 and flags%1==0
            and math.floor(flags/128)%2==0 and math.floor(flags/1048576)%2==0)
        and validID(parent) and call(AT.GetOutdoorMicroRouteParent,map)==parent
        and call(IsIndoors)==false and call(IsInInstance)==false
        and call(UnitOnTaxi,"player")==false and call(IsFlying)==false and call(IsSwimming)==false
        and call(IsFalling)==false and call(UnitInVehicle,"player")==false) then return end
    local zone=call(M.GetMapInfo,parent)
    local root=field(zone,"parentMapID")
    if field(zone,"mapID")~=parent or field(zone,"mapType")~=3
        or (root~=1414 and root~=1415) or parent>=1453 and parent<=1458 then return end
    local ok,X,Y,Z,W=pcall(UnitPosition,"player")
    if not (ok and finite(X) and finite(Y) and finite(Z) and Z~=0 and finite(W)
        and (W==0 and root==1415 or W==1 and root==1414)) then return end
    local function reciprocal(chart,pos)
        local function xy(p)
            if not ordinary(p) or p==nil then return end
            local ok,a,b=pcall(function()return p:GetXY()end)
            if ok and finite(a) and finite(b) then return a,b end
        end
        local u,v=xy(pos)
        if not xyValid(u,v) then return end
        local world,point=call(M.GetWorldPosFromMapPos,chart,pos)
        local x,y=xy(point)
        if world~=W or not finite(x) or not finite(y) or (x-X)^2+(y-Y)^2>.10^2 then return end
        local id,other=call(M.GetMapPosFromWorldPos,W,point,chart)
        local a,b=xy(other)
        if id==chart and xyValid(a,b) and math.abs(a-u)<=.000001 and math.abs(b-v)<=.000001 then return u,v end
    end
    local child=call(M.GetPlayerMapPosition,map,"player")
    if not reciprocal(map,child) then return end
    local stockOK,stock=pcall(M.GetPlayerMapPosition,parent,"player")
    if not stockOK or not ordinary(stock) then return end
    local sx,sy
    if stock~=nil then
        stockOK,sx,sy=pcall(function()return stock:GetXY()end)
        if not (stockOK and finite(sx) and finite(sy) and (xyValid(sx,sy) or sx==0 and sy==0)) then return end
    end
    local point=call(CreateVector2D,X,Y)
    local id,zonePoint=call(M.GetMapPosFromWorldPos,W,point,parent)
    if id~=parent then return end
    local u,v=reciprocal(parent,zonePoint)
    if not xyValid(u,v) or xyValid(sx,sy) and not reciprocal(parent,stock)
        or call(AT.IsRecoveredWaypointOriginGround,{map=parent,x=u,y=v},W,X,Y,Z)~=true
        or call(M.GetBestMapForUnit,"player")~=map then return end
    -- The optional fourth value contains this same verified body projection.
    -- Consumers can compare local travel distance without another map solve.
    if includePosition==true then return parent,root,map,{map=parent,x=u,y=v,raw=map} end
    return parent,root,map
end

local function worldPosition(mapID, x, y)
    if not M or not CreateVector2D then return end
    local vector = call(CreateVector2D, x, y)
    if not vector then return end
    local world, pos = call(M.GetWorldPosFromMapPos, mapID, vector)
    if not finite(world) or not pos then return end
    local ok, wx, wy = pcall(function() return pos:GetXY() end)
    if ok and finite(wx) and finite(wy) then return world, wx, wy end
end

local function getPlayerWorld(ctx)
    if not ctx then return end
    if not ctx.worldChecked then
        ctx.worldChecked = true
        local positionRead,projectRead,vectorRead=M.GetPlayerMapPosition,M.GetWorldPosFromMapPos,CreateVector2D
        local position = call(positionRead, ctx.id, "player")
        if position then
            local ok, x, y = pcall(function() return position:GetXY() end)
            if ok and xyValid(x, y) then
                ctx.world, ctx.wx, ctx.wy = worldPosition(ctx.id, x, y)
                if rawequal(positionRead,M.GetPlayerMapPosition) and rawequal(projectRead,M.GetWorldPosFromMapPos)
                    and rawequal(vectorRead,CreateVector2D) then
                    ctx.worldPositionRead,ctx.worldProjectRead,ctx.worldVectorRead=positionRead,projectRead,vectorRead
                end
            end
        end
    end
    return ctx.world, ctx.wx, ctx.wy
end

local rectCache = {}
local function worldRect(mapID)
    if rectCache[mapID] then return rectCache[mapID] end
    local box = {minX=math.huge, minY=math.huge, maxX=-math.huge, maxY=-math.huge}
    for x = 0, 1 do
        for y = 0, 1 do
            local world, wx, wy = worldPosition(mapID, x, y)
            if world == nil or (box.world ~= nil and world ~= box.world) then return end
            box.world = world
            box.minX, box.maxX = math.min(box.minX, wx), math.max(box.maxX, wx)
            box.minY, box.maxY = math.min(box.minY, wy), math.max(box.maxY, wy)
        end
    end
    if box.minX >= box.maxX or box.minY >= box.maxY then return end
    rectCache[mapID] = box
    return box
end

local function noteNear(id, ctx, d2)
    if not ctx then return end
    local zone = zoneID(ctx.id)
    if not zone then return end
    local world, x, y = getPlayerWorld(ctx)
    if world == nil then return end
    lastNear = {id=id, zone=zone, world=world, x=x, y=y, d2=d2}
    save()
end

-- Map queries can include projected or transition markers whose real
-- destinations belong to a different zone. Don't mistake their normalized
-- coordinates for a local objective or finisher.
local function pointOnQuestMap(p,map)
    if not p or field(p,"isMapTransition")==true then return false end
    local actual=field(p,"uiMapID") or field(p,"mapID")
    if not validID(actual) then return true end
    local z=zoneID(map)
    return actual==map or z and zoneID(actual)==z
end

local function rankPOIOnMap(p,map)
    if not isType(p,"table") then return false end
    local ok,transition,ui,legacy=pcall(function()return p.isMapTransition,p.uiMapID,p.mapID end)
    if not (ok and ordinary(transition) and ordinary(ui) and ordinary(legacy)) then return false end
    return pointOnQuestMap(p,map)
end

-- The route destination reader already retires this exact typed native
-- item marker once the credited objective is finished. Nearby ranking
-- must not use its old distance or a stale same-zone map POI instead.
-- Limit the additional proof to the existing signed objective-point row;
-- ordinary multi-zone / multiple pending objectives keep their policy.
function runtime.rankRetiredNativePoint(id,map,x,y)
    local db=AT.NQTDB
    local pin=db and db.ExactCompletedNativeObjectivePins and db.ExactCompletedNativeObjectivePins[id]
    if not pin or map~=pin[1] or not xyValid(x,y)
        or math.abs(x-pin[2])>.001 or math.abs(y-pin[3])>.001 then return false end
    return call(AT.IsCompletedNativeQuestObjectivePoint,id,map,x,y)==true
end

local function nativeDistance(id, ctx, poi, ranking)
    local d, continent = call(Q.GetDistanceSqToQuest, id)
    local native = finite(d) and d>0 and continent==true and d or nil
    local retired=false
    if ctx then
        local x,y
        local split=ctx.splitNativeAuto
        if split and split.quest==id then x,y=split.x,split.y
        else x,y=call(Q.GetNextWaypointForMap,id,ctx.id) end
        if ranking and runtime.rankRetiredNativePoint(id,ctx.id,x,y) then x,y=nil,nil;retired=true end
        local otherMap, otherX, otherY
        if not xyValid(x, y) then
            local mapID, wx, wy = call(Q.GetNextWaypoint, id)
            if ranking and runtime.rankRetiredNativePoint(id,mapID,wx,wy) then
                retired=true
            elseif mapID == ctx.id then
                x, y = wx, wy
            elseif validID(mapID) and xyValid(wx, wy) then
                otherMap, otherX, otherY = mapID, wx, wy
            end
        end
        if not xyValid(x, y) and rankPOIOnMap(poi,ctx.id) and field(poi,"isQuestStart")~=true
            and field(poi,"inProgress")~=false then
            x, y = field(poi, "x"), field(poi, "y")
            if ranking and runtime.rankRetiredNativePoint(id,ctx.id,x,y) then x,y=nil,nil;retired=true end
        end
        if xyValid(x, y) then
            local px, py = mapPlayer(ctx)
            if px then
                local world, wx, wy=worldPosition(ctx.id,x,y)
                local playerWorld, playerX, playerY=getPlayerWorld(ctx)
                if world~=nil and world==playerWorld then
                    local dx,dy=playerX-wx,playerY-wy
                    return dx*dx+dy*dy
                end
                local dx,dy=(px-x)*ctx.w,(py-y)*ctx.h
                return dx*dx+dy*dy
            end
        end
        -- A real waypoint on another map is more precise than inferring
        -- range from the player's last zone, including right at a border.
        if otherMap then
            local eventWorld, eventX, eventY = worldPosition(otherMap, otherX, otherY)
            local playerWorld, playerX, playerY = getPlayerWorld(ctx)
            if eventWorld ~= nil and playerWorld ~= nil then
                if eventWorld ~= playerWorld then return math.huge end
                local dx, dy = playerX - eventX, playerY - eventY
                return dx * dx + dy * dy
            end
        end
    end
    if continent == false then return math.huge end
    -- With only a positively retired marker, numeric native range no
    -- longer identifies a pending destination and cannot win the ranking.
    if retired then return nil end
    return native
end

local function distance(id, ctx, poi, ranking)
    return nativeDistance(id, ctx, poi, ranking)
end
local function proximityContext()
    local ctx,mapGap=mapContext()
    local points={}
    if ctx then
        for _,poi in ipairs(ctx.points or {}) do
            local id=field(poi,"questID")
            if validID(id) then points[id]=poi end
        end
    end
    -- A roof or cave is not an instance: a valid outdoor zone still
    -- provides quest geometry. Never apply open-world distances in a dungeon.
    local inInstance, instanceKind=call(IsInInstance)
    local parentZone,zoneGap
    if ctx then parentZone,zoneGap=zoneID(ctx.id) end
    local kind=ctx and field(call(M.GetMapInfo,ctx.id),"mapType")
    local blocked=inInstance==true and instanceKind~="none" or kind==4 or kind==5 and not parentZone
        or not ctx and call(IsIndoors)==true
    local parent
    if not blocked and parentZone and parentZone~=ctx.id then
        parent={id=parentZone}
        local parentPOIs=call(Q.GetQuestsOnMap,parentZone)
        parent.list=parentPOIs
        for _,poi in ipairs(isType(parentPOIs,"table") and parentPOIs or {}) do
            local id=field(poi,"questID")
            if validID(id) then
                parent.points=parent.points or {}
                parent.points[id]=poi
            end
        end
    end
    return ctx,points,parent,blocked,mapGap or zoneGap
end

local function turnInPin(p)
    return field(p,"isQuestStart")~=true and field(p,"inProgress")==false
end

local darkmoonVouchers={[7905]="Alliance",[7926]="Horde"}
local darkmoonDecks={[7907]=true,[7927]=true,[7928]=true,[7929]=true}
local function seasonalDarkmoon(id) return darkmoonVouchers[id] or darkmoonDecks[id] end
local function darkmoonSideAllowed(id)
    local side=call(UnitFactionGroup,"player")
    if darkmoonVouchers[id] then return side==darkmoonVouchers[id] end
    return darkmoonDecks[id] and (side=="Alliance" or side=="Horde")
        and call(Q.IsFailed,id)~=true and call(Q.IsQuestDisabledForSession,id)~=true
end
local function matchesTurnInReference(id,map,x,y)
    if seasonalDarkmoon(id) then
        if not darkmoonSideAllowed(id) or (map~=1412 and map~=1429) then return false end
        if not darkmoonDecks[id] then return true end
        -- Use the native POI position, never the historical reference itself.
        -- The reference only excludes stale or unrelated points on the host chart.
        local u,v=.375,.449
        if map==1429 then u,v=.413,.700 end
        return xyValid(x,y) and math.abs(x-u)<=.025 and math.abs(y-v)<=.025
    end
    local refs=(AT.ForeverVerifiedEndpointReferences and AT.ForeverVerifiedEndpointReferences[id])
        or (AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[id])
    if not refs then return true end
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    local comparable
    for _,r in ipairs(refs) do
        if r[6]==0 or r[6]==side then
            if r[1]==map then
                comparable=true
                if math.abs(r[2]-x)<=.018 and math.abs(r[3]-y)<=.018 then return true end
            else
                local rw,rx,ry=worldPosition(r[1],r[2],r[3])
                local pw,px,py=worldPosition(map,x,y)
                if rw and pw then
                    comparable=true
                    if rw==pw and (rx-px)^2+(ry-py)^2<=80^2 then return true end
                end
            end
        end
    end
    -- Some native POIs look ready but still point to the old objective.
    -- When we can compare against the known NPC, reject a clear mismatch.
    return not comparable
end

local function turnInDistance(id,ctx,poi,parent,blocked,lookup,onlyZone)
    local function pointDistance(map,x,y,knownContext)
        if not xyValid(x,y) or onlyZone and zoneID(map)~=onlyZone then return end
        -- Use the same yard coordinate system for both local and cross-zone
        -- endpoints when available; indoor and legacy clients still get local geometry.
        if not blocked then
            local world,wx,wy=worldPosition(map,x,y)
            local playerWorld,playerX,playerY=getPlayerWorld(ctx)
            if playerWorld==nil and parent then playerWorld,playerX,playerY=getPlayerWorld(parent) end
            if world~=nil and playerWorld~=nil then
                if world~=playerWorld then return math.huge end
                local dx,dy=wx-playerX,wy-playerY
                return dx*dx+dy*dy,{map,x,y}
            end
        end
        if knownContext then
            local px,py=mapPlayer(knownContext)
            if px then
                local dx,dy=(px-x)*knownContext.w,(py-y)*knownContext.h
                return dx*dx+dy*dy,{map,x,y}
            end
        end
    end
    if seasonalDarkmoon(id) then
        local map,x,y=darkmoonTurnIn(id,lookup)
        if map then return pointDistance(map,x,y,ctx and map==ctx.id and ctx or parent and map==parent.id and parent or nil) end
        return
    end
    local function nativePoint(c,p)
        if c and pointOnQuestMap(p,c.id) and turnInPin(p) then
            local x,y=field(p,"x"),field(p,"y")
            if xyValid(x,y) and matchesTurnInReference(id,c.id,x,y) then return pointDistance(c.id,x,y,c) end
        end
    end
    local d,point=nativePoint(ctx,poi)
    if d then return d,point end
    d,point=nativePoint(parent,parent and parent.points and parent.points[id])
    if d then return d,point end
    -- Generic objective waypoints, blobs and reference-only coordinates
    -- cannot establish that a completed quest is near its actual finisher.
    local map,x,y=observedTurnIn(id,nil,nil,nil,false,true)
    if map and ctx and (not blocked or map==ctx.id) then
        d,point=pointDistance(map,x,y,map==ctx.id and ctx or parent and map==parent.id and parent or nil)
        if d then return d,point end
    end
    if lookup and ctx and not blocked then
        map,x,y=resolveTurnInPoint(id,ctx.id,false,lookup)
        if map then
            d,point=pointDistance(map,x,y,map==ctx.id and ctx or parent and map==parent.id and parent or nil)
            if d or onlyZone and zoneID(map)~=onlyZone then return d,point end
        end
        -- A cross-checked endpoint can inform ranking without masquerading
        -- as a native GPS destination. Ignore ambiguous or wrong-faction rows.
        map,x,y=observedTurnIn(id,nil,nil,nil,"verified",true)
        if not map then map,x,y=observedTurnIn(id,nil,nil,nil,true,true) end
        if map then
            d=pointDistance(map,x,y,map==ctx.id and ctx or parent and map==parent.id and parent or nil)
            if d then return d,{awaitingNative=map==ctx.id or nil} end
        end
    end
    if onlyZone then
        -- A debounced log scan must not drop the same already-committed
        -- ready leg just because its direct chart vector is still nil.
        -- Other quests and every unproved receiver keep normal ranking.
        local t=id==focus and focusTurnIn and focusTurnIn.readyBody
        if t and ctx and ctx.id==onlyZone and onlyZone==t.map and not blocked then
            local px,py,goal=call(AT.GetFirstNativeReadyBodyOrigin,t)
            if goal then
                local w,pX,pY=worldPosition(t.map,px,py)
                if w==t.world then return (pX-t.wx)^2+(pY-t.wy)^2,focusTurnIn end
            end
        end
        -- At the end of ordinary ready-point evidence, an actually visible
        -- current finisher can establish proximity. Use an empty, tagged
        -- role rather than persisting any of the actor's moving coordinates.
        local known=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
        if isType(known,"table") and #known>=2 and #known<=16
            and ctx and ctx.id==onlyZone and not blocked and AT.db.showQuestRoute~=false
            and C_QuestLog==Q and C_Map==M and call(Q.IsOnQuest,id)==true
            and call(Q.ReadyForTurnIn,id)==true and call(IsIndoors)==false and call(IsInInstance)==false
            and call(InCombatLockdown)==false and call(UnitIsDeadOrGhost,"player")==false
            and not call(AT.GetWalkingTravelSuspension) then
            local m,x,y=liveMovingHandIn(id,onlyZone,ctx,true)
            if m==onlyZone and call(M.GetBestMapForUnit,"player")==onlyZone and C_QuestLog==Q and C_Map==M
                and call(Q.IsOnQuest,id)==true and call(Q.ReadyForTurnIn,id)==true
                and call(IsIndoors)==false and call(IsInInstance)==false and call(InCombatLockdown)==false
                and call(UnitIsDeadOrGhost,"player")==false and not call(AT.GetWalkingTravelSuspension) then
                local measured=pointDistance(m,x,y,ctx)
                if finite(measured) then return measured,{liveSight=true} end
            end
        end
        return
    end
    -- Native same-continent distance can describe a ready quest without a
    -- pin, unless the map still advertises it as an unfinished objective.
    -- No coordinates are inferred from this distance.
    local parentPOI=parent and parent.points and parent.points[id]
    if not blocked and field(poi,"inProgress")~=true and field(parentPOI,"inProgress")~=true then
        local native,localWorld=call(Q.GetDistanceSqToQuest,id)
        if finite(native) and native>0 and localWorld==true then return native,{},true end
    end
end

-- Require evidence about where the current objective is, not where it was
-- accepted. Prefer exact waypoint maps; GetQuestUiMapID is a fallback for
-- an incomplete quest when the client supplies only a numeric distance.
local function progressInZone(id,ctx,poi,parent,zone,ranking)
    if not zone or not ctx then return end
    local function localPOI(context,row,exact)
        if not context or not rankPOIOnMap(row,context.id) or field(row,"isQuestStart")==true
            or field(row,"inProgress")==false or not xyValid(field(row,"x"),field(row,"y")) then return false end
        if ranking and runtime.rankRetiredNativePoint(id,context.id,field(row,"x"),field(row,"y")) then return false end
        if not exact then return true end
        local actual=field(row,"uiMapID") or field(row,"mapID")
        return validID(actual) and zoneID(actual)==zone and field(row,"inProgress")==true
    end
    local up=parent and parent.points and parent.points[id]
    if localPOI(ctx,poi,true) or localPOI(parent,up,true) then return true end
    local map,x,y=call(Q.GetNextWaypoint,id)
    local destination=(not ranking or not runtime.rankRetiredNativePoint(id,map,x,y)) and validID(map) and xyValid(x,y) and zoneID(map)
    if destination then
        if destination==zone then return true end
        if zone==2548 and runtime.verifiedRivergladesWork and runtime.verifiedRivergladesWork(id,ctx,map) then return true end
        if zone==2548 and id==96067 and runtime.verifiedRivergladesEvent then
            local sx,sy=call(Q.GetNextWaypointForMap,id,ctx.id)
            if runtime.verifiedRivergladesEvent(id,ctx,map,sx,sy) then return true end
        end
        -- Only an already owned, signed route on the adjoining chart can
        -- justify a brief split between two otherwise authoritative APIs.
        if bridgeScopedAutoObjective and bridgeScopedAutoObjective(id,ctx,zone,map,x,y) then return true end
        return false
    end
    local known=zoneID(call(Q.GetQuestUiMapID,id,false))
    if known and known~=zone then
        if zone==2548 and runtime.verifiedRivergladesWork and runtime.verifiedRivergladesWork(id,ctx,known) then return true end
        return false
    end
    local function point(context,row)
        if not context then return false end
        local a,b=call(Q.GetNextWaypointForMap,id,context.id)
        return xyValid(a,b) and (not ranking or not runtime.rankRetiredNativePoint(id,context.id,a,b)) or localPOI(context,row,false)
    end
    if point(ctx,poi) or point(parent,up) then return true end
    -- A quest's acceptance/UI map is not its actual objective map when
    -- the current POI positively describes a transition or foreign zone.
    -- A fresh exact scoped/native point above can still establish locality.
    local function contradicts(context,row)
        if not context or not isType(row,"table") or field(row,"isQuestStart")==true
            or field(row,"inProgress")==false then return false end
        local ok,transition,ui,legacy=pcall(function()return row.isMapTransition,row.uiMapID,row.mapID end)
        if not (ok and ordinary(transition) and ordinary(ui) and ordinary(legacy)) then return true end
        if transition==true then return true end
        local actual=validID(ui) and ui or validID(legacy) and legacy
        local destination=actual and zoneID(actual)
        return destination~=nil and destination~=false and destination~=zone
    end
    if contradicts(ctx,poi) or contradicts(parent,up) then return false end
    if known then return true end
end

local function measureProximity(id,ctx,poi,parent,blocked,limit,forFocus)
    local task=call(GetTaskInfo,id)
    local blob=C_Minimap and call(C_Minimap.IsInsideQuestBlob,id)
    if not forFocus and (task==true or blob==true) then return 0,"inside" end
    if not blocked then
        local dist=distance(id,ctx,poi,forFocus)
        if parent and (not limit or not dist or dist>limit*limit) then
            local other=distance(id,parent,parent.points and parent.points[id],forFocus)
            if other and (not dist or other<dist) then dist=other end
        end
        if dist then return dist,limit and dist<=limit*limit and "near" or "outside" end
    end
    if task==true or blob==true then return 0,"inside" end
    if task==false or blob==false then return nil,"possible_exit" end
end

-- Read-only proximity query for Nexus Quest's visual highlights. It does
-- not change order, focus, watches, or the navigation destination.
local lastInsideByQuest={}
local function currentAreaPosition(ctx,parent)
    if not ctx then return end
    local world,x,y=getPlayerWorld(ctx)
    local usable=ctx
    local px,py=mapPlayer(usable)
    if not px and parent then usable=parent;px,py=mapPlayer(usable) end
    if px or world~=nil then
        return {world=world,x=x,y=y,map=px and usable.id,px=px and px*usable.w,py=py and py*usable.h}
    end
end
local function distanceFromAreaSample(a,b)
    if not a or not b then return end
    local dx,dy
    if a.world~=nil and b.world~=nil then
        if a.world~=b.world then return math.huge end
        dx,dy=a.x-b.x,a.y-b.y
    elseif a.map and a.map==b.map then
        dx,dy=a.px-b.px,a.py-b.py
    end
    if dx then return dx*dx+dy*dy end
end
function AT.SampleQuestAreas(ids,previous)
    local result={}
    if not Q then return result end
    local ctx,points,parent,blocked=proximityContext()
    for id in pairs(lastInsideByQuest) do if not ids[id] then lastInsideByQuest[id]=nil end end
    local position,checkedPosition
    local radius2=ENTER_YARDS^2+1e-6
    -- On a blocked chart without a local player projection there is
    -- no turn-in distance. Only an ordinary task/blob transition can
    -- affect this visual sample. Check readiness just for those rows.
    if blocked and not parent and (not ctx or not mapPlayer(ctx)) then
        for id in pairs(ids) do
            if validID(id) then
                lastInsideByQuest[id]=nil
                local _,area=measureProximity(id,ctx,points[id],nil,true)
                if area and (area~="possible_exit" or previous and previous[id]=="inside") and not completed(id) then
                    result[id]=area
                end
            end
        end
        return result
    end
    for id in pairs(ids) do
        if validID(id) then
            -- One readiness receipt for both the visual lease and its
            -- projection. Never reuse it across HUD samples or for routing.
            local ready=completed(id)
            if blocked or ready or call(Q.IsOnQuest,id)==false then lastInsideByQuest[id]=nil end
            if ready then
                local d=turnInDistance(id,ctx,points[id],parent,blocked)
                if d then result[id]=d<=ENTER_YARDS^2+1e-6 and "near" or "outside" end
            else
                local limit=not lastInsideByQuest[id] and previous and previous[id] and EXIT_YARDS or ENTER_YARDS
                local _,area=measureProximity(id,ctx,points[id],parent,blocked,limit)
                if not blocked and (area=="inside" or lastInsideByQuest[id]) then
                    if not checkedPosition then
                        checkedPosition=true
                        position=currentAreaPosition(ctx,parent)
                    end
                    if area=="inside" then
                        -- Save the last confirmed point inside the objective, not the
                        -- map pin (which can be hundreds of yards from its edge).
                        if position then lastInsideByQuest[id]=position end
                    else
                        local d=distanceFromAreaSample(lastInsideByQuest[id],position)
                        if d and d<=radius2 then area="near"
                        elseif d and area~="near" then area="outside" end
                        if d==math.huge then lastInsideByQuest[id]=nil end
                    end
                end
                if area~="possible_exit" or previous and previous[id]=="inside" then result[id]=area end
            end
        end
    end
    return result
end

local function snapshot(watchesOnly)
    local ids = {}
    if not watchesOnly then
        local shown = call(Q.GetNumQuestLogEntries)
        local size = finite(shown) and math.min(1000, math.max(0, shown)) or 0
        for i = 1, size do
            local info = call(Q.GetInfo, i)
            local id = field(info, "questID")
            if validID(id) and not field(info, "isHeader") and not field(info, "isHidden") then ids[id] = true end
        end
        if AT.GetCachedRankQuestIDs then
            for id in pairs(AT.GetCachedRankQuestIDs() or {}) do
                if validID(id) and call(Q.IsOnQuest,id)==true then ids[id]=true end
            end
        end
    end
    local watches = call(Q.GetNumQuestWatches)
    local count = finite(watches) and math.min(1000, math.max(0, watches)) or 0
    local watchedIDs = {}
    for i = 1, count do
        local id = call(Q.GetQuestIDForQuestWatchIndex, i)
        if validID(id) then
            ids[id] = true
            watchedIDs[#watchedIDs + 1] = id
        end
    end
    return ids, watchedIDs
end

local function activeQuest(id, ids)
    local isOnQuest = call(Q.IsOnQuest, id)
    if isOnQuest ~= nil then return isOnQuest == true end
    local index = call(Q.GetLogIndexForQuestID, id)
    return validID(index) or ids[id] == true
end

local function manualEligible(id, fromMap)
    if not Q or not AT.db or not AT.db.enabled or (not fromMap and not AT.db.questHUDEnabled)
        or not validID(id) or AT.IsQuestExcluded(id) then return false end

    local native=call(Q.IsOnQuest,id)
    if native==true then return true end
    local index=call(Q.GetLogIndexForQuestID,id)
    if validID(index) then
        if native==nil then return true end
        local current=call(Q.GetInfo,index)
        if field(current,"questID")==id and not field(current,"isHeader") and not field(current,"isHidden") then return true end
    end
    if native~=nil then return false end
    local shown=call(Q.GetNumQuestLogEntries)
    for i=1,finite(shown) and math.min(shown,1000) or 0 do
        local info=call(Q.GetInfo,i)
        if field(info,"questID")==id and not field(info,"isHeader") and not field(info,"isHidden") then return true end
    end
    return false
end
function AT.GetQuestHUDManualFocus()
    if manualEligible(manualHUDQuest,manualFromMap) then
        if manualWasReady or not completed(manualHUDQuest) then return manualHUDQuest end
        -- A deliberate HUD choice with automatic focus off remains owned
        -- until its actual native ready quest is handed in or abandoned.
        -- The recipient itself still requires a separate native proof.
        if AT.db.autoFocus==false and call(AT.CaptureCurrentDirectQuestOwner,manualHUDQuest,"hud",true) then
            return manualHUDQuest
        end
    end
end
local function retireCrossWalkForManual(id)
    local pending=runtime.zoneFirstWalk
    runtime.zoneArrival,runtime.zoneFirstWalk=nil,nil
    if pending and pending.quest==id and pending.char==AT.char and pending.db==AT.db then
        local ok,status,q,_,source=pcall(AT.GetQuestRouteStatus)
        if ok and ordinary(status) and status=="planning" and validID(q) and q==id and ordinary(source)
            and source==(pending.first and "nearby-turn-in" or "nearby")
            and (not pending.first or focusTurnIn and rawequal(pending.first,focusTurnIn.firstNativeReady)) then
            -- A not-yet-painted accelerated automatic job cannot become
            -- the path object published for this explicit same-ID choice.
            call(AT.CancelQuestWalking)
        end
    end
end

function AT.ToggleQuestHUDManualFocus(id)
    local releasedPickup
    if manualHUDQuest==id and validID(id) then
        retiringManual,manualHUDQuest,manualWasReady,manualFromMap,runtime.stockHUDInk=manualHUDQuest,nil,nil,nil,nil
    elseif manualEligible(id) then
        manualHUDQuest,manualWasReady,manualFromMap=id,completed(id),nil
        releasedPickup=call(AT.ReleaseLevelGuideJourneyPickup)==true
    else return false end
    runtime.stockHUDInk=nil
    retireCrossWalkForManual(id)
    AT.RefreshQuests(true)
    if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
    if releasedPickup and AT.RefreshWorldRoute then AT.RefreshWorldRoute() end
    return true
end

function AT.ResumeNearestQuestTracking()
    if not Q or not AT.db or not AT.db.enabled then return false end
    runtime.zoneArrival,runtime.zoneFirstWalk,runtime.stockHUDInk=nil,nil,nil
    runtime.autoRank,runtime.autoUnmeasured=nil,nil
    local order=trackingOrder()
    if order and #order>0 then AT.char.questOrderPaused=true end
    if manualHUDQuest then retiringManual=manualHUDQuest end
    manualHUDQuest,manualWasReady,manualFromMap,restoreMapQuestOnce,reassertMapQuestOnce=nil,nil,nil,nil,nil
    AT.db.autoFocus=true
    -- RefreshQuests defers native changes in combat or while a pin owns routing.
    AT.RefreshQuests(true)
    if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
    if AT.RefreshOptions then AT.RefreshOptions() end
    return true
end

-- Record actual map clicks separately from Blizzard's transient map details
-- selection; closing the map must not cancel explicit navigation.
-- Read-only scope used only to retire authenticated world-map pixels.
function AT.GetExplicitStockHUDTravelProof(id)
    local proof=runtime.stockHUDInk
    if proof and manualFromMap==true and manualHUDQuest==id
        and call(proof)==true and call(S and S.GetSuperTrackedQuestID)==id then return proof end
end

function AT.GetExplicitStockHUDInkProof(id)
    if not manualWasReady then return AT.GetExplicitStockHUDTravelProof(id) end
end

do
local function focusFromMap(id,stockProof,guide)
    if not manualEligible(id,true) then return false end
    runtime.stockHUDInk=isType(stockProof,"function") and stockProof or nil
    retireCrossWalkForManual(id)
    restoreMapQuestOnce=id
    local unchanged=manualHUDQuest==id and manualFromMap==true and AT.GetQuestHUDManualFocus()
    if not unchanged then manualHUDQuest,manualWasReady,manualFromMap=id,completed(id),guide or true end
    local releasedPickup=call(AT.ReleaseLevelGuideJourneyPickup)==true
    -- A repeat native click may have toggled this same quest off. Reapply
    -- this explicit user action once, not on every tracking refresh.
    reassertMapQuestOnce=unchanged and getSuper()==0 and id or nil
    if releasedPickup or not unchanged or reassertMapQuestOnce then AT.RefreshQuests(true) end
    if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
    if releasedPickup and AT.RefreshWorldRoute then AT.RefreshWorldRoute() end
    return true
end

function AT.FocusQuestFromWorldMap(id,stockProof)
    return focusFromMap(id,stockProof)
end
-- Only Level Guide receives this click handler. Ordinary manual focus,
-- OpenMap, a restored selection or a repeated map click cannot mint it.
local mapFocus=AT.FocusQuestFromWorldMap
function AT.TakeGuideObjectiveFocus()
    AT.TakeGuideObjectiveFocus=nil
    return function(id)
        if not rawequal(mapFocus,AT.FocusQuestFromWorldMap) then return false end
        local guide
        local version,build=call(GetBuildInfo)
        if version=="1.60.1" and (build=="71542" or build==71542)
            and call(M and M.GetBestMapForUnit,"player")==1453 then
            local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
            local selected=getSuper()
            local auto=selected==id and ownedSuper==id and focus==id and AT.db and AT.db.autoFocus==true
            local nav,kind=call(AT.GetQuestNavigationID)
            if owner==nil and finite(epoch) and call(M.HasUserWaypoint)==false and S and Q
                and (selected==0 and nav==nil or auto and nav==id and kind=="nearby") then
                guide={id=id,epoch=epoch,char=AT.char,db=AT.db,nonce={},
                    selected=S.GetSuperTrackedQuestID,tracking=S.IsSuperTrackingQuest,
                    best=M.GetBestMapForUnit,has=M.HasUserWaypoint,get=M.GetUserWaypoint,
                    clock=GetTime,guid=call(UnitGUID,"player"),generation=AT.GetSignedOverviewPinEpoch,
                    pose=UnitPosition,position=M.GetPlayerMapPosition,side=UnitFactionGroup,
                    on=Q.IsOnQuest,ready=Q.ReadyForTurnIn,failed=Q.IsFailed,
                    goal=Q.GetNextWaypoint,point=Q.GetNextWaypointForMap,objectives=Q.GetQuestObjectives}
            end
        end
        local ok=focusFromMap(id,nil,guide)
        if guide and manualFromMap==guide then AT.ReadGuideObjectiveFocus(id) end
        return ok
    end
end
-- The manual owner slot already expires on release, removal, replacement
-- and disable. A brief nil player chart can suspend an already routed
-- click, never create one. No token is returned without current map proof.
function AT.ReadGuideObjectiveFocus(id,prior)
    local r=manualFromMap
    if type(r)~="table" or r.id~=id then return end
    local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
    if manualHUDQuest==id and not manualWasReady and rawequal(r.char,AT.char) and rawequal(r.db,AT.db)
        and rawequal(mapFocus,AT.FocusQuestFromWorldMap) and rawequal(M,C_Map)
        and rawequal(Q,C_QuestLog) and rawequal(S,C_SuperTrack)
        and rawequal(r.selected,S.GetSuperTrackedQuestID) and rawequal(r.tracking,S.IsSuperTrackingQuest)
        and rawequal(r.goal,Q.GetNextWaypoint) and rawequal(r.point,Q.GetNextWaypointForMap)
        and rawequal(r.objectives,Q.GetQuestObjectives)
        and ordinary(owner) and owner==nil and finite(epoch) and epoch==r.epoch
        and getSuper()==id and call(S and S.IsSuperTrackingQuest)==true
        and call(Q and Q.IsOnQuest,id)==true and call(Q.ReadyForTurnIn,id)==false and call(Q.IsFailed,id)==false
        and manualFromMap==r then
        local ok,map=pcall(M.GetBestMapForUnit,"player")
        if ok and ordinary(map) and manualFromMap==r then
            if map==1453 and not r.gap then return r.nonce end
            -- The observer can name the exact click from the last certified
            -- path. A different chart, reader error or stale epoch ends it.
            if (map==nil and (r.gap or rawequal(prior,r.nonce)) or map==1453 and r.gap)
                and rawequal(r.best,M.GetBestMapForUnit) and rawequal(r.clock,GetTime)
                and rawequal(r.generation,AT.GetSignedOverviewPinEpoch)
                and rawequal(r.pose,UnitPosition) and rawequal(r.position,M.GetPlayerMapPosition)
                and rawequal(r.side,UnitFactionGroup) and rawequal(r.on,Q.IsOnQuest)
                and rawequal(r.ready,Q.ReadyForTurnIn) and rawequal(r.failed,Q.IsFailed)
                and rawequal(r.get,M.GetUserWaypoint) and rawequal(r.has,M.HasUserWaypoint)
                and isType(r.guid,"string") and r.guid~="" and r.guid==call(UnitGUID,"player")
                and call(UnitFactionGroup,"player")=="Alliance" and call(r.has)==false
                and AT.db and AT.db.enabled and AT.db.showQuestRoute~=false and AT.char and not AT.char.townServicePin
                and OpenMap==nil and OpenMapAPI==nil and MapWiseAPI==nil then
                local version,build=call(GetBuildInfo)
                local t=call(r.clock)
                local read,pin=pcall(r.get)
                if version=="1.60.1" and (build=="71542" or build==71542)
                    and read and ordinary(pin) and pin==nil and manualFromMap==r and finite(t)
                    and (not r.gap or t>=r.gap and t-r.gap<=3) then
                    if map==nil then r.gap=r.gap or t;return end
                    r.gap=nil
                    return r.nonce
                end
            end
        end
    end
    if manualFromMap==r then manualFromMap=true end
end
end

-- Stitched OpenMap pins only select Blizzard's quest when already watched.
-- Its addon avoids AddQuestWatch to prevent tainting the native tracker.
-- Keep only explicit NQT route intent here; OpenMap owns its native click.
function AT.FocusQuestFromOpenMap(id)
    if call(InCombatLockdown)~=false or not manualEligible(id,true) then return false end
    runtime.stockHUDInk=nil
    retireCrossWalkForManual(id)
    local previous=runtime.openMapObjectiveChoice
    if manualHUDQuest~=id or manualFromMap~="openmap" or not previous
        or not rawequal(previous.char,AT.char) or not rawequal(previous.db,AT.db) then
        runtime.openMapObjectiveChoice={quest=id,char=AT.char,db=AT.db}
    end
    manualHUDQuest,manualWasReady,manualFromMap=id,completed(id),"openmap"
    restoreMapQuestOnce,reassertMapQuestOnce=nil,nil
    local releasedPickup=call(AT.ReleaseLevelGuideJourneyPickup)==true
    call(AT.RefreshQuestRoute)
    if releasedPickup then call(AT.RefreshWorldRoute) end
    return true
end

-- This private receipt proves an actual explicit OpenMap quest choice.
-- It does not pick an objective or grant any stock supertracking rights.
function AT.CaptureExplicitOpenMapObjectiveScope(id)
    local choice=runtime.openMapObjectiveChoice
    if not choice or choice.quest~=id then return end
    local function current()
        local nav,source=AT.GetQuestNavigationID()
        return nav==id and source=="hud" and manualHUDQuest==id and manualFromMap=="openmap"
            and not manualWasReady and rawequal(runtime.openMapObjectiveChoice,choice)
            and rawequal(choice.char,AT.char) and rawequal(choice.db,AT.db)
            and rawequal(Q,C_QuestLog) and rawequal(M,C_Map)
            and call(Q.IsOnQuest,id)==true and call(Q.ReadyForTurnIn,id)==false
    end
    if current() then return current end
end

-- A native player supertrack may already drive a verified local walk when
-- Auto Focus is off. This receipt allows its draw only, not another choice.
function AT.CaptureOpenMapNativeSelectedScope(id,loadingTaxi)
    local db,char,log,maps,stock=AT.db,AT.char,C_QuestLog,C_Map,C_SuperTrack
    if not (validID(id) and db and char and log and maps and stock and db.autoFocus==false) then return end
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    local best=maps.GetBestMapForUnit
    local function cleanMissingMap()
        local ok,raw=pcall(best,"player")
        return ok and ordinary(raw) and raw==nil
    end
    local map=not loadingTaxi and call(best,"player")
    if not (build=="71139" or build=="71309" or build=="71346")
        or (side~="Alliance" and side~="Horde")
        or (loadingTaxi and not cleanMissingMap() or not loadingTaxi and not validID(map)) then return end
    local tracked,tracking,held,ready=stock.GetSuperTrackedQuestID,stock.IsSuperTrackingQuest,log.IsOnQuest,log.ReadyForTurnIn
    local function current()
        local q,source=AT.GetQuestNavigationID()
        local _,b=call(GetBuildInfo)
        return q==id and source=="selected" and ownedSuper~=id and b==build
            and rawequal(db,AT.db) and rawequal(char,AT.char) and db.enabled==true and db.autoFocus==false
            and db.showQuestRoute~=false and rawequal(log,C_QuestLog) and rawequal(log,Q)
            and rawequal(maps,C_Map) and rawequal(maps,M) and rawequal(stock,C_SuperTrack) and rawequal(stock,S)
            and rawequal(tracked,stock.GetSuperTrackedQuestID) and rawequal(tracking,stock.IsSuperTrackingQuest)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(held,log.IsOnQuest) and rawequal(ready,log.ReadyForTurnIn)
            and (loadingTaxi and cleanMissingMap() or not loadingTaxi and call(best,"player")==map)
            and call(UnitFactionGroup,"player")==side
            and call(tracked)==id and call(tracking)==true and call(held,id)==true and call(ready,id)==false
    end
    return current() and current or nil
end

-- A single manually watched native quest can already drive the ordinary
-- local walk with Auto Focus off, even without a supertracked quest.
-- This receipt observes the watch only. Selection/route ownership never changes.
function AT.CaptureOpenMapNativeWatchedScope(id)
    local db,char,log,maps,stock=AT.db,AT.char,C_QuestLog,C_Map,C_SuperTrack
    local types=field(Enum,"QuestWatchType")
    local manual=field(types,"Manual")
    if not (validID(id) and db and char and log and maps and stock
        and finite(manual) and db.autoFocus==false) then return end
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    local map=call(maps.GetBestMapForUnit,"player")
    if not (build=="71139" or build=="71309" or build=="71346")
        or (side~="Alliance" and side~="Horde") or not validID(map) then return end
    local count,index,watch=log.GetNumQuestWatches,log.GetQuestIDForQuestWatchIndex,log.GetQuestWatchType
    local tracked,tracking,anything,priority=stock.GetSuperTrackedQuestID,stock.IsSuperTrackingQuest,
        stock.IsSuperTrackingAnything,stock.GetHighestPrioritySuperTrackingType
    local best,held,ready=maps.GetBestMapForUnit,log.IsOnQuest,log.ReadyForTurnIn
    local function current()
        local _,b=call(GetBuildInfo)
        if b~=build or not (rawequal(db,AT.db) and rawequal(char,AT.char)
            and db.enabled==true and db.autoFocus==false and db.showQuestRoute~=false
            and rawequal(log,C_QuestLog) and rawequal(log,Q) and rawequal(maps,C_Map) and rawequal(maps,M)
            and rawequal(stock,C_SuperTrack) and rawequal(stock,S) and rawequal(types,field(Enum,"QuestWatchType"))
            and field(types,"Manual")==manual
            and rawequal(count,log.GetNumQuestWatches) and rawequal(index,log.GetQuestIDForQuestWatchIndex)
            and rawequal(watch,log.GetQuestWatchType)
            and rawequal(tracked,stock.GetSuperTrackedQuestID) and rawequal(tracking,stock.IsSuperTrackingQuest)
            and rawequal(anything,stock.IsSuperTrackingAnything) and rawequal(priority,stock.GetHighestPrioritySuperTrackingType)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(held,log.IsOnQuest) and rawequal(ready,log.ReadyForTurnIn)
            and ordinary(tracked) and type(tracked)=="function" and ordinary(priority) and type(priority)=="function"
            and not manualHUDQuest and not ownedWatch and not ownedSuper
            and call(UnitFactionGroup,"player")==side and call(best,"player")==map
            and call(count)==1 and call(index,1)==id and call(watch,id)==manual
            and call(held,id)==true and call(ready,id)==false
            and call(tracking)==false and call(anything)==false) then return false end
        -- A protected/throwing supertrack read is not an empty result.
        local ok,active=pcall(tracked)
        local read,kind=pcall(priority)
        return ok and ordinary(active) and (active==nil or active==0)
            and read and ordinary(kind) and kind==nil
    end
    return current() and current or nil
end

local function rejectsCensusFocus(ids)
    return focus and (AT.IsQuestExcluded(focus) or (completed(focus) and focus~=manualHUDQuest and not focusTurnIn)
        or not activeQuest(focus,ids))
end

local function cleanFocusBeforeRanking(db,ids,watchedIDs)
    if db.hideCompleted then
        for _, id in ipairs(watchedIDs) do
            if AT.ShouldHideCompletedQuest(id) then runtime.nativeWatchWrite(false,"RemoveQuestWatch",id) end
        end
    end
    if rejectsCensusFocus(ids) then
        -- Leave a qualifying completed watch alone if that option is disabled.
        if not db.hideCompleted and completed(focus) then ownedWatch = nil end
        release()
    end
end

-- A short, ordinary native chart-read gap must not tear down an already
-- measured automatic watch. Capture the body/readers together only on a
-- real successful mainland census; this is private ownership, never a
-- saved distance, inferred chart, stale geometry or arrival permission.
function runtime.rankChartPhase()
    return call(IsInInstance)==false and call(UnitOnTaxi,"player")==false
        and call(IsFlying)==false and call(IsSwimming)==false
        and call(UnitInVehicle,"player")==false and call(UnitIsDeadOrGhost,"player")==false
end

function runtime.captureRankChart(rank,ctx,row,infoReader)
    local version,build=call(GetBuildInfo)
    if not (rank.measured and ctx and ctx.id==rank.area and validID(ctx.id)
        and version=="1.60.1" and (build=="71619" or build==71619)
        and Q and M and S and Q==C_QuestLog and M==C_Map and S==C_SuperTrack
        and runtime.rankChartPhase() and call(Q.IsOnQuest,rank.quest)==true
        and watched(rank.quest) and getSuper()==rank.quest and call(S.IsSuperTrackingQuest)==true) then return end
    local parent=field(row,"parentMapID")
    if not rawequal(infoReader,M.GetMapInfo) or field(row,"mapID")~=ctx.id or field(row,"mapType")~=3
        or (parent~=1414 and parent~=1415) or ctx.id>=1453 and ctx.id<=1458 then return end
    local side,guid=call(UnitFactionGroup,"player"),call(UnitGUID,"player")
    local now=call(GetTime)
    local w,x,y=getPlayerWorld(ctx)
    local position,project,vector=ctx.worldPositionRead,ctx.worldProjectRead,ctx.worldVectorRead
    local best,info,body=M.GetBestMapForUnit,M.GetMapInfo,UnitPosition
    if not (type(position)=="function" and type(project)=="function" and type(vector)=="function"
        and rawequal(position,M.GetPlayerMapPosition) and rawequal(project,M.GetWorldPosFromMapPos)
        and rawequal(vector,CreateVector2D)) then return end
    local ok,X,Y,Z,W=pcall(body,"player")
    local ready=call(Q.ReadyForTurnIn,rank.quest)
    if not (ok and finite(now) and finite(w) and finite(x) and finite(y)
        and finite(X) and finite(Y) and finite(Z) and Z~=0 and finite(W) and W==w
        and (W==0 and parent==1415 or W==1 and parent==1414)
        and (X-x)^2+(Y-y)^2<=1 and type(guid)=="string" and guid~=""
        and (side=="Horde" or side=="Alliance") and call(best,"player")==ctx.id
        and rawequal(best,M.GetBestMapForUnit) and rawequal(info,M.GetMapInfo) and rawequal(body,UnitPosition)
        and rawequal(position,M.GetPlayerMapPosition) and rawequal(project,M.GetWorldPosFromMapPos)
        and rawequal(vector,CreateVector2D)
        and (ready==true or ready==1 or ready==false or ready==0)
        and (ready==true or ready==1)==rank.ready and completed(rank.quest)==rank.ready) then return end
    return {at=now,raw=ctx.id,parent=parent,w=W,x=X,y=Y,z=Z,side=side,guid=guid,version=version,build=build,
        maps=M,log=Q,stock=S,best=best,info=info,position=position,
        project=project,vector=vector,inverse=M.GetMapPosFromWorldPos,body=body,
        poi=Q.GetQuestsOnMap,general=Q.GetNextWaypoint,scoped=Q.GetNextWaypointForMap,
        held=Q.IsOnQuest,ready=Q.ReadyForTurnIn,complete=Q.IsComplete,
        watch=Q.GetQuestWatchType,tracked=S.GetSuperTrackedQuestID,tracking=S.IsSuperTrackingQuest,
        ownedWatch=ownedWatch,ownedSuper=ownedSuper}
end

function runtime.holdRankChartGap(rank)
    local t=rank and rank.chart
    if not (t and rank.quest==focus and rank.area==autoFocusArea and rank.measured
        and not focusFromOrder and not manualHUDQuest and not retiringManual
        and rawequal(rank.owner,AT.char) and rawequal(rank.settings,AT.db)
        and rawequal(t.maps,M) and rawequal(M,C_Map) and rawequal(t.log,Q) and rawequal(Q,C_QuestLog)
        and rawequal(t.stock,S) and rawequal(S,C_SuperTrack)
        and rawequal(t.best,M.GetBestMapForUnit) and rawequal(t.info,M.GetMapInfo)
        and rawequal(t.position,M.GetPlayerMapPosition) and rawequal(t.project,M.GetWorldPosFromMapPos)
        and rawequal(t.inverse,M.GetMapPosFromWorldPos) and rawequal(t.vector,CreateVector2D) and rawequal(t.body,UnitPosition)
        and rawequal(t.poi,Q.GetQuestsOnMap) and rawequal(t.general,Q.GetNextWaypoint)
        and rawequal(t.scoped,Q.GetNextWaypointForMap) and rawequal(t.held,Q.IsOnQuest)
        and rawequal(t.ready,Q.ReadyForTurnIn) and rawequal(t.complete,Q.IsComplete)
        and rawequal(t.watch,Q.GetQuestWatchType) and rawequal(t.tracked,S.GetSuperTrackedQuestID)
        and rawequal(t.tracking,S.IsSuperTrackingQuest) and t.ownedWatch==ownedWatch and t.ownedSuper==ownedSuper
        and call(UnitGUID,"player")==t.guid and call(UnitFactionGroup,"player")==t.side
        and runtime.rankChartPhase() and call(t.held,focus)==true and watched(focus)
        and getSuper()==focus and call(t.tracking)==true
        and not AT.IsQuestExcluded(focus) and not runtime.questRouteBlocked(focus)) then return false end
    local version,build=call(GetBuildInfo)
    local ready=call(t.ready,focus)
    if version~=t.version or build~=t.build
        or not (ready==true or ready==1 or ready==false or ready==0)
        or (ready==true or ready==1)~=rank.ready or completed(focus)~=rank.ready then return false end
    local function cleanGap()
        local ok,raw=pcall(t.best,"player")
        if not ok or not ordinary(raw) then return false end
        if raw==nil then return true end
        if raw~=t.raw then return false end
        -- Only ordinary nil metadata for the same native chart is such a
        -- gap. A foreign chart, instance or protected answer is not nil.
        local read,info=pcall(t.info,raw)
        if not read or not ordinary(info) then return false end
        if info==nil then return true end
        -- If the same chart settled between the census and this check,
        -- keep only the private watch until a fresh census can measure it.
        return field(info,"mapID")==t.raw and field(info,"mapType")==3
            and field(info,"parentMapID")==t.parent
    end
    if not cleanGap() then return false end
    local ok,x,y,z,w=pcall(t.body,"player")
    local now=call(GetTime)
    if not (ok and finite(now) and finite(x) and finite(y) and finite(z) and z~=0 and finite(w)
        and w==t.w and (x-t.x)^2+(y-t.y)^2<=30^2 and math.abs(z-t.z)<=8
        and cleanGap() and call(t.held,focus)==true and getSuper()==focus and runtime.rankChartPhase()) then return false end
    local gap=runtime.autoUnmeasured
    if not gap or gap.receipt~=rank then
        if now<t.at or now-t.at>2 then return false end
        gap={receipt=rank,at=now};runtime.autoUnmeasured=gap
    end
    if now>=gap.at and now-gap.at<=1.75 then gap.chart=true;return true end
    return false
end

-- The route painter can encounter a clean chart gap before the next
-- 1.5-second ranking pulse. Retain only the existing private watch receipt.
-- This is not a walking navigation ID, never an endpoint or drawing right.
function AT.GetAutomaticChartGapRouteOwner()
    local db,rank=AT.db,runtime.autoRank
    local t=rank and rank.chart
    if not (db and db.enabled==true and db.autoFocus==true and db.showQuestRoute~=false and t
        and rawequal(rank.owner,AT.char) and rawequal(rank.settings,db)
        and rawequal(t.maps,C_Map) and rawequal(t.maps,M) and rawequal(t.best,M.GetBestMapForUnit)
        and rawequal(t.info,M.GetMapInfo)
        and call(AT.HasPriorityWaypoint)==false and not validID(call(AT.GetLevelGuideRoutePoint))) then return end
    local gap=runtime.autoUnmeasured
    if not (gap and gap.chart and gap.receipt==rank) then
        -- Only the actual clean nil observation can begin this receipt.
        -- A late positive same-chart answer may maintain it, not create it.
        local ok,raw=pcall(t.best,"player")
        if not ok or not ordinary(raw) then return end
        if raw~=nil then
            if raw~=t.raw then return end
            local read,info=pcall(t.info,raw)
            if not read or not ordinary(info) or info~=nil then return end
        end
    end
    if runtime.holdRankChartGap(rank) then
        return rank.quest,rank.ready and "nearby-turn-in" or "nearby",rank
    end
end

function runtime.pauseFlightCensus()
    local version,build=call(GetBuildInfo)
    return version=="1.60.1" and (build=="71619" or build==71619)
        and (call(UnitOnTaxi,"player")==true or call(IsFlying)==true)
end

local function run(early)
    if not runtime.autoWorldAllowed() then return end
    local db = AT.db
    local reassertMapQuest=reassertMapQuestOnce
    if not db or not Q or not runtime.nativeWatchAllowed() or not runtime.drainRetiredWatch() or not runtime.drainOldWatch() then return end
    if not early then
        runtime.autoAlternate,reassertMapQuestOnce=nil,nil
    elseif not earlyCensusScope(early) then return false end
    if not db.enabled then manualHUDQuest,manualWasReady,retiringManual,manualFromMap,runtime.stockHUDInk=nil,nil,nil,nil,nil; release(); return end
    local order=AT.char and AT.char.trackingOrder
    if db.autoFocus~=true and focus and not manualHUDQuest and not focusFromOrder then
        release()
    end
    if db.autoFocus~=true and db.hideCompleted~=true and not focus and not manualHUDQuest and not retiringManual
        and (type(order)~="table" or #order==0) then return end
    local hasWaypoint=AT.HasPriorityWaypoint or AT.GetSelectedUserWaypoint
    if hasWaypoint and hasWaypoint() then
        runtime.autoFallback,runtime.autoRank,runtime.autoUnmeasured=nil,nil,nil;return
    end
    if AT.GetLevelGuideRoutePoint and call(AT.GetLevelGuideRoutePoint) then
        runtime.autoFallback,runtime.autoRank,runtime.autoUnmeasured=nil,nil,nil;return
    end
    if manualHUDQuest and not AT.GetQuestHUDManualFocus() then
        retiringManual,manualHUDQuest,manualWasReady,manualFromMap,runtime.stockHUDInk=manualHUDQuest,nil,nil,nil,nil
    end
    -- An automatic proximity census has no walking destination to rank
    -- on a positively observed taxi. Preserve explicit manual/order work
    -- and defer automatic cleanup/ranking until the native ride ends.
    if not early and db.autoFocus==true and not manualHUDQuest and not retiringManual and not focusFromOrder
        and (order==nil or type(order)=="table" and next(order)==nil)
        and runtime.pauseFlightCensus() then return end
    -- Ready cleanup consults only native watches. When there is no focus
    -- or ordered work, do not rescan the full log or the Nexus Quest cache.
    local watchesOnly=not early and db.autoFocus==false and db.hideCompleted==true
        and not (focus or ownedWatch or ownedSuper or focusFromOrder or manualHUDQuest or retiringManual)
        and (order==nil or type(order)=="table" and next(order)==nil)
    local ids, watchedIDs = snapshot(watchesOnly)
    if not early then cleanFocusBeforeRanking(db,ids,watchedIDs) end
    if retiringManual then
        if focus==retiringManual and focus~=manualHUDQuest then release() end
        retiringManual=nil
    end
    if manualHUDQuest then
        if manualFromMap=="openmap" then return end
        local sameManual=focus==manualHUDQuest
        if not sameManual then acquire(manualHUDQuest) end
        if focus==manualHUDQuest then
            focusTurnIn=nil
            if focusFromOrder then focusFromOrder=nil;save() end
            if sameManual then runtime.retryOwnedSuper(focus) end
            if S and manualFromMap then
                local selected=getSuper()
                if reassertMapQuest==focus and selected==0 then
                    if runtime.nativeWatchWrite(true,"SetSuperTrackedQuestID",focus) then selected=getSuper()
                    else reassertMapQuestOnce=focus end
                end
                -- Native map close can clear its selection. Restore it once;
                -- never fight another consumer of native tracking on a timer.
                if restoreMapQuestOnce==focus and call(WorldMapFrame and WorldMapFrame.IsShown,WorldMapFrame)~=true then
                    if selected~=0 then restoreMapQuestOnce=nil
                    elseif runtime.nativeWatchWrite(true,"SetSuperTrackedQuestID",focus) then restoreMapQuestOnce=nil;selected=getSuper() end
                end
                if selected==focus and ownedSuper~=focus then ownedSuper=focus;save() end
            end
        end
        -- Explicit intent remains the GPS destination even when a full
        -- native watch list or combat temporarily prevents adding a watch.
        return
    end
    local ordered = not early and nextOrderedQuest()
    if ordered then
        if focus == ordered then
            runtime.retryOwnedSuper(focus)
            if not focusFromOrder then focusFromOrder = true; save() end
        elseif acquire(ordered) then
            focusFromOrder = true
            save()
        end
        -- An ordered head remains prioritized out of range, without POIs,
        -- or while the native tracker cannot add another watch.
        return
    elseif focusFromOrder then
        release()
    end
    if not db.autoFocus then release(); return end
    local ctx,poiByID,parent,blocked,chartGap=proximityContext()
    local currentZone,zoneGap,zoneRow,zoneReader
    if not blocked and ctx then currentZone,zoneGap,zoneRow,zoneReader=zoneID(ctx.id) end
    chartGap=chartGap or zoneGap
    if not early and chartGap and not currentZone and runtime.autoRank and runtime.autoRank.chart then
        -- A single blank native chart read can settle immediately. Run
        -- only one fresh ordinary census context before holding the old
        -- watch; never substitute the historical map for the live one.
        ctx,poiByID,parent,blocked,chartGap=proximityContext()
        currentZone,zoneGap,zoneRow,zoneReader=nil,nil,nil,nil
        if not blocked and ctx then currentZone,zoneGap,zoneRow,zoneReader=zoneID(ctx.id) end
        chartGap=chartGap or zoneGap
    end
    for id in pairs(poiByID) do
        if activeQuest(id,ids) then ids[id]=true end
    end
    local best,bestDist,bestTurnIn,areaFallback
    -- Logs and POI lists do not settle atomically after combat or loot.
    -- Include the current quest only on affirmative native held evidence;
    -- no cached quest, route target or historical position is introduced.
    if not early and validID(focus) and call(Q.IsOnQuest,focus)==true then ids[focus]=true end
    local rankReceipt=runtime.autoRank
    if not early and chartGap and not currentZone and rankReceipt and rankReceipt.quest==focus
        and call(AT.CanHoldCurrentMinimapQuestInk,focus,rankReceipt.area)==true then
        -- Existing same-owner renderer proof can defer this unmeasured
        -- census without choosing another quest or writing a native watch.
        -- No new geometry or ordinary navigation ID is supplied.
        return true
    end
    if not early and chartGap and not currentZone and runtime.holdRankChartGap(rankReceipt) then
        -- Watch ownership stays private; GetQuestNavigationID already
        -- withholds the route while this unmeasured receipt is present.
        return true
    end
    local rankOwner=not early and rankReceipt and rawequal(rankReceipt.owner,AT.char)
        and rawequal(rankReceipt.settings,db) and rankReceipt.quest==focus
        and currentZone and rankReceipt.area==currentZone and autoFocusArea==currentZone
        and not focusFromOrder and not manualHUDQuest
    local currentDist,currentTurnIn,currentLocal,currentMeasured
    local currentReady
    local resumeWorld
    if early then
        if not (ctx and ctx.id==currentZone and currentZone==early.map) then return false end
        local w,x,y=getPlayerWorld(ctx)
        local px,py=mapPlayer(ctx)
        local ok,bx,by,bz,bw=pcall(UnitPosition,"player")
        if not (ok and finite(w) and finite(bx) and finite(by) and finite(bz) and finite(bw)
            and bw==w and (x-bx)^2+(y-by)^2<=.10^2 and xyValid(px,py)
            and call(AT.IsRecoveredWaypointOriginGround,{map=currentZone,x=px,y=py},bw,bx,by,bz)==true
            and (not early.cross or bw==early.world and crossArrivalRoundTrip(early,bw,currentZone,x,y,px,py))) then return false end
        resumeWorld=bw
    end
    local mapLists,remaining={},24
    if ctx then mapLists[ctx.id]=ctx.points or false end
    if parent then mapLists[parent.id]=parent.list or false end
    local function lookup(map)
        if mapLists[map]==nil and remaining>0 then
            remaining=remaining-1
            mapLists[map]=call(Q.GetQuestsOnMap,map) or false
        end
        return mapLists[map]
    end
    local rankFocus=(early or rankOwner) and focus or nil
    if early and rejectsCensusFocus(ids) then rankFocus=nil end
    local function nearer(id,d,other,otherDistance)
        return not otherDistance or d<otherDistance or d==otherDistance and (id==rankFocus or other~=rankFocus and id<other)
    end
    local function consider(id,d,point)
        if not finite(d) or d<0 then return end
        if id==rankFocus then currentDist,currentTurnIn,currentMeasured=d,point,true end
        if nearer(id,d,best,bestDist) then best,bestDist,bestTurnIn=id,d,point end
    end
    for id in pairs(ids) do
        if not AT.IsQuestExcluded(id) and not runtime.questRouteBlocked(id) and activeQuest(id,ids) then
            local d,turnIn
            local ready=completed(id)
            local unknownReady=false
            if rankOwner and id==rankFocus and rankReceipt.ready and not ready then
                local native,state=call(Q.ReadyForTurnIn,id),call(Q.IsComplete,id)
                local idx=call(Q.GetLogIndexForQuestID,id)
                local info=validID(idx) and call(Q.GetInfo,idx)
                local logState
                if field(info,"questID")==id then logState=field(info,"isComplete") end
                unknownReady=native~=false and native~=0 and state~=false and state~=0
                    and logState~=false and logState~=0
            end
            if id==rankFocus then currentReady=ready or unknownReady end
            if unknownReady then
                -- A prior ready phase is not an unfinished objective just
                -- because all current completion readers dropped out.
                -- It supplies no distance or route until they settle.
            elseif ready then
                if currentZone and activeQuest(id,ids) then
                    d,turnIn=turnInDistance(id,ctx,poiByID[id],parent,blocked,lookup,currentZone)
                    consider(id,d,turnIn)
                end
            else
                local localObjective=progressInZone(id,ctx,poiByID[id],parent,currentZone,true)
                if id==rankFocus then currentLocal=localObjective end
                local dist,how=measureProximity(id,ctx,poiByID[id],parent,blocked or not localObjective,nil,true)
                if how=="inside" and localObjective~=false then
                    -- Being inside a broad objective area is not a measured
                    -- zero-yard route and must not outrank a measured hand-in.
                    if not areaFallback or id==rankFocus or areaFallback~=rankFocus and id<areaFallback then areaFallback=id end
                elseif localObjective then
                    consider(id,dist)
                end
            end
        end
    end

    best=best or areaFallback
    -- Compare distances in the same live yard coordinate system. An
    -- exact first selection is always the nearest eligible quest. For an
    -- already-owned, still-measurable quest, small differences at the
    -- crossover boundary are native position jitter, not a new route
    -- request. A materially nearer candidate wins immediately.
    if rankOwner and rankReceipt.ready==(currentReady==true) and currentMeasured
        and best and best~=rankFocus and finite(bestDist) then
        local oldYards,newYards=math.sqrt(currentDist),math.sqrt(bestDist)
        -- 4 yards at nearby objectives, capped at 12 yards for long trips.
        -- Very close objectives use a proportionate 25% floor instead:
        -- standing almost on another objective must still win.
        local margin=math.min(oldYards*.25,math.max(4,math.min(12,oldYards*.05)))
        if oldYards-newYards<margin then
            best,bestDist,bestTurnIn=rankFocus,currentDist,currentTurnIn
        end
    end
    -- If the prior current local quest is positively still held but its
    -- native POI/distance temporarily disappears, don't thrash to another
    -- quest and back. Keep only the watch/ID over one short scan window;
    -- explicitly suppress route publication until fresh measurement
    -- returns. A broad-area fallback for this same owner is still not
    -- a fresh measured route: do not replace its measured receipt on
    -- the first gap pulse. No saved distance or historical point is used. A proven
    -- foreign objective, phase change, exclusion, removal, owner/zone
    -- change, or expired window releases normal nearest selection.
    local samePhase=rankReceipt and rankReceipt.ready==(currentReady==true)
    if rankOwner and rankReceipt.measured and samePhase and not currentMeasured and currentLocal~=false
        and call(Q.IsOnQuest,rankFocus)==true and not AT.IsQuestExcluded(rankFocus)
        and not runtime.questRouteBlocked(rankFocus) then
        local now=call(GetTime)
        if finite(now) then
            local gap=runtime.autoUnmeasured
            if not gap or gap.receipt~=rankReceipt then
                gap={receipt=rankReceipt,at=now};runtime.autoUnmeasured=gap
            end
            if now>=gap.at and (now-gap.at<=1.75
                or call(AT.CanHoldCurrentMinimapQuestInk,rankFocus,currentZone)==true) then
                -- Preserve only the current privately owned display lease.
                -- No rank distance is invented and navigation remains nil;
                -- a new measured/changed owner uses ordinary arbitration.
                return true
            end
        end
    end
    if not early then runtime.autoUnmeasured=nil end
    local payoutPoint
    if early then
        if early.paid then
            -- A payout may only bring forward the ordinary winning ready
            -- route, never an alternate, new pickup or approximate hand-in.
            if not (best and best~=early.quest and bestTurnIn and bestTurnIn[1]==currentZone
                and finite(bestDist) and not bestTurnIn.liveSight) then return false end
            local gx,gy=readPaidSuccessorPoint(early,best,ctx.points)
            if not (gx and gx==bestTurnIn[2] and gy==bestTurnIn[3]) then return false end
            local w,wx,wy=worldPosition(currentZone,gx,gy)
            local _,x,y=getPlayerWorld(ctx)
            local _,ox,oy=worldPosition(currentZone,early.point[2],early.point[3])
            if w~=resumeWorld or (ox-x)^2+(oy-y)^2>8^2
                or not crossArrivalRoundTrip(early,w,currentZone,wx,wy,gx,gy)
                or not call(AT.IsBundledColdOutdoorPin,{map=currentZone,x=gx,y=gy},w)
                or not earlyCensusScope(early) then return false end
            payoutPoint={quest=best,map=currentZone,side=early.side,build=early.build,owner=early.owner,db=db,
                paid=early,poi=Q.GetQuestsOnMap,ready=Q.ReadyForTurnIn,tracked=S.GetSuperTrackedQuestID,
                chart=M.GetBestMapForUnit,point=bestTurnIn,x=gx,y=gy,world=w,wx=wx,wy=wy}
        else
            -- Advance only the same ordinary winner and verify its exact native
            -- pending objective before any focus/watch cleanup or acquisition.
            if not (best and best~=(early.cross and early.old.quest or focus) and not bestTurnIn and finite(bestDist)
                and call(Q.ReadyForTurnIn,best)==false) then return false end
            local target=readPairedOutdoorObjective(best,currentZone,ctx.points)
            if not (target and call(AT.IsBundledColdOutdoorPin,target,resumeWorld)==true
                and earlyCensusScope(early)) then return false end
            if early.cross then
                local w,x,y=worldPosition(target.map,target.x,target.y)
                if w~=resumeWorld or not crossArrivalRoundTrip(early,w,target.map,x,y,target.x,target.y) then return false end
            end
        end
        runtime.autoAlternate,runtime.autoUnmeasured=nil,nil
        cleanFocusBeforeRanking(db,ids,watchedIDs)
    end
    if best then
        runtime.zoneArrival=nil
        local first=best==focus and focusTurnIn and focusTurnIn.firstNativeReady
        local sameFocus=best==focus
        if sameFocus or acquire(best,bestTurnIn) then
            if sameFocus then runtime.retryOwnedSuper(focus) end
            -- A normal nearby scan can reconstruct the same ready point
            -- before its first signed path has actually been published.
            local now=first and first.paid and call(GetTime)
            if first and first.owner==AT.char and first.db==db and bestTurnIn
                and (not first.paid or finite(now) and now>=first.paid.at and now-first.paid.at<=.35)
                and bestTurnIn[1]==first.map and bestTurnIn[2]==first.x and bestTurnIn[3]==first.y then
                bestTurnIn.firstNativeReady,first.point=first,bestTurnIn
            end
            focusTurnIn=bestTurnIn
            if bestTurnIn and (bestTurnIn[1] or bestTurnIn.awaitingNative or bestTurnIn.liveSight) then
                -- A late event must not give a cached role to another character/settings owner.
                bestTurnIn.autoRouteOwner,bestTurnIn.autoRouteSettings=AT.char,db
            end
            if payoutPoint then
                bestTurnIn.firstNativeReady=payoutPoint
                early.next=payoutPoint
            end
            autoFocusArea=currentZone or ctx and ctx.id
            noteNear(best,ctx,bestDist)
            -- The route solver may try another path to this quest, but
            -- inability to find a walking path is not proof another quest
            -- is nearer. Keep ownership on the nearest ranked quest;
            -- route fallback/bearing handles its unwalkable destination.
            runtime.autoAlternate,runtime.autoFallback=nil,nil
            local rank={quest=best,area=autoFocusArea,ready=bestTurnIn~=nil,
                measured=finite(bestDist),owner=AT.char,settings=db}
            -- A fresh numeric census is not a new native route owner.
            -- Preserve only the renderer-only lineage through consecutive
            -- positively measured unfinished censuses of the exact same
            -- nearby focus. The renderer separately proves goal, body,
            -- floor, provider and all current native owner identities.
            if rank.measured and not rank.ready then
                if rankOwner and sameFocus and runtime.autoRank==rankReceipt
                    and rankReceipt.measured and not rankReceipt.ready
                    and rankReceipt.quest==rank.quest and rankReceipt.area==rank.area
                    and rankReceipt.owner==rank.owner and rankReceipt.settings==rank.settings then
                    rank.inkLineage=rankReceipt.inkLineage
                end
                rank.inkLineage=rank.inkLineage or {}
            end
            rank.chart=runtime.captureRankChart(rank,ctx,zoneRow,zoneReader)
            runtime.autoRank=rank
        end
    elseif focus then
        local crossing=runtime.zoneArrival
        local empty=not early and crossing and not crossing.empty and currentZone==crossing.map
            and focus==crossing.old.quest and crossArrivalScene(crossing,false)
        release()
        -- Only this ordinary empty initial census can make a witnessed
        -- crossing eligible for the first late objective packet.
        if empty and crossArrivalScene(crossing,true) then
            crossing.empty=true
            runtime.zoneArrival=crossing
        end
    end
    return true
end

-- A single explicit stock watch is an owner, not an automatic-nearest
-- candidate. Current ordinary mainland native evidence may preserve it
-- across a zone boundary without moving the player's stock selection.
function AT.CaptureCurrentManualWatchOwner(id,wantReady)
    local readyPhase=wantReady==true
    if readyPhase and not AT.GetCurrentOrdinaryReadyMainland() then return end
    local db,char,log,maps,stock=AT.db,AT.char,C_QuestLog,C_Map,C_SuperTrack
    local types=field(Enum,"QuestWatchType")
    local manual=field(types,"Manual")
    if not (validID(id) and type(db)=="table" and type(char)=="table" and log==Q and maps==M and stock==S
        and finite(manual) and db.enabled==true and db.autoFocus==false) then return end
    local version,build=call(GetBuildInfo)
    local side,guid=call(UnitFactionGroup,"player"),call(UnitGUID,"player")
    local map=call(maps.GetBestMapForUnit,"player")
    if not (version=="1.60.1" and (build=="71542" or build==71542 or build=="71619" or build==71619)
        and (side=="Alliance" or side=="Horde") and type(guid)=="string" and guid~="" and validID(map)) then return end
    local count,index,watch=log.GetNumQuestWatches,log.GetQuestIDForQuestWatchIndex,log.GetQuestWatchType
    local tracked,tracking=stock.GetSuperTrackedQuestID,stock.IsSuperTrackingQuest
    local anything,priority=stock.IsSuperTrackingAnything,stock.GetHighestPrioritySuperTrackingType
    local best,held,ready,failed,disabled=maps.GetBestMapForUnit,log.IsOnQuest,log.ReadyForTurnIn,log.IsFailed,log.IsQuestDisabledForSession
    local rowIndex,rowInfo=log.GetLogIndexForQuestID,log.GetInfo
    local slot=call(rowIndex,id)
    local row=validID(slot) and slot<=128 and call(rowInfo,slot)
    local title=field(row,"title")
    if not (type(title)=="string" and title~="" and type(tracked)=="function") then return end
    local function current()
        local v,b=call(GetBuildInfo)
        if v~=version or b~=build or not (rawequal(db,AT.db) and rawequal(char,AT.char)
            and db.enabled==true and db.autoFocus==false and db.showQuestRoute~=false
            and rawequal(log,C_QuestLog) and rawequal(log,Q) and rawequal(maps,C_Map) and rawequal(maps,M)
            and rawequal(stock,C_SuperTrack) and rawequal(stock,S) and rawequal(types,field(Enum,"QuestWatchType"))
            and field(types,"Manual")==manual
            and rawequal(count,log.GetNumQuestWatches) and rawequal(index,log.GetQuestIDForQuestWatchIndex)
            and rawequal(watch,log.GetQuestWatchType) and rawequal(tracked,stock.GetSuperTrackedQuestID)
            and rawequal(tracking,stock.IsSuperTrackingQuest) and rawequal(best,maps.GetBestMapForUnit)
            and rawequal(anything,stock.IsSuperTrackingAnything) and rawequal(priority,stock.GetHighestPrioritySuperTrackingType)
            and (anything==nil or call(anything)==false)
            and rawequal(held,log.IsOnQuest) and rawequal(ready,log.ReadyForTurnIn)
            and rawequal(failed,log.IsFailed) and rawequal(disabled,log.IsQuestDisabledForSession)
            and rawequal(rowIndex,log.GetLogIndexForQuestID) and rawequal(rowInfo,log.GetInfo)
            and not manualHUDQuest and not ownedWatch and not ownedSuper and not AT.IsQuestExcluded(id)
            and call(UnitFactionGroup,"player")==side and call(UnitGUID,"player")==guid and call(best,"player")==map
            and call(count)==1 and call(index,1)==id and call(watch,id)==manual
            and call(held,id)==true and call(ready,id)==readyPhase and call(failed,id)==false
            and call(disabled,id)==false and call(tracking)==false and call(rowIndex,id)==slot
            and call(maps.HasUserWaypoint)==false and call(IsInInstance)==false) then return false end
        local entry=call(rowInfo,slot)
        if not (field(entry,"questID")==id and field(entry,"title")==title and field(entry,"isHeader")==false
            and field(entry,"isHidden")==false and field(entry,"isTask")==false
            and ordinary(entry.questLogIndex) and (entry.questLogIndex==nil or entry.questLogIndex==slot)) then return false end
        local ok,active=pcall(tracked)
        if not (ok and ordinary(active) and (active==nil or active==0)) then return false end
        if priority~=nil then
            local read,kind=pcall(priority)
            if not (read and ordinary(kind) and kind==nil) then return false end
        end
        return true
    end
    return current() and current or nil
end
-- Explicit HUD or selected native ownership for an already observed
-- exact quest objective handoff. This does not establish a destination.
function AT.CaptureCurrentDirectQuestOwner(id,source,wantReady)
    local readyPhase=wantReady==true
    if readyPhase and not AT.GetCurrentOrdinaryReadyMainland() then return end
    if source=="watched" then return AT.CaptureCurrentManualWatchOwner(id,readyPhase) end
    if source=="order" and readyPhase then
        local db,char,log,maps=AT.db,AT.char,Q,M
        local guid,side=call(UnitGUID,"player"),call(UnitFactionGroup,"player")
        local map=AT.GetCurrentOrdinaryReadyMainland()
        local slot=call(log and log.GetLogIndexForQuestID,id)
        local row=validID(slot) and slot<=128 and call(log.GetInfo,slot)
        local title=field(row,"title")
        local position=AT.GetQuestOrderPosition(id)
        local order=trackingOrder()
        local orderOwner=runtime.orderOwner
        local nav,positionRead=AT.GetQuestNavigationID,AT.GetQuestOrderPosition
        local held,ready,failed,disabled=log and log.IsOnQuest,log and log.ReadyForTurnIn,log and log.IsFailed,log and log.IsQuestDisabledForSession
        local index,info=log and log.GetLogIndexForQuestID,log and log.GetInfo
        if not (type(db)=="table" and type(char)=="table" and db.enabled==true
            and validID(map) and validID(id) and validID(position) and position<=10
            and type(title)=="string" and title~="" and type(guid)=="string"
            and (side=="Alliance" or side=="Horde") and rawequal(orderOwner,char)
            and runtime.orderReadyCandidate()==id) then return end
        local function current()
            if not (rawequal(db,AT.db) and rawequal(char,AT.char) and db.enabled==true and db.showQuestRoute~=false
                and rawequal(log,Q) and rawequal(log,C_QuestLog) and rawequal(maps,M) and rawequal(maps,C_Map)
                and rawequal(order,trackingOrder()) and rawequal(orderOwner,runtime.orderOwner) and not char.questOrderPaused
                and not manualHUDQuest and not validID(call(AT.GetLevelGuideRoutePoint))
                and rawequal(nav,AT.GetQuestNavigationID) and rawequal(positionRead,AT.GetQuestOrderPosition)
                and rawequal(held,log.IsOnQuest) and rawequal(ready,log.ReadyForTurnIn)
                and rawequal(failed,log.IsFailed) and rawequal(disabled,log.IsQuestDisabledForSession)
                and rawequal(index,log.GetLogIndexForQuestID) and rawequal(info,log.GetInfo)
                and call(UnitGUID,"player")==guid and call(UnitFactionGroup,"player")==side
                and AT.GetCurrentOrdinaryReadyMainland()==map and call(IsInInstance)==false and call(maps.HasUserWaypoint)==false
                and call(positionRead,id)==position and runtime.orderReadyCandidate()==id
                and call(held,id)==true and call(ready,id)==true and call(failed,id)==false and call(disabled,id)==false
                and call(index,id)==slot) then return false end
            local selected=S and call(S.GetSuperTrackedQuestID)
            if not (db.autoFocus or not validID(selected) or selected==id or selected==ownedSuper) then return false end
            local entry=call(info,slot)
            return field(entry,"questID")==id and field(entry,"title")==title and field(entry,"isHeader")==false
                and field(entry,"isHidden")==false and field(entry,"isTask")==false
                and ordinary(entry.questLogIndex) and (entry.questLogIndex==nil or entry.questLogIndex==slot)
        end
        return current() and current or nil
    end
    local db,char,log,maps,stock=AT.db,AT.char,C_QuestLog,C_Map,C_SuperTrack
    if not (source=="selected" or source=="hud") or not (validID(id) and type(db)=="table" and type(char)=="table"
        and log==Q and maps==M and stock==S and db.enabled==true) then return end
    local version,build=call(GetBuildInfo)
    local side,guid=call(UnitFactionGroup,"player"),call(UnitGUID,"player")
    local map=call(maps.GetBestMapForUnit,"player")
    local auto=db.autoFocus
    if not (version=="1.60.1" and (build=="71542" or build==71542 or build=="71619" or build==71619)
        and (side=="Alliance" or side=="Horde") and type(guid)=="string" and guid~="" and validID(map)
        and (source=="hud" or auto==false)) then return end
    local tracked,tracking=stock.GetSuperTrackedQuestID,stock.IsSuperTrackingQuest
    local best,held,ready,failed,disabled=maps.GetBestMapForUnit,log.IsOnQuest,log.ReadyForTurnIn,log.IsFailed,log.IsQuestDisabledForSession
    local rowIndex,rowInfo=log.GetLogIndexForQuestID,log.GetInfo
    local nav,hud=AT.GetQuestNavigationID,AT.GetQuestHUDManualFocus
    local slot=call(rowIndex,id)
    local row=validID(slot) and slot<=128 and call(rowInfo,slot)
    local title=field(row,"title")
    if not (type(title)=="string" and title~="") then return end
    local function current()
        local v,b=call(GetBuildInfo)
        if v~=version or b~=build or not (rawequal(db,AT.db) and rawequal(char,AT.char)
            and db.enabled==true and db.autoFocus==auto and db.showQuestRoute~=false
            and rawequal(log,C_QuestLog) and rawequal(log,Q) and rawequal(maps,C_Map) and rawequal(maps,M)
            and rawequal(stock,C_SuperTrack) and rawequal(stock,S)
            and rawequal(tracked,stock.GetSuperTrackedQuestID) and rawequal(tracking,stock.IsSuperTrackingQuest)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(held,log.IsOnQuest) and rawequal(ready,log.ReadyForTurnIn)
            and rawequal(failed,log.IsFailed) and rawequal(disabled,log.IsQuestDisabledForSession)
            and rawequal(rowIndex,log.GetLogIndexForQuestID) and rawequal(rowInfo,log.GetInfo)
            and rawequal(nav,AT.GetQuestNavigationID) and rawequal(hud,AT.GetQuestHUDManualFocus)
            and not AT.IsQuestExcluded(id) and call(UnitFactionGroup,"player")==side
            and call(UnitGUID,"player")==guid and call(best,"player")==map and call(held,id)==true
            and call(ready,id)==readyPhase and call(failed,id)==false and call(disabled,id)==false
            and call(rowIndex,id)==slot and call(maps.HasUserWaypoint)==false and call(IsInInstance)==false) then return false end
        local entry=call(rowInfo,slot)
        if not (field(entry,"questID")==id and field(entry,"title")==title and field(entry,"isHeader")==false
            and field(entry,"isHidden")==false and field(entry,"isTask")==false
            and ordinary(entry.questLogIndex) and (entry.questLogIndex==nil or entry.questLogIndex==slot)) then return false end
        if readyPhase then
            -- Ready ownership can be checked during GetQuestNavigationID
            -- itself, before the objective-to-recipient phase is published.
            return (source=="hud" and manualHUDQuest==id and manualEligible(id,manualFromMap)
                    and (manualWasReady or db.autoFocus==false))
                or (source=="selected" and not manualHUDQuest and call(tracked)==id and call(tracking)==true)
        end
        local q,kind=call(nav)
        return q==id and kind==source and (source=="hud" and call(hud)==id
            or source=="selected" and call(tracked)==id and call(tracking)==true)
    end
    return current() and current or nil
end

function runtime.remoteManualWatchGoal(id,ctx)
    local owner=AT.CaptureCurrentManualWatchOwner(id)
    if not owner or not ctx then return end
    local maps,log=M,Q
    local origin,raw=ctx.id,call(maps.GetBestMapForUnit,"player")
    local function exactOrigin()
        if call(maps.GetBestMapForUnit,"player")~=raw then return false end
        if raw==origin then return zoneID(origin)==origin end
        local parent,_,current=AT.GetCurrentOrdinaryReadyMainland()
        return parent==origin and current==raw
    end
    -- A sole manual native watch does not lose ownership simply because
    -- the player stands on a verified outdoor child of the route chart.
    if raw==origin and zoneID(origin)~=origin then
        local parent,_,current=AT.GetCurrentOrdinaryReadyMainland()
        if not parent or current~=raw then return end
        origin=parent
    end
    if not exactOrigin() then return end
    local general,scoped=log.GetNextWaypoint,log.GetNextWaypointForMap
    local map,x,y=call(general,id)
    if not (validID(map) and map~=origin and xyValid(x,y) and zoneID(map)==map) then return end
    if origin==2548 and runtime.verifiedRivergladesWork and runtime.verifiedRivergladesWork(id,ctx,map) then return end
    if origin==2548 and id==96067 and runtime.verifiedRivergladesEvent then
        local sx,sy=call(scoped,id,origin)
        if runtime.verifiedRivergladesEvent(id,ctx,map,sx,sy) then return end
    end
    local from,to=call(maps.GetMapInfo,origin),call(maps.GetMapInfo,map)
    local parent=field(from,"parentMapID")
    if not (field(from,"mapID")==origin and field(to,"mapID")==map
        and (parent==1414 or parent==1415) and field(to,"parentMapID")==parent) then return end
    local a,b=call(scoped,id,map)
    if a~=x or b~=y then return end
    local function current()
        local m,u,v=call(general,id)
        local i,j=call(scoped,id,map)
        local f,t=call(maps.GetMapInfo,origin),call(maps.GetMapInfo,map)
        return owner() and rawequal(general,log.GetNextWaypoint) and rawequal(scoped,log.GetNextWaypointForMap)
            and field(f,"mapID")==origin and field(t,"mapID")==map
            and field(f,"parentMapID")==parent and field(t,"parentMapID")==parent
            and exactOrigin() and zoneID(map)==map
            and m==map and u==x and v==y and i==x and j==y
    end
    return current() and {map=map,x=x,y=y,current=current} or nil
end

-- Renderer-only receipt for ordinary quest ownership whose navigation
-- lookup depends on a live chart. Never return a navigation ID, choose a
-- quest, or authorize route planning while native chart data is absent.
-- Shared read-only native objective tuple classification for committed
-- minimap receipts. A clean absent companion is not a target contradiction.
-- Neither a malformed tuple nor conflicting positive readers is authority.
function AT.ClassifyRouteObjectiveMarker(map,u,v,ok,m,x,y,read,a,b)
    if not (ok and read and ordinary(m) and ordinary(x) and ordinary(y) and ordinary(a) and ordinary(b)) then return end
    local generalEmpty=m==nil and x==nil and y==nil
    local scopedEmpty=a==nil and b==nil
    if generalEmpty and scopedEmpty then return "empty" end
    local generalOK=not generalEmpty and validID(m) and xyValid(x,y)
    local scopedOK=not scopedEmpty and xyValid(a,b)
    if not (generalEmpty or generalOK) or not (scopedEmpty or scopedOK) then return end
    if generalOK and scopedOK and (m~=map or x~=a or y~=b) then return "conflict" end
    local g,X,Y
    if generalOK then g,X,Y=m,x,y else g,X,Y=map,a,b end
    if g==map and X==u and Y==v then return "current" end
    return "changed",g,X,Y
end

function AT.CaptureRetainedQuestInkOwner(id,source,map)
    if source~="nearby" and source~="watched" then return end
    local db,char,log,maps,stock=AT.db,AT.char,Q,M,S
    local rank=source=="nearby" and runtime.autoRank or nil
    local lineage=rank and rank.inkLineage
    local guid,side=call(UnitGUID,"player"),call(UnitFactionGroup,"player")
    local active,kind=call(AT.GetQuestNavigationID)
    if not (validID(id) and validID(map) and active==id and kind==source
        and type(db)=="table" and type(char)=="table" and log==C_QuestLog and maps==C_Map and stock==C_SuperTrack
        and db.enabled==true and db.showQuestRoute~=false and type(guid)=="string" and guid~=""
        and (side=="Alliance" or side=="Horde") and call(maps.GetBestMapForUnit,"player")==map) then return end
    local auto=db.autoFocus
    local best,tracked,tracking=maps.GetBestMapForUnit,stock.GetSuperTrackedQuestID,stock.IsSuperTrackingQuest
    local has,guide=maps.HasUserWaypoint,AT.GetLevelGuideRoutePoint
    local count,index,watch=log.GetNumQuestWatches,log.GetQuestIDForQuestWatchIndex,log.GetQuestWatchType
    local held,ready,complete,failed,disabled=log.IsOnQuest,log.ReadyForTurnIn,log.IsComplete,log.IsFailed,log.IsQuestDisabledForSession
    local nav=AT.GetQuestNavigationID
    local oldFocus,oldArea,oldWatch,oldSuper=focus,autoFocusArea,ownedWatch,ownedSuper
    local version,build=call(GetBuildInfo)
    local function readable(f)return isType(f,"function") end
    if not (readable(best) and readable(has) and ordinary(guide) and (guide==nil or readable(guide))
        and readable(tracked) and readable(tracking) and readable(count) and readable(index)
        and readable(watch) and readable(held) and readable(ready) and readable(complete) and readable(failed)
        and readable(disabled) and readable(nav) and version=="1.60.1" and (build=="71619" or build==71619)) then return end
    local a,stockID=pcall(tracked)
    local isTracked=call(tracking)
    local n=call(count)
    local b,watchType=pcall(watch,id)
    if not (a and ordinary(stockID) and (stockID==nil or stockID==0 or stockID==id)
        and ordinary(isTracked) and type(isTracked)=="boolean" and (not isTracked or stockID==id)
        and finite(n) and n>=0 and n<=50 and n%1==0
        and b and ordinary(watchType) and (watchType==nil or finite(watchType))) then return end
    local watches={}
    for i=1,n do local q=call(index,i);if not validID(q) then return end;watches[i]=q end
    if source=="watched" then
        if auto~=false or isTracked or stockID~=nil and stockID~=0 or n~=1 or watches[1]~=id or not finite(watchType) then return end
    else
        if auto~=true or not rank or type(lineage)~="table" or rank.quest~=id or rank.area~=map or not rank.measured or rank.ready
            or rank.owner~=char or rank.settings~=db or oldFocus~=id or oldArea~=map then return end
    end
    -- For display continuity only. IsComplete, held state, failure,
    -- disabled state and the original rank/owner still have to agree.
    local function turnInClear(ok,...)
        if not ok or select("#",...)~=1 then return false end
        local value=...
        return ordinary(value) and (value==false or value==nil)
    end
    local function current()
        local V,B=call(GetBuildInfo)
        if V~=version or B~=build or not (db==AT.db and char==AT.char and db.enabled==true and db.showQuestRoute~=false
            and db.autoFocus==auto and Q==log and M==maps and S==stock and Q==C_QuestLog and M==C_Map and S==C_SuperTrack
            and AT.GetQuestNavigationID==nav and best==maps.GetBestMapForUnit and tracked==stock.GetSuperTrackedQuestID
            and tracking==stock.IsSuperTrackingQuest and count==log.GetNumQuestWatches and index==log.GetQuestIDForQuestWatchIndex
            and watch==log.GetQuestWatchType and held==log.IsOnQuest and ready==log.ReadyForTurnIn and complete==log.IsComplete
            and failed==log.IsFailed and disabled==log.IsQuestDisabledForSession
            and call(UnitGUID,"player")==guid and call(UnitFactionGroup,"player")==side
            and not manualHUDQuest and not retiringManual and not focusFromOrder and not runtime.autoFallback
            and maps.HasUserWaypoint==has and call(has)==false and AT.GetLevelGuideRoutePoint==guide
            and call(AT.HasPriorityWaypoint)==false
            and not AT.IsQuestExcluded(id) and not runtime.questRouteBlocked(id)
            and call(held,id)==true and turnInClear(pcall(ready,id)) and call(complete,id)==false
            and call(failed,id)==false and call(disabled,id)==false) then return false end
        if guide then local ok,activeGuide=pcall(guide);if not ok or not ordinary(activeGuide) or activeGuide~=nil then return false end end
        local order=char.trackingOrder
        if not ordinary(order) or order~=nil and (type(order)~="table" or next(order)~=nil) then return false end
        local read,raw=pcall(best,"player")
        if not read or not ordinary(raw) or raw~=nil and raw~=map then return false end
        local got,currentID=pcall(tracked)
        local known,wt=pcall(watch,id)
        if not (got and ordinary(currentID) and currentID==stockID and call(tracking)==isTracked
            and known and ordinary(wt) and wt==watchType and call(count)==n) then return false end
        for i=1,n do if call(index,i)~=watches[i] then return false end end
        local live=runtime.autoRank
        if source=="nearby" then
            if not (live and rawequal(live.inkLineage,lineage) and focus==id and autoFocusArea==map and not focusTurnIn
                and ownedWatch==oldWatch and ownedSuper==oldSuper and live.quest==id and live.area==map
                and live.owner==char and live.settings==db and live.measured and not live.ready) then return false end
        elseif focus~=oldFocus or autoFocusArea~=oldArea or ownedWatch~=oldWatch or ownedSuper~=oldSuper then return false end
        return AT.db==db and AT.char==char and Q==log and M==maps and S==stock and call(held,id)==true
            and turnInClear(pcall(ready,id)) and call(complete,id)==false
            and (source~="nearby" or runtime.autoRank==live and focus==id and autoFocusArea==map
                and ownedWatch==oldWatch and ownedSuper==oldSuper and not focusTurnIn)
    end
    if not current() then return end
    -- The nearby rank can deliberately withdraw its public navigation ID
    -- during an ordinary unmeasured census. Its exact private held owner
    -- survives only while this same measured rank and native scope remain
    -- current. Separate receipt is renderer-only; never emit a navigation ID.
    if source=="nearby" then
        local function unmeasured()
            local live=runtime.autoRank
            local gap=runtime.autoUnmeasured
            local now=call(GetTime)
            if not (live and rawequal(live.inkLineage,lineage) and gap and gap.receipt==live
                and finite(gap.at) and finite(now) and now>=gap.at and current()) then return false end
            local ok,q,kind=pcall(nav)
            local chart,raw=pcall(best,"player")
            return ok and ordinary(q) and ordinary(kind) and q==nil and kind==nil
                and chart and ordinary(raw) and (raw==map or raw==nil and gap.chart==true)
                and runtime.autoUnmeasured==gap
                and runtime.autoRank==live and focus==id and current() and runtime.autoRank==live
        end
        return current,unmeasured
    end
    return current
end

-- Navigation follows the first eligible order entry even if Blizzard's quest
-- watch list is full or the UI watch API has not caught up with the queue.
function AT.GetQuestNavigationID()
    if not runtime.autoWorldAllowed() then return end
    if not Q or not AT.db or not AT.db.enabled then return end
    local guideQuest=call(AT.GetLevelGuideRoutePoint)
    if validID(guideQuest) then return guideQuest,"guide" end
    local mapManual=manualFromMap and AT.GetQuestHUDManualFocus()
    if mapManual then return mapManual,"hud" end
    local manual=AT.GetQuestHUDManualFocus()
    if manual then return manual,"hud" end
    local order = trackingOrder()
    if order and #order>0 and not AT.char.questOrderPaused and rawequal(runtime.orderOwner,AT.char) then
        runtime.recoverOrderHead(order)
    end
    local ordered=runtime.orderNav
    if order and #order>0 and not AT.char.questOrderPaused and rawequal(runtime.orderOwner,AT.char)
        and validID(ordered) and not AT.IsQuestExcluded(ordered)
        and AT.GetQuestOrderPosition(ordered) then
        local held=call(Q.IsOnQuest,ordered)
        if held==true and not completed(ordered) and not runtime.questRouteBlocked(ordered) then
            return ordered,"order"
        end
        -- Objective completion, exact removal (hand-in or abandonment),
        -- failure and session unavailability can precede quest-log events.
        -- Match the regular orderSlot selection immediately; neither an
        -- absent/protected held answer nor a bare pin proves progression.
        if held==true or held==false then
            local nextHead,slots=runtime.scanOrderHead(order)
            runtime.orderNav=nextHead
            runtime.rememberOrderRecovery(order,nextHead,slots)
            if nextHead then return nextHead,"order" end
        end
    end
    local pendingReady=runtime.orderReadyCandidate()
    if pendingReady then
        local selected=S and call(S.GetSuperTrackedQuestID)
        if (AT.db.autoFocus or not validID(selected) or selected==pendingReady or selected==ownedSuper)
            and AT.CaptureCurrentDirectQuestOwner(pendingReady,"order",true) then
            return pendingReady,"turn-in"
        end
    end
    if AT.db.autoFocus then
        local gap=runtime.autoUnmeasured
        if gap and gap.receipt==runtime.autoRank and gap.receipt.quest==focus
            and rawequal(gap.receipt.owner,AT.char) and rawequal(gap.receipt.settings,AT.db) then
            return
        end
        -- Blizzard can choose a new SuperTrackedQuest automatically after
        -- an old watch is cleared. That is not a manual cross-zone choice.
        -- Use only a successful local auto-focus pass, and drop it
        -- immediately on crossing a zone before the next scan can run.
        local map=call(M and M.GetBestMapForUnit,"player")
        local area=zoneID(map) or map
        if autoFocusArea and autoFocusArea==area and focus and not focusFromOrder
            and not AT.IsQuestExcluded(focus) and not runtime.questRouteBlocked(focus) and call(Q.IsOnQuest,focus)~=false then
            if focusTurnIn and focusTurnIn.liveSight then
                if call(Q.IsOnQuest,focus)==true and call(Q.ReadyForTurnIn,focus)==true then return focus,"nearby-turn-in" end
                return
            end
            if focusTurnIn and completed(focus) then return focus,"nearby-turn-in" end
            if not completed(focus) then return focus,"nearby" end
        end
        return
    end
    -- With automatic Nexus Quest tracking off, keep existing stock
    -- super-tracking behavior. Explicit NQT/HUD/map choices precede both modes.
    local selected = S and call(S.GetSuperTrackedQuestID)
    if validID(selected) and not AT.IsQuestExcluded(selected) and not runtime.questRouteBlocked(selected) then
        if completed(selected) then
            if selected~=ownedSuper and call(Q.IsOnQuest,selected)==true then return selected,"turn-in" end
        elseif call(Q.IsOnQuest,selected) ~= false or (C_TaskQuest and call(C_TaskQuest.IsActive,selected) == true) then
            return selected,"selected"
        end
    end
    -- With no explicit selection and exactly one normal quest being watched,
    -- it is unambiguous which quest the player has asked to track.
    if call(Q.GetNumQuestWatches)==1 then
        local id = call(Q.GetQuestIDForQuestWatchIndex,1)
        if validID(id) and not AT.IsQuestExcluded(id) and not runtime.questRouteBlocked(id) then
            local held=call(Q.IsOnQuest,id)
            local ctx,poiByID,parent,blocked=proximityContext()
            local zone=not blocked and ctx and zoneID(ctx.id)
            if completed(id) then
                if held==true and zone then
                    local m=resolveTurnInPoint(id,ctx.id,false)
                    if not m then m=recordedTurnInPoint(id) end
                    if zoneID(m)==zone then return id,"turn-in" end
                    -- Exact sole manual native watch remains the ready
                    -- owner even when the foreign recipient is loading.
                    -- GetQuestTurnInPoint still requires its own proof.
                    if AT.CaptureCurrentManualWatchOwner(id,true) then return id,"turn-in" end
                end
            elseif held~=false and progressInZone(id,ctx,poiByID[id],parent,zone) then
                return id,"watched"
            elseif held==true and not blocked and runtime.remoteManualWatchGoal(id,ctx) then
                return id,"watched"
            end
        end
    end
end
function AT.IsQuestTurnInNavigation(id)
    if not validID(id) or not completed(id) then return false end
    local active,source=AT.GetQuestNavigationID()
    return active==id and (source=="hud" or source=="turn-in" or source=="nearby-turn-in")
end


darkmoonTurnIn=function(id,lookup)
    if not darkmoonSideAllowed(id) or call(Q.IsOnQuest,id)~=true or not completed(id) then return end
    local found,x,y
    -- The event moves. Query live quest pins in both valid host zones, not
    -- a recorded vendor location, an old objective, or a calendar guess.
    for _,map in ipairs({1412,1429}) do
        local points
        if lookup then points=call(lookup,map) else points=call(Q.GetQuestsOnMap,map) end
        if isType(points,"table") then
            for _,p in ipairs(points) do
                if field(p,"questID")==id and pointOnQuestMap(p,map) and turnInPin(p) then
                    local ok,hidden,start,transition=pcall(function()return p.isHidden,p.isQuestStart,p.isMapTransition end)
                    local px,py=field(p,"x"),field(p,"y")
                    if ok and ordinary(hidden) and ordinary(start) and ordinary(transition)
                        and not hidden and not start and not transition and xyValid(px,py)
                        and (not darkmoonDecks[id] or matchesTurnInReference(id,map,px,py)) then
                        if found and (found~=map or math.abs(x-px)>1e-6 or math.abs(y-py)>1e-6) then return end
                        found,x,y=map,px,py
                    end
                end
            end
        end
    end
    if found then
        local locale=call(GetLocale)
        if locale=="enUS" or locale=="enGB" then
            if darkmoonVouchers[id] then return found,x,y,"Gelvas Grimegate",true end
            if id~=7927 then return found,x,y,"Professor Thaddeus Paleo",true end
        end
        return found,x,y
    end
end

local function nativeTurnIn(id,map,lookup)
    if not validID(map) then return end
    local points
    if lookup then points=lookup(map) else points=call(Q.GetQuestsOnMap,map) end
    if not isType(points,"table") then return end
    for _,p in ipairs(points) do
        -- The Forever quest POI API distinguishes starts and in-progress pins.
        if field(p,"questID")==id and pointOnQuestMap(p,map) and turnInPin(p) then
            local x,y=field(p,"x"),field(p,"y")
            if xyValid(x,y) and matchesTurnInReference(id,map,x,y) then return map,x,y end
        end
    end
end

-- Late native ready POIs can move the same roaming recipient. Keep
-- this event-specific proof independent of rank, watch or tracker writes.
local movingStockOther={"IsSuperTrackingUserWaypoint","IsSuperTrackingMapPin","IsSuperTrackingCorpse","IsSuperTrackingContent"}
local function movingReadyScene(t)
    local db=AT.db
    if not (t and t.owner==AT.char and t.db==db and Q==C_QuestLog and M==C_Map and S==C_SuperTrack
        and db.enabled==true and db.showQuestRoute~=false and db.autoFocus==true and focus==t.quest
        and focusTurnIn and (focusTurnIn.liveSight==true)==(t.liveSight==true) and autoFocusArea==t.map
        and focusTurnIn.autoRouteOwner==t.owner and focusTurnIn.autoRouteSettings==db
        and call(M.GetBestMapForUnit,"player")==t.map and call(UnitFactionGroup,"player")==t.side) then return false end
    local _,build=call(GetBuildInfo)
    return build==t.build
end

local function movingReadyScope(t)
    if not movingReadyScene(t) or not rawequal(t.point,focusTurnIn) and not rawequal(t,movingReadyHold) then return false end
    local q,mode=call(AT.GetWalkingNavigationID)
    if q~=t.quest or mode~="nearby-turn-in" or call(Q.IsOnQuest,q)~=true or call(Q.ReadyForTurnIn,q)~=true
        or call(S.IsSuperTrackingQuest)~=true or call(S.GetSuperTrackedQuestID)~=q then return false end
    local function off(fn,...)return call(fn,...)==false end
    if not (off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying) and off(IsFalling)
        and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
        and off(InCombatLockdown)) then return false end
    local types=Enum and Enum.SuperTrackingType
    if types and types.Quest~=nil and call(S.GetHighestPrioritySuperTrackingType)~=types.Quest then return false end
    for _,name in ipairs(movingStockOther) do
        local read=rawget(S,name)
        if not ordinary(read) or type(read)=="function" and not off(read) then return false end
    end
    local info=call(M.GetMapInfo,t.map)
    local parent=field(info,"parentMapID")
    return field(info,"mapID")==t.map and field(info,"mapType")==((Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3)
        and (parent==1414 or parent==1415)
end

function AT.GetMovingReadyNativeRouteToken()
    local a=focusTurnIn
    local rows=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[focus]
    if not a or a.liveSight or not a[1] or a[1]~=autoFocusArea or not AT.char or not AT.db
        or a.autoRouteOwner~=AT.char or a.autoRouteSettings~=AT.db or not isType(rows,"table") or #rows<2 or #rows>16 or not (Q and M and S) then return end
    if movingReadyScene(movingReadyHold) then return movingReadyHold end
    movingReadyHold=nil
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    if (build=="71139" or build=="71309" or build=="71346") and (side=="Alliance" or side=="Horde") then
        return {quest=focus,map=a[1],point=a,owner=AT.char,db=AT.db,side=side,build=build}
    end
end

local function readableMovingNative(row,t)
    if not isType(row,"table") then return end
    local quest=rawget(row,"questID")
    if not validID(quest) or quest~=t.quest then return end
    local kind,start=rawget(row,"inProgress"),rawget(row,"isQuestStart")
    if ordinary(kind) and kind==true or ordinary(start) and start==true then return end
    local id,ui,transition=rawget(row,"mapID"),rawget(row,"uiMapID"),rawget(row,"isMapTransition")
    local x,y=rawget(row,"x"),rawget(row,"y")
    if not ordinary(kind) or kind~=false or not ordinary(start) or start~=false
        or not finite(id) or id~=t.map or not ordinary(ui) or ui and ui~=id
        or not ordinary(transition) or transition and transition~=false or not xyValid(x,y) then return false end
    return true,x,y
end

-- Bind a literal-nil chart sample to the native body and the exact
-- direct position used by the just-completed rank pass. The moved
-- body is a prospective origin, never a destination or arrival.
local function readyBodyReaders(b)
    return b.body==UnitPosition and b.inverse==M.GetMapPosFromWorldPos
        and b.forward==M.GetWorldPosFromMapPos and b.position==M.GetPlayerMapPosition
        and b.poi==Q.GetQuestsOnMap and b.ready==Q.ReadyForTurnIn
        and b.track==S.GetSuperTrackedQuestID and b.chart==M.GetBestMapForUnit
end

local function nativeReadyBody(t,b,initial)
    local now=call(GetTime)
    if not (b and finite(now) and now>=b.at and now-b.at<=.8 and ownedSuper==t.quest
        and movingReadyScope(t) and call(M.IsCityMap,t.map)==false and readyBodyReaders(b)) then return end
    local meta=call(M.GetMapInfo,t.map)
    if field(meta,"parentMapID")~=(b.world==0 and 1415 or 1414) then return end
    local blank,pos=pcall(b.position,t.map,"player")
    if not blank or not ordinary(pos) or pos~=nil then return end
    local ok,wx,wy,z,world=pcall(b.body,"player")
    if not (ok and finite(wx) and finite(wy) and finite(z) and finite(world)
        and (wx~=0 or wy~=0) and world==b.world) then return end
    local d=(wx-b.wx)^2+(wy-b.wy)^2
    if initial then
        if d>.5^2 then return end
    elseif d<=4^2 or d>24^2 or math.abs(z-b.z)>8 then return end
    local map,vector=call(b.inverse,world,call(CreateVector2D,wx,wy),t.map)
    local x,y=call(function()return vector:GetXY()end)
    if not (finite(map) and map==t.map and xyValid(x,y) and (x~=0 or y~=0)) then return end
    local w,x0,y0=worldPosition(map,x,y)
    if w~=world or (wx-x0)^2+(wy-y0)^2>.1^2 then return end
    local ground=AT.IsRecoveredWaypointOriginGround
    local g=b.ground
    if not (g and g.check==ground and g.x==x and g.y==y and g.z==z)
        and call(ground,{map=map,x=x,y=y},world,wx,wy,z)~=true then return end
    local good,cx,cy,cz,cw=pcall(b.body,"player")
    local rechecked,recent=pcall(b.position,t.map,"player")
    if not (good and finite(cx) and finite(cy) and finite(cz) and finite(cw) and cw==world
        and cx==wx and cy==wy and cz==z and rechecked and ordinary(recent) and recent==nil
        and movingReadyScope(t) and readyBodyReaders(b)) then return end
    b.ground={check=ground,x=x,y=y,z=z}
    return x,y,z
end

function AT.CaptureAwaitingReadyBody(t,at)
    if not (t and finite(at) and lastNear and lastNear.id==t.quest and lastNear.zone==t.map
        and (lastNear.world==0 or lastNear.world==1) and finite(lastNear.x) and finite(lastNear.y)) then return end
    local b={at=at,world=lastNear.world,wx=lastNear.x,wy=lastNear.y,body=UnitPosition,
        inverse=M.GetMapPosFromWorldPos,forward=M.GetWorldPosFromMapPos,position=M.GetPlayerMapPosition,
        poi=Q.GetQuestsOnMap,ready=Q.ReadyForTurnIn,track=S.GetSuperTrackedQuestID,chart=M.GetBestMapForUnit}
    local _,_,z=nativeReadyBody(t,b,true)
    if finite(z) then b.z=z;return b end
end

local function readyNativeGround(t,world,wx,wy,body,allowNative)
    local back,vector=call(M.GetMapPosFromWorldPos,world,call(CreateVector2D,wx,wy),t.map)
    local ux,uy=call(function()return vector:GetXY()end)
    if back~=t.map or not xyValid(ux,uy) then return false end
    local inverse,X,Y=worldPosition(t.map,ux,uy)
    if inverse~=world or (X-wx)^2+(Y-wy)^2>.1^2 then return false end
    if body then
        local proven=body.world==world and nativeReadyBody(t,body)~=nil
        if proven or not allowNative then return proven end
    end
    local pos=call(M.GetPlayerMapPosition,t.map,"player")
    local px,py=call(function()return pos:GetXY()end)
    if not xyValid(px,py) or px==0 and py==0 then return false end
    local w,x,y=worldPosition(t.map,px,py)
    local ok,bx,by,bz,bw=pcall(UnitPosition,"player")
    if not ok or w~=world or not finite(bw) or bw~=world or not finite(bx) or not finite(by) or not finite(bz)
        or (bx-x)^2+(by-y)^2>.5^2 or not call(AT.IsRecoveredWaypointOriginGround,{map=t.map,x=px,y=py},world,bx,by,bz)
        or not movingReadyScope(t) then return false end
    return true
end

-- A plotted live-sighting leg is not a cached native POI. When the client
-- takes over that same receiver, admit only its current exact ready marker.
-- This proof is scoped to the existing rendered source and one stock event.
function AT.GetLiveFinisherNativeHandoffToken(previous)
    local a,db=focusTurnIn,AT.db
    if not (a and a.liveSight==true and previous and previous.liveFinisher==true
        and previous.map==autoFocusArea and xyValid(previous.x,previous.y)
        and AT.char and db and a.autoRouteOwner==AT.char and a.autoRouteSettings==db
        and ownedSuper==focus and not focusFromOrder and not manualHUDQuest
        and validID(focus) and validID(autoFocusArea) and Q and M and S) then return end
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    if (build=="71139" or build=="71309" or build=="71346") and (side=="Alliance" or side=="Horde") then
        return {quest=focus,map=autoFocusArea,point=a,owner=AT.char,db=db,side=side,build=build,
            liveSight=true,previous=previous,poi=Q.GetQuestsOnMap,ready=Q.ReadyForTurnIn,
            tracked=S.GetSuperTrackedQuestID,chart=M.GetBestMapForUnit}
    end
end

local function readSightReadyPacket(t,firstReady)
    local points=call(Q.GetQuestsOnMap,t.map)
    if not isType(points,"table") or #points>256 then return false end
    local gx,gy
    for _,row in ipairs(points) do
        local ok,x,y=readableMovingNative(row,t)
        if ok==false then return false end
        if ok then
            local hidden=rawget(row,"isHidden")
            if not ordinary(hidden) or hidden and hidden~=false or gx and (gx~=x or gy~=y) then return false end
            if firstReady then
                local indicator=rawget(row,"isMapIndicatorQuest")
                if not ordinary(indicator) or (indicator~=nil and indicator~=false) then return false end
            end
            gx,gy=x,y
        end
    end
    return gx,gy
end

-- A paid transition needs agreeing stock readers and one actual named
-- same-zone receiver. The recorded NPC only corroborates, never supplies XY.
readPaidSuccessorPoint=function(t,id,points,paintOnly)
    local log,map=C_QuestLog,t.map
    if log~=Q or call(log.IsOnQuest,id)~=true or call(log.ReadyForTurnIn,id)~=true
        or call(log.IsFailed,id)~=false or call(log.IsQuestDisabledForSession,id)~=false
        or AT.IsQuestExcluded(id) then return end
    local x,y,native,u,v
    local packet="paired"
    if paintOnly then
        local scoped,global
        scoped,x,y=pcall(log.GetNextWaypointForMap,id,map)
        global,native,u,v=pcall(log.GetNextWaypoint,id)
        if not (scoped and global and ordinary(x) and ordinary(y) and ordinary(native) and ordinary(u) and ordinary(v)) then return end
        if x==nil and y==nil and native==nil and u==nil and v==nil then packet="poi" end
    else
        x,y=call(log.GetNextWaypointForMap,id,map)
        native,u,v=call(log.GetNextWaypoint,id)
    end
    -- Paid progression still requires the original paired waypoint
    -- packet. Only a read-only paint can use a typed ready POI alone.
    if packet=="paired" and (native~=map or not xyValid(x,y) or x~=u or y~=v) then return end
    points=points or call(log.GetQuestsOnMap,map)
    if not isType(points,"table") or #points>256 then return end
    local found
    for _,row in ipairs(points) do
        if not isType(row,"table") then return end
        local quest=rawget(row,"questID")
        if not ordinary(quest) then return end
        if quest==id then
            if found then return end
            local ok,px,py=readableMovingNative(row,{quest=id,map=map})
            local hidden,indicator=rawget(row,"isHidden"),rawget(row,"isMapIndicatorQuest")
            if not (ok and ordinary(hidden) and (hidden==nil or hidden==false)
                and ordinary(indicator) and (indicator==nil or indicator==false)) then return end
            if packet=="poi" then
                if indicator~=false or px==0 and py==0 then return end
                x,y=px,py
            elseif px~=x or py~=y then return end
            found=true
        end
    end
    if not found or not matchesTurnInReference(id,map,x,y) then return end
    local side=t.side=="Alliance" and 1 or 2
    local refs=(AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id])
        or (AT.ForeverQuestNPCReferences and AT.ForeverQuestNPCReferences[id])
        or (AT.ForeverVerifiedEndpointReferences and AT.ForeverVerifiedEndpointReferences[id])
        or (AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[id])
    if not isType(refs,"table") or #refs>16 then return end
    local world,wx,wy=worldPosition(map,x,y)
    local actor
    for _,ref in ipairs(refs) do
        if ref[6]==0 or ref[6]==side then
            if ref[1]~=map or ref[4]~=1 or not validID(ref[5]) or (actor and actor~=ref[5])
                or not isType(ref[7],"string") or ref[7]=="" or not xyValid(ref[2],ref[3]) then return end
            local w,rx,ry=worldPosition(map,ref[2],ref[3])
            if not world or w~=world or (rx-wx)^2+(ry-wy)^2>2^2 then return end
            actor=ref[5]
        end
    end
    if actor then return x,y,packet,actor end
end

function AT.GetFirstNativeReadyBodyOrigin(t)
    if not (t and t.body and rawequal(t.point,focusTurnIn)
        and call(Q.IsFailed,t.quest)==false and call(Q.IsQuestDisabledForSession,t.quest)==false) then return end
    local gx,gy=readSightReadyPacket(t,true)
    if gx~=t.x or gy~=t.y then return end
    local x,y=nativeReadyBody(t,t.body)
    if x then return x,y,{map=t.map,x=gx,y=gy} end
end

local function sightReadyScope(t)
    return t and t.liveSight and ownedSuper==t.quest and not focusFromOrder and not manualHUDQuest
        and t.poi==Q.GetQuestsOnMap and t.ready==Q.ReadyForTurnIn
        and t.tracked==S.GetSuperTrackedQuestID and t.chart==M.GetBestMapForUnit
        and movingReadyScope(t) and call(Q.IsFailed,t.quest)==false
        and call(Q.IsQuestDisabledForSession,t.quest)==false
end

local function recentSightPacket(packet,now)
    return packet and finite(now) and finite(packet.at)
        and now>=packet.at and now-packet.at<=1.75
        and focusTurnIn and rawequal(focusTurnIn.nativePacket,packet)
end

function AT.GetLiveFinisherNativeContinuationToken()
    local packet=focusTurnIn and focusTurnIn.nativePacket
    if focus==ownedSuper and not focusFromOrder and not manualHUDQuest and recentSightPacket(packet,call(GetTime)) then
        return packet
    end
end

function AT.WakeLiveFinisherNativeHandoff(t,replacing)
    local now=call(GetTime)
    if not finite(now) or not sightReadyScope(t) then return false end
    if replacing then
        if not recentSightPacket(replacing,now) or not rawequal(t,replacing.token) then return false end
    elseif t.point.nativePacket then
        return false -- an initial A event cannot displace a previously authenticated B
    end
    local rows=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[t.quest]
    if not isType(rows,"table") or #rows<2 or #rows>16 then return false end
    local info=call(M.GetMapInfo,t.map)
    local world=field(info,"parentMapID")==1415 and 0 or 1
    local old=replacing or t.previous
    local prior,ox,oy=worldPosition(t.map,old.x,old.y)
    if prior~=world or not finite(ox) or not finite(oy)
        or replacing and (prior~=replacing.world or (ox-replacing.wx)^2+(oy-replacing.wy)^2>.1^2) then return false end
    local gx,gy=readSightReadyPacket(t)
    if not gx or not matchesTurnInReference(t.quest,t.map,gx,gy) then return false end
    local w,wx,wy=worldPosition(t.map,gx,gy)
    if w~=world or not finite(wx) or not finite(wy) or (wx-ox)^2+(wy-oy)^2<=.1^2 then return false end
    local side=t.side=="Alliance" and 1 or 2
    local recipient,count,near,anchored=nil,0,false,not replacing
    for _,r in ipairs(rows) do
        if r[6]==0 or r[6]==side then
            if r[1]~=t.map or r[4]~=1 or not validID(r[5]) or recipient and recipient~=r[5]
                or not isType(r[7],"string") or r[7]=="" or not xyValid(r[2],r[3]) then return false end
            local rw,rx,ry=worldPosition(t.map,r[2],r[3])
            if rw~=world or not finite(rx) or not finite(ry) then return false end
            recipient,count=r[5],count+1
            if (rx-wx)^2+(ry-wy)^2<=2^2 then near=true end
            if replacing and (rx-ox)^2+(ry-oy)^2<=2^2 then anchored=true end
        end
    end
    if not (near and count>=2 and call(AT.IsBundledColdOutdoorPin,{map=t.map,x=gx,y=gy},world)==true
        and readyNativeGround(t,world,wx,wy) and ownedSuper==t.quest
        and anchored and (not replacing or recipient==replacing.recipient)
        and rawequal(t.point.nativePacket,replacing)) then return false end
    -- Keep the live-sighting role until the normal nearby scan. A deferred
    -- solve must re-read the scoped packet, not use B as cached permission.
    t.point.nativePacket={token=t,x=gx,y=gy,world=world,wx=wx,wy=wy,recipient=recipient,
        at=replacing and replacing.at or now}
    return true
end

function AT.WakeLiveFinisherNativeContinuation(packet)
    if not recentSightPacket(packet,call(GetTime)) then return false end
    return AT.WakeLiveFinisherNativeHandoff(packet.token,packet)
end

-- A ranking-only reference can leave Auto on a ready quest with no GPS
-- endpoint. A stock path event can supply the *first* real receiver POI.
-- Keep this separate from moving a ready route that is already drawn.
function AT.GetAwaitingNativeTurnInRouteToken()
    local a,db=focusTurnIn,AT.db
    if not (a and a.awaitingNative and not a[1] and AT.char and db and db.enabled==true
        and db.autoFocus==true and db.showQuestRoute~=false and a.autoRouteOwner==AT.char
        and a.autoRouteSettings==db and ownedSuper==focus and not focusFromOrder and not manualHUDQuest
        and validID(focus) and validID(autoFocusArea) and (Q and M and S)) then return end
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    if (build=="71139" or build=="71309" or build=="71346") and (side=="Alliance" or side=="Horde") then
        return {quest=focus,map=autoFocusArea,point=a,owner=AT.char,db=db,side=side,build=build}
    end
end

function AT.WakeAwaitingNativeTurnInRoute(t,body)
    if not (t and rawequal(t.point,focusTurnIn) and t.point.awaitingNative and not t.point[1]
        and ownedSuper==t.quest and not focusFromOrder and not manualHUDQuest
        and movingReadyScope(t) and call(Q.IsFailed,t.quest)==false
        and call(Q.IsQuestDisabledForSession,t.quest)==false) then return false end
    -- Only the unique named native recipient for this faction on the *raw*
    -- current outdoor chart can corroborate a first POI. A reference does
    -- not itself become a destination, and an old objective isn't a hint.
    local rows=AT.ForeverQuestNPCReferences and AT.ForeverQuestNPCReferences[t.quest]
    if not isType(rows,"table") or #rows==0 or #rows>16 then return false end
    local side=t.side=="Alliance" and 1 or 2
    local ref
    for _,r in ipairs(rows) do
        if r[6]==0 or r[6]==side then
            if ref or r[1]~=t.map or r[4]~=1 or not validID(r[5]) or not xyValid(r[2],r[3])
                or not isType(r[7],"string") or r[7]=="" then return false end
            ref=r
        end
    end
    if not ref then return false end
    -- Use the same strict ready packet at admission as at first paint.
    -- A map-indicator row is not a recipient and must not open a solve.
    local gx,gy=readSightReadyPacket(t,true)
    if not gx or not matchesTurnInReference(t.quest,t.map,gx,gy) then return false end
    local context=call(M.GetMapInfo,t.map)
    local world=field(context,"parentMapID")==1415 and 0 or 1
    local known,rx,ry=worldPosition(t.map,ref[2],ref[3])
    local actual,wx,wy=worldPosition(t.map,gx,gy)
    if known~=world or actual~=world or (wx-rx)^2+(wy-ry)^2>2^2 then return false end
    -- A body-only first leg cannot use an off-mesh approach or
    -- an observed proxy for the signed stock receiver.
    if body and call(AT.IsBundledColdOutdoorPin,{map=t.map,x=gx,y=gy},world)~=true then return false end
    if not readyNativeGround(t,world,wx,wy,body) then return false end
    local nextPoint={t.map,gx,gy,autoRouteOwner=t.owner,autoRouteSettings=t.db,firstNativeReady=t}
    t.body=body
    if body then nextPoint.readyBody=t end
    t.awaiting,t.point=t.point,nextPoint
    t.x,t.y,t.world,t.wx,t.wy=gx,gy,world,wx,wy
    t.poi,t.ready,t.tracked,t.chart=Q.GetQuestsOnMap,Q.ReadyForTurnIn,S.GetSuperTrackedQuestID,M.GetBestMapForUnit
    focusTurnIn=nextPoint
    return true
end

-- A first native hand-in packet is evidence for a prospective solve,
-- not for paint after the client has withdrawn it. Re-read only this
-- tagged packet once at first publication, not on a new timer.
function AT.ConfirmFirstNativeReadyRoute(t)
    if not (t and focusTurnIn and rawequal(t.point,focusTurnIn)
        and focusTurnIn.firstNativeReady==t) then return false end
    if ownedSuper==t.quest and not focusFromOrder and not manualHUDQuest and movingReadyScope(t)
        and t.poi==Q.GetQuestsOnMap and t.ready==Q.ReadyForTurnIn
        and t.tracked==S.GetSuperTrackedQuestID and t.chart==M.GetBestMapForUnit
        and call(Q.IsFailed,t.quest)==false and call(Q.IsQuestDisabledForSession,t.quest)==false then
        local x,y
        if t.paid then
            local now=call(GetTime)
            local old=t.paid
            if finite(now) and now>=old.at and now-old.at<=.35
                and call(Q.IsQuestFlaggedCompleted,old.quest)==true and call(Q.IsOnQuest,old.quest)==false
                and call(M.HasUserWaypoint)==false and call(AT.HasPriorityWaypoint)==false
                and not call(AT.GetLevelGuideRoutePoint) then
                x,y=readPaidSuccessorPoint(old,t.quest)
            end
        else x,y=readSightReadyPacket(t,true) end
        if x==t.x and y==t.y then
            local world,wx,wy=worldPosition(t.map,x,y)
            if world==t.world and finite(wx) and finite(wy)
                and (wx-t.wx)^2+(wy-t.wy)^2<=.1^2
                and readyNativeGround(t,world,wx,wy,t.body,true) then
                focusTurnIn.firstNativeReady=nil
                if t.paid and runtime.zoneFirstWalk and rawequal(runtime.zoneFirstWalk.first,t) then
                    runtime.zoneFirstWalk=nil
                end
                return true
            end
        end
    end
    if rawequal(t.point,focusTurnIn) and focusTurnIn.firstNativeReady==t then
        if t.paid and runtime.zoneFirstWalk and rawequal(runtime.zoneFirstWalk.first,t) then
            runtime.zoneFirstWalk=nil
        end
        -- Retire the rejected numeric point even if stock ownership
        -- changed, so ordinary redraws cannot keep planning from it.
        -- Only the same current ready role may resume waiting for a
        -- fresh native marker. Do not restore it to a different owner.
        if focus==t.quest and AT.char==t.owner and AT.db==t.db and autoFocusArea==t.map
            and not focusFromOrder and not manualHUDQuest and call(M.GetBestMapForUnit,"player")==t.map
            and call(Q.IsOnQuest,t.quest)==true and call(Q.ReadyForTurnIn,t.quest)==true then
            focusTurnIn=t.awaiting
            return false,true
        end
        focusTurnIn=nil
    end
    return false
end

local function inspectMovingReady(t,native)
    if not movingReadyScope(t) then return end
    local a=t.point
    local points=native or call(Q.GetQuestsOnMap,t.map)
    if not isType(points,"table") or #points>256 then return end
    if movingReadyHold~=t and rawequal(focusTurnIn,a) then
        for _,row in ipairs(points) do
            local ok,x,y=readableMovingNative(row,t)
            if ok and x==a[2] and y==a[3] then return false,false end
        end
    end
    local w,ox,oy=worldPosition(t.map,a[2],a[3])
    if w==nil or not finite(ox) or not finite(oy) then return end
    local rows=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[t.quest]
    if not isType(rows,"table") or #rows<2 or #rows>16 then return end
    local receiver,nearOld,count,observed=nil,false,0,{}
    local side=t.side=="Alliance" and 1 or 2
    for _,r in ipairs(rows) do
        if r[6]==0 or r[6]==side then
            if r[1]~=t.map or r[4]~=1 or not validID(r[5]) or receiver and receiver~=r[5]
                or not isType(r[7],"string") or r[7]=="" then return end
            local world,x,y=worldPosition(t.map,r[2],r[3])
            if world~=w or not finite(x) or not finite(y) then return end
            receiver,count=r[5],count+1
            if (x-ox)^2+(y-oy)^2<=2^2 then nearOld=true end
            observed[count]={x,y}
        end
    end
    if not nearOld or count<2 then return end
    local distinct
    for _,r in ipairs(observed) do if (r[1]-ox)^2+(r[2]-oy)^2>=8^2 then distinct=true;break end end
    if not distinct then return end
    local found,sx,sy,corroborated,other,ambiguous,oldPresent
    for _,row in ipairs(points) do
        local ok,x,y=readableMovingNative(row,t)
        if ok==false then ambiguous=true
        elseif ok then
            local actual,wx,wy=worldPosition(t.map,x,y)
            if actual~=w or not finite(wx) or not finite(wy) then
                ambiguous=true
            elseif (wx-ox)^2+(wy-oy)^2<=2^2 then
                oldPresent=true
            else
                other=true
                if found and (x~=sx or y~=sy) then ambiguous=true
                elseif not found then
                    found,sx,sy=true,x,y
                    if (wx-ox)^2+(wy-oy)^2>=8^2 and matchesTurnInReference(t.quest,t.map,x,y) then
                        for _,v in ipairs(observed) do
                            if (wx-v[1])^2+(wy-v[2])^2<=2^2 then corroborated=true;break end
                        end
                    end
                end
            end
        end
    end
    if not movingReadyScope(t) then return end
    if oldPresent then
        if movingReadyHold==t then
            focusTurnIn,movingReadyHold=t.point,nil
            return true,false
        end
        return false,false
    end
    if not other then return false,false end
    if ambiguous or not corroborated then
        -- A real different marker displaced A but no single same-recipient
        -- destination is known. Do not reissue A or accept a guessed B.
        if movingReadyHold==t then return false,true end
        movingReadyHold=t
        return true,true
    end
    focusTurnIn,movingReadyHold={t.map,sx,sy,autoRouteOwner=t.owner,autoRouteSettings=t.db},nil
    return true,false
end

function AT.WakeMovingReadyNativeRoute(t)
    return inspectMovingReady(t)==true
end

local function holdMovingReadyRoute(id)
    local t=movingReadyHold
    if t and t.quest==id and movingReadyScene(t) then return true end
end

-- During a player-position gap, only positive current native evidence can
-- displace a published ready route. An empty/uncertain read or a reordered
-- list that still contains the same hand-in does not invalidate it.
function AT.HasReplacedNativeQuestTurnInPoint(id,map,x,y,adoptMoving)
    if seasonalDarkmoon(id) then
        if not validID(map) or not xyValid(x,y) or not AT.IsQuestTurnInNavigation(id) then return false end
        local m,px,py=darkmoonTurnIn(id)
        return m~=map or math.abs(px-x)>1e-6 or math.abs(py-y)>1e-6
    end
    if not validID(map) or not xyValid(x,y) or not AT.IsQuestTurnInNavigation(id) then return false end
    local w,ox,oy=worldPosition(map,x,y)
    if w==nil or not finite(ox) or not finite(oy) then return false end
    local points=call(Q.GetQuestsOnMap,map)
    if not isType(points,"table") then return false end
    local changed=false
    for _,p in ipairs(points) do
        if field(p,"questID")==id and pointOnQuestMap(p,map) and turnInPin(p) then
            local px,py=field(p,"x"),field(p,"y")
            if xyValid(px,py) and matchesTurnInReference(id,map,px,py) then
                local world,wx,wy=worldPosition(map,px,py)
                if world==w and finite(wx) and finite(wy) then
                    if (wx-ox)^2+(wy-oy)^2<=2^2 then return false end
                    changed=true
                end
            end
        end
    end
    if changed and adoptMoving then
        local t=AT.GetMovingReadyNativeRouteToken()
        if t and t.quest==id and t.map==map and t.point[2]==x and t.point[3]==y then
            inspectMovingReady(t,points)
        end
    end
    return changed
end

-- Keep a small session-local index of maps where the client has already
-- exposed real ready-for-turn-in POIs. Keep the map IDs, never coordinates:
-- always re-query the native pin so changed phasing does not reuse stale data.
local nativeTurnInMaps={}
local turnInMapCount=0
local function rememberTurnInMap(quest,map)
    if call(Q.IsOnQuest,quest)~=true then return end
    if nativeTurnInMaps[quest]==nil then
        if turnInMapCount>=64 then return end
        turnInMapCount=turnInMapCount+1
    end
    nativeTurnInMaps[quest]=map
end
local function forgetTurnInMap(quest)
    if validID(quest) and nativeTurnInMaps[quest] then
        nativeTurnInMaps[quest]=nil
        turnInMapCount=turnInMapCount-1
    end
end


-- EG Link records actual turn-in offers. Do not guess a destination from a
-- generic waypoint or choose between two distinct recorded finishers.
-- Independently checked reference turn-ins; never route to these without a
-- native pin. For 26 and 161 the exact quest names the NPC, whose position is
-- independently observed in Forever by Efficient Games on other quests.
-- https://www.wowhead.com/forever/quest=26/a-lesson-to-learn
-- https://www.wowhead.com/forever/quest=161/a-dark-threat-looms
-- Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.
-- Westfall 103/104/140 coordinates adapted from AllTheThings (MIT).
-- https://github.com/ATTWoWAddon/AllTheThings ; license notice in README.
local referenceTurnIns={
    [26]={{1450,.5622,.305,1,11802,0,"Dendrite Starblaze"}},
    [103]={{1436,.300,.860,1,392,0,"Captain Grayson"}},
    [104]={{1436,.300,.860,1,392,0,"Captain Grayson"}},
    [140]={{1436,.2597,.1690,2,33,0,"Locked Chest"}},
    [161]={{1437,.5014,.1827,1,1073,1,"Ashlan Stonesmirk"}},
    [623]={{1445,.688,.532,1,2616,1,"Privateer Groy"}},
}
observedTurnIn=function(id,map,x,y,reference,skipName)
    if seasonalDarkmoon(id) then return end
    local source
    local verifiedCompletion=AT.NQTDB and AT.NQTDB.VerifiedCompletionTurnIns
    local fresh=verifiedCompletion and verifiedCompletion[id]
    if reference=="verified" then
        source=fresh or (AT.ForeverVerifiedEndpointReferences and AT.ForeverVerifiedEndpointReferences[id])
    elseif reference then
        source=fresh or referenceTurnIns[id] or (AT.ForeverQuestNPCReferences and AT.ForeverQuestNPCReferences[id])
            or (AT.ForeverATTQuestNPCReferences and AT.ForeverATTQuestNPCReferences[id])
            or (AT.ForeverVerifiedEndpointReferences and AT.ForeverVerifiedEndpointReferences[id])
            or (AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[id])
            or (AT.NQTDB and AT.NQTDB.TurnIns and AT.NQTDB.TurnIns[id])
            or (AT.NQTDB and AT.NQTDB.CorroboratedTurnInLabels and AT.NQTDB.CorroboratedTurnInLabels[id])
    else
        source=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
    end
    if not isType(source,"table") then return end
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    local found
    for _,p in ipairs(source) do
        local m,px,py,kind,entity,access=unpack(p)
        if validID(m) and xyValid(px,py) and (access==0 or access==side)
            and (not map or map==m and math.abs(x-px)<=.012 and math.abs(y-py)<=.012) then
            if not found then found=p
            elseif found[1]~=m or found[4]~=kind or found[5]~=entity
                or math.abs(found[2]-px)>.012 or math.abs(found[3]-py)>.012 then return end
        end
    end
    if not found then return end
    local m,px,py,kind,entity,_,name=unpack(found)
    if skipName then return m,px,py end
    if kind==1 then
        local locale=call(GetLocale)
        if locale~="enUS" and locale~="enGB" then
            name=nil
        elseif not reference and (not isType(name,"string") or name=="") then
            local names=AT.NQTDB and AT.NQTDB.ObservedTurnInNames
            local exact=names and names[id]
            if exact and exact[1]==entity then name=exact[2] end
        end
        for _,unit in ipairs({"npc","target","mouseover"}) do
            local guid=call(UnitGUID,unit)
            local npc=isType(guid,"string") and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
            if npc==entity then
                local actual=call(UnitName,unit)
                if isType(actual,"string") and actual~="" then name=actual;break end
            end
        end
    elseif kind==2 and not reference and (not isType(name,"string") or name=="") then
        local locale=call(GetLocale)
        local names=AT.NQTDB and AT.NQTDB.ObservedObjectTurnInNames
        local exact=names and names[id]
        if (locale=="enUS" or locale=="enGB") and exact and exact[1]==m and exact[4]==entity and exact[5]==side
            and math.abs(px-exact[2])<=.004 and math.abs(py-exact[3])<=.004
            and (not map or math.abs(x-exact[2])<=.004 and math.abs(y-exact[3])<=.004)
            then name=exact[6] end
    end
    if not isType(name,"string") or name=="" then name=nil end
    return m,px,py,name,kind==1 and name~=nil,kind==1 and name and entity or nil
end

local function roamingTurnIn(id)
    local identities=AT.NQTDB and AT.NQTDB.RoamingTurnInIdentities
    return identities and identities[id]
end

local function roamingLabel(id,row)
    if not row or call(Q.IsOnQuest,id)~=true then return end
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    if row[5]~=0 and row[5]~=side then return end
    local seen=0
    for _,p in ipairs(AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id] or {}) do
        if p[6]==0 or p[6]==side then
            if p[1]~=row[1] or p[4]~=1 or p[5]~=row[2] then return end
            seen=seen+1
        end
    end
    if seen<2 then return end
    for _,unit in ipairs({"npc","target","mouseover"}) do
        local guid=call(UnitGUID,unit)
        local npc=isType(guid,"string") and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if npc==row[2] then
            local name=call(UnitName,unit)
            if isType(name,"string") and name~="" then return name,row[4] end
        end
    end
    local locale=call(GetLocale)
    if locale=="enUS" or locale=="enGB" then return row[3],row[4] end
end

resolveTurnInPoint=function(id,viewMap,wantName,lookup,wantIdentity)
    if seasonalDarkmoon(id) then return darkmoonTurnIn(id,lookup) end
    local visited={}
    local function chain(map)
        for _=1,4 do
            if not validID(map) or visited[map] then break end
            visited[map]=true
            local m,x,y=nativeTurnIn(id,map,lookup)
            if m then return m,x,y end
            local info=M and call(M.GetMapInfo,map)
            map=field(info,"parentMapID")
        end
    end
    -- A generic waypoint can suggest which map to inspect, but never becomes
    -- a destination by itself: it may still point to the last objective.
    local m,x,y
    if validID(viewMap) then
        m,x,y=nativeTurnIn(id,viewMap,lookup)
        visited[viewMap]=true
    end
    local hint=call(Q.GetNextWaypoint,id)
    if not m then m,x,y=chain(hint) end
    if not m then m,x,y=chain(M and call(M.GetBestMapForUnit,"player")) end
    if not m then m,x,y=chain(call(Q.GetMapForQuestPOIs)) end
    if not m and WorldMapFrame then m,x,y=chain(call(WorldMapFrame.GetMapID,WorldMapFrame)) end
    local origins=AT.char and AT.char.zoneQuestOrigins
    if not m then m,x,y=chain(field(origins,id)) end
    if not m then m,x,y=chain(nativeTurnInMaps[id]) end
    -- A reference may tell us where to ask the client, not where to route.
    if not m then
        local faction=call(UnitFactionGroup,"player")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
        local budget=8
        local function queryHints(pack)
            for _,p in ipairs(pack and pack[id] or {}) do
                local map,access=p[1],p[6]
                if validID(map) and not visited[map] and (access==0 or access==side) then
                    visited[map]=true
                    budget=budget-1
                    m,x,y=nativeTurnIn(id,map,lookup)
                    if m or budget==0 then return true end
                end
            end
        end
        if not queryHints(AT.ObservedQuestTurnIns) and not queryHints(AT.NQTDB and AT.NQTDB.VerifiedCompletionTurnIns)
            and not queryHints(referenceTurnIns) and not queryHints(AT.ForeverQuestNPCReferences) and not queryHints(AT.ForeverATTQuestNPCReferences) then
            if not queryHints(AT.ForeverVerifiedEndpointReferences) and not queryHints(AT.ForeverSupplementalTurnInReferences) then
                if not queryHints(AT.NQTDB and AT.NQTDB.TurnIns) then
                    queryHints(AT.NQTDB and AT.NQTDB.CorroboratedTurnInLabels)
                end
            end
        end
    end
    if m then rememberTurnInMap(id,m) end
    if m and not wantName then return m,x,y end
    local roaming=roamingTurnIn(id)
    if roaming then
        local name
        if m==roaming[1] and wantName then name=roamingLabel(id,roaming) end
        return m,x,y,name,name~=nil
    end
    local knownMap,kx,ky,label,npcOnly,entity=observedTurnIn(id,m,x,y)
    if knownMap then
        if wantIdentity==true and wantName then return m or knownMap,x or kx,y or ky,label,npcOnly,nil,entity end
        return m or knownMap,x or kx,y or ky,wantName and label or nil,wantName and npcOnly or nil
    end
    if wantName then
        local ref,rx,ry,npc,clickable,refEntity=observedTurnIn(id,m,x,y,true)
        if ref then
            if wantIdentity==true then return m or ref,x or rx,y or ry,npc,clickable,not m,refEntity end
            return m or ref,x or rx,y or ry,npc,clickable,not m
        end
    end
    return m,x,y
end

recordedTurnInPoint=function(id)
    -- Never paper over a conflicting observation, or route to a
    -- floor placeholder, a quest giver, or a previous objective.
    if seasonalDarkmoon(id) or roamingTurnIn(id) or call(Q.IsOnQuest,id)~=true then return end
    local inside,kind=call(IsInInstance)
    if inside==true and kind~="none" then return end
    local raw=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
    if raw then
        -- Verified same-actor interaction positions can differ slightly as the
        -- player faces the NPC. Never use this to resolve different finishers
        -- or charts, any moving actor, or a long-distance observation.
        local verified=AT.NQTDB and AT.NQTDB.VerifiedObservedFinisherApproaches
        local r=verified and verified[id]
        if not r or zoneID(r[1])~=r[1] then return end
        local faction=call(UnitFactionGroup,"player")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
        if r[5]~=side then return end
        local w,x,y=worldPosition(r[1],r[2],r[3])
        if w==nil then return end
        local found
        for _,p in ipairs(raw) do
            if p[1]~=r[1] or p[4]~=1 or p[5]~=r[4] or p[6]~=side or not xyValid(p[2],p[3]) then return end
            local other,px,py=worldPosition(p[1],p[2],p[3])
            if other~=w or (px-x)^2+(py-y)^2>16^2 then return end
            if p[2]==r[2] and p[3]==r[3] then found=true end
        end
        if found then return r[1],r[2],r[3],"verified local hand-in" end
        return
    end
    local m,x,y=observedTurnIn(id,nil,nil,nil,"verified",true)
    if m and zoneID(m)==m then return m,x,y,"verified turn-in" end
    local rows=(AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[id])
        or (AT.NQTDB and AT.NQTDB.TurnIns[id])
    if not isType(rows,"table") or #rows~=1 then return end
    local r=rows[1]
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    if r[4]==1 and validID(r[5]) and isType(r[7],"string") and r[7]~=""
        and (r[6]==0 or r[6]==side) and xyValid(r[2],r[3]) and validID(r[1]) and zoneID(r[1])==r[1] then
        return r[1],r[2],r[3],"recorded NPC location"
    end
end

-- Exact native ready receiver, independent of generic objective hints.
-- The ordinary resolver may discover the chart, but the destination is
-- a unique positive native receiver row, never a giver or cached POI.
function AT.CaptureCurrentReadyNativeRecipient(id,source)
    local owner=AT.CaptureCurrentDirectQuestOwner(id,source,true)
    if not owner then return end
    local log,maps=Q,M
    local origin,root,raw=AT.GetCurrentOrdinaryReadyMainland()
    if not origin or not raw then return end
    local m,x,y=resolveTurnInPoint(id,origin,false)
    if not (validID(origin) and zoneID(origin)==origin and validID(m) and xyValid(x,y)) then return end
    local nativeMap,nativeX,nativeY=m,x,y
    local childRecipient=m==raw and raw~=origin
    if not childRecipient and zoneID(m)~=m then return end
    local read=log.GetQuestsOnMap
    local forward,inverse,vec=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,CreateVector2D
    local function normalizeChild()
        -- Reuse the exact currently grounded owner/child and project
        -- the native receiver itself, never the generic quest waypoint.
        if not (childRecipient and owner() and rawequal(maps,M) and rawequal(maps,C_Map)
            and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(inverse,maps.GetMapPosFromWorldPos)
            and rawequal(vec,CreateVector2D) and rawequal(read,log.GetQuestsOnMap)) then return end
        local a,b,c=AT.GetCurrentOrdinaryReadyMainland()
        if a~=origin or b~=root or c~=raw then return end
        local world=root==1415 and 0 or root==1414 and 1
        if world==nil then return end
        local function xy(p)
            if not ordinary(p) or not p then return end
            return call(function()return p:GetXY()end)
        end
        local function from(chart,u,v)
            local w,p=call(forward,chart,call(vec,u,v))
            local X,Y=xy(p)
            if w==world and finite(X) and finite(Y) and (X~=0 or Y~=0) then return X,Y,p end
        end
        local X,Y,p=from(raw,nativeX,nativeY)
        if not p then return end
        local map,point=call(inverse,world,p,origin)
        local u,v=xy(point)
        if map~=origin or not xyValid(u,v) then return end
        local A,B,round=from(origin,u,v)
        if not round or (A-X)^2+(B-Y)^2>.10^2 then return end
        local back,rawPoint=call(inverse,world,round,raw)
        local rx,ry=xy(rawPoint)
        if back~=raw or not xyValid(rx,ry) or math.abs(rx-nativeX)>.000001 or math.abs(ry-nativeY)>.000001
            or not matchesTurnInReference(id,origin,u,v) or not owner()
            or not rawequal(forward,maps.GetWorldPosFromMapPos) or not rawequal(inverse,maps.GetMapPosFromWorldPos)
            or not rawequal(vec,CreateVector2D) or not rawequal(read,log.GetQuestsOnMap) then return end
        return u,v
    end
    if childRecipient then
        x,y=normalizeChild()
        if not xyValid(x,y) then return end
        m=origin
    end
    local function chart(map,parent)
        local info=call(maps.GetMapInfo,map)
        return field(info,"mapID")==map and field(info,"mapType")==3 and field(info,"parentMapID")==parent
    end
    local parent=field(call(maps.GetMapInfo,origin),"parentMapID")
    if (parent~=1414 and parent~=1415) or not chart(origin,parent) or not chart(m,parent) then return end
    local function unique(map,wanted)
        local rows=call(read,map)
        if not isType(rows,"table") or #rows>256 then return false end
        local found=false
        for _,r in ipairs(rows) do
            local q=field(r,"questID")
            if not validID(q) then return false end
            if q==id then
                -- A still-held objective or projected transition is not
                -- the recipient. Only a complete native ready row counts.
                if field(r,"inProgress")==false and field(r,"isQuestStart")==false then
                    if not (wanted and not found and field(r,"mapID")==map
                        and field(r,"isMapIndicatorQuest")==false
                        and ordinary(r.childDepth) and (r.childDepth==nil or r.childDepth==0)
                        and field(r,"x")==nativeX and field(r,"y")==nativeY
                        and (not childRecipient or field(r,"isHidden")==false and field(r,"isOnQuest")==true)) then return false end
                    found=true
                elseif wanted then return false end
            end
        end
        return found==wanted
    end
    local function current()
        local originNow,rootNow,rawNow=AT.GetCurrentOrdinaryReadyMainland()
        if not (owner() and rawequal(log,Q) and rawequal(maps,M) and rawequal(read,log.GetQuestsOnMap)
            and originNow==origin and rootNow==root and rawNow==raw and chart(origin,parent) and chart(m,parent)
            and unique(nativeMap,true) and (nativeMap==origin or unique(origin,false))) then return false end
        local a,b,c=resolveTurnInPoint(id,origin,false)
        if a~=nativeMap or b~=nativeX or c~=nativeY then return false end
        if childRecipient then
            local u,v=normalizeChild()
            if u~=x or v~=y then return false end
        end
        if not (owner() and unique(nativeMap,true) and (nativeMap==origin or unique(origin,false))) then return false end
        if childRecipient then
            -- The final native receiver reads may themselves precede a
            -- chart, owner or provider change. Recheck the same grounded
            -- child scope before publishing any normalized recipient.
            local z,r,c=AT.GetCurrentOrdinaryReadyMainland()
            return z==origin and r==root and c==raw and owner()
                and rawequal(read,log.GetQuestsOnMap) and rawequal(forward,maps.GetWorldPosFromMapPos)
                and rawequal(inverse,maps.GetMapPosFromWorldPos) and rawequal(vec,CreateVector2D)
        end
        return true
    end
    return current() and {id=id,map=m,x=x,y=y,source=source,current=current,owner=owner,
        rawChild=childRecipient and nativeMap or nil} or nil
end

function AT.GetQuestTurnInPoint(id,viewMap)
    if not AT.IsQuestTurnInNavigation(id) then return end
    if seasonalDarkmoon(id) then return darkmoonTurnIn(id) end
    local q,source=AT.GetQuestNavigationID()
    if q==id and source=="hud" and manualWasReady then
        local zone,_,raw=AT.GetCurrentOrdinaryReadyMainland()
        if zone and raw~=zone then
            local live=AT.CaptureCurrentReadyNativeRecipient(id,"hud")
            if live and live.rawChild==raw and live.current() then return live.map,live.x,live.y end
        end
    end
    if q==id and source=="turn-in" and AT.CaptureCurrentDirectQuestOwner(id,"order",true) then
        local live=AT.CaptureCurrentReadyNativeRecipient(id,"order")
        if live and live.current() then return live.map,live.x,live.y end
        -- Numbered ready ownership is not proof of a receiver. No generic
        -- or remembered turn-in may replace the vanished native row.
        return
    end
    local watchedReady=q==id and source=="turn-in" and AT.CaptureCurrentManualWatchOwner(id,true)
    local hudTransition=q==id and source=="hud" and not manualWasReady and AT.db.autoFocus==false
        and AT.CaptureCurrentDirectQuestOwner(id,"hud",true)
    local selectedReady=q==id and source=="turn-in" and not watchedReady
        and AT.CaptureCurrentDirectQuestOwner(id,"selected",true)
    local prior=AT.currentExplicitReadyRecipient
    local priorOwned=prior and prior.id==id and call(prior.owner)==true
    if selectedReady then
        local live=AT.CaptureCurrentReadyNativeRecipient(id,"selected")
        if live and live.current() then return live.map,live.x,live.y end
        -- A previous actual receiver that is no longer uniquely readable
        -- cannot be replaced by a generic or recorded fallback.
        local normalized,_,raw=AT.GetCurrentOrdinaryReadyMainland()
        if normalized and normalized~=raw or priorOwned and prior.source=="selected" then return end
        local origin=call(M.GetBestMapForUnit,"player")
        local m=resolveTurnInPoint(id,origin,false)
        local parent=field(call(M.GetMapInfo,origin),"parentMapID")
        if validID(m) and zoneID(origin)==origin and zoneID(m)==m
            and (parent==1414 or parent==1415) and field(call(M.GetMapInfo,m),"parentMapID")==parent then return end
        -- Older/special charts and cold independently-recorded hand-ins
        -- retain their existing path; no new proof is inferred here.
    end
    if watchedReady or hudTransition then
        local live=AT.CaptureCurrentReadyNativeRecipient(id,watchedReady and "watched" or "hud")
        if live and live.current() then return live.map,live.x,live.y end
        -- Preserve the pre-existing local watch fallback only. A newly
        -- retained foreign watch or HUD ready phase cannot borrow it.
        local normalized,_,raw=AT.GetCurrentOrdinaryReadyMainland()
        if watchedReady and normalized==raw and not (priorOwned and prior.source=="watched") then
            local origin=call(M.GetBestMapForUnit,"player")
            local hint=call(Q.GetNextWaypoint,id)
            if not validID(hint) or zoneID(hint)==zoneID(origin) then
                -- A present but non-unique/contradictory native recipient
                -- is never permission to fall back to a recorded point.
                local m=resolveTurnInPoint(id,origin,false)
                if not m then
                    local a,x,y=recordedTurnInPoint(id)
                    if a and zoneID(a)==zoneID(origin) and watchedReady() then return a,x,y end
                end
            end
        end
        return
    end
    if holdMovingReadyRoute(id) and not AT.GetQuestHUDManualFocus() then return end
    if focus==id and focusTurnIn and focusTurnIn.nativePacket and not AT.GetQuestHUDManualFocus() then
        local r=focusTurnIn.nativePacket
        if sightReadyScope(r.token) then
            local x,y=readSightReadyPacket(r.token)
            if x==r.x and y==r.y then
                local world,wx,wy=worldPosition(r.token.map,x,y)
                if world==r.world and finite(wx) and finite(wy)
                    and (wx-r.wx)^2+(wy-r.wy)^2<=.1^2 and readyNativeGround(r.token,world,wx,wy) then
                    return r.token.map,x,y
                end
            end
        end
        return
    end
    if focus==id and focusTurnIn and focusTurnIn[1] and not AT.GetQuestHUDManualFocus() then return unpack(focusTurnIn) end
    local m,x,y=resolveTurnInPoint(id,viewMap,false)
    if m then return m,x,y end
    return recordedTurnInPoint(id)
end

-- Read-only authority for an OpenMap redraw of a solved native hand-in.
-- No recorded-only, moving or live-sighting marker can direct this paint.
function AT.CaptureOpenMapStaticReadyPaint(id,point)
    local a=focusTurnIn
    if not (validID(id) and a and not a.liveSight and not a.nativePacket
        and not seasonalDarkmoon(id) and not roamingTurnIn(id) and not holdMovingReadyRoute(id)
        and not focusFromOrder and not manualHUDQuest and focus==id and ownedSuper==id
        and a.autoRouteOwner==AT.char and a.autoRouteSettings==AT.db
        and a[1]==point.map and a[2]==point.x and a[3]==point.y and a[1]==autoFocusArea) then return end
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    if not (build=="71139" or build=="71309" or build=="71346") or side~="Alliance" and side~="Horde" then return end
    local t={quest=id,map=point.map,point=a,db=AT.db,owner=AT.char,side=side,build=build}
    local px,py=point.x,point.y
    local packet
    local poi,scoped,global=Q.GetQuestsOnMap,Q.GetNextWaypointForMap,Q.GetNextWaypoint
    local function current()
        return rawequal(focusTurnIn,a) and ownedSuper==id and not focusFromOrder and not manualHUDQuest
            and not a.liveSight and not a.nativePacket and not holdMovingReadyRoute(id)
            and a[1]==t.map and a[2]==px and a[3]==py
            and rawequal(poi,Q.GetQuestsOnMap) and rawequal(scoped,Q.GetNextWaypointForMap)
            and rawequal(global,Q.GetNextWaypoint) and movingReadyScope(t)
    end
    return function()
        if not current() then return false end
        -- The exact current ready POI and named recipient are required
        -- in either case. Never mix two evidence forms during a draw.
        local x,y,source=readPaidSuccessorPoint(t,id,nil,true)
        if x~=px or y~=py or packet and packet~=source or not current() then return false end
        packet=source
        return true
    end
end

-- Bind a clicked OpenMap choice or native supertracked ready quest to
-- one named static recipient before the controller can draw its solved
-- path. This does not create a target or change the live quest watch.
function AT.CaptureExplicitOpenMapReadyScope(id,point,native)
    local choice=runtime.openMapObjectiveChoice
    local owner,settings=AT.char,AT.db
    if not ((native==true and owner and settings and settings.autoFocus==false
        or not native and choice and choice.quest==id) and isType(point,"table") and validID(point.map)
        and xyValid(point.x,point.y) and not (point.x==0 and point.y==0)
        and not seasonalDarkmoon(id) and not roamingTurnIn(id) and not holdMovingReadyRoute(id)) then return end
    local map,x,y=point.map,point.x,point.y
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    if not (build=="71139" or build=="71309" or build=="71346") or side~="Alliance" and side~="Horde" then return end
    local t={map=map,side=side}
    local poi,scoped,global=Q.GetQuestsOnMap,Q.GetNextWaypointForMap,Q.GetNextWaypoint
    local ready,held,failed,disabled=Q.ReadyForTurnIn,Q.IsOnQuest,Q.IsFailed,Q.IsQuestDisabledForSession
    local track,super=S.GetSuperTrackedQuestID,S.IsSuperTrackingQuest
    local priority=S.GetHighestPrioritySuperTrackingType
    local count,index,watch=Q.GetNumQuestWatches,Q.GetQuestIDForQuestWatchIndex,Q.GetQuestWatchType
    local anything=S.IsSuperTrackingAnything
    local watchTypes=field(Enum,"QuestWatchType")
    local manual=field(watchTypes,"Manual")
    local function noSupertrack()
        if not ordinary(track) or type(track)~="function" then return false end
        local ok,selected=pcall(track)
        return ok and ordinary(selected) and (selected==nil or selected==0)
            and call(super)==false and call(anything)==false
    end
    -- Keep the origin of the ready role fixed. A manual watch is not a
    -- supertrack and cannot borrow its priority or acquire a new watch.
    local watchOnly=native and noSupertrack()
    local function exactManualWatch()
        return finite(manual) and rawequal(watchTypes,field(Enum,"QuestWatchType"))
            and field(watchTypes,"Manual")==manual and not ownedWatch and not ownedSuper
            and rawequal(Q.GetNumQuestWatches,count) and rawequal(Q.GetQuestIDForQuestWatchIndex,index)
            and rawequal(Q.GetQuestWatchType,watch) and rawequal(S.IsSuperTrackingAnything,anything)
            and call(count)==1 and call(index,1)==id and call(watch,id)==manual
    end
    local function priorityMatches()
        if not ordinary(priority) or type(priority)~="function" then return false end
        local ok,highest=pcall(priority)
        return ok and ordinary(highest) and highest==nil
    end
    local function current(forWatch,rebound)
        local nav,source=AT.GetQuestNavigationID()
        local _,stamp=call(GetBuildInfo)
        local exactSource
        if native then
            exactSource=source=="turn-in" and not manualHUDQuest and ownedSuper~=id
                and rawequal(owner,AT.char) and rawequal(settings,AT.db)
                and settings.enabled==true and settings.autoFocus==false and settings.showQuestRoute~=false
                and ((not forWatch and not rebound) or exactManualWatch())
                and (forWatch and noSupertrack() or not forWatch and call(track)==id and call(super)==true
                    and (not rebound or call(anything)==true))
        else
            exactSource=source=="hud" and manualHUDQuest==id and manualFromMap=="openmap" and manualWasReady==true
                and rawequal(runtime.openMapObjectiveChoice,choice) and rawequal(choice.char,AT.char) and rawequal(choice.db,AT.db)
        end
        return nav==id and exactSource and rawequal(Q,C_QuestLog) and rawequal(M,C_Map) and rawequal(S,C_SuperTrack)
            and rawequal(Q.GetQuestsOnMap,poi) and rawequal(Q.GetNextWaypointForMap,scoped) and rawequal(Q.GetNextWaypoint,global)
            and rawequal(Q.IsOnQuest,held) and rawequal(Q.ReadyForTurnIn,ready) and rawequal(Q.IsFailed,failed)
            and rawequal(Q.IsQuestDisabledForSession,disabled) and rawequal(S.GetSuperTrackedQuestID,track)
            and rawequal(S.IsSuperTrackingQuest,super) and rawequal(S.GetHighestPrioritySuperTrackingType,priority)
            and point.map==map and point.x==x and point.y==y
            and call(UnitFactionGroup,"player")==side and stamp==build and call(M.GetBestMapForUnit,"player")==map
            and not holdMovingReadyRoute(id) and call(held,id)==true and call(ready,id)==true
    end
    local packet,receiver
    local seedRows,seedRow,seedName,seedSide
    local function receiverRows()
        return (AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id])
            or (AT.ForeverQuestNPCReferences and AT.ForeverQuestNPCReferences[id])
            or (AT.ForeverVerifiedEndpointReferences and AT.ForeverVerifiedEndpointReferences[id])
            or (AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[id])
    end
    local function sameSeed()
        return isType(seedRows,"table") and rawequal(seedRows,receiverRows()) and #seedRows==1
            and rawequal(seedRow,rawget(seedRows,1)) and isType(seedRow,"table")
            and field(seedRow,1)==map and field(seedRow,2)==x and field(seedRow,3)==y and field(seedRow,4)==1
            and field(seedRow,5)==receiver and field(seedRow,6)==seedSide and field(seedRow,7)==seedName
    end
    local function readyPacketAbsent()
        local ok,a,b=pcall(scoped,id,map)
        local read,m,u,v=pcall(global,id)
        if not (ok and read and ordinary(a) and ordinary(b) and ordinary(m) and ordinary(u) and ordinary(v)
            and a==nil and b==nil and m==nil and u==nil and v==nil) then return false end
        local has,p=pcall(poi,map)
        if not has or not isType(p,"table") or #p>256 then return false end
        local n,len=0,#p
        for k,row in pairs(p) do
            n=n+1
            if n>256 or not validID(k) or k>len or not isType(row,"table") then return false end
            local q=field(row,"questID")
            if not validID(q) or q==id then return false end
        end
        return n==len
    end
    local function noStockCompetitor()
        for _,name in ipairs(movingStockOther) do
            local read=rawget(S,name)
            if not ordinary(read) or type(read)=="function" and call(read)~=false then return false end
        end
        return true
    end
    local function scene(forWatch,rebound)
        if not current(forWatch,rebound) then return false end
        local watched,tracking=call(track),call(super)
        if not (ordinary(watched) and ordinary(tracking) and (forWatch and (watched==nil or watched==0) and tracking==false
            or not forWatch and (watched==id and tracking==true or not native and watched==0 and tracking==false))) then return false end
        local types=Enum and Enum.SuperTrackingType
        if not ordinary(priority) then return false end
        if forWatch then
            if not priorityMatches() then return false end
        elseif native then
            if not types or not ordinary(types.Quest) or type(types.Quest)~="number" or call(priority)~=types.Quest then return false end
        elseif type(priority)=="function" then
            local ok,highest=pcall(priority)
            if not ok or not ordinary(highest) or highest~=nil and (not types or highest~=types.Quest) then return false end
        end
        if not noStockCompetitor() or seedRows and not sameSeed() then return false end
        local u,v,mode,actor=readPaidSuccessorPoint(t,id,nil,true)
        if u~=x or v~=y or not validID(actor) or packet and packet~=mode or receiver and receiver~=actor
            or not current(forWatch,rebound) or seedRows and not sameSeed() then return false end
        local nextWatch,nextTracking=call(track),call(super)
        if not ordinary(nextWatch) or not ordinary(nextTracking) or nextWatch~=watched or nextTracking~=tracking
            or forWatch and not priorityMatches()
            or native and not forWatch and (not types or call(priority)~=types.Quest) then return false end
        packet,receiver=mode,actor
        return true
    end
    local function bind(forWatch,rebound)
        return {watchOnly=forWatch, current=function() return current(forWatch,rebound) end,
            scene=function() return scene(forWatch,rebound) end}
    end
    local initial=bind(watchOnly,false)
    if not initial.scene() then
        -- A recorded receiver can seed identity, never paint. Retain
        -- an unresolved receipt only for a genuinely empty native packet.
        local types=field(Enum,"SuperTrackingType")
        local selected=field(types,"Quest")
        if not (native and initial.current() and noStockCompetitor()
            and (watchOnly and priorityMatches() or not watchOnly and finite(selected)
                and call(priority)==selected and call(anything)==true)
            and call(failed,id)==false and call(disabled,id)==false and not AT.IsQuestExcluded(id)
            and readyPacketAbsent()) then return end
        seedRows=receiverRows()
        seedRow=isType(seedRows,"table") and rawget(seedRows,1)
        receiver,seedSide,seedName=field(seedRow,5),field(seedRow,6),field(seedRow,7)
        if not (validID(receiver) and (seedSide==0 or seedSide==(side=="Alliance" and 1 or 2))
            and isType(seedName,"string") and seedName~="" and sameSeed()
            and readyPacketAbsent() and initial.current() and sameSeed()) then return end
        initial.awaitingNative=true
    end
    if native then
        -- An opposite role must prove the same prior packet and named
        -- recipient under the original readers. Never change a paint in flight.
        initial.alternate=function(wasWatch)
            if not packet or type(wasWatch)~="boolean" then return end
            local forWatch=not wasWatch
            if forWatch and not noSupertrack()
                or not forWatch and (call(track)~=id or call(super)~=true) then return end
            local opposite=bind(forWatch,true)
            if opposite.scene() then return opposite end
        end
    end
    return initial
end

-- Displaying a destination should never select the quest, watch it, or change GPS.
-- This reference can label a ready quest even if no floor pin is available.
-- Never return it as a waypoint or expose untranslated macro target names.
function AT.GetReadyQuestTurnInArea(id)
    if not completed(id) or call(Q.IsOnQuest,id)==false then return end
    local locale=call(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local roaming=roamingTurnIn(id)
    if roaming then
        local name,area=roamingLabel(id,roaming)
        if name then return area,name,true end
        return
    end
    local row=AT.ForeverTurnInAreaReferences and AT.ForeverTurnInAreaReferences[id]
    if not row then return end
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    if row[4]==0 or row[4]==side then return row[1],row[2],row[3] end
end

function AT.GetReadyQuestTurnInPoint(id,viewMap,lookup,wantIdentity,wantStockReady)
    local ready,stockReady=completed(id,wantStockReady)
    if not ready or call(Q.IsOnQuest,id)==false then return end
    -- The optional eighth value attests the very same native Ready read.
    -- Legacy compatibility and all point/route returns are unchanged.
    if stockReady then
        local m,x,y,name,npcOnly,approx,entity=resolveTurnInPoint(id,viewMap,true,lookup,wantIdentity)
        return m,x,y,name,npcOnly,approx,entity,true
    end
    return resolveTurnInPoint(id,viewMap,true,lookup,wantIdentity)
end

-- A routing backend compares all verified, currently available points on
-- this UI map. Quest choice remains with the tracker or the ordered queue.
-- Match the live quest by objective identity, not by catalog display order.
local observedObjectiveIDs={
    item={"itemID","itemId"},
    monster={"npcID","creatureID","monsterID"},
    object={"objectID","objectId"},
}
local function exactObservedCreditLabel(o)
    local loc=call(GetLocale)
    if loc~="enUS" and loc~="enGB" then return end
    local s=field(o,"text")
    if not isType(s,"string") or #s>220 then return end
    -- Only strip the ordinary numeric progress display, not words, qualifier text or punctuation inside names.
    s=s:gsub("^%s*%d+%s*/%s*%d+%s+",""):gsub("%s*:%s*%d+%s*/%s*%d+%s*$",""):gsub("%s+%d+%s*/%s*%d+%s*$",""):match("^%s*(.-)%s*$")
    if s~="" then return s end
end
local function liveObjectiveID(id,o,kind)
    local found
    for _,key in ipairs(observedObjectiveIDs[kind]) do
        local ok,v=pcall(function()return o[key] end)
        if not ok or not ordinary(v) then return nil,true end
        if v~=nil then
            if not validID(v) or found and found~=v then return nil,true end
            found=v
        end
    end
    if not found and kind=="monster" then
        -- The Nexus Quest macro already resolves English kill labels against this quest's
        -- exact known targets. A name-only result is never an identity for routing.
        local label=field(o,"text")
        if isType(label,"string") and label~="" then
            local _,mob=call(AT.GetQuestKillMobName,id,o,label)
            if validID(mob) then found=mob end
        end
    elseif not found and kind=="item" then
        local label=field(o,"text")
        if isType(label,"string") and label~="" then
            found=call(AT.ResolveRankQuestObjectiveItem,id,o,label)
        end
    end
    return validID(found) and found or nil,false
end

-- Read only within the existing three-row observed-target pass. Stock
-- does not supply actor IDs in every client: require the literal credit,
-- matching counters, and no conflicting optional identity.
function runtime.dunemaulCredit(proof,o)
    if proof.invalid then return end
    local text,kind=field(o,"text"),field(o,"type")
    if kind~="monster" or not isType(text,"string") or #text>100 then proof.invalid=true;return end
    local done,need,label=text:match("^%s*(%d+)%s*/%s*(%d+)%s+(.+)%s*$")
    if not label then label,done,need=text:match("^%s*(.-):%s*(%d+)%s*/%s*(%d+)%s*$") end
    local mob,record,count
    if label=="Dunemaul Enforcer slain" then mob,record,count=5472,383580,10
    elseif label=="Dunemaul Brute slain" then mob,record,count=5474,383579,10
    elseif label=="Gor'marok the Ravager slain" then mob,record,count=12046,383581,1 end
    local got,required,finished=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
    if not mob or proof[mob]~=nil or not finite(got) or got%1~=0 or got<0 or got>count
        or required~=count or tonumber(done)~=got or tonumber(need)~=count or finished~=(got==count) then
        proof.invalid=true;return
    end
    for _,key in ipairs({"npcID","creatureID","monsterID","objectiveID","objectiveId","objectiveType"}) do
        local ok,v=pcall(function()return o[key]end)
        local expected=key=="objectiveType" and 0
            or (key=="objectiveID" or key=="objectiveId") and record or mob
        if not ok or not ordinary(v) or (v~=nil and v~=expected) then proof.invalid=true;return end
    end
    proof[mob]=finished
end

-- Exact authored interactions whose credit reaches the quest log as an
-- item. This table does not supply any target or alter the route catalog.
runtime.stockStaticItemPoints={
    [4290]={{11504,383350,166863,.6843,.5684,1}},
    [3881]={{11113,382969,161526,.6840,.3657,1},{11112,382970,161521,.3849,.6624,2}},
}
function runtime.proveStockStaticItemPoint(db,live,w)
    local facts=w.rows
    if #live~=#facts then return end
    local seen,pending={}
    for _,o in ipairs(live) do
        if not isType(o,"table") or field(o,"type")~="item" or field(o,"numRequired")~=1 then return end
        local item,blocked=liveObjectiveID(w.quest,o,"item")
        local a,b=field(o,"itemID"),field(o,"itemId")
        if not item or (a~=item and b~=item) then return end
        local r
        for _,f in ipairs(facts) do if item==f[1] then r=f;break end end
        if blocked or not r or seen[item] then return end
        local ok,a,b=pcall(function()return o.objectiveID,o.objectiveId end)
        if not ok or not ordinary(a) or not ordinary(b) or (a~=r[2] and b~=r[2])
            or a~=nil and a~=r[2] or b~=nil and b~=r[2] then return end
        local done,n=field(o,"finished"),field(o,"numFulfilled")
        if done==false and n==0 and not pending then pending=r
        elseif done~=true or n~=1 then return end
        seen[item]=true
    end
    -- Normalized native floats and the authored decimal can round
    -- differently. This sub-milliyard window changes no route position.
    if not pending or math.abs(w.x-pending[4])>1e-7 or math.abs(w.y-pending[5])>1e-7 then return end
    local names=db.WitnessedObjectPickups and db.WitnessedObjectPickups[w.quest]
    local source=names and names[pending[1]]
    local observations=w.quest==3881 and db.ExactDuplicateApproaches or db.ObjectPickupApproaches
    local row=observations and observations[w.quest] and observations[w.quest][pending[6]]
    local p=row and type(row[4])=="table" and #row[4]==1 and row[4][1]
    if source and source[1]==pending[3] and row and row[1]=="item" and row[2]==pending[1] and row[3]==1
        and (w.quest==3881 or row[6]==pending[2]) and p and p[1]==1449 and p[2]==pending[4] and p[3]==pending[5] then
        w.object=pending[3]
    end
end

-- Trial of the Lake has an area-only criterion in current Forever 71619.
-- The exact bauble is a moving underwater container, not a fixed objective.
-- Public Forever object observations and player reports are search-area
-- sightings only; the shrine and recipient are separate fixed phases.
-- Source: Wowhead Forever quests 28/29; Warcraft Hub quests 28/29;
-- Out of Games object 177785; Forever Guide object 177785.
do
    local trials={
        [28]={faction="Horde",race=6,skyborne=96,mask="0000000200000020"},
        [29]={faction="Alliance",race=4,skyborne=95,mask="0000000100000008"},
    }
    local lakeMap=1450
    local search={
        {.480,.471,"Search lake; chest moves"}, -- Forever object observation, not live spawn
        {.546,.466,"Reported search spot"},     -- Forever player report
        {.563,.537,"Reported search spot"},     -- Forever player report
        {.590,.510,"Reported search spot"},     -- Forever Scout reported location
    }
    function AT.GetTrialLakeMapMarkers(id,map)
        local r=trials[id]
        if not r or map~=lakeMap or Q~=C_QuestLog or M~=C_Map or AT.IsQuestExcluded(id) then return end
        local version,build=call(GetBuildInfo)
        local _,_,class=call(UnitClass,"player")
        local _,_,race=call(UnitRace,"player")
        if version~="1.60.1" or tostring(build)~="71619" or class~=11
            or (race~=r.race and race~=r.skyborne) or call(UnitFactionGroup,"player")~=r.faction
            or call(IsInInstance)~=false or zoneID(map)~=map
            or call(Q.IsOnQuest,id)~=true or call(Q.IsQuestFlaggedCompleted,id)~=false
            or call(Q.IsFailed,id)~=false or call(Q.IsQuestDisabledForSession,id)~=false then return end
        local nativeTitle=call(Q.GetTitleForQuestID,id)
        if nativeTitle==nil then
            local index=call(Q.GetLogIndexForQuestID,id) or call(Q.GetQuestLogIndexByID,id)
            local info=validID(index) and call(Q.GetInfo,index)
            if field(info,"questID")==id and field(info,"isHeader")==false
                and field(info,"isHidden")~=true and field(info,"level")==16 then nativeTitle=field(info,"title") end
        end
        local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[id]
        local obj=field(d,10)
        if field(d,1)~=16 or field(d,2)~=16 or field(d,3)~=0 or field(d,4)~=0
            or field(d,5)~=r.mask or field(d,6)~=4 or field(d,7)~=1 or field(d,8)~=0
            or field(d,9)~="Trial of the Lake" or not isType(obj,"table") or next(obj)~=nil
            or nativeTitle~="Trial of the Lake"
            or call(AT.QuestCatalogRaceAllows,r.mask,race,r.faction=="Alliance" and 1 or 2)~=true then return end
        -- The native area can be absent (the actual missing-marker case),
        -- but an explicit different chart is contradictory.
        local chart=call(Q.GetQuestUiMapID,id,false)
        if chart~=nil and chart~=0 and chart~=lakeMap
            and not (chart==1414 and field(call(M.GetMapInfo,lakeMap),"parentMapID")==1414) then return end
        local ready=call(Q.ReadyForTurnIn,id)
        if ready==true or ready==1 then
            return {{map=lakeMap,x=.365,y=.401,kind="turn-in",label="Tajarri · turn in"}}
        end
        if ready~=false and ready~=0 then return end
        local count=call(C_Item and C_Item.GetItemCount or GetItemCount,15877,false,false,false,false)
        if not finite(count) or count<0 or count%1~=0 then return end
        if count>0 then
            return {{map=lakeMap,x=.360,y=.414,kind="shrine",label="Use bauble at Shrine of Remulos"}}
        end
        local points={}
        for _,v in ipairs(search) do
            points[#points+1]={map=lakeMap,x=v[1],y=v[2],kind="search",label=v[3]}
        end
        return points
    end

    function AT.TrialLakeRouteLegend(id,map,text)
        local points=AT.GetTrialLakeMapMarkers(id,map)
        if points and points[1] and points[1].kind=="search" and isType(text,"string") then
            return text.."  |  LAKE SEARCH; CHEST MOVES"
        end
        return text
    end

    function AT.GetTrialLakeRouteAreas(id,map)
        -- A route goal is a search area or use site, never an exact live
        -- chest match, native quest marker, or hand-in override.
        if call(M and M.GetBestMapForUnit,"player")~=lakeMap then return end
        local points=AT.GetTrialLakeMapMarkers(id,map)
        local out={}
        for _,v in ipairs(points or {})do
            if v.kind~="turn-in" then out[#out+1]={v.map,v.x,v.y} end
        end
        if #out>0 then return out end
    end
end

-- The Sea Lion trial's native item objective is the COMBINED pendant.
-- Two different, same-named lockboxes contain distinct intermediate items.
-- Each reported underwater site is a passive search hint; no swim path,
-- current live object, stock pin, or exact dry walking endpoint is asserted.
-- Horde #30: current 71619 native quest; Alliance #272: previously captured
-- native identity, current QuestV2 ID and independent Forever quest records.
-- The latter requires the character's actual current held native item row.
-- Four object/drop reports: Forever Guide objects 177794, 177844, 177792,
-- 177790. Coordinates are observed/rounded or current reported sightings.
do
    local records={
        [30]={faction="Horde",mask="00000002000000a0",races={[6]=true,[8]=true,[96]=true},native=380090,
            agility={1413,.5668,.0831,177794,"The Barrens"},endurance={1421,.2959,.2929,177844,"Silverpine Forest"}},
        [272]={faction="Alliance",mask="0000000100000008",races={[4]=true,[95]=true},native=380044,
            agility={1439,.490,.110,177792,"Darkshore"},endurance={1436,.180,.330,177790,"Westfall"}},
    }
    local function nativeRow(id)
        local index=call(Q.GetLogIndexForQuestID,id) or call(Q.GetQuestLogIndexByID,id)
        if not validID(index) then return end
        local info=call(Q.GetInfo,index)
        if field(info,"questID")==id and field(info,"isHeader")==false
            and field(info,"isHidden")==false and field(info,"level")==16
            and field(info,"title")=="Trial of the Sea Lion" then return info end
    end
    local function exactItemRow(o,r)
        if not isType(o,"table") or field(o,"type")~="item" then return end
        local need,got,finished=field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
        if need~=1 or (got~=0 and got~=1) or finished~=(got==1) then return end
        local known=false
        for _,keys in ipairs({
            {r.native,"objectiveID","objectiveId"},
            {15885,"itemID","itemId","objectID","objectId"},
            {false,"npcID","npcId","creatureID","monsterID","gameObjectID","areaTriggerID","spellID"},
        }) do
            for i=2,#keys do
                local ok,v=pcall(function()return o[keys[i]]end)
                if not ok or not ordinary(v) then return end
                if v~=nil then
                    if keys[1]==false or v~=keys[1] then return end
                    known=true
                end
            end
        end
        local ok,text=pcall(function()return o.text end)
        if not ok or not ordinary(text) or text~=nil and not isType(text,"string") then return end
        if text and text~="" then
            if #text>160 then return end
            local a,b,caption=text:match("^%s*(%d+)%s*/%s*(%d+)%s+(.+)%s*$")
            if not a then caption,a,b=text:match("^%s*(.-)%s*:%s*(%d+)%s*/%s*(%d+)%s*$") end
            if a then
                if tonumber(a)~=got or tonumber(b)~=need then return end
            else caption=text end
            caption=caption and caption:match("^%s*(.-)%s*$")
            if not caption or caption:lower()~="pendant of the sea lion" then return end
            known=true
        end
        if known then return true,finished end
    end
    local function count(id)
        local n=call(C_Item and C_Item.GetItemCount or GetItemCount,id,false,false,false,false)
        if finite(n) and n>=0 and n%1==0 then return n>0 end
    end
    local function onKnownChart(chart,r)
        if chart==nil or chart==0 or chart==1450 or chart==r.agility[1] or chart==r.endurance[1] then return true end
        -- Native class-quest map can be a continent rather than a zone.
        if chart~=1414 and chart~=1415 then return false end
        for _,m in ipairs({1450,r.agility[1],r.endurance[1]})do
            if field(call(M.GetMapInfo,m),"parentMapID")==chart then return true end
        end
        return false
    end
    local function missingHalf(out,v,item,short)
        out[#out+1]={map=v[1],x=v[2],y=v[3],kind="search",item=item,object=v[4],
            label="Search underwater: "..short.." half (reported lockbox)"}
    end
    function AT.ReadSeaLionObjectivePhase(id)
        local r=records[id]
        if not r or Q~=C_QuestLog or M~=C_Map or AT.IsQuestExcluded(id) then return end
        local version,build=call(GetBuildInfo)
        local _,_,class=call(UnitClass,"player")
        local _,_,race=call(UnitRace,"player")
        if version~="1.60.1" or tostring(build)~="71619" or class~=11 or not r.races[race]
            or call(UnitFactionGroup,"player")~=r.faction or call(IsInInstance)~=false
            or call(Q.IsOnQuest,id)~=true or call(Q.IsQuestFlaggedCompleted,id)~=false
            or call(Q.IsFailed,id)~=false or call(Q.IsQuestDisabledForSession,id)~=false then return end
        local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[id]
        local obj=field(d,10)
        local target=field(obj,1)
        local title=call(Q.GetTitleForQuestID,id)
        if title==nil and nativeRow(id) then title="Trial of the Sea Lion" end
        if field(d,1)~=16 or field(d,2)~=16 or field(d,3)~=0 or field(d,4)~=0
            or field(d,5)~=r.mask or field(d,6)~=4 or field(d,7)~=1 or field(d,8)~=0
            or field(d,9)~="Trial of the Sea Lion" or not isType(obj,"table") or #obj~=1
            or not isType(target,"table") or #target~=3 or field(target,1)~=2 or field(target,2)~=15885 or field(target,3)~=1
            or title~="Trial of the Sea Lion" or call(AT.QuestCatalogRaceAllows,r.mask,race,r.faction=="Alliance" and 1 or 2)~=true
            or not onKnownChart(call(Q.GetQuestUiMapID,id,false),r) then return end
        local ready=call(Q.ReadyForTurnIn,id)
        if ready~=true and ready~=1 and ready~=false and ready~=0 then return end
        local isReady=ready==true or ready==1
        local live=call(Q.GetQuestObjectives,id)
        local known,finished
        if isType(live,"table") and #live==1 then known,finished=exactItemRow(field(live,1),r) end
        -- The actual current ready flag plus a coherent native held log
        -- row can survive a missing objective vector, but not contradict
        -- a readable different/incomplete item objective.
        if not known then
            if not (isReady and (live==nil or isType(live,"table") and next(live)==nil) and nativeRow(id)) then return end
        elseif isReady and not finished then return end
        local state={quest=id,phase="search",markers={},agilityZone=r.agility[5],enduranceZone=r.endurance[5]}
        if not isReady then
            local assembled,agility,endurance=count(15885),count(15883),count(15882)
            if assembled==nil or agility==nil or endurance==nil then return end
            state.assembled,state.agility,state.endurance=assembled,agility,endurance
            if assembled then state.phase="turn-in"
            elseif finished then state.phase="pending";return state
            elseif agility and endurance then state.phase="shrine"
            else
                if not agility then missingHalf(state.markers,r.agility,15883,"Agility") end
                if not endurance then missingHalf(state.markers,r.endurance,15882,"Endurance") end
            end
        else state.phase="turn-in";state.nativeReady=true end
        if state.phase=="shrine" then
            -- Preserve Horde's shipped, prior native observed cast/credit
            -- location when its exact typed row is still intact. Alliance
            -- has the corroborated fixed shrine chart reference.
            local x,y=.360,.414
            local db=AT.NQTDB
            local row=db and db.TargetedItemApproaches and db.TargetedItemApproaches[id]
            local target=field(row,1)
            local sites=field(target,4)
            local p=field(sites,1)
            if id==30 and field(target,1)=="item" and field(target,2)==15885 and field(target,3)==1
                and field(target,5)==15883 and field(target,6)==380090 and field(target,8)==15882
                and isType(sites,"table") and #sites==1 and field(p,1)==1450
                and field(p,2)==.3614 and field(p,3)==.4114 then x,y=.3614,.4114 end
            state.markers[1]={map=1450,x=x,y=y,kind="shrine",label="Combine both halves at Shrine of Remulos"}
        elseif state.phase=="turn-in" then
            state.markers[1]={map=1450,x=.562,y=.306,kind="turn-in",label="Dendrite Starblaze · joined pendant"}
        end
        return state
    end
    function AT.GetSeaLionMapMarkers(id,map)
        if zoneID(map)~=map then return end
        local state=AT.ReadSeaLionObjectivePhase(id)
        local out={}
        for _,v in ipairs(state and state.markers or {})do
            if v.map==map then out[#out+1]=v end
        end
        if #out>0 then return out end
    end
    function AT.GetSeaLionRouteAreas(id,map)
        -- Only the fixed shrine-use action may supply a current local
        -- walking candidate. Underwater object areas remain map-only;
        -- the ordinary native route and recipient owner are not replaced.
        if id~=272 or map~=1450 or call(M and M.GetBestMapForUnit,"player")~=1450 then return end
        -- Horde already has the shipped exact native item-use route row;
        -- leave its established matcher in control, not this fallback.
        local state=AT.ReadSeaLionObjectivePhase(id)
        local p=state and state.phase=="shrine" and state.markers[1]
        if p then return {{p.map,p.x,p.y}} end
    end
    function AT.SeaLionRouteLegend(id,map,text)
        if not isType(text,"string") then return text end
        local points=AT.GetSeaLionMapMarkers(id,map)
        local p=points and points[1]
        if p and p.kind=="search" then return text.."  |  UNDERWATER SEARCH AREA; SWIM NOT ROUTED" end
        if p and p.kind=="shrine" then return text.."  |  COMBINE BOTH HALVES AT SHRINE" end
        return text
    end
end

-- One passive current chart may contain more than one valid class-quest
-- area. Keep distinct actual held identities and never auto-switch maps.
-- Read-only exact source volumes for held native type-10 exploration
-- objectives, Forever 71619. A volume is a map region, not a waypoint,
-- standing position, ground route, or floor inference.
do
    local records={
        {25,"Stonetalon Standstill",1440,1,1999.1500244141,-1121.2800292969,97.35369873047,9.0,385521,2926,2,0.48923931443531943,0.6956140655365097,0.0015606937187052465,0.002341463488994677},
        {201,"Investigate the Camp",1434,0,-11634.799804688,-54.06969833374,13.44390010834,30.0,385476,98,1,0.3564980273962809,0.1095513910308765,0.004701273441374681,0.0070519109714604206},
        {455,"The Algaz Gauntlet",1437,0,-4086.3601074219,-2610.9499511719,46.01430130005,20.0,385480,175,3,0.5371566655327289,0.7032901962868753,0.004836272016509209,0.0072562358276643995},
        {578,"The Stone of the Tides",1434,0,-12153.62109375,894.01373291016,9.53891277313,80.0,385482,196,1,0.2079247122124701,0.23150744238299498,0.012536729176999151,0.018805095923894455},
        {870,"The Forgotten Pools",1413,1,90.1003036499,-1943.4399414062,79.47270202637,9.0,385484,216,1,0.45062729526325834,0.2253320409674227,0.0008881579232678286,0.0013320999315611232},
        {1265,"The Missing Diplomat",1445,1,-3464.7099609375,-4120.9301757812,17.0986995697,9.0,385516,1667,1,0.5992248000462054,0.40896480252266065,0.0017142856943558665,0.002571428750797188},
        {1658,"Crashing the Wickerman Festival",1420,0,1733.3199462891,526.47399902344,34.24940109253,35.0,385504,3991,1,0.5547683143901289,0.6984829667938027,0.007745505050178948,0.011618257967590452},
        {1719,"The Affray",1413,1,-1679.3000488281,-4328.9599609375,2.58591008186,4.0,385495,522,2,0.6860404626477861,0.48722293968299724,0.0003947368547857016,0.0005920444140271659},
        {2989,"The Altar of Zul",1425,0,-295.63900756836,-3460.6799316406,193.88400268555,14.0,385514,1205,1,0.4897869952313247,0.6866125953830932,0.0036363636363636364,0.005454545541017853},
        {4811,"The Red Crystal",1439,1,6207.5,-152.83299255371,79.8184967041,15.0,385519,2486,1,0.4724426888247937,0.48683200466781423,0.0022900764212367723,0.0034351146318550804},
        {5156,"Verifying the Corruption",1448,1,5483.8999023438,-749.88098144531,334.62100219727,30.0,385517,2206,3,0.41592134951945076,0.4302869062136214,0.005217391636637511,0.007826087122666643},
        {6185,"The Eastern Plagues",1423,0,1868.9599609375,-3223.3898925781,123.06500244141,35.0,385520,2726,4,0.22480730178460348,0.6358279619563089,0.008135591989165861,0.012209300939169134},
        {9261,"Investigate the Scourge of Ironforge",1426,0,-5163.25,-645.92199707031,397.01501464844,6.0,385506,4098,2,0.49705692799497186,0.391725922819994,0.0012182741720670677,0.0018274112128066448},
        {9262,"Investigate the Scourge of Darnassus",1438,1,9914.169921875,1864.6700439453,1321.2600097656,6.0,385510,4104,2,0.38296168975557904,0.5648854742173113,0.0011783961096817612,0.0017679558011049724},
        {9265,"Investigate the Scourge of the Undercity",1420,0,1979.9899902344,305.25201416016,41.18650054932,6.0,385507,4100,2,0.6037247715606758,0.6166007895528495,0.0013278008657449626,0.001991701365872649},
    }
    local charts={}
    for _,r in ipairs(records)do
        local m=r[3];charts[m]=charts[m] or {};charts[m][#charts[m]+1]=r
    end
    function AT.IsObjectiveTriggerMap(map)return validID(map) and charts[map]~=nil end
    local function own(r)
        local id=r[1]
        if AT.IsQuestExcluded(id) or call(Q.IsOnQuest,id)~=true
            or call(Q.IsQuestFlaggedCompleted,id)~=false or call(Q.IsFailed,id)~=false
            or call(Q.IsQuestDisabledForSession,id)~=false or call(Q.IsComplete,id)~=false then return end
        -- ReadyForTurnIn has a documented nullable result. Only an
        -- ordinary successful nil is admitted with explicit IsComplete
        -- false and a separately proven pending typed objective.
        local ok,ready=pcall(Q.ReadyForTurnIn,id)
        if not ok or not ordinary(ready) or ready~=nil and ready~=false then return end
        local i=call(Q.GetLogIndexForQuestID,id)
        local info=validID(i) and call(Q.GetInfo,i)
        if field(info,"questID")~=id or field(info,"isHeader")~=false or field(info,"isHidden")==true or field(info,"title")~=r[2] then return end
        local list=call(Q.GetQuestObjectives,id)
        if not isType(list,"table") or #list~=r[11] then return end
        local seen,target=0,nil
        for k,o in pairs(list)do
            if not validID(k) or k>#list or not isType(o,"table") then return end
            seen=seen+1
            local ok,ob=pcall(function()return o.objectiveType end)
            if not ok then return end
            local typ,need,n,done=field(o,"type"),field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
            if not ordinary(ob) or not isType(typ,"string") or not validID(need) or not finite(n)
                or n<0 or n>need or n%1~=0 or not isType(done,"boolean") or done~=(n==need) then return end
            local event=typ=="areaTrigger" or typ=="areatrigger" or typ=="event"
            if event then
                if target or need~=1 or ob~=nil and ob~=10 then return end
                local identified=false
                for _,group in ipairs({{r[9],"objectiveID","objectiveId"},{r[10],"areaTriggerID","areaTriggerId","objectID","objectId"}})do
                    for x=2,#group do
                        local v=o[group[x]]
                        if not ordinary(v) or v~=nil and v~=group[1] then return end
                        if v~=nil then identified=true end
                    end
                end
                -- Native 71619 exposes optional objectiveType, not
                -- necessarily record IDs. Unique exact type-10 criterion
                -- within this exact held quest is enough; generic event
                -- without typed identity is never accepted.
                if not identified and ob~=10 then return end
                target=done and "done" or "pending"
            elseif ob==10 then return end
        end
        return seen==#list and target=="pending"
    end
    local function projection(r)
        local map,w,x,y,rad,cx,cy,rx,ry=r[3],r[4],r[5],r[6],r[8],r[12],r[13],r[14],r[15]
        -- Project actual DB2 center and four cardinal bounds of this
        -- sphere; every sample must agree with current native UI map
        -- assignment both directions. No radius padding at any zoom.
        for _,p in ipairs({{x,y,cx,cy},{x,y+rad,cx-rx,cy},{x,y-rad,cx+rx,cy},
            {x+rad,y,cx,cy-ry},{x-rad,y,cx,cy+ry}})do
            local back,vec=call(M.GetMapPosFromWorldPos,w,call(CreateVector2D,p[1],p[2]),map)
            local u,v=call(function()return vec:GetXY()end)
            if back~=map or not xyValid(u,v) or math.abs(u-p[3])>1e-5 or math.abs(v-p[4])>1e-5 then return end
            local a,b,c=worldPosition(map,p[3],p[4])
            if a~=w or (b-p[1])^2+(c-p[2])^2>.25^2 then return end
        end
        if not xyValid(cx-rx,cy-ry) or not xyValid(cx+rx,cy+ry) then return end
        return {map=map,x=cx,y=cy,rx=rx,ry=ry,kind="trigger",quest=r[1],
            label=r[2].." · "..(r[1]==870 and "underwater trigger area" or "trigger area")}
    end
    function AT.GetObjectiveTriggerMapMarkers(map)
        local rows=validID(map) and charts[map]
        if not rows or not Q or not M or Q~=C_QuestLog or M~=C_Map or call(IsInInstance)~=false
            or zoneID(map)~=map then return end
        local version,build=call(GetBuildInfo)
        local locale=call(GetLocale)
        if version~="1.60.1" or tostring(build)~="71619" or locale~="enUS" and locale~="enGB" then return end
        local out={}
        for _,r in ipairs(rows)do
            if own(r) then local p=projection(r);if p then out[#out+1]=p end end
        end
        if #out>0 then return out end
    end
end

-- Exact single-window pickups and separately identified source loot locations in Forever
-- 71619. Efficient Games (https://efficient.games), CC BY 4.0.
-- Player's observed loot-window or direct objective-gain position, not a present spawn, radius,
-- objective navigation pin, or walkable destination. No rates inferred.
do
    local records={
        -- Exact current 71619 objective-gain locations corroborated by matching quest loot windows.
        -- Historical credit only; no spawn, guarantee, or item-use/route destination.
        [1206]={"Jarl Needs Eyes",1,"ffffffffffffffff",0,{{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2926.7,-2802.5,0.3481,0.2552,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2881.7,-2782.2,0.3442,0.2424,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2862,-2774.2,0.3427,0.2368,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2854.4,-2766.7,0.3413,0.2346,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2853.2,-2813.6,0.3502,0.2343,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2852.3,-2778.5,0.3435,0.234,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2847.2,-2777.7,0.3434,0.2325,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2842.1,-2787.6,0.3453,0.2311,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2827.3,-2712,0.3309,0.2269,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2826.5,-2704.2,0.3294,0.2266,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2817.3,-2766.9,0.3413,0.224,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2814.7,-2780.9,0.344,0.2233,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2794.9,-2795.7,0.3468,0.2176,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2791.4,-2773.9,0.3426,0.2166,"credit","Unpopped Darkmist Eye"},{5884,381381,40,"Unpopped Darkmist Eye",1445,1,-2750,-2805,0.3486,0.2047,"credit","Unpopped Darkmist Eye"}}},
        [78830]={"Terror of the Desert Skies",1,"ffffffffffffffff",0,{{211293,445004,1,"Crimson Trophy Quill",1418,0,-7016.1,-2639.6,0.2253,0.6793,"credit","Crimson Trophy Quill"}}},
        [739]={"Murdaloc",2,"ffffffffffffffff",0,{{2945,381262,1,"Murdaloc",1418,0,-7011.9,-3412.8,0.5361,0.6768,"credit","Murdaloc"},{2893,381263,12,"Stonevault Bonesnapper",1418,0,-7062.1,-3336.5,0.5054,0.707,"credit","Stonevault Bonesnapper"},{2893,381263,12,"Stonevault Bonesnapper",1418,0,-7046.2,-3279.5,0.4825,0.6975,"credit","Stonevault Bonesnapper"},{2893,381263,12,"Stonevault Bonesnapper",1418,0,-7045.3,-3365.1,0.517,0.6969,"credit","Stonevault Bonesnapper"},{2893,381263,12,"Stonevault Bonesnapper",1418,0,-7041,-3293.3,0.4881,0.6944,"credit","Stonevault Bonesnapper"},{2893,381263,12,"Stonevault Bonesnapper",1418,0,-7035.8,-3364.8,0.5169,0.6912,"credit","Stonevault Bonesnapper"},{2893,381263,12,"Stonevault Bonesnapper",1418,0,-7027.9,-3353,0.5121,0.6864,"credit","Stonevault Bonesnapper"},{2893,381263,12,"Stonevault Bonesnapper",1418,0,-7012.3,-3344.9,0.5088,0.677,"credit","Stonevault Bonesnapper"},{2893,381263,12,"Stonevault Bonesnapper",1418,0,-7007,-3375.8,0.5212,0.6738,"credit","Stonevault Bonesnapper"},{2893,381263,12,"Stonevault Bonesnapper",1418,0,-7006.3,-3358.8,0.5144,0.6734,"credit","Stonevault Bonesnapper"}},"monster"},
        [718]={"Mirages",1,"ffffffffffffffff",0,{{4629,380494,1,"Supply Crate",1418,0,-6250.2,-3733.7,0.6651,0.2174}}},
        [732]={"Tremors of the Earth",1,"ffffffffffffffff",0,{{4640,380417,1,"Sign of the Earth",1418,0,-6776.6,-3287.6,0.4858,0.5349}}},
        [1204]={"Mudrock Soup and Bugs",1,"ffffffffffffffff",0,{{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3483.2,-4375.3,0.6477,0.4142,"source","Mudrock Tortoise"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3407.3,-4347.1,0.6423,0.3926,"source","Mudrock Tortoise"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3334.7,-4280.6,0.6296,0.3718,"source","Mudrock Tortoise"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3208.5,-4246.5,0.6231,0.3358,"source","Mudrock Tortoise"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-2781.3,-4210.8,0.6164,0.2137,"source","Mudrock Tortoise"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3346.6,-4298.6,0.6331,0.3752,"source","Mudrock Spikeshell"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3190.2,-4246.1,0.6231,0.3305,"source","Mudrock Spikeshell"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-2856.2,-4214.5,0.6171,0.2351,"source","Mudrock Spikeshell"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3788.2,-3910.4,0.5591,0.5014,"source","Mudrock Burrower"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3735.4,-3913.6,0.5597,0.4863,"source","Mudrock Burrower"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3726.8,-3876.3,0.5526,0.4839,"source","Mudrock Burrower"},{5883,381478,8,"Forked Mudrock Tongue",1445,1,-3552.4,-4038.6,0.5835,0.434,"source","Mudrock Burrower"}}},
        [2500]={"Badlands Reagent Run",3,"ffffffffffffffff",0,{{7846,381646,10,"Crag Coyote Fang",1418,0,-6700.4,-3374.2,0.5206,0.4889,"source","Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6697.4,-3347.2,0.5097,0.4871,"source","Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6664.5,-3337.7,0.506,0.4673,"source","Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6851.4,-3456.7,0.5538,0.58,"source","Feral Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6829.4,-3396.6,0.5296,0.5667,"source","Feral Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6821.8,-3487.6,0.5662,0.5622,"source","Feral Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6816.6,-3421,0.5394,0.559,"source","Feral Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6802.1,-3446,0.5495,0.5503,"source","Feral Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6771,-3435.1,0.5451,0.5315,"source","Feral Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6762.5,-3462.9,0.5563,0.5264,"source","Feral Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6720.7,-3462.7,0.5562,0.5012,"source","Feral Crag Coyote"},{7846,381646,10,"Crag Coyote Fang",1418,0,-6708,-3486.8,0.5659,0.4935,"source","Feral Crag Coyote"},{7847,381645,5,"Buzzard Gizzard",1418,0,-7027.7,-3548.5,0.5907,0.6863,"source","Buzzard"},{7847,381645,5,"Buzzard Gizzard",1418,0,-6852,-3459,0.5547,0.5803,"source","Buzzard"},{7847,381645,5,"Buzzard Gizzard",1418,0,-6836.8,-3396.2,0.5295,0.5712,"source","Buzzard"},{7847,381645,5,"Buzzard Gizzard",1418,0,-6816.6,-3421,0.5394,0.559,"source","Buzzard"},{7847,381645,5,"Buzzard Gizzard",1418,0,-6774.5,-3441.6,0.5477,0.5336,"source","Buzzard"},{7848,381647,5,"Rock Elemental Shard",1418,0,-7173.3,-3107.7,0.4135,0.7741,"source","Rock Elemental"},{7848,381647,5,"Rock Elemental Shard",1418,0,-7166.4,-3041.1,0.3867,0.77,"source","Rock Elemental"},{7848,381647,5,"Rock Elemental Shard",1418,0,-7163,-3024.6,0.3801,0.7679,"source","Rock Elemental"},{7848,381647,5,"Rock Elemental Shard",1418,0,-7159.3,-3084.6,0.4042,0.7657,"source","Rock Elemental"},{7848,381647,5,"Rock Elemental Shard",1418,0,-7158.6,-3005.9,0.3726,0.7652,"source","Rock Elemental"},{7848,381647,5,"Rock Elemental Shard",1418,0,-7151.8,-2983.8,0.3637,0.7612,"source","Rock Elemental"},{7848,381647,5,"Rock Elemental Shard",1418,0,-7135.8,-3022,0.379,0.7515,"source","Rock Elemental"},{7848,381647,5,"Rock Elemental Shard",1418,0,-7133.7,-2989,0.3658,0.7502,"source","Rock Elemental"},{7848,381647,5,"Rock Elemental Shard",1418,0,-7128.9,-2962.6,0.3552,0.7473,"source","Rock Elemental"}}},
        [92500]={"A Bit of the Sky",1,"ffffffffffffffff",0,{{272974,472539,1,"The Jewel of the Horizon",2482,1,4931.7,-2580.5,0.4773,0.593}}},
        [97617]={"Safety Checks",3,"55155555b1354c4d",1,{{278402,476219,8,"Unstudied Artifact",1418,0,-6991.4,-3365.5,0.5171,0.6644},{278402,476219,8,"Unstudied Artifact",1418,0,-7001.4,-3328.4,0.5022,0.6705},{278403,476220,1,"Explorers' League Mining Helmet",1418,0,-6460.2,-3400,0.531,0.3441},{278404,476221,1,"Pristine Mattock",1418,0,-7022,-3302.7,0.4919,0.6829},{278402,476219,8,"Unstudied Artifact",1418,0,-7026.6,-3370.6,0.5192,0.6856,"source","Stonevault Bonesnapper"},{278402,476219,8,"Unstudied Artifact",1418,0,-7014.3,-3359.3,0.5146,0.6782,"source","Stonevault Bonesnapper"},{278402,476219,8,"Unstudied Artifact",1418,0,-6986.5,-3350.2,0.511,0.6615,"source","Stonevault Bonesnapper"}}},
        [98233]={"Sword in the Slime",1,"55155555b1354c4d",1,{{280203,477094,1,"Jameson's Training Sword",1445,1,-3917.3,-3751.7,0.5289,0.5383,"source","Corrosive Swamp Ooze"},{280203,477094,1,"Jameson's Training Sword",1445,1,-3913.4,-3745,0.5276,0.5372,"source","Corrosive Swamp Ooze"}}},
        -- Exact 71619 item and associated object IDs, Efficient Games (CC BY 4.0).
        -- JIVESCORP/eg-link-output-wowf 90987a854059664e4dcffbda9fe8007c44d137fc
        -- quests.enUS + object_details.enUS. Coordinates come exclusively from
        -- NQTDB's historical pickup approaches, never a spawn or floor assertion.
        [3444]={"The Stone Circle",1,"ffffffffffffffff",0,{{10556,382202,1,"Stone Circle",1413,1,149036}},approach=true},
        [3741]={"Hilary's Necklace",1,"ffffffffffffffff",1,{{10958,380364,1,"Hilary's Necklace",1433,0,154357}},approach=true},
        [4821]={"Alien Egg",1,"ffffffffffffffff",2,{{12467,383567,1,"Alien Egg",1441,1,175565}},approach=true},
        [5064]={"Grimtotem Spying",3,"ffffffffffffffff",2,{
            {12765,382410,1,"Secret Note #1",1441,1,176344},
            {12766,382411,1,"Secret Note #2",1441,1,654507},
            {12768,382412,1,"Secret Note #3",1441,1,654508}},approach=true},
    }
    local charts={}
    for q,r in pairs(records)do
        for _,p in ipairs(r[5])do
            local m=p[5];charts[m]=charts[m] or {};charts[m][q]=r
        end
    end
    function AT.IsObservedPickupMap(map)return validID(map) and charts[map]~=nil end
    local function pending(q,r)
        if AT.IsQuestExcluded(q) or call(Q.IsOnQuest,q)~=true or call(Q.IsQuestFlaggedCompleted,q)~=false
            or call(Q.IsFailed,q)~=false or call(Q.IsQuestDisabledForSession,q)~=false
            or call(Q.IsComplete,q)~=false then return end
        local ok,ready=pcall(Q.ReadyForTurnIn,q)
        if not ok or not ordinary(ready) or ready~=nil and ready~=false then return end
        if r[4]~=0 then
            local side=call(UnitFactionGroup,"player")
            local _,_,race=call(UnitRace,"player")
            local expected=r[4]==1 and "Alliance" or r[4]==2 and "Horde"
            if not expected or side~=expected or call(AT.QuestCatalogRaceAllows,r[3],race,r[4])~=true then return end
        end
        if r.approach and r[4]==0 then
            local side=call(UnitFactionGroup,"player")
            if side~="Alliance" and side~="Horde" then return end
        end
        local index=call(Q.GetLogIndexForQuestID,q)
        if r.approach and index==nil and type(Q.GetLogIndexForQuestID)~="function" then index=call(Q.GetQuestLogIndexByID,q) end
        local info=validID(index) and call(Q.GetInfo,index)
        if field(info,"questID")~=q or field(info,"title")~=r[1] or field(info,"isHeader")~=false
            or field(info,"isHidden")==true then return end
        if r.approach then
            local visible,hidden=pcall(function()return info.isHidden end)
            if not visible or not ordinary(hidden) or hidden~=nil and hidden~=false then return end
        end
        local list=call(Q.GetQuestObjectives,q)
        if not isType(list,"table") or #list~=r[2] then return end
        local known={}
        for _,p in ipairs(r[5])do known[p[1]]=p end
        local result,seen,count={},{},0
        local kind=r[6] or "item"
        local nativeType=kind=="monster" and 0 or 1
        for k,o in pairs(list)do
            if not validID(k) or k>#list or not isType(o,"table") or field(o,"type")~=kind then return end
            count=count+1
            local ok,typ=pcall(function()return o.objectiveType end)
            local n,need,done=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
            if not ok or not ordinary(typ) or typ~=nil and typ~=nativeType or not validID(need)
                or not finite(n) or n<0 or n>need or n%1~=0 or not isType(done,"boolean") or done~=(n==need) then return end
            local matched
            for item,p in pairs(known)do
                if p[3]==need then
                    local verified,conflict=false,false
                    local entity=kind=="monster" and {item,"npcID","creatureID","monsterID","objectID","objectId"}
                        or {item,"itemID","itemId","objectID","objectId"}
                    for _,group in ipairs({{p[2],"objectiveID","objectiveId"},entity})do
                        for j=2,#group do
                            local good,v=pcall(function()return o[group[j]]end)
                            if not good or not ordinary(v) then return end
                            if v~=nil then
                                if v~=group[1] then conflict=true else verified=true end
                            end
                        end
                    end
                    if not verified and not conflict then
                        local label=exactObservedCreditLabel(o)
                        verified=isType(label,"string") and (label:lower()==p[4]:lower()
                            or kind=="monster" and label:lower()==p[4]:lower().." slain"
                            or kind=="item" and item==278402 and label:lower()=="unstudied artifacts")
                    end
                    if verified and not conflict then if matched then return end;matched=item end
                end
            end
            if not matched or seen[matched] then return end
            if r.approach then
                local label=exactObservedCreditLabel(o)
                if label then
                    for item,p in pairs(known)do
                        if item~=matched and label:lower()==p[4]:lower() then return end
                    end
                end
            end
            seen[matched]=true
            if not done then result[matched]=true end
        end
        if count==#list then return result end
    end
    local function marker(p,q,first)
        local m,w,x,y,u,v=p[5],p[6],p[7],p[8],p[9],p[10]
        local chart,point=call(M.GetMapPosFromWorldPos,w,call(CreateVector2D,x,y),m)
        local a,b=call(function()return point:GetXY()end)
        -- Source coordinates are rounded to four map decimals and tenths
        -- of yards. Require native exact chart + reciprocal current world
        -- projection before displaying that original observed position.
        if chart~=m or not xyValid(a,b) or math.abs(a-u)>.0001 or math.abs(b-v)>.0001 then return end
        local world,wx,wy=worldPosition(m,a,b)
        if world~=w or (wx-x)^2+(wy-y)^2>.25^2 then return end
        local source,credit=p[11]=="source",p[11]=="credit"
        return {map=m,x=a,y=b,quest=q,kind=credit and "objective-credit" or source and "loot-source" or "loot-observed",
            label=first and (credit and "Observed objective progress · "..p[4] or source and "Observed source location · "..p[12] or "Observed pickup · "..p[4]) or ""}
    end
    local function approaches(out,q,p)
        local db=AT.NQTDB
        local objects=db and db.NamedObjectPickups and db.NamedObjectPickups[q]
        local names=objects and objects[p[1]]
        local samples=db and db.ObjectPickupApproaches and db.ObjectPickupApproaches[q]
        if not (samples and names and #names==1 and names[1] and names[1][1]==p[7]) then return end
        local match
        for _,r in pairs(samples) do
            if r[1]=="item" and r[2]==p[1] then
                if match or r[3]~=p[3] or r[6] and r[6]~=p[2] then return end
                match=r[4]
            end
        end
        if not match then return end
        local info=call(M.GetMapInfo,p[5])
        if field(info,"mapID")~=p[5] or field(info,"parentMapID")~=(p[6]==1 and 1414 or 1415) then return end
        local first=#out+1
        for _,point in ipairs(match) do
            local m,x,y=point[1],point[2],point[3]
            if m==p[5] and xyValid(x,y) then
                local world,a,b=worldPosition(m,x,y)
                if world==p[6] then
                    local id,v=call(M.GetMapPosFromWorldPos,world,call(CreateVector2D,a,b),m)
                    local u,w=call(function()return v:GetXY()end)
                    if id==m and xyValid(u,w) and math.abs(x-u)<.00001 and math.abs(y-w)<.00001 then
                        -- Collapse observations within eight yards of an existing
                        -- sample for this item only. Never invent a centroid.
                        local duplicate=false
                        for j=first,#out do
                            local old=out[j]
                            if (a-old.wx)^2+(b-old.wy)^2<=64 then duplicate=true;break end
                        end
                        if not duplicate then
                            out[#out+1]={map=m,x=x,y=y,world=world,wx=a,wy=b,quest=q,item=p[1],
                                kind="pickup-approach",label="~ "..p[4]}
                        end
                    end
                end
            end
        end
    end
    function AT.GetObservedPickupMapMarkers(map,approachOnly)
        local rows=validID(map) and charts[map]
        if not rows or not Q or not M or Q~=C_QuestLog or M~=C_Map or call(IsInInstance)~=false or zoneID(map)~=map then return end
        local version,build=call(GetBuildInfo)
        local locale=call(GetLocale)
        if version~="1.60.1" or tostring(build)~="71619" or locale~="enUS" and locale~="enGB" then return end
        local out,ids={},{}
        for q in pairs(rows)do ids[#ids+1]=q end;table.sort(ids)
        for _,q in ipairs(ids)do
            local r=rows[q];local need=(not approachOnly or r.approach) and pending(q,r);local labeled={}
            if need then
                for _,p in ipairs(r[5])do
                    if r.approach and p[5]==map and need[p[1]] then
                        approaches(out,q,p)
                    elseif p[5]==map and need[p[1]] then
                        local key=p[11]=="source" and tostring(p[1])..":"..p[12] or p[1]
                        local m=marker(p,q,not labeled[key])
                        if m then out[#out+1]=m;labeled[key]=true end
                    end
                end
            end
        end
        if #out>0 then return out end
    end
    local function collectApproaches(world)
        local out,seen={},{}
        for _,record in pairs(records)do
            if record.approach and (world==nil or record[5][1][6]==world) then
                local m=record[5][1][5]
                if not seen[m] then
                    seen[m]=true
                    for _,p in ipairs(AT.GetObservedPickupMapMarkers(m,true) or {})do out[#out+1]=p end
                end
            end
        end
        return out
    end
    function AT.GetStitchedPickupApproaches()
        return collectApproaches(nil)
    end
    -- Only a native continent with a verified direct zone child can
    -- display its pickup observations. Keep the zone records immutable.
    function AT.GetContinentPickupApproaches(chart)
        local world=chart==1414 and 1 or chart==1415 and 0
        if not world or not M or M~=C_Map then return end
        local info=call(M.GetMapInfo,chart)
        if field(info,"mapID")~=chart or field(info,"mapType")~=2 then return end
        local out={}
        for _,p in ipairs(collectApproaches(world)) do
            if p.world==world and finite(p.wx) and finite(p.wy) then
                local point=call(CreateVector2D,p.wx,p.wy)
                if point then
                    local id,v=call(M.GetMapPosFromWorldPos,world,point,chart)
                    local x,y=call(function()return v:GetXY()end)
                    if id==chart and xyValid(x,y) and x>0 and x<1 and y>0 and y<1 then
                        local w,a,b=worldPosition(chart,x,y)
                        if w==world and finite(a) and finite(b) and (a-p.wx)^2+(b-p.wy)^2<=.25^2 then
                            out[#out+1]={map=chart,x=x,y=y,quest=p.quest,item=p.item,kind=p.kind,label=p.label}
                        end
                    end
                end
            end
        end
        return out
    end
end

function AT.GetClassRiteMapMarkers(map)
    local out={}
    local loot=call(AT.GetObservedPickupMapMarkers,map)
    for _,p in ipairs(loot or {})do out[#out+1]=p end
    local volume=call(AT.GetObjectiveTriggerMapMarkers,map)
    for _,p in ipairs(volume or {})do out[#out+1]=p end
    local rites=call(AT.GetCurrentClassRiteMapMarkers,map)
    for _,p in ipairs(rites or {})do out[#out+1]=p end
    for _,id in ipairs({28,29,30,272})do
        local rows
        if id==28 or id==29 then rows=AT.GetTrialLakeMapMarkers(id,map)
        else rows=AT.GetSeaLionMapMarkers(id,map) end
        for _,p in ipairs(rows or {})do p.quest=id;out[#out+1]=p end
    end
    if #out>0 then return out end
end

function AT.GetObservedQuestObjectiveSpots(id,map,allowOffZone,includeMatchedObjectives,strictIdentity,liveSnapshot,routeProgress,dunemaulProof,pointWitness)
    if (id==28 or id==29) and not strictIdentity and not includeMatchedObjectives then
        local areas=AT.GetTrialLakeRouteAreas(id,map)
        if areas then return areas end
    end
    if (id==30 or id==272) and not strictIdentity and not includeMatchedObjectives then
        local areas=AT.GetSeaLionRouteAreas(id,map)
        if areas then return areas end
    end
    local db=AT.NQTDB
    local refs=db and db.ObjectiveSpots and db.ObjectiveSpots[id]
    local objects=db and db.ObjectPickupApproaches and db.ObjectPickupApproaches[id]
    local uses=db and db.TargetedItemApproaches and db.TargetedItemApproaches[id]
    local sameCount=db and db.ExactDuplicateApproaches and db.ExactDuplicateApproaches[id]
    local routeFaction=db and db.ExactObjectiveRouteFaction and db.ExactObjectiveRouteFaction[id]
    if routeFaction and call(UnitFactionGroup,"player")~=routeFaction then sameCount=nil end
    if not (refs or objects or uses or sameCount) or call(Q.IsOnQuest,id)~=true or completed(id) then return end
    local inside,kind=call(IsInInstance)
    if inside==true and kind~="none" or zoneID(map)~=map then return end
    local live=liveSnapshot or call(Q.GetQuestObjectives,id)
    if not isType(live,"table") then return end
    if pointWitness and pointWitness.rows and pointWitness.quest==id then
        runtime.proveStockStaticItemPoint(db,live,pointWitness)
    end
    if dunemaulProof and #live~=3 then dunemaulProof.invalid=true end

    local rows,counts,buckets,withRecordID,withLabel={}, {}, {}, {}, {}
    local function signature(typ,required)
        return observedObjectiveIDs[typ] and validID(required) and typ..":"..required or nil
    end
    local function remember(observations,fallback,requiresItem,requireIdentity)
        for index,r in pairs(observations or {}) do
            local key=signature(r[1],r[3])
            local available=not (requireIdentity and r.routeFaction~=nil)
                or r.routeFaction==call(UnitFactionGroup,"player")
            if requiresItem then
                local itemCount=C_Item and C_Item.GetItemCount or GetItemCount
                local count=validID(r[5]) and call(itemCount,r[5],false,false)
                -- A location-restricted combination is not a target until both parts are in the bags.
                local other=r[8]
                local second=other==nil or validID(other) and other~=r[5] and validID(call(itemCount,other,false,false))
                available=validID(count) and second and not (objects and objects[index]) and
                    (r[10]==nil or r[10]==call(UnitFactionGroup,"player"))
                    and (not r.hideIfQuestFailed or call(Q.IsFailed,id)~=true)
            end
            if key and available and (not fallback or not (refs and refs[index])) and
                (not requireIdentity or not (objects and objects[index] or uses and uses[index])) then
                local creditLabel=r[1]=="object" and r[7] or requireIdentity and r[1]=="monster" and r.explorationLabel
                rows[#rows+1]={index=index,record=r,key=key,creditLabel=creditLabel,
                    requireIdentity=requireIdentity or (requiresItem and (r[8]~=nil or r[9]==true))}
                counts[key]=(counts[key] or 0)+1
                if validID(r[6]) then withRecordID[key]=true end
                if creditLabel then withLabel[key]=true end
            end
        end
    end
    remember(refs,false)
    remember(objects,true)
    remember(uses,true,true)
    remember(sameCount,true,false,true)
    table.sort(rows,function(a,b)return a.index<b.index end)
    for liveIndex,o in ipairs(live) do
        if dunemaulProof then runtime.dunemaulCredit(dunemaulProof,o) end
        local typ=field(o,"type")
        if typ=="gameObject" then typ="object" end
        local key=signature(typ,field(o,"numRequired"))
        if key and counts[key] then
            local typed,blocked=liveObjectiveID(id,o,typ)
            local b=buckets[key]
            if not b then b={};buckets[key]=b end
            local record,invalid
            if withRecordID[key] then
                for _,k in ipairs({"objectiveID","objectiveId"}) do
                    local ok,v=pcall(function()return o[k] end)
                    if not ok or not ordinary(v) or v~=nil and (not validID(v) or record and record~=v) then invalid=true;break end
                    if v~=nil then record=v end
                end
            end
            local fulfilled=routeProgress==true and (typ=="item" or typ=="monster") and field(o,"numFulfilled")
            local pointPending=pointWitness and typ=="object" and field(o,"numFulfilled")
            b[#b+1]={index=liveIndex,typed=typed,record=record,invalidRecord=invalid,blocked=blocked,unfinished=field(o,"finished")==false,
                routeCountFull=finite(fulfilled) and fulfilled==field(o,"numRequired"),
                exactObjectPending=finite(pointPending) and pointPending==0,
                label=withLabel[key] and not typed and not record and not invalid and not blocked and exactObservedCreditLabel(o) or nil}
        end
    end
    local points,offZone,byObjective={},{},includeMatchedObjectives and {} or nil
    for _,entry in ipairs(rows) do
        local r,key=entry.record,entry.key
        local b=buckets[key]
        if b then
            local exact,matches
            for _,o in ipairs(b) do
                local useRecord=validID(r[6])
                if not o.blocked and not (useRecord and (o.invalidRecord or o.record and o.record~=r[6])) and
                    (o.typed==r[2] or useRecord and o.record==r[6] and not o.typed or entry.creditLabel and o.label==entry.creditLabel and not o.typed and not o.record) then
                    exact=o
                    matches=(matches or 0)+1
                end
            end
            local only=b[1]
            local marked=matches==1 and exact or nil
            if not marked and not strictIdentity and not entry.requireIdentity and not matches and #b==1 and counts[key]==1
                and not only.blocked and not only.typed and (not validID(r[6]) or not only.invalidRecord and not only.record) then marked=only end
            -- A full native counter can arrive before the finished bit.
            -- For walking only, withhold this matched historical backup;
            -- do not change completion, stock marker authority or slot evidence.
            local walkExcluded=marked and marked.routeCountFull and matches==1
                and (marked.typed==r[2] or validID(r[6]) and marked.record==r[6] and not marked.typed)
            if marked and (marked.unfinished and not walkExcluded or byObjective) then
                for _,p in ipairs(r[4]) do
                    if xyValid(p[2],p[3]) then
                        local accepted=p[1]==map or allowOffZone and matches==1
                        if marked.unfinished and not walkExcluded then
                            if p[1]==map then
                                points[#points+1]=p
                                if pointWitness and marked.exactObjectPending and matches==1 and entry.requireIdentity and r[1]=="object"
                                    and r[3]==1 and #r[4]==1 and validID(r[6]) and marked.typed==r[2]
                                    and marked.record==r[6] and p[2]==pointWitness.x and p[3]==pointWitness.y then
                                    pointWitness.matched=(pointWitness.matched or 0)+1
                                end
                            -- Counts alone are never enough to route across a zone boundary.
                            elseif accepted then offZone[#offZone+1]=p end
                        end
                        if byObjective and accepted then
                            local list=byObjective[marked.index] or {}
                            byObjective[marked.index]=list
                            list[#list+1]=p
                        end
                    end
                end
            end
        end
    end
    return points,offZone,byObjective
end

-- For a moving finisher, a session-local sighting is stronger than a fixed historical pin.
-- Limit sight to exposed units, including friendly nameplates visible to the client.
-- Do not retain measured coordinates when the unit disappears or target a patrol guess.
local lastMeasuredFinisher,finisherPlateTokens
local function collectFinisherPlates(wanted)
    local byActor={}
    local plates=call(C_NamePlate.GetNamePlates)
    if isType(plates,"table") then for i=1,40 do
        local plate=field(plates,i)
        if not plate then break end
        local u=field(plate,"namePlateUnitToken")
        if isType(u,"string") and u:match("^nameplate%d+$") then
            local g=call(UnitGUID,u)
            local npc=isType(g,"string") and tonumber(g:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
            if npc and (not wanted or wanted==npc) then
                local units=byActor[npc]
                if not units then units={};byActor[npc]=units end
                units[#units+1]=u
            end
        end
    end end
    return byActor
end
liveMovingHandIn=function(id,map,ctx,rankOnly)
    local rs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
    if not rs or #rs<2 or #rs>16 or not M or not M.GetMapPosFromWorldPos or not UnitPosition or
        not completed(id) or call(Q.IsOnQuest,id)~=true or call(IsInInstance)~=false or zoneID(map)~=map then return end
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or nil
    if not side then return end
    local npc,samples=nil,0
    for _,r in ipairs(rs) do
        if r[6]==0 or r[6]==side then
            if r[1]~=map or r[4]~=1 or not validID(r[5]) or not xyValid(r[2],r[3]) or npc and npc~=r[5] then return end
            npc=r[5];samples=samples+1
        end
    end
    if not npc or samples<2 then return end
    local function exposedPosition(u)
        local ok,x,y,z,w=pcall(UnitPosition,u)
        if ok and finite(x) and finite(y) and finite(z) and finite(w) then return x,y,z,w end
    end
    local match,selected,ambiguous
    local function consider(u, prefer)
        if call(UnitExists,u)==true and call(UnitIsVisible,u)==true and call(UnitIsDeadOrGhost,u)==false and
            call(UnitPlayerControlled,u)==false and call(UnitIsFriend,"player",u)==true then
            local g=call(UnitGUID,u)
            if isType(g,"string") and tonumber(g:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))==npc then
                if match and match~=g then ambiguous=true
                else
                    match=g
                    if (prefer or not selected) and exposedPosition(u) then selected=u end
                end
            end
        end
    end
    consider("npc",true);consider("target",true);consider("mouseover",true)
    local now=call(GetTime)
    if finite(now) and C_NamePlate and type(C_NamePlate.GetNamePlates)=="function" and not ambiguous then
        local plateList=finisherPlateTokens
        if rankOnly then
            -- One token census per existing nearby scan, no queries of
            -- unrelated actors' positions and no new event or poll.
            if not ctx.liveFinisherTokens then ctx.liveFinisherTokens=collectFinisherPlates() end
            plateList={quest=id,map=map,actor=npc,at=now,units=ctx.liveFinisherTokens[npc] or {}}
            finisherPlateTokens=plateList
        elseif not plateList or plateList.quest~=id or plateList.map~=map or plateList.actor~=npc
            or now<plateList.at or now-plateList.at>=.5 then
            plateList={quest=id,map=map,actor=npc,at=now,units=collectFinisherPlates(npc)[npc] or {}}
            finisherPlateTokens=plateList
        end
        -- Cache only token names; every use rechecks the current GUID and visibility.
        for _,u in ipairs(plateList.units) do consider(u) end
    end
    if ambiguous then return end
    if not selected then return end
    local cx,cy,cz,cw=exposedPosition("player");local tx,ty,tz,tw=exposedPosition(selected)
    local w,px,py=getPlayerWorld(ctx)
    if not cx or not tx or w==nil or w~=cw or w~=tw or math.abs(tz-cz)>15 or (tx-cx)^2+(ty-cy)^2>120^2 then return end
    -- Some clients expose differently oriented world coordinates. Don't guess their convention.
    if (cx-px)^2+(cy-py)^2>2^2 then return end
    local near=false
    for _,r in ipairs(rs) do
        if r[6]==0 or r[6]==side then
            local rw,rx,ry=worldPosition(map,r[2],r[3])
            if rw==w and (rx-tx)^2+(ry-ty)^2<=90^2 then near=true;break end
        end
    end
    if not near then
        local refs=AT.NQTDB and AT.NQTDB.LiveFinisherSightChecks
        local extra=refs and refs[id]
        if extra and extra[1]==map and extra[2]==npc and (extra[3]==0 or extra[3]==side) then
            for _,v in ipairs(extra[4]) do
                local ew,ex,ey=worldPosition(map,v[1],v[2])
                if ew==w and (ex-tx)^2+(ey-ty)^2<=90^2 then near=true;break end
            end
        end
    end
    if not near then return end
    local targetMap,pos=call(M.GetMapPosFromWorldPos,w,call(CreateVector2D,tx,ty),map)
    if targetMap~=map or not pos then return end
    local x,y=call(pos.GetXY,pos)
    if not xyValid(x,y) then return end
    local rw,rx,ry=worldPosition(map,x,y)
    if rw==w and (rx-tx)^2+(ry-ty)^2<=1 and call(UnitGUID,selected)==match then
        if rankOnly then
            -- Comparison uses the current sighting, not drawing smoothing.
            if call(UnitExists,selected)==true and call(UnitIsVisible,selected)==true
                and call(UnitIsDeadOrGhost,selected)==false and call(UnitIsFriend,"player",selected)==true
                and call(UnitPlayerControlled,selected)==false and call(UnitFactionGroup,"player")==faction then return map,x,y end
            return
        end
        local now=call(GetTime);local old=lastMeasuredFinisher
        if finite(now) and old and old.q==id and old.m==map and old.g==match and now>=old.at and now-old.at<=3 and
            (tx-old.tx)^2+(ty-old.ty)^2<=3^2 then return map,old.x,old.y end
        if finite(now) then lastMeasuredFinisher={q=id,m=map,g=match,at=now,x=x,y=y,tx=tx,ty=ty} end
        return map,x,y
    end
end

-- No map POI or static approach: a directly visible hostile may supply its own live
-- location, but only for an unfinished, exact numbered monster in the current quest.
-- Cache candidate unit tokens briefly, never positions or hidden identifiers.
local plateSightCache,lastMeasuredMonster
local function liveQuestMonster(id,map,ctx)
    if not M or not M.GetMapPosFromWorldPos or not UnitPosition or not Q or
        call(IsInInstance)~=false or zoneID(map)~=map or call(Q.IsOnQuest,id)~=true or completed(id) then return end
    local template=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[id]
    local live=call(Q.GetQuestObjectives,id)
    if not template or type(template[10])~="table" or not isType(live,"table") then return end
    local wanted={}
    for _,o in ipairs(live) do
        local kind=field(o,"type")
        if (kind=="monster" or kind=="item") and field(o,"finished")==false then
            local entity,invalid=liveObjectiveID(id,o,kind)
            local required=field(o,"numRequired")
            if entity and not invalid and validID(required) then
                local matches=0
                for _,r in ipairs(template[10]) do
                    if r[1]==(kind=="item" and 2 or 1) and r[2]==entity and r[3]==required then matches=matches+1 end
                end
                if matches==1 then
                    if kind=="monster" then wanted[entity]=true
                    else
                        -- Only Forever-observed corpse drops for this exact held quest+item.
                        -- Never infer a monster from the name of a vendor, object or quest item.
                        local sources=AT.ObservedQuestCorpseSources and AT.ObservedQuestCorpseSources[id]
                        local npcs=sources and sources[entity]
                        if type(npcs)=="table" and #npcs<=16 then
                            for _,npc in ipairs(npcs) do if validID(npc) then wanted[npc]=true end end
                        end
                    end
                end
            end
        end
    end
    if not next(wanted) then return end
    local function entityFor(u)
        local guid=call(UnitGUID,u)
        if isType(guid,"string") then return tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")),guid end
    end
    local function pos(u)
        local ok,x,y,z,w=pcall(UnitPosition,u)
        if ok and finite(x) and finite(y) and finite(z) and finite(w) then return x,y,z,w end
    end
    local x,y,z,w=pos("player");local world,px,py=getPlayerWorld(ctx)
    if not x or w~=world or not finite(px) or not finite(py) or (x-px)^2+(y-py)^2>4 then return end
    local best,distance,guid,unit,measuredX,measuredY
    local function consider(u)
        local n,g=entityFor(u)
        if not n or not wanted[n] or call(UnitExists,u)~=true or call(UnitIsVisible,u)~=true or
            call(UnitIsDeadOrGhost,u)~=false or call(UnitPlayerControlled,u)~=false or
            call(UnitCanAttack,"player",u)~=true or call(UnitIsTapDenied,u)~=false then return end
        local tx,ty,tz,tw=pos(u);if not tx or tw~=world or math.abs(z-tz)>12 then return end
        local ds=(tx-x)^2+(ty-y)^2;if ds>120^2 or distance and (ds>distance or ds==distance and g>=guid) then return end
        local targetMap,p=call(M.GetMapPosFromWorldPos,world,call(CreateVector2D,tx,ty),map)
        if targetMap~=map or not p then return end
        local ux,uy=call(p.GetXY,p);if not xyValid(ux,uy) then return end
        local rw,rx,ry=worldPosition(map,ux,uy)
        if rw==world and (rx-tx)^2+(ry-ty)^2<=1 and call(UnitGUID,u)==g then
            best,distance,guid,unit,measuredX,measuredY={map,ux,uy},ds,g,u,tx,ty
        end
    end
    consider("target");consider("mouseover")
    local now=call(GetTime)
    if finite(now) and C_NamePlate and type(C_NamePlate.GetNamePlates)=="function" then
        local old=plateSightCache
        if not old or old.quest~=id or old.map~=map or now<old.at or now-old.at>=.5 then
            old={quest=id,map=map,at=now,units={}};plateSightCache=old
            local plates=call(C_NamePlate.GetNamePlates)
            if isType(plates,"table") then for i=1,40 do
                local plate=field(plates,i);if not plate then break end
                local u=field(plate,"namePlateUnitToken")
                if isType(u,"string") and u:match("^nameplate%d+$") then
                    local n=entityFor(u);if n and wanted[n] then old.units[#old.units+1]=u end
                end
            end end
        end
        for _,u in ipairs(old.units) do consider(u) end
    end
    if best and call(UnitGUID,unit)==guid then
        -- Smooth sub-cell motion only after verifying the same unit again right now.
        local old=lastMeasuredMonster
        if finite(now) and old and old.id==id and old.map==map and old.guid==guid and now>=old.at and now-old.at<=2 and
            (old.wx-measuredX)^2+(old.wy-measuredY)^2<=2^2 then return map,old.x,old.y end
        if finite(now) then lastMeasuredMonster={id=id,map=map,guid=guid,at=now,x=best[2],y=best[3],wx=measuredX,wy=measuredY} end
        return best[1],best[2],best[3]
    end
end

-- These six exact objective-marker witnesses already exist in the bundled
-- Forever observations. They admit nothing new and are never proximity-
-- matched to entire quest regions, routes, objectives, or their credits.
local exactAutoCompletedMarkers={
    [423]={1421,"Horde",{{.4153,.2989,"item",3156,6}},{[3156]=380183,[3157]=380184}},
    [451]={1421,"Horde",{{.7809,.2988,"item",3258,1}},{[3256]=380355,[3257]=380356,[3258]=380357}},
    [835]={1411,"Horde",{{.5393,.2489,"monster",3117,12}},{[3117]=380644,[3118]=380645}},
    [1691]={1446,"Horde",{{.6012,.3751,"monster",5623,6},{.6372,.39,"monster",5617,10}},{[5615]=381764,[5623]=381765,[5617]=381766}},
    [99130]={1429,"Alliance",{{.3209,.8563,"item",286214,18}},{[286214]=479453,[286215]=479454}},
}
-- Stock QuestObjectiveInfo need not supply typed IDs (only kind, progress
-- and text are guaranteed). The exact English caption may corroborate one
-- documented quest record; generic words, partial names, slot order or
-- counts alone cannot establish identity.
local function exactCompletedPhaseRows(id,profile,live)
    local quest=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[id]
    local rows=quest and quest[10]
    if not rows or #rows~=#live then return end
    local typed,seen={},{}
    for i,o in ipairs(live) do
        local kind,count,num,done=field(o,"type"),field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
        if (kind~="item" and kind~="monster") or not validID(count) or not finite(num) or num<0 or num%1~=0
            or not isType(done,"boolean") or done~=(num>=count) then return end
        local readable,raw=pcall(function()return o.text end)
        if not readable or not ordinary(raw) or raw~=nil and not isType(raw,"string") then return end
        if isType(raw,"string") and raw~="" then
            local a,b=raw:match("^%s*(%d+)%s*/%s*(%d+)%s+")
            local c,d=raw:match("(%d+)%s*/%s*(%d+)%s*$")
            if a and (tonumber(a)~=num or tonumber(b)~=count)
                or c and (tonumber(c)~=num or tonumber(d)~=count) then return end
        end
        local caption=exactObservedCreditLabel(o)
        local entity
        -- A corrupt or opaque optional ID must not silently fall back to a name.
        for _,key in ipairs(observedObjectiveIDs[kind]) do
            local ok,v=pcall(function()return o[key] end)
            if not ok or not ordinary(v) or v~=nil and (not validID(v) or entity and entity~=v) then return end
            entity=v or entity
        end
        local matched,record
        for _,r in ipairs(rows) do
            local id,typeID=r[2],r[1]
            if profile[4][id] and count==r[3] and ((kind=="item" and typeID==2) or (kind=="monster" and typeID==1)) then
                local names=AT.ForeverQuestItemNames
                local catalog=AT.QuestMobData and AT.QuestMobData.creatures
                local name
                if kind=="item" then name=names and names[id]
                else name=catalog and catalog[id] and catalog[id][1] end
                local named=caption and isType(name,"string")
                    and (caption:lower()==name:lower() or kind=="monster" and caption:lower()==name:lower().." slain")
                if (entity==id or not entity and named) and (not caption or named) then
                    if matched then return end
                    matched,record=id,profile[4][id]
                end
            end
        end
        if not matched or seen[kind..":"..matched] then return end
        for _,key in ipairs({"objectiveID","objectiveId","objectiveType"}) do
            local ok,v=pcall(function()return o[key] end)
            local expected=key=="objectiveType" and (kind=="item" and 1 or 0) or record
            if not ok or not ordinary(v) or (v~=nil and v~=expected) then return end
        end
        local obj={type=kind,numRequired=count,numFulfilled=num,finished=done,objectiveID=record}
        if kind=="item" then obj.itemID=matched else obj.npcID=matched end
        typed[i]=obj
        seen[kind..":"..matched]=true
    end
    return typed
end
local function confirmedAutoCompletedMarker(id,map,x,y)
    local profile=exactAutoCompletedMarkers[id]
    if not profile or map~=profile[1] or not xyValid(x,y) then return false end
    local marker
    for _,r in ipairs(profile[3]) do
        if math.abs(x-r[1])<=.000001 and math.abs(y-r[2])<=.000001 then marker=r;break end
    end
    if not marker then return false end
    local current,source=call(AT.GetWalkingNavigationID)
    -- Do not carry Nearby's proof into another provider or a user pin.
    -- These directly selected markers have independently verified typed credit and ground.
    local selected=(id==835 or id==451 or id==99130) and source=="selected"
        and AT.db and AT.db.enabled==true
        and AT.db.autoFocus==false and AT.db.showQuestRoute~=false and ownedSuper~=id
        and rawequal(Q,C_QuestLog) and rawequal(M,C_Map) and S and rawequal(S,C_SuperTrack)
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil
    if current~=id or (source~="nearby" and not selected) or call(M.GetBestMapForUnit,"player")~=map
        or zoneID(map)~=map or call(IsIndoors)~=false or call(IsInInstance)~=false
        or call(UnitFactionGroup,"player")~=profile[2] or call(Q.IsOnQuest,id)~=true
        or call(Q.ReadyForTurnIn,id)~=false or completed(id)
        or call(AT.GetWalkingTravelSuspension)~=nil or not AT.IsRecoveredWaypointOriginGround then return false end
    local locale=call(GetLocale)
    if locale~="enUS" and locale~="enGB" then return false end
    local _,build=call(GetBuildInfo)
    if not (isType(build,"string") or finite(build)) then return false end
    build=tonumber(build)
    if build~=71139 and build~=71309 and build~=71346 then return false end
    local live,typed
    if selected then
        -- Do not project terrain or re-read the native marker while its
        -- known objective is still in progress or cannot be identified.
        live=call(Q.GetQuestObjectives,id)
        if not isType(live,"table") or #live<2 or #live>3 then return false end
        typed=exactCompletedPhaseRows(id,profile,live)
        if not typed then return false end
        local credit,pending=false,false
        for _,o in ipairs(typed) do
            if not o.finished then pending=true
            elseif o.type==marker[3] and (o.itemID or o.npcID)==marker[4]
                and o.numRequired==marker[5] then credit=true end
        end
        if not credit or not pending then return false end
    end
    local player=call(M.GetPlayerMapPosition,map,"player")
    local u,v
    if player and ordinary(player) then u,v=call(player.GetXY,player) end
    if not xyValid(u,v) then return false end
    local w,X,Y=worldPosition(map,u,v)
    local ok,PX,PY,Z,W=pcall(UnitPosition,"player")
    if not ok or w==nil or not (finite(PX) and finite(PY) and finite(Z) and finite(W)) or W~=w
        or (X-PX)^2+(Y-PY)^2>.5^2
        or call(AT.IsRecoveredWaypointOriginGround,{map=map,x=u,y=v},w,PX,PY,Z)~=true then return false end
    local here,wx,wy=worldPosition(map,x,y)
    if here~=w then return false end
    if not selected then
        live=call(Q.GetQuestObjectives,id)
        if not isType(live,"table") or #live<2 or #live>3 then return false end
        typed=exactCompletedPhaseRows(id,profile,live)
        if not typed then return false end
    end
    local _,_,bySlot=AT.GetObservedQuestObjectiveSpots(id,map,false,true,true,typed)
    if not bySlot then return false end
    local marked,pending=false,0
    for i,o in ipairs(typed) do
        local kind,count,done=o.type,o.numRequired,o.finished
        local entity=o.itemID or o.npcID
        local points=bySlot[i]
        if not points or #points==0 then return false end
        if not done then pending=pending+1 end
        for _,p in ipairs(points) do
            local part,px,py=worldPosition(p[1],p[2],p[3])
            if part~=here then return false end
            local d=(px-wx)^2+(py-wy)^2
            if d<=.25^2 then
                if not done or kind~=marker[3] or entity~=marker[4] or count~=marker[5] then return false end
                marked=true
            -- Do not retire a coordinate that is still relevant to a
            -- nearby shared/ambiguous pending objective.
            elseif not done and d<=8^2 then return false end
        end
    end
    if marked and pending>0 then
        if selected then
            local a,b=call(Q.GetNextWaypointForMap,id,map)
            local target,u,v=call(Q.GetNextWaypoint,id)
            if target~=map or not xyValid(a,b) or not xyValid(u,v) or a~=u or b~=v
                or math.abs(a-x)>1e-9 or math.abs(b-y)>1e-9
                or call(S.IsSuperTrackingQuest)~=true or getSuper()~=id then return false end
        end
        return true,typed
    end
    return false
end

-- The same check protects route targets, direct bearings and the displayed destination.
function AT.IsCompletedNativeQuestObjectivePoint(quest,map,x,y)
    local retired,proof=confirmedAutoCompletedMarker(quest,map,x,y)
    if retired then return true,proof end
    local db=AT.NQTDB
    local pin=db and db.ExactCompletedNativeObjectivePins and db.ExactCompletedNativeObjectivePins[quest]
    if not pin or map~=pin[1] or not xyValid(x,y)
        or math.abs(x-pin[2])>.001 or math.abs(y-pin[3])>.001
        or call(Q.IsOnQuest,quest)~=true
        or call(Q.ReadyForTurnIn,quest)==true then return false end
    local side=call(UnitFactionGroup,"player")
    if not ordinary(side) or side~=pin[8] then return false end
    local live=call(Q.GetQuestObjectives,quest)
    if not isType(live,"table") or #live~=2 then return false end
    local finished,pending=0,0
    for _,o in ipairs(live) do
        if field(o,"type")=="item" and validID(field(o,"itemID")) then
            local entity,bad=liveObjectiveID(quest,o,"item")
            local count,done=field(o,"numRequired"),field(o,"finished")
            if not bad and entity==pin[4] and count==pin[5] and done==true then finished=finished+1 end
            if not bad and entity==pin[6] and count==pin[7] and done==false then pending=pending+1 end
        end
    end
    if finished~=1 or pending~=1 then return false end
    local world,X,Y=worldPosition(map,x,y)
    local w,P,Q=worldPosition(pin[1],pin[2],pin[3])
    return world~=nil and w==world and (X-P)^2+(Y-Q)^2<=.25^2
end
-- The explicitly-tracked route and Guide use the same spatial gate.
-- These are candidate points, not a promise of a solved walking route.
local function nearbyObservedObjectiveSpots(ctx,offZone,seen)
    if not offZone or #offZone==0 then return end
    local world,px,py=getPlayerWorld(ctx)
    if world==nil then return end
    local nearby,eligible,distant={},{},{}
    for _,p in ipairs(offZone) do
        local map,x,y=p[1],p[2],p[3]
        local key=map..":"..x..":"..y
        if not eligible[key] and not (seen and seen[key]) and zoneID(map)==map then
            eligible[key]=true
            local w,wx,wy=worldPosition(map,x,y)
            if w==world then
                local ds=(wx-px)^2+(wy-py)^2
                if ds<=1600^2 then nearby[#nearby+1]={p=p,ds=ds,key=key}
                elseif ds<=8192^2 then distant[#distant+1]={p=p,ds=ds,key=key} end
            end
        end
    end
    -- Bound the multi-goal search; the walking engine still verifies
    -- every candidate and determines which is actually reachable.
    local maxGoals=12
    if #nearby==0 then nearby=distant;maxGoals=6 end
    table.sort(nearby,function(a,b)return a.ds==b.ds and a.key<b.key or a.ds<b.ds end)
    local result={}
    for i=1,math.min(maxGoals,#nearby) do result[i]=nearby[i].p end
    return result
end

function AT.GetNearbyObservedQuestObjectiveSpots(map,offZone)
    if type(offZone)~="table" or #offZone==0 or zoneID(map)~=map then return end
    -- This read does not enumerate native quest POIs or invoke the solver.
    return nearbyObservedObjectiveSpots({id=map},offZone)
end

exactAutomaticObjective=function(id,ctx,expected)
    if call(Q.IsOnQuest,id)~=true or completed(id) or AT.IsQuestExcluded(id)
        or call(Q.IsFailed,id)==true or call(Q.IsQuestDisabledForSession,id)==true then return end
    local map,x,y=ctx.id
    local conflict
    local function capture(u,v)
        if not xyValid(u,v) then return end
        if x and (math.abs(x-u)>.000001 or math.abs(y-v)>.000001) then conflict=true
        else x,y=u,v end
    end
    capture(call(Q.GetNextWaypointForMap,id,map))
    local native,u,v=call(Q.GetNextWaypoint,id)
    if validID(native) and xyValid(u,v) then
        if native~=map then return end
        capture(u,v)
    end
    for _,poi in ipairs(ctx.points or {}) do
        if field(poi,"questID")==id and field(poi,"mapID")==map and field(poi,"inProgress")==true
            and field(poi,"isQuestStart")~=true and field(poi,"isMapTransition")~=true then
            capture(field(poi,"x"),field(poi,"y"))
        end
    end
    if conflict or not x or expected and (expected.map~=map or expected.x~=x or expected.y~=y) then return end
    for _,p in ipairs(AT.GetObservedQuestObjectiveSpots(id,map,false,false,true) or {}) do
        if p[1]==map and math.abs(p[2]-x)<=.000001 and math.abs(p[3]-y)<=.000001 then
            return {map=map,x=x,y=y}
        end
    end
end

-- An outdoor-phase wake is only a request to repaint this existing
-- automatic quest. No rank, historical target or other owner can supply it.
function AT.ReadAutomaticExteriorPoint(id,map,source)
    if not (focus==id and ownedSuper==id and autoFocusArea==map and not focusFromOrder and not manualHUDQuest
        and Q==C_QuestLog and M==C_Map and S==C_SuperTrack and call(Q.IsOnQuest,id)==true
        and call(Q.IsFailed,id)==false and call(Q.IsQuestDisabledForSession,id)==false
        and not AT.IsQuestExcluded(id) and call(S.IsSuperTrackingQuest)==true and call(S.GetSuperTrackedQuestID)==id) then return end
    local ready=call(Q.ReadyForTurnIn,id)
    if not ordinary(ready) then return end
    if source=="nearby-turn-in" and ready==true then
        local row=focusTurnIn
        if not row or row[1]~=map or not xyValid(row[2],row[3]) then return end
        local x,y=readSightReadyPacket({quest=id,map=map},true)
        if x and x==row[2] and y==row[3] and matchesTurnInReference(id,map,x,y) then
            return {map=map,x=x,y=y}
        end
        return
    end
    if source~="nearby" or ready~=false or focusTurnIn then return end
    return readPairedOutdoorObjective(id,map)
end

readPairedOutdoorObjective=function(id,map,rows)
    local ok,x,y=pcall(Q.GetNextWaypointForMap,id,map)
    local current,m,gx,gy=pcall(Q.GetNextWaypoint,id)
    if not (ok and current and validID(m) and m==map and xyValid(x,y) and xyValid(gx,gy)
        and x==gx and y==gy) then return end
    if rows==nil then rows=call(Q.GetQuestsOnMap,map) end
    if not isType(rows,"table") or #rows>256 then return end
    local seen
    for _,row in ipairs(rows) do
        if not isType(row,"table") then return end
        if field(row,"questID")==id then
            local indicator,hidden,transition,ui=rawget(row,"isMapIndicatorQuest"),rawget(row,"isHidden"),rawget(row,"isMapTransition"),rawget(row,"uiMapID")
            if not (field(row,"mapID")==map and field(row,"inProgress")==true and field(row,"isQuestStart")==false
                and ordinary(indicator) and indicator==false and ordinary(hidden) and (hidden==false or hidden==nil)
                and ordinary(transition) and (transition==false or transition==nil) and ordinary(ui) and (ui==nil or ui==map)
                and field(row,"x")==x and field(row,"y")==y) then return end
            seen=true
        end
    end
    if seen then return exactAutomaticObjective(id,{id=map,points=rows},{map=map,x=x,y=y}) end
end

-- An explicit order can own the route even when Blizzard refuses its
-- watch. RefreshQuests has already tried normal reconciliation; only
-- wake an older painted order/stock objective that still has the wrong ID.
function runtime.wakeOrderedRoute()
    local db,char=AT.db,AT.char
    local nav=AT.GetWalkingNavigationID
    if not (db and char and db.enabled==true and db.showQuestRoute~=false
        and Q and Q==C_QuestLog and M and M==C_Map and S and S==C_SuperTrack
        and call(InCombatLockdown)==false and call(IsIndoors)==false and call(IsInInstance)==false) then return end
    local id,kind=call(nav)
    if not (validID(id) and (kind=="order" or kind=="selected")) then return end
    local ok,status,prior,_,previous=pcall(AT.GetQuestRouteStatus)
    if not (ok and ordinary(status) and status=="routed" and validID(prior) and prior~=id
        and ordinary(previous) and (previous=="order" or previous=="selected" and kind=="order")) then return end
    if kind=="selected" and not call(AT.CaptureOpenMapNativeSelectedScope,id) then return end
    local safe,suspended=pcall(AT.GetWalkingTravelSuspension)
    if not (safe and ordinary(suspended) and suspended==nil and call(IsFalling)==false
        and call(UnitIsDeadOrGhost,"player")==false) then return end
    local map=call(M.GetBestMapForUnit,"player")
    local info=validID(map) and call(M.GetMapInfo,map)
    local parent=field(info,"parentMapID")
    local side=call(UnitFactionGroup,"player")
    local _,build=call(GetBuildInfo)
    if not (field(info,"mapID")==map and field(info,"mapType")== (Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3)
        and (parent==1414 or parent==1415) and (side=="Alliance" or side=="Horde")
        and (build=="71139" or build=="71309" or build=="71346")
        and call(Q.ReadyForTurnIn,id)==false and call(Q.IsFailed,id)==false
        and call(Q.IsQuestDisabledForSession,id)==false) then return end
    local here=call(M.GetPlayerMapPosition,map,"player")
    local x,y=call(function()return here:GetXY()end)
    if not xyValid(x,y) then return end
    local w,wx,wy=worldPosition(map,x,y)
    local body,px,py,pz,world=pcall(UnitPosition,"player")
    if not (body and finite(px) and finite(py) and finite(pz) and finite(world) and world==w
        and finite(wx) and finite(wy) and (wx-px)^2+(wy-py)^2<=.5^2
        and call(AT.IsRecoveredWaypointOriginGround,{map=map,x=x,y=y},w,px,py,pz)==true) then return end
    local point=readPairedOutdoorObjective(id,map)
    if not point or call(AT.IsBundledColdOutdoorPin,point,w)~=true then return end
    local pinOK,pin=pcall(M.GetUserWaypoint)
    if not (pinOK and ordinary(pin) and pin==nil and call(M.HasUserWaypoint)==false) then return end
    local addon,api=OpenMap,OpenMapAPI
    if not ordinary(addon) or not ordinary(api) then return end
    if addon~=nil or api~=nil then
        if not (isType(addon,"table") and field(api,"major")==1
            and finite(field(api,"version")) and field(api,"version")>=7) then return end
        local module=call(field(addon,"GetModule"),addon,"worldmap",true)
        local has,a,b,c,v=pcall(field(module,"WaypointPoint"))
        if not call(AT.IsNoncompetingOpenMapNativePin,has,a,b,c,v) then return end
    end
    local current,source=call(nav)
    if current==id and source==kind and rawequal(nav,AT.GetWalkingNavigationID)
        and rawequal(char,AT.char) and rawequal(db,AT.db) and db.enabled==true and db.showQuestRoute~=false
        and rawequal(addon,OpenMap) and rawequal(api,OpenMapAPI) and call(M.GetBestMapForUnit,"player")==map
        and call(InCombatLockdown)==false and call(IsIndoors)==false and call(IsInInstance)==false then
        call(AT.RefreshQuestRoute)
    end
end

-- A tagged Field Sampling update can attest credit for its measured old spot.
-- Typed rows and a separately paired current native marker are required.
function AT.ReadTanarisSamplingAdvance(old)
    if type(old)~="table" or old.map~=1446 then return end
    local nextPoint=AT.ReadAutomaticExteriorPoint(654,1446,"nearby")
    if not nextPoint or nextPoint.x==old.x and nextPoint.y==old.y then return end
    local refs=AT.NQTDB and AT.NQTDB.TargetedItemApproaches
    refs=refs and refs[654]
    local live=call(Q.GetQuestObjectives,654)
    if not refs or not isType(live,"table") or #live~=4 then return end
    local prior,current
    for i=1,3 do
        local row=refs[i]
        local point=row and row[4] and row[4][1]
        if type(point)~="table" or point[1]~=1446 then return end
        if old.x==point[2] and old.y==point[3] then prior=row end
        if nextPoint.x==point[2] and nextPoint.y==point[3] then current=row end
    end
    if not prior or not current then return end
    local credited,pending,seen=false,false,{}
    for _,o in ipairs(live) do
        if field(o,"type")~="item" then return end
        local item,blocked=liveObjectiveID(654,o,"item")
        local record=field(o,"objectiveID")
        local alias=rawget(o,"objectiveId")
        if blocked or not validID(item) or not validID(record) or not ordinary(alias) or alias~=nil and alias~=record or seen[item] then return end
        seen[item]=true
        local required,done,count=field(o,"numRequired"),field(o,"finished"),field(o,"numFulfilled")
        if item==8523 then
            if record~=380424 or required~=1 or done~=true or count~=1 then return end
        else
            local row
            for i=1,3 do if refs[i][2]==item and refs[i][6]==record then row=refs[i];break end end
            if not row or required~=row[3] or type(done)~="boolean" or not finite(count)
                or count<0 or count>required or count%1~=0 or done~=(count==required) then return end
            if row==prior then credited=done end
            if row==current then pending=not done end
        end
    end
    if credited and pending and seen[8523] then return nextPoint end
end

do
local verifiedWatchPairs={
    [953]={1439,"Alliance"}, [3881]={1449}, [4503]={1449}, [871]={1413,"Horde"},
}
function AT.HasVerifiedPairedWatchAdvance(id,map)
    local q=verifiedWatchPairs[id]
    return q~=nil and (map==nil or q[1]==map)
end

function AT.ReadVerifiedPairedWatchAdvance(id,old)
    local q=verifiedWatchPairs[id]
    if not (q and isType(old,"table") and old.map==q[1] and (not q[2] or call(UnitFactionGroup,"player")==q[2])) then return end
    local map=q[1]
    local p=AT.ReadAutomaticExteriorPoint(id,map,"nearby")
    if not p or p.x==old.x and p.y==old.y then return end
    local db=AT.NQTDB
    local pair=db and db.ExactDuplicateApproaches and db.ExactDuplicateApproaches[id]
    local third=id==871 and db and db.ObjectiveSpots and db.ObjectiveSpots[id] and db.ObjectiveSpots[id][3]
    local rows=call(Q.GetQuestObjectives,id)
    if not (isType(pair,"table") and #pair==2 and isType(rows,"table") and #rows==(third and 3 or 2)
        and (id~=871 or third)) then return end
    local seen,prior,nextPoint={},false,false
    for _,o in ipairs(rows) do
        local kind=field(o,"type")
        if kind=="gameObject" then kind="object" end
        if kind~="item" and kind~="monster" and kind~="object" then return end
        local entity,blocked=liveObjectiveID(id,o,kind)
        local count,have,finished=field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
        local record,alias=rawget(o,"objectiveID"),rawget(o,"objectiveId")
        if blocked or not validID(entity) or not validID(count) or not finite(have) or have%1~=0
            or have<0 or have>count or not isType(finished,"boolean") or finished~=(have==count)
            or not ordinary(record) or not ordinary(alias) or record~=nil and not validID(record)
            or alias~=nil and (not validID(alias) or record~=nil and record~=alias) then return end
        record=record or alias
        local hit
        for k=1,third and 3 or 2 do
            local ref=k==3 and third or pair[k]
            if ref[1]==kind and ref[2]==entity and ref[3]==count and (ref[6]==nil or record==ref[6]) then hit=k;break end
        end
        if not hit or seen[hit] or hit==3 and not finished then return end
        seen[hit]=true
        local ref=hit==3 and third or pair[hit]
        local a,b=false,false
        for _,spot in ipairs(ref[4]) do
            if spot[1]==map then
                if spot[2]==old.x and spot[3]==old.y then a=true end
                if spot[2]==p.x and spot[3]==p.y then b=true end
            end
        end
        if a then if not finished or prior or hit==3 then return end;prior=true end
        if b then if finished or nextPoint or hit==3 then return end;nextPoint=true end
        if not finished and not b then return end
    end
    if prior and nextPoint then return p end
end
end

-- A selected native objective can resume its own exterior route after
-- a taxi. Selection remains with the stock actor; do not add a watch,
-- change tracking or infer a different objective from a chart transition.
function AT.ReadSelectedTaxiObjective(id,map)
    local witness=AT.CaptureOpenMapNativeSelectedScope(id)
    if not witness or call(M.GetBestMapForUnit,"player")~=map
        or call(Q.IsFailed,id)~=false or call(Q.IsQuestDisabledForSession,id)~=false then return end
    local point=readPairedOutdoorObjective(id,map)
    if point and witness() then return point end
end

-- During a clean taxi chart gap the stock quest may still expose its
-- exact paired objective. This read is not a player or arrival position.
function AT.ReadLoadingSelectedTaxiObjective(id)
    local witness=AT.CaptureOpenMapNativeSelectedScope(id,true)
    if not witness or call(Q.IsFailed,id)~=false or call(Q.IsQuestDisabledForSession,id)~=false then return end
    local map=call(Q.GetNextWaypoint,id)
    if not validID(map) then return end
    local point=readPairedOutdoorObjective(id,map)
    if point and witness() then return point end
end

-- A tagged watch update can retire the old leg of the one exact
-- manually watched quest. The signal itself supplies no objective.
function AT.ReadNativeWatchedAdvanceObjective(id,map)
    local witness=AT.CaptureOpenMapNativeWatchedScope(id)
    if not witness or call(M.GetBestMapForUnit,"player")~=map
        or call(Q.IsFailed,id)~=false or call(Q.IsQuestDisabledForSession,id)~=false then return end
    local point=readPairedOutdoorObjective(id,map)
    if point and witness() then return point end
end

-- The stock general waypoint can briefly remain on the old chart
-- after the scoped query starts reporting the newly local objective.
-- A published native automatic route, not a remembered offer, proves A.
function AT.NoteSolvedNativeObjectiveChart(quest,p)
    local db=AT.db
    local arrival=runtime.zoneFirstWalk
    if arrival and arrival.quest==quest and p and p.map==arrival.map
        and arrival.char==AT.char and arrival.db==db then runtime.zoneFirstWalk=nil end
    if not (db and db.autoFocus==true and db.showQuestRoute~=false and AT.char and focus==quest
        and ownedSuper==quest and not focusTurnIn and not focusFromOrder and p and xyValid(p.x,p.y) and p.map==autoFocusArea
        and Q==C_QuestLog and M==C_Map and S==C_SuperTrack and call(M.GetBestMapForUnit,"player")==p.map) then return end
    local side=call(UnitFactionGroup,"player")
    local _,build=call(GetBuildInfo)
    if (side~="Alliance" and side~="Horde") or (build~="71139" and build~="71309" and build~="71346") then return end
    runtime.solvedNativeChart={quest=quest,map=p.map,x=p.x,y=p.y,owner=AT.char,settings=db,side=side,build=build,
        best=M.GetBestMapForUnit,info=M.GetMapInfo,project=M.GetWorldPosFromMapPos,inverse=M.GetMapPosFromWorldPos,
        general=Q.GetNextWaypoint,scoped=Q.GetNextWaypointForMap}
end

local splitTrackingElsewhere={"IsSuperTrackingUserWaypoint","IsSuperTrackingMapPin","IsSuperTrackingCorpse","IsSuperTrackingContent"}
local function splitNativeScene(old,ctx)
    local db=AT.db
    if not (old and ctx and old.owner==AT.char and old.settings==db and Q==C_QuestLog and M==C_Map and S==C_SuperTrack
        and db.enabled==true and db.autoFocus==true and db.showQuestRoute~=false and focus==old.quest
        and ownedSuper==old.quest and not focusFromOrder and not focusTurnIn and not manualHUDQuest
        and old.best==M.GetBestMapForUnit and old.info==M.GetMapInfo and old.project==M.GetWorldPosFromMapPos
        and old.inverse==M.GetMapPosFromWorldPos and old.general==Q.GetNextWaypoint and old.scoped==Q.GetNextWaypointForMap
        and call(M.GetBestMapForUnit,"player")==ctx.id and call(UnitFactionGroup,"player")==old.side
        and call(Q.IsOnQuest,old.quest)==true and call(Q.ReadyForTurnIn,old.quest)==false
        and (Q.IsFailed==nil or call(Q.IsFailed,old.quest)==false)
        and (Q.IsQuestDisabledForSession==nil or call(Q.IsQuestDisabledForSession,old.quest)==false)
        and not completed(old.quest) and not AT.IsQuestExcluded(old.quest)
        and call(S.IsSuperTrackingQuest)==true and call(S.GetSuperTrackedQuestID)==old.quest
        and call(Q.GetQuestUiMapID,old.quest,false)==ctx.id) then return end
    local _,build=call(GetBuildInfo)
    if build~=old.build then return end
    local function off(fn,...)return call(fn,...)==false end
    if not (off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying) and off(IsFalling)
        and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player")
        and off(InCombatLockdown)) then return end
    local types=Enum and Enum.SuperTrackingType
    if types and types.Quest~=nil and call(S.GetHighestPrioritySuperTrackingType)~=types.Quest then return end
    for _,name in ipairs(splitTrackingElsewhere) do
        local f=rawget(S,name)
        if not ordinary(f) or type(f)=="function" and not off(f) then return end
    end
    local ok,nav,source=pcall(AT.GetWalkingNavigationID)
    if not ok or not ordinary(nav) or not ordinary(source)
        or not (nav==nil and source==nil and autoFocusArea==old.map
            or nav==old.quest and source=="nearby" and autoFocusArea==ctx.id) then return end
    local a,b=call(old.info,old.map),call(old.info,ctx.id)
    local zone=(Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
    local parent=field(a,"parentMapID")
    return field(a,"mapID")==old.map and field(b,"mapID")==ctx.id and field(a,"mapType")==zone and field(b,"mapType")==zone
        and field(b,"parentMapID")==parent and (parent==1414 or parent==1415)
end

local function splitNativePoints(old,ctx)
    if not splitNativeScene(old,ctx) or not isType(ctx.points,"table") or #ctx.points>256 then return end
    for _,p in ipairs(ctx.points) do
        if field(p,"questID")==old.quest and field(p,"isQuestStart")~=true then return end
    end
    local ok,map,x,y=pcall(old.general,old.quest)
    local ready,u,v=pcall(old.scoped,old.quest,ctx.id)
    if not ok or not validID(map) or map~=old.map or not xyValid(x,y) or x~=old.x or y~=old.y
        or not ready or not xyValid(u,v) then return end
    return u,v
end

local function verifySplitObjective(old,ctx,expected)
    local x,y=splitNativePoints(old,ctx)
    if not x or expected and (x~=expected.x or y~=expected.y) then return end
    local previous,current=worldRect(old.map),worldRect(ctx.id)
    if not previous or not current or previous.world~=current.world
        or math.max(previous.minX,current.minX)>=math.min(previous.maxX,current.maxX)
        or math.max(previous.minY,current.minY)>=math.min(previous.maxY,current.maxY) then return end
    local u,v=mapPlayer(ctx)
    if not u then return end
    local world,wx,wy=worldPosition(ctx.id,u,v)
    local raw,px,py,pz,pw=pcall(UnitPosition,"player")
    if not raw or (world~=0 and world~=1) or world~=current.world or not (finite(px) and finite(py) and finite(pz) and finite(pw))
        or pw~=world or (wx-px)^2+(wy-py)^2>.5^2
        or call(AT.IsRecoveredWaypointOriginGround,{map=ctx.id,x=u,y=v},world,px,py,pz)~=true then return end
    local a,ax,ay=worldPosition(old.map,old.x,old.y)
    local b,bx,by=worldPosition(ctx.id,x,y)
    if a~=world or b~=world then return end
    local separation=(ax-bx)^2+(ay-by)^2
    local samePoint=separation<=.10^2
    -- A fresh stock-scoped chart can name the same exact world point.
    -- Approximate overlaps are not identity, and a coincident point on an
    -- unsupported or layered floor is still not a usable endpoint.
    if separation<=2^2 and not samePoint or samePoint
        and call(AT.IsBundledColdOutdoorPin,{map=ctx.id,x=x,y=y},world)~=true then return end
    local function roundTrip(m,wx,wy,x,y)
        local id,pos=call(old.inverse,world,call(CreateVector2D,wx,wy),m)
        local u,v
        if ordinary(pos) and pos then u,v=call(pos.GetXY,pos) end
        return id==m and xyValid(u,v) and math.abs(x-u)<=.000001 and math.abs(y-v)<=.000001
    end
    if not roundTrip(ctx.id,wx,wy,u,v) or not roundTrip(old.map,ax,ay,old.x,old.y)
        or not roundTrip(ctx.id,bx,by,x,y) then return end
    local live=call(Q.GetQuestObjectives,old.quest)
    if not isType(live,"table") or #live<1 or #live>8 then return end
    local pending,kind,item,count
    for i,o in ipairs(live) do
        local done,n,have=field(o,"finished"),field(o,"numRequired"),field(o,"numFulfilled")
        if not isType(done,"boolean") or not validID(n) or not finite(have) or have%1~=0 or have<0 or have>n
            or done~=(have==n) then return end
        if not done then
            if pending then return end
            kind=field(o,"type")
            if kind~="item" and kind~="monster" then return end
            item=liveObjectiveID(old.quest,o,kind)
            if not item then return end
            pending,count=i,n
        end
    end
    if not pending or expected and (pending~=expected.slot or item~=expected.item or kind~=expected.kind or count~=expected.count) then return end
    local _,_,slots=AT.GetObservedQuestObjectiveSpots(old.quest,ctx.id,true,true,true,live)
    if not slots or not slots[pending] then return end
    local was,will=false,false
    for _,p in ipairs(slots[pending]) do
        if p[1]==old.map and p[2]==old.x and p[3]==old.y then was=true end
        if p[1]==ctx.id and p[2]==x and p[3]==y then will=true end
    end
    -- A representation change keeps the original independently witnessed
    -- pending objective, not a newly inferred destination or another slot.
    if not was or not (will or samePoint) then return end
    local px,py=splitNativePoints(old,ctx)
    if px~=x or py~=y then return end
    return {quest=old.quest,map=ctx.id,x=x,y=y,slot=pending,item=item,kind=kind,count=count}
end

local function liveSplitReceipt(receipt)
    local at=call(GetTime)
    return receipt and finite(at) and at>=receipt.at and at-receipt.at<=1.75
end

bridgeScopedAutoObjective=function(q,ctx,zone,oldMap,oldX,oldY)
    if focus~=q or ctx.id~=zone then return end
    local receipt=runtime.splitNativeChart
    if receipt and receipt.goal.quest==q and receipt.goal.map==zone then
        if not liveSplitReceipt(receipt) or not verifySplitObjective(receipt.old,ctx,receipt.goal) then return end
        ctx.splitNativeAuto=receipt.goal
        return true
    end
    local old=runtime.solvedNativeChart
    if not old or old.quest~=q or old.map~=oldMap or old.x~=oldX or old.y~=oldY or old.map~=autoFocusArea or old.map==zone then return end
    local goal=verifySplitObjective(old,ctx)
    local at=call(GetTime)
    if goal and finite(at) then
        ctx.splitNativeAuto=goal
        runtime.splitNativeChart={old=old,goal=goal,at=at}
        return true
    end
end

local function readSplitObjective(q,ctx,source)
    local receipt=runtime.splitNativeChart
    if source~="nearby" or not receipt or receipt.goal.quest~=q or receipt.goal.map~=ctx.id then return end
    local ok,m,x,y=pcall(receipt.old.general,q)
    if ok and validID(m) and m==ctx.id and xyValid(x,y) then
        runtime.splitNativeChart=nil -- the stock readers have converged
        return
    end
    for _,p in ipairs(ctx.points or {}) do
        local transition=isType(p,"table") and rawget(p,"isMapTransition")
        if ordinary(transition) and (transition==false or transition==nil)
            and field(p,"questID")==q and field(p,"mapID")==ctx.id and field(p,"inProgress")==true and field(p,"isQuestStart")==false
            and xyValid(field(p,"x"),field(p,"y")) then
            runtime.splitNativeChart=nil -- a normal positively local POI has arrived
            return
        end
    end
    local exact=liveSplitReceipt(receipt) and verifySplitObjective(receipt.old,ctx,receipt.goal)
    return true,exact and {map=exact.map,x=exact.x,y=exact.y} or nil
end

local function readAutoAlternate(quest,from,primary,expected)
    local selected,source=AT.GetWalkingNavigationID()
    local row=runtime.autoAlternate
    if selected~=quest or source~="nearby" or not row or row.primary~=quest
        or row.map~=from.map or row.owner~=AT.char or InCombatLockdown and InCombatLockdown()
        or expected and (expected.owner~=row.owner or expected.alternate~=row.alternate)
        or call(IsIndoors)~=false or call(IsInInstance)~=false then return end
    local ctx=mapContext()
    if not ctx or ctx.id~=row.map or zoneID(ctx.id)~=ctx.id then return end
    local p=exactAutomaticObjective(quest,ctx,primary)
    local q=exactAutomaticObjective(row.alternate,ctx,expected and expected.alternatePoint)
    if not p or not q then return end
    return {owner=row.owner,primary=quest,alternate=row.alternate,map=ctx.id,primaryPoint=p,alternatePoint=q}
end

function AT.GetAutomaticQuestRouteAlternative(quest,from,primary)
    return readAutoAlternate(quest,from,primary)
end

function AT.CommitAutomaticQuestRouteAlternative(choice,from,x,y,z,world,sameGround)
    local fresh=readAutoAlternate(choice.primary,from,choice.primaryPoint,choice)
    local side=call(UnitFactionGroup,"player")
    if not fresh or (side~="Alliance" and side~="Horde")
        or call(sameGround,world,x,y,z)~=true or not acquire(fresh.alternate) then return end
    autoFocusArea=fresh.map
    fresh.world,fresh.side,fresh.sameGround=world,side,sameGround
    runtime.autoFallback=fresh
    runtime.autoAlternate=nil
    return fresh.alternate
end

-- This is routing eligibility, not a change to Blizzard's selection or
-- the addon's general quest-intent resolver. Unknown API data is not failure.
function AT.IsConfirmedFailedSelectedQuestRoute(id,source)
    if not validID(id) or not ordinary(source) or (source~=nil and source~="selected")
        or not Q or not rawequal(Q,C_QuestLog) or call(Q.IsFailed,id)~=true then return false end
    if source==nil then
        local selected,kind=AT.GetQuestNavigationID()
        if selected~=id or kind~="selected" then return false end
    end
    return call(Q.IsOnQuest,id)==true
end

-- The marker coordinates are the single independently signed #5863
-- Enforcer point on the outdoor Tanaris chart, not a regional match.
function runtime.dunemaulPoint(x,y)
    return xyValid(x,y) and math.abs(x-.42178988619925484)<=1e-10
        and math.abs(y-.5401739130434781)<=1e-10
end

function runtime.dunemaulScene(id,source,ctx)
    if not (id==5863 and source=="selected" and ctx.id==1446 and isType(ctx.points,"table")
        and AT.db.enabled==true and AT.db.autoFocus==false and AT.db.showQuestRoute~=false
        and ownedSuper~=id and rawequal(Q,C_QuestLog) and rawequal(M,C_Map)
        and S and rawequal(S,C_SuperTrack)
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil and type(AT.GetSignedOverviewPinEpoch)=="function"
        and isType(Q.GetNextWaypointForMap,"function") and isType(Q.GetNextWaypoint,"function")) then return end
    local native,epoch=AT.GetSignedOverviewPinEpoch()
    if not ordinary(native) or native~=nil or not finite(epoch) then return end
    return {char=AT.char,db=AT.db,epoch=epoch,scoped=Q.GetNextWaypointForMap,general=Q.GetNextWaypoint,
        stockRead=S.GetSuperTrackedQuestID,log=Q,maps=M,stock=S}
end
function runtime.sameDunemaulScene(a,b)
    return a and b and rawequal(a.char,b.char) and rawequal(a.db,b.db) and a.epoch==b.epoch
        and rawequal(a.scoped,b.scoped) and rawequal(a.general,b.general) and rawequal(a.stockRead,b.stockRead)
end

-- A positively grounded current outdoor Micro chart can report the
-- native quest objective only in its own coordinates. Normalize a single
-- exact native objective pair to the existing parent dry-graph chart,
-- without turning a displayed/remote Micro, cave, or guessed POI into
-- a walk target. The renderer calls the same witness for its live proof.
function AT.ReadCurrentChildObjectivePoint(id,parent,source,expectedMap,expectedX,expectedY)
    if not (validID(id) and validID(parent) and validID(expectedMap) and expectedMap~=parent
        and xyValid(expectedX,expectedY) and (source=="selected" or source=="watched"
            or source=="hud" or source=="order" or source=="nearby")
        and Q==C_QuestLog and M==C_Map and S==C_SuperTrack and type(AT.char)=="table"
        and type(AT.db)=="table" and AT.db.enabled==true and AT.db.showQuestRoute~=false) then return end
    local version,build=call(GetBuildInfo)
    if version~="1.60.1" or (build~="71542" and build~=71542 and build~="71619" and build~=71619) then return end
    local maps,log,char,db=M,Q,AT.char,AT.db
    local side,guid=call(UnitFactionGroup,"player"),call(UnitGUID,"player")
    if not ((side=="Alliance" or side=="Horde") and type(guid)=="string" and guid~="") then return end
    local general,scoped,nav=log.GetNextWaypoint,log.GetNextWaypointForMap,AT.GetQuestNavigationID
    local forward,inverse,vec=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,CreateVector2D
    local held,ready,failed,disabled,index,info=log.IsOnQuest,log.ReadyForTurnIn,log.IsFailed,
        log.IsQuestDisabledForSession,log.GetLogIndexForQuestID,log.GetInfo
    local best,has,meta,pose,body=maps.GetBestMapForUnit,maps.HasUserWaypoint,maps.GetMapInfo,maps.GetPlayerMapPosition,UnitPosition
    local slot=call(index,id)
    local row=validID(slot) and slot<=128 and call(info,slot)
    local title=field(row,"title")
    if type(title)~="string" or title=="" then return end
    local function owner()
        local quest,kind=call(nav)
        local entry=call(info,slot)
        return rawequal(maps,C_Map) and rawequal(log,C_QuestLog)
            and rawequal(char,AT.char) and rawequal(db,AT.db) and db.enabled==true and db.showQuestRoute~=false
            and rawequal(nav,AT.GetQuestNavigationID) and rawequal(general,log.GetNextWaypoint)
            and rawequal(scoped,log.GetNextWaypointForMap) and rawequal(forward,maps.GetWorldPosFromMapPos)
            and rawequal(inverse,maps.GetMapPosFromWorldPos) and rawequal(vec,CreateVector2D)
            and rawequal(held,log.IsOnQuest) and rawequal(ready,log.ReadyForTurnIn)
            and rawequal(failed,log.IsFailed) and rawequal(disabled,log.IsQuestDisabledForSession)
            and rawequal(index,log.GetLogIndexForQuestID) and rawequal(info,log.GetInfo)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(has,maps.HasUserWaypoint)
            and rawequal(meta,maps.GetMapInfo) and rawequal(pose,maps.GetPlayerMapPosition) and rawequal(body,UnitPosition)
            and call(UnitGUID,"player")==guid and call(UnitFactionGroup,"player")==side
            and call(best,"player")==expectedMap and call(has)==false
            and quest==id and kind==source and call(held,id)==true and call(ready,id)==false
            and call(failed,id)==false and call(disabled,id)==false
            and call(index,id)==slot and not AT.IsQuestExcluded(id)
            and field(entry,"questID")==id and field(entry,"title")==title and field(entry,"isHeader")==false
            and field(entry,"isHidden")==false and field(entry,"isTask")==false
            and ordinary(entry.questLogIndex) and (entry.questLogIndex==nil or entry.questLogIndex==slot)
    end
    if not owner() then return end
    local zone,root,raw=AT.GetCurrentOrdinaryReadyMainland()
    if zone~=parent or raw~=expectedMap or (root~=1414 and root~=1415) then return end
    local world=root==1415 and 0 or 1
    local function xy(p)
        if not ordinary(p) or not p then return end
        return call(function()return p:GetXY()end)
    end
    local function from(chart,x,y)
        local w,p=call(forward,chart,call(vec,x,y))
        local a,b=xy(p)
        if w==world and finite(a) and finite(b) and (a~=0 or b~=0) then return a,b,p end
    end
    local function nativePair()
        local m,x,y=call(general,id)
        local a,b=call(scoped,id,expectedMap)
        return m==expectedMap and x==expectedX and y==expectedY and a==x and b==y
    end
    if not nativePair() then return end
    local X,Y,point=from(expectedMap,expectedX,expectedY)
    if not point then return end
    local m,p=call(inverse,world,point,parent)
    local x,y=xy(p)
    if m~=parent or not xyValid(x,y) then return end
    local A,B,round=from(parent,x,y)
    if not round or (A-X)^2+(B-Y)^2>.10^2 then return end
    local c,rawPoint=call(inverse,world,round,expectedMap)
    local u,v=xy(rawPoint)
    if c~=expectedMap or not xyValid(u,v) or math.abs(u-expectedX)>.000001 or math.abs(v-expectedY)>.000001 then return end
    -- An independently readable parent-scoped answer must agree at the
    -- same physical point. Errors/opaque values are not absent evidence.
    local ok,sx,sy=pcall(scoped,id,parent)
    if not (ok and ordinary(sx) and ordinary(sy)) then return end
    if sx~=nil or sy~=nil then
        if sx~=0 or sy~=0 then
            if not xyValid(sx,sy) then return end
            local a,b=from(parent,sx,sy)
            if not a or (a-X)^2+(b-Y)^2>.10^2
                or math.abs(sx-x)>.000001 or math.abs(sy-y)>.000001 then return end
            -- Keep the already authoritative parent answer exactly; do
            -- not introduce a second target differing by floating rounding.
            x,y=sx,sy
        end
    end
    local liveZone,liveRoot,liveRaw=AT.GetCurrentOrdinaryReadyMainland()
    if liveZone~=zone or liveRoot~=root or liveRaw~=raw then return end
    if call(AT.IsCompletedNativeQuestObjectivePoint,id,expectedMap,expectedX,expectedY)==true
        or call(AT.IsCompletedNativeQuestObjectivePoint,id,parent,x,y)==true
        or not nativePair() or not owner() then return end
    return {map=parent,x=x,y=y}
end

-- Exact source-backed Riverglades active work (build71619), not a
-- generic area-to-point override. The seven catalog/giver/objective sets
-- agree on local chart2548 (AreaTable16591). Only a current held identity
-- with every unfinished objective matched by the existing strict point
-- resolver may reject a conflicting foreign global waypoint. Keep actual
-- local native points and never invent coordinates or move a turn-in.
runtime.rivergladesWorkIDs={[93786]=true,[93787]=true,[93788]=true,[95121]=true,
    [95951]=true,[96104]=true,[96107]=true}
function runtime.verifiedRivergladesWork(id,ctx,foreign)
    if not runtime.rivergladesWorkIDs[id] or not ctx or ctx.id~=2548 or not validID(foreign)
        or foreign==2548 or zoneID(foreign)==2548 or Q~=C_QuestLog or M~=C_Map then return end
    local v,b=call(GetBuildInfo)
    if v~="1.60.1" or (b~=71619 and b~="71619") or call(IsInInstance)~=false
        or call(M.GetBestMapForUnit,"player")~=2548 or call(Q.IsOnQuest,id)~=true
        or call(Q.ReadyForTurnIn,id)~=false or completed(id) or call(Q.IsFailed,id)==true then return end
    local owner,settings=AT.char,AT.db
    local side=call(UnitFactionGroup,"player")
    local faction=side=="Alliance" and 1 or side=="Horde" and 2
    if not faction then return end
    local info=call(M.GetMapInfo,2548)
    if field(info,"mapID")~=2548 or field(info,"mapType")~=3 or field(info,"parentMapID")~=1415 then return end
    local definition=field(AT.ForeverLevelGuideQuests,id)
    local index=call(Q.GetLogIndexForQuestID,id)
    local log=validID(index) and call(Q.GetInfo,index)
    if field(definition,3)~=16591 or field(log,"questID")~=id or field(log,"title")~=field(definition,9) then return end
    local givers=field(AT.LevelGuideQuestGivers,id)
    local giver=isType(givers,"table") and #givers==1 and field(givers,1)
    if field(giver,1)~=2548 or not (field(giver,4)==0 or field(giver,4)==faction) or not validID(field(giver,5)) then return end
    local authored=field(definition,10)
    local refs=field(field(AT.NQTDB,"ObjectiveSpots"),id)
    local live=call(Q.GetQuestObjectives,id)
    if not (isType(authored,"table") and #authored>0 and #authored<=8 and isType(refs,"table")
        and isType(live,"table") and #live==#authored) then return end
    for i,tuple in ipairs(authored) do
        local ref=field(refs,i)
        local t=field(tuple,1)
        local kind=t==1 and "monster" or t==2 and "item"
        if not kind or field(ref,1)~=kind or field(ref,2)~=field(tuple,2) or field(ref,3)~=field(tuple,3) then return end
        local points=field(ref,4)
        if not isType(points,"table") or #points==0 then return end
        for _,p in ipairs(points) do if field(p,1)~=2548 or not xyValid(field(p,2),field(p,3)) then return end end
    end
    for k in pairs(refs) do if not validID(k) or k>#authored then return end end
    local pending=false
    for _,o in ipairs(live) do
        local done,need,finished=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
        if not finite(done) or not validID(need) or done<0 or done>need or done%1~=0
            or not isType(finished,"boolean") or finished~=(done==need) then return end
        if not finished then pending=true end
    end
    if not pending then return end
    for k in pairs(live) do if not validID(k) or k>#authored then return end end
    local points,off,matched=AT.GetObservedQuestObjectiveSpots(id,2548,true,true,true,live,true)
    if not (isType(points,"table") and #points>0 and isType(off,"table") and #off==0 and isType(matched,"table")) then return end
    for i=1,#live do
        local rows=field(matched,i)
        if not isType(rows,"table") or #rows==0 then return end
        for _,p in ipairs(rows) do if field(p,1)~=2548 or not xyValid(field(p,2),field(p,3)) then return end end
    end
    if Q~=C_QuestLog or M~=C_Map or AT.char~=owner or AT.db~=settings
        or call(M.GetBestMapForUnit,"player")~=2548 or call(UnitFactionGroup,"player")~=side
        or call(Q.IsOnQuest,id)~=true or call(Q.ReadyForTurnIn,id)~=false or completed(id) then return end
    return points
end
-- Sleebo's live event has no authored objective point. Corroborate the
-- exact held local event only from a current native local POI or a local
-- scoped waypoint backed by the native quest UI chart. This suppresses
-- a conflicting foreign global duplicate, never invents an event point.
function runtime.ordinaryRivergladesEventPOI(id,p)
    if field(p,"questID")~=id or field(p,"inProgress")~=true or (field(p,"uiMapID") or field(p,"mapID"))~=2548 then return false end
    local ok,transition,start,ui,legacy=pcall(function()return p.isMapTransition,p.isQuestStart,p.uiMapID,p.mapID end)
    local x,y=field(p,"x"),field(p,"y")
    return ok and ordinary(transition) and ordinary(start) and ordinary(ui) and ordinary(legacy)
        and (transition==nil or transition==false) and (start==nil or start==false)
        and xyValid(x,y) and not AT.IsCompletedNativeQuestObjectivePoint(id,2548,x,y)
end
function runtime.verifiedRivergladesEvent(id,ctx,foreign,sx,sy)
    if id~=96067 or not ctx or ctx.id~=2548 or not validID(foreign) or foreign==2548
        or zoneID(foreign)==2548 or Q~=C_QuestLog or M~=C_Map then return end
    local v,b=call(GetBuildInfo)
    if v~="1.60.1" or (b~=71619 and b~="71619") or call(IsInInstance)~=false
        or call(M.GetBestMapForUnit,"player")~=2548 or call(Q.IsOnQuest,id)~=true
        or call(Q.ReadyForTurnIn,id)~=false or completed(id) or call(Q.IsFailed,id)==true then return end
    local owner,settings=AT.char,AT.db
    local side=call(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" then return end
    local info=call(M.GetMapInfo,2548)
    if field(info,"mapID")~=2548 or field(info,"mapType")~=3 or field(info,"parentMapID")~=1415 then return end
    local definition=field(AT.ForeverLevelGuideQuests,id)
    local index=call(Q.GetLogIndexForQuestID,id)
    local log=validID(index) and call(Q.GetInfo,index)
    local authored=field(definition,10)
    if field(definition,3)~=16591 or field(definition,9)~="Rock 'em and Sock 'em"
        or field(log,"questID")~=id or field(log,"title")~=field(definition,9)
        or not isType(authored,"table") or #authored~=0 then return end
    local givers=field(AT.LevelGuideQuestGivers,id)
    local giver=isType(givers,"table") and #givers==1 and field(givers,1)
    if field(giver,1)~=2548 or field(giver,4)~=0 or field(giver,5)~=263367 then return end
    local localPoint=xyValid(sx,sy) and call(Q.GetQuestUiMapID,id,false)==2548
        and not AT.IsCompletedNativeQuestObjectivePoint(id,2548,sx,sy)
    if not localPoint then for _,p in ipairs(ctx.points or {}) do
        if runtime.ordinaryRivergladesEventPOI(id,p) then localPoint=true;break end
    end end
    if localPoint and Q==C_QuestLog and M==C_Map and AT.char==owner and AT.db==settings
        and call(M.GetBestMapForUnit,"player")==2548 and call(UnitFactionGroup,"player")==side
        and call(Q.IsOnQuest,id)==true and call(Q.ReadyForTurnIn,id)==false and not completed(id) then return true end
end
function AT.GetFocusedQuestRouteTargets(mapID,priorDunemaul)
    local id,source = AT.GetQuestNavigationID()
    if not id or (source=="selected" and AT.IsConfirmedFailedSelectedQuestRoute(id,source)) then return end
    local ctx = mapContext(mapID)
    if not ctx or ctx.id ~= mapID then return id end
    local remoteWatch=source=="watched" and runtime.remoteManualWatchGoal(id,ctx)
    if remoteWatch then
        local world=getPlayerWorld(ctx)
        local targetWorld=worldPosition(remoteWatch.map,remoteWatch.x,remoteWatch.y)
        -- Do not borrow a stale local POI, recorded target, or untyped
        -- transition marker when the sole manual watch owns a foreign chart.
        return id,world~=nil and targetWorld==world and remoteWatch.current()
            and {{map=remoteWatch.map,x=remoteWatch.x,y=remoteWatch.y}} or {},{}
    end
    local split,point=readSplitObjective(id,ctx,source)
    if split then return id,point and {point} or {},{},point,true end
    local targets, seen, backups = {}, {}, {}
    local function capture(x, y, otherMap, into, evidence)
        if not xyValid(x, y) then return end
        local useMap = otherMap or mapID
        if (source=="nearby" or source=="nearby-turn-in" or source=="watched")
            and useMap~=mapID and zoneID(useMap)~=zoneID(mapID) then return end
        if useMap ~= mapID then
            -- Accept only a known neighboring outdoor map in this walking world.
            if zoneID(useMap) ~= useMap then return end
            local world = getPlayerWorld(ctx)
            local targetWorld = worldPosition(useMap, x, y)
            if world == nil or targetWorld ~= world then return end
        end
        local key = useMap .. ":" .. x .. ":" .. y
        if seen[key] then return end
        seen[key] = true
        into=into or targets
        into[#into+1] = {map=useMap, x=x, y=y, destinationEvidence=evidence or (into==backups and "recorded-approach" or "resolved-target")}
    end
    -- An explicitly tracked Level Guide giver is a distinct destination.
    -- Never walk to a native objective for an unaccepted guide quest.
    if source=="guide" then
        local ok,q,m,x,y=pcall(AT.GetLevelGuideRoutePoint)
        if ok and validID(q) and q==id and validID(m) and zoneID(m)==m and zoneID(mapID)==mapID and call(IsInInstance)~=true then
            capture(x,y,m,nil,"guide-giver")
            -- A source-specific world object may sit outside an exact walk cell.
            -- Keep its native/chart location as the destination pin. An alternate
            -- is usable only for this witness and with the same object and chart.
            local rows=AT.NQTDB and AT.NQTDB.GuideStartObjectApproaches
            local r=rows and rows[id]
            local entity=call(AT.GetActiveLevelGuideObject)
            local faction=call(UnitFactionGroup,"player")
            local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or nil
            if #targets>0 and r and r[1]==m and r[2]==x and r[3]==y and r[4]==entity and (not r[6] or r[6]==side) then
                local world,wx,wy=worldPosition(m,x,y)
                if world~=nil then for _,p in ipairs(r[5]) do
                    local w,px,py=worldPosition(m,p[1],p[2])
                    if w==world and (px-wx)^2+(py-wy)^2<=16^2 then capture(p[1],p[2],m,backups) end
                end end
            end
        end
        return id,targets,backups
    end
    if AT.IsQuestTurnInNavigation(id) then
        if source=="nearby-turn-in" and holdMovingReadyRoute(id) then return id,targets,backups end
        local m,x,y=AT.GetQuestTurnInPoint(id,mapID)
        if not m then
            if source=="turn-in" and AT.CaptureCurrentDirectQuestOwner(id,"order",true) then return id,targets,backups end
            m,x,y=liveMovingHandIn(id,mapID,ctx)
            if m then capture(x,y,m,nil,"live-finisher");if targets[1] then targets[1].liveFinisher=true end;return id,targets,backups end
        end
        if m then capture(x,y,m,nil,"resolved-hand-in") end
        -- Only an independently verified same-quest turn-in near the native
        -- destination can back up a hand-in. Never substitute an objective.
        if #targets>0 and not roamingTurnIn(id) and completed(id) and call(Q.IsOnQuest,id)==true
            and call(IsInInstance)~=true and zoneID(m)==m then
            local world,wx,wy=worldPosition(m,x,y)
            if world~=nil then
                for _,mode in ipairs({"observed","verified"}) do
                    local reference=mode=="verified" and "verified" or nil
                    local hit,hx,hy=observedTurnIn(id,m,x,y,reference,true)
                    if hit==m then
                        local w,px,py=worldPosition(m,hx,hy)
                        if w==world and (wx-px)^2+(wy-py)^2<=30*30 then capture(hx,hy,m,backups) end
                    end
                end
                -- A native/canonical position can fall just outside the dry grid at a vendor's feet.
                -- These are independently witnessed interaction positions, never inferred walk links.
                local alt=AT.NQTDB and AT.NQTDB.StationaryHandInApproaches and AT.NQTDB.StationaryHandInApproaches[id]
                local raw=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
                local first=raw and #raw==1 and raw[1]
                if not alt and raw and AT.NQTDB and AT.NQTDB.FactionHandInApproaches then
                    local faction=call(UnitFactionGroup,"player")
                    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or nil
                    local options=AT.NQTDB.FactionHandInApproaches[id]
                    local candidate=side and options and options[side]
                    if candidate then
                        -- Select exactly one published finisher for this side, even when the
                        -- opposite side finishes this quest in another zone. No cross-side pin.
                        local match,count=nil,0
                        for _,r in ipairs(raw) do if r[6]==side then count=count+1;match=r end end
                        if count==1 and match[7]==candidate[7] then alt,first=candidate,match end
                    end
                end
                if alt and first and m==alt[1] and first[1]==m and first[2]==alt[2] and first[3]==alt[3]
                    and first[4]==1 and first[5]==alt[4] and first[6]==alt[5] then
                    local faction=call(UnitFactionGroup,"player")
                    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
                    local bw,bx,by=worldPosition(m,alt[2],alt[3])
                    if side==alt[5] and bw==world and (wx-bx)^2+(wy-by)^2<=16*16 then
                        for _,p in ipairs(alt[6]) do
                            local w,px,py=worldPosition(m,p[1],p[2])
                            if w==world and (wx-px)^2+(wy-py)^2<=16*16 then
                                local before=#backups
                                capture(p[1],p[2],m,backups)
                                -- Keep the exact Jorn turn-in marker, not the nearby dry stand.
                                local exactJorn=(id==907 or id==913) and x==.4483 and y==.5913
                                    or id==882 and x==.4489 and y==.5912
                                    or (id==883 or id==884 or id==885) and x==.4481 and y==.5914
                                if #backups>before and exactJorn and m==1413 and source~="waypoint"
                                   and x==first[2] and y==first[3]
                                   and first[5]==3387 and first[6]==2 and first[7]=="Jorn Skyseer"
                                   and call(IsIndoors)==false and call(IsInInstance)==false
                                   and select(2,call(GetBuildInfo))=="71139" then
                                    backups[#backups].keepTurnInMarker=true
                                end
                            end
                        end
                    end
                end

                -- Serena's hand-in has its own canonical pin, but the same
                -- stationary Darsok as Harpy Lieutenants. The latter has an
                -- observed dry interaction stand; do not invent a terrain edge
                -- from that stand to Serena's off-mesh marker.
                if id==876 and source~="waypoint" and m==1413 and not raw
                    and call(UnitFactionGroup,"player")=="Horde" and call(IsIndoors)==false
                    and call(IsInInstance)==false and select(2,call(GetBuildInfo))=="71139"
                    and AT.IsFactionWalkSegmentSafe then
                    local canon=AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[id]
                    local witness=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[875]
                    local prior=AT.NQTDB and AT.NQTDB.StationaryHandInApproaches
                    local r=canon and #canon==1 and canon[1]
                    local v=witness and #witness==1 and witness[1]
                    local stand=prior and prior[875]
                    local spot=stand and type(stand[6])=="table" and #stand[6]==1 and stand[6][1]
                    if r and v and spot and r[1]==m and r[2]==.5162 and r[3]==.3090
                        and r[4]==1 and r[5]==3449 and r[6]==2 and r[7]=="Darsok Swiftdagger"
                        and v[1]==m and v[4]==1 and v[5]==r[5] and v[6]==r[6] and v[7]==r[7]
                        and stand[1]==m and stand[2]==v[2] and stand[3]==v[3] and stand[4]==v[5] and stand[5]==v[6] then
                        local w,px,py=worldPosition(m,r[2],r[3])
                        local aw,ax,ay=worldPosition(m,spot[1],spot[2])
                        local approach={map=m,x=spot[1],y=spot[2]}
                        if w==world and aw==world and (wx-px)^2+(wy-py)^2<=4^2
                           and (px-ax)^2+(py-ay)^2<=8^2 and (wx-ax)^2+(wy-ay)^2<=10^2
                           and AT.IsFactionWalkSegmentSafe(targets[1],targets[1])
                           and AT.IsFactionWalkSegmentSafe(approach,approach) then
                            local before=#backups
                            capture(spot[1],spot[2],m,backups)
                            if #backups>before then backups[#backups].keepTurnInMarker=true end
                        end
                    end
                end

                -- An exact stationary hand-in can sit in a masked coarse cell.
                -- Use a signed exterior approach and a separately observed
                -- interaction stand; never route onto an ambiguous upper layer.
                local terminals=AT.NQTDB and AT.NQTDB.VerifiedHandInWalkTerminals
                local terminal=terminals and terminals[id]
                if terminal and first and terminal[2]==m and terminal[3]==first[2]
                    and terminal[4]==first[3] and first[1]==m and first[4]==1
                    and terminal[5]==first[5] and terminal[6]==first[6]
                    and call(IsIndoors)==false and call(IsInInstance)==false
                    and select(2,call(GetBuildInfo))==terminal[1] and AT.IsFactionWalkSegmentSafe then
                    local faction=call(UnitFactionGroup,"player")
                    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or nil
                    local bw,bx,by=worldPosition(m,terminal[3],terminal[4])
                    local marker=targets[1]
                    local hops,previous,px,py,total={},nil,nil,nil,0
                    local safe=side and (terminal[6]==0 or terminal[6]==side)
                        and bw==world and (wx-bx)^2+(wy-by)^2<=4^2
                        and AT.IsFactionWalkSegmentSafe(marker,marker)
                    if safe then
                        for _,p in ipairs(terminal[7]) do
                            local w,gx,gy=worldPosition(m,p[1],p[2])
                            local next={map=m,x=p[1],y=p[2]}
                            if w~=world or (wx-gx)^2+(wy-gy)^2>12^2
                                or not AT.IsFactionWalkSegmentSafe(previous or next,next) then safe=false;break end
                            if previous then
                                local d=((gx-px)^2+(gy-py)^2)^.5
                                total=total+d
                                if d<=0 or total>12 then safe=false;break end
                                hops[#hops+1]={point=next,distance=total}
                            else
                                hops.anchor=next
                            end
                            previous,px,py=next,gx,gy
                        end
                    end
                    if safe and hops.anchor and #hops>0 then
                        local count=#backups
                        capture(hops.anchor.x,hops.anchor.y,m,backups)
                        if #backups>count then backups[#backups].handInTail=hops end
                    end
                end
            end
        end
        local first=source=="nearby-turn-in" and focus==id and focusTurnIn and focusTurnIn.firstNativeReady
        if first and (m~=first.map or x~=first.x or y~=first.y) then
            if first.paid then return id,{},nil end
            first=nil
        end
        if first and first.paid then backups=nil end
        return id,targets,backups,nil,nil,first or nil
    end
    local retiredNative,retiredProof
    local function captureNative(x,y,m)
        local chart=m or mapID
        if retiredNative and chart==retiredNative[1] and x==retiredNative[2] and y==retiredNative[3] then return end
        local done,proof=AT.IsCompletedNativeQuestObjectivePoint(id,chart,x,y)
        if done then retiredNative,retiredProof={chart,x,y},proof or retiredProof
        else
            local normalized
            if validID(m) and m~=mapID and m==call(M.GetBestMapForUnit,"player") then
                normalized=AT.ReadCurrentChildObjectivePoint(id,mapID,source,m,x,y)
            end
            if normalized then
                local count=#targets
                capture(normalized.x,normalized.y,normalized.map,nil,"native-child-objective")
                if #targets>count then targets[#targets].nativeChildObjective={map=m,x=x,y=y} end
            else capture(x,y,m,nil,"native-objective") end
        end
    end
    if AT.GetNativeQuestRoutePointForMap then
        local nx,ny=call(AT.GetNativeQuestRoutePointForMap,id,mapID)
        captureNative(nx,ny)
    end
    local dunemaul=runtime.dunemaulScene(id,source,ctx)
    local ox,oy,scopedBlank
    if dunemaul then
        -- Same ordered, existing reader calls. Do not interpret a
        -- fault, opaque result, or malformed return as a clean absence.
        local ok,a,b=pcall(dunemaul.scoped,id,mapID)
        if ok then
            if ordinary(a) then ox=a end
            if ordinary(b) then oy=b end
            scopedBlank=ordinary(a) and a==nil and ordinary(b) and b==nil
        end
    else ox,oy=call(Q.GetNextWaypointForMap,id,mapID) end
    captureNative(ox,oy)
    local waypointMap,x,y,blankPair
    if dunemaul then
        local ok,m,a,b=pcall(dunemaul.general,id)
        if ok then
            if ordinary(m) then waypointMap=m end
            if ordinary(a) then x=a end
            if ordinary(b) then y=b end
            blankPair=scopedBlank and ordinary(m) and m==nil
                and ordinary(a) and a==nil and ordinary(b) and b==nil
        end
    else waypointMap,x,y=call(Q.GetNextWaypoint,id) end
    local riverWork=runtime.verifiedRivergladesWork(id,ctx,waypointMap)
    local riverEvent=runtime.verifiedRivergladesEvent(id,ctx,waypointMap,ox,oy)
    if validID(waypointMap) and not riverWork and not riverEvent then captureNative(x,y,waypointMap) end
    for _, poi in ipairs(ctx.points or {}) do
        if field(poi,"questID")==id and pointOnQuestMap(poi,mapID)
            and field(poi,"isQuestStart")~=true and field(poi,"inProgress")~=false
            and (id~=96067 or mapID~=2548 or runtime.ordinaryRivergladesEventPOI(id,poi)) then
            captureNative(field(poi,"x"),field(poi,"y"))
        end
    end
    -- Distinguish one unambiguous native destination from the previous
    -- objective's observed backup. More than one native point is not an
    -- instruction to stop routing to another still-active target.
    local automaticAuthority=source=="nearby" and #targets==1 and targets[1] or nil
    local into=#targets==0 and targets or backups
    -- Only explicitly tracked quests may use another zone's recorded
    -- objectives. Automatic focus and the ordinary quest display stay local.
    local explicit=source=="hud" or source=="order" or (source=="selected" and id~=ownedSuper)
    local oldA=dunemaul and blankPair and #targets==0 and isType(priorDunemaul,"table")
        and priorDunemaul.map==mapID and runtime.dunemaulPoint(priorDunemaul.x,priorDunemaul.y)
        and runtime.sameDunemaulScene(priorDunemaul.dunemaulSelected,dunemaul) and priorDunemaul or nil
    local nativeA=dunemaul and #targets==1 and waypointMap==mapID and runtime.dunemaulPoint(ox,oy)
        and ox==x and oy==y and targets[1].map==mapID and targets[1].x==ox and targets[1].y==oy and targets[1] or nil
    local credit=(nativeA or oldA) and {} or nil
    local objectPoint=automaticAuthority and id==ownedSuper and automaticAuthority.map==mapID
        and rawequal(Q,C_QuestLog) and rawequal(M,C_Map) and rawequal(S,C_SuperTrack)
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil
        and {x=automaticAuthority.x,y=automaticAuthority.y} or nil
    local staticPoint
    if source=="selected" and id~=ownedSuper and #targets==1 and mapID==1449
        and runtime.stockStaticItemPoints[id] and waypointMap==mapID and xyValid(ox,oy)
        and ox==x and oy==y and targets[1].map==mapID and targets[1].x==x and targets[1].y==y
        and rawequal(Q,C_QuestLog) and rawequal(M,C_Map) and rawequal(S,C_SuperTrack)
        and ordinary(OpenMap) and OpenMap==nil and ordinary(OpenMapAPI) and OpenMapAPI==nil
        and ordinary(MapWiseAPI) and MapWiseAPI==nil then
        local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
        if ordinary(owner) and owner==nil and finite(epoch) then
            staticPoint={quest=id,x=x,y=y,epoch=epoch,rows=runtime.stockStaticItemPoints[id],
                log=Q,maps=M,stock=S,character=AT.char,settings=AT.db,
                scoped=Q.GetNextWaypointForMap,general=Q.GetNextWaypoint,live=Q.GetQuestObjectives}
        end
    end
    local localSpots,offZone
    if riverWork then localSpots,offZone=riverWork,{}
    else localSpots,offZone=AT.GetObservedQuestObjectiveSpots(id,mapID,explicit,false,retiredProof~=nil,retiredProof,true,credit,objectPoint or staticPoint) end
    if staticPoint and staticPoint.object and localSpots and #localSpots==1 then
        targets[1].stockStaticItemPoint=staticPoint
    end
    -- A locally held objective gets point arrival only when the native
    -- destination also matches the sole authored, typed interaction point.
    if objectPoint and objectPoint.matched==1 and localSpots and #localSpots==1 then
        automaticAuthority.exactObjectPoint=true
    end
    if credit and not credit.invalid and credit[5474]==false and credit[12046]==false then
        if nativeA and credit[5472]==false
            and runtime.sameDunemaulScene(dunemaul,runtime.dunemaulScene(id,source,ctx)) then
            nativeA.dunemaulSelected=dunemaul
        elseif not oldA or credit[5472]~=true then oldA=nil end
    else oldA=nil end
    for _,p in ipairs(localSpots or {}) do capture(p[2],p[3],p[1],into,"recorded-objective") end
    if explicit and #(localSpots or {})==0 then
        for _,p in ipairs(nearbyObservedObjectiveSpots(ctx,offZone,seen) or {}) do
            capture(p[2],p[3],p[1],into,"recorded-objective")
        end
    end
    if #targets==0 and #backups==0 then
        local m,x,y=liveQuestMonster(id,mapID,ctx)
        if m then capture(x,y,m,nil,"live-objective");if targets[1] then targets[1].liveObjective=true end end
    end
    local function rank(a,b)
        if a.map~=b.map then
            if a.map==mapID then return true end
            if b.map==mapID then return false end
            return a.map<b.map
        end
        return a.x==b.x and a.y<b.y or a.x<b.x
    end
    table.sort(targets,rank)
    table.sort(backups,rank)
    if oldA and #targets==0 and #backups==0
        and runtime.sameDunemaulScene(dunemaul,runtime.dunemaulScene(id,source,ctx)) then
        return id,targets,backups,automaticAuthority,nil,nil,oldA
    end
    return id,targets,backups,automaticAuthority
end
-- Read-only destination contract for multi-layer consumers. Existing native,
-- documented objective, ready receiver and guide admission checks remain the
-- sole coordinate authorities; a 2-D candidate carries no implicit floor.
do
    local serial,last=0,nil
    local sources={selected=true,watched=true,hud=true,order=true,nearby=true,
        ["nearby-turn-in"]=true,["turn-in"]=true,guide=true,waypoint=true}
    local function copyCandidates(points,approach)
        local list={}
        if type(points)~="table" then return list end
        -- The layered consumer can defer oversized sets instead of quietly
        -- selecting an incomplete subset of the native/catalog destinations.
        if #points>512 then return nil end
        for _,p in ipairs(points) do
            local m,x,y=field(p,"map"),field(p,"x"),field(p,"y")
            if validID(m) and xyValid(x,y) then
                local evidence=field(p,"destinationEvidence")
                if not isType(evidence,"string") then evidence=approach and "recorded-approach" or "existing-route-target" end
                local row={map=m,x=x,y=y,evidence=evidence,approach=approach==true}
                -- Only the existing reciprocal child-objective normalization
                -- is allowed to carry the raw native child chart. A generic
                -- parent projection does not identify a lower layer.
                local child=field(p,"nativeChildObjective")
                local raw,u,v=field(child,"map"),field(child,"x"),field(child,"y")
                if evidence=="native-child-objective" and validID(raw) and xyValid(u,v) then
                    row.nativeChart,row.nativeX,row.nativeY=raw,u,v
                elseif evidence=="native-objective" and field(call(M and M.GetMapInfo,m),"mapType")==5 then
                    row.nativeChart,row.nativeX,row.nativeY=m,x,y
                end
                list[#list+1]=row
            end
        end
        return list
    end
    local function signature(points)
        local out={}
        for _,p in ipairs(points) do
            local raw=p.nativeChart and string.format(":%d:%.17g:%.17g",p.nativeChart,p.nativeX,p.nativeY) or ""
            out[#out+1]=string.format("%d:%.17g:%.17g:%s",p.map,p.x,p.y,p.evidence)..raw
        end
        table.sort(out)
        return table.concat(out,"|")
    end
    local function read(mapID)
        local db,char=AT.db,AT.char
        if not (type(db)=="table" and db.enabled~=false and db.showQuestRoute~=false
            and validID(mapID)) then return end
        local nav=AT.GetWalkingNavigationID or AT.GetQuestNavigationID
        local id,source=call(nav)
        if not (isType(source,"string") and sources[source]
            and (validID(id) or source=="waypoint" and id==-1)) then return end
        local chart=call(M and M.GetBestMapForUnit,"player")
        if not validID(chart) then return end
        local phase=source=="waypoint" and "pin" or source=="guide" and "pickup"
            or AT.IsQuestTurnInNavigation(id) and "turn-in" or "objective"
        local x,y,pinGuard,pinIdentity
        if phase=="pin" then
            local p,guard,key=call(AT.CaptureNavigationWaypointOwner)
            if p and type(guard)=="function" then
                x=copyCandidates({p},false);y={};pinGuard,pinIdentity=guard,key
            else x,y={},{} end
        else
            local q,a,b=call(AT.GetFocusedQuestRouteTargets,mapID)
            if q~=id then return end
            x,y=copyCandidates(a,false),copyCandidates(b,true)
        end
        local currentQuest,currentSource=call(nav)
        local currentPhase=source=="waypoint" and "pin" or source=="guide" and "pickup"
            or AT.IsQuestTurnInNavigation(id) and "turn-in" or "objective"
        if currentQuest~=id or currentSource~=source or currentPhase~=phase
            or db~=AT.db or char~=AT.char or nav~=(AT.GetWalkingNavigationID or AT.GetQuestNavigationID)
            or M~=C_Map or chart~=call(M and M.GetBestMapForUnit,"player") then return end
        return {id=id,source=source,phase=phase,map=mapID,chart=chart,
            candidates=x or {},approaches=y or {},oversize=x==nil or y==nil,
            db=db,char=char,nav=nav,resolve=AT.GetFocusedQuestRouteTargets,
            side=call(UnitFactionGroup,"player"),guid=call(UnitGUID,"player"),
            build=select(2,call(GetBuildInfo)),log=Q,stock=S,maps=M,
            pinGuard=pinGuard,pinIdentity=pinIdentity,
            fingerprint=signature(x or {}).."/"..signature(y or {})}
    end
    local function same(a,b)
        return a and b and a.id==b.id and a.source==b.source and a.phase==b.phase
            and a.map==b.map and a.chart==b.chart and a.db==b.db and a.char==b.char
            and a.nav==b.nav and a.resolve==b.resolve and a.log==b.log and a.stock==b.stock
            and a.maps==b.maps and a.side==b.side and a.guid==b.guid and a.build==b.build
            and a.fingerprint==b.fingerprint and a.oversize==b.oversize
            and a.pinIdentity==b.pinIdentity
    end
    function AT.CaptureActiveNavigationTarget(mapID)
        local r=read(mapID)
        if not same(last,r) or last and last.pinGuard and call(last.pinGuard)~=true then serial=serial+1 end
        last=r
        if not r then return end
        local generation=serial
        local function current()
            if serial~=generation or r.oversize or #r.candidates==0
                or r.log~=C_QuestLog or r.stock~=C_SuperTrack or r.maps~=C_Map
                or r.pinGuard and call(r.pinGuard)~=true then return false end
            local next=read(mapID)
            return serial==generation and same(r,next)
        end
        -- No returned tables expose owner internals or mutate solver inputs.
        -- The closure keeps the private witness even when a caller edits its
        -- candidate copies. A read-only inspection never accepts a quest.
        local function publicList(points)
            local result={}
            for i,p in ipairs(points) do
                result[i]={map=p.map,x=p.x,y=p.y,evidence=p.evidence,approach=p.approach,
                    nativeChart=p.nativeChart,nativeX=p.nativeX,nativeY=p.nativeY}
            end
            return result
        end
        return {id=r.id,source=r.source,phase=r.phase,map=r.map,chart=r.chart,
            candidates=publicList(r.candidates),approaches=publicList(r.approaches),
            requestID=generation,reason=r.oversize and "CANDIDATE_LIMIT" or #r.candidates==0 and "NO_TARGET" or nil,
            current=current}
    end
end

function AT.GetFocusedQuestRoutePoint()
    local focus,source = AT.GetQuestNavigationID()
    if source=="guide" then return AT.GetLevelGuideRoutePoint() end
    if not focus or (source=="selected" and AT.IsConfirmedFailedSelectedQuestRoute(focus,source)) then return end
    if AT.IsQuestTurnInNavigation(focus) then
        return focus, AT.GetQuestTurnInPoint(focus)
    end
    local ctx = mapContext()
    local waypointMap, waypointX, waypointY = call(Q.GetNextWaypoint, focus)
    if ctx then
        local x, y = call(Q.GetNextWaypointForMap, focus, ctx.id)
        if xyValid(x, y) and not AT.IsCompletedNativeQuestObjectivePoint(focus,ctx.id,x,y) then return focus, ctx.id, x, y end
        if waypointMap == ctx.id and xyValid(waypointX, waypointY)
            and not AT.IsCompletedNativeQuestObjectivePoint(focus,waypointMap,waypointX,waypointY) then
            return focus, ctx.id, waypointX, waypointY
        end
        for _, poi in ipairs(ctx.points or {}) do
            if field(poi, "questID") == focus and pointOnQuestMap(poi,ctx.id)
                and field(poi,"isQuestStart")~=true and field(poi,"inProgress")~=false
                and (focus~=96067 or ctx.id~=2548 or runtime.ordinaryRivergladesEventPOI(focus,poi)) then
                x, y = field(poi, "x"), field(poi, "y")
                if xyValid(x, y) and not AT.IsCompletedNativeQuestObjectivePoint(focus,ctx.id,x,y) then return focus, ctx.id, x, y end
            end
        end
    end
    local riverWork=runtime.verifiedRivergladesWork(focus,ctx,waypointMap)
    if riverWork then
        local px,py=mapPlayer(ctx)
        local best,cost
        if xyValid(px,py) then
            for _,p in ipairs(riverWork) do
                local dx,dy=(p[2]-px)*ctx.w,(p[3]-py)*ctx.h
                local d=dx*dx+dy*dy
                if not cost or d<cost then best,cost=p,d end
            end
        end
        if best then return focus,best[1],best[2],best[3],"observed objective area" end
        -- A valid local work receipt cannot give a nearest point without
        -- an ordinary current player position. Suppress metadata fallback.
        return focus,nil,nil,nil,"riverglades-work-unresolved"
    end
    if validID(waypointMap) and xyValid(waypointX, waypointY)
        and not AT.IsCompletedNativeQuestObjectivePoint(focus,waypointMap,waypointX,waypointY)
        and (source~="nearby" and source~="watched" or ctx and zoneID(waypointMap)~=nil and zoneID(waypointMap)==zoneID(ctx.id)) then
        return focus, waypointMap, waypointX, waypointY
    end
    if ctx then
        local px,py=mapPlayer(ctx)
        local best,cost
        if xyValid(px,py) then
            for _,p in ipairs(AT.GetObservedQuestObjectiveSpots(focus,ctx.id,false,false,false,nil,true) or {}) do
                local d=(p[2]-px)^2+(p[3]-py)^2
                if not cost or d<cost then best,cost=p,d end
            end
        end
        if best then return focus,best[1],best[2],best[3],"observed objective area" end
    end
    return focus
end
function AT.GetFocusedQuestID()
    if not runtime.autoWorldAllowed() and not manualHUDQuest and not focusFromOrder then return end
    return focus
end

local function shouldReconcile()
    local db=AT.db
    if not db then return false end
    if runtime.retiredWatch or runtime.oldWatchRestore or runtime.pendingOwnedSuper then return true end
    if db.enabled==false then
        return focus~=nil or manualHUDQuest~=nil or retiringManual~=nil
    end
    local order=AT.char and AT.char.trackingOrder
    return db.autoFocus==true or db.hideCompleted==true or manualHUDQuest~=nil
        or retiringManual~=nil or focus~=nil or (type(order)=="table" and #order>0)
end

local function updateQuestRuntime()
    if not runtime.frame then return end
    local reconcile=not not shouldReconcile()
    local world=runtime.autoWorldAllowed()
    if not world then
        if not runtime.terrainPaused then
            runtime.terrainPaused=true
            queued,runtime.routeDirty,runtime.routeProjectionDirty=nil,nil,nil
            runtime.autoFallback,runtime.autoRank,runtime.autoUnmeasured,runtime.autoAlternate=nil,nil,nil,nil
            runtime.zoneArrival=nil
            if runtime.timer then call(runtime.timer.Cancel,runtime.timer);runtime.timer=nil end
        end
    else runtime.terrainPaused=nil end
    local master=AT.db and AT.db.enabled~=false
    if runtime.reconcile~=reconcile or runtime.master~=master then
        runtime.reconcile,runtime.master=reconcile,master
        for _,event in ipairs(runtime.events) do
            if reconcile and (AT.db.enabled~=false or event=="PLAYER_REGEN_ENABLED"
                or event=="ADDON_RESTRICTION_STATE_CHANGED") then
                call(runtime.frame.RegisterEvent,runtime.frame,event)
            else
                call(runtime.frame.UnregisterEvent,runtime.frame,event)
            end
        end
        if not reconcile then
            queued,runtime.routeDirty=nil,nil
            if runtime.timer then call(runtime.timer.Cancel,runtime.timer);runtime.timer=nil end
        end
    end
    local poll=world and AT.db and AT.db.enabled~=false and AT.db.autoFocus==true
    if not poll and runtime.ticker then
        call(runtime.ticker.Cancel,runtime.ticker);runtime.ticker=nil
    elseif poll and not runtime.ticker and C_Timer and C_Timer.NewTicker then
        runtime.ticker=C_Timer.NewTicker(1.5,function()
            if AT.db and AT.db.enabled~=false and AT.db.autoFocus==true
                and not runtime.pauseFlightCensus() then AT.RefreshQuests() end
        end)
    end
end

local function sameTurnInRoute(a,b)
    return a==b or type(a)=="table" and type(b)=="table" and a[1]==b[1] and a[2]==b[2] and a[3]==b[3]
        and a.liveSight==b.liveSight
end

local function refreshQuests(routeAlreadyHandled,early)
    if running then return end
    updateQuestRuntime()
    if not runtime.autoWorldAllowed() or not shouldReconcile() then return end
    running=true
    local oldFocus,oldRole,oldAutoArea=focus,focusTurnIn,autoFocusArea
    local wasUnmeasured=runtime.autoUnmeasured~=nil
    local perf=AT.PerfBegin and AT.PerfBegin()
    local ok, result=pcall(run,early)
    if perf then AT.PerfEnd("Quest focus",perf) end
    running=nil
    if early and not (ok and result==true) then return false end
    updateQuestRuntime()
    -- A quest can have genuine objective points in two different zones.
    -- The ID/role may stay the same after the renderer drops the old chart.
    local changedChart=focus and oldFocus==focus and validID(oldAutoArea)
        and validID(autoFocusArea) and oldAutoArea~=autoFocusArea
        and AT.db.showQuestRoute~=false and zoneID(autoFocusArea)==autoFocusArea
        and call(IsIndoors)~=true and call(IsInInstance)~=true
    local switched=oldFocus~=focus or not sameTurnInRoute(oldRole,focusTurnIn) or changedChart
        or wasUnmeasured~=(runtime.autoUnmeasured~=nil)
    local changedTarget
    if (runtime.routeDirty or switched) and call(InCombatLockdown)==false then
        local nativePOI=runtime.routeProjectionDirty==true
        runtime.routeDirty,runtime.routeProjectionDirty=nil,nil
        if nativePOI and movingReadyScene(movingReadyHold) then inspectMovingReady(movingReadyHold) end
        local q,source=call(AT.GetWalkingNavigationID or AT.GetQuestNavigationID)
        if q==focus and validID(q) and (source=="nearby" or source=="nearby-turn-in") then
            changedTarget=call(AT.InvalidateAutoQuestRouteTargets,q,source,nativePOI)==true or nil
        end
    end
    local orderedOwner=focusFromOrder and next(runtime.orderClicks) and call(AT.ReadOrderObjectiveFocus,focus) or nil
    local orderedChange=not rawequal(orderedOwner,runtime.lastOrderOwner)
    runtime.lastOrderOwner=orderedOwner
    if routeAlreadyHandled~=true and (switched or changedTarget or orderedChange) then call(AT.RefreshQuestRoute) end
    if not ok and AT.db and AT.db.debug then
        local handler=geterrorhandler and geterrorhandler()
        if handler then handler(result) end
    end
    return true
end

function AT.RefreshQuests(routeAlreadyHandled)
    refreshQuests(routeAlreadyHandled)
end
function AT.RefreshAutoQuestTerrainLifecycle()
    if runtime.frame and runtime.terrainPaused and runtime.autoWorldAllowed(true) then
        AT.RefreshQuests()
    end
end

-- Combat-exit signals are not objective evidence. Only a dirty automatic
-- census already waiting during real lockdown may consume one early commit.
combatResumeScope=function(receipt,locked)
    local db=AT.db
    local order=AT.char and AT.char.trackingOrder
    if not (db and db.enabled and db.autoFocus==true and db.showQuestRoute~=false and AT.char
        and Q and M and S and Q==C_QuestLog and M==C_Map and S==C_SuperTrack and validID(focus)
        and focus==ownedSuper and not focusTurnIn and not focusFromOrder and not manualHUDQuest
        and not retiringManual and not reassertMapQuestOnce and not runtime.autoFallback
        and (order==nil or type(order)=="table" and next(order)==nil)
        and call(InCombatLockdown)==locked) then return end
    local map=call(M.GetBestMapForUnit,"player")
    local side=call(UnitFactionGroup,"player")
    local _,build=call(GetBuildInfo)
    local now=call(GetTime)
    if not (finite(now) and map==autoFocusArea and validID(map) and zoneID(map)==map
        and (side=="Horde" or side=="Alliance")
        and (build=="71139" or build=="71309" or build=="71346")) then return end
    if receipt and not (receipt.quest==focus and receipt.db==db and receipt.owner==AT.char
        and receipt.map==map and receipt.side==side and receipt.build==build and receipt.read==InCombatLockdown
        and now>=receipt.at and now-receipt.at<=.22) then return end
    for _,name in ipairs(splitTrackingElsewhere) do
        if type(S[name])=="function" and call(S[name])~=false then return end
    end
    if not (call(S.IsSuperTrackingQuest)==true and getSuper()==focus and call(IsInInstance)==false
        and call(IsIndoors)==false and call(UnitOnTaxi,"player")==false and call(UnitInVehicle,"player")==false
        and call(IsFlying)==false and call(IsSwimming)==false and call(IsFalling)==false
        and call(UnitIsDeadOrGhost,"player")==false and call(AT.HasPriorityWaypoint)==false
        and not call(AT.GetLevelGuideRoutePoint)) then return end
    if receipt then return true end
    return {quest=focus,db=db,owner=AT.char,map=map,side=side,build=build,at=now,read=InCombatLockdown}
end

local function resumeCombatCensus(id)
    local waiting=queued
    local receipt=waiting and waiting.combat
    if not (receipt and waiting.routine and runtime.routeDirty and ordinary(id) and id==nil
        and call(InCombatLockdown)==false) then return false end
    waiting.combat=false
    if not combatResumeScope(receipt,false) then return false end
    -- Run the already owed scan once before other event callbacks can
    -- request the retired quest. A failed proof leaves its normal timer.
    if refreshQuests(nil,receipt) then
        if queued==waiting then
            local timer=runtime.timer
            queued,runtime.timer=nil,nil
            if timer then call(timer.Cancel,timer) end
        end
        return true
    end
    return false
end

-- Normal outdoor chart arrivals use their own expiring provenance.
-- The map payload can invalidate/describe a transition, never a target.
crossArrivalScene=function(t,released)
    local old,db=t.old,AT.db
    local order=AT.char and AT.char.trackingOrder
    local now=call(GetTime)
    if not (Q and M and S and Q==C_QuestLog and M==C_Map and S==C_SuperTrack
        and old.owner==AT.char and old.settings==db and db and db.enabled==true
        and db.autoFocus==true and db.showQuestRoute~=false
        and (order==nil or type(order)=="table" and next(order)==nil)
        and not focusTurnIn and not focusFromOrder and not manualHUDQuest and not retiringManual
        and not runtime.autoFallback and old.best==M.GetBestMapForUnit and old.info==M.GetMapInfo
        and old.project==M.GetWorldPosFromMapPos and old.inverse==M.GetMapPosFromWorldPos
        and old.general==Q.GetNextWaypoint and old.scoped==Q.GetNextWaypointForMap
        and t.body==UnitPosition and t.position==M.GetPlayerMapPosition and t.poi==Q.GetQuestsOnMap
        and t.track==S.GetSuperTrackedQuestID and finite(now) and now>=t.at and now-t.at<=.30
        and call(M.GetBestMapForUnit,"player")==t.map and call(UnitFactionGroup,"player")==old.side
        and call(Q.IsOnQuest,old.quest)==true and call(Q.ReadyForTurnIn,old.quest)==false
        and not completed(old.quest) and not AT.IsQuestExcluded(old.quest)) then return end
    local _,build=call(GetBuildInfo)
    if build~=old.build then return end
    local info=call(t.old.info,t.map)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if field(info,"mapID")~=t.map or field(info,"mapType")~=zone or field(info,"parentMapID")~=t.parent then return end
    if (Q.IsFailed and call(Q.IsFailed,old.quest)~=false)
        or (Q.IsQuestDisabledForSession and call(Q.IsQuestDisabledForSession,old.quest)~=false) then return end
    if released then
        if focus~=nil or ownedSuper~=nil or ownedWatch~=nil or autoFocusArea~=nil
            or getSuper()~=0 or call(S.IsSuperTrackingQuest)~=false then return end
    elseif focus~=old.quest or ownedSuper~=old.quest or autoFocusArea~=old.map
        or getSuper()~=old.quest or call(S.IsSuperTrackingQuest)~=true then return end
    for _,name in ipairs(splitTrackingElsewhere) do
        local f=rawget(S,name)
        if not ordinary(f) or type(f)=="function" and call(f)~=false then return end
    end
    local function off(fn,...)return call(fn,...)==false end
    return off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying)
        and off(IsFalling) and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player")
        and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
        and off(M.IsCityMap,t.map) and off(M.HasUserWaypoint) and off(AT.HasPriorityWaypoint)
        and not call(AT.GetLevelGuideRoutePoint)
end

crossArrivalRoundTrip=function(t,world,map,x,y,u,v)
    local id,pos=call(t.old.inverse,world,call(CreateVector2D,x,y),map)
    local a,b
    if ordinary(pos) and pos then a,b=call(pos.GetXY,pos) end
    return id==map and xyValid(a,b) and math.abs(a-u)<=.000001 and math.abs(b-v)<=.000001
end

-- Only the already scheduled regular census can be promoted, and only
-- when the paid ready quest is provably no longer held by this character.
payoutCensusScope=function(t)
    local old,db=t.point,AT.db
    local order=AT.char and AT.char.trackingOrder
    local now=call(GetTime)
    if not (Q and M and S and Q==C_QuestLog and M==C_Map and S==C_SuperTrack
        and t.owner==AT.char and t.db==db and db and db.enabled==true
        and db.autoFocus==true and db.showQuestRoute~=false and queued==t.waiting
        and rawequal(old,focusTurnIn) and old.autoRouteOwner==t.owner and old.autoRouteSettings==db
        and autoFocusArea==t.map and focus==t.quest and ownedSuper==t.quest
        and not focusFromOrder and not manualHUDQuest and not retiringManual and not runtime.autoFallback
        and (order==nil or type(order)=="table" and next(order)==nil)
        and call(M.GetBestMapForUnit,"player")==t.map and call(UnitFactionGroup,"player")==t.side
        and call(Q.IsOnQuest,t.quest)==false and call(Q.IsQuestFlaggedCompleted,t.quest)==true
        and not AT.IsQuestExcluded(t.quest)
        and finite(now) and now>=t.at and now-t.at<=.035) then return end
    local _,build=call(GetBuildInfo)
    if build~=t.build then return end
    -- Do not pull forward a clear/re-watch while stock still owns A.
    -- Waiting for its ordinary update avoids resetting a new owner.
    local ok,watch=pcall(Q.GetQuestWatchType,t.quest)
    if not (ok and ordinary(watch) and watch==nil and getSuper()==0
        and call(S.IsSuperTrackingQuest)==false) then return end
    for _,name in ipairs(splitTrackingElsewhere) do
        local f=rawget(S,name)
        if not ordinary(f) or type(f)=="function" and call(f)~=false then return end
    end
    local info=call(M.GetMapInfo,t.map)
    if field(info,"mapID")~=t.map or field(info,"mapType")~=((Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3)
        or (field(info,"parentMapID")~=1414 and field(info,"parentMapID")~=1415) then return end
    local function off(fn,...)return call(fn,...)==false end
    return off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying)
        and off(IsFalling) and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player")
        and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
        and off(M.IsCityMap,t.map) and off(M.HasUserWaypoint) and off(AT.HasPriorityWaypoint)
        and not call(AT.GetLevelGuideRoutePoint)
end

earlyCensusScope=function(t)
    if t.paid then return payoutCensusScope(t) end
    if t.cross then return t.empty and crossArrivalScene(t,true) end
    return combatResumeScope(t,false)
end

local function observeCrossArrival(from,map)
    if not (validID(from) and validID(map) and from~=map) then
        runtime.zoneArrival=nil
        return
    end
    local previous=runtime.zoneArrival
    if previous and previous.old.map==from and previous.map==map then return end -- do not refresh duplicates
    runtime.zoneArrival=nil
    local old=runtime.solvedNativeChart
    if not (old and old.map==from and (old.side=="Alliance" or old.side=="Horde")
        and (old.build=="71139" or old.build=="71309" or old.build=="71346") and old.info) then return end
    local ok,status,id,_,source=pcall(AT.GetQuestRouteStatus)
    if not (ok and ordinary(status) and status=="routed" and validID(id) and id==old.quest
        and ordinary(source) and source=="nearby") then return end
    local a,b=call(old.info,from),call(old.info,map)
    local parent=field(a,"parentMapID")
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not (field(a,"mapID")==from and field(b,"mapID")==map and field(a,"mapType")==zone
        and field(b,"mapType")==zone and (parent==1414 or parent==1415)
        and field(b,"parentMapID")==parent and Q and M and S) then return end
    local t={cross=true,old=old,map=map,parent=parent,at=call(GetTime),body=UnitPosition,
        position=M.GetPlayerMapPosition,poi=Q.GetQuestsOnMap,track=S.GetSuperTrackedQuestID}
    if not (finite(t.at) and crossArrivalScene(t,false)) then return end
    local before,after=worldRect(from),worldRect(map)
    if before and after and before.world==after.world and (after.world==0 or after.world==1)
        and math.max(before.minX,after.minX)<math.min(before.maxX,after.maxX)
        and math.max(before.minY,after.minY)<math.min(before.maxY,after.maxY) then
        t.world=after.world
        runtime.zoneArrival=t
    end
end

local function resumeCrossArrival(id)
    local t=runtime.zoneArrival
    if not (t and t.empty and ordinary(id) and id==nil) then return false end
    runtime.zoneArrival=nil -- consume the first genuine POI once, even when its proof is insufficient
    local waiting=queued
    if not (waiting and waiting==t.waiting and waiting.routine and crossArrivalScene(t,true)) then return false end
    if refreshQuests(nil,t) then
        local ok,status,id,_,source=pcall(AT.GetQuestRouteStatus)
        if ok and ordinary(status) and status=="planning" and validID(id) and id==focus
            and ordinary(source) and source=="nearby" then
            runtime.zoneFirstWalk={quest=id,map=t.map,char=AT.char,db=AT.db}
        end
        if queued==waiting then
            local timer=runtime.timer
            queued,runtime.timer=nil,nil
            if timer then call(timer.Cancel,timer) end
        end
        return true
    end
    return false
end

local function resumePaidCensus(id,xp,money)
    local waiting,old=queued,focusTurnIn
    if not (waiting and waiting.routine and not waiting.paid and old and validID(id) and id==focus
        and validID(autoFocusArea) and old[1]==autoFocusArea and xyValid(old[2],old[3])
        and finite(xp) and xp>=0 and finite(money) and money>=0
        and Q and M and S and call(Q.IsOnQuest,id)==false and call(Q.IsQuestFlaggedCompleted,id)==true) then return end
    local ok,status,quest,__,mode=pcall(AT.GetQuestRouteStatus)
    if not (ok and ordinary(status) and (status=="routed" or status=="arrival") and validID(quest) and quest==id
        and ordinary(mode) and mode=="nearby-turn-in") then return end
    local _,build=call(GetBuildInfo)
    local side=call(UnitFactionGroup,"player")
    if not ((build=="71139" or build=="71309" or build=="71346") and (side=="Alliance" or side=="Horde")) then return end
    local t={paid=true,quest=id,map=autoFocusArea,side=side,build=build,waiting=waiting,point=old,
        owner=AT.char,db=AT.db,old={inverse=M.GetMapPosFromWorldPos},at=call(GetTime)}
    if not payoutCensusScope(t) then return end
    waiting.paid=true
    if refreshQuests(nil,t) then
        if t.next and focusTurnIn and rawequal(focusTurnIn.firstNativeReady,t.next)
            and select(1,AT.GetQuestRouteStatus())=="planning" then
            runtime.zoneFirstWalk={quest=t.next.quest,map=t.map,char=t.owner,db=t.db,first=t.next}
        end
        -- The original timer is retained as the same debounce window.
        -- It is a no-op unless independent native events ask for a fresh
        -- scan; the tagged payout/removal duplicates cannot allocate one.
        waiting.paid=t
        return true
    end
end

local function schedule(delay,playerChartEvent,readyHandoff,orderID)
    if not runtime.autoWorldAllowed() or not shouldReconcile() then return end
    if queued then
        local urgent=queued.routine and validID(orderID) and next(runtime.orderClicks)
            and runtime.orderClicks[AT.GetQuestOrderPosition(orderID)]
        if not (queued.routine and (playerChartEvent or readyHandoff or urgent)) then return end
        if not readyHandoff and not urgent then
            -- Do not let an unrelated buffered log event delay a positively new
            -- player chart. Duplicate map/zone notifications stay coalesced.
            local map=call(M and M.GetBestMapForUnit,"player")
            local area=zoneID(map)
            if not validID(autoFocusArea) or not validID(area) or area==autoFocusArea
                or call(IsIndoors)==true or call(IsInInstance)==true then return end
        end
        local timer=runtime.timer
        queued,runtime.timer=nil,nil
        if timer then call(timer.Cancel,timer) end
    end
    local token={routine=delay~=nil and delay>0}
    queued=token
    local function apply()
        if queued~=token then return end
        if not runtime.autoWorldAllowed() then
            queued,runtime.timer=nil,nil;updateQuestRuntime();return
        end
        if runtime.zoneArrival and runtime.zoneArrival.waiting==token then runtime.zoneArrival=nil end
        queued,runtime.timer=nil,nil
        if not (type(token.paid)=="table" and not token.followup) then AT.RefreshQuests() end
    end
    if C_Timer and C_Timer.NewTimer then runtime.timer=C_Timer.NewTimer(delay or 0,apply)
    elseif C_Timer and C_Timer.After then C_Timer.After(delay or 0,apply)
    else apply() end
end

function AT.ForgetRemovedQuest(id,paid)
    forgetTurnInMap(id)
    if not validID(id) then return end
    local changed
    if paid==true and AT.GetQuestOrderPosition(id) then
        if type(AT.char.trackingOrderPaid)~="table" then AT.char.trackingOrderPaid={} end
        AT.char.trackingOrderPaid[id]=true
        changed=true
    end
    if id==manualHUDQuest then
        retiringManual,manualHUDQuest,manualWasReady,manualFromMap,runtime.stockHUDInk=manualHUDQuest,nil,nil,nil,nil
        changed=true
    end
    if changed and AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
    if changed then orderChanged() end
    schedule(nil,nil,nil,id)
end

-- Inspect the same candidates as auto-focus without changing the active watch.
function AT.ReportRankQuestTurnIns()
    if not Q or not AT.Say then return end
    local ctx,pois,parent,blocked=proximityContext()
    local ids=snapshot()
    for id in pairs(pois) do if activeQuest(id,ids) then ids[id]=true end end
    local lists,budget={},24
    if ctx then lists[ctx.id]=ctx.points or false end
    if parent then lists[parent.id]=parent.list or false end
    local function lookup(map)
        if lists[map]==nil and budget>0 then
            budget=budget-1;lists[map]=call(Q.GetQuestsOnMap,map) or false
        end
        return lists[map]
    end
    local rows={}
    for id in pairs(ids) do
        if activeQuest(id,ids) and completed(id) then
            local d,point,estimated=turnInDistance(id,ctx,pois[id],parent,blocked,lookup)
            rows[#rows+1]={id=id,d=finite(d) and d or math.huge,estimated=estimated,point=point}
        end
    end
    table.sort(rows,function(a,b) if a.d~=b.d then return a.d<b.d end return a.id<b.id end)
    local chosen,source=AT.GetQuestNavigationID()
    AT.Say(("Ready quests: %d | map %s | focus %s (%s)"):format(#rows,ctx and ctx.id or "unknown",chosen or "none",source or "none"))
    for i=1,math.min(10,#rows) do
        local r=rows[i]
        local title=call(Q.GetTitleForQuestID,r.id)
        if not isType(title,"string") then title="Quest" end
        local detail=r.d==math.huge and "no comparable distance"
            or ((r.estimated and "~" or "")..math.floor(math.sqrt(r.d)+.5).." yd")
        if AT.IsQuestExcluded(r.id) then detail=detail.."; excluded" end
        AT.Say(("%s (#%d): %s"):format(title,r.id,detail))
    end
end

-- The signed Stormwind checker is registered by the terrain module.
-- Refresh only after the native loader has positively completed it.
function AT.OnTerrainModuleReady()
    if type(AT.CheckSW71542)=="function" then
        runtime.selectedPaint,runtime.selectedCheck=AT.IsCurrentSelectedSW71542,AT.CheckSW71542
    end
end

function AT.InitQuests()
    if initialized then return end
    runtime.selectedPaint,runtime.selectedCheck=AT.IsCurrentSelectedSW71542,AT.CheckSW71542
    initialized = true
    if type(SlashCmdList)=="table" then
        SLASH_NQTTURNINS1="/nqtturnins"
        SlashCmdList.NQTTURNINS=AT.ReportRankQuestTurnIns
    end
    if type(AT.char) == "table" and validID(AT.char.questFocus) then
        focus = AT.char.questFocus
        ownedWatch = AT.char.questWatchOwned == focus and focus or nil
        ownedSuper = AT.char.questSuperOwned == focus and focus or nil
        focusFromOrder = AT.char.questFocusFromOrder == true and true or nil
        local origin = AT.char.questLastNear
        if type(origin) == "table" and origin.id == focus and validID(origin.zone)
            and finite(origin.world) and finite(origin.x) and finite(origin.y)
            and finite(origin.d2) and origin.d2 >= 0 then
            lastNear = origin
        end
    end
    runtime.frame=CreateFrame("Frame")
    local targetEvents={QUEST_POI_UPDATE=true,QUEST_LOG_UPDATE=true,QUEST_WATCH_UPDATE=true,
        QUEST_COMPLETE=true,QUEST_FINISHED=true,QUEST_ACCEPTED=true,QUEST_TURNED_IN=true,QUEST_REMOVED=true}
    runtime.frame:SetScript("OnEvent",function(_,event,id,newMap,third)
        if not runtime.autoWorldAllowed(true) then
            -- Record actual quest ledger changes without ranking, auto
            -- selection, watch cleanup or native tracking writes.
            updateQuestRuntime()
            if event=="QUEST_TURNED_IN" or event=="QUEST_REMOVED" then
                AT.ForgetRemovedQuest(id,event=="QUEST_TURNED_IN")
            elseif event=="QUEST_ACCEPTED" then
                forgetTurnInMap(id)
                local paid=field(AT.char,"trackingOrderPaid")
                if type(paid)=="table" and validID(id) then paid[id]=nil end
            end
            return
        elseif runtime.terrainPaused then updateQuestRuntime() end
        if not shouldReconcile() then return end
        local db=AT.db
        local autoRoute=db and db.enabled~=false and db.autoFocus==true and db.showQuestRoute~=false
        local paid=queued and queued.paid
        if autoRoute and type(paid)=="table" then
            local order=AT.char and AT.char.trackingOrder
            if validID(id) and id==paid.quest and paid.owner==AT.char and paid.db==db
                and manualHUDQuest~=id and (order==nil or type(order)=="table" and next(order)==nil)
                and (event=="QUEST_REMOVED" and ordinary(newMap) and newMap==false
                    or event=="QUEST_TURNED_IN" and finite(newMap) and newMap>=0 and finite(third) and third>=0)
                and call(Q.IsOnQuest,id)==false and call(Q.IsQuestFlaggedCompleted,id)==true then
                forgetTurnInMap(id)
                return
            end
            -- An untagged log/POI may mean different quest work. Do not
            -- discard it as a duplicate of this one specific payout.
            queued.followup=true
        end
        if event=="USER_WAYPOINT_UPDATED" or event=="PLAYER_REGEN_ENABLED"
            or event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_INDOORS" and call(IsIndoors)==true or not autoRoute then
            runtime.zoneArrival=nil
        elseif event=="PLAYER_MAP_CHANGED" then observeCrossArrival(id,newMap)
        elseif event=="ZONE_CHANGED_NEW_AREA" and runtime.zoneArrival
            and call(M.GetBestMapForUnit,"player")~=runtime.zoneArrival.map then runtime.zoneArrival=nil
        elseif runtime.zoneArrival and validID(id) and id==runtime.zoneArrival.old.quest
            and (event=="QUEST_TURNED_IN" or event=="QUEST_REMOVED" or event=="QUEST_ACCEPTED") then runtime.zoneArrival=nil end
        if autoRoute and event=="PLAYER_REGEN_ENABLED" and resumeCombatCensus(id) then return end
        -- Native objective evidence can change without a super-tracked
        -- ID transition. Read it once after the coalesced focus commit.
        if event=="QUEST_POI_UPDATE" and not autoRoute then return end
        if autoRoute and event=="ZONE_CHANGED_INDOORS" then call(AT.ObserveAutomaticExteriorRoute,id) end
        if autoRoute and targetEvents[event] then runtime.routeDirty=true end
        if autoRoute and event=="QUEST_WATCH_UPDATE" and validID(id) and id==focus
            and (not focusTurnIn or focusTurnIn.awaitingNative and not focusTurnIn[1] and ownedSuper==id)
            and not focusFromOrder and not manualHUDQuest then
            -- Wake only the current objective or a ready role awaiting a
            -- native receiver. Normal quest reconciliation stays debounced.
            call(AT.ObserveQuestWatchRouteUpdate,id)
        end
        if autoRoute and event=="QUEST_POI_UPDATE" then
            runtime.routeProjectionDirty=true
            if resumeCrossArrival(id) then return end
        end
        if (event=="QUEST_TURNED_IN" or event=="QUEST_REMOVED" or event=="QUEST_ACCEPTED")
            and AT.currentExplicitReadyRecipient and AT.currentExplicitReadyRecipient.id==id then
            AT.currentExplicitReadyRecipient=nil
        end
        if event=="QUEST_TURNED_IN" or event=="QUEST_REMOVED" then
            if autoRoute and event=="QUEST_TURNED_IN" and resumePaidCensus(id,newMap,third) then
                -- The ordinary census already reconciled this auto-only
                -- completed departure. Do not enqueue a second scan.
                forgetTurnInMap(id)
            else AT.ForgetRemovedQuest(id,event=="QUEST_TURNED_IN") end
        else
            if event=="QUEST_ACCEPTED" then
                forgetTurnInMap(id)
                local paid=field(AT.char,"trackingOrderPaid")
                if type(paid)=="table" and validID(id) then paid[id]=nil end
            end
            -- The native log can emit a burst of updates per combat or loot
            -- action. Coalesce routine updates into one proximity scan.
            local routine=event=="QUEST_LOG_UPDATE" or event=="QUEST_WATCH_UPDATE" or event=="QUEST_WATCH_LIST_CHANGED"
            -- The final credit invalidates the objective leg, even when the
            -- quest ID stays the same. Advance one waiting routine scan only
            -- after positive readiness for this exact automatically held quest.
            local readyHandoff=autoRoute and (not queued or queued.routine)
                and validID(focus) and validID(autoFocusArea) and not focusTurnIn
                and not focusFromOrder and not manualHUDQuest
                and (event=="QUEST_POI_UPDATE" or event=="QUEST_WATCH_UPDATE" and validID(id) and id==focus)
                and runtime.nativeWatchAllowed() and completed(focus)
            schedule(routine and not readyHandoff and .22 or 0,
                autoRoute and (event=="PLAYER_MAP_CHANGED" or event=="ZONE_CHANGED_NEW_AREA"),readyHandoff,
                event=="QUEST_ACCEPTED" and id)
            if autoRoute and queued and queued.routine and queued.combat==nil and runtime.routeDirty
                and (event=="QUEST_LOG_UPDATE" and ordinary(id) and id==nil
                    or event=="QUEST_WATCH_UPDATE" and validID(id) and id==focus) then
                queued.combat=combatResumeScope(nil,true) or false
            end
            local crossing=runtime.zoneArrival
            if event=="QUEST_LOG_UPDATE" and ordinary(id) and id==nil and crossing and crossing.empty
                and not crossing.waiting and queued and queued.routine then crossing.waiting=queued end
        end
    end)
    runtime.events={
        "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED", "PLAYER_MAP_CHANGED",
        "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
        "QUEST_ACCEPTED", "QUEST_COMPLETE", "QUEST_FINISHED", "QUEST_LOG_UPDATE",
        "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_WATCH_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_POI_UPDATE", "USER_WAYPOINT_UPDATED",
    }
    updateQuestRuntime()
    schedule()
end
