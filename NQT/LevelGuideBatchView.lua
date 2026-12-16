-- Guided local journey. Planning reads native observations; only an explicit
-- Track click can call the existing Level Guide routing helpers.
-- No movement, interaction, or native user-waypoint mutation.
local _, AT=...
local PAGE, CAP=8, 30
local JOURNEY_TOP, JOURNEY_BOTTOM=86,19
local JOURNEY_ROW_TOP, JOURNEY_ROW_HEIGHT, JOURNEY_ROW_STRIDE=198,29,33
local AREA_ROW_TOP, AREA_ROW_HEIGHT, AREA_ROW_STRIDE=79,36,39
local AREA_FOOTER_INSET, AREA_BUTTON_HEIGHT, AREA_FOOTER_GAP=9,21,4
local OUTER_LEFT, OUTER_RIGHT, ROW_INSET=13,17,14
local MAP_OFFSET, MAP_WIDTH, TRACK_OFFSET, TRACK_WIDTH, SKIP_WIDTH=115,41,57,54,52
local tones={
    pick_up={1,.77,.28,"Interface\\GossipFrame\\AvailableQuestIcon"},
    objectives={.50,.79,.93,"Interface\\Icons\\INV_Misc_Map_01"},
    turn_in={.45,.87,.53,"Interface\\GossipFrame\\ActiveQuestIcon"},
    turned_in={.57,.71,.59,"Interface\\Buttons\\UI-CheckBox-Check"},
    skipped={.57,.59,.64,"Interface\\Icons\\INV_Misc_Book_11"},
}
local neutralTone={.75,.72,.63,"Interface\\Icons\\INV_Misc_Book_11"}
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function id(v) return ordinary(v) and type(v)=="number" and v>=1 and v<=2147483647 and v%1==0 end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if ok then
        if not ordinary(a) then a=nil end
        if not ordinary(b) then b=nil end
        if not ordinary(c) then c=nil end
        if not ordinary(d) then d=nil end
        return a,b,c,d
    end
end
local function boolean(v) if v==true then return true elseif v==false then return false end end
local function characterKey()
    local g=read(UnitGUID,"player")
    if type(g)=="string" and g:match("^Player%-%d+%-%x+$") and #g<=96 then return g end
end
local function safeTitle(s)
    return ordinary(s) and type(s)=="string" and s~="" and #s<256 and not s:find("[|%z\1-\31\127]") and s or nil
end
local function logCount(v) return ordinary(v) and type(v)=="number" and v>=0 and v<=512 and v%1==0 end
local function questlogSlots(Q,snapshot)
    local entries,n=read(Q and Q.GetNumQuestLogEntries)
    if not logCount(entries) and not logCount(n) then entries,n=read(_G.GetNumQuestLogEntries) end
    local ceiling=read(Q and Q.GetMaxNumQuestsCanAccept)
    if not id(ceiling) then ceiling=read(Q and Q.GetMaxNumQuests) end
    if not id(ceiling) or ceiling>512 then return end
    -- The first return includes headings. Classic builds sometimes omit
    -- the second return; count only readable, exact quest rows then.
    if not logCount(n) and logCount(entries) then
        local seen={};n=0
        for i=1,entries do
            local row=read(Q and Q.GetInfo,i)
            if type(row)~="table" or not ordinary(row.isHeader) then return end
            if row.isHeader~=true then
                if not id(row.questID) or seen[row.questID] then return end
                seen[row.questID]=true;n=n+1
            end
        end
    end
    if logCount(n) then
        local pending,listed=snapshot and snapshot.pendingLogSlots,snapshot and snapshot.listedQuestCount
        -- Exact disjoint rows can catch up before the aggregate does.
        if logCount(listed) then n=math.max(n,listed) end
        if logCount(pending) and pending>0 and logCount(listed) then
            -- The aggregate may already include pending IDs. Only the exact
            -- listed IDs and unlisted accepted holds are provably disjoint.
            local least=math.max(n,listed+pending)
            if least>=ceiling then return 0 end
            local most=math.max(n,listed)+pending
            if most>=ceiling then return end
            return ceiling-most -- every returned free slot is defensible
        end
        return math.max(0,ceiling-n)
    end
end
AT.GetLevelGuideFreeSlots=questlogSlots
local function dungeonKind(q,place)
    -- The base census has already checked native/catalog classification.
    -- Avoid asking every quest's live tag again on each event.
    if place and (place.kind=="dungeon" or place.kind=="zone") then return place.kind=="dungeon" end
    if read(AT.IsForeverOutdoorQuest,q)==true then return false end
    local exact=read(AT.ForeverDungeonsForQuest,q)
    if type(exact)=="table" and #exact>0 then return true end
    local record=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    local dungeonTag=Enum and Enum.QuestTag and Enum.QuestTag.Dungeon or 81
    local tag=read(C_QuestLog and C_QuestLog.GetQuestTagInfo,q)
    if type(tag)=="table" and ordinary(tag.tagID) and tag.tagID==dungeonTag
        or type(record)=="table" and record[4]==dungeonTag then return true end
end
local function location(r)
    return r and r.currentMap,r and r.currentPlaceID
end
local function hasOffer(q,placeID)
    -- Match Dungeon Browse: an unresolved breadcrumb can be bypassed
    -- by a confirmed named/local or in-person offer, never a bare POI.
    return q and q.confirmed and not q.held and q.status=="Pick up" and q.fits
        and not q.dungeonNeedsPrior and not q.levelingReputationDelay
        and type(q.journeyOffers)=="table" and type(q.journeyOffers[placeID])=="string"
end
local function directLocalOffer(q,placeID)
    if not hasOffer(q,placeID) then return end
    local evidence=q.journeyOffers[placeID]
    if evidence=="carried_item" and id(q.journeyCarriedStartItem) then return "bag" end
    if evidence=="gossip" or evidence=="greeting" or evidence=="detail" then
        local actor=safeTitle(q.journeyLiveOfferActor)
        if actor then return "npc",actor end
    end
end
local function journeyHasDungeonWork(q,status)
    local progress=q and q.journeySplitDungeonProgress
    return status~="objectives" or type(progress)~="table" or progress[q.journeySplitDungeonID]~=false
end
local function gather(w,map,placeID,dungeons,within,dynamic)
    local byID,candidates={},{}
    local hasLocal,outsideHeld,outsidePickup,outsideObjective=false,false,false,false
    local outsideVerified
    for _,p in ipairs(w.result and w.result.places or {}) do
        for _,q in ipairs(p.quests or {}) do
            if id(q.id) then
                local kind=dungeonKind(q.id,p)
                local turnInHere=q.held and q.status=="Turn in" and id(map) and q.journeyTurnInMap==map
                local onMap=turnInHere or not q.journeyReadyElsewhere and
                    (p.id==placeID or q.held and kind==false and id(map)
                        and (q.journeyMap==map or q.journeyLocalObjectiveMap==map))
                local offered=placeID and hasOffer(q,placeID)
                local pending
                local progress=q.journeySplitDungeonProgress
                if kind==true and q.held and q.status=="In log" and type(progress)=="table" then
                    pending=progress[p.id]
                end
                local localAction=not q.journeyFailed and not q.journeyUnavailable and pending~=false and kind~=nil and (not kind or dungeons) and q.confirmed
                    and (q.held and onMap or offered)
                local previous=byID[q.id]
                if not previous or localAction and not previous.localAction
                    or not localAction and not previous.localAction and pending==true and previous.pending~=true then
                    byID[q.id]={q=q,place=p,localAction=localAction,offer=offered and true or false,pending=pending}
                end
                if localAction then
                    hasLocal=true
                    if not within or within[q.id] then candidates[#candidates+1]=q.id end
                    if dynamic and not within and offered and directLocalOffer(q,placeID)=="npc" then
                        outsideVerified=outsideVerified or {}
                        outsideVerified[q.id]=true
                    end
                    if within and within[q.id]==nil then
                        if q.held then
                            outsideHeld=true
                            outsideObjective=outsideObjective or q.status=="In log"
                        elseif offered then
                            outsidePickup=true
                            if directLocalOffer(q,placeID) then
                                outsideVerified=outsideVerified or {}
                                outsideVerified[q.id]=true
                            end
                        end
                    end
                end
            end
        end
    end
    local ids,seen={},{}
    -- Keep hand-ins and current objectives in the plan even if the
    -- separate Browse tabs default to hiding held quests.
    -- The automatic guide must rank the full local offer set before limiting
    -- the visible list. Saved plans still retain their original 30-step cap.
    local scanAll=dynamic and not within and id(map) and type(AT.BuildJourneyRecommendations)=="function"
    local function add(priority)
        for _,q in ipairs(candidates) do
            if not seen[q] and (scanAll or #ids<CAP) and byID[q].q.status==priority then ids[#ids+1]=q;seen[q]=true end
        end
    end
    add("Turn in");add("In log");add("Pick up")
    return byID,ids,hasLocal,outsideHeld,outsidePickup,outsideVerified,outsideObjective
end
local function facts(q,candidate,result,offered)
    if result and result.hiddenQuestIDs and result.hiddenQuestIDs[q] then
        -- A hidden row cannot expose actionable work. Keep only a verified
        -- explicit turn-in for this character, never hide it behind stale UI.
        local ledger=AT.char and AT.char.levelGuideTurnIns
        return {eligible=false,turnedIn=(ledger and ledger[q]==true and read(AT.IsLevelGuideActiveRepeat,q)~=true) or nil}
    end
    local Q=C_QuestLog
    local shown=candidate and candidate.q
    local place=candidate and candidate.place
    local held=boolean(read(Q and Q.IsOnQuest,q))
    -- A freshly enumerated exact log row is stronger than a missing or
    -- stale negative IsOnQuest answer during login, events and reloads.
    if result and result.retiredPending and result.retiredPending[q] then held,offered=false,false
    elseif shown and shown.held then held=true end
    local done=result and result.completed and result.completed[q]
    if done~=true then
        local native=boolean(read(Q and Q.IsQuestFlaggedCompleted,q))
        if native~=nil then done=native end
        if read(_G.IsQuestFlaggedCompleted,q)==true then done=true end
        if AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[q]==true then done=true end
    end
    if held==true and shown and shown.journeyActiveRepeat and read(AT.IsLevelGuideActiveRepeat,q)==true then done=false end
    local failed=held==true and (shown and shown.held and shown.journeyFailed==true
        or read(Q and Q.IsFailed,q)==true)
    local ready
    if held==true and not failed then
        if shown and (shown.journeyLiveIncomplete or shown.levelingPayoutDelay) then ready=false
        elseif read(AT.IsQuestReadyForTurnIn,q)==true or shown and shown.status=="Turn in" then ready=true
        elseif shown and shown.held then ready=false
        else ready=boolean(read(Q and Q.ReadyForTurnIn,q)) end
    end
    local eligible,prerequisite
    local dungeon=dungeonKind(q,place)
    if dungeon==nil then held,ready=nil,nil end
    if read(Q and Q.IsQuestDisabledForSession,q)==true then eligible=false
    elseif offered and shown and held~=true and done~=true and dungeon~=nil then
        held,done,eligible,prerequisite=false,false,true,true -- current exact offer, never a saved record or catalog lead
    end
    return {held=held,ready=ready,failed=failed,turnedIn=done,eligible=eligible,prerequisite=prerequisite,dungeon=dungeon}
end
local stages={
    turned_in="Turned in", skipped="Skipped", dungeon_opt_in="Dungeon opt-in is off",
    turn_in="Turn in", objectives="Do objectives", unknown="Can't verify quest state",
    ineligible="Not eligible in this session", prerequisite="Prerequisite not confirmed",
    waiting_for_materials="Check Wool Cloth", failed="Quest failed; check your log",
    waiting_for_space="Waiting for quest-log space", capacity_unknown="Quest-log space unknown",
    pick_up="Pick up",
}
-- Exact live starter and leveling destination are independent (e.g. a
-- Gadgetzan giver for Zul'Farrak). Catalog leads never become eligible here.
local function bestAreaOffer(q,place,placesByID,localArea)
    -- Prefer a currently verified starter where the player already is.
    -- A dungeon's work area and its alternate pickup charts are distinct.
    if localArea and hasOffer(q,localArea.id) then return localArea end
    if hasOffer(q,place.id) then return place end
    local from
    for who in pairs(type(q.journeyOffers)=="table" and q.journeyOffers or {}) do
        local source=placesByID[who]
        if source and hasOffer(q,who) and (not from or who<from.id) then from=source end
    end
    return from
end
-- Exact native #1654 needs the Deadmines lumber, Shadowfang hammer,
-- and its remaining materials before one outdoor reward can be paid.
local multiDungeonPayout={[1654]=true}
function AT.GetLevelGuideDungeonRewardGate(q,place,status)
    if not (place and place.kind=="dungeon" and q and (status or q.status)=="In log") then return end
    if multiDungeonPayout[q.id] and read(AT.IsLevelGuideDungeonLegDone,q)==true then return "done_here" end
    if multiDungeonPayout[q.id] or read(AT.IsLevelGuideMixedDungeonQuest,q.id)==true then return "mixed" end
    local split=q.journeySplitDungeonProgress
    if split~=nil then
        if split and split[place.id]==false then return "done_here" end
        if not split or split.pending~=1 then return split and "split" or "unknown" end
    end
end
local function sharedDungeonReady(result,currentMap,onlyQuest,forDisplay)
    local places=result and result.places or {}
    local sharedReady={}
    if id(currentMap)
        and read(IsInInstance)==false then
        local seen={}
        for _,p in ipairs(places) do
            if p.kind=="dungeon" and id(p.map) then
                for _,q in ipairs(p.quests or {}) do
                    if (not onlyQuest or q.id==onlyQuest) and id(q.id) and q.confirmed and q.held and q.status=="Turn in"
                        and not q.journeyFailed and not q.journeyUnavailable and q.journeyTurnInMap==currentMap
                        and (forDisplay or not q.lowXP and id(q.exactXP)) then
                        local actor=safeTitle(q.journeyTurnInActor or q.journeyDialogActor)
                        if actor then
                            local earlier=seen[q.id]
                            if not earlier then
                                seen[q.id]={quest=q,place=p,actor=actor}
                            elseif earlier.actor~=actor or not forDisplay and earlier.quest.exactXP~=q.exactXP then
                                earlier.conflict=true
                            elseif earlier.place~=p then earlier.duplicate=true end
                        end
                    end
                end
            end
        end
        for qid,evidence in pairs(seen) do
            if evidence.duplicate and not evidence.conflict then
                local memberships=read(AT.ForeverDungeonsForQuest,qid)
                local state=facts(qid,{q=evidence.quest,place=evidence.place},result,false)
                if type(memberships)=="table" and #memberships>1 and state.held==true
                    and state.ready==true and state.turnedIn==false and state.eligible~=false
                    and (forDisplay or read(C_QuestLog and C_QuestLog.IsQuestTrivial,qid)==false) then
                    sharedReady[qid]=evidence.quest
                end
            end
        end
    end
    return sharedReady
end
function AT.GetLevelGuideSharedReadyRecipient(result,chart,quest,forDisplay)
    local map=location(result)
    -- The player already opened a proven recipient detail. A leveling
    -- recommendation band need not keep allowing new XP recommendations
    -- merely for the same held ready quest to remain actionable outside.
    if map==chart and id(quest) then return sharedDungeonReady(result,map,quest,forDisplay==true)[quest] end
end
local function currentRankingPosition(map)
    local pos=read(C_Map and C_Map.GetPlayerMapPosition,map,"player")
    local x,y=read(function()if pos then return pos:GetXY() end end)
    local w,h=read(C_Map and C_Map.GetMapWorldSize,map)
    local function coord(v) return ordinary(v) and type(v)=="number" and v>=0 and v<=1 end
    -- The native client reports (0,0) while a player chart is loading.
    if coord(x) and coord(y) and (x~=0 or y~=0) and type(w)=="number" and w>0 and w<1000000
        and type(h)=="number" and h>0 and h<1000000 then
        return {x=x,y=y,w=w,h=h,map=map}
    end
end
local function materialApproachNear(target,origin)
    return origin~=nil and target.map==origin.map and type(target.x)=="number" and type(target.y)=="number"
        and ((target.x-origin.x)*origin.w)^2+((target.y-origin.y)*origin.h)^2<=350^2
end
local function pickupProximity(q,place,map,getOrigin)
    if place.kind~="zone" or q.held or q.status~="Pick up" or q.journeyCarriedStartItem
        or type(q.journeyOffers)~="table" or q.journeyOffers["zone:"..map]~="map_offer" then return end
    local point=q.journeyNativePickupPoint
    if type(point)~="table" or point.nativeStart~=true or point.map~=map
        or not (ordinary(point.x) and type(point.x)=="number" and point.x>0 and point.x<1
            and ordinary(point.y) and type(point.y)=="number" and point.y>0 and point.y<1) then return end
    local from=getOrigin()
    if from then
        return {action="pick_up",questID=q.id,map=map,verified=true,
            yards=math.sqrt(((from.x-point.x)*from.w)^2+((from.y-point.y)*from.h)^2)}
    end
end
local function bestAreas(w,dungeons,onlyArea,excluded,heldAtCap,allowOutdoorPayout)
    local build=AT.BuildJourneyRecommendations
    if type(build)~="function" or not w.result or not id(w.result.level) then return {} end
    local capped=w.result.level>=60
    if capped and not heldAtCap then return {} end
    local grayOnly=not capped and heldAtCap=="held"
    local heldOnly=capped or grayOnly
    local currentMap,currentPlace=location(w.result)
    local slots=questlogSlots(C_QuestLog,w.result)
    local places=w.result.places or {}
    local areas,placesByID={},{}
    for _,p in ipairs(places) do placesByID[p.id]=p end
    local localArea=placesByID[currentPlace]
    local localTurnIns=localArea and localArea.kind=="zone" and localArea.map==currentMap
        and w.result.readyTurnInsHere
    local remoteTurnIns=w.result.readyTurnInsElsewhere or {}
    -- A signed live objective override is action geography, not a
    -- reclassification of the quest's atlas row or proof of its payout.
    local localObjectives={}
    if localArea and localArea.kind=="zone" and localArea.map==currentMap then
        for _,place in ipairs(places) do
            if place~=localArea and place.kind=="zone" then
                for _,q in ipairs(place.quests or {}) do
                    if id(q.id) and q.held and q.confirmed and q.status=="In log"
                        and not q.journeyUnavailable and q.journeyLocalObjectiveMap==currentMap then
                        local state=facts(q.id,{q=q,place=place},w.result,false)
                        if state.held==true and state.ready==false and state.turnedIn~=true and state.eligible~=false then
                            localObjectives[q.id]={quest=q,place=place}
                        end
                    end
                end
            end
        end
    end
    local sharedReady=(dungeons or allowOutdoorPayout) and localArea and localArea.kind=="zone" and localArea.map==currentMap
        and sharedDungeonReady(w.result,currentMap) or {}
    local sampled,originX,originY,worldWidth,worldHeight
    local pickupOrigin,seenPickupOrigin
    local function bestPickupOrigin()
        if not seenPickupOrigin then
            seenPickupOrigin=true
            if read(IsInInstance)==false then pickupOrigin=currentRankingPosition(currentMap) end
        end
        return pickupOrigin
    end
    local function valid(v) return ordinary(v) and type(v)=="number" and v>=0 and v<=1 end
    local function nearbyTurnIn(q,place)
        if place~=localArea or place.kind~="zone" or place.map~=currentMap or read(IsInInstance)~=false then return end
        local chart,actor,x,y=read(AT.GetLevelGuideReadyHandoff,q,currentMap,w.result)
        if chart~=currentMap or not safeTitle(actor) or not (valid(x) and valid(y)) or (x==0 and y==0) then return end
        if not sampled then
            sampled=true
            local p=read(C_Map and C_Map.GetPlayerMapPosition,currentMap,"player")
            originX,originY=read(function()if p then return p:GetXY() end end)
            worldWidth,worldHeight=read(C_Map and C_Map.GetMapWorldSize,currentMap)
        end
        if valid(originX) and valid(originY) and (originX~=0 or originY~=0)
            and type(worldWidth)=="number" and worldWidth>0 and worldWidth<1000000
            and type(worldHeight)=="number" and worldHeight>0 and worldHeight<1000000 then
            local yards=math.sqrt(((x-originX)*worldWidth)^2+((y-originY)*worldHeight)^2)
            return {questID=q.id,map=chart,verified=true,yards=yards,x=x,y=y}
        end
    end
    for _,place in ipairs(places) do
        if (not onlyArea or onlyArea.id==place.id and onlyArea.kind==place.kind)
            and id(place.map) and (place.kind=="zone" or place.kind=="dungeon" and dungeons) then
            local quests,signals,sources,lead,recorded={}, {},{},0,{}
            local witnessedPickups=0
            local function add(q,originalPlace)
                if not id(q.id) or q.journeyUnlistedBag or not q.held and q.levelingReputationDelay
                    or q.levelingCentaurPayout and q.status~="In log"
                    or not heldOnly and q.lowXP or excluded and excluded[q.id] then return end
                if grayOnly and (place.kind~="zone" or not q.lowXP) then return end
                if heldOnly and not (q.held and q.status=="In log" and not q.journeyFailed
                    and not q.journeyUnavailable and not q.journeyActiveRepeat) then return end
                -- The recommended band limits new dungeon work, not a
                -- verified XP payment already ready at an outdoor recipient
                -- in this zone. Do not use an estimate or inferred non-gray
                -- state to admit an out-of-band reward.
                local readyAboveBand=not q.fits and place.kind=="dungeon" and id(place.hi)
                    and w.result.level>place.hi and q.held and q.status=="Turn in" and id(q.exactXP)
                    and localArea and localArea.kind=="zone" and localArea.map==currentMap
                    and read(IsInInstance)==false and q.journeyTurnInMap==currentMap
                    and safeTitle(q.journeyTurnInActor or q.journeyDialogActor)
                    and read(C_QuestLog and C_QuestLog.IsQuestTrivial,q.id)==false
                if readyAboveBand then
                    -- Keep the reward under its one real dungeon. An
                    -- alternative instance choice must not double count it.
                    local memberships=read(AT.ForeverDungeonsForQuest,q.id)
                    readyAboveBand=type(memberships)=="table" and #memberships==1
                end
                local exactSharedPayout=place==localArea and sharedReady[q.id]==q
                if q.fits or readyAboveBand or exactSharedPayout or heldOnly then
                    if q.confirmed and (q.held or q.status=="Pick up") then
                        local source=bestAreaOffer(q,place,placesByID,localArea)
                        local observed=facts(q.id,{q=q,place=place},w.result,source~=nil)
                        local pickup=q.status=="Pick up" and observed.held==false and observed.turnedIn==false
                            and observed.eligible==true
                        local held=q.held and observed.held==true and observed.turnedIn~=true and observed.ready~=nil
                            and observed.eligible~=false and (q.fits or grayOnly or (readyAboveBand or exactSharedPayout) and observed.ready==true)
                        if pickup or held then
                            local row={}
                            for k,v in pairs(q) do row[k]=v end
                            if held then row.status=observed.ready and "Turn in" or "In log" end
                            if exactSharedPayout then
                                -- This row is the one proven outdoor cash-in,
                                -- not a recommended run at this player level.
                                row.fits=true
                            end
                            if heldOnly then
                                if not held or observed.ready then return end
                                row.exactXP,row.estimatedXP,row.potential=nil,nil,0
                            end
                            local gate=AT.GetLevelGuideDungeonRewardGate(q,place,row.status)
                            if gate=="done_here" then return end
                            if gate then
                                row.exactXP,row.estimatedXP,row.potential=nil,nil,0
                                row.dungeonXP=gate
                            end
                            if originalPlace then row.exactXP,row.estimatedXP,row.potential=nil,nil,0 end
                            if pickup and source.id~=place.id and not q.journeyCarriedStartItem then row.offerPlaceName=safeTitle(source.name) end
                            quests[#quests+1]=row
                            sources[q.id]={quest=q,offerMap=source and source.map,offerPlaceID=source and source.id,browsePlace=originalPlace}
                            signals[q.id]={eligible=observed.eligible,offer=source~=nil,completed=observed.turnedIn,
                                proximity=held and observed.ready and nearbyTurnIn(q,place)
                                    or pickup and w.journeyStrategy=="quick" and place==localArea
                                        and pickupProximity(q,place,currentMap,bestPickupOrigin) or nil}
                            if pickup and signals[q.id].proximity then witnessedPickups=witnessedPickups+1 end
                        end
                    elseif not heldOnly and q.status=="Recorded start" and not q.confirmed then
                        local observed=facts(q.id,{q=q,place=place},w.result,false)
                        if observed.held~=true and observed.turnedIn==false and observed.eligible~=false
                            and read(C_QuestLog and C_QuestLog.IsQuestTrivial,q.id)~=true then
                            lead=lead+1
                            local giver=q.giver
                            local recovery=q.id==81766 and place.map==1445 and type(giver)=="table"
                                and giver.missiveReplacement==true and read(AT.GetLevelGuideActionText,q)
                            if type(recovery)=="string" and recovery:find("Bartender Lillian",1,true) then
                                recorded[#recorded+1]={id=q.id,name=safeTitle(q.name),action="investigate",
                                    giver="Bartender Lillian",recordedDetail=recovery,actionable=false}
                            elseif place.kind=="zone" and type(giver)=="table" and id(giver.entity)
                                and giver.map==place.map and safeTitle(giver.name) and not giver.displayOnly then
                                recorded[#recorded+1]={id=q.id,name=safeTitle(q.name),action="investigate",
                                    giver=safeTitle(giver.name),actionable=false}
                            end
                        end
                    end
                end
            end
            -- Attribute verified local turn-ins once, without touching the
            -- original Browse category or promoting approximate references.
            if place==localArea then
                for _,q in pairs(localTurnIns or {}) do if not sharedReady[q.id] then add(q) end end
                -- A shared dungeon quest requires work in several places,
                -- but a verified local payout happens once, outside them.
                for _,q in pairs(sharedReady) do add(q) end
                for _,objective in pairs(localObjectives) do add(objective.quest,objective.place) end
            end
            if place.kind=="zone" then
                -- Credit the ready award where it can actually be collected.
                for _,q in pairs(remoteTurnIns) do
                    if q.journeyRankedReadyMap==place.map then add(q) end
                end
            end
            for _,q in ipairs(place.quests or {}) do
                if not sharedReady[q.id] and not localObjectives[q.id] and not (place.kind=="zone"
                    and (remoteTurnIns[q.id] or localTurnIns and localTurnIns[q.id])) then add(q) end
            end
            if AT.GetLevelGuidePaymentWaits and (place.woolPair or place.silkPair) then
                local ready={}
                for _,q in ipairs(quests) do if q.held and q.status=="Turn in" then ready[q.id]=true end end
                local waits=AT.GetLevelGuidePaymentWaits(place,function(q)return ready[q] end)
                for i=#quests,1,-1 do if waits[quests[i].id] then table.remove(quests,i) end end
            end
            if #quests>0 or lead>0 then
                if w.journeyStrategy=="quick" and witnessedPickups<2 then
                    for _,signal in pairs(signals) do
                        if signal.proximity and signal.proximity.action=="pick_up" then signal.proximity=nil end
                    end
                end
                local result=read(build,{places={{id=place.id,map=place.map,kind=place.kind,name=place.name,quests=quests}}},{
                    zoneID=currentMap,placeID=currentPlace,dungeons=dungeons,freeSlots=slots,
                    strategy=w.journeyStrategy,signals=signals,limit=CAP,
                })
                local plan=result and result.zonePlans and result.zonePlans[1]
                local rows=plan and plan.actions or {}
                local byStatus={pick_up=0,objective=0,turn_in=0}
                local mix={kill=0,collect=0,mixed=0,other=0}
                local unknownXP,deferredDungeonXP,deferredOutdoorXP=0,0,0
                for _,q in ipairs(rows) do
                    byStatus[q.action]=byStatus[q.action]+1
                    local nearby=signals[q.id] and signals[q.id].proximity
                    if nearby and nearby.verified and q.action=="turn_in" then
                        q.verifiedNearby=nearby
                    end
                    if q.action~="turn_in" then
                        local kind=mix[q.kindOfWork]~=nil and q.kindOfWork or "other"
                        mix[kind]=mix[kind]+1
                    end
                    if sources[q.id] and sources[q.id].browsePlace then
                        q.outdoorRewardDeferred=true
                        deferredOutdoorXP=deferredOutdoorXP+1
                    elseif q.dungeonXP then deferredDungeonXP=deferredDungeonXP+1
                    elseif q.xpConfidence=="none" then unknownXP=unknownXP+1 end
                end
                areas[#areas+1]={id=place.id,map=place.map,name=safeTitle(place.name) or ("Map "..place.map),kind=place.kind,
                    lo=place.rangeKnown and place.lo,hi=place.rangeKnown and place.hi,
                    score=plan and plan.score or 0,confirmed=#quests,rows=rows,counts=byStatus,mix=mix,leads=lead,
                    verified=plan and plan.verifiedXP or 0,estimated=plan and plan.estimatedXP or 0,
                    unknownXP=unknownXP,deferredDungeonXP=deferredDungeonXP,deferredOutdoorXP=deferredOutdoorXP,
                    here=place.id==currentPlace,blocked=result and result.blocked or {},sources=sources,heldOnly=heldOnly,
                    recorded=recorded}
            end
        end
    end
    table.sort(areas,function(a,b)
        if a.score~=b.score then return a.score>b.score end
        if a.confirmed~=b.confirmed then return a.confirmed>b.confirmed end
        if a.here~=b.here then return a.here end
        if a.leads~=b.leads then return a.leads>b.leads end
        if a.name~=b.name then return a.name<b.name end
        return tostring(a.id)<tostring(b.id)
    end)
    return areas
end
-- Compare actionable outdoor batches on the same level-based scales.
-- Do not interpret no advice as proof of soloability. A generic Group
-- tag offers no basis to say two or three players satisfy a minimum.
local function groupNotice(advice)
    if id(advice) and advice>1 then return ("%d players suggested"):format(advice) end
    if advice==true then return "Group quest; size unknown" end
end
-- Use the same catalog-relative effort measure on both sides only when
-- the usual winner has far better XP reporting. This model is unitless.
-- This is not a gray guess or a missing XP lookup. Only a current,
-- independently confirmed zero belongs here; keep the underlying offer.
local function knownNoXP(row)
    return row.actionable and row.action=="pick_up" and row.xpConfidence=="verified" and row.xp==0
end
-- A genuine offer can still be a poor Auto plan for the player's chosen
-- party. Keep the offer and its XP in Browse, but don't give travel advice
-- when every possibly paying offer was already deferred for this party.
function AT.LevelingPartyDeferredArea(area)
    return area and area.prospects and type(area.preferredCount)=="number"
        and area.confirmed>(area.pickupZero or 0) and area.preferredCount<=(area.preferredZero or 0)
end
local function expeditionEvidence(area)
    local e={offers=0,known=0,unknown=0,zero=0,verified=0,estimated=0,first=0,second=0,third=0}
    for _,row in ipairs(area.rows) do
        if row.actionable and row.action=="pick_up" and not row.partyDeferred and not knownNoXP(row) then
            e.offers=e.offers+1
            if row.xpConfidence=="verified" and (id(row.xp) or row.xp==0) then
                e.known=e.known+1;e.verified=e.verified+row.xp
            elseif row.xpConfidence=="estimate" and id(row.xp) then
                e.known=e.known+1;e.estimated=e.estimated+row.xp
            else e.unknown=e.unknown+1 end
            local q=row.catalogPace
            if q then
                if q>e.first then e.first,e.second,e.third=q,e.first,e.second
                elseif q>e.second then e.second,e.third=q,e.second
                elseif q>e.third then e.third=q end
            end
        elseif knownNoXP(row) and not row.partyDeferred then e.zero=e.zero+1 end
    end
    return e
end
-- Fix a specific asymmetry, not the probability of payment or future
-- eligibility: enough equally practical starts at comparable effort,
-- twice the confirmed scope, and substantially less complete XP data.
-- This is a single comparison against the normal winner, so sorting
-- unaffected zones is transitive and their order stays the same.
local function remedyMissingRewards(candidates)
    local first=candidates[1]
    if not first or first.tier~=2 or not first.area.prospects then return end
    local reference=expeditionEvidence(first.area)
    if reference.offers<1 or reference.first<=0 or reference.known*2<reference.offers then return end
    local width=math.min(3,reference.offers)
    local pace=reference.first+(width>=2 and reference.second or 0)+(width>=3 and reference.third or 0)
    if width>=2 and reference.second<=0 or width>=3 and reference.third<=0 then return end
    local best,selected
    for i=2,#candidates do
        local candidate=candidates[i]
        if candidate.tier~=2 then break end
        if candidate.area.prospects and candidate.area.preferredCount>=math.max(reference.offers*2,reference.offers+3) then
            local e=expeditionEvidence(candidate.area)
            local fairPace=e.first+(width>=2 and e.second or 0)+(width>=3 and e.third or 0)
            if e.offers>=math.max(reference.offers*2,reference.offers+3)
                and e.unknown>=3 and e.third>0 and fairPace>=pace
                and reference.known/reference.offers-e.known/e.offers>=.5
                and (not best or e.offers>best.offers or e.offers==best.offers and fairPace>best.pace) then
                best,selected=e,i;e.pace=fairPace
            end
        end
    end
    if best then
        local picked=table.remove(candidates,selected)
        table.insert(candidates,1,picked)
        picked.area.offerComparison={otherName=first.area.name,otherId=first.area.id,
            confirmed=best.offers,comparedConfirmed=reference.offers,unknown=best.unknown,comparedUnknown=reference.unknown,
            excludesZero=best.zero>0 or reference.zero>0,
            verifiedXP=best.verified,comparedVerifiedXP=reference.verified,
            estimatedXP=best.estimated,comparedEstimatedXP=reference.estimated}
    end
end
-- A recorded clock is not elapsed work. Only an exact independent
-- native pickup and signed contact can participate in this comparison.
local function verifiedTimedPickup(row,source,area,snapshot)
    local stamp=snapshot.levelingOfferIdentity
    local faction=read(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local q=source.quest
    local place=source.offerPlaceID
    local point=q and q.levelingOfferPoints and q.levelingOfferPoints[place]
    if not (id(row.completionWindow) and row.completionWindow<=14400 and not row.crossChartWork
        and snapshot.completed and snapshot.completed[row.id]==false
        and side and stamp and stamp.owner==AT.char and stamp.guid and stamp.guid==characterKey()
        and stamp.faction==faction and stamp.level==snapshot.level and stamp.level==read(UnitLevel,"player")
        and snapshot.rawPlayerMap==read(C_Map and C_Map.GetBestMapForUnit,"player")
        and place==area.id and hasOffer(q,place) and q.journeyOffers[place]=="map_offer"
        and type(point)=="table" and point.map==area.map
        and ordinary(point.x) and type(point.x)=="number" and point.x>0 and point.x<1
        and ordinary(point.y) and type(point.y)=="number" and point.y>0 and point.y<1
        and safeTitle(row.giver)) then return end
    local who,entity=read(AT.MatchLevelGuideMapOfferContact,row.id,area.map,point.x,point.y,side)
    local actor,_,nativeEntity=read(AT.GetLevelGuideOfferActor,q,place)
    return who==row.giver and actor==who and id(entity) and (nativeEntity==nil or nativeEntity==entity)
end
-- This first-action preference is not a new forecast or XP/hour rate.
-- Prefer comparable exact work here when the competing payout requires
-- a documented extra chart after pickup or only documented timed work.
-- Do not require every extra chart to serve the same purpose; ordinary,
-- unknown and estimated work, or a mix with timed-only work, keep their rank.
local function preferCoherentLocalPayout(candidates,snapshot,slots)
    local first=candidates[1]
    local a=first and first.area
    if not (first and first.tier==2 and a.prospects and not a.offerComparison and not a.here
        and a.map~=snapshot.currentMap and id(slots) and id(a.preferredVerified)
        and a.preferredUnknown==0 and a.preferredEstimated==0
        and type(AT.GetLevelingLocalPayoutEvidence)=="function") then return end
    local reported,count,destination,multiple,hasReport,kind,departure=0,0
    local fields,deliveries=0,0
    for _,row in ipairs(a.rows) do
        if row.actionable and not row.partyDeferred and not knownNoXP(row) then
            local source=a.sources[row.id]
            if not (row.action=="pick_up" and row.xpConfidence=="verified" and id(row.xp) and source) then return end
            local d=row.delivery or read(AT.GetLevelingExternalHandIn,a,row,source,snapshot)
            if not d and not row.completionWindow and row.crossChartWork==a.name and safeTitle(row.crossChartWork)
                and id(source.offerMap) and source.offerMap~=a.map and source.offerMap~=snapshot.currentMap
                and source.offerPlaceID=="zone:"..source.offerMap and safeTitle(row.offerPlaceName)
                and kind~="timed" then
                -- The exact signed field assignment already proved a
                -- different work chart. Compare that hurdle without adding an
                -- ETA or making a pickup along the current path less useful.
                fields=fields+1
                kind="field"
                if departure and departure~=row.offerPlaceName then multiple=true end
                departure=row.offerPlaceName
            elseif source.offerMap==a.map and d and id(d.map) and d.map~=a.map and safeTitle(d.area)
                and kind~="timed" then
                deliveries=deliveries+1
                kind="delivery"
                if destination and destination~=d.area then multiple=true end
                destination=d.area
                hasReport=hasReport or d.report
            elseif source.offerMap==a.map and not d and (not kind or kind=="timed")
                and verifiedTimedPickup(row,source,a,snapshot) then
                kind="timed"
            else return end
            reported,count=reported+row.xp,count+1
        end
    end
    if reported~=a.preferredVerified or not id(count) or count~=a.preferredCount-a.preferredZero then return end
    if fields>0 and deliveries>0 then kind="mixed";destination=nil
    elseif kind=="field" then destination=a.name end
    for i=2,#candidates do
        local localArea=candidates[i]
        if localArea.tier~=2 then break end
        if localArea.area.here and localArea.area.map==snapshot.currentMap then
            -- Competitive = at least 80% of the fully reported remote
            -- payout. A clearly larger known reward remains first.
            local xp=localArea.area.preferredVerified
            if id(xp) and 5*xp>=4*reported then
                -- The nearby group exception is only for a signed
                -- extra-chart payout, not for a timed/ordinary rival.
                local proof=read(AT.GetLevelingLocalPayoutEvidence,localArea.area,snapshot,slots,kind=="delivery")
                if proof and proof.reported==xp then
                    local pick=table.remove(candidates,i)
                    table.insert(candidates,1,pick)
                    pick.area.payoutComparison={otherId=a.id,reported=xp,comparedReported=reported,
                        count=proof.count,comparedCount=count,destination=not multiple and destination or nil,report=hasReport or nil,
                        fieldWork=kind=="field" or nil,pickupChart=kind=="field" and not multiple and departure or nil,
                        mixedTravel=kind=="mixed" or nil,fieldCount=kind=="mixed" and fields or nil,
                        deliveryCount=kind=="mixed" and deliveries or nil,
                        timed=kind=="timed" or nil,carriedPreparation=proof.carriedPreparation or nil,nearbyGroup=proof.nearbyGroup}
                end
            end
            break
        end
    end
end
local function rewardGap(snapshot)
    local level=read(UnitLevel,"player")
    local xp,maximum=read(UnitXP,"player"),read(UnitXPMax,"player")
    if id(level) and level==snapshot.level and level<60 and ordinary(xp)
        and type(xp)=="number" and xp>=0 and xp%1==0 and id(maximum) and xp<maximum then
        return maximum-xp
    end
end
-- This exact sequence is a choice for one known standard quest slot,
-- not a lower bound inferred from pending rows or the all-types cap.
local function exactKnownStandardSlots(Q,snapshot,capacity)
    if not id(capacity) or snapshot.pendingLogSlots~=0 then return end
    local cap=read(Q and Q.GetMaxNumQuestsCanAccept)
    local entries,n=read(Q and Q.GetNumQuestLogEntries)
    if not (id(cap) and cap<=64 and logCount(entries) and entries<=128
        and logCount(n) and n==cap-capacity and entries>=n and snapshot.listedQuestCount==n) then return end
    -- XP events can repaint the open Board without a quest-log event.
    -- Reuse this bounded row evidence for that same census only. Use
    -- always reads a fresh census before committing the optional sequence.
    local old=snapshot.levelingOneSlotLog
    if old and old.cap==cap and old.entries==entries and old.count==n then return old.ordinary end
    local witnessed={cap=cap,entries=entries,count=n}
    snapshot.levelingOneSlotLog=witnessed
    local seen,count={},0
    for i=1,entries do
        local row=read(Q and Q.GetInfo,i)
        if type(row)~="table" or not ordinary(row.isHeader) then return end
        if row.isHeader==false then
            local q=row.questID
            if not (id(q) and ordinary(row.isHidden) and row.isHidden==false
                and ordinary(row.isTask) and row.isTask==false and not seen[q]
                and snapshot.listedQuestIDs and snapshot.listedQuestIDs[q]) then return end
            seen[q],count=true,count+1
        elseif row.isHeader~=true then return end
    end
    witnessed.ordinary=count==n
    return witnessed.ordinary
end
do
    local function current(s)
        local stamp=s and s.levelingOfferIdentity
        -- The native map can be absent even in a real current instance.
        -- Matching nil chart fields do not prove an outdoor location.
        return stamp and id(s.currentMap) and stamp.owner==AT.char and stamp.guid and stamp.guid==characterKey()
            and stamp.level==s.level and stamp.level==read(AT.GetLiveLevelGuideLevel)
            and stamp.faction==read(UnitFactionGroup,"player") and stamp.rawMapID==s.rawPlayerMap
            and s.rawPlayerMap==s.currentMap and stamp.rawMapID==read(C_Map and C_Map.GetBestMapForUnit,"player")
            and s.currentPlaceID=="zone:"..s.currentMap and read(IsInInstance)==false
            and read(UnitOnTaxi,"player")==false and read(IsInRaid)==false
    end
    local function inside(witness,s)
        local gap=rewardGap(s)
        local approach=witness.prepared or witness.localContact
        return not not (gap and gap>witness.remotePeak and gap<=witness.localXP
            and (not witness.localContact or id(questlogSlots(C_QuestLog,s)))
            and (not approach or materialApproachNear(approach,currentRankingPosition(s.currentMap))))
    end
    local function clusterChoice(options,s)
        local gap=rewardGap(s)
        for i,choice in ipairs(options) do
            if gap and gap>choice.remotePeak and gap<=choice.localXP then return i end
        end
    end
    function AT.HasLevelingNextLevelRankChange(s,preparedOnly)
        local window=s and s.levelingNextLevelRank
        if not (window and current(s)) then return end
        if window.clusters then
            local slots=questlogSlots(C_QuestLog,s)
            local chosen=id(slots) and slots>=5 and clusterChoice(window.clusters,s) or nil
            return not preparedOnly and chosen~=window.selected
        end
        return (not preparedOnly or window.prepared or window.localContact) and inside(window,s)~=window.applied
    end
    function AT.LevelingSlotRankChanged(s)
        local applied=s and s.levelingSlotRank
        if not (applied and current(s)) then return end
        local Q=C_QuestLog
        local ceiling=read(Q and Q.GetMaxNumQuestsCanAccept)
        local entries,n=read(Q and Q.GetNumQuestLogEntries)
        return not (id(ceiling) and ceiling<=64 and logCount(entries) and entries<=128
            and logCount(n) and n<=entries and n==s.listedQuestCount and ceiling-n==applied.slots)
    end
    function AT.ApplyLevelingSlotRank(candidates,snapshot,slots)
        if not snapshot then return end
        snapshot.levelingSlotRank=nil
        local first=candidates[1]
        local far=first and first.area
        if not (id(slots) and slots<=4 and first and first.tier==2 and far.prospects
            and not far.here and not far.offerComparison and current(snapshot)
            and far.preferredUnknown==0 and far.preferredEstimated==0
            and far.preferredCount-far.preferredZero>slots
            and far.preferredCount-far.preferredZero<=16) then return end
        local Q=C_QuestLog
        if not Q then return end
        local function positivePickup(r,a)
            local src=a.sources[r.id]
            return src and src.offerMap==a.map and r.action=="pick_up" and r.xpConfidence=="verified"
                and id(r.xp) and not (r.groupAdvice or r.materialsReady or r.delivery or r.crossChartWork or r.completionWindow)
        end
        local awards,total={},0
        for _,r in ipairs(far.rows) do
            if r.actionable and not r.partyDeferred and not knownNoXP(r) then
                if not positivePickup(r,far) then return end
                awards[#awards+1]=r.xp
                total=total+r.xp
            end
        end
        if total~=far.preferredVerified or #awards~=far.preferredCount-far.preferredZero then return end
        table.sort(awards,function(a,b)return a>b end)
        -- Even the most optimistic sum for the available number of slots,
        -- without assuming the remote quests are mutually compatible.
        local bound=0
        for i=1,slots do bound=bound+awards[i] end
        for i=2,#candidates do
            local candidate=candidates[i]
            if candidate.tier~=2 then break end
            local near=candidate.area
            if near.here and near.map==snapshot.currentMap then
                if not (near.prospects and near.confirmed==slots and near.preferredCount==slots
                    and near.preferredUnknown==0 and near.preferredEstimated==0 and near.preferredZero==0
                    and id(near.preferredVerified) and near.preferredVerified<total
                    and near.preferredVerified*4>=bound*5 and exactKnownStandardSlots(Q,snapshot,slots)) then return end
                local proof=read(AT.GetLevelingLocalPayoutEvidence,near,snapshot,slots)
                if not (proof and proof.count==slots and proof.reported==near.preferredVerified and not proof.carriedPreparation) then return end
                local chosen,entity,actor={}
                local side=read(UnitFactionGroup,"player")=="Horde" and 2 or 1
                local function stillExact(r)
                    local reward=read(_G.GetQuestLogRewardXP,r.id)
                    if not id(reward) then reward=read(Q.GetQuestRewardXP,r.id) end
                    return reward==r.xp and read(Q.IsOnQuest,r.id)==false
                        and read(Q.IsQuestFlaggedCompleted,r.id)==false
                        and read(Q.IsQuestDisabledForSession,r.id)==false
                        and read(Q.IsQuestTrivial,r.id)==false and read(Q.IsRepeatableQuest,r.id)==false
                        and read(Q.GetRequiredMoney,r.id)==0
                end
                for _,r in ipairs(near.rows) do
                    if r.actionable then
                        if not (positivePickup(r,near) and stillExact(r)) then return end
                        local src=near.sources[r.id]
                        local pt=src.quest.levelingOfferPoints[src.offerPlaceID]
                        local who,which=read(AT.MatchLevelGuideMapOfferContact,r.id,near.map,pt.x,pt.y,side)
                        if not (safeTitle(who) and which and who==r.giver and (not entity or entity==which and actor==who)) then return end
                        entity,actor=which,who
                        chosen[#chosen+1]=r
                    end
                end
                if #chosen~=slots then return end
                local items={}
                for i,r in ipairs(chosen) do
                    for j=1,i-1 do
                        if read(AT.LookupIndependentLevelingSlotPair,r,chosen[j])~=true then return end
                    end
                    if slots>=3 then
                        -- This is a capacity comparison, not a combined
                        -- turn-in. Larger batches cannot assume that two
                        -- quests may consume the same carried materials.
                        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[r.id]
                        if not (def and type(def[10])=="table") then return end
                        for _,o in ipairs(def[10]) do
                            if o[1]==2 then
                                if not id(o[2]) or items[o[2]] and items[o[2]]~=r.id then return end
                                items[o[2]]=r.id
                            end
                        end
                    end
                end
                for _,r in ipairs(far.rows) do
                    if r.actionable and not r.partyDeferred and not knownNoXP(r) and not stillExact(r) then return end
                end
                local evidence={otherId=far.id,slots=slots,actor=actor,localXP=proof.reported,remoteBound=bound}
                snapshot.levelingSlotRank,near.slotComparison=evidence,evidence
                table.remove(candidates,i)
                table.insert(candidates,1,candidate)
                return
            end
        end
    end
    -- A local reported payout and a distant estimate are not equally
    -- certain ways to reach the next level. Keep all offers visible and
    -- compare only a nearby, fully witnessed single local quest.
    local function preferReportedOverEstimate(candidates,s,slots)
        local first=candidates[1]
        local far=first.area
        if not (far.map~=s.currentMap and far.preferredVerified==0 and id(far.preferredEstimated)
            and far.preferredCount>=2 and far.preferredCount<=16 and far.preferredZero==0
            and read(UnitIsDeadOrGhost,"player")==false) then return end
        local Q=C_QuestLog
        if not Q then return end
        local function reward(q)
            local xp=read(_G.GetQuestLogRewardXP,q)
            return id(xp) and xp or read(Q.GetQuestRewardXP,q)
        end
        local function unpaid(q)
            return s.completed and s.completed[q]==false and read(Q.IsOnQuest,q)==false
                and read(Q.IsQuestFlaggedCompleted,q)==false and read(Q.IsQuestDisabledForSession,q)==false
                and read(Q.IsQuestTrivial,q)==false and read(Q.IsRepeatableQuest,q)==false
                and read(Q.IsQuestReplayable,q)==false and read(Q.GetRequiredMoney,q)==0
        end
        local unknown,estimated,offers=0,0,0
        for _,row in ipairs(far.rows) do
            if row.actionable then
                if row.partyDeferred then return end
                local src=far.sources[row.id]
                local q=src and src.quest
                if not (src and src.offerMap==far.map and src.offerPlaceID==far.id
                    and row.action=="pick_up" and row.xpConfidence~="verified" and q and q.eligible==true
                    and not (row.groupAdvice or row.completionWindow or row.delivery or row.crossChartWork
                        or row.fee or row.reputationGoal or row.objectStarter or row.materialsReady
                        or q.levelingNoPayout or q.journeyUnavailable)
                    and hasOffer(q,far.id) and unpaid(row.id) and not id(reward(row.id))) then return end
                offers=offers+1
                if row.xpConfidence=="estimate" and id(row.xp) then estimated=estimated+row.xp
                elseif row.xpConfidence=="none" then unknown=unknown+1 else return end
            end
        end
        if offers~=far.preferredCount or estimated~=far.preferredEstimated or unknown~=far.preferredUnknown then return end
        local bound,option,near=0,nil,nil
        for i=2,#candidates do
            local c=candidates[i]
            if c.tier~=2 then break end
            if c.area.here and c.area.map==s.currentMap and c.area.id==s.currentPlaceID then option,near=i,c.area
            elseif id(c.area.preferredVerified) then bound=math.max(bound,c.area.preferredVerified) end
        end
        if not (near and near.confirmed==1 and near.preferredCount==1 and near.preferredUnknown==0
            and near.preferredEstimated==0 and near.preferredZero==0 and id(near.preferredVerified)
            and near.preferredVerified>bound) then return end
        local row
        for _,r in ipairs(near.rows) do if r.actionable then row=r;break end end
        if not (row and row.action=="pick_up" and row.xpConfidence=="verified" and row.xp==near.preferredVerified
            and not (row.partyDeferred or row.groupAdvice or row.completionWindow or row.delivery or row.crossChartWork
                or row.fee or row.reputationGoal or row.objectStarter or row.materialsReady)
            and unpaid(row.id) and reward(row.id)==row.xp and safeTitle(row.name)) then return end
        local src=near.sources[row.id]
        local q=src and src.quest
        local point=q and q.levelingOfferPoints and q.levelingOfferPoints[near.id]
        if not (src and src.offerMap==near.map and src.offerPlaceID==near.id and q and q.eligible==true
            and hasOffer(q,near.id) and q.journeyOffers[near.id]=="map_offer"
            and type(point)=="table" and point.map==near.map) then return end
        local side=read(UnitFactionGroup,"player")=="Alliance" and 1 or 2
        local actor,entity=read(AT.MatchLevelGuideMapOfferContact,row.id,near.map,point.x,point.y,side)
        if not (safeTitle(actor) and actor==row.giver and id(entity)) then return end
        local proof=read(AT.GetLevelingLocalPayoutEvidence,near,s,slots)
        if not (proof and proof.reported==row.xp and proof.count==1 and not proof.carriedPreparation) then return end
        local witness={otherId=far.id,quest=row.id,questName=row.name,actor=actor,localXP=row.xp,count=1,
            remotePeak=bound,remoteEstimated=estimated,remoteUnknown=unknown,
            localContact={map=near.map,x=point.x,y=point.y}}
        s.levelingNextLevelRank=witness
        witness.applied=inside(witness,s)
        if witness.applied then
            near.nextLevelComparison=witness
            local choice=table.remove(candidates,option)
            table.insert(candidates,1,choice)
        end
    end
    -- Compare the next level, not an ETA, when the higher-total area
    -- mixes ordinary work with signed outside-zone requirements. Give
    -- every unclear reward full credit and assume one extra chart pays
    -- everything tied to that chart, even if the real itinerary cannot.
    local function preferMixedTravelHorizon(candidates,s,slots)
        local far=candidates[1].area
        local Q=C_QuestLog
        if not (Q and id(far.map) and far.map~=s.currentMap and read(UnitIsDeadOrGhost,"player")==false
            and far.preferredCount-far.preferredZero>=3 and far.preferredCount-far.preferredZero<=16
            and far.preferredEstimated==0 and far.preferredUnknown==0 and id(far.preferredVerified)
            and type(s.listedQuestIDs)=="table" and type(s.hiddenQuestIDs)=="table"
            and type(s.pendingAccepted)=="table") then return end
        local field,delivery
        for _,r in ipairs(far.rows) do
            if r.actionable and not r.partyDeferred and not knownNoXP(r) then
                field=field or r.crossChartWork==far.name
                delivery=delivery or r.delivery~=nil
                if field and delivery then break end
            end
        end
        -- Ordinary rankings must not cause a fresh by-ID reward or map
        -- read. This path is only for already marked mixed itineraries.
        if not (field and delivery) then return end
        local function stillExact(r,src)
            local q=src and src.quest
            local xp=read(_G.GetQuestLogRewardXP,r.id)
            if not id(xp) then xp=read(Q.GetQuestRewardXP,r.id) end
            return q and q.confirmed and q.eligible==true and not (q.held or q.locked or q.journeyUnavailable)
                and s.completed and s.completed[r.id]==false and not (s.listedQuestIDs[r.id]
                    or s.hiddenQuestIDs[r.id] or s.pendingAccepted[r.id] or AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[r.id])
                and r.action=="pick_up" and r.xpConfidence=="verified" and id(r.xp) and xp==r.xp
                and not (r.completionWindow or r.groupAdvice or r.partyDeferred or r.fee or r.reputationGoal or r.objectStarter)
                and id(src.offerMap) and src.offerPlaceID=="zone:"..src.offerMap
                and q.journeyOffers and q.journeyOffers[src.offerPlaceID]=="map_offer"
                and read(Q.IsOnQuest,r.id)==false and read(Q.IsQuestFlaggedCompleted,r.id)==false
                and read(Q.IsQuestDisabledForSession,r.id)==false and read(Q.IsQuestTrivial,r.id)==false
                and read(Q.IsRepeatableQuest,r.id)==false and read(Q.IsQuestReplayable,r.id)==false
                and read(Q.GetRequiredMoney,r.id)==0
        end
        local function needsFieldWork(idq)
            local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[idq]
            local objectives=def and def[10]
            if type(objectives)~="table" or #objectives<1 or #objectives>8 then return end
            local need
            for _,o in ipairs(objectives) do
                if o[1]==1 then need=true
                elseif o[1]==2 and id(o[2]) and id(o[3]) then
                    -- The pickup census may precede the bag event. If the
                    -- objective can be satisfied from carried stock now,
                    -- give its full XP the optimistic (not extra) credit.
                    local carried=read(C_Item and C_Item.GetItemCount,o[2],false,false,false,false)
                    if not (ordinary(carried) and type(carried)=="number" and carried>=0
                        and carried<=2147483647 and carried%1==0) then return end
                    if carried<o[3] then need=true end
                else return end
            end
            return need
        end
        local base,total,n,groups,largest,fields,deliveries,ordinaryCount=0,0,0,0,0,0,0,0
        local extra={}
        for _,r in ipairs(far.rows) do
            if r.actionable and not r.partyDeferred and not knownNoXP(r) then
                local src=far.sources[r.id]
                if not stillExact(r,src) or src.offerMap==s.currentMap then return end
                local d=r.delivery
                local other,kind
                if not d and src.offerMap~=far.map and r.crossChartWork==far.name and safeTitle(r.offerPlaceName)
                    and needsFieldWork(r.id) then
                    other,kind=src.offerMap,"field"
                elseif d and src.offerMap==far.map and id(d.map) and d.map~=far.map and safeTitle(d.area) then
                    other,kind=d.map,"delivery"
                end
                local chart=other and read(C_Map and C_Map.GetMapInfo,other)
                -- Normalize for comparison only. Unreadable charts and
                -- overlaps with today's chart give no distinct-leg proof.
                if other and other~=s.currentMap and type(chart)=="table" and ordinary(chart.mapType)
                    and chart.mapType==3 and ordinary(chart.mapID) and chart.mapID==other then
                    if not extra[other] then groups=groups+1 end
                    extra[other]=(extra[other] or 0)+r.xp
                    largest=math.max(largest,extra[other])
                    if kind=="field" then fields=fields+1 else deliveries=deliveries+1 end
                else
                    base,ordinaryCount=base+r.xp,ordinaryCount+1
                end
                total,n=total+r.xp,n+1
            end
        end
        if ordinaryCount==0 or groups<2 or fields==0 or deliveries==0 or total~=far.preferredVerified
            or n~=far.preferredCount-far.preferredZero then return end
        local optimistic,near,at=base+largest
        local baselineBound=optimistic
        for i=2,#candidates do
            local c=candidates[i]
            if c.tier~=2 then break end
            local a=c.area
            if a.here and a.map==s.currentMap and a.id==s.currentPlaceID then near,at=a,i
            else
                -- Don't steal the recommendation from a separate plan
                -- that may already pay this much without the extra work.
                if a.preferredEstimated~=0 or a.preferredUnknown~=0 then return end
                if id(a.preferredVerified) then optimistic=math.max(optimistic,a.preferredVerified) end
            end
        end
        if not (near and near.confirmed==1 and near.preferredCount==1 and near.preferredZero==0
            and near.preferredEstimated==0 and near.preferredUnknown==0 and id(near.preferredVerified)
            and near.preferredVerified>optimistic and near.preferredVerified<total
            and 5*near.preferredVerified>=4*total) then return end
        local row
        for _,r in ipairs(near.rows) do if r.actionable then row=r;break end end
        local source=row and near.sources[row.id]
        if not (row and source and source.offerMap==near.map and stillExact(row,source)
            and not (row.crossChartWork or row.delivery or row.materialsReady)
            and safeTitle(row.name)) then return end
        local pt=source.quest.levelingOfferPoints and source.quest.levelingOfferPoints[near.id]
        if not (type(pt)=="table" and ordinary(pt.x) and ordinary(pt.y) and type(pt.x)=="number"
            and pt.x>0 and pt.x<1 and type(pt.y)=="number" and pt.y>0 and pt.y<1) then return end
        local side=read(UnitFactionGroup,"player")=="Alliance" and 1 or 2
        local actor,npc=read(AT.MatchLevelGuideMapOfferContact,row.id,near.map,pt.x,pt.y,side)
        local proof=read(AT.GetLevelingLocalPayoutEvidence,near,s,slots)
        if not (safeTitle(actor) and id(npc) and row.giver==actor and proof and proof.count==1
            and not proof.carriedPreparation and proof.reported==row.xp and row.xp==near.preferredVerified) then return end
        local window={mixedHorizon=true,otherId=far.id,quest=row.id,questName=row.name,actor=actor,
            count=1,localXP=row.xp,remoteXP=total,remotePeak=optimistic,singleChartBound=baselineBound,
            fieldCount=fields,deliveryCount=deliveries,localContact={map=near.map,x=pt.x,y=pt.y}}
        window.applied=inside(window,s)
        s.levelingNextLevelRank=window
        if window.applied then
            near.nextLevelComparison=window
            local selected=table.remove(candidates,at)
            table.insert(candidates,1,selected)
        end
        return true
    end
    -- The one-quest payout does not disappear when another, independent
    -- local offer becomes available. This is a first-reward comparison,
    -- not an efficiency estimate or a replacement for a true multi-quest
    -- course. Use it only where the whole-zone comparison cannot run.
    local function independentNearbyHandIn(candidates,at,s,slots,awards,remoteXP)
        local near,far=candidates[at].area,candidates[1].area
        local Q=C_QuestLog
        if not (Q and slots>=5 and #awards==2 and near.here and near.map==s.currentMap
            and near.id==s.currentPlaceID and near.confirmed>=2 and near.confirmed<=8
            and near.preferredCount==near.confirmed and near.preferredZero==0
            and near.preferredEstimated==0 and near.preferredUnknown==0
            and id(near.preferredVerified) and near.preferredVerified<remoteXP
            and type(s.completed)=="table" and type(s.listedQuestIDs)=="table"
            and type(s.hiddenQuestIDs)=="table" and type(s.pendingAccepted)=="table"
            and read(UnitIsDeadOrGhost,"player")==false) then return end
        local bound=awards[1] -- credit either remote quest without committing to a trip
        for i=2,#candidates do
            local c=candidates[i]
            if c.tier~=2 then break end
            if i~=at then
                local a=c.area
                -- Optimistic for a serious third choice: give it all
                -- reported payouts, or defer if its reward is unresolved.
                if a.preferredEstimated~=0 or a.preferredUnknown~=0 then return end
                bound=math.max(bound,a.preferredVerified)
            end
        end
        local faction=read(UnitFactionGroup,"player")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2
        if not side then return end
        local function live(a,r)
            local src=a.sources[r.id]
            local q=src and src.quest
            local p=q and q.levelingOfferPoints and q.levelingOfferPoints[a.id]
            local xp=read(_G.GetQuestLogRewardXP,r.id)
            if not id(xp) then xp=read(Q.GetQuestRewardXP,r.id) end
            if not (src and src.offerMap==a.map and src.offerPlaceID==a.id and q and q.eligible==true
                and hasOffer(q,a.id) and q.journeyOffers[a.id]=="map_offer"
                and type(p)=="table" and p.map==a.map and r.xpConfidence=="verified" and id(r.xp) and xp==r.xp
                and not (r.groupAdvice or r.completionWindow or r.delivery or r.crossChartWork
                    or r.fee or r.reputationGoal or r.objectStarter or r.materialsReady or q.journeyUnavailable
                    or q.locked or s.listedQuestIDs[r.id] or s.hiddenQuestIDs[r.id] or s.pendingAccepted[r.id])
                and s.completed[r.id]==false and read(Q.IsOnQuest,r.id)==false
                and read(Q.IsQuestFlaggedCompleted,r.id)==false and read(Q.IsQuestDisabledForSession,r.id)==false
                and read(Q.IsQuestTrivial,r.id)==false and read(Q.IsFailed,r.id)==false
                and read(Q.IsRepeatableQuest,r.id)==false and read(Q.IsQuestReplayable,r.id)==false
                and read(Q.GetRequiredMoney,r.id)==0) then return end
            local actor,npc=read(AT.MatchLevelGuideMapOfferContact,r.id,a.map,p.x,p.y,side)
            if safeTitle(actor) and actor==r.giver and id(npc) then
                return {map=a.map,x=p.x,y=p.y,npc=npc,actor=actor}
            end
        end
        local rows,sum={},0
        for _,r in ipairs(near.rows) do
            if not r.actionable then break end -- later rows are scout leads
            local p=live(near,r)
            if not p then return end
            rows[#rows+1]={row=r,point=p}
            sum=sum+r.xp
        end
        if #rows~=near.confirmed or sum~=near.preferredVerified then return end
        local pos=currentRankingPosition(near.map)
        local best
        for _,member in ipairs(rows) do
            local r,p=member.row,member.point
            if r.xp>bound then
                local separate=true
                for _,other in ipairs(rows) do
                    if other~=member and read(AT.LookupIndependentLevelingSlotPair,r,other.row)~=true then
                        separate=false;break
                    end
                end
                local scoped={id=near.id,kind="zone",map=near.map,here=true,rows={r},sources=near.sources,
                    preferredVerified=r.xp,preferredEstimated=0,preferredUnknown=0,preferredCount=1,preferredZero=0}
                local proof=separate and read(AT.GetLevelingLocalPayoutEvidence,scoped,s,slots)
                if proof and proof.reported==r.xp and proof.count==1 and not proof.carriedPreparation then
                    local here=materialApproachNear(p,pos)
                    if not best or here and not best.here or here==best.here and (r.xp>best.row.xp
                        or r.xp==best.row.xp and r.id<best.row.id) then
                        best={row=r,point=p,here=here}
                    end
                end
            end
        end
        if not best then return end
        for _,r in ipairs(far.rows) do
            if r.actionable and not r.partyDeferred and not knownNoXP(r) and not live(far,r) then return end
        end
        local r,p=best.row,best.point
        local witness={independentSingle=true,otherId=far.id,quest=r.id,questName=r.name,actor=p.actor,npc=p.npc,
            ids={r.id},count=1,localXP=r.xp,remotePeak=bound,remoteXP=remoteXP,localContact=p}
        witness.applied=inside(witness,s)
        s.levelingNextLevelRank=witness
        if witness.applied then
            near.nextLevelComparison=witness
            table.insert(candidates,1,table.remove(candidates,at))
        end
    end
    function AT.ApplyLevelingNextLevelRank(candidates,snapshot,slots)
        if not snapshot then return end
        snapshot.levelingNextLevelRank=nil
        local first=candidates[1]
        local far=first and first.area
        if not (current(snapshot) and id(slots) and first and first.tier==2
            and far.prospects and not far.here and not far.offerComparison) then return end
        if far.preferredVerified==0 and id(far.preferredEstimated) then
            return preferReportedOverEstimate(candidates,snapshot,slots)
        end
        if not (far.preferredUnknown==0 and far.preferredEstimated==0 and far.preferredCount-far.preferredZero>=2
            and far.preferredCount-far.preferredZero<=16) then return end
        if preferMixedTravelHorizon(candidates,snapshot,slots) then return end
        local Q=C_QuestLog
        if not Q then return end
        local awards,total,count={},0,0
        for _,r in ipairs(far.rows) do
            if r.actionable and not r.partyDeferred and not knownNoXP(r) then
                local source=far.sources[r.id]
                if not (source and source.offerMap==far.map and far.map~=snapshot.currentMap
                    and r.action=="pick_up" and r.xpConfidence=="verified" and id(r.xp)
                    and not (r.completionWindow or r.delivery or r.crossChartWork or r.groupAdvice)) then return end
                awards[#awards+1]=r.xp
                total,count=total+r.xp,count+1
            end
        end
        if total~=far.preferredVerified or count~=far.preferredCount-far.preferredZero then return end
        table.sort(awards,function(a,b)return a>b end)
        for i=2,#candidates do
            local candidate=candidates[i]
            if candidate.tier~=2 then break end
            local near=candidate.area
            if near.here and near.map==snapshot.currentMap then
                -- One verified local course can coexist with other local
                -- contacts. Compare only that complete course, never
                -- borrow XP or prerequisites from another pickup.
                if slots>=5 and near.confirmed>=3 and near.confirmed<=16 and count>=3
                    and total>near.preferredVerified and exactKnownStandardSlots(Q,snapshot,slots) then
                    local clusters=read(AT.GetLevelingIndependentLocalCourses,near,snapshot,math.min(4,count-1),slots)
                    if clusters then
                        local choices={}
                        for _,c in ipairs(clusters) do
                            local bound=math.max(0,c.localXP-c.least)
                            local optimistic=0
                            for j=1,c.count do optimistic=optimistic+awards[j] end
                            c.remotePeak=math.max(bound,optimistic)
                            if c.localXP>c.remotePeak and c.localXP<total then choices[#choices+1]=c end
                        end
                        if #choices>0 then
                            for _,r in ipairs(far.rows) do
                                if r.actionable and not r.partyDeferred and not knownNoXP(r) then
                                    local live=read(_G.GetQuestLogRewardXP,r.id)
                                    if not id(live) then live=read(Q.GetQuestRewardXP,r.id) end
                                    if not (live==r.xp and read(Q.IsOnQuest,r.id)==false
                                        and read(Q.IsQuestFlaggedCompleted,r.id)==false and read(Q.IsQuestDisabledForSession,r.id)==false
                                        and read(Q.IsQuestTrivial,r.id)==false and read(Q.IsRepeatableQuest,r.id)==false
                                        and read(Q.GetRequiredMoney,r.id)==0) then return end
                                end
                            end
                            local chosen=clusterChoice(choices,snapshot)
                            snapshot.levelingNextLevelRank={clusters=choices,selected=chosen}
                            if chosen then
                                local c=choices[chosen]
                                c.otherId,c.remoteXP=far.id,total
                                near.nextLevelComparison=c
                                table.remove(candidates,i)
                                table.insert(candidates,1,candidate)
                            end
                            return
                        end
                    end
                end
                -- This is a first-level choice, not a replacement for
                -- the larger complete-zone forecast. Only compare bounded
                -- same-contact courses with space, apart from slot ranking.
                local n=near.confirmed
                local course=n>=2 and n<=4 and count>n and slots>=5
                if n~=1 and not course then
                    independentNearbyHandIn(candidates,i,snapshot,slots,awards,total)
                    return
                end
                local bound=0
                for j=1,n do bound=bound+awards[j] end
                if not (near.prospects and near.preferredCount==n
                    and near.preferredEstimated==0 and near.preferredUnknown==0
                    and near.preferredZero==0 and id(near.preferredVerified)
                    and near.preferredVerified>bound and near.preferredVerified<total) then return end
                local rows,prepared={}
                for _,r in ipairs(near.rows) do
                    if r.actionable then
                        if not (r.action=="pick_up" and safeTitle(r.name) and id(r.id)
                            and id(r.xp) and r.xpConfidence=="verified"
                            and not (r.groupAdvice or r.completionWindow or r.delivery or r.crossChartWork)
                            and read(Q.IsOnQuest,r.id)==false and read(Q.IsQuestFlaggedCompleted,r.id)==false
                            and read(Q.IsQuestDisabledForSession,r.id)==false and read(Q.IsQuestTrivial,r.id)==false
                            and read(Q.IsRepeatableQuest,r.id)==false and read(Q.GetRequiredMoney,r.id)==0) then return end
                        if r.materialsReady then
                            -- One signed, nearby contact can replace an
                            -- already-travel-requiring first level plan.
                            -- Re-read carried stock and the exact shared
                            -- starter/recipient; credit and payment are
                            -- still unproven before accepting.
                            local src=near.sources[r.id]
                            local q=src and src.quest
                            if not (n==1 and src and src.offerMap==near.map and src.offerPlaceID==near.id
                                and q and q.journeyOffers and q.journeyOffers[near.id]=="map_offer"
                                and read(Q.IsQuestReplayable,r.id)~=true
                                and read(UnitIsDeadOrGhost,"player")==false) then return end
                            local p=read(AT.GetLevelingMaterialPrep,q,near,snapshot,{})
                            if not (p and p.map==near.map and id(p.entity) and safeTitle(p.actor)
                                and p.actor==r.giver and p.actor==r.materialsReady.actor and p.entity==r.materialsReady.entity
                                and p.x==r.materialsReady.x and p.y==r.materialsReady.y and safeTitle(p.list)) then return end
                            prepared=p
                        end
                        rows[#rows+1]=r
                    end
                end
                if #rows~=n then return end
                local proof=read(AT.GetLevelingLocalPayoutEvidence,near,snapshot,slots)
                if not (proof and proof.count==n and proof.reported==near.preferredVerified
                    and (not proof.carriedPreparation or prepared)) then return end
                local row,peer,actor=rows[1],rows[2]
                local titles
                if course then
                    if not exactKnownStandardSlots(Q,snapshot,slots) then return end
                    actor=read(AT.GetLevelingLocalLevelCourse,near,rows,snapshot)
                    if not actor then return end
                    -- The recommendation is for a complete course. Do not
                    -- advertise n stops when a smaller subset can already pay.
                    local least=rows[1].xp
                    titles={}
                    for _,step in ipairs(rows) do
                        least=math.min(least,step.xp)
                        titles[#titles+1]=step.name
                    end
                    bound=math.max(bound,proof.reported-least)
                end
                local witness={otherId=far.id,quest=row.id,questName=row.name,localXP=proof.reported,
                    remotePeak=bound,remoteXP=total,count=n,peer=peer and peer.id,peerName=peer and peer.name,
                    actor=prepared and prepared.actor or actor,titles=titles,prepared=prepared}
                snapshot.levelingNextLevelRank=witness
                witness.applied=inside(witness,snapshot)
                if witness.applied then
                    local function stillExact(r)
                        local value=read(_G.GetQuestLogRewardXP,r.id)
                        if not id(value) then value=read(Q.GetQuestRewardXP,r.id) end
                        return value==r.xp and read(Q.IsOnQuest,r.id)==false
                            and read(Q.IsQuestFlaggedCompleted,r.id)==false
                            and read(Q.IsQuestDisabledForSession,r.id)==false
                            and read(Q.IsQuestTrivial,r.id)==false
                    end
                    for _,step in ipairs(rows) do
                        if not stillExact(step) then snapshot.levelingNextLevelRank=nil;return end
                    end
                    for _,r in ipairs(far.rows) do
                        if r.actionable and not r.partyDeferred and not knownNoXP(r) and not stillExact(r) then
                            snapshot.levelingNextLevelRank=nil;return
                        end
                    end
                    near.nextLevelComparison=witness
                    table.remove(candidates,i)
                    table.insert(candidates,1,candidate)
                end
                return
            end
        end
    end
end
-- Estimated rewards are useful, but never shown as verified or as XP/hour.
function AT.RankJourneyLevelingZones(areas,level,preferNearby,snapshot,slots)
    if snapshot then snapshot.levelingSameChartCompare=nil end
    if not id(level) or level>=60 then return {} end
    local candidates={}
    local levelXP=AT.NQTDB and AT.NQTDB.GuideLevelXP and AT.NQTDB.GuideLevelXP[level]
    -- Ranking-only anchors. No fabricated reward or XP threshold is displayed.
    local xpAnchor=type(levelXP)=="number" and levelXP>0 and math.max(1,levelXP*.075)
        or (100+2.8*level*level)
    local workAnchor=18+level*.44
    for _,a in ipairs(areas or {}) do
        a.offerComparison,a.payoutComparison,a.nextLevelComparison,a.slotComparison=nil,nil,nil,nil
        local n=a.kind=="zone" and #(a.rows or {}) or 0
        if n>0 then
            -- Actual offers and historical leads are different decisions.
            -- A conditional payout cannot make other confirmed stops look
            -- more rewarding. Scout-only areas stay visible after real starts.
            local confirmed=a.prospects and a.confirmed>0
            -- Available to accept and capable of contributing leveling XP
            -- are distinct. Verified zero remains visible but isn't XP work.
            local all=confirmed and math.max(0,a.confirmed-(a.pickupZero or 0))
            local preferred=confirmed and math.max(0,(a.preferredCount or 0)-(a.preferredZero or 0))
            local matched=preferred and preferred>0
            local partial=matched and preferred<all
            -- A completed chapter plus an exact recorded next contact is
            -- stronger than an undirected scout, never stronger than a
            -- genuine XP-bearing offer. Estimate the checkpoint only.
            local projected=not confirmed and a.prospects and (a.projectedCount or 0)>0
            local tier=a.prospects and (confirmed and (all>0 and (matched and 2 or 1) or -1)
                or projected and .5 or 0) or 1
            local verified=partial and a.preferredVerified or a.verified or 0
            local estimated=partial and a.preferredEstimated
                or confirmed and (a.pickupEstimated or 0) or projected and a.projectedEstimatedXP or a.estimated or 0
            local xp=verified+.75*estimated
            local pool=partial and preferred or confirmed and all or projected and a.projectedCount or a.prospects and .55*a.leads or n
            local work=math.max(0,partial and a.preferredWork or confirmed and (a.pickupWork or 0)
                or projected and a.projectedWork or a.score or 0)
            local gap=id(a.lo) and id(a.hi) and math.max(0,a.lo-level,level-a.hi) or nil
            local fit=gap and 1/(1+.22*gap) or .5
            local score=.50*xp/(xp+xpAnchor)+.28*pool/(pool+3)+.17*work/(work+workAnchor)+.04*fit
            -- When no offer is confirmed, preserve the preference for a
            -- scout in the current zone rather than sending the player
            -- farther on similarly uncertain information.
            local localStart=preferNearby and (confirmed and (partial and (a.preferredPotentialXPHere or (a.preferredZero or 0)==0 and a.preferredHere)
                or not partial and (a.firstPotentialXPHere or (a.pickupZero or 0)==0 and a.firstHere)) or not confirmed and a.here==true) or false
            local withoutLocal=localStart and score or nil
            if localStart then score=score+(confirmed and .025 or .035) end
            candidates[#candidates+1]={area=a,rank=score,tier=tier,localStart=localStart,withoutLocal=withoutLocal}
        end
    end
    table.sort(candidates,function(a,b)
        if a.tier~=b.tier then return a.tier>b.tier end
        if a.rank~=b.rank then return a.rank>b.rank end
        if a.area.verified~=b.area.verified then return a.area.verified>b.area.verified end
        if a.localStart~=b.localStart then return a.localStart==true end
        if a.area.name~=b.area.name then return a.area.name<b.area.name end
        return tostring(a.area.id)<tostring(b.area.id)
    end)
    local first,other=candidates[1],candidates[2]
    remedyMissingRewards(candidates)
    if preferNearby and snapshot then
        preferCoherentLocalPayout(candidates,snapshot,slots)
        AT.ApplyLevelingNextLevelRank(candidates,snapshot,slots)
        AT.ApplyLevelingSlotRank(candidates,snapshot,slots)
        -- Receipt only: did the existing same-map contribution strictly
        -- reverse the top two before any special reward/slot override?
        if first and other and first==candidates[1] and other==candidates[2]
            and first.tier==2 and other.tier==2 and first.localStart and not other.localStart
            and first.rank>other.rank+1e-9 and other.rank>first.withoutLocal+1e-9 then
            local a,b=first.area,other.area
            if a.id==snapshot.currentPlaceID and a.map==snapshot.currentMap and a.here
                and a.firstHere and b.map~=a.map and not b.here and not b.firstHere
                and a.confirmed==1 and a.preferredCount==1 and b.confirmed==1 and b.preferredCount==1
                and a.pickupZero==0 and b.pickupZero==0 and a.preferredZero==0 and b.preferredZero==0
                and a.pickupUnknown==0 and b.pickupUnknown==0 and a.preferredUnknown==0 and b.preferredUnknown==0
                and a.pickupEstimated==0 and b.pickupEstimated==0 and a.preferredEstimated==0 and b.preferredEstimated==0
                and id(a.verified) and id(b.verified) and b.verified>a.verified
                and a.verified==a.preferredVerified and b.verified==b.preferredVerified
                and not (a.offerComparison or a.payoutComparison or a.nextLevelComparison or a.slotComparison
                    or b.offerComparison or b.payoutComparison or b.nextLevelComparison or b.slotComparison) then
                snapshot.levelingSameChartCompare={localArea=a,other=b,localXP=a.verified,otherXP=b.verified}
            end
        end
    end
    local out={}
    for i=1,math.min(10,#candidates) do out[i]=candidates[i].area end
    return out
end

-- Names are independent recorded *starters* for the existing exact
-- campaign rules, not the quest's final recipient or dungeon entrance.
-- Provenance: C16/C13 exact campaign joins and C32 direct Legashi capture.
-- Uncharted / conflicting stages are deliberately not listed here.
local campaignStarterNames={
    [208]="Hemet Nesingwary", [4321]="J.D. Collie", [5206]="Carlin Redpath",
    [6135]="Nathanos Blightcaller", [6136]="Nathanos Blightcaller", [6144]="Nathanos Blightcaller",
    [5085]="Deadwood Cauldron", [5086]="Donova Snowden", [5087]="Donova Snowden", [5121]="Donova Snowden",
    [5204]="Jessir Moonbow", [5385]="Remains of Trey Lightforge",
    [86752]="Ekkal", [86791]="Gatekeeper Rageroar", [86777]="Korsa", [86792]="Korsa", [86796]="Graal",
    [86797]="Korsa", [87346]="Gorn One Eye", [86814]="Gorn One Eye", [92065]="Gatekeeper Rageroar",
    [86804]="Elder Bramblesnap", [86925]="Legashi Cauldron", [86926]="Legashi Cauldron",
    [86927]="Legashi Cauldron", [86812]="Elder Bramblesnap", [86813]="Elder Bramblesnap",
}
local function appendCampaignContinuation(index,pred,entry)
    local list=index[pred]
    if list==nil then list={};index[pred]=list end
    if not list then return end
    for _,e in ipairs(list) do if e.questID==entry.questID then return end end
    if #list<3 then list[#list+1]=entry
    else index[pred]=false end -- no speculative choice among many branches
end
local function addCampaignPreview(index,q,p,snapshot,chartNames)
    local actor=campaignStarterNames[q.id]
    local data=AT.ForeverLevelGuideQuests
    local rule=actor and read(AT.GetLevelGuideCampaignRule,q.id,data and data[q.id])
    local family=rule and rule[7]
    if not (type(family)=="table" and #family>0 and #family<=3 and id(rule[8]) and id(rule[9])
        and q.name==rule[5] and (p.kind=="zone" or p.kind=="dungeon" and read(AT.ForeverDungeonForQuest,q.id)==p.name)) then return end
    -- An additional signed giver can veto a contradictory authored
    -- contact, but a turn-in/loot/entrance coordinate can never supply one.
    local g=q.giver
    if g and not (g.displayOnly or g.startReference or g.pickup) and id(g.entity)
        and (g.entity~=rule[9] or g.map~=rule[8] or g.name~=actor) then return end
    local chart=chartNames[rule[8]]
    if chart==nil then
        local info=read(C_Map and C_Map.GetMapInfo,rule[8])
        chart=type(info)=="table" and ordinary(info.mapType) and info.mapType==3 and safeTitle(info.name) or false
        chartNames[rule[8]]=chart
    end
    if not chart then return end
    local history=snapshot.completed or {}
    local paid,waiting,needed,seen={},{},{},{}
    for _,pred in ipairs(family) do
        local row=id(pred) and data and data[pred]
        local name=row and safeTitle(row[9])
        local status=history[pred]
        if not (name and pred~=q.id and not seen[pred] and ordinary(status) and type(status)=="boolean") then return end
        seen[pred]=true
        if status then paid[#paid+1]=name
        else waiting[#waiting+1]=name;needed[#needed+1]=pred end
    end
    if #needed==0 then return end
    local entry={questID=q.id,title=q.name,actor=actor,chart=chart,mapID=rule[8],
        dungeon=p.kind=="dungeon" and safeTitle(p.name) or nil,paid=paid,waiting=waiting}
    for _,pred in ipairs(needed) do appendCampaignContinuation(index,pred,entry) end
end
-- An all-of outdoor chapter can be useful before it has only one gate
-- left. This uses the same signed rule that withholds the native offer.
-- It is an optional continuation preview, not extra ranked/earned XP.
local function addOutdoorGateCampaign(index,q,p,snapshot,chartNames,rule)
    local family=rule and rule[10]
    if not (type(family)=="table" and #family>=2 and #family<=3 and not rule[11] and not rule[12]
        and p.kind=="zone" and p.map==snapshot.currentMap and p.id==snapshot.currentPlaceID
        and p.map==rule[7] and q.name==rule[5] and q.levelingOutdoorHardPrior=="unpaid_outdoor_prior") then return end
    local identity=snapshot.levelingOfferIdentity
    local side=identity and (identity.faction=="Alliance" and 1 or identity.faction=="Horde" and 2)
    local g=q.giver
    if not (side and (rule[6]==0 or rule[6]==side) and g and g.map==p.map and g.entity==rule[8] and g.name==rule[9]
        and not (g.displayOnly or g.startReference or g.pickup)) then return end
    local actor,entity=read(AT.MatchLevelGuideMapOfferContact,q.id,p.map,g.x,g.y,side)
    if actor~=rule[9] or entity~=rule[8] then return end
    local chart=chartNames[p.map]
    if chart==nil then
        local info=read(C_Map and C_Map.GetMapInfo,p.map)
        chart=type(info)=="table" and ordinary(info.mapType) and info.mapType==3 and safeTitle(info.name) or false
        chartNames[p.map]=chart
    end
    if not chart then return end
    local data,history=AT.ForeverLevelGuideQuests,snapshot.completed
    local paid,waiting,needed,seen,requirements={},{},{},{},{}
    for _,pred in ipairs(family) do
        local row=id(pred) and data and data[pred]
        local title=row and safeTitle(row[9])
        local done=history and history[pred]
        if not (title and row[8]==0 and pred~=q.id and not seen[pred] and ordinary(done)
            and type(done)=="boolean" and not (snapshot.hiddenQuestIDs and snapshot.hiddenQuestIDs[pred])) then return end
        seen[pred]=true
        requirements[#requirements+1]={id=pred,title=title,paid=done}
        if done then paid[#paid+1]=title
        else waiting[#waiting+1]=title;needed[#needed+1]=pred end
    end
    if #needed<2 then return end -- use the existing exact last-gate path
    local entry={questID=q.id,title=q.name,actor=actor,chart=chart,mapID=p.map,
        paid=paid,waiting=waiting,outdoorGateRequirements=requirements}
    for _,pred in ipairs(needed) do appendCampaignContinuation(index,pred,entry) end
end
-- This is the other side of a single final gate: several separate
-- documented future quests, not alternate requirements, an offer, or
-- license to silently advance the one-branch Follow flow.
local function finalForkContact(q,p,earlier,snapshot,charts)
    if not (q.levelingOutdoorHardPrior=="unpaid_outdoor_prior" and q.levelingOutdoorPriorID==earlier
        and p.kind=="zone" and p.id==snapshot.currentPlaceID and p.map==snapshot.currentMap) then return end
    local data=AT.ForeverLevelGuideQuests
    local def=data and data[q.id]
    local rule=read(AT.GetLevelGuideOutdoorPaidPrior,q.id,def,p)
    local stamp=snapshot.levelingOfferIdentity
    local side=stamp and (stamp.faction=="Alliance" and 1 or stamp.faction=="Horde" and 2)
    local g=q.giver
    if not (side and rule and q.name==rule[5] and q.min==rule[1] and q.level==rule[2]
        and snapshot.level>=rule[1] and p.map==rule[7] and (rule[6]==0 or rule[6]==side)
        and g and g.map==p.map and g.entity==rule[8] and g.name==rule[9]
        and not (g.displayOnly or g.startReference or g.pickup)) then return end
    local object=rule[12]==true
    if object then
        if g.npc or read(AT.ExactLevelGuideOutdoorAlternativeMarker,q.id,rule,g,side)~=true then return end
    else
        local actor,entity=read(AT.MatchLevelGuideMapOfferContact,q.id,p.map,g.x,g.y,side)
        if g.npc~=rule[8] or actor~=rule[9] or entity~=rule[8] then return end
    end
    local chart=charts and charts[p.map]
    if chart==nil then
        local view=read(C_Map and C_Map.GetMapInfo,p.map)
        chart=type(view)=="table" and ordinary(view.mapType) and view.mapType==3 and safeTitle(view.name) or false
        if charts then charts[p.map]=chart end
    end
    if not chart then return end
    return {questID=q.id,title=q.name,actor=g.name,chart=chart,mapID=p.map,
        finalFork={quest=q,place=p,prior=earlier,side=side,entity=g.entity,object=object}},rule
end

-- Order and NPC observation only: Efficient Games Forever 71139 authored quests
-- and 70959/70938/71139 NPC offers (CC BY 4.0, Givers). Exclude all unaudited
-- projection records; these three same-chart pairs are not paid requirements.
local recordedPreviewQuests={[191]=true,[674]=true,[94963]=true}
local function noteRecordedPreview(index,q,p,snapshot)
    local rule=recordedPreviewQuests[q.id] and AT.LevelGuideProjectedChapterChecks[q.id]
    local g=q.giver
    local stamp=snapshot.levelingOfferIdentity
    local side=stamp and (stamp.faction=="Alliance" and 1 or stamp.faction=="Horde" and 2)
    if not (rule and side and (rule[5]==0 or rule[5]==side) and p.kind=="zone"
        and p.id==snapshot.currentPlaceID and p.map==snapshot.currentMap and p.map==snapshot.rawPlayerMap
        and p.map==rule[2] and q.name==rule[8] and q.min==rule[6] and q.level==rule[7]
        and g and g.map==p.map and g.npc==rule[3] and g.name==rule[4]
        and not (g.displayOnly or g.startReference or g.pickup)
        and ordinary(g.x) and ordinary(g.y) and type(g.x)=="number" and type(g.y)=="number"
        and math.abs(g.x-rule[10])+math.abs(g.y-rule[11])<=.003) then return end
    local old=index[rule[1]]
    if old==nil then index[rule[1]]=q
    elseif old~=q then index[rule[1]]=false end
end

-- A short, documented hand-off can cross a chart or change from
-- outdoor prep to dungeon work without becoming part of today's pickup plan.
local function strictProspectUnlocks(places,snapshot)
    local links=AT.NQTDB and AT.NQTDB.RecordedStartPrerequisites
    local unlocks,campaigns,charts,forks,recorded={},{},{},{},{}
    for _,p in ipairs(places) do
        for _,q in ipairs(p.lockedChains or {}) do
            local link=links and links[q.id]
            if q.locked and q.status=="Locked follow-up" and q.eligible==true and q.fits and not q.lowXP
                and not (snapshot.hiddenQuestIDs and snapshot.hiddenQuestIDs[q.id]) then
                local earlier=type(link)=="table" and #link==1 and link[1]
                    or q.levelingOutdoorHardPrior and q.levelingOutdoorPriorID
                if id(earlier) and earlier~=q.id then
                    local other=unlocks[earlier]
                    if other==nil then unlocks[earlier]={quest=q,place=p}
                    elseif other and (other.quest.id~=q.id or other.place.id~=p.id) then
                        -- Ambiguous even if the alternate isn't in this area's rows.
                        unlocks[earlier]=false
                    end
                    if q.levelingOutdoorPriorID==earlier and q.levelingOutdoorHardPrior=="unpaid_outdoor_prior"
                        and p.kind=="zone" and p.id==snapshot.currentPlaceID and p.map==snapshot.currentMap then
                        appendCampaignContinuation(forks,earlier,{questID=q.id,quest=q,place=p})
                    end
                elseif not link then
                    addCampaignPreview(campaigns,q,p,snapshot,charts)
                    if not q.levelingOutdoorHardPrior then noteRecordedPreview(recorded,q,p,snapshot) end
                    if q.levelingOutdoorHardPrior=="unpaid_outdoor_prior" and p.map==snapshot.currentMap then
                        local data=AT.ForeverLevelGuideQuests
                        local rule=read(AT.GetLevelGuideOutdoorPaidPrior,q.id,data and data[q.id],p)
                        addOutdoorGateCampaign(campaigns,q,p,snapshot,charts,rule)
                    end
                end
            end
        end
    end
    for prior,list in pairs(forks) do
        -- Keep the former single follow-up path (and its ownership) exactly
        -- as-is. Only a real collision of equally conditional branches
        -- needs this separately labelled, non-actionable presentation.
        if unlocks[prior]==false and list and #list>=2 then
            local group=campaigns[prior]
            if group~=false then
                local known,extra={},{}
                for _,entry in ipairs(group or {}) do known[entry.questID]=true end
                local verified=0
                for _,record in ipairs(list) do
                    local entry=finalForkContact(record.quest,record.place,prior,snapshot,charts)
                    if entry then
                        verified=verified+1
                        if not known[entry.questID] then extra[#extra+1]=entry end
                    end
                end
                if verified>=2 and #(group or {})+#extra<=6 and #extra>0 then
                    if not group then group={};campaigns[prior]=group end
                    for _,entry in ipairs(extra) do group[#group+1]=entry end
                end
            end
        end
    end
    for _,list in pairs(campaigns) do
        if list and #list>1 then table.sort(list,function(a,b)return a.questID<b.questID end) end
    end
    return unlocks,campaigns,recorded
end

-- These exact one-objective Forever quests have verified work on a
-- different world chart than their recorded quest giver. The match below
-- separates leveling destination from first pickup; it never moves a pin,
-- adds an offer, promises a route, or implies other quests share the route.
local remoteWorldWork={
    [557]={1424,1416,2,2437,3715,4}, -- Bracers of Binding
    [580]={1434,1425,2,2491,3900,12}, -- Whiskey Slim's Lost Grog
    [1062]={1413,1442,1,4049,3989,15}, -- Goblin Invaders
    [1069]={1413,1442,2,3446,5570,15}, -- Deepmoss Spider Eggs
    [1116]={1434,1435,2,773,5803,10}, -- Dream Dust in the Swamp
    [1153]={1413,1441,2,3433,5842,1}, -- A New Ore Sample
    [2934]={1424,1425,2,2216,9322,1}, -- Undamaged Venom Sac
    [4061]={1418,1428,2,9079,11266,10}, -- The Rise of the Machines
    [4502]={1413,1449,2,8496,11829,9}, -- Volcanic Activity
    [4504]={1446,1449,2,7876,11834,12}, -- Super Sticky
    [97538]={1456,1442,2,3024,278201,30}, -- Pigments for Paints
}
-- A separate exact cohort: every required kill, not just one objective
-- sampled across a border, has a documented work chart. Zone attribution
-- is planning only; the offered NPC, progress, turn-in and pin stay intact.
local remoteMultiKillWork={
    [505]={1424,1416,2276,"Syndicate Assassins",36,2240,12,2241,8},
    [545]={1424,1416,2410,"Dalaran Patrols",36,2358,6,2359,8},
    [564]={1424,1416,2382,"Costly Menace",267,2406,8,2407,10},
    [676]={1424,1417,2770,"The Hammer May Fall",267,2562,8,2564,10},
    [6548]={1413,1442,11857,"Avenge My Village",406,11910,8,11911,6},
}
-- Typed cross-chart requirements beyond the older same-pattern cohort.
-- These are exact Forever objectives and contacts, not pickup predictions.
-- Each row keeps the catalog signature and the complete required work:
-- {offer chart, work chart, actor, title, area, tag, faction, {kind,id,count,minimum observations}}.
local remoteFieldWork={
    [450]={1458,1421,2055,"A Recipe For Death",130,1,2,{{2,3255,1,1}}},
    [518]={1424,1416,2278,"The Crown of Will",267,1,2,{{1,2254,14,2}}},
    [813]={1454,1411,3189,"Finding the Antidote",14,0,2,{{2,4886,4,2}}},
    [1107]={1441,1434,4453,"Encrusted Tail Fins",400,1,0,{{2,5796,10,2}}},
    [1131]={1456,1441,3441,"Steelsnap",1638,0,2,{{2,5837,1,1}}},
    [1136]={1456,1416,3441,"Frostmaw",1638,0,2,{{2,5811,1,1}}},
    [1154]={1442,1440,4489,"Test of Lore",400,0,2,{{2,5860,1,1}}},
    [1187]={1441,1445,4706,"Razzeric's Tweaking",400,0,0,{{2,5862,1,1}}},
    [2641]={1446,1425,7583,"Sprinkle's Secret Ingredient",440,0,0,{{2,8526,1,1}}},
    [5726]={1454,1411,4949,"Hidden Enemies",1637,0,2,{{2,14544,1,4}}}, -- 383869: Durotar 3198/3197 (71346), not the same-title follow-ups
    [6629]={1413,1442,11857,"Kill Grundig Darkcloud",406,0,2,{{1,11858,1,1},{1,11912,6,2}}},
    [97985]={1458,1441,270038,"Thundering Hearts",1497,1,2,{{2,279186,1,2}}},
}
local function workDestination(q,p,places,localArea,snapshot,materialCounts)
    local exact=remoteFieldWork[q.id]
    local multi=remoteMultiKillWork[q.id]
    local r=exact or multi or remoteWorldWork[q.id]
    if not (r and p.kind=="zone" and p.map==r[1] and q.confirmed and q.status=="Pick up"
        and not q.held and q.fits and not q.lowXP and not q.locked and not q.journeyUnavailable
        and not q.journeyCarriedStartItem and not q.levelingReputationDelay) then return end
    local dest=places["zone:"..r[2]]
    if not (dest and dest.kind=="zone" and dest.map==r[2] and dest.id~=p.id) then return end
    if multi or exact then
        local version,build=read(GetBuildInfo)
        local info=read(C_Map and C_Map.GetMapInfo,r[2])
        if version~="1.60.1" or not ordinary(build) or (tonumber(build)~=71139 and tonumber(build)~=71309
            and tonumber(build)~=71346) or type(info)~="table" or not ordinary(info.mapType)
            or info.mapType~=3 then return end
    end
    local npc=(multi or exact) and r[3] or r[4]
    local turn=snapshot.completed and snapshot.completed[q.id]
    local stamp=snapshot.levelingOfferIdentity
    local faction=read(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or type(stamp)~="table" or stamp.owner~=AT.char or stamp.guid~=characterKey()
        or stamp.faction~=faction or stamp.level~=snapshot.level or read(UnitLevel,"player")~=snapshot.level
        or stamp.rawMapID~=read(C_Map and C_Map.GetBestMapForUnit,"player")
        or read(IsInInstance)~=false or turn==true then return end
    if exact and (turn~=false or read(UnitOnTaxi,"player")~=false
        or r[7]~=0 and r[7]~=side or read(C_QuestLog and C_QuestLog.IsOnQuest,q.id)~=false) then return end
    local offer=bestAreaOffer(q,p,places,localArea)
    if not (offer==p and q.journeyOffers and q.journeyOffers[p.id]) then return end
    local giver,xy=AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q.id],q.levelingOfferPoints and q.levelingOfferPoints[p.id]
    if type(giver)~="table" or #giver~=1 then return end
    giver=giver[1]
    if giver[1]~=r[1] or giver[5]~=npc or not (giver[4]==0 or giver[4]==side)
        or giver[7]~=nil or not safeTitle(giver[6]) then return end
    local name,_,entity=read(AT.GetLevelGuideOfferActor,q,offer.id)
    local method=q.journeyOffers[offer.id]
    if method=="map_offer" then
        if not (type(xy)=="table" and xy.map==r[1] and ordinary(xy.x) and ordinary(xy.y)
            and type(xy.x)=="number" and type(xy.y)=="number") or name and name~=giver[6] then return end
        local matched,matchedEntity=read(AT.MatchLevelGuideMapOfferContact,q.id,r[1],xy.x,xy.y,side)
        if matched~=giver[6] or matchedEntity~=npc or entity and entity~=npc then return end
    elseif method=="gossip" or method=="greeting" or method=="detail" then
        if not (localArea==p and q.journeyLiveOfferActor==giver[6]
            and q.journeyLiveOfferEntity==npc and xy~=false) then return end
    else return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
    local tuple=type(def)=="table" and def[10]
    local n=exact and #r[8] or multi and 2 or 1
    if not (def and def[4]==(exact and r[6] or 0) and type(tuple)=="table" and #tuple==n
        and (not (multi or exact) or def[9]==r[4] and def[3]==r[5])) then return end
    local record=AT.NQTDB and AT.NQTDB.ObjectiveSpots and AT.NQTDB.ObjectiveSpots[q.id]
    if type(record)~="table" then return end
    for index in pairs(record) do
        if not id(index) or index>n then return end
    end
    -- Older verified one-item chart splits used the same stock contact
    -- and exact objective tuple, but always assigned the field chart.
    -- Use carried-only evidence for those too on a supported client.
    local legacyCarried
    if not (exact or multi) and r[3]==2 and turn==false and read(UnitOnTaxi,"player")==false
        and read(C_QuestLog and C_QuestLog.IsOnQuest,q.id)==false
        and read(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted,q.id)==false
        and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,q.id)~=true then
        local version,build=read(GetBuildInfo)
        local chart=read(C_Map and C_Map.GetMapInfo,r[2])
        legacyCarried=version=="1.60.1" and ordinary(build)
            and (tonumber(build)==71139 or tonumber(build)==71309 or tonumber(build)==71346)
            and type(chart)=="table" and ordinary(chart.mapType) and chart.mapType==3
    end
    local needsTravel,unreadableBags=false,false
    for i=1,n do
        local kind,objectiveID,count,observations
        if exact then kind,objectiveID,count,observations=unpack(r[8][i])
        elseif multi then kind,objectiveID,count=1,r[4+2*i],r[5+2*i]
        else kind,objectiveID,count=r[3],r[5],r[6] end
        local t,objective=tuple[i],record[i]
        if not (t and t[1]==kind and t[2]==objectiveID and t[3]==count
            and objective and objective[1]==(kind==1 and "monster" or "item") and objective[2]==objectiveID
            and objective[3]==count and type(objective[4])=="table" and #objective[4]>=(observations or 2)) then return end
        if (exact or legacyCarried) and kind==2 then
            -- Already carrying the whole quest requirement can remove this
            -- trip. Only bags, not bank/account stock, prove that shortcut.
            local carried=read(C_Item and C_Item.GetItemCount,objectiveID,false,false,false,false)
            if not (type(carried)=="number" and carried>=0 and carried<=2147483647 and carried%1==0) then carried=false end
            materialCounts[objectiveID]=carried -- reuse the visible forecast's existing bag-event recheck
            if carried==false then unreadableBags=true
            elseif carried<count then needsTravel=true end
        elseif exact then needsTravel=true end
        for _,spot in ipairs(objective[4]) do
            if spot[1]~=r[2] or type(spot[2])~="number" or spot[2]<=0 or spot[2]>=1
                or type(spot[3])~="number" or spot[3]<=0 or spot[3]>=1 then return end
        end
    end
    if not (exact or legacyCarried) or needsTravel then return dest end
    -- The objective chart stays known while carried stock is unreadable.
    -- Keep its offer as a check, not as zero stock or a waived travel leg.
    if unreadableBags then return dest,nil,true end
    return nil,true -- full verified item quantities in bags, not objective credit
end

-- Keep the countdown from being treated as a projected time to complete
-- the quest. The native catalog can prove a limit, not that the character
-- has started a timer, or can finish the entire trip in time.
local function completionWindow(q)
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    local t=AT.ForeverLevelingCompletionWindows and AT.ForeverLevelingCompletionWindows[q]
    if t and d and d[1]==t[2] and d[2]==t[3] and d[3]==t[4] and d[9]==t[5]
        and (d[4]==0 or d[4]==1) and id(t[1]) and t[1]<=14400 then return t[1] end
end
function AT.GetLevelGuideQuestTimerCaption(seconds)
    local mins=math.floor(seconds/60)
    local rem=seconds%60
    local clock=(mins>0 and ("%d min"):format(mins) or "")
        ..(rem>0 and (mins>0 and " " or "")..("%d sec"):format(rem) or "")
    return "Quest time limit: "..clock..". Review the objectives before accepting."
end

-- A leveling forecast is a pool of future pickups, not a snapshot of
-- today's active log or a batch bounded by its available slots.
local function materialApproachPosition(snapshot)
    local stamp=snapshot.levelingOfferIdentity
    local m=snapshot.currentMap
    if not (id(m) and snapshot.currentPlaceID=="zone:"..m and snapshot.rawPlayerMap==m
        and stamp and stamp.owner==AT.char and stamp.guid and stamp.guid==characterKey()
        and stamp.faction==read(UnitFactionGroup,"player") and stamp.level==snapshot.level
        and stamp.level==read(UnitLevel,"player") and stamp.rawMapID==m
        and read(C_Map and C_Map.GetBestMapForUnit,"player")==m
        and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
        and read(IsInRaid)==false) then return end
    return currentRankingPosition(m)
end
local function sortLevelingProspectRows(a)
    table.sort(a.rows,function(x,y)
        if x.actionable~=y.actionable then return x.actionable end
        if not x.actionable and (x.projected~=nil)~=(y.projected~=nil) then return x.projected~=nil end
        if x.partyDeferred~=y.partyDeferred then return not x.partyDeferred end
        if x.actionable and y.actionable and (x.materialsFirst==true)~=(y.materialsFirst==true) then return x.materialsFirst==true end
        if x.actionable and y.actionable and (x.laterDelivery==true)~=(y.laterDelivery==true) then return y.laterDelivery==true end
        if a.currentOfferSort and x.actionable and y.actionable then
            local xLocal=a.sources[x.id].offerMap==a.currentOfferSort
            local yLocal=a.sources[y.id].offerMap==a.currentOfferSort
            if xLocal~=yLocal then return xLocal end
        end
        if x.actionable and y.actionable and (x.completionWindow~=nil)~=(y.completionWindow~=nil) then return not x.completionWindow end
        if x.order~=y.order then return x.order>y.order end
        return x.id<y.id
    end)
end
function AT.RefreshLevelingMaterialOrder(a,s,Q)
    local origin=materialApproachPosition(s)
    if not origin then return end -- loading coordinate is not movement
    local canPick=questlogSlots(Q,s)
    local moved
    for _,row in ipairs(a.materialApproaches) do
        local near=canPick and canPick>0 and materialApproachNear(row.materialsReady,origin)
            and read(Q.IsOnQuest,row.id)==false and read(Q.IsQuestFlaggedCompleted,row.id)==false
            and read(Q.IsQuestDisabledForSession,row.id)==false
        if (row.materialsFirst==true)~=(near==true) then row.materialsFirst=near or nil;moved=true end
    end
    if moved then sortLevelingProspectRows(a);return true end
end
local function forecastGroupAdvice(q,snapshot)
    local fresh=snapshot.levelingForegroundGroupAdvice
    local hint=fresh and fresh[q.id]
    if hint~=nil then return hint or nil end -- an explicit one clears a coarse Group tag
    return q.levelingGroupAdvice
end
function AT.RefreshLevelingForegroundGroupAdvice(snapshot,ranked)
    local Q=C_QuestLog
    if not (Q and type(ranked)=="table" and id(snapshot.currentMap)
        and snapshot.currentPlaceID=="zone:"..snapshot.currentMap
        and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false) then return end
    local seen,changed,total={},false,0
    for _,area in ipairs(ranked) do
        local selected=0
        for index,row in ipairs(area.rows) do
            if index>24 or not row.actionable or selected>=4 or total>=18 then break end
            local src=area.sources[row.id]
            local q=src and src.quest
            local catalog=q and AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
            if q and id(q.id) and not seen[q.id] and q.confirmed and q.fits and q.status=="Pick up"
                and not q.held and not q.locked and not q.lowXP and not q.journeyUnavailable
                and row.action=="pick_up" and not (row.xpConfidence=="verified" and row.xp==0)
                and id(src.offerMap) and q.journeyOffers and q.journeyOffers[src.offerPlaceID]
                and (row.groupAdvice~=nil or catalog and catalog[4]==1) then
                -- The signed group tag only chooses what to recheck; a
                -- fresh exact native size owns any change. Keep prior
                -- advice on a partial client read or an accepted/paid ID.
                seen[q.id],selected,total=true,selected+1,total+1
                if read(Q.IsOnQuest,q.id)==false and read(Q.IsQuestFlaggedCompleted,q.id)==false
                    and read(Q.IsQuestDisabledForSession,q.id)==false and read(Q.IsQuestTrivial,q.id)~=true then
                    local hint,exact=read(AT.ReadLevelGuideGroupAdvice,q.id)
                    if exact==true and forecastGroupAdvice(q,snapshot)~=hint then
                        local hints=snapshot.levelingForegroundGroupAdvice
                        if not hints then hints={};snapshot.levelingForegroundGroupAdvice=hints end
                        hints[q.id]=hint or false
                        changed=true
                    end
                end
            end
        end
        if total>=18 then break end
    end
    return changed
end
-- A few normal Forever quests have no AreaTable category because
-- the client catalogs them under a class or general section. Preserve
-- the reviewed exact starter + work-chart pairs as catalog checks only.
-- Contact, item, total, place and class are rejoined below against the
-- shipped native-capture data; no native offer is created here.
local areaLessChartChecks={
    [866]={1413,3446,5056,8,0,0},  -- Root Samples
    [1485]={1411,5765,6487,6,2,9,nil,{1470,1499}}, -- Vile Familiars
    [1516]={1411,5887,6640,2,2,7}, -- Call of Earth
    [2178]={1439,3702,5469,5,1,0}, -- Easy Strider Living
    [4161]={1438,6286,5465,7,1,0}, -- Recipe of the Kaldorei
    [8251]={1447,8379,20028,10,0,8,8250,{8252,8253}}, -- Magic Dust
    [8252]={1447,8379,20029,6,0,8,8251,{8253}}, -- The Siren's Coral
}
local function areaLessCatalogChart(q,place,snapshot)
    local rule=areaLessChartChecks[q.id]
    local def=rule and AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
    local g=q.giver
    local complete=snapshot.completed
    local stamp=snapshot.levelingOfferIdentity
    local Q=C_QuestLog
    if not (def and def[3]==0 and def[4]==0 and id(def[6]) and id(def[7])
        and def[9]==q.name and id(def[1]) and snapshot.level>=def[1]
        and place.kind=="zone" and place.map==rule[1] and place.id=="zone:"..rule[1]
        and g and g.map==rule[1] and g.npc==rule[2] and g.entity==rule[2]
        and not (g.pickup or g.startReference or g.displayOnly) and safeTitle(g.name)
        and complete and complete[q.id]==false and stamp and stamp.guid and stamp.owner==AT.char
        and stamp.guid==characterKey() and stamp.level==snapshot.level
        and stamp.faction==read(UnitFactionGroup,"player")
        and read(Q and Q.IsOnQuest,q.id)==false
        and read(Q and Q.IsQuestDisabledForSession,q.id)==false
        and read(Q and Q.IsQuestTrivial,q.id)~=true
        and read(Q and Q.IsRepeatableQuest,q.id)==false
        and read(Q and Q.IsQuestReplayable,q.id)~=true) then return end
    local side=stamp.faction=="Alliance" and 1 or stamp.faction=="Horde" and 2
    if not side or rule[5]>0 and rule[5]~=side
        or rule[6]>0 and read(AT.ReadLevelGuideClassIdentity)~=rule[6] then return end
    -- A class sequence can have another active step. Only count the
    -- checkpoint after observing previous payment; still call it a check,
    -- not a requirement claim or proof of what the server will offer.
    if rule[7] and (complete[rule[7]]~=true or read(Q.IsOnQuest,rule[7])~=false
        or snapshot.listedQuestIDs and snapshot.listedQuestIDs[rule[7]]) then return end
    for _,peer in ipairs(rule[8] or {}) do
        if read(Q.IsOnQuest,peer)~=false or read(Q.IsQuestFlaggedCompleted,peer)~=false
            or complete[peer]==true or snapshot.listedQuestIDs and snapshot.listedQuestIDs[peer] then return end
    end
    local actor,entity=read(AT.MatchLevelGuideMapOfferContact,q.id,place.map,g.x,g.y,side)
    if actor~=g.name or entity~=rule[2] then return end
    local t=type(def[10])=="table" and #def[10]==1 and def[10][1]
    local spots=AT.NQTDB and AT.NQTDB.ObjectiveSpots and AT.NQTDB.ObjectiveSpots[q.id]
    if not (t and t[1]==2 and t[2]==rule[3] and t[3]==rule[4]
        and type(spots)=="table" and #spots==1) then return end
    local o=spots[1]
    local points=o and o[4]
    if not (o and o[1]=="item" and o[2]==t[2] and o[3]==t[3]
        and type(points)=="table" and #points>=1 and #points<=32) then return end
    for _,p in ipairs(points) do
        if p[1]~=rule[1] or not (type(p[2])=="number" and p[2]>0 and p[2]<1
            and type(p[3])=="number" and p[3]>0 and p[3]<1) then return end
    end
    return rule[1]
end

function AT.BuildLevelingProspects(snapshot)
    local level=snapshot and snapshot.level
    if not id(level) or level>=60 then return {},{} end
    local currentMap,currentPlace=location(snapshot)
    local party=id(snapshot.size) and snapshot.size or 1
    local nearby=snapshot.levelingNearbyParty
    if not (type(nearby)=="table" and nearby.owner==AT.char and nearby.guid==characterKey()
        and nearby.faction==read(UnitFactionGroup,"player") and nearby.playerLevel==level and read(UnitLevel,"player")==level
        and nearby.map==currentMap and nearby.rawMap==read(C_Map and C_Map.GetBestMapForUnit,"player")
        and read(IsInGroup)==true and read(IsInRaid)==false and read(IsInInstance)==false
        and read(UnitOnTaxi,"player")==false) then nearby=nil end
    local materialCounts,feeChecks={},{}
    snapshot.levelingMaterialCounts=materialCounts
    snapshot.levelingForecastFees=nil
    local slots=questlogSlots(C_QuestLog,snapshot)
    local origin,checkedOrigin,approachArea
    local places=snapshot.places or {}
    local unlocks,campaigns,recorded=strictProspectUnlocks(places,snapshot)
    local byID,areas={},{}
    for _,p in ipairs(places) do byID[p.id]=p end
    local outgoing,incoming,carriedField,unreadField={},{},{},{}
    local playerPlace=byID[currentPlace]
    for _,p in ipairs(places) do
        if p.kind=="zone" then
            for _,q in ipairs(p.quests or {}) do
                if remoteWorldWork[q.id] or remoteMultiKillWork[q.id] or remoteFieldWork[q.id] then
                    local dest,carried,pending=workDestination(q,p,byID,playerPlace,snapshot,materialCounts)
                    if carried then carriedField[q]=true end
                    if pending then unreadField[q]=true end
                    if dest then
                        outgoing[q]=dest
                        local transfer=incoming[dest]
                        if not transfer then transfer={};incoming[dest]=transfer end
                        transfer[#transfer+1]=q
                    end
                end
            end
        end
    end
    for _,p in ipairs(places) do
        if p.kind=="zone" and id(p.map) then
            local a={id=p.id,map=p.map,kind="zone",name=safeTitle(p.name) or ("Map "..p.map),
                lo=p.rangeKnown and p.lo,hi=p.rangeKnown and p.hi,here=p.id==currentPlace,
                rows={},sources={},blocked={},recorded={},leads=0,unknownXP=0,starts=0,followups=0,
                reputationStarts=0,feeStarts=0,materialChecks=0,
                verified=0,estimated=0,pickupEstimated=0,leadEstimated=0,pickupWork=0,pickupUnknown=0,pickupZero=0,
                projectedCount=0,projectedEstimatedXP=0,projectedUnknown=0,projectedWork=0,
                preferredCount=0,preferredZero=0,preferredVerified=0,preferredEstimated=0,preferredUnknown=0,preferredWork=0,
                score=0,confirmed=0,counts={pick_up=0,turn_in=0,objective=0},mix={},prospects=true,nextUnlocks=unlocks,campaignNext=campaigns,
                recordedChapterPreview=p==playerPlace and recorded or nil}
            local unique={}
            local list=p.quests or {}
            local moved=incoming[p]
            if moved then
                list={}
                for _,q in ipairs(p.quests or {}) do list[#list+1]=q end
                for _,q in ipairs(moved) do list[#list+1]=q end
            end
            for _,q in ipairs(list) do
                if (not outgoing[q] or outgoing[q]==p) and id(q.id) and not unique[q.id] and not q.held and q.fits and not q.lowXP
                    and not q.journeyUnavailable and not q.journeyUnlistedBag and not q.levelingReputationDelay
                    and not q.journeyCarriedStartItem and not q.locked then
                    local offer=q.confirmed and q.status=="Pick up" and bestAreaOffer(q,p,byID,byID[currentPlace])
                    local state=facts(q.id,{q=q,place=p},snapshot,not not offer)
                    local g=q.giver
                    local recorded=not offer and q.status=="Recorded start" and not q.confirmed
                        and type(g)=="table" and id(g.entity) and g.map==p.map and safeTitle(g.name)
                        and not g.displayOnly and not g.pickup and not g.startReference
                        and type(g.x)=="number" and g.x>0 and g.x<1 and type(g.y)=="number" and g.y>0 and g.y<1
                        and state.held==false
                        and read(C_QuestLog and C_QuestLog.IsRepeatableQuest,q.id)~=true
                    local new=(offer or recorded) and state.turnedIn==false and state.eligible~=false and state.held~=true
                    local fee=new and offer and not q.levelingCentaurPayout
                        and read(AT.GetLevelingForecastFee,snapshot,q,offer,feeChecks)
                    if fee then
                        local name=safeTitle(q.name) or ("Quest #"..q.id)
                        local note=AT.LevelingForecastFeeText(fee)
                        local reward=fee.reportedXP and (" / %d XP after requirements"):format(fee.reportedXP) or ""
                        unique[q.id],unique[tostring(q.variantKey or q.id)]=true,true
                        a.feeStarts=a.feeStarts+1
                        a.rows[#a.rows+1]={id=q.id,name=name,action="fee_pickup",actionable=false,
                            xp=0,order=0,giver=fee.actor,
                            fee=fee,recordedDetail="Offer confirmed / "..note..reward}
                        a.sources[q.id]={quest=q,offerMap=offer.map,offerPlaceID=offer.id}
                    elseif new and q.levelingCentaurPayout then
                        -- Keep real starts inspectable without counting a
                        -- deferred payout as zero XP, unknown XP, or a route.
                        if offer then
                            local name=safeTitle(q.name) or ("Quest #"..q.id)
                            a.reputationStarts=a.reputationStarts+1
                            a.blocked[#a.blocked+1]={id=q.id,name=name,action="reputation_pickup",
                                actionable=false,blockedReason="reputation_payout",localOffer=offer.map==currentMap,
                                recordedDetail="Offer confirmed. "..q.levelingPayoutHint,requirement=q.levelingPayoutHint}
                        end
                    elseif new and offer and unreadField[q] then
                        local name=safeTitle(q.name) or ("Quest #"..q.id)
                        local actor=safeTitle(read(AT.GetLevelGuideOfferActor,q,offer.id))
                        local origin=safeTitle(offer.name) or ("Map "..offer.map)
                        local xp=id(q.exactXP) and q.exactXP or nil
                        unique[q.id],unique[tostring(q.variantKey or q.id)]=true,true
                        a.materialChecks=a.materialChecks+1
                        a.blocked[#a.blocked+1]={id=q.id,name=name,action="materials_check",actionable=false,
                            blockedReason="materials_unreadable",giver=actor,offerPlaceName=origin,
                            offerConfirmed=true,offerMap=offer.map,objectiveArea=a.name,objectiveMap=a.map,
                            xp=xp,xpConfidence=xp and "verified" or "none"}
                        a.sources[q.id]={quest=q,offerMap=offer.map,offerPlaceID=offer.id}
                    elseif new then
                        local tag=tostring(q.variantKey or q.id)
                        if not unique[tag] then
                            unique[q.id],unique[tag]=true,true
                            local proof=not not offer
                            local forecastEstimate=q.levelingEstimatedXP
                            if not q.levelingForecast then forecastEstimate=q.estimatedXP end
                            local xp=id(q.exactXP) and q.exactXP or id(forecastEstimate) and forecastEstimate or 0
                            local knownZero=proof and q.levelingNoPayout==true
                            local effort=math.max(1,tonumber(q.work) or 10)
                            local order=knownZero and 0 or math.sqrt(xp>0 and xp or math.max(1,q.levelingPotential or q.potential or 0))/effort^.5
                            -- Account for a higher-level challenge equally in
                            -- the usual presentation and common-evidence pace.
                            local pace=proof and q.levelingForecast and id(q.level) and q.levelingPotential
                                and q.levelingPotential>0 and math.sqrt(q.levelingPotential/effort) or nil
                            if id(q.level) and q.level>level+3 then
                                local challenge=1+.14*(q.level-level-3)
                                order=order/challenge
                                if pace then pace=pace/challenge end
                            end
                            local actor,actorEvidence
                            if proof then
                                actor,actorEvidence=read(AT.GetLevelGuideOfferActor,q,offer.id)
                                actor=safeTitle(actor)
                            end
                            if proof and not actor then
                                local method=q.journeyOffers and q.journeyOffers[offer.id]
                                if method=="gossip" or method=="greeting" or method=="detail" then
                                    actor=safeTitle(q.journeyLiveOfferActor)
                                end
                            end
                            local advice=proof and forecastGroupAdvice(q,snapshot) or nil
                            local matchedNearby
                            if nearby and id(advice) and advice>party and advice<=5 and id(q.min)
                                and p.map==currentMap and offer.map==currentMap and outgoing[q]~=p then
                                local size=1
                                for _,lv in ipairs(nearby.levels) do if lv>=q.min then size=size+1 end end
                                if size>=advice then matchedNearby=size end
                            end
                            local partyDeferred=advice==true or id(advice) and advice>party and not matchedNearby
                            local row={id=q.id,name=safeTitle(q.name) or ("Quest #"..q.id),
                                action=proof and "pick_up" or "investigate",actionable=proof,
                                xp=xp,xpConfidence=proof and (id(q.exactXP) or knownZero) and "verified" or xp>0 and "estimate" or "none",
                                order=order,giver=actor or not proof and g.name or nil,
                                reputationGoal=proof and q.levelingStandingGoal or nil,
                                completionWindow=proof and completionWindow(q.id) or nil,
                                -- Rank-only unitless evidence, never billed as XP
                                -- or reused to infer pickup/route availability.
                                catalogPace=pace,
                                actorEvidence=actorEvidence,groupAdvice=advice,nearbyParty=matchedNearby,
                                partyDeferred=partyDeferred or nil,
                                recordedPoint=not proof and ("%.1f, %.1f"):format(g.x*100,g.y*100) or nil,
                                recordedWorkChart=recorded and areaLessCatalogChart(q,p,snapshot) or nil,
                                offerPlaceName=proof and offer.id~=p.id and safeTitle(offer.name) or nil,
                                crossChartWork=outgoing[q]==p and safeTitle(p.name) or nil,
                                fieldItemsInBags=proof and carriedField[q] or nil,chain=q.chain==true}
                            local projected=recorded and q.levelingProjected
                            local identity=snapshot.levelingOfferIdentity
                            if projected and identity and projected.owner==AT.char and projected.owner==identity.owner
                                and projected.guid==identity.guid and projected.guid==read(UnitGUID,"player")
                                and projected.faction==identity.faction and projected.faction==read(UnitFactionGroup,"player")
                                and projected.level==level and projected.level==read(UnitLevel,"player")
                                and projected.map==p.map and projected.map==currentMap
                                and projected.rawMap==snapshot.rawPlayerMap
                                and projected.rawMap==read(C_Map and C_Map.GetBestMapForUnit,"player")
                                and read(AT.IsLevelGuideChapterLocation,projected.rawMap,projected.map)==true
                                and read(IsInInstance)==false then
                                -- Do not retain the character table or make this
                                -- a live action. No reported XP until an actual offer.
                                local estimate=not projected.contactOnly and id(forecastEstimate) and forecastEstimate or nil
                                row.projected={prior=projected.prior,priorTitle=projected.priorTitle,
                                    actor=projected.actor,priorCount=projected.priorCount,estimatedXP=estimate,paidGate=projected.paidGate}
                                a.projectedCount=a.projectedCount+1
                                a.projectedEstimatedXP=a.projectedEstimatedXP+(estimate or 0)
                                a.projectedUnknown=a.projectedUnknown+(estimate and 0 or 1)
                                a.projectedWork=a.projectedWork+order
                            end
                            if proof and not actor then
                                local object,entity=read(AT.GetLevelGuideCurrentObjectStart,q,offer.id,snapshot)
                                if safeTitle(object) and id(entity) then
                                    row.objectStarter,row.objectStarterID=object,entity
                                end
                            end
                            row.delivery=proof and read(AT.GetLevelingCrossChartDelivery,q,offer,snapshot) or nil
                            row.materialsReady=proof and read(AT.GetLevelingMaterialPrep,q,offer,snapshot,materialCounts) or nil
                            a.rows[#a.rows+1]=row
                            if row.chain then a.followups=a.followups+1 else a.starts=a.starts+1 end
                            a.sources[q.id]={quest=q,offerMap=proof and offer.map or nil,offerPlaceID=proof and offer.id or nil}
                            if proof then
                                a.confirmed=a.confirmed+1
                                a.pickupWork=a.pickupWork+order
                                if not partyDeferred then
                                    a.preferredCount=a.preferredCount+1
                                    if knownZero then a.preferredZero=a.preferredZero+1 end
                                    a.preferredWork=a.preferredWork+order
                                    if row.xpConfidence=="verified" then a.preferredVerified=a.preferredVerified+xp
                                    elseif row.xpConfidence=="estimate" then a.preferredEstimated=a.preferredEstimated+xp
                                    else a.preferredUnknown=a.preferredUnknown+1 end
                                end
                                if row.xpConfidence=="none" then a.pickupUnknown=a.pickupUnknown+1
                                elseif knownZero then a.pickupZero=a.pickupZero+1 end
                                if row.xpConfidence=="verified" then a.verified=a.verified+xp
                                else
                                    a.estimated=a.estimated+xp
                                    a.pickupEstimated=a.pickupEstimated+xp
                                end
                                if offer.map==currentMap then
                                    -- Only a current-chart action witness, not
                                    -- the work area's label, earns the small
                                    -- local preference. This is not an ETA.
                                    local method=q.journeyOffers[offer.id]
                                    local point=type(q.levelingOfferPoints)=="table" and q.levelingOfferPoints[offer.id]
                                    if (method=="gossip" or method=="greeting" or method=="detail") and actor
                                        or method=="map_offer" and type(point)=="table" and point.map==currentMap
                                            and ordinary(point.x) and ordinary(point.y)
                                            and type(point.x)=="number" and point.x>0 and point.x<1
                                            and type(point.y)=="number" and point.y>0 and point.y<1 then
                                        a.firstHere=true
                                        if not knownZero then
                                            a.firstPotentialXPHere=true
                                            if not partyDeferred then a.preferredPotentialXPHere=true end
                                        end
                                        if not partyDeferred then a.preferredHere=true end
                                    end
                                end
                            else
                                a.leads=a.leads+1
                                a.estimated=a.estimated+xp
                                a.leadEstimated=a.leadEstimated+xp
                            end
                            if xp==0 then a.unknownXP=a.unknownXP+1 end
                            a.score=a.score+order*(proof and 1 or .55)
                        end
                    end
                end
            end
            a.counts.pick_up=a.confirmed
            if currentMap==p.map then
                local delivery,bestLocal,payout
                for _,row in ipairs(a.rows) do
                    if row.delivery and row.xpConfidence=="verified" and row.xp>0 and not row.partyDeferred
                        and a.sources[row.id].offerMap==currentMap then delivery=true;break end
                end
                if delivery then
                    for _,row in ipairs(a.rows) do
                        local s=a.sources[row.id]
                        if row.actionable and row.xpConfidence=="verified" and row.xp>0 and not row.partyDeferred
                            and not (row.delivery or row.crossChartWork or row.completionWindow)
                            and s and s.offerMap==currentMap and type(s.quest.levelingOfferPoints)=="table"
                            and type(s.quest.levelingOfferPoints[s.offerPlaceID])=="table"
                            and (not bestLocal or row.xp>bestLocal.xp) then
                            local ending=read(AT.GetLevelingSameChartPayout,row.id,currentMap,snapshot)
                            if ending then bestLocal,payout=row,ending end
                        end
                    end
                    if bestLocal then
                        for _,row in ipairs(a.rows) do
                            if row.delivery and row.xpConfidence=="verified" and row.xp>0 and not row.partyDeferred
                                and a.sources[row.id].offerMap==currentMap and bestLocal.xp>=row.xp*.60 then
                                row.laterDelivery=true
                                bestLocal.localPayoutFirst=payout
                            end
                        end
                    end
                end
            end
            if #a.rows>0 or a.reputationStarts>0 or a.materialChecks>0 then
                if slots and slots>0 and currentMap==p.map then
                    local bestOther=0
                    for _,row in ipairs(a.rows) do
                        if row.actionable and not row.partyDeferred and not row.materialsReady
                            and not row.delivery and not row.crossChartWork and not row.completionWindow
                            and row.xpConfidence=="verified" and a.sources[row.id].offerMap==currentMap then
                            bestOther=math.max(bestOther,row.xp)
                        end
                    end
                    if bestOther>0 then
                        for _,row in ipairs(a.rows) do
                            local proof=row.materialsReady
                            if proof and proof.map==currentMap and type(proof.x)=="number" and type(proof.y)=="number"
                                and not row.partyDeferred and not row.completionWindow
                                and row.xpConfidence=="verified" and row.xp>0 and row.xp>=bestOther*.80 then
                                a.materialApproaches=a.materialApproaches or {}
                                a.materialApproaches[#a.materialApproaches+1]=row
                                approachArea=a
                                if not checkedOrigin then origin=materialApproachPosition(snapshot);checkedOrigin=true end
                                row.materialsFirst=materialApproachNear(proof,origin) or nil
                            end
                        end
                    end
                end
                a.currentOfferSort=moved and currentMap or nil
                sortLevelingProspectRows(a)
                areas[#areas+1]=a
            end
        end
    end
    snapshot.levelingForecastFees=feeChecks.affordability
    return areas,AT.RankJourneyLevelingZones(areas,level,true,snapshot,slots),approachArea
end

local function recordedAreaFallback(areas,level)
    if not id(level) or level>=60 then return end
    local list={}
    for _,area in ipairs(areas) do
        -- A space/readiness problem is not a reason to leave current work.
        if #area.rows>0 then return end
        for _,row in ipairs(area.blocked) do
            if row.blockedReason=="log_full" or row.blockedReason=="capacity_unknown" then return end
        end
        if area.kind=="zone" and #area.recorded>0 then list[#list+1]=area end
    end
    if #list==0 then return end
    local function gap(a)
        return id(a.lo) and id(a.hi) and math.max(0,a.lo-level,level-a.hi) or 10
    end
    table.sort(list,function(a,b)
        if gap(a)~=gap(b) then return gap(a)<gap(b) end
        if a.here~=b.here then return a.here end
        if #a.recorded~=#b.recorded then return #a.recorded>#b.recorded end
        if a.name~=b.name then return a.name<b.name end
        return tostring(a.id)<tostring(b.id)
    end)
    for i=#list,6,-1 do list[i]=nil end
    return list
end

local planPhases={turn_in="turn_in",objective="objectives",pick_up="pick_up"}
local function rankedMap(area,item,snapshot)
    local source=item.actionable and area.sources and area.sources[item.id]
    local phase=planPhases[item.action]
    if not (source and phase) then return end
    local map=read(AT.GetLevelGuideRankedStepMap,source.quest,phase,source.offerMap,snapshot,area.kind)
    if id(map) then return map,source.quest,phase end
end
local function availabilityHint(areas,selected,capped)
    if capped then return "Level cap reached. Return to the guide for held quests, or open Dungeons." end
    local full,unknown
    for _,a in ipairs(selected and {selected} or areas) do
        if #a.rows>0 then
            return selected and "Remote preview never changes pins, routes, or quest tracking."
                or "Ranked by XP and estimated effort. Recorded leads are separate."
        end
        for _,q in ipairs(a.blocked) do
            full=full or q.blockedReason=="log_full"
            unknown=unknown or q.blockedReason=="capacity_unknown"
        end
    end
    if unknown then return "Quest-log space unknown. Confirmed pickups are not shown as ready." end
    if full then return "Quest log is full. Free a slot before taking another quest." end
    return "No confirmed quest actions. Browse recorded starts separately."
end
-- Presentation only: never merge the reward evidence tiers into one total.
local function rewardNumber(n)
    return (tostring(n):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function prospectEvidence(area)
    return area.confirmed or 0, area.verified or 0, area.pickupEstimated or 0,
        area.pickupUnknown or 0, area.leads or 0, area.pickupZero or 0
end
-- This is the same party-compatible XP set that can earn a Top 10
-- live rank. Keep separately offered group, zero-XP, and fee/reputation
-- rows available in the explicit zone preview, not in its plan totals.
function AT.GetLevelingPartyPlanEvidence(a)
    local preferred,zero=a.preferredCount or 0,a.preferredZero or 0
    return math.max(0,preferred-zero),a.preferredVerified or 0,a.preferredEstimated or 0,
        a.preferredUnknown or 0,math.max(0,(a.confirmed or 0)-preferred),zero
end
-- Top 10 reference lens only. The prospect census has already excluded
-- held, hidden, completed, wrong-faction, ineligible and locked starts.
-- Do not count unconfirmed bag finds or turn-in contacts, and never borrow
-- a cached XP result as a current native offer.
function AT.GetLevelingTop10CatalogQuest(area,row)
    if row.action=="investigate" and not row.actionable then
        local source=area.sources[row.id]
        local q=source and source.quest
        local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[row.id]
        -- A start coordinate alone does not identify ordinary outdoor
        -- content (e.g. Darkmoon or the Fishing Extravaganza).
        if q and q.status=="Recorded start" and d and (id(d[3])
            or row.recordedWorkChart and row.recordedWorkChart==area.map) then return q end
    end
end
function AT.GetLevelingCatalogComparison(area,level)
    local c={starts=0,followups=0,near=0,estimated=0,unknown=0,paidChecks=0}
    for _,row in ipairs(area.rows) do
        local q=AT.GetLevelingTop10CatalogQuest(area,row)
        if q then
            c.starts=c.starts+1
            if row.projected and row.projected.paidGate then c.paidChecks=c.paidChecks+1 end
            if row.chain then c.followups=c.followups+1 end
            if id(q.level) and q.level>=level-4 and q.level<=level+4 then c.near=c.near+1 end
            local xp=q.levelingEstimatedXP
            if id(xp) then c.estimated=c.estimated+xp else c.unknown=c.unknown+1 end
        end
    end
    return c
end
-- This receipt compares observations, not a second score. If the
-- current zone has no recommended start, show "none confirmed", never
-- "no quests exist" or "the character has completed the zone".
function AT.GetLevelingDecisionReceipt(winner,ranked,areas,snapshot)
    if not (winner and winner.prospects and snapshot and id(snapshot.level)
        and snapshot.level==read(UnitLevel,"player") and id(snapshot.currentMap)
        and snapshot.rawPlayerMap==read(C_Map and C_Map.GetBestMapForUnit,"player")) then return end
    local stamp=snapshot.levelingOfferIdentity
    local guid=characterKey()
    if not (guid and stamp and stamp.guid==guid and stamp.owner==AT.char
        and stamp.faction==read(UnitFactionGroup,"player")) then return end
    local here
    local physical=snapshot.currentPlaceID
    for _,a in ipairs(areas or ranked or {}) do if a.id==physical then here=a;break end end
    local compared,otherLocal
    local exception,localPayout,levelChoice,slot=winner.offerComparison,winner.payoutComparison,winner.nextLevelComparison,winner.slotComparison
    if exception or localPayout or levelChoice or slot then
        local other=(exception or localPayout or levelChoice or slot).otherId
        for _,a in ipairs(ranked or {}) do if a.id==other then compared=a;break end end
        otherLocal=compared and compared.id==physical
    elseif winner.id~=physical and id(snapshot.currentMap) and physical=="zone:"..snapshot.currentMap
        and safeTitle(snapshot.currentPlaceName) then
        compared,otherLocal=here,true
    else
        for _,a in ipairs(ranked or {}) do if a.id~=winner.id then compared=a;break end end
    end
    local aName=safeTitle(winner.name)
    local bName=compared and safeTitle(compared.name) or otherLocal and safeTitle(snapshot.currentPlaceName)
    if not aName then return end
    local function section(a,name,localComparison)
        local starts,reported,estimate,unknown,group,zero=AT.GetLevelingPartyPlanEvidence(a or {})
        local exclusions=localComparison and snapshot.levelingLocalExclusions
        return {name=name,confirmed=starts,group=group,
            reported=reported,estimated=estimate,unknown=unknown,zero=zero,scouts=a and a.leads or 0,
            reputation=a and a.reputationStarts or 0,fees=a and a.feeStarts or 0,
            paid=exclusions and exclusions.paid or 0,active=exclusions and exclusions.active or 0}
    end
    local result={recommended=section(winner,aName,winner.id==physical),localComparison=not not otherLocal,
        compared=bName and section(compared,bName,otherLocal) or nil,historyIncomplete=snapshot.historyLoaded~=true,
        incompleteComparison=not not exception,localPayout=compared and localPayout or nil,
        localNextLevel=compared and levelChoice or nil,slotPass=compared and slot or nil,level=snapshot.level}
    -- Scope and counts used by the true common-evidence override may be
    -- smaller than total current offers (party-deferred/known-zero work).
    if exception then
        result.xpProspects=exception.confirmed
        result.comparedXpProspects=exception.comparedConfirmed
        result.excludesZero=exception.excludesZero
    end
    return result
end
local function receiptCounts(s)
    local reported=(s.reported>0 or s.zero>0) and rewardNumber(s.reported).." XP reported" or "No XP reported"
    local estimated=s.estimated>0 and rewardNumber(s.estimated).." XP estimated" or "no estimate"
    return ("%s; %s; %d reward%s unknown."):format(reported,estimated,s.unknown,s.unknown==1 and "" or "s")
end
local function receiptScope(s)
    local parts={("%d plan starts"):format(s.confirmed)}
    if s.group>0 then parts[#parts+1]=("%d group offers outside plan"):format(s.group) end
    if s.reputation>0 then parts[#parts+1]=("%d offered with reputation needed for XP"):format(s.reputation) end
    if (s.fees or 0)>0 then parts[#parts+1]=("%d offered with coins needed for XP"):format(s.fees) end
    if s.scouts>0 then parts[#parts+1]=("%d unconfirmed leads"):format(s.scouts) end
    if s.paid>0 then parts[#parts+1]=("%d already done"):format(s.paid) end
    if s.active>0 then parts[#parts+1]=("%d already in your log"):format(s.active) end
    return table.concat(parts," / ")
end
-- Existing Compare caption only, not a rank, route or a plan action.
function AT.GetLevelingSameChartCompareReason(s,receipt,a,b)
    local proof=s and s.levelingSameChartCompare
    local owner=s and s.levelingOfferIdentity
    local who=characterKey()
    if not (proof and owner and receipt and receipt.compared and not receipt.localComparison
        and not (receipt.incompleteComparison or receipt.localPayout or receipt.localNextLevel or receipt.slotPass)
        and who and owner.guid==who and owner.owner==AT.char and owner.level==s.level
        and owner.faction==read(UnitFactionGroup,"player") and read(UnitLevel,"player")==owner.level
        and id(s.currentMap) and owner.rawMapID==s.currentMap and owner.rawMapID==s.rawPlayerMap
        and owner.rawMapID==read(C_Map and C_Map.GetBestMapForUnit,"player")
        and not s.localStarterUnreadable and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false) then return end
    local function matches(p,area,section,xp)
        local t=p and p.token
        local item=t and t.step
        local pickup=p and p.steps[1]
        local stats=p and p.evidence
        return t and t.area==area and t.snapshot==s and t.owner==owner.owner and t.character==who and t.faction==owner.faction
            and p.disposition=="actionable" and p.kind=="outdoor" and p.stage=="expedition"
            and p.id==area.id and p.mapID==area.map and section.name==area.name
            and section.confirmed==1 and section.reported==xp and section.group==0 and section.unknown==0
            and section.estimated==0 and section.zero==0 and (section.fees or 0)==0 and (section.reputation or 0)==0
            and item and item.actionable and item.action=="pick_up" and not item.partyDeferred
            and not (item.crossChartWork or item.completionWindow or item.delivery or item.fee or item.reputationGoal)
            and item.xpConfidence=="verified" and item.xp==xp
            and pickup and pickup.kind=="pickup" and pickup.actionable and pickup.questID==item.id and pickup.mapID==area.map
            and pickup.routeEvidence=="scene" and stats and stats.available==1 and stats.reportedXP==xp
            and stats.estimatedXP==0 and stats.unknownRewards==0
    end
    local name=safeTitle(receipt.compared.name)
    if name and matches(a,proof.localArea,receipt.recommended,proof.localXP)
        and matches(b,proof.other,receipt.compared,proof.otherXP) then
        return ("Same-zone pickup favored. %s has %s more reported XP; travel time not checked.")
            :format(name,rewardNumber(proof.otherXP-proof.localXP))
    end
end

function AT.FormatLevelingDecisionLine(receipt)
    if not receipt then return end
    local a,b=receipt.recommended,receipt.compared
    if not b then return a.name..": "..receiptScope(a).."." end
    local slot=receipt.slotPass
    if slot then
        return ("%d free %s: %s XP here after hand-in vs up to %s XP in %s before freeing space.")
            :format(slot.slots,slot.slots==1 and "slot" or "slots",rewardNumber(slot.localXP),rewardNumber(slot.remoteBound),b.name)
    end
    local advance=receipt.localNextLevel
    if advance then
        if advance.mixedHorizon then
            return ("%s: %s XP after a local hand-in can cover your next level. %s needs work across extra zones to reach it.")
                :format(a.name,rewardNumber(advance.localXP),b.name)
        elseif advance.remoteEstimated then
            return ("%s: %s reported XP from one local hand-in can cover your next level. %s has no reported rewards.")
                :format(a.name,rewardNumber(advance.localXP),b.name)
        elseif advance.prepared then
            return ("Materials in your bags. %s XP after hand-in if credited; %s has more total XP.")
                :format(rewardNumber(advance.localXP),b.name)
        elseif advance.count==2 then
            return ("%s: two local quests can cover the next level (%s XP after both hand-ins). %s has more total XP.")
                :format(a.name,rewardNumber(advance.localXP),b.name)
        elseif advance.count>2 then
            return ("%s: %d local quests can cover the next level (%s XP after all hand-ins). %s has more total XP.")
                :format(a.name,advance.count,rewardNumber(advance.localXP),b.name)
        end
        return ("%s: one quest can cover the next level (%s XP after hand-in). %s has more total XP.")
            :format(a.name,rewardNumber(advance.localXP),b.name)
    end
    local r=receipt.localPayout
    if r and r.nearbyGroup then
        return ("%s XP after hand-in here, group of %d suggested. %s pays %s XP with another zone needed.")
            :format(rewardNumber(r.reported),r.nearbyGroup,b.name,rewardNumber(r.comparedReported))
    elseif r and r.mixedTravel then
        return ("%s: %s XP here%s. %s: %s XP; every quest needs another zone. Travel time unknown.")
            :format(a.name,rewardNumber(r.reported),r.carriedPreparation and " with materials in bags" or "",
                b.name,rewardNumber(r.comparedReported))
    elseif r and r.fieldWork then
        return ("%s: %s XP here%s. %s: %s XP after field work; pick up in %s. Travel time unknown.")
            :format(a.name,rewardNumber(r.reported),r.carriedPreparation and " with materials in bags" or "",
                b.name,rewardNumber(r.comparedReported),r.pickupChart or "other zones")
    elseif r and r.carriedPreparation then
        return ("%s: %s XP reported; materials already in bags. %s: %s XP; %s unverified.")
            :format(a.name,rewardNumber(r.reported),b.name,rewardNumber(r.comparedReported),r.timed and "timed work" or "onward travel")
    elseif r and r.timed then
        return ("%s: %s reported XP from work here. %s: %s reported XP from timed quests; work time unverified.")
            :format(a.name,rewardNumber(r.reported),b.name,rewardNumber(r.comparedReported))
    elseif r then
        return ("%s: %s XP reported here. %s: %s XP after %s; onward travel unverified.")
            :format(a.name,rewardNumber(r.reported),b.name,rewardNumber(r.comparedReported),
                r.report and "off-chart hand-in" or "delivery")
    end
    local tail=(b.fees or 0)>0 and ("; %d need coins to finish"):format(b.fees)
        or b.paid>0 and ("; %d already done"):format(b.paid)
        or b.active>0 and ("; %d already in log"):format(b.active)
        or b.scouts>0 and ("; %d scout only"):format(b.scouts) or ""
    if receipt.incompleteComparison then
        return ("%s: %d vs %d %s in %s. XP incomplete."):format(a.name,
            receipt.xpProspects,receipt.comparedXpProspects,receipt.excludesZero and "XP prospects" or "confirmed",b.name)
    end
    return ("%s: %d confirmed; %s: %d confirmed%s."):format(a.name,a.confirmed,b.name,b.confirmed,tail)
end
local function showDecisionReceipt(button)
    local decision=button.receipt
    local tip=GameTooltip
    if not (decision and tip) then return end
    tip:SetOwner(button,"ANCHOR_TOP")
    tip:SetText("Why "..decision.recommended.name)
    local function line(s)
        tip:AddLine(s.name..": "..receiptScope(s),1,.87,.67,true)
        tip:AddLine(receiptCounts(s),.82,.90,.94,true)
    end
    line(decision.recommended)
    if decision.compared then line(decision.compared) end
    local slot=decision.slotPass
    if slot then
        tip:AddLine(("%s has more total XP. With %d free %s, you can start %s at %s here for %s reported XP after hand-in. Its remote first batch is up to %s XP. Finish quests to free slots; travel time is not compared.")
            :format(decision.compared.name,slot.slots,slot.slots==1 and "slot" or "slots",slot.slots==1 and "one quest" or ("%d quests"):format(slot.slots),
                slot.actor,rewardNumber(slot.localXP),rewardNumber(slot.remoteBound)),.85,.84,.75,true)
    end
    local advance=decision.localNextLevel
    if advance and advance.mixedHorizon then
        tip:AddLine(("%s: %s reported XP after hand-in here. %s offers %s total reported XP, but ordinary work plus any one proved extra chart adds at most %s. Travel time is unknown.")
            :format(advance.questName,rewardNumber(advance.localXP),decision.compared.name,rewardNumber(advance.remoteXP),
                rewardNumber(advance.singleChartBound)),.85,.84,.75,true)
    elseif advance and advance.remoteEstimated then
        tip:AddLine(("%s: %s reported XP after hand-in. The confirmed pickup is nearby, and its recorded work and recipient are in this zone. %s only has estimated or unknown rewards. No travel-time comparison.")
            :format(advance.questName,rewardNumber(advance.localXP),decision.compared.name),.85,.84,.75,true)
    elseif advance and advance.prepared then
        tip:AddLine(("%s: you carry %s. Accept from %s and check credit before returning to the same NPC for %s reported XP. %s has %s total reported XP; travel time is unknown.")
            :format(advance.questName,advance.prepared.list,advance.prepared.actor,rewardNumber(advance.localXP),
                decision.compared.name,rewardNumber(advance.remoteXP)),.85,.84,.75,true)
    elseif advance and advance.count>2 then
        tip:AddLine(("%s: %s reported XP after all %d hand-ins to %s. All pickups and recorded work are here; %s has %s across more quests. No time comparison.")
            :format(table.concat(advance.titles,", "),rewardNumber(advance.localXP),advance.count,advance.actor,
                decision.compared.name,rewardNumber(advance.remoteXP)),.85,.84,.75,true)
    elseif advance and advance.count==2 then
        tip:AddLine(("%s and %s: %s reported XP after both hand-ins to %s. Both pickups and all recorded work are here; %s has %s across more quests. No time comparison.")
            :format(advance.questName,advance.peerName,rewardNumber(advance.localXP),advance.actor,
                decision.compared.name,rewardNumber(advance.remoteXP)),.85,.84,.75,true)
    elseif advance then
        tip:AddLine(("%s reports %s XP after hand-in, enough for your current gap. Its pickup, objectives and recipient are in this zone. %s has %s reported XP across multiple quests; no time comparison.")
            :format(advance.questName,rewardNumber(advance.localXP),decision.compared.name,rewardNumber(advance.remoteXP)),
            .85,.84,.75,true)
    end
    local r=decision.localPayout
    if r and r.mixedTravel then
        tip:AddLine(("%s reported XP from verified work and hand-ins here. The %s XP in the other plan requires another zone for every quest: %d cross-zone field pickup%s and %d off-zone hand-in%s. Travel time is unknown.")
            :format(rewardNumber(r.reported),rewardNumber(r.comparedReported),r.fieldCount,r.fieldCount==1 and "" or "s",
                r.deliveryCount,r.deliveryCount==1 and "" or "s"),.85,.84,.75,true)
    elseif r and r.fieldWork then
        tip:AddLine(("%s reported XP from verified work and hand-in here. The %s XP alternative has pickups in %s before the objectives in %s. Travel time is unknown.")
            :format(rewardNumber(r.reported),rewardNumber(r.comparedReported),r.pickupChart or "other zones",decision.compared.name),
            .85,.84,.75,true)
    elseif r and r.timed then
        tip:AddLine(("%s reported XP from work with objectives and hand-in on this chart. %s reported XP from timed quests elsewhere. Finishing within those limits is not verified.")
            :format(rewardNumber(r.reported),rewardNumber(r.comparedReported)),.85,.84,.75,true)
    elseif r then
        tip:AddLine(("%s reported XP from work with objectives and hand-in on this chart. %s reported XP after %s. This is a first-action preference, not a faster-trip claim.")
            :format(rewardNumber(r.reported),rewardNumber(r.comparedReported),
                r.report and (r.destination and ("hand-in in "..r.destination) or "hand-in on other charts")
                    or r.destination and ("delivery to "..r.destination) or "delivery to other charts"),.85,.84,.75,true)
    end
    if r and r.carriedPreparation then
        tip:AddLine("The required materials for one quest are already in your bags. Accept it and verify credit before handing it in.",.85,.84,.75,true)
    end
    if r and r.nearbyGroup then
        tip:AddLine(("Auto found enough nearby party members for the suggested group of %d. Check that they are joining the quest. No quest credit or route is verified.")
            :format(r.nearbyGroup),.85,.84,.75,true)
    end
    if decision.incompleteComparison then
        tip:AddLine("Compared confirmed XP prospects because reward coverage differs.",.85,.84,.75,true)
    end
    if decision.historyIncomplete then tip:AddLine("Full quest history isn't available.",.85,.84,.75,true) end
    tip:AddLine("Scout leads and already completed markers aren't future XP. This comparison doesn't measure travel time.",.85,.84,.75,true)
    tip:Show()
end
local function prospectProgress(area,level,plan)
    if not id(level) or level>=60 then return end
    local _,reported,estimated,unknown
    if plan then _,reported,estimated,unknown=AT.GetLevelingPartyPlanEvidence(area)
    else _,reported,estimated,unknown=prospectEvidence(area) end
    local xp=reported+estimated
    if xp<=0 then return end
    local gain,ending,full=read(AT.ProjectLevelGuideCurrentLevels,level,xp)
    local projection=gain and (ending==60 and "Est. level 60" or not full and "At least level "..ending
        or (gain<.01 and "Est. <0.01 levels" or ("Est. +%.2f levels"):format(math.floor(gain*100)/100)))
    return projection and (unknown>0 and projection.." from listed XP" or projection)
end
local function prospectPreview(area,level,top)
    local count,reported,estimated,unknown,scouts,zero=prospectEvidence(area)
    local parts={("%d available"):format(count+(area.reputationStarts or 0)+(area.feeStarts or 0))}
    if (area.reputationStarts or 0)>0 then parts[#parts+1]=("%d require reputation to earn XP"):format(area.reputationStarts) end
    if (area.feeStarts or 0)>0 then parts[#parts+1]=("%d require coins before payout"):format(area.feeStarts) end
    if reported>0 or zero>0 then parts[#parts+1]=rewardNumber(reported).." reported XP" end
    if estimated>0 then parts[#parts+1]=rewardNumber(estimated).." estimated XP" end
    if unknown>0 then parts[#parts+1]=unknown.." rewards unknown" end
    if top then
        local catalog=AT.GetLevelingCatalogComparison(area,level)
        if catalog.starts>0 then parts[#parts+1]=catalog.starts.." catalog starts to check" end
        if catalog.estimated>0 then parts[#parts+1]=rewardNumber(catalog.estimated).." catalog est. XP" end
        if catalog.unknown>0 then parts[#parts+1]=catalog.unknown.." catalog rewards unknown" end
    elseif scouts>0 then parts[#parts+1]=scouts.." scouts" end
    parts[#parts+1]=prospectProgress(area,level)
    return table.concat(parts,"  /  ")
end
-- Top 10's local preview may explain a known future gate. Keep these
-- rows out of the plan, catalog estimate, clicks and location/pin paths.
function AT.GetLevelingTop10FrontierSide(area,snapshot)
    local stamp=snapshot and snapshot.levelingOfferIdentity
    local map=area and area.map
    local guid=stamp and characterKey()
    if not (guid and area.prospects and area.kind=="zone" and id(map)
        and AT.GetLevelingPartyPlanEvidence(area)>0 and area.id=="zone:"..map
        and map==snapshot.currentMap and area.id==snapshot.currentPlaceID and map==snapshot.rawPlayerMap
        and map==read(C_Map and C_Map.GetBestMapForUnit,"player") and read(IsInInstance)==false
        and read(UnitOnTaxi,"player")==false and snapshot.historyLoaded==true
        and stamp.rawMapID==map and stamp.owner==AT.char and stamp.guid==guid and stamp.faction==read(UnitFactionGroup,"player")
        and stamp.level==snapshot.level and read(UnitLevel,"player")==snapshot.level and snapshot.level<60) then return end
    return stamp.faction=="Alliance" and 1 or stamp.faction=="Horde" and 2 or nil
end
function AT.ReadLevelingTop10LockedFrontier(area,snapshot)
    local side=AT.GetLevelingTop10FrontierSide(area,snapshot)
    if not side then return end
    local Q,data=C_QuestLog,AT.ForeverLevelGuideQuests
    if not (Q and data and snapshot.completed and snapshot.listedQuestIDs) then return end
    local place
    for _,p in ipairs(snapshot.places or {}) do if p.id==area.id and p.map==area.map then place=p;break end end
    if not (place and type(place.lockedChains)=="table") then return end
    local out,seen={},{}
    for _,q in ipairs(place.lockedChains) do
        local def=data[q.id]
        local rule=def and read(AT.GetLevelGuideOutdoorPaidPrior,q.id,def,place)
        local family=rule and rule[10]
        local g=q.giver
        if not seen[q.id] and type(family)=="table" and #family>=2 and #family<=3 and not rule[12]
            and (rule[6]==0 or rule[6]==side) and rule[7]==area.map and q.min==rule[1] and q.level==rule[2]
            and q.name==rule[5] and safeTitle(q.name) and q.eligible==true and q.fits and not q.lowXP
            and q.locked and q.status=="Locked follow-up" and not (q.confirmed or q.held)
            and q.levelingOutdoorHardPrior=="unpaid_outdoor_prior"
            and g and g.map==area.map and g.entity==rule[8] and g.npc==rule[8] and g.name==rule[9]
            and not (g.displayOnly or g.startReference or g.pickup)
            and not (snapshot.listedQuestIDs[q.id] or snapshot.hiddenQuestIDs and snapshot.hiddenQuestIDs[q.id])
            and snapshot.completed[q.id]==false and read(Q.IsQuestFlaggedCompleted,q.id)==false
            and read(Q.IsOnQuest,q.id)==false and read(Q.IsQuestDisabledForSession,q.id)==false
            and read(Q.IsQuestTrivial,q.id)==false and read(Q.IsFailed,q.id)==false
            and read(Q.IsRepeatableQuest,q.id)==false and read(Q.IsQuestReplayable,q.id)~=true then
            local actor,entity=read(AT.MatchLevelGuideMapOfferContact,q.id,area.map,g.x,g.y,side)
            if actor==rule[9] and entity==rule[8] then
                local remaining,remainingIDs,titles,total,valid={},{},{},0,true
                for i,prior in ipairs(family) do
                    if not rule[11] or rule[11][i]==0 or rule[11][i]==side then
                        local prev=data[prior]
                        local title=prev and safeTitle(prev[9])
                        local listed=snapshot.listedQuestIDs[prior]
                        local active=read(Q.IsOnQuest,prior)
                        local state=read(Q.IsQuestFlaggedCompleted,prior)
                        if not (id(prior) and prior~=q.id and title and prev[8]==0
                            and not (snapshot.hiddenQuestIDs and snapshot.hiddenQuestIDs[prior])
                            and read(Q.IsRepeatableQuest,prior)==false and read(Q.IsQuestReplayable,prior)~=true
                            and read(Q.IsQuestDisabledForSession,prior)==false and read(Q.IsFailed,prior)==false
                            and (active==true and listed or active==false and not listed
                                and (state==false or state==true or snapshot.completed[prior]==true))) then valid=false;break end
                        total=total+1
                        if active==true or state==false and snapshot.completed[prior]~=true then
                            remaining[#remaining+1],remainingIDs[#remainingIDs+1]=title,prior
                            titles[title]=(titles[title] or 0)+1
                        end
                    end
                end
                local any=rule[11]~=nil and total>1
                if valid and #remaining>0 and (not any or #remaining==total) and total>0 then
                    for i,title in ipairs(remaining) do
                        if titles[title]>1 then remaining[i]=title.." (#"..remainingIDs[i]..")" end
                    end
                    local summary
                    if any then summary="Turn in any one: "..table.concat(remaining," or ")
                    else summary=("Turn in: %s (%d/%d done)"):format(table.concat(remaining," and "),total-#remaining,total) end
                    seen[q.id]=true
                    out[#out+1]={id=q.id,name=q.name,action="locked_followup",actionable=false,
                        recordedDetail=summary,remaining=remaining,remainingIDs=remainingIDs,any=any,total=total,paid=total-#remaining}
                end
            end
        end
    end
    table.sort(out,function(a,b)return a.name==b.name and a.id<b.id or a.name<b.name end)
    return out
end
local function areaProjection(area,level)
    local lo,hi=area.lo,area.hi
    local band=id(lo) and id(hi) and lo<=hi and hi<=60 and ("Levels %d-%d"):format(lo,hi) or "Level band unavailable"
    if area.prospects and area.confirmed==0 then
        return band..((area.reputationStarts or 0)>0 and "  |  Confirmed starts; reputation needed for XP"
            or (area.feeStarts or 0)>0 and "  |  Confirmed starts; coins needed before payout"
            or "  |  No confirmed pickups. Scout rewards depend on offers.")
    end
    local xp=area.prospects and (area.verified or 0)+(area.pickupEstimated or 0) or area.verified
    if not id(xp) then
        if area.prospects and (area.pickupZero or 0)>0 then
            return band.."  |  0 reported quest XP"..((area.pickupUnknown or 0)>0 and "; other rewards unknown" or "")
        end
        return band.."  |  No verified quest XP to project"
    end
    if not id(level) or level>=60 then return band.."  |  Current XP unavailable" end
    local gain,ending,full=read(AT.ProjectLevelGuideCurrentLevels,level,xp)
    if gain==nil then return band.."  |  Current XP unavailable" end
    local from=("%s  |  %d %squest XP: "):format(band,xp,area.prospects and (area.pickupEstimated or 0)>0 and "projected " or "verified ")
    -- This is an estimate at today's quest payouts, not a final reward
    -- promise when the character levels, conditions change, or a row expires.
    if ending==60 then return from.."est. reaches level 60 (cap)" end
    if not full then return from..("est. reaches level %d; later thresholds unknown"):format(ending) end
    local delta=math.floor(gain*100)
    local amount=delta>0 and ("+%.2f"):format(delta/100) or "<0.01"
    local levelNote=ending>level and (" (level %d)"):format(ending) or ""
    return from.."Est. "..amount.." levels"..levelNote
end
local function model()
    local m=AT.GuidedBatchModel
    if type(m)~="table" then return end
    for _,fn in ipairs({"Create","Restore","Save","Reconcile","Resume","Skip","UndoSkip","SetStrategy","SetDungeons","Rebuild"}) do
        if type(m[fn])~="function" then return end
    end
    return m
end
-- Only independently corroborated exact quest transitions are eligible.
-- These are chart/identity checks, not map pins, route endpoints or offers.
local acceptedObjectiveTransitions={
    [2937]={from=1411,actor="Master Gadrin",entity=3188,to=1425,faction="Horde",item=9324,label="Shadra's Venom"},
    [91548]={from=1454,actor="Zevrost",entity=3326,to=1419,faction="Horde",class="WARLOCK",item=246780,label="Heart of Vek'zol"},
}
local dynamicAcceptedHandoffs={
    [1469]={from=1425,actor="Rhapsody Shindigger",entity=5634,to=1453,recipient="Brohann Caskbelly",faction="Alliance"},
}
local function transitionMatchesCharacter(spec)
    if read(UnitFactionGroup,"player")~=spec.faction then return false end
    if not spec.class then return true end
    local _,class=read(UnitClass,"player")
    return class==spec.class
end
local function transitionMatchesOffer(spec,q)
    if not q then return false end
    -- Prefer the exact creature from the current native offer. A known
    -- wrong creature or non-creature cannot fall back to its display name.
    if q.journeyLiveOfferEntity~=nil then return q.journeyLiveOfferEntity==spec.entity end
    local locale=read(GetLocale)
    return (locale==nil or locale=="enUS" or locale=="enGB") and q.journeyLiveOfferActor==spec.actor
end
-- The expedition is a view of the UNACCEPTED outdoor forecast. Camp
-- numbers express a suggested visit order, never a traversable polyline.
-- No scan of the active log, waypoint call or saved quest state lives here.
-- Named stops require a matching chart, actor and recorded location.
-- Other contacts can share a *nearby* stop, never inherit a name by title.
local fieldHubs={
    [1444]={
        ["Jangdor Swiftstrider"]={.7445,.4297,"Camp Mojache"},
        ["Orwin Gizzmick"]={.7565,.443,"Camp Mojache"},
        ["Hadoken Swiftstrider"]={.7489,.4259,"Camp Mojache"},
        ["Rok Orhan"]={.741,.4496,"Camp Mojache"},
        ["Krueg Skullsplitter"]={.7598,.4279,"Camp Mojache"},
        ["Talo Thornhoof"]={.7612,.4377,"Camp Mojache"},
    },
    [1446]={
        ["Haughty Modiste"]={.6658,.2236,"Steamwheedle Port"},
        ["Security Chief Bilgewhizzle"]={.6703,.2392,"Steamwheedle Port"},
        ["Stoley"]={.6706,.2398,"Steamwheedle Port"},
    },
}
-- Reviewed field pairs, not a proximity heuristic. Each pair is pinned to
-- exact Forever quest/objective IDs and a shared observed corpse source.
-- Elsewhere, even identical NPC names or nearby givers say nothing about
-- shared field work. The observations support "can drop", not a rate.
local fieldSweeps={
    {map=1446,kill=8366,loot=8365,mob=7855,item=20519,
        mobText="Southsea Pirate",itemText="Southsea Pirate Hats"},
    {map=1434,kill=192,loot=570,mob=684,item=3838,
        mobText="Shadowmaw Panther",itemText="Shadowmaw Claws"},
    {map=1434,kill=196,loot=572,mob=687,item=3863,
        mobText="Jungle Stalker",itemText="Jungle Stalker Feathers"},
}
local pairedFieldMembership={[195]=568,[568]=195}
for _,r in ipairs(fieldSweeps) do
    pairedFieldMembership[r.kill],pairedFieldMembership[r.loot]=r.loot,r.kill
end
local function hasSweepObjective(quest,kind,target)
    local q=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[quest]
    local objectives=q and q[10]
    for _,o in ipairs(type(objectives)=="table" and objectives or {}) do
        if o[1]==kind and o[2]==target and id(o[3]) then return true end
    end
end
local function observedSweepDrop(item,mob)
    local db=AT.ObservedQuestDrops and AT.ObservedQuestDrops.items
    for _,o in ipairs(db and db[item] or {}) do
        if o[1]==mob and o[6]==0 and id(o[2]) and id(o[3]) and o[2]<=o[3]
            and id(o[4]) and o[4]>=3 then return true end
    end
end
-- Exact packaged outdoor kill records at four mutually matching fields.
-- This is a small shared-target alternative, never a shared-credit promise.
local function sharedRaptorField(area,quest)
    if area.map~=1434 or (quest~=195 and quest~=568) or read(UnitFactionGroup,"player")~="Horde"
        or read(IsInInstance)~=false or not hasSweepObjective(195,1,686) or not hasSweepObjective(568,1,686) then return end
    local db=AT.NQTDB and AT.NQTDB.ObjectiveSpots
    local a,b={},{}
    local function points(quest,counter,data)
        for _,o in pairs(db and db[quest] or {}) do
            if o[1]=="monster" and o[2]==686 and o[3]==counter then
                for _,p in ipairs(o[4] or {}) do
                    if p[1]==1434 and type(p[2])=="number" and p[2]>0 and p[2]<1
                        and type(p[3])=="number" and p[3]>0 and p[3]<1 then
                        data[("%.4f:%.4f"):format(p[2],p[3])]=true
                    end
                end
            end
        end
    end
    points(195,10,a);points(568,15,b)
    local shared=0
    for point in pairs(a) do if b[point] then shared=shared+1 end end
    return shared>=2
end

local function raptorFieldPair(area,quest,byID)
    local partner=(quest==195 or quest==568) and byID[quest==195 and 568 or 195]
    if partner and partner.item.actionable and not partner.item.partyDeferred and partner.x and partner.map==1434
        and sharedRaptorField(area,quest) then
        return partner,"Pick up both quests before hunting Lashtail Raptors. Those are enemies both quests require. Check both counters as you go; finish each quest's remaining work separately.",true,"Lashtail Raptors"
    end
end

-- A same-contact stop is not shared field work. Require a unique exact
-- recorded starter NPC in the named *live* pickup and the same native
-- map point. Nearness, shared names, world objects and browse leads fail.
local function pickupContact(area,item,current)
    if not (item and item.actionable and item.action=="pick_up" and id(current)
        and not item.partyDeferred and read(IsInInstance)==false) then return end
    local src=area.sources[item.id]
    if not (src and src.offerMap==current) then return end
    local q,place=src.quest,src.offerPlaceID
    local source=q.journeyOffers and q.journeyOffers[place]
    if not hasOffer(q,place) or read(C_QuestLog and C_QuestLog.IsOnQuest,item.id)==true
        or read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,item.id)==true then return end
    local point=q.levelingOfferPoints and q.levelingOfferPoints[place]
    local actor=q.journeyNativeOfferActors and safeTitle(q.journeyNativeOfferActors[place])
    if not (type(point)=="table" and point.map==current and actor and item.giver==actor) then return end
    local chart=read(C_Map and C_Map.GetMapInfo,current)
    if not (type(chart)=="table" and ordinary(chart.mapType) and chart.mapType==3) then return end
    local faction=read(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side then return end
    local liveID
    if source=="gossip" or source=="greeting" or source=="detail" then
        liveID=q.journeyLiveOfferEntity
        if not id(liveID) or actor~=q.journeyLiveOfferActor then return end
    elseif source~="map_offer" then return end
    local rows=AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[item.id]
    local contact
    for _,r in ipairs(rows or {}) do
        if r[1]==current and r[6]==actor and (r[4]==0 or r[4]==side)
            and ordinary(point.x) and ordinary(point.y) and type(point.x)=="number" and type(point.y)=="number"
            and point.x>0 and point.x<1 and point.y>0 and point.y<1
            and math.abs(r[2]-point.x)+math.abs(r[3]-point.y)<=.0015 then
            if r[7]==1 or not id(r[5]) or liveID and r[5]~=liveID
                or contact and contact.npc~=r[5] then return end
            contact={map=current,x=point.x,y=point.y,npc=r[5],actor=actor,faction=faction}
        end
    end
    return contact
end
-- A stock QuestPOIMapInfo has no native actor name. The character's
-- start POI proves only availability; corroborate the exact NPC with
-- independent starter records *for preview*, never for Follow/Track,
-- Chapter handoffs, explicit route endpoints or saved consent.
local function stockPreviewContact(area,item,snapshot)
    local current=snapshot.currentMap
    local stamp=snapshot.levelingOfferIdentity
    local who=characterKey()
    local faction=read(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not (item.actionable and item.action=="pick_up" and not item.partyDeferred
        and item.actorEvidence=="catalog_match" and id(current) and who and side
        and type(stamp)=="table" and stamp.owner==AT.char and stamp.guid==who
        and stamp.level==snapshot.level and stamp.level==read(UnitLevel,"player")
        and stamp.faction==faction and stamp.rawMapID==current
        and read(C_Map and C_Map.GetBestMapForUnit,"player")==current
        and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false) then return end
    local chart=read(C_Map and C_Map.GetMapInfo,current)
    if not (ordinary(chart) and type(chart)=="table" and ordinary(chart.mapType)
        and chart.mapType==3) then return end
    local version,build=read(GetBuildInfo)
    local locale=read(GetLocale)
    build=tonumber(build)
    if not (version=="1.60.1" and (build==71139 or build==71309 or build==71346)
        and (locale=="enUS" or locale=="enGB")) then return end
    local src=area.sources[item.id]
    local place=src and src.offerPlaceID
    local q=src and src.quest
    local p=q and q.levelingOfferPoints and q.levelingOfferPoints[place]
    local Q=C_QuestLog
    if not (src and src.offerMap==current and q.confirmed and not q.held and not q.locked
        and not q.lowXP and not q.journeyUnavailable and q.status=="Pick up"
        and q.journeyOffers and q.journeyOffers[place]=="map_offer"
        and type(p)=="table" and p.stockAnonymous and p.map==current
        and id(p.catalogEntity) and item.giver==p.catalogActor and safeTitle(p.catalogActor)
        and read(Q and Q.IsOnQuest,item.id)==false
        and read(Q and Q.IsQuestDisabledForSession,item.id)~=true
        and read(Q and Q.IsQuestTrivial,item.id)~=true
        and snapshot.completed and snapshot.completed[item.id]==false) then return end
    local actor,entity=read(AT.MatchLevelGuideMapOfferContact,item.id,current,p.x,p.y,side)
    if actor~=p.catalogActor or entity~=p.catalogEntity then return end
    -- In addition to uniqueness across both sources, require a tight
    -- native point match to one ordinary NPC, not a neighbor or object.
    local function exact(rows)
        for _,r in ipairs(rows and rows[item.id] or {}) do
            if r[1]==current and (r[4]==side or r[4]==0) and r[5]==entity and r[6]==actor and r[7]~=1
                and math.abs(r[2]-p.x)+math.abs(r[3]-p.y)<=.0015 then return true end
        end
    end
    if exact(AT.LevelGuideQuestGivers) or exact(AT.LevelGuideMoreOffers) then
        return {map=current,x=p.x,y=p.y,npc=entity,actor=actor,faction=faction}
    end
end
function AT.GetLevelingLocalComparisonContact(a,row,s)
    return pickupContact(a,row,s.currentMap) or stockPreviewContact(a,row,s)
end
local function sameContact(a,b)
    return a and b and a.map==b.map and a.x==b.x and a.y==b.y and a.npc==b.npc
        and a.actor==b.actor and a.faction==b.faction
end
-- Some vendors display alternate progress tiers at once. Do not tell
-- players to take both sides of a known choice or sequential quest line.
local pickupChoices={
    [1367]="centaur",[1368]="centaur",[94872]="centaur",[94873]="centaur",
    [5042]="shard",[5043]="shard",[5044]="shard",[5045]="shard",[5046]="shard",[889]="shard",[5052]="shard",
    [2747]="egg",[2748]="egg",[2749]="egg",[2750]="egg",
}
local function pickupCompatible(a,b)
    if a.completionWindow or b.completionWindow then return false end
    if a.name==b.name or pickupChoices[a.id] and pickupChoices[a.id]==pickupChoices[b.id] then return false end
    local db=AT.NQTDB
    local function linked(start,goal)
        local seen,stack={}, {start}
        for i=1,24 do
            if #stack==0 then return false end
            local q=table.remove(stack)
            if q==goal then return true end
            if not seen[q] then
                seen[q]=true
                local hard=db and db.RecordedStartPrerequisites
                local advisory=db and db.GuideChainPredecessors
                for _,p in ipairs(hard and hard[q] or {}) do stack[#stack+1]=p end
                for _,p in ipairs(advisory and advisory[q] or {}) do stack[#stack+1]=p end
            end
        end
        return #stack>0 -- prefer separate stops if the dependency scan cannot settle
    end
    return not linked(a.id,b.id) and not linked(b.id,a.id)
end
AT.LookupIndependentLevelingSlotPair=pickupCompatible

-- Match each native pickup independently. Every member starts and pays
-- at the same verified NPC; all objectives are already proved on this chart.
function AT.GetLevelingLocalLevelCourse(area,rows,s)
    if #rows<2 or #rows>4 then return end
    local start
    local contacts,used={},{}
    for i,item in ipairs(rows) do
        for j=1,i-1 do
            if not pickupCompatible(item,rows[j]) then return end
        end
        local contact=pickupContact(area,item,area.map) or stockPreviewContact(area,item,s)
        if not contact then return end
        start=start or contact
        if contact.map~=start.map or contact.npc~=start.npc or contact.actor~=start.actor
            or contact.faction~=start.faction then return end
        local ending=read(AT.GetLevelingSameChartPayout,item.id,area.map,s)
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[item.id]
        if not (ending and ending.entity==start.npc and ending.actor==start.actor
            and def and type(def[10])=="table") then return end
        -- Tight point agreement for each pair, not a chained tolerance.
        contacts[i]=contact
        for j=1,i-1 do
            local other=contacts[j]
            if math.abs(contact.x-other.x)+math.abs(contact.y-other.y)>.003 then return end
        end
        for _,o in ipairs(def[10]) do
            if o[1]==2 then
                if not id(o[2]) or used[o[2]] and used[o[2]]~=item.id then return end
                used[o[2]]=item.id
            end
        end
    end
    return start.actor
end
-- Within a small local forecast, partition by exact live NPC starts;
-- an incomplete/disqualified member can never lend a reward to its group.
function AT.GetLevelingIndependentLocalCourses(area,s,limit,slots)
    local faction=read(UnitFactionGroup,"player")
    if not (id(limit) and limit<=4 and area.map==s.currentMap and s.currentPlaceID==area.id
        and faction and read(UnitIsDeadOrGhost,"player")==false and read(IsInInstance)==false
        and read(UnitOnTaxi,"player")==false and read(IsInRaid)==false) then return end
    local Q=C_QuestLog
    local groups,contacts={},0
    for _,row in ipairs(area.rows) do
        if row.actionable and row.action=="pick_up" and row.giver and not row.partyDeferred then
            local start=pickupContact(area,row,area.map) or stockPreviewContact(area,row,s)
            if start and start.faction==faction then
                local npc=start.npc
                if not groups[npc] then groups[npc]={actor=start.actor,rows={},sum=0};contacts=contacts+1 end
                local g=groups[npc]
                if not g.blocked then
                    local q=row.id
                    local src=area.sources[q]
                    local live=read(_G.GetQuestLogRewardXP,q)
                    if not id(live) then live=read(Q.GetQuestRewardXP,q) end
                    if not (src and src.offerMap==area.map and src.offerPlaceID==area.id
                        and src.quest and src.quest.eligible==true and src.quest.confirmed==true
                        and safeTitle(row.name) and safeTitle(read(AT.GetLevelingFieldGoal,q)) and g.actor==start.actor and row.xpConfidence=="verified" and id(row.xp) and live==row.xp
                        and not (row.groupAdvice or row.materialsReady or row.reputationGoal or row.delivery
                            or row.crossChartWork or row.completionWindow or row.fee or row.objectStarter)
                        and s.completed and s.completed[q]==false and read(Q.IsOnQuest,q)==false
                        and read(Q.IsQuestFlaggedCompleted,q)==false and read(Q.IsQuestDisabledForSession,q)==false
                        and read(Q.IsQuestTrivial,q)==false and read(Q.IsRepeatableQuest,q)==false
                        and read(Q.IsQuestReplayable,q)==false and read(Q.GetRequiredMoney,q)==0) then
                        g.blocked=true
                    else
                        g.rows[#g.rows+1]=row;g.sum=g.sum+row.xp
                    end
                end
            end
        end
    end
    if contacts<2 then return end -- the original whole-zone comparison still applies
    local options={}
    for npc,g in pairs(groups) do
        local rows=g.rows
        if not g.blocked and #rows>=2 and #rows<=limit then
            local scoped={id=area.id,kind="zone",map=area.map,here=true,rows=rows,sources=area.sources,
                preferredVerified=g.sum,preferredEstimated=0,preferredUnknown=0,preferredCount=#rows,preferredZero=0}
            local localWork=read(AT.GetLevelingLocalPayoutEvidence,scoped,s,slots)
            local actor=localWork and not localWork.carriedPreparation and read(AT.GetLevelingLocalLevelCourse,area,rows,s)
            if actor and localWork.count==#rows and localWork.reported==g.sum then
                local ids,titles,least={}, {},rows[1].xp
                for i,r in ipairs(rows) do
                    ids[i],titles[i]=r.id,r.name
                    least=math.min(least,r.xp)
                end
                options[#options+1]={npc=npc,actor=actor,quest=ids[1],questName=titles[1],peer=ids[2],peerName=titles[2],
                    titles=titles,ids=ids,count=#ids,localXP=g.sum,least=least}
            end
        end
    end
    if #options==0 then return end
    table.sort(options,function(a,b)
        if a.count~=b.count then return a.count<b.count end
        if a.localXP~=b.localXP then return a.localXP>b.localXP end
        return a.quest<b.quest
    end)
    return options
end
-- Read only the selected course, and only where the current itinerary
-- still contains its genuine matching contact. Manual area previews
-- keep their usual order and all other quests remain browsable.
function AT.GetLevelingRankedCourseEntries(area,plan,capacity)
    local course=area.nextLevelComparison
    if not (course and course.ids and id(capacity) and capacity>=course.count) then return end
    local first=plan.byID[course.quest]
    local ref=first and first.previewContact
    if not (ref and ref.npc==course.npc and ref.actor==course.actor and ref.map==area.map) then return end
    if course.independentSingle then
        local p=course.localContact
        if p and ref.x==p.x and ref.y==p.y and first.item.xp==course.localXP
            and first.item.actionable and first.item.xpConfidence=="verified" then return first end
        return
    end
    local peers={}
    for i=2,#course.ids do
        local e=plan.byID[course.ids[i]]
        local at=e and e.previewContact
        if not (at and at.npc==ref.npc and at.actor==ref.actor and at.map==ref.map and at.faction==ref.faction
            and math.abs(at.x-ref.x)+math.abs(at.y-ref.y)<=.003) then return end
        peers[#peers+1]=e
    end
    return first,peers,ref
end
-- Keep the two-member evidence API for adjacent planner paths/tests.
function AT.GetLevelingLocalLevelPair(area,first,peer,s)
    return AT.GetLevelingLocalLevelCourse(area,{first,peer},s)
end

local function contactCompanions(plan,active,slots,previewOnly)
    local contact=previewOnly and active.previewContact or active.contact
    if not (slots and slots>1 and contact) then return end
    local group,total={},1
    for offset=1,#plan.entries-1 do
        local e=plan.entries[(active.ordinal-1+offset)%#plan.entries+1]
        if sameContact(contact,previewOnly and e.previewContact or e.contact) and pickupCompatible(active.item,e.item) then
            local compatible=true
            for _,other in ipairs(group) do
                if not pickupCompatible(other.item,e.item) then compatible=false;break end
            end
            if compatible then
                total=total+1
                if #group<slots-1 then group[#group+1]=e end
            end
        end
    end
    if #group>0 then return group,total,contact end
end

local function localStopPayment(e,contact,snapshot)
    local Q=C_QuestLog
    local i=e.item
    local q=i.id
    if not (i.actionable and not i.partyDeferred and not i.groupAdvice and not i.completionWindow
        and not i.crossChartWork and not i.delivery and i.xpConfidence=="verified" and id(i.xp)
        and read(Q and Q.IsRepeatableQuest,q)==false
        and snapshot.completed and snapshot.completed[q]==false) then return end
    local endAt=read(AT.GetLevelingSameChartPayout,q,contact.map,snapshot)
    if not (endAt and endAt.actor==contact.actor and endAt.entity==contact.npc) then return end
    local rec=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    local expected=rec and rec[10]
    local db=AT.NQTDB
    local obs=db and db.ObjectiveSpots and db.ObjectiveSpots[q]
    -- Some audited multi-target work is recorded separately. Use
    -- that source only when the ordinary corpus has no record, never
    -- to replace disagreement, and reconcile the whole set below.
    if obs==nil and db and db.ExactDuplicateApproaches and db.ExactDuplicateApproaches[q] then
        local version,build=read(GetBuildInfo)
        if version=="1.60.1" and (build=="71139" or build=="71309" or build=="71346") then
            obs=db.ExactDuplicateApproaches[q]
        end
    end
    if not (rec and rec[4]==0 and type(expected)=="table" and #expected>0 and #expected<=8
        and type(obs)=="table") then return end
    -- Reconcile every objective, not merely one convenient map record.
    -- Unknown, alternate-chart or extra points get no same-chart claim.
    local matched={}
    for _,o in ipairs(expected) do
        local kind=o[1]==1 and "monster" or o[1]==2 and "item"
        if not kind then return end
        local index
        for k,r in pairs(obs) do
            if r[1]==kind and r[2]==o[2] and r[3]==o[3] then
                if index or matched[k] or type(r[4])~="table" or #r[4]<1 or #r[4]>128 then return end
                for _,p in ipairs(r[4]) do
                    if p[1]~=contact.map or type(p[2])~="number" or p[2]<=0 or p[2]>=1
                        or type(p[3])~="number" or p[3]<=0 or p[3]>=1 then return end
                end
                index=k
            end
        end
        if not index then return end
        matched[index]=true
    end
    for k in pairs(obs) do if not matched[k] then return end end
    return {id=q,name=i.name,xp=i.xp}
end

-- Count only distinct reported rewards, after doing each quest and
-- returning for payment. A matching pickup is not proof of work location.
function AT.GetLevelingLocalStopYield(area,first,group,contact,snapshot)
    if not (group and contact and contact.map==snapshot.currentMap and area.map==contact.map
        and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false) then return end
    local level=read(UnitLevel,"player")
    local xp,maximum=read(UnitXP,"player"),read(UnitXPMax,"player")
    if not (id(level) and level<60 and level==snapshot.level and type(xp)=="number" and xp>=0
        and xp%1==0 and id(maximum) and xp<maximum) then return end
    local gap=maximum-xp
    local a=localStopPayment(first,contact,snapshot)
    if not a then return end
    local result={members={a},xp=a.xp,needed=gap,contact=contact.actor}
    local solo=a.xp>=gap and a or nil
    for i=1,math.min(3,#group) do
        local more=localStopPayment(group[i],contact,snapshot)
        if more and more.id~=a.id then
            result.members[#result.members+1]=more
            result.xp=result.xp+more.xp
            if more.xp>=gap and (not solo or more.xp>solo.xp) then solo=more end
        end
    end
    if #result.members<2 then return end
    result.covers=not solo and result.xp>=gap
    result.solo=solo
    return result
end

function AT.SameLevelingRewardStop(a,b)
    if not a or not b then return not a and not b end
    if not sameContact(a.contact,b.contact) or #a.members~=#b.members
        or (a.oneSlot==true)~=(b.oneSlot==true) or a.camp~=b.camp
        or (a.secondContact or b.secondContact) and not sameContact(a.secondContact,b.secondContact) then return false end
    for i,r in ipairs(a.members) do
        local other=b.members[i]
        if r.id~=other.id or r.xp~=other.xp or r.name~=other.name then return false end
    end
    return true
end

-- A live group is not a common objective, route, or ready reward. Carry
-- only the already qualified reward members into their individual stages.
function AT.BuildLevelingRewardStop(stop,contact,area,pickup)
    if not (stop and stop.covers and contact and pickup and area.map==contact.map) then return end
    local members=stop.members
    local steps={pickup}
    if stop.oneSlot then
        local first,second=members[1],members[2]
        local nextContact=stop.secondContact or contact
        local firstGoal=first and safeTitle(read(AT.GetLevelingFieldGoal,first.id))
        local secondGoal=second and safeTitle(read(AT.GetLevelingFieldGoal,second.id))
        if not (firstGoal and secondGoal and #members==2 and pickup.questID==first.id) then return end
        steps[2]={kind="objectives",title=first.name,detail=firstGoal,questID=first.id,routeEvidence="unknown",actionable=false}
        steps[3]={kind="turnin",title="Hand in "..first.name,detail="Return to "..contact.actor.." to free the quest-log slot.",
            actor=contact.actor,questID=first.id,mapID=contact.map,routeEvidence="unknown",actionable=false}
        steps[4]={kind="pickup",title=second.name,detail="Recheck with "..nextContact.actor.." after the first hand-in and a free slot.",
            actor=nextContact.actor,questID=second.id,mapID=nextContact.map,routeEvidence="unknown",actionable=false}
        steps[5]={kind="objectives",title=second.name,detail=secondGoal,questID=second.id,routeEvidence="unknown",actionable=false}
        steps[6]={kind="turnin",title="Hand in "..second.name,detail="Return to "..nextContact.actor.." after the second quest is complete.",
            actor=nextContact.actor,questID=second.id,mapID=nextContact.map,routeEvidence="unknown",actionable=false}
        return steps,{pickup,steps[3],steps[4]},
            {contact=contact,members=members,oneSlot=true,secondContact=stop.secondContact,camp=stop.camp}
    end
    for _,r in ipairs(members) do
        local goal=safeTitle(read(AT.GetLevelingFieldGoal,r.id))
        if not goal or not safeTitle(r.name) then return end
        steps[#steps+1]={kind="objectives",title=r.name,detail=goal,questID=r.id,
            mapID=contact.map,routeEvidence="unknown",actionable=false}
    end
    local finish={kind="turnin",title=("Return to %s"):format(contact.actor),
        detail=("Turn in each of your %d quests here for its own reward."):format(#members),
        actor=contact.actor,mapID=contact.map,routeEvidence="unknown",actionable=false}
    steps[#steps+1]=finish
    local compact={pickup,{kind="objectives",title=("Complete %d separate quests"):format(#members),
        detail="Preview for each objective; finish each quest before handing it in.",
        mapID=contact.map,routeEvidence="unknown",actionable=false},finish}
    return steps,compact,{contact=contact,members=members}
end

local function contactPlanText(item,contact,group,total)
    local names={item.name}
    for i=1,math.min(#group,3) do names[#names+1]=group[i].item.name end
    local count=1+#group
    local summary=count==2 and total==2 and "Pick up both" or ("Pick up %d of %d"):format(count,total)
    local remaining=count-#names
    return summary.." from "..contact.actor.." before starting the objectives: "..table.concat(names,"; ")
        ..(remaining>0 and ("; %d more"):format(remaining) or "")..". Complete each quest’s objectives separately."
end

local function fieldPartner(area,active,byID,slots)
    if not slots or slots<2 or not active.item.actionable or active.item.partyDeferred or active.item.completionWindow
        or not active.x or active.map~=area.map then return end
    local locale=read(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local quest=active.item.id
    for _,s in ipairs(fieldSweeps) do
        if s.map==area.map and (s.kill==quest or s.loot==quest) then
            local partner=byID[s.kill==quest and s.loot or s.kill]
            if partner and partner.item.actionable and not partner.item.partyDeferred and not partner.item.completionWindow
                and partner.x and partner.map==area.map
                and hasSweepObjective(s.kill,1,s.mob) and hasSweepObjective(s.loot,2,s.item)
                and observedSweepDrop(s.item,s.mob) then
                return partner,("Pick up both quests before starting field work. %s is a kill objective and can drop %s for the other quest. Finish the remaining objectives for each quest separately."):format(s.mobText,s.itemText),false,s.mobText
            end
        end
    end
    return raptorFieldPair(area,quest,byID)
end

-- Outdoor Compare uses the same signed field pairs as the Atlas. The
-- extra checks keep an ordinary recorded or remote map lead out of a
-- new ordered plan. Nothing here proves travel, a rate or shared credit.
function AT.CompareLevelingFieldPair(a,first,order,s,slots)
    if not (first and id(slots) and slots>=2 and a.map==s.currentMap and a.map==s.rawPlayerMap) then return end
    local other,description,_,target=fieldPartner(a,first,order.byID,slots)
    if not (other and other.item.id~=first.item.id and safeTitle(target) and safeTitle(description)) then return end
    local version,build=read(GetBuildInfo)
    build=tonumber(build)
    if version~="1.60.1" or build~=71139 and build~=71309 and build~=71346 then return end
    local who=characterKey()
    local stamp=s.levelingOfferIdentity
    local live=read(C_Map and C_Map.GetBestMapForUnit,"player")
    local faction=read(UnitFactionGroup,"player")
    if not (who and id(live) and live==a.map and type(stamp)=="table"
        and stamp.owner==AT.char and stamp.guid==who and stamp.rawMapID==live
        and (faction=="Alliance" or faction=="Horde") and stamp.faction==faction
        and stamp.level==s.level and s.level==read(UnitLevel,"player")
        and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false and read(IsInRaid)==false) then return end
    local Q=C_QuestLog
    local function retain(e)
        local contact=e.previewContact
        local q=e.item.id
        if not (contact and contact.map==live and e.map==live and contact.faction==faction and id(contact.npc)
            and contact.x==e.x and contact.y==e.y and e.item.giver==contact.actor
            and e.item.actionable and not (e.item.partyDeferred or e.item.completionWindow
                or e.item.materialsReady or e.item.delivery or e.item.crossChartWork or knownNoXP(e.item))
            and s.completed and s.completed[q]==false
            and read(Q and Q.IsOnQuest,q)==false and read(Q and Q.IsQuestFlaggedCompleted,q)==false
            and read(Q and Q.IsQuestDisabledForSession,q)==false
            and read(Q and Q.IsQuestTrivial,q)~=true and read(Q and Q.IsRepeatableQuest,q)==false) then return end
        return {quest=q,contact=contact,xp=e.item.xp,confidence=e.item.xpConfidence}
    end
    local x,y=retain(first),retain(other)
    if x and y then
        return other,{first=x,second=y,level=s.level,owner=AT.char,character=who,
            map=live,faction=faction,build=build,description=description,target=target}
    end
end

function AT.SameLevelingFieldPair(a,b)
    if a==b then return true end
    if not (a and b and a.owner==b.owner and a.character==b.character and a.level==b.level
        and a.map==b.map and a.faction==b.faction and a.build==b.build and a.target==b.target and a.description==b.description) then return false end
    for _,k in ipairs({"first","second"}) do
        local x,y=a[k],b[k]
        if not (x and y and x.quest==y.quest and x.xp==y.xp and x.confidence==y.confidence and sameContact(x.contact,y.contact)) then return false end
    end
    return true
end

-- One held quest can share a field with one new pickup. This is
-- separate from two NEW offers and never contributes held-quest XP or
-- changes the ranked itinerary. Stock objective rows need not carry IDs;
-- match every full English caption and typed counter rather than order.
local function heldFieldTarget(q,def,kind,target)
    local Q=C_QuestLog
    local data=def and def[10]
    local live=read(Q and Q.GetQuestObjectives,q)
    if not (type(data)=="table" and #data>=1 and #data<=8 and type(live)=="table" and #live==#data) then return end
    for k in pairs(live) do if not id(k) or k>#data then return end end
    local seen,found={},nil
    for i=1,#data do
        local o=live[i]
        if not ordinary(o) or type(o)~="table" then return end
        local t,n,credit,done,caption=o.type,o.numRequired,o.numFulfilled,o.finished,o.text
        if not (ordinary(t) and (t=="monster" or t=="item") and id(n)
            and ordinary(credit) and type(credit)=="number" and credit>=0 and credit<=n and credit%1==0
            and ordinary(done) and done==(credit==n) and safeTitle(caption)) then return end
        local have,want,label=caption:match("^%s*(%d+)%s*/%s*(%d+)%s+(.+)$")
        if not label then
            label,have,want=caption:match("^%s*(.-)%s*:?%s+(%d+)%s*/%s*(%d+)%s*$")
        end
        if not label then
            label,have,want=caption:match("^%s*(.-)%s*:%s*(%d+)%s*/%s*(%d+)%s*$")
        end
        if label and (tonumber(have)~=credit or tonumber(want)~=n) then return end
        label=(label or caption):match("^%s*(.-)%s*$"):lower()
        local selected
        for j,r in ipairs(data) do
            local k,idNumber=r[1],r[2]
            local records=AT.QuestMobData and AT.QuestMobData.creatures
            local canon=k==1 and records and records[idNumber] and records[idNumber][1]
                or k==2 and AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[idNumber]
            if safeTitle(canon) and r[3]==n and t==(k==1 and "monster" or "item") then
                canon=canon:lower()
                if label==canon or t=="monster" and label==canon.." slain" or t=="item" and label==canon.."s" then
                    if selected or seen[j] then return end
                    selected=j
                end
            end
        end
        if not selected then return end
        local r=data[selected]
        for _,key in ipairs({"itemID","itemId","npcID","creatureID","monsterID"}) do
            local value=o[key]
            if not ordinary(value) or value~=nil and (not id(value) or value~=r[2]
                or (key=="itemID" or key=="itemId")~=(t=="item")) then return end
        end
        seen[selected]=true
        if r[1]==kind and r[2]==target then
            if found~=nil then return end
            found=not done
        end
    end
    return found==true
end

function AT.GetLevelingHeldFieldPair(area,first,s,slots)
    local item=first and first.item
    local other=item and pairedFieldMembership[item.id]
    if not (other and s.listedQuestIDs and s.listedQuestIDs[other]==true) then return end
    local stamp=s.levelingOfferIdentity
    local map=s.rawPlayerMap
    local who=characterKey()
    local faction=read(UnitFactionGroup,"player")
    local locale=read(GetLocale)
    local v,build=read(GetBuildInfo)
    build=tonumber(build)
    if not (item and item.actionable and item.action=="pick_up" and id(slots) and slots>=1 and id(map)
        and s.currentMap==map and area.map==map and first.map==map and first.x and first.y
        and not (item.partyDeferred or item.completionWindow or item.delivery or item.crossChartWork or item.materialsReady
            or knownNoXP(item)) and who and (faction=="Alliance" or faction=="Horde")
        and type(stamp)=="table" and stamp.owner==AT.char and stamp.guid==who and stamp.rawMapID==map and stamp.faction==faction
        and stamp.level==s.level and s.level==read(UnitLevel,"player") and map==read(C_Map and C_Map.GetBestMapForUnit,"player")
        and v=="1.60.1" and (build==71139 or build==71309 or build==71346)
        and (locale=="enUS" or locale=="enGB") and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
        and read(IsInRaid)==false and read(UnitIsDeadOrGhost,"player")==false) then return end
    local pickup,held,k,target,caption,loot=item.id
    for _,r in ipairs(fieldSweeps) do
        if r.map==map and (pickup==r.loot or pickup==r.kill) and hasSweepObjective(r.kill,1,r.mob)
            and hasSweepObjective(r.loot,2,r.item) and observedSweepDrop(r.item,r.mob) then
            if pickup==r.loot then held,k,target=r.kill,1,r.mob else held,k,target=r.loot,2,r.item end
            caption,loot=r.mobText,r.itemText
            break
        end
    end
    if not held and (pickup==195 or pickup==568) and sharedRaptorField(area,pickup) then
        held,k,target,caption=pickup==195 and 568 or 195,1,686,"Lashtail Raptors"
    end
    if not (held==other and s.completed and s.completed[held]==false and s.completed[pickup]==false
        and not (s.hiddenQuestIDs and s.hiddenQuestIDs[held] or s.retiredPending and s.retiredPending[held]
            or AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[held])) then return end
    local contact=first.previewContact
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[held]
    local index=read(Q and Q.GetLogIndexForQuestID,held)
    local row=id(index) and index<=512 and read(Q.GetInfo,index)
    if not (contact and contact.map==map and contact.faction==faction and id(contact.npc)
        and contact.x==first.x and contact.y==first.y and item.giver==contact.actor
        and def and safeTitle(def[9]) and id(def[1]) and s.level>=def[1] and def[4]==0
        and ordinary(row) and type(row)=="table" and ordinary(row.questID) and row.questID==held
        and ordinary(row.title) and row.title==def[9] and ordinary(row.isHeader) and row.isHeader==false
        and ordinary(row.isHidden) and row.isHidden==false and read(_G.GetQuestUiMapID,held,true)==map
        and read(Q.IsOnQuest,pickup)==false and read(Q.IsQuestDisabledForSession,pickup)==false
        and read(Q.IsQuestFlaggedCompleted,pickup)==false and read(Q.IsRepeatableQuest,pickup)==false
        and read(Q.IsOnQuest,held)==true and read(Q.IsQuestFlaggedCompleted,held)==false
        and read(Q.IsQuestDisabledForSession,held)==false and read(Q.IsRepeatableQuest,held)==false
        and read(Q.IsComplete,held)==false and read(Q.ReadyForTurnIn,held)==false and read(Q.IsFailed,held)==false
        and heldFieldTarget(held,def,k,target)) then return end
    local note=("You already have %s in your quest log. Pick up this quest before tackling the shared target: %s."):format(def[9],caption)
    if loot then note=note..(" This target can drop %s; drops are not guaranteed."):format(loot)
    else note=note.." Both quests need this target. Check credit on each one." end
    return {held=held,title=def[9],pickup=pickup,contact=contact,target=caption,kind=k,entity=target,detail=note,
        owner=AT.char,character=who,faction=faction,map=map,level=s.level,build=build}
end

function AT.SameLevelingHeldFieldPair(a,b)
    if a==b then return true end
    if not (a and b and sameContact(a.contact,b.contact)) then return false end
    for _,k in ipairs({"held","title","pickup","target","kind","entity","detail","owner","character","faction","map","level","build"}) do
        if a[k]~=b[k] then return false end
    end
    return true
end

-- Look only at the already-open native quest dialogue, and only for
-- candidates this character's existing census qualified in this area.
-- A target/hover, stale POI, recorded giver or closed panel can't move a stop.
local function openPickupContacts(area,snapshot)
    local context=snapshot.pickupDialogue
    if not context or not context.guid or context.owner~=AT.char or context.guid~=characterKey()
        or context.faction~=read(UnitFactionGroup,"player") or read(UnitLevel,"player")~=snapshot.level
        or not id(snapshot.rawPlayerMap) or read(C_Map and C_Map.GetBestMapForUnit,"player")~=snapshot.rawPlayerMap
        or read(IsInInstance)~=false then return end
    local methods,contacts={},nil
    local function visible(pane)
        return pane and read(pane.IsVisible or pane.IsShown,pane)==true
    end
    local function panel(method)
        local ids,unit={},method=="gossip" and "npc" or "questnpc"
        if method=="gossip" and visible(_G.GossipFrame) then
            local rows=read(C_GossipInfo and C_GossipInfo.GetAvailableQuests)
            if type(rows)=="table" then
                for i=1,math.min(#rows,128) do
                    local row=rows[i]
                    if ordinary(row) and type(row)=="table" and id(row.questID)
                        and ordinary(row.isTrivial) and ordinary(row.isIgnored)
                        and row.isTrivial~=true and row.isIgnored~=true then ids[row.questID]=true end
                end
            end
        elseif method=="greeting" and visible(_G.QuestFrameGreetingPanel) and type(GetAvailableQuestInfo)=="function" then
            local count=read(GetNumAvailableQuests)
            for i=1,id(count) and math.min(count,128) or 0 do
                local ok,trivial,_,_,_,qid=pcall(GetAvailableQuestInfo,i)
                if ok and ordinary(trivial) and (trivial==false or trivial==0) and id(qid) then ids[qid]=true end
            end
        elseif method=="detail" and visible(_G.QuestFrameDetailPanel) and visible(_G.QuestFrameAcceptButton)
            and read(UnitExists,unit)==true and read(UnitIsPlayer,unit)==false then
            local qid=read(GetQuestID)
            if id(qid) then ids[qid]=true end
        end
        if not next(ids) then return false end
        local actor=safeTitle(read(UnitName,unit))
        local guid=read(UnitGUID,unit)
        local npc=type(guid)=="string" and #guid<=128
            and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))
        if actor and (guid==nil or id(npc)) then return {actor=actor,npc=npc,offers=ids} end
        return false
    end
    for _,item in ipairs(area.rows) do
        local src=item.actionable and item.action=="pick_up" and area.sources[item.id]
        if src and src.offerMap==snapshot.currentMap and src.offerPlaceID==snapshot.currentPlaceID then
            local q=src.quest
            local kind,actor=directLocalOffer(q,src.offerPlaceID)
            if kind=="npc" and item.giver==actor and q.journeyLiveOfferEntity~=false then
                local method=q.journeyOffers[src.offerPlaceID]
                if methods[method]==nil then methods[method]=panel(method) end
                local contact=methods[method]
                if contact and contact.actor==actor and contact.offers[item.id]
                    and (not id(q.journeyLiveOfferEntity) or contact.npc==q.journeyLiveOfferEntity) then
                    local now=facts(item.id,{q=q,place=area},snapshot,true)
                    if now.held==false and now.turnedIn==false and now.eligible==true
                        and read(C_QuestLog and C_QuestLog.IsQuestTrivial,item.id)~=true then
                        contacts=contacts or {};contacts[item.id]=actor
                    end
                end
            end
        end
    end
    return contacts
end
-- A real open detail is the action the player has already reached. It
-- can choose the next Auto step, not change the Top 10 total, establish
-- a pin, or claim a better XP/hour destination. Require current native
-- payout/shown Accept evidence, not a gossip list or a historical giver.
local function openOutdoorDetail(areas,snap,cap)
    local stamp=snap and snap.levelingOfferIdentity
    local map=snap and snap.currentMap
    local Q=C_QuestLog
    local root,panel,button,info=_G.QuestFrame,_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton,_G.QuestInfoFrame
    local sheet=type(info)=="table" and info.rewardsFrame
    if not (id(cap) and type(stamp)=="table" and stamp.owner==AT.char and stamp.guid==characterKey()
        and (stamp.faction=="Alliance" or stamp.faction=="Horde") and stamp.faction==read(UnitFactionGroup,"player")
        and id(map) and snap.rawPlayerMap==map and stamp.rawMapID==map and snap.currentPlaceID=="zone:"..map
        and map==read(C_Map and C_Map.GetBestMapForUnit,"player")
        and stamp.level==snap.level and snap.level==read(AT.GetLiveLevelGuideLevel)
        and id(snap.level) and snap.level<60 and Q and read(IsInInstance)==false and read(IsInRaid)==false
        and read(UnitOnTaxi,"player")==false and read(UnitIsDeadOrGhost,"player")==false
        and root and panel and button and read(root.IsVisible,root)==true and read(panel.IsVisible,panel)==true
        and read(button.IsVisible,button)==true and type(info)=="table" and info.acceptButton==button and ordinary(info.questLog)
        and info.questLog~=true and ordinary(info.mapView) and info.mapView~=true
        and sheet and sheet==_G.QuestInfoRewardsFrame and read(sheet.IsVisible,sheet)==true
        and sheet.XPFrame and read(sheet.XPFrame.IsShown,sheet.XPFrame)==true) then return end
    local qid,actor,title=read(GetQuestID),safeTitle(read(UnitName,"questnpc")),safeTitle(read(GetTitleText))
    local xp=read(GetRewardXP)
    local spawn=read(UnitGUID,"questnpc")
    local npc=type(spawn)=="string" and #spawn<=128
        and tonumber(spawn:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))
    if not (id(qid) and actor and title and id(xp) and id(npc) and snap.completed and snap.completed[qid]==false
        and read(UnitExists,"questnpc")==true and read(UnitIsPlayer,"questnpc")==false
        and read(Q.IsOnQuest,qid)==false and read(Q.IsQuestFlaggedCompleted,qid)==false
        and read(Q.IsQuestDisabledForSession,qid)==false and read(Q.IsQuestTrivial,qid)==false
        and read(Q.ShouldShowQuestRewards,qid)==true and read(Q.GetRequiredMoney,qid)==0) then return end
    local chosen
    for _,area in ipairs(areas or {}) do
        local src=area.sources and area.sources[qid]
        local q=src and src.quest
        if q and area.prospects and src.offerMap==map and src.offerPlaceID==snap.currentPlaceID
            and q.journeyOffers and q.journeyOffers[src.offerPlaceID]=="detail"
            and q.journeyLiveOfferActor==actor and q.journeyLiveOfferEntity==npc
            and not (q.held or q.locked or q.lowXP or q.journeyUnavailable or q.journeyFailed
                or q.levelingReputationDelay or q.waitingForSpace or q.journeyCarriedStartItem) then
            for _,item in ipairs(area.rows) do
                if item.id==qid and item.actionable and item.action=="pick_up" and item.name==title
                    and item.giver==actor and item.xpConfidence=="verified" and item.xp==xp
                    and not (item.partyDeferred or item.fee or item.completionWindow or item.objectStarter) then
                    local contacts=openPickupContacts(area,snap)
                    if contacts and contacts[qid]==actor then
                        if chosen then return end -- ambiguous attribution
                        chosen={area=area,quest=qid,actor=actor}
                    end
                    break
                end
            end
        end
    end
    return chosen
end
local function samePickupContacts(a,b)
    if a==b then return true end
    if not a or not b then return false end
    for k,v in pairs(a) do if b[k]~=v then return false end end
    for k in pairs(b) do if not a[k] then return false end end
    return true
end
-- Whole-camp alternatives are already part of this atlas. A different
-- nearby contact can provide a complete two-handed-in leveling option;
-- it is not evidence that its work takes less time or shares credit.
local function coversCourseGap(course,gap)
    return course and gap>course.minimum and gap<=course.maximum
end
local function rewardCourseMode(course,gap)
    if not gap then return end
    if coversCourseGap(course.single,gap) then return "single" end
    if coversCourseGap(course.paired,gap) then return "paired" end
end
function AT.LevelingRewardCourseMode(course,snapshot)
    return rewardCourseMode(course,course and rewardGap(snapshot))
end
-- A proven alternative at the same first camp can cover the next level
-- by itself. Keep the larger zone rank: this is a first-action choice,
-- not a claim about effort, elapsed time, or a traversable path.
local function localSingleRewardCourse(area,snapshot,contacts,capacity,order)
    local first=order.entries[1]
    local camp=first and first.camp
    local cmap=snapshot.currentMap
    local function open(f) return f and (read(f.IsVisible,f)==true or read(f.IsShown,f)==true) end
    if not (id(capacity) and area.prospects and area.here and area.map==cmap and snapshot.rawPlayerMap==cmap
        and not contacts and not open(_G.QuestFrame) and not open(_G.GossipFrame)
        and camp and #camp.group>=2 and #camp.group<=12 and first.previewContact
        and first.from and first.from<=150 and not first.item.materialsReady
        and read(IsInRaid)==false and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
        and rewardGap(snapshot)) then return end
    local Q=C_QuestLog
    local function exact(e)
        local p,q=e.previewContact,e.item
        if not (p and q.actionable and id(q.id) and q.xpConfidence=="verified" and id(q.xp)
            and not (q.groupAdvice or q.completionWindow or q.crossChartWork or q.delivery or q.materialsReady)
            and read(Q and Q.IsOnQuest,q.id)==false and read(Q and Q.IsQuestFlaggedCompleted,q.id)==false
            and read(Q and Q.IsQuestDisabledForSession,q.id)==false
            and read(Q and Q.IsQuestTrivial,q.id)==false
            and read(Q and Q.GetRequiredMoney,q.id)==0) then return end
        local payment=localStopPayment(e,p,snapshot)
        if payment and safeTitle(read(AT.GetLevelingFieldGoal,q.id)) then return payment end
    end
    -- The closer first offer may not need the same work or recipient as
    -- its neighbor, but it must have a real, currently reported reward.
    local base=first.item
    if not (base.actionable and base.action=="pick_up" and not base.partyDeferred
        and not (base.groupAdvice or base.completionWindow
        or base.crossChartWork or base.delivery) and base.xpConfidence=="verified" and id(base.xp)
        and read(Q and Q.IsOnQuest,base.id)==false and read(Q and Q.IsQuestFlaggedCompleted,base.id)==false
        and read(Q and Q.IsQuestDisabledForSession,base.id)==false
        and read(Q and Q.IsQuestTrivial,base.id)==false and read(Q and Q.IsRepeatableQuest,base.id)==false
        and read(Q and Q.GetRequiredMoney,base.id)==0) then return end
    local selected,most
    for _,e in ipairs(camp.group) do
        local q=e.item
        if e~=first and e.from and e.from>=first.from and e.from<=150 and q.xp>base.xp
            and e.previewContact and first.previewContact.npc~=e.previewContact.npc
            and pickupCompatible(base,q) then
            local pay=exact(e)
            if pay and (not most or pay.xp>most.xp or pay.xp==most.xp
                and (e.from<selected.from or e.from==selected.from and pay.id<most.id)) then
                selected,most=e,pay
            end
        end
    end
    if selected then return {entry=selected,minimum=base.xp,maximum=most.xp} end
end
function AT.SameLevelingSingleReward(before,after)
    return before and after and before.questID==after.questID
        and id(after.payout) and before.payout==after.payout and id(after.gap) and after.gap<=after.payout
        and sameContact(before.contact,after.contact)
end
local function localRewardCourse(area,snapshot,contacts,capacity,order)
    local first=order.entries[1]
    local cmap=snapshot.currentMap
    local head=first and first.camp
    local function open(f) return f and (read(f.IsVisible,f)==true or read(f.IsShown,f)==true) end
    if not (id(capacity) and capacity>=2 and area.here and area.map==cmap and snapshot.rawPlayerMap==cmap
        and not contacts and not open(_G.QuestFrame) and not open(_G.GossipFrame) and first and head and #head.group>=3 and #head.group<=12
        and first.previewContact and first.from and first.from<=150
        and first.item.xpConfidence=="verified" and id(first.item.xp) and not first.item.partyDeferred
        and not (first.item.groupAdvice or first.item.completionWindow or first.item.delivery
            or first.item.crossChartWork or first.item.materialsReady)
        and read(IsInRaid)==false and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
        and rewardGap(snapshot)) then return end
    local firstContact=first.previewContact
    -- Test each signed contact once, within the existing first camp.
    -- Other map stops and their rank are left in exactly the old order.
    local signatures,groups={},{}
    local baseline=first.item.xp
    for _,e in ipairs(head.group) do
        local c=e.previewContact
        if c and e.from and e.from<=150 then
            local k=c.npc..":"..c.x..":"..c.y
            local group=signatures[k]
            if not group or not sameContact(group.contact,c) then
                group={contact=c,list={}}
                signatures[k]=group
                groups[#groups+1]=group
            end
            group.list[#group.list+1]=e
            local q=e.item
            if q.actionable and not q.partyDeferred and not (q.groupAdvice or q.completionWindow
                or q.delivery or q.crossChartWork) and q.xpConfidence=="verified" and id(q.xp) then
                baseline=math.max(baseline,q.xp)
            end
        end
    end
    if #groups<2 or #groups>4 then return end
    local room={entries=head.group}
    local selected,total,lower
    for _,g in ipairs(groups) do
        -- Use the existing compatibility/payment certificate over the
        -- actual first member and same ordered companions shown in Compare.
        local e=g.list[1]
        if #g.list>=2 and e.item.actionable and not e.item.partyDeferred then
            local peers,_,contact=contactCompanions(room,e,capacity,true)
            local t=AT.GetLevelingLocalStopYield(area,e,peers,contact,snapshot)
            if t then
                -- If a member could cover the gap alone, leave its existing
                -- single-pickup comparison in charge. Save the true XP bound,
                -- not a timer, so an ordinary XP tick cannot cause a rescan.
                local max=0
                for _,m in ipairs(t.members) do
                    if not safeTitle(read(AT.GetLevelingFieldGoal,m.id)) then max=nil;break end
                    max=math.max(max,m.xp)
                end
                if max and sameContact(g.contact,firstContact) then baseline=math.max(baseline,t.xp)
                elseif max and (not total or t.xp>total or t.xp==total and e.from<selected.from) then
                    selected,total,lower=e,t.xp,max
                end
            end
        end
    end
    if selected and math.max(lower,baseline)<total then
        return {entry=selected,minimum=math.max(lower,baseline),maximum=total}
    end
end

function AT.LevelingCompareOpenOrigin(frame,snapshot)
    local sample=frame.levelingCompareOpen
    if sample and sample.snapshot==snapshot then return sample.position end
end
local function expedition(area,snapshot,contacts,capacity,sharedOrigin)
    local canPick=id(capacity)
    local points,camps,entries,dimensions,byID={},{},{},{},{}
    local origin=sharedOrigin or id(snapshot.currentMap) and currentRankingPosition(snapshot.currentMap)
    if sharedOrigin then dimensions[origin.map]={origin.w,origin.h} end
    local function valid(x) return ordinary(x) and type(x)=="number" and x>0 and x<1 end
    local function distance(a,b)
        if not (a and b and a.x and b.x and a.map==b.map) then return end
        if a.x==b.x and a.y==b.y then return 0 end
        local d=dimensions[a.map]
        if d==nil then
            local x,y=read(C_Map and C_Map.GetMapWorldSize,a.map)
            d=type(x)=="number" and x>0 and x<1000000 and type(y)=="number" and y>0 and y<1000000 and {x,y} or false
            dimensions[a.map]=d
        end
        if d then return math.sqrt(((a.x-b.x)*d[1])^2+((a.y-b.y)*d[2])^2) end
    end
    local xpAlternative
    for _,item in ipairs(area.rows) do
        if item.actionable and not item.partyDeferred and not knownNoXP(item) then xpAlternative=true;break end
    end
    for _,item in ipairs(area.rows) do
        local src=area.sources[item.id]
        local q=src.quest
        local map=src.offerMap or area.map
        local live=item.actionable and q.journeyOffers and q.journeyOffers[src.offerPlaceID]=="map_offer"
        local p=live and q.levelingOfferPoints and q.levelingOfferPoints[src.offerPlaceID]
            or not item.actionable and not item.fee and q.giver
        local e={item=item,map=map,place=item.offerPlaceName or area.name,directActor=contacts and contacts[item.id]}
        e.contact=pickupContact(area,item,snapshot.currentMap)
        e.previewContact=e.contact or stockPreviewContact(area,item,snapshot)
        if p and p.map==map and valid(p.x) and valid(p.y) then
            e.x,e.y=p.x,p.y
            e.coords=("%.1f, %.1f"):format(p.x*100,p.y*100)
            e.from=distance(e,origin)
            local anchor=fieldHubs[map] and fieldHubs[map][item.giver]
            if anchor and math.abs(e.x-anchor[1])<.001 and math.abs(e.y-anchor[2])<.001 then e.hub=anchor[3] end
        end
        points[#points+1]=e
    end
    -- Prefer a confirmed stop the character can already visit. Group only
    -- actual points on the SAME chart. Complete linkage bounds every pair:
    -- a procession of neighboring starts cannot bridge two towns.
    local function priority(e)
        -- An open rewardless conversation cannot displace a compatible
        -- XP-oriented pickup. Keep it in the itinerary and manual preview.
        if xpAlternative and knownNoXP(e.item) then return 5 end
        return (e.item.materialsFirst and 1.30 or 0)+(e.item.laterDelivery and -1.20 or 0)
            +(e.item.actionable and (e.item.partyDeferred and 4 or 8) or e.item.projected and 3 or 0)
            +(canPick and e.directActor and not e.item.partyDeferred and 4 or 0)
            +(e.map==snapshot.currentMap and 2 or 0)+(e.x and 1 or 0)
            -- Within the same verified contact tier, a timed pickup
            -- stays optional until its objectives and clock are reviewed.
            +(e.item.actionable and e.item.completionWindow and -.98 or 0)
    end
    local function better(a,b)
        local x,y=priority(a),priority(b)
        if x~=y then return x>y end
        if a.from and b.from and a.from~=b.from then return a.from<b.from end
        if a.item.order~=b.item.order then return a.item.order>b.item.order end
        return a.item.id<b.item.id
    end
    table.sort(points,better)
    for _,e in ipairs(points) do
        local choice,best
        for _,camp in ipairs(camps) do
            local d=distance(e,camp.first)
            if not d and e.hub and e.hub==camp.first.hub and e.map==camp.first.map then d=0 end
            if d and d<=150 and e.item.partyDeferred==camp.first.item.partyDeferred and (not best or d<best) then
                local close=true
                for _,other in ipairs(camp.group) do
                    local gap=distance(e,other)
                    if gap and gap>150 or not gap and not (e.hub and e.hub==other.hub and e.map==other.map) then
                        close=false;break
                    end
                end
                if close then choice,best=camp,d end
            end
        end
        if not choice then
            choice={first=e,group={},value=0,confirmed=0}
            camps[#camps+1]=choice
        end
        local group=choice.group
        group[#group+1]=e;e.camp=choice;e.index=#group
        choice.value=choice.value+e.item.order*(e.item.actionable and 1 or .55)
        if e.item.actionable then choice.confirmed=choice.confirmed+1 end
    end
    -- Keep the first leg practical. After it, favor other nearby stops
    -- on this chart within the same confidence tier, not numeric quest IDs.
    local stops={}
    local last=origin
    while #camps>0 do
        local pick,score=1,nil
        for i,c in ipairs(camps) do
            local e=c.first
            local d=distance(e,last)
            local value=priority(e)+(d and .72/(1+d/500) or 0)+.25*c.value/(c.value+20)
            if not score or value>score then pick,score=i,value end
        end
        local c=table.remove(camps,pick)
        stops[#stops+1]=c;c.number=#stops
        for _,e in ipairs(c.group) do
            entries[#entries+1]=e;e.ordinal=#entries;byID[e.item.id]=e
        end
        last=c.first
    end
    local order={stops=stops,entries=entries,origin=origin,byID=byID}
    local paired=localRewardCourse(area,snapshot,contacts,capacity,order)
    local single=localSingleRewardCourse(area,snapshot,contacts,capacity,order)
    if paired or single then
        order.rewardCourse={paired=paired and {minimum=paired.minimum,maximum=paired.maximum},
            single=single and {minimum=single.minimum,maximum=single.maximum}}
        local gap=rewardGap(snapshot)
        local mode=rewardCourseMode(order.rewardCourse,gap)
        local course=mode=="single" and single or mode=="paired" and paired
        if course then
            local selected=course.entry
            local camp=selected.camp
            table.remove(camp.group,selected.index);table.insert(camp.group,1,selected)
            camp.first=selected
            for i,e in ipairs(camp.group) do e.index=i;e.ordinal=i;entries[i]=e end
            order.rewardMode=mode
            order.rewardFirst=mode=="paired" or nil
            if mode=="single" then
                order.singleReward={questID=selected.item.id,payout=selected.item.xp,gap=gap,
                    contact=selected.previewContact}
            end
        end
    end
    return order
end

-- Match the future giver to a unique packaged exact NPC start. An
-- item, modern POI, reused actor name or alternate point cannot stand in.
local function verifiedUnlockContact(q,cachedChart)
    local g=q.giver
    if type(g)~="table" or not id(g.map) or not id(g.npc) or g.npc~=g.entity
        or g.displayOnly or g.startReference or g.pickup or not safeTitle(g.name) then return end
    local faction=cachedChart and cachedChart.faction or read(UnitFactionGroup,"player")
    if cachedChart and cachedChart.map~=g.map then return end
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side then return end
    local seen
    local function check(rows,admit)
        for _,r in ipairs(rows or {}) do
            if r[4]==0 or r[4]==side then
                if r[7]==1 or r[1]~=g.map or r[5]~=g.npc or r[6]~=g.name
                    or r[2]~=g.x or r[3]~=g.y then return false end
                if admit then seen=true end
            end
        end
        return true
    end
    local starts=AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q.id]
    local other=AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[q.id]
    local curated=AT.NQTDB and AT.NQTDB.Starts and AT.NQTDB.Starts[q.id]
    if not check(starts,true) or not seen or not check(other,false) or not check(curated,false) then return end
    if type(g.x)~="number" or type(g.y)~="number" or not (g.x>0 and g.x<1 and g.y>0 and g.y<1) then return end
    local chart=not cachedChart and read(C_Map and C_Map.GetMapInfo,g.map)
    local title=cachedChart and safeTitle(cachedChart.title)
        or type(chart)=="table" and ordinary(chart.mapType) and chart.mapType==3 and safeTitle(chart.name)
    if title then
        return ("%s in %s (%.1f, %.1f)"):format(g.name,title,g.x*100,g.y*100),
            {map=g.map,npc=g.npc,actor=g.name,x=g.x,y=g.y,area=title,faction=faction}
    end
end

local function unlockInstruction(area,item)
    if not (item.actionable and item.action=="pick_up") then return end
    local nextStep=area.nextUnlocks and area.nextUnlocks[item.id]
    local locked=nextStep and nextStep.quest
    local title=locked and safeTitle(locked.name)
    if not title then return end
    if title==item.name and id(locked.level) then title=title..(" (follow-up, quest level %d)"):format(locked.level) end
    local p,g=nextStep.place,locked.giver
    local source=area.sources[item.id]
    local pickupMap=source and source.offerMap
    local boundary=p.kind~="zone" or p.id~=area.id or type(g)=="table" and g.map~=(pickupMap or area.map)
    local destination=p.kind=="dungeon" and safeTitle(p.name)
    if boundary then
        local contact=verifiedUnlockContact(locked)
        if not (id(pickupMap) and contact) then
            if p.kind~="zone" or p.id~=area.id then return end
        elseif p.kind=="zone" or destination and read(AT.ForeverDungeonForQuest,locked.id)==destination then
            local objective=safeTitle(read(AT.GetLevelingFieldGoal,locked.id))
            return "After turning this in, check for "..title.." with "..contact..". It is not a confirmed pickup yet."
                ..(destination and ("\nDungeon objectives: "..destination..".") or "")
                ..(objective and ("\nIf offered: "..objective) or "")
        else return end
    end
    if p.id~=area.id then return end
    local contact=type(g)=="table" and id(g.entity) and g.map==area.map
        and not (g.displayOnly or g.startReference or g.pickup) and safeTitle(g.name)
    return "After turning this in, check for "..title..(contact and (" with "..contact) or "")
        ..". It is not a confirmed pickup yet."
end
-- This is only a prerequisite overview, not a Chapter to arm. The
-- audience must still be the character whose chart/level/offer was read.
local function currentOutdoorGateContinuation(entry,area,item,snapshot)
    local Q=C_QuestLog
    if not Q then return end
    if read(Q.IsOnQuest,entry.questID)~=false or read(Q.IsQuestFlaggedCompleted,entry.questID)~=false
        or read(Q.IsQuestDisabledForSession,entry.questID)~=false or read(Q.IsRepeatableQuest,entry.questID)~=false
        or read(Q.IsQuestReplayable,entry.questID)==true then return end
    local copy={}
    for k,v in pairs(entry) do copy[k]=v end
    copy.held,copy.alsoAvailable,copy.deferred={}, {}, {}
    local incomplete=0
    for _,req in ipairs(entry.outdoorGateRequirements) do
        local quest=req.id
        local held=read(Q.IsOnQuest,quest)
        local paid=read(Q.IsQuestFlaggedCompleted,quest)
        local redeemed=AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[quest]==true
        if (held~=true and held~=false) or read(Q.IsRepeatableQuest,quest)~=false
            or read(Q.IsQuestReplayable,quest)==true or read(Q.IsQuestDisabledForSession,quest)~=false then return end
        if req.paid then
            if held~=false or not (paid==true or redeemed) then return end
        else
            if paid~=false or redeemed then return end
            incomplete=incomplete+1
            if quest~=item.id then
                if held then
                    if not (snapshot.listedQuestIDs and snapshot.listedQuestIDs[quest])
                        or read(Q.IsFailed,quest)~=false then return end
                    copy.held[#copy.held+1]=req.title
                else
                    local src=area.sources[quest]
                    local q=src and src.quest
                    local offer=src and src.offerPlaceID
                    local giver=q and q.giver
                    local actor=src and src.offerMap==entry.mapID and hasOffer(q,offer)
                        and read(AT.GetLevelGuideOfferActor,q,offer)
                    if safeTitle(actor) and giver and actor==giver.name
                        and not (giver.displayOnly or giver.startReference or giver.pickup
                            or q.journeyCarriedStartItem or q.journeyReadyElsewhere) then
                        copy.alsoAvailable[#copy.alsoAvailable+1]=req.title.." from "..actor
                    else copy.deferred[#copy.deferred+1]=req.title end
                end
            end
        end
    end
    return incomplete>=2 and copy or nil
end
local function recheckFinalFork(entry,area,item,snapshot)
    local proof=entry.finalFork
    local idNow=entry.questID
    local Q=C_QuestLog
    local done=snapshot.completed
    local ledger=AT.char and AT.char.levelGuideTurnIns
    local held=snapshot.listedQuestIDs or {}
    if not (Q and proof and proof.prior==item.id and area.id==proof.place.id and area.map==entry.mapID
        and area.sources and not area.sources[idNow] and done and done[idNow]==false and done[item.id]==false
        and item.xpConfidence=="verified" and id(item.xp) and read(_G.GetQuestLogRewardXP,item.id)==item.xp
        and not (held[idNow] or held[item.id] or ledger and (ledger[idNow] or ledger[item.id])
            or snapshot.pendingAccepted and (snapshot.pendingAccepted[idNow] or snapshot.pendingAccepted[item.id])
            or snapshot.hiddenQuestIDs and (snapshot.hiddenQuestIDs[idNow] or snapshot.hiddenQuestIDs[item.id]))) then return end
    local function unstarted(q)
        local ok,index=pcall(Q.GetLogIndexForQuestID,q)
        return ok and ordinary(index) and (index==nil or index==0) and read(Q.IsOnQuest,q)==false
            and read(Q.IsQuestFlaggedCompleted,q)==false and read(Q.IsQuestDisabledForSession,q)==false
            and read(Q.IsQuestTrivial,q)==false and read(Q.IsRepeatableQuest,q)==false
            and read(Q.IsQuestReplayable,q)~=true
    end
    if not (unstarted(item.id) and unstarted(idNow)) then return end
    local fresh,rule=finalForkContact(proof.quest,proof.place,item.id,snapshot)
    if not (fresh and fresh.actor==entry.actor and fresh.chart==entry.chart and fresh.finalFork.side==proof.side
        and fresh.finalFork.entity==proof.entity and fresh.finalFork.object==proof.object) then return end
    local function currentPaid(q)
        local native=read(Q.IsQuestFlaggedCompleted,q)
        if read(Q.IsOnQuest,q)~=false or read(Q.IsRepeatableQuest,q)~=false
            or read(Q.IsQuestReplayable,q)==true then return end
        if native==true and done[q]==true then return true end
        if native==false and done[q]==false and not (ledger and ledger[q]) then return false end
    end
    local state,last=read(AT.GetLevelGuideOutdoorPriorState,rule,currentPaid,held,proof.side)
    if state~=false or last~=item.id then return end
    return entry
end

function AT.GetLevelingCampaignContinuations(area,item,snapshot)
    local group=area and item and area.campaignNext and area.campaignNext[item.id]
    local stamp=snapshot and snapshot.levelingOfferIdentity
    local caller=characterKey()
    if not (group and item.actionable and item.action=="pick_up" and not item.partyDeferred
        and stamp and caller and caller==stamp.guid and stamp.owner==AT.char
        and stamp.faction==read(UnitFactionGroup,"player") and stamp.level==snapshot.level
        and stamp.level==read(UnitLevel,"player") and id(snapshot.currentMap)
        and stamp.rawMapID==read(C_Map and C_Map.GetBestMapForUnit,"player")
        and snapshot.rawPlayerMap==snapshot.currentMap and read(IsInInstance)==false
        and read(UnitOnTaxi,"player")==false
        and read(C_QuestLog and C_QuestLog.IsOnQuest,item.id)==false
        and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,item.id)~=true) then return end
    local from=area.sources[item.id]
    if not (from and from.offerMap==snapshot.currentMap and hasOffer(from.quest,from.offerPlaceID)
        and from.quest.eligible==true) then return end
    local locale=read(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local visible={}
    for _,entry in ipairs(group) do
        if entry.finalFork then
            entry=recheckFinalFork(entry,area,item,snapshot)
        elseif entry.outdoorGateRequirements then
            entry=currentOutdoorGateContinuation(entry,area,item,snapshot)
        end
        if entry then visible[#visible+1]=entry end
    end
    return #visible>0 and visible or nil
end
function AT.FormatLevelingCampaignContinuation(r,compact)
    if r.finalFork then
        local defs=AT.ForeverLevelGuideQuests
        local previous=defs and defs[r.finalFork.prior]
        local name=previous and safeTitle(previous[9]) or "this quest"
        local contact=r.actor.." in "..r.chart
        local actor=r.finalFork.object and ("Check the object "..contact..".") or ("Check with "..contact..".")
        local gate="After handing in "..name.."."
        if compact then return gate.." "..actor.." Pickup not confirmed." end
        return r.title.."\n"..gate.." "..actor.." Pickup not confirmed."
    end
    if r.outdoorGateRequirements then
        local contact=r.actor.." in "..r.chart
        local progress=("%d/%d required hand-ins done."):format(#r.paid,#r.outdoorGateRequirements)
        if compact then
            return progress.." Still needed: "..table.concat(r.waiting,", ")
                ..". Then check "..contact.."; pickup not confirmed."
        end
        return r.title.." requires all listed hand-ins. "..progress
            .."\nStill needed: "..table.concat(r.waiting,", ").."."
            ..(#r.paid>0 and ("\nHanded in: "..table.concat(r.paid,", ")..".") or "")
            ..(#r.held>0 and ("\nAlready in your log: "..table.concat(r.held,", ")..".") or "")
            ..(#r.alsoAvailable>0 and ("\nAlso offered here: "..table.concat(r.alsoAvailable,", ")..".") or "")
            ..(#r.deferred>0 and ("\nPickup not confirmed for: "..table.concat(r.deferred,", ")..".") or "")
            .."\nAfter those hand-ins, check "..contact..". Follow-up pickup not confirmed."
    end
    local all=#r.waiting==1
    local contact=r.actor.." in "..r.chart
    if compact then
        return (all and ("After handing in "..r.waiting[1]..", check "..contact..".")
            or ("Still needed: "..table.concat(r.waiting,", ").."."))
            ..(r.dungeon and (" Dungeon objectives: "..r.dungeon..".") or "").." Pickup not confirmed."
    end
    local remaining=all and ("After turning this in, check for "..r.title..".")
        or (r.title.." still needs multiple hand-ins.")
    return remaining.."\nStill needed: "..table.concat(r.waiting,", ").."."
        ..(#r.paid>0 and ("\nAlready handed in: "..table.concat(r.paid,", ")..".") or "")
        .."\nRecorded contact: "..contact..". Pickup not confirmed."
        ..(r.dungeon and ("\nDungeon objectives: "..r.dungeon..". Party, entrance and route are not verified.") or "")
end

-- Chapter continuation can use the independent stock POI + exact
-- same-quest catalog NPC match. It does not create a shared pickup stop.
local function chapterContact(area,item,map,alreadyOutdoor)
    local named=pickupContact(area,item,map)
    if named then return named end
    local source=item and item.actionable and item.action=="pick_up" and not item.partyDeferred and area.sources[item.id]
    local q,place=source and source.quest,source and source.offerPlaceID
    if not (id(map) and source and source.offerMap==map and hasOffer(q,place)
        and read(IsInInstance)==false and read(C_QuestLog and C_QuestLog.IsOnQuest,item.id)==false
        and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,item.id)~=true) then return end
    local point=q.levelingOfferPoints and q.levelingOfferPoints[place]
    local name,evidence,npc=read(AT.GetLevelGuideOfferActor,q,place)
    local chart=not alreadyOutdoor and read(C_Map and C_Map.GetMapInfo,map)
    local faction=read(UnitFactionGroup,"player")
    if not ((alreadyOutdoor or type(chart)=="table" and ordinary(chart.mapType) and chart.mapType==3)
        and (faction=="Alliance" or faction=="Horde") and evidence=="catalog_match"
        and id(npc) and safeTitle(name) and name==item.giver and type(point)=="table" and point.map==map
        and ordinary(point.x) and ordinary(point.y) and type(point.x)=="number" and type(point.y)=="number"
        and point.x>0 and point.x<1 and point.y>0 and point.y<1) then return end
    return {map=map,npc=npc,actor=name,x=point.x,y=point.y,faction=faction}
end

-- Named from captured native quest text and independently signed
-- starter/recipient IDs. Two close markers alone are not a camp.
local oneSlotContacts={
    [1436]={[234]="Sentinel Hill",[821]="Sentinel Hill"},
    [1411]={[3139]="Razor Hill",[3142]="Razor Hill"},
    [1441]={[4452]="Shimmering Flats",[4453]="Shimmering Flats",[4454]="Shimmering Flats",[4630]="Shimmering Flats"},
    [1433]={[341]="Lakeshire",[382]="Lakeshire",[415]="Lakeshire"},
    [1413]={[3338]="The Crossroads",[3390]="The Crossroads",[3449]="The Crossroads",[3464]="The Crossroads",
        [3446]="Ratchet",[3391]="Ratchet"},
    [1425]={[14739]="Revantusk Village",[14741]="Revantusk Village"},
    [2548]={[259961]="Powderfuse Port",[260231]="Powderfuse Port"},
}
function AT.ReadLevelingTwoContactGap(s)
    return rewardGap(s)
end
function AT.IsLevelingTwoContactOffer(item,s)
    local Q=C_QuestLog
    local q=item and item.id
    return id(q) and item.action=="pick_up" and item.actionable and item.xpConfidence=="verified" and id(item.xp)
        and not (item.partyDeferred or item.groupAdvice or item.completionWindow or item.delivery or item.crossChartWork
            or item.reputationGoal or item.fee or s.hiddenQuestIDs and s.hiddenQuestIDs[q]
            or s.retiredPending and s.retiredPending[q] or AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[q])
        and s.completed and s.completed[q]==false and read(Q and Q.IsOnQuest,q)==false
        and read(Q.IsQuestFlaggedCompleted,q)==false and read(Q.IsQuestDisabledForSession,q)==false
        and read(Q.IsQuestTrivial,q)==false and read(Q.IsRepeatableQuest,q)==false
        and read(Q.GetRequiredMoney,q)==0 and read(_G.GetQuestLogRewardXP,q)==item.xp
end
local function exactTwoContactPin(q,contact)
    if not contact then return end
    local faction=contact.faction=="Alliance" and 1 or contact.faction=="Horde" and 2
    if not faction then return end
    local fresh
    for _,r in ipairs(AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q] or {}) do
        if r[4]==0 or r[4]==faction then
            if fresh or r[1]~=contact.map or r[5]~=contact.npc or r[6]~=contact.actor
                or r[7]==1 or type(r[2])~="number" or type(r[3])~="number"
                or math.abs(r[2]-contact.x)>.000051 or math.abs(r[3]-contact.y)>.000051 then return end
            fresh=true
        end
    end
    return fresh
end
local function distinctOneSlotStop(area,first,s,capacity)
    local map=area.map
    local entries=first.camp and first.camp.group
    local contacts=oneSlotContacts[map]
    local stamp=s.levelingOfferIdentity
    local gap=rewardGap(s)
    local version,build=read(GetBuildInfo)
    build=tonumber(build)
    if not (contacts and entries and #entries>=2 and #entries<=8 and id(gap)
        and first.previewContact and contacts[first.previewContact.npc]
        and s.currentMap==map and s.rawPlayerMap==map and read(C_Map and C_Map.GetBestMapForUnit,"player")==map
        and type(stamp)=="table" and stamp.rawMapID==map and stamp.owner==AT.char and stamp.guid==characterKey()
        and stamp.faction==read(UnitFactionGroup,"player") and stamp.level==s.level and s.level==read(UnitLevel,"player")
        and version=="1.60.1" and (build==71139 or build==71309 or build==71346)
        and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false and read(IsInRaid)==false
        and read(UnitIsDeadOrGhost,"player")==false and AT.IsLevelingTwoContactOffer(first.item,s)
        and first.item.xp<gap) then return end
    local firstContact=chapterContact(area,first.item,map)
    local start=sameContact(first.previewContact,firstContact) and exactTwoContactPin(first.item.id,firstContact)
        and localStopPayment(first,firstContact,s)
    local goal=start and safeTitle(read(AT.GetLevelingFieldGoal,start.id))
    if not goal then return end
    local site=contacts[firstContact.npc]
    local wide,high=read(C_Map and C_Map.GetMapWorldSize,map)
    if not (type(wide)=="number" and wide>0 and wide<1000000 and type(high)=="number" and high>0 and high<1000000) then return end
    local match
    for _,other in ipairs(entries) do
        if other~=first and AT.IsLevelingTwoContactOffer(other.item,s) then
            local offered=chapterContact(area,other.item,map)
            if offered and contacts[offered.npc]==site and sameContact(other.previewContact,offered)
                and exactTwoContactPin(other.item.id,offered)
                and ((offered.x-firstContact.x)*wide)^2+((offered.y-firstContact.y)*high)^2<=150^2 then
                local leg=localStopPayment(other,offered,s)
                if leg and safeTitle(read(AT.GetLevelingFieldGoal,leg.id)) then
                    if leg.xp>=gap then return end -- a verified single reward suffices
                    if not match and offered.npc~=firstContact.npc and (offered.x~=firstContact.x or offered.y~=firstContact.y)
                        and pickupCompatible(first.item,other.item)
                        and start.xp+leg.xp>=gap then
                        match={leg=leg,site=offered}
                    end
                end
            end
        end
    end
    if not (match and exactKnownStandardSlots(C_QuestLog,s,capacity)) then return end
    local other,contact=match.leg,match.site
    return {members={start,other},xp=start.xp+other.xp,needed=gap,contact=firstContact.actor,
        covers=true,oneSlot=true,secondContact=contact,camp=site},firstContact,
        {questID=other.id,requires=start.id,title=other.name,contact=contact,areaID=area.id,exactXP=other.xp,conditional=true}
end

function AT.GetLevelingOneSlotStop(area,first,order,snapshot,capacity)
    if not (area.here and area.map==snapshot.currentMap and area.map==snapshot.rawPlayerMap
        and first and capacity==1) then return end
    -- Discover up to three independent offers at the same signed NPC.
    -- This doesn't instruct the player to pick them up simultaneously.
    local peers,_,contact=contactCompanions(order,first,4,true)
    if peers and contact and sameContact(contact,chapterContact(area,first.item,contact.map))
        and exactKnownStandardSlots(C_QuestLog,snapshot,capacity) then
        local total=AT.GetLevelingLocalStopYield(area,first,peers,contact,snapshot)
        if total and total.solo then return end
        if total and total.covers then
            local start=total.members[1]
            for i=2,#total.members do
                local other=total.members[i]
                local nextEntry=order.byID[other.id]
                local exact=nextEntry and chapterContact(area,nextEntry.item,contact.map)
                if start.xp+other.xp>=total.needed and sameContact(contact,exact) then
                    return {members={start,other},xp=start.xp+other.xp,needed=total.needed,contact=contact.actor,covers=true,oneSlot=true},
                        contact,{questID=other.id,requires=start.id,title=other.name,contact=exact,areaID=area.id,
                            exactXP=other.xp,conditional=true}
                end
            end
        end
    end
    return distinctOneSlotStop(area,first,snapshot,capacity)
end
-- A chapter is two audited hard edges at most. These records describe
-- conditions and a named future contact, never a live offer or an XP sum.
function AT.GetLevelingChapterHorizon(area,first,snapshot)
    if not (first and first.item.actionable and first.item.action=="pick_up" and not first.item.partyDeferred
        and area.nextUnlocks and type(snapshot.levelingOfferIdentity)=="table") then return end
    local owner,who,faction=AT.char,characterKey(),read(UnitFactionGroup,"player")
    local stamp=snapshot.levelingOfferIdentity
    if not (who and stamp.owner==owner and stamp.guid==who and stamp.level==snapshot.level
        and read(UnitLevel,"player")==stamp.level and stamp.faction==faction) then return end
    local chain,seen,previous={},{[first.item.id]=true},first.item.id
    for i=1,2 do
        local step=area.nextUnlocks[previous]
        local q,p=step and step.quest,step and step.place
        if not (q and id(q.id) and not seen[q.id] and q.locked and not q.confirmed
            and q.status=="Locked follow-up" and p and (p.kind=="zone" or p.kind=="dungeon")
            and q.eligible==true and q.fits and not q.lowXP) then break end
        local _,contact=verifiedUnlockContact(q)
        local title=safeTitle(q.name)
        if not (contact and title and contact.faction==faction) then break end
        if title==first.item.name and id(q.level) then title=title..(" (follow-up, quest level %d)"):format(q.level) end
        local dungeon=p.kind=="dungeon" and safeTitle(p.name)
        if p.kind=="dungeon" and not (dungeon and read(AT.ForeverDungeonForQuest,q.id)==dungeon) then break end
        chain[i]={questID=q.id,requires=previous,title=title,contact=contact,
            areaID=p.id,dungeon=dungeon,conditional=true}
        seen[q.id],previous=true,q.id
    end
    if #chain==0 then return end
    -- Continuation is optional and wholly scoped to the present outdoor
    -- chart. Cross-zone and dungeon branches can be read, never auto-aged
    -- into a different chart or armed as entry instructions.
    local contact=chapterContact(area,first.item,snapshot.currentMap)
    local canFollow=contact and first.map==snapshot.currentMap and read(IsInInstance)==false
        and chain[1].dungeon==false and chain[1].contact.map==snapshot.currentMap and chain[1].areaID==area.id
    return chain,not not canFollow
end

-- This is only queried while the existing local Compare preview is rendered.
-- Its return value is text, never a plan step, quest ID or position.
function AT.GetLevelingRecordedChapterPreview(plan,s)
    local t=plan and plan.token
    local a,item=t and t.area,t and t.step
    local q=a and item and a.recordedChapterPreview and a.recordedChapterPreview[item.id]
    if not (q and s and t.snapshot==s and not plan.chapter and plan.kind=="outdoor" and plan.stage=="expedition"
        and not plan.horizon and plan.disposition=="actionable" and item.actionable and item.action=="pick_up"
        and not item.partyDeferred and not (a.nextUnlocks and a.nextUnlocks[item.id]~=nil
            or a.campaignNext and a.campaignNext[item.id]~=nil)) then return end
    local stamp=s.levelingOfferIdentity
    local who=characterKey()
    local faction=read(UnitFactionGroup,"player")
    local map=s.currentMap
    if not (who and t.owner==AT.char and t.character==who and t.faction==faction and stamp and stamp.owner==t.owner
        and stamp.guid==who and stamp.faction==faction and stamp.level==s.level and read(UnitLevel,"player")==s.level
        and id(map) and map==a.map and plan.mapID==map and a.id==s.currentPlaceID and s.rawPlayerMap==map
        and stamp.rawMapID==map and read(C_Map and C_Map.GetBestMapForUnit,"player")==map
        and not (s.localStarterUnreadable or s.awaitingClass or s.awaitingRace)
        and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false and read(UnitIsDeadOrGhost,"player")==false) then return end
    local locale=read(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local src=a.sources[item.id]
    local r=recordedPreviewQuests[q.id] and AT.LevelGuideProjectedChapterChecks[q.id]
    local contact=src and r and chapterContact(a,item,map)
    local chart=read(C_Map and C_Map.GetMapInfo,map)
    if not (contact and contact.map==map and contact.npc==r[3] and contact.actor==r[4]
        and src.quest.eligible==true and src.quest.name==r[9] and r[1]==item.id
        and q.locked and not q.confirmed and q.status=="Locked follow-up" and q.eligible==true and q.fits and not q.lowXP
        and type(chart)=="table" and ordinary(chart.mapType) and chart.mapType==3 and safeTitle(chart.name)
        and safeTitle(r[8]) and safeTitle(r[4]) and id(r[7])) then return end
    local Q=C_QuestLog
    local function unstarted(v)
        return s.completed and s.completed[v]==false and not (s.hiddenQuestIDs and s.hiddenQuestIDs[v]
            or s.pendingAccepted and s.pendingAccepted[v] or s.listedQuestIDs and s.listedQuestIDs[v]
            or AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[v])
            and read(Q and Q.IsOnQuest,v)==false and read(Q and Q.IsQuestFlaggedCompleted,v)==false
            and read(Q and Q.IsQuestDisabledForSession,v)==false and read(Q and Q.IsQuestTrivial,v)==false
            and read(Q and Q.IsRepeatableQuest,v)==false and read(Q and Q.IsQuestReplayable,v)==false
            and read(Q and Q.IsFailed,v)~=true
    end
    if not (unstarted(item.id) and unstarted(q.id)) then return end
    local ready=read(Q and Q.ReadyForTurnIn,q.id)
    if ready==true or ready==1 then return end
    return ("%s (quest level %d)"):format(r[8],r[7]),r[4],chart.name
end

function AT.SameLevelingChapterHorizon(a,b)
    if type(a)~="table" or type(b)~="table" or #a~=#b then return false end
    for i,x in ipairs(a) do
        local y=b[i]
        if y.questID~=x.questID or y.requires~=x.requires or y.title~=x.title
            or y.areaID~=x.areaID or y.dungeon~=x.dungeon or not sameContact(x.contact,y.contact) then return false end
    end
    return true
end

local function newFieldGuide(picker,frame,w,canvas,theme,openMap,track,canTrack,chartFor,clearNotice)
    local desk=CreateFrame("Frame",nil,picker)
    picker.fieldGuide=desk
    desk:SetFrameLevel(picker:GetFrameLevel()+2)
    desk:Hide()
    desk:HookScript("OnHide",function()
        if desk.StopRemoteGiverCheck then desk:StopRemoteGiverCheck() end
        desk.remoteGiverNotice,desk.remoteGiverOrder=nil,nil
        desk.pickupHandoff=nil;desk.contactGroup=nil
        if desk.CloseOverlaps then desk.CloseOverlaps() end
        if desk.CloseLegPreview then desk:CloseLegPreview() end
        if desk.herePress then desk.herePress=false end
        desk.localPickup,desk.localPickupNotice=nil,nil
    end)
    local gold,white,mint,muted={1,.78,.40,1},{1,.95,.84,1},{.48,.88,.78,1},{.76,.78,.76,1}
    local dark,slate={.050,.043,.034,1},{.087,.074,.056,1}
    local function box(o,parent,x,y,width,height)
        o:ClearAllPoints();o:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
        o:SetSize(math.max(1,width),math.max(1,height))
    end
    local function ink(parent,sz,c,wrap)
        local o=theme.label(parent,"GameFontHighlight","",c)
        local face,_,flags=read(o.GetFont,o)
        if face then o:SetFont(face,sz,flags) end
        o:SetWordWrap(wrap==true)
        if o.SetJustifyV then o:SetJustifyV("TOP") end
        return o
    end
    local function label(o,parent,x,y,width,height,value)
        box(o,parent,x,y,width,height);o:SetText(value)
    end
    local function paint(parent,c)
        return theme.fill(parent,"BORDER",c)
    end
    -- Original field atlas: 8 individual seals, 4 controls and a panel.
    -- Crop to texel centres; transparent gutters keep neighbouring sprites out.
    local function face(o,size)
        local f,_,flags=read(o.GetFont,o)
        if f then o:SetFont(f,size,flags) end
    end
    local function atlas(t,k)
        local width,height=k<8 and 64 or k<12 and 128 or 256,k<8 and 64 or k<12 and 32 or 64
        local x,y=(k%(256/width))*width,k<8 and math.floor(k/4)*64 or k<12 and 128+math.floor((k-8)/2)*32 or 192
        t:SetTexture("Interface\\AddOns\\NQT\\LevelGuideAtlas.tga")
        t:SetTexCoord((x+.5)/256,(x+width-.5)/256,(y+.5)/256,(y+height-.5)/256)
    end
    local function seal(parent,k)
        local t=parent:CreateTexture(nil,"ARTWORK")
        atlas(t,k)
        return t
    end
    function desk.StyleAction(b,primary)
        atlas(b.bg,primary and 10 or 8)
        -- The hover rim must not switch a dark foreground onto a dark fill.
        atlas(b.wash,primary and 10 or 11)
        if primary and b.wash.SetVertexColor then b.wash:SetVertexColor(.86,1,.9,1) end
        if b.wash.SetAlpha then b.wash:SetAlpha(.18) end
        b.caption:SetTextColor(unpack(primary and dark or white))
        face(b.caption,13)
    end
    local function click(name,fn)
        return theme.button(desk,name,85,24,0,0,function(btn)
            if btn:IsShown() and w:IsShown() and frame:IsShown() and picker:IsShown() and desk:IsShown()
                and frame.areaMode=="leveling" and desk.census==w.result
                and not (picker.expeditionFollow and picker.expeditionFollow.sheet:IsShown())
                and not (picker.planBoard and picker.planBoard:IsShown())
                and desk.mapOwner==AT.char and desk.mapCharacter==characterKey() then fn() end
        end)
    end
    local function stillPreviewing(before,e,a,snap)
        local item=e and e.item
        local Q=C_QuestLog
        return before and item and AT.db and AT.db.enabled and item.id==before.id and before.area==a.id
            and before.owner==AT.char and before.character==characterKey()
            and before.faction==read(UnitFactionGroup,"player")
            and before.level==snap.level and read(AT.GetLiveLevelGuideLevel)==snap.level
            and item.name==before.name and item.giver==before.giver and item.action==before.action
            and item.actionable==before.offered and item.partyDeferred==before.party
            and e.map==before.map and e.x==before.x and e.y==before.y
            and not (snap.completed and snap.completed[item.id]==true)
            and read(Q and Q.IsOnQuest,item.id)~=true and read(Q and Q.IsQuestDisabledForSession,item.id)~=true
    end
    local function selectEntry(e,explicit)
        if e then
            if picker.expeditionFollow then picker.expeditionFollow:ReplaceStop(e.item.id) end
            -- Moving to another marker from the temporary roadbook is an
            -- explicit chart preview, not consent to rerank to another zone.
            if desk.roadbook and not desk.preview and not desk.followHere
                and (not desk.chosen or desk.chosen.id~=desk.roadbook.area) then desk.preview=desk.roadbook.area end
            desk.pickupHandoff,desk.roadbook=nil,nil
            desk.focus=(explicit or e~=desk.plan.entries[1] or desk.chosen and desk.chosen.scope=="quick_level"
                and e.item.id~=desk.chosen.questID) and e.item.id or nil
            local item=e.item
            desk.focusStamp=explicit and {id=item.id,name=item.name,giver=item.giver,action=item.action,
                offered=item.actionable,party=item.partyDeferred,map=e.map,x=e.x,y=e.y,
                area=desk.area.id,level=w.result.level,owner=AT.char,character=characterKey(),faction=read(UnitFactionGroup,"player")} or nil
            desk.reading,desk.legNotice,desk.localPickupNotice=nil,nil,nil;clearNotice();frame:Update()
        end
    end
    local function watchChapterControls(enabled)
        if desk.chapterWatching==enabled then return end
        desk.chapterWatching=enabled
        local fn=enabled and desk.RegisterEvent or desk.UnregisterEvent
        read(fn,desk,"PLAYER_CONTROL_LOST")
        read(fn,desk,"PLAYER_CONTROL_GAINED")
    end
    local function selectArea(a)
        if a then
            if picker.expeditionFollow then picker.expeditionFollow:Clear() end
            desk.followHere,desk.pickupHandoff,desk.roadbook=nil,nil,nil
            if desk.chapterRun then desk:StopChapter(desk.chapterRun) end
            desk.preview=a.id;desk.focus,desk.focusStamp,desk.reading=nil,nil,nil;clearNotice();frame:Update()
        end
    end
    function desk:Reset(keepChoice)
        if self.StopRemoteGiverCheck then self:StopRemoteGiverCheck() end
        self.remoteGiverNotice,self.remoteGiverOrder=nil,nil
        if self.CloseOverlaps then self.CloseOverlaps() end
        if self.CloseLegPreview then self:CloseLegPreview() end
        if not keepChoice then
            if self.chapterRun then self:StopChapter(self.chapterRun) end
            self.chosen,self.horizonFinish=nil,nil
        end
        self.focus,self.focusStamp,self.preview,self.census,self.plan,self.area,self.item=nil,nil,nil,nil,nil,nil,nil
        self.followHere,self.localArea=nil,nil
        if self.herePress then self.herePress=false end
        self.localPickup,self.localPickupNotice=nil,nil
        self.reading=nil
        self.active,self.companion,self.alternate,self.chapterVisit=nil,nil,nil,nil
        self.pickupHandoff,self.contactGroup,self.roadbook,self.stockContactGroup,self.stockNext=nil,nil,nil,nil,nil
        self.pickupContacts,self.pickupSlots=nil,nil
        for _,b in ipairs(self.chartFrame and self.chartFrame.badges or {}) do b.entry=nil;b:Hide() end
    end
    -- Explicitly inspect an exact next contact. This is a temporary atlas
    -- highlight, not a new course, route, or world-map pin.
    function desk:PreviewRoadbookContact(scope,leg,retry)
        self.roadbook={area=scope.area.id,chart=scope.map,owner=scope.owner,character=scope.guid,
            id=leg.item.id,contact=leg.contact,retry=retry==true}
        self.focus,self.focusStamp,self.reading,self.pickupHandoff=nil,nil,nil,nil
        clearNotice()
    end
    -- Reorder known starts only after meaningful movement. No new
    -- census or route solve on the movement timer.
    function desk:Moved()
        if not self:IsShown() or not self.plan or self.census~=w.result or not self.area then return end
        local map=self.census.currentMap
        if not id(map) or self.mapOwner~=AT.char or self.mapCharacter~=characterKey() then return end
        local watch=self.chapterVisit
        if watch and watch.snapshot==self.census and self:AllowsStockContactHandoff() then
            local position=read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
                and read(IsInRaid)==false and read(UnitIsDeadOrGhost,"player")==false
                and read(C_Map and C_Map.GetBestMapForUnit,"player")==map and currentRankingPosition(map) or nil
            local nextStop=self:ClosestPaidChapter(watch.candidates,position)
            if (nextStop and nextStop.quest)~=(self.localPickup and self.localPickup.quest) then
                frame:Update();return
            end
        end
        if self.active.map~=map then return end
        local from=currentRankingPosition(map)
        local p=self.plan.origin
        if from and (not p or ((p.x-from.x)*from.w)^2+((p.y-from.y)*from.h)^2>=60^2) then
            local old=self.plan
            self.plan=expedition(self.area,w.result,self.pickupContacts,self.pickupSlots)
            if frame.activityCache and (old.rewardCourse and old.rewardCourse.single
                or self.plan.rewardCourse and self.plan.rewardCourse.single) then frame.activityCache.outdoors=nil end
            frame:Update()
        end
    end
    -- A stock marker can suggest another nearby available quest at the
    -- same independently matched NPC. It is not a route, Follow/Track
    -- permission, or authority to change a deliberately selected plan.
    function desk:IsNearStockContact(s,contact)
        local stamp=s and s.levelingOfferIdentity
        if not (stamp and contact and stamp.owner==AT.char and stamp.guid and stamp.guid==characterKey()
            and stamp.level==s.level and stamp.level==read(AT.GetLiveLevelGuideLevel)
            and stamp.faction==contact.faction and stamp.faction==read(UnitFactionGroup,"player")
            and stamp.rawMapID==contact.map and s.rawPlayerMap==contact.map and s.currentMap==contact.map
            and read(C_Map and C_Map.GetBestMapForUnit,"player")==contact.map
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false and read(IsInRaid)==false) then return false end
        local p=currentRankingPosition(contact.map)
        return p and ((p.x-contact.x)*p.w)^2+((p.y-contact.y)*p.h)^2<=100^2 or false
    end
    function desk:AllowsStockContactHandoff()
        local follow=picker.expeditionFollow
        return not (self.preview or self.followHere or self.focusStamp or self.reading or self.roadbook
            or self.chosen or self.chapterRun or follow and (follow:HasAcceptedIntent() or follow.sheet:IsShown())
            or picker.planBoard and picker.planBoard:IsShown())
    end
    function desk:RememberStockContact(a,e,group,contact)
        local before=self.stockContactGroup
        self.stockContactGroup=nil
        if not self:AllowsStockContactHandoff() then return end
        if not e.contact and group and contact and self:IsNearStockContact(w.result,contact) then
            self.stockContactGroup={contact=contact,members=group,area=a.id,id=e.item.id,title=e.item.name}
        elseif before and before.area==a.id and before.id==e.item.id and before.title==e.item.name
            and self:IsNearStockContact(w.result,before.contact) then
            -- Opening the real detail replaces the stock POI method.
            -- Keep only this pending suggestion at that exact creature.
            local pane,accept=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton
            local guid=read(UnitGUID,"questnpc")
            local entity=type(guid)=="string" and #guid<=96
                and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))
            if read(pane and pane.IsVisible,pane)==true and read(accept and accept.IsVisible,accept)==true
                and read(GetQuestID)==e.item.id and read(GetTitleText)==before.title
                and read(UnitExists,"questnpc")==true and read(UnitIsPlayer,"questnpc")==false
                and read(UnitName,"questnpc")==before.contact.actor and entity==before.contact.npc then
                self.stockContactGroup=before
            end
        end
    end
    -- Only a matching native acceptance can advance this companion.
    -- It remembers nothing after the next verified result or a new view.
    function desk:NoteContactAcceptance(qid,liveMap)
        local e=self.active
        if not (self:IsShown() and w:IsShown() and frame:IsShown() and picker:IsShown()
            and frame.areaMode=="leveling" and self.census==w.result
            and not (picker.expeditionFollow and picker.expeditionFollow.sheet:IsShown())
            and self.mapOwner==AT.char and self.mapCharacter==characterKey()
            and e and e.item.id==qid) then return end
        local contact,members,stock=e.contact,self.contactGroup,self.stockContactGroup
        if not (contact and members) then
            if not (stock and stock.area==self.area.id and stock.id==qid and stock.title==e.item.name
                and self:AllowsStockContactHandoff() and self:IsNearStockContact(w.result,stock.contact)) then return end
            contact,members=stock.contact,stock.members
        else stock=nil end
        if contact.map~=read(liveMap) or contact.faction~=read(UnitFactionGroup,"player") then return end
        self.pickupHandoff={source=self.census,area=self.area.id,accepted=qid,contact=contact,
            owner=AT.char,character=self.mapCharacter,members=members,stock=stock~=nil}
    end
    local function chapterLegStamp(area,item)
        return {areaID=area.id,id=item.id,name=item.name}
    end
    function desk:ArmChapter(area,first,chapter,rewardStop)
        local contact=chapterContact(area,first.item,w.result.currentMap)
        if not contact then return end
        self.chapterRun={owner=AT.char,guid=characterKey(),faction=contact.faction,map=contact.map,source=area.id,
            edges=chapter,index=0,quest=first.item.id,contact=contact,accepted=false,waiting=false,
            pickup=chapterLegStamp(area,first.item),title=safeTitle(first.item.name),
            oneSlot=rewardStop and true or nil,oneSlotLevel=rewardStop and w.result.level,
            twoContacts=rewardStop and rewardStop.secondContact~=nil or nil,
            stepXP=rewardStop and rewardStop.members[1].xp}
        watchChapterControls(true)
    end
    local function retireChapterLeg(r)
        local follow=picker.expeditionFollow
        if follow then follow:RetireChapterLeg(r,r.quest) end
        r.pickup=nil
    end
    function desk:StopChapter(r)
        if self.chapterRun==r then
            self.chapterRun=nil
            watchChapterControls(false)
            if self.chosen and self.chosen.scope=="chapter" then self.chosen=nil end
            self.focus,self.focusStamp,self.reading=nil,nil,nil
        end
    end
    -- The chart below a confirmed flight is not a ground arrival. Recheck
    -- only the live player chart, then the original signed Chapter offer.
    -- No navigation state, walking result or elapsed time proves landing.
    local function chapterTravel(r,snap,taxi)
        if taxi==true then
            r.flight,r.groundEvent=true,nil
            return "flight"
        end
        if not r.flight then return end
        local raw=read(C_Map and C_Map.GetBestMapForUnit,"player")
        if taxi~=false or read(IsInInstance)~=false or not id(raw) or not snap
            or raw~=snap.rawPlayerMap or not id(snap.currentMap)
            or read(AT.GetLevelGuidePlayerZoneChart,raw)~=snap.currentMap then return "location" end
        if snap.currentMap~=r.map then return "away" end
    end
    desk:SetScript("OnEvent",function(_,event)
        local r=desk.chapterRun
        if not (r and w:IsShown() and frame:IsShown() and picker:IsShown() and frame.areaMode=="leveling"
            and not (desk.preview or desk.roadbook or desk.followHere)
            and r.owner==AT.char and r.guid==characterKey() and r.faction==read(UnitFactionGroup,"player")) then return end
        local taxi=read(UnitOnTaxi,"player")
        if taxi==true and not r.flight then frame:Update()
        elseif event=="PLAYER_CONTROL_GAINED" and taxi~=true and r.flight and not r.groundEvent then
            -- Re-prove the original contact on a real landing, once. An
            -- early control event with unreadable state cannot consume it.
            if taxi==false and read(IsInInstance)==false and id(read(C_Map and C_Map.GetBestMapForUnit,"player")) then
                r.groundEvent=true
                if not (w.HasQueuedGuideCensus and w:HasQueuedGuideCensus()) then read(w.RefreshJourneyEvidence,w) end
            end
            frame:Update()
        end
    end)
    -- An already-open exact native NPC offer can be acted on even when
    -- the stock detail/greeting has no POI. The chapter's saved point is
    -- contact identity only here; never copy it into a guide map action.
    local function openChapterStep(area,item,contact,snapshot)
        if not (contact and item.actionable and item.action=="pick_up" and not item.partyDeferred
            and snapshot.currentMap==contact.map and area.map==contact.map and area.id==snapshot.currentPlaceID
            and contact.faction==read(UnitFactionGroup,"player") and read(UnitOnTaxi,"player")==false) then return end
        local source=area.sources[item.id]
        local q=source and source.quest
        local place=source and source.offerPlaceID
        if not (q and source.offerMap==contact.map and place==area.id and hasOffer(q,place)
            and q.journeyLiveOfferEntity==contact.npc and q.journeyLiveOfferActor==contact.actor
            and read(C_QuestLog and C_QuestLog.IsOnQuest,item.id)==false
            and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,item.id)~=true
            and not (q.levelingOfferPoints and q.levelingOfferPoints[place])) then return end
        -- The direct-offer collector can drop a contradictory point
        -- from its eligible rows. Look at the already captured stock
        -- chart once so that a real current marker never gets bypassed.
        local native=read(snapshot.capturedPOIs,contact.map)
        if type(native)=="table" then
            if #native>128 then return end
            for _,poi in ipairs(native) do
                if ordinary(poi) and type(poi)=="table" and ordinary(poi.questID) and poi.questID==item.id
                    and (not ordinary(poi.x) or not ordinary(poi.y) or poi.x~=nil or poi.y~=nil) then return end
            end
        end
        local contacts=openPickupContacts({rows={item},sources=area.sources,id=area.id,map=area.map,kind=area.kind},snapshot)
        return contacts and contacts[item.id]==contact.actor
    end
    local function activeChapterLog(q)
        local Q=C_QuestLog
        if read(Q and Q.IsOnQuest,q)~=true or read(Q.IsFailed,q)~=false then return end
        local i=read(Q.GetLogIndexForQuestID,q)
        local row=id(i) and i<=128 and read(Q.GetInfo,i)
        return type(row)=="table" and ordinary(row.questID) and row.questID==q
            and ordinary(row.isHeader) and row.isHeader==false and ordinary(row.isHidden) and row.isHidden==false
            and ordinary(row.isTask) and row.isTask==false
    end
    function desk:ObserveChapter(qid,accepted,liveMap,event)
        local r=self.chapterRun
        if not r or not w:IsShown() or not frame:IsShown() then return end
        if r.owner~=AT.char or r.guid~=characterKey() or r.faction~=read(UnitFactionGroup,"player") then self:StopChapter(r);return end
        if accepted and (read(UnitOnTaxi,"player")~=false or read(IsInInstance)~=false) then return end
        if accepted and r.twoContacts and (read(C_Map and C_Map.GetBestMapForUnit,"player")~=r.map
            or read(IsInRaid)~=false or read(UnitIsDeadOrGhost,"player")~=false) then return end
        local pending=r.openPickup
        if pending and r.waiting and accepted and pending.step.questID==qid and pending.snapshot==w.result
            and r.edges[r.index+1]==pending.step and pending.step.requires==r.quest
            and self.item and self.item.id==qid
            and not (self.preview or self.roadbook or self.followHere)
            and self:IsShown() and read(liveMap)==r.map and read(IsInInstance)==false
            and read(UnitOnTaxi,"player")==false and read(UnitLevel,"player")==w.result.level
            and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,qid)~=true then
            r.index,r.quest,r.contact,r.accepted,r.waiting,r.openPickup=r.index+1,qid,pending.step.contact,true,false,nil
            self.chosen={id=r.source,owner=r.owner,character=r.guid,scope="chapter",level=w.result.level,questID=qid}
            r.pickup,r.title,r.stepXP=pending.pickup,safeTitle(pending.step.title),pending.step.exactXP
        elseif r.quest~=qid or r.waiting then return
        elseif accepted and read(liveMap)==r.map then
            if r.twoContacts and not activeChapterLog(qid) then
                r.acceptancePending=true
                return
            end
            r.accepted,r.acceptancePending,r.withdrawn=true,nil,nil
            r.departedQuest=nil
        elseif event=="QUEST_REMOVED" and r.twoContacts then
            -- The removal packet can precede a real hand-in event. Keep
            -- the witnessed acceptance, but never advance on removal.
            r.acceptancePending=nil
            r.withdrawn=true
        elseif event=="QUEST_REMOVED" and r.accepted and not r.oneSlot then
            -- Remember the event only when this chapter's accepted row
            -- was present in the last owned census. Do not infer payment.
            local s=w.result
            local stamp=s and s.levelingOfferIdentity
            if stamp and stamp.owner==r.owner and stamp.guid==r.guid and stamp.faction==r.faction
                and stamp.rawMapID==r.map and s.rawPlayerMap==r.map and s.currentMap==r.map
                and read(C_Map and C_Map.GetBestMapForUnit,"player")==r.map
                and s.listedQuestIDs and s.listedQuestIDs[qid] and s.completed and s.completed[qid]==false then
                r.departedQuest=qid
            end
        elseif event=="QUEST_TURNED_IN" and r.accepted then
            r.waiting=true
            local nextStep=r.edges[r.index+1]
            if nextStep and nextStep.retainedTerminal and nextStep.requires==qid
                and w.result and w.result.rawPlayerMap==r.map and w.result.currentPlaceID==r.source
                and (w.result.listedQuestIDs and w.result.listedQuestIDs[qid] or r.departedQuest==qid) then
                -- This is the payout event. An earlier owned removal may identify
                -- the leg, but never substitutes for confirmed payment.
                r.terminalPaid=qid
            end
            retireChapterLeg(r)
        end
        local follow=picker.expeditionFollow
        if accepted and r.accepted and read(liveMap)==r.map and follow and r.pickup
            and not (self.preview or self.roadbook or self.followHere) and frame.areaMode=="leveling" and (not picker.planBoard or not picker.planBoard:IsShown()) then
            follow:StartChapterLeg(r,r.pickup,qid)
            r.pickup=nil
        end
    end
    local function sameChapterSite(now,expected)
        return now and expected and now.map==expected.map and now.npc==expected.npc and now.actor==expected.actor
            and now.faction==expected.faction and math.abs(now.x-expected.x)+math.abs(now.y-expected.y)<=.0015
    end
    -- Recheck a pickup already selected inside the opted-in chapter. An
    -- offer appearing is not acceptance; if it vanishes again we must not
    -- silently switch the displayed itinerary while keeping the chapter.
    function desk:CurrentChapterOffer(r,areas,snap)
        local p=r.pickup
        local slot=questlogSlots(C_QuestLog,snap)
        if not (p and p.id==r.quest and p.areaID==r.source and id(slot)
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
            and (not r.twoContacts or exactKnownStandardSlots(C_QuestLog,snap,slot))) then return end
        local prev=r.index>0 and r.edges[r.index]
        local paid=prev and prev.requires
        -- The same visible, already verified census owns this chart metadata.
        -- Still re-read the exact offer, actor and point on the existing path.
        local sameCensus=prev and prev.retainedTerminal and self:IsShown() and self.census==snap
            and self.item and self.item.id==r.quest and snap.rawPlayerMap==r.map
        if paid and not (snap.completed and snap.completed[paid]==true
            or AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[paid]==true) then return end
        for _,a in ipairs(areas or {}) do
            if a.id==r.source and a.map==r.map and a.kind=="zone" then
                for _,row in ipairs(a.rows) do
                    if row.id==r.quest and row.actionable and row.action=="pick_up" and not row.partyDeferred
                        and (not r.oneSlot or not row.groupAdvice and not row.completionWindow
                            and row.xpConfidence=="verified" and row.xp==r.stepXP)
                        and (not r.twoContacts or AT.IsLevelingTwoContactOffer(row,snap))
                        and sameContact(chapterContact(a,row,r.map,sameCensus),r.contact) then
                        return a,row
                    end
                end
                return
            end
        end
    end
    -- The visible preview stays a two-link lookahead. Preserve one verified
    -- continuation once the last previewed leg is actually held, using only
    -- the in-scope census and a static signed contact; no new native reads.
    function desk:RetainTerminalChapterLink(r,areas,s)
        local stamp=s.levelingOfferIdentity
        local held=s.levelingLocalHeldPhases and s.levelingLocalHeldPhases[r.quest]
        local chosen=self.chosen
        if not (self.chapterRun==r and chosen and chosen.scope=="chapter" and chosen.questID==r.quest
            and r.accepted and not (r.waiting or r.oneSlot or r.twoContacts or r.departedQuest)
            and r.index==2 and #r.edges==2 and r.edges[2].questID==r.quest and r.terminalChecked~=s
            and held and (held.phase=="In log" or held.phase=="Turn in") and held.name==r.title
            and s.listedQuestIDs and s.listedQuestIDs[r.quest] and s.completed and s.completed[r.quest]==false
            and stamp and stamp.owner==r.owner and stamp.guid==r.guid and stamp.faction==r.faction
            and stamp.level==s.level and stamp.rawMapID==r.map and s.rawPlayerMap==r.map
            and s.currentPlaceID==r.source and not (s.awaitingRace or s.awaitingClass)) then return end
        r.terminalChecked=s
        for _,area in ipairs(areas) do
            if area.id==r.source and area.map==r.map and area.kind=="zone" then
                local step=area.nextUnlocks and area.nextUnlocks[r.quest]
                local quest,place=step and step.quest,step and step.place
                if not (quest and place and place.kind=="zone" and place.id==r.source and place.map==r.map
                    and id(quest.id) and quest.id~=r.quest and quest.id~=r.edges[1].questID
                    and quest.id~=r.edges[1].requires and quest.locked and not quest.confirmed
                    and quest.status=="Locked follow-up" and quest.eligible==true and quest.fits and not quest.lowXP
                    and s.completed[quest.id]==false and not s.listedQuestIDs[quest.id]
                    and not (s.pendingAccepted and s.pendingAccepted[quest.id] or s.hiddenQuestIDs and s.hiddenQuestIDs[quest.id])
                    and quest.levelingOutdoorHardPrior=="unpaid_outdoor_prior" and quest.levelingOutdoorPriorID==r.quest) then return end
                local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[quest.id]
                local rule=AT.GetLevelGuideOutdoorPaidPrior(quest.id,d,place)
                local side=r.faction=="Alliance" and 1 or r.faction=="Horde" and 2
                if not (rule and side and rule[10]==r.quest and rule[6]==side and rule[7]==r.map
                    and rule[8]==r.contact.npc and rule[9]==r.contact.actor) then return end
                local title=safeTitle(quest.name)
                local _,contact=verifiedUnlockContact(quest,{map=r.map,faction=r.faction,title=s.currentPlaceName})
                if not (title and contact and contact.npc==rule[8] and contact.actor==rule[9]) then return end
                if title==r.title and id(quest.level) then title=title..(" (follow-up, quest level %d)"):format(quest.level) end
                r.terminalChecked=nil
                r.edges[3]={questID=quest.id,requires=r.quest,title=title,contact=contact,areaID=place.id,
                    conditional=true,retainedTerminal=true}
                return
            end
        end
    end

    function desk:ChapterChoice(areas)
        local r=self.chapterRun
        if not r then return end
        -- Re-prove each view. Closing or changing the native offer without
        -- accepting simply returns to the same waiting chapter edge.
        r.openPickup=nil
        local map=w.result.currentMap
        if self.followHere or self.preview or self.roadbook then return end
        if r.owner~=AT.char or r.guid~=characterKey() or r.faction~=read(UnitFactionGroup,"player") then self:StopChapter(r);return end
        if r.oneSlot and id(w.result.level) and w.result.level~=r.oneSlotLevel then self:StopChapter(r);return end
        local taxi=read(UnitOnTaxi,"player")
        if chapterTravel(r,w.result,taxi) then return end
        r.flight,r.groundEvent=nil,nil
        if id(map) and map~=r.map then self:StopChapter(r);return end
        if map~=r.map or read(IsInInstance)~=false then return end
        if taxi==false then self:RetainTerminalChapterLink(r,areas,w.result) end
        local paid=w.result.completed and w.result.completed[r.quest]==true
            or AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[r.quest]==true
        -- The Guide may have been closed while an already witnessed leg
        -- paid. Use the exact completed receipt, not a removed/log-ready
        -- row, before the later pickup can even be considered.
        local Q=C_QuestLog
        if r.twoContacts then
            if read(UnitOnTaxi,"player")~=false or read(C_Map and C_Map.GetBestMapForUnit,"player")~=r.map
                or w.result.rawPlayerMap~=r.map or read(IsInRaid)~=false
                or read(UnitIsDeadOrGhost,"player")~=false then return end
            if r.acceptancePending and activeChapterLog(r.quest) then
                r.accepted,r.acceptancePending,r.withdrawn=true,nil,nil
            end
            -- Imported completion is not payment for this chosen course.
            paid=AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[r.quest]==true
        end
        if r.accepted and not r.waiting and paid and read(Q and Q.IsOnQuest,r.quest)==false
            and read(Q and Q.IsRepeatableQuest,r.quest)~=true then
            r.waiting=true
            retireChapterLeg(r)
        end
        if r.waiting and paid then
            local nextStep=r.edges[r.index+1]
            if not nextStep or nextStep.dungeon or nextStep.contact.map~=r.map or nextStep.areaID~=r.source then
                self:StopChapter(r)
                return
            end
            if nextStep.retainedTerminal and not (r.terminalPaid==r.quest
                and w.result.completed and w.result.completed[r.quest]==true
                and w.result.listedQuestIDs and not w.result.listedQuestIDs[r.quest]
                and not (w.result.pendingAccepted and w.result.pendingAccepted[r.quest])) then return end
            local cap=questlogSlots(C_QuestLog,w.result)
            if not (cap and cap>0) then return end
            if r.twoContacts then
                r.gapSeen=AT.ReadLevelingTwoContactGap(w.result)
                if read(Q and Q.IsOnQuest,r.quest)~=false or not r.gapSeen or r.gapSeen>nextStep.exactXP
                    or not exactKnownStandardSlots(Q,w.result,cap) then return end
            end
            for _,a in ipairs(areas) do
                if a.id==r.source then
                    for _,row in ipairs(a.rows) do
                        if row.id==nextStep.questID and row.actionable and row.action=="pick_up" and not row.partyDeferred
                            and (not r.oneSlot or not row.groupAdvice and not row.completionWindow
                                and row.xpConfidence=="verified" and row.xp==nextStep.exactXP)
                            and (not r.twoContacts or AT.IsLevelingTwoContactOffer(row,w.result)) then
                            local now=chapterContact(a,row,map)
                            local expected=nextStep.contact
                            if sameChapterSite(now,expected) and (not r.twoContacts or exactTwoContactPin(row.id,now)) then
                                r.index,r.quest,r.contact,r.accepted,r.waiting=r.index+1,row.id,now,false,false
                                r.withdrawn,r.acceptancePending=nil,nil
                                r.pickup,r.title,r.stepXP=chapterLegStamp(a,row),safeTitle(row.name),nextStep.exactXP
                                self.focus,self.reading=row.id,nil
                                self.chosen={id=a.id,owner=r.owner,character=r.guid,scope="chapter",
                                    level=w.result.level,questID=row.id}
                                return a
                            elseif not r.twoContacts and not now and nextStep.requires==r.quest and openChapterStep(a,row,expected,w.result) then
                                r.openPickup={step=nextStep,snapshot=w.result,pickup=chapterLegStamp(a,row)}
                                self.focus,self.focusStamp,self.reading=row.id,nil,nil
                                return a
                            end
                        end
                    end
                    break
                end
            end
            return
        end
        if not r.accepted and not r.waiting then
            local area,row=self:CurrentChapterOffer(r,areas,w.result)
            if row then self.focus=row.id;return area end
        end
    end
    function desk:ConfirmedChapterDeparture()
        local r,s=self.chapterRun,w.result
        local stamp=s and s.levelingOfferIdentity
        local Q=C_QuestLog
        local q=r and r.quest
        local known=s and s.compareOwnedStarts and s.compareOwnedStarts[s.currentMap]
        if not (r and id(q) and r.departedQuest==q and r.accepted and not r.waiting and not r.oneSlot
            and not (self.preview or self.followHere or self.roadbook or r.flight or r.openPickup)
            and r.owner==AT.char and r.guid==characterKey() and r.faction==read(UnitFactionGroup,"player")
            and stamp and stamp.owner==r.owner and stamp.guid==r.guid and stamp.faction==r.faction
            and stamp.rawMapID==r.map and s.rawPlayerMap==r.map and s.currentMap==r.map and s.currentPlaceID==r.source
            and id(s.level) and s.level<60 and stamp.level==s.level and read(AT.GetLiveLevelGuideLevel)==s.level
            and read(C_Map and C_Map.GetBestMapForUnit,"player")==r.map
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
            and not (read(_G.QuestFrame and _G.QuestFrame.IsVisible,_G.QuestFrame)==true
                or read(_G.GossipFrame and _G.GossipFrame.IsVisible,_G.GossipFrame)==true)
            and frame.areaMode=="leveling" and w:IsShown() and frame:IsShown() and picker:IsShown()
            and not (picker.planBoard and picker.planBoard:IsShown())
            and s.completed and s.completed[q]==false and s.listedQuestIDs and not s.listedQuestIDs[q]
            and not (s.pendingAccepted and s.pendingAccepted[q] or known and known[q]
                or r.owner.levelGuideTurnIns and r.owner.levelGuideTurnIns[q])
            and Q and type(Q.GetLogIndexForQuestID)=="function" and read(Q.IsOnQuest,q)==false
            and read(Q.IsQuestFlaggedCompleted,q)==false and read(Q.ReadyForTurnIn,q)==false) then return end
        local ok,index=pcall(Q.GetLogIndexForQuestID,q)
        if not (ok and ordinary(index) and (index==nil or index==0)) then return end
        local actor=r.contact and safeTitle(r.contact.actor)
        if not (actor and r.title) then return end
        return {scope=r,questID=q,title=r.title,actor=actor,stage="Selected quest left your log",
            note="Hand-in isn't confirmed. Wait for WoW to update, or resume Auto to find other work.",
            current=true,departure=true}
    end
    function desk:ChapterReview(areas)
        local r,snap=self.chapterRun,w.result
        if not (r and snap and id(snap.level) and snap.level<60 and read(AT.GetLiveLevelGuideLevel)==snap.level
            and r.owner==AT.char and r.guid==characterKey() and r.faction==read(UnitFactionGroup,"player")
            and not (self.preview or self.followHere or self.roadbook)) then return end
        local taxi=read(UnitOnTaxi,"player")
        local travel=chapterTravel(r,snap,taxi)
        if travel then
            local stage=travel=="flight" and "Chapter paused on a flight path"
                or travel=="location" and "Waiting for your outdoor location" or "Outside the selected chapter's area"
            local note=travel=="flight" and "Wait until you land. The guide won't offer another pickup or change your pin in flight."
                or travel=="location" and "The game hasn't confirmed your outdoor position. Your chapter stays selected."
                or "The chapter stays selected. Return to its area to recheck it, or resume Auto for work here."
            local actor=r.contact and safeTitle(r.contact.actor)
            if not (id(r.quest) and r.title and actor) then return end
            return {scope=r,questID=r.quest,title=r.title,actor=actor,stage=stage,note=note,current=true,travel=travel,
                allowResume=travel=="away",groundMap=travel=="away" and snap.currentMap or nil,
                groundRaw=travel=="away" and snap.rawPlayerMap or nil}
        end
        if r.twoContacts and r.withdrawn and not r.waiting and snap.currentMap==r.map and read(IsInInstance)==false
            and not (AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[r.quest]) then
            return {scope=r,questID=r.quest,title=r.title,actor=r.contact.actor,stage="Selected quest left your log",
                note="A hand-in is not confirmed. The second pickup is not selected. You can resume Auto to compare other options.",current=true}
        end
        if not ((r.waiting or not r.accepted) and snap.currentMap==r.map and read(IsInInstance)==false
            and taxi~=true and not (w.HasJourneyLocationChanged and w:HasJourneyLocationChanged())) then return end
        if r.openPickup and r.openPickup.snapshot==snap then return end
        local current=not r.waiting
        local contact,title,qid,prior
        if current then
            local pickup=r.pickup
            if not (pickup and pickup.id==r.quest and pickup.areaID==r.source
                and r.contact and r.contact.map==r.map) then return end
            if areas==nil then
                -- Only Resume Auto needs a new prospect list on demand;
                -- normal painting reuses the already evaluated census.
                areas=read(AT.BuildLevelingProspects,snap)
            end
            if type(areas)~="table" or self:CurrentChapterOffer(r,areas,snap) then return end
            local edge=r.index>0 and r.edges[r.index]
            if r.index>0 and not (edge and edge.questID==r.quest and edge.areaID==r.source
                and not edge.dungeon and sameChapterSite(r.contact,edge.contact)) then return end
            contact,title,qid,prior=r.contact,safeTitle(pickup.name),r.quest,edge and edge.requires
        else
            local step=r.edges[r.index+1]
            if not (step and step.contact and step.contact.map==r.map and step.areaID==r.source
                and step.requires==r.quest and not step.dungeon) then return end
            contact,title,qid,prior=step.contact,safeTitle(step.title),step.questID,r.quest
        end
        local actor=safeTitle(contact.actor)
        if not (id(qid) and title and actor) then return end
        local Q=C_QuestLog
        local history=not prior or snap.completed and snap.completed[prior]==true
            or AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[prior]==true
        local slots=questlogSlots(Q,snap)
        local stage=current and "Chapter offer needs rechecking" or "Waiting for the next offer"
        local note=current and "The selected quest isn't confirmed right now. Your chapter stays selected; wait for the matching offer or resume Auto."
            or "This pickup is not confirmed. The guide will wait for the matching in-game offer."
        if not history then
            stage,note="Waiting for quest history","Hand-in recorded. The game hasn't confirmed completion history yet."
        elseif snap.completed and snap.completed[qid]==true then
            stage,note=current and "Chapter step already completed" or "Next quest already completed",
                "The guide won't skip to a later step. Compare other plans or resume Auto."
        elseif read(Q and Q.IsQuestDisabledForSession,qid)==true then
            stage,note=current and "Chapter step unavailable" or "Next quest unavailable",
                "The game has disabled this quest for this session."
        elseif read(Q and Q.IsOnQuest,qid)==true then
            stage,note=current and "Chapter step already in your log" or "Next quest already in your log",
                "The guide won't adopt a pickup that happened outside this chapter's verified sequence."
        elseif read(Q and Q.IsQuestTrivial,qid)==true then
            stage,note=current and "Chapter step below your range" or "Next quest below your range",
                "This quest is now marked trivial. Compare other plans or resume Auto."
        elseif slots==0 then
            stage,note=current and "Make room for this chapter step" or "Make room for the next quest",
                "Your quest log is full. The guide hasn't confirmed an offer it can advance to."
        elseif not slots or r.twoContacts and not exactKnownStandardSlots(Q,snap,slots) then
            stage,note="Check quest-log space","The guide can't read how much room is left or confirm a usable pickup."
        end
        if r.oneSlot and stage=="Waiting for the next offer" then
            stage,note="Recheck the second pickup",
                "The first quest was handed in. Wait for the same offer and reported reward before starting the second."
            local edge=r.edges[r.index+1]
            if r.twoContacts and edge and (not r.gapSeen or r.gapSeen>edge.exactXP) then
                stage,note="Recheck the XP still needed",
                    "Before starting the second quest, its reported reward must cover the current XP gap. You can resume Auto to compare other options."
            end
        end
        return {scope=r,questID=qid,title=title,actor=actor,stage=stage,note=note,current=current}
    end
    -- Areas score where qualifying work happens. This narrow, passive
    -- arrival cue uses the separately verified pickup on the chart the
    -- player has actually reached; it never moves a quest's zone reward.
    local function localPickupPreview(zones,snap,localArea)
        if localArea and (localArea.preferredCount or 0)>0 then return end
        local known=snap and snap.levelingOfferIdentity
        local now=snap and snap.currentMap
        local who=characterKey()
        local slots=questlogSlots(C_QuestLog,snap)
        if not (AT.db and AT.db.enabled and id(now) and who and id(slots)
            and type(known)=="table" and known.owner==AT.char and known.guid==who
            and known.level==snap.level and known.level==read(AT.GetLiveLevelGuideLevel)
            and known.faction==read(UnitFactionGroup,"player") and known.rawMapID==now
            and read(C_Map and C_Map.GetBestMapForUnit,"player")==now
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
            and not (w.HasJourneyLocationChanged and w:HasJourneyLocationChanged())) then return end
        for _,a in ipairs(zones or {}) do
            if a.map~=now then
                for _,item in ipairs(a.rows) do
                    local src=item.crossChartWork and item.actionable and not item.partyDeferred and a.sources[item.id]
                    if src and src.offerMap==now then
                        local contact=pickupContact(a,item,now) or stockPreviewContact(a,item,snap)
                        if contact then return {areaID=a.id,quest=item.id,title=item.name,zone=a.name,contact=contact,
                            character=who,owner=AT.char,level=snap.level} end
                    end
                end
            end
        end
    end
    -- This is a different action from starting the top-ranked zone. A
    -- completed prerequisite and exact in-range current pickup justify a
    -- brief optional stop, never a different XP rank or a hard route.
    function desk:ClosestPaidChapter(candidates,pos)
        if not pos then return end
        local best,distance
        for _,entry in ipairs(candidates) do
            local p=entry.contact
            local sq=((p.x-pos.x)*pos.w)^2+((p.y-pos.y)*pos.h)^2
            if sq<=75^2 and (not distance or sq<distance or sq==distance and entry.quest<best.quest) then
                best,distance=entry,sq
            end
        end
        return best
    end
    function desk:NearbyPaidChapter(best,here,s)
        local now=s.currentMap
        if not (best and best.map~=now and not best.here and best.preferredCount>(best.preferredZero or 0)
            and here and here.here and here.map==now and s.currentPlaceID==here.id
            and s.rawPlayerMap==now and id(questlogSlots(C_QuestLog,s)) and id(s.level) and s.level<60
            and type(s.completed)=="table"
            and AT.db and AT.db.enabled and read(IsInRaid)==false and read(UnitIsDeadOrGhost,"player")==false
            and self:AllowsStockContactHandoff()) then return end
        local faction=read(UnitFactionGroup,"player")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2
        if not side then return end
        local Q=C_QuestLog
        local held=s.listedQuestIDs or {}
        local function paid(q)
            return s.completed and s.completed[q]==true and read(Q.IsQuestFlaggedCompleted,q)==true
                and read(Q.IsRepeatableQuest,q)==false and read(Q.IsQuestReplayable,q)~=true
        end
        local candidates={}
        for i,item in ipairs(here.rows) do
            if i>16 or #candidates>=8 then break end
            if item.actionable and item.action=="pick_up" and item.chain and not item.partyDeferred
                and item.xpConfidence=="verified" and id(item.xp)
                and not (item.groupAdvice or item.fee or item.completionWindow or item.crossChartWork or item.delivery)
                and s.completed[item.id]==false and read(Q.IsQuestFlaggedCompleted,item.id)==false
                and read(Q.IsQuestDisabledForSession,item.id)==false and read(Q.IsQuestTrivial,item.id)==false
                and read(Q.IsRepeatableQuest,item.id)==false and read(Q.IsQuestReplayable,item.id)~=true then
                local src=here.sources[item.id]
                local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[item.id]
                local rule=src and src.offerMap==now and src.offerPlaceID==here.id
                    and read(AT.GetLevelGuideOutdoorPaidPrior,item.id,def,here)
                if rule and rule[7]==now and (rule[6]==0 or rule[6]==side)
                    and read(AT.GetLevelGuideOutdoorPriorState,rule,paid,held,side)==true then
                    local contact=stockPreviewContact(here,item,s)
                    if contact and contact.npc==rule[8] and contact.actor==rule[9] then
                        candidates[#candidates+1]={areaID=here.id,quest=item.id,title=item.name,zone=here.name,
                            contact=contact,character=characterKey(),owner=AT.char,level=s.level,reason="paid_chapter"}
                    end
                end
            end
        end
        if #candidates==0 then return end
        self.chapterVisit={snapshot=s,candidates=candidates}
        return self:ClosestPaidChapter(candidates,currentRankingPosition(now))
    end
    local function sameLocalPickup(a,b)
        return a and b and a.areaID==b.areaID and a.quest==b.quest and a.title==b.title and a.zone==b.zone
            and a.character==b.character and a.owner==b.owner and a.level==b.level and a.reason==b.reason
            and sameContact(a.contact,b.contact)
    end
    function desk:Choice(zones,areas)
        self.autoOpenPickup,self.chapterVisit=nil,nil
        if not w.result then self:Reset();return end
        if self.mapOwner~=AT.char or self.mapCharacter~=characterKey() then self:Reset() end
        self.localArea=nil
        for _,a in ipairs(areas) do
            if a.here and a.map==w.result.currentMap then self.localArea=a;break end
        end
        self.localPickup=localPickupPreview(zones,w.result,self.localArea)
        if self.localPickupNotice and self.localPickupNotice.map~=w.result.currentMap then self.localPickupNotice=nil end
        if self.census and self.census.currentMap~=w.result.currentMap and not self.preview then
            self.focus,self.focusStamp,self.reading=nil,nil,nil
        end
        local pending=self.pickupHandoff
        if pending and pending.source~=w.result then
            self.pickupHandoff=nil
            local now=location(w.result)
            local slots=questlogSlots(C_QuestLog,w.result)
            if pending.owner==AT.char and pending.character==characterKey() and now==pending.contact.map
                and w.result.level==pending.source.level and slots and slots>0
                and read(C_QuestLog and C_QuestLog.IsOnQuest,pending.accepted)==true
                and (not pending.stock or self:AllowsStockContactHandoff()
                    and self:IsNearStockContact(w.result,pending.contact)
                    and w.result.listedQuestIDs and w.result.listedQuestIDs[pending.accepted]
                    and w.result.completed and w.result.completed[pending.accepted]==false) then
                for _,a in ipairs(areas) do
                    if a.id==pending.area and a.here then
                        local available={}
                        for _,item in ipairs(a.rows) do available[item.id]=item end
                        for _,e in ipairs(pending.members) do
                            local item=available[e.item.id]
                            local contact=pickupContact(a,item,now)
                            if pending.stock and item and knownNoXP(item) then contact=nil
                            elseif pending.stock and not contact and item then contact=stockPreviewContact(a,item,w.result) end
                            if sameContact(pending.contact,contact) then
                                self.focus=item.id
                                if pending.stock then self.stockNext={quest=item.id,contact=contact} end
                                for i,zone in ipairs(zones) do if zone.id==a.id then return a,i end end
                                return a,0
                            end
                        end
                    end
                end
            end
        end
        -- Here follows a moving character. An explicit Top 10 comparison
        -- stays a preview until dismissed or its offers are exhausted.
        local desired=self.followHere and self.localArea and self.localArea.id or self.preview
        local branch=self:ChapterChoice(areas)
        if not desired and branch then desired=branch.id end
        local nextStop=self.roadbook
        if nextStop and nextStop.owner==AT.char and nextStop.character==characterKey()
            and w.result.currentMap==nextStop.chart and (not desired or desired==nextStop.area) then
            -- The freshly validated choice may be from an itinerary that no
            -- longer ranks first, but never overrides a different manual area.
            for _,a in ipairs(areas) do
                if a.id==nextStop.area then
                    for _,row in ipairs(a.rows) do
                        if row.id==nextStop.id and sameContact(nextStop.contact,pickupContact(a,row,nextStop.chart)) then
                            desired=a.id;break
                        end
                    end
                    break
                end
            end
        end
        if nextStop and desired~=nextStop.area then self.roadbook,self.focus=nil,nil end
        if self.chosen and (self.chosen.owner~=AT.char or self.chosen.character~=characterKey()) then self.chosen=nil end
        local chosen=self.chosen
        if chosen and chosen.scope=="quick_level" and id(w.result.level) then
            local logged=w.result.completed and w.result.completed[chosen.questID]==true
            local paid=AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[chosen.questID]==true
            if w.result.level>chosen.level or logged or paid then
                self.horizonFinish={owner=AT.char,character=characterKey(),level=w.result.level,
                    gained=w.result.level>chosen.level}
                local follow=picker.expeditionFollow
                if follow then follow:RetireQuick(chosen,true) end
                self.chosen,self.focus,self.reading=nil,nil,nil
            end
        end
        if not desired and self.chosen and self.chosen.scope~="chapter" then
            local held=self.chosen.scope=="quick_level" and read(C_QuestLog and C_QuestLog.IsOnQuest,self.chosen.questID)==true
            for _,a in ipairs(areas) do
                if a.id==self.chosen.id and (a.feeStarts or 0)>0 then
                    for _,item in ipairs(a.rows) do
                        if item.fee and item.id==self.chosen.questID then desired=a.id;break end
                    end
                    if desired then break end
                end
                if a.id==self.chosen.id and a.confirmed>0 and a.preferredCount>0 then
                    if self.chosen.scope~="quick_level" or held then desired=a.id;break end
                    for _,row in ipairs(a.rows) do
                        if row.id==self.chosen.questID and row.actionable and row.action=="pick_up" and not row.partyDeferred then
                            desired=a.id;break
                        end
                    end
                    break
                end
            end
            -- The accepted quest is no longer a forecast row. If the
            -- area has no other offers, its owned Follow drawer can still
            -- show objectives without forcing an empty Atlas itinerary.
            if not desired and not held then
                local follow=picker.expeditionFollow
                if follow and self.chosen.scope=="quick_level" then follow:RetireQuick(self.chosen,false) end
                self.chosen=nil
            end
        end
        if desired then
            local r=self.chapterRun
            local edge=r and r.index>0 and r.edges[r.index]
            local revalidated=branch and branch.id==desired and edge and edge.retainedTerminal
            for i,a in ipairs(zones) do if a.id==desired then return a,i,nil,revalidated end end
            for _,a in ipairs(areas) do if a.id==desired then return a,0,nil,revalidated end end
        end
        if self.preview or self.followHere then
            self.preview,self.followHere,self.focus,self.reading=nil,nil,nil,nil
        end
        -- Ranked scout leads are for deliberate comparison, never a
        -- destination recommendation. Verified offers are still forecasts
        -- when the character has no space to accept anything.
        local best=zones[1]
        local slots=questlogSlots(C_QuestLog,w.result)
        if id(w.result.level) and w.result.level<60 and slots==0 then return nil,nil,"full" end
        local follow=picker.expeditionFollow
        if not (self.preview or self.followHere or self.chosen or self.chapterRun or self.roadbook
            or self.focusStamp or self.reading or follow and follow:HasAcceptedIntent()
            or picker.planBoard and picker.planBoard:IsShown()) then
            local immediate=openOutdoorDetail(areas,w.result,slots)
            if immediate then
                self.autoOpenPickup=immediate
                for i,zone in ipairs(zones) do if zone.id==immediate.area.id then return immediate.area,i end end
                return immediate.area,0
            end
            if not self.localPickup then self.localPickup=self:NearbyPaidChapter(best,self.localArea,w.result) end
        end
        if frame.localOffersPending and best and not best.here and not self.localPickup
            and not (self.localArea and self.localArea.preferredCount>(self.localArea.preferredZero or 0)) then
            return nil,nil,"local_unreadable"
        end
        if w.result.localStarterUnreadable and (not best or best.confirmed<=(best.pickupZero or 0)) then
            return nil,nil,"local_unreadable"
        end
        if best and best.confirmed<=(best.pickupZero or 0) then return nil,nil,"scout" end
        if AT.LevelingPartyDeferredArea(best) then return nil,nil,"group_deferred" end
        if not best then
            for _,a in ipairs(areas) do
                if (a.reputationStarts or 0)>0 or (a.materialChecks or 0)>0 then return nil,nil,"scout" end
            end
        end
        return best,1
    end
    paint(desk,dark):SetAllPoints()
    local band=paint(desk,{.105,.088,.063,1})
    local rose=seal(desk,6)
    local bearing=seal(desk,7)
    local seam1,seam2=paint(desk,{.31,.25,.18,1}),paint(desk,{.31,.25,.18,1})
    local right=paint(desk,slate)
    local rim=paint(desk,gold)
    local rule=paint(desk,{.23,.27,.26,1})
    local trackGold=paint(desk,gold)
    local trackLive=paint(desk,mint)
    desk.rank=ink(desk,12,mint);desk.zone=ink(desk,23,white)
    desk.mix=ink(desk,13,white);desk.risk=ink(desk,12,gold)
    desk.offerMix=ink(desk,11,muted)
    desk.reward=ink(desk,15,gold);desk.estimate=ink(desk,12,muted);desk.gain=ink(desk,11,muted)
    desk.head=ink(desk,12,mint);desk.leg=ink(desk,17,white)
    desk.compass=ink(desk,12,muted)
    desk.flag=ink(desk,12,mint);desk.order=ink(desk,19,gold,true)
    desk.contact=ink(desk,14,white,true);desk.detail=ink(desk,12,mint)
    desk.goalLabel=ink(desk,12,gold);desk.goal=ink(desk,15,white,true)
    desk.note=ink(desk,13,gold,true)
    local inset=paint(desk,{.056,.051,.041,1})
    local divider=paint(desk,mint)
    desk.bundle=ink(desk,12,mint)
    desk.buddy=ink(desk,15,white)
    desk.buddyGoal=ink(desk,14,muted,true)
    desk.questHint=CreateFrame("Frame",nil,desk)
    desk.questHint:EnableMouse(true)
    desk.questHint:SetScript("OnEnter",function(self)
        if not GameTooltip or not desk.active then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(desk.item.name)
        local optional=self.optionalQuest==desk.item.id
        GameTooltip:AddLine(optional and self.optionalActor or desk.contact:GetText(),1,.85,.58,true)
        GameTooltip:AddLine(optional and self.optionalGoal or desk.goal:GetText(),1,1,1,true)
        if desk.buddy:IsShown() then
            GameTooltip:AddLine(desk.buddy:GetText(),.5,.88,.78,true)
            GameTooltip:AddLine(desk.buddyGoal:GetText(),1,1,1,true)
        end
        GameTooltip:Show()
    end)
    desk.questHint:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    desk.chartFrame=theme.journeyChart and theme.journeyChart(desk)
    desk.exteriorPrep=theme.button(desk,"",136,22,0,0,function(btn)
        frame:OpenNearbyExteriorPrep(btn,desk)
    end)
    desk.exteriorPrep:SetScript("OnMouseDown",function(btn,mouse)
        if mouse=="LeftButton" then btn.pressed=btn.proof or false end
    end)
    desk.exteriorPrep:SetScript("OnEnter",function(btn)
        local p=btn.proof
        if not (p and btn:IsVisible() and GameTooltip) then return end
        GameTooltip:SetOwner(btn,"ANCHOR_RIGHT")
        GameTooltip:SetText(p.quest.name)
        GameTooltip:AddLine(p.objective,1,.98,.84,true)
        GameTooltip:AddLine(("Outdoor objective in %s. Review before entering %s."):format(p.area,p.place.name),.55,.9,.8,true)
        GameTooltip:Show()
    end)
    desk.exteriorPrep:SetScript("OnLeave",function(btn)
        if GameTooltip and read(GameTooltip.IsOwned,GameTooltip,btn)==true then GameTooltip:Hide() end
    end)
    desk.exteriorPrep:HookScript("OnHide",function(btn)
        if btn.pressed then btn.pressed=false end
        if GameTooltip and read(GameTooltip.IsOwned,GameTooltip,btn)==true then GameTooltip:Hide() end
    end)
    desk.StyleAction(desk.exteriorPrep,false)
    face(desk.exteriorPrep.caption,12)
    desk.exteriorPrep:Hide()
    desk.map=click("Open map",function()
        if desk.OpenDisplayedMap then return desk:OpenDisplayedMap() end
        openMap(desk)
    end)
    -- Only the recommended, verified remote NPC gets this deliberate
    -- path check. Paint may show a place, but never starts a dry search.
    function desk:RemoteGiverCandidate(a,item)
        local s=w.result
        local stamp=s and s.levelingOfferIdentity
        local Q,M=C_QuestLog,C_Map
        if not (s and stamp and Q and M and a.prospects and a.kind=="zone" and id(a.map)
            and id(s.currentMap) and a.map~=s.currentMap and a.here~=true
            and s.currentPlaceID=="zone:"..s.currentMap and s.rawPlayerMap==s.currentMap
            and stamp.rawMapID==s.currentMap and stamp.owner==AT.char and stamp.guid==characterKey()
            and stamp.level==s.level and read(UnitLevel,"player")==s.level
            and stamp.faction==read(UnitFactionGroup,"player") and id(s.level) and s.level<60
            and read(M.GetBestMapForUnit,"player")==s.currentMap and read(IsInInstance)==false
            and read(UnitOnTaxi,"player")==false and read(InCombatLockdown)==false
            and not (self.preview or self.followHere or self.chosen or self.roadbook or self.reading or self.focus or self.focusStamp)
            and item and item.action=="pick_up" and item.actionable and id(item.id) and not item.partyDeferred
            and not (item.fee or item.objectStarter or item.crossChartWork or item.delivery or item.completionWindow
                or item.reputationGoal or item.groupAdvice or item.materialsReady)
            and id(questlogSlots(Q,s)) and s.completed and s.completed[item.id]==false) then return end
        local side=stamp.faction=="Alliance" and 1 or stamp.faction=="Horde" and 2
        local src=a.sources[item.id]
        local q=src and src.quest
        local p=q and q.levelingOfferPoints and q.levelingOfferPoints[src.offerPlaceID]
        local g=q and q.giver
        local origin,goal=read(M.GetMapInfo,s.currentMap),read(M.GetMapInfo,a.map)
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        local parent=type(origin)=="table" and read(function()return origin.parentMapID end)
        if not (side and type(goal)=="table" and (parent==1414 or parent==1415)
            and ordinary(origin.mapID) and origin.mapID==s.currentMap
            and ordinary(origin.mapType) and origin.mapType==zone
            and ordinary(goal.mapID) and goal.mapID==a.map and ordinary(goal.mapType) and goal.mapType==zone
            and ordinary(goal.parentMapID) and goal.parentMapID==parent
            and read(M.IsCityMap,s.currentMap)==false and read(M.IsCityMap,a.map)==false
            and q and q.confirmed and not (q.held or q.lowXP or q.journeyUnavailable or q.journeyCarriedStartItem)
            and q.status=="Pick up" and src.offerMap==a.map and src.offerPlaceID==a.id and a.id=="zone:"..a.map
            and q.journeyOffers and q.journeyOffers[a.id]=="map_offer"
            and type(p)=="table" and p.stockAnonymous and p.map==a.map
            and safeTitle(p.catalogActor) and id(p.catalogEntity) and g and g.map==a.map and g.x==p.x and g.y==p.y
            and not (g.pickup or g.displayOnly or g.startReference)
            and (g.name==nil or safeTitle(g.name)==p.catalogActor)
            and (g.npc==nil or g.npc==p.catalogEntity) and (g.entity==nil or g.entity==p.catalogEntity)
            -- A remote offer is normally unverified for Local Track.
            -- All competing native, add-on and already-owned routes stay unchanged.
            and read(AT.GetLevelGuideJourneyTrackState,q,"pick_up")=="unverified") then return end
        local actor,entity=read(AT.MatchLevelGuideMapOfferContact,item.id,a.map,p.x,p.y,side)
        if actor==p.catalogActor and entity==p.catalogEntity then
            return {snapshot=s,owner=stamp.owner,guid=stamp.guid,side=side,level=s.level,maps=M,
                origin=s.currentMap,world=parent==1415 and 0 or 1,quest=item.id,source=q,
                map=a.map,x=p.x,y=p.y,actor=actor,entity=entity}
        end
    end
    local function sameRemoteGiver(a,b)
        return a and b and a.snapshot==b.snapshot and a.owner==b.owner and a.guid==b.guid and a.side==b.side
            and a.level==b.level and a.maps==b.maps and a.origin==b.origin and a.world==b.world
            and a.quest==b.quest and a.source==b.source and a.map==b.map and a.x==b.x and a.y==b.y
            and a.actor==b.actor and a.entity==b.entity
    end
    function desk:StopRemoteGiverCheck()
        local pending=self.remoteGiverCheck
        self.remoteGiverCheck=nil
        if pending then
            local cancel=pending.cancel
            pending.cancel=nil
            if cancel then read(cancel) end
        end
    end
    local function freshRemoteStock(p)
        local Q=C_QuestLog
        if not (read(Q and Q.IsOnQuest,p.quest)==false and read(Q.IsQuestFlaggedCompleted,p.quest)==false
            and read(Q.IsQuestDisabledForSession,p.quest)==false and read(Q.IsQuestTrivial,p.quest)==false
            and read(Q.IsFailed,p.quest)==false and read(Q.IsRepeatableQuest,p.quest)==false
            and read(Q.IsQuestReplayable,p.quest)~=true) then return false end
        local rows=read(Q.GetQuestsOnMap,p.map)
        if type(rows)~="table" or #rows<1 or #rows>128 then return false end
        local match=false
        for _,r in ipairs(rows) do
            if not ordinary(r) or type(r)~="table" or not ordinary(r.questID) then return false end
            if r.questID==p.quest then
                if match or read(AT.LevelingCompareOwnedStart,r,p.map,p.map)~=true
                    or not ordinary(r.questGiverName) or r.questGiverName~=nil
                    or not ordinary(r.x) or not ordinary(r.y) or r.x~=p.x or r.y~=p.y then return false end
                match=true
            end
        end
        return match
    end
    local function remotePhysical(M,chart,x,y)
        local position=read(CreateVector2D,x,y)
        local world,worldPos=read(M.GetWorldPosFromMapPos,chart,position)
        local wx,wy
        if worldPos then wx,wy=read(function()return worldPos:GetXY() end) end
        if (world==0 or world==1) and type(wx)=="number" and math.abs(wx)<100000
            and type(wy)=="number" and math.abs(wy)<100000 and (wx~=0 or wy~=0) then return world,wx,wy,worldPos end
    end
    local function remotePose(p)
        local M=p.maps
        if M~=C_Map or read(IsIndoors)~=false or read(IsFlying)~=false or read(IsSwimming)~=false
            or read(IsFalling)~=false or read(UnitInVehicle,"player")~=false
            or read(UnitIsDeadOrGhost,"player")~=false then return end
        local from=read(M.GetPlayerMapPosition,p.origin,"player")
        local x,y
        if from then x,y=read(function()return from:GetXY() end) end
        if not (type(x)=="number" and x>0 and x<1 and type(y)=="number" and y>0 and y<1) then return end
        local world,wx,wy=remotePhysical(M,p.origin,x,y)
        local liveX,liveY,z,liveWorld=read(UnitPosition,"player")
        local targetWorld,tx,ty,worldPos=remotePhysical(M,p.map,p.x,p.y)
        if world~=p.world or targetWorld~=world or world~=liveWorld or type(z)~="number" or not (math.abs(z)<100000)
            or type(liveX)~="number" or type(liveY)~="number" or not ((liveX-wx)^2+(liveY-wy)^2<=1) then return end
        local check,point=read(M.GetMapPosFromWorldPos,world,worldPos,p.map)
        local gx,gy
        if point then gx,gy=read(function()return point:GetXY() end) end
        if check~=p.map or type(gx)~="number" or type(gy)~="number"
            or not (math.abs(gx-p.x)<=.000001 and math.abs(gy-p.y)<=.000001) then return end
        return {map=p.origin,x=x,y=y},wx,wy,z,tx,ty
    end
    function desk:CheckRemoteGiverPath(shown)
        if self.remoteGiverCheck then return end
        local p=self:RemoteGiverCandidate(self.area,self.item)
        if not sameRemoteGiver(shown,p) or not self:IsVisible() or self.census~=w.result then return end
        local from,wx,wy,z,tx,ty=remotePose(p)
        local started=read(GetTime)
        local goal={map=p.map,x=p.x,y=p.y}
        local api=from and read(AT.GetBundledWalkingAPI,from,nil,goal,false)
        local function note(text)
            self.remoteGiverNotice={quest=p.quest,snapshot=p.snapshot,text=text}
            frame:Update()
        end
        local nav=type(api)=="table" and safeTitle(read(api.NavVersion))
        if not (nav and api.version==2 and api.exactSingleGoal==true and api.progressCallbacks==true
            and type(api.WalkBestPath)=="function" and type(started)=="number" and started>=0 and started<math.huge
            and freshRemoteStock(p)) then
            note("No verified walking route. Open map for the pickup area.");return
        end
        p.work=0;self.remoteGiverCheck=p
        local function current()
            local now=read(GetTime)
            return self.remoteGiverCheck==p and frame.areaMode=="leveling" and self:IsVisible() and w.result==p.snapshot and self.census==p.snapshot
                and self.item and self.item.id==p.quest and C_Map==p.maps
                and type(now)=="number" and now>=started and now-started<=12 and p.work<=320
        end
        local function terminal(path)
            if self.remoteGiverCheck~=p then return end
            local sequence=ordinary(path) and type(path)=="table" and path.waypoints
            local function close(point,ax,ay)
                if type(point)~="table" or not ordinary(point.map) or not id(point.map)
                    or not ordinary(point.x) or not ordinary(point.y) then return false end
                local world,x,y=remotePhysical(p.maps,point.map,point.x,point.y)
                return world==p.world and (x-ax)^2+(y-ay)^2<=6^2
            end
            local valid=current() and ordinary(sequence) and type(sequence)=="table" and #sequence>=2 and #sequence<=512
                and path.roadAware==false and path.targetIndex==1 and path.navVersion==nav and read(api.NavVersion)==nav
                and type(path.yards)=="number" and path.yards>=1 and path.yards<=5500
                and not (path.nearbyApproach or path.gromgolApproach or path.freewindApproach or path.caveStaging
                    or path.measuredFloorOrigin or path.verifiedDryFeeder or path.signedAlternative)
                and close(sequence[1],wx,wy) and close(sequence[#sequence],tx,ty)
                and sameRemoteGiver(p,self:RemoteGiverCandidate(self.area,self.item))
            local fresh,fx,fy,fz
            if valid then fresh,fx,fy,fz=remotePose(p) end
            local witnessed=fresh and (fx-wx)^2+(fy-wy)^2<=4 and math.abs(fz-z)<=1 and freshRemoteStock(p)
            self:StopRemoteGiverCheck()
            if witnessed then
                -- Route only this NPC; never promote a cached quest's
                -- future objective or replace the native waypoint.
                local q={}
                for k,v in pairs(p.source) do q[k]=v end
                q.giver={map=p.map,x=p.x,y=p.y,name=p.actor,npc=p.entity,entity=p.entity}
                if read(AT.TrackLevelGuideGiver,q,true,false)==true then
                    note("Walking to "..p.actor..".");return
                end
            end
            note("No verified walking route. Your navigation was kept.")
        end
        local ok,cancel=pcall(api.WalkBestPath,"NQTGuideRemotePickup",from,{goal},terminal,function()
            p.work=p.work+1
            if self.remoteGiverCheck==p and not current() then
                self:StopRemoteGiverCheck()
                note("Route check ended. Your navigation was kept.")
            end
        end)
        if self.remoteGiverCheck~=p then if ok and type(cancel)=="function" then read(cancel) end;return end
        if not ok or type(cancel)~="function" then terminal(nil);return end
        p.cancel=cancel
        note("Checking walking route to "..p.actor..".")
    end
    desk.browse=click("Track",function()
        local button=desk.browse
        local remote=button.remotePress
        button.remotePress=nil
        if remote==nil then remote=desk.remoteGiverOrder end
        if remote then desk:CheckRemoteGiverPath(remote)
        elseif not desk.remoteGiverOrder and not desk.remoteGiverCheck then track(desk) end
    end)
    desk.browse:SetScript("OnMouseDown",function(button,mouse)
        if mouse=="LeftButton" then button.remotePress=desk.remoteGiverOrder or false end
    end)
    desk.browse:HookScript("OnHide",function(button) button.remotePress=nil end)
    desk.first=click("Resume auto",function()
        if w:RefreshJourneyEvidence() then
            if picker.expeditionFollow then picker.expeditionFollow:Clear() end
            desk:Reset();clearNotice();frame:Update()
        end
    end)
    local function ordinaryHereStamp()
        local place,snap=desk.localArea,w.result
        local who=characterKey()
        local raw=read(C_Map and C_Map.GetBestMapForUnit,"player")
        local faction=read(UnitFactionGroup,"player")
        if not (place and snap and who and id(raw) and faction and id(snap.currentMap)) then return end
        return {ordinary=true,place=place.id,map=snap.currentMap,raw=raw,level=snap.level,
            owner=AT.char,character=who,faction=faction}
    end
    local function sameOrdinaryHere(a,b)
        return a and b and b.ordinary and a.place==b.place and a.map==b.map and a.raw==b.raw
            and a.level==b.level and a.owner==b.owner and a.character==b.character and a.faction==b.faction
    end
    local function changedPickupPreview(ordinary)
        if desk:IsShown() then
            desk.localPickupNotice={map=w.result and w.result.currentMap,
                text=ordinary and "Your local options changed. Review the current choice." or "Local pickup changed. Review the current offer."}
            frame:Update()
        end
    end
    desk.here=click("Here",function()
        local press=desk.herePress
        desk.herePress=nil
        local localPickup=desk.localPickup
        local ordinaryPress=type(press)=="table" and press.ordinary
        if ordinaryPress and localPickup then changedPickupPreview(true);return end
        if not ordinaryPress and (press~=nil or localPickup) then
            if desk.reading or (press~=nil and not sameLocalPickup(press,localPickup)) or not localPickup then
                changedPickupPreview();return
            end
            if read(w.RefreshJourneyEvidence,w)~=true then changedPickupPreview();return end
            frame:Update()
            local latest=desk.localPickup
            if not sameLocalPickup(localPickup,latest) or not desk:IsShown() or desk.reading
                or desk.census~=w.result then changedPickupPreview();return end
            if desk.area and desk.area.id==latest.areaID and desk.item and desk.item.id==latest.quest then return end
            -- This is an Atlas inspection only. Preserve a selected course
            -- and any already accepted Follow, unlike deliberately changing
            -- to the ordinary moving Here view.
            desk.preview,desk.followHere,desk.roadbook,desk.pickupHandoff=latest.areaID,nil,nil,nil
            desk.focus,desk.focusStamp,desk.reading,desk.localPickupNotice=nil,nil,nil,nil
            if desk.CloseLegPreview then desk:CloseLegPreview() end
            frame:Update()
            local entry=desk.area and desk.area.id==latest.areaID and desk.plan and desk.plan.byID[latest.quest]
            if entry and sameContact(entry.previewContact,latest.contact) then
                selectEntry(entry,true)
            end
            return
        end
        local before=ordinaryPress and press or ordinaryHereStamp()
        if not (before and sameOrdinaryHere(before,ordinaryHereStamp()) and read(w.RefreshJourneyEvidence,w)==true)
            then changedPickupPreview(true);return end
        frame:Update()
        if not (desk:IsShown() and not desk.reading and not desk.localPickup
            and sameOrdinaryHere(before,ordinaryHereStamp())) then changedPickupPreview(true);return end
        if picker.expeditionFollow then picker.expeditionFollow:Clear() end
        desk:Reset();clearNotice()
        if w.result.currentPlaceID==before.place then desk.followHere=true end
        frame:Update()
    end)
    desk.here.caption:SetWordWrap(false)
    desk.here:SetScript("OnMouseDown",function(_,mouse)
        -- Both appearances share a physical hitbox. Never execute the other
        -- action when an offer/zone update repaints between press and release.
        if mouse=="LeftButton" then desk.herePress=desk.localPickup or ordinaryHereStamp() or false end
    end)
    desk.here:SetScript("OnEnter",function(b)
        local q=desk.localPickup
        if not (q and GameTooltip and desk.census==w.result and not desk.reading) then return end
        GameTooltip:SetOwner(b,"ANCHOR_BOTTOM")
        GameTooltip:SetText(q.title)
        GameTooltip:AddLine(q.reason=="paid_chapter" and ("Prerequisites completed. %s has this pickup nearby."):format(q.contact.actor)
            or ("Pick up from %s. Do the objectives in %s."):format(q.contact.actor,q.zone),1,.92,.79,true)
        GameTooltip:AddLine("Preview only. Your current pins and tracking stay put.",.73,.88,.84,true)
        GameTooltip:Show()
    end)
    local function hideLocalPickupHint(b)
        if GameTooltip and read(GameTooltip.IsOwned,GameTooltip,b)==true then GameTooltip:Hide() end
    end
    desk.here:SetScript("OnLeave",hideLocalPickupHint)
    desk.here:SetScript("OnHide",hideLocalPickupHint)
    desk.prev=click("<",function()selectEntry(desk.plan.entries[desk.active.ordinal-1],true)end)
    desk.next=click(">",function()selectEntry(desk.plan.entries[desk.active.ordinal+1],true)end)
    desk.step=ink(desk,12,white);desk.step:SetJustifyH("CENTER")
    desk.compare=click("Compare plans",function()
        if not picker.planBoard then return end
        if w.HasFreshLevelingPhaseInput and w:HasFreshLevelingPhaseInput()
            or w.HasFreshLevelingPaidPrerequisiteInput and w:HasFreshLevelingPaidPrerequisiteInput()
            or w.HasFreshLevelingPickupPhaseInput and w:HasFreshLevelingPickupPhaseInput()
            or w.HasFreshLevelingRewardInput and w:HasFreshLevelingRewardInput()
            or w.HasFreshLevelingHeldInput and w:HasFreshLevelingHeldInput()
            or w.HasFreshLevelingProspectInput and w:HasFreshLevelingProspectInput(true) then
            if not w:RefreshJourneyEvidence() then return end
            frame:Update()
        elseif frame:RefreshNearbyPartyForVisit() then
            -- Fresh quest advice or nearby Auto help can change the
            -- recommendation without a new quest or offer census.
            w.OnJourneyViewChanged()
        elseif frame.RefreshCarriedForecastForVisit and frame:RefreshCarriedForecastForVisit() then
            frame:Update()
        end
        local s=w.result
        local who=characterKey()
        local stamp=s and s.levelingOfferIdentity
        local follow=picker.expeditionFollow
        local origin
        if stamp and who and stamp.owner==AT.char and stamp.guid==who
            and desk.mapOwner==AT.char and desk.mapCharacter==who and desk.census==s
            and stamp.level==s.level and stamp.level==read(UnitLevel,"player")
            and stamp.faction==read(UnitFactionGroup,"player")
            and id(s.currentMap) and s.rawPlayerMap==s.currentMap and stamp.rawMapID==s.currentMap
            and s.currentPlaceID=="zone:"..s.currentMap and desk.area and desk.area.map==s.currentMap
            and read(C_Map and C_Map.GetBestMapForUnit,"player")==s.currentMap
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
            and not (desk.preview or desk.followHere or desk.focus or desk.focusStamp or desk.reading
                or desk.roadbook or desk.chosen or desk.chapterRun or desk.pickupHandoff
                or follow and follow:HasAcceptedIntent()) then
            origin=currentRankingPosition(s.currentMap)
        end
        -- The deliberate Compare click can occur inside the normal walk
        -- hysteresis. Give Atlas, policy and Board the same one-time
        -- current position; don't turn their unrelated UI into a poll.
        frame.levelingCompareOpen=origin and {snapshot=s,position=origin} or nil
        picker.planBoard:Open()
        frame.levelingCompareOpen=nil
    end)
    desk.StyleAction(desk.compare,false)
    desk.compare:Hide()
    local function panel(color,action)
        local b=click("",action)
        b.bg:SetColorTexture(.081,.070,.052,1)
        b.wash:SetColorTexture(.98,.84,.58,.13)
        b.lower=paint(b,{.31,.25,.18,1})
        b.chevron=ink(b,18,color)
        b.accent=paint(b,color);b.tag=ink(b,12,color);b.title=ink(b,15,white);b.body=ink(b,12,muted)
        return b
    end
    desk.reason=panel(mint,function()selectEntry(desk.plan.entries[1])end)
    desk.reason:SetScript("OnEnter",showDecisionReceipt)
    local function hideReceipt(button)
        if GameTooltip and read(GameTooltip.IsOwned,GameTooltip,button)==true then GameTooltip:Hide() end
    end
    desk.reason:SetScript("OnLeave",hideReceipt)
    desk.reason:SetScript("OnHide",hideReceipt)
    desk.partner=panel(gold,function()selectEntry(desk.companion,true)end)
    desk.option=panel(mint,function()selectArea(desk.alternate)end)
    local function card(b,x,y,width,title,main,body,active)
        box(b,desk,x,y,width,70);box(b.accent,b,14,3,30,2)
        box(b.lower,b,0,69,width,1)
        label(b.tag,b,14,9,width-42,15,(title:gsub("%s*>$","")))
        label(b.chevron,b,width-25,5,18,20,">")
        label(b.title,b,14,26,width-26,18,main)
        label(b.body,b,14,47,width-26,17,body)
        -- The Auto receipt is hover-only; only a focused stop can be clicked back.
        local hover=not active and b==desk.reason and b.receipt and b:IsVisible()
            and not (desk.preview or desk.followHere or desk.chosen or desk.roadbook or desk.chapterRun or desk.reading)
        if not (hover and type(b.SetMouseClickEnabled)=="function" and type(b.SetMouseMotionEnabled)=="function"
            and pcall(b.SetMouseClickEnabled,b,false) and pcall(b.SetMouseMotionEnabled,b,true)
            and read(b.IsMouseClickEnabled,b)==false and read(b.IsMouseMotionEnabled,b)==true) then
            b:EnableMouse(active)
        end
        b.chevron:SetShown(active);b.wash:SetShown(active)
    end
    local details=CreateFrame("Frame",nil,desk)
    details:SetFrameLevel(desk:GetFrameLevel()+8)
    details:EnableMouse(true)
    paint(details,slate):SetAllPoints()
    details.head=ink(details,12,mint)
    details.title=ink(details,19,gold,true)
    details.scroll=CreateFrame("ScrollFrame",nil,details)
    details.scroll:EnableMouse(true)
    local content=CreateFrame("Frame",nil,details.scroll)
    content:SetPoint("TOPLEFT",details.scroll,"TOPLEFT")
    details.scroll:SetScrollChild(content)
    details.body=ink(content,15,white,true)
    details.body:SetPoint("TOPLEFT",content,"TOPLEFT")
    details.acquireHead=ink(content,12,mint)
    details.acquireText=ink(content,14,white,true)
    details.gatesHead=ink(content,12,mint)
    details.gatesText=ink(content,14,white,true)
    details.finishHead=ink(content,12,mint)
    details.finishText=ink(content,14,white,true)
    details.xpHead=ink(content,12,mint)
    details.xpText=ink(content,14,white,true)
    details.jumps={}
    details.sections={}
    details.track=paint(details,{.28,.22,.15,1})
    details.thumb=paint(details,{.92,.70,.35,1})
    function details:Meter(offset)
        local limit=self.scrollMax or 0
        if limit<=3 or not self.barH then return end
        local fraction=math.max(0,math.min(1,offset/limit))
        local thumb=math.min(self.barH,math.max(16,self.barH*self.barH/(self.barH+limit)))
        box(self.thumb,self,self.barX+1,self.barY+(self.barH-thumb)*fraction,4,thumb)
        local current=1
        -- A short final chapter may not be long enough to reach the top.
        if fraction>=.999 then current=#self.sections
        else
            for i,entry in ipairs(self.sections) do if (entry.offset or 0)<=offset+1 then current=i end end
        end
        for i,b in ipairs(self.jumps) do
            if b:IsShown() then
                b.bg:SetColorTexture(i==current and .24 or .093,i==current and .17 or .081,i==current and .086 or .060,1)
            end
        end
        self.foot:SetText(("Reading  %d%%   /   Use a section or scroll"):format(math.floor(fraction*100+.5)))
    end
    function details:SetOffset(value)
        local offset=math.min(self.scrollMax or 0,math.max(0,value))
        self.scroll:SetVerticalScroll(offset)
        self:Meter(offset)
    end
    details.scroll:SetScript("OnVerticalScroll",function(_,value)
        if ordinary(value) and type(value)=="number" then details:Meter(value) end
    end)
    local function stepClick(caption,fn)
        local b=theme.button(details,caption,72,21,0,0,function(btn)
            if not (btn:IsShown() and details:IsShown() and w:IsShown() and frame:IsShown() and picker:IsShown()
                and desk:IsShown() and desk.census==w.result and desk.mapOwner==AT.char and desk.mapCharacter==characterKey()) then return end
            fn(btn)
        end)
        face(b.caption,12)
        return b
    end
    for i=1,5 do
        local j=i
        details.jumps[i]=stepClick("",function()
            local r=details.sections[j]
            if r then details:SetOffset(r.offset) end
        end)
    end
    details.up=stepClick("^",function()details:SetOffset(details.scroll:GetVerticalScroll()-40)end)
    details.down=stepClick("v",function()details:SetOffset(details.scroll:GetVerticalScroll()+40)end)
    details.up.caption:SetTextColor(unpack(gold));details.down.caption:SetTextColor(unpack(gold))
    if theme.wheel then theme.wheel(details.scroll,function(self,delta)
        details:SetOffset(self:GetVerticalScroll()-delta*40)
    end) end
    details.foot=ink(details,12,muted,true)
    desk.details=details
    local function stepStamp(entry,a)
        local who=characterKey()
        local snap=w.result
        local item=entry and entry.item
        if not (item and a and snap and who and AT.db and AT.db.enabled
            and read(AT.GetLiveLevelGuideLevel)==snap.level
            and not (w.HasJourneyLocationChanged and w:HasJourneyLocationChanged())) then return end
        local Q=C_QuestLog
        if read(Q and Q.IsOnQuest,item.id)==true or read(Q and Q.IsQuestDisabledForSession,item.id)==true
            or snap.completed and snap.completed[item.id]==true then return end
        return {owner=AT.char,who=who,faction=read(UnitFactionGroup,"player"),area=a.id,
            level=snap.level,here=snap.currentMap,raw=read(C_Map and C_Map.GetBestMapForUnit,"player"),
            inside=read(IsInInstance),id=item.id,name=item.name,action=item.action,
            offered=item.actionable,giver=item.giver,party=item.partyDeferred,dialog=entry.directActor,
            map=entry.map,x=entry.x,y=entry.y}
    end
    local function sameStep(a,b)
        if not (a and b) then return false end
        for k,v in pairs(a) do if b[k]~=v then return false end end
        for k,v in pairs(b) do if a[k]~=v then return false end end
        return true
    end
    local function outdoorName(m)
        local chart=id(m) and read(C_Map and C_Map.GetMapInfo,m)
        if type(chart)=="table" and ordinary(chart.mapType) and chart.mapType==3 then return safeTitle(chart.name) end
    end
    local function sameLeg(a,b)
        return a and b and a.key==b.key and a.map==b.map and a.zone==b.zone and a.direction==b.direction
            and sameStep(a.step,b.step)
    end
    local function legsFor(e,a,finisher,finishMap,handoff,handoffMap)
        local item=e.item
        local work=safeTitle(item.crossChartWork)
        local delivery=item.delivery -- exact courier or report; no route proof
        local destination=handoff and handoffMap or finisher and finishMap or delivery and delivery.map
        -- Common local work needs no extra scene/API reads or controls.
        if not (desk.chartFrame and item.actionable and item.action=="pick_up"
            and (work or id(destination) and destination~=e.map)
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")~=true) then return end
        local workMap=work and a.map~=e.map and outdoorName(a.map)==work and a.map
        local destinationName=outdoorName(destination)
        local contact=safeTitle(handoff) or safeTitle(finisher) or delivery and safeTitle(delivery.actor)
        if not workMap and not (destinationName and contact and destination~=e.map) then return end
        local pickupName=outdoorName(e.map)
        local step=stepStamp(e,a)
        if not (step and id(step.here) and id(step.raw) and pickupName) then return end
        local out={pickup={key="pickup",map=e.map,zone=pickupName,step=step}}
        if workMap then
            out.work={key="work",map=workMap,zone=work,step=step,
                direction="After accepting, do the objectives in "..work..". This is an area preview, not a route."}
        end
        if destinationName and contact then
            out.handin={key="handin",map=destination,zone=destinationName,step=step,
                direction="After the objectives: "..contact..". Recorded hand-in; not ready yet."}
        end
        return out
    end
    local function mayPreviewLeg()
        return AT.db and AT.db.enabled and desk:IsShown() and w:IsShown() and frame:IsShown() and picker:IsShown()
            and frame.areaMode=="leveling" and desk.census==w.result and desk.mapOwner==AT.char
            and desk.mapCharacter==characterKey() and not desk.reading and not details:IsShown()
            and not (picker.expeditionFollow and picker.expeditionFollow.sheet:IsShown())
            and not (picker.planBoard and picker.planBoard:IsShown())
    end
    local function previewChanged()
        if mayPreviewLeg() then
            desk.legNotice="Leg changed. Review the current step."
            frame:Update()
        end
    end
    desk.legTabs={}
    desk.legPlace=ink(desk,12,muted)
    desk.legPlace:SetJustifyH("RIGHT")
    local legOrder={{"pickup","Pickup"},{"work","Work area"},{"handin","Hand-in"}}
    for _,spec in ipairs(legOrder) do
        local key=spec[1]
        local button=theme.button(desk,spec[2],102,21,0,0,function(b,mouse)
            if mouse and mouse~="LeftButton" then return end
            local prior=b.press
            b.press=nil
            if not (mayPreviewLeg() and b:IsShown() and b.receipt) then return end
            if prior==nil then prior=b.receipt end
            if not sameLeg(prior,b.receipt) then previewChanged();return end
            local checked=read(w.RefreshJourneyEvidence,w)
            frame:Update()
            local latest=mayPreviewLeg() and desk.legOptions and desk.legOptions[key]
            if checked~=true or not sameLeg(prior,latest) then previewChanged();return end
            if desk.CloseOverlaps then desk.CloseOverlaps() end
            desk.legChoice=key~="pickup" and latest or nil
            desk.legNotice=nil
            frame:Update()
        end)
        desk.StyleAction(button,false)
        face(button.caption,12)
        button:SetScript("OnMouseDown",function(b,mouse)
            if mouse=="LeftButton" then b.press=mayPreviewLeg() and b.receipt or false end
        end)
        button:Hide()
        desk.legTabs[key]=button
    end
    function desk:CloseLegPreview()
        self.legChoice,self.legShown,self.legOptions,self.legNotice=nil,nil,nil,nil
        for _,b in pairs(self.legTabs) do
            if b.press then b.press=false end
            b.receipt=nil;b:Hide()
        end
        if self.map.legPress then self.map.legPress=false end
        self.legPlace:Hide()
    end
    desk.map:SetScript("OnMouseDown",function(b,mouse)
        if mouse=="LeftButton" then b.legPress=mayPreviewLeg() and desk.legShown or nil end
    end)
    function desk:OpenDisplayedMap()
        local prior=self.map.legPress
        self.map.legPress=nil
        local shown=self.legShown
        if prior~=nil and not sameLeg(prior,shown) then previewChanged();return end
        if not shown or shown.key=="pickup" then openMap(self);return end
        if not mayPreviewLeg() then return end
        local checked=read(w.RefreshJourneyEvidence,w)
        frame:Update()
        if checked~=true or not mayPreviewLeg() or not sameLeg(shown,self.legShown) then previewChanged();return end
        if read(AT.ViewLevelingProspectZone,shown.map)~=true then
            self.legNotice="Area map unavailable. Read Steps for the next leg."
            frame:Update()
        end
    end
    desk.legPlace:Hide()
    desk.read=click("Steps",function()
        desk.reading=stepStamp(desk.active,desk.area)
        frame:Update()
    end)
    details.close=theme.button(details,"Done",60,24,0,0,function()
        desk.reading=nil;frame:Update()
    end)
    details:Hide()
    desk.StyleAction(desk.map,false);desk.StyleAction(desk.first,false)
    desk.StyleAction(desk.read,true);desk.StyleAction(details.close,true)
    desk.StyleAction(desk.browse,false);atlas(desk.browse.bg,9)
    for _,b in ipairs({desk.prev,desk.next}) do
        atlas(b.bg,1);atlas(b.wash,4);b.caption:SetTextColor(unpack(mint));face(b.caption,13)
    end
    local chart=desk.chartFrame
    if chart then
        chart.badges={}
        for _,b in ipairs({chart.zoomOut,chart.zoomIn}) do
            atlas(b.bg,1);atlas(b.wash,4);b.caption:SetTextColor(unpack(white));face(b.caption,14)
        end
        chart.you=seal(chart,5)
        chart.you:SetDrawLayer("OVERLAY",3)
        chart.you:Hide()
        chart.key={}
        for i,v in ipairs({{1,"Confirmed",mint},{3,"Scout",gold},{5,"You",{.57,.84,1,1}}}) do
            chart.key[i]={icon=seal(desk,v[1]),label=ink(desk,12,v[3]),text=v[2]}
        end
        chart.status=ink(desk,12,muted)
        chart.status:SetJustifyH("RIGHT")
        local function leave(b)
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
        end
        local function over(b)
            local e=b.entry
            if not e or not GameTooltip or desk.census~=w.result or not b:IsShown() or details:IsShown()
                or desk.mapOwner~=AT.char or desk.mapCharacter~=characterKey() then return end
            if chart.overlapSheet and chart.overlapSheet:IsShown() then return end
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
            GameTooltip:SetText(("Stop %02d   /   %s"):format(e.camp.number,e.hub or e.place))
            GameTooltip:AddLine(e.item.name,1,.94,.79,true)
            if e.item.giver then GameTooltip:AddLine(e.item.giver,1,1,1,true) end
            local c=e.item.actionable and mint or gold
            GameTooltip:AddLine((e.item.actionable and "Confirmed offer" or "Scout only").."   /   "..e.coords,c[1],c[2],c[3],true)
            if #e.camp.group>1 then GameTooltip:AddLine(#e.camp.group.." starts at this stop",.79,.84,.85,true) end
            GameTooltip:AddLine(e==desk.active and "Selected" or "Click to preview",.79,.84,.85,true)
            GameTooltip:Show()
        end
        local function newBadge(self)
            local b=theme.button(self,"",24,24,0,0,function(btn)
                if w:IsShown() and frame:IsShown() and picker:IsShown() and desk:IsShown()
                    and frame.areaMode=="leveling" and desk.census==w.result and btn:IsShown() and not details:IsShown()
                    and not (chart.overlapSheet and chart.overlapSheet:IsShown())
                    and not (picker.expeditionFollow and picker.expeditionFollow.sheet:IsShown())
                    and desk.mapOwner==AT.char and desk.mapCharacter==characterKey() then selectEntry(btn.entry,true) end
            end)
            atlas(b.wash,4)
            b:SetScript("OnEnter",over);b:SetScript("OnLeave",leave);b:SetScript("OnHide",function()leave(b)end)
            if theme.wheel then theme.wheel(b,function(_,d) self:GetScript("OnMouseWheel")(self,d) end) end
            return b
        end
        local function mapAccess()
            return w:IsShown() and frame:IsShown() and picker:IsShown() and desk:IsShown()
                and frame.areaMode=="leveling" and desk.census==w.result and chart:IsShown()
                and desk.mapOwner==AT.char and desk.mapCharacter==characterKey()
                and not desk.reading and not details:IsShown()
                and not (picker.expeditionFollow and picker.expeditionFollow.sheet:IsShown())
                and not (picker.planBoard and picker.planBoard:IsShown())
        end
        local pile=CreateFrame("Frame",nil,chart)
        pile:SetFrameLevel(chart:GetFrameLevel()+7)
        pile:EnableMouse(true)
        chart.overlapSheet=pile
        paint(pile,{.058,.073,.070,1}):SetAllPoints()
        pile.rule=paint(pile,mint)
        pile.title=ink(pile,17,white)
        pile.caption=ink(pile,12,muted)
        pile.count=ink(pile,12,mint)
        pile.count:SetJustifyH("CENTER")
        pile.rows={}
        local layoutPile
        local function pileScope()
            local snap=w.result
            -- An open chooser belongs to this exact character/chart, and
            -- cannot follow the player into the next scene.
            return {owner=AT.char,who=characterKey(),faction=read(UnitFactionGroup,"player"),
                area=desk.area.id,map=desk.active.map,here=snap.currentMap,
                raw=read(C_Map and C_Map.GetBestMapForUnit,"player"),level=snap.level}
        end
        local function closePile()
            pile:Hide();pile.scope,pile.page,pile.changed=nil,nil,nil
            for _,row in ipairs(pile.rows) do row.receipt,row.press=nil,nil;row:Hide() end
        end
        local function openPile(changed)
            pile.scope,pile.page,pile.changed=pileScope(),1,changed
            layoutPile()
        end
        pile.close=theme.button(pile,"Done",58,22,0,0,function()closePile() end)
        pile.previous=theme.button(pile,"<",28,20,0,0,function(b)
            if mapAccess() and pile:IsShown() and b:IsShown() then
                pile.page=pile.page-1;layoutPile()
            end
        end)
        pile.next=theme.button(pile,">",28,20,0,0,function(b)
            if mapAccess() and pile:IsShown() and b:IsShown() then
                pile.page=pile.page+1;layoutPile()
            end
        end)
        for _,b in ipairs({pile.close,pile.previous,pile.next}) do desk.StyleAction(b,false) end
        chart.moreStops=theme.button(desk,"",78,20,0,0,function(btn)
            if not (btn:IsShown() and mapAccess() and #chart.overlaps>0) then return end
            if pile:IsShown() then closePile();return end
            openPile()
        end)
        desk.StyleAction(chart.moreStops,false)
        face(chart.moreStops.caption,12)
        chart.moreStops:Hide()
        chart.overlaps={}
        local function previewOverlap(btn)
            local stamp,context=btn.press or btn.receipt,pile.scope
            btn.press=nil
            if not (stamp and mapAccess() and pile:IsShown() and btn:IsShown() and sameStep(context,pileScope())) then return end
            local fresh=read(w.RefreshJourneyEvidence,w)
            closePile()
            frame:Update()
            if not (fresh==true and mapAccess() and desk.area and desk.plan and sameStep(context,pileScope())
                and desk.active.map==stamp.map) then return end
            local e=desk.plan.byID[stamp.id]
            if sameStep(stamp,stepStamp(e,desk.area)) then
                selectEntry(e,true)
            elseif #chart.overlaps>0 then
                openPile(true)
            end
        end
        for i=1,4 do
            local row=theme.button(pile,"",200,35,0,0,previewOverlap)
            row.background=paint(row,{.102,.124,.111,1}):SetAllPoints()
            row.name=ink(row,14,white)
            row.source=ink(row,11,muted)
            row.tier=ink(row,11,mint)
            row.tier:SetJustifyH("RIGHT")
            row:SetScript("OnEnter",function(b)
                local r=b.receipt
                if not (r and GameTooltip and mapAccess() and pile:IsShown()) then return end
                GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
                GameTooltip:SetText(r.name)
                GameTooltip:AddLine(b.source:GetText(),1,.92,.79,true)
                GameTooltip:AddLine(b.tier:GetText(),.72,.90,.83,true)
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave",leave);row:SetScript("OnHide",leave)
            row:SetScript("OnMouseDown",function(b,button)
                -- A native update while the mouse is held must not transfer
                -- consent to another quest painted into the same row.
                b.press=button=="LeftButton" and b.receipt or nil
            end)
            row:Hide()
            pile.rows[i]=row
        end
        layoutPile=function()
            local rows=chart.overlaps
            local pw,available=chart:GetWidth()-22,chart:GetHeight()-20
            if not (pile.scope and mapAccess() and sameStep(pile.scope,pileScope())
                and #rows>0 and pw>=212 and available>=114) then closePile();return end
            local shown=math.min(#pile.rows,math.floor((available-77)/37))
            local pages=math.ceil(#rows/shown)
            local page=math.max(1,math.min(pages,pile.page or 1));pile.page=page
            local count=math.min(shown,#rows-(page-1)*shown)
            local ph=52+count*37+(pages>1 and 25 or 9)
            box(pile,chart,11,10,pw,ph)
            box(pile.rule,pile,0,0,pw,2)
            box(pile.close,pile,pw-68,8,58,22)
            face(pile.title,pw<275 and 15 or 17)
            label(pile.title,pile,12,8,pw-86,21,"More map stops")
            local caption=pw<304 and (pile.changed and "Stops changed. Review again." or "Preview only. Pin unchanged.")
                or (pile.changed and "Stops changed. Choose from the updated map." or "Select a stop to preview. Your pin stays put.")
            label(pile.caption,pile,12,33,pw-24,15,caption)
             for i,button in ipairs(pile.rows) do
                local r=i<=shown and rows[(page-1)*shown+i]
                if r then
                    local e=r.entry
                    if not sameStep(button.receipt,r.stamp) then leave(button) end
                    button.receipt=r.stamp
                    box(button,pile,11,52+(i-1)*37,pw-22,34)
                    label(button.name,button,7,2,pw-43,16,("%02d  %s"):format(e.camp.number,e.item.name))
                    label(button.source,button,7,18,pw-129,14,(e.item.giver or e.place).."  ("..e.coords..")")
                    label(button.tier,button,pw-114,18,85,14,e.item.actionable and
                        (e.item.partyDeferred and "Group option" or "Confirmed") or "Scout lead")
                    button.tier:SetTextColor(unpack(e.item.actionable and mint or gold))
                    button:Show()
                else button.receipt=nil;button:Hide() end
            end
            box(pile.previous,pile,12,ph-26,28,20);box(pile.next,pile,pw-40,ph-26,28,20)
            label(pile.count,pile,46,ph-24,pw-92,17,("Page %d of %d"):format(page,pages))
            pile.count:SetShown(pages>1)
            pile.previous:SetShown(page>1);pile.next:SetShown(page<pages)
            pile:Show()
        end
        closePile()
        desk.CloseOverlaps=closePile
        function chart:DrawStops()
            for _,b in ipairs(self.badges) do b:Hide();b.entry=nil end
            self.you:Hide()
            local g=self.mapGeometry
            local fw,fh=self:GetWidth(),self:GetHeight()
            local alternate=desk.legShown and desk.legShown.key~="pickup"
            local ready=g and self.baseArt and desk.active and not alternate
            local previous=self.overlaps
            local overlaps={}
            self.overlaps=overlaps
            local function legend(txt)
                local rail=self.railTop
                local y=fh+rail+3
                local pos={10,112,187}
                for i,t in ipairs(self.key) do
                    local show=not not (ready and (i~=3 or self.you:IsShown()))
                    t.icon:SetShown(show);t.label:SetShown(show)
                    if show then
                        box(t.icon,desk,pos[i],y,18,18)
                        label(t.label,desk,pos[i]+22,y+1,i==1 and 78 or 48,16,t.text)
                    end
                end
                local edge=ready and (self.you:IsShown() and 255 or 187) or 10
                local extra=#overlaps>0 and fw-edge>=69 and fh>=134 and not desk.reading
                self.moreStops:SetShown(not not extra)
                self.status:SetShown(not extra)
                if extra then
                    self.moreStops.caption:SetText(("+%d %s"):format(#overlaps,#overlaps==1 and "stop" or "stops"))
                    local wt=math.min(88,fw-edge-5)
                    box(self.moreStops,desk,fw-wt-5,y-2,wt,22)
                else label(self.status,desk,edge,y+1,fw-edge-10,16,txt) end
                if pile.scope then
                    if not extra then closePile();return end
                    local same=#previous==#overlaps
                    if same then
                        for i,x in ipairs(overlaps) do if not sameStep(x.stamp,previous[i].stamp) then same=false;break end end
                    end
                    if not same then pile.changed,pile.page=true,1 end
                    layoutPile()
                end
            end
            if alternate then
                legend(g and self.baseArt and "Area preview  /  No route checked" or "No chart  /  Use Steps")
                return
            end
            if not ready then legend("No chart  /  Use Steps");return end
            -- Keep zoom buttons out of the selected stop, even at the edge.
            local ax=desk.active.x and g.x+desk.active.x*g.w
            local ay=desk.active.y and g.y+desk.active.y*g.h
            local west=ax and ax>fw-78 and ay<51
            for i,b in ipairs({self.zoomOut,self.zoomIn}) do
                b:ClearAllPoints()
                box(b,self,west and (6+(i-1)*27) or (fw-56+(i-1)*27),6,24,24)
            end
            local function clear(x,y,r)
                return x>=r and x<=fw-r and y>=r and y<=fh-r
                    and not (y<32+r and (west and x<59+r or not west and x>fw-59-r))
            end
            local taken={}
            local selected=false
            local function mark(e)
                if not e.x or not e.y or e.map~=desk.active.map then return end
                local x,y=g.x+e.x*g.w,g.y+e.y*g.h
                local active=e==desk.active
                local radius=active and (fh<210 and 17 or 20) or (fh<210 and 13 or 15)
                radius=math.min(radius,math.floor(math.min(x,y,fw-x,fh-y)))
                if x<0 or x>fw or y<0 or y>fh then return end
                local obscured=radius<12 or not clear(x,y,radius) or #taken>=15
                if not obscured then
                    for _,p in ipairs(taken) do
                        if math.abs(x-p[1])<radius+p[3]+1 and math.abs(y-p[2])<radius+p[3]+1 then obscured=true;break end
                    end
                end
                if obscured then
                    local stamp=not active and stepStamp(e,desk.area)
                    if stamp then overlaps[#overlaps+1]={entry=e,stamp=stamp} end
                    return
                end
                local i=#taken+1;taken[i]={x,y,radius}
                local b=self.badges[i] or newBadge(self)
                self.badges[i]=b;b.entry=e
                selected=selected or active
                b:SetFrameLevel(self:GetFrameLevel()+(active and 3 or 2))
                atlas(b.bg,(e.item.actionable and 0 or 2)+(active and 0 or 1))
                local col=e.item.actionable and mint or gold
                b.caption:SetTextColor(unpack(active and dark or col))
                local number=tostring(e.camp.number)
                face(b.caption,math.max(9,math.min(active and 15 or 13,math.floor(radius*(active and 1 or 1.25)/(.71*#number)))))
                b.caption:SetText(number)
                box(b,self,x-radius,y-radius,2*radius,2*radius);b:Show()
            end
            mark(desk.active)
            for _,c in ipairs(desk.plan.stops) do if c~=desk.active.camp then mark(c.first) end end
            local p=desk.plan.origin
            if p and p.map==desk.active.map then
                local x,y=g.x+p.x*g.w,g.y+p.y*g.h
                local ok=clear(x,y,10)
                for _,v in ipairs(taken) do if math.abs(x-v[1])<v[3]+9 and math.abs(y-v[2])<v[3]+9 then ok=false end end
                if ok then box(self.you,self,x-10,y-10,20,20);self.you:Show() end
            end
            legend(not ax and "Area only" or not selected and "Stop off view" or #taken>1 and "Select a stop" or "Wheel to zoom")
        end
    end
    function desk:ReadStep(boxX,boxY,boxW,boxH,item,goal,contact,finish,whyXP,gates)
        details:SetShown(self.reading~=nil and self.reading.id==item.id)
        if not details:IsShown() then self.reading=nil;details.rendered=nil;return end
        box(details,self,boxX,boxY,boxW,boxH)
        label(details.head,details,13,11,boxW-92,17,item.actionable and "FIELD INSTRUCTIONS" or "IF OFFERED")
        box(details.close,details,boxW-71,8,60,24)
        label(details.title,details,12,38,boxW-24,52,item.name)
        -- Measure at the narrowest final text width. The rail never sits
        -- over text. Keep the compact canvas height when space permits.
        local sw,sh=boxW-47,boxH-130
        local sections={{label="Objectives",offset=0}}
        details.sections=sections
        details.body:SetWidth(sw);details.body:SetHeight(0);details.body:SetText(goal)
        local wanted=read(details.body.GetStringHeight,details.body) or (#goal/30+1)*18
        local h=math.max(20,math.ceil(wanted)+3)
        details.body:SetHeight(h)
        local function block(head,body,title,text,caption)
            sections[#sections+1]={label=caption,offset=h+12}
            label(head,content,0,h+12,sw,17,title)
            label(body,content,0,h+32,sw,1,text)
            body:SetHeight(0)
            local bh=math.max(18,math.ceil(read(body.GetStringHeight,body) or (#text/30+1)*17)+3)
            body:SetHeight(bh);h=h+32+bh
        end
        -- Selection alone must not fetch or show actionable loot notes.
        -- Read and render only inside the open, confirmed pickup Steps sheet.
        local acquisition=item.actionable==true and item.action=="pick_up" and read(AT.GetLevelGuideFieldAcquisition,item.id)
        local hasAcquisition=type(acquisition)=="string" and acquisition~=""
        details.acquireHead:SetShown(hasAcquisition);details.acquireText:SetShown(hasAcquisition)
        if hasAcquisition then block(details.acquireHead,details.acquireText,"ACQUISITION",acquisition,"Sources")
        else details.acquireText:SetText("") end
        local hasGates=type(gates)=="string" and gates~=""
        details.gatesHead:SetShown(hasGates);details.gatesText:SetShown(hasGates)
        if hasGates then block(details.gatesHead,details.gatesText,"CHAPTER PREREQUISITES",gates,"Chapter")
        else details.gatesText:SetText("") end
        block(details.finishHead,details.finishText,"AFTER THE OBJECTIVES",finish,"Hand-in")
        block(details.xpHead,details.xpText,"QUEST XP",whyXP,"XP")
        local overflow=h+4>sh+3
        local viewY=overflow and 120 or 96
        if overflow then sh=sh-24 end
        box(details.scroll,details,12,viewY,sw,sh)
        h=math.max(sh,h+4)
        content:SetSize(sw,h)
        details.scrollMax=math.max(0,h-sh)
        details.track:SetShown(overflow);details.thumb:SetShown(overflow)
        details.up:SetShown(overflow);details.down:SetShown(overflow)
        details.barX,details.barY,details.barH=boxW-22,viewY+23,sh-46
        if overflow then
            box(details.up,details,boxW-30,viewY,22,20)
            box(details.down,details,boxW-30,viewY+sh-20,22,20)
            box(details.track,details,details.barX,details.barY,6,details.barH)
        end
        local tabW=math.floor((boxW-24-(#sections-1)*4)/#sections)
        for i,b in ipairs(details.jumps) do
            b:SetShown(overflow and sections[i]~=nil)
            if b:IsShown() then
                box(b,details,12+(i-1)*(tabW+4),92,tabW,22)
                b.caption:SetText(sections[i].label)
            end
        end
        local reset=details.rendered~=item.id or details.renderedName~=item.name
        details.rendered,details.renderedName=item.id,item.name
        label(details.foot,details,12,boxH-26,boxW-24,23,contact)
        details:SetOffset(reset and 0 or details.scroll:GetVerticalScroll())
        -- Do not leave hidden buttons, badge or focus changing clicks
        -- underneath the details sheet hit-testable.
        self.note:Hide()
        self.order:Hide();self.contact:Hide();self.detail:Hide();self.flag:Hide();self.goalLabel:Hide();self.goal:Hide();self.step:Hide()
        self.map:Hide();self.browse:Hide();self.prev:Hide();self.next:Hide();self.read:Hide();self.first:Hide()
        self.bundle:Hide();self.buddy:Hide();self.buddyGoal:Hide();self.questHint:Hide()
    end
    local fmt=rewardNumber
    local function reward(a,preview)
        local confirmed,reported,estimated,unknown,_,zero
        if preview then confirmed,reported,estimated,unknown,_,zero=prospectEvidence(a)
        else confirmed,reported,estimated,unknown=AT.GetLevelingPartyPlanEvidence(a) end
        if confirmed==0 then return "No confirmed rewards" end
        if reported>0 or zero and zero>0 then return fmt(reported).." verified XP" end
        if estimated>0 then return "No game-reported XP" end
        return unknown>0 and "XP not reported" or "No game-reported XP"
    end
    function desk:Progress()
        local a=self.area
        if not a or not self:IsShown() then return end
        local preview=self.preview or self.followHere
        local _,_,estimated,unknown
        if preview then _,_,estimated,unknown=prospectEvidence(a)
        else _,_,estimated,unknown=AT.GetLevelingPartyPlanEvidence(a) end
        local info={}
        if estimated>0 then info[#info+1]=fmt(estimated).." est. XP" end
        if unknown>0 then info[#info+1]=unknown.." unknown" end
        self.estimate:SetText(#info>0 and table.concat(info," / ") or "")
        local projection=prospectProgress(a,w.result.level,not preview)
        local group=(a.confirmed or 0)-(a.preferredCount or 0)
        self.gain:SetText(projection
            or group>0 and (group.." group "..(group==1 and "suggestion" or "suggestions")) or "")
    end
    function desk:HeldChapterForeground(a,item,deliberate)
        local r,s,choice=self.chapterRun,w.result,self.chosen
        if not (r and s and choice and choice.scope=="chapter" and choice.questID==r.quest
            and choice.id==r.source and choice.owner==r.owner and choice.character==r.guid
            and r.owner==AT.char and r.guid==self.mapCharacter and r.accepted and not r.waiting
            and not (r.oneSlot or r.twoContacts or r.withdrawn or r.departedQuest or r.acceptancePending or r.flight)
            and not (self.preview or self.followHere or self.roadbook or self.reading or self.legChoice or self.autoOpenPickup or deliberate
                or self.focus and self.focus~=r.quest)
            and a.kind=="zone" and a.id==r.source and a.here and a.map==r.map and s.currentMap==r.map
            and s.rawPlayerMap==r.map and r.contact and r.contact.map==r.map
            and id(r.quest) and item.id~=r.quest and item.actionable and item.action=="pick_up"
            and not (item.fee or item.partyDeferred)) then return end
        -- Read the existing settled local held census. A parallel offer is
        -- still an option, not an instruction to leave the followed quest.
        local stamp=s.levelingOfferIdentity
        local held=s.levelingLocalHeldPhases and s.levelingLocalHeldPhases[r.quest]
        if not (stamp and stamp.owner==r.owner and stamp.guid==r.guid and stamp.faction==r.faction
            and stamp.level==s.level and stamp.rawMapID==s.rawPlayerMap and id(stamp.rawMapID)
            and s.listedQuestIDs and s.listedQuestIDs[r.quest]
            and s.completed and s.completed[r.quest]==false
            and not (r.owner.levelGuideTurnIns and r.owner.levelGuideTurnIns[r.quest])
            and held and held.name==r.title and safeTitle(r.title)) then return end
        local phase=held.phase=="Turn in" and "Ready to hand in" or held.phase=="In log" and "In your log"
        if phase then return r.title,phase end
    end
    function desk:Paint(a,zones,rank,notice,exteriorScene)
        local width=math.floor(canvas:GetWidth()-OUTER_LEFT-OUTER_RIGHT)
        local height=math.floor(canvas:GetHeight()-JOURNEY_TOP-JOURNEY_BOTTOM)
        box(self,picker,0,0,width,height);self:Show()
        if not self.area or self.area.id~=a.id then
            local ch=self.chapterRun
            if not (ch and ch.source==a.id and ch.quest==self.focus and not ch.accepted and not ch.waiting) then
                self.focus=nil
            end
        end
        local cap=questlogSlots(C_QuestLog,w.result)
        local contacts=openPickupContacts(a,w.result)
        local origin=AT.LevelingCompareOpenOrigin(frame,w.result)
        if not self.plan or self.census~=w.result or self.area~=a or self.pickupSlots~=cap or origin
            or not samePickupContacts(self.pickupContacts,contacts) then
            self.pickupContacts,self.pickupSlots=contacts,cap
            self.plan=expedition(a,w.result,contacts,cap,origin);self.census=w.result
        end
        local plan=self.plan
        local selected=plan.byID[self.focus]
        local stamp=self.focusStamp
        local deliberate=stillPreviewing(stamp,selected,a,w.result)
        if stamp and not deliberate then
            -- A previously selected row never lends consent to a
            -- different actor, chart, phase, or an automatic next step.
            if self.focus==stamp.id then selected,self.focus=nil,nil end
            self.focusStamp=nil
        end
        local booked=self.chosen
        local exact=not selected and not self.preview and not self.followHere and booked
            and (booked.scope=="quick_level" or booked.rewardFirst or (a.feeStarts or 0)>0)
            and booked.id==a.id and plan.byID[booked.questID]
        if exact and (exact.item.fee or exact.item.actionable and exact.item.action=="pick_up"
            and not exact.item.partyDeferred and (booked.scope=="quick_level" or booked.rewardFirst)) then selected=exact end
        if self.roadbook then
            local leg=plan.byID[self.roadbook.id]
            if self.roadbook.area==a.id and leg and sameContact(self.roadbook.contact,leg.contact) then
                selected,self.focus=leg,leg.item.id
            else
                self.roadbook,self.focus,selected=nil,nil,nil
            end
        elseif not selected or selected==plan.entries[1] and not deliberate and not (contacts and contacts[self.focus])
            and not (self.focus and booked and booked.scope=="quick_level" and self.focus~=booked.questID) then
            self.focus=nil
        end
        -- Reading describes the exact stop opened by the player, not
        -- consent to change Auto. Continue integrating fresh local order
        -- behind the sheet, but never swap the quest being read.
        local reading=self.reading
        local entry=reading and plan.byID[reading.id]
        local immediate=self.autoOpenPickup
        local direct=immediate and immediate.area==a and plan.byID[immediate.quest]
        if not (direct and direct.directActor==immediate.actor and direct.map==w.result.currentMap) then direct=nil end
        if reading and not sameStep(reading,stepStamp(entry,a)) then
            self.reading,entry=nil,nil
        end
        local courseFirst,courseGroup,courseContact
        if not (entry or direct or selected or self.preview or self.followHere or self.chosen or self.roadbook) and rank==1 then
            courseFirst,courseGroup,courseContact=AT.GetLevelingRankedCourseEntries(a,plan,cap)
        end
        local e=entry or direct or selected or courseFirst or plan.entries[1]
        local item,camp=e.item,e.camp
        self.area,self.item,self.active=a,item,e
        self.mapOwner,self.mapCharacter=AT.char,characterKey()
        self.browseOwner,self.browseCharacter=AT.char,self.mapCharacter
        self.chart=item.actionable and chartFor(a,item) or not item.actionable and not item.fee and a.map
        local trackState=canTrack(a,item)
        local short=height<440
        local bodyTop,foot=65,height-78
        local left=math.floor(width*.54)
        local pane=width-left-8
        local x,r=left+22,pane-28
        local split=math.floor(width*.39)
        local rightKey=math.floor(width*.72)
        box(band,self,0,0,width,59)
        box(rose,self,6,5,48,48)
        box(seam1,self,split-12,10,1,37);box(seam2,self,rightKey-12,10,1,37)
        local bandText=id(a.lo) and id(a.hi) and ("  /  Lv %d-%d"):format(a.lo,a.hi) or ""
        local scope=self.chosen and self.chosen.id==a.id and self.chosen.scope
        local mode=item.fee and "FEE PREVIEW" or a.confirmed==0 and "SCOUT PREVIEW" or self.preview and "PREVIEW" or self.followHere and "LOCAL"
            or scope=="quick_level" and "NEXT LEVEL PLAN" or scope=="sustained" and "SUSTAINED PLAN"
            or self.chosen and self.chosen.id==a.id and "USING PLAN" or "RECOMMENDED"
        label(self.rank,self,60,8,split-76,16,mode..(rank>0 and a.confirmed>0 and "   #"..rank or "")..bandText)
        label(self.zone,self,59,25,split-75,30,a.name)
        local starts,chains=0,0
        for _,step in ipairs(a.rows) do
            if step.actionable then
                if step.chain then chains=chains+1 else starts=starts+1 end
            end
        end
        local preview=self.preview or self.followHere
        local planStarts=AT.GetLevelingPartyPlanEvidence(a)
        label(self.mix,self,split,6,rightKey-split-12,17,preview
            and ("%d available"):format(a.confirmed+(a.feeStarts or 0)) or ("%d plan starts"):format(planStarts))
        label(self.offerMix,self,split,24,rightKey-split-12,14,("%d starts / %d follow-ups"):format(starts,chains))
        local boardSpace=picker.planBoard and 105 or 0
        label(self.risk,self,split,40,rightKey-split-12-boardSpace,14,
            a.leads>0 and ("%d %s"):format(a.leads,a.leads==1 and "scout lead" or "scout leads") or "No scout leads")
        self.compare:SetShown(not not picker.planBoard)
        if picker.planBoard then box(self.compare,self,rightKey-112,35,96,19) end
        label(self.reward,self,rightKey,6,width-rightKey-8,17,reward(a,preview))
        box(self.estimate,self,rightKey,25,width-rightKey-8,14)
        box(self.gain,self,rightKey,41,width-rightKey-8,13);self:Progress()
        local n=#a.rows
        box(trackGold,self,0,57,width,2)
        box(trackLive,self,0,57,math.floor(width*a.confirmed/n),2)
        trackLive:SetShown(a.confirmed>0)
        box(right,self,left+8,bodyTop,pane,foot-bodyTop-7)
        box(rim,self,left+8,bodyTop,2,50)
        local at=e.map==w.result.currentMap
        local verb=(item.fee and "Confirmed offer in " or item.actionable and "Travel to " or "Recorded lead in ")..(e.hub and (e.hub..", ") or "")..e.place
        local point=e.directActor and "Offer open" or e.coords or "Area only"
        local travel=e.directActor or at and (e.hub or e.place) or verb
        label(self.head,self,12,bodyTop+4,106,16,("STOP %02d / %02d"):format(camp.number,#plan.stops))
        local here=safeTitle(w.result.currentPlaceName)
        local pickup=self.localPickup
        local atPickup=pickup and pickup.areaID==a.id and pickup.quest==item.id
        local canSwitch=not self.reading and (pickup and not atPickup or not pickup and self.localArea and not self.followHere)
        local location=here and ("Here: "..here) or "Locating player..."
        local chapterPickup=pickup and pickup.reason=="paid_chapter"
        local suffix=pickup and (atPickup and "  /  Pickup here"
                or chapterPickup and "  /  Review nearby chapter >" or "  /  Review local pickup >")
            or not here and "" or not self.localArea and "  /  No starts"
            or canSwitch and "  /  View >" or "  /  Following"
        box(self.here,self,120,bodyTop,left-126,20)
        self.here.caption:SetWidth(left-136)
        self.here.caption:SetText(location..suffix)
        if (read(self.here.caption.GetUnboundedStringWidth,self.here.caption) or 0)>left-136 then
            self.here.caption:SetText(pickup and (atPickup and "Here: Pickup confirmed"
                or chapterPickup and "Here: Nearby chapter >" or "Here: Review local pickup >") or location)
        end
        if GameTooltip and read(GameTooltip.IsOwned,GameTooltip,self.here)==true then GameTooltip:Hide() end
        self.here:EnableMouse(not not canSwitch)
        self.here.wash:SetShown(not not canSwitch)
        desk.StyleAction(self.here,false)
        self.here.caption:SetTextColor(unpack(canSwitch and mint or muted))
        local finisher,finishArea,finishMap=read(AT.GetLevelingFieldFinish,item.id)
        local handoff,handoffMap=read(AT.GetLevelingFieldHandoff,item.id,finisher,finishMap)
        local options=legsFor(e,a,finisher,finishMap,handoff,handoffMap)
        local chosen=self.legChoice
        if chosen and not sameLeg(chosen,options and options[chosen.key]) then self.legChoice=nil;chosen=nil end
        local variant=options and (chosen and options[chosen.key] or options.pickup)
        self.legOptions,self.legShown=options,variant
        local alternate=variant and variant.key~="pickup"
        local chartHeight=foot-bodyTop-103
        local prep=self.exteriorPrep
        local exterior=not (self.reading or self.focusStamp or self.autoOpenPickup or self.roadbook
            or self.preview or self.followHere or self.chosen or self.chapterRun or self.legChoice)
            and frame.nearbyExteriorPrep or nil
        prep.proof=exterior
        prep:SetShown(exterior~=nil)
        if exterior then
            local caption="Nearby: "..exterior.quest.name.."  >"
            prep.caption:SetWidth(left-34)
            prep.caption:SetText(caption)
            if (read(prep.caption.GetUnboundedStringWidth,prep.caption) or 0)>left-34 then
                prep.caption:SetText("Review nearby dungeon step  >")
            end
            box(prep,self,12,foot-57,left-22,23)
            chartHeight=chartHeight-27
        end
        local raised=options and chartHeight>=159 and 24 or 0
        local tabY=bodyTop+(raised>0 and 47 or 22)
        local tabX,number=12,0
        for _,spec in ipairs(legOrder) do
            local b=self.legTabs[spec[1]]
            b.receipt=options and options[spec[1]]
            b:SetShown(b.receipt~=nil)
            b:EnableMouse(not self.reading and b.receipt~=nil)
            if b.receipt then
                number=number+1
                b.caption:SetText(("%d  %s"):format(number,spec[2]))
                local highlighted=variant and variant.key==spec[1]
                desk.StyleAction(b,highlighted);face(b.caption,12)
                box(b,self,tabX,tabY,99,21)
                tabX=tabX+104
            elseif b.press then b.press=false end
        end
        local legText=alternate and variant.zone.."   |   Area preview" or travel.."   |   "..point
        label(self.leg,self,12,bodyTop+22,left-20,23,legText)
        self.leg:SetShown(not options or raised>0)
        self.legPlace:SetShown(options~=nil and raised==0)
        if self.legPlace:IsShown() then
            label(self.legPlace,self,tabX,tabY+3,left-tabX-9,17,variant.zone)
        end
        if chart then
            chart.railTop=bodyTop+48+raised
            box(chart,self,0,chart.railTop,left,chartHeight-raised)
            if alternate then chart:ShowFieldMap(variant.map,nil,nil)
            else chart:ShowFieldMap(e.map,e.x,e.y) end
        end
        local info=item.fee and "Offer confirmed; payout deferred" or e.directActor and "Talking to the giver" or e.from and (e.from<8 and "At the marker" or ("~%d yd direct"):format(math.floor(e.from+.5)))
            or not e.coords and "No exact start" or not item.actionable and "Recorded start" or at and "Local offer" or "Remote offer"
        if not alternate and info=="Remote offer" and id(exteriorScene) and exteriorScene==w.result.currentMap
            and w.result.localStarterUnreadable==true and a.kind=="zone" and a.map==e.map and e.map~=exteriorScene
            and item.actionable and item.action=="pick_up" then
            local src=a.sources[item.id]
            local q=src and src.quest
            if q and q.id==item.id and q.confirmed and not q.held and q.status=="Pick up"
                and src.offerMap==e.map and src.offerPlaceID==a.id and q.journeyOffers
                and q.journeyOffers[a.id]=="map_offer" then
                info="Local offers unverified"
            end
        end
        label(self.compass,self,12,foot-25,left-22,18,
            alternate and "Area only   /   No verified route" or info.."   /   Not a walking route")
        local top=bodyTop+(short and 7 or 13)
        for _,o in ipairs({self.order,self.contact,self.detail,self.flag,self.goalLabel,self.goal,self.step,self.questHint}) do o:Show() end
        local heldTitle,heldPhase
        if cap and cap>0 and not alternate then heldTitle,heldPhase=self:HeldChapterForeground(a,item,deliberate) end
        local text=heldTitle or cap==0 and "Free a quest slot first" or not cap and "Check quest-log space"
            or (item.fee and "Review " or item.partyDeferred and "Review " or item.actionable and "Pick up " or "Unconfirmed: ")..item.name
        label(self.flag,self,x,top,r-112,16,heldTitle and "FOLLOWING CHAPTER" or (self.roadbook and (self.roadbook.retry and "PICK UP AGAIN" or "NEXT CONTACT")
            or item.fee and "COINS NEEDED" or item.partyDeferred and "GROUP OFFER"
            or direct and e==direct and "AT THIS NPC" or self.focus and "STEP PREVIEW"
            or e.directActor and "AT THIS NPC" or at and "START HERE" or item.actionable and "ON ARRIVAL" or "SCOUTING LEG")..
            (item.chain and "   /   FOLLOW-UP" or ""))
        box(self.prev,self,x+r-106,top-3,24,22);box(self.next,self,x+r-24,top-3,24,22)
        self.prev:SetShown(e.ordinal>1);self.next:SetShown(e.ordinal<#plan.entries)
        if self.roadbook and (read(self.flag.GetUnboundedStringWidth,self.flag) or 0)>r-112 then
            self.flag:SetText(self.roadbook.retry and "RETRY PICKUP" or "NEXT STOP")
        end
        label(self.step,self,x+r-82,top+1,58,16,e.ordinal.." / "..#plan.entries)
        local headline=top+22
        label(self.order,self,x,headline,r,47,text)
        local source=item.actionable and not item.giver and not e.directActor and a.sources[item.id]
        local recordedContact=source and safeTitle(read(AT.GetLevelGuideRecordedStockContact,source.quest,source.offerPlaceID))
        local actor=e.directActor and ("Already speaking with "..e.directActor) or item.giver and ("Find "..item.giver..(e.hub and not at and (" at "..e.hub) or "")) or "Check the quest offer on the map"
        if recordedContact then actor="Look for "..recordedContact.." (recorded giver)" end
        if item.objectStarter then actor="Interact with "..item.objectStarter end
        local details=(not cap or cap==0) and (item.name.."  /  "..actor) or actor
        label(self.contact,self,x,headline+48,r,33,heldTitle and (heldPhase.."\nOptional pickup: "..item.name) or details)
        local xp=item.actionable and (item.xp>0 or item.xpConfidence=="verified")
            and ("   /   "..fmt(item.xp)..(item.xpConfidence=="verified" and " XP" or " est. XP")) or ""
        local sole=plan.singleReward and plan.singleReward.questID==item.id and not (self.preview
            or self.followHere or self.focus or self.roadbook) and plan.singleReward
        local group=groupNotice(item.groupAdvice)
        self.detail:SetTextColor(unpack(item.actionable and not item.partyDeferred and mint or gold))
        label(self.detail,self,x,headline+82,r,17,((item.actionable or item.fee) and "Offer confirmed" or "Offer unconfirmed")
            ..(group and ("  /  "..group) or sole and ("  /  "..fmt(sole.payout).." XP after hand-in") or xp))
        local line=headline+(short and 99 or 109)
        box(rule,self,x,line,r,1)
        local nextStock=self.stockNext
        if nextStock and not (nextStock.quest==item.id and self:AllowsStockContactHandoff()
            and sameContact(nextStock.contact,e.previewContact) and self:IsNearStockContact(w.result,nextStock.contact)) then
            self.stockNext,nextStock=nil,nil
        end
        local remoteNotice=self.remoteGiverNotice
        if remoteNotice and (remoteNotice.snapshot~=w.result or remoteNotice.quest~=item.id) then
            self.remoteGiverNotice,remoteNotice=nil,nil
        end
        local noticeText=self.localPickupNotice and self.localPickupNotice.text
            or remoteNotice and remoteNotice.text or self.legNotice or nextStock and ("Another offer at "..nextStock.contact.actor..".") or notice
        local capacityNote=cap and cap>0 and cap<#camp.group and ("Only %d free slot%s for this stop."):format(cap,cap==1 and "" or "s")
        local award=not (noticeText or self.preview or self.followHere or self.reading)
            and frame:FormatMainTurnIn(frame.mainTurnIn)
        if award then noticeText=award..(capacityNote and ("\n"..capacityNote) or "")
        else noticeText=noticeText or capacityNote end
        self.note:SetTextColor(unpack(award and mint or muted))
        local buttons=foot-40
        local goalY=line+(short and 23 or 31)
        local goal=item.fee and AT.LevelingForecastFeeText(item.fee) or item.reputationGoal or read(AT.GetLevelingFieldGoal,item.id)
        local unlock=unlockInstruction(a,item)
        local continuation=AT.GetLevelingCampaignContinuations(a,item,w.result)
        local gateProgress,gates,gateCount,forks=nil,{},0,0
        for _,option in ipairs(continuation or {}) do
            local line=AT.FormatLevelingCampaignContinuation(option)
            if option.finalFork then
                forks=forks+1
                gates[#gates+1]=line
            elseif option.outdoorGateRequirements then
                gateCount=gateCount+1
                gates[#gates+1]=line
                gateProgress=("%d/%d hand-ins for %s. See Steps."):format(
                    #option.paid,#option.outdoorGateRequirements,option.title)
            else unlock=unlock and (unlock.."\n\n"..line) or line end
        end
        if gateCount>1 then gateProgress=("%d follow-ups need more hand-ins. See Steps."):format(gateCount) end
        if forks>0 then
            local summary=("%d recorded follow-up%s after this hand-in. See Steps."):format(forks,forks==1 and "" or "s")
            gateProgress=gateProgress and (gateProgress.." "..summary) or summary
        end
        local goalLabel=heldTitle and "OPTIONAL PICKUP" or goal and (item.fee and "BEFORE PAYMENT" or item.actionable and "AFTER ACCEPTING" or "IF OFFERED") or "BEFORE MOVING ON"
        label(self.goalLabel,self,x,line+(short and 5 or 10),r,16,goalLabel..((unlock or gateProgress) and "  /  CHAIN IN STEPS" or ""))
        local goalBottom=buttons-(noticeText and 36 or 7)
        local sweep,shared,killOnly,groupHere,totalHere,previewContact
        if courseFirst then
            if courseGroup then groupHere,totalHere,previewContact=courseGroup,#courseGroup+1,courseContact end
            self.contactGroup=nil -- advisory only, no automatic acceptance-to-route handoff
        elseif not sole then
            sweep,shared,killOnly=fieldPartner(a,e,plan.byID,cap)
            self.contactGroup=contactCompanions(plan,e,cap)
            groupHere,totalHere,previewContact=contactCompanions(plan,e,cap,true)
        else self.contactGroup=nil end
        self:RememberStockContact(a,e,not sole and not courseFirst and groupHere,not sole and not courseFirst and previewContact)
        local heldPair=not (sole or shared or groupHere) and AT.GetLevelingHeldFieldPair(a,e,w.result,cap)
        if heldPair and not unlock and not gateProgress then
            label(self.goalLabel,self,x,line+(short and 5 or 10),r,16,goalLabel.."  /  SHARED FIELD")
        end
        local contactText=groupHere and contactPlanText(item,previewContact,groupHere,totalHere)
        local nextEntry=sweep or groupHere and groupHere[1] or plan.entries[e.ordinal+1]
        local same=nextEntry and nextEntry.camp==camp
        local extra=goalBottom-goalY
        local buddy=not sole and nextEntry and cap and cap>1 and extra>=150
        local insetHeight=buddy and math.min(160,math.floor(extra*.55)) or 0
        for _,o in ipairs({inset,divider,self.bundle,self.buddy,self.buddyGoal}) do o:SetShown(not not buddy) end
        bearing:SetShown(not not buddy)
        if buddy then
            local by=goalBottom-insetHeight
            local other=nextEntry.item
            box(inset,self,x,by,r,insetHeight);box(divider,self,x,by,2,insetHeight)
            box(bearing,self,x+10,by+5,22,22)
            label(self.bundle,self,x+36,by+10,r-42,16,shared and "SHARED FIELD WORK"
                or groupHere and "SAME CONTACT" or same and "BEFORE YOU LEAVE" or "NEXT STOP")
            label(self.buddy,self,x+12,by+30,r-20,20,(other.actionable and "Pick up " or "Check for ")..other.name)
            local contact=(other.giver or nextEntry.place)..(nextEntry.coords and ("  /  "..nextEntry.coords) or "")
            if nextEntry.map~=e.map then contact=nextEntry.place.."  /  "..contact end
            local objective=insetHeight>=135 and read(AT.GetLevelingFieldGoal,other.id)
            label(self.buddyGoal,self,x+12,by+52,r-20,insetHeight-56,contact..(objective and ("\n"..objective) or ""))
            goalBottom=by-5
        end
        -- In split presentation, the existing prospect hover starts at
        -- the optional pickup, not the followed chapter's headline.
        local hintTop=heldTitle and headline+48 or headline
        box(self.questHint,self,x,hintTop,r,buttons-hintTop-3)
        local materials=item.materialsReady
        local instruction=materials and ("In your bags: "..materials.list..". After accepting, check credit before gathering more.")
            or goal or (item.actionable and "Read the objective at the giver before setting out."
            or "Verify the offer with this NPC before planning the objective.")
        local full=shared and (instruction.."\n\n"..shared)
            or heldPair and (heldPair.detail.."\n\n"..instruction) or instruction
        if item.crossChartWork then
            full="After pickup, do the objectives in "..item.crossChartWork..". Travel to that area is unverified.\n\n"..full
        elseif item.fieldItemsInBags and not materials then
            full="The listed items are in your bags. Check that WoW credits them after accepting.\n\n"..full
        end
        if item.delivery then
            full=AT.FormatLevelingCourierLeg(item.delivery)..". Travel and readiness unverified.\n\n"..full
        end
        if item.completionWindow then full=AT.GetLevelGuideQuestTimerCaption(item.completionWindow).."\n\n"..full end
        if contactText then full=contactText.."\n\n"..full end
        if recordedContact then full="Recorded giver near this map marker: "..recordedContact..".\n\n"..full end
        if unlock then full=full.."\n\n"..unlock end
        if group then
            local context=item.groupAdvice==true and "The game marks this as a group quest but gives no group size. Check the objective or bring help."
                or item.nearbyParty and ("%d nearby (including you); the game suggests %d. Quest credit for others is unverified."):format(item.nearbyParty,item.groupAdvice)
                or ("The game suggests %d players for the objectives. This is not a minimum requirement."):format(item.groupAdvice)
            full=context..(item.xp>0 and ("\nReward: "..fmt(item.xp)..(item.xpConfidence=="verified" and " XP." or " estimated XP.")) or "").."\n\n"..full
        end
        local elsewhere=(handoffMap or finishMap) and (handoffMap or finishMap)~=e.map
        local finish=materials and ("Return to "..materials.actor.." once the quest confirms the materials. The reward is not ready yet.")
            or item.delivery and ("Turn in to "..item.delivery.actor.." in "..item.delivery.area..". This is a preview; no route or ready reward is verified.")
            or handoff and ("Recorded hand-in: "..handoff..". This is a turn-in preview, not a ready quest.")
            or finisher and ("Turn in to "..finisher.." in "..finishArea..". This is a turn-in preview, not a ready quest.")
            or "No recorded turn-in to show. Check the quest log once the objectives are done."
        local whyXP
        if item.fee then
            whyXP=item.fee.reportedXP and (fmt(item.fee.reportedXP).." XP after requirements. Not counted in this plan while coins are short.")
                or "XP not reported. Coins are needed before payout."
        elseif item.xpConfidence=="verified" then
            whyXP=item.delivery and (fmt(item.xp).." XP reported; pays after hand-in in "..item.delivery.area..", not at pickup.")
                or fmt(item.xp).." XP reported by the game for this quest at your current level. Counted in the zone reward."
        elseif item.xpConfidence=="estimate" then
            whyXP=fmt(item.xp)..(item.actionable and " estimated XP. Included in projected zone XP, not in confirmed XP."
                or " potential XP if offered. This lead does not count toward the confirmed zone total.")
        else
            whyXP="XP is not reported for this quest. The guide does not count it as a known reward."
        end
        local inline=item.fee and AT.LevelingForecastFeeText(item.fee) or goalBottom-goalY>=42
            and (elsewhere and (handoff and "Hand-in is in a different area. See Steps for the recipient and location."
                or "Hand-in is in "..finishArea..". See Steps for objectives and the recipient.")
                or shared and ("Pick up both before field work. See Steps for the shared target"..(killOnly and "." or " and loot."))
                or heldPair and ("Shared target: "..heldPair.target..". Pick up this quest first. See Steps.")
                or contactText and "Pick up the other quests at this contact. See Steps for the order." or instruction)
            or "Use Steps to read the details."
        if gateProgress and not alternate and not (elsewhere or shared or heldPair or contactText or item.fee)
            and goalBottom-goalY>=42 then inline=instruction.."\n"..gateProgress end
        if alternate then
            self.goalLabel:SetText(variant.key=="work" and "AFTER PICKUP" or "AFTER OBJECTIVES")
            inline=variant.direction
        end
        local hint=self.questHint
        local optional=heldTitle and item.id or nil
        if (optional or hint.optionalQuest) and (hint.optionalQuest~=optional
                or hint.optionalActor~=actor or hint.optionalGoal~=inline)
            and GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(hint) then
            GameTooltip:Hide()
        end
        hint.optionalQuest,hint.optionalActor,hint.optionalGoal=optional,optional and actor,optional and inline
        if heldTitle then inline=actor..(goalBottom-goalY>=42 and ("\n"..inline) or "") end
        label(self.goal,self,x,goalY,r,math.max(20,goalBottom-goalY),inline)
        self.goal:SetShown(goalBottom-goalY>=20)
        label(self.note,self,x,buttons-31,r,30,noticeText or "")
        self.note:SetShown(not not noticeText)
        self.map.caption:SetText(alternate and "Area map" or "Open map")
        self.map:SetShown(alternate or id(self.chart))
        self.remoteGiverOrder=not (alternate or trackState) and self:RemoteGiverCandidate(a,item) or nil
        if self.remoteGiverCheck and not sameRemoteGiver(self.remoteGiverCheck,self.remoteGiverOrder) then
            self:StopRemoteGiverCheck()
        end
        self.browse.caption:SetText(self.remoteGiverCheck and "Checking" or self.remoteGiverOrder and "Find route"
            or trackState=="active" and "Tracking" or "Track")
        self.browse:SetShown(not alternate and not not
            (self.remoteGiverOrder or trackState=="active" or trackState=="available" and cap and cap>0))
        self.read:Show();self.first:SetShown(not not (self.focus or self.preview or self.followHere or self.chosen))
        local offset=0
        for _,b in ipairs({self.read,self.browse,self.map,self.first}) do
            if b:IsShown() then
                local wide=math.min(16,math.max(0,math.floor((r-351)/4)))
                local span=(b==self.read and 69 or b==self.browse and 75 or b==self.map and 89 or 103)+wide
                box(b,self,x+offset,buttons-1,span,32)
                offset=offset+span+4
            end
        end
        self:ReadStep(left+8,bodyTop,pane,foot-bodyTop-7,item,full,actor,finish,whyXP,table.concat(gates,"\n\n"))
        local cw=math.floor((width-16)/3)
        local match=id(a.lo) and id(a.hi) and a.lo<=w.result.level and w.result.level<=a.hi
        local alt=zones[rank==1 and 2 or 1]
        local comparison=a.firstHere and "Confirmed start on this map" or match and ("Fits level "..w.result.level) or "Reward and effort"
        if a.confirmed==0 then comparison="Scout leads, not ready pickups"
        elseif a.preferredCount==0 then comparison="Check group suggestions"
        elseif alt and alt.confirmed>0 and alt.preferredCount==0 then comparison="Less group preparation"
        elseif alt and alt.confirmed==0 then comparison="Confirmed work first"
        elseif a.preferredCount<a.confirmed then comparison="Prioritizes your party size"
        elseif alt and alt.preferredCount==alt.confirmed and a.pickupUnknown==0 and alt.pickupUnknown==0 then
            local diff=(a.verified+a.pickupEstimated)-(alt.verified+alt.pickupEstimated)
            if diff>0 then
                comparison=a.pickupEstimated+alt.pickupEstimated>0
                    and "Projected rewards differ" or "+"..fmt(diff).." reported XP from offers"
            elseif a.confirmed>alt.confirmed then comparison=(a.confirmed-alt.confirmed).." more confirmed offers" end
        end
        local deferred=a.preferredCount and a.confirmed-a.preferredCount or 0
        local upside=deferred>0 and ("%d group %s to check"):format(deferred,deferred==1 and "suggestion" or "suggestions")
            or a.leads>0 and ("%d scout %s unconfirmed"):format(a.leads,a.leads==1 and "lead" or "leads")
        local evidence=not self.preview and not self.followHere and a.offerComparison
        if evidence and id(evidence.confirmed) and type(evidence.comparedConfirmed)=="number" then
            comparison=(evidence.excludesZero and "%d vs %d XP prospects" or "%d vs %d confirmed")
                :format(evidence.confirmed,evidence.comparedConfirmed)
            upside=(safeTitle(evidence.otherName) or "Other zone").." / XP incomplete"
        end
        local reasonTitle="WHY THIS ZONE"
        self.reason.receipt=nil
        if self.preview or self.followHere then
            reasonTitle=self.followHere and "LOCAL PREVIEW" or "AREA PREVIEW"
            comparison="Viewing your selection"
            upside="Resume Auto for a recommendation"
        elseif frame.directRankLead==a and rank==1 and not scope then
            reasonTitle="XP RECHECK"
            comparison="Last observed lead"
            upside="No new XP reported"
        elseif rank==1 and not scope then
            local r=AT.GetLevelingDecisionReceipt(a,zones,frame.levelingProspectAreas,w.result)
            self.reason.receipt=r
            if r and r.slotPass then
                comparison=fmt(r.slotPass.localXP).." XP with current log space"
                upside=r.compared.name.." / more total XP"
            elseif r and r.localNextLevel then
                local n=r.localNextLevel.count
                comparison=fmt(r.localNextLevel.localXP)..(n>=3 and (" XP after %d hand-ins"):format(n)
                    or n==2 and " XP after two hand-ins" or " XP after one hand-in")
                upside=r.compared.name..(r.localNextLevel.remoteEstimated and " / rewards not reported" or " / more total XP")
            elseif r and r.localPayout then
                comparison=fmt(r.localPayout.reported)..(r.localPayout.nearbyGroup
                    and " XP (group)" or " XP reported here")
                upside=r.compared.name..(r.localPayout.mixedTravel and " / extra zone on every quest"
                    or r.localPayout.fieldWork and " / pickup in another zone"
                    or r.localPayout.timed and " / timed work"
                    or r.localPayout.report and " / off-chart hand-in" or " / onward delivery")
            elseif r and r.compared and not r.incompleteComparison then
                local here=r.compared
                if here.paid>0 or here.active>0 or here.confirmed==0 and a.confirmed>0 then
                    local lead=r.recommended
                    if r.localComparison and (lead.group>0 or here.group>0) then
                        -- Use the same party scope as Top 10 and the hover
                        -- receipt. The offer remains real, but isn't a plan start.
                        comparison=("%d vs %d plan starts"):format(lead.confirmed,here.confirmed)
                        upside=here.group>0 and lead.group>0 and "Group offers outside both plans"
                            or here.group>0 and ("%d group %s outside the local plan"):format(
                                here.group,here.group==1 and "offer" or "offers")
                            or ("%d destination group %s not counted"):format(
                                lead.group,lead.group==1 and "offer" or "offers")
                    else
                        comparison=("%d vs %d confirmed"):format(a.confirmed,here.confirmed)
                        local detail=(here.fees or 0)>0 and ("%d need coins before payout"):format(here.fees)
                            or here.paid>0 and ("%d already done"):format(here.paid)
                            or here.active>0 and ("%d already in log"):format(here.active)
                            or here.scouts>0 and ("%d scout only"):format(here.scouts)
                            or "no starts confirmed"
                        upside=here.name.." / "..detail
                    end
                end
            end
        end
        if GameTooltip and read(GameTooltip.IsOwned,GameTooltip,self.reason)==true then
            if self.reason.receipt then showDecisionReceipt(self.reason) else GameTooltip:Hide() end
        end
        local finish=self.horizonFinish
        if not self.preview and not self.followHere then
            if scope=="chapter" and self.chapterRun and self.chapterRun.oneSlot then
                local first=self.chapterRun.index==0
                reasonTitle,comparison,upside="ONE-SLOT PLAN",first and "First quest" or "Second quest",
                    first and "Hand it in before the next pickup" or "Second offer and reward rechecked"
            elseif scope=="quick_level" then
                reasonTitle,comparison,upside="NEXT LEVEL PLAN","One reported reward",fmt(self.chosen.firstPayoutXP).." XP after hand-in"
                if item.id~=self.chosen.questID and read(C_QuestLog and C_QuestLog.IsOnQuest,self.chosen.questID)==true then
                    comparison,upside="Selected quest in your log","Reward is not yet earned"
                end
            elseif sole and not self.chosen then
                reasonTitle,comparison,upside="NEXT LEVEL / ONE QUEST","Reported reward after hand-in",
                    fmt(sole.payout).." XP; do this quest first"
            elseif scope=="sustained" then
                reasonTitle,comparison,upside="SUSTAINED PLAN","Longer-term zone choice","Resume auto to choose again"
            elseif not self.chosen and finish and finish.level==w.result.level and finish.owner==AT.char and finish.character==characterKey() then
                reasonTitle,comparison,upside="BACK TO AUTO",finish.gained and ("Reached level "..finish.level)
                    or "Selected quest closed","Updated from current quests"
            end
        end
        card(self.reason,0,foot,cw,reasonTitle,comparison,
            upside or ("%d quest%s across %d stop%s"):format(n,n==1 and "" or "s",#plan.stops,#plan.stops==1 and "" or "s"),self.focus~=nil)
        self.companion=nextEntry
        card(self.partner,cw+8,foot,cw,nextEntry and (sole and "OTHER QUEST   >"
                or shared and "SHARED FIELD WORK   >" or groupHere and "SAME CONTACT   >"
                or same and "ALSO AT THIS STOP   >" or "NEXT STOP   >") or "LAST STOP",
            nextEntry and (nextEntry.item.giver or nextEntry.place) or "Check for follow-ups",
            groupHere and not shared and ((1+#groupHere).." pickups before leaving")
                or nextEntry and ((nextEntry.item.actionable and "" or "Check: ")..nextEntry.item.name) or "Updates as offers change",nextEntry~=nil)
        self.alternate=alt
        -- Compare #2 is a plan teaser. Only split exact mixed offers; the
        -- explicit zone preview still reports every available pickup.
        local optionTag,optionBody
        if rank==1 and alt and alt.prospects and alt.pickupZero==0 and (alt.preferredCount or 0)>0
            and alt.preferredCount<alt.confirmed then
            local starts,reported,estimated,unknown,groups=AT.GetLevelingPartyPlanEvidence(alt)
            if starts+groups==alt.confirmed and groups>0 then
                optionTag=("COMPARE #2  /  %d GROUP OUTSIDE PLAN"):format(groups)
                optionBody=("%d in plan  /  %s"):format(starts,unknown>0 and (unknown.." XP unknown")
                    or reported>0 and (fmt(reported).." verified XP")
                    or estimated>0 and (fmt(estimated).." est. XP") or "XP not reported")
            end
        end
        card(self.option,2*cw+16,foot,width-2*cw-16,optionTag or alt and (rank==1 and "COMPARE   /   #2   >" or "RECOMMENDED   /   #1   >") or "ZONE OUTLOOK",
            alt and alt.name or (a.leads>0 and "Check recorded offers" or "No other ranked zones"),
            optionBody or alt and ("%d available  /  %s"):format(alt.confirmed,alt.confirmed==0 and "Scout only"
                or alt.pickupUnknown>0 and (alt.pickupUnknown.." XP unknown")
                or alt.verified>0 and (fmt(alt.verified).." verified XP")
                or alt.pickupEstimated>0 and (fmt(alt.pickupEstimated).." est. XP") or "XP not reported")
                or ("Level "..w.result.level.."   /   "..#zones.." ranked zone"),alt~=nil)
    end
    return desk
end

-- An optional in-session handoff from an exact outdoor pickup, or an opt-in
-- cohort signed to the same starter NPC. It owns no watch, route, or saved plan.
local function newExpeditionFollow(picker,frame,w,canvas,theme,desk,recheck)
    local run,opened,mapNote,reviewing,acceptedPreview
    local follow={}
    local accent={.48,.88,.78,1}
    local function onTaxi()
        return read(UnitOnTaxi,"player")==true
    end
    local function instancePause(snap)
        local inside=read(IsInInstance)
        if inside==true then return "Outdoor Follow paused","that you're back outside the instance" end
        local area=snap and snap.currentPlaceID
        if inside~=false or type(area)=="string" and area:match("^dungeon:") then
            -- The exit flag and native chart can arrive in either order.
            -- A lagging interior chart cannot resume outdoor controls.
            return "Waiting for outdoor confirmation","your outdoor location"
        end
    end
    local function showable()
        local snap=w.result
        return not onTaxi() and not instancePause(snap) and AT.db and AT.db.enabled and w:IsShown() and frame:IsShown() and picker:IsShown()
            and frame.areaMode=="leveling" and snap and id(snap.level) and id(snap.currentMap)
            and read(AT.GetLiveLevelGuideLevel)==snap.level
            and not (w.HasJourneyLocationChanged and w:HasJourneyLocationChanged())
    end
    local function faction()
        local f=read(UnitFactionGroup,"player")
        if f=="Alliance" or f=="Horde" then return f end
    end
    local watchControls,watchBag,watchFee,watchReward,watchFocus
    local seenFee
    local function readFee(qid)
        local Q=C_QuestLog
        if not (id(qid) and read(Q and Q.IsOnQuest,qid)==true)
            or read(Q and Q.IsFailed,qid)==true or read(Q and Q.IsQuestDisabledForSession,qid)==true then return end
        -- Nil is the game's currently selected quest. Only query the
        -- exact known held quest; no inferred or prerecorded fees.
        local requireCopper=read(Q and Q.GetRequiredMoney,qid)
        if not id(requireCopper) then return end
        local available=read(GetMoney)
        local known=type(available)=="number" and available>=0 and available<2^53 and available%1==0
        return {id=qid,amount=requireCopper,short=known and math.max(0,requireCopper-available) or nil}
    end
    local function sameFee(a,b)
        return a==b or a and b and a.id==b.id and a.amount==b.amount and a.short==b.short
    end
    local function moneyText(n)
        local g,s,c=math.floor(n/10000),math.floor(n/100)%100,n%100
        local coins={}
        if g>0 then coins[#coins+1]=g.."g" end
        if s>0 then coins[#coins+1]=s.."s" end
        if c>0 or #coins==0 then coins[#coins+1]=c.."c" end
        return table.concat(coins," ")
    end
    local function feeBlocks(fee,phase)
        return fee and fee.short and fee.short>0
            and (phase=="turn_in" or phase=="at_hand_in" or phase=="objectives_settled")
    end
    local function retireReading()
        follow.readingScope,follow.readingMember,follow.readingStage,follow.readingPhase,follow.readingChart=nil,nil,nil,nil,nil
        follow.scrollMax,follow.readMeasure=0,nil
        if follow.scrollUp then
            follow.scrollUp:Hide();follow.scrollDown:Hide();follow.scrollRail:Hide();follow.scrollThumb:Hide()
            follow.scrollHint:Hide()
        end
    end
    local previewPress={}
    local function cancelPassivePreviewInput()
        -- A queued release may outlive the visible drawer. Keep a
        -- cancellation marker only, never the old quest or character.
        if previewPress.map then previewPress.map=false end
        if previewPress.next then previewPress.next=false end
    end
    local function clear()
        cancelPassivePreviewInput()
        retireReading()
        run,opened,mapNote,reviewing,acceptedPreview=nil,nil,nil,nil,nil
        follow.mapProof,follow.mapMember,follow.nextLeg,follow.retryOffer=nil,nil,nil,nil
        if watchControls then watchControls(false) end
        if watchBag then watchBag(false) end
        if watchFee then watchFee(nil) end
        if watchReward then watchReward(nil) end
        if watchFocus then watchFocus(false) end
        follow.focusProof,follow.focusMember,follow.focusPress=nil,nil,nil
    end
    local function ownsCharacter()
        return run and AT.db and AT.db.enabled
            and run.owner==AT.char and run.guid==characterKey() and run.faction==faction()
    end
    local function ownsIdentity()
        return w:IsShown() and ownsCharacter()
    end
    local function ownsSession()
        return ownsIdentity() and frame:IsShown() and picker:IsShown() and frame.areaMode=="leveling"
    end
    local function owns()
        return ownsSession() and showable()
    end
    local function pauseRun(includeWithdrawn)
        if not (run and (run.phase=="held" or run.phase=="complete"
            or includeWithdrawn and not run.members and run.phase=="withdrawn") and ownsSession()) then return end
        -- A redraw can run before the queued zone/level census. Preserve
        -- the accepted intent, not the stale coordinates or next action.
        if onTaxi() then return "On a flight path","your location" end
        local waiting,context=instancePause(w.result)
        if waiting then return waiting,context end
        local level=read(AT.GetLiveLevelGuideLevel)
        if not id(level) or level>60 then return "Waiting for your level","your character level" end
        local snap=w.result
        if snap and snap.level~=level then
            return ("Updating for level %d"):format(level),"your character level"
        end
        if not (snap and id(snap.currentMap))
            or w.HasJourneyLocationChanged and w:HasJourneyLocationChanged() then
            return "Waiting for your location","your location"
        end
    end
    local function option(area,item,forecast)
        if not (area and area.prospects and item and item.actionable and item.action=="pick_up" and safeTitle(item.name)) then return end
        local src=area.sources[item.id]
        local q=src and src.quest
        local method=q and q.journeyOffers and q.journeyOffers[src.offerPlaceID]
        local p=q and q.levelingOfferPoints and q.levelingOfferPoints[src.offerPlaceID]
        if not (src and id(src.offerMap) and (forecast or src.offerMap==w.result.currentMap)
            and read(IsInInstance)==false) then return end
        if method=="map_offer" and item.giver and type(p)=="table" and p.map==src.offerMap
            and ordinary(p.x) and type(p.x)=="number" and p.x>0 and p.x<1
            and ordinary(p.y) and type(p.y)=="number" and p.y>0 and p.y<1 then return src end
        if src.offerMap==w.result.currentMap and (method=="gossip" or method=="greeting" or method=="detail")
            and safeTitle(q.journeyLiveOfferActor) then return src end
    end
    local function position(obj,parent,x,y,ww,hh)
        obj:ClearAllPoints();obj:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
        obj:SetSize(ww,hh)
    end
    local function closeSheet()
        opened,mapNote=nil,nil;follow:Render()
    end
    local sheet=CreateFrame("Frame",nil,picker)
    follow.sheet=sheet
    local watching
    watchControls=function(enabled)
        if watching==enabled then return end
        watching=enabled
        for _,event in ipairs({"PLAYER_CONTROL_LOST","PLAYER_CONTROL_GAINED"}) do
            if enabled then read(sheet.RegisterEvent,sheet,event)
            else read(sheet.UnregisterEvent,sheet,event) end
        end
    end
    local watchingBag
    watchBag=function(enabled)
        if watchingBag==enabled then return end
        watchingBag=enabled
        local f=enabled and sheet.RegisterEvent or sheet.UnregisterEvent
        read(f,sheet,"BAG_UPDATE_DELAYED")
    end
    watchFee=function(fee)
        local had=seenFee~=nil
        seenFee=fee
        if had~=(fee~=nil) then read(fee and sheet.RegisterEvent or sheet.UnregisterEvent,sheet,"PLAYER_MONEY") end
    end
    local watchingFocus
    watchFocus=function(enabled)
        if watchingFocus==enabled then return end
        watchingFocus=enabled
        local fn=enabled and sheet.RegisterEvent or sheet.UnregisterEvent
        for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do read(fn,sheet,event) end
    end
    sheet:SetScript("OnHide",function()
        cancelPassivePreviewInput()
        retireReading()
        watchBag(false);watchFee(nil);watchFocus(false)
        follow.focusProof,follow.focusMember,follow.focusPress=nil,nil,nil
        if follow.focus then follow.focus:Hide() end
        if watchReward then watchReward(nil) end
    end)
    sheet:SetScript("OnEvent",function(_,event)
        if not (follow.Render and ownsSession()) then return end
        if watchingBag and event=="BAG_UPDATE_DELAYED" and sheet:IsShown() then
            -- A visible landmark hint can depend on an owned item. Repaint
            -- this exact scoped drawer, not the catalog or a guide census.
            follow:Render()
        elseif event=="PLAYER_MONEY" and seenFee and sheet:IsShown() and owns() then
            -- The display only changes when this exact cost or shortfall
            -- changes; already-affordable coin updates need no redraw.
            if not sameFee(seenFee,readFee(seenFee.id)) then follow:Render() end
        elseif watchingFocus and (event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED") and sheet:IsShown() then
            follow:Render()
        elseif watching and (event=="PLAYER_CONTROL_LOST" or event=="PLAYER_CONTROL_GAINED") then
            follow:Render()
        end
    end)
    sheet:SetFrameLevel(picker:GetFrameLevel()+36)
    sheet:EnableMouse(true)
    theme.fill(sheet,"BACKGROUND",{.064,.09,.097,1}):SetAllPoints()
    follow.phase=theme.label(sheet,"GameFontHighlight","",accent)
    follow.title=theme.label(sheet,"GameFontNormalLarge","")
    follow.title:SetWordWrap(true)
    follow.stopProgress=theme.label(sheet,"GameFontHighlightSmall","",accent)
    follow.stopProgress:SetWordWrap(false)
    follow.stopProgress:Hide()
    follow.mapNote=theme.label(sheet,"GameFontHighlightSmall","",accent)
    follow.mapNote:SetWordWrap(false)
    follow.close=theme.button(sheet,"Back to plan",103,24,0,0,function()
        if sheet:IsShown() then closeSheet() end
    end)
    follow.stop=theme.button(sheet,"Stop following",108,24,0,0,function()
        if not sheet:IsShown() then return end
        local chapter=run and run.chapter
        clear()
        if chapter then desk:StopChapter(chapter);frame:Update()
        else follow:Render() end
    end)
    follow.scroll=CreateFrame("ScrollFrame",nil,sheet)
    follow.scroll:EnableMouse(true)
    local content=CreateFrame("Frame",nil,follow.scroll)
    content:SetPoint("TOPLEFT",follow.scroll,"TOPLEFT")
    follow.scroll:SetScrollChild(content)
    follow.body=theme.label(content,"GameFontHighlight","")
    follow.body:SetPoint("TOPLEFT",content,"TOPLEFT")
    follow.body:SetWordWrap(true)
    if follow.body.SetJustifyV then follow.body:SetJustifyV("TOP") end
    follow.scrollHint=theme.label(sheet,"GameFontHighlightSmall","",accent)
    follow.scrollHint:SetJustifyH("RIGHT")
    follow.scrollRail=theme.fill(sheet,"BORDER",{.20,.30,.28,1})
    follow.scrollThumb=theme.fill(sheet,"ARTWORK",{.48,.85,.72,1})
    function follow:PaintReadingMeter(offset)
        local range=self.scrollMax or 0
        if range<=0 or not self.readRailH then return end
        local frac=math.max(0,math.min(1,offset/range))
        local rail=self.readRailH
        local thumb=math.min(rail,math.max(13,rail*rail/(rail+range)))
        position(self.scrollThumb,sheet,self.readRailX,self.readRailY+(rail-thumb)*frac,5,thumb)
        self.scrollHint:SetText(frac==0 and "Scroll for more" or frac>=.999 and "End of details"
            or ("Reading %d%%"):format(math.floor(frac*100+.5)))
        self.scrollUp:SetShown(frac>0)
        self.scrollDown:SetShown(frac<1)
    end
    function follow:SetReadingOffset(value)
        if not ordinary(value) or type(value)~="number" or value~=value then return end
        local offset=math.min(self.scrollMax or 0,math.max(0,value))
        if self.scroll:GetVerticalScroll()~=offset then self.scroll:SetVerticalScroll(offset) end
        self:PaintReadingMeter(offset)
    end
    follow.scroll:SetScript("OnVerticalScroll",function(_,value)
        if ordinary(value) and type(value)=="number" and value==value then follow:PaintReadingMeter(value) end
    end)
    local function readPage(delta,b)
        if b:IsShown() and sheet:IsShown() and opened==run and owns() then
            follow:SetReadingOffset(follow.scroll:GetVerticalScroll()+delta*math.max(38,follow.scroll:GetHeight()-22))
        end
    end
    follow.scrollUp=theme.button(sheet,"^",22,20,0,0,function(b) readPage(-1,b) end)
    follow.scrollDown=theme.button(sheet,"v",22,20,0,0,function(b) readPage(1,b) end)
    if desk.StyleAction then
        desk.StyleAction(follow.scrollUp,false);desk.StyleAction(follow.scrollDown,false)
    end
    if theme.wheel then
        theme.wheel(follow.scroll,function(self,delta)
            if sheet:IsShown() and opened==run and owns() then
                follow:SetReadingOffset(self:GetVerticalScroll()-delta*40)
            end
        end)
    end
    retireReading()
    local function trackedRecord(qid,previouslyObserved)
        local snap=w.result
        if not snap or type(snap.listedQuestIDs)~="table" or snap.listedQuestIDs[qid]~=true
            or snap.hiddenQuestIDs and snap.hiddenQuestIDs[qid]
            or not previouslyObserved and read(C_QuestLog and C_QuestLog.IsOnQuest,qid)~=true then return end
        for _,place in ipairs(snap.places or {}) do
            if place.kind=="zone" then
                for _,q in ipairs(place.quests or {}) do
                    if q.id==qid and q.held and q.confirmed then return q end
                end
            end
        end
    end
    local observedReward,rewardHook
    local dialogScenes,hookedPanes={},{}
    local function currentDialogScene(qid,kind)
        local pane=kind=="reward" and _G.QuestFrameRewardPanel or kind=="progress" and _G.QuestFrameProgressPanel
        if read(pane and pane.IsVisible,pane)~=true then dialogScenes[kind]=nil;return false end
        if read(GetQuestID)~=qid then return false end
        local snap=w.result
        local map=read(C_Map and C_Map.GetBestMapForUnit,"player")
        local who=characterKey()
        if not (snap and id(snap.currentMap) and id(map) and who) then return false end
        local r=dialogScenes[kind]
        if r and r.pane==pane and r.id==qid
            and (r.retired or r.map~=map or r.zone~=snap.currentMap or r.who~=who or r.owner~=AT.char) then
            r.retired=true
            return false
        end
        if not r or r.pane~=pane or r.id~=qid then
            dialogScenes[kind]={pane=pane,id=qid,map=map,zone=snap.currentMap,who=who,owner=AT.char}
        end
        if hookedPanes[kind]~=pane and type(pane.HookScript)=="function" then
            if pcall(pane.HookScript,pane,"OnHide",function()
                dialogScenes[kind]=nil
                if kind=="reward" then observedReward=nil end
            end) then hookedPanes[kind]=pane end
        end
        return true
    end
    watchReward=function(q,choice)
        observedReward=q and choice and {id=q.id,state=choice} or nil
        if not observedReward or rewardHook or type(hooksecurefunc)~="function"
            or type(_G.QuestInfoItem_OnClick)~="function" then return end
        rewardHook=pcall(hooksecurefunc,"QuestInfoItem_OnClick",function(button)
            local r=observedReward
            if not (r and sheet:IsShown() and owns() and ordinary(button) and type(button)=="table"
                and ordinary(button.type) and button.type=="choice" and read(button.IsVisible,button)==true
                and read(button.GetParent,button)==_G.QuestInfoRewardsFrame) then return end
            local qid=button.questID
            if not ordinary(qid) or qid~=nil and qid~=r.id then return end
            local q=trackedRecord(r.id)
            local _,_,now=read(AT.GetLevelGuideFollowHandInDialog,q,w.result,currentDialogScene(r.id,"reward"))
            if now~=r.state then follow:Render() end
        end)
    end
    local function acceptedPreviewReady()
        local pending,snap=acceptedPreview,w.result
        if not pending then return end
        local Q=C_QuestLog
        local qid=pending.item.id
        if pending.owner~=AT.char or pending.guid~=characterKey() or pending.faction~=faction()
            or snap.currentMap~=pending.map or snap.completed and snap.completed[qid]==true
            or read(Q and Q.IsQuestDisabledForSession,qid)==true
            or pending.seen and read(Q and Q.IsOnQuest,qid)==false then
            acceptedPreview=nil
            return
        end
        -- A receipt may precede a readable log record. Don't suggest
        -- following it until the census and the real log confirm the hold.
        if trackedRecord(qid) then
            pending.seen=true
            return pending
        end
    end
    local function readMember(member)
        if member.phase=="complete" then return "Turned in","Quest turned in. The Level Guide is ready to suggest the next pickup." end
        local qid=member.item.id
        local Q=C_QuestLog
        if read(Q and Q.IsQuestDisabledForSession,qid)==true then
            return "Unavailable","The game has disabled this quest for the current session."
        end
        local q=trackedRecord(qid)
        if not q then return "Waiting for the quest log","The pickup was recorded. The game has not confirmed a readable quest-log entry yet." end
        if q.journeyFailed or read(Q and Q.IsFailed,qid)==true then return "Quest failed","Check the in-game quest log for retry instructions." end
        local delay,requirement=read(AT.GetLevelGuideCentaurPayoutDelay,qid)
        local nativeReady=read(Q and Q.ReadyForTurnIn,qid)
        if delay and (q.status=="Turn in" or nativeReady==true or nativeReady==1) then
            return "Reputation before hand-in",requirement,nil,q,true
        end
        local progressScene=currentDialogScene(qid,"progress")
        local actor,dialog,choice=read(AT.GetLevelGuideFollowHandInDialog,q,w.result,currentDialogScene(qid,"reward"))
        -- Progress certification has the same owner/chart boundary as
        -- rewards. A lingering stock widget cannot claim a new chart.
        if dialog=="progress" and not progressScene then actor,dialog=nil,nil end
        actor=safeTitle(actor)
        if actor and (dialog=="reward" or dialog=="progress") then
            local stage=choice=="choose" and "Choose a reward" or choice=="selected" and "Reward selected" or "At the hand-in"
            local nextStep=choice=="choose" and "Choose one of the rewards in the open quest panel, then complete the quest."
                or choice=="selected" and "Finish turning in the quest in the open panel when you're ready."
                or dialog=="reward" and "Review the open reward panel to finish turning this in."
                or "Continue through the open quest dialog to finish turning this in."
            return stage,("You're speaking with %s. %s"):format(actor,nextStep),"at_hand_in",q,true,nil,nil,actor,choice
        end
        local blocked,missing,watchItems=read(AT.GetLevelGuideFollowBlockedProgress,q,w.result,progressScene)
        blocked=safeTitle(blocked)
        if blocked then
            local lines={}
            for _,data in ipairs(type(missing)=="table" and missing or {}) do
                local item=safeTitle(data.name)
                if item then lines[#lines+1]=("%s   %d/%d  (%d missing)"):format(item,data.have,data.required,data.required-data.have) end
            end
            local instruction=#lines>0 and ("Bring the remaining items to "..blocked.." before handing in.\n\n"..table.concat(lines,"\n"))
                or ("You're with "..blocked..", but this quest cannot be turned in yet. Check the requirements in the open quest panel.")
            return #lines>0 and "Items still needed" or "Requirements not met",instruction,"at_requirements",q,true,watchItems
        end
        local rows=read(Q and Q.GetQuestObjectives,qid)
        local native=read(Q and Q.ReadyForTurnIn,qid)
        local explore=(native==false or native==0) and read(AT.GetHeldLevelGuideExploration,qid,rows)
        if explore and #explore.pending>0 then
            local entries={}
            for _,text in ipairs(explore.pending) do entries[#entries+1]=text end
            if explore.mixed then
                local others={}
                for i,o in ipairs(rows) do
                    if not explore.known[i] and type(o)=="table" and ordinary(o) then
                        local line=safeTitle(o.text)
                        if line and line:find("%S") then others[#others+1]=line end
                    end
                end
                entries[#entries+1]=#others>0 and ("Other objectives\n"..table.concat(others,"\n"))
                    or "Check your other objectives in the quest log."
            end
            -- A hint for a known trigger is not a route to the giver or
            -- hand-in, nor a new marker. Wait for native progress.
            local stage=qid==92009 and "Delivery still needed" or "Exploration still needed"
            return stage,table.concat(entries,"\n\n"),nil,q,true
        elseif explore and explore.completed==explore.total then
            return "Exploration registered","Wait for the game to confirm the quest can be turned in.",nil,q,true
        end
        local lines,incomplete={},q.journeyLiveIncomplete==true
        local remaining,doneRows,exactSet
        if type(rows)=="table" then
            local n=#rows
            exactSet=n>0 and n<=12
            if exactSet then
                -- The built-in array must be dense. Extra/sparse keys
                -- can't prove that every reported objective finished.
                local seen=0
                for k in pairs(rows) do
                    seen=seen+1
                    if seen>12 or not id(k) or k>n then exactSet=false;break end
                end
                exactSet=exactSet and seen==n
                if exactSet then remaining,doneRows={},{} end
            end
            -- Only read this exact quest. Native text is display-only, never
            -- interpreted as evidence of a target, point, path or action.
            for i=1,math.min(#rows,12) do
                local o=rows[i]
                if ordinary(o) and type(o)=="table" then
                    local text=safeTitle(o.text)
                    if text and not text:find("%S") then text=nil end
                    local have,need,done=o.numFulfilled,o.numRequired,o.finished
                    local exact=ordinary(have) and type(have)=="number" and have>=0 and have%1==0
                        and id(need) and have<=need
                    if exact and have<need or ordinary(done) and done==false then incomplete=true end
                    local line=text
                    if exact then
                        -- The native localized line may already have its count.
                        local count=("%d/%d"):format(have,need)
                        line=text and text:find("%f[%d]"..count.."%f[%D]") and text
                            or (text or ("Objective %d"):format(i)).."   "..count
                    end
                    if line then lines[#lines+1]=line end
                    if exactSet then
                        local k=o.type
                        -- Only ordinary kill/collect counters corroborated
                        -- by their explicit finished bit. No conclusions
                        -- about scripted, hidden, or contradictory goals.
                        if exact and ordinary(k) and (k=="monster" or k=="item") and ordinary(done)
                            and type(done)=="boolean" and done==(have==need) then
                            local out=done and doneRows or remaining
                            out[#out+1]=line
                        else exactSet=false end
                    end
                else exactSet=false end
            end
            if #rows>12 then
                incomplete=true
                lines[#lines+1]="Open the in-game quest log to check remaining objectives."
            end
        end
        local ready=read(Q and Q.ReadyForTurnIn,qid)
        if not incomplete and (ready==true or ready==1) then
            local _,actor=read(AT.GetLevelGuideReadyHandoff,q,w.result.currentMap,w.result,true)
            actor=safeTitle(actor)
            lines[#lines+1]=actor and ("Return to "..actor.." to turn it in.") or "Check the in-game quest log for the hand-in recipient."
            return "Ready to turn in",table.concat(lines,"\n\n"),"turn_in",q
        end
        -- Consume one text result from the existing exact native phase
        -- or landmark resolver. Their optional item/spell outputs are for
        -- Rank Quest and are never carried into this passive Guide drawer.
        if q.status=="In log" and ready~=true and ready~=1 and type(rows)=="table" then
            local conversations=read(AT.GetHeldDiscoveryGroupProgress,qid,rows)
            if conversations then
                local count=("%d of %d conversations complete"):format(conversations.done,conversations.total)
                if #conversations.remaining==0 then
                    -- No active conversation or objective map remains,
                    -- but only the game may confirm readiness or payment.
                    return "Conversations complete",count..". Waiting for the game to confirm the hand-in.",nil,q,true
                end
                return "Speak to these contacts",("In %s  /  %s\n\n%s"):format(conversations.area,count,
                    table.concat(conversations.remaining,"\n")),"objectives",q,true
            end
            local action=safeTitle(read(AT.GetRankQuestHeldItemStep,qid,rows))
            local landmark=not action and safeTitle(read(AT.GetRankQuestHeldLandmark,qid,rows))
            if action or landmark then
                local progress=#lines>0 and ("\n\nCurrent progress\n"..table.concat(lines,"\n")) or ""
                return "Next action",(action or landmark)..progress,"objectives",q,true,not not landmark
            end
        end
        if exactSet and not incomplete and #remaining==0 and #doneRows>0 then
            -- Finished counters are not readiness or a payout receipt.
            -- An objective chart for a finished set is no longer a next step.
            local n=#doneRows
            return "Objectives complete",("%d of %d reported objectives complete. Waiting for the game to confirm the hand-in.\n\n%s")
                :format(n,n,table.concat(doneRows,"\n")),"objectives_settled",q,true,nil,table.concat(doneRows,"\n")
        end
        local direction=q.status=="In log" and (ready==false or ready==0)
            and safeTitle(read(AT.GetLevelGuideNextFieldDirection,q,rows))
        local heading=direction and "Next field action" or "In progress"
        local introduction=direction and direction.."\n\n" or ""
        if exactSet and #remaining>0 and #doneRows>0 then
            return heading,introduction.."Still to do\n"..table.concat(remaining,"\n")
                .."\n\nCompleted objectives\n"..table.concat(doneRows,"\n"),"objectives",q,true
        end
        if direction then
            local detail=#lines>0 and ("Current progress\n"..table.concat(lines,"\n")) or ""
            return heading,detail~="" and introduction..detail or direction,"objectives",q,true
        end
        if #lines==0 and q.status=="In log" and ready~=true and ready~=1 then
            local brief=safeTitle(read(AT.GetLevelGuideHeldRecordedBrief,q))
            if brief then
                return "Recorded objective",brief.."\n\nCurrent progress is unavailable.",nil,q,true
            end
        end
        return "In progress",#lines>0 and table.concat(lines,"\n\n")
            or "Open this quest in the in-game quest log for its objectives. Live counts are unavailable.","objectives",q
    end
    local function status(member)
        local stage,body,phase,q,action,bagHint,done,actor,reward=readMember(member)
        local fee=q and readFee(q.id)
        if feeBlocks(fee,phase) then
            stage="Quest fee needed"
            body=phase=="at_hand_in" and ("You're with %s. Cover the fee before finishing in the open quest panel."):format(actor)
                or phase=="objectives_settled" and ("The reported objectives are complete. Cover the fee before handing in.\n\n"..done)
                or "Cover the fee before handing in this quest."
        end
        return stage,body,phase,q,action,bagHint,fee,reward
    end
    local function mapProof(q,phase)
        if q and phase and phase~="at_hand_in" and phase~="at_requirements" then
            local settled=phase=="objectives_settled"
            local nativePhase=settled and "objectives" or phase
            local terrain=read(AT.GetLevelingFollowTerrainStep,q,nativePhase,w.result)
                or read(AT.GetLevelGuideFollowLoreStep,q,nativePhase,w.result)
            -- A specialist can still explain the state (e.g. collected
            -- cave gear). A finished objective never lends a map action.
            if terrain then return not settled and terrain.preview or nil,terrain end
            if not settled then return read(AT.GetLevelGuideFollowHeldMapProof,q,nativePhase,w.result) end
        end
    end
    local function sameMap(a,b)
        return a and b and a.id==b.id and a.phase==b.phase and a.map==b.map and a.actor==b.actor
            and a.x==b.x and a.y==b.y and a.terrain==b.terrain
    end
    -- Stock map POIs carry exact chart coordinates but no NPC name. For
    -- this opt-in Follow stop only, a matching visible NPC conversation
    -- can independently bind the stock offer to its recorded creature.
    local function currentStockGossip()
        local snap,Q=w.result,C_QuestLog
        local stamp=snap and snap.levelingOfferIdentity
        local map=read(C_Map and C_Map.GetBestMapForUnit,"player")
        local who,side=characterKey(),faction()
        local pane,api=_G.GossipFrame,C_GossipInfo
        if not (stamp and id(map) and who and side and stamp.owner==AT.char and stamp.guid==who
            and stamp.faction==side and stamp.level==snap.level and stamp.level==read(AT.GetLiveLevelGuideLevel)
            and snap.rawPlayerMap==map and snap.currentMap==map and stamp.rawMapID==map
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false and Q
            and read(pane and pane.IsVisible,pane)==true and read(UnitExists,"npc")==true
            and read(UnitIsPlayer,"npc")==false) then return end
        local version,build=read(GetBuildInfo)
        build=tonumber(build)
        local loc=read(GetLocale)
        if version~="1.60.1" or not (build==71139 or build==71309 or build==71346)
            or not (loc=="enUS" or loc=="enGB") then return end
        local actor,guid=safeTitle(read(UnitName,"npc")),read(UnitGUID,"npc")
        local npc=type(guid)=="string" and #guid<=96 and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))
        if not (actor and id(npc)) then return end
        local rows=read(api and api.GetAvailableQuests)
        if not (type(rows)=="table" and #rows>=1 and #rows<=24) then return end
        local available,seen={},{}
        for i=1,#rows do
            local row=rows[i]
            if ordinary(row) and type(row)=="table" and id(row.questID) then
                local qid=row.questID
                local title=safeTitle(row.title)
                if seen[qid] or not (title and ordinary(row.isTrivial) and row.isTrivial==false
                    and ordinary(row.isIgnored) and row.isIgnored==false) then available[qid]=nil
                else available[qid]=title end
                seen[qid]=true
            end
        end
        if read(UnitGUID,"npc")~=guid or read(pane.IsVisible,pane)~=true then return end
        return {map=map,actor=actor,npc=npc,spawn=guid,available=available,faction=side}
    end
    local function stockDetailAcceptance(scope,qid)
        local snap,pane=w.result,_G.QuestFrameDetailPanel
        local raw=read(C_Map and C_Map.GetBestMapForUnit,"player")
        local Q=C_QuestLog
        -- Opening a quest detail closes Gossip; the matching visible
        -- detail for this bound spawn plus the real acceptance may carry
        -- the explicit stop intent, never the suddenly missing list.
        return snap and raw==scope.map and snap.currentMap==raw and snap.rawPlayerMap==raw
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
            and read(AT.GetLiveLevelGuideLevel)==snap.level and read(pane and pane.IsVisible,pane)==true
            and read(GetQuestID)==qid and read(UnitExists,"questnpc")==true and read(UnitIsPlayer,"questnpc")==false
            and read(UnitGUID,"questnpc")==scope.stockGossip and read(UnitName,"questnpc")==scope.contact.actor
            and read(Q and Q.IsOnQuest,qid)==true and read(Q and Q.IsQuestDisabledForSession,qid)==false
    end
    local function stockGossipContact(area,item,scene)
        local Q=C_QuestLog
        local function valid(v) return ordinary(v) and type(v)=="number" and v>0 and v<1 end
        local src=scene and item and item.actionable and item.action=="pick_up" and not item.partyDeferred
            and scene.available[item.id]==item.name and area.sources[item.id]
        local q=src and src.quest
        local place=src and src.offerPlaceID
        local point=q and q.levelingOfferPoints and q.levelingOfferPoints[place]
        if not (point and q.confirmed and not q.held and not q.locked and q.eligible==true
            and q.journeyOffers and q.journeyOffers[place]=="gossip" and src.offerMap==scene.map
            and item.giver==scene.actor and point.catalogActor==scene.actor and point.catalogEntity==scene.npc
            and q.journeyLiveOfferActor==scene.actor and q.journeyLiveOfferEntity==scene.npc
            and point.stockAnonymous==true and point.map==scene.map and valid(point.x) and valid(point.y)
            and read(Q and Q.IsOnQuest,item.id)==false and read(Q and Q.IsQuestFlaggedCompleted,item.id)==false
            and read(Q and Q.IsQuestDisabledForSession,item.id)==false) then return end
        local actor,npc=read(AT.MatchLevelGuideMapOfferContact,item.id,scene.map,point.x,point.y,
            scene.faction=="Alliance" and 1 or 2)
        if actor==scene.actor and npc==scene.npc then
            return {map=scene.map,x=point.x,y=point.y,npc=npc,actor=actor,faction=scene.faction}
        end
    end
    local function signedOffer(scope,member,contact,gossipScene)
        local snap=w.result
        local placeID=member.placeID
        local qid=member.item.id
        if snap.currentMap~=scope.map or read(C_QuestLog and C_QuestLog.IsOnQuest,qid)~=false
            or snap.completed and snap.completed[qid]==true
            or read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,qid)==true then return end
        for _,p in ipairs(snap.places or {}) do
            if p.id==scope.area.id and p.kind=="zone" then
                for _,q in ipairs(p.quests or {}) do
                    if q.id==qid and not q.held and q.confirmed and q.status=="Pick up" and q.fits
                        and not q.lowXP and not q.locked and not q.journeyUnavailable and not q.journeyUnlistedBag
                        and not q.journeyCarriedStartItem then
                        local advice=q.levelingGroupAdvice
                        if advice==true or id(advice) and advice>(id(snap.size) and snap.size or 1) then return end
                        local observed=facts(qid,{q=q,place=p},snap,true)
                        if observed.turnedIn==false and observed.held==false and observed.eligible==true then
                            local a={sources={[qid]={quest=q,offerPlaceID=placeID,offerMap=scope.map}}}
                            if scope.stockGossip then
                                if gossipScene and gossipScene.spawn==scope.stockGossip then
                                    return sameContact(scope.contact,stockGossipContact(a,member.item,gossipScene)),"gossip"
                                end
                                return
                            end
                            return sameContact(contact or scope.contact,pickupContact(a,member.item,snap.currentMap)),
                                q.journeyOffers and q.journeyOffers[placeID]
                        end
                    end
                end
            end
        end
    end
    local function rememberSingleStart(intent,area,item,source)
        local contact=pickupContact(area,item,source.offerMap)
        if contact then
            intent.originLeg={item=item,placeID=source.offerPlaceID,contact=contact}
        end
    end
    local function waitingForReoffer()
        return run and run.phase=="withdrawn" and not run.members and not run.quickOutcome and run.originLeg and ownsSession()
    end
    local function reoffer(scope)
        if not (run==scope and waitingForReoffer() and owns()
            and w.result.currentMap==scope.map and id(questlogSlots(C_QuestLog,w.result))) then return end
        local qid=scope.item.id
        local Q=C_QuestLog
        if read(Q and Q.IsQuestFlaggedCompleted,qid)~=false
            or read(Q and Q.IsRepeatableQuest,qid)==true or read(AT.IsLevelGuideActiveRepeat,qid)==true
            or AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[qid]==true then return end
        local leg=scope.originLeg
        local same,method=signedOffer(scope,leg,leg.contact)
        -- A ready quest's removal can be the first half of a payout.
        -- A map POI by itself cannot settle that ambiguity.
        if same and (not scope.needDialogReoffer or method=="gossip" or method=="greeting" or method=="detail") then return leg end
    end
    local function pickupRange(scope)
        -- Only the signed same-chart stop can influence this priority.
        -- Straight-line proximity is a UI cue, never a route or NPC range.
        local c,snap=scope.contact,w.result
        if not c or not snap or c.map~=snap.currentMap or c.map~=scope.map then return end
        local p=currentRankingPosition(c.map)
        if not p then return end
        local d=((p.x-c.x)*p.w)^2+((p.y-c.y)*p.h)^2
        local threshold=scope.pickupRange=="away" and 120 or 180
        return d>=threshold^2 and "away" or "near"
    end
    local function visit(scope,pendingOnly)
        if scope==nil or not scope.members then return end
        local here=w.result.currentMap
        local slots=questlogSlots(C_QuestLog,w.result)
        local best,bestScore,picked,paid,skipped=nil,0,0,0,0
        local siblings=not pendingOnly and {}
        local inspected
        local ranged,awayPickups=false,0
        local stockScene
        if scope.stockGossip then
            for _,m in ipairs(scope.members) do
                if m.phase=="armed" then stockScene=currentStockGossip();break end
            end
        end
        local function keep(m,score,stage,body,phase,q,proof,terrain,bagHint,fee,reward)
            local entry={member=m,stage=stage,body=body,phase=phase,q=q,proof=proof,terrain=terrain,bagHint=bagHint,
                fee=fee,reward=reward}
            if score>bestScore then best,bestScore=entry,score end
            if siblings and q and phase then
                -- Only already accepted, still-readable statuses. Missing
                -- objective map proof remains missing when inspected.
                siblings[#siblings+1]=entry
                if m.item.id==scope.memberReview then inspected=#siblings end
            end
        end
        for _,m in ipairs(scope.members) do
            if m.phase=="complete" then picked,paid=picked+1,paid+1
            elseif m.phase=="withdrawn" then picked,skipped=picked+1,skipped+1
            elseif m.phase=="retired" then skipped=skipped+1
            elseif m.phase=="held" then
                picked=picked+1
                if not pendingOnly then
                    local stage,body,phase,q,liveAction,bagHint,fee,reward=status(m)
                    local proof,terrain=mapProof(q,phase)
                    local recipient=proof and phase=="turn_in" and safeTitle(proof.actor)
                    if recipient then
                        body=feeBlocks(fee,phase) and (body.."\n\nRecipient: "..recipient..".")
                            or ("Hand in this quest to "..recipient..".")
                    elseif phase=="objectives" and not liveAction then
                        local brief=safeTitle(read(AT.GetLevelingFieldGoal,m.item.id))
                        if brief then body=brief.."\n\n"..body end
                    end
                    local localProof=proof and proof.map==here
                    local score=(phase=="at_hand_in" or phase=="at_requirements") and 95
                        or feeBlocks(fee,phase) and 10
                        or phase=="turn_in" and (localProof and 70 or proof and 50 or 30)
                        or phase=="objectives" and (localProof and 60 or proof and 40 or 20) or 10
                    keep(m,score,stage,body,phase,q,proof,terrain,bagHint,fee,reward)
                end
            else
                local Q=C_QuestLog
                local held=read(Q and Q.IsOnQuest,m.item.id)
                local retired=read(Q and Q.IsQuestDisabledForSession,m.item.id)==true
                    or w.result.completed and w.result.completed[m.item.id]==true
                if retired then
                    m.available=nil
                    skipped=skipped+1
                elseif signedOffer(scope,m,nil,stockScene) then
                    m.available=true
                    if slots and slots>0 then
                        if not ranged then
                            scope.pickupRangeRead=pickupRange(scope)
                            -- Missing coordinates cannot establish a visit
                            -- or reversal; keep the last same-chart order.
                            scope.pickupRange=scope.pickupRangeRead or scope.pickupRange
                            ranged=true
                        end
                        local actor=scope.contact.actor
                        if scope.pickupRange=="away" then
                            awayPickups=awayPickups+1
                            if scope.pickupRangeRead then
                                keep(m,7,"Return for pickup","When you're ready, return to "..actor.." to accept this quest.")
                            else
                                keep(m,7,"Pickup available","Talk to "..actor.." to accept this quest.")
                            end
                        else
                            keep(m,80,"Next pickup","Talk to "..actor.." to accept this quest"
                                ..(scope.pickupRangeRead=="near" and " before leaving the stop." or "."))
                        end
                    else
                        keep(m,8,"Pickup waiting",slots==0 and "Free a quest slot before picking up this quest."
                            or "Quest-log space is unknown. Check it before picking up this quest.")
                    end
                elseif held~=true or here~=scope.map then m.available=nil end
            end
        end
        if not pendingOnly then
            scope.pickupRangeRelevant=ranged
            if not ranged then scope.pickupRange,scope.pickupRangeRead=nil,nil end
        end
        return inspected and siblings[inspected] or best,picked,paid,skipped,siblings,inspected,awayPickups
    end
    local function hideSiblings()
        follow.siblingChoice=nil
        follow.siblingNext:Hide();follow.siblingAuto:Hide();follow.siblingLabel:Hide()
    end
    local function nextSibling(rows,from)
        if not rows or #rows<2 then return end
        for i,step in ipairs(rows) do
            if step.member==from then return rows[i%#rows+1].member end
        end
        return rows[1].member
    end
    local function mayInspect(button)
        return button:IsShown() and sheet:IsShown() and run and opened==run and run.members and owns()
    end
    follow.siblingLabel=theme.label(sheet,"GameFontHighlightSmall","",accent)
    follow.siblingLabel:SetWordWrap(false)
    follow.siblingNext=theme.button(sheet,"Next quest",90,22,0,0,function(b)
        if not mayInspect(b) then return end
        local shown=follow.siblingChoice
        local now,_,_,_,rows=visit(run)
        local next=now and nextSibling(rows,now.member)
        -- It is a display-only choice. Re-read the exact scoped native
        -- statuses, and never substitute another member under a stale click.
        if not (shown and now and shown.from==now.member and shown.to==next and next) then
            mapNote="Quest choices changed. Review the updated order."
        else
            run.memberReview,mapNote=next.item.id,nil
        end
        follow:Render()
    end)
    follow.siblingAuto=theme.button(sheet,"Auto order",92,22,0,0,function(b)
        if not mayInspect(b) or not run.memberReview then return end
        run.memberReview,mapNote=nil,nil
        follow:Render()
    end)
    if desk.StyleAction then
        desk.StyleAction(follow.siblingNext,true)
        desk.StyleAction(follow.siblingAuto,false)
    end
    hideSiblings()
    local function advanceStatus(stop)
        if not stop then return end
        if not stop.members then return stop.phase=="complete" and "paid" or nil end
        local paid,removed=0,0
        local Q=C_QuestLog
        for _,m in ipairs(stop.members) do
            if m.phase=="complete" then paid=paid+1
            elseif m.phase=="withdrawn" then
                local qid=m.item.id
                local ready=read(Q and Q.ReadyForTurnIn,qid)
                -- QUEST_REMOVED alone can arrive before a payout. Only
                -- allow a passive move past an exact, still unheld removal.
                if read(Q and Q.IsOnQuest,qid)~=false or read(Q and Q.IsQuestFlaggedCompleted,qid)~=false
                    or read(Q and Q.IsRepeatableQuest,qid)==true or read(AT.IsLevelGuideActiveRepeat,qid)==true
                    or ready==true or ready==1 then return end
                removed=removed+1
            else return end -- armed, active, or retired by closing the guide
        end
        if paid==#stop.members then return "paid" end
        if stop.roadbook and paid>0 and paid+removed==#stop.members then return "partial",removed end
    end
    local function nextLeg(scope,settled)
        local snap=w.result
        if not (scope and scope.roadbook and settled and snap.currentMap==scope.map
            and read(IsInInstance)==false and id(questlogSlots(C_QuestLog,snap))) then return end
        for _,leg in ipairs(scope.roadbook) do
            if signedOffer(scope,leg,leg.contact) then return leg end
        end
    end
    local function rawPreviewChart()
        local m=read(C_Map and C_Map.GetBestMapForUnit,"player")
        if id(m) then return m end
    end
    local function pressedPreview(action,b,button)
        if button~="LeftButton" then return end
        previewPress[action]=false
        if not (run and opened==run and owns() and b:IsShown() and sheet:IsShown()) then return end
        local proof=action=="map" and follow.mapProof or action=="next" and follow.nextLeg
        local member=action=="map" and follow.mapMember or action=="next" and follow.nextState
        if proof and member then
            previewPress[action]={proof=proof,member=member,scope=run,chart=w.result.currentMap,raw=rawPreviewChart()}
        end
    end
    local function releasedPreview(action)
        local press=previewPress[action]
        previewPress[action]=nil
        return press
    end
    local function samePreviewScene(press,scope)
        return press and press.scope==scope and press.chart==w.result.currentMap and press.raw==rawPreviewChart()
    end
    local function reviewChangedPreview(note)
        if run and opened==run and owns() and sheet:IsShown() then
            mapNote=note
            follow:Render()
        end
    end
    local mapChanged="The quest step changed. Click its updated map again."
    local nextChanged="Next contact changed. Review it before clicking again."
    follow.next=theme.button(sheet,"Next contact",118,24,0,0,function(b,mouse)
        if mouse and mouse~="LeftButton" then return end
        local press=releasedPreview("next")
        local shown,scope,state=follow.nextLeg,run,follow.nextState
        if not (shown and scope and opened==scope and b:IsShown() and sheet:IsShown() and owns()) then return end
        -- The next contact may change between pointer-down and release
        -- even when this same button has remained visible throughout.
        if press~=nil and (not samePreviewScene(press,scope) or press.proof~=shown or press.member~=state) then
            reviewChangedPreview(nextChanged);return
        end
        local refreshed=read(w.RefreshJourneyEvidence,w)
        local now=refreshed==true and run==scope and opened==scope and owns() and advanceStatus(scope)
        local fresh=now and now==state and nextLeg(scope,now)
        if not fresh or fresh~=shown or press and not samePreviewScene(press,scope) then
            if run==scope and opened==scope and owns() then mapNote=nextChanged end
            frame:Update();return
        end
        desk:PreviewRoadbookContact(scope,fresh)
        clear();frame:Update()
    end)
    follow.next:SetScript("OnMouseDown",function(b,key) pressedPreview("next",b,key) end)
    if desk.StyleAction then desk.StyleAction(follow.next,true) end
    follow.next:Hide()
    follow.map=theme.button(sheet,"Objective map",118,24,0,0,function(b,mouse)
        if mouse and mouse~="LeftButton" then return end
        local press=releasedPreview("map")
        local shown,scope,member=follow.mapProof,run,follow.mapMember
        if not (shown and scope and member and opened==scope and b:IsShown() and sheet:IsShown() and owns()
            and member.phase=="held" and shown.id==member.item.id) then return end
        if press~=nil and (not samePreviewScene(press,scope) or press.member~=member or not sameMap(press.proof,shown)) then
            reviewChangedPreview(mapChanged);return
        end
        local refreshed=read(w.RefreshJourneyEvidence,w)
        if not (refreshed==true and run==scope and opened==scope and owns() and member.phase=="held") then
            if run==scope and opened==scope and owns() then
                mapNote="Map evidence is unavailable. Check the quest log."
            end
            frame:Update();return
        end
        local phase,q,fresh
        if scope.members then
            local nextStep=visit(scope)
            if nextStep and nextStep.member==member then phase,q,fresh=nextStep.phase,nextStep.q,nextStep.proof end
        else
            local _,_,onePhase,oneQuest=status(member)
            phase,q=onePhase,oneQuest
            fresh=mapProof(q,phase)
        end
        if not sameMap(shown,fresh) or press and not samePreviewScene(press,scope) then
            mapNote=mapChanged
        elseif read(AT.ViewLevelGuideJourneyStep,q,phase,fresh.map,true)==true then
            mapNote=nil
        else
            mapNote="Map could not be opened for this step. Check the quest log."
        end
        frame:Update()
    end)
    follow.map:SetScript("OnMouseDown",function(b,key) pressedPreview("map",b,key) end)
    if desk.StyleAction then desk.StyleAction(follow.map,false) end
    follow.map:Hide()
    local function exactLocalFocus(q,phase,proof,fee)
        if not (q and proof and proof.id==q.id and proof.phase==phase and not proof.terrain
            and proof.map==w.result.currentMap and (phase=="objectives" or phase=="turn_in" and safeTitle(proof.actor))
            and ordinary(proof.x) and type(proof.x)=="number" and proof.x>0 and proof.x<1
            and ordinary(proof.y) and type(proof.y)=="number" and proof.y>0 and proof.y<1
            and not feeBlocks(fee,phase)) then return end
        local enabled=AT.db.showQuestRoute
        if enabled==false then return "routing_off" end
        if enabled~=true then return end
        local combat=read(InCombatLockdown)
        if combat==true then return "combat" end
        if combat~=false then return "unavailable" end
        return read(AT.GetLevelGuideJourneyTrackState,q,phase)
    end
    local focusNotice={
        waypoint="Your pin has priority. Map preview is still available.",
        other="Another quest is focused. Your navigation stays unchanged.",
        routing_off="Routing Engine is off. Map preview is still available.",
        combat="You can focus this quest after combat.",
        active="Quest focused. Follow a route if one is available.",
    }
    follow.focus=theme.button(sheet,"Focus quest",114,24,0,0,function(btn)
        local press=follow.focusPress
        follow.focusPress=nil
        local shown,member,scope=follow.focusProof,follow.focusMember,run
        if press then shown,member,scope=press.proof,press.member,press.scope end
        if not (shown and member and scope and opened==scope and btn:IsShown() and sheet:IsShown()
            and owns() and member.phase=="held") then return end
        if not (read(w.RefreshJourneyEvidence,w)==true and opened==scope and run==scope and owns()
            and member.phase=="held") then
            if run==scope and opened==scope and owns() then mapNote="Focus unavailable. Review the current step." end
            frame:Update();return
        end
        local phase,q,proof,fee
        if scope.members then
            local now=visit(scope)
            if now and now.member==member then phase,q,proof,fee=now.phase,now.q,now.proof,now.fee end
        else
            local _,_,state,quest,_,_,cost=status(member)
            phase,q,fee=state,quest,cost
            proof=mapProof(q,phase)
        end
        if not sameMap(shown,proof) then
            mapNote="The quest step changed. Review it before focusing."
        else
            local state=exactLocalFocus(q,phase,proof,fee)
            if state=="available" then
                local success,reason=read(AT.TrackLevelGuideJourneyStep,q,phase,false)
                mapNote=success and focusNotice.active or focusNotice[reason] or "This quest could not be focused."
            else mapNote=focusNotice[state] or "This quest cannot be focused right now." end
        end
        frame:Update()
    end)
    follow.focus:SetScript("OnMouseDown",function(b,button)
        -- If a sibling becomes next between mouse-down and click, retain
        -- the consent for the point the player actually saw and pressed.
        follow.focusPress=button=="LeftButton" and b:IsShown() and opened==run and run
            and follow.focusProof and follow.focusMember
            and {proof=follow.focusProof,member=follow.focusMember,scope=run} or nil
    end)
    if desk.StyleAction then desk.StyleAction(follow.focus,true) end
    follow.focus:Hide()
    local function batchHere()
        local e,area,plan=desk.active,desk.area,desk.plan
        local single=desk.chosen and desk.chosen.scope=="quick_level"
        if single or not e then return end
        if e.contact and desk.contactGroup then return desk.contactGroup,e.contact end
        if not (area and plan and #plan.entries>=2 and desk.census==w.result
            and desk.mapOwner==AT.char and desk.mapCharacter==characterKey()) then return end
        local slots=questlogSlots(C_QuestLog,w.result)
        if not (slots and slots>1) then return end
        local witness=currentStockGossip()
        local contact=stockGossipContact(area,e.item,witness)
        if not contact then return end
        local others={}
        for offset=1,math.min(24,#plan.entries-1) do
            local next=plan.entries[(e.ordinal-1+offset)%#plan.entries+1]
            if pickupCompatible(e.item,next.item) and sameContact(contact,stockGossipContact(area,next.item,witness)) then
                local compatible=true
                for _,picked in ipairs(others) do
                    if not pickupCompatible(picked.item,next.item) then compatible=false;break end
                end
                if compatible then
                    others[#others+1]=next
                    if #others>=math.min(3,slots-1) then break end
                end
            end
        end
        if #others>0 then return others,contact,witness.spawn end
    end
    -- Seal only the subsequent, independently signed contacts shown in
    -- this itinerary. Offers that appear after this click were not chosen.
    local function roadbookFor(order,active,area)
        if not (order and active and active.contact and area)
            or desk.chosen and desk.chosen.scope=="quick_level" then return end
        local book,seen={}, {[active.contact.npc]=true}
        for i=active.ordinal+1,#order.entries do
            local leg=order.entries[i]
            local c=leg.contact
            local src=c and area.sources[leg.item.id]
            if src and c.map==active.contact.map and not seen[c.npc] then
                seen[c.npc]=true
                book[#book+1]={item=leg.item,placeID=src.offerPlaceID,contact=c}
                if #book==8 then break end
            end
        end
        return #book>0 and book or nil
    end
    local button
    button=theme.button(picker,"Follow quest",112,22,0,0,function()
        if not (button:IsShown() and not sheet:IsShown()) then return end
        if pauseRun() then opened=run;follow:Render();return end
        if not showable() then return end
        if run and not owns() then clear();follow:Render();return end
        if not run and follow.acceptedOffer then
            local shown=follow.acceptedOffer
            local refreshed=read(w.RefreshJourneyEvidence,w)
            if refreshed==true and showable() and acceptedPreviewReady()==shown then
                acceptedPreview=nil
                run={owner=shown.owner,guid=shown.guid,faction=shown.faction,map=shown.map,
                    area=shown.area,item=shown.item,phase="held"}
                opened=run
                watchControls(true)
            end
            frame:Update()
            return
        end
        if follow.retryOffer then
            local prior,shown=run,follow.retryOffer
            local refreshed=read(w.RefreshJourneyEvidence,w)
            local fresh=refreshed==true and prior and reoffer(prior)
            if fresh and fresh==shown then
                if prior.quick and prior.quick==desk.chosen then desk.chosen=nil end
                -- This is a fresh pickup preview. No previous receipt or
                -- acceptance consent carries into it.
                desk:PreviewRoadbookContact(prior,fresh,true)
                clear()
            end
            frame:Update();return
        end
        if run and run.phase=="armed" then clear();follow:Render();return end
        if run and run.phase=="withdrawn" then clear() end
        if run then opened=run;follow:Render();return end
        if not desk:IsShown() or desk.details:IsShown() or desk.census~=w.result
            or desk.mapOwner~=AT.char or desk.mapCharacter~=characterKey() then return end
        local old,item=desk.area,desk.item
        local guid,team,owner=characterKey(),faction(),AT.char
        if not guid or not team or not option(old,item) then return end
        local group,contact,stockGossip=batchHere()
        local shown=follow.gossipShown
        if shown then
            if not (group and stockGossip==shown.spawn and item.id==shown.first
                and #group==#shown.others and sameContact(contact,shown.contact)) then frame:Update();return end
            for i,entry in ipairs(group) do
                if entry.item.id~=shown.others[i].item.id then frame:Update();return end
            end
        elseif stockGossip then frame:Update();return end
        contact=contact or desk.active and desk.active.contact
        local roadbook=not stockGossip and roadbookFor(desk.plan,desk.active,old)
        local fresh,step=recheck(old,item)
        local source=fresh and option(fresh,step)
        if source and owner==AT.char and guid==characterKey() and team==faction() and showable() then
            local intent={owner=owner,guid=guid,faction=team,map=source.offerMap,area=fresh,item=step,phase="armed"}
            if group then
                -- Displayed whole-stop consent must not silently degrade to
                -- a different/single quest after a fresh census.
                local slots=questlogSlots(C_QuestLog,w.result)
                local witness=stockGossip and currentStockGossip()
                local function verify(entry)
                    if stockGossip then
                        return witness and witness.spawn==stockGossip and stockGossipContact(fresh,entry,witness)
                    end
                    return pickupContact(fresh,entry,intent.map)
                end
                if slots and slots>=math.min(4,1+#group) and sameContact(contact,verify(step)) then
                    local rows,byID,members={}, {}, {}
                    for _,row in ipairs(fresh.rows) do rows[row.id]=row end
                    for i=1,math.min(4,1+#group) do
                        local entry=i==1 and step or rows[group[i-1].item.id]
                        local original=i==1 and item or group[i-1].item
                        if not (entry and entry.name==original.name and sameContact(contact,verify(entry))) then break end
                        local m={item=entry,phase="armed",available=true,placeID=fresh.sources[entry.id].offerPlaceID}
                        members[#members+1]=m;byID[entry.id]=m
                    end
                    if #members==math.min(4,1+#group) then
                        intent.members,intent.byID,intent.contact,intent.stockGossip=members,byID,contact,stockGossip
                        run=intent
                    end
                end
            else
                rememberSingleStart(intent,fresh,step,source)
                run=intent
            end
            if run==intent and roadbook and sameContact(contact,pickupContact(fresh,step,intent.map)) then
                intent.roadbook=roadbook
            end
        end
        frame:Update()
    end)
    follow.button=button
    if desk.StyleAction then desk.StyleAction(button,true) end
    button:SetFrameLevel(picker:GetFrameLevel()+9)
    if button.SetScript and GameTooltip then
        button:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText(self.caption:GetText())
            local group=follow.gossipShown and follow.gossipShown.others
                or not (desk.chosen and desk.chosen.scope=="quick_level") and desk.active and desk.active.contact and desk.contactGroup
            local msg=follow.acceptedOffer and ("Continue "..follow.acceptedOffer.item.name.." after the game's confirmed pickup.")
                or follow.retryOffer and ("Preview the verified pickup with "..follow.retryOffer.contact.actor..". Does not accept the quest.")
                or run and run.quick and "Accept the selected quest from its giver. The Guide will open its next step."
                or run and run.members and ("Follows the %d exact quests you selected at this stop."):format(#run.members)
                or group and ("Follow %d confirmed quests at this contact after you accept them in game."):format(math.min(4,1+#group))
                or "Follow this one expedition quest after you accept it in game."
            GameTooltip:AddLine(msg.." Does not change tracking.",1,1,1,true)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave",function(self)
            if GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
    end
    local function hideReviewControls()
        follow.mapProof,follow.mapMember,follow.nextLeg,follow.retryOffer,follow.acceptedOffer,mapNote=nil,nil,nil,nil,nil,nil
        button:Hide();follow.map:Hide();follow.next:Hide();follow.focus:Hide();sheet:Hide()
        follow.focusProof,follow.focusMember,follow.focusPress=nil,nil,nil
        hideSiblings();watchControls(false);watchBag(false);watchFee(nil);watchReward(nil);watchFocus(false)
    end
    function follow:Clear()
        clear();hideReviewControls()
    end
    local function acceptedIntent()
        return run and (run.phase=="held" or run.phase=="complete" or run.phase=="withdrawn")
    end
    function follow:HasAcceptedIntent()
        return ownsCharacter() and acceptedIntent() or false
    end
    function follow:RefreshRoutingSetting()
        local proof,member=self.mapProof,self.mapMember
        if not (opened and opened==run and sheet:IsVisible() and owns()
            and proof and member and member.phase=="held" and proof.id==member.item.id
            and not proof.terrain and proof.map==w.result.currentMap
            and (proof.phase=="objectives" or proof.phase=="turn_in")) then return end
        if AT.db.showQuestRoute==true and mapNote==focusNotice.routing_off then mapNote=nil end
        self:Render()
    end
    function follow:ParkForWindowClose()
        -- Keep only a deliberately followed, already accepted stop. A
        -- closed window cannot acquire another quest or resume a map action.
        if not (ownsCharacter() and acceptedIntent()) then self:Clear();return end
        reviewing,opened="closed",nil
        if run.members then
            local retired=run.windowRetired or 0
            for _,member in ipairs(run.members) do
                if member.phase=="armed" then
                    member.phase,member.available="retired",nil
                    retired=retired+1
                end
            end
            run.windowRetired=retired
        end
        hideReviewControls()
    end
    function follow:ValidateClosedOwner()
        if reviewing=="closed" and not ownsCharacter() then self:Clear() end
    end
    function follow:ResumeFromWindow()
        if reviewing~="closed" then return end
        if not (ownsIdentity() and acceptedIntent()) then self:Clear();return end
        reviewing=true
        if ownsSession() then
            self:ReturnToLeveling(false)
            self:Render()
        end
    end
    function follow:PauseForReview()
        if reviewing=="closed" then return end
        -- Opening the comparison tabs is not consent to replace a quest.
        -- Preserve an observed acceptance only; never retain an armed
        -- pickup that could start following a later unrelated interaction.
        if (reviewing and ownsIdentity() or ownsSession()) and acceptedIntent() then
            reviewing=true;hideReviewControls()
        else self:Clear() end
    end
    function follow:ReturnToLeveling(restoreDrawer)
        if reviewing=="closed" then return end
        if reviewing and ownsIdentity() and acceptedIntent() then
            reviewing=nil
            if not restoreDrawer then opened=nil end
            if run.phase~="withdrawn" then watchControls(true) end
        elseif not (ownsSession() and acceptedIntent()) then self:Clear() end
    end
    function follow:ReplaceStop(qid)
        if acceptedPreview and acceptedPreview.item.id~=qid then acceptedPreview=nil end
        if run and not run.members and (run.phase=="armed" or run.phase=="withdrawn") and run.item.id~=qid then clear() end
    end
    function follow:StartChapterLeg(chapter,entry,qid)
        -- This is the acknowledged leg of an expressly selected chapter.
        -- An offer or a held row alone never starts the drawer.
        local snap=w.result
        local chosen=desk.chosen
        if not (entry and entry.id==qid and safeTitle(entry.name)
            and chapter and chapter==desk.chapterRun and chapter.quest==qid and chapter.accepted and not chapter.waiting
            and chosen and chosen.scope=="chapter" and chosen.questID==qid and chosen.id==chapter.source
            and entry.areaID==chapter.source
            and chapter.owner==AT.char and chapter.guid==characterKey() and chapter.faction==faction()
            and showable() and snap.currentMap==chapter.map and read(UnitOnTaxi,"player")==false
            and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,qid)~=true) then return end
        if run then
            if run.chapter==chapter and run.item.id==qid then return end
            -- A newer explicitly followed stop takes precedence.
            return
        end
        clear()
        run={owner=chapter.owner,guid=chapter.guid,faction=chapter.faction,map=chapter.map,
            area={id=entry.areaID},item={id=qid,name=entry.name},phase="held",chapter=chapter}
        opened=run
        watchControls(true)
    end
    function follow:RetireChapterLeg(chapter,qid)
        if run and run.chapter==chapter and run.item.id==qid then self:Clear() end
    end
    function follow:ArmQuick(choice,area,item)
        -- The explicit Use next level action, not Preview or a rank-first
        -- area, consents only to a passive handoff for this exact pickup.
        local source=choice and choice.scope=="quick_level" and choice.questID==item.id
            and choice.owner==AT.char and choice.character==characterKey() and choice.character
            and AT.db and AT.db.enabled and w:IsShown() and frame:IsShown() and picker:IsShown()
            and frame.areaMode=="leveling" and w.result and not onTaxi() and not item.partyDeferred
            and option(area,item,true)
        local side=source and faction()
        if source and side then
            acceptedPreview=nil
            run={owner=choice.owner,guid=choice.character,faction=side,map=source.offerMap,
                area=area,item=item,phase="armed",quick=choice}
            rememberSingleStart(run,area,item,source)
        end
    end
    function follow:RetireQuick(choice,reachedOrPaid)
        if not (ownsIdentity() and run.quick==choice and run.item.id==choice.questID and id(choice.level)) then return end
        local Q=C_QuestLog
        local held=reachedOrPaid and run.phase=="held" and read(Q and Q.IsOnQuest,choice.questID)==true
            and read(Q and Q.IsQuestDisabledForSession,choice.questID)~=true
        local awaiting=run.phase=="withdrawn" and run.needDialogReoffer
        if run.phase=="complete" or held or awaiting then
            -- End the quick-level forecast, not the evidence of an already
            -- accepted quest. Auto shows the next plan; the old result is opt-in.
            -- A ready removal can precede its payout. Until the exact receipt,
            -- leave that branch invisible; never offer an old Retry action.
            run.quick,run.quickOutcome,opened,mapNote=nil,{fromLevel=choice.level},nil,nil
        end
    end
    local function pendingQuick()
        return run and run.quick and run.phase=="armed" and run.quick==desk.chosen and ownsSession()
    end
    function follow:Observe(qid,accepted,liveMap,event)
        if not run and not reviewing then
            if not accepted and acceptedPreview and acceptedPreview.item.id==qid then acceptedPreview=nil end
            local entry,stamp=desk.active,desk.focusStamp
            if accepted and stamp and stamp.id==qid and desk.focus==qid and stamp.offered and stamp.action=="pick_up"
                and entry and entry.item.id==qid and entry.item.actionable and entry.item.action=="pick_up"
                and entry.contact and desk:IsShown() and desk.census==w.result
                and not (picker.planBoard and picker.planBoard:IsShown())
                and stamp.owner==AT.char and stamp.character==characterKey()
                and stamp.faction==faction() and entry.contact.faction==stamp.faction
                and entry.map==stamp.map and entry.map==read(liveMap) and entry.map==w.result.currentMap and showable()
                and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,qid)~=true then
                acceptedPreview={owner=stamp.owner,guid=stamp.character,faction=stamp.faction,
                    map=entry.map,area=desk.area,item=entry.item}
            end
        end
        if reviewing then
            if not ownsCharacter() or (reviewing~="closed" and not ownsIdentity()) then clear();return end
            -- Only actual removal/payout of an already followed member
            -- matters while the player is reading another section.
            if accepted then return end
        end
        if run and run.members then
            if not (reviewing or ownsSession()) then clear();return end
            local m=run.byID[qid]
            if not m then return end
            local offered=m.available
            if accepted and m.phase=="armed" and run.stockGossip then offered=stockDetailAcceptance(run,qid) end
            if accepted and m.phase=="armed" and offered and not instancePause(w.result) and read(liveMap)==run.map
                and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,qid)~=true then
                m.phase,run.phase,mapNote="held","held",nil
                watchControls(true)
            elseif not accepted and event=="QUEST_TURNED_IN" and (m.phase=="held" or m.phase=="withdrawn") then
                m.phase,mapNote="complete",nil
            elseif not accepted and event=="QUEST_REMOVED" and m.phase=="held" then m.phase,mapNote="withdrawn",nil end
            return
        end
        -- Payout/withdrawal receipts remain authoritative even while an
        -- already accepted quest is crossing an unavailable native chart.
        if run and not reviewing and not owns() and not pauseRun(true) and not pendingQuick() and not waitingForReoffer() then clear() end
        if not run or qid~=run.item.id or not reviewing and run.quick and run.quick~=desk.chosen and not waitingForReoffer() then return end
        if accepted then
            if not showable() then return end
            if run.phase=="withdrawn" then clear();return end
            if run.phase~="armed" then return end
            local active=desk:IsShown() and desk.item
            local stillSelected=active and active.id==qid and desk.area.id==run.area.id
            local lateReceipt=run.awaitingNativeEvent and read(C_QuestLog and C_QuestLog.IsOnQuest,qid)==true
            if read(liveMap)~=run.map or (not stillSelected and not lateReceipt and not (run.quick and run.quickReady))
                or run.quick and not run.quickReady then clear();return end
            run.phase="held"
            if run.quick then opened=run end
            watchControls(true)
        elseif run.phase~="armed" and event=="QUEST_TURNED_IN" then
            run.phase="complete";mapNote=nil
        elseif event=="QUEST_REMOVED" and run.phase=="held" then
            -- Some clients emit removal before the actual payout receipt.
            -- Hide immediately. A ready quest needs a new named in-person
            -- offer, not a cached map start, before it can be previewed again.
            local prior=trackedRecord(qid,true)
            local ready=read(C_QuestLog and C_QuestLog.ReadyForTurnIn,qid)
            run.needDialogReoffer=reviewing=="closed" or prior and prior.status=="Turn in" or ready==true or ready==1
            run.phase,opened="withdrawn",nil
            watchControls(false)
        end
    end
    local function drawerLayout(self,width,height,grouped,inspecting)
        local ww,hh=math.min(536,width-28),math.min(318,height-22)
        position(sheet,picker,math.floor((width-ww)/2),math.floor((height-hh)/2),ww,hh)
        position(self.phase,sheet,16,13,ww-32,18)
        position(self.title,sheet,16,36,ww-32,44)
        position(self.close,sheet,ww-119,hh-37,103,24)
        position(self.stop,sheet,16,hh-37,108,24)
        position(self.map,sheet,134,hh-37,118,24)
        position(self.next,sheet,134,hh-37,118,24)
        position(self.focus,sheet,260,hh-37,math.min(114,math.max(1,ww-390)),24)
        self.focus.caption:SetText(ww<489 and "Focus" or "Focus quest")
        position(self.mapNote,sheet,16,hh-60,ww-32,18)
        local y=grouped and (inspecting and 132 or 104) or 82
        local sw,sh=ww-32,hh-y-61
        position(self.scroll,sheet,16,y,sw,sh)
        return sw,sh,ww,y
    end
    local function body(self,text,sw,sh,y,member,stage,phase)
        local chart=w.result and w.result.currentMap
        local same=self.readingScope==run and self.readingMember==member and self.readingStage==stage
            and self.readingPhase==phase and self.readingChart==chart
        local offset=same and self.scroll:GetVerticalScroll() or 0
        self.readingScope,self.readingMember,self.readingStage,self.readingPhase,self.readingChart=run,member,stage,phase,chart
        local function measure(width)
            self.body:SetWidth(width);self.body:SetHeight(0)
            if self.body:GetText()~=text then self.body:SetText(text) end
            local h=read(self.body.GetStringHeight,self.body)
            if type(h)=="number" and h>0 and h<16000 then return math.ceil(h)+3,true end
            return sh,false
        end
        local prior=self.readMeasure
        local width,contentHeight
        if prior and prior.text==text and prior.sw==sw and prior.sh==sh then
            width,contentHeight=prior.width,prior.height
        else
            local reliable
            width=sw;contentHeight,reliable=measure(width)
            -- Short cards keep the full width. Only an overflowing card
            -- reserves a separate click rail and remeasures wrapped lines.
            if contentHeight>sh and sh>=52 then
                width=sw-29;contentHeight,reliable=measure(width)
                if not reliable then self.body:SetWidth(sw);width=sw end
            end
            contentHeight=math.max(sh,contentHeight)
            self.body:SetHeight(contentHeight);content:SetSize(width,contentHeight)
            -- A first paint or temporarily unavailable font layout should
            -- not prevent later, valid native measurements.
            self.readMeasure=reliable and {text=text,sw=sw,sh=sh,width=width,height=contentHeight} or nil
        end
        self.scroll:SetWidth(width)
        self.scrollMax=math.max(0,contentHeight-sh)
        local overflow=width<sw and self.scrollMax>0
        self.scrollRail:SetShown(overflow);self.scrollThumb:SetShown(overflow);self.scrollHint:SetShown(overflow)
        if overflow then
            local x=16+sw-22
            position(self.scrollUp,sheet,x,y,22,20)
            position(self.scrollDown,sheet,x,y+sh-20,22,20)
            self.readRailX,self.readRailY,self.readRailH=x+9,y+23,sh-46
            position(self.scrollRail,sheet,self.readRailX-1,self.readRailY,7,self.readRailH)
            self.phase:SetWidth(sw-109)
            position(self.scrollHint,sheet,sw-82,14,98,16)
        else
            self.readRailH=nil
            self.scrollUp:Hide();self.scrollDown:Hide()
        end
        self:SetReadingOffset(offset)
    end
    function follow:Moved()
        -- Reuse the Atlas movement tick. Closed drawers and stops with
        -- no actionable sibling don't read player coordinates here.
        if run and opened==run and sheet:IsShown() and run.pickupRangeRelevant and owns()
            and pickupRange(run)~=run.pickupRangeRead then self:Render() end
    end
    function follow:Render()
        self.gossipShown=nil
        if reviewing then
            if not ownsCharacter() or (reviewing~="closed" and not ownsIdentity()) then self:Clear() end
            return
        end
        if run and run.quick and (not ownsSession() or run.quick~=desk.chosen and not waitingForReoffer()) then clear() end
        self.retryOffer,self.acceptedOffer=nil,nil
        if not showable() then
            cancelPassivePreviewInput()
            hideSiblings();watchBag(false);watchFee(nil);watchReward(nil);watchFocus(false)
            self.focus:Hide();self.focusProof,self.focusMember,self.focusPress=nil,nil,nil
            local waiting,context=pauseRun()
            if waiting then
                local width=math.floor(canvas:GetWidth()-OUTER_LEFT-OUTER_RIGHT)
                local height=math.floor(canvas:GetHeight()-JOURNEY_TOP-JOURNEY_BOTTOM)
                local presenting=opened==run
                run.pickupRange,run.pickupRangeRead,run.pickupRangeRelevant=nil,nil,nil
                self.mapProof,self.mapMember,self.nextLeg,mapNote=nil,nil,nil,nil
                self.map:Hide();self.next:Hide();self.stopProgress:Hide()
                sheet:SetShown(presenting)
                button:SetShown(not presenting)
                -- Keeps the Follow button clear of the header when no
                -- positioned chart exists, and out of the modal hit area.
                local left=math.floor(width*.54)
                position(button,picker,desk:IsShown() and left-118 or width-130,
                    desk:IsShown() and height-103 or height-52,112,22)
                if desk:IsShown() then desk.compass:SetWidth(left-133) end
                local completed=run.phase=="complete"
                local grouped=run.members~=nil
                button.caption:SetText(completed and (run.quickOutcome and "Review turn-in" or "Quest complete")
                    or grouped and "Continue stop" or "Continue quest")
                if presenting then
                    local sw,sh,_,y=drawerLayout(self,width,height,false)
                    self.phase:SetText(waiting)
                    self.title:SetText(grouped and run.contact.actor or run.item.name)
                    self.stop.caption:SetText(completed and "Dismiss" or "Stop following")
                    self.mapNote:SetText("Your pin and quest tracking stay unchanged.")
                    local copy=completed and "Turn-in confirmed. The guide will update when the game confirms "
                        or grouped and "This stop is still followed. Its next step will appear when the game confirms "
                        or "Your quest is still followed. Its next step will appear when the game confirms "
                    body(self,copy..context..".",sw,sh,y,nil,waiting,nil)
                end
            elseif pendingQuick() or pauseRun(true) or waitingForReoffer() or run and run.members and ownsSession() then
                if pendingQuick() then run.quickReady=nil end
                -- Transient map hydration must hide actions without losing
                -- the in-session stop or marking a visit on stale coordinates.
                self.mapProof,self.mapMember,self.nextLeg,mapNote=nil,nil,nil,nil
                button:Hide();self.map:Hide();self.next:Hide();sheet:Hide()
            else self:Clear() end
            return
        end
        if run and not owns() then clear() end
        if previewPress.map and not samePreviewScene(previewPress.map,run)
            or previewPress.next and not samePreviewScene(previewPress.next,run) then cancelPassivePreviewInput() end
        local detailsShown=desk:IsShown() and desk.details:IsShown()
        local view=desk:IsShown() and not detailsShown
        local armable=view and option(desk.area,desk.item)
        if pendingQuick() then
            if w.result.currentMap~=run.map then run.quickReady=nil
            elseif armable and desk.item.id==run.item.id and desk.area.id==run.area.id then
                -- Independently re-read the exact source at the actual
                -- pickup chart. A nearby lookalike must not arm this plan.
                if recheck(run.area,run.item,desk.area,desk.item)
                    or sameContact(pickupContact(run.area,run.item,run.map),pickupContact(desk.area,desk.item,run.map)) then
                    run.quickReady=true
                else clear() end
            elseif not (run.quickReady and trackedRecord(run.item.id)) then
                if not detailsShown then clear() end
            end
        elseif run and not run.members and run.phase=="armed" and not detailsShown
            and (not armable or desk.item.id~=run.item.id or desk.area.id~=run.area.id
                or not recheck(run.area,run.item,desk.area,desk.item)) then
            -- A log refresh can remove the exact pickup before the native
            -- acceptance receipt. Remember the already-held transition, but
            -- never promote with a log row alone or on a different chart.
            if not (w.result and w.result.currentMap==run.map and trackedRecord(run.item.id)) then clear()
            else run.awaitingNativeEvent=true end
        end
        local phase=run and run.phase
        self.retryOffer=not detailsShown and waitingForReoffer() and reoffer(run) or nil
        self.acceptedOffer=not run and not detailsShown and acceptedPreviewReady() or nil
        local grouped=run and run.members
        local presenting=run and opened==run and phase~="armed" and phase~="withdrawn"
        sheet:SetShown(not not presenting)
        if not presenting then
            cancelPassivePreviewInput()
            retireReading()
            hideSiblings();watchBag(false);watchFee(nil);watchReward(nil);watchFocus(false)
            self.focus:Hide();self.focusProof,self.focusMember,self.focusPress=nil,nil,nil
            self.mapProof,self.mapMember,self.nextLeg=nil,nil,nil
            self.map:Hide();self.next:Hide()
            if grouped then visit(run,true) end
        end
        local width=math.floor(canvas:GetWidth()-OUTER_LEFT-OUTER_RIGHT)
        local height=math.floor(canvas:GetHeight()-JOURNEY_TOP-JOURNEY_BOTTOM)
        if view then
            local left=math.floor(width*.54)
            -- The legend above and the live Here action near the chart
            -- title keep their own row. The chip shares only the compass row.
            position(button,picker,left-118,height-103,112,22)
            if armable or self.acceptedOffer or phase and phase~="withdrawn" then
                desk.compass:SetWidth(left-133)
                if desk.active and desk.active.coords and not (desk.legShown and desk.legShown.key~="pickup") then
                    desk.compass:SetText(not desk.item.actionable and "Recorded point / Not a walking route"
                        or (desk.active.map==w.result.currentMap and "Local offer" or "Remote offer").." / Not a walking route")
                end
            else desk.compass:SetWidth(left-22) end
        else
            position(button,picker,width-130,8,112,22)
        end
        local ambiguous=phase=="withdrawn" and run.originLeg and run.needDialogReoffer
            and view and desk.item.id==run.item.id and not self.retryOffer
        button:SetShown(not presenting and not detailsShown and
            (phase=="held" or phase=="complete" or phase=="armed" or self.acceptedOffer~=nil or self.retryOffer~=nil
                or (not run or phase=="withdrawn") and not ambiguous and not not armable))
        local group,contact,stockGossip
        if button:IsShown() and armable and not run and not self.acceptedOffer and not self.retryOffer then
            group,contact,stockGossip=batchHere()
        elseif not (desk.chosen and desk.chosen.scope=="quick_level") and desk.active and desk.active.contact then
            group=desk.contactGroup
        end
        if stockGossip then self.gossipShown={spawn=stockGossip,first=desk.item.id,others=group,contact=contact} end
        button.caption:SetText(self.acceptedOffer and "Follow accepted" or self.retryOffer and "Retry pickup" or phase=="armed" and "Cancel follow"
            or phase=="held" and (grouped and "Continue stop" or "Continue quest")
            or phase=="complete" and (run.quickOutcome and "Review turn-in" or "Quest complete")
            or group and "Follow stop" or "Follow quest")
        if not presenting then return end
        local step,picked,paid,skipped,siblings,inspected,awayPickups
        if grouped then
            step,picked,paid,skipped,siblings,inspected,awayPickups=visit(run)
            if run.memberReview and not inspected then run.memberReview,mapNote=nil,nil end
        end
        local navigating=siblings and (#siblings>1 or inspected~=nil)
        local sw,sh,ww,y=drawerLayout(self,width,height,grouped,navigating)
        if navigating then
            local next=nextSibling(siblings,step and step.member)
            self.siblingChoice=next and {from=step and step.member,to=next} or nil
            position(self.siblingLabel,sheet,16,104,ww-230,18)
            position(self.siblingAuto,sheet,ww-208,103,92,22)
            position(self.siblingNext,sheet,ww-106,103,90,22)
            self.siblingLabel:SetText(inspected and ("Viewing quest %d of %d"):format(inspected,#siblings)
                or ("Auto order / %d quests"):format(#siblings))
            self.siblingNext:SetShown(next~=nil)
            self.siblingAuto:SetShown(inspected~=nil)
            self.siblingLabel:Show()
        else hideSiblings() end
        self.stop.caption:SetText(phase=="complete" and "Dismiss" or "Stop following")
        local stage,text,mapPhase,q,proof,member,title,terrain,bagHint,fee,reward
        local ended=phase=="complete"
        local endState,removed=advanceStatus(run)
        if grouped then
            local all=#run.members
            local totals=("%d / %d picked up   |   %d / %d handed in"):format(picked,all,paid,all)
            if skipped>0 then totals=totals.."   |   "..skipped.." not active" end
            position(self.stopProgress,sheet,16,83,ww-32,16)
            self.stopProgress:SetText(totals)
            self.stopProgress:Show()
            if step then
                member,stage,text,mapPhase,q,proof,terrain,bagHint,fee,reward=step.member,step.stage,step.body,step.phase,step.q,
                    step.proof,step.terrain,step.bagHint,step.fee,step.reward
                title=member.item.name
            elseif paid==all then
                stage,title,text,ended="Stop complete",run.contact.actor,
                    "You handed in all quests from this stop. Return to your plan for the next stop.",true
            elseif run.windowRetired and run.windowRetired>0 and paid+run.windowRetired==all then
                stage,title,text,ended="Stop closed",run.contact.actor,
                    "You handed in the quests you followed. This stop is no longer waiting for pickups after you closed the guide.",true
            elseif endState=="partial" then
                stage,title,text,ended="Stop partly complete",run.contact.actor,
                    removed==1 and "One quest was removed and not handed in."
                        or ("%d quests were removed and not handed in."):format(removed),true
            else
                stage,title,text="No confirmed next quest",run.contact.actor,
                    "Check this contact or your quest log. The remaining quests are not confirmed, and have not been marked complete."
            end
        else
            self.stopProgress:Hide()
            member,title=run,run.item.name
            local liveAction
            stage,text,mapPhase,q,liveAction,bagHint,fee,reward=status(member)
            if phase=="held" then proof,terrain=mapProof(q,mapPhase) end
        end
        if terrain then
            self.hadTerrain=true
            stage,text=terrain.title,terrain.text
            if not proof then mapNote=nil end
        elseif self.hadTerrain then self.hadTerrain,mapNote=nil,nil end
        if awayPickups and awayPickups>0 and mapPhase~="at_hand_in" and mapPhase~="at_requirements" and
            (mapPhase=="objectives" or mapPhase=="objectives_settled" or mapPhase=="turn_in" or terrain) then
            text=text..("\n\n%s still has %d pickup%s at this stop."):format(run.contact.actor,awayPickups,
                awayPickups==1 and "" or "s")
        end
        watchBag(not terrain and bagHint==true)
        watchFee(fee)
        watchReward(q,not feeBlocks(fee,mapPhase) and reward or nil)
        if fee then
            local feeLine="Quest fee: "..moneyText(fee.amount)
                ..(fee.short and fee.short>0 and ("  /  "..moneyText(fee.short).." short") or "")
            text=feeBlocks(fee,mapPhase) and (feeLine.."\n\n"..text) or (text.."\n\n"..feeLine)
        end
        self.stop.caption:SetText(ended and "Dismiss" or "Stop following")
        self.nextLeg=ended and nextLeg(run,endState) or nil
        self.nextState=self.nextLeg and endState or nil
        self.next:SetShown(not not self.nextLeg)
        if not self.nextLeg and previewPress.next then previewPress.next=false end
        if self.nextLeg then
            local c=self.nextLeg.contact
            local heading=("Next contact: %s  (%.1f, %.1f)\n%s\n\nPreview this stop without changing your pin or quest tracking.")
                :format(c.actor,c.x*100,c.y*100,self.nextLeg.item.name)
            text=endState=="partial" and (text.."\n\n"..heading) or heading
        end
        self.mapProof,self.mapMember=proof or nil,proof and member or nil
        self.map:SetShown(not not proof)
        if not proof and previewPress.map then previewPress.map=false end
        self.map.caption:SetText(terrain and terrain.button or mapPhase=="turn_in" and "Hand-in map" or "Objective map")
        local navigation=member and member.phase=="held" and exactLocalFocus(q,mapPhase,proof,fee)
        local offerFocus=navigation=="available" and ww>=468
        self.focusProof,self.focusMember=offerFocus and proof or nil,offerFocus and member or nil
        self.focus:SetShown(offerFocus)
        watchFocus(navigation=="available" or navigation=="combat")
        local chart=proof and safeTitle(proof.zone)
        local here=chart and proof.map==w.result.currentMap
        local waitingFee=feeBlocks(fee,mapPhase)
        if mapPhase=="at_hand_in" or mapPhase=="at_requirements" or waitingFee then mapNote=nil end
        self.mapNote:SetText(mapNote or focusNotice[navigation] or terrain and terrain.note or chart and ((here and "You're in " or "Map: ")..chart.."  /  Preview only")
            or not waitingFee and mapPhase and mapPhase~="objectives_settled" and mapPhase~="at_hand_in" and mapPhase~="at_requirements"
                and "No verified map for this step." or "")
        local outcome=run.quickOutcome
        if outcome then
            local level=w.result.level
            -- Do not imply this quest caused the level-up. A separate
            -- native XP award may have crossed the selected plan's target.
            local milestone=id(level) and level>outcome.fromLevel and ("Level target reached (level %d). "):format(level) or ""
            text=text.."\n\n"..milestone.."Leveling is back on Auto."
        end
        self.phase:SetText(stage);self.title:SetText(title)
        body(self,text,sw,sh,y,member or run,stage,mapPhase)
    end
    button:Hide();sheet:Hide()
    return follow
end

-- The recovery card is deliberately presentation only: navigation goes
-- through the same safe section controls, and no chart is guessed.
-- Gray does not necessarily mean zero XP. Keep this narrow native offer
-- outside the leveling census and only show it if it is the last documented
-- requirement for one credible next chapter on this chart. Nothing here
-- admits the successor, claims a route, or orders competing useful work.
local function chapterGateRecovery(s,areas,decision)
    local map=s and s.currentMap
    local who=characterKey()
    local faction=read(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local stamp=s and s.levelingOfferIdentity
    local Q=C_QuestLog
    if not (who and side and type(AT.char)=="table" and id(map) and id(s.level) and s.level<60 and s.level==read(UnitLevel,"player")
        and stamp and stamp.owner==AT.char and stamp.guid==who and stamp.level==s.level and stamp.faction==faction
        and stamp.rawMapID==map and s.rawPlayerMap==map and read(C_Map and C_Map.GetBestMapForUnit,"player")==map
        and s.currentPlaceID=="zone:"..map and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
        and id(questlogSlots(Q,s)) and type(s.completed)=="table" and not (decision and decision.payout)) then return end
    local version,build=read(GetBuildInfo)
    local locale=read(GetLocale)
    build=tonumber(build)
    if not (version=="1.60.1" and (build==71139 or build==71309 or build==71346)
        and (locale=="enUS" or locale=="enGB")) then return end
    local localArea
    for _,a in ipairs(areas or {}) do
        if a.preferredCount>(a.preferredZero or 0) then return end
        if a.here and a.map==map and a.id==s.currentPlaceID then localArea=a end
    end
    for _,p in ipairs(decision and decision.ranked or {}) do
        if p.disposition=="actionable" and (p.kind=="dungeon" or p.kind=="bag") then return end
    end
    local place
    for _,p in ipairs(s.places or {}) do
        if p.kind=="zone" and p.id==s.currentPlaceID and p.map==map then place=p;break end
    end
    if not (place and type(place.lockedChains)=="table" and #place.lockedChains>0) then return end
    local unlocks,campaigns
    if localArea then unlocks,campaigns=localArea.nextUnlocks,localArea.campaignNext
    else unlocks,campaigns=strictProspectUnlocks({place},s) end
    local function unstarted(q)
        return id(q) and s.completed[q]==false
            and not (s.hiddenQuestIDs and s.hiddenQuestIDs[q] or s.pendingAccepted and s.pendingAccepted[q]
                or AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[q])
            and read(Q and Q.IsOnQuest,q)==false and read(Q and Q.IsQuestDisabledForSession,q)==false
            and read(Q and Q.IsRepeatableQuest,q)==false and read(Q and Q.IsQuestReplayable,q)~=true
    end
    local locked={}
    for _,q in ipairs(place.lockedChains or {}) do locked[q.id]=q end
    local found
    for _,q in ipairs(place.quests or {}) do
        local nextStep=unlocks[q.id]
        local group=campaigns[q.id]
        local campaign=type(group)=="table" and #group==1 and group[1]
        local successor
        if nextStep and nextStep.place==place then successor=nextStep.quest
        elseif campaign and not campaign.dungeon and campaign.mapID==map and #campaign.waiting==1 then
            successor=locked[campaign.questID]
        end
        if successor and successor.locked and not successor.confirmed and successor.status=="Locked follow-up"
            and successor.eligible==true and successor.fits and not successor.lowXP
            and not (successor.held or successor.journeyUnavailable or successor.levelingReputationDelay
                    or successor.levelingCentaurPayout)
            and safeTitle(successor.name) and unstarted(successor.id) and read(Q and Q.IsQuestTrivial,successor.id)~=true
            and q.confirmed and q.status=="Pick up" and q.eligible==true and not (q.held or q.locked
                or q.journeyUnavailable or q.levelingReputationDelay or q.levelingCentaurPayout
                or q.journeyCarriedStartItem or q.journeyUnlistedBag)
            and safeTitle(q.name) and unstarted(q.id) then
            local zero=q.levelingNoPayout==true and q.exactXP==0
            local gray=q.lowXP and read(Q and Q.IsQuestTrivial,q.id)==true
            local method=q.journeyOffers and q.journeyOffers[place.id]
            local actor,_,entity=read(AT.GetLevelGuideOfferActor,q,place.id)
            local g,x,y=q.giver
            local point=q.levelingOfferPoints and q.levelingOfferPoints[place.id]
            if zero or gray then
                if method=="map_offer" and point and point.map==map and g and g.map==map
                    and safeTitle(g.name) and id(g.entity) and not (g.displayOnly or g.startReference or g.pickup)
                    and (not actor or actor==g.name) and (not entity or entity==g.entity) then
                    x,y=point.x,point.y
                    local name,npc=read(AT.MatchLevelGuideMapOfferContact,q.id,map,x,y,side)
                    actor,entity=name==g.name and npc==g.entity and name or nil,npc
                elseif method=="gossip" or method=="greeting" or method=="detail" then
                    -- The live preview may contain a name but no map or
                    -- entity in its display object; do not borrow its point.
                    local n,p=q.journeyLiveOfferActor,q.journeyLiveOfferEntity
                    local matched=false
                    local groups={AT.LevelGuideQuestGivers or {},AT.LevelGuideMoreOffers or {}}
                    if safeTitle(n) and id(p) and (not actor or actor==n) and (not entity or entity==p) then
                        for _,list in ipairs(groups) do
                            for _,r in ipairs(list[q.id] or {}) do
                                if r[1]==map and (r[4]==0 or r[4]==side)
                                    and r[5]==p and r[6]==n and r[7]~=1 then matched=true end
                            end
                        end
                    end
                    actor,entity=matched and n or nil,matched and p or nil
                else actor=nil end
                -- Advice, timers and objects remain in their explicit views.
                local advice=actor and read(AT.ReadLevelGuideGroupAdvice,q.id)
                if advice==true or id(advice) and advice>(s.size or 1) or completionWindow(q.id) then actor=nil end
                local to=successor.giver
                if actor and to and to.map==map and safeTitle(to.name) and id(to.entity)
                    and not (to.displayOnly or to.startReference or to.pickup)
                    and (not campaign or to.name==campaign.actor) then
                    if found then return end -- no speculative ordering of parallel gates
                    found={quest=q.id,name=q.name,actor=actor,entity=entity,map=map,x=x,y=y,zero=zero,
                        nextQuest=successor.id,nextName=successor.name,nextActor=to.name,nextEntity=to.entity,
                        nextLevel=successor.level,owner=AT.char,guid=who,level=s.level,faction=faction}
                end
            end
        end
    end
    return found
end
local function sameRecoveryGate(a,b)
    if not (a and b) then return false end
    for _,k in ipairs({"quest","name","actor","entity","map","x","y","zero","nextQuest","nextName",
        "nextActor","nextEntity","owner","guid","level","faction"}) do
        if a[k]~=b[k] then return false end
    end
    return true
end

-- The next pickup is already independently offered, but not actionable
-- until the player hands in their current quest and the game frees room.
-- Compare only this currently displayed recipient and same-scene contact.
local function afterFreeSlot(s,context,cache,work,areas)
    local Q=C_QuestLog
    local v=cache and cache.snapshot==s and read(AT.GetLevelingVerifiedSlotHandIn,s,context,cache.payoutSources,work)
    if not (v and read(IsInRaid)==false) then return end
    local origin=currentRankingPosition(v.mapID)
    if not (origin and ((v.x-origin.x)*origin.w)^2+((v.y-origin.y)*origin.h)^2<=150^2) then return end
    local found
    for _,a in ipairs(areas or {}) do
        if a.id==v.placeID and a.map==v.mapID and a.here then
            for _,r in ipairs(a.rows) do
                if r.actionable and r.action=="pick_up" and r.giver==v.actor
                    and id(r.id) and r.id~=v.questID and not r.partyDeferred
                    and not (r.groupAdvice or r.completionWindow or r.crossChartWork or r.delivery)
                    and r.xpConfidence=="verified" and id(r.xp) and safeTitle(r.name)
                    and s.completed and s.completed[r.id]==false and read(Q and Q.IsOnQuest,r.id)==false
                    and read(Q and Q.IsQuestFlaggedCompleted,r.id)==false
                    and read(Q and Q.IsQuestDisabledForSession,r.id)==false
                    and read(Q and Q.IsQuestTrivial,r.id)==false and read(Q and Q.IsRepeatableQuest,r.id)==false
                    and read(Q and Q.GetRequiredMoney,r.id)==0 then
                    local p=stockPreviewContact(a,r,s)
                    if p and p.map==v.mapID and p.actor==v.actor and p.npc==v.entity
                        and math.abs(p.x-v.x)+math.abs(p.y-v.y)<=.0015 then
                        if found then return end -- no ordering guess for two other currently offered quests
                        found={questID=r.id,name=r.name,mapID=v.mapID,actor=v.actor,handIn=v.questID,
                            entity=v.entity,requiresSlot=true}
                    end
                end
            end
            break
        end
    end
    return found
end

-- A ready award and an independent, still-unaccepted quest at this
-- recipient are two actions. The latter is not earned XP and must not
-- change the offer-only zone ranking or imply any walking path.
local function nearbyReadyPickupAvailable(s,work,pick)
    local Q=C_QuestLog
    local stamp=s.levelingOfferIdentity
    local gap=rewardGap(s)
    local slots=questlogSlots(Q,s)
    if not (stamp and stamp.owner==AT.char and stamp.owner==work.owner
        and stamp.guid==characterKey() and stamp.guid==work.guid
        and stamp.faction==read(UnitFactionGroup,"player") and stamp.faction==work.faction
        and stamp.level==s.level and stamp.level==work.level and stamp.rawMapID==work.map
        and work.map==s.currentMap and work.map==s.rawPlayerMap
        and work.map==read(C_Map and C_Map.GetBestMapForUnit,"player")
        and id(slots) and id(gap) and work.xp<gap and pick.xp<gap and work.xp+pick.xp>=gap
        and pick.rivalXP<gap and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
        and read(IsInRaid)==false and read(UnitIsDeadOrGhost,"player")==false
        and s.completed and s.completed[pick.id]==false and s.completed[work.id]==false
        and not (s.pendingAccepted and s.pendingAccepted[pick.id]
            or s.listedQuestIDs and s.listedQuestIDs[pick.id]
            or s.hiddenQuestIDs and s.hiddenQuestIDs[pick.id])) then return end
    if not (read(Q and Q.IsOnQuest,pick.id)==false and read(Q.IsQuestFlaggedCompleted,pick.id)==false
        and read(Q.IsQuestDisabledForSession,pick.id)==false and read(Q.IsFailed,pick.id)==false
        and read(Q.IsQuestTrivial,pick.id)==false and read(Q.IsRepeatableQuest,pick.id)==false
        and read(Q.IsQuestReplayable,pick.id)==false and read(Q.GetRequiredMoney,pick.id)==0
        and read(Q.IsOnQuest,work.id)==true and read(Q.ReadyForTurnIn,work.id)==true) then return end
    local value=read(_G.GetQuestLogRewardXP,pick.id)
    if not id(value) then value=read(Q.GetQuestRewardXP,pick.id) end
    return value==pick.xp
end
local function nearbyReadyPickup(s,work,ranked,remote)
    if not (work and work.nearbyFinish and type(ranked)=="table" and ranked[1]==remote
        and remote and remote.prospects and id(remote.map) and remote.map~=work.map) then return end
    -- Give any other fully reported area's whole reward the optimistic
    -- upper bound. An unread or estimated competing offer remains unknown
    -- and is never the basis for claiming the local course covers it.
    local localArea,remoteTotal=nil,0
    local gap=rewardGap(s)
    if not (id(gap) and id(work.xp) and work.xp<gap) then return end
    for _,a in ipairs(ranked) do
        if a.prospects and a.here and a.map==work.map and a.id==s.currentPlaceID then localArea=a
        elseif a.prospects and a.preferredCount>(a.preferredZero or 0) then
            local total=a.preferredVerified
            if a.preferredEstimated~=0 or a.preferredUnknown~=0 or not id(total) or total>=gap then return end
            remoteTotal=math.max(remoteTotal,total)
        end
    end
    if not (localArea and localArea.confirmed==1 and localArea.preferredCount==1
        and localArea.preferredZero==0 and localArea.preferredUnknown==0
        and localArea.preferredEstimated==0 and id(remoteTotal)) then return end
    local pick
    for i,r in ipairs(localArea.rows) do
        if i>12 then return end
        if r.actionable then pick=r;break end
    end
    if not (pick and pick.action=="pick_up" and id(pick.id) and pick.id~=work.id
        and pick.giver==work.actor and pick.xpConfidence=="verified" and id(pick.xp) and safeTitle(pick.name)
        and not (pick.partyDeferred or pick.groupAdvice or pick.fee or pick.completionWindow
            or pick.crossChartWork or pick.delivery or pick.materialsReady or pick.reputationGoal or pick.objectStarter)
        and pickupCompatible({id=work.id,name=work.name},pick)) then return end
    local option={id=pick.id,name=pick.name,xp=pick.xp,rivalXP=remoteTotal}
    if not nearbyReadyPickupAvailable(s,work,option) then return end
    local current=stockPreviewContact(localArea,pick,s)
    if not (current and current.actor==work.actor and current.npc==work.recipientEntity
        and current.map==work.map and current.x==work.x and current.y==work.y) then return end
    local ending=read(AT.GetLevelingSameChartPayout,pick.id,work.map,s)
    local proof=read(AT.GetLevelingLocalPayoutEvidence,localArea,s,questlogSlots(C_QuestLog,s))
    if not (ending and ending.map==work.map and ending.entity==current.npc and ending.actor==current.actor
        and proof and proof.count==1 and proof.reported==pick.xp and not proof.carriedPreparation) then return end
    local data=AT.ForeverLevelGuideQuests
    local first=data and data[work.id] and data[work.id][10]
    local nextGoals=data and data[pick.id] and data[pick.id][10]
    if not (type(first)=="table" and #first>0 and #first<=8
        and type(nextGoals)=="table" and #nextGoals>0 and #nextGoals<=8) then return end
    for _,x in ipairs(first) do
        for _,y in ipairs(nextGoals) do
            if x[1]==y[1] and x[2]==y[2] then return end -- independently payable
        end
    end
    return option
end

local function newPlannerEmptyPane(parent,w,frame,canvas,theme)
    local pane=CreateFrame("Frame",nil,parent)
    pane.GetGate=chapterGateRecovery
    pane:Hide()
    local bronze,ink,muted={.88,.70,.40,1},{.97,.91,.80,1},{.76,.69,.57,1}
    theme.fill(pane,"BACKGROUND",{.092,.076,.057,1}):SetAllPoints()
    local stripe=theme.fill(pane,"BORDER",{.58,.42,.24,1})
    local function text(sz,tint)
        local t=theme.label(pane,"GameFontHighlight","",tint)
        local font,_,flags=read(t.GetFont,t)
        if font then t:SetFont(font,sz,flags) end
        t:SetWordWrap(true)
        if t.SetJustifyV then t:SetJustifyV("TOP") end
        return t
    end
    pane.tag,pane.title,pane.summary,pane.next=text(11,bronze),text(24,ink),text(15,ink),text(12,muted)
    pane.lastAward=text(12,{.57,.88,.63,1})
    pane.lastAward:SetWordWrap(false)
    pane.lastAward:Hide()
    local function place(o,anchor,x,y,width,height)
        o:ClearAllPoints();o:SetPoint("TOPLEFT",anchor,"TOPLEFT",x,-y);o:SetSize(width,height)
    end
    pane.action=theme.button(pane,"",155,28,0,0,function()
        local pressed=pane.actionPress;pane.actionPress=nil
        if not (w:IsShown() and frame:IsShown() and parent:IsShown() and pane:IsShown()
            and pane.action:IsShown() and pane.census==w.result and pane.mode==frame.areaMode
            and pane.owner==AT.char and pane.character==characterKey()) then return end
        if pane.catalogJourney and (not frame.CatalogJourneyScope or not frame:CatalogJourneyScope(w.result)) then return end
        if pane.destination=="known_remote" then
            if pressed==false or pressed and not (frame.SameKnownRemotePlan
                and frame:SameKnownRemotePlan(pressed,pane.remotePlan,true)) then return end
            if frame.OpenKnownRemotePlan then frame:OpenKnownRemotePlan(pane.remotePlan) end
            return
        end
        if pressed then return end
        local b=pane.destination=="rank" and w.rankTab or pane.destination=="dungeons" and w.tabs and w.tabs.dungeons
        if b and b:IsShown() then read(b:GetScript("OnClick"),b,"LeftButton") end
    end)
    pane.action:SetScript("OnMouseDown",function(_,mouse)
        if mouse=="LeftButton" then pane.actionPress=pane.remotePlan or false end
    end)
    pane.action.bg:SetColorTexture(.24,.17,.086,1)
    pane.action.caption:SetTextColor(unpack(bronze))
    local function sameChapterReview(a,b)
        return a and b and a.scope==b.scope and a.questID==b.questID and a.current==b.current
            and a.departure==b.departure and a.travel==b.travel and a.groundMap==b.groundMap and a.groundRaw==b.groundRaw
    end
    pane.resume=theme.button(pane,"Resume Auto",114,28,0,0,function(b)
        local shown,desk,pressed=pane.chapter,parent.fieldGuide,pane.resumePress
        pane.resumePress=nil
        if pressed and (pressed.travel or pressed.departure or shown and (shown.travel or shown.departure))
            and not sameChapterReview(pressed,shown) then return end
        if not (shown and desk and b:IsShown() and pane:IsShown() and w:IsShown() and frame:IsShown() and parent:IsShown()
            and frame.areaMode=="leveling" and pane.census==w.result
            and pane.owner==AT.char and pane.character==characterKey() and desk.chapterRun==shown.scope) then return end
        local refreshed=read(w.RefreshJourneyEvidence,w)
        local fresh
        if refreshed then
            if shown.departure then fresh=desk:ConfirmedChapterDeparture()
            else fresh=desk:ChapterReview() end
        end
        if sameChapterReview(fresh,shown) and fresh.allowResume~=false then
            if parent.expeditionFollow then parent.expeditionFollow:Clear() end
            desk:Reset()
        end
        frame:Update()
    end)
    pane.resume:SetScript("OnMouseDown",function(_,mouse)
        if mouse=="LeftButton" then pane.resumePress=pane.chapter end
    end)
    if parent.fieldGuide and parent.fieldGuide.StyleAction then parent.fieldGuide.StyleAction(pane.resume,false) end
    pane.resume:Hide()
    -- A live quest's own map may be known while the game has no
    -- actionable POI. Allow a short, text-only next action for that exact
    -- held objective, not a destination, new offer, or XP forecast.
    local function maplessObjective(q,a,s,map,list)
        local Q=C_QuestLog
        local quest=q.id
        if not (q.eligible==true and q.status=="In log" and a.map==map
            and a.id==s.currentPlaceID and q.journeyNativeMap==map
            and not (q.journeyLocalObjectiveMap or q.journeyReadyElsewhere
                or q.journeyWingMap or q.journeyBrowseMap or q.journeySplitDungeonProgress
                or dungeonKind(quest,a) or s.retiredPending and s.retiredPending[quest])
            and read(IsIndoors)==false
            and read(AT.GetLevelGuidePlayerZoneChart,read(Q and Q.GetQuestUiMapID,quest,false))==map
            and read(Q and Q.IsQuestFlaggedCompleted,quest)==false
            and read(Q and Q.IsFailed,quest)~=true and read(Q and Q.IsQuestDisabledForSession,quest)~=true) then return end
        local faction=read(UnitFactionGroup,"player")
        if faction~="Alliance" and faction~="Horde" then return end
        local index=read(Q and Q.GetLogIndexForQuestID,quest)
        local row=id(index) and read(Q and Q.GetInfo,index)
        if not (type(row)=="table" and id(row.questID) and row.questID==quest
            and ordinary(row.isHeader) and row.isHeader~=true and ordinary(row.isHidden) and row.isHidden~=true
            and ordinary(row.isComplete) and (row.isComplete==false or row.isComplete==nil or row.isComplete==0
                or q.journeyOutdoorCounterConflict
                    and read(AT.HasVerifiedOutdoorCombatRemaining,quest,map)==true)
            and safeTitle(row.title)==q.name) then return end
        local ready=read(Q and Q.ReadyForTurnIn,quest)
        if ready==true or ready==1 then return end
        local advice=read(AT.ReadLevelGuideGroupAdvice,quest)
        local team=advice==true and "Group recommended. "
            or id(advice) and advice>(s.size or 1) and ("Group of %d suggested. "):format(advice) or nil
        if type(list)~="table" or #list==0 or #list>24 then return end
        local first,detail,detailObjective
        for i,o in ipairs(list) do
            if i>24 or not ordinary(o) or type(o)~="table" or not ordinary(o.finished)
                or type(o.finished)~="boolean" then return end
            if o.finished==false then
                local text=safeTitle(o.text)
                if text and #text<=160 and text:find("%S") and not text:find("%$") then
                    first=first or text
                    -- Reuse exact objective phase guidance; do not turn
                    -- the quest's general blurb into an instruction for
                    -- a step the character already finished.
                    local hint=safeTitle(read(AT.GetRankQuestNativeFieldHint,quest,o))
                    if hint and #hint<=174 and not hint:find("%$") and not detail then
                        detail,detailObjective=hint,text
                    end
                end
            end
        end
        if first then return {map=map,textOnly=true,objective=detailObjective or first,hint=detail,faction=faction,team=team} end
    end
    -- The normal map/dialog proof still wins. If it is not available,
    -- a separately witnessed outdoor recipient may name the hand-in for
    -- an exactly held, native-ready quest. This is never a pin or route.
    local function maplessReady(q,a,s,map)
        local Q=C_QuestLog
        local quest=q.id
        local record=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[quest]
        if not (type(record)=="table" and safeTitle(record[9])==q.name
            and q.eligible==true and q.status=="Turn in" and a.map==map and a.id==s.currentPlaceID
            and read(IsIndoors)==false and not (q.journeyLiveIncomplete or q.journeyActiveRepeat
                or q.levelingPayoutDelay or q.journeyDialogActor or q.journeyReadyElsewhere
                or q.journeyWingMap or q.journeySplitDungeonProgress
                or s.retiredPending and s.retiredPending[quest])
            and (not q.journeyTurnInMap or q.journeyTurnInMap==map)
            and (not q.journeyRankedReadyMap or q.journeyRankedReadyMap==map)
            and read(Q and Q.IsQuestFlaggedCompleted,quest)==false
            and read(Q and Q.IsFailed,quest)~=true and read(Q and Q.IsQuestDisabledForSession,quest)~=true) then return end
        local faction=read(UnitFactionGroup,"player")
        if faction~="Alliance" and faction~="Horde" then return end
        local index=read(Q and Q.GetLogIndexForQuestID,quest)
        local row=id(index) and read(Q and Q.GetInfo,index)
        if not (type(row)=="table" and id(row.questID) and row.questID==quest
            and ordinary(row.isHeader) and row.isHeader~=true and ordinary(row.isHidden) and row.isHidden~=true
            and ordinary(row.isComplete) and (row.isComplete==nil or row.isComplete==true or row.isComplete==1)
            and safeTitle(row.title)==q.name) then return end
        local ready=read(Q and Q.ReadyForTurnIn,quest)
        if ready~=true and ready~=1 then return end
        local destination=read(Q and Q.GetQuestUiMapID,quest,true)
        if destination~=nil and read(AT.GetLevelGuidePlayerZoneChart,destination)~=map then return end
        local rows=read(Q and Q.GetQuestObjectives,quest)
        if type(rows)=="table" then
            if #rows>24 then return end
            for i,o in ipairs(rows) do
                if i>24 or not ordinary(o) or type(o)~="table" or not ordinary(o.finished)
                    or o.finished==false then return end
            end
        end
        local actor,area,neighborhood=read(AT.GetRankQuestRecordedReadyRecipient,quest,map,a.name)
        actor,area,neighborhood=safeTitle(actor),safeTitle(area),safeTitle(neighborhood)
        if not actor or not area or area~=a.name
            or q.journeyTurnInActor and actor~=q.journeyTurnInActor then return end
        return {map=map,actor=actor,textOnly=true,faction=faction,neighborhood=neighborhood}
    end
    local function localOrdinaryObjectives(q,rows)
        if not ordinary(rows) or type(rows)~="table" or #rows<1 or #rows>12 then return end
        -- Full native counters must agree with the complete ordinary
        -- template. Some updates expose a dense partial objective list.
        local definition=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
        local template=definition and definition[9]==q.name and definition[10]
        if type(template)~="table" or #template~=#rows then return end
        local expected,seen={},{}
        for _,o in ipairs(template) do
            local kind=o[1]==1 and "monster" or o[1]==2 and "item"
            if not kind or not id(o[3]) then return end
            local token=kind..":"..o[3]
            expected[token]=(expected[token] or 0)+1
        end
        local n,done=0,0
        for i,o in pairs(rows) do
            n=n+1
            if not id(i) or i>#rows or n>#rows or not ordinary(o) or type(o)~="table"
                or not ordinary(o.type) or (o.type~="item" and o.type~="monster")
                or not id(o.numRequired) or not ordinary(o.numFulfilled) or type(o.numFulfilled)~="number"
                or o.numFulfilled<0 or o.numFulfilled>o.numRequired or o.numFulfilled%1~=0
                or not ordinary(o.finished) or type(o.finished)~="boolean"
                or o.finished~=(o.numFulfilled==o.numRequired) then return end
            local title=safeTitle(o.text)
            local token=o.type..":"..o.numRequired
            if not title or seen[title] or not expected[token] or expected[token]<1
                or read(AT.IsScriptedQuestObjective,q.id,o,title)~=false then return end
            expected[token]=expected[token]-1;seen[title]=true
            if o.finished then done=done+1 end
        end
        if n==#rows then return n,done end
    end
    -- Reached the end of the visible ordinary kill/collect work, not the
    -- end of the quest. A surviving native waypoint cannot prove there
    -- is an objective left. This state never supplies a map or XP.
    local function localObjectivesSettled(q,a,s,map,data,rows)
        local Q=C_QuestLog
        local stamp=s.levelingOfferIdentity
        local faction=read(UnitFactionGroup,"player")
        if not (stamp and stamp.owner==AT.char and stamp.guid==characterKey()
            and (faction=="Alliance" or faction=="Horde") and stamp.faction==faction
            and stamp.level==s.level and stamp.rawMapID==s.rawPlayerMap
            and s.rawPlayerMap==read(C_Map and C_Map.GetBestMapForUnit,"player")
            and a.map==map and a.id==s.currentPlaceID and q.journeyNativeMap==map
            and (not data or data.map==map) and read(IsIndoors)==false
            and not (q.journeyWingMap or q.journeyBrowseMap or q.journeySplitDungeonProgress
                or s.retiredPending and s.retiredPending[q.id])
            and read(AT.GetLevelGuidePlayerZoneChart,read(Q and Q.GetQuestUiMapID,q.id,true))==map
            and read(Q and Q.IsQuestFlaggedCompleted,q.id)==false
            and read(Q and Q.IsFailed,q.id)~=true and read(Q and Q.IsQuestDisabledForSession,q.id)~=true
            and type(Q and Q.ReadyForTurnIn)=="function") then return end
        local ok,ready=pcall(Q.ReadyForTurnIn,q.id)
        if not ok or not ordinary(ready) or (ready~=nil and ready~=false and ready~=0) then return end
        local index=read(Q.GetLogIndexForQuestID,q.id)
        local live=id(index) and read(Q.GetInfo,index)
        if not (type(live)=="table" and ordinary(live) and id(live.questID) and live.questID==q.id
            and ordinary(live.isHeader) and live.isHeader~=true and ordinary(live.isHidden) and live.isHidden~=true
            and ordinary(live.isTask) and live.isTask~=true and safeTitle(live.title)==q.name
            and ordinary(live.isComplete) and (live.isComplete==nil or live.isComplete==false or live.isComplete==0)) then return end
        local n,done=localOrdinaryObjectives(q,rows)
        if n and n==done then return n end
    end
    local localWorkOrder={awaiting_hand_in=1,objectives=2,turn_in=3}
    -- This is explanatory only. Don't resurrect a stale cached block after
    -- a character/chart change, or let it compete with an actionable plan.
    local function stalledLocalWork(q,a,s,Q,map,raw,guid,previous)
        local saved=s.levelingLocalHeldPhases and s.levelingLocalHeldPhases[q.id]
        local phase=saved and saved.phase
        local stamp=s.levelingOfferIdentity
        if not ((phase=="failed" or phase=="disabled") and saved.name==q.name and safeTitle(q.name)
            and (not previous or q.id<previous.id) and stamp and stamp.owner==AT.char and stamp.guid==guid
            and stamp.level==s.level and stamp.rawMapID==raw and s.rawPlayerMap==raw
            and stamp.faction==read(UnitFactionGroup,"player")
            and a.map==map and a.id==s.currentPlaceID and q.journeyNativeMap==map
            and not (s.completed and s.completed[q.id] or AT.char and AT.char.levelGuideTurnIns
                and AT.char.levelGuideTurnIns[q.id])
            and read(Q and Q.IsOnQuest,q.id)==true and read(Q and Q.IsQuestFlaggedCompleted,q.id)==false
            and read(AT.GetLevelGuidePlayerZoneChart,read(Q and Q.GetQuestUiMapID,q.id,true))==map) then return end
        local failed,disabled=read(Q.IsFailed,q.id),read(Q.IsQuestDisabledForSession,q.id)
        local index=read(Q.GetLogIndexForQuestID,q.id)
        local row=id(index) and read(Q.GetInfo,index)
        if type(row)=="table" and ordinary(row) and id(row.questID) and row.questID==q.id
            and ordinary(row.isHeader) and row.isHeader~=true and ordinary(row.isHidden) and row.isHidden~=true
            and ordinary(row.isTask) and row.isTask~=true and safeTitle(row.title)==q.name
            and (phase=="failed" and failed==true or phase=="disabled" and failed==false and disabled==true) then
            return {id=q.id,phase=phase,name=q.name}
        end
    end
    local function reputationLocalWork(q,s,Q,map,raw,guid,reactions)
        local stamp=s.levelingOfferIdentity
        if not (q.levelingStandingGate and (q.status=="Turn in" or q.status=="In log")
            and q.journeyNativeMap==map and raw==map and stamp and stamp.rawMapID==raw
            and stamp.owner==AT.char and stamp.guid==guid and stamp.level==s.level
            and stamp.faction==read(UnitFactionGroup,"player")
            and s.listedQuestIDs and s.listedQuestIDs[q.id] and not (s.hiddenQuestIDs and s.hiddenQuestIDs[q.id]
                or s.completed and s.completed[q.id] or s.retiredPending and s.retiredPending[q.id]
                or q.journeyUnavailable or q.journeyFailed or q.journeyActiveRepeat or q.journeyDialogActor
                or q.levelingStandingGate=="objective" and q.status=="In log")
            and read(Q and Q.IsOnQuest,q.id)==true and read(Q and Q.IsQuestFlaggedCompleted,q.id)==false
            and read(Q and Q.IsFailed,q.id)==false and read(Q and Q.IsQuestDisabledForSession,q.id)==false
            and read(AT.GetLevelGuidePlayerZoneChart,read(Q and Q.GetQuestUiMapID,q.id,true))==map) then return end
        local i=read(Q.GetLogIndexForQuestID,q.id)
        local row=id(i) and read(Q.GetInfo,i)
        if not (type(row)=="table" and ordinary(row) and id(row.questID) and row.questID==q.id
            and ordinary(row.isHeader) and row.isHeader~=true and ordinary(row.isHidden) and row.isHidden~=true
            and ordinary(row.isTask) and row.isTask~=true and safeTitle(row.title)==q.name) then return end
        local delay,hint=read(AT.GetLevelGuideHeldStandingBlock,q.id,reactions)
        if not (delay and safeTitle(hint)) then return end
        local now=read(Q.ReadyForTurnIn,q.id)
        local ready=now==true or now==1
        local objective
        if not ready then
            local defs=AT.ForeverLevelGuideQuests
            local template=defs and defs[q.id] and defs[q.id][10]
            local live=read(Q.GetQuestObjectives,q.id)
            if type(live)=="table" and type(template)=="table" and #live==#template and #live<=8 then
                -- Order only the exact native ordinary counters, and do
                -- not invent a target or skip an unreadable earlier task.
                for j,o in ipairs(live) do
                    if not ordinary(o) or type(o)~="table" or not ordinary(o.type) or not ordinary(o.finished) then break end
                    local t=template[j]
                    local kind=t and (t[1]==1 and "monster" or t[1]==2 and "item")
                    if kind and o.finished==false then
                        local label=safeTitle(o.text)
                        local n=o.numFulfilled
                        if label and kind==o.type and id(o.numRequired) and o.numRequired==t[3]
                            and ordinary(n) and type(n)=="number" and n>=0 and n%1==0 and n<o.numRequired
                            and read(AT.IsScriptedQuestObjective,q.id,o,label)==false then objective=label end
                        break
                    end
                end
            end
        end
        return {id=q.id,name=q.name,ready=ready,delay=delay,hint=hint,objective=objective}
    end
    function pane:ReadCurrentWork(only,liveObjectives)
        local s,Q=w.result,C_QuestLog
        local map=s and s.currentMap
        local guid=characterKey()
        local raw=read(C_Map and C_Map.GetBestMapForUnit,"player")
        if not (guid and AT.db and AT.db.enabled and id(map) and s.level==read(AT.GetLiveLevelGuideLevel)
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
            and read(AT.GetLevelGuidePlayerZoneChart,raw)==map) then return end
        local best,stalled,reputation
        local reactions={}
        for _,a in ipairs(only and {only.place} or s.places or {}) do
            if a.kind=="zone" then
                for _,q in ipairs(only and {only.quest} or a.quests or {}) do
                    local phase=q.status=="Turn in" and "turn_in" or q.status=="In log" and "objectives"
                    local here=phase=="turn_in" or q.journeyNativeMap==map or q.journeyLocalObjectiveMap==map
                    local standing
                    if here and q.held and q.confirmed and q.journeyUnavailable then
                        stalled=stalledLocalWork(q,a,s,Q,map,raw,guid,stalled) or stalled
                    elseif here and q.held and q.confirmed and q.levelingStandingGate and not q.lowXP then
                        standing=reputationLocalWork(q,s,Q,map,raw,guid,reactions)
                        if standing and (not reputation or standing.ready and not reputation.ready
                            or standing.ready==reputation.ready and standing.id<reputation.id) then reputation=standing end
                    end
                    if phase and here and standing then phase=nil end
                    if phase and here and q.held and q.confirmed and not (q.lowXP or q.journeyActiveRepeat or q.levelingPayoutDelay
                        or q.journeyFailed or q.journeyUnavailable or q.waitingForWool or q.waitingForSilk
                        or s.hiddenQuestIDs and s.hiddenQuestIDs[q.id] or s.completed and s.completed[q.id]
                        or AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[q.id])
                        and s.listedQuestIDs and s.listedQuestIDs[q.id] and read(Q and Q.IsOnQuest,q.id)==true
                        and safeTitle(q.name) then
                        local data=read(AT.GetLevelGuideFollowHeldMapProof,q,phase,s)
                        -- An exact conflicting chart wins over a native
                        -- quest's associated area, even without local POIs.
                        local objectives=phase=="objectives" and (not data or data.map==map)
                            and (liveObjectives or read(Q and Q.GetQuestObjectives,q.id))
                        if phase=="objectives" and type(objectives)=="table" then
                            local settled=localObjectivesSettled(q,a,s,map,data,objectives)
                            if settled then phase,data="awaiting_hand_in",{map=map,textOnly=true,settled=settled} end
                        end
                        if not data then
                            if phase=="objectives" then data=maplessObjective(q,a,s,map,objectives)
                            elseif phase=="turn_in" then data=maplessReady(q,a,s,map) end
                        end
                        local actor=data and safeTitle(data.actor)
                        if data and data.map==map and (phase~="turn_in" or actor) then
                            local xp=phase~="awaiting_hand_in" and id(q.exactXP) and q.exactXP or 0
                            if not best or localWorkOrder[phase]>localWorkOrder[best.phase]
                                or phase==best.phase and (best.textOnly and not data.textOnly
                                    or (not best.textOnly)==(not data.textOnly) and
                                        (xp>best.xp or xp==best.xp and q.id<best.id)) then
                                local objective=data.objective
                                if phase=="objectives" and not objective then
                                    for _,o in ipairs(type(objectives)=="table" and objectives or {}) do
                                        if type(o)=="table" and ordinary(o) and ordinary(o.finished) and o.finished==false then
                                            objective=safeTitle(o.text)
                                            if objective then break end
                                        end
                                    end
                                end
                                best={id=q.id,phase=phase,actor=actor,map=map,raw=raw,level=s.level,
                                    name=q.name,owner=AT.char,guid=guid,objective=objective,x=data.x,y=data.y,
                                    hint=data.hint,textOnly=data.textOnly,faction=data.faction,team=data.team,
                                    neighborhood=data.neighborhood,xp=xp,quest=q,place=a,settled=data.settled,
                                    nativeData=data.nativeObjective and data or nil,
                                    nativeRows=data.nativeObjective and objectives or nil}
                            end
                        end
                    end
                end
            end
        end
        if best and best.nativeData then
            if not best.hint then
                best.objective=read(AT.GetLevelGuideMappedHeldObjective,best.quest,best.nativeRows,best.nativeData,s)
                    or best.objective
            end
            best.nativeData,best.nativeRows=nil,nil
        end
        return best,stalled,reputation
    end
    -- The wide forecast remains about unfinished quests the character
    -- can still pick up. Interrupt only an automatic departure for one
    -- precisely verified, ordinary final kill close to its native marker.
    function pane:ReadFinalNearbyObjective()
        local s,Q=w.result,C_QuestLog
        local map=s and s.currentMap
        local stamp=s and s.levelingOfferIdentity
        local guid,faction=characterKey(),read(UnitFactionGroup,"player")
        if not (id(map) and stamp and guid and stamp.guid==guid and stamp.owner==AT.char
            and (faction=="Alliance" or faction=="Horde") and stamp.faction==faction
            and stamp.level==s.level and s.level==read(AT.GetLiveLevelGuideLevel)
            and stamp.rawMapID==map and s.rawPlayerMap==map and s.currentPlaceID=="zone:"..map
            and read(C_Map and C_Map.GetBestMapForUnit,"player")==map
            and read(IsInInstance)==false and read(IsIndoors)==false and read(IsInRaid)==false
            and read(UnitOnTaxi,"player")==false and read(UnitIsDeadOrGhost,"player")==false) then return end
        local v,b=read(GetBuildInfo)
        b=tonumber(b)
        if v~="1.60.1" or not (b==71139 or b==71309 or b==71346) then return end
        local here=currentRankingPosition(map)
        local best,checked
        local contacts={}
        local source=AT.NQTDB and AT.NQTDB.ObjectiveSpots
        for _,p in ipairs(s.places or {}) do
            if p.kind=="zone" and p.id==s.currentPlaceID and p.map==map then
                for _,q in ipairs(p.quests or {}) do
                    local quest=q.id
                    if q.held and q.confirmed and q.fits and q.status=="In log" and q.journeyNativeMap==map
                        and id(q.exactXP) and not (q.lowXP or q.journeyFailed or q.journeyUnavailable or q.journeyActiveRepeat
                            or q.levelingStandingGate or q.levelingPayoutDelay or q.waitingForSilk or q.waitingForWool
                            or q.journeyLocalObjectiveMap or q.journeySplitDungeonProgress or completionWindow(quest))
                        and s.listedQuestIDs and s.listedQuestIDs[quest]
                        and not (s.hiddenQuestIDs and s.hiddenQuestIDs[quest])
                        and s.completed and s.completed[quest]==false then
                        checked=(checked or 0)+1
                        if checked>8 then break end
                        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[quest]
                        local kind=def and def[4]==0 and def[9]==q.name and def[10]
                        local target=type(kind)=="table" and #kind==1 and kind[1]
                        local spots=source and source[quest]
                        local witness=type(spots)=="table" and #spots==1 and spots[1]
                        if type(target)=="table" and target[1]==1 and id(target[2]) and id(target[3])
                            and type(witness)=="table" and witness[1]=="monster" and witness[2]==target[2]
                            and witness[3]==target[3] and type(witness[4])=="table" and #witness[4]>=1 and #witness[4]<=128
                            and read(Q and Q.IsOnQuest,quest)==true and read(Q.IsQuestFlaggedCompleted,quest)==false
                            and read(Q.IsQuestDisabledForSession,quest)==false and read(Q.IsFailed,quest)==false
                            and read(Q.IsQuestTrivial,quest)==false and read(Q.IsRepeatableQuest,quest)==false
                            and read(Q.IsQuestReplayable,quest)~=true and read(Q.GetRequiredMoney,quest)==0
                            and read(Q.ReadyForTurnIn,quest)==false and not read(AT.ReadLevelGuideGroupAdvice,quest) then
                            local rows=read(Q.GetQuestObjectives,quest)
                            local n=localOrdinaryObjectives(q,rows)
                            local o=n==1 and rows[1]
                            local x,y=read(Q.GetNextWaypointForMap,quest,map)
                            if o and o.type=="monster" and not o.finished and o.numRequired-o.numFulfilled==1
                                and type(x)=="number" and x>0 and x<1 and type(y)=="number" and y>0 and y<1 then
                                do
                                    local matching=false
                                    for _,s in ipairs(witness[4]) do
                                        if s[1]~=map then matching=false;break end
                                        if type(s[2])=="number" and s[2]>0 and s[2]<1 and type(s[3])=="number"
                                            and s[3]>0 and s[3]<1 then
                                            if math.abs(x-s[2])+math.abs(y-s[3])<=.018 then matching=true end
                                        else matching=false;break end
                                    end
                                    if matching and read(AT.IsCompletedNativeQuestObjectivePoint,quest,map,x,y)~=true then
                                        local verified=self:ReadCurrentWork({place=p,quest=q},rows)
                                        local reward=read(_G.GetQuestLogRewardXP,quest)
                                        if not id(reward) then reward=read(Q.GetQuestRewardXP,quest) end
                                        if verified and verified.phase=="objectives" and not verified.textOnly
                                            and verified.x==x and verified.y==y and reward==q.exactXP
                                            and safeTitle(o.text) then
                                            contacts[#contacts+1]={id=quest,x=x,y=y}
                                            if here then
                                                local dx,dy=(x-here.x)*here.w,(y-here.y)*here.h
                                                local dist=dx*dx+dy*dy
                                                if dist<=100^2 and (not best or dist<best.finalDistance
                                                    or dist==best.finalDistance and quest<best.id) then
                                                    verified.finalDistance=dist
                                                    verified.objective=o.text
                                                    best=verified
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
                break
            end
        end
        if #contacts>0 then
            self.finalMarkerApproach={snapshot=s,stamp=stamp,chart=map,contacts=contacts,near=best and best.id}
        end
        return best
    end
    function pane:RefreshFinalMarkerApproach()
        local prior=self.finalMarkerApproach
        if not prior then return end
        local s=w.result
        local stamp=s and s.levelingOfferIdentity
        local chart=prior.chart
        if prior.snapshot~=s or prior.stamp~=stamp or not stamp or not frame:GetLevelingColdScope()
            or frame.dungeonManualOwner or stamp.owner~=AT.char or stamp.guid~=characterKey()
            or stamp.faction~=read(UnitFactionGroup,"player") or stamp.level~=read(AT.GetLiveLevelGuideLevel)
            or chart~=read(C_Map and C_Map.GetBestMapForUnit,"player") then
            self.finalMarkerApproach=nil
            return
        end
        if read(UnitOnTaxi,"player")~=false or read(IsIndoors)~=false or read(IsInRaid)~=false
            or read(IsInInstance)~=false or read(UnitIsDeadOrGhost,"player")~=false then
            self.finalMarkerApproach=nil
            if prior.near then frame:Update();return true end
            return
        end
        if w:HasQueuedGuideCensus() then return end
        local here=currentRankingPosition(chart)
        if not here then return end
        local candidate,nearest
        for _,p in ipairs(prior.contacts) do
            local dx,dy=(p.x-here.x)*here.w,(p.y-here.y)*here.h
            local distance=dx*dx+dy*dy
            if distance<=100^2 and (not nearest or distance<nearest or distance==nearest and p.id<candidate) then
                candidate,nearest=p.id,distance
            end
        end
        if candidate~=prior.near then
            -- Only movement relative to an already proved marker wakes
            -- the normal display. Revalidate its exact quest and phase
            -- there; this position check does not scan the quest log.
            self.finalMarkerApproach=nil
            frame:Update()
            return true
        end
    end
    local function sameWork(a,b)
        return a and b and a.id==b.id and a.phase==b.phase and a.actor==b.actor and a.map==b.map and a.raw==b.raw
            and a.level==b.level and a.owner==b.owner and a.guid==b.guid and a.name==b.name and a.place.id==b.place.id
            and a.x==b.x and a.y==b.y and a.textOnly==b.textOnly and a.faction==b.faction
            and (not a.textOnly or a.objective==b.objective and a.hint==b.hint
                and a.team==b.team and a.neighborhood==b.neighborhood)
            and a.nearbyFinish==b.nearbyFinish
            and (not a.nearbyFinish or a.xp==b.xp and a.recipientEntity==b.recipientEntity)
    end
    do
        local function pulseScope()
            local s,Q=w.result,C_QuestLog
            local active=pane.work
            local stamp=s and s.levelingOfferIdentity
            local scope=frame.areaMode=="leveling" and frame:GetLevelingColdScope()
            if not (scope and active and pane:IsVisible() and pane.census==s and stamp and Q
                and (active.phase=="objectives" or active.phase=="awaiting_hand_in")
                and active.owner==AT.char and stamp.owner==active.owner
                and active.guid==characterKey() and stamp.guid==active.guid
                and active.level==s.level and active.level==read(AT.GetLiveLevelGuideLevel)
                and stamp.faction==read(UnitFactionGroup,"player")
                and active.map==s.currentMap and active.raw==s.rawPlayerMap
                and stamp.rawMapID==active.raw and active.raw==read(C_Map and C_Map.GetBestMapForUnit,"player")
                and active.place.map==active.map and active.place.id==s.currentPlaceID
                and read(IsInInstance)==false and read(IsIndoors)==false
                and read(UnitOnTaxi,"player")==false) then return end
            return scope,active,s,Q
        end
        local pulse
        function frame:ObserveSettlingLevelingWork()
            local scope,active=pulseScope()
            if not scope then pulse=nil;return end
            -- This is a short follow-up to a native progress notice, not
            -- periodic quest-log scanning. Retain the same visible quest
            -- across the normal rebuild that handles the original event.
            pulse={scope=scope,id=active.id,owner=active.owner,guid=active.guid,map=active.raw,level=active.level,left=3}
        end
        function frame:RefreshSettlingLevelingWork()
            local pending=pulse
            if not pending then return end
            local scope,active,s,Q=pulseScope()
            if not scope or scope~=pending.scope or active.id~=pending.id or active.owner~=pending.owner
                or active.guid~=pending.guid or active.raw~=pending.map or active.level~=pending.level then
                pulse=nil;return
            end
            if w:HasQueuedGuideCensus() then return end
            if pending.delay then
                pending.delay=pending.delay-1
                if pending.delay>0 then return end
                pending.delay=nil
            end
            pending.left=pending.left-1
            if pending.left==1 then pending.delay=3 elseif pending.left==0 then pulse=nil end
            local q=active.id
            local entries,count=read(Q.GetNumQuestLogEntries)
            local index=read(Q.GetLogIndexForQuestID,q)
            local row=id(index) and id(entries) and index<=entries and read(Q.GetInfo,index)
            if not (ordinary(count) and type(count)=="number" and count==s.listedQuestCount
                and type(row)=="table" and ordinary(row) and id(row.questID) and row.questID==q
                and ordinary(row.isHeader) and row.isHeader==false and ordinary(row.isHidden) and row.isHidden==false
                and ordinary(row.isTask) and row.isTask~=true and safeTitle(row.title)==active.name
                and ordinary(row.isComplete) and s.listedQuestIDs and s.listedQuestIDs[q]
                and read(Q.IsOnQuest,q)==true and read(Q.IsQuestFlaggedCompleted,q)==false
                and read(Q.IsFailed,q)==false and read(Q.IsQuestDisabledForSession,q)==false
                and active.quest.journeyNativeMap==active.map
                and read(AT.GetLevelGuidePlayerZoneChart,read(Q.GetQuestUiMapID,q,true))==active.map) then return end
            local rows=read(Q.GetQuestObjectives,q)
            local n,done=localOrdinaryObjectives(active.quest,rows)
            if not n then return end
            local ok,ready=pcall(Q.ReadyForTurnIn,q)
            if not ok or not ordinary(ready) then return end
            if ready==true or ready==1 then
                -- A stale positive flag can arrive before the final ordinary
                -- counter. Let the canonical census validate the named hand-in.
                if n==done and (row.isComplete==true or row.isComplete==1)
                    and w:RefreshJourneyEvidence(s.level,s.levelingOfferIdentity) then
                    pulse=nil
                    w.OnJourneyViewChanged()
                    return true
                end
            elseif (ready==nil or ready==false or ready==0)
                and (row.isComplete==nil or row.isComplete==false or row.isComplete==0) then
                local next=pane:ReadCurrentWork(active,rows)
                if next and (next.phase~=active.phase or next.objective~=active.objective or next.hint~=active.hint) then
                    -- Rendering uses the same current census; changing a
                    -- local objective never changes new-offer totals or XP.
                    frame:Update()
                    return true
                end
            end
        end
    end
    pane.localWork=theme.button(pane,"Review local quest",143,28,0,0,function(b)
        local intent=pane.workPress
        pane.workPress=nil
        local before=pane.work
        if not (b:IsShown() and pane:IsShown() and w:IsShown() and frame:IsShown() and parent:IsShown()
            and pane.census==w.result and pane.mode=="leveling" and frame.areaMode=="leveling"
            and before and pane.owner==AT.char and pane.character==characterKey()
            and (intent==nil or sameWork(intent,before)) and read(w.RefreshJourneyEvidence,w)==true) then return end
        frame:Update()
        local fresh=pane.work
        if sameWork(before,fresh) and pane:IsShown() and b:IsShown() then
            read(w.ShowJourneyAreaInBrowser,fresh.place,fresh.quest)
        end
    end)
    pane.localWork:SetScript("OnMouseDown",function(_,mouse)
        if mouse=="LeftButton" then pane.workPress=pane.work or false end
    end)
    local function sameDungeonWork(a,b)
        return type(a)=="table" and type(b)=="table" and a.owner==b.owner and a.guid==b.guid
            and a.level==b.level and a.faction==b.faction and a.mapID==b.mapID
            and a.place.id==b.place.id and a.questID==b.questID and a.label==b.label and a.roster==b.roster
            and a.personal==b.personal and a.detail==b.detail
            and a.stage==b.stage and a.actor==b.actor and a.fee==b.fee and a.spawn==b.spawn and a.xp==b.xp
            and a.recipientMap==b.recipientMap and a.recipientEntity==b.recipientEntity and a.dialogStage==b.dialogStage
    end
    pane.dungeonWork=theme.button(pane,"Review current quest",160,28,0,0,function(b)
        local before,pressed=pane.dungeonReview,pane.dungeonPress
        pane.dungeonPress=nil
        if not (before and (pressed==nil or sameDungeonWork(before,pressed))
            and b:IsShown() and pane:IsShown() and w:IsShown() and frame:IsShown() and parent:IsShown()
            and frame.areaMode=="leveling" and pane.census==w.result and pane.owner==AT.char
            and pane.character==characterKey() and read(w.RefreshJourneyEvidence,w)==true) then return end
        frame:Update()
        if pane:IsShown() and b:IsShown() and sameDungeonWork(before,pane.dungeonReview) then
            read(w.ShowCurrentDungeonWork,pane.dungeonReview)
        end
    end)
    pane.dungeonWork:SetScript("OnMouseDown",function(_,mouse)
        if mouse=="LeftButton" then pane.dungeonPress=pane.dungeonReview or false end
    end)
    pane.dungeonWork:Hide()
    pane:HookScript("OnHide",function()
        pane.remotePlan,pane.catalogJourney=nil,nil
        pane.dungeonReview,pane.dungeonFees=nil,nil;pane.dungeonWork:Hide()
        if pane.dungeonPress then pane.dungeonPress=false end
        pane.work,pane.unlockGate,pane.shownPayout,pane.afterSlot,pane.shownAfterRun=nil,nil,nil,nil,nil
        if pane.unlock then pane.unlock:Hide() end
        if pane.workPress then pane.workPress=false end
        if pane.unlockPress then pane.unlockPress=false end
    end)
    pane.localWork:Hide()
    pane.unlock=theme.button(pane,"Read prerequisite",151,28,0,0,function(b)
        local before=pane.unlockGate
        local pressed=pane.unlockPress
        pane.unlockPress=nil
        if not (before and (pressed==nil or sameRecoveryGate(before,pressed))
            and b:IsShown() and pane:IsShown() and w:IsShown() and frame:IsShown() and parent:IsShown()
            and frame.areaMode=="leveling" and pane.census==w.result
            and pane.owner==AT.char and pane.character==characterKey()
            and read(w.RefreshJourneyEvidence,w)==true) then return end
        frame:Update()
        if pane:IsShown() and b:IsShown() and sameRecoveryGate(before,pane.unlockGate) then
            pane.readingGate=not pane.readingGate
            pane:RenderGate()
        end
    end)
    pane.unlock:SetScript("OnMouseDown",function(_,mouse)
        if mouse=="LeftButton" then pane.unlockPress=pane.unlockGate or false end
    end)
    pane.unlock:Hide()
    function pane:Paint(knownLevel,knownLocation,capped,hasRows)
        self.chapter,self.work,self.unlockGate,self.shownPayout,self.afterSlot,self.remotePlan,self.shownAfterRun=nil,nil,nil,nil,nil,nil,nil
        self.nearbyPickup,self.catalogJourney=nil,nil
        self.resume:Hide();self.localWork:Hide();self.unlock:Hide();self.lastAward:Hide()
        local width=math.max(320,math.min(690,canvas:GetWidth()-OUTER_LEFT-OUTER_RIGHT-48))
        place(self,parent,14,14,width,194)
        place(stripe,self,0,0,3,194)
        local title,summary,nextText,destination
        if not knownLevel then
            title="Waiting for character level"
            summary="Recommendations resume when the game reports your level."
            nextText="The guide won't guess a starting zone or XP reward."
        elseif capped then
            title="Level cap reached"
            summary="Leveling recommendations end here. The dungeon quest guide is still available."
            nextText="Dungeon sections can show unfinished quests and entry requirements."
            destination="dungeons"
        elseif not knownLocation then
            title="Waiting for player location"
            summary="No current location is readable. The guide won't assume where you are."
            nextText=hasRows and "You can preview known areas without creating a route."
                or "Recommendations update once the game reports your location."
            destination=hasRows and frame.areaMode=="leveling" and "rank" or nil
        elseif not w.result.historyLoaded then
            title="No verified starts yet"
            summary="Full quest history is unavailable. Unseen past quests cannot be counted as new work."
            nextText="The guide still checks new offers as the game reports them."
        else
            title="No qualifying quest starts"
            summary="No new starts fit the guide's confirmed offers or recorded leads for this character right now."
            nextText="Moving to another area or checking a quest giver will refresh available offers."
        end
        place(self.tag,self,15,12,width-30,15);self.tag:SetText("LEVELING WORKSPACE")
        place(self.title,self,15,30,width-30,32);self.title:SetText(title)
        place(self.summary,self,15,69,width-31,46);self.summary:SetText(summary)
        place(self.next,self,15,118,width-31,34);self.next:SetText(nextText)
        place(self.action,self,15,154,155,28)
        if self.compare then place(self.compare,self,15,154,128,28) end
        self.destination=destination
        self.action:SetShown(destination~=nil)
        self.action.caption:SetText(destination=="rank" and "Preview Top 10 Zones" or "Open Dungeons")
        self.census,self.mode,self.owner,self.character=w.result,frame.areaMode,AT.char,characterKey()
        self:Show()
    end
    function pane:PaintLatestAward(copy)
        local width,height=self:GetWidth(),self:GetHeight()
        if not copy or height+38>parent:GetHeight() then return end
        place(self,parent,14,14,width,height+24)
        place(stripe,self,0,0,3,height+24)
        place(self.lastAward,self,15,height+2,width-31,18)
        self.lastAward:SetText(copy);self.lastAward:Show()
    end
    function pane:PaintExteriorPrep(work)
        local width,prep=self:GetWidth(),self.exteriorPrep
        local noteY=width<490 and 145 or 132
        local buttonY=noteY+51
        place(self,parent,14,14,width,buttonY+41);place(stripe,self,0,0,3,buttonY+41)
        self.tag:SetText("NEARBY / DUNGEON QUEST")
        self.title:SetText("Continue a quest outside")
        place(self.summary,self,15,69,width-31,noteY-72)
        self.summary:SetText(work.quest.name.."\n"..work.objective)
        place(self.next,self,15,noteY,width-31,46)
        self.next:SetText(("Do this part in %s. You don't need to enter %s for this objective. No route checked.")
            :format(work.area,work.place.name))
        self.action:Hide()
        prep.proof=work
        place(prep,self,15,buttonY,145,28)
        prep:Show()
    end
    function pane:PaintCurrentPartyWork(work)
        self.dungeonReview=work
        self.tag:SetText("HERE / "..work.place.name)
        self.title:SetText("Your current dungeon")
        self.summary:SetText(work.personal and work.detail and (work.quest.name.."\n"..work.detail) or work.label)
        local handin,pickup=work.stage=="turn_in",work.stage=="pickup"
        local exit=work.stage=="after_run_turn_in"
        local preparation=work.stage=="quest_preparation"
        local openHandIn=work.stage=="open_hand_in"
        if preparation then self.title:SetText("Your next dungeon step")
        elseif openHandIn then self.title:SetText("Hand-in open now")
        elseif pickup then self.title:SetText("Pickup open now") end
        if exit and frame.NoteDungeonExitWork then frame:NoteDungeonExitWork(work) end
        if exit or preparation or openHandIn then
            local width=self:GetWidth()
            place(self,parent,14,14,width,226);place(stripe,self,0,0,3,226)
            place(self.summary,self,15,69,width-31,64)
            place(self.next,self,15,139,width-31,39)
        end
        self.next:SetText(exit and "Keep playing your current run. Review the verified recipient before leaving."
            or openHandIn and "Review the quest here, then finish it in WoW’s open dialog."
            or preparation and "For this quest only. This does not plot a route or change your tracking."
            or handin and "Hand in the completed quest here. This does not estimate XP or plot a route."
            or pickup and ("%s reported XP after hand-in. Accept in WoW if you want this quest."):format(rewardNumber(work.xp))
            or work.personal and "Review your objectives on this floor. Party readiness and routes aren't verified."
            or "Your party is nearby on this floor. Review this quest's objectives; no new pickup or XP estimate.")
        self.dungeonWork.caption:SetText(exit and "Review after-run hand-in" or preparation and "Review quest step"
            or openHandIn and "Review open hand-in" or handin and "Review hand-in" or pickup and "Review current pickup"
            or work.personal and "Review your quest" or "Review current quest")
        self.action:Hide()
        place(self.dungeonWork,self,15,(exit or preparation or openHandIn) and 184 or 154,exit and 200 or 160,28)
        self.dungeonWork:Show()
    end
    function pane:PaintDungeonPickupPoint(plan,step)
        local t=plan.token
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[t.questID]
        local name=def and safeTitle(def[9])
        local chart=safeTitle(w.result and w.result.currentPlaceName)
        if not (name and chart and t.method=="map_offer" and step.routeEvidence=="scene"
            and safeTitle(step.actor) and type(step.x)=="number" and step.x>0 and step.x<1
            and type(step.y)=="number" and step.y>0 and step.y<1) then return end
        local width=self:GetWidth()
        local compact=width<480
        local height=compact and 235 or 220
        place(self,parent,14,14,width,height);place(stripe,self,0,0,3,height)
        place(self.title,self,15,30,width-31,42)
        place(self.summary,self,15,75,width-31,compact and 58 or 48)
        place(self.next,self,15,compact and 137 or 128,width-31,45)
        self.title:SetText(name)
        self.summary:SetText(("Pick up from %s\n%s (%.1f, %.1f)"):format(step.actor,chart,step.x*100,step.y*100))
        local e=plan.evidence
        local payout=id(e.reportedXP) and ("%s reported XP after hand-in."):format(rewardNumber(e.reportedXP))
            or id(e.estimatedXP) and ("About %s XP after hand-in (estimate)."):format(rewardNumber(e.estimatedXP))
            or "Quest XP not confirmed."
        local band=plan.readiness.prepAboveBand and "Above the normal run range. "
            or plan.readiness.prepBelowBand and "Below the normal run range. " or ""
        self.next:SetText(payout.."\n"..band.."Check party and entry before travel. No route verified.")
        place(self.compare,self,15,height-39,128,28)
        self.compare.caption:SetText("Review pickup")
        self.compare:Show()
        return true
    end
    function pane:PaintStalledWork(work)
        self.tag:SetText("ALREADY IN YOUR LOG / ON HOLD")
        self.title:SetText(work.phase=="failed" and "A local quest failed" or "A local quest is unavailable")
        self.summary:SetText(work.name)
        self.next:SetText(work.phase=="failed" and "Check the quest log for how to retry. No XP or route is counted."
            or "WoW reports this quest unavailable for this session. No XP or route is counted.")
    end
    function pane:PaintReputationWork(work)
        self.tag:SetText("ALREADY IN YOUR LOG / REPUTATION")
        self.title:SetText(work.ready and "Reputation before hand-in" or "Reputation for your current quest")
        self.summary:SetText(work.name..(work.objective and ("\nNext: "..work.objective) or ""))
        self.next:SetText(work.hint.." XP is not counted while the requirement is unmet or unverified.")
        local width=self:GetWidth()
        place(self,parent,14,14,width,220);place(stripe,self,0,0,3,220)
        place(self.summary,self,15,69,width-31,51)
        place(self.next,self,15,125,width-31,69)
    end
    function pane:RenderGate()
        local g=self.unlockGate
        local width=self:GetWidth()
        place(self,parent,14,14,width,223);place(stripe,self,0,0,3,223)
        place(self.summary,self,15,68,width-31,53)
        place(self.next,self,15,123,width-31,52)
        local sameName=g.nextName==g.name
        local nextName=g.nextName..(sameName and id(g.nextLevel) and (" (quest level %d)"):format(g.nextLevel) or "")
        local point=g.x and g.y and (" (%.1f, %.1f)"):format(g.x*100,g.y*100) or ""
        self.title:SetText("Open the next chapter")
        self.summary:SetText(("Pick up %s from %s%s."):format(g.name,g.actor,point))
        local label=g.zero and "Confirmed 0 XP." or "Low XP."
        self.next:SetText(self.readingGate and ((safeTitle(read(AT.GetLevelingFieldGoal,g.quest)) or "Read the quest at the giver.")
            .." The next pickup is unconfirmed.") or (label.." After hand-in, check "..g.nextActor.." for "..nextName..". Pickup unconfirmed."))
        place(self.action,self,15,181,135,28)
        place(self.unlock,self,160,181,145,28)
        self.unlock.caption:SetText(self.readingGate and "Show next chapter" or "Read prerequisite")
        self.unlock:Show()
    end
    function pane:PaintLocalOfferWait(hasZones)
        self.title:SetText("Waiting for local quest offers")
        self.summary:SetText("WoW hasn't reported a readable quest list for your current zone. This doesn't mean you're out of quests.")
        self.next:SetText(hasZones and "Compare known zones while WoW loads local offers. Catalog quests aren't live pickups."
            or "The guide checks local offers again when the game reports them.")
    end
    function pane:PaintKnownRemotePlan(plan)
        self.remotePlan=plan
        local width=self:GetWidth()
        place(self,parent,14,14,width,229);place(stripe,self,0,0,3,229)
        self.tag:SetText("LOCAL OFFERS LOADING")
        self.title:SetText("A verified plan elsewhere")
        self.summary:SetText(("%s\n%d confirmed %s / %s reported XP after hand-ins."):format(
            plan.name,plan.count,plan.count==1 and "pickup" or "pickups",rewardNumber(plan.xp)))
        self.next:SetText("Local offers aren't readable yet. Preview this option without choosing a destination or changing your pin.")
        place(self.summary,self,15,68,width-31,59)
        place(self.next,self,15,130,width-31,49)
        self.destination="known_remote"
        self.action.caption:SetText("Preview verified plan")
        place(self.action,self,15,187,162,28)
        self.action:Show()
    end
    function pane:PaintScoutRecovery(why,hasZones,areas,gate,work)
        local catalogFallback
        local here=safeTitle(w.result.currentPlaceName)
        self.work=work
        local check
        local rep,fee,materials
        for _,a in ipairs(areas or {}) do
            if (a.materialChecks or 0)>0 then
                for _,row in ipairs(a.blocked) do
                    if row.action=="materials_check" and row.offerMap==w.result.currentMap
                        and (not materials or row.id<materials.id) then materials=row end
                end
            end
            if (a.feeStarts or 0)>0 and a.here then
                for _,row in ipairs(a.rows) do if row.fee and (not fee or row.id<fee.id) then fee=row end end
            end
            if (a.reputationStarts or 0)>0 then
                for _,entry in ipairs(a.blocked) do
                    if entry.localOffer and entry.requirement and (not rep or entry.id<rep.id) then rep=entry end
                end
            end
            if a.here and a.map==w.result.currentMap and a.confirmed==0 and (a.projectedCount or 0)>0 then
                local r=a.rows[1]
                if r and r.projected and not r.actionable then check=r end
                break
            end
        end
        self.tag:SetText(here and ("HERE / "..here) or "LEVELING WORKSPACE")
        if self.work and self.work.phase=="awaiting_hand_in" then
            self.tag:SetText("ALREADY IN YOUR LOG / HAND-IN PENDING")
            self.title:SetText("Objectives complete")
            local total=self.work.settled
            self.summary:SetText(("%s\n%d of %d reported objectives complete."):format(self.work.name,total,total))
            self.next:SetText("Wait for WoW to confirm that this quest can be turned in.")
        elseif self.work then
            local q=self.work
            self.title:SetText(q.phase=="turn_in" and "Turn in a quest here"
                or q.textOnly and "Continue your current quest" or "Continue a quest here")
            local recipient=q.actor and q.actor..(q.neighborhood and " in "..q.neighborhood or "")
            self.summary:SetText(q.phase=="turn_in" and ("%s / Return to %s."):format(q.name,recipient)
                or q.name.."\n"..(q.hint or q.objective or "Review your current objectives."))
            self.afterSlot=why=="full" and q.phase=="turn_in"
                and afterFreeSlot(w.result,frame.activityContextForBoard,frame.activityCache,q,areas) or nil
            self.next:SetText(self.afterSlot and ("After hand-in, recheck %s with the same NPC when a slot opens."):format(self.afterSlot.name)
                or why=="full" and "Your quest log is full. Finish a quest to make room for a new pickup."
                or "No new leveling pickup is verified. This quest is already in your log.")
            self.localWork.caption:SetText(q.textOnly and q.phase=="turn_in" and "Review hand-in"
                or q.textOnly and "Review quest steps" or "Review local quest")
            local actionY=154
            if q.textOnly then
                self.tag:SetText(q.phase=="turn_in" and "NEXT ACTION / READY TO HAND IN"
                    or "NEXT ACTION / ALREADY IN YOUR LOG")
                local detail=q.phase=="turn_in" and (self.afterSlot
                    and ("After hand-in, recheck "..self.afterSlot.name.." with the same NPC. ")
                    or why=="full" and "Hand in to free a quest slot. " or "The game reports this quest ready. ")
                    or (q.hint and ("Current objective: "..q.objective.."\n") or "")
                        ..(q.team or "")..(why=="full" and "Quest log full. " or "")
                self.next:SetText(detail.."No verified route for this step.")
                local width=self:GetWidth()
                local compact=width<490
                local body,note=compact and 82 or 61,compact and 58 or 45
                actionY=79+body+note
                local height=actionY+41
                place(self,parent,14,14,width,height);place(stripe,self,0,0,3,height)
                place(self.summary,self,15,68,width-31,body)
                place(self.next,self,15,71+body,width-31,note)
                place(self.action,self,171,actionY,compact and 135 or 155,28)
            end
            place(self.localWork,self,q.textOnly and 15 or hasZones and 181 or 15,actionY,143,28)
            self.localWork:Show()
        elseif why=="local_unreadable" then
            self:PaintLocalOfferWait(hasZones)
            catalogFallback=true
        elseif check then
            catalogFallback=true
            local proof=check.projected
            self.tag:SetText(here and ("CHAPTER CHECK / "..here) or "LOCAL CHAPTER CHECK")
            self.title:SetText("Check the next chapter nearby")
            self.summary:SetText(("%s / %s (%s)."):format(check.name,proof.actor,check.recordedPoint))
            local xp=proof.estimatedXP and ("~"..rewardNumber(proof.estimatedXP).." XP if offered.") or "XP unknown."
            local paid=proof.priorCount>1 and ("Completed all "..proof.priorCount.." required steps.")
                or proof.priorTitle==check.name and "Previous step completed."
                or ("Completed "..proof.priorTitle..".")
            self.next:SetText(("%s %s %s"):format(paid,
                why=="full" and "Log full; pickup unconfirmed." or "Pickup unconfirmed.",xp))
        elseif gate and why~="full" then
            if not sameRecoveryGate(self.lastGate,gate) then self.readingGate=nil end
            self.unlockGate,self.lastGate=gate,gate
            self.tag:SetText("CHAPTER PREREQUISITE / "..(here or "HERE"))
            self:RenderGate()
        elseif why=="full" then
            self.title:SetText("Your quest log is full")
            self.summary:SetText("No new quest can be picked up yet. Finish or turn in a quest to free a slot.")
            self.next:SetText(hasZones and "Compare areas without changing your current plan or pin."
                or "The guide will check again when you have room.")
        elseif fee then
            self.title:SetText("A quest offer here needs coins before payout")
            self.summary:SetText(fee.name.." is offered. You can accept it if there is room.")
            self.next:SetText(AT.LevelingForecastFeeText(fee.fee)
                ..(fee.fee.reportedXP and (" %d XP after requirements."):format(fee.fee.reportedXP) or ""))
        elseif rep then
            self.title:SetText("A quest offer here needs reputation for XP")
            self.summary:SetText(rep.name.." is offered. It can be accepted now if there's space.")
            self.next:SetText(rep.requirement.." This reward isn't counted yet.")
        elseif materials then
            self.title:SetText("Check the quest items in your bags")
            self.summary:SetText(("%s is offered%s in %s."):format(materials.name,
                materials.giver and (" by "..materials.giver) or "",materials.offerPlaceName))
            self.next:SetText(("Recorded work: %s. Bag count unavailable; travel may not be needed. %s")
                :format(materials.objectiveArea,materials.xp and (rewardNumber(materials.xp)
                    .." reported XP after completion, not counted in the plan.") or "No XP reported."))
        elseif why=="group_deferred" then
            self.title:SetText("No leveling pickup fits this party choice")
            self.summary:SetText("The confirmed offers with possible XP have group suggestions outside your current plan.")
            local first=frame.activityBestArea
            for i,q in ipairs(first and first.rows or {}) do
                if i>12 then break end
                local note=q.actionable and q.partyDeferred and not knownNoXP(q) and groupNotice(q.groupAdvice)
                if note then
                    self.summary:SetText(("Confirmed offer: %s. %s."):format(q.name,note))
                    break
                end
            end
            self.next:SetText("Compare these quests in Top 10, or change your party choice to see a suitable plan.")
        else
            -- Keep any useful scout or reoffer above. Add a truthful
            -- recovery only where the owned chapter otherwise vanishes.
            local desk=parent.fieldGuide
            local departed=why=="scout" and desk and desk:ConfirmedChapterDeparture()
            if departed then self:PaintChapter(departed,hasZones);return end
            local work=why=="scout" and frame:RememberMainOutdoorDungeonWork(self)
            if work then
                self.tag:SetText("NEXT ACTION / ALREADY IN YOUR LOG")
                self.title:SetText("Continue your current quest")
                self.summary:SetText(work.name.."\n"..work.text)
                self.next:SetText("No verified route for this step.")
            else
                local snapshot=w.result
                local proof=why=="scout" and frame.areaMode=="leveling" and snapshot.levelingOffChartContact
                local follow=parent.expeditionFollow
                if proof and not (gate or snapshot.localStarterUnreadable or frame.dungeonManualOwner
                    or not desk or desk.preview or desk.followHere or desk.chosen or desk.chapterRun
                    or desk.roadbook or desk.focusStamp or desk.reading or follow and follow:HasAcceptedIntent())
                    and proof.owner==AT.char and proof.guid==characterKey()
                    and proof.faction==read(UnitFactionGroup,"player") and proof.level==read(AT.GetLiveLevelGuideLevel)
                    and proof.map==snapshot.currentMap and proof.rawMap==read(C_Map and C_Map.GetBestMapForUnit,"player")
                    and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false and read(IsInRaid)==false
                    and safeTitle(proof.title) and safeTitle(proof.actor) and safeTitle(proof.priorTitle) then
                    self.tag:SetText(here and ("CHAPTER CHECK / "..here) or "LOCAL CHAPTER CHECK")
                    self.title:SetText("Check the next chapter nearby")
                    self.summary:SetText(("%s / Ask %s about this quest."):format(proof.title,proof.actor))
                    local paid=proof.priorCount>1 and ("Completed all "..proof.priorCount.." required steps.")
                        or proof.priorTitle==proof.title and "Previous step completed."
                        or ("Completed "..proof.priorTitle..".")
                    self.next:SetText(paid.." Pickup unconfirmed. XP not verified.")
                else
                    catalogFallback=true
                    self.title:SetText("No verified leveling pickup")
                    self.summary:SetText("Recorded leads aren't confirmed quests. There isn't a verified reason to travel for them.")
                    self.next:SetText("The guide updates as the game reports new offers or quest history.")
                end
            end
        end
        self.destination="rank"
        self.action.caption:SetText("Preview Top 10 Zones")
        self.action:SetShown(hasZones)
        return catalogFallback
    end
    function pane:PaintCatalogJourney(plan,waiting)
        local width=self:GetWidth()
        local compact=width<490
        local body,note=compact and 77 or 62,compact and 86 or 67
        local y=76+body+note
        place(self,parent,14,14,width,y+43);place(stripe,self,0,0,3,y+43)
        place(self.title,self,15,30,width-31,34)
        place(self.summary,self,15,68,width-31,body);place(self.next,self,15,72+body,width-31,note)
        place(self.action,self,15,y,159,28)
        self.catalogJourney=true
        self.tag:SetText("LEVELING PLAN / RECORDED START")
        self.title:SetText("Leveling option: "..plan.zone)
        if plan.quest then
            self.summary:SetText(("%s %s about %s%s."):format(plan.here and "First stop: ask" or "Recorded contact: ask",
                plan.actor,plan.quest,plan.point and (" ("..plan.point..")") or ""))
        else
            self.summary:SetText(plan.blocked and "Scout this zone; recorded prerequisites are still unfinished."
                or plan.uncertain and "Scout this zone; prerequisite completion is not verified."
                or "Scout this zone; no specific pickup contact is verified.")
        end
        local prior=plan.prior and ("After "..plan.prior..". ") or ""
        self.next:SetText(("%s%d recorded %s here. %s %s%s"):format(prior,plan.count,
            plan.count==1 and "start" or "starts",waiting and "Local offers are loading; pickup not confirmed." or "Pickup not confirmed.",
            plan.estimate and ("~"..rewardNumber(plan.estimate).." XP if offered.") or "XP unknown.",
            plan.here and "" or plan.nearby and (" Local alternative: "..plan.nearby..".") or " Verify access before traveling."))
        self.destination="rank";self.action.caption:SetText("Compare leveling zones");self.action:Show()
    end
    function pane:PaintNearbyFinish(work,areas)
        self:PaintScoutRecovery("nearby",#areas>0,areas,nil,work)
        self.tag:SetText("NEXT ACTION / READY NEARBY")
        self.title:SetText("Hand in nearby before leaving")
        local pick=frame:GetLevelingColdScope()
            and nearbyReadyPickup(w.result,work,frame.activityBoardZones,frame.activityBestArea) or nil
        self.nearbyPickup=pick
        local now=("%s reported XP at hand-in / %d yd direct. No walking path verified.")
            :format(rewardNumber(work.xp),math.floor(work.yards+.5))
        if pick then
            local width=self:GetWidth()
            local compact=width<490
            local body,note=compact and 70 or 56,compact and 98 or 77
            local y=78+body+note
            place(self,parent,14,14,width,y+40);place(stripe,self,0,0,3,y+40)
            place(self.summary,self,15,68,width-31,body)
            place(self.next,self,15,73+body,width-31,note)
            place(self.localWork,self,15,y,143,28)
            place(self.action,self,171,y,compact and 135 or 155,28)
            self.next:SetText(now..("\nThen, if still offered: %s at the same NPC. %s reported XP after completing it.")
                :format(pick.name,rewardNumber(pick.xp)))
        else
            self.next:SetText(("%s reported XP / %d yd direct. Hand in manually; no walking path is verified.")
                :format(rewardNumber(work.xp),math.floor(work.yards+.5)))
        end
    end
    function pane:HasWithdrawnNearbyPickup(s,work)
        -- Existing ready-pane motion/XP tick only: recheck the already
        -- shown candidate, never search for a new pickup on this path.
        return self.nearbyPickup and work and not nearbyReadyPickupAvailable(s,work,self.nearbyPickup)
    end
    function pane:PaintFinalNearbyObjective(work,areas)
        self:PaintScoutRecovery("nearby",#areas>0,areas,nil,work)
        self.tag:SetText("NEXT ACTION / FINAL OBJECTIVE")
        self.title:SetText("Finish one nearby objective")
        self.summary:SetText(work.name.."\n"..work.objective)
        self.next:SetText(("%s reported XP after hand-in / objective marker %d yd direct. No walking path verified.")
            :format(rewardNumber(work.xp),math.floor(math.sqrt(work.finalDistance)+.5)))
    end
    function pane:PaintAfterRunHandIn(plan,nearby)
        local step=plan.steps[1]
        self.shownAfterRun=plan
        self.tag:SetText(nearby and "READY NOW / DUNGEON HAND-IN" or "AFTER THE RUN / READY NEARBY")
        self.title:SetText("Hand in your dungeon quest")
        self.summary:SetText(("Hand in %s to %s."):format(plan.title,step.actor))
        self.next:SetText(nearby and ("%s reported XP / %d yd direct. Hand in manually; no route verified.")
            :format(rewardNumber(plan.evidence.reportedXP),math.floor(plan.directYards+.5))
            or ("%s reported XP. Hand in manually; no route is verified."):format(rewardNumber(plan.evidence.reportedXP)))
        self.compare.caption:SetText("Review hand-in")
        self.compare:Show()
        self.destination="rank"
        self.action.caption:SetText("Compare zones")
        place(self.action,self,151,154,155,28)
        self.action:Show()
    end
    function pane:UpdatePayoutGap(payout)
        local prompt=payout.token and payout.token.method=="native_reward_dialog"
            and "You need %s XP. Finish the open hand-in in WoW."
            or "You need %s XP. Hand in manually; no walking path is verified."
        self.next:SetText(prompt:format(rewardNumber(payout.evidence.xpToLevel)))
        self.shownPayout=payout
    end
    function pane:PaintLevelingPayout(payout,showAlternatives)
        self.title:SetText(payout.token and payout.token.method=="native_reward_dialog"
            and "This open hand-in can level you up" or "A nearby hand-in can level you up")
        self.summary:SetText((payout.evidence.available>1 and "Complete %s with %s for %s XP."
            or "Hand in %s to %s for %s XP."):format(payout.title,payout.steps[1].actor,rewardNumber(payout.evidence.reportedXP)))
        self:UpdatePayoutGap(payout)
        self.compare.caption:SetText(payout.evidence.available>1 and "Review hand-ins" or "Review hand-in")
        self.compare:Show()
        if showAlternatives then
            self.tag:SetText("NEXT ACTION / READY HAND-IN")
            self.destination="rank"
            self.action.caption:SetText("Compare zones")
            place(self.action,self,151,154,155,28)
            self.action:Show()
        end
    end
    function pane:PaintChapter(chapter,hasZones)
        self:Paint(true,true,false,hasZones)
        self.chapter=chapter
        self.tag:SetText(chapter.scope.oneSlot and "FOLLOWING ONE-SLOT PLAN" or "FOLLOWING CHAPTER")
        self.title:SetText(chapter.stage)
        self.summary:SetText((chapter.current and "Selected step: " or "Recorded next: ")..chapter.title.."  /  "..chapter.actor)
        self.next:SetText(chapter.note)
        self.action.caption:SetText("Compare zones")
        self.destination="rank"
        self.action:SetShown(hasZones)
        place(self.resume,self,hasZones and 181 or 15,154,114,28)
        self.resume:SetShown(chapter.allowResume~=false)
    end
    return pane
end

function AT.CreateLevelGuideBatchView(w,canvas,theme)
    if not model() then return end
    local dynamic=w.dynamicLevelGuide==true
    local frame=CreateFrame("Frame",nil,canvas)
    frame:SetPoint("TOPLEFT",canvas,"TOPLEFT",OUTER_LEFT,-JOURNEY_TOP)
    frame:SetPoint("BOTTOMRIGHT",canvas,"BOTTOMRIGHT",-OUTER_RIGHT,JOURNEY_BOTTOM)
    frame:SetFrameLevel(canvas:GetFrameLevel()+60)
    frame:EnableMouse(true)
    theme.fill(frame,nil,{.085,.083,.078,1}):SetAllPoints()
    if frame.SetClipsChildren then frame:SetClipsChildren(true) end
    local hero=theme.fill(frame,"BORDER",{.128,.111,.082,1})
    hero:SetPoint("TOPLEFT",8,-5)
    local accent=theme.fill(frame,"ARTWORK",{.82,.60,.29,1})
    accent:SetPoint("TOPLEFT",8,-5);accent:SetSize(2,130)
    local title=theme.label(frame,"GameFontNormalHuge",dynamic and "Level Guide" or "Leveling journey",{1,.79,.48,1})
    title:SetPoint("TOPLEFT",65,-10)
    local overview=theme.label(frame,"GameFontHighlightSmall","",{.90,.80,.65,1})
    overview:SetPoint("TOPLEFT",66,-41)
    local sigilBack=theme.fill(frame,"ARTWORK",{.21,.17,.11,1})
    sigilBack:SetPoint("TOPLEFT",19,-38);sigilBack:SetSize(38,39)
    local sigil=frame:CreateTexture(nil,"OVERLAY")
    sigil:SetPoint("CENTER",sigilBack,"CENTER",0,0);sigil:SetSize(23,30)
    local progressBack=theme.fill(frame,"BORDER",{.23,.20,.14,1})
    progressBack:SetPoint("TOPLEFT",66,-128);progressBack:SetHeight(3)
    local progressFill=theme.fill(frame,"ARTWORK",{.47,.77,.48,1})
    progressFill:SetPoint("TOPLEFT",progressBack,"TOPLEFT");progressFill:SetHeight(3)
    local planTitle=theme.label(frame,"GameFontNormal",dynamic and "Quest steps here" or "Journey steps",{1,.79,.48,1})
    planTitle:SetPoint("TOPLEFT",14,-173)
    local chartTitle=theme.label(frame,"GameFontNormal","Step map",{1,.79,.48,1})
    frame.chart=theme.journeyChart and theme.journeyChart(frame)
    local detailTitle=theme.label(frame,"GameFontNormal","",{1,.79,.48,1})
    local detailBody=theme.label(frame,"GameFontHighlightSmall","",{.90,.84,.75,1})
    detailTitle:SetWordWrap(false)
    detailBody:SetWordWrap(true)
    if not frame.chart then chartTitle:Hide();detailTitle:Hide();detailBody:Hide() end
    frame.detailTitle,frame.detailBody=detailTitle,detailBody
    local hint=theme.label(frame,"GameFontHighlightSmall","")
    hint:SetPoint("TOPLEFT",66,-98)
    hint:SetWordWrap(false)
    local buildFeedback=theme.label(frame,"GameFontHighlightSmall","")
    buildFeedback:SetPoint("TOPLEFT",66,-117)
    buildFeedback:SetWordWrap(false)
    frame.buildFeedback=buildFeedback
    local nextLine=theme.label(frame,"GameFontNormalLarge","",{1,.92,.77,1})
    nextLine:SetPoint("TOPLEFT",66,-61)
    local currentAction=theme.label(frame,"GameFontHighlightSmall","")
    currentAction:SetPoint("TOPLEFT",66,-79)
    currentAction:SetWordWrap(false)
    local controls=CreateFrame("Frame",nil,frame)
    controls:SetPoint("TOPLEFT",14,-140)
    controls:SetSize(706,25)
    frame.rows={}
    local offset,revision=1,0
    local current,owner,notice,built,inspected
    local acceptedLocal,openedOffer,closedBagOffer
    local dungeon=false
    local storeName="levelGuideBatchPilotRecords"
    local function previewPreference(key,name,value,valid)
        local character=AT.char
        if type(character)~="table" or not key or characterKey()~=key then return end
        local prefs=character[name]
        if prefs==nil and valid(value) then prefs={};character[name]=prefs end
        if type(prefs)~="table" then return end
        if valid(value) then prefs[key]=value end
        if valid(prefs[key]) then return prefs[key] end
    end
    local function isBool(v) return type(v)=="boolean" end
    local function isStrategy(v) return v=="balanced" or v=="quick" or v=="experience" end
    local function dungeonPreference(key,value)
        return previewPreference(key,"levelGuideJourneyDungeonPreferences",value,isBool)
    end
    local function strategyPreference(key,value)
        return previewPreference(key,"levelGuideJourneyStrategyPreferences",value,isStrategy)
    end
    local function records()
        local character=AT.char
        if type(character)~="table" then return end
        local all=character[storeName]
        if all==nil or type(all)=="table" then return character,all end
    end
    local function save(key,record)
        local character,all=records()
        if not character or not key or characterKey()~=key then return false end
        if not all then all={};character[storeName]=all end
        all[key]=record
        return true
    end
    local function resolve()
        local m,key=model(),characterKey()
        if not m then return end
        if not key then
            current,owner,offset,notice,dungeon,acceptedLocal,openedOffer,closedBagOffer=nil,nil,1,nil,false,nil,nil,nil
            w.journeyStrategy="balanced"
            return m,"local-preview",false
        end
        if owner~=key then
            owner,current,offset,notice,acceptedLocal,inspected,openedOffer,closedBagOffer=key,nil,1,nil,nil,nil,nil,nil
            local c,all=records()
            local saved=all and all[key]
            if not dynamic and c and saved then current=read(m.Restore,key,saved); if not current then notice="Saved plan could not be verified." end end
            local preference,strategy=dungeonPreference(key),strategyPreference(key)
            if current then
                dungeon=current.record.dungeons==true
                -- Preserve a legacy plan choice without creating a plan or
                -- overriding an independently saved preview preference.
                if preference==nil then dungeonPreference(key,dungeon) end
                w.journeyStrategy=current.record.strategy or "balanced"
                if strategy==nil then strategyPreference(key,w.journeyStrategy) end
            else
                dungeon,w.journeyStrategy=preference==true,strategy or "balanced"
            end
        end
        return m,key,true
    end
    local pickupMotion,pickupElapsed
    local function inputs(plan)
        pickupMotion=nil
        local map,placeID=location(w.result)
        local within
        if plan then
            within={}
            for _,q in ipairs(plan.record.ids) do
                -- Keep false for skipped IDs: exclude them from ranked work
                -- without treating them as discoveries outside the plan.
                within[q]=not plan.record.skipped[q]
            end
        end
        local b,ids,hasLocal,outsideHeld,outsidePickup,outsideVerified,outsideObjective=gather(w,map,placeID,dungeon,within,dynamic)
        if id(map) and #ids>0 and AT.BuildJourneyRecommendations then
            local localPlaces,evidence,wanted,groups={},{},{},{}
            local origin,sampled,withPosition=nil,false,0
            local function originForPickup()
                if not sampled then
                    sampled=true
                    if read(IsInInstance)==false then origin=currentRankingPosition(map) end
                end
                return origin
            end
            for _,q in ipairs(ids) do
                wanted[q]=true
                local source=b[q]
                local f=facts(q,source,w.result,source.offer)
                local place=source.place
                local group=place.kind
                local p=groups[group]
                if not p then
                    p={id=placeID or place.id,map=map,kind=group,name=place.name,quests={}}
                    groups[group]=p
                    localPlaces[#localPlaces+1]=p
                end
                p.quests[#p.quests+1]=source.q
                local nearby
                if w.journeyStrategy=="quick" and source.offer and f.eligible==true and f.turnedIn==false then
                    nearby=pickupProximity(source.q,place,map,originForPickup)
                    if nearby then withPosition=withPosition+1 end
                end
                evidence[q]={completed=f.turnedIn,offer=source.offer,eligible=f.eligible,proximity=nearby}
            end
            if withPosition>=2 then pickupMotion=origin
            else
                -- A lone distance is not a comparison with an unknown
                -- offer location. Keep the neutral strategy in this case.
                for _,signal in pairs(evidence) do signal.proximity=nil end
            end
            local r=read(AT.BuildJourneyRecommendations,{places=localPlaces,completed=w.result and w.result.completed}, {
                zoneID=map,dungeons=dungeon,freeSlots=questlogSlots(C_QuestLog,w.result),
                faction=read(UnitFactionGroup,"player"),level=w.result and w.result.level,
                strategy=w.journeyStrategy,signals=evidence,limit=CAP,
            })
            if r then
                local order,added={},{}
                local levelingAction
                if dynamic and not plan and id(w.result.level) and w.result.level<60 then
                    for _,row in ipairs(r.actions or {}) do
                        local source=b[row.id]
                        if wanted[row.id] and source and not source.q.lowXP and row.xp>0 then
                            levelingAction=true;break
                        end
                    end
                end
                local deferred={}
                local function append(q,includeGray)
                    -- Keep zero-XP work visible, but put actionable leveling
                    -- work first. A gray hand-in can still free a full log.
                    local source=b[q]
                    if levelingAction and source and source.q.lowXP and not includeGray then
                        deferred[#deferred+1]=q;return
                    end
                    if id(q) and not added[q] and #order<CAP then
                        order[#order+1]=q;added[q]=true
                    end
                end
                for _,row in ipairs(r.actions or {}) do if wanted[row.id] then append(row.id) end end
                for _,row in ipairs(r.blocked or {}) do if wanted[row.id] then append(row.id) end end
                for _,q in ipairs(ids) do append(q) end
                for _,step in ipairs(r.sequence and r.sequence.steps or {}) do
                    if step.previewOnly and id(step.id) and not added[step.id]
                        and (not within or within[step.id]) then append(step.id) end
                end
                for _,q in ipairs(deferred) do append(q,true) end
                ids=order
            end
        end
        -- Also enforce the visible limit if recommendation evaluation failed.
        for i=#ids,CAP+1,-1 do ids[i]=nil end
        return map,b,ids,hasLocal,outsideHeld,outsidePickup,outsideVerified,outsideObjective
    end
    local function live(map,by,session,order)
        local state={}
        if session then
            local here=map==session.record.map
            for _,q in ipairs(session.record.ids) do
                local source=by[q]
                -- A saved step can have a genuinely local alternate giver
                -- after travel. Require the current exact offer; never revive
                -- it from a remote POI, a recorded lead, or a saved ID alone.
                state[q]=facts(q,source,w.result,source and source.localAction and source.offer)
            end
            if AT.GetLevelGuidePaymentWaits and w.result and (w.result.woolPair or w.result.silkPair) then
                local waits=AT.GetLevelGuidePaymentWaits(w.result,function(q)
                    local o=state[q]
                    return o and o.held==true and o.ready==true and o.turnedIn~=true
                        and o.eligible~=false and not session.record.skipped[q]
                end)
                for q in pairs(waits) do state[q].waitingForMaterials=true end
            end
            if not here then
                -- The saved anchor controls membership, not today's action
                -- priority. After travel, rank only fresh local members.
                -- Preview-only steps must not reorder remote held work.
                local localOrder={}
                for _,q in ipairs(order) do
                    if by[q] and by[q].localAction then localOrder[#localOrder+1]=q end
                end
                order=localOrder
            end
        end
        -- An empty local preview can still use verified free quest-log
        -- space when considering a remote pickup.
        local slots=questlogSlots(C_QuestLog,w.result)
        local full
        if slots~=nil then full=slots==0 end
        return state,{logFull=full,freeSlots=slots,dungeons=dungeon,order=order}
    end
    local function refreshEvidence()
        if w.RefreshJourneyEvidence then return w:RefreshJourneyEvidence() end
        local result=read(AT.BuildLevelGuide,nil,w.size)
        if type(result)~="table" then return false end
        w.result=result
        return true
    end
    local function preview(m,key,map,ids)
        if current then return current end
        if m and key and id(map) and #ids>0 then return read(m.Create,key,"journey-preview",map,ids,dungeon) end
    end
    local function verifiedLocalPreview(qid,by)
        local _,placeID=location(w.result)
        local source=by and by[qid]
        local q=source and source.q
        if not source or not source.localAction then return end
        local kind,actor=directLocalOffer(q,placeID)
        if not kind then return end
        local observed=facts(qid,source,w.result,true)
        if observed.held==false and observed.turnedIn==false and observed.eligible==true then return q,kind,actor end
    end
    function frame:RememberClosedBagOffer()
        closedBagOffer=nil
        local key=characterKey()
        local q=frame:IsShown() and not frame.areaPicker:IsShown() and frame.localOfferKind=="bag"
            and frame.nextStatus=="pick_up" and frame.nextRecord
        local chart=frame.localOfferPreview
        local heldItem=q and q.journeyCarriedStartItem
        local carried=w.result and w.result.carriedStarts
        if key and key==owner and current and current.active and q and id(q.id) and q.id==frame.nextQuest
            and id(chart) and id(heldItem) and carried and carried[q.id]==heldItem and not current.record.skipped[q.id] then
            closedBagOffer={id=q.id,item=heldItem,map=chart,owner=key,character=AT.char,record=current.record}
        end
    end
    function frame:ForgetClosedBagOffer(keepMap,checkMapPickup)
        if checkMapPickup and openedOffer and openedOffer.objectiveMap
            and (keepMap==false or id(keepMap) and openedOffer.map~=keepMap) then openedOffer=nil end
        if closedBagOffer and closedBagOffer.map~=keepMap then closedBagOffer=nil end
    end
    -- This is a session-only continuation of the exact offer already
    -- shown in Here now. It never changes the saved Journey membership.
    function frame:ObserveLocalAcceptance(qid,accepted,liveMap,event)
        local expedition=self.areaPicker and self.areaPicker.expeditionFollow
        if expedition then expedition:Observe(qid,accepted,liveMap,event) end
        local desk=self.areaPicker and self.areaPicker.fieldGuide
        if desk then
            if accepted then desk:NoteContactAcceptance(qid,liveMap) end
            desk:ObserveChapter(qid,accepted,liveMap,event)
        end
        local pending=openedOffer and openedOffer.id==qid and openedOffer
        if pending then openedOffer=nil end
        if closedBagOffer and closedBagOffer.id==qid then
            pending=pending or closedBagOffer
            closedBagOffer=nil
        end -- exact one-time continuation, never persisted
        if not accepted then
            if acceptedLocal and acceptedLocal.id==qid then acceptedLocal=nil end
        elseif dynamic and (dynamicAcceptedHandoffs[qid] or acceptedObjectiveTransitions[qid]) and w:IsShown() and frame:IsShown()
            and (not frame.areaPicker or not frame.areaPicker:IsShown()) and frame.nextQuest==qid
            and frame.nextStatus=="pick_up" and characterKey()==owner then
            local objectiveSpec=acceptedObjectiveTransitions[qid]
            local spec=objectiveSpec or dynamicAcceptedHandoffs[qid]
            local map,place=location(w.result)
            if map==spec.from and read(liveMap)==map and directLocalOffer(frame.nextRecord,place)=="npc"
                and transitionMatchesCharacter(spec) and transitionMatchesOffer(spec,frame.nextRecord) then
                acceptedLocal={id=qid,map=map,owner=owner,character=AT.char,
                    objectiveMap=objectiveSpec and objectiveSpec.to or nil}
            end
        elseif w:IsShown() and frame:IsShown() and frame.localOfferPreview
            and (not frame.areaPicker or not frame.areaPicker:IsShown()) and frame.nextQuest==qid and current and current.active and characterKey()==owner then
            acceptedLocal={id=qid,map=frame.localOfferPreview,batch=current.record.batch}
            local spec=acceptedObjectiveTransitions[qid]
            if spec and frame.localOfferPreview==spec.from and frame.localOfferKind=="npc"
                and transitionMatchesOffer(spec,frame.nextRecord)
                and transitionMatchesCharacter(spec) then
                acceptedLocal.objectiveMap=spec.to
            end
        elseif dynamic and pending and pending.objectiveMap and read(liveMap)==pending.map
            and characterKey()==pending.owner and AT.char==pending.character then
            local spec=acceptedObjectiveTransitions[qid]
            if spec and spec.from==pending.map and spec.to==pending.objectiveMap and transitionMatchesCharacter(spec) then
                acceptedLocal={id=qid,map=pending.map,owner=pending.owner,character=AT.char,objectiveMap=spec.to}
            end
        elseif pending and current and current.active and read(liveMap)==pending.map
            and characterKey()==pending.owner and AT.char==pending.character and current.record==pending.record
            and not current.record.skipped[qid] then
            acceptedLocal={id=qid,map=pending.map,batch=current.record.batch}
            local spec=acceptedObjectiveTransitions[qid]
            if spec and pending.objectiveMap==spec.to and pending.map==spec.from
                and transitionMatchesCharacter(spec) then
                acceptedLocal.objectiveMap=spec.to
            end
        end
    end
    local function savedLocalStep(snap,by)
        local q=snap and snap.nextQuest
        return q and by[q] and by[q].localAction
    end
    local function verifiedChainOffer(map,by,snap)
        if not current or not snap or not snap.active or current.record.map~=map or savedLocalStep(snap,by) then return end
        local _,placeID=location(w.result)
        local ledger=AT.char and AT.char.levelGuideTurnIns
        local chains=AT.NQTDB and AT.NQTDB.RecordedStartPrerequisites
        if type(ledger)~="table" or type(chains)~="table" then return end
        local finished,members={},{}
        for _,r in ipairs(snap.rows) do
            members[r.id]=true
            if r.status=="turned_in" and ledger[r.id]==true and not current.record.skipped[r.id] then finished[r.id]=true end
        end
        if not next(finished) then return end
        local pins=read(w.result and w.result.capturedPOIs,map)
        if type(pins)~="table" then return end
        local function coord(v) return ordinary(v) and type(v)=="number" and v>=0 and v<=1 end
        local match,actor
        for qid,requires in pairs(chains) do
            local s=by[qid]
            local q=s and s.q
            local g=q and q.giver
            local name=g and safeTitle(g.name)
            if type(requires)=="table" and #requires==1 and finished[requires[1]] and not members[qid] and s and s.localAction
                and s.place.kind=="zone" and s.place.map==map and hasOffer(q,placeID)
                and name and id(g.entity) and g.map==map and not (g.displayOnly or g.startReference or g.pickup)
                and coord(g.x) and coord(g.y) then
                local observed=facts(qid,s,w.result,true)
                if observed.held==false and observed.turnedIn==false and observed.eligible==true then
                    local valid,conflict
                    for _,pin in ipairs(pins) do
                        if ordinary(pin) and type(pin)=="table" and ordinary(pin.questID) and pin.questID==qid
                            and ordinary(pin.isQuestStart) and pin.isQuestStart==true then
                            local pinName=safeTitle(pin.questGiverName)
                            local evidence=ordinary(pin.startMapID) and (pin.startMapID==nil or pin.startMapID==map)
                                and ordinary(pin.questGiverName) and coord(pin.x) and coord(pin.y) and math.abs(pin.x-g.x)+math.abs(pin.y-g.y)<=.006
                                and (not pinName or pinName:lower()==name:lower())
                            if evidence then valid=true else conflict=true end
                        end
                    end
                    -- Do not guess between two eligible successor branches or
                    -- lend an unrelated/alternate native pin the known giver.
                    if valid and not conflict then
                        if match then return end
                        match,actor=q,name
                    end
                end
            end
        end
        return match,match and "chain_map" or nil,actor
    end
    local function scopedAcceptance(map,by,snap)
        local a=acceptedLocal
        if not a then return end
        if dynamic then
            local spec=dynamicAcceptedHandoffs[a.id] or acceptedObjectiveTransitions[a.id]
            if not spec or a.owner~=characterKey() or a.character~=AT.char or not transitionMatchesCharacter(spec) then
                acceptedLocal=nil;return
            end
            if map==a.map or map==a.turnInMap or map==a.objectiveMap then return a,by[a.id] end
            return
        end
        if not current then return end
        -- A verified ready departure can survive an intermediate chart
        -- without making that chart a new objective or accepting new proof.
        if current.record.batch~=a.batch or id(map) and map~=a.map and not a.turnInMap and not a.objectiveMap then
            acceptedLocal=nil;return
        end
        if not id(map) or not snap or not snap.active or savedLocalStep(snap,by)
            or current.record.skipped[a.id] then return end
        return a,by[a.id]
    end
    local function acceptedObjectiveHere(a,map)
        local spec=acceptedObjectiveTransitions[a.id]
        if not spec or a.objectiveMap~=map or spec.to~=map or read(IsInInstance)~=false
            or not transitionMatchesCharacter(spec) then return false end
        local Q=C_QuestLog
        if read(Q and Q.IsOnQuest,a.id)~=true
            or read(Q and Q.GetQuestUiMapID,a.id,false)~=map then return false end
        local x,y=read(Q and Q.GetNextWaypointForMap,a.id,map)
        if not (type(x)=="number" and x>0 and x<1 and type(y)=="number" and y>0 and y<1) then return false end
        local rows=read(Q and Q.GetQuestObjectives,a.id)
        local o=type(rows)=="table" and #rows==1 and rows[1]
        if type(o)~="table" or not ordinary(o) or not ordinary(o.type) or o.type~="item"
            or not ordinary(o.itemID) or not ordinary(o.itemId)
            or not ordinary(o.numRequired) or not ordinary(o.numFulfilled) or not ordinary(o.finished)
            or o.numRequired~=1 or o.numFulfilled~=0 or o.finished~=false then return false end
        if o.itemID~=nil or o.itemId~=nil then
            return (o.itemID==nil or o.itemID==spec.item) and (o.itemId==nil or o.itemId==spec.item)
                and (o.itemID==spec.item or o.itemId==spec.item)
        end
        local item=read(C_Item and C_Item.GetItemNameByID,spec.item)
        local locale=read(GetLocale)
        if not safeTitle(item) and (locale=="enUS" or locale=="enGB") then item=spec.label end
        local line=safeTitle(o.text)
        local name,n,d
        if line then name,n,d=line:match("^(.+):%s*(%d+)%s*/%s*(%d+)$") end
        return safeTitle(item)~=nil and name==item and tonumber(n)==0 and tonumber(d)==1
    end
    local function localAcceptedStep(map,by,snap)
        local a,source=scopedAcceptance(map,by,snap)
        local q=source and source.q
        if not (a and source and source.localAction and (map==a.map or acceptedObjectiveHere(a,map)) and q.confirmed and q.held and q.status=="In log") then return end
        local observed=facts(a.id,source,w.result,false)
        if observed.held==true and observed.ready==false and observed.turnedIn==false and observed.eligible~=false then
            a.turnInMap=nil
            return q,source
        end
    end
    local function verifiedHandoff(qid,source,map)
        local q=source and source.q
        if not (q and q.confirmed and q.held and q.status=="Turn in" and not q.waitingForWool and not q.waitingForSilk) then return end
        local outdoorDungeon=source.place.kind=="dungeon" and id(map) and read(IsInInstance)==false
            and (dungeon or q.journeyTurnInMap==map)
        if source.place.kind~="zone" and not outdoorDungeon then return end
        local observed=facts(qid,source,w.result,false)
        if observed.held~=true or observed.ready~=true or observed.turnedIn==true or observed.eligible==false then return end
        if observed.turnedIn==nil then
            -- Cold completion history is not negative evidence. Trust this
            -- hand-in only with independent exact live non-repeat/ready proof.
            local Q=C_QuestLog
            if not w.result or w.result.historyLoaded or w.result.pendingAccepted and w.result.pendingAccepted[qid]
                or read(Q and Q.IsRepeatableQuest,qid)~=false then return end
            local ready=read(Q and Q.ReadyForTurnIn,qid)
            if ready~=true and ready~=1 then return end
            local index=read(Q and Q.GetLogIndexForQuestID,qid)
            local row=id(index) and read(Q and Q.GetInfo,index)
            if type(row)~="table" or not id(row.questID) or row.questID~=qid then return end
        end
        local target,actor,x,y=read(AT.GetLevelGuideReadyHandoff,q,map,w.result,outdoorDungeon and dungeon,dynamic and not outdoorDungeon)
        local info=id(target) and read(C_Map and C_Map.GetMapInfo,target)
        local area=type(info)=="table" and safeTitle(info.name)
        actor=safeTitle(actor)
        -- A ready dungeon payout needs the exact outdoor recipient. It is
        -- passive, and a remote detour requires dungeon planning opt-in.
        if outdoorDungeon and (not dungeon and target~=map or type(x)~="number" or type(y)~="number"
            or not (x>=0 and x<=1 and y>=0 and y<=1)) then return end
        if id(target) and actor and area then
            return {quest=q,map=target,from=map,actor=actor,area=area,x=x,y=y}
        end
    end
    local function localAcceptedHandoff(map,by,snap)
        local a,source=scopedAcceptance(map,by,snap)
        if not a or map~=a.map and map~=a.turnInMap and map~=a.objectiveMap then return end
        local transfer=verifiedHandoff(a.id,source,map)
        local spec=dynamic and dynamicAcceptedHandoffs[a.id]
        if spec and not (transfer and transfer.map==spec.to and transfer.actor==spec.recipient) then return end
        if transfer and (map==a.map or map==a.objectiveMap or transfer.map==a.turnInMap) then
            -- The user already accepted this exact branch; this is not an
            -- automatic choice between unrelated ready quests. Map is passive.
            a.turnInMap=transfer.map
            transfer.localAccepted=true
            return transfer
        end
    end
    local handoffCensus,handoffChoices,handoffOrigin,handoffDungeon
    local handoffMotion,elapsed= nil,0
    local function nearestKnownHandoff(localItems,map)
        -- Same chart and observed coordinates only; this ranks proximity,
        -- not the length or availability of a walking path.
        local function coord(v) return ordinary(v) and type(v)=="number" and v>=0 and v<=1 end
        local from=currentRankingPosition(map)
        if not from then return end
        local px,py,width,height=from.x,from.y,from.w,from.h
        local best,distance,runner
        for _,item in ipairs(localItems) do
            if not (coord(item.x) and coord(item.y)) then return end
            local d=((item.x-px)*width)^2+((item.y-py)*height)^2
            if not distance or d<distance then best,distance,runner=item,d,distance
            elseif not runner or d<runner then runner=d end
        end
        if runner and math.sqrt(runner)-math.sqrt(distance)>1 then return best end
    end
    local function availableHandoff(by,map,session,deferRemote,inspectedChoice)
        if not id(map) or session and not session.active then return end
        if handoffCensus~=w.result or handoffOrigin~=map or handoffDungeon~=dungeon then
            handoffCensus,handoffChoices,handoffOrigin,handoffDungeon=w.result,{},map,dungeon
            for qid,source in pairs(by) do
                local transfer=verifiedHandoff(qid,source,map)
                if transfer then handoffChoices[#handoffChoices+1]=transfer end
            end
        end
        local localItems,remoteItems={},{}
        for _,item in ipairs(handoffChoices or {}) do
            if not session or not session.record.skipped[item.quest.id] then
                if item.map==map then localItems[#localItems+1]=item
                elseif not deferRemote then remoteItems[#remoteItems+1]=item end
            end
        end
        local localCount=#localItems
        if localCount==1 then return localItems[1] end
        local function review(items)
            table.sort(items,function(a,b)
                if a.area~=b.area then return a.area<b.area end
                if a.actor~=b.actor then return a.actor<b.actor end
                return a.quest.id<b.quest.id
            end)
            return nil,items
        end
        if localCount>1 then
            -- Distance is only the automatic recommendation. Keep an
            -- exact inspection the player deliberately chose while the
            -- same local actor/quest still qualifies for this chooser.
            if inspectedChoice and inspectedChoice.from==map and inspectedChoice.map==map then
                for _,item in ipairs(localItems) do
                    if item.quest.id==inspectedChoice.quest.id and item.actor==inspectedChoice.actor then
                        local _,reviewItems=review(localItems)
                        return nil,reviewItems,localItems
                    end
                end
            end
            local best=nearestKnownHandoff(localItems,map)
            if best then return best,nil,localItems end
            local _,reviewItems=review(localItems)
            return nil,reviewItems,localItems
        end
        if #remoteItems==1 then return remoteItems[1] end
        if #remoteItems>1 then return review(remoteItems) end
    end
    local function pickupCoord(v) return ordinary(v) and type(v)=="number" and v>=0 and v<=1 end
    local function pickupMapProof(q)
        local g=q and q.giver
        if not q then return end
        local map=g and g.map or q.journeyOfferMap or q.journeyMap
        if not id(map) then return end
        local actor=safeTitle(g and g.name) or safeTitle(q.journeyLiveOfferActor)
        return map,actor,g and id(g.entity) and g.entity or nil,
            g and pickupCoord(g.x) and g.x or nil,g and pickupCoord(g.y) and g.y or nil
    end
    local function track(qid,expectedStage,shown)
        local m,key=resolve()
        if not m or not key or not id(qid) then return end
        local chart,actor,entity,x,y
        local savedRecord=current and current.record
        if expectedStage=="pick_up" and shown and shown.id==qid then
            chart,actor,entity,x,y=pickupMapProof(shown)
        end
        if not refreshEvidence() then notice="Quest information is still loading.";frame:Update();return end
        local map,by,ids=inputs(current)
        local session=preview(m,key,map,ids)
        local obs,env=live(map,by,session,ids)
        local snap=session and read(m.Reconcile,session,obs,env)
        local chosen
        if snap and snap.active then
            for _,r in ipairs(snap.rows) do if r.id==qid and r.actionable then chosen=r;break end end
        end
        local source=by[qid]
        local q=source and source.q
        local success,why
        if frame.localHeldPreview then
            local fresh,localSource=localAcceptedStep(map,by,snap)
            if fresh and fresh.id==qid and expectedStage=="objectives" then
                success,why=read(AT.TrackLevelGuideJourneyStep,fresh,"objectives",localSource.place.kind=="dungeon")
            end
        elseif chosen and chosen.status~=expectedStage then
            notice="The quest step changed. Review the new action before tracking."
            frame:Update()
            return
        elseif chosen and q and journeyHasDungeonWork(q,chosen.status) then
            if expectedStage=="pick_up" then
                local now,who,npc,px,py=pickupMapProof(q)
                if not chart or now~=chart or who~=actor or npc~=entity or x==nil or y==nil or px==nil or py==nil
                    or math.abs(x-px)>0.0001 or math.abs(y-py)>0.0001
                    or characterKey()~=key or (current and current.record)~=savedRecord then
                    notice="The pickup changed. Review the refreshed quest before tracking."
                    frame:Update()
                    return
                end
            end
            success,why=read(AT.TrackLevelGuideJourneyStep,q,chosen.status,source.place.kind=="dungeon")
        end
        notice=success and "Step focused. Follow a walking route if one is available."
            or why=="waypoint" and "Your current map pin has priority and was left unchanged."
            or why=="other" and "Another quest is already being tracked; it was left unchanged."
            or "This step does not have a verified available route now."
        frame:Update()
    end

    local function view(q,status,pickupChecked)
        local wasNotice=notice
        local expectedMap
        -- Waiting on a shared same-item payment does not erase the native
        -- hand-in location for a passive map preview.
        if status=="waiting_for_materials" then status="turn_in" end
        if status=="objectives" and read(AT.IsLevelGuideSplitDungeonStepCurrent,q)==false then
            refreshEvidence()
            notice="That dungeon objective is no longer verified. Check the refreshed steps."
            frame:Update()
            return
        end
        if status=="pick_up" and not pickupChecked then
            local qid=q.id
            local actor,entity
            expectedMap,actor,entity=pickupMapProof(q)
            local savedOwner,savedRecord=characterKey(),current and current.record
            local fresh
            if refreshEvidence() then
                local _,by=inputs(current)
                local source=by[qid]
                local observed=facts(qid,source,w.result,source and source.localAction and source.offer)
                if observed.eligible==true and observed.prerequisite==true and observed.held==false then
                    fresh=source.q
                end
            end
            if not fresh then
                notice="That pickup is no longer verified."
                frame:Update()
                return
            end
            local chart,newActor,newEntity=pickupMapProof(fresh)
            if not expectedMap or chart~=expectedMap or newActor~=actor or newEntity~=entity
                or characterKey()~=savedOwner or (current and current.record)~=savedRecord then
                notice="The pickup changed. Review the refreshed quest before opening its map."
                frame:Update()
                return
            end
            q=fresh
        end
        local opened,why=read(AT.ViewLevelGuideJourneyStep,q,status,expectedMap,true)
        if opened==true then
            if dynamic and status=="pick_up" then
                openedOffer=nil
                local spec=acceptedObjectiveTransitions[q.id]
                local here,place=location(w.result)
                local key=characterKey()
                if spec and key and key==owner and spec.from==here and directLocalOffer(q,place)=="npc"
                    and transitionMatchesOffer(spec,q) and transitionMatchesCharacter(spec) then
                    openedOffer={id=q.id,map=here,owner=key,character=AT.char,objectiveMap=spec.to}
                end
            end
            notice=nil
            if wasNotice then frame:Update() end
            return true
        elseif why=="phase_changed" then
            refreshEvidence()
            notice="The quest step changed. Review the new action before opening the map."
            frame:Update()
        else
            notice="No verified map location for this step now."
            frame:Update()
        end
    end
    local function arrivalMatch(candidate,record,map,ids,previewedSteps,pickupQuest)
        if not (candidate and (current and current.record)==record and map==candidate.map) then return end
        local dungeonPickup=candidate.kind=="dungeon" and id(pickupQuest) and previewedSteps and previewedSteps[pickupQuest]
        if candidate.kind~="zone" and not dungeonPickup then return end
        local localIDs={}
        for _,qid in ipairs(ids) do if not (record and record.skipped[qid]) then localIDs[qid]=true end end
        for _,step in ipairs(candidate.rows or {}) do
            -- The same exact previewed step can change phase. An unrelated
            -- quest in that zone cannot authorize replacing a saved plan.
            if localIDs[step.id] and (not previewedSteps or previewedSteps[step.id])
                and (not dungeonPickup or step.id==pickupQuest and step.action=="pick_up")
                and (not record or step.action~="turn_in" or previewedSteps and previewedSteps[step.id]) then
                local source=candidate.sources[step.id]
                local item=source and source.quest.journeyCarriedStartItem
                -- Verified bag starts are actionable here without a map or
                -- a giver. Never ask the map/routing helpers for a fake point.
                local carried=w.result and w.result.carriedStarts
                if not dungeonPickup and step.action=="pick_up" and id(item) and carried and carried[step.id]==item then return true end
                if (not dungeonPickup or source and source.offerMap==map)
                    and rankedMap(candidate,step,w.result)==map then return true end
            end
        end
    end
    local function resumeMatches(expected,key)
        local _,all=records()
        return expected and expected.owner==key and characterKey()==key and current
            and current.active~=true and expected.record==current.record
            and all and all[key]==expected.saved
    end
    local function rejectResume(expected,key)
        local _,all=records()
        if expected and expected.owner==key and owner==key and (not all or all[key]~=expected.saved) then owner=nil end
        notice="The displayed Journey changed. Review it before resuming."
        frame:Update()
    end
    local function change(op,q,shownBuild,shownEnd)
        built=nil
        local m,key,canSave=resolve()
        if not m or not canSave then return end
        if op=="end" and (not shownEnd or shownEnd.owner~=key or shownEnd.record~=(current and current.record)) then
            notice="The displayed Journey changed. Review it before ending."
            frame:Update();return
        end
        if op=="resume" and not resumeMatches(q,key) then rejectResume(q,key);return end
        if op~="end" and not refreshEvidence() then notice="Quest information is still loading.";frame:Update();return end
        if op=="resume" and not resumeMatches(q,key) then rejectResume(q,key);return end
        local plan=op~="build" and current
        local map,by,ids=inputs(plan)
        if shownBuild and (shownBuild.owner~=key or shownBuild.map~=map or shownBuild.record~=(current and current.record)) then
            notice="The zone or Journey changed. Review the current plan before rebuilding."
            frame:Update();return
        end
        if op=="build" and q then
            if key~=q.owner or (current and current.record)~=q.record or map~=q.area.map then frame:Update();return end
            local heldOnly=q.area.heldOnly==true and q.previewedSteps~=nil
            local candidate=bestAreas(w,dungeon,q.area,q.record and q.record.skipped,heldOnly and "held" or nil)[1]
            if heldOnly and not (candidate and candidate.heldOnly) then frame:Update();return end
            if not arrivalMatch(candidate,q.record,map,ids,q.previewedSteps,q.pickupQuest) then frame:Update();return end
            local kept,heldIDs={},{}
            if heldOnly then
                for _,step in ipairs(candidate.rows) do
                    local source=candidate.sources[step.id]
                    if step.action=="objective" and step.actionable and source and source.quest.held then heldIDs[step.id]=true end
                end
            end
            for _,qid in ipairs(ids) do
                if (not q.pickupQuest or qid==q.pickupQuest) and (not heldOnly or heldIDs[qid])
                    and not (q.record and q.record.skipped[qid]) then kept[#kept+1]=qid end
            end
            ids=kept
        end
        local obs,env=live(map,by,current,ids)
        local updated
        if op=="build" then
            if not id(map) or #ids==0 then notice="No verified local candidates meet the current filters.";frame:Update();return end
            revision=revision+1
            local stamp=read(GetServerTime) or read(time)
            stamp=id(stamp) and stamp or 0
            local name=("journey-%d-%d"):format(stamp,revision)
            if current then
                -- Don't silently discard an already saved local task when
                -- the client has reported acceptance but not its log row.
                local pending=w.result and w.result.pendingAccepted
                if pending and not (q and q.area.heldOnly) and current.record.map==map then
                    local retain,inPlan={},{}
                    for _,qid in ipairs(ids) do inPlan[qid]=true end
                    for _,qid in ipairs(current.record.ids) do
                        if pending[qid] and not inPlan[qid] and not (q and q.record and q.record.skipped[qid]) and #retain<CAP then retain[#retain+1]=qid end
                    end
                    while #ids+#retain>CAP do ids[#ids]=nil end
                    for _,qid in ipairs(retain) do ids[#ids+1]=qid end
                end
                -- A same-chart rebuild extends the Journey. Keep confirmed
                -- payouts and explicit skips in spare rows; a missing
                -- offer is not permission to undo the player's skip.
                -- Never evict current/pending work or copy to a new chart.
                if not q and current.record.map==map and #ids<CAP then
                    local kept={}
                    for _,qid in ipairs(ids) do kept[qid]=true end
                    for _,qid in ipairs(current.record.ids) do
                        if #ids>=CAP then break end
                        if not kept[qid] then
                            local observed=facts(qid,by[qid],w.result,false)
                            if observed.turnedIn==true and observed.held~=true then
                                ids[#ids+1]=qid;kept[qid]=true
                            end
                        end
                    end
                    for _,qid in ipairs(current.record.ids) do
                        if #ids>=CAP then break end
                        if not kept[qid] and current.record.skipped[qid] then
                            ids[#ids+1]=qid;kept[qid]=true
                        end
                    end
                end
                updated=read(m.Rebuild,current,name,map,ids,dungeon)
            else updated=read(m.Create,key,name,map,ids,dungeon,w.journeyStrategy) end
        elseif not current then return
        elseif op=="end" then
            local ended=current.record
            if save(key,nil) then
                current,offset,inspected,notice=nil,1,nil,"Journey ended. Manual tracking was not changed."
                if read(AT.StopLevelGuideOwnedPickup,ended.ids)==true then return end
            end
            frame:Update();return
        elseif op=="resume" then updated=read(m.Resume,current,obs,env)
        elseif op=="skip" then updated=read(m.Skip,current,q,obs[q])
        elseif op=="undo" then updated=read(m.UndoSkip,current,q) end
        local record=updated and read(m.Save,updated)
        if record and save(key,record) then
            local replaced=op=="build" and current and current.record
            if op=="build" and (not current or current.record.map~=record.map) then inspected=nil end
            current=updated
            if op=="resume" or op=="build" then offset=1 end
            if op=="build" then
                built={owner=key,map=record.map,count=#record.ids}
                if q then frame.areaPicker:Hide() end
            end
            notice=nil
            if op=="skip" and read(AT.StopLevelGuideOwnedPickup,q)==true then return end
            if replaced then
                local retained,retired={},{}
                for _,qid in ipairs(record.ids) do retained[qid]=true end
                for _,qid in ipairs(replaced.ids) do
                    if not retained[qid] then retired[#retired+1]=qid end
                end
                -- A successful Rebuild may discard a former pickup. Retire
                -- only that old Journey's transient route; independent
                -- native or Browse-owned destinations are not ours to clear.
                if #retired>0 and read(AT.StopLevelGuideOwnedPickup,retired)==true then return end
            end
        else notice="The plan could not be changed." end
        frame:Update()
    end
    if not dynamic then
    frame.start=theme.button(controls,"Build journey",107,21,0,0,function()
        if frame.start:IsShown() and frame.start.shownBuild then change("build",nil,frame.start.shownBuild) end
    end)
    frame.resume=theme.button(controls,"Resume",70,21,112,0,function()
        if frame.resume:IsShown() then change("resume",frame.resume.shownResume) end
    end)
    frame.finish=theme.button(controls,"End journey",82,21,187,0,function()
        if frame.finish:IsShown() then change("end",nil,nil,frame.finish.shownEnd) end
    end)
    end
    frame.dungeon=theme.button(controls,"Dungeons: off",106,21,dynamic and 207 or 274,0,function()
        local m,key,canSave=resolve()
        if not m then return end
        local nextDungeons=not dungeon
        if current then
            -- Persist the choice without resuming, rebuilding or changing any
            -- step. An explicit Rebuild is still needed to add more quests.
            local updated=canSave and read(m.SetDungeons,current,nextDungeons)
            local saved=updated and read(m.Save,updated)
            if not saved or not save(key,saved) then
                notice="Dungeon choice could not be saved.";frame:Update();return
            end
            current=updated
        end
        if canSave then dungeonPreference(key,nextDungeons) end
        dungeon,notice=nextDungeons,nil
        if nextDungeons or not read(AT.StopLevelGuideDungeonPickup) then frame:Update() end
    end)
    local journeyPageSize=PAGE
    frame.prev=theme.button(controls,"Prev",42,21,595,0,function()offset=math.max(1,offset-journeyPageSize);frame:Update()end)
    frame.nextPage=theme.button(controls,"Next",42,21,642,0,function()offset=offset+journeyPageSize;frame:Update()end)
    frame.strategy=theme.button(controls,dynamic and "Pace: Balanced" or "Plan: Balanced",105,21,dynamic and 96 or 385,0,function()
        local m,key,canSave=resolve()
        if not m then return end
        local nextStrategy=w.journeyStrategy=="quick" and "experience" or w.journeyStrategy=="experience" and "balanced" or "quick"
        if current then
            local updated=canSave and read(m.SetStrategy,current,nextStrategy)
            local saved=updated and read(m.Save,updated)
            if not saved or not save(key,saved) then
                notice="Journey strategy could not be saved.";frame:Update();return
            end
            current=updated
        end
        if canSave then strategyPreference(key,nextStrategy) end
        w.journeyStrategy,offset,notice=nextStrategy,1,nil
        refreshEvidence()
        frame:Update()
    end)
    function w:HasJourneyCapacityOpened()
        local r,Q=self.result,C_QuestLog
        if not r or not Q or not r.pickupCapacity or not logCount(r.listedQuestCount)
            or type(r.listedQuestIDs)~="table" then return false end
        if r.pickupCapacity=="unknown" then
            -- The native ceiling can arrive without any quest leaving the
            -- log. Keep cached listed/pending occupancy in the bound; only
            -- a conservative positive slot count permits a fresh census.
            local free=questlogSlots(Q,r)
            if free and free>0 then return true end
        end
        if r.listedQuestCount==0 then return false end
        local entries,n=read(Q.GetNumQuestLogEntries)
        if not logCount(entries) and not logCount(n) then entries,n=read(_G.GetNumQuestLogEntries) end
        if not logCount(entries) or (n~=nil and not logCount(n))
            or (n and n>=r.listedQuestCount) then return false end
        local liveSlots=questlogSlots(Q)
        local cachedSlots=questlogSlots(Q,r)
        if not (liveSlots and liveSlots>0) or (cachedSlots and cachedSlots>0) then return false end
        -- The live count can briefly lag a newly accepted quest. Require
        -- a coherent set of readable native rows and explicit departure
        -- of a previously listed ID before dropping the cached occupancy.
        local seen,count={},0
        for i=1,entries do
            local row=read(Q.GetInfo,i)
            if type(row)~="table" or not ordinary(row.isHeader) then return false end
            if row.isHeader~=true then
                if not id(row.questID) or seen[row.questID] then return false end
                seen[row.questID],count=true,count+1
            end
        end
        if count>=r.listedQuestCount or n and n~=count then return false end
        local conservative=questlogSlots(Q,{listedQuestCount=count,pendingLogSlots=r.pendingLogSlots})
        if not (conservative and conservative>0) then return false end
        for q in pairs(r.listedQuestIDs) do
            if not seen[q] and read(Q.IsOnQuest,q)==false then return true end
        end
        return false
    end
    local nextAreaPreviewRecord,nextAreaPreviewSteps
    local areaChoice,areaPage,focusedArea,areaNotice=nil,1,nil,nil
    local areaPageSize=PAGE
    function frame:IsTopZonesShown()
        return self:IsShown() and self.areaPicker:IsShown() and self.areaMode=="topZones"
    end
    function frame:GetLevelingUnlockScope()
        local areaPicker=self.areaPicker
        if not (w:IsShown() and self:IsShown() and areaPicker:IsShown() and AT.db and AT.db.enabled~=false)
            or areaChoice or nextAreaPreviewRecord or areaPicker.leadMode
            or areaPicker.planBoard and areaPicker.planBoard:IsShown() then return end
        if self.areaMode=="topZones" then return self.levelingUnlockScope end
        local desk=areaPicker.fieldGuide
        if self.areaMode=="leveling" and desk and not (desk.preview or desk.chosen or desk.chapterRun or desk.roadbook
            or desk.followHere or desk.focusStamp) then return self.levelingUnlockScope end
    end
    function frame:GetLevelingColdScope()
        local a=self.areaPicker
        local d,follow=a.fieldGuide,a.expeditionFollow
        if not (d and d.reading or follow and follow:HasAcceptedIntent()) then
            return self:GetLevelingUnlockScope()
        end
    end
    -- Only the read-only local views can run the existing cold-history
    -- check. A chosen quest, detail mode or travel intent owns its view.
    function frame:GetLevelingPassiveHistoryScope()
        local a=self.areaPicker
        local d,follow=a.fieldGuide,a.expeditionFollow
        local map=w.result and w.result.currentMap
        if not (id(map) and w:IsShown() and self:IsShown() and a:IsShown()
            and AT.db and AT.db.enabled~=false and d)
            or nextAreaPreviewRecord or a.leadMode or a.frontierMode
            or a.planBoard and a.planBoard:IsShown()
            or follow and follow:HasAcceptedIntent()
            or d.chosen or d.chapterRun or d.roadbook or d.followHere or d.focus or d.focusStamp
            or d.reading or d.legChoice or d.pickupHandoff then return end
        local here="zone:"..map
        if self.areaMode=="topZones" and areaChoice and areaChoice.id==here
            and areaChoice.kind=="zone" and areaChoice.map==map
            and focusedArea and focusedArea.id==here and focusedArea.map==map then
            return self.levelingUnlockScope
        end
        if self.areaMode=="leveling" and d:IsShown() and d.preview==here and d.area
            and d.area.id==here and d.area.map==map then
            return self.levelingUnlockScope
        end
    end
    function frame:RefreshNearbyPartyForVisit()
        local s=w.result
        local stamp=s and s.levelingOfferIdentity
        if not (stamp and stamp.owner==AT.char and stamp.guid==characterKey()
            and stamp.faction==read(UnitFactionGroup,"player") and stamp.level==s.level
            and stamp.level==read(AT.GetLiveLevelGuideLevel) and id(stamp.rawMapID)
            and stamp.rawMapID==s.rawPlayerMap and stamp.rawMapID==read(C_Map and C_Map.GetBestMapForUnit,"player")
            and self:GetLevelingColdScope()) then return end
        -- An exact quest-size suggestion can settle while a manual party
        -- size is selected. Refresh that advice without inspecting a roster,
        -- changing the deliberate size, or rediscovering the same offers.
        local old=s.levelingNearbyParty
        local auto=w.partyAuto
        local fresh=auto and read(AT.ReadLevelGuideNearbyParty,s)
        local changed=self:RefreshForecastGroupAdvice(s)
        local rosterChanged=auto and (old and old.key)~=(fresh and fresh.key)
        if not rosterChanged and not changed then return end
        if auto then s.levelingNearbyParty=fresh end
        self:InvalidateLevelingPartyProspects()
        if self.activityCache then self.activityCache.outdoors=nil end
        return true
    end
    function frame:ShowLeveling()
        self.levelingUnlockScope={}
        if self.areaPicker.planBoard then self.areaPicker.planBoard:Close() end
        if self.areaPicker.expeditionFollow then self.areaPicker.expeditionFollow:ReturnToLeveling(true) end
        if self.areaPicker.fieldGuide then self.areaPicker.fieldGuide:Reset(true) end
        nextAreaPreviewRecord,nextAreaPreviewSteps,areaChoice,areaPage,areaNotice=nil,nil,nil,1,nil
        self.areaMode="leveling";self.areaPicker:Show();self:Show()
        self:RefreshNearbyPartyForVisit()
        if self.RefreshCarriedForecastForVisit then self:RefreshCarriedForecastForVisit() end
        self:Update()
    end
    function frame:ShowJourney()
        if self.areaPicker.planBoard then self.areaPicker.planBoard:Close() end
        if self.areaPicker.expeditionFollow then self.areaPicker.expeditionFollow:Clear() end
        self.areaMode=nil;self.areaPicker:Hide();self:Show();self:Update()
    end
    function frame:ShowTopZones()
        -- Do not open a ranking from a previous level or character after a
        -- failed fresh read. Keep the current surface intact until retry.
        local priorOrder=self:CaptureDirectRankOrder()
        if not refreshEvidence() then return false end
        self.directRankOrder,self.directRankOrderSeed=nil,priorOrder
        if self.areaPicker.planBoard then self.areaPicker.planBoard:Close() end
        if self.areaPicker.expeditionFollow then self.areaPicker.expeditionFollow:PauseForReview() end
        nextAreaPreviewRecord,nextAreaPreviewSteps,areaChoice,areaPage,areaNotice=nil,nil,nil,1,nil
        frame.levelingUnlockScope={}
        frame.areaMode="topZones";frame:Show();frame.areaPicker:Show()
        frame:Update()
        return true
    end
    local function exactVisibleNativeHold(Q,q,allowDisabled)
        local index=read(Q.GetLogIndexForQuestID,q)
        local row=id(index) and read(Q.GetInfo,index)
        return type(row)=="table" and id(row.questID) and row.questID==q
            and ordinary(row.isHeader) and row.isHeader~=true
            and ordinary(row.isHidden) and row.isHidden~=true
            and ordinary(row.isComplete) and read(Q.IsOnQuest,q)==true
            and (allowDisabled or read(Q.IsQuestDisabledForSession,q)~=true),row
    end
    local function explicitNativeReady(Q,q)
        local ready=read(Q.ReadyForTurnIn,q)
        return ready==true or ready==1
    end
    local function exactFreshRedemption(Q,r,q)
        if not r or r.completed and r.completed[q]==true
            or type(Q.GetLogIndexForQuestID)~="function" then return false end
        local ok,index=pcall(Q.GetLogIndexForQuestID,q)
        -- Abandoning or temporarily losing a row is not redemption.
        return ok and ordinary(index) and (index==nil or index==0)
            and read(Q.IsOnQuest,q)==false and read(Q.IsQuestFlaggedCompleted,q)==true
            and read(Q.IsRepeatableQuest,q)~=true
    end
    local function exactHeldDeparture(Q,q)
        if owner==nil or characterKey()~=owner or type(Q.GetLogIndexForQuestID)~="function"
            or read(Q.IsOnQuest,q)~=false then return false end
        local ok,index=pcall(Q.GetLogIndexForQuestID,q)
        return ok and ordinary(index) and (index==nil or index==0)
    end
    function w:HasSelectedZoneReadyChanged(selected)
        local Q=C_QuestLog
        if not Q or type(selected)~="string" or not owner or characterKey()~=owner then return false end
        for _,p in ipairs(self.result and self.result.places or {}) do
            if p.kind=="zone" and p.id==selected then
                for _,q in ipairs(p.quests or {}) do
                    if id(q.id) and q.confirmed and q.held and q.status=="In log" and not q.journeyUnavailable
                        and not q.journeyFailed and exactVisibleNativeHold(Q,q.id) and explicitNativeReady(Q,q.id) then
                        return true
                    end
                end
                return false
            end
        end
        return false
    end
    function w:HasSelectedDungeonPhaseChanged(selected,inspectedID,tileOnly)
        local Q=C_QuestLog
        if not Q or type(selected)~="string" then return false end
        if inspectedID~=nil or tileOnly then
            local s=self.result
            local stamp=s and s.levelingOfferIdentity
            -- An individual Browse click can arrive before a native log
            -- event. Only recheck that row on this exact owner's census.
            if not ((tileOnly and inspectedID==nil or id(inspectedID))
                and stamp and type(stamp.owner)=="table" and stamp.owner==AT.char
                and stamp.guid and stamp.guid==characterKey() and (stamp.faction=="Alliance" or stamp.faction=="Horde")
                and stamp.faction==read(UnitFactionGroup,"player") and id(stamp.level) and stamp.level==s.level
                and stamp.level==read(AT.GetLiveLevelGuideLevel)
                and id(stamp.rawMapID) and stamp.rawMapID==s.rawPlayerMap
                and stamp.rawMapID==read(C_Map and C_Map.GetBestMapForUnit,"player")
                and (not tileOnly or stamp.guid==owner)) then return false end
        end
        for _,p in ipairs(self.result and self.result.places or {}) do
            if p.kind=="dungeon" and p.id==selected then
                for _,q in ipairs(p.quests or {}) do
                    local pickup=q.status=="Pick up" and q.fits and not q.held
                    local objective=q.status=="In log" and q.held and not q.journeyFailed
                    local payable=q.status=="Turn in" and q.held and not q.journeyActiveRepeat
                    if tileOnly then
                        if payable and id(q.id) and q.confirmed and not (q.journeyUnavailable or q.journeyFailed)
                            and read(Q.IsQuestFlaggedCompleted,q.id)==false and read(Q.IsRepeatableQuest,q.id)==false
                            and read(Q.IsQuestDisabledForSession,q.id)==false and read(Q.IsFailed,q.id)==false then
                            if exactHeldDeparture(Q,q.id) then return true end
                            local ready=read(Q.ReadyForTurnIn,q.id)
                            if ready==false or ready==0 then
                                local held,row=exactVisibleNativeHold(Q,q.id)
                                if held and row.isHeader==false and row.isHidden==false and row.isTask==false
                                    and ordinary(row.title) and row.title==q.name and (row.isComplete==false or row.isComplete==0) then
                                    return true
                                end
                            end
                        end
                    elseif (not inspectedID or q.id==inspectedID) and id(q.id) and q.confirmed then
                        -- A cached native offer can become ineligible even
                        -- without being accepted or leaving the chart.
                        if pickup and exactHeldDeparture(Q,q.id)
                            and read(Q.IsQuestDisabledForSession,q.id)==true then return true end
                        if q.held and q.journeyFailed and owner~=nil and characterKey()==owner
                            and read(Q.IsFailed,q.id)==false and read(Q.IsQuestDisabledForSession,q.id)~=true
                            and exactVisibleNativeHold(Q,q.id) then return true end
                        -- The Browse tab can be clicked before QUEST_LOG_UPDATE.
                        -- An exact held row can fail while the old snapshot still
                        -- shows actionable work; an exact departure invalidates
                        -- objectives, failures and ready rows alike.
                        if q.held and exactHeldDeparture(Q,q.id) then return true end
                        if q.held and not q.journeyFailed and owner~=nil and characterKey()==owner
                            and read(Q.IsFailed,q.id)==true and exactVisibleNativeHold(Q,q.id,true) then
                            return true
                        end
                        if (objective or q.held and q.status=="Turn in" and not q.journeyFailed)
                            and owner~=nil and characterKey()==owner then
                            local disabled=read(Q.IsQuestDisabledForSession,q.id)
                            if (disabled==true and not q.journeyUnavailable or disabled==false and q.journeyUnavailable)
                                and exactVisibleNativeHold(Q,q.id,true) then return true end
                        end
                        if payable and exactFreshRedemption(Q,self.result,q.id) then return true end
                        if payable and owner~=nil and characterKey()==owner then
                            local ready=read(Q.ReadyForTurnIn,q.id)
                            if ready==false or ready==0 then
                                local held,row=exactVisibleNativeHold(Q,q.id)
                                if held and (row.isComplete==false or row.isComplete==0 or row.isComplete==nil) then
                                    return true
                                end
                                -- A stale indexed positive cannot mask an
                                -- exact full set with missing dungeon work.
                                if held and read(AT.HasStaleLevelGuideDungeonCollection,q,p,self.result)==true then return true end
                                local scope=self.result and self.result.levelingOfferIdentity
                                if held and ready==false and q.dungeonCombatPhaseCheck and scope and scope.owner==AT.char and scope.guid==characterKey()
                                    and scope.level==read(UnitLevel,"player") and scope.faction==read(UnitFactionGroup,"player")
                                    and scope.rawMapID==read(C_Map and C_Map.GetBestMapForUnit,"player")
                                    and read(AT.HasVerifiedDungeonCombatRemaining,q.id,p.name)==true then return true end
                            end
                        end
                        if (pickup or objective) and exactVisibleNativeHold(Q,q.id)
                            and (pickup or explicitNativeReady(Q,q.id)) then return true end
                    end
                end
                return false
            end
        end
        return false
    end
    function w:HasJourneyNewHeldEvidence()
        local Q,r=C_QuestLog,self.result
        if not Q or not r or frame.nextRecord or not owner or characterKey()~=owner
            or not id(r.currentMap) or not logCount(r.listedQuestCount) or type(r.listedQuestIDs)~="table" then return false end
        local entries,count=read(Q.GetNumQuestLogEntries)
        -- An acceptance can replace a different quest without increasing
        -- the total. Check exact IDs rather than using growth as proof.
        if not logCount(entries) or not logCount(count) or count==0 or count>entries then return false end
        -- With no displayed action, a newly listed exact local hold can
        -- appear before the acceptance event. Reuse the normal census; the
        -- visible index alone never establishes objective or eligibility.
        for i=1,entries do
            local row=read(Q.GetInfo,i)
            local q=type(row)=="table" and row.questID
            if id(q) and not r.listedQuestIDs[q] and exactVisibleNativeHold(Q,q)
                and read(Q.GetLogIndexForQuestID,q)==i and read(Q.IsQuestDisabledForSession,q)==false
                and read(Q.IsQuestFlaggedCompleted,q)==false and read(Q.GetQuestUiMapID,q)==r.currentMap then return true end
        end
        return false
    end
    function w:HasJourneyDisplayedPhaseChanged()
        local quest,Q=frame.nextRecord,C_QuestLog
        -- Reconcile can already read some new phases; the visible
        -- detail/Map still needs fresh source metadata for this exact step.
        if not Q or not quest or not id(quest.id) or not quest.confirmed then return false end
        local pickup=quest.status=="Pick up" and quest.fits and not quest.held
        local objective=quest.status=="In log" and quest.held and not quest.journeyFailed
        local payable=quest.status=="Turn in" and quest.held and not quest.journeyActiveRepeat
        if not (pickup or objective or payable) then return false end
        local q=quest.id
        -- Exact native departure may precede QUEST_REMOVED.
        if objective and exactHeldDeparture(Q,q) then return true end
        if payable then
            if owner==nil or characterKey()~=owner then return false end
            if exactFreshRedemption(Q,self.result,q) then return true end
            -- A fresh native negative and the exact visible held row can
            -- retract Ready before the queued quest event. Unknown cannot.
            local ready=read(Q.ReadyForTurnIn,q)
            if ready~=false and ready~=0 then return false end
            local held,row=exactVisibleNativeHold(Q,q)
            return held and (row.isComplete==false or row.isComplete==0 or row.isComplete==nil)
        end
        if not exactVisibleNativeHold(Q,q) then return false end
        if pickup then return true end
        -- An explicit positive native hand-in signal can precede both the
        -- quest event and row bookkeeping. Rebuild the normal snapshot;
        -- never infer readiness, chart, or recipient from objectives alone.
        return explicitNativeReady(Q,q)
    end
    local function readyEvidenceChanged()
        local Q=C_QuestLog
        if not Q or not Q.GetLogIndexForQuestID or not Q.GetInfo then return false end
        local seen={}
        for _,place in ipairs(w.result and w.result.places or {}) do
            for _,quest in ipairs(place.quests or {}) do
                local q=quest.id
                local accepted=quest.confirmed and quest.fits and not quest.held and quest.status=="Pick up"
                if id(q) and (accepted or quest.held and (quest.status=="Turn in" or quest.status=="In log"))
                    and not seen[q] then
                    seen[q]=true
                    -- Distinguish a native no-index answer from a failed
                    -- read before expiring a cached held recommendation.
                    local ok,index=pcall(Q.GetLogIndexForQuestID,q)
                    if not ok or not ordinary(index) then index=nil;ok=false end
                    local row=id(index) and read(Q.GetInfo,index)
                    local exact=type(row)=="table" and id(row.questID) and row.questID==q
                    if ok and (index==nil or index==0) and quest.held and quest.status=="In log"
                        and owner and characterKey()==owner and read(Q.IsOnQuest,q)==false then
                        return true
                    end
                    if not exact and quest.held and quest.status=="Turn in" and not quest.journeyActiveRepeat
                        and owner and characterKey()==owner and not (w.result.completed and w.result.completed[q]==true)
                        and read(Q.IsOnQuest,q)==false and read(Q.IsQuestFlaggedCompleted,q)==true
                        and read(Q.IsRepeatableQuest,q)~=true then
                        -- A completed predecessor may unlock an offer
                        -- before the queued turn-in event updates the UI.
                        return true
                    end
                    if exact and quest.held and quest.journeyFailed and ordinary(row.isHeader)
                        and row.isHeader~=true and read(Q.IsFailed,q)==false
                        and read(Q.IsQuestDisabledForSession,q)~=true then
                        -- The exact log row can recover before its event.
                        -- An unknown failure state is not recovery evidence.
                        return true
                    end
                    if exact and ordinary(row.isComplete) then
                        if accepted and ordinary(row.isHeader) and row.isHeader~=true
                            and read(Q.IsQuestDisabledForSession,q)~=true then return true end
                        if quest.status=="Turn in" and (row.isComplete==false or row.isComplete==0) then
                            local ready=read(Q.ReadyForTurnIn,q)
                            if ready~=true and ready~=1 and read(AT.IsQuestReadyForTurnIn,q)~=true then return true end
                        elseif quest.status=="In log" and ordinary(row.isHeader) and row.isHeader~=true then
                            local ready=read(Q.ReadyForTurnIn,q)
                            -- The exact native readiness can update before
                            -- the held log row's isComplete marker.
                            if ready==true or ready==1
                                or (row.isComplete==true or row.isComplete==1) and ready~=false and ready~=0 then return true end
                        end
                    end
                end
            end
        end
        return false
    end
    frame.bestAreas=theme.button(controls,dynamic and "Best zones" or "Best areas",91,21,dynamic and 0 or 495,0,function()
        -- Reuse the snapshot for ordinary browsing. Refresh once when the
        -- exact live row changes from pickup, objectives or hand-in.
        local moved=w.HasJourneyLocationChanged and w:HasJourneyLocationChanged()
        local liveLevel=read(UnitLevel,"player")
        local leveled=id(liveLevel) and liveLevel<=60 and w.result and liveLevel~=w.result.level
        local queued=w.HasQueuedGuideCensus and w:HasQueuedGuideCensus()
        if (queued or moved or leveled or w:HasJourneyCapacityOpened() or readyEvidenceChanged()) and not refreshEvidence() then
            notice="The quest or character information is updating. Try Best areas again."
            frame:Update()
            return
        end
        nextAreaPreviewRecord,nextAreaPreviewSteps,areaChoice,areaPage=nil,nil,nil,1
        frame.areaMode=dynamic and not dungeon and "topZones" or nil;frame.areaPicker:Show();frame:Update()
    end)
    frame.trackNext=theme.button(frame,"Track next",95,22,0,0,function()
        if not frame.localOfferPreview and not frame.heldHandoff and frame.nextQuest then track(frame.nextQuest,frame.nextStatus,frame.nextRecord) end
    end)
    frame.trackNext:ClearAllPoints();frame.trackNext:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-14,-48)
    local function localOutdoorDungeonStep(map)
        -- This exact remaining leg belongs to the Undercroft, not
        -- Stratholme. Keep Dungeon opt-in and navigation untouched.
        local quest=84330
        -- Offering dungeon runs is independent of this outdoor leg.
        if map~=1423 or read(IsInInstance)~=false
            or current and current.record.skipped[quest] then return end
        local Q=C_QuestLog
        -- Typed item progress can linger after abandon. Exact native
        -- absence outranks the cached held row, not an unreadable API.
        if Q and Q.GetLogIndexForQuestID and read(Q.IsOnQuest,quest)==false then
            local ok,index=pcall(Q.GetLogIndexForQuestID,quest)
            if ok and ordinary(index) and (index==nil or index==0) then return end
        end
        local state=w.result
        for _,place in ipairs(state and state.places or {}) do
            if place.kind=="dungeon" then
                for _,q in ipairs(place.quests or {}) do
                    if q.id==quest and q.held and q.confirmed and q.status=="In log" and not q.journeyFailed
                        and not q.journeyUnavailable and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,quest)~=true
                        and read(C_QuestLog and C_QuestLog.IsFailed,quest)~=true
                        and read(AT.GetLevelGuideRankedStepMap,q,"objectives",nil,state,place.kind)==map then return q end
                end
            end
        end
    end
    -- Reuse the one previously signed mixed dungeon/outdoor continuation,
    -- without changing the dungeon row, ranking, owner or any route action.
    function frame:ReadMainOutdoorDungeonWork(quest)
        local s,Q=w.result,C_QuestLog
        local t=s and s.levelingOfferIdentity
        local guid=characterKey()
        if not (quest and quest.id==84330 and quest.held and quest.confirmed and quest.status=="In log"
            and not (quest.lowXP or quest.journeyFailed or quest.journeyUnavailable or quest.journeyActiveRepeat)
            and w:IsVisible() and self:IsVisible() and self.areaPicker:IsVisible() and self.areaMode=="leveling"
            and w.sectionNav and w.sectionNav.current=="leveling" and not self.dungeonManualOwner
            and AT.db and AT.db.enabled and t and t.owner==AT.char and guid and t.guid==guid
            and t.faction==read(UnitFactionGroup,"player")
            and (t.faction=="Alliance" or t.faction=="Horde") and t.level==s.level
            and id(s.level) and s.level<60 and s.level==read(AT.GetLiveLevelGuideLevel)
            and s.currentMap==1423 and s.rawPlayerMap==1423 and t.rawMapID==1423
            and s.currentPlaceID=="zone:1423" and read(C_Map and C_Map.GetBestMapForUnit,"player")==1423
            and s.listedQuestIDs and s.listedQuestIDs[quest.id] and not (s.hiddenQuestIDs and s.hiddenQuestIDs[quest.id])
            and not (current and current.record and current.record.skipped and current.record.skipped[quest.id])
            and Q and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
            and read(UnitIsDeadOrGhost,"player")==false and read(IsInRaid)==false
            and read(Q.IsOnQuest,quest.id)==true and read(Q.IsQuestFlaggedCompleted,quest.id)==false
            and read(Q.IsFailed,quest.id)==false and read(Q.IsQuestDisabledForSession,quest.id)==false
            and read(Q.ReadyForTurnIn,quest.id)==false and read(AT.HasLevelGuideReadyPopup,quest.id)==false
            and exactVisibleNativeHold(Q,quest.id)) then return end
        local step=read(AT.GetLevelGuideDungeonSubstep,quest)
        if step and step.resolveBeforeEntry and step.map==s.currentMap and safeTitle(step.text) then
            return {name=quest.name,text=step.text}
        end
    end
    function frame:RememberMainOutdoorDungeonWork(pane)
        local s=w.result
        if not (s and s.currentMap==1423 and s.listedQuestIDs and s.listedQuestIDs[84330]) then return end
        -- Resolve the existing census once while painting this empty pane;
        -- the bag observer rechecks only this retained exact row.
        for _,place in ipairs(s.places or {}) do
            if place.id=="dungeon:stratholme" and place.kind=="dungeon" then
                for _,q in ipairs(place.quests or {}) do
                    if q.id==84330 and q.held and q.confirmed and q.status=="In log" then
                        local work=self:ReadMainOutdoorDungeonWork(q)
                        self.mainOutdoorDungeonWatch={snapshot=s,owner=AT.char,guid=characterKey(),quest=q,pane=pane,shown=work~=nil}
                        return work
                    end
                end
                return
            end
        end
    end
    function frame:HasMainOutdoorDungeonWorkChange()
        local r=self.mainOutdoorDungeonWatch
        if not (r and r.snapshot==w.result and r.owner==AT.char and r.guid==characterKey()
            and w:IsVisible() and self:IsVisible() and self.areaPicker:IsVisible() and self.areaMode=="leveling"
            and r.pane:IsVisible() and not self.dungeonManualOwner) then return false end
        return (self:ReadMainOutdoorDungeonWork(r.quest)~=nil)~=r.shown
    end
    function frame:DynamicDungeonContinuation(map,area)
        if not (dynamic and dungeon and id(map) and area and read(IsInInstance)==true) then return end
        local snapshot=w.result
        for _,p in ipairs(snapshot and snapshot.places or {}) do
            if p.kind=="dungeon" and p.id==area and p.artMap==map then
                local best,chart
                for _,q in ipairs(p.quests or {}) do
                    local nextQuest,nextChart=read(AT.GetLevelGuideNextDungeonStep,q,snapshot)
                    if nextQuest and nextQuest.confirmed and nextChart~=map
                        and read(AT.IsLevelGuideSplitDungeonStepCurrent,nextQuest)==true
                        and (not best or nextQuest.id<best.id) then best,chart=nextQuest,nextChart end
                end
                return best,chart
            end
        end
    end
    frame.mapNext=theme.button(frame,"View map",88,22,0,0,function()
        local q=frame.nextRecord
        local expected=frame.heldHandoff
        local pending=frame.dynamicDungeonPending
        if q and pending then
            local ok=refreshEvidence()
            local map,area
            if ok then map,area=location(w.result) end
            local fresh,chart=frame:DynamicDungeonContinuation(map,area)
            if pending.owner==characterKey() and map==pending.from and fresh and fresh.id==q.id and chart==pending.chart
                and read(AT.ViewLevelGuideJourneyStep,fresh,"objectives",chart,true)==true then
                notice=nil
            else notice="That dungeon objective is no longer the next step." end
            frame:Update()
        elseif q and expected then
            local fresh
            if refreshEvidence() then
                local map,by,ids,_,outsideHeld,outsidePickup=inputs(current)
                if map==expected.from then
                    if expected.localAccepted then
                        local m,key=resolve()
                        if m and key then
                            local obs,env=live(map,by,current,ids)
                            local snap=current and read(m.Reconcile,current,obs,env)
                            fresh=localAcceptedHandoff(map,by,snap)
                        end
                    else
                        local slots=outsidePickup and questlogSlots(C_QuestLog,w.result)
                        local localWork=outsideHeld or slots and slots>0
                        fresh=availableHandoff(by,map,current,localWork)
                    end
                end
            end
            if fresh and fresh.quest.id==q.id and fresh.map==expected.map and fresh.actor==expected.actor
                and read(AT.ViewLevelGuideJourneyStep,fresh.quest,"turn_in",fresh.map)==true then
                notice=nil
            else notice="That hand-in is no longer the next step." end
            frame:Update()
        elseif q and frame.localOfferPreview then
            -- This preview was never added to the Journey. An explicit Map
            -- rechecks its per-source proof; it cannot use a stale offer.
            local expectedKind=frame.localOfferKind
            if expectedKind~="npc" and expectedKind~="chain_map" then return end
            local ok=refreshEvidence()
            local currentMap,by,ids
            if ok then currentMap,by,ids=inputs(current) end
            local slots=ok and questlogSlots(C_QuestLog,w.result)
            local offered,kind
            if slots and slots>0 and currentMap==frame.localOfferPreview then
                if expectedKind=="chain_map" then
                    local m,key=resolve()
                    if m and key then
                        local obs,env=live(currentMap,by,current,ids)
                        local snap=current and read(m.Reconcile,current,obs,env)
                        offered,kind=verifiedChainOffer(currentMap,by,snap)
                    end
                else offered,kind=verifiedLocalPreview(q.id,by) end
            end
            openedOffer=nil
            if offered and offered.id==q.id and kind==expectedKind then
                local opened
                if kind=="npc" then opened=view(offered,"pick_up",true)
                elseif read(AT.ViewLevelGuideJourneyStep,offered,"pick_up",currentMap)==true then
                    opened=true;notice=nil;frame:Update()
                else notice="That local offer is no longer verified.";frame:Update() end
                local guid=characterKey()
                if opened and current and current.active and guid and guid==owner then
                    openedOffer={id=q.id,map=currentMap,owner=guid,character=AT.char,record=current.record}
                    -- Carry only the same audited live NPC proof the visible
                    -- acceptance branch uses, while the player closes Guide
                    -- to accept this explicit Map pickup in the game.
                    local spec=acceptedObjectiveTransitions[offered.id]
                    if spec and kind=="npc" and currentMap==spec.from
                        and transitionMatchesOffer(spec,offered) and transitionMatchesCharacter(spec) then
                        openedOffer.objectiveMap=spec.to
                    end
                end
            else notice="That local offer is no longer verified.";frame:Update() end
        elseif q and frame.outdoorDungeonProof then
            local proof=frame.outdoorDungeonProof
            local fresh
            if proof.owner==characterKey() and proof.record==(current and current.record) and refreshEvidence() then
                local map=location(w.result)
                if map==proof.map then fresh=localOutdoorDungeonStep(map) end
            end
            if fresh and fresh.id==q.id and read(AT.ViewLevelGuideJourneyStep,fresh,"objectives",proof.map,true)==true then
                notice=nil
            else notice="That local objective is no longer verified." end
            frame:Update()
        elseif q and frame.localHeldPreview then
            local m,key=resolve()
            local fresh
            if m and key and refreshEvidence() then
                local map,by,ids=inputs(current)
                local obs,env=live(map,by,current,ids)
                local snap=current and read(m.Reconcile,current,obs,env)
                fresh=localAcceptedStep(map,by,snap)
            end
            if fresh and fresh.id==q.id then view(fresh,"objectives")
            else notice="That local objective is no longer verified.";frame:Update() end
        elseif q then view(q,frame.nextStatus) end
    end)
    frame.mapNext:ClearAllPoints();frame.mapNext:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-14,-48)
    frame.browseCurrent=theme.button(frame,"Browse zone",95,22,0,0,function()
        if not (w:IsShown() and frame:IsShown() and frame.browseCurrent:IsShown()
            and frame.areaPicker and not frame.areaPicker:IsShown() and w.ShowJourneyAreaInBrowser) then return end
        -- The label requests the current zone, not the previously cached
        -- one. A zone-boundary event may still be queued when clicked.
        if refreshEvidence() then
            local currentMap,area=location(w.result)
            if id(currentMap) then
                for _,p in ipairs(w.result and w.result.places or {}) do
                    if p.id==area then w.ShowJourneyAreaInBrowser(p);return end
                end
            end
        end
        notice="Current area cannot be verified yet."
        frame:Update()
    end)
    frame.browseCurrent:ClearAllPoints();frame.browseCurrent:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-14,-48)
    local function reviewTurnIn(expect,openMap)
        local _,owner=resolve()
        if not expect or owner~=expect.owner or (current and current.record)~=expect.record or not refreshEvidence() then return end
        frame:Update()
        for _,choice in ipairs(frame.readyChoices or {}) do
            if choice.quest.id==expect.quest.id and choice.map==expect.map and choice.from==expect.from and choice.actor==expect.actor then
                if openMap then
                    read(AT.ViewLevelGuideJourneyStep,choice.quest,"turn_in",choice.map)
                else
                    frame.readyPreview=choice
                    frame:Update()
                end
                return
            end
        end
    end
    local function scrollSteps(_,delta)
        if not ordinary(delta) or type(delta)~="number" then return end
        if delta>0 and frame.prev:IsShown() then offset=math.max(1,offset-journeyPageSize);frame:Update()
        elseif delta<0 and frame.nextPage:IsShown() then offset=offset+journeyPageSize;frame:Update() end
    end
    if theme.wheel then theme.wheel(frame,scrollSteps) end
    for i=1,PAGE do
        local row=CreateFrame("Frame",nil,frame)
        row:SetPoint("TOPLEFT",ROW_INSET,-JOURNEY_ROW_TOP-(i-1)*JOURNEY_ROW_STRIDE)
        row:SetHeight(JOURNEY_ROW_HEIGHT)
        row.background=theme.fill(row,"BACKGROUND",{.10,.125,.137,1})
        row.background:SetAllPoints()
        row.edge=theme.fill(row,"ARTWORK",{.30,.24,.16,1})
        row.edge:SetPoint("TOPLEFT",0,0);row.edge:SetSize(2,29)
        row.icon=row:CreateTexture(nil,"ARTWORK")
        row.icon:SetSize(12,16);row.icon:SetPoint("LEFT",8,0)
        row.text=theme.label(row,"GameFontHighlight","")
        row.text:SetPoint("LEFT",25,0)
        row.text:SetWordWrap(false)
        row.status=theme.label(row,"GameFontHighlightSmall","")
        row.status:SetJustifyH("RIGHT")
        row.status:SetWordWrap(false)
        row.skip=theme.button(row,"Skip",SKIP_WIDTH,20,0,0,function()
            local r=row.info
            if r then change(r.status=="skipped" and "undo" or "skip",r.id) end
        end)
        row.skip:ClearAllPoints();row.skip:SetPoint("RIGHT",row,"RIGHT",0,0)
        row.track=theme.button(row,"Track",TRACK_WIDTH,20,0,0,function()
            if row.info and row.info.actionable then track(row.info.id,row.info.status,row.record) end
        end)
        row.track:ClearAllPoints();row.track:SetPoint("RIGHT",row,"RIGHT",-TRACK_OFFSET,0)
        row.map=theme.button(row,"Map",MAP_WIDTH,20,0,0,function()
            if row.readyChoice then reviewTurnIn(row.readyChoice,true)
            elseif row.info and row.record then view(row.record,row.info.status) end
        end)
        row.map:ClearAllPoints();row.map:SetPoint("RIGHT",row,"RIGHT",-MAP_OFFSET,0)
        -- Local inspection is separate from Map and Track and never owns GPS.
        row.inspect=CreateFrame("Button",nil,row)
        row.inspect:SetPoint("LEFT",row,"LEFT",0,0);row.inspect:SetHeight(29)
        row.inspect:RegisterForClicks("LeftButtonUp")
        theme.fill(row.inspect,"HIGHLIGHT",{.94,.72,.41,.11}):SetAllPoints()
        row.inspect:SetScript("OnClick",function()
            if row.readyChoice then reviewTurnIn(row.readyChoice,false)
            elseif row.info and row.record then
                local id=row.info.id
                inspected=inspected~=id and id or nil
                frame:Update()
            end
        end)
        if theme.wheel then
            theme.wheel(row.inspect,scrollSteps)
            theme.wheel(row.track,scrollSteps)
            theme.wheel(row.map,scrollSteps)
            theme.wheel(row.skip,scrollSteps)
        end
        frame.rows[i]=row
    end
    local function layoutJourney(count,done)
        local ww,hh=canvas:GetWidth()-OUTER_LEFT-OUTER_RIGHT,canvas:GetHeight()-JOURNEY_TOP-JOURNEY_BOTTOM
        if ww<=0 or hh<=0 then return 1 end
        hero:SetSize(ww-16,131)
        progressBack:SetWidth(ww-144)
        progressFill:SetWidth(count>0 and math.max(1,(ww-144)*math.min(done,count)/count) or 1)
        progressFill:SetShown(count>0 and done>0)
        local listW=frame.chart and math.floor((ww-38)*.56) or ww-2*ROW_INSET
        local mapX=ROW_INSET+listW+12
        chartTitle:ClearAllPoints();chartTitle:SetPoint("TOPLEFT",mapX,-173)
        if frame.chart then
            local chart=frame.chart
            chart:ClearAllPoints();chart:SetPoint("TOPLEFT",frame,"TOPLEFT",mapX,-198)
            local mapW=math.max(1,ww-mapX-ROW_INSET)
            chart:SetSize(mapW,math.max(1,hh-270))
            detailTitle:ClearAllPoints();detailTitle:SetPoint("TOPLEFT",mapX,-hh+64)
            detailTitle:SetWidth(mapW)
            detailBody:ClearAllPoints();detailBody:SetPoint("TOPLEFT",mapX,-hh+43)
            detailBody:SetWidth(mapW);detailBody:SetHeight(36)
        end
        for _,row in ipairs(frame.rows) do row:SetWidth(listW) end
        return listW
    end
    local areaPicker=CreateFrame("Frame",nil,frame)
    frame.areaPicker=areaPicker
    areaPicker:SetAllPoints(frame)
    areaPicker:SetFrameLevel(frame:GetFrameLevel()+15)
    areaPicker:EnableMouse(true)
    theme.fill(areaPicker,nil,{.085,.083,.078,1}):SetAllPoints()
    local areaTitle=theme.label(areaPicker,"GameFontNormalLarge","Best areas to level")
    areaTitle:SetPoint("TOPLEFT",14,-13)
    local areaHint=theme.label(areaPicker,"GameFontHighlightSmall","")
    areaPicker.hint=areaHint
    areaHint:SetPoint("TOPLEFT",14,-41)
    local areaProgress=theme.label(areaPicker,"GameFontHighlightSmall","")
    areaPicker.areaProgress=areaProgress
    areaProgress:SetPoint("TOPLEFT",14,-58)
    areaProgress:SetWordWrap(false)
    areaProgress:Hide()
    local areaBack=theme.button(areaPicker,dynamic and "Level Guide" or "Journey",90,21,0,0,function()
        areaNotice=nil;areaPicker.leadMode=nil;frame:ShowLeveling()
        if w.OnJourneyViewChanged then w.OnJourneyViewChanged() end
    end)
    areaBack:ClearAllPoints();areaBack:SetPoint("TOPRIGHT",areaPicker,"TOPRIGHT",-14,-12)
    if dynamic then
        areaPicker.frontierToggle=theme.button(areaPicker,"Locked follow-ups",125,21,0,0,function(button)
            if not (w:IsShown() and frame:IsShown() and areaPicker:IsShown() and frame.areaMode=="topZones"
                and button:IsShown() and focusedArea and areaChoice and focusedArea.id==areaChoice.id
                and AT.GetLevelingTop10FrontierSide(focusedArea,w.result)) then return end
            areaPicker.frontierCache=nil -- refresh only this already selected zone, not the census
            areaPicker.frontierMode=not areaPicker.frontierMode and characterKey() or nil
            areaPage,areaNotice=1,nil
            frame:Update()
        end)
        areaPicker.frontierToggle:ClearAllPoints()
        -- Leave the header's View itinerary button unobstructed.
        areaPicker.frontierToggle:SetPoint("BOTTOMLEFT",areaPicker,"BOTTOMLEFT",110,AREA_FOOTER_INSET)
        areaPicker.frontierToggle:Hide()
    end
    if dynamic then
        frame.areaScope=theme.button(areaPicker,"Zones only",92,21,0,0,function()
            if not dungeon then return end
            nextAreaPreviewRecord,nextAreaPreviewSteps,areaChoice,areaPage,areaNotice=nil,nil,nil,1,nil
            frame.areaMode=frame.areaMode=="topZones" and "allAreas" or "topZones"
            frame:Update()
        end)
        frame.areaScope:ClearAllPoints()
        frame.areaScope:SetPoint("RIGHT",areaBack,"LEFT",-8,0)
    end
    local mapCensus,mapCache
    local function shownRankedMap(area,item)
        if mapCensus~=w.result then mapCensus,mapCache=w.result,{} end
        local key=area.id..":"..item.id..":"..item.action
        if mapCache[key]==nil then mapCache[key]=rankedMap(area,item,w.result) or false end
        return mapCache[key]
    end
    local function freshRankedArea(area)
        local old=w.result
        local actor,guid=AT.char,characterKey()
        if not refreshEvidence() then return end
        if area.prospects then
            if not guid or actor~=AT.char or guid~=characterKey() then
                -- Repaint from the new character, never from the census
                -- taken during the switch; no action on this click.
                local current,who=AT.char,characterKey()
                if not who or not refreshEvidence() or current~=AT.char or who~=characterKey() then
                    w.result=nil
                end
                return
            end
            if not old or not w.result or old.currentMap~=w.result.currentMap or old.currentPlaceID~=w.result.currentPlaceID
                or old.level~=w.result.level or read(UnitLevel,"player")~=old.level then return end
        end
        if area.prospects then
            local prospects,ranked=AT.BuildLevelingProspects(w.result,w.journeyStrategy)
            for _,p in ipairs(prospects) do if p.id==area.id then return p,ranked end end
            return
        end
        local mode=area.heldOnly and "held" or nextAreaPreviewSteps~=nil
        return bestAreas(w,dungeon,area,nextAreaPreviewRecord and nextAreaPreviewRecord.skipped,mode)[1]
    end
    local function forecastTrack(area,item)
        local source=area.prospects and item.actionable and area.sources[item.id]
        local q=source and source.quest
        local g=q and q.giver
        local native=q and q.journeyNativePickupPoint
        local from=location(w.result)
        local proof=q and q.levelingOfferPoints and q.levelingOfferPoints[source.offerPlaceID]
        if proof==false or proof and (not native or proof.map~=native.map or proof.x~=native.x or proof.y~=native.y) then return end
        if not (g and native and native.nativeStart==true and source.offerMap==from and g.map==from
            and native.map==from and native.x==g.x and native.y==g.y) then return end
        local state=read(AT.GetLevelGuideJourneyTrackState,q,"pick_up")
        if state=="available" or state=="active" then return state,q end
    end
    local function sameStart(area,item,fresh,step)
        local old=area.sources[item.id]
        local new=fresh.sources[step.id]
        if not (old and new and old.offerMap==new.offerMap and old.offerPlaceID==new.offerPlaceID
            and item.giver==step.giver and item.actorEvidence==step.actorEvidence
            and item.objectStarter==step.objectStarter and item.objectStarterID==step.objectStarterID) then return false end
        local a,b=old.quest,new.quest
        if item.actionable and (a.journeyLiveOfferEntity~=b.journeyLiveOfferEntity
            or (a.journeyOffers or {})[old.offerPlaceID]~=(b.journeyOffers or {})[new.offerPlaceID]) then return false end
        local x=item.actionable and a.levelingOfferPoints and a.levelingOfferPoints[old.offerPlaceID]
            or not item.actionable and a.giver
        local y=step.actionable and b.levelingOfferPoints and b.levelingOfferPoints[new.offerPlaceID]
            or not step.actionable and b.giver
        -- A contradicting live source is not equivalent to "no point".
        if old.offerPlaceID and (a.levelingOfferPoints and a.levelingOfferPoints[old.offerPlaceID]==false
            or b.levelingOfferPoints and b.levelingOfferPoints[new.offerPlaceID]==false) then return false end
        if not x or not y then return not x and not y end
        return x.map==y.map and x.x==y.x and x.y==y.y and x.entity==y.entity
    end
    local function trackProspect(row)
        local area,item=row.area,row.item
        if not (w:IsShown() and areaPicker:IsShown() and row:IsShown() and row.browse:IsShown()
            and area and area==focusedArea and area.prospects and item and row.browseOwner==AT.char
            and row.browseCharacter==characterKey()) then return end
        local fresh=freshRankedArea(area)
        local success
        local slots=fresh and questlogSlots(C_QuestLog,w.result)
        for _,step in ipairs(fresh and fresh.rows or {}) do
            if step.id==item.id and step.action==item.action and sameStart(area,item,fresh,step) then
                local state,q=forecastTrack(fresh,step)
                local old=area.sources[item.id].quest.journeyNativePickupPoint
                local now=q and q.journeyNativePickupPoint
                if state=="active" then success=true
                elseif state=="available" and slots and slots>0 and old and now and old.map==now.map
                    and old.x==now.x and old.y==now.y and step.giver==item.giver then
                    success=read(AT.TrackLevelGuideJourneyStep,q,"pick_up",false)
                end
                break
            end
        end
        areaNotice=not success and "Tracking unavailable. Your current navigation was kept." or nil
        frame:Update()
    end
    local function openRankedMap(row)
        local area,item,shownMap=row.area,row.item,row.chart
        if not (w:IsShown() and frame:IsShown() and areaPicker:IsShown() and focusedArea
            and row:IsShown() and row.map:IsShown() and area and item and id(shownMap)
            and area==focusedArea
            and row.mapOwner==AT.char and row.mapCharacter==characterKey()) then return end
        -- Recheck the same ranked area, quest, phase and chart on click;
        -- an in-flight log event must not turn an old hand-in into a map
        -- for a different phase. This never creates or changes a route.
        local fresh=freshRankedArea(area)
        local opened
        for _,q in ipairs(fresh and fresh.rows or {}) do
            if q.id==item.id and q.action==item.action and (not area.prospects or sameStart(area,item,fresh,q)) then
                local chart,quest,phase=rankedMap(fresh,q,w.result)
                if fresh.prospects and q.action=="investigate" and fresh.map==shownMap then
                    opened=read(AT.ViewLevelingProspectZone,shownMap)
                elseif chart==shownMap then opened=read(AT.ViewLevelGuideJourneyStep,quest,phase,chart) end
                break
            end
        end
        areaNotice=not opened and "Start changed. Review this step before opening the map." or nil
        frame:Update()
    end
    -- Ephemeral visit receipt, never a saved plan, waypoint or payout.
    -- The inside scene only identifies the quest and its destination.
    function frame:NoteDungeonExitWork(work)
        local s=w.result
        local at=read(GetTime)
        if not (s and work.owner==AT.char and work.guid==characterKey() and work.level==s.level
            and work.faction==read(UnitFactionGroup,"player") and work.mapID==s.rawPlayerMap
            and work.place.id==s.currentPlaceID and id(work.questID) and id(work.recipientMap)
            and id(work.recipientEntity) and work.fee==0 and ordinary(at) and type(at)=="number"
            and at>=0 and at<math.huge) then return end
        self.recentDungeonExit={owner=work.owner,guid=work.guid,level=work.level,faction=work.faction,
            questID=work.questID,floor=work.mapID,id=work.place.id,map=work.recipientMap,
            entity=work.recipientEntity,actor=work.actor,seen=at}
    end
    function frame:RecentDungeonExterior()
        local t,s=self.recentDungeonExit,w.result
        if not (t and s) then return end
        local now=read(GetTime)
        local stamp=s.levelingOfferIdentity
        local Q=C_QuestLog
        if not (stamp and stamp.owner==t.owner and t.owner==AT.char and t.guid==stamp.guid and t.guid==characterKey()
            and t.faction==stamp.faction and t.faction==read(UnitFactionGroup,"player")
            and t.level==s.level and t.level==read(AT.GetLiveLevelGuideLevel)
            and ordinary(now) and type(now)=="number" and now>=t.seen and now-t.seen<=120)
            or read(Q and Q.IsQuestFlaggedCompleted,t.questID)==true or read(Q and Q.IsOnQuest,t.questID)==false then
            self.recentDungeonExit=nil;return
        end
        local raw=read(C_Map and C_Map.GetBestMapForUnit,"player")
        if read(IsInInstance)==true then
            if id(raw) and (raw~=t.floor or s.currentPlaceID~=t.id) then self.recentDungeonExit=nil end
            return
        end
        if id(raw) and raw~=t.map and raw~=t.floor then self.recentDungeonExit=nil;return end
        if not (read(IsInInstance)==false and read(UnitOnTaxi,"player")==false and read(IsInRaid)==false
            and read(UnitIsDeadOrGhost,"player")==false and raw==t.map and raw==s.currentMap
            and raw==s.rawPlayerMap and raw==stamp.rawMapID and s.currentPlaceID=="zone:"..raw
            and read(Q and Q.IsOnQuest,t.questID)==true and s.listedQuestIDs and s.listedQuestIDs[t.questID]
            and s.completed and s.completed[t.questID]==false) then return end
        return t
    end
    function frame:MatchAfterRunHandIn(plan,visit)
        local t=plan and plan.token
        if t and visit and t.questID==visit.questID and t.owner==visit.owner and t.guid==visit.guid
            and t.level==visit.level and t.faction==visit.faction and t.entity==visit.entity
            and t.actor==visit.actor and t.mapID==visit.map and t.method=="native_ready_point"
            and plan.evidence and plan.evidence.coversNextLevel==false then return plan end
    end
    function frame:CanPauseOffChartLevelingPlan(area,outdoorFinish)
        local s=w.result
        local stamp=s and s.levelingOfferIdentity
        local chart=s and s.currentMap
        if not (area and area.prospects and area.kind=="zone" and id(area.map) and area.map~=chart and not area.here
            and self.areaMode=="leveling" and self:GetLevelingColdScope() and not self.dungeonManualOwner
            and id(chart) and stamp and stamp.owner==AT.char and stamp.guid==characterKey()
            and stamp.faction==read(UnitFactionGroup,"player") and stamp.level==s.level
            and stamp.level==read(AT.GetLiveLevelGuideLevel) and s.currentPlaceID=="zone:"..chart
            and stamp.rawMapID==chart and s.rawPlayerMap==chart
            and read(C_Map and C_Map.GetBestMapForUnit,"player")==chart
            and read(UnitOnTaxi,"player")==false and read(IsInRaid)==false and read(IsInInstance)==false
            and read(UnitIsDeadOrGhost,"player")==false
            and (outdoorFinish==true or dungeonPreference(stamp.guid)~=false)) then return end
        -- A work-zone label can hide a pickup here. Only interrupt an
        -- actual trip, not a useful local start or a scout/unknown plan.
        local reported
        for _,row in ipairs(area.rows or {}) do
            if row.actionable and row.action=="pick_up" and not row.partyDeferred and not knownNoXP(row) then
                local source=area.sources[row.id]
                if not (source and id(source.offerMap) and source.offerMap~=chart
                    and source.offerPlaceID=="zone:"..source.offerMap) then return end
                reported=reported or row.xpConfidence=="verified" and id(row.xp)
            end
        end
        return reported
    end
    function frame:SameNearbyOutdoorFinish(a,b)
        if a==b then return true end
        return a and b and a.nearbyFinish and b.nearbyFinish
            and a.id==b.id and a.actor==b.actor and a.recipientEntity==b.recipientEntity
            and a.x==b.x and a.y==b.y and a.xp==b.xp and a.map==b.map and a.raw==b.raw
            and a.owner==b.owner and a.guid==b.guid and a.faction==b.faction and a.level==b.level
        -- Yards can change on either side of a settled result without
        -- needing a redraw. A transition between work and nil does not.
    end
    -- Readiness may first settle on an XP event, just before the
    -- movement tick. Test the currently shown action against the same
    -- transition in either path without querying another map or route.
    function frame:NearbyOutdoorFinishChanged(prior,nextFinish)
        local pane=areaPicker.recovery
        local shown=pane and pane:IsShown() and pane.work and pane.work.nearbyFinish and pane.work or nil
        local entered=nextFinish and not self:SameNearbyOutdoorFinish(prior,nextFinish)
        if not (shown or entered) or not self:GetLevelingColdScope() then return end
        local allowed=self:CanPauseOffChartLevelingPlan(self.activityBestArea,true)
        return shown and (not self:SameNearbyOutdoorFinish(shown,allowed and nextFinish or nil)
                or pane:HasWithdrawnNearbyPickup(w.result,nextFinish))
            or entered and allowed
    end
    function frame:MatchNearbyDungeonHandIn(plan,allowed)
        local t=plan and plan.token
        -- Same proximity ceiling as a ready outdoor interruption. The
        -- existing provider has already checked the signed endpoint and
        -- live objectives/cost, not travel, party, or run completion.
        if allowed and t and t.outdoor==false and t.method=="native_ready_point"
            and plan.disposition=="actionable" and plan.evidence.coversNextLevel==false
            and id(plan.evidence.reportedXP) and ordinary(plan.directYards)
            and type(plan.directYards)=="number" and plan.directYards>=0 and plan.directYards<=75 then
            local a=read(_G.GetQuestUiMapID,t.questID,true)
            local b=read(C_QuestLog and C_QuestLog.GetQuestUiMapID,t.questID,true)
            if (a==t.mapID or b==t.mapID) and (a==nil or a==0 or a==t.mapID)
                and (b==nil or b==0 or b==t.mapID) then return plan end
        end
    end
    -- Policy/result handoff for the Plan Board. The chart and existing
    -- preview controls remain in charge of what is on screen.
    function frame:AllowsMainDungeonReview()
        return dungeonPreference(characterKey())~=false
    end
    function frame:RefreshLevelingActivity(reuseContacts)
        if self.areaMode~="leveling" or not self:IsShown() or not areaPicker:IsShown() or not w:IsShown()
            or type(AT.BuildLevelingActivityDecision)~="function" then
            self.activityDecision,self.activityCache=nil,nil
            return
        end
        local c=AT.ReadLevelingActivityContext(w.result)
        -- Compare already includes distinct dungeon prep by default. A
        -- saved explicit opt-out also excludes outside-band individual
        -- quest pickups. The internal flag name predates early prep.
        c.aboveBandDungeonPrep=dungeonPreference(characterKey())~=false
        local cached=self.activityCache
        if not cached or cached.snapshot~=w.result or not c.guid or cached.owner~=c.owner or cached.guid~=c.guid
            or cached.mapID~=c.mapID or cached.level~=c.level or cached.rawMapID~=c.rawMapID
            or cached.faction~=c.faction or cached.slots~=c.slots or cached.partyCount~=c.partyCount or cached.raid~=c.raid
            or cached.inInstance~=c.inInstance or cached.onTaxi~=c.onTaxi or cached.bagFlavor~=c.bagFlavor
            or cached.aboveBandDungeonPrep~=c.aboveBandDungeonPrep then
            c.snapshot=w.result
            c.dungeon=id(c.level) and c.level<60 and id(c.mapID) and c.guid and type(AT.CollectLevelingDungeonActivities)=="function"
                and read(AT.CollectLevelingDungeonActivities,w.result,c) or {}
            c.bag=read(AT.CollectLevelingBagActivities,w.result,c) or {}
            c.payoutSources=read(AT.CollectLevelingPayoutSources,w.result,c)
            self.activityCache,cached=c,c
        end
        local zones=self.activityBoardZones
        if areaPicker.planBoard and areaPicker.planBoard:IsShown() and type(zones)=="table" and id(c.mapID) and c.slots and c.slots>0 then
            local memo=cached.outdoors
            local origin=AT.LevelingCompareOpenOrigin(self,w.result)
            local same=not origin and memo and memo.zones==zones
            local contacts
            if not same or not reuseContacts then
                contacts={}
                for i=1,math.min(4,#zones) do contacts[i]=openPickupContacts(zones[i],w.result) end
                if same then for i=1,math.min(4,#zones) do
                    if not samePickupContacts(memo.contacts[i],contacts[i]) then same=false;break end
                end end
            end
            if same and memo.rewardCourse
                and AT.LevelingRewardCourseMode(memo.rewardCourse,w.result)~=memo.rewardMode then
                same=false
                contacts=contacts or memo.contacts
            end
            if not same then
                memo={zones=zones,contacts=contacts,choices={}}
                for i=1,math.min(4,#zones) do
                    local area=zones[i]
                    local order=expedition(area,w.result,contacts[i],c.slots,origin)
                    local first=order.entries[1]
                    if order.rewardCourse then memo.rewardCourse,memo.rewardMode=order.rewardCourse,order.rewardMode end
                    if first then memo.choices[#memo.choices+1]={area=area,step=first.item} end
                end
                cached.outdoors=memo
            end
            c.outdoorOptions=memo.choices
        else cached.outdoors=nil end
        if self.walkEvidence then
            c.pickupApproaches=read(AT.LevelingApproachesFor,c,self.walkEvidence)
            if not c.pickupApproaches then self.walkEvidence=nil end
        end
        self.activityContextForBoard=c
        self.activityDecision=AT.BuildLevelingActivityDecision(w.result,self.activityBestArea,nil,c,cached.dungeon,cached.bag)
        self.activityDecision.heldDungeons=cached.dungeon.heldReviews
        local visit=self:RecentDungeonExterior()
        local board=areaPicker.planBoard
        local compareReady=board and board:IsShown() and not board.bagOnly
        local canCheckNearby=self:CanPauseOffChartLevelingPlan(self.activityBestArea)
            or self.emptyReadyReview~=nil and self.emptyReadyReview==w.result
        local payout,nearbyFinish,readyReview=read(AT.ChooseLevelingPayout,w.result,c,cached.payoutSources,
            compareReady or visit~=nil or canCheckNearby)
        self.activityDecision.payout,self.activityDecision.nearbyFinish=payout,nearbyFinish
        self.activityDecision.readyReview=compareReady and readyReview or nil
        if compareReady and board:IsVisible() then
            self.activityDecision.aboveBandHeldQuest=read(AT.GetLevelingAboveBandHeldQuestReview,w.result,c,cached.dungeon)
            self.activityDecision.heldCompareWithoutXP=self:ReadHeldCompareWithoutXP()
        end
        if self.activityDecision.readyReview then
            local remaining=read(AT.GetLevelingHeldDungeonReviewAlongsidePayout,w.result,c,cached.dungeon,readyReview)
            if remaining then
                local reviews=self.activityDecision.heldDungeons
                local separate={remaining}
                for _,plan in ipairs(reviews or {}) do separate[#separate+1]=plan end
                self.activityDecision.heldDungeons=separate
            end
        end
        self.activityDecision.afterRun=self:MatchAfterRunHandIn(readyReview,visit)
        self.activityDecision.nearbyDungeonHandIn=self:MatchNearbyDungeonHandIn(readyReview,canCheckNearby)
        local field=areaPicker.fieldGuide
        if field and field.compare then field.compare.caption:SetText(payout and "Level up here" or "Compare plans") end
        return self.activityDecision
    end
    function frame:RefreshPayoutAffordability()
        if self.RefreshProspectAffordability and self:RefreshProspectAffordability() then return end
        if self.RefreshDungeonHandinAffordability and self:RefreshDungeonHandinAffordability() then return end
        local c,s=self.activityContextForBoard,w.result
        if not (w:IsShown() and self:IsShown() and areaPicker:IsShown() and self.areaMode=="leveling"
            and self.activityCache and self.activityCache.snapshot==s and c and c.owner==AT.char
            and c.guid==characterKey() and c.level==read(AT.GetLiveLevelGuideLevel)
            and c.rawMapID==read(C_Map and C_Map.GetBestMapForUnit,"player")
            and c.faction==read(UnitFactionGroup,"player") and read(IsInInstance)==false
            and read(UnitOnTaxi,"player")==false) then return end
        if read(AT.LevelingPayoutAffordabilityChanged,c)==true then self:UpdateAreaProgress() end
    end
    function frame:UpdateAreaProgress(skipRank)
        if not areaPicker:IsShown() then return end
        if not skipRank and self.RefreshNextLevelForecast and self:RefreshNextLevelForecast() then return self:Update() end
        local chapter=areaPicker.fieldGuide and areaPicker.fieldGuide.chapterRun
        if self.areaMode=="leveling" and chapter and chapter.twoContacts and chapter.waiting
            and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[chapter.quest]==true
            and chapter.gapSeen~=AT.ReadLevelingTwoContactGap(w.result) then
            chapter.gapSeen=AT.ReadLevelingTwoContactGap(w.result)
            return self:Update()
        end
        if self.areaMode=="leveling" and self.activityDecision then
            local previous=self.activityDecision.nearbyFinish
            self:RefreshLevelingActivity(true)
            -- A fresh XP read must not consume a nearby hand-in before
            -- its first render. updateAreas already owns the normal paint
            -- when skipRank is set; never re-enter it from its own render.
            if not skipRank and self:NearbyOutdoorFinishChanged(previous,
                self.activityDecision and self.activityDecision.nearbyFinish) then return self:Update() end
            if self.RefreshPlanBoard then self:RefreshPlanBoard() end
            if self.ReconcileRecoveryPayout then self:ReconcileRecoveryPayout() end
        end
        if self.areaMode=="leveling" and areaPicker.fieldGuide and areaPicker.fieldGuide:IsShown() then
            if self.AutomaticLevelingPayout and self:AutomaticLevelingPayout() then return self:Update() end
            local desk=areaPicker.fieldGuide
            local plan=desk.plan
            if plan and plan.rewardCourse and not (desk.focusStamp or desk.preview or desk.reading
                or desk.roadbook or desk.chosen or desk.followHere)
                and AT.LevelingRewardCourseMode(plan.rewardCourse,w.result)~=plan.rewardMode then
                desk.census=nil
                return self:Update()
            end
            areaProgress:Hide();desk:Progress();return
        end
        areaProgress:SetShown(focusedArea~=nil and not focusedArea.heldOnly and not areaPicker.leadMode)
        if focusedArea and not focusedArea.heldOnly then
            areaProgress:SetWidth(math.max(200,canvas:GetWidth()-58))
            areaProgress:SetText(focusedArea.prospects and prospectPreview(focusedArea,w.result and w.result.level,frame.areaMode=="topZones")
                or areaProjection(focusedArea,w.result and w.result.level))
        end
    end
    local list={}
    areaPicker.rows=list
    local comparison=CreateFrame("Frame",nil,areaPicker)
    comparison:SetAllPoints(areaPicker)
    comparison:Hide()
    areaPicker.zoneComparison=comparison
    function comparison:CatalogOrder(areas,level)
        if self.catalogAreas==areas and self.catalogLevel==level then return self.catalogOrder,self.catalogByArea end
        local catalog,stats={},{}
        for _,a in ipairs(areas) do
            local stat=AT.GetLevelingCatalogComparison(a,level)
            stats[a.id]=stat
            local live=a.confirmed>(a.pickupZero or 0) and not AT.LevelingPartyDeferredArea(a)
            if not live and (a.materialChecks or 0)==0 and stat.starts>0 then catalog[#catalog+1]=a end
        end
        table.sort(catalog,function(a,b)
            local x,y=stats[a.id],stats[b.id]
            -- Completion-aware recorded starts are a separate evidence tier.
            if (x.paidChecks>0)~=(y.paidChecks>0) then return x.paidChecks>0 end
            if x.near~=y.near then return x.near>y.near end
            if x.starts~=y.starts then return x.starts>y.starts end
            if x.unknown==y.unknown and x.estimated~=y.estimated then return x.estimated>y.estimated end
            if x.unknown~=y.unknown then return x.unknown<y.unknown end
            if a.here~=b.here then return a.here end
            if a.name~=b.name then return a.name<b.name end
            return a.id<b.id
        end)
        self.catalogAreas,self.catalogLevel,self.catalogOrder,self.catalogByArea=areas,level,catalog,stats
        return catalog,stats
    end
    function frame:CatalogJourneyScope(s)
        local stamp=s and s.levelingOfferIdentity
        if self.areaMode~="leveling" or not self:GetLevelingColdScope() or not (stamp and s.historyLoaded==true
            and stamp.owner==AT.char and stamp.guid==characterKey() and stamp.guid
            and (stamp.faction=="Alliance" or stamp.faction=="Horde") and stamp.faction==read(UnitFactionGroup,"player")
            and id(s.level) and s.level<60 and stamp.level==s.level and s.level==read(AT.GetLiveLevelGuideLevel)
            and id(s.currentMap) and s.currentPlaceID=="zone:"..s.currentMap and id(s.rawPlayerMap)
            and stamp.rawMapID==s.rawPlayerMap and s.rawPlayerMap==read(C_Map and C_Map.GetBestMapForUnit,"player")
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false) then return end
        return true
    end
    function comparison:CatalogJourney(areas,s)
        if not frame:CatalogJourneyScope(s) then return end
        if self.catalogJourneySnapshot==s and self.catalogJourneyAreas==areas then
            local plan=self.catalogJourneyPlan
            if plan and plan.id then
                local listed,pending,paid=s.listedQuestIDs or {},s.pendingAccepted or {},s.completed or {}
                if listed[plan.id] or pending[plan.id] or paid[plan.id]==true
                    or plan.prerequisite and (listed[plan.prerequisite] or pending[plan.prerequisite]
                        or paid[plan.prerequisite]~=true) then
                    return {zone=plan.zone,count=plan.count,here=plan.here,nearby=plan.nearby,uncertain=true}
                end
            end
            return plan
        end
        self.catalogJourneySnapshot,self.catalogJourneyAreas,self.catalogJourneyPlan=s,areas,nil
        local order,stats=self:CatalogOrder(areas,s.level)
        local area=order[1]
        if not area then return end
        local best,quest,weight,prerequisite,blocked,uncertain
        for _,row in ipairs(area.rows) do
            local q=AT.GetLevelingTop10CatalogQuest(area,row)
            if q and safeTitle(row.giver) and safeTitle(row.name) then
                -- First visit a signed paid prerequisite handoff if present.
                -- Otherwise preserve the existing prospect order within level fit.
                local fit=id(q.level) and math.abs(q.level-s.level)<=4 and 1 or 0
                local priority=(row.projected and row.projected.paidGate and 2 or 0)+fit
                local prior=read(AT.GetLevelingCatalogPayoutPrerequisite,row.id,row.name)
                local state=prior==nil and true or nil
                if id(prior) then
                    if s.listedQuestIDs and s.listedQuestIDs[prior] or s.pendingAccepted and s.pendingAccepted[prior] then
                        state=false
                    elseif s.completed then state=s.completed[prior] end
                end
                if state==false then blocked=true
                elseif state~=true then uncertain=true
                elseif not weight or priority>weight then best,quest,weight,prerequisite=row,q,priority,prior end
            end
        end
        local nearby=not area.here and stats[s.currentPlaceID]
        local alternate=nearby and nearby.starts>0 and safeTitle(s.currentPlaceName)
        local plan={zone=area.name,actor=best and best.giver,quest=best and best.name,
            id=best and best.id,prerequisite=prerequisite,
            count=stats[area.id].starts,here=area.here==true,blocked=blocked,uncertain=uncertain,
            point=best and best.recordedPoint,nearby=alternate and ("%s (%d recorded)"):format(alternate,nearby.starts),
            prior=best and best.projected and best.projected.paidGate and safeTitle(best.projected.priorTitle),
            estimate=quest and id(quest.levelingEstimatedXP) and quest.levelingEstimatedXP or nil}
        self.catalogJourneyPlan=plan
        return plan
    end
    local headings={{"Area",{.91,.83,.70,1}},{"Plan starts",{.48,.88,.78,1}},{"Plan XP",{1,.78,.40,1}},
        {"Plan est. XP",{.67,.81,.95,1}},{"XP unknown",{.81,.79,.74,1}},
        {"Catalog",{.86,.75,.54,1}},{"Catalog est. XP",{.86,.75,.54,1}}}
    local function comparisonInk(parent,caption,tint,font)
        local o=theme.label(parent,font or "GameFontHighlightSmall",caption,tint)
        o:SetWordWrap(false)
        return o
    end
    local function column(o,parent,x,y,width,height)
        o:ClearAllPoints()
        o:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
        o:SetSize(width,height)
    end
    local function compareColumns()
        local width=math.floor(canvas:GetWidth()-OUTER_LEFT-OUTER_RIGHT-28)
        local body=width-82
        local gx,tw={3},{}
        tw[1]=body
        for i,spec in ipairs({{62,.100},{59,.097},{76,.116},{75,.112},{61,.092},{92,.133}}) do
            tw[i+1]=math.max(spec[1],math.floor(body*spec[2]))
            tw[1]=tw[1]-tw[i+1]
        end
        for i=2,#headings do gx[i]=gx[i-1]+tw[i-1] end
        for i,h in ipairs(comparison.headings) do column(h,comparison,14+gx[i],58,tw[i]-5,16) end
        return gx,tw
    end
    comparison.headings={}
    for i,spec in ipairs(headings) do
        comparison.headings[i]=comparisonInk(comparison,spec[1],spec[2])
    end
    for i=1,PAGE do
        local row=CreateFrame("Frame",nil,areaPicker)
        row:SetPoint("TOPLEFT",14,-AREA_ROW_TOP-(i-1)*AREA_ROW_STRIDE)
        row:SetPoint("TOPRIGHT",areaPicker,"TOPRIGHT",-14,-AREA_ROW_TOP-(i-1)*AREA_ROW_STRIDE)
        row:SetHeight(AREA_ROW_HEIGHT)
        row.name=theme.label(row,"GameFontHighlight","")
        row.name:SetPoint("TOPLEFT",3,-2)
        row.detail=theme.label(row,"GameFontHighlightSmall","")
        row.detail:SetPoint("TOPLEFT",3,-21)
        row.detail:SetWordWrap(false)
        row:SetScript("OnEnter",function(self)
            local item=self.item
            if GameTooltip and item and item.action=="materials_check" and self:IsVisible()
                and frame.areaMode=="topZones" and self.area and self.area.map==item.objectiveMap then
                GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
                GameTooltip:AddLine(item.name,.98,.82,.57,true)
                GameTooltip:AddLine(("Current offer%s in %s."):format(item.giver and (" from "..item.giver) or "",
                    item.offerPlaceName),.90,.84,.73,true)
                GameTooltip:AddLine("Recorded work: "..item.objectiveArea..". Check your bags before deciding whether to travel.",1,.95,.86,true)
                GameTooltip:AddLine(item.xp and (rewardNumber(item.xp).." reported XP after completion; not counted in this plan.")
                    or "XP not reported; not counted in this plan.",.75,.74,.69,true)
                GameTooltip:Show()
                return
            end
            if not (GameTooltip and item and item.action=="locked_followup" and self:IsVisible()
                and AT.GetLevelingTop10FrontierSide(self.area,w.result)) then return end
            GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
            GameTooltip:AddLine(item.name,.98,.82,.57,true)
            GameTooltip:AddLine(item.any and "Turn in any one of these quests:" or "Still needs these hand-ins:",.90,.84,.73,true)
            for _,name in ipairs(item.remaining) do GameTooltip:AddLine(name,1,.95,.86,true) end
            GameTooltip:AddLine("Offer not confirmed. Not included in leveling totals.",.75,.74,.69,true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave",function(self)
            if GameTooltip and read(GameTooltip.IsOwned,GameTooltip,self)==true then GameTooltip:Hide() end
        end)
        row:EnableMouse(false)
        row.comparison={}
        row.compareRule=theme.fill(row,"BORDER",{.30,.24,.17,1})
        row.compareRule:Hide()
        for j=2,#headings do
            row.comparison[j]=comparisonInk(row,"",headings[j][2],"GameFontHighlight")
            row.comparison[j]:Hide()
        end
        row.catalogFollowups=comparisonInk(row,"",headings[6][2])
        row.catalogUnknown=comparisonInk(row,"",headings[7][2])
        row.catalogFollowups:Hide();row.catalogUnknown:Hide()
        row.preview=theme.button(row,"Preview",76,20,0,0,function()
            if row.area then
                areaPicker.frontierMode,areaPicker.frontierCache=nil,nil
                areaChoice,areaPage,areaNotice=row.area,1,nil;frame:Update()
            end
        end)
        row.preview:ClearAllPoints();row.preview:SetPoint("RIGHT",row,"RIGHT",-88,0)
        row.map=theme.button(row,"Map",76,20,0,0,function() openRankedMap(row) end)
        row.map:ClearAllPoints();row.map:SetPoint("RIGHT",row,"RIGHT",-88,0)
        row.map:Hide()
        row.browse=theme.button(row,"Browse",76,20,0,0,function()
            local area,item=row.area,row.item
            if area and area.prospects then trackProspect(row);return end
            if not (area and row:IsShown() and row.browse:IsShown() and w:IsShown()
                and frame:IsShown() and areaPicker:IsShown() and w.ShowJourneyAreaInBrowser) then return end
            if not focusedArea then w.ShowJourneyAreaInBrowser(area);return end
            if not focusedArea or area.id~=focusedArea.id or area.kind~=focusedArea.kind or not item
                or row.browseOwner~=AT.char or row.browseCharacter~=characterKey() then return end
            local fresh=freshRankedArea(area)
            local source=fresh and fresh.sources[item.id]
            if source then
                local steps=item.actionable and fresh.rows or fresh.blocked
                for _,step in ipairs(steps or {}) do
                    if step.id==item.id and step.action==item.action then
                        w.ShowJourneyAreaInBrowser(source.browsePlace or fresh,source.quest)
                        return
                    end
                end
            end
            areaNotice="That quest step changed. Review the refreshed steps."
            frame:Update()
        end)
        row.browse:ClearAllPoints();row.browse:SetPoint("RIGHT",row,"RIGHT",0,0)
        list[i]=row
    end
    local function switchPage(delta) areaPage=math.max(1,areaPage+delta);frame:Update() end
    local pageBack=theme.button(areaPicker,"Prev",54,AREA_BUTTON_HEIGHT,0,0,function()switchPage(-1)end)
    pageBack:ClearAllPoints();pageBack:SetPoint("BOTTOMRIGHT",areaPicker,"BOTTOMRIGHT",-76,AREA_FOOTER_INSET)
    local pageNext=theme.button(areaPicker,"Next",54,AREA_BUTTON_HEIGHT,0,0,function()switchPage(1)end)
    pageNext:ClearAllPoints();pageNext:SetPoint("BOTTOMRIGHT",areaPicker,"BOTTOMRIGHT",-14,AREA_FOOTER_INSET)
    local chooseAreas=theme.button(areaPicker,"All areas",90,21,0,0,function()
        nextAreaPreviewRecord,nextAreaPreviewSteps=nil,nil;areaChoice,areaPage,areaNotice=nil,1,nil;frame:Update()
    end)
    chooseAreas:ClearAllPoints();chooseAreas:SetPoint("BOTTOMLEFT",areaPicker,"BOTTOMLEFT",14,AREA_FOOTER_INSET)
    if theme.wheel then
        local function scrollArea(_,delta)
            if not frame:IsShown() or not areaPicker:IsShown() then return end
            if delta>0 and pageBack:IsShown() then switchPage(-1)
            elseif delta<0 and pageNext:IsShown() then switchPage(1) end
        end
        theme.wheel(areaPicker,scrollArea)
        for _,row in ipairs(list) do
            theme.wheel(row.preview,scrollArea)
            theme.wheel(row.map,scrollArea)
            theme.wheel(row.browse,scrollArea)
        end
    end
    areaPicker:Hide()
    local browseArea=theme.button(areaPicker,"Browse area",95,21,0,0,function()
        if areaChoice and w.ShowJourneyAreaInBrowser then w.ShowJourneyAreaInBrowser(areaChoice) end
    end)
    browseArea:ClearAllPoints();browseArea:SetPoint("LEFT",chooseAreas,"RIGHT",6,0)
    if dynamic then
        areaPicker.leadToggle=theme.button(areaPicker,"Recorded starts",128,21,0,0,function()
            if not (w:IsShown() and frame:IsShown() and areaPicker:IsShown() and areaChoice
                and areaPicker.leadToggle:IsShown()) then return end
            if areaPicker.leadMode then areaPicker.leadMode=nil
            else areaPicker.leadMode={choice=areaChoice,owner=characterKey()} end
            areaPage,areaNotice=1,nil
            frame:Update()
        end)
        areaPicker.leadToggle:ClearAllPoints()
        areaPicker.leadToggle:SetPoint("LEFT",browseArea,"RIGHT",6,0)
        areaPicker.leadToggle:Hide()
    end
    -- Retain the finished batch until the player explicitly opens a
    -- verified next area. Do not turn travel, preview or route into a write.
    local rankedCensus,rankedStrategy,rankedZones,localPayouts,rankedDungeons
    local function dynamicZones()
        if rankedCensus~=w.result or rankedStrategy~=w.journeyStrategy or rankedDungeons~=dungeon or not rankedZones then
            rankedCensus,rankedStrategy,rankedDungeons=w.result,w.journeyStrategy,dungeon
            local areas=bestAreas(w,false,nil,nil,nil,dungeon)
            rankedZones=AT.RankJourneyLevelingZones(areas,w.result and w.result.level,true)
            localPayouts={}
            for _,area in ipairs(areas) do
                if area.here then
                    for _,step in ipairs(area.rows) do
                        if step.actionable and step.action=="turn_in" and step.xpConfidence=="verified"
                            and id(step.xp) and step.verifiedNearby then
                            localPayouts[#localPayouts+1]={step=step,source=area.sources[step.id],place=area}
                        end
                    end
                end
            end
        end
        return rankedZones
    end
    function frame:UpdateLiveLevelAdvice()
        if not dynamic or areaPicker:IsShown() then return end
        local snapshot=w.result
        local level=read(UnitLevel,"player")
        -- A cheap repaint can precede the queued quest census. Don't
        -- advertise a prior level or departed chart as current.
        local current=snapshot and id(level) and level<60 and level==snapshot.level
            and rankedCensus==snapshot and not (w.HasJourneyLocationChanged and w:HasJourneyLocationChanged())
        local top=current and rankedZones and rankedZones[1]
        local winner,winnerYards
        local map=location(snapshot)
        local xp,cap
        if current and #(localPayouts or {})>0 then xp,cap=read(UnitXP,"player"),read(UnitXPMax,"player") end
        if current and id(cap) and type(xp)=="number" and xp>=0 and xp<cap and xp%1==0 and id(map)
            and read(IsInInstance)==false then
            local from=#(localPayouts or {})>0 and currentRankingPosition(map)
            if from then
                local x,y,width,height=from.x,from.y,from.w,from.h
                for _,item in ipairs(localPayouts or {}) do
                    local step=item.step
                    local proof=step.verifiedNearby
                    local yards=math.sqrt(((proof.x-x)*width)^2+((proof.y-y)*height)^2)
                    if yards<=250 and step.xp>=cap-xp and step.map==map and item.source then
                        local state=facts(step.id,{q=item.source.quest,place=item.place},snapshot,false)
                        -- A pure repaint can precede the coalesced census. A
                        -- cached Turn in is not stronger than exact native
                        -- departure or a corroborated readiness reversal.
                        local Q=C_QuestLog
                        local invalid=Q and exactHeldDeparture(Q,step.id)
                        if not invalid and Q and owner~=nil and characterKey()==owner then
                            local ready=read(Q.ReadyForTurnIn,step.id)
                            if ready==false or ready==0 then
                                local held,row=exactVisibleNativeHold(Q,step.id)
                                invalid=held and (row.isComplete==nil or row.isComplete==false or row.isComplete==0)
                            end
                        end
                        if state.held==true and state.ready==true and state.turnedIn~=true and state.eligible~=false
                            and not invalid and (not winner or yards<winnerYards or yards==winnerYards and step.id<winner.id) then
                            winner,winnerYards=step,yards
                        end
                    end
                end
            end
        end
        self.levelUpTurnIn=winner
        local text=winner and ("Level up nearby: Turn in %s (%d XP)"):format(winner.name,winner.xp)
            or top and ("Best zone now: %s  |  %d actionable quests%s"):format(top.name,#top.rows,top.here and "  |  You're here" or "") or ""
        if buildFeedback:GetText()~=text then buildFeedback:SetText(text) end
    end
    local nextAreaResult,nextAreaStrategy,nextAreaDungeons,nextAreaMap,nextAreaRecord,nextAreaOnlyObjectives,nextAreaCandidate
    local function nextArea(map,record,onlyObjectives)
        if nextAreaResult~=w.result or nextAreaStrategy~=w.journeyStrategy
            or nextAreaDungeons~=dungeon or nextAreaMap~=map or nextAreaRecord~=record or nextAreaOnlyObjectives~=onlyObjectives then
            nextAreaResult,nextAreaStrategy,nextAreaDungeons,nextAreaMap,nextAreaRecord,nextAreaOnlyObjectives=w.result,w.journeyStrategy,dungeon,map,record,onlyObjectives
            nextAreaCandidate=nil
            local skipped=record and record.skipped
            local function findArea(mode)
            local candidates=bestAreas(w,dungeon,nil,skipped,mode)
            if dynamic and mode==true then
                local order,ranked={},dynamicZones()
                for i,a in ipairs(ranked) do order[a.id]=i end
                local unranked=#ranked+1
                local existing={}
                for i,a in ipairs(candidates) do existing[a.id]=i end
                table.sort(candidates,function(a,b)
                    local aRank,bRank=order[a.id] or unranked,order[b.id] or unranked
                    return aRank==bRank and existing[a.id]<existing[b.id] or aRank<bRank
                end)
            end
            for _,a in ipairs(candidates) do
                for _,step in ipairs(a.rows) do
                    if (not skipped or not skipped[step.id]) and step.action~="turn_in"
                        and (not onlyObjectives or step.action=="objective") then
                        local chart=rankedMap(a,step,w.result)
                        if id(chart) and chart~=map then
                            local source=a.sources and a.sources[step.id]
                            local pickupName=a.kind=="dungeon" and step.action=="pick_up" and source
                                and source.offerMap==chart and safeTitle(step.offerPlaceName)
                            local objective=a.kind=="dungeon" and step.action=="objective" and source
                                and source.quest.held and source.quest.journeyBrowseMap==chart
                                and read(C_Map and C_Map.GetMapInfo,chart)
                            local exactInstance=dynamic and type(objective)=="table" and ordinary(objective.mapType)
                                and objective.mapType==(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
                            -- A ready dungeon quest can start out of zone. Use
                            -- the verified pickup chart, not the instance or
                            -- its entrance. Never substitute another starter.
                            if chart==a.map or dynamic and pickupName or exactInstance then
                                if pickupName then a.pickupMap,a.pickupName,a.pickupQuest=chart,pickupName,step.id end
                                if exactInstance then a.objectiveMap,a.objectiveQuest=chart,step.id end
                                if dynamic then a.nextStep={id=step.id,action=step.action,name=safeTitle(step.name),map=chart} end
                                nextAreaCandidate=a
                                return a
                            end
                        end
                    end
                end
            end
            end
            if findArea(true) then return nextAreaCandidate end
            if w.result and id(w.result.level) and w.result.level<60 then findArea("held") end
        end
        return nextAreaCandidate
    end
    frame.previewNextArea=theme.button(frame,"Preview next area",135,22,0,0,function()
        local expected,consent=frame.nextAreaCandidate,frame.nextAreaContext
        if not expected or not consent or not frame.previewNextArea:IsShown() or not refreshEvidence() then return end
        frame:Update()
        local target,updated=frame.nextAreaCandidate,frame.nextAreaContext
        -- A new recommendation is a different decision, not permission
        -- to replace the area named on the old button.
        if not target or not updated or target.id~=expected.id or target.map~=expected.map or target.kind~=expected.kind
            or target.pickupMap~=expected.pickupMap or target.pickupQuest~=expected.pickupQuest
            or target.objectiveMap~=expected.objectiveMap or target.objectiveQuest~=expected.objectiveQuest
            or updated.owner~=consent.owner or updated.record~=consent.record or updated.origin~=consent.origin then return end
        local shownStep,freshStep=expected.nextStep,target.nextStep
        if shownStep and (not freshStep or freshStep.id~=shownStep.id or freshStep.action~=shownStep.action
            or freshStep.map~=shownStep.map) then return end
        nextAreaPreviewRecord,nextAreaPreviewSteps=current and current.record,{}
        for _,step in ipairs(target.rows) do
            local chart=step.action~="turn_in" and rankedMap(target,step,w.result)
            if id(chart) and (chart==target.map or step.id==target.pickupQuest and chart==target.pickupMap
                or step.id==target.objectiveQuest and chart==target.objectiveMap) then
                nextAreaPreviewSteps[step.id]=true
            end
        end
        frame.areaMode=nil
        areaChoice,areaPage,areaNotice=target,1,nil
        areaPicker:Show();frame:Update()
    end)
    frame.previewNextArea:ClearAllPoints();frame.previewNextArea:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-14,-48)
    frame.previewNextArea:Hide()
    local planHere
    planHere=theme.button(areaPicker,"Plan here",86,21,0,0,function()
        local shown=focusedArea
        if areaPicker:IsShown() and planHere:IsShown() and (nextAreaPreviewRecord or not current) and areaChoice
            and shown and shown.id==areaChoice.id and shown.kind==areaChoice.kind and shown.map==areaChoice.map then
            -- Use the preview actually drawn for this click. A level-up
            -- can restrict the original area card to held work while the
            -- player travels, without changing the area or their consent.
            change("build",{record=nextAreaPreviewRecord,area=shown,owner=areaPicker.planHereOwner,
                previewedSteps=nextAreaPreviewSteps,pickupQuest=areaChoice.pickupQuest})
        end
    end)
    areaPicker.planHere=planHere
    planHere:ClearAllPoints();planHere:SetPoint("LEFT",browseArea,"RIGHT",6,0);planHere:Hide()
    local desk=dynamic and newFieldGuide(areaPicker,frame,w,canvas,theme,openRankedMap,trackProspect,
        forecastTrack,shownRankedMap,function() areaNotice=nil end)
    if desk then
        areaPicker.expeditionFollow=newExpeditionFollow(areaPicker,frame,w,canvas,theme,desk,function(old,item,new,step)
            if new then return step and sameStart(old,item,new,step) end
            local fresh=freshRankedArea(old)
            for _,pick in ipairs(fresh and fresh.rows or {}) do
                if pick.id==item.id and pick.action==item.action and sameStart(old,item,fresh,pick) then return fresh,pick end
            end
        end)
        desk.explore=theme.button(areaPicker,"View itinerary",125,21,0,0,function()
            if not (frame.areaMode=="topZones" and w:IsShown() and frame:IsShown() and areaPicker:IsShown()
                and desk.explore:IsShown() and focusedArea and focusedArea.prospects and #focusedArea.rows>0
                and desk.mapOwner==AT.char and desk.mapCharacter==characterKey()) then return end
            local desired=focusedArea.id
            if not refreshEvidence() then return end
            areaChoice,areaPage,areaNotice=nil,1,nil
            frame.areaMode="leveling"
            desk.preview=desired
            areaPicker.expeditionFollow:ReturnToLeveling(false)
            frame:Update()
            if w.OnJourneyViewChanged then w.OnJourneyViewChanged() end
        end)
        desk.explore:ClearAllPoints();desk.explore:SetPoint("TOPRIGHT",areaPicker,"TOPRIGHT",-111,-12)
        desk.explore:Hide()
    end
    local planBoard
    local function fromOutdoor(a,snapshot,capacity,contacts,origin,singleComparison)
        if not a or not (a.prospects and #a.rows>0) then return end
        local playerLocation=id(snapshot.currentMap) and id(snapshot.level)
        local order=expedition(a,snapshot,contacts,capacity,origin)
        local courseFirst,coursePeers,courseContact=AT.GetLevelingRankedCourseEntries(a,order,capacity)
        local first=courseFirst or order.entries[1]
        local starts,reported,estimated,unknown,groups,zero=AT.GetLevelingPartyPlanEvidence(a)
        local canChoose=playerLocation and capacity and capacity>0 and starts>0
            and first and first.item.actionable and not first.item.partyDeferred and not knownNoXP(first.item)
        local blocks={}
        if not playerLocation then blocks[1]="Waiting for your character's location."
        elseif first and first.item.fee then blocks[1]="Offer confirmed. "..AT.LevelingForecastFeeText(first.item.fee)
        elseif a.confirmed==0 then blocks[1]="Scouting only. No offer is confirmed."
        elseif starts==0 and groups>0 then blocks[1]="Check suggested party size before starting the group quests."
        elseif starts==0 then blocks[1]="No XP-bearing or unknown-reward starts for this plan."
        elseif capacity==0 then blocks[1]="Free a quest log slot before accepting."
        elseif not capacity then blocks[1]="Quest log capacity is not reported." end
        if order.rewardFirst then blocks[1]="Finish the separate objectives and hand in each quest. No travel time verified." end
        local single=canChoose and not courseFirst and order.singleReward
        if single then blocks[1]="This quest's reported XP is paid after hand-in. Travel time is not verified." end
        local take={}
        local stopYield,stopOrder,compactSteps,sequentialStep,fieldPair,heldField
        if first then
            local function pickup(e,names,actor)
                local detail=(e.item.giver and (e.item.giver.." in ") or "")..e.place..(e.coords and (" / "..e.coords) or "")
                if e.item.objectStarter then detail="Interact with "..e.item.objectStarter.." / "..detail end
                if e.item.fee then
                    detail=e.item.recordedDetail
                elseif names then
                    detail=names[1].."; "..names[2]..(#names>2 and ("; +%d more"):format(#names-2) or "")
                elseif e.item.completionWindow then
                    detail=detail.."   /   "..AT.GetLevelGuideQuestTimerCaption(e.item.completionWindow)
                end
                return {kind=e.item.actionable and "pickup" or "scout",
                    title=names and ("%d quests with %s"):format(#names,actor) or e.item.name,
                    detail=detail,actor=actor or e.item.giver,questID=e.item.id,mapID=e.map,x=e.x,y=e.y,
                    routeEvidence=e.x and e.item.actionable and "scene" or "unknown",
                    actionable=e.item.actionable and not e.item.partyDeferred and not knownNoXP(e.item) or false}
            end
            local excluded={[first.item.id]=true}
            local buddies,contact
            if not single then
                if courseFirst then buddies,contact=coursePeers,courseContact
                else
                    local group,_,proof=contactCompanions(order,first,capacity,true)
                    buddies,contact=group,proof
                end
            end
            local names
            if buddies then
                names={first.item.name}
                for _,e in ipairs(buddies) do names[#names+1]=e.item.name;excluded[e.item.id]=true end
                stopYield=canChoose and AT.GetLevelingLocalStopYield(a,first,buddies,contact,snapshot) or nil
            elseif canChoose and not single and capacity==1 then
                stopYield,contact,sequentialStep=AT.GetLevelingOneSlotStop(a,first,order,snapshot,capacity)
            end
            take[1]=pickup(first,names,buddies and contact.actor)
            if stopYield and stopYield.covers then
                local earned={}
                for _,r in ipairs(stopYield.members) do earned[#earned+1]=r.name end
                local confirmed=pickup(first,not stopYield.oneSlot and earned or nil,contact.actor)
                local full,compact,receipt=AT.BuildLevelingRewardStop(stopYield,contact,a,confirmed)
                if full then take,compactSteps,stopOrder=full,compact,receipt end
            end
            local partner
            if canChoose and not (single or singleComparison or stopOrder or buddies or courseFirst and not coursePeers) then
                partner,fieldPair=AT.CompareLevelingFieldPair(a,first,order,snapshot,capacity)
                if not fieldPair then heldField=AT.GetLevelingHeldFieldPair(a,first,snapshot,capacity) end
            end
            if fieldPair then
                local other=pickup(partner)
                -- Second pickup is verified but not a second Use/Track
                -- action. This is one chosen expedition, not automation.
                other.actionable=false
                take[2]=other
                take[3]={kind="objectives",title="Shared target: "..fieldPair.target,
                    detail=fieldPair.description,routeEvidence="unknown",actionable=false}
                take[4]={kind="objectives",title="Finish each quest's remaining objectives",
                    detail="Check both counters in your quest log. Credit and drops are not guaranteed.",routeEvidence="unknown",actionable=false}
                for i,e in ipairs({first,partner}) do
                    local q=e.item.id
                    local actor,place,finishMap=read(AT.GetLevelingFieldFinish,q)
                    actor,place=safeTitle(actor),safeTitle(place)
                    local recorded=not (actor and place) and safeTitle(read(AT.GetLevelGuideNativeHandInPreview,q,actor,finishMap))
                    local recipient=actor and place and (actor.." in "..place) or recorded
                    take[i+4]={kind="turnin",title=e.item.name,questID=q,
                        detail=recipient and "Recorded hand-in: "..recipient..". Not ready now."
                            or "Check the recipient in your quest log after objectives.",
                        routeEvidence="unknown",actionable=false}
                end
            end
            if not (stopOrder or fieldPair) and first.item.actionable then
                local q=first.item.id
                local goal=first.item.reputationGoal or safeTitle(read(AT.GetLevelingFieldGoal,q))
                local actor,areaName,finishMap=read(AT.GetLevelingFieldFinish,q)
                actor,areaName=safeTitle(actor),safeTitle(areaName)
                local delivery=first.item.delivery
                local payoff=first.item.localPayoutFirst
                local material=first.item.materialsReady
                if single then actor,areaName=single.contact.actor,a.name
                elseif delivery then actor,areaName=delivery.actor,delivery.area
                elseif material then actor,areaName=material.actor,a.name
                elseif payoff then actor,areaName=payoff.actor,payoff.area end
                -- Compare is another view of the same unaccepted quest.
                -- Reuse the Atlas's named hand-in witness for the missing
                -- preview, without supplying a route or a map target.
                local recorded
                if not (single or delivery or material or payoff or actor and areaName) then
                    local identity=snapshot.levelingOfferIdentity
                    if type(identity)=="table" and identity.owner==AT.char and identity.guid==characterKey()
                        and identity.level==read(AT.GetLiveLevelGuideLevel)
                        and identity.faction==read(UnitFactionGroup,"player") then
                        recorded=safeTitle(read(AT.GetLevelGuideNativeHandInPreview,q,actor,finishMap))
                    end
                end
                local work=first.item.crossChartWork
                local carries=first.item.fieldItemsInBags and not (delivery or work)
                local objectiveText=goal or "Read the objective after accepting."
                if first.item.completionWindow then objectiveText=AT.GetLevelGuideQuestTimerCaption(first.item.completionWindow).." "..objectiveText end
                take[2]={kind=delivery and "travel" or "objectives",
                    title=delivery and AT.FormatLevelingCourierLeg(delivery) or material and "Materials already in your bags"
                        or work and ("Objectives in "..work)
                        or carries and "Check credit for carried items" or first.item.name,
                    detail=material and ("You already carry "..material.list..". Check credit after accepting.")
                        or carries and "The listed items are in your bags. Check that WoW credits them after accepting."
                        or delivery and ("After pickup. Travel is unverified. "..(first.item.completionWindow
                        and AT.GetLevelGuideQuestTimerCaption(first.item.completionWindow) or ""))
                        or work and ("Travel after pickup is unverified. "..objectiveText) or objectiveText,
                    questID=q,mapID=single and single.contact.map or delivery and delivery.map or work and a.map or nil,
                    routeEvidence="unknown",actionable=false}
                take[3]={kind="turnin",title=actor and areaName and (actor.." in "..areaName) or recorded or "Check the quest log",
                    detail=single and ("Complete the objectives, then hand in this quest for %s reported XP."):format(rewardNumber(single.payout))
                        or delivery and (delivery.report and "XP after reporting, not at pickup." or "XP after delivery, not at pickup.")
                        or material and "Once the quest confirms the materials, return to the same NPC. The reward is not ready yet."
                        or payoff and "A local hand-in comes before the optional out-of-area deliveries."
                        or recorded and "Recorded hand-in after objectives. Not ready now; no route verified."
                        or actor and areaName and "Recorded recipient. Verify after objectives." or "Check who to return to after objectives.",
                    questID=q,actor=single and single.contact.actor or delivery and delivery.actor or nil,
                    mapID=single and single.contact.map or delivery and delivery.map or material and material.map or payoff and payoff.map or nil,
                    routeEvidence="unknown",actionable=false}
            end
            if not (stopOrder or single or fieldPair) then
                for _,e in ipairs(order.entries) do
                    if #take>=4 then break end
                    if not excluded[e.item.id] and (e.item.actionable or a.confirmed==0) then take[#take+1]=pickup(e) end
                end
            end
        end
        if heldField then
            table.insert(take,2,{kind="objectives",title="Shared field: "..heldField.target,questID=heldField.held,
                detail=heldField.detail,routeEvidence="unknown",actionable=false})
        end
        if canChoose and first then
            local continuation=AT.GetLevelingCampaignContinuations(a,first.item,snapshot)
            for _,r in ipairs(continuation or {}) do
                local fork=r.finalFork
                if fork or not single then
                    take[#take+1]={kind="inspect",title=r.title..(fork and " (after hand-in)" or " (after prerequisites)"),
                        detail=AT.FormatLevelingCampaignContinuation(r,true),actor=not fork and r.actor or nil,questID=r.questID,
                        mapID=not fork and r.mapID or nil,routeEvidence="unknown",actionable=false}
                end
            end
        end
        local chapter,canFollow=AT.GetLevelingChapterHorizon(a,first,snapshot)
        return {id=a.id,kind="outdoor",stage="expedition",title=a.name,mapID=a.map,chapter=chapter,canFollow=canFollow,stopYield=stopYield,
            rewardFirst=courseFirst and stopOrder~=nil or order.rewardFirst,singleReward=single,fieldPair=fieldPair,heldField=heldField,
            horizon=single and {kind="quick_level",payout=single.payout,gap=single.gap,unchecked=true,sameCamp=true} or nil,
            stopOrder=stopOrder,compactSteps=compactSteps,sequentialStep=stopOrder and sequentialStep or nil,
            disposition=canChoose and "actionable" or "preview",steps=take,blockers=blocks,
            evidence={available=starts,reportedXP=reported,estimatedXP=estimated,
                unknownRewards=unknown,scouts=a.leads,groupOffers=groups,knownZeroOffers=zero},
            token={snapshot=snapshot,owner=AT.char,character=characterKey(),faction=read(UnitFactionGroup,"player"),
                area=a,step=first and first.item}}
    end
    -- A different comparison, not a new rank or recommendation. Use the
    -- already-built local list and a small exact native reward/phase check.
    -- This never searches maps, promotes scout leads or estimates trip time.
    function frame:LocalComparisonPlan(a,s,capacity,origin)
        local map=s.currentMap
        local Q=C_QuestLog
        local stamp=s.levelingOfferIdentity
        local who=characterKey()
        local rows,xp={},0
        if not (a and a.here and a.map==map and id(map) and s.currentPlaceID==a.id and s.rawPlayerMap==map
            and stamp and stamp.owner==AT.char and who and stamp.guid==who and stamp.level==s.level
            and stamp.rawMapID==map and stamp.level==read(UnitLevel,"player")
            and stamp.faction==read(UnitFactionGroup,"player") and id(capacity)
            and read(C_Map and C_Map.GetBestMapForUnit,"player")==map
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
            and read(IsInRaid)==false and read(UnitIsDeadOrGhost,"player")==false
            and a.preferredCount-a.preferredZero>=1 and a.preferredCount-a.preferredZero<=8
            and id(a.preferredVerified) and a.preferredEstimated==0 and a.preferredUnknown==0) then return end
        local expected=a.preferredCount-a.preferredZero
        for _,r in ipairs(a.rows) do
            -- Actionable compatible rows are first in the existing sort.
            -- Never walk the zone's historical scout rows to build a card.
            if #rows==expected or not r.actionable or r.partyDeferred then break end
            if not knownNoXP(r) then
                local src=a.sources[r.id]
                local q=src and src.quest
                local point=q and q.levelingOfferPoints and q.levelingOfferPoints[a.id]
                if not (q and src.offerMap==map and src.offerPlaceID==a.id and hasOffer(q,a.id)
                    and q.journeyOffers[a.id]=="map_offer" and r.xpConfidence=="verified" and id(r.xp)
                    and not (r.fee or r.groupAdvice or r.delivery or r.crossChartWork or r.completionWindow
                        or r.reputationGoal or r.objectStarter or q.locked or q.journeyUnavailable)
                    and type(point)=="table" and point.map==map and safeTitle(r.giver)
                    and (point.stockAnonymous and id(point.catalogEntity) and point.catalogActor==r.giver
                        or r.actorEvidence=="native_actor" and AT.GetLevelingLocalComparisonContact(a,r,s))
                    and s.completed and s.completed[r.id]==false
                    and not (s.listedQuestIDs[r.id] or s.hiddenQuestIDs[r.id] or s.pendingAccepted[r.id])) then return end
                local now=read(_G.GetQuestLogRewardXP,r.id)
                if not id(now) then now=read(Q and Q.GetQuestRewardXP,r.id) end
                if now~=r.xp or read(Q and Q.IsQuestFlaggedCompleted,r.id)~=false
                    or read(Q and Q.IsOnQuest,r.id)~=false or read(Q and Q.IsQuestDisabledForSession,r.id)~=false
                    or read(Q and Q.IsQuestTrivial,r.id)~=false or read(Q and Q.IsFailed,r.id)~=false
                    or read(Q and Q.IsRepeatableQuest,r.id)~=false or read(Q and Q.IsQuestReplayable,r.id)==true then return end
                rows[#rows+1],xp=r,xp+r.xp
            end
        end
        if #rows~=expected or xp~=a.preferredVerified then return end
        local localOnly={}
        for k,v in pairs(a) do localOnly[k]=v end
        localOnly.rows,localOnly.leads=rows,0
        local p=fromOutdoor(localOnly,s,capacity,openPickupContacts(localOnly,s),origin)
        local r=p and p.token.step
        local leg=p and p.steps[1]
        local contact=r and AT.GetLevelingLocalComparisonContact(a,r,s)
        if not (p and p.disposition=="actionable" and p.evidence.available==expected and p.evidence.reportedXP==xp
            and contact and leg and leg.actionable and leg.kind=="pickup" and leg.questID==r.id
            and leg.mapID==map and leg.actor==contact.actor and leg.x==contact.x and leg.y==contact.y) then return end
        p.localComparison,p.token.area=true,a
        return p
    end
    function frame:RevalidateDungeonBoardPickup(before)
        if not (before and before.token and before.stage=="prep" and type(AT.SameLevelingActivityChoice)=="function"
            and w:RefreshJourneyEvidence()) then return end
        local fresh=self:RefreshLevelingActivity()
        for _,activity in ipairs(fresh and fresh.ranked or {}) do
            if activity.kind=="dungeon" then
                if AT.SameLevelingActivityChoice(before,activity)
                    and (not before.dungeonRewardCourse or AT.SameLevelingDungeonRewardCourse(before.dungeonRewardCourse,activity.dungeonRewardCourse)) then
                    return activity
                end
                for _,alt in ipairs(fresh.prepOptions and fresh.prepOptions[activity.id] or {}) do
                    if not before.dungeonRewardCourse and AT.SameLevelingActivityChoice(before,alt) then return alt end
                end
            end
        end
    end
    local function walkPairUnstarted(pair)
        local api=C_QuestLog
        if not api then return false end
        local function pending(plan)
            local q=plan and plan.steps and plan.steps[1] and plan.steps[1].questID
            return id(q) and read(api.IsQuestDisabledForSession,q)==false
                and read(api.IsQuestFlaggedCompleted,q)==false and read(api.IsOnQuest,q)==false
        end
        return pending(pair.reference) and pending(pair.candidate)
    end
    function frame:ReadHeldCompareWithoutXP()
        local board,cache=planBoard,self.activityCache
        local scope=self.activityContextForBoard
        local choice=w.browseQuest
        if not (board and board:IsVisible() and not board.bagOnly and self:IsShown()
            and self.areaMode=="leveling" and w.mode=="dungeons" and cache and cache.snapshot==w.result
            and scope and choice and choice.id==w.selectedQuest and choice.place==w.selection
            and choice.place==w.renderedPlaceID and not w:HasQueuedGuideCensus()) then return end
        return read(AT.GetLevelingHeldCompareWithoutXP,w.result,scope,cache.dungeon,choice,w.size,w.partyAuto==true)
    end
    function frame:RevalidateHeldDungeonBoard(before)
        if before and before.token and before.token.method=="compare_held_quest_without_reported_xp" then
            local after=self:ReadHeldCompareWithoutXP()
            if read(AT.SameLevelingHeldDungeonReview,before,after)==true then return after end
            return
        end
        if not (before and before.stage=="held_review" and read(w.RefreshJourneyEvidence,w)==true) then return end
        local fresh=self:RefreshLevelingActivity()
        if before.token and before.token.method=="above_band_held_quest_review" then
            local after=fresh and fresh.aboveBandHeldQuest
            if read(AT.SameLevelingHeldDungeonReview,before,after)==true then return after end
            return
        end
        for _,after in ipairs(fresh and fresh.heldDungeons or {}) do
            if read(AT.SameLevelingHeldDungeonReview,before,after)==true then return after end
        end
    end
    if desk and AT.CreateLevelGuidePlanBoard then
        planBoard=AT.CreateLevelGuidePlanBoard(areaPicker,theme,{
            allowed=function() return w:IsShown() and frame:IsShown() and areaPicker:IsShown() and frame.areaMode=="leveling" end,
            refresh=function() frame:Update() end,
            recordedNext=function(p)
                if planBoard and planBoard:IsShown() and planBoard.preview==p
                    and planBoard.owner==AT.char and planBoard.character==characterKey()
                    and w:IsShown() and frame:IsShown() and areaPicker:IsShown() and frame.areaMode=="leveling"
                    and w.sectionNav and w.sectionNav.current=="leveling" then
                    return read(AT.GetLevelingRecordedChapterPreview,p,w.result)
                end
            end,
            inspectBag=function(before)
                local owner,character=AT.char,characterKey()
                if not character or not refreshEvidence() or owner~=AT.char or character~=characterKey() then return end
                local decision=frame:RefreshLevelingActivity(true)
                for _,after in ipairs(decision and decision.bags or {}) do
                    if read(AT.SameLevelingActivityChoice,before,after)==true then return after end
                end
            end,
            inspectDungeon=function(before)
                if before.stage=="held_review" then return frame:RevalidateHeldDungeonBoard(before)~=nil end
                return frame:RevalidateDungeonBoardPickup(before)~=nil
            end,
            inspectPayout=function(before)
                local owner,character=AT.char,characterKey()
                if not character or not refreshEvidence() or owner~=AT.char or character~=characterKey() then return end
                local decision=frame:RefreshLevelingActivity(true)
                local ready=decision and (decision.payout or decision.readyReview)
                if ready and read(AT.SameLevelingPayout,before,ready)==true then return ready end
            end,
            refreshBag=function()
                local starts=w.result and w.result.carriedStarts
                -- A board open with no bag evidence needs no extra census.
                if type(starts)=="table" and next(starts) and refreshEvidence() then frame:RefreshLevelingActivity(true) end
            end,
            checkWalks=function()
                if frame.walkBusy or type(AT.CheckLevelingWalkApproaches)~="function" then return end
                local prior=w.result
                local decision=frame:RefreshLevelingActivity()
                local proposed=decision and (decision.comparison or decision.walkCandidate)
                local shown=frame.walkPairShown
                if shown and not (proposed and proposed==decision.walkCandidate
                    and AT.SameLevelingActivityChoice(shown.reference,proposed.reference)
                    and AT.SameLevelingActivityChoice(shown.candidate,proposed.candidate)
                    and walkPairUnstarted(proposed)) then
                    frame.walkNote="The pickups changed or cannot be verified. Review your plans."
                    frame.walkNoteSnapshot=w.result
                    frame:RefreshPlanBoard()
                    return
                end
                local request=proposed and (not decision.walkCandidate or proposed~=decision.walkCandidate or shown)
                    and read(AT.LevelingApproachRequest,frame.activityContextForBoard,proposed)
                if not request then return end
                frame.walkBusy,frame.walkNote,frame.walkNoteSnapshot=true,nil,nil
                local function visible()
                    return w.result==prior and w:IsShown() and frame:IsShown() and areaPicker:IsShown()
                        and frame.areaMode=="leveling" and planBoard:IsShown() and not planBoard.preview and not planBoard.bagOnly
                end
                local cancel=AT.CheckLevelingWalkApproaches(request,visible,function(evidence)
                    if shown and evidence and not walkPairUnstarted(proposed) then evidence=nil end
                    frame.walkBusy,frame.walkCancel,frame.walkEvidence=nil,nil,evidence
                    if visible() then
                        frame.walkNote=not evidence and "No paired walking approaches verified. Travel time remains unknown." or nil
                        frame.walkNoteSnapshot=frame.walkNote and w.result or nil
                        frame:RefreshLevelingActivity(true)
                        frame:RefreshPlanBoard()
                    end
                end)
                if frame.walkBusy then
                    if type(cancel)=="function" then frame.walkCancel=cancel else frame.walkBusy=nil end
                end
                frame:RefreshPlanBoard()
            end,
            walkPulse=function()
                if frame.walkEvidence and not read(AT.LevelingApproachesFor,frame.activityContextForBoard,frame.walkEvidence) then
                    frame.walkEvidence=nil
                    frame:RefreshLevelingActivity(true)
                    frame:RefreshPlanBoard()
                end
            end,
            close=function()
                if w.result then w.result.levelingOpenDungeonMenus=nil end
                if frame.walkCancel then frame.walkCancel() end
                frame.walkBusy,frame.walkCancel,frame.walkEvidence,frame.walkNote,frame.walkNoteSnapshot=nil,nil,nil,nil,nil
                frame.walkPairShown=nil
                if planBoard then planBoard.notice,planBoard.owner,planBoard.character=nil,nil,nil end
            end,
            dungeons=function()
                local b=w.tabs and w.tabs.dungeons
                local fn=b and b:GetScript("OnClick")
                if fn and b:IsShown() then fn(b,"LeftButton") end
            end,
            use=function(p,wantChapter)
                if p.kind=="bag" or p.kind=="payout" then return end -- informational; the player acts in-game
                local t=p.token
                if p.kind=="dungeon" then
                    if p.stage=="held_review" then
                        -- Temporary read-only Browse. The plan does not
                        -- accept or track a quest or choose a travel path.
                        local after=frame:RevalidateHeldDungeonBoard(p)
                        if after and type(w.ShowJourneyAreaInBrowser)=="function" then
                            for _,place in ipairs(w.result.places or {}) do
                                if place.kind=="dungeon" and place.id==after.token.placeID then
                                    for _,q in ipairs(place.quests or {}) do
                                        if q.id==after.token.questID and q.confirmed and q.held and q.status=="In log" then
                                            planBoard:Close()
                                            w.ShowJourneyAreaInBrowser(place,q,true)
                                            return
                                        end
                                    end
                                end
                            end
                        end
                        planBoard.notice="Dungeon quest progress changed. Review the refreshed plans."
                        frame:Update()
                        return
                    end
                    -- Use chooses the exact local preparation step, not an
                    -- instance/wing, not a route, and not a quest accept.
                    local admitted=frame:RevalidateDungeonBoardPickup(p)
                    if admitted and type(w.ShowJourneyAreaInBrowser)=="function" then
                        local target=admitted.token
                        for _,place in ipairs(w.result.places or {}) do
                            if place.kind=="dungeon" and place.id==target.placeID then
                                for _,q in ipairs(place.quests or {}) do
                                    if q.id==target.questID and q.confirmed and not q.held and q.status=="Pick up" then
                                        planBoard:Close()
                                        w.ShowJourneyAreaInBrowser(place,q)
                                        return
                                    end
                                end
                            end
                        end
                    end
                    planBoard.notice="Dungeon pickup changed. Review the refreshed plan."
                    frame:Update()
                    return
                end
                if not (t and t.owner==AT.char and t.character and t.character==characterKey()
                    and t.snapshot==w.result and t.step and t.step.actionable) then return end
                local fresh,ranked=freshRankedArea(t.area)
                local cap=questlogSlots(C_QuestLog,w.result)
                local contacts=fresh and openPickupContacts(fresh,w.result)
                local order=fresh and expedition(fresh,w.result,contacts,cap)
                local first=order and (AT.GetLevelingRankedCourseEntries(fresh,order,cap) or order.entries[1])
                local updated
                if fresh then
                    if p.localComparison then updated=frame:LocalComparisonPlan(fresh,w.result,cap)
                    else updated=fromOutdoor(fresh,w.result,cap,contacts,nil,p.horizon and p.horizon.kind=="quick_level") end
                end
                local firstLeg=updated and updated.steps[1]
                if not (fresh and first and firstLeg and updated.disposition=="actionable" and
                    firstLeg.title==p.steps[1].title and firstLeg.detail==p.steps[1].detail and
                    AT.SameLevelingRewardStop(p.stopOrder,updated.stopOrder) and
                    AT.SameLevelingFieldPair(p.fieldPair,updated.fieldPair) and
                    AT.SameLevelingHeldFieldPair(p.heldField,updated.heldField) and
                    first.item.actionable and not first.item.partyDeferred and
                    t.faction and read(UnitFactionGroup,"player")==t.faction and
                    t.owner==AT.char and t.character==characterKey() and first.item.id==t.step.id and
                    sameStart(t.area,t.step,fresh,first.item)) then
                    planBoard.notice="The next pickup changed. Review the refreshed plan."
                    frame:Update()
                    return
                end
                local scope=p.horizon and p.horizon.kind
                local pay
                local sequence=not wantChapter and p.stopOrder and p.stopOrder.oneSlot and updated.sequentialStep
                if sequence then scope="chapter" end
                if wantChapter then
                    if scope=="quick_level" or not updated.canFollow or not p.canFollow or not AT.SameLevelingChapterHorizon(p.chapter,updated.chapter) then
                        planBoard.notice="The chapter conditions changed. Review this plan again."
                        frame:Update()
                        return
                    end
                    scope="chapter"
                end
                if scope=="quick_level" and p.horizon.sameCamp then
                    local before,after=p.singleReward,updated.singleReward
                    if not AT.SameLevelingSingleReward(before,after) then
                        planBoard.notice="The one-quest reward changed. Review the options."
                        frame:Update()
                        return
                    end
                    pay=after.payout
                elseif scope=="quick_level" then
                    -- Read XP and the current comparative proof again. A
                    -- short-plan click cannot silently turn into a sustained
                    -- plan after the XP gap, actor or competing evidence moves.
                    frame.activityBoardZones,frame.activityBestArea=ranked,ranked and ranked[1]
                    local current=frame:RefreshLevelingActivity()
                    local compare=current and current.comparison
                    local best=compare and compare.candidate and compare.candidate.steps[1]
                    local prepared=compare and compare.basis=="prepared_local_level"
                    if not (compare and (compare.basis=="first_reported_payout" or compare.basis=="reported_payout_unchecked"
                        or compare.basis=="reported_payout_walk" or compare.basis=="reported_payout_time" or prepared)
                        and (p.horizon.prepared==true)==(prepared==true)
                        and (not prepared or p.horizon.payout==compare.firstPayoutXP and p.horizon.gap==compare.xpToLevel)
                        and compare.alternativeID==fresh.id and id(compare.firstPayoutXP) and best
                        and best.questID==firstLeg.questID and best.actor==firstLeg.actor and best.mapID==firstLeg.mapID
                        and best.x==firstLeg.x and best.y==firstLeg.y) then
                        planBoard.notice="The reason for the next-level plan changed. Review the options."
                        frame:Update()
                        return
                    end
                    pay=compare.firstPayoutXP
                end
                if areaPicker.expeditionFollow then areaPicker.expeditionFollow:Clear() end
                desk:Reset()
                desk.chosen={id=fresh.id,owner=AT.char,character=characterKey(),
                    scope=scope,level=w.result.level,questID=first.item.id,firstPayoutXP=pay,
                    rewardFirst=updated.rewardFirst==true}
                if scope=="chapter" then
                    desk:ArmChapter(fresh,first,sequence and {sequence} or updated.chapter,sequence and updated.stopOrder or nil)
                end
                if scope=="quick_level" and areaPicker.expeditionFollow then
                    areaPicker.expeditionFollow:ArmQuick(desk.chosen,fresh,first.item)
                end
                planBoard:Close();frame:Update()
            end,
        })
        areaPicker.planBoard=planBoard
    end
    -- A completion receipt is distinct from the forecast. Record only a
    -- visible Leveling quest that was actually held immediately before
    -- the native turn-in event; never substitute forecast or combat XP.
    function frame:FormatMainTurnIn(t)
        if not t then return end
        if t.actual==0 then return "No XP earned  /  "..t.title end
        if t.actual==nil then return "Turned in; XP not reported  /  "..t.title end
        return rewardNumber(t.actual).." XP earned  /  "..t.title
    end
    function frame:QuestTurnInContext(t,s,age)
        local stamp=s and s.levelingOfferIdentity
        local now=read(GetTime)
        local level=read(AT.GetLiveLevelGuideLevel)
        return stamp and t and stamp.owner==t.owner and t.owner==AT.char and stamp.guid==t.guid
            and t.guid==characterKey() and t.faction==stamp.faction and t.faction==read(UnitFactionGroup,"player")
            and id(level) and (level==t.level or level==t.level+1) and s.rawPlayerMap==t.map
            and stamp.rawMapID==t.map and read(C_Map and C_Map.GetBestMapForUnit,"player")==t.map
            and ordinary(now) and type(now)=="number" and now>=t.at and now-t.at<=age
    end
    function frame:NoteMainTurnIn(quest,xp)
        local s=w.result
        local stamp=s and s.levelingOfferIdentity
        local Q=C_QuestLog
        local old=self.pendingMainTurnIn
        local last=self.latestMainTurnIn
        local at=read(GetTime)
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[quest]
        local title=def and safeTitle(def[9])
        if not (self.areaMode=="leveling" and w:IsShown() and self:IsShown() and areaPicker:IsShown()
            and AT.db and AT.db.enabled and id(quest) and id(s and s.level) and stamp and stamp.level==s.level
            and id(stamp.rawMapID) and stamp.guid and title and ordinary(at) and type(at)=="number"
            and at>=0 and at<math.huge and s.listedQuestIDs and s.listedQuestIDs[quest]
            and s.completed and s.completed[quest]~=true
            and not (s.hiddenQuestIDs and s.hiddenQuestIDs[quest] or s.retiredPending and s.retiredPending[quest])
            and read(Q and Q.IsRepeatableQuest,quest)==false and read(Q and Q.IsQuestReplayable,quest)~=true
            and not (old and old.id==quest and self:QuestTurnInContext(old,s,10)
                or last and last.id==quest and self:QuestTurnInContext(last,s,120))) then return end
        local t={id=quest,title=title,owner=stamp.owner,guid=stamp.guid,faction=stamp.faction,level=s.level,
            map=stamp.rawMapID,at=at,left=3}
        if not self:QuestTurnInContext(t,s,10) then return end
        t.actual=ordinary(xp) and type(xp)=="number" and xp>=0 and xp%1==0 and xp<=2147483647 and xp or nil
        self.pendingMainTurnIn=t
    end
    function frame:MainTurnInSettled(t)
        local Q=C_QuestLog
        if not (Q and read(Q.IsQuestFlaggedCompleted,t.id)==true and read(Q.IsOnQuest,t.id)==false) then return end
        local ok,index=pcall(Q.GetLogIndexForQuestID,t.id)
        return ok and ordinary(index) and (index==nil or index==0)
    end
    function frame:ReadMainTurnIn()
        local t,s=self.pendingMainTurnIn,w.result
        if t then
            if not self:QuestTurnInContext(t,s,10) then self.pendingMainTurnIn=nil
            elseif s.completed and s.completed[t.id]==true and self:MainTurnInSettled(t) then
                self.latestMainTurnIn,self.pendingMainTurnIn=t,nil
            end
        end
        local last=self.latestMainTurnIn
        if self:QuestTurnInContext(last,s,120) then return last end
        self.latestMainTurnIn=nil
    end
    function frame:RefreshSettlingMainTurnIn()
        if not (self.areaMode=="leveling" and areaPicker:IsShown() and w:IsShown() and self:IsShown()) then return end
        local t,s=self.pendingMainTurnIn,w.result
        if self.mainTurnIn and not self:QuestTurnInContext(self.mainTurnIn,s,120) then self:Update();return true end
        if not t or t.left<=0 or w:HasQueuedGuideCensus() then return end
        if not self:QuestTurnInContext(t,s,10) then self.pendingMainTurnIn=nil;return end
        t.left=t.left-1
        local live=read(AT.GetLiveLevelGuideLevel)
        if self:MainTurnInSettled(t) and w:RefreshJourneyEvidence(live,s.levelingOfferIdentity) then
            w.OnJourneyViewChanged();return true
        end
    end
    function frame:NoteReviewedHandIn(quest,xp)
        self:NoteMainTurnIn(quest,xp)
        local review=planBoard and planBoard.payoutReview
        if not (id(quest) and review and review.members[quest] and not review.paid[quest]
            and planBoard:IsShown() and w:IsShown() and self:IsShown() and areaPicker:IsShown()
            and self.areaMode=="leveling" and AT.db and AT.db.enabled~=false) then return end
        local token=review.token
        local map=read(C_Map and C_Map.GetBestMapForUnit,"player")
        if not (token.owner==AT.char and token.guid==characterKey() and token.faction==read(UnitFactionGroup,"player")
            and token.rawMapID==map and token.mapID==map and read(IsInInstance)==false
            and read(UnitOnTaxi,"player")==false) then return end
        local level=read(UnitLevel,"player")
        if not (id(level) and (level==token.level or level==token.level+1)) then return end
        -- QUEST_TURNED_IN carries actual XP; prior advertised amounts and
        -- PLAYER_XP_UPDATE are never substituted for a missing event field.
        local actual=ordinary(xp) and type(xp)=="number" and xp>=0 and xp%1==0 and xp<=2147483647 and xp or nil
        planBoard:RecordReviewedHandIn(quest,actual)
    end
    local function dungeonBoardCard(picked,options,primary)
        local source=picked.steps[1]
        local c=frame.activityContextForBoard
        if picked.disposition=="preview" and not picked.token and c and c.aboveBandDungeonPrep==true
            and c.owner==AT.char and c.inInstance==false and c.onTaxi==false and c.raid==false
            and c.rawMapID==c.mapID and id(c.slots) and c.slots>0 and source.kind=="pickup"
            and source.mapID==c.mapID and safeTitle(source.actor) and source.x==nil and source.y==nil
            and (picked.evidence.reportedXP or 0)==0 and (picked.evidence.reportedZeroRewards or 0)==0 then
            local title,visit=read(AT.GetLevelGuideOpenDungeonMenuReview,w.result,picked.id,source.questID,source.actor,source.mapID)
            if safeTitle(title) and visit then
                -- The ordinary plan is unchanged. Add only a fresh review of
                -- the open stock list, never turn the unknown reward into a choice.
                return {kind=picked.kind,stage=picked.stage,id=picked.id,title=picked.title,
                    mapID=picked.mapID,disposition="preview",openMenuReview=visit,
                    evidence={available=0,reportedXP=0,estimatedXP=0,unknownRewards=1},
                    readiness=picked.readiness,provenance=picked.provenance,
                    steps={{kind="pickup",title=title,actor=source.actor,questID=source.questID,
                        mapID=source.mapID,routeEvidence="none",actionable=false}}}
            end
        end
        local first={}
        for k,v in pairs(source) do first[k]=v end
        if safeTitle(first.actor) then
            local suffix=" from "..first.actor
            local at=first.title:find(suffix,1,true)
            if at and (first.title:sub(at+#suffix)=="" or first.title:sub(at+#suffix)==".") then
                first.title=first.title:sub(1,at-1)
            end
            if picked.token and picked.token.inPerson then
                first.detail="Offer open with "..first.actor..". Accept in the game's quest window."
            elseif type(first.x)=="number" and type(first.y)=="number" then
                first.detail=("%s / %.1f, %.1f"):format(first.actor,first.x*100,first.y*100)
            end
        end
        -- The provider attests only an outdoor dungeon-quest pickup.
        -- The next steps are expressly conditional, not a verified path.
        local goal=first.questID and safeTitle(read(AT.GetLevelingFieldGoal,first.questID))
        local actor,place=read(AT.GetLevelingFieldFinish,first.questID)
        actor,place=safeTitle(actor),safeTitle(place)
        local upper=picked.readiness and picked.readiness.upperAccessCheck
        local steps={first}
        local course=picked.dungeonRewardCourse
        local remaining=not course and picked.dungeonRemaining or nil
        local group=course or remaining
        if group then
            for _,q in ipairs(group.own.members) do
                if not q.held and q.questID~=first.questID then
                    steps[#steps+1]={kind="pickup",title=q.name,questID=q.questID,
                        detail="Also pick up from "..q.actor..". No checked route.",routeEvidence="unknown"}
                end
            end
        end
        -- The count at a proved stock contact can include a second offer
        -- even when no combined reward course was proved. Show what to
        -- check before leaving, without combining future payouts.
        local stop={}
        local t,c,s=picked.token,frame.activityContextForBoard,w.result
        if not group and not upper and options and t and c and s
            and picked.disposition=="actionable" and id(t.entity) and t.method=="map_offer"
            and not (t.inPerson or t.earlyMenu or t.prepAboveBand or t.prepBelowBand)
            and c.owner==t.owner and c.guid==t.guid and c.faction==t.faction and c.level==t.level
            and c.rawMapID==t.mapID and c.mapID==t.mapID and c.onTaxi==false and c.inInstance==false
            and c.raid==false and id(c.slots) and c.slots>=2 and (picked.evidence.available or 0)>=2 then
            local limit=math.min(3,c.slots-1,picked.evidence.available-1)
            local seen={[t.questID]=true}
            local function add(other)
                local u,leg=other.token,other.steps and other.steps[1]
                if #stop<limit and other.disposition=="actionable" and u and leg and id(u.questID)
                    and not seen[u.questID] and u.owner==t.owner and u.guid==t.guid
                    and u.level==t.level and u.faction==t.faction and u.placeID==t.placeID
                    and u.mapID==t.mapID and u.actor==t.actor and u.entity==t.entity and u.x==t.x and u.y==t.y
                    and u.method=="map_offer" and not (u.inPerson or u.earlyMenu or u.prepAboveBand or u.prepBelowBand)
                    and leg.kind=="pickup" and leg.questID==u.questID and leg.routeEvidence=="scene"
                    and s.completed and s.completed[u.questID]==false
                    and not (s.listedQuestIDs and s.listedQuestIDs[u.questID]) then
                    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[u.questID]
                    local label=def and safeTitle(def[9])
                    if label then
                        seen[u.questID]=true
                        stop[#stop+1]=u.questID
                        steps[#steps+1]={kind="pickup",title=label,questID=u.questID,
                            detail="While at "..t.actor..", pick up only if still offered.",
                            routeEvidence="none"}
                    end
                end
            end
            if primary then add(primary) end
            for _,other in ipairs(options) do add(other) end
        end
        steps[#steps+1]={kind="enter",title=upper and "Verify Upper-wing group access" or "Verify entry with your party",
            detail=upper and "Confirm quest credit with the group before entering." or "Entrance and travel path not verified.",
            routeEvidence="unknown"}
        if remaining then
            for _,q in ipairs(remaining.own.members) do
                if q.held then
                    steps[#steps+1]={kind="objectives",title=q.name,questID=q.questID,
                        detail=read(AT.GetLevelingHeldDungeonObjectiveText,q.progress)
                            or "Already in your quest log. Continue its unfinished objectives.",
                        liveDungeonProgress=true,routeEvidence="unknown"}
                end
            end
        end
        steps[#steps+1]={kind="objectives",title="Review objectives",detail=group and "Complete the listed dungeon quests. One run is not verified."
            or goal or "Check the quest log after accepting.",routeEvidence="unknown"}
        steps[#steps+1]={kind="turnin",title=group and "Hand in the listed quests" or actor and place and (actor.." in "..place) or "Check the quest log",
            detail=group and "XP is paid separately when each quest is handed in." or actor and place and "Recorded recipient only."
                or "Verify the recipient after objectives.",routeEvidence="unknown"}
        return {kind=picked.kind,stage=picked.stage,id=picked.id,title=picked.title,
            mapID=picked.mapID,disposition=picked.disposition,evidence=picked.evidence,
            readiness=picked.readiness,provenance=picked.provenance,steps=steps,
            dungeonRewardCourse=picked.dungeonRewardCourse,dungeonRemaining=picked.dungeonRemaining,
            sameStopCheck=#stop>0 and stop or nil,
            blockers=picked.blockers,token=picked.token}
    end
    local function nextDungeonAlternatives(activity,showStop)
        for _,p in ipairs(activity and activity.ranked or {}) do
            if p.kind=="dungeon" and p.stage=="prep" and p.steps and p.steps[1]
                and p.steps[1].kind=="pickup" then
                local raw=activity.prepOptions and activity.prepOptions[p.id]
                local primary=dungeonBoardCard(p,showStop and raw)
                if raw then
                    local options={primary}
                    for _,alt in ipairs(raw) do
                        options[#options+1]=dungeonBoardCard(alt,showStop and raw,p)
                    end
                    return primary,options,activity.prepDifferentContacts and activity.prepDifferentContacts[p.id]
                end
                return primary
            end
        end
    end
    local function otherDungeonPlans(activity,primary)
        if not primary then return end
        local choices,seen={},{}
        if primary.disposition=="actionable" then
            -- Keep accepted work inspectable beside the new pickup, even
            -- in the same dungeon. Do not add either card's XP to the other.
            for _,p in ipairs(activity.heldDungeons or {}) do
                choices[#choices+1]={plan=p,pickups={}}
            end
        end
        local key=primary.token and primary.token.placeID
        if key then seen[key]=true end
        for _,p in ipairs(activity.ranked or {}) do
            local t,step=p.token,p.steps and p.steps[1]
            if p.id~=primary.id and p.kind=="dungeon" and p.stage=="prep" and p.disposition=="actionable"
                and t and type(t.placeID)=="string" and not seen[t.placeID] and step and step.kind=="pickup" then
                seen[t.placeID]=true
                local options={}
                local raw=activity.prepOptions and activity.prepOptions[p.id]
                for _,alt in ipairs(raw or {}) do
                    options[#options+1]=dungeonBoardCard(alt,raw,p)
                end
                choices[#choices+1]={plan=dungeonBoardCard(p,raw),pickups=options,
                    different=activity.prepDifferentContacts and activity.prepDifferentContacts[p.id]}
            end
        end
        if #choices>0 then return choices end
    end
    function frame:RefreshPlanBoard()
        if not (planBoard and planBoard:IsShown()) then return end
        local zones=self.activityBoardZones
        local who=characterKey()
        if planBoard.owner and (planBoard.owner~=AT.char or planBoard.character~=who) then planBoard:Close();return end
        planBoard.owner,planBoard.character=AT.char,who
        local snapshot=w.result or {}
        local known=id(snapshot.currentMap)
        local activity=self.activityDecision
        local dungeonPlan,dungeonOptions,differentContacts=nextDungeonAlternatives(activity,true)
        -- A local dungeon pickup is a distinct alternative, not a reason
        -- to erase the answer to the next-level vs longer-zone question.
        local comparison=activity and activity.comparison
        local picks=zones
        if comparison then
            local ordering={}
            for i=1,math.min(4,#(zones or {})) do
                local area=zones[i]
                local other=comparison.recommendedID==comparison.referenceID and comparison.alternativeID or comparison.referenceID
                if area.id==comparison.recommendedID then ordering[1]=area
                elseif area.id==other then ordering[2]=area end
            end
            if ordering[1] and ordering[2] then picks=ordering else comparison=nil end
        end
        local capacity=id(snapshot.level) and questlogSlots(C_QuestLog,snapshot)
        local origin=AT.LevelingCompareOpenOrigin(self,snapshot)
        local function displayOutdoor(options)
            local d={alternatives={}}
            if id(snapshot.level) then
                for i,a in ipairs(options or {}) do
                    if i>2 then break end
                    local quick=comparison and comparison.alternativeID==a.id and id(comparison.firstPayoutXP)
                    local p=fromOutdoor(a,snapshot,capacity,openPickupContacts(a,snapshot),origin,quick)
                    if p then
                        if i==1 and p.disposition=="actionable" then d.winner=p
                        else d.alternatives[#d.alternatives+1]=p end
                    end
                end
            end
            return d
        end
        local d=displayOutdoor(picks)
        -- An exact current stop that could finish this level is worth
        -- seeing even if it ranked below the zone comparison cutoff.
        -- Keep the sustained winner and admit no claim of speed.
        if not comparison and d.winner and (not d.winner.stopYield or not d.winner.stopYield.covers)
            and not (d.alternatives[1] and d.alternatives[1].stopYield and d.alternatives[1].stopYield.covers) then
            for i=3,#(zones or {}) do
                local a=zones[i]
                if a.here and a.map==snapshot.currentMap then
                    local localPlan=fromOutdoor(a,snapshot,capacity,openPickupContacts(a,snapshot),origin)
                    if localPlan and localPlan.stopYield and localPlan.stopYield.covers then
                        d.alternatives[1]=localPlan
                    end
                    break
                end
            end
        end
        local walkCandidate=not comparison and not dungeonPlan and not planBoard.preview and not planBoard.bagOnly
            and activity and activity.walkCandidate
        local walkRequest
        self.walkPairShown=nil
        if walkCandidate and d.winner and d.winner.id==walkCandidate.referenceID
            and d.alternatives[1] and d.alternatives[1].id==walkCandidate.alternativeID then
            if not self.walkEvidence then
                walkRequest=read(AT.LevelingApproachRequest,self.activityContextForBoard,walkCandidate)
            end
            if walkRequest or walkCandidate.basis=="checked_first_pickup_walks" then comparison=walkCandidate end
        end
        if comparison then
            local first,second=d.winner,d.alternatives[1]
            local reference=first and first.id==comparison.referenceID and first or second
            local alternate=first and first.id==comparison.alternativeID and first or second
            local function agrees(display,policy)
                if not display or not policy or display.id~=policy.id or display.disposition~="actionable" then return end
                local a,b=display.steps[1],policy.steps[1]
                return a and b and a.questID==b.questID and a.actor==b.actor and a.mapID==b.mapID
                    and a.x==b.x and a.y==b.y
            end
            -- A fresh display may differ from the comparison snapshot.
            -- Both named contacts must still match before showing the reason.
            if agrees(reference,comparison.reference) and agrees(alternate,comparison.candidate) then
                local kind=comparison.basis
                if comparison==walkCandidate then
                    self.walkPairShown=walkRequest and walkCandidate or nil
                    d.reason=kind=="checked_first_pickup_walks"
                        and "Checked both pickup walks. First plan stays recommended. No trip ETA."
                        or "Compare the walks to the first pickups only."
                    if comparison.firstPickupYards then
                        alternate.horizon={kind="steady",yards=comparison.firstPickupYards}
                    end
                else d.reason=safeTitle(activity.reason) end
                if kind=="first_pickup_travel" or kind=="first_pickup_approach" then
                    alternate.horizon={kind="early_pickup",seconds=comparison.firstPickupSeconds,
                        yards=comparison.firstPickupYards}
                elseif id(comparison.firstPayoutXP) and id(comparison.xpToLevel) then
                    alternate.horizon={kind="quick_level",payout=comparison.firstPayoutXP,gap=comparison.xpToLevel,
                        prepared=kind=="prepared_local_level" or nil,
                        unchecked=kind=="reported_payout_unchecked",yards=comparison.firstPickupYards}
                end
                reference.horizon={kind="sustained",yards=comparison.referenceFirstPickupYards}
                local working=self.walkBusy==true
                d.walkCheck=not self.walkEvidence and (working or walkRequest~=nil
                    or comparison~=walkCandidate and read(AT.LevelingApproachRequest,self.activityContextForBoard,comparison)~=nil)
                d.walkBusy,d.walkMonitor=working,self.walkEvidence~=nil
            else d,comparison=displayOutdoor(zones),nil end
        end
        if not dungeonPlan or dungeonPlan.disposition~="actionable" then
            local held=activity and activity.heldDungeons
            if (not held or not held[1]) and activity and activity.aboveBandHeldQuest then
                held={activity.aboveBandHeldQuest}
            end
            if held and held[1] then
                -- Held work is a distinct secondary card, never a new
                -- available quest, ranking input, or a recommended run.
                dungeonPlan,dungeonOptions,differentContacts=nil,nil,nil
                if comparison then d.alternatives[#d.alternatives+1]=held[1]
                else table.insert(d.alternatives,1,held[1]) end
                if not d.winner and held[2] then table.insert(d.alternatives,2,held[2]) end
                if d.winner and d.winner.kind=="outdoor" then
                    for _,option in ipairs(d.alternatives) do
                        if option.kind=="outdoor" and option.disposition=="actionable" and option.id~=d.winner.id then
                            d.compareAlternatives=true;break
                        end
                    end
                end
            end
        end
        if dungeonPlan then
            if activity.winner and activity.winner.kind=="dungeon" and activity.winner.id==dungeonPlan.id then
                if d.winner then table.insert(d.alternatives,1,d.winner) end
                d.winner=dungeonPlan
            elseif comparison then d.alternatives[#d.alternatives+1]=dungeonPlan
            else table.insert(d.alternatives,1,dungeonPlan) end
            if not comparison and not activity.comparison then d.reason=safeTitle(activity.reason) end
        end
        if d.winner and d.winner.kind=="outdoor" and dungeonPlan and dungeonPlan.disposition=="actionable" then
            for _,option in ipairs(d.alternatives) do
                if option.kind=="outdoor" and option.disposition=="actionable" and option.id~=d.winner.id then
                    d.compareAlternatives=true
                    break
                end
            end
        end
        local r=zones and zones[1] and zones[1].offerComparison
        if not d.reason and not dungeonPlan and r and d.winner and id(r.confirmed)
            and type(r.comparedConfirmed)=="number" and safeTitle(r.otherName) then
            d.reason=(r.excludesZero and "%d XP prospects vs %d in %s. Known zero XP excluded."
                or "%d confirmed offers vs %d in %s. Unknown XP stays separate.")
                :format(r.confirmed,r.comparedConfirmed,r.otherName)
        end
        if d.winner and d.winner.kind=="outdoor" and zones and zones[1] and d.winner.id==zones[1].id
            and not comparison then
            local r=AT.GetLevelingDecisionReceipt(zones[1],zones,self.levelingProspectAreas,snapshot)
            local reason
            if not (planBoard.preview or planBoard.bagOnly or planBoard.dungeonChoice or planBoard.compareLocal
                or planBoard.compareOutdoor or dungeonPlan or self.directRankLead or w:HasQueuedGuideCensus())
                and zones[2] and d.alternatives[1] and d.alternatives[1].id==zones[2].id then
                reason=AT.GetLevelingSameChartCompareReason(snapshot,r,d.winner,d.alternatives[1])
            end
            d.reason=reason or AT.FormatLevelingDecisionLine(r) or d.reason
        end
        d.prepOptions,d.prepDifferentContacts=dungeonOptions,differentContacts
        -- Expose independently actionable dungeon pickups, not estimated
        -- routes/entry or extra XP. The recommended card does not move.
        d.otherDungeonPlans=otherDungeonPlans(activity,dungeonPlan)
        if dungeonPlan and dungeonPlan.disposition=="actionable" and activity and activity.aboveBandHeldQuest then
            -- Optional, after the existing confirmed preparation choices.
            local extra=d.otherDungeonPlans or {}
            extra[#extra+1]={plan=activity.aboveBandHeldQuest,pickups={}}
            d.otherDungeonPlans=extra
        end
        if activity and activity.heldCompareWithoutXP and not (d.walkCheck or d.walkBusy) then
            -- Optional overflow only, never a ranked/recommended plan or
            -- a replacement for any initially displayed alternative.
            local extra=d.otherDungeonPlans or {}
            extra[#extra+1]={plan=activity.heldCompareWithoutXP,pickups={}}
            d.otherDungeonPlans=extra
        end
        d.payout=activity and activity.payout
        d.readyReview=activity and activity.readyReview
        if d.payout and not d.winner then table.insert(d.alternatives,1,d.payout) end
        d.bagPlans=activity and activity.bags
        local bag=d.bagPlans and d.bagPlans[1]
        if bag and not d.winner then
            if bag.disposition=="actionable" then
                d.winner=bag
                d.reason="This quest starts from an item in your bags. No travel is needed to start."
            elseif not dungeonPlan then
                table.insert(d.alternatives,1,bag)
            end
        end
        local a=desk and desk.localArea
        if a and self.activityCache and self.activityCache.snapshot==snapshot and d.winner and d.winner.kind=="outdoor" and d.winner.mapID~=a.map
            and not planBoard.bagOnly and not (planBoard.preview and not planBoard.preview.localComparison) then
            local duplicate
            for _,p in ipairs(d.alternatives) do
                if p.kind=="outdoor" and p.id==a.id and p.disposition=="actionable" then duplicate=true;break end
            end
            if not duplicate then d.localComparison=self:LocalComparisonPlan(a,snapshot,capacity,origin) end
        end
        planBoard:Paint(d,{width=math.floor(canvas:GetWidth()-OUTER_LEFT-OUTER_RIGHT),
            height=math.floor(canvas:GetHeight()-JOURNEY_TOP-JOURNEY_BOTTOM),
            notice=planBoard.notice or self.walkNoteSnapshot==w.result and self.walkNote,
            activity=self.activityContextForBoard,mode=known and "normal" or "unknownLocation"})
    end
    local emptyPane=dynamic and newPlannerEmptyPane(areaPicker,w,frame,canvas,theme)
    areaPicker.recovery=emptyPane
    local function sameExteriorPrep(a,b)
        return a and b and a.questID==b.questID and a.place.id==b.place.id and a.quest.name==b.quest.name
            and a.owner==b.owner and a.guid==b.guid and a.faction==b.faction and a.level==b.level
            and a.mapID==b.mapID and a.area==b.area and a.x==b.x and a.y==b.y and a.objective==b.objective
    end
    local function currentExteriorPrepScope(s)
        if frame.areaMode~="leveling" or not frame:GetLevelingColdScope() or not s
            or frame.dungeonManualOwner or desk and (desk.autoOpenPickup or desk.legChoice)
            or not id(s.currentMap) or s.rawPlayerMap~=s.currentMap then return end
        local map=s.currentMap
        local stamp=s.levelingOfferIdentity
        if not (stamp and stamp.owner==AT.char and stamp.guid==characterKey()
            and stamp.faction==read(UnitFactionGroup,"player") and stamp.level==read(AT.GetLiveLevelGuideLevel)
            and stamp.rawMapID==map and map==read(C_Map and C_Map.GetBestMapForUnit,"player")
            and read(IsInInstance)==false and read(IsIndoors)==false and read(UnitOnTaxi,"player")==false
            and read(IsInRaid)==false and read(UnitIsDeadOrGhost,"player")==false) then return end
        for _,native in ipairs({_G.QuestFrame or false,_G.GossipFrame or false}) do
            if native and (read(native.IsVisible,native)==true or not native.IsVisible and read(native.IsShown,native)==true) then
                return
            end
        end
        return map
    end
    function frame:NearestExteriorPrep(points,map)
        local from=points and map and currentRankingPosition(map)
        if not from then return end
        local nearest,best
        for _,p in ipairs(points) do
            local d=((p.x-from.x)*from.w)^2+((p.y-from.y)*from.h)^2
            if d<=75^2 and (not best or d<best or d==best and p.questID<nearest.questID) then
                best,nearest=d,p
            end
        end
        return nearest
    end
    function frame:RefreshExteriorPrepApproach()
        local points=self.exteriorPrepPoints
        if not points or self.exteriorPrepCensus~=w.result then return end
        -- Share the existing movement cadence, without querying any
        -- quest, map markers, objective counts, rewards, or routes.
        local fresh=self:NearestExteriorPrep(points,currentExteriorPrepScope(w.result))
        local old=self.nearbyExteriorPrep
        if (old or fresh) and not sameExteriorPrep(old,fresh) then self:Update();return true end
    end
    function frame:OpenNearbyExteriorPrep(btn,source)
        local before,pressed=btn.proof,btn.pressed
        btn.pressed=nil
        if not (before and (pressed==nil or sameExteriorPrep(before,pressed))
            and btn:IsVisible() and source:IsVisible() and self.exteriorPrepCensus==w.result
            and currentExteriorPrepScope(w.result)
            and read(w.RefreshJourneyEvidence,w)==true) then return end
        self:Update()
        local current=btn.proof
        if btn:IsVisible() and source:IsVisible() and sameExteriorPrep(before,current) then
            read(w.ShowCurrentDungeonWork,current)
        end
    end
    if emptyPane then
        local prep=theme.button(emptyPane,"Review objective",145,28,0,0,function(btn)
            frame:OpenNearbyExteriorPrep(btn,emptyPane)
        end)
        prep:SetScript("OnMouseDown",function(btn,mouse)
            if mouse=="LeftButton" then btn.pressed=btn.proof or false end
        end)
        prep:HookScript("OnHide",function(btn)
            if btn.pressed then btn.pressed=false end
        end)
        prep:Hide()
        emptyPane.exteriorPrep=prep
    end
    function frame:IsWatchingCurrentDungeon()
        local area=w.result and w.result.currentPlaceID
        return self:IsShown() and self.areaMode=="leveling" and areaPicker:IsShown()
            and not self.dungeonManualOwner and emptyPane and emptyPane:IsShown()
            and type(area)=="string" and area:match("^dungeon:")
    end
    function frame:RefreshDungeonHandinAffordability()
        if not (self:IsWatchingCurrentDungeon() and emptyPane.dungeonFees and emptyPane.census==w.result
            and w:IsShown() and emptyPane.owner==AT.char and emptyPane.character==characterKey()) then return end
        local money=read(GetMoney)
        local known=ordinary(money) and type(money)=="number" and money>=0
            and money<=9007199254740991 and money%1==0
        for cost,affordable in pairs(emptyPane.dungeonFees) do
            if (known and money>=cost or false)~=affordable then
                self:Update()
                return true
            end
        end
    end
    if emptyPane and planBoard then
        emptyPane.compare=theme.button(emptyPane,"Inspect plans",128,28,0,0,function(b)
            if not (b:IsShown() and emptyPane:IsShown() and frame.areaMode=="leveling" and w:IsShown()
                and frame:IsShown() and areaPicker:IsShown()) then return end
            local afterRun=emptyPane.shownAfterRun
            if afterRun then
                if read(w.RefreshJourneyEvidence,w)~=true then return end
                frame:Update()
                if not (emptyPane:IsShown() and b:IsShown()
                    and read(AT.SameLevelingPayout,afterRun,emptyPane.shownAfterRun)==true) then return end
                planBoard:Open()
                local button=planBoard.handIn
                if planBoard:IsShown() and button and button:IsShown()
                    and read(AT.SameLevelingPayout,afterRun,planBoard.payout)==true then
                    read(button:GetScript("OnClick"),button,"LeftButton")
                end
                return
            end
            local beforePayout=emptyPane.shownPayout
            local shown=emptyPane.autoPrep or emptyPane.autoBag
            if beforePayout then
                if read(w.RefreshJourneyEvidence,w)~=true then return end
                frame:Update()
                if not (emptyPane:IsShown() and b:IsShown()
                    and read(AT.SameLevelingPayout,beforePayout,emptyPane.shownPayout)==true) then return end
            elseif shown then
                if read(w.RefreshJourneyEvidence,w)~=true then return end
                frame:Update()
                local current=emptyPane.autoPrep or emptyPane.autoBag
                if not (current and emptyPane:IsShown() and b:IsShown()
                    and shown.evidence.reportedXP==current.evidence.reportedXP
                    and shown.evidence.unknownRewards==current.evidence.unknownRewards
                    and read(AT.SameLevelingActivityChoice,shown,current)==true) then return end
            end
            planBoard:Open()
        end)
        emptyPane.compare:ClearAllPoints();emptyPane.compare:SetPoint("TOPLEFT",emptyPane,"TOPLEFT",15,-154)
        emptyPane.compare:Hide()
    end
    -- The outdoor rank remains meaningful, but a verified immediate
    -- level-up is a better first action in Auto than starting a new trip.
    -- Use the same native reward/recipient proof as Compare; never prefer
    -- an estimated, distant, unaffordable or unready hand-in. An exact
    -- native Accept window already opened by the player is an in-progress
    -- choice, not a request to replace it with a different ready quest.
    function frame:AutomaticLevelingPayout()
        local payout=self.activityDecision and self.activityDecision.payout
        if not (payout and payout.disposition=="actionable" and payout.evidence.coversNextLevel
            and self.areaMode=="leveling" and emptyPane and emptyPane.compare and desk
            and not (areaChoice or nextAreaPreviewRecord or planBoard and planBoard:IsShown()
                or desk.autoOpenPickup or desk.focusStamp or desk.reading or desk.chosen or desk.chapterRun or desk.preview
                or desk.roadbook or desk.followHere)) then return end
        local follow=areaPicker.expeditionFollow
        if not (follow and follow:HasAcceptedIntent()) then return payout end
    end
    -- Fast XP-only events already refresh exact ready rewards. Make the
    -- visible Auto fallback consume that result too, just like the Board.
    -- Reuse the existing census: only a changed action needs an ordinary
    -- frame repaint; an XP tick with the same action only updates its gap.
    function frame:ReconcileRecoveryPayout()
        if not (emptyPane and emptyPane.compare and emptyPane:IsShown() and not emptyPane.chapter
            and emptyPane.mode=="leveling" and self.areaMode=="leveling"
            and self:IsShown() and areaPicker:IsShown() and w:IsShown()
            and emptyPane.census==w.result and emptyPane.owner==AT.char and emptyPane.character==characterKey()) then return end
        local before,now=emptyPane.shownPayout,self.activityDecision and self.activityDecision.payout
        if not (before or now) then return end
        if before and now and read(AT.SameLevelingPayout,before,now,true)==true then
            if before.evidence.xpToLevel~=now.evidence.xpToLevel then emptyPane:UpdatePayoutGap(now) end
            return
        end
        if before and read(UnitLevel,"player")~=w.result.level then
            -- The level edge can arrive before the queued quest snapshot.
            -- Remove the stale claim now; the ordinary refresh will restore
            -- any independently feasible action at the new level.
            emptyPane:Paint(false,true,false,false)
            emptyPane.title:SetText("Updating for your level")
            emptyPane.summary:SetText("Checking ready hand-ins for your current level.")
            emptyPane.compare:Hide()
            return
        end
        self:Update()
    end
    -- A signed outdoor NPC offer already open in WoW is a current
    -- action, not a recommendation to run that dungeon. Keep other
    -- zone rankings and choices; only interrupt a new off-chart trip.
    function frame:ReadForegroundDungeonAccept(area)
        if not self:CanPauseOffChartLevelingPlan(area) then return end
        local live,s,Q=self.activityDecision,w.result,C_QuestLog
        local panel,accept,info=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton,_G.QuestInfoFrame
        local reward=type(info)=="table" and ordinary(info) and info.rewardsFrame
        local xpFrame=ordinary(reward) and reward and reward.XPFrame
        local enabled=read(accept and accept.IsEnabled,accept)
        local root=_G.QuestFrame
        if not (live and Q and panel and accept and root and read(root.IsVisible,root)==true and type(info)=="table" and ordinary(info)
            and ordinary(info.acceptButton) and info.acceptButton==accept and ordinary(info.questLog) and info.questLog~=true
            and ordinary(info.mapView) and info.mapView~=true and ordinary(reward) and reward and reward==_G.QuestInfoRewardsFrame
            and read(panel.IsVisible,panel)==true and read(accept.IsVisible,accept)==true
            and (enabled==true or enabled==1) and read(reward.IsVisible,reward)==true
            and ordinary(xpFrame) and xpFrame and read(xpFrame.IsShown,xpFrame)==true
            and read(UnitExists,"questnpc")==true and read(UnitIsPlayer,"questnpc")==false
            and id(questlogSlots(Q,s))) then return end
        local q,who,xp=read(GetQuestID),read(UnitGUID,"questnpc"),read(GetRewardXP)
        local actor=read(UnitName,"questnpc")
        local def=id(q) and AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
        local name=def and safeTitle(def[9])
        if not (name and read(GetTitleText)==name and safeTitle(actor) and safeTitle(who) and id(xp)
            and s.completed and s.completed[q]==false and not (s.listedQuestIDs and s.listedQuestIDs[q]
                or s.hiddenQuestIDs and s.hiddenQuestIDs[q] or s.pendingAccepted and s.pendingAccepted[q]
                or s.retiredPending and s.retiredPending[q]
                or AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[q])
            and read(Q.IsOnQuest,q)==false and read(Q.IsQuestFlaggedCompleted,q)==false
            and read(Q.IsQuestDisabledForSession,q)==false and read(Q.IsQuestTrivial,q)==false
            and read(Q.IsRepeatableQuest,q)==false and read(Q.IsQuestReplayable,q)~=true
            and read(Q.ShouldShowQuestRewards,q)==true and type(Q.GetLogIndexForQuestID)=="function") then return end
        local ok,index=pcall(Q.GetLogIndexForQuestID,q)
        if not (ok and ordinary(index) and (index==nil or index==0)) then return end
        local stamp=s.levelingOfferIdentity
        local entity=tonumber(who:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))
        local function exact(p)
            local t,e,step=p.token,p.evidence,p.steps and p.steps[1]
            if p.kind=="dungeon" and p.stage=="prep" and p.disposition=="actionable" and t and e and step
                and not (t.prepAboveBand or t.prepBelowBand or t.earlyMenu)
                and t.inPerson==true and t.method=="detail" and t.actorGUID==who and id(entity) and t.entity==entity
                and t.owner==stamp.owner and t.guid==stamp.guid and t.level==stamp.level and t.faction==stamp.faction
                and t.rawMapID==s.currentMap and t.mapID==s.currentMap and t.questID==q and t.actor==actor
                and t.exactPickupXP==xp and e.available==1 and e.reportedXP==xp and e.estimatedXP==0 and e.unknownRewards==0
                and e.rewardScope=="after_dungeon_quest" and step.kind=="pickup" and step.routeEvidence=="none"
                and step.actionable and step.questID==q and step.mapID==t.mapID and step.actor==actor
                and step.x==nil and step.y==nil and t.x==nil and t.y==nil then return p end
        end
        -- This is the same signed contact Compare already admits,
        -- including the open alternate of a mapped same-dungeon pickup.
        for _,p in ipairs(live.ranked or {}) do
            local checked=exact(p)
            if checked then return checked end
            for _,a in ipairs(live.prepOptions and live.prepOptions[p.id] or {}) do
                checked=exact(a)
                if checked then return checked end
            end
        end
    end
    -- Auto should not send a player scouting or show a vague fallback
    -- when the same census already has a concrete next pickup. This
    -- changes neither the outdoor ranking nor an explicit player choice.
    function frame:PrimaryRecoveryAction(areas,chapterReview)
        local live=self.activityDecision
        local chosen=desk and (desk.preview or desk.followHere or desk.chosen or desk.chapterRun or desk.roadbook
            or desk.focusStamp)
        local p=live and live.winner
        local step=p and p.steps[1]
        local t=p and p.token
        if not (desk and not chosen and not chapterReview and not (live and live.payout)
            and p and p.disposition=="actionable"
            and t and t.owner==AT.char and t.guid==characterKey()
            and t.faction==read(UnitFactionGroup,"player") and t.level==w.result.level
            and t.mapID==w.result.currentMap and read(C_Map and C_Map.GetBestMapForUnit,"player")==t.mapID
            and step and step.actionable and id(step.questID) and step.questID==t.questID and safeTitle(step.title)
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false) then return end
        -- A compatible, real outdoor offer with unknown XP remains a
        -- leveling choice. Only scouting, deferred groups or known zero
        -- reward don't count as a positive outdoor alternative here.
        for _,a in ipairs(areas) do
            if a.preferredCount>(a.preferredZero or 0) then return end
        end
        if p.kind=="dungeon" and p.stage=="prep"
            and step.kind=="pickup" and step.mapID==t.mapID and safeTitle(step.actor)
            and read(IsInRaid)==false and dungeonPreference(t.guid)~=false then
            if id(t.entity) then return p end
            -- Some stock offers have a verified chart contact, but their
            -- Compare token does not carry the numeric NPC ID. Match the
            -- exact same signed contact afresh for a read-only next step.
            -- Do not attach an NPC ID, route, or advance an owned plan.
            local s=w.result
            if t.entity==nil and t.method=="map_offer" and not (self.dungeonManualOwner
                or t.inPerson or t.earlyMenu or t.prepAboveBand or t.prepBelowBand)
                and s.rawPlayerMap==t.mapID and s.currentPlaceID=="zone:"..t.mapID
                and s.completed and s.completed[t.questID]==false
                and not (s.listedQuestIDs and s.listedQuestIDs[t.questID])
                and step.routeEvidence=="scene" and step.actor==t.actor
                and type(t.x)=="number" and t.x>0 and t.x<1
                and type(t.y)=="number" and t.y>0 and t.y<1
                and step.x==t.x and step.y==t.y and id(questlogSlots(C_QuestLog,s))
                and (t.faction=="Alliance" or t.faction=="Horde") then
                local actor,entity=read(AT.MatchLevelGuideMapOfferContact,t.questID,t.mapID,t.x,t.y,
                    t.faction=="Alliance" and 1 or 2)
                if actor==t.actor and id(entity) then return p end
            end
        end
        if p.kind=="bag" and p.stage=="bag_start" and t.method=="native_bag_item"
            and step.kind=="open_item" and id(step.itemID) and t.itemID==step.itemID
            and not step.mapID and step.routeEvidence=="none" then return p end
    end
    local prospectCensus,prospectAreas,prospectRank
    -- A failed reward read is not a changed reward. Keep one short
    -- already-visible ordering, never the old XP values or offer rows.
    local function rankOrderScope(s)
        local t=s and s.levelingOfferIdentity
        local Q=C_QuestLog
        if not (t and Q and AT.db and AT.db.enabled and frame:GetLevelingColdScope()
            and type(t.owner)=="table" and t.owner==AT.char and t.guid==characterKey()
            and t.faction==read(UnitFactionGroup,"player") and id(s.level) and s.level<60
            and t.level==s.level and t.level==read(AT.GetLiveLevelGuideLevel)
            and id(s.currentMap) and s.currentPlaceID=="zone:"..s.currentMap
            and t.rawMapID==s.rawPlayerMap and s.rawPlayerMap==s.currentMap
            and t.rawMapID==read(C_Map and C_Map.GetBestMapForUnit,"player")
            and s.listedQuestCount==0 and select(2,read(Q.GetNumQuestLogEntries))==0
            and s.size==(w.size or 1) and not s.levelingNearbyParty
            and read(IsInGroup)==false and read(IsInRaid)==false and read(IsInInstance)==false
            and read(UnitOnTaxi,"player")==false and read(UnitIsDeadOrGhost,"player")==false
            and not (read(_G.QuestFrame and _G.QuestFrame.IsVisible,_G.QuestFrame)==true
                or read(_G.GossipFrame and _G.GossipFrame.IsVisible,_G.GossipFrame)==true)) then return end
        local slots,race,class=questlogSlots(Q,s),read(AT.ReadLevelGuideRaceIdentity),read(AT.ReadLevelGuideClassIdentity)
        local xp,cap=read(UnitXP,"player"),read(UnitXPMax,"player")
        if not (id(slots) and id(race) and id(class) and id(cap) and type(xp)=="number"
            and xp>=0 and xp<cap) then return end
        return {t.owner,t.guid,t.faction,t.level,t.rawMapID,slots,race,class,xp,cap,
            w.size or 1,w.partyAuto==true,dungeonPreference(t.guid)~=false}
    end
    local function sameRankOrderScope(a,b)
        if not (a and b and #a==#b) then return false end
        for i=1,#a do if a[i]~=b[i] then return false end end
        return true
    end
    local function oneRankOrderOffer(a,s)
        if not (a and a.kind=="zone" and a.id=="zone:"..a.map and a.confirmed==1
            and a.preferredCount==1 and a.pickupZero==0) then return end
        local Q=C_QuestLog
        local faction=s.levelingOfferIdentity.faction
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2
        for i,row in ipairs(a.rows) do
            if i>12 then return end
            local q=row.id
            if row.actionable and row.action=="pick_up" then
                local source=a.sources[q]
                local def=source and source.quest
                local point=def and def.levelingOfferPoints and def.levelingOfferPoints[a.id]
                if not (side and id(q) and source and def and not (row.partyDeferred or row.groupAdvice or row.fee or row.delivery
                    or row.crossChartWork or row.materialsReady or row.reputationGoal or row.completionWindow)
                    and source.offerMap==a.map and source.offerPlaceID==a.id and def.confirmed and not def.held
                    and def.eligible and def.status=="Pick up" and def.journeyOffers and def.journeyOffers[a.id]=="map_offer"
                    and type(point)=="table" and point.map==a.map and point.stockAnonymous
                    and id(point.catalogEntity) and safeTitle(point.catalogActor) and point.catalogActor==row.giver
                    and s.completed[q]==false and not (s.hiddenQuestIDs[q] or s.pendingAccepted[q] or s.retiredPending[q])
                    and exactHeldDeparture(Q,q) and read(Q.IsQuestFlaggedCompleted,q)==false
                    and read(Q.IsQuestDisabledForSession,q)==false and read(Q.IsQuestTrivial,q)==false
                    and read(Q.IsFailed,q)==false and read(Q.IsRepeatableQuest,q)==false
                    and read(Q.IsQuestReplayable,q)~=true) then return end
                local actor,npc=read(AT.MatchLevelGuideMapOfferContact,q,a.map,point.x,point.y,side)
                if actor==point.catalogActor and npc==point.catalogEntity then
                    return {a.id,a.map,q,actor,npc,point.x,point.y,def.exactXP or false}
                end
                return
            end
        end
    end
    local function sameRankOrderOffer(a,b)
        if not (a and b) then return false end
        for i=1,7 do if a[i]~=b[i] then return false end end
        return true
    end
    local function rankOrderReward(q)
        local Q=C_QuestLog
        if not (Q and type(_G.GetQuestLogRewardXP)=="function" and type(Q.GetQuestRewardXP)=="function") then return end
        local a,x=pcall(_G.GetQuestLogRewardXP,q)
        local b,y=pcall(Q.GetQuestRewardXP,q)
        if not (a and b and ordinary(x) and ordinary(y)) then return end
        if id(x) and (not id(y) or x==y) then return x end
        if x==nil and id(y) then return y end
        if x==nil and y==nil then return "missing" end
    end
    function frame:CaptureDirectRankOrder()
        local s=w.result
        local now=read(GetTime)
        if not (self.areaMode=="leveling" and desk:IsVisible() and s==prospectCensus
            and not self.directRankOrder and type(now)=="number" and type(self.directRankReadAt)=="number"
            and now>=self.directRankReadAt and now-self.directRankReadAt<=5 and prospectRank and prospectRank[2]) then return end
        local a,b=prospectRank[1],prospectRank[2]
        if not (a and a==self.activityBestArea and a.here and a.map==s.currentMap and b.map~=a.map) then return end
        local scope=rankOrderScope(s)
        local c=self.activityContextForBoard
        if not (scope and c and c.owner==scope[1] and c.guid==scope[2]
            and c.slots==scope[6] and c.xp==scope[9] and c.xpMax==scope[10]
            and c.aboveBandDungeonPrep==scope[13]) then return end
        local first,other=oneRankOrderOffer(a,s),oneRankOrderOffer(b,s)
        if first and other and id(first[8]) and id(other[8]) and first[8]>other[8]
            and desk.active and desk.active.item.id==first[3] then
            return {scope=scope,first=first,other=other,now=now,readAt=self.directRankReadAt}
        end
    end
    function frame:ApplyDirectRankOrder(s,ranked)
        local seed=self.directRankOrderSeed
        self.directRankOrderSeed=nil
        local now=read(GetTime)
        if not (seed and self.areaMode=="topZones" and ranked and ranked[2] and type(now)=="number"
            and now>=seed.now and now-seed.now<=2 and now-seed.readAt<=5
            and sameRankOrderScope(seed.scope,rankOrderScope(s))) then return end
        local a,b=ranked[2],ranked[1]
        local first,other=oneRankOrderOffer(a,s),oneRankOrderOffer(b,s)
        if not (sameRankOrderOffer(first,seed.first) and sameRankOrderOffer(other,seed.other)
            and first[8]==false and other[8]==seed.other[8] and rankOrderReward(first[3])=="missing") then return end
        local order={a,b}
        for i=3,#ranked do order[i]=ranked[i] end
        self.directRankOrder={snapshot=s,rank=ranked,order=order,scope=seed.scope,first=first,other=other,
            expires=math.min(now+2,seed.readAt+5),at=now}
    end
    function frame:ReadDirectRankOrder(s,tick)
        local evidence=self.directRankOrder
        if not evidence then return end
        local now=read(GetTime)
        if evidence.snapshot~=s or evidence.rank~=prospectRank or not (type(now)=="number" and now>=evidence.at and now<evidence.expires)
            or not sameRankOrderScope(evidence.scope,rankOrderScope(s)) then
            self.directRankOrder=nil
            return nil,true
        end
        local Q=C_QuestLog
        local q,r=evidence.first[3],evidence.other[3]
        if not (Q and read(Q.IsOnQuest,q)==false and read(Q.IsOnQuest,r)==false
            and read(Q.IsQuestFlaggedCompleted,q)==false and read(Q.IsQuestFlaggedCompleted,r)==false
            and read(Q.IsQuestDisabledForSession,q)==false and read(Q.IsQuestDisabledForSession,r)==false
            and read(Q.IsFailed,q)==false and read(Q.IsFailed,r)==false
            and read(Q.IsQuestTrivial,q)==false and read(Q.IsQuestTrivial,r)==false) then
            self.directRankOrder=nil
            return nil,true
        end
        if tick and not (w.HasQueuedGuideCensus and w:HasQueuedGuideCensus()) then
            local localXP,otherXP=rankOrderReward(evidence.first[3]),rankOrderReward(evidence.other[3])
            if localXP~="missing" or otherXP~=evidence.other[8] then
                self.directRankOrder=nil
                if id(localXP) or id(otherXP) and otherXP~=evidence.other[8] then read(w.RefreshJourneyEvidence,w) end
                return nil,true
            end
        end
        return evidence.order
    end
    function frame:RefreshForecastGroupAdvice(snapshot)
        if prospectCensus==snapshot then return AT.RefreshLevelingForegroundGroupAdvice(snapshot,prospectRank) end
    end
    function frame:ReadKnownRemotePlan()
        local s=w.result
        local stamp=s and s.levelingOfferIdentity
        local current=s and s.currentMap
        if not (self.areaMode=="leveling" and self.localOffersPending and s and s.localStarterUnreadable
            and prospectCensus==s and self:GetLevelingColdScope() and id(current)
            and s.rawPlayerMap==current and s.currentPlaceID=="zone:"..current
            and stamp and stamp.owner==AT.char and stamp.guid==characterKey() and stamp.rawMapID==current
            and stamp.faction==read(UnitFactionGroup,"player") and stamp.level==s.level
            and stamp.level==read(AT.GetLiveLevelGuideLevel)
            and read(C_Map and C_Map.GetBestMapForUnit,"player")==current
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
            and id(questlogSlots(C_QuestLog,s))) then return end
        -- Only previous ranked live starts, not a scout, flagged group or
        -- chart requiring a different visible contact. Keep unknown XP out
        -- of the reported subtotal; this is not a full-zone XP forecast.
        for i,a in ipairs(prospectRank or {}) do
            if i>10 then break end
            if a.kind=="zone" and not a.here and a.map~=current and safeTitle(a.name)
                and id(a.map) and a.preferredVerified>0 then
                local count,xp,signature=0,0,{}
                for j,r in ipairs(a.rows or {}) do
                    if j>16 then break end
                    if r.actionable and r.action=="pick_up" and not (r.partyDeferred or r.delivery or r.fee
                        or r.crossChartWork or r.completionWindow) and r.xpConfidence=="verified" and id(r.xp) then
                        local src=a.sources[r.id]
                        local q=src and src.quest
                        if q and src.offerMap==a.map and src.offerPlaceID==a.id and not q.held
                            and q.confirmed and q.status=="Pick up" and q.exactXP==r.xp
                            and q.journeyOffers and q.journeyOffers[a.id]=="map_offer" then
                            count,xp=count+1,xp+r.xp
                            signature[count]=r.id..":"..r.xp
                        end
                    end
                end
                if count>0 then
                    table.sort(signature)
                    return {snapshot=s,zone=a,name=a.name,id=a.id,map=a.map,current=current,
                        owner=stamp.owner,guid=stamp.guid,level=s.level,faction=stamp.faction,
                        count=count,xp=xp,signature=table.concat(signature,";")}
                end
            end
        end
    end
    function frame:SameKnownRemotePlan(a,b,sameSnapshot)
        return a and b and (not sameSnapshot or a.snapshot==b.snapshot)
            and a.id==b.id and a.map==b.map and a.name==b.name and a.current==b.current
            and a.owner==b.owner and a.guid==b.guid and a.level==b.level and a.faction==b.faction
            and a.signature==b.signature
    end
    function frame:OpenKnownRemotePlan(before)
        if not (before and before.snapshot==w.result and emptyPane and emptyPane.remotePlan==before
            and self:GetLevelingColdScope() and read(w.RefreshJourneyEvidence,w)==true) then return end
        self:Update()
        local fresh=emptyPane.remotePlan
        if not (emptyPane:IsShown() and fresh and fresh.snapshot==w.result
            and self:SameKnownRemotePlan(before,fresh)) then return end
        -- Same ordinary read-only Top 10 preview as choosing the zone row.
        -- It doesn't adopt the zone as a planned trip or plot anything.
        self.areaMode="topZones";self.levelingUnlockScope={}
        nextAreaPreviewRecord,nextAreaPreviewSteps,areaChoice,areaPage,areaNotice=nil,nil,fresh.zone,1,nil
        self:Update()
        if w.OnJourneyViewChanged then w.OnJourneyViewChanged() end
    end
    function frame:RefreshNextLevelForecast(slotOnly,preparedOnly)
        local s=w.result
        if not (self:GetLevelingColdScope() and s and prospectCensus==s and prospectAreas
            and not w:HasQueuedGuideCensus() and (not preparedOnly and AT.LevelingSlotRankChanged(s)
                or not slotOnly and AT.HasLevelingNextLevelRankChange(s,preparedOnly))) then return end
        local slots=questlogSlots(C_QuestLog,s)
        prospectRank=AT.RankJourneyLevelingZones(prospectAreas,s.level,true,s,slots)
        if self.activityCache then self.activityCache.outdoors=nil end
        return true
    end
    local localOfferWitness
    function frame:ReconcileLocalOfferRead(s,ranked)
        local stamp=s and s.levelingOfferIdentity
        if not (stamp and type(AT.char)=="table" and stamp.owner==AT.char and stamp.guid and stamp.guid==characterKey()
            and stamp.level==s.level and s.level<60 and stamp.faction==read(UnitFactionGroup,"player")
            and id(s.currentMap) and s.rawPlayerMap==s.currentMap and stamp.rawMapID==s.currentMap
            and s.currentPlaceID=="zone:"..s.currentMap and read(IsInInstance)==false
            and read(UnitOnTaxi,"player")==false) then localOfferWitness=nil;return end
        local prior=localOfferWitness
        if s.localStarterUnreadable then
            if not (prior and prior.owner==stamp.owner and prior.guid==stamp.guid and prior.faction==stamp.faction
                and prior.level==stamp.level and prior.map==s.currentMap) then localOfferWitness=nil;return end
            -- This proves uncertainty only, never a current pickup. Use
            -- the new census, excluding paid, held, and hidden ids.
            local active=s.listedQuestIDs or {}
            local hidden=s.hiddenQuestIDs or {}
            local done=s.completed or {}
            for _,q in ipairs(prior.ids) do
                if done[q]==false and not active[q] and not hidden[q]
                    and read(C_QuestLog and C_QuestLog.IsOnQuest,q)==false
                    and read(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,q)==false then return true end
            end
            localOfferWitness=nil
            return
        end
        localOfferWitness=nil
        local a=ranked and ranked[1]
        if not (a and a.here and a.map==s.currentMap) then return end
        local ids={}
        for _,r in ipairs(a.rows) do
            local src=a.sources[r.id]
            local p=src and src.quest
            local method=p and p.journeyOffers and p.journeyOffers[src.offerPlaceID]
            if r.actionable and r.action=="pick_up" and not r.partyDeferred
                and not (r.xpConfidence=="verified" and r.xp==0)
                and src and src.offerMap==s.currentMap and method=="map_offer" then
                ids[#ids+1]=r.id
                if #ids>=8 then break end
            end
        end
        if #ids>0 then localOfferWitness={owner=stamp.owner,guid=stamp.guid,faction=stamp.faction,
            level=stamp.level,map=s.currentMap,ids=ids} end
    end
    local function autoProspectSnapshot(self,historyScope)
        local s,Q=self.result,C_QuestLog
        local stamp=s and s.levelingOfferIdentity
        if not (desk and Q and stamp and AT.db and AT.db.enabled
            and (not (desk.preview or desk.followHere or desk.roadbook or desk.chosen or desk.chapterRun or desk.focusStamp)
                or historyScope and frame:GetLevelingPassiveHistoryScope()==historyScope)
            and stamp.owner==AT.char and stamp.guid and stamp.guid==characterKey()
            and stamp.faction==read(UnitFactionGroup,"player") and stamp.level==s.level
            and s.level==read(AT.GetLiveLevelGuideLevel) and id(s.level) and s.level<60
            and id(s.currentMap) and s.currentPlaceID=="zone:"..s.currentMap
            and id(s.rawPlayerMap) and stamp.rawMapID==s.rawPlayerMap
            and s.rawPlayerMap==read(C_Map and C_Map.GetBestMapForUnit,"player")
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false) then return end
        return s,Q
    end
    -- A held local quest can become (or stop being) payable, fail or
    -- recover before the usual quest event. Demand an exact native phase
    -- or departure, then let one ordinary census own the new result.
    function w:HasFreshLevelingHeldInput()
        local s,Q=autoProspectSnapshot(self)
        if not (s and self:IsShown() and type(s.levelingLocalHeldPhases)=="table"
            and type(s.listedQuestIDs)=="table" and logCount(s.listedQuestCount)
            and s.listedQuestCount<=50) then return false end
        for quest,saved in pairs(s.levelingLocalHeldPhases) do
            local phase=saved.phase
            if s.listedQuestIDs[quest] and not (s.hiddenQuestIDs and s.hiddenQuestIDs[quest]) then
                if exactHeldDeparture(Q,quest) then return true end
                local held,row=exactVisibleNativeHold(Q,quest,true)
                if held then
                    local failed,disabled=read(Q.IsFailed,quest),read(Q.IsQuestDisabledForSession,quest)
                    if safeTitle(row.title)==saved.name and ordinary(row.isTask) and row.isTask~=true
                        and read(Q.IsQuestFlaggedCompleted,quest)==false then
                        local nativeBlock=failed==true and "failed" or failed==false and disabled==true and "disabled"
                        if nativeBlock and phase~=nativeBlock then return true end
                        if (phase=="failed" or phase=="disabled") and failed==false and disabled==false then return true end
                        -- An explicit disable suffices to withdraw an old
                        -- ordinary step, even if its failure bit is absent.
                        if disabled==true and phase~="failed" and phase~="disabled" then return true end
                    end
                    if (phase=="In log" or phase=="Turn in") and disabled~=true then
                        local ready=read(Q.ReadyForTurnIn,quest)
                        if phase=="In log" and (ready==true or ready==1)
                            and failed~=true and read(Q.IsQuestFlaggedCompleted,quest)==false then
                            return true
                        end
                        if phase=="Turn in" and (ready==false or ready==0) then
                            if (row.isComplete==false or row.isComplete==0 or row.isComplete==nil)
                                and read(AT.IsQuestReadyForTurnIn,quest)~=true
                                or read(AT.HasVerifiedOutdoorCombatRemaining,quest,s.currentMap)==true then
                                return true
                            end
                        end
                    end
                end
            end
        end
        if s.rawPlayerMap==s.currentMap and type(s.levelingHeldStanding)=="table" then
            local reactions={}
            for q,record in pairs(s.levelingHeldStanding) do
                local held,row=exactVisibleNativeHold(Q,q)
                if held and ordinary(row.isTask) and row.isTask~=true and safeTitle(row.title)==record.name
                    and read(Q.IsFailed,q)==false and read(Q.IsQuestFlaggedCompleted,q)==false
                    and read(AT.GetLevelGuidePlayerZoneChart,read(Q.GetQuestUiMapID,q,true))==s.currentMap then
                    local delay,_,typed=read(AT.GetLevelGuideHeldStandingBlock,q,reactions)
                    local phase=delay and (record.objectiveOnly and "objective" or delay) or false
                    if typed and phase~=record.phase then return true end
                end
            end
        end
        return false
    end
    -- Only a deliberate Leveling/Compare visit can wake an exterior
    -- dungeon pickup from newly paid history. Reuse the signed gate and
    -- one bounded current-chart reply; the usual census admits the offer.
    function frame:HasFreshDungeonPaidStart(s,Q,side)
        local hints=s.levelingDungeonPaidStarts
        if not (type(hints)=="table" and #hints>0 and #hints<=6
            and self:GetLevelingColdScope() and dungeonPreference(s.levelingOfferIdentity.guid)~=false
            and read(AT.ReadLevelGuideRaceIdentity)==hints.race and read(AT.ReadLevelGuideClassIdentity)==hints.class
            and read(IsInRaid)==false and read(UnitIsDeadOrGhost,"player")==false
            and id(questlogSlots(Q,s))) then return false end
        for _,f in ipairs({_G.QuestFrame or false,_G.GossipFrame or false}) do
            if f and read(f.IsVisible,f)~=false then return false end
        end
        local function paid(q)
            return s.completed[q]~=true and exactHeldDeparture(Q,q)
                and read(Q.IsQuestFlaggedCompleted,q)==true and read(Q.IsFailed,q)==false
                and read(Q.IsRepeatableQuest,q)==false and read(Q.IsQuestReplayable,q)~=true
        end
        local ready={}
        for _,entry in ipairs(hints) do
            local q,r=entry.quest,entry.rule
            if r[6]==s.currentMap and (r[5]==0 or r[5]==side)
                and s.completed[q]==false and not (s.listedQuestIDs[q] or s.hiddenQuestIDs[q] or s.pendingAccepted[q])
                and exactHeldDeparture(Q,q) and read(Q.IsQuestFlaggedCompleted,q)==false
                and read(Q.IsQuestDisabledForSession,q)==false and read(Q.IsQuestTrivial,q)==false
                and read(Q.IsFailed,q)==false and read(Q.IsRepeatableQuest,q)==false
                and read(Q.IsQuestReplayable,q)~=true
                and read(AT.GetLevelGuideDungeonPriorState,r,paid,s.listedQuestIDs)==true then
                ready[q]=entry
            end
        end
        if not next(ready) then return false end
        local rows=read(Q.GetQuestsOnMap,s.currentMap)
        if type(rows)~="table" or #rows==0 or #rows>128 then return false end
        local matched={}
        for _,v in ipairs(rows) do
            local q=ordinary(v) and type(v)=="table" and v.questID
            local e=id(q) and ready[q]
            if e then
                local actor=v.questGiverName
                local same=read(AT.LevelingCompareOwnedStart,v,s.currentMap,s.currentMap)==true
                    and v.x==e.x and v.y==e.y and ordinary(actor) and (actor==nil or actor==e.rule[8])
                matched[q]=same and matched[q]~=false
            end
        end
        for _,same in pairs(matched) do if same then return true end end
        return false
    end
    -- A paid gate can become readable without changing the already
    -- captured marker. Recheck only the signed local hints on an explicit
    -- visit. Payment wakes an ordinary census; it cannot admit a pickup.
    function w:HasFreshLevelingPaidPrerequisiteInput(coldOnly,historyScope)
        local s,Q=autoProspectSnapshot(self,coldOnly and historyScope)
        if not (s and self:IsShown() and prospectCensus==s and s.rawPlayerMap==s.currentMap) then return false end
        if coldOnly and (read(_G.QuestFrame and _G.QuestFrame.IsVisible,_G.QuestFrame)==true
            or read(_G.GossipFrame and _G.GossipFrame.IsVisible,_G.GossipFrame)==true) then return false end
        local side=s.levelingOfferIdentity.faction=="Alliance" and 1 or s.levelingOfferIdentity.faction=="Horde" and 2
        if not side then return false end
        if not coldOnly and frame:HasFreshDungeonPaidStart(s,Q,side) then return true end
        if type(s.levelingGatedStockStarts)~="table" or #s.levelingGatedStockStarts>12 then return false end
        local cache={}
        for _,entry in ipairs(s.levelingGatedStockStarts) do
            local q=entry.quest
            local partialBulk=coldOnly and entry.historyPending=="partial_bulk"
            if (not coldOnly or entry.historyPending and read(Q.IsQuestDisabledForSession,q)==false
                and read(Q.IsQuestTrivial,q)==false and (not partialBulk or read(Q.IsFailed,q)==false))
                and read(Q.IsQuestFlaggedCompleted,q)==false and read(Q.IsOnQuest,q)==false
                and read(Q.IsQuestDisabledForSession,q)~=true then
                local changed=false
                local function paid(prior)
                    local proof=cache[prior]
                    if not proof then
                        local yes=(not partialBulk or read(Q.IsFailed,prior)==false)
                            and (not coldOnly or not (s.listedQuestIDs and s.listedQuestIDs[prior]))
                            and exactHeldDeparture(Q,prior) and read(Q.IsRepeatableQuest,prior)==false
                            and read(Q.IsQuestReplayable,prior)~=true and read(Q.IsQuestFlaggedCompleted,prior)==true
                        proof={paid=not not yes,changed=yes and
                            (not (s.completed and s.completed[prior]==true) or s.listedQuestIDs and s.listedQuestIDs[prior])}
                        cache[prior]=proof
                    end
                    changed=changed or proof.changed
                    if proof.paid then return true end
                end
                if read(AT.GetLevelGuideOutdoorPriorState,entry.rule,paid,{},side)==true and changed then return true end
            end
        end
        return false
    end
    function frame:HasFreshAboveBandReward(s,Q,cache,reward)
        local hints=cache.dungeon.aboveBandRewardHints
        if not (type(hints)=="table" and #hints>0 and #hints<=4
            and cache.aboveBandDungeonPrep==true and self:GetLevelingColdScope()) then return false end
        local side=cache.faction=="Alliance" and 1 or cache.faction=="Horde" and 2
        if not side then return false end
        local ready
        for _,h in ipairs(hints) do
            local q=h.questID
            if id(q) and s.completed[q]==false and not (s.listedQuestIDs[q] or s.hiddenQuestIDs[q]
                or s.pendingAccepted[q] or s.retiredPending[q])
                and exactHeldDeparture(Q,q) and read(Q.IsQuestFlaggedCompleted,q)==false
                and read(Q.IsQuestDisabledForSession,q)==false and read(Q.IsQuestTrivial,q)==false
                and read(Q.IsFailed,q)==false and read(Q.IsRepeatableQuest,q)==false
                and read(Q.IsQuestReplayable,q)~=true then
                local value=read(reward,q)
                if not id(value) then value=read(Q.GetQuestRewardXP,q) end
                local actor,entity
                if id(value) then
                    actor,entity=read(AT.MatchLevelGuideMapOfferContact,q,s.currentMap,h.x,h.y,side)
                end
                if actor==h.actor and entity==h.entity and id(entity) then
                    ready=ready or {};ready[q]=h
                end
            end
        end
        if not ready then return false end
        -- Check the current packet only after a positive by-ID reward,
        -- not on stable paint or when the previous eligibility is opaque.
        local rows=read(Q.GetQuestsOnMap,s.currentMap)
        if type(rows)~="table" or #rows==0 or #rows>128 then return false end
        local matched={}
        for _,row in ipairs(rows) do
            local q=ordinary(row) and type(row)=="table" and row.questID
            local h=id(q) and ready[q]
            if h then
                local actor=row.questGiverName
                local same=read(AT.LevelingCompareOwnedStart,row,s.currentMap,s.currentMap)==true
                    and row.x==h.x and row.y==h.y and ordinary(actor) and (actor==nil or actor==h.actor)
                matched[q]=same and matched[q]~=false
            end
        end
        for _,same in pairs(matched) do if same then return true end end
        return false
    end
    -- Dungeon prep uses a separate provider and isn't in prospectRank.
    -- Inspect a few previously verified local starts only on deliberate
    -- Leveling/Compare entry. An exact withdrawal or recovered reward
    -- wakes the normal census; never change a cached offer in this probe.
    local function lateDungeonPickupInput(s,Q,open,reward)
        local cache,stamp=frame.activityCache,s.levelingOfferIdentity
        if not (cache and cache.snapshot==s and cache.owner==stamp.owner and cache.guid==stamp.guid
            and cache.faction==stamp.faction and cache.level==stamp.level and cache.rawMapID==cache.mapID
            and cache.mapID==s.currentMap and cache.dungeons==true and type(cache.dungeon)=="table"
            and s.rawPlayerMap==s.currentMap
            and not (areaChoice or nextAreaPreviewRecord or planBoard and planBoard:IsShown()
                or desk.focus or desk.pickupHandoff
                or areaPicker.expeditionFollow and areaPicker.expeditionFollow:HasAcceptedIntent())
            and read(IsInRaid)==false and read(UnitIsDeadOrGhost,"player")==false) then return false end
        for _,panel in ipairs({"QuestFrameDetailPanel","QuestFrameRewardPanel","QuestFrameGreetingPanel","GossipFrame"}) do
            local f=_G[panel]
            if f and read(f.IsVisible,f)==true then return false end
        end
        local slots=questlogSlots(Q,s)
        if not id(slots) then return false end
        local seen,n,band={},0,0
        local function changed(p)
            local t,step,e=p.token,p.steps and p.steps[1],p.evidence
            local q=t and t.questID
            local outside=t and (t.prepBelowBand or t.prepAboveBand)
            if not ((outside and band<4 or not outside and n<12) and p.kind=="dungeon" and p.stage=="prep" and p.disposition=="actionable" and id(q)
                and q~=open and not seen[q] and t.method=="map_offer" and not t.inPerson
                and t.owner==stamp.owner and t.guid==stamp.guid and t.faction==stamp.faction and t.level==stamp.level
                and t.mapID==s.currentMap and safeTitle(t.actor) and pickupCoord(t.x) and pickupCoord(t.y)
                and step and step.kind=="pickup" and step.actionable==true and step.routeEvidence=="scene"
                and step.questID==q and step.mapID==t.mapID and step.actor==t.actor and step.x==t.x and step.y==t.y
                and e and e.rewardScope=="after_dungeon_quest" and id(e.available)
                and not (id(e.deferredRewards) or id(e.reportedZeroRewards))) then return false end
            -- Native withdrawal is tied to the exact quest ID, and is
            -- allowed at an independently matched chart contact that is
            -- missing a numeric NPC ID. Keep that ID required for XP.
            if not id(t.entity) and read(AT.MatchLevelGuideMapOfferContact,q,t.mapID,t.x,t.y,
                t.faction=="Alliance" and 1 or 2)~=t.actor then return false end
            seen[q]=true
            if outside then band=band+1 else n=n+1 end
            local places=read(AT.ForeverDungeonsForQuest,q)
            if not (type(places)=="table" and #places==1 and places[1]==p.title) then return false end
            local disabled,trivial=read(Q.IsQuestDisabledForSession,q),read(Q.IsQuestTrivial,q)
            if disabled==true or trivial==true then return true end
            local paid=read(Q.IsQuestFlaggedCompleted,q)
            local repeatable=read(Q.IsRepeatableQuest,q)
            local replay=read(Q.IsQuestReplayable,q)
            if paid==true then
                return repeatable==false and replay~=true and exactFreshRedemption(Q,s,q) or false
            end
            local held=read(Q.IsOnQuest,q)
            if held==true and slots==cache.slots and paid==false and disabled==false and trivial==false
                and repeatable==false and replay~=true and frame:GetLevelingColdScope()
                and s.completed[q]==false and not (s.listedQuestIDs[q] or s.hiddenQuestIDs[q]
                    or s.pendingAccepted[q] or s.retiredPending[q]) then
                -- Equal occupancy can leave the displayed mapped pickup
                -- cached after a different log row departed. Only wake the
                -- normal census for its own exact visible native hold.
                local visible
                local decision=frame.activityDecision
                for _,shown in ipairs(decision and decision.ranked or {}) do
                    if shown.token==t then visible=true;break end
                    for _,alt in ipairs(decision.prepOptions and decision.prepOptions[shown.id] or {}) do
                        if alt.token==t then visible=true;break end
                    end
                    if visible then break end
                end
                if not visible then return false end
                local side=t.faction=="Alliance" and 1 or t.faction=="Horde" and 2
                local actor,entity=read(AT.MatchLevelGuideMapOfferContact,q,t.mapID,t.x,t.y,side)
                if actor~=t.actor or not id(entity) or id(t.entity) and t.entity~=entity then return false end
                local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
                local index=read(Q.GetLogIndexForQuestID,q)
                local row=id(index) and index<=128 and read(Q.GetInfo,index)
                local name=def and safeTitle(def[9])
                if not (name and def[4]==81 and type(row)=="table" and id(row.questID) and row.questID==q
                    and safeTitle(row.title)==name and ordinary(row.questLogIndex)
                    and (row.questLogIndex==nil or row.questLogIndex==index)
                    and ordinary(row.isHeader) and row.isHeader==false
                    and ordinary(row.isHidden) and row.isHidden==false
                    and ordinary(row.isTask) and row.isTask==false and read(Q.IsFailed,q)==false
                    and ordinary(row.isComplete)) then return false end
                local complete=row.isComplete
                if complete==nil then complete=read(Q.IsComplete,q) end
                local ready=read(Q.ReadyForTurnIn,q)
                return (complete==true or complete==1) and (ready==true or ready==1)
                    or (complete==false or complete==0) and (ready==false or ready==0)
            end
            -- Out-of-band quests are individual preparation only. They
            -- can lose a confirmed pickup but gain no XP comparison here.
            if t.prepBelowBand or t.prepAboveBand or not id(t.entity) or held~=false or paid~=false
                or disabled~=false or trivial~=false or repeatable~=false or replay==true then return false end
            local value=read(reward,q)
            if not id(value) then value=read(Q.GetQuestRewardXP,q) end
            return id(value) and value<=2147483647 and value~=e.reportedXP
        end
        for i=1,math.min(8,#cache.dungeon) do
            local p=cache.dungeon[i]
            if changed(p) then return true end
        end
        for i=1,math.min(8,#cache.dungeon) do
            local p=cache.dungeon[i]
            for _,key in ipairs({"sameContact","otherContacts"}) do
                local rows=p[key]
                for j=1,type(rows)=="table" and math.min(4,#rows) or 0 do
                    if changed(rows[j]) then return true end
                    if n>=12 and band>=4 then return false end
                end
            end
        end
        return frame:HasFreshAboveBandReward(s,Q,cache,reward)
    end
    -- An explicit Leveling/Compare click can arrive before any QUEST_*
    -- event even though an existing offer's by-ID total has loaded. Probe
    -- the displayed Auto comparison only; the normal census still owns all
    -- eligibility, dialog rewards, estimates and ordering.
    function w:HasFreshLevelingRewardInput()
        local s,Q=autoProspectSnapshot(self)
        local reward=_G.GetQuestLogRewardXP
        if not s or prospectCensus~=s then return false end
        if type(reward)~="function" and type(Q.GetQuestRewardXP)~="function" then
            return lateDungeonPickupInput(s,Q,nil,reward)
        end
        local panel,accept=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton
        local open=panel and accept and read(panel.IsVisible,panel)==true
            and read(accept.IsVisible,accept)==true and read(GetQuestID) or nil
        local seen,n={},0
        -- Reserve a small probe for every displayed alternative, even
        -- when the old XP totals put it below the first four. No map read
        -- or background scan: at most 36 previously confirmed quest IDs
        -- per explicit comparison/Leveling visit.
        for i=1,math.min(10,#(prospectRank or {})) do
            local area=prospectRank[i]
            local perArea=0
            for j,row in ipairs(area.rows) do
                if j>16 or n>=36 or perArea>=(i<=4 and 6 or 2) then break end
                local q=row.id
                local src=id(q) and area.sources[q]
                local prior=src and src.quest
                local method=prior and prior.journeyOffers and prior.journeyOffers[src.offerPlaceID]
                if q~=open and not seen[q] and row.actionable and row.action=="pick_up" and not row.partyDeferred
                    and prior and prior.status=="Pick up" and not prior.held and not prior.lowXP
                    and not prior.levelingNoPayout and not prior.levelingPayoutDelay and id(src.offerMap)
                    and (method=="map_offer" or method=="gossip" or method=="greeting")
                    and read(Q.IsOnQuest,q)==false and read(Q.IsQuestFlaggedCompleted,q)==false
                    and read(Q.IsQuestDisabledForSession,q)~=true then
                    seen[q],n,perArea=true,n+1,perArea+1
                    local total=read(reward,q) -- first result is the player's total, not base XP
                    if not id(total) then total=read(Q.GetQuestRewardXP,q) end
                    if id(total) and total~=prior.exactXP then return true end
                end
            end
        end
        return lateDungeonPickupInput(s,Q,open,reward)
    end
    local function freshIntroSiblingPayout(s,Q,q,point)
        local side=s.levelingOfferIdentity.faction=="Alliance" and 1 or s.levelingOfferIdentity.faction=="Horde" and 2
        if not side then return false end
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
        local rule,family=read(AT.GetLevelGuideIntroAlternate,q.id,def,{kind="zone",map=s.currentMap},side,true)
        if not (rule and family and rule[3]==point.catalogEntity and rule[4]==point.catalogActor
            and frame:GetLevelingColdScope() and s.completed[q.id]==false
            and not (s.listedQuestIDs[q.id] or s.hiddenQuestIDs[q.id] or s.pendingAccepted[q.id] or s.retiredPending[q.id])) then
            return false
        end
        -- A current direct NPC offer can still prove itself independently.
        -- The ordinary census owns that exception and all other admission.
        for _,pane in ipairs({_G.QuestFrame or false,_G.GossipFrame or false}) do
            if pane and read(pane.IsVisible,pane)~=false then return false end
        end
        local actor,entity=read(AT.MatchLevelGuideMapOfferContact,q.id,s.currentMap,point.x,point.y,side)
        if actor~=rule[4] or entity~=rule[3] or not exactHeldDeparture(Q,q.id)
            or read(Q.IsQuestFlaggedCompleted,q.id)~=false or read(Q.IsQuestDisabledForSession,q.id)~=false
            or read(Q.IsQuestTrivial,q.id)~=false or read(Q.IsFailed,q.id)~=false
            or read(Q.IsRepeatableQuest,q.id)~=false or read(Q.IsQuestReplayable,q.id)~=false then return false end
        local owner=s.levelingOfferIdentity.owner
        local ledger=owner.levelGuideTurnIns
        return read(AT.LevelGuideIntroAlreadyPaid,q.id,family,owner,s.completed,s.historyLoaded,s.listedQuestIDs,function(other)
            return s.completed[other]~=true and not (ledger and ledger[other]==true)
                and exactHeldDeparture(Q,other) and read(Q.IsQuestFlaggedCompleted,other)==true
                and read(Q.IsFailed,other)==false and read(Q.IsRepeatableQuest,other)==false
                and read(Q.IsQuestReplayable,other)==false
        end)==true
    end
    -- A native phase flag can change before the same stock map marker
    -- changes. Only deliberate Auto visits can recheck these exact IDs.
    -- The normal census still owns all offer, history and reward decisions.
    function w:HasFreshLevelingPhaseInput()
        local s,Q=autoProspectSnapshot(self)
        if not (s and prospectCensus==s and s.rawPlayerMap==s.currentMap) then return false end
        local map=s.currentMap
        local checked,n={},0
        local function withdraw(a,row)
            if not (a and row and row.actionable and row.action=="pick_up" and not row.partyDeferred
                and id(row.id) and n<6 and not checked[row.id]) then return false end
            local src=a.sources[row.id]
            local q=src and src.quest
            local point=q and q.levelingOfferPoints and q.levelingOfferPoints[src.offerPlaceID]
            if not (q and src.offerMap==map and q.confirmed and not q.held and q.journeyOffers
                and q.journeyOffers[src.offerPlaceID]=="map_offer" and point and point.map==map
                and point.stockAnonymous and id(point.catalogEntity) and safeTitle(point.catalogActor)) then return false end
            checked[row.id],n=true,n+1
            local disabled=read(Q.IsQuestDisabledForSession,row.id)
            return disabled==true or disabled==false and freshIntroSiblingPayout(s,Q,q,point)
        end
        if desk.census==s and withdraw(desk.area,desk.item) then return true end
        for i=1,math.min(2,#(prospectRank or {})) do
            local area=prospectRank[i]
            for j,row in ipairs(area.rows) do
                if j>12 or n>=6 or not row.actionable then break end
                if withdraw(area,row) then return true end
            end
        end
        -- The displayed Auto leg can be on another chart. An explicit
        -- disable outweighs a cached offer only within this visible stop.
        -- Spend the same budget: one primary, then at most its displayed
        -- companion. Never search the other rows of a remote area.
        local a,row=desk.area,desk.item
        if n<6 and frame.areaMode=="leveling" and desk:IsVisible() and desk.census==s
            and a and prospectRank and a==prospectRank[1] and a.kind=="zone" and id(a.map) and a.map~=map
            and a.id=="zone:"..a.map and desk.active and desk.active.item==row then
            local function remotePoint(item)
                if not (item and item.actionable and item.action=="pick_up" and not item.partyDeferred
                    and id(item.id) and not checked[item.id]) then return end
                local src=a.sources[item.id]
                local q=src and src.quest
                local p=q and q.levelingOfferPoints and q.levelingOfferPoints[src.offerPlaceID]
                if q and q.confirmed and not q.held and q.status=="Pick up" and src.offerMap==a.map
                    and src.offerPlaceID==a.id and q.journeyOffers and q.journeyOffers[a.id]=="map_offer"
                    and p and p.map==a.map and p.stockAnonymous and id(p.catalogEntity)
                    and safeTitle(p.catalogActor) and s.completed and s.completed[item.id]==false
                    and not (s.listedQuestIDs and s.listedQuestIDs[item.id]
                        or s.hiddenQuestIDs and s.hiddenQuestIDs[item.id]
                        or s.pendingAccepted and s.pendingAccepted[item.id]) then return p end
            end
            local anchor=remotePoint(row)
            if anchor then
                local primary=read(Q.IsQuestDisabledForSession,row.id)
                if primary==true and read(Q.IsOnQuest,row.id)==false
                    and read(Q.IsQuestFlaggedCompleted,row.id)==false then return true end
                local e,plan=desk.companion,desk.plan
                local other=e and e.item
                if primary==false and n<5 and frame:GetLevelingColdScope() and not frame.dungeonManualOwner
                    and not desk.autoOpenPickup and not desk.legChoice and desk.partner:IsVisible()
                    and plan and plan.byID[row.id]==desk.active and other and id(other.id) and other.id~=row.id
                    and plan.byID[other.id]==e and e.camp==desk.active.camp and e.map==a.map
                    and row.xpConfidence=="verified" and id(row.xp)
                    and other.xpConfidence=="verified" and id(other.xp)
                    and read(AT.LookupIndependentLevelingSlotPair,row,other)==true then
                    local p=remotePoint(other)
                    if p and row.giver==anchor.catalogActor and other.giver==p.catalogActor
                        and p.catalogActor==anchor.catalogActor and p.catalogEntity==anchor.catalogEntity
                        and p.x==anchor.x and p.y==anchor.y and ordinary(p.x) and ordinary(p.y)
                        and type(p.x)=="number" and p.x>0 and p.x<1
                        and type(p.y)=="number" and p.y>0 and p.y<1 then
                        local faction=s.levelingOfferIdentity.faction
                        local side=faction=="Alliance" and 1 or faction=="Horde" and 2
                        local who,npc=read(AT.MatchLevelGuideMapOfferContact,row.id,a.map,p.x,p.y,side)
                        local peer,entity=read(AT.MatchLevelGuideMapOfferContact,other.id,a.map,p.x,p.y,side)
                        if side and who==p.catalogActor and peer==who and npc==p.catalogEntity and entity==npc
                            and read(Q.IsOnQuest,row.id)==false and read(Q.IsQuestFlaggedCompleted,row.id)==false
                            and read(Q.IsOnQuest,other.id)==false and read(Q.IsQuestFlaggedCompleted,other.id)==false
                            and read(Q.IsQuestDisabledForSession,other.id)==true then return true end
                    end
                end
            end
        end
        return self:HasFreshLevelingEnabledStockInput(s)
    end
    -- Shared with the bounded visible settlement pulse. Keep the
    -- existing deliberate-entry recheck, and require exact native
    -- status (not missing or opaque data) for an automatic wake.
    function w:HasFreshLevelingEnabledStockInput(s,settling)
        local now,Q=autoProspectSnapshot(self)
        if not (s and s==now and s==prospectCensus and s.rawPlayerMap==s.currentMap)
            or settling and (not self:IsShown() or not frame:GetLevelingColdScope()) then return false end
        local map=s.currentMap
        local old=s.disabledLevelingStarts
        if type(old)~="table" or not id(old.count) or old.count>6 then return false end
        local reconsider={}
        for q,proof in pairs(old) do
            if id(q) and s.completed and s.completed[q]==false and read(Q.IsQuestDisabledForSession,q)==false
                and read(Q.IsOnQuest,q)==false and read(Q.IsQuestFlaggedCompleted,q)==false
                and (not settling and read(Q.IsQuestTrivial,q)~=true
                    or settling and read(Q.IsQuestTrivial,q)==false and read(Q.IsFailed,q)==false
                        and read(Q.IsRepeatableQuest,q)==false and read(Q.IsQuestReplayable,q)~=true
                        and not (s.listedQuestIDs and s.listedQuestIDs[q] or s.hiddenQuestIDs and s.hiddenQuestIDs[q]
                            or s.pendingAccepted and s.pendingAccepted[q])) then reconsider[q]=proof end
        end
        if not next(reconsider) then return false end
        -- Only the fresh live marker at its earlier independently matched
        -- NPC can wake a withheld row. Read at most one map on this path.
        local fresh=read(Q.GetQuestsOnMap,map)
        if type(fresh)~="table" or #fresh==0 or #fresh>128 then return false end
        local side=s.levelingOfferIdentity.faction=="Alliance" and 1 or s.levelingOfferIdentity.faction=="Horde" and 2
        local witnessed={}
        for _,v in ipairs(fresh) do
            if ordinary(v) and type(v)=="table" and id(v.questID) then
                local q=v.questID
                local proof=reconsider[q]
                if proof then
                    if witnessed[q]~=false and ordinary(v.mapID) and v.mapID==map
                        and read(AT.LevelGuideMapOfferOwnsChart,v,map,map)==true
                        and ordinary(v.childDepth) and (v.childDepth==nil or v.childDepth==0)
                        and ordinary(v.isQuestStart) and v.isQuestStart==true
                        and ordinary(v.inProgress) and v.inProgress==false
                        and ordinary(v.isMapIndicatorQuest) and v.isMapIndicatorQuest==false
                        and ordinary(v.isHidden) and (v.isHidden==nil or v.isHidden==false)
                        and ordinary(v.isOnQuest) and (v.isOnQuest==nil or v.isOnQuest==false)
                        and ordinary(v.isAccountCompleted) and (v.isAccountCompleted==nil or v.isAccountCompleted==false)
                        and ordinary(v.questGiverName) and v.questGiverName==nil
                        and ordinary(v.x) and ordinary(v.y) and v.x==proof.x and v.y==proof.y then
                        local actor,entity=read(AT.MatchLevelGuideMapOfferContact,q,map,v.x,v.y,side)
                        witnessed[q]=actor==proof.actor and entity==proof.entity
                    else witnessed[q]=false end
                end
            end
        end
        for _,yes in pairs(witnessed) do if yes then return true end end
        return false
    end
    -- Only an explicit Leveling-tab visit may recheck the exact missing
    -- successor of a visible, paid, intentionally followed chapter.
    -- A late stock marker can wake the normal census, never admit a step.
    local function freshPaidChapterOffer(self)
        local s,Q=self.result,C_QuestLog
        local r=desk.chapterRun
        local step=r and r.edges[r.index+1]
        local contact=step and step.contact
        local shown=emptyPane and emptyPane.chapter
        local map=s and s.currentMap
        local stamp=s and s.levelingOfferIdentity
        if not (Q and s and stamp and shown and emptyPane:IsVisible()
            and shown.scope==r and shown.current==false and not shown.travel
            and step and id(step.questID) and shown.questID==step.questID and step.requires==r.quest
            and not (step.dungeon or r.oneSlot or r.openPickup or r.flight or desk.preview or desk.roadbook or desk.followHere)
            and r.accepted and r.waiting and r.owner==AT.char and r.guid==characterKey()
            and AT.db and AT.db.enabled and id(map) and s.rawPlayerMap==map and map==r.map
            and s.currentPlaceID=="zone:"..map and r.source==s.currentPlaceID and step.areaID==r.source
            and contact and contact.map==map and contact.faction==r.faction
            and stamp.rawMapID==map and stamp.owner==r.owner and stamp.guid==r.guid and stamp.faction==r.faction
            and s.level==stamp.level and id(s.level) and s.level<60 and s.level==read(AT.GetLiveLevelGuideLevel)
            and r.faction==read(UnitFactionGroup,"player") and read(C_Map and C_Map.GetBestMapForUnit,"player")==map
            and frame.areaMode=="leveling" and self:IsShown() and frame:IsShown() and areaPicker:IsShown()
            and not (planBoard and planBoard:IsShown())
            and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false and read(IsInRaid)==false
            and read(UnitIsDeadOrGhost,"player")==false and id(questlogSlots(Q,s))) then return false end
        local nextID=step.questID
        local side=r.faction=="Alliance" and 1 or r.faction=="Horde" and 2
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[nextID]
        local knownStarts=s.compareOwnedStarts and s.compareOwnedStarts[map]
        if not (side and def and id(def[1]) and s.level>=def[1] and safeTitle(def[9]) and def[4]==0
            and s.completed and s.completed[r.quest]==true and s.completed[nextID]==false
            and not (knownStarts and knownStarts[nextID] or s.listedQuestIDs and s.listedQuestIDs[nextID]
                or s.hiddenQuestIDs and s.hiddenQuestIDs[nextID] or s.pendingAccepted and s.pendingAccepted[nextID]
                or s.retiredPending and s.retiredPending[nextID]
                or AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[nextID])
            and exactHeldDeparture(Q,r.quest) and read(Q.IsQuestFlaggedCompleted,r.quest)==true
            and read(Q.IsRepeatableQuest,r.quest)==false and read(Q.IsQuestReplayable,r.quest)~=true
            and exactHeldDeparture(Q,nextID) and read(Q.IsQuestFlaggedCompleted,nextID)==false
            and read(Q.IsQuestDisabledForSession,nextID)==false and read(Q.IsQuestTrivial,nextID)==false
            and read(Q.IsFailed,nextID)==false and read(Q.IsRepeatableQuest,nextID)==false
            and read(Q.IsQuestReplayable,nextID)~=true) then return false end
        local actor,npc=read(AT.MatchLevelGuideMapOfferContact,nextID,map,contact.x,contact.y,side)
        if not (id(npc) and npc==contact.npc and safeTitle(actor) and actor==contact.actor) then return false end
        local packet=read(Q.GetQuestsOnMap,map)
        if type(packet)~="table" or #packet==0 or #packet>128 then return false end
        local found
        for _,row in ipairs(packet) do
            if type(row)=="table" and ordinary(row) and ordinary(row.questID) and row.questID==nextID then
                local name=row.questGiverName
                if read(AT.LevelingCompareOwnedStart,row,map,map)~=true
                    or math.abs(row.x-contact.x)+math.abs(row.y-contact.y)>.0015
                    or not ordinary(name) or name~=nil and name~=actor then return false end
                found=true
            end
        end
        return found==true and self.result==s and desk.chapterRun==r and r.owner==AT.char and r.guid==characterKey()
            and read(C_Map and C_Map.GetBestMapForUnit,"player")==map
    end
    -- Explicit Leveling-tab entry can precede QUEST_* notifications.
    -- A bad/empty chart response does not revoke a confirmed old offer.
    function w:HasFreshLevelingProspectInput(compareNewOnly)
        if not compareNewOnly and desk and desk.chapterRun then return freshPaidChapterOffer(self) end
        local s,Q=autoProspectSnapshot(self)
        if not s then return false end
        -- Compare is a foreground read, not consent to replace a pinned
        -- itinerary or to rescan distant zones just because the Board opens.
        if compareNewOnly and (prospectCensus~=s or desk.census~=s or not desk:IsVisible()
            or desk.focus or desk.reading or desk.pickupHandoff or areaChoice or nextAreaPreviewRecord
            or areaPicker.expeditionFollow and areaPicker.expeditionFollow:HasAcceptedIntent()
            or not id(questlogSlots(Q,s))) then return false end
        local function gainedLocalOffer(chart,previous)
            if type(previous)~="string" or #previous>32768 then return false end
            local list=read(Q.GetQuestsOnMap,chart)
            if type(list)~="table" or #list==0 or #list>128 then return false end
            local earlier
            if compareNewOnly then
                earlier={}
                for number in previous:gmatch("(%d+):[^\n]*") do earlier[tonumber(number)]=true end
            end
            local function compareCandidate(p)
                if not compareNewOnly then return true end
                local q=p.questID
                local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
                -- New IDs retain their existing comparison gate. A
                -- previously mentioned ID needs a *new usable start*, not
                -- changed coordinates or spelling for a real earlier one.
                local sameID=earlier[q]
                local priorShape=s.compareOwnedStarts and s.compareOwnedStarts[chart]
                if sameID and (type(priorShape)~="table" or priorShape[q] or
                    read(AT.LevelingCompareOwnedStart,p,chart,s.currentMap)~=true) then return false end
                if not (def and ordinary(p.isMapIndicatorQuest) and p.isMapIndicatorQuest==false
                    and ordinary(p.childDepth) and (p.childDepth==nil or p.childDepth==0)
                    and ordinary(p.x) and type(p.x)=="number" and p.x>0 and p.x<1
                    and ordinary(p.y) and type(p.y)=="number" and p.y>0 and p.y<1
                    and read(Q.IsOnQuest,q)==false and read(Q.IsQuestFlaggedCompleted,q)==false
                    and read(Q.IsQuestDisabledForSession,q)==false and read(Q.IsQuestTrivial,q)~=true) then return false end
                if sameID then
                    if s.completed[q]~=false or s.listedQuestIDs[q] or s.hiddenQuestIDs[q] or s.pendingAccepted[q]
                        or not id(def[1]) or s.level<def[1] or read(Q.IsRepeatableQuest,q)~=false
                        or read(Q.IsQuestReplayable,q)==true then return false end
                    local stamp=s.levelingOfferIdentity
                    local side=stamp.faction=="Alliance" and 1 or stamp.faction=="Horde" and 2
                    local actor,entity=read(AT.MatchLevelGuideMapOfferContact,q,chart,p.x,p.y,side)
                    if not (safeTitle(actor) and id(entity) and ordinary(p.questGiverName)
                        and (p.questGiverName==nil or p.questGiverName==actor)) then return false end
                end
                return true
            end
            local usable={}
            for _,p in ipairs(list) do
                if ordinary(p) and type(p)=="table" and id(p.questID)
                    -- A moved or conflicting marker for a known disabled
                    -- quest is not a newly available different quest.
                    and not (s.disabledLevelingStarts and s.disabledLevelingStarts[p.questID])
                    and ordinary(p.isQuestStart) and p.isQuestStart==true
                    and read(AT.LevelGuideMapOfferOwnsChart,p,chart,s.currentMap)==true
                    and (p.mapID==nil or ordinary(p.inProgress) and p.inProgress==false)
                    and ordinary(p.inProgress) and (p.inProgress==nil or p.inProgress==false)
                    and ordinary(p.isHidden) and (p.isHidden==nil or p.isHidden==false)
                    and ordinary(p.isOnQuest) and (p.isOnQuest==nil or p.isOnQuest==false)
                    and ordinary(p.isAccountCompleted) and (p.isAccountCompleted==nil or p.isAccountCompleted==false)
                    and compareCandidate(p) then usable[#usable+1]=p
                end
            end
            local nextKey=read(AT.LevelingOfferKey,usable)
            if type(nextKey)~="string" or nextKey=="" or nextKey==previous then return false end
            local seen={}
            for k in previous:gmatch("[^\n]+") do seen[k]=true end
            for k in nextKey:gmatch("[^\n]+") do if not seen[k] then return true end end
            return false
        end
        if gainedLocalOffer(s.currentMap,s.offerKey) or s.rawPlayerMap~=s.currentMap
            and gainedLocalOffer(s.rawPlayerMap,s.microKey) then return true end
        return not compareNewOnly and self:HasFreshLevelingPickupPhaseInput(s,Q) or false
    end
    -- Compare reuses Leveling's exact, bounded acceptance/redemption
    -- checks. It need not re-query a map to drop a stale offer from its
    -- already confirmed plan. Normal census owns the new ranking/XP.
    function w:HasFreshLevelingPickupPhaseInput(s,Q,narrow)
        if not s then s,Q=autoProspectSnapshot(self) end
        if not (s and self:IsShown() and prospectCensus==s) then return false end
        local checked,count={},0
        local function changed(row)
            if count>=6 or not (row and id(row.id) and row.actionable and row.action=="pick_up"
                and not row.partyDeferred and not checked[row.id]) then return false end
            local q=row.id
            checked[q],count=true,count+1
            return exactVisibleNativeHold(Q,q) or exactFreshRedemption(Q,s,q)
                and read(Q.IsRepeatableQuest,q)==false and read(Q.IsQuestReplayable,q)~=true
        end
        -- The selected Atlas/NPC stop may differ from raw prospect order.
        if desk.census==s and changed(desk.item) then return true end
        for i=1,math.min(2,#(prospectRank or {})) do
            for j,row in ipairs(prospectRank[i].rows) do
                if j>12 or not row.actionable then break end
                if changed(row) then return true end
                if count>=6 then break end
            end
            if count>=6 then break end
        end
        if narrow then return false end
        -- A foreground Leveling or Compare visit has to drop settled
        -- offers even below the first two zones. Discover newly indexed
        -- holds in one bounded native log walk, not per-quest chart reads.
        -- A same-size swap is still new work if the exact ID changed.
        local known,paidChecks,deferredChecks={},{},{}
        for i=1,math.min(10,#(prospectRank or {})) do
            local a=prospectRank[i]
            local perArea,deferred=0,0
            for j,row in ipairs(a.rows) do
                if j>24 or not row.actionable then break end
                local q=row.id
                if id(q) and not checked[q] and not known[q] and row.action=="pick_up"
                    and (j<=16 or row.partyDeferred) and not s.listedQuestIDs[q]
                    and not (s.hiddenQuestIDs and s.hiddenQuestIDs[q])
                    and s.completed and s.completed[q]==false then
                    known[q]=row.name
                    -- An unsuitable group suggestion is still shown as an
                    -- offer until accepted/paid. Recheck it independently
                    -- so it cannot consume the ordinary XP plan's budget.
                    if row.partyDeferred then
                        if deferred<2 and #deferredChecks<16 then
                            deferredChecks[#deferredChecks+1]=q;deferred=deferred+1
                        end
                    elseif perArea<3 and #paidChecks<24 then
                        paidChecks[#paidChecks+1]=q;perArea=perArea+1
                    end
                end
            end
        end
        local entries,total=read(Q.GetNumQuestLogEntries)
        if logCount(entries) and logCount(total) and entries<=128 and total<=50 and total<=entries then
            for i=1,entries do
                local row=read(Q.GetInfo,i)
                local q=ordinary(row) and type(row)=="table" and row.questID
                if id(q) and known[q] and safeTitle(row.title)==known[q]
                    and ordinary(row.isHeader) and row.isHeader~=true
                    and ordinary(row.isHidden) and row.isHidden~=true
                    and ordinary(row.isTask) and row.isTask~=true
                    and read(Q.GetLogIndexForQuestID,q)==i and read(Q.IsOnQuest,q)==true
                    and read(Q.IsQuestFlaggedCompleted,q)==false
                    and read(Q.IsQuestDisabledForSession,q)==false then return true end
            end
        end
        for _,budget in ipairs({paidChecks,deferredChecks}) do
            for _,q in ipairs(budget) do
                if read(Q.IsQuestFlaggedCompleted,q)==true and exactFreshRedemption(Q,s,q)
                    and read(Q.IsRepeatableQuest,q)==false and read(Q.IsQuestReplayable,q)~=true then return true end
            end
        end
        return false
    end
    -- A log event can arrive before its indexed rows settle. Check the
    -- ordinary native quest count on the existing visible cadence, then
    -- only wake the normal producer after an exact relevant phase changes.
    -- A changed count alone does not prove a pickup, loss, or completion.
    local rosterWitness,rosterExchange
    local function changedLowerForecastRow(s,Q,entries,exchange)
        -- Taking an offer in a lower-ranked zone must also change its XP
        -- and counts. Examine only the bounded, real live log on a count
        -- edge, looking up its exact new IDs in the already-built cards.
        for i=1,entries do
            local row=read(Q.GetInfo,i)
            local q=type(row)=="table" and ordinary(row) and row.questID
            if id(q) and not s.listedQuestIDs[q] and ordinary(row.isHeader) and row.isHeader~=true
                and ordinary(row.isHidden) and row.isHidden~=true and ordinary(row.isTask) and row.isTask~=true
                and (not exchange or row.isHeader==false and row.isHidden==false
                    and read(Q.IsFailed,q)==false) then
                local title=safeTitle(row.title)
                for _,a in ipairs(prospectRank or {}) do
                    local source=a.sources[q]
                    local p=source and source.quest
                    if title and p and not p.held and p.confirmed and p.status=="Pick up" and title==p.name
                        and source.offerPlaceID and p.journeyOffers and p.journeyOffers[source.offerPlaceID]
                        and read(Q.GetLogIndexForQuestID,q)==i and read(Q.IsOnQuest,q)==true
                        and read(Q.IsQuestFlaggedCompleted,q)==false and read(Q.IsQuestDisabledForSession,q)==false then
                        return true
                    end
                end
            end
        end
        return false
    end
    local function sameExchangeOwner(probe,scope,stamp,now)
        return probe and stamp and type(now)=="number" and now>=probe.at and now-probe.at<=7
            and probe.scope==scope and probe.owner==stamp.owner
            and probe.guid==stamp.guid and probe.faction==stamp.faction
            and probe.level==stamp.level and probe.raw==stamp.rawMapID
    end
    function frame:ObserveSettlingLevelingRoster()
        local scope=self:GetLevelingColdScope()
        local s=scope and autoProspectSnapshot(w)
        local stamp=s and s.levelingOfferIdentity
        local first=prospectRank and prospectRank[1]
        local now=read(GetTime)
        if not (stamp and type(now)=="number" and now>=0 and now<math.huge and prospectCensus==s and logCount(s.listedQuestCount) and s.listedQuestCount>0
            and s.listedQuestCount<=50 and type(s.listedQuestIDs)=="table" and first and first.confirmed>0) then
            rosterExchange=nil;return
        end
        -- Quest log events can precede both indexed changes. Borrow the
        -- existing visible cadence for at most three checks, not a new
        -- timer or an idle log walk. Repeated notices keep the same budget.
        if not sameExchangeOwner(rosterExchange,scope,stamp,now) then
            rosterExchange={scope=scope,owner=stamp.owner,guid=stamp.guid,faction=stamp.faction,
                level=stamp.level,raw=stamp.rawMapID,at=now,left=3,delay=1}
        end
    end
    local function verifySettledLevelingExchange(scope,s,Q,entries)
        if not rosterExchange then return end
        local current=autoProspectSnapshot(w)
        local stamp=current==s and s.levelingOfferIdentity
        local probe=rosterExchange
        if not sameExchangeOwner(probe,scope,stamp,read(GetTime)) then rosterExchange=nil;return end
        probe.delay=probe.delay-1
        if probe.delay>0 then return end
        probe.left=probe.left-1
        if probe.left==0 then rosterExchange=nil else probe.delay=2 end
        if not changedLowerForecastRow(s,Q,entries,true) then return end
        -- Same total is safe to refresh only if a genuine forecast
        -- pickup is now indexed and a different old visible row settled.
        -- A paid result and an abandonment remain distinct in the census.
        for q in pairs(s.listedQuestIDs) do
            if id(q) and not (s.hiddenQuestIDs and s.hiddenQuestIDs[q]) and exactHeldDeparture(Q,q) then
                local paid=read(Q.IsQuestFlaggedCompleted,q)
                if paid==false or paid==true and read(Q.IsRepeatableQuest,q)==false
                    and read(Q.IsQuestReplayable,q)~=true then
                    if w:RefreshJourneyEvidence(s.level,stamp) then
                        rosterExchange=nil
                        w.OnJourneyViewChanged()
                        return true
                    end
                end
            end
        end
    end
    local function settledLocalRosterDeparture(s,Q)
        local localHeld=s.levelingLocalHeldPhases or {}
        local useful=false
        for q in pairs(s.listedQuestIDs) do
            if id(q) and not (s.hiddenQuestIDs and s.hiddenQuestIDs[q]) and exactHeldDeparture(Q,q) then
                local paid=read(Q.IsQuestFlaggedCompleted,q)
                -- A disappearing row is neither a turn-in receipt nor
                -- permission to count an old marker as a fresh pickup.
                if not ordinary(paid) or type(paid)~="boolean" then return nil end
                useful=useful or localHeld[q]~=nil
            end
        end
        return useful
    end
    function frame:RefreshSettledLevelingRoster()
        local scope=self:GetLevelingColdScope()
        if not scope then rosterExchange=nil;return end
        if w:HasQueuedGuideCensus() then return end
        local s,Q=w.result,C_QuestLog
        local seen=s and s.listedQuestCount
        if not (Q and s and prospectCensus==s and logCount(seen) and seen<=50
            and type(s.listedQuestIDs)=="table") then return end
        local entries,count=read(Q.GetNumQuestLogEntries)
        if not (logCount(entries) and logCount(count) and entries<=128 and count<=50 and count<=entries) then return end
        if count==seen then
            rosterWitness=nil
            return verifySettledLevelingExchange(scope,s,Q,entries)
        end
        rosterExchange=nil -- ordinary count-change proof owns this path
        local watch=rosterWitness
        if watch and watch.stamp==s.levelingOfferIdentity and watch.scope==scope and watch.count==count
            and watch.left<=0 then return end
        local current=autoProspectSnapshot(w)
        local stamp=current and current.levelingOfferIdentity
        if not stamp then return end
        if not watch or watch.stamp~=stamp or watch.scope~=scope or watch.count~=count then
            watch={stamp=stamp,scope=scope,count=count,left=3};rosterWitness=watch
        end
        if watch.left<=0 then return end
        if watch.delay then
            watch.delay=watch.delay-1
            if watch.delay>0 then return end
            watch.delay=nil
        end
        watch.left=watch.left-1
        if watch.left==1 then watch.delay=3 end
        local changed
        if count<seen then
            local departure=settledLocalRosterDeparture(s,Q)
            changed=departure==true or departure==false and w:HasJourneyCapacityOpened()
        else
            changed=w:HasFreshLevelingPickupPhaseInput(s,Q,true) or changedLowerForecastRow(s,Q,entries)
                or not (prospectRank and prospectRank[1] and prospectRank[1].preferredCount>0)
                    and w:HasJourneyNewHeldEvidence()
        end
        if not changed then return end
        if w:RefreshJourneyEvidence(s.level,stamp) then
            rosterWitness=nil
            w.OnJourneyViewChanged()
            return true
        end
    end
    -- BAG_UPDATE_DELAYED may be queued behind an explicit Leveling or
    -- Compare click. Reuse the current scoped offer census and re-sort
    -- only the already-watched carried quantities, not the quest log.
    function frame:RefreshCarriedForecastForVisit()
        local s=autoProspectSnapshot(w)
        if s and w:IsShown() and prospectCensus==s and read(AT.CheckLevelingMaterialChange,s)==true then
            prospectCensus=nil
            return true
        end
    end
    function frame:RefreshLocalMaterialApproaches()
        local a=self.prospectApproachArea
        local s,Q
        if a and prospectCensus==w.result and w:IsShown() and self:IsShown()
            and areaPicker:IsShown() and self.areaMode=="leveling"
            and not desk.reading and not areaChoice and not nextAreaPreviewRecord
            and not (areaPicker.expeditionFollow and areaPicker.expeditionFollow:HasAcceptedIntent())
            and not (planBoard and (planBoard.preview or planBoard.bagOnly or planBoard.payoutReview
                or planBoard.stepAnchor or planBoard.dungeonChoice or planBoard.reviewChange)) then
            s,Q=autoProspectSnapshot(w)
        end
        if not (s and s.currentMap==a.map) then return end
        if AT.RefreshLevelingMaterialOrder(a,s,Q) then
            if desk.area==a then desk.plan=nil end
            if self.activityCache then self.activityCache.outdoors=nil end
            return true
        end
    end
    function frame:InvalidateLevelingMaterialProspects()
        prospectCensus=nil
    end
    frame.InvalidateLevelingPartyProspects=frame.InvalidateLevelingMaterialProspects
    function frame:RefreshProspectAffordability()
        if not (w:IsShown() and self:IsShown() and areaPicker:IsShown() and w.result==prospectCensus
            and (self.areaMode=="leveling" or self.areaMode=="topZones")
            and read(AT.LevelingForecastFeesChanged,w.result)==true) then return end
        prospectCensus=nil
        self:Update()
        return true
    end
    local function updateAreas()
        frame.mainOutdoorDungeonWatch=nil
        if emptyPane then
            emptyPane.finalMarkerApproach=nil
            emptyPane:Hide();emptyPane.chapter,emptyPane.autoPrep,emptyPane.autoBag=nil,nil,nil;emptyPane.resume:Hide()
            emptyPane.nearbyPickup=nil
            if emptyPane.compare then emptyPane.compare:Hide() end
            if emptyPane.exteriorPrep then emptyPane.exteriorPrep.proof=nil;emptyPane.exteriorPrep:Hide() end
        end
        frame.exteriorPrepPoints,frame.exteriorPrepCensus,frame.nearbyExteriorPrep=nil,nil,nil
        comparison:Hide()
        for _,row in ipairs(list) do
            row.compareRule:Hide()
            row.catalogFollowups:Hide();row.catalogUnknown:Hide()
            for j=2,#headings do row.comparison[j]:Hide() end
        end
        local level=w.result and w.result.level
        local knownLevel=id(level) and level<=60
        local knownLocation=w.result and id(w.result.currentMap)
        local capped=knownLevel and level==60
        local heldPreview=knownLevel and nextAreaPreviewSteps~=nil and frame.areaMode~="topZones" and areaChoice and (capped or areaChoice.heldOnly)
        if not knownLevel or capped and not heldPreview then areaChoice,areaPage=nil,1 end
        if nextAreaPreviewRecord and (not current or nextAreaPreviewRecord~=current.record) then
            nextAreaPreviewRecord,nextAreaPreviewSteps,areaChoice,areaPage=nil,nil,nil,1
        end
        local top=frame.areaMode=="topZones"
        local planner=frame.areaMode=="leveling"
        frame.mainTurnIn=planner and frame:ReadMainTurnIn() or nil
        local follow=areaPicker.expeditionFollow
        -- Capture ownership before the normal empty renderer clears
        -- transient chart controls. A paused outdoor Follow stays in charge.
        local manualJourney=planner and (areaChoice or nextAreaPreviewRecord
            or desk and (desk.chosen or desk.chapterRun or desk.preview or desk.roadbook or desk.followHere)
            or follow and follow:HasAcceptedIntent()) or nil
        frame.dungeonManualOwner=manualJourney or planner and planBoard and planBoard:IsShown() or nil
        local prospectView=planner or top
        if frame.areaScope then
            frame.areaScope:SetShown(dungeon==true and not prospectView)
            frame.areaScope.caption:SetText(top and "All areas" or "Zones only")
        end
        local areas,topZones
        if prospectView then
            if prospectCensus~=w.result or not prospectAreas then
                prospectCensus=w.result
                prospectAreas,prospectRank,frame.prospectApproachArea=AT.BuildLevelingProspects(w.result)
                frame:ApplyDirectRankOrder(w.result,prospectRank)
                frame.directRankReadAt=read(GetTime)
                frame.localOffersPending=frame:ReconcileLocalOfferRead(w.result,prospectRank)
            else
                frame:RefreshNextLevelForecast()
                if planner then frame:RefreshLocalMaterialApproaches() end
            end
            local observedOrder=frame:ReadDirectRankOrder(w.result)
            frame.directRankLead=observedOrder and observedOrder[1] or nil
            areas,topZones=prospectAreas,observedOrder or prospectRank
        else
            frame.directRankLead,frame.directRankOrder=nil,nil
            areas=bestAreas(w,dungeon,heldPreview and areaChoice or nil,
                nextAreaPreviewRecord and nextAreaPreviewRecord.skipped,heldPreview and "held" or nil)
        end
        local recordedOnly
        local selected,rank,chapterReview,scoutRecovery,retainedOfferVerified
        if planner then
            -- A chart being browsed is never evidence of where the player is.
            -- Keep verified areas accessible in Top 10 while location loads.
            if desk then
                if knownLocation then selected,rank,scoutRecovery,retainedOfferVerified=desk:Choice(topZones,areas) end
                if not retainedOfferVerified then chapterReview=desk:ChapterReview(areas) end
                if chapterReview then selected,rank=nil,nil end
            elseif knownLocation then selected=topZones[1] end
        elseif areaChoice then
            for _,a in ipairs(areas) do if a.id==areaChoice.id and a.kind==areaChoice.kind then selected=a;break end end
            selected=selected or {id=areaChoice.id,map=areaChoice.map,name=areaChoice.name,kind=areaChoice.kind,
                lo=areaChoice.lo,hi=areaChoice.hi,rows={},blocked={},heldOnly=heldPreview,prospects=prospectView}
        end
        areaBack:SetShown(not planner)
        local canPlan
        if not dynamic and (nextAreaPreviewRecord or not current) and selected and selected.map==location(w.result) then
            local map,_,ids=inputs(nil)
            canPlan=arrivalMatch(selected,nextAreaPreviewRecord,map,ids,nextAreaPreviewSteps,areaChoice.pickupQuest)
        end
        areaPicker.planHereOwner=canPlan and characterKey() or nil
        planHere:SetShown(areaPicker.planHereOwner~=nil)
        focusedArea=selected
        frame.levelingProspectAreas=planner and areas or nil
        frame.activityBestArea=planner and topZones and topZones[1] or nil
        frame.activityBoardZones=planner and topZones or nil
        -- In empty Auto, reuse a verified current local hand-in rather
        -- than requiring an outdoor plan just to open its Review. The
        -- Compare overlay does not own or change the underlying choice.
        frame.emptyReadyReview=planner and knownLevel and knownLocation and not capped and desk
            and not (selected or manualJourney or chapterReview or desk.focusStamp or desk.reading
                or desk.autoOpenPickup or desk.legChoice or scoutRecovery=="full")
            and frame:AllowsMainDungeonReview() and w.result or nil
        if planner then frame:RefreshLevelingActivity()
        else frame.activityDecision,frame.activityCache=nil,nil end
        -- The outdoor offer catalog can stay populated while inside a
        -- dungeon. Prefer only an exact active or ready current-visit action in
        -- Auto, never cancel a chosen trip or change the Top 10 ranking.
        local visitWork,visitFees,visitChecked
        if planner and knownLevel and not capped and not frame.dungeonManualOwner and not chapterReview and desk
            and not (desk.focusStamp or desk.reading)
            and read(IsInInstance)==true and read(AT.GetLevelGuideCurrentDungeonVisit,w.result) then
            visitWork,visitFees=read(AT.GetLevelGuideCurrentDungeonOpenHandIn,w.result)
            -- The player has already opened an exact Accept dialog on
            -- this floor. Keep that action ahead of a separate active
            -- objective, without losing the objective after the dialog.
            -- A directly open hand-in still takes priority; a saved
            -- opt-out or an owned outdoor view is never replaced.
            if not visitWork and frame.activityContextForBoard
                and frame.activityContextForBoard.aboveBandDungeonPrep~=false then
                visitWork=read(AT.GetLevelGuideCurrentDungeonOffer,w.result)
            end
            if not visitWork then
                -- A current dungeon task does not need an outdoor rival to
                -- take priority. Without one, a remote dungeon preview must
                -- not hide verified work on the floor the player is visiting.
                visitChecked=true
                local ready,fees=read(AT.GetLevelGuideCurrentDungeonReadyWork,w.result)
                visitWork=ready or read(AT.GetLevelGuideCurrentPartyWork,w.result,true)
                if fees then
                    visitFees=visitFees or {}
                    for cost,affordable in pairs(fees) do visitFees[cost]=affordable end
                end
                if not visitWork then
                    local nextWork,exitFees=read(AT.GetLevelGuideCurrentDungeonExitWork,w.result)
                    visitWork=nextWork
                    if exitFees then
                        visitFees=visitFees or {}
                        for cost,affordable in pairs(exitFees) do visitFees[cost]=affordable end
                    end
                end
            end
            if visitWork then selected,rank,focusedArea=nil,nil,nil end
        end
        local foregroundDungeon=emptyPane and emptyPane.compare and planner and knownLocation and not capped
            and selected and not (chapterReview or visitWork or frame.dungeonManualOwner)
            and frame:ReadForegroundDungeonAccept(selected)
        local autoNext=foregroundDungeon or emptyPane and emptyPane.compare and planner and knownLocation and not capped
            and scoutRecovery~="full" and frame:PrimaryRecoveryAction(areas,chapterReview)
        local automaticPayout=selected and not (chapterReview or visitWork or foregroundDungeon) and frame:AutomaticLevelingPayout()
        local nearbyFinish=planner and selected and not (autoNext or visitWork or automaticPayout or chapterReview)
            and desk and not (desk.autoOpenPickup or desk.focusStamp or desk.reading)
            and frame:CanPauseOffChartLevelingPlan(selected,true)
            and frame.activityDecision and frame.activityDecision.nearbyFinish
        local afterRun=planner and selected and selected.map~=w.result.currentMap and not selected.here
            and not (autoNext or visitWork or automaticPayout or nearbyFinish or chapterReview or frame.dungeonManualOwner)
            and desk and not (desk.autoOpenPickup or desk.focusStamp or desk.reading)
            and frame.activityDecision and (frame.activityDecision.afterRun
                or frame:CanPauseOffChartLevelingPlan(selected) and frame.activityDecision.nearbyDungeonHandIn)
        local finalObjective
        if planner and selected and selected.map~=w.result.currentMap and not selected.here
            and not (autoNext or visitWork or automaticPayout or nearbyFinish or afterRun or chapterReview
                or frame.dungeonManualOwner or desk and desk.autoOpenPickup)
            and frame:GetLevelingColdScope() then
            local first=selected.rows[1]
            local source=first and selected.sources[first.id]
            local function opened(f) return f and (read(f.IsVisible,f)==true or read(f.IsShown,f)==true) end
            -- A cross-chart plan may actually start here, and the NPC
            -- dialog the player is already using owns that action.
            if source and id(source.offerMap) and source.offerMap~=w.result.currentMap
                and not opened(_G.QuestFrame) and not opened(_G.GossipFrame) then
                finalObjective=emptyPane:ReadFinalNearbyObjective()
            end
        end
        if autoNext or automaticPayout or nearbyFinish or afterRun or finalObjective then selected,rank,focusedArea=nil,nil,nil end
        local exteriorScene
        if planner and knownLocation and not capped and not (chapterReview or visitWork or autoNext or automaticPayout
            or nearbyFinish or afterRun or finalObjective or frame.mainTurnIn) then
            exteriorScene=currentExteriorPrepScope(w.result)
            if exteriorScene and (not selected or selected.map~=exteriorScene and not selected.here) then
                local points=read(AT.GetLevelGuideExteriorPrepCandidates,w.result)
                frame.exteriorPrepPoints,frame.exteriorPrepCensus=points,points and w.result or nil
                frame.nearbyExteriorPrep=frame:NearestExteriorPrep(points,exteriorScene)
            end
        end
        if desk then
            desk.explore:SetShown(not not (top and knownLocation and selected and #selected.rows>0))
            if desk.explore:IsShown() then desk.mapOwner,desk.mapCharacter=AT.char,characterKey() end
            areaTitle:SetWidth(math.max(200,canvas:GetWidth()-290));areaTitle:SetWordWrap(false)
        end
        if desk and planner and selected then
            -- The selected Atlas returns before the Top 10 controls below.
            -- Do not carry a preview-only footer or its mode into Leveling.
            if areaPicker.frontierToggle then
                areaPicker.frontierMode,areaPicker.frontierCache,areaPicker.frontierRows=nil,nil,nil
                areaPicker.frontierToggle:Hide()
            end
            for _,row in ipairs(list) do row:Hide();row.item=nil;row.area=nil end
            for _,o in ipairs({areaTitle,areaHint,areaProgress,chooseAreas,browseArea,pageBack,pageNext,areaPicker.leadToggle}) do o:Hide() end
            desk:Paint(selected,topZones,rank,areaNotice,exteriorScene)
            if areaPicker.expeditionFollow then areaPicker.expeditionFollow:Render() end
            frame:RefreshPlanBoard()
            return
        end
        if desk then desk:Hide();desk:Reset(top or planner and (not knownLocation or desk.chapterRun~=nil)) end
        if planner then frame:RefreshPlanBoard()
        elseif planBoard and planBoard:IsShown() then planBoard:Close() end
        if areaPicker.expeditionFollow then areaPicker.expeditionFollow:Render() end
        areaTitle:Show();areaHint:Show()
        local output={}
        local comparisonRanks,groupComparisons,catalogRanks,catalogByArea
        local recordedPreview=selected and recordedOnly and #selected.rows==0 and #selected.blocked==0
        local leadButton=areaPicker.leadToggle
        local canBrowseLeads=leadButton and selected and not capped and not selected.heldOnly
            and not prospectView and selected.kind=="zone" and #selected.rows>0 and #(selected.recorded or {})>0
            and id(questlogSlots(C_QuestLog,w.result))
        local leadMode=areaPicker.leadMode
        local showLeads=canBrowseLeads and leadMode and leadMode.choice==areaChoice and leadMode.owner==characterKey()
        if not showLeads and leadMode then areaPicker.leadMode=nil;areaPage=1 end
        frame:UpdateAreaProgress(true)
        if leadButton then
            leadButton:SetShown(not not canBrowseLeads)
            leadButton.caption:SetText(showLeads and "Quest steps" or "Recorded starts")
        end
        if areaPicker.frontierToggle then
            if top and selected and areaChoice and not recordedOnly and AT.GetLevelingTop10FrontierSide(selected,w.result) then
                if not areaPicker.frontierCache or areaPicker.frontierCache.snapshot~=w.result then
                    areaPicker.frontierCache={snapshot=w.result,rows=AT.ReadLevelingTop10LockedFrontier(selected,w.result)}
                end
                if areaPicker.frontierMode~=characterKey() then areaPicker.frontierMode=nil end
            else areaPicker.frontierCache,areaPicker.frontierMode=nil,nil end
            areaPicker.frontierRows=areaPicker.frontierCache and areaPicker.frontierCache.rows
            local locked=areaPicker.frontierRows and #areaPicker.frontierRows or 0
            if locked==0 then areaPicker.frontierMode=nil end
            areaPicker.frontierToggle:SetShown(locked>0)
            if locked>0 then
                areaPicker.frontierToggle.caption:SetText(areaPicker.frontierMode and "Back to offers" or ("Locked (%d)"):format(locked))
            end
        end
        if selected then
            if areaPicker.frontierMode then output=areaPicker.frontierRows
            elseif not showLeads then
                local needsBags=top and (selected.materialChecks or 0)>0
                if needsBags then
                    for _,q in ipairs(selected.rows) do if q.actionable then output[#output+1]=q end end
                    for _,q in ipairs(selected.blocked) do if q.action=="materials_check" then output[#output+1]=q end end
                end
                for _,q in ipairs(selected.rows) do
                    if (not needsBags or not q.actionable)
                        and (not top or q.action~="investigate" or AT.GetLevelingTop10CatalogQuest(selected,q)) then
                        output[#output+1]=q
                    end
                end
                for _,q in ipairs(selected.blocked) do
                    if not needsBags or q.action~="materials_check" then output[#output+1]=q end
                end
            end
            if recordedPreview or showLeads then
                for _,q in ipairs(selected.recorded or {}) do output[#output+1]=q end
            end
        elseif top and not selected and not recordedOnly and knownLevel and not capped then
            comparisonRanks,catalogRanks={},{}
            -- Native offers keep their own priority. Separate catalog
            -- reference order cannot change Auto, Compare Plans or Follow.
            for _,a in ipairs(topZones) do
                if a.confirmed>(a.pickupZero or 0) and not AT.LevelingPartyDeferredArea(a) then
                    output[#output+1]=a;comparisonRanks[a.id]=#output
                end
            end
            local catalog
            catalog,catalogByArea=comparison:CatalogOrder(areas,level)
            local other,materials={},{}
            for _,a in ipairs(areas) do
                if not comparisonRanks[a.id] then
                    if (a.materialChecks or 0)>0 then materials[#materials+1]=a
                    elseif catalogByArea[a.id].starts==0
                        and (a.confirmed<=(a.pickupZero or 0) or AT.LevelingPartyDeferredArea(a)) then other[#other+1]=a end
                end
            end
            table.sort(materials,function(a,b)
                if a.here~=b.here then return a.here end
                if a.name~=b.name then return a.name<b.name end
                return a.id<b.id
            end)
            for _,a in ipairs(materials) do
                if #output>=10 then break end
                output[#output+1]=a
            end
            for i,a in ipairs(catalog) do
                if #output>=10 then break end
                output[#output+1]=a;catalogRanks[a.id]=i
            end
            local function gap(a)
                if id(a.lo) and id(a.hi) then return math.max(0,a.lo-level,level-a.hi) end
                return math.huge
            end
            table.sort(other,function(a,b)
                local g,h=not not AT.LevelingPartyDeferredArea(a),not not AT.LevelingPartyDeferredArea(b)
                if g~=h then return g end
                if a.here~=b.here then return a.here end
                local x,y=gap(a),gap(b)
                if x~=y then return x<y end
                if a.name~=b.name then return a.name<b.name end
                return a.id<b.id
            end)
            for _,a in ipairs(other) do
                if #output>=10 then break end
                output[#output+1]=a
                if AT.LevelingPartyDeferredArea(a) then groupComparisons=true end
            end
        elseif not automaticPayout and not nearbyFinish and not afterRun and not finalObjective and not visitWork and not chapterReview and not autoNext
            and not scoutRecovery and (not planner or knownLocation) then
            output=recordedOnly or topZones or areas
        end
        areaTitle:SetText(planner and (selected and ("Level next: "..selected.name)
                or "Level Guide  /  "..(safeTitle(w.result and w.result.currentPlaceName) or "Locating player..."))
            or showLeads and ("Recorded starts: "..selected.name)
            or areaPicker.frontierMode and "Locked follow-ups"
            or selected and ("Preview: "..selected.name) or recordedOnly and "Recorded starts to check"
            or (comparisonRanks and not next(comparisonRanks) and not next(catalogRanks) and #output>0 and "Zone previews / No ranked leveling plans"
                or top and "Top 10 leveling zones" or "Best areas to level"))
        local first=planner and selected and selected.rows[1]
        local localStart=first and (not first.crossChartWork and selected.here or first.crossChartWork
            and selected.sources[first.id].offerMap==w.result.currentMap)
        local firstStep=first and ((localStart and "Start here: " or "Travel to "..(first.offerPlaceName or selected.name).."  |  ")
            ..(first.actionable and "Pick up " or "Check for ")..first.name
            ..(first.giver and (" at "..first.giver) or ""))
        local capacity=first and questlogSlots(C_QuestLog,w.result)
        areaHint:SetWidth(math.max(220,canvas:GetWidth()-(planner and 35 or 118)))
        areaHint:SetWordWrap(false)
        local contextHint=prospectView and (not knownLevel and "Waiting for your character level. Recommendations will resume when the game reports it."
            or capped and "Level cap reached. Open Dungeons for dungeon quests."
            or not knownLocation and (planner and "Your current location is unavailable. Preview known areas in Top 10 Zones."
                or "Current location unavailable. Catalog choices still use your level and quest history.")
            or top and not selected and (frame.localOffersPending or w.result.localStarterUnreadable)
                and "Waiting for local offers. Catalog numbers are references, not current offers."
            or not selected and #output==0 and (not w.result.historyLoaded
                and "No eligible quest starts verified. Full quest history is unavailable."
                or "No eligible quest starts are confirmed for this character right now."))
        areaHint:SetText(areaPicker.frontierMode and "Finish the listed hand-ins first. Not included in the totals below."
            or top and not selected and frame.directRankLead and "* Last observed order. The game is rechecking quest XP."
            or contextHint or areaNotice or firstStep and (capacity==0 and "Free a quest slot first.  |  " or "")..firstStep
            or comparisonRanks and #output>0 and (questlogSlots(C_QuestLog,w.result)==0
                    and "Quest log full. Plan ahead; catalog starts and XP are not confirmed."
                or next(catalogRanks) and "# = live plans  /  ~ = catalog checks. Paid chapter contacts first, then level fit."
                or not next(comparisonRanks) and groupComparisons
                    and "Confirmed group offers are shown without a rank for this party choice."
                or "Plan totals use your party choice. Preview other offers. Active and completed quests are excluded.")
            or top and not selected and (w.result.historyLoaded and
                "Completed and active quests excluded. Scouts are unconfirmed."
                or "History incomplete. Only confirmed offers count as available.")
            or selected and selected.prospects and "New quests only. Recorded starts are estimates until the game confirms the offer."
            or showLeads and "Unconfirmed NPC offers. These do not count toward quest XP."
            or recordedOnly and "No verified leveling steps. Check these NPCs to confirm their offers."
            or top and not selected and not capped and #output>0 and
            ("Level %d  |  Ranked by quest XP, verified steps, effort, and level fit."):format(w.result.level)
            or availabilityHint(areas,selected,capped))
        if emptyPane and prospectView and not selected and #output==0 then
            areaTitle:Hide();areaHint:Hide();areaProgress:Hide();areaBack:SetShown(top)
            -- Keep the wider Top 10 back control and pane outside one another.
            if top then areaBack:Hide() end
            emptyPane:Paint(knownLevel,knownLocation,capped,#topZones>0)
            if top and knownLevel and knownLocation and not capped and w.result.localStarterUnreadable then
                emptyPane:PaintLocalOfferWait(false)
            end
            local live=planner and knownLocation and not capped and frame.activityDecision
            local bag=autoNext and autoNext.kind=="bag" and autoNext or live and live.bags and live.bags[1]
            local dungeonPlan=live and nextDungeonAlternatives(live)
            local held=live and live.heldDungeons and live.heldDungeons[1]
            local payout=live and live.payout
            local gate=live and not autoNext and scoutRecovery~="full"
                and desk and not (desk.chosen or desk.chapterRun or desk.preview or desk.roadbook or desk.followHere)
                and emptyPane.GetGate(w.result,areas,live)
            local freeReview=live and not (chapterReview or autoNext or payout or bag or gate or frame.dungeonManualOwner)
            local heldReview=freeReview and held and not (dungeonPlan and dungeonPlan.disposition=="actionable")
            local canReviewDungeon=freeReview and not dungeonPlan
            local pickup=freeReview and (not dungeonPlan or dungeonPlan.disposition~="actionable")
                and frame.activityContextForBoard and frame.activityContextForBoard.aboveBandDungeonPrep~=false
                and read(AT.GetLevelGuideCurrentDungeonOffer,w.result)
            local handin,fees
            if not (visitWork or visitChecked) and (canReviewDungeon or pickup) then
                handin,fees=read(AT.GetLevelGuideCurrentDungeonReadyWork,w.result)
            end
            local personal=not (visitWork or visitChecked or handin or pickup) and canReviewDungeon
                and read(AT.GetLevelGuideCurrentPartyWork,w.result,true)
            local exterior,exteriorFees
            if freeReview and not (visitWork or visitChecked or handin or pickup or personal) then
                exterior,exteriorFees=read(AT.GetLevelGuideCurrentDungeonExitWork,w.result)
            end
            emptyPane.dungeonFees=visitFees or fees or exteriorFees
            if exteriorFees and emptyPane.dungeonFees~=exteriorFees then
                for cost,affordable in pairs(exteriorFees) do emptyPane.dungeonFees[cost]=affordable end
            end
            local partyWork=visitWork or handin or pickup or personal or exterior
            local outdoorWork,stalledWork,reputationWork
            if planner and knownLevel and knownLocation and not capped
                and not (chapterReview or autoNext or payout or bag or frame.dungeonManualOwner or partyWork) then
                outdoorWork,stalledWork,reputationWork=emptyPane:ReadCurrentWork()
            end
            if chapterReview then
                emptyPane:PaintChapter(chapterReview,#topZones>0)
            elseif partyWork then
                emptyPane:PaintCurrentPartyWork(partyWork)
            elseif autoNext and autoNext.kind=="dungeon" then
                local p,step=autoNext,autoNext.steps[1]
                emptyPane.autoPrep=p
                emptyPane.tag:SetText("NEXT ACTION / DUNGEON PREP")
                emptyPane.title:SetText("Dungeon quest pickup")
                emptyPane.summary:SetText(step.title)
                local xp=p.evidence.reportedXP
                emptyPane.next:SetText((xp>0 and (rewardNumber(xp).." XP after hand-in. ")
                    or p.token.inPerson and p.evidence.reportedZeroRewards==1 and "Game reports no XP for this quest. "
                    or "Quest XP not confirmed. ")
                    ..(p.readiness.prepAboveBand and "Above the run's usual level range. "
                        or p.readiness.prepBelowBand and "Below the run's usual level range. " or "")
                    .."Party, entry and travel not verified.")
                if foregroundDungeon then
                    emptyPane.tag:SetText("OFFER OPEN / DUNGEON QUEST")
                    emptyPane.title:SetText("Accept the open quest in WoW")
                    emptyPane.next:SetText(("%s reported XP after completion. Party, entry and travel are not verified.")
                        :format(rewardNumber(xp)))
                    emptyPane.compare.caption:SetText("Compare plans")
                elseif not emptyPane:PaintDungeonPickupPoint(p,step) then
                    emptyPane.compare.caption:SetText("Review pickup")
                end
                emptyPane.compare:Show()
            elseif payout and emptyPane.compare then
                emptyPane:PaintLevelingPayout(payout,automaticPayout and #topZones>0)
            elseif nearbyFinish then
                emptyPane:PaintNearbyFinish(nearbyFinish,areas)
            elseif afterRun and emptyPane.compare then
                emptyPane:PaintAfterRunHandIn(afterRun,afterRun~=frame.activityDecision.afterRun)
            elseif finalObjective then
                emptyPane:PaintFinalNearbyObjective(finalObjective,areas)
            elseif frame.nearbyExteriorPrep and not (outdoorWork or stalledWork or reputationWork
                or chapterReview or autoNext or payout or bag or gate
                or dungeonPlan and dungeonPlan.disposition=="actionable")
                and not (frame.activityBestArea and frame.activityBestArea.confirmed>0) then
                emptyPane:PaintExteriorPrep(frame.nearbyExteriorPrep)
            elseif stalledWork and not (outdoorWork or gate or heldReview or dungeonPlan or scoutRecovery=="full"
                or scoutRecovery=="local_unreadable" or scoutRecovery=="group_deferred") then
                emptyPane:PaintStalledWork(stalledWork)
            elseif reputationWork and not (outdoorWork or gate or heldReview or dungeonPlan or scoutRecovery=="full"
                or scoutRecovery=="local_unreadable" or scoutRecovery=="group_deferred") then
                emptyPane:PaintReputationWork(reputationWork)
            elseif live and frame.emptyReadyReview==w.result and live.nearbyDungeonHandIn and emptyPane.compare
                and not (gate or outdoorWork or stalledWork or reputationWork or heldReview or bag
                    or frame.nearbyExteriorPrep or dungeonPlan and dungeonPlan.disposition=="actionable") then
                emptyPane:PaintAfterRunHandIn(live.nearbyDungeonHandIn,true)
                emptyPane.action:SetShown(#topZones>0)
            elseif gate or outdoorWork or scoutRecovery and not (autoNext or heldReview) then
                local fallback=emptyPane:PaintScoutRecovery(scoutRecovery or "scout",#areas>0,areas,gate,outdoorWork)
                local waiting=scoutRecovery=="local_unreadable"
                local plan
                if waiting and not (gate or outdoorWork or frame.dungeonManualOwner) then
                    plan=frame:ReadKnownRemotePlan()
                    if plan then emptyPane:PaintKnownRemotePlan(plan) end
                end
                if fallback and not (plan or gate or outdoorWork or frame.dungeonManualOwner or bag
                    or dungeonPlan and dungeonPlan.disposition=="actionable") then
                    local catalog=comparison:CatalogJourney(areas,w.result)
                    if catalog then emptyPane:PaintCatalogJourney(catalog,waiting) end
                end
            elseif bag and emptyPane.compare and (bag==autoNext or not dungeonPlan) then
                local ready=bag.disposition=="actionable"
                if bag==autoNext then
                    emptyPane.autoBag=bag
                    emptyPane.tag:SetText("NEXT ACTION / BAG QUEST")
                end
                emptyPane.title:SetText(ready and "Quest starter in your bags" or "Bag quest not ready")
                emptyPane.summary:SetText(ready and ("Open "..bag.steps[1].title.." in your bags to start "..bag.title..".")
                    or (bag.title.." can be started from an item in your bags."))
                if ready then emptyPane.next:SetText(bag.provenance.reward=="gated" and bag.blockers[1]
                    or "No travel is needed to open it. Complete the quest before collecting XP.")
                else emptyPane.next:SetText(bag.blockers[#bag.blockers] or "Quest availability needs to be checked.") end
                emptyPane.compare.caption:SetText("Inspect bag quest")
                emptyPane.compare:Show()
            elseif heldReview and emptyPane.compare then
                emptyPane.title:SetText("Dungeon quests already in progress")
                emptyPane.summary:SetText("Review unfinished quests in "..held.title..". No new quest slots needed.")
                emptyPane.next:SetText("Party, entry, travel and a single run are not verified.")
                emptyPane.compare.caption:SetText("Review held quests")
                emptyPane.compare:Show()
            elseif dungeonPlan and emptyPane.compare then
                -- This is not an outdoor quest start. A dungeon quest
                -- plan can be assessed without claiming an instance route.
                emptyPane.title:SetText("Review dungeon quest plans")
                emptyPane.summary:SetText("Review quest information for "..dungeonPlan.title..". This is not a recommendation to enter.")
                emptyPane.next:SetText("Check the offer, party requirements and entrance before traveling.")
                emptyPane.compare.caption:SetText("Inspect plans")
                emptyPane.compare:Show()
            elseif planner and knownLocation and desk and desk.chapterRun then
                local ch=desk.chapterRun
                emptyPane.title:SetText(ch.waiting and "Waiting for the next chapter offer" or "Chapter selected")
                emptyPane.summary:SetText(ch.waiting and "The current step was handed in. The guide will update after the next giver confirms a matching offer."
                    or "Follow the selected step in your quest log. New quest suggestions are separate.")
                emptyPane.next:SetText("The guide won't pick up a quest, move you or change your map pin.")
            end
            if planner then emptyPane:PaintLatestAward(frame:FormatMainTurnIn(frame.mainTurnIn)) end
        end
        local comparing=top and not selected and not recordedOnly and #output>0
        comparison:SetShown(comparing)
        local xx,ww
        if comparing then xx,ww=compareColumns()
        elseif not (top or planner) then
            comparison.catalogAreas,comparison.catalogLevel,comparison.catalogOrder,comparison.catalogByArea=nil,nil,nil,nil
            comparison.catalogJourneySnapshot,comparison.catalogJourneyAreas,comparison.catalogJourneyPlan=nil,nil,nil
        end
        local frameHeight=canvas:GetHeight()-JOURNEY_TOP-JOURNEY_BOTTOM
        local available=frameHeight-AREA_FOOTER_INSET-AREA_BUTTON_HEIGHT-AREA_FOOTER_GAP-AREA_ROW_TOP-AREA_ROW_HEIGHT
        local slots=math.max(1,math.min(PAGE,1+math.floor(available/AREA_ROW_STRIDE)))
        if slots~=areaPageSize then
            areaPage=1+math.floor(((areaPage-1)*areaPageSize)/slots)
            areaPageSize=slots
        end
        local maxPage=math.max(1,math.ceil(#output/areaPageSize))
        areaPage=math.min(areaPage,maxPage)
        pageBack:SetShown(areaPage>1);pageNext:SetShown(areaPage<maxPage)
        chooseAreas:SetShown(selected~=nil and not planner);browseArea:SetShown(selected~=nil and not prospectView)
        for i,row in ipairs(list) do
            local item=i<=areaPageSize and output[(areaPage-1)*areaPageSize+i] or nil
            row.area=selected or item
            row.item=item
            row.chart,row.mapOwner,row.mapCharacter=nil,nil,nil
            row.browseOwner,row.browseCharacter=nil,nil
            row.map:Hide()
            row:EnableMouse(item~=nil and (item.action=="locked_followup" or item.action=="materials_check"))
            row:SetShown(item~=nil)
            if item then
                local ordinal=comparing and (comparisonRanks and comparisonRanks[item.id]
                    or not comparisonRanks and ((areaPage-1)*areaPageSize+i))
                local refRank=comparing and catalogRanks and catalogRanks[item.id]
                row.name:SetText((ordinal and (frame.directRankLead==item and ("%d*   "):format(ordinal)
                    or ("#%d   "):format(ordinal))
                    or refRank and ("~%d   "):format(refRank) or "")..(safeTitle(item.name) or "Unknown quest"))
                row.name:SetWidth(comparing and ww[1]-8 or math.max(200,canvas:GetWidth()-230))
                row.detail:SetWidth(comparing and ww[1]-8 or math.max(200,canvas:GetWidth()-230))
                row.preview:ClearAllPoints()
                row.preview:SetPoint("RIGHT",row,"RIGHT",comparing and 0 or -88,0)
                if comparing then
                    local count,reported,estimated,unknown,groups,zero=AT.GetLevelingPartyPlanEvidence(item)
                    local catalog=catalogByArea and catalogByArea[item.id]
                    local caption=not (id(item.lo) and id(item.hi)) and "" or ("Lv %d-%d"):format(item.lo,item.hi)
                    local unpayable,fees,materials=item.reputationStarts or 0,item.feeStarts or 0,item.materialChecks or 0
                    if not ordinal then
                        caption=(AT.LevelingPartyDeferredArea(item) and "Group offer"
                            or fees>0 and "Coins needed for XP" or unpayable>0 and "Rep. needed for XP"
                            or materials>0 and ("%d material %s"):format(materials,materials==1 and "check" or "checks")
                            or refRank and "Catalog check" or zero>0 and "Zero XP" or "Scout only")
                            ..(caption~="" and "  /  "..caption or "")
                    elseif groups>0 or unpayable>0 or fees>0 or materials>0 then
                        -- Put the exclusions first so the party count
                        -- survives the narrowest visible column.
                        local notes={}
                        if groups>0 then notes[#notes+1]=("%d group"):format(groups) end
                        if unpayable>0 then notes[#notes+1]=("%d need rep."):format(unpayable) end
                        if fees>0 then notes[#notes+1]=("%d need coins"):format(fees) end
                        if materials>0 then notes[#notes+1]=("%d need bag check"):format(materials) end
                        if caption~="" then notes[#notes+1]=caption end
                        caption=table.concat(notes," | ")
                    end
                    if count==0 and groups==0 and unpayable==0 and fees==0 and materials==0 and (item.projectedCount or 0)>0 then
                        caption=("%d recorded chapter %s"):format(item.projectedCount,item.projectedCount==1 and "check" or "checks")
                    end
                    row.detail:SetText(caption)
                    -- The tiers are not additive. Unknown catalog rewards
                    -- are not zero and a partial estimate is only a subtotal.
                    local hasCatalog=catalog and catalog.starts>0
                    local values={[2]=tostring(count),[3]=reported>0 and rewardNumber(reported) or "—",
                        [4]=estimated>0 and rewardNumber(estimated) or "—",[5]=count==0 and "—" or tostring(unknown),
                        [6]=hasCatalog and tostring(catalog.starts) or "—",
                        [7]=hasCatalog and (catalog.estimated>0 and ("~"..rewardNumber(catalog.estimated)) or "Unknown") or "—"}
                    for j=2,#headings do
                        local c=row.comparison[j]
                        column(c,row,xx[j],j>=6 and hasCatalog and 3 or 10,ww[j]-5,18)
                        c:SetText(values[j]);c:Show()
                    end
                    if hasCatalog then
                        if catalog.followups>0 then
                            column(row.catalogFollowups,row,xx[6],21,ww[6]-5,13)
                            row.catalogFollowups:SetText(catalog.followups.." follow-up");row.catalogFollowups:Show()
                        end
                        if catalog.unknown>0 then
                            column(row.catalogUnknown,row,xx[7],21,ww[7]-5,13)
                            row.catalogUnknown:SetText(catalog.unknown.." unknown");row.catalogUnknown:Show()
                        end
                    end
                    local last=#headings
                    column(row.compareRule,row,0,AREA_ROW_HEIGHT-1,xx[last]+ww[last]-3,1)
                    row.compareRule:Show();row.preview:Show();row.browse:Hide()
                elseif areaPicker.frontierMode then
                    row.name:SetText("|cffe6ba70Locked:|r "..item.name)
                    row.name:SetWidth(math.max(200,canvas:GetWidth()-56))
                    row.detail:SetWidth(math.max(200,canvas:GetWidth()-56))
                    row.detail:SetText(item.recordedDetail)
                    row.preview:Hide();row.browse:Hide()
                elseif selected and item.action=="materials_check" then
                    row.name:SetText("|cffe6ba70Check bags:|r "..item.name)
                    row.detail:SetText("Bags unreadable"
                        ..(item.xp and (" | "..rewardNumber(item.xp).." XP not counted") or " | XP not reported")
                        .." | Offer in "..item.offerPlaceName)
                    row.preview:Hide();row.browse:Hide()
                elseif selected then
                    local summaries={turn_in="Turn in",objective="Do objectives",pick_up="Pick up"}
                    local stage=item.action=="investigate" and item.giver and ("Check with "..item.giver) or summaries[item.action] or "Review"
                    local reason=item.blockedReason=="log_full" and " | Waiting for quest-log space"
                        or item.blockedReason=="capacity_unknown" and " | Quest-log space unknown"
                        or selected.prospects and not item.actionable and " | Offer unconfirmed"
                        or not item.actionable and " | Cannot verify action" or ""
                    local xp=selected.heldOnly and "" or item.dungeonXP=="split" and " | XP requires both dungeons"
                        or item.dungeonXP=="mixed" and " | XP requires work outside this dungeon"
                        or item.dungeonXP=="unknown" and " | Dungeon progress unverified"
                        or item.outdoorRewardDeferred and " | Reward not attributed here"
                        or item.xpConfidence=="verified" and (" | %d XP"):format(item.xp)
                        or item.xpConfidence=="estimate" and (" | %d %s"):format(item.xp,
                            selected.prospects and not item.actionable and "XP if offered" or "estimated XP")
                        or (item.actionable and " | XP unknown" or "")
                    local record=selected.sources and selected.sources[item.id]
                    local carried=record and record.quest.journeyCarriedStartItem
                    local source=carried and " | Starts from your bags" or item.offerPlaceName and (" | Starts in "..item.offerPlaceName) or ""
                    if item.action=="pick_up" and item.actionable and record and not carried then
                        -- The pickup chart can differ from the work area.
                        -- Name only the NPC witnessed on the selected
                        -- live pickup, never a catalog or alternate giver.
                        local q=record.quest
                        local offers=q.journeyOffers
                        local evidence=type(offers)=="table" and offers[record.offerPlaceID]
                        local actor
                        if evidence=="map_offer" then
                            local actors=q.journeyNativeOfferActors
                            if type(actors)=="table" then actor=safeTitle(actors[record.offerPlaceID]) end
                        elseif evidence=="gossip" or evidence=="greeting" or evidence=="detail" then
                            actor=safeTitle(q.journeyLiveOfferActor)
                        end
                        if actor and actor:find("%S") then stage="Accept from "..actor end
                    elseif item.action=="turn_in" and item.actionable and record and selected.kind=="zone" then
                        -- Best Areas may put the payout in a different area
                        -- from the work. Read the verified hand-in, not the
                        -- old objective or a similarly named NPC.
                        local chart,actor=read(AT.GetLevelGuideReadyHandoff,record.quest,selected.map,w.result,true)
                        actor=safeTitle(actor)
                        if id(chart) and chart==selected.map and actor and actor:find("%S") then
                            stage="Turn in to "..actor
                        end
                    end
                    local group=groupNotice(item.groupAdvice)
                    row.detail:SetText(item.recordedDetail or not selected.prospects and item.action=="investigate" and ("Check with "..item.giver.." | Offer unconfirmed")
                        or stage..source..(item.recordedPoint and " | "..item.recordedPoint or "")..reason
                            ..(group and (" | "..group) or "")..xp)
                    local track=selected.prospects and forecastTrack(selected,item)
                    local slots=track and questlogSlots(C_QuestLog,w.result)
                    row.browse.caption:SetText(track=="active" and "Tracking" or selected.prospects and "Track" or "Browse")
                    row.preview:Hide()
                    row.browse:SetShown(not not (record and not selected.prospects or track=="active" or slots and slots>0))
                    if record then row.browseOwner,row.browseCharacter=AT.char,characterKey() end
                    if item.actionable then row.chart=shownRankedMap(selected,item)
                    elseif selected.prospects and item.action=="investigate" then row.chart=selected.map end
                    if id(row.chart) then
                        row.mapOwner,row.mapCharacter=AT.char,characterKey()
                        row.map:Show()
                    end
                else
                    local detail={recordedOnly and ("%d recorded starts | Unconfirmed"):format(#item.recorded)
                        or (item.prospects and ("%d quest%s"):format(#item.rows,#item.rows==1 and "" or "s")
                            or ordinal and ("%d step%s"):format(#item.rows,#item.rows==1 and "" or "s") or ("%d steps"):format(#item.rows))}
                    if ordinal and id(item.lo) and id(item.hi) then detail[#detail+1]=("Levels %d-%d"):format(item.lo,item.hi) end
                    if item.confirmed>#item.rows then detail[#detail+1]=("%d waiting"):format(item.confirmed-#item.rows) end
                    if item.verified>0 then detail[#detail+1]=("%d XP"):format(item.verified) end
                    if item.prospects then
                        local grouped=item.preferredCount and item.confirmed-item.preferredCount or 0
                        if grouped>0 then detail[#detail+1]=("%d group %s"):format(grouped,grouped==1 and "advisory" or "advisories") end
                        if item.pickupEstimated>0 then detail[#detail+1]=("%d est. XP from offers"):format(item.pickupEstimated) end
                        if item.leadEstimated>0 then detail[#detail+1]=("%d XP if offered"):format(item.leadEstimated) end
                    elseif item.estimated>0 then detail[#detail+1]=("%d est. XP"):format(item.estimated) end
                    if item.unknownXP>0 then detail[#detail+1]=("%d XP unknown"):format(item.unknownXP) end
                    local deferred=(item.deferredDungeonXP or 0)+(item.deferredOutdoorXP or 0)
                    if deferred>0 then detail[#detail+1]=("%d reward%s deferred"):format(deferred,deferred==1 and "" or "s") end
                    local kinds={}
                    if item.prospects then
                        if item.starts>0 then kinds[#kinds+1]=("%d starts"):format(item.starts) end
                        if item.followups>0 then kinds[#kinds+1]=("%d unlocked follow-ups"):format(item.followups) end
                    end
                    if ordinal then
                        -- Counts come from the same eligible rows as the XP.
                        -- A held objective or payout is not a new pickup.
                        local c=item.counts
                        if c.turn_in>0 then kinds[#kinds+1]=("%d turn-in%s"):format(c.turn_in,c.turn_in==1 and "" or "s") end
                        if c.objective>0 then kinds[#kinds+1]=c.objective.." in progress" end
                        if c.pick_up>0 then kinds[#kinds+1]=c.pick_up.." to pick up" end
                    else
                        for _,kind in ipairs({"kill","collect","mixed","other"}) do
                            if item.mix[kind]>0 then kinds[#kinds+1]=item.mix[kind].." "..kind end
                        end
                        if item.counts.turn_in>0 then kinds[#kinds+1]=item.counts.turn_in.." turn-in" end
                    end
                    if #kinds>0 then detail[#detail+1]=table.concat(kinds," / ") end
                    if not recordedOnly and item.leads>0 then detail[#detail+1]=item.leads.." unconfirmed" end
                    row.detail:SetText(table.concat(detail," | "))
                    row.preview:Show();row.browse.caption:SetText("Browse");row.browse:SetShown(not prospectView)
                end
            end
        end
    end
    local adviceElapsed,fieldElapsed,locationElapsed=0,0,0
    local payoutElapsed=0
    frame:SetScript("OnUpdate",function(_,delta)
        local cache=frame.activityCache
        if w:IsShown() and frame:IsShown() and areaPicker:IsShown() and frame.areaMode=="leveling"
            and cache and cache.snapshot==w.result and type(cache.payoutSources)=="table" and #cache.payoutSources>0 then
            payoutElapsed=payoutElapsed+delta
            if payoutElapsed>=1 then
                payoutElapsed=0
                -- Reuse the known endpoint census while walking. No new map
                -- or route search when the player crosses the local threshold.
                local c=read(AT.ReadLevelingActivityContext,w.result)
                local visit=frame:RecentDungeonExterior()
                local canCheckNearby=frame:CanPauseOffChartLevelingPlan(frame.activityBestArea)
                    or frame.emptyReadyReview~=nil and frame.emptyReadyReview==w.result
                local nextPayout,nextFinish,ready=read(AT.ChooseLevelingPayout,w.result,c,cache.payoutSources,visit~=nil or canCheckNearby)
                local nextRun=frame:MatchAfterRunHandIn(ready,visit)
                local nextNearby=frame:MatchNearbyDungeonHandIn(ready,canCheckNearby)
                local old=frame.activityDecision
                local prior,priorRun,priorNearby=old and old.payout,old and old.afterRun,old and old.nearbyDungeonHandIn
                local outdoorChanged=frame:NearbyOutdoorFinishChanged(old and old.nearbyFinish,nextFinish)
                if (prior or nextPayout) and read(AT.SameLevelingPayout,prior,nextPayout)~=true
                    or (priorRun or nextRun) and read(AT.SameLevelingPayout,priorRun,nextRun,true)~=true
                    or (priorNearby or nextNearby) and read(AT.SameLevelingPayout,priorNearby,nextNearby,true)~=true
                    or outdoorChanged then
                    frame:Update();return
                end
            end
        else payoutElapsed=0 end
        if desk and areaPicker:IsShown() and w:IsShown() and frame:IsShown()
            and (frame.areaMode=="leveling" or frame.areaMode=="topZones") and AT.FollowLevelingLocation then
            locationElapsed=locationElapsed+delta
            if locationElapsed>=1 then
                locationElapsed=0
                if AT.FollowLevelingLocation(w) or frame:RefreshSettledLevelingRoster()
                    or frame:RefreshSettlingLevelingWork() then fieldElapsed=0;return end
                if frame:RefreshSettlingMainTurnIn() then return end
                if emptyPane and emptyPane:RefreshFinalMarkerApproach() then fieldElapsed=0;return end
                if frame:RefreshExteriorPrepApproach() then fieldElapsed=0;return end
                if frame.directRankOrder then
                    local _,changed=frame:ReadDirectRankOrder(w.result,true)
                    if changed then frame:Update();return end
                end
                if frame:RefreshNextLevelForecast(true) then frame:Update();return end
            end
        else locationElapsed=0 end
        if desk and areaPicker:IsShown() and frame.areaMode=="leveling" and w:IsShown() and frame:IsShown() then
            fieldElapsed=fieldElapsed+delta
            if fieldElapsed>=3 then
                fieldElapsed=0
                if frame:RefreshLocalMaterialApproaches() or frame:RefreshNextLevelForecast(false,true) then
                    frame:Update();return
                end
                local board=areaPicker.planBoard
                if board and board:IsShown() and not board.preview and not board.bagOnly
                    and frame.activityCache and frame.activityCache.snapshot==w.result then
                    local changed,carried=read(AT.LevelingPreparedApproachChanged,
                        frame.activityContextForBoard,frame.activityDecision,w.result)
                    if changed then
                        if carried and frame:RefreshCarriedForecastForVisit() then frame:Update();return end
                        -- Re-evaluate the open decision only. The longer Atlas
                        -- plan, manual choices, offer census and route stay put.
                        frame:RefreshLevelingActivity(true)
                        frame:RefreshPlanBoard()
                    end
                end
                desk:Moved()
                if areaPicker.expeditionFollow then areaPicker.expeditionFollow:Moved() end
            end
        end
        -- Distance to an already known payout changes without a quest, XP
        -- or zone event. Only repaint while that lightweight check can help.
        if dynamic and w:IsShown() and frame:IsShown() and not areaPicker:IsShown()
            and rankedCensus==w.result and w.result and id(w.result.level) and w.result.level<60
            and #(localPayouts or {})>0 then
            adviceElapsed=adviceElapsed+delta
            if adviceElapsed>=1 then
                adviceElapsed=0
                frame:UpdateLiveLevelAdvice()
            end
        else adviceElapsed=0 end
        if pickupMotion and w:IsShown() and frame:IsShown() and not areaPicker:IsShown()
            and not openedOffer and frame.nextStatus=="pick_up" and w.journeyStrategy=="quick" then
            pickupElapsed=(pickupElapsed or 0)+delta
            if pickupElapsed>=1 then
                pickupElapsed=0
                local from=pickupMotion
                if characterKey()==owner and location(w.result)==from.map then
                    local currentPos=currentRankingPosition(from.map)
                    if currentPos and ((from.x-currentPos.x)*from.w)^2+((from.y-currentPos.y)*from.h)^2>=50^2 then
                        -- Re-rank from the current census only after a
                        -- meaningful move. No new quest or route scan.
                        frame:Update()
                        return
                    end
                end
            end
        else pickupElapsed=0 end
        local proof=handoffMotion
        if not proof or not w:IsShown() or not frame:IsShown() or areaPicker:IsShown() or frame.readyPreview
            or (current and current.record)~=proof.record
            or current and not current.active or w.result~=proof.census then return end
        elapsed=elapsed+delta
        if elapsed<1 then return end
        elapsed=0
        if characterKey()~=proof.owner then return end
        local choice=nearestKnownHandoff(proof.items,proof.map)
        if (choice and choice.quest.id or false)~=proof.quest then
            -- Repaint the decision from the existing census. Walking must
            -- not perform new catalog, quest map, or route scans every tick.
            frame:Update()
        end
    end)
    function frame:DynamicDialoguePickup(by,offered)
        local _,placeID=location(w.result)
        local choice,actor
        for qid in pairs(offered) do
            local source=by[qid]
            if source and source.localAction and directLocalOffer(source.q,placeID)=="npc" then
                local q,kind,giver=verifiedLocalPreview(qid,by)
                if q and kind=="npc" and (not choice or (q.efficiency or 0)>(choice.efficiency or 0)
                    or (q.efficiency or 0)==(choice.efficiency or 0) and q.id<choice.id) then
                    choice,actor=q,giver
                end
            end
        end
        return choice,actor
    end
    function frame:Update()
        handoffMotion=nil
        local m,key,canSave=resolve()
        if frame.chart then frame.chart:SetShown(not areaPicker:IsShown()) end
        if areaPicker:IsShown() then updateAreas();return end
        local frameHeight=canvas:GetHeight()-JOURNEY_TOP-JOURNEY_BOTTOM
        local slots=math.max(1,math.min(PAGE,1+math.floor((frameHeight-JOURNEY_ROW_TOP-JOURNEY_ROW_HEIGHT)/JOURNEY_ROW_STRIDE)))
        if slots~=journeyPageSize then
            journeyPageSize=slots
            offset=1+slots*math.floor((offset-1)/slots)
        end
        local map,by,ids,hasLocal,outsideHeld,outsidePickup,outsideVerified,outsideObjective=inputs(current)
        local session=preview(m,key,map,ids)
        local obs,env=live(map,by,session,ids)
        local snap=session and read(m.Reconcile,session,obs,env)
        local count=snap and #snap.rows or 0
        -- The ready hand-in chooser can have more rows than the saved plan.
        -- Only clamp the shared page cursor once the displayed list is known.
        local summaryOffset=count>0 and offset>count and (1+journeyPageSize*math.floor((count-1)/journeyPageSize)) or offset
        local anchored=session and session.record.map
        local place=anchored and read(C_Map and C_Map.GetMapInfo,anchored)
        local name=type(place)=="table" and safeTitle(place.name)
        if not name and anchored then name="map "..anchored end
        local quantities=snap and snap.counts or {}
        overview:SetText(snap and ("%s: %s | %d turned in | %d skipped | Rows %d-%d of %d"):format(current and "Journey" or "Preview",name or "Current location",quantities.turned_in or 0,quantities.skipped or 0,summaryOffset,math.min(count,summaryOffset+journeyPageSize-1),count)
            or not id(map) and "Current area cannot be verified yet. Browse available areas."
            or ("%d confirmed local quests. Compare other zones below."):format(#ids))
        local nextQuest=snap and snap.nextQuest
        frame.nextQuest=nextQuest
        local nextStatus,nextState,nextDetail
        frame.nextRecord,frame.nextStatus=nil,nil
        for _,r in ipairs(snap and snap.rows or {}) do
            if r.id==nextQuest then
                nextStatus=stages[r.status]
                local q=by[r.id] and by[r.id].q
                frame.nextRecord,frame.nextStatus=q,r.status
                nextState=q and journeyHasDungeonWork(q,r.status) and read(AT.GetLevelGuideJourneyTrackState,q,r.status)
                -- Reuse the same evidence-aware instructions in the
                -- header and details, not the name of a recorded lead.
                nextDetail=q and safeTitle(read(AT.GetLevelGuideActionText,q))
                break
            end
        end
        local blocked=(quantities.dungeon_opt_in or 0)+(quantities.unknown or 0)+(quantities.ineligible or 0)
            +(quantities.prerequisite or 0)+(quantities.waiting_for_space or 0)+(quantities.capacity_unknown or 0)+(quantities.failed or 0)
        if blocked>0 then overview:SetText(overview:GetText()..(" | %d blocked or unverified"):format(blocked)) end
        local nextTitle=nextQuest and (by[nextQuest] and safeTitle(by[nextQuest].q.name) or safeTitle(read(C_QuestLog and C_QuestLog.GetTitleForQuestID,nextQuest)) or "Quest #"..nextQuest)
        frame.localOfferPreview,frame.localOfferKind,frame.localHeldPreview,frame.heldHandoff=nil,nil,nil,nil
        local transfer=localAcceptedHandoff(map,by,snap)
        local localHeld=not transfer and localAcceptedStep(map,by,snap)
        if localHeld then
            frame.localHeldPreview=true
            nextQuest,nextTitle,nextStatus=localHeld.id,safeTitle(localHeld.name),stages.objectives
            frame.nextQuest,frame.nextRecord,frame.nextStatus=nextQuest,localHeld,"objectives"
            nextState=read(AT.GetLevelGuideJourneyTrackState,localHeld,"objectives")
            nextDetail=safeTitle(read(AT.GetLevelGuideActionText,localHeld))
        elseif not transfer and current and snap and snap.active and id(map) and outsidePickup
            and env.logFull==false and not savedLocalStep(snap,by) then
            local localQuest,kind,actor
            -- A cached direct offer may go stale before the next census.
            -- Validate each eligible local choice before ranking it so one
            -- unavailable quest cannot hide a still verified alternative.
            for qid in pairs(outsideVerified or {}) do
                local q,offerKind,offerActor=verifiedLocalPreview(qid,by)
                if q and (not localQuest or q.efficiency>localQuest.efficiency
                    or q.efficiency==localQuest.efficiency and q.id<localQuest.id) then
                    localQuest,kind,actor=q,offerKind,offerActor
                end
            end
            if not localQuest then localQuest,kind,actor=verifiedChainOffer(map,by,snap) end
            if localQuest then
                -- A same-hub hand-in can directly open the next quest.
                -- Preview the actionable choice without changing the saved
                -- batch, whether the player stayed here or travelled.
                frame.localOfferPreview,frame.localOfferKind=map,kind
                nextQuest,nextTitle,nextStatus,nextState=localQuest.id,safeTitle(localQuest.name),"Pick up",nil
                frame.nextQuest,frame.nextRecord,frame.nextStatus=nextQuest,localQuest,"pick_up"
                local action=(kind=="npc" or kind=="chain_map") and ("Accept from "..actor..".")
                    or safeTitle(read(AT.GetLevelGuideActionText,localQuest))
                if dynamic then
                    nextDetail=action or "Accept the quest in game."
                else
                    nextDetail=(action and action.." " or "").."Rebuild journey to add it."
                end
            end
        end
        -- A proven in-person offer beats another pickup on the same chart.
        -- Keep turn-ins/objectives ahead of pickups and never auto-accept.
        if dynamic and outsideVerified and not transfer and id(map) and env.logFull==false
            and (not nextQuest or frame.nextStatus=="pick_up") then
            local choice,actor=frame:DynamicDialoguePickup(by,outsideVerified)
            if choice then
                frame.localOfferPreview,frame.localOfferKind=map,"npc"
                nextQuest,nextTitle,nextStatus,nextState=choice.id,safeTitle(choice.name),stages.pick_up,nil
                frame.nextQuest,frame.nextRecord,frame.nextStatus=choice.id,choice,"pick_up"
                nextDetail="Accept from "..actor.."."
            end
        end
        local newWork=outsideHeld or outsidePickup and env.logFull==false
        local ambiguous,motion
        if not transfer and not nextQuest and (not current or snap and snap.active) then
            local choice=frame.readyPreview
            if choice and (choice.owner~=key or choice.record~=(current and current.record)) then choice=nil end
            transfer,ambiguous,motion=availableHandoff(by,map,current,newWork,choice)
        end
        local readyChoices,readyPreview
        local waitingForCapacity=(quantities.waiting_for_space or 0)>0 or (quantities.capacity_unknown or 0)>0
        local capacityHandoff=current and snap and snap.active and waitingForCapacity and not nextQuest
        local allSkipped=count>0 and quantities.skipped==count
        local finishedHistory=count>0 and (quantities.turned_in or 0)>0
            and (quantities.turned_in or 0)+(quantities.skipped or 0)==count
        local failedHistory=count>0 and (quantities.failed or 0)>0
            and (quantities.turned_in or 0)+(quantities.skipped or 0)+quantities.failed==count
        -- The same local hand-ins can count as held discoveries. They
        -- must not suppress their own chooser, or require rebuilding a
        -- finished batch when no other actionable local work is present.
        local readyOnlyHere=ambiguous and not outsideObjective and not (outsidePickup and env.logFull==false)
        if readyOnlyHere then
            for _,item in ipairs(ambiguous) do
                if item.map~=map then readyOnlyHere=false;break end
            end
        end
        if ambiguous and ((count==0 or finishedHistory or allSkipped) and (not newWork or readyOnlyHere)
            or capacityHandoff or failedHistory and readyOnlyHere) then
            readyChoices={}
            for _,item in ipairs(ambiguous) do
                local choice={quest=item.quest,map=item.map,from=item.from,actor=item.actor,area=item.area,
                    owner=key,record=current and current.record}
                readyChoices[#readyChoices+1]=choice
                local p=frame.readyPreview
                if p and p.owner==key and p.record==choice.record and p.quest.id==choice.quest.id
                    and p.map==choice.map and p.from==choice.from and p.actor==choice.actor then readyPreview=choice end
            end
            overview:SetText(("%d verified turn-ins  |  Select a quest to review its destination."):format(#readyChoices))
        end
        frame.readyChoices,frame.readyPreview=readyChoices,readyPreview
        if motion and not readyPreview and characterKey()==key then
            handoffMotion={items=motion,map=map,owner=key,record=current and current.record,census=w.result,
                quest=transfer and transfer.quest.id or false}
        end
        -- Ready previews are passive. Preserve the saved skipped/failed
        -- batch while the player chooses a separate verified hand-in.
        local savedRowsWithChoices=readyChoices and (allSkipped or failedHistory) and count or 0
        local displayCount=readyChoices and #readyChoices+savedRowsWithChoices or count
        if transfer then
            local q=transfer.quest
            frame.heldHandoff=transfer
            nextQuest,nextTitle,nextStatus,nextState=q.id,safeTitle(q.name),"Turn in",nil
            frame.nextQuest,frame.nextRecord,frame.nextStatus=nextQuest,q,"turn_in"
            nextDetail="Turn in to "..transfer.actor.." in "..transfer.area.."."
        end
        if offset>displayCount then offset=math.max(1,1+journeyPageSize*math.floor(math.max(0,displayCount-1)/journeyPageSize)) end
        frame.outdoorDungeonProof=nil
        local localOutdoor=not nextQuest and not readyChoices and localOutdoorDungeonStep(map)
        if localOutdoor then
            frame.outdoorDungeonProof={owner=key,record=current and current.record,map=map}
            nextQuest,nextTitle,nextStatus,nextState=localOutdoor.id,safeTitle(localOutdoor.name),stages.objectives,nil
            frame.nextQuest,frame.nextRecord,frame.nextStatus=nextQuest,localOutdoor,"objectives"
            nextDetail=safeTitle(read(AT.GetLevelGuideActionText,localOutdoor))
        end
        frame.dynamicDungeonPending=nil
        if not nextQuest and not readyChoices then
            local pending,chart=frame:DynamicDungeonContinuation(map,w.result and w.result.currentPlaceID)
            if pending then
                frame.dynamicDungeonPending={owner=key,from=map,chart=chart}
                nextQuest,nextTitle,nextStatus,nextState=pending.id,safeTitle(pending.name),stages.objectives,nil
                frame.nextQuest,frame.nextRecord,frame.nextStatus=nextQuest,pending,"objectives"
                nextDetail=safeTitle(read(AT.GetLevelGuideActionText,pending))
            end
        end
        frame.nextAreaCandidate=nil
        if not readyChoices and current and snap and snap.active and waitingForCapacity
            and not nextQuest and not newWork and id(map) then
            -- Capacity blocks pickups, not verified held work. Preview it
            -- without replacing or mutating the current saved Journey.
            frame.nextAreaCandidate=nextArea(map,current.record,true)
        elseif not readyChoices and current and snap and snap.active and allSkipped
            and not nextQuest and not newWork and id(map) then
            -- Skips are not completions, but they must not leave a detour
            -- to already-held, verified remote work hidden from the player.
            frame.nextAreaCandidate=nextArea(map,current.record,true)
        elseif not readyChoices and current and snap and snap.active and failedHistory
            and not nextQuest and not newWork and id(map) then
            -- A native failure is not a completed Journey and must stay in
            -- the saved batch. Offer exact already-held work without
            -- replacing the current Journey until the player chooses to.
            frame.nextAreaCandidate=nextArea(map,current.record,true)
        elseif not readyChoices and current and snap and snap.active and finishedHistory
            and not nextQuest and not newWork and id(map) then
            -- Full or unreadable local capacity cannot hide already-held remote work.
            frame.nextAreaCandidate=nextArea(map,current.record,outsidePickup)
        elseif not readyChoices and not current and not nextQuest and id(map) then
            -- A first Journey can start with an already-held log in another
            -- area. Preview its verified objective; do not create a route or
            -- a plan from the player's old zone or from catalog guesses.
            -- The reconciled next action, not cached local membership, decides
            -- whether the preview is blocked. Dynamic Journey can show
            -- a verified remote pickup if the log has room, even when
            -- a cached local quest failed reconciliation.
            frame.nextAreaCandidate=nextArea(map,nil,env.logFull~=false or not dynamic and hasLocal)
        end
        frame.nextAreaContext=frame.nextAreaCandidate and {owner=key,record=current and current.record,origin=map} or nil
        frame.previewNextArea:SetShown(frame.nextAreaCandidate~=nil)
        local area=frame.nextAreaCandidate
        local step=dynamic and area and area.nextStep
        local destination=area and safeTitle(area.pickupName or area.name)
        if step and step.name and destination then
            local verb=step.action=="pick_up" and "Pick up" or "Continue"
            nextDetail=("%s %s in %s."):format(verb,step.name,destination)
        end
        local prefix=frame.heldHandoff and (frame.heldHandoff.map==map and "Here now: " or "Next area: ")
            or (frame.localOfferPreview or frame.localHeldPreview) and "Here now: " or "Next Action: "
        nextLine:SetText(nextTitle and prefix..(nextStatus or "Review").." - "..nextTitle
            or snap and not snap.active and "Resume to check current objectives and turn-ins."
            or readyChoices and (capacityHandoff and "Free quest-log space: choose a verified turn-in"
                or "Ready to turn in: choose a quest")
            or newWork and (dynamic and (dungeon and "New local quests found. Open Best areas to review them."
                or "New local quests found. Open Best zones to review them.")
                or "New local quests found. Choose Rebuild journey.")
            or frame.nextAreaCandidate and (((outsidePickup or waitingForCapacity) and (env.logFull==true
                and "Free a quest-log slot for local pickups. " or "Check your quest-log space for local pickups. ")
                or (allSkipped and "No unskipped local work. " or failedHistory and "A saved quest failed. "
                    or current and "Journey complete. " or "No verified local work. ")).."Next area: "..(frame.nextAreaCandidate.pickupName or frame.nextAreaCandidate.name))
            or outsidePickup and env.logFull==true and (dynamic and "Free a quest-log slot to pick up another quest."
                or "Free a quest-log slot, then choose Rebuild journey.")
            or outsidePickup and "New offers found. Check your quest-log space."
            or snap and (quantities.waiting_for_space or 0)>0 and "Free a quest-log slot to pick up another quest."
            or snap and (quantities.capacity_unknown or 0)>0 and "Verified offers found. Check your quest-log space before picking them up."
            or (dynamic and "No verified quest action yet. Open Best zones to compare." or "No local quest action confirmed. Browse recorded starts or compare areas."))
        nextLine:SetWidth(math.max(1,canvas:GetWidth()-250))
        local tone = tones[frame.nextStatus] or neutralTone
        sigil:SetTexture(tone[4])
        accent:SetColorTexture(tone[1],tone[2],tone[3],1)
        nextLine:SetWordWrap(false)
        currentAction:SetWidth(math.max(1,canvas:GetWidth()-135))
        currentAction:SetText(nextDetail or "")
        local showTrack=nextState=="available" or nextState=="active"
        frame.trackNext:SetShown(showTrack)
        local stepMapAvailable={}
        local function hasStepMap(q,status)
            if (status=="turn_in" or status=="waiting_for_materials") and q then
                if stepMapAvailable[q]==nil then
                    stepMapAvailable[q]=id(read(AT.GetLevelGuideJourneyReadyPreviewMap,q,w.result)) or false
                end
                return stepMapAvailable[q]
            end
            if status~="objectives" or not q or read(AT.IsLevelGuideMixedDungeonQuest,q.id)~=true then return true end
            if stepMapAvailable[q]==nil then
                stepMapAvailable[q]=id(read(AT.GetLevelGuideRankedStepMap,q,status,nil,w.result))
            end
            return stepMapAvailable[q]
        end
        local nextFromBag=frame.nextStatus=="pick_up" and frame.nextRecord and frame.nextRecord.journeyCarriedStartItem
        frame.mapNext:SetShown(not showTrack and frame.nextRecord~=nil and not nextFromBag
            and journeyHasDungeonWork(frame.nextRecord,frame.nextStatus) and hasStepMap(frame.nextRecord,frame.nextStatus))
        local atCap=dynamic and w.result and id(w.result.level) and w.result.level>=60
            and type(w.result.currentPlaceID)=="string" and w.result.currentPlaceID:sub(1,5)=="zone:"
        frame.browseCurrent:ClearAllPoints()
        frame.browseCurrent:SetPoint("TOPRIGHT",frame,"TOPRIGHT",atCap and nextQuest and -116 or -14,-48)
        frame.browseCurrent:SetShown(id(map) and not readyChoices and not frame.nextAreaCandidate and (nextQuest==nil or atCap))
        frame.trackNext.caption:SetText(nextState=="active" and "Focused" or "Track next")
        hint:SetText(not m and "Journey is unavailable." or notice
            or frame.heldHandoff and "Map previews the hand-in without changing your tracking."
            or frame.outdoorDungeonProof and "Map previews this outdoor objective without changing your tracking."
            or anchored and map~=anchored and (dynamic and (dungeon and "Location changed. Review the current area in Best areas."
                or "Location changed. Review the current area in Best zones.")
                or "Location changed. Rebuild explicitly to plan here; the current plan stays saved.")
            or nextFromBag and "No route needed for an item in your bags."
            or nextTitle and nextState=="waypoint" and "Your map pin has priority; the guide will not replace it."
            or nextTitle and nextState=="other" and "Another quest is already tracked; the guide will not replace it."
            or dynamic and frame.nextStatus=="pick_up" and nextTitle and
                (frame.mapNext:IsShown() and "Map previews the pickup without changing your tracking."
                or "Accept the quest in game to continue.")
            or nextTitle and nextState~="available" and nextState~="active" and "No verified available route for the next step."
            or frame.localHeldPreview and not dynamic and "Rebuild journey to add this quest to your saved plan."
            or not canSave and "Preview works now. Saving resumes when character information is available."
            or current and "Tracking is optional. This guide never accepts or turns in quests."
            or (dynamic and "Steps update as you play. Tracking is always optional." or "Preview works without a saved plan. Build journey to keep your steps."))
        local listW=layoutJourney(displayCount,quantities.turned_in or 0)
        if frame.chart then
            local displayArea=frame.nextAreaCandidate and frame.nextAreaCandidate.map or map
            local subject,subjectStage=frame.nextRecord,frame.nextStatus
            if inspected then
                local found
                for _,r in ipairs(snap and snap.rows or {}) do
                    if r.id==inspected and r.status~="skipped" and r.status~="turned_in" and by[r.id] then
                        found=true;subject,subjectStage=by[r.id].q,r.status;break
                    end
                end
                if not found then inspected=nil end
            end
            if readyPreview then subject,subjectStage,displayArea=readyPreview.quest,"turn_in",readyPreview.map end
            frame.chart:ShowStep(subject,subjectStage,displayArea,w.result)
            detailTitle:SetText(subject and safeTitle(subject.name) or "Area overview")
            detailBody:SetText(readyPreview and ("Turn in to "..readyPreview.actor.." in "..readyPreview.area..".")
                or subject and subjectStage=="ineligible" and stages.ineligible
                or subject and safeTitle(read(AT.GetLevelGuideActionText,subject))
                or readyChoices and "These destinations are confirmed. Choose which quest to preview without changing tracking."
                or frame.nextAreaCandidate and "Preview this area to see the verified quests waiting there."
                or "Select a step to inspect its details. Use Track when you want to change your route.")
        end
        local hintWidth=math.max(1,canvas:GetWidth()-OUTER_LEFT-OUTER_RIGHT-86)
        hint:SetWidth(hintWidth)
        buildFeedback:SetWidth(hintWidth)
        if built and (built.owner~=key or built.map~=map or not current) then built=nil end
        if dynamic then
            local top=dynamicZones()[1]
            frame.recommendedZone=top
            frame:UpdateLiveLevelAdvice()
        else
        buildFeedback:SetText(built and ("Journey built: %d %s."):format(built.count,built.count==1 and "step" or "steps") or "")
        frame.start.caption:SetText(current and "Rebuild journey" or "Build journey")
        frame.start.shownBuild=canSave and hasLocal and id(map) and {owner=key,map=map,record=current and current.record} or nil
        frame.start:SetShown(frame.start.shownBuild~=nil)
        local _,storedPlans=records()
        local savedPlan=canSave and storedPlans and storedPlans[key]
        frame.resume.shownResume=current and snap and not snap.active and savedPlan
            and {owner=key,record=current.record,saved=savedPlan} or nil
        frame.resume:SetShown(frame.resume.shownResume~=nil)
        frame.finish.shownEnd=canSave and current and {owner=key,record=current.record} or nil
        frame.finish:SetShown(frame.finish.shownEnd~=nil)
        end
        frame.dungeon:SetShown(m~=nil and key~=nil)
        frame.dungeon.caption:SetText(dungeon and "Dungeons: on" or "Dungeons: off")
        if dynamic then frame.bestAreas.caption:SetText(dungeon and "Best areas" or "Best zones") end
        frame.strategy.caption:SetText((dynamic and "Pace: " or "Plan: ")..(w.journeyStrategy=="quick" and "Quick" or w.journeyStrategy=="experience" and "XP" or "Balanced"))
        frame.prev:SetShown(offset>1 and displayCount>journeyPageSize);frame.nextPage:SetShown(offset+journeyPageSize-1<displayCount)
        for i,row in ipairs(frame.rows) do
            local index=offset+i-1
            local choice=readyChoices and readyChoices[index]
            local r
            if choice then r={id=choice.quest.id,status="turn_in"}
            elseif snap and (not readyChoices or savedRowsWithChoices>0) then
                r=snap.rows[readyChoices and index-#readyChoices or index]
            end
            if i>journeyPageSize then r,choice=nil,nil end
            row.readyChoice=choice
            row.info=r;row:SetShown(r~=nil)
            if r then
                local q=choice and choice.quest or by[r.id] and by[r.id].q
                row.record=q
                local n=q and safeTitle(q.name) or safeTitle(read(C_QuestLog and C_QuestLog.GetTitleForQuestID,r.id)) or "Quest #"..r.id
                row.text:SetText(("%02d  %s"):format(offset+i-1,n))
                local hasWork=journeyHasDungeonWork(q,r.status)
                local trackState=snap and snap.active and not choice and r.actionable and q and hasWork and read(AT.GetLevelGuideJourneyTrackState,q,r.status)
                row.track:SetShown(trackState=="available" or trackState=="active")
                row.track.caption:SetText(trackState=="active" and "Focused" or "Track")
                row.map:SetShown(choice~=nil or q~=nil and hasWork and hasStepMap(q,r.status) and r.status~="failed" and r.status~="ineligible" and not q.journeyCarriedStartItem and r.status~="turned_in" and r.status~="skipped" and
                    (id(q.journeyMap) or id(q.journeyOfferMap) or q.giver and id(q.giver.map)))
                row.skip:SetShown(not choice and current~=nil and snap and snap.active and r.status~="turned_in")
                row.skip.caption:SetText(r.status=="skipped" and "Undo skip" or "Skip")
                -- The status is independent of title length. Reserve the
                -- leftmost visible control's actual hitbox before laying out text.
                local occupied=row.map:IsShown() and MAP_OFFSET+MAP_WIDTH
                    or row.track:IsShown() and TRACK_OFFSET+TRACK_WIDTH
                    or row.skip:IsShown() and SKIP_WIDTH or 0
                local remaining=listW-occupied
                local tint=tones[r.status] or neutralTone
                row.icon:SetTexture(tint[4])
                row.edge:SetColorTexture(tint[1],tint[2],tint[3],(r.id==nextQuest or readyPreview and r.id==readyPreview.quest.id) and .92 or .36)
                row.background:SetColorTexture(r.id==nextQuest and .19 or .099,r.id==nextQuest and .157 or .124,r.id==nextQuest and .107 or .136,1)
                row.status:SetTextColor(tint[1],tint[2],tint[3],1)
                local stage=r.status=="waiting_for_materials" and q and q.silkDonation and "Check Silk Cloth"
                    or stages[r.status] or "Can't verify"
                local remote=q and r.status=="turn_in" and id(q.journeyReadyElsewhere)
                    and read(C_Map and C_Map.GetMapInfo,q.journeyReadyElsewhere)
                local region=type(remote)=="table" and safeTitle(remote.name)
                if choice then stage=choice.area elseif region then stage=stage..": "..region end
                row.status:SetText(stage)
                local natural=read(row.status.GetUnboundedStringWidth,row.status)
                if type(natural)~="number" or natural<=0 or natural>=2000 then natural=#stage*8.5 end
                local width=math.max(1,math.min(remaining-92,math.max(85,natural+6)))
                row.status:SetWidth(width)
                row.status:ClearAllPoints()
                row.status:SetPoint("RIGHT",row,"RIGHT",-occupied-10,0)
                row.text:SetWidth(math.max(1,remaining-width-44))
                row.inspect:SetWidth(math.max(1,remaining-2))
                row.inspect:SetShown(frame.chart~=nil and q~=nil and r.status~="skipped" and r.status~="turned_in")
            end
        end
    end
    frame:Hide()
    return frame
end
