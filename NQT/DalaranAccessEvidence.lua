local _,AT=...
-- Read-only evidence for the visible Dungeon Browse readiness panel.
-- Official overview: Blizzard article 24301455. The finer identities
-- below must agree with the already bundled Forever 71139 catalog.
local entranceID,keyID,grimyKeyID,arcaneMoteID=2959,277507,279469,251961
local modera,voidglare,jacques="Image of Archmage Modera","Magus Wordeen Voidglare","Emissary Jacques"
local definitions={
    Alliance={mask="55155555b1354c4d",side=1,opening={{92432,1424,247264,jacques,1}},
        terminal={92458,1421,269127,modera,0},returnActor=modera,returnMap=1421},
    Horde={mask="aa2aaaaa4e0ab3b2",side=2,opening={{93680,1424,2410,voidglare,2},{544,1424,2410,voidglare,2}},
        observedOnly={{92434,1424,2410,voidglare,2},{545,1424,2410,voidglare,2}},
        terminal={96984,1421,269127,modera,0},returnActor=voidglare,returnMap=1424},
}
local function public(x) return not issecretvalue or not issecretvalue(x) end
local function field(r,k) if public(r) and type(r)=="table" and k~=nil and public(r[k]) then return r[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g,h=pcall(fn,...)
    if ok then
        if not public(a) then a=nil end;if not public(b) then b=nil end;if not public(c) then c=nil end
        if not public(d) then d=nil end;if not public(e) then e=nil end;if not public(f) then f=nil end
        if not public(g) then g=nil end;if not public(h) then h=nil end
        return a,b,c,d,e,f,g,h
    end
end
local function integer(v,min) return public(v) and type(v)=="number" and v>=min and v<1e9 and v%1==0 end
local function name(v) return public(v) and type(v)=="string" and #v>0 and #v<=150 and not v:find("[%c|]") end
local function chart(id)
    local info=safe(C_Map and C_Map.GetMapInfo,id)
    if field(info,"mapType")==3 and name(field(info,"name")) then return id end
end
local function itemCount(id)
    local api=C_Item and C_Item.GetItemCount
    local count=type(api)=="function" and safe(api,id,false,false,false,false)
        or type(api)~="function" and safe(GetItemCount,id,false,false,false)
    if integer(count,0) then return count end
end
function AT.GetLevelGuideDalaranKeyState()
    return integer(itemCount(keyID),1) and "owned" or "not_verified"
end
local function witness(spec,faction)
    local q=field(AT.ForeverLevelGuideQuests,spec[1])
    if not name(field(q,9)) or not integer(field(q,1),1) or
        not (q[5]==faction.mask or spec[5]==faction.side and q[5]=="ffffffffffffffff") then return end
    local found=false
    local sources=field(AT.LevelGuideQuestGivers,spec[1])
    for _,r in ipairs(sources or {}) do
        if r[1]==spec[2] and r[4]==spec[5] and r[5]==spec[3] and r[6]==spec[4] then found=true;break end
    end
    if found then return q end
end
local function matchesKeyPair()
    for _,side in pairs(definitions) do
        local q=witness(side.terminal,side)
        local item=field(AT.LevelGuideItemStarts,side.terminal[1])
        local objective=q and field(field(q,10),1)
        if not q or field(item,1)~=keyID or field(objective,1)~=2
            or field(objective,2)~=arcaneMoteID or field(objective,3)~=1 then return false end
    end
    -- The earlier Horde quest item is unambiguously not the provided key.
    local intro=field(AT.ForeverLevelGuideQuests,93680)
    local objective=field(field(intro,10),1)
    return field(objective,2)==grimyKeyID and field(field(AT.LevelGuideItemStarts,92434),1)==grimyKeyID
end
local function snapQuest(snapshot,place,id)
    if field(place,"id")~="dungeon:city of dalaran" then return end
    for _,q in ipairs(field(place,"quests") or {}) do if field(q,"id")==id then return q end end
end
local function turnIn(id,isTerminal)
    local Q=C_QuestLog
    if isTerminal then
        -- A readable still-missing exact requirement beats a completion flag.
        local list=safe(Q and Q.GetQuestObjectives,id)
        for _,r in ipairs(type(list)=="table" and list or {}) do
            local item=field(r,"itemID") or field(r,"itemId")
            if item==arcaneMoteID and (field(r,"finished")==false or field(r,"numFulfilled")==0) then return false end
        end
    end
    return safe(Q and Q.ReadyForTurnIn,id)==true or safe(Q and Q.IsComplete,id)==true
end
local function phase(spec,snapshot,place,isTerminal)
    local id,Q=spec[1],C_QuestLog
    local row=snapQuest(snapshot,place,id)
    if field(field(snapshot,"hiddenQuestIDs"),id)==true or field(field(snapshot,"retiredPending"),id)==true then
        return "blocked"
    end
    local disabled=safe(Q and Q.IsQuestDisabledForSession,id)
    if disabled==true then return "blocked" end
    local held=safe(Q and Q.IsOnQuest,id)
    if held==true then
        if field(row,"journeyFailed") or field(row,"journeyUnavailable") or safe(Q and Q.IsFailed,id)==true then return "retry" end
        if not field(row,"journeyLiveIncomplete") and turnIn(id,isTerminal) then return "turn_in" end
        return "held"
    end
    local paid=safe(Q and Q.IsQuestFlaggedCompleted,id)
    local scoped=disabled==false and held==false and not field(row,"held")
    if paid==true or safe(_G.IsQuestFlaggedCompleted,id)==true then return "completed",scoped and paid==true end
    -- Cold/cross-map/anonymous POIs are not a current offer. Only accept
    -- this actual open native NPC dialogue for our exact local phase actor.
    if isTerminal and field(row,"confirmed")==true and field(row,"status")=="Pick up" then
        local proof=safe(AT.GetDungeonBrowsePickupProof,row,place,snapshot)
        local method=field(proof,"method")
        local npc=safe(UnitGUID,"npc")
        local creature=name(npc) and tonumber(npc:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        local available=safe(C_GossipInfo and C_GossipInfo.GetAvailableQuests)
        local stillOpen=false
        for _,offer in ipairs(type(available)=="table" and available or {}) do
            if field(offer,"questID")==id then stillOpen=true;break end
        end
        if method=="gossip" and creature==spec[3] and stillOpen and field(proof,"actor")==spec[4]
            and field(proof,"entity")==spec[3] and field(proof,"owner")==AT.char
            and field(proof,"guid")==safe(UnitGUID,"player") and field(proof,"map")==spec[2]
            and safe(C_Map and C_Map.GetBestMapForUnit,"player")==spec[2] then return "offered" end
    end
    return "unknown",scoped and paid==false
end

function AT.GetLevelGuideDalaranAccessEvidence(snapshot,place,keyState)
    if field(place,"id")~="dungeon:city of dalaran" or field(place,"kind")~="dungeon" then return end
    local faction=safe(UnitFactionGroup,"player")
    local side=definitions[faction]
    if not side or not matchesKeyPair() then return end
    local inside,kind=safe(IsInInstance)
    local _,_,_,_,_,_,_,instanceID=safe(GetInstanceInfo)
    local arrived=inside==true and kind=="party" and instanceID==entranceID
    if keyState~="owned" and keyState~="not_verified" then keyState=AT.GetLevelGuideDalaranKeyState() end
    local key=keyState=="owned"
    local result={faction=faction,access=arrived and "inside_this_visit" or "unverified",
        personalKey={state=key and "owned" or "not_verified",itemID=keyID},entry={evidenceKind="no_portal_proof"},
        arrival={instanceID=entranceID,inside=arrived},terminalQuestID=side.terminal[1]}
    local function next(kind,q,label,actor,map,method)
        result.next={kind=kind,questID=q,label=label,actor=actor,mapID=chart(map),
            evidenceKind=method or "advice_only",canRoute=false}
        return result
    end
    local t=side.terminal
    local state,terminalUnpaid=phase(t,snapshot,place,true)
    result.terminalState=state
    local quest=AT.ForeverLevelGuideQuests[t[1]][9]
    if state=="turn_in" then
        return next("turn_in",t[1],"Turn in "..quest.." to "..side.returnActor..".",side.returnActor,side.returnMap,"recipient_area")
    end
    if state=="retry" then return next("retry",t[1],"Check how to retry "..quest..".") end
    if arrived then
        return next(state=="held" and "objectives" or "inside",state=="held" and t[1] or nil,
            state=="held" and "Continue Heart of Disruption inside the City of Dalaran." or "You are inside the City of Dalaran.")
    end
    if key then
        return next("check_entrance",state=="held" and t[1] or nil,
            "You have a Dalaran Sewer Key. Check the sewer gate with your group; access is not verified.")
    end
    if state=="held" then return next("check_key",t[1],"Heart of Disruption is in your log. Check for your Dalaran Sewer Key before heading to the gate.") end
    if state=="completed" then return next("check_key",t[1],"Heart of Disruption is complete. Verify your group can open the sewer gate before returning.") end
    if state=="offered" then
        return next("verify_offer",t[1],"Speak to the Image of Archmage Modera about Heart of Disruption and the Dalaran Sewer Key.",
            modera,t[2],"native_contact_here")
    end
    if state=="blocked" then return next("check_entrance",t[1],"Heart of Disruption is unavailable in this session. Check sewer access separately.") end
    local function sameSnapshotPayment(id,value)
        return field(field(snapshot,"completed"),id)==value
            and not (field(field(snapshot,"listedQuestIDs"),id) or field(field(snapshot,"pendingAccepted"),id)
                or field(field(snapshot,"retiredPending"),id) or field(field(snapshot,"hiddenQuestIDs"),id))
    end
    local stamp=field(snapshot,"levelingOfferIdentity")
    local raw=field(snapshot,"rawPlayerMap")
    local terminalGivers=field(AT.LevelGuideQuestGivers,96984)
    local recorded=type(terminalGivers)=="table" and #terminalGivers==1 and field(terminalGivers,1)
    local moderaHandoff=faction=="Horde" and t[1]==96984 and inside==false and state=="unknown" and terminalUnpaid
        and stamp and stamp.owner==AT.char and name(stamp.guid) and stamp.faction==faction
        and stamp.level==field(snapshot,"level") and integer(stamp.level,30) and stamp.level<60
        and integer(raw,1) and stamp.rawMapID==raw and field(snapshot,"currentMap")==raw
        and field(snapshot,"currentPlaceID")=="zone:"..raw
        and field(snapshot,"dalaranContactChart")==t[2] and sameSnapshotPayment(t[1],false)
        and field(recorded,1)==t[2] and field(recorded,5)==t[3] and field(recorded,6)==t[4]
        and field(recorded,2)==.6864 and field(recorded,3)==.4516
        and not (field(field(snapshot,"listedQuestIDs"),92458) or field(field(snapshot,"pendingAccepted"),92458))
    local allOpened=true
    for _,p in ipairs(side.opening) do
        local s,exact
        if witness(p,side) then s,exact=phase(p,snapshot,place) end
        if s~="completed" then allOpened=false end
        moderaHandoff=moderaHandoff and s=="completed" and exact and sameSnapshotPayment(p[1],true)
    end
    for _,p in ipairs(side.observedOnly or {}) do
        local native=witness(p,side)
        local s,exact
        if native then s,exact=phase(p,snapshot,place) end
        moderaHandoff=moderaHandoff and s=="completed" and exact and sameSnapshotPayment(p[1],true)
        if s=="held" or s=="turn_in" or s=="retry" then
            if s=="retry" then return next("retry",p[1],"Check how to retry "..native[9]..".") end
            if p[1]==545 and s=="turn_in" then
                return next("turn_in",p[1],"Turn in Dalaran Patrols to "..voidglare..".",voidglare,1424,"recipient_area")
            end
            if p[1]==92434 and s=="turn_in" then return next("turn_in",p[1],"Turn in Blood in the Streets. Check the recipient in your quest log.") end
            return next("continue_prep",p[1],"Continue "..native[9].." in your quest log.")
        end
    end
    -- The Alliance opener explicitly names Modera as the next contact.
    -- Horde merely doing the two introductory quests says nothing about
    -- later prerequisites, so only the evidenced active branches above apply.
    if allOpened and faction=="Alliance" then
        return next("check_contact",t[1],"Ask the Image of Archmage Modera about Heart of Disruption. A current offer is not verified.",
            modera,t[2],"recorded_contact_area")
    end
    if allOpened and moderaHandoff then
        -- Exact saved chain says Blood in the Streets leads to the
        -- Horde Heart of Disruption. This is not a current quest offer.
        result.next={kind="check_contact",questID=t[1],actor=modera,canRoute=false,
            evidenceKind="recorded_contact_area",
            label="If you still need the key, check with Modera in Silverpine Forest. Offer unverified."}
        return result
    end
    if allOpened then return next("check_contact",nil,"Check the next attunement step with Magus Wordeen Voidglare in Tarren Mill.",
        voidglare,1424,"recorded_contact_area") end
    return nil -- Keep the existing verified faction intro instructions.
end
