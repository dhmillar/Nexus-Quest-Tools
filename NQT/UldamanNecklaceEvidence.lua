local _,AT=...
-- Efficient Games native WoW Forever 1.60.1.71139 quest observations (CC BY 4.0).
-- The same item (7668) names two distinct quest records. The
-- Horde starts with an order for necklace 7666, not the Alliance item's offer.
-- The Journal describes gem locations, not safe terrain, a floor or a drop rate.
local ALLIANCE="55155555b1354c4d"
local HORDE="ffffffffffffffff"
local gems={
    {7669,"Shattered Necklace Ruby","Ruby from the barricaded Shadowforge area"},
    {7670,"Shattered Necklace Sapphire","Sapphire from Grimlok"},
    {7671,"Shattered Necklace Topaz","Topaz from the urn in the trogg area"},
    {7672,"Shattered Necklace Power Source","Power Source from Uldaman's strongest construct"},
}
local records={
    [2198]={side="Alliance",mask=ALLIANCE,name="The Shattered Necklace",item=7666,
        objectives={{7666,"Shattered Necklace","Find the Shattered Necklace at the Uldaman dig site."}},
        oids={381587},handoff={"Talvash del Kissel","Ironforge",1455}},
    [2283]={side="Horde",mask=HORDE,name="Necklace Recovery",
        objectives={{7666,"Shattered Necklace","Recover the Shattered Necklace from the Uldaman dig site."}},
        oids={381855},handoff={"Dran Droffers","Orgrimmar",1454}},
    [2201]={side="Alliance",mask=ALLIANCE,name="Find the Gems",item=7668,
        objectives={gems[1],gems[2],gems[3]},oids={381790,381791,381792},branch="gems"},
    [2339]={side="Horde",mask=HORDE,name="Find the Gems and Power Source",item=7668,
        objectives={gems[1],gems[2],gems[3],gems[4]},oids={382022,382023,382024,382025},
        branch="complete_necklace",handoff={"Jarkal Mossmeld","Kargath",1418}},
    [2204]={side="Alliance",mask=ALLIANCE,name="Restoring the Necklace",after=2201,
        objectives={gems[4]},oids={381621},branch="restore",handoff={"Talvash del Kissel","Ironforge",1455}},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tbl(v) return plain(v) and type(v)=="table" end
local function field(t,k) if tbl(t) and plain(t[k]) then return t[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function supported(qid,r)
    local row=field(AT.ForeverLevelGuideQuests,qid)
    local o=field(row,10)
    if field(row,1)~=37 or field(row,3)~=1517 or field(row,4)~=81 or field(row,5)~=r.mask
        or field(row,9)~=r.name or safe(AT.ForeverDungeonForQuest,qid,"Uldaman")~="Uldaman"
        or not tbl(o) or #o~=#r.oids then return false end
    for i,spec in ipairs(r.objectives) do
        local slot=o[i]
        if field(slot,1)~=2 or field(slot,2)~=spec[1] or field(slot,3)~=1 then return false end
    end
    return true
end
local function current(result,r)
    local faction,guid=safe(UnitFactionGroup,"player"),safe(UnitGUID,"player")
    local level=safe(UnitLevel,"player")
    local capture=field(result,"levelingOfferIdentity")
    local map=field(capture,"rawMapID")
    local locale=safe(GetLocale)
    return faction==r.side and type(guid)=="string" and guid:match("^Player%-%d+%-%x+$")
        and type(level)=="number" and level>=37 and level<=60 and level%1==0 and level==field(result,"level")
        and (locale=="enUS" or locale=="enGB") and tbl(AT.char) and rawequal(field(capture,"owner"),AT.char)
        and field(capture,"guid")==guid and field(capture,"faction")==faction and field(capture,"level")==level
        and type(map)=="number" and map>0 and map%1==0 and map==field(result,"rawPlayerMap")
        and map==safe(C_Map and C_Map.GetBestMapForUnit,"player")
end
local function matches(row,id,spec,n)
    if field(row,"type")~="item" then return false end
    local identified
    for _,pair in ipairs({{"objectiveID",id},{"objectiveId",id},{"objectID",spec[1]},
        {"objectId",spec[1]},{"itemID",spec[1]},{"itemId",spec[1]}}) do
        local v=row[pair[1]]
        if not plain(v) then return false end
        if v~=nil then
            if v~=pair[2] then return false end
            identified=true
        end
    end
    for _,key in ipairs({"creatureID","creatureId"}) do
        if not plain(row[key]) or row[key]~=nil then return false end
    end
    local text=field(row,"text")
    return identified or text==spec[2] or text==spec[2]..": "..n.."/1" or text==spec[2].." ("..n.."/1)"
end
local function pending(Q,qid,r)
    local slots=safe(Q and Q.GetQuestObjectives,qid)
    if not tbl(slots) or #slots~=#r.oids then return end
    local seen,missing={},{}
    for _,row in ipairs(slots) do
        local n,need,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        if (n~=0 and n~=1) or need~=1 or type(done)~="boolean" or done~=(n==1) then return end
        local pos
        for i,id in ipairs(r.oids) do if matches(row,id,r.objectives[i],n) then pos=i;break end end
        if not pos or seen[pos]~=nil then return end
        seen[pos]=n
    end
    for i,spec in ipairs(r.objectives) do
        if seen[i]==nil then return end
        if seen[i]==0 then missing[#missing+1]=spec end
    end
    return missing
end
local function complete(Q,result,qid)
    if field(field(result,"completed"),qid)==true or field(field(AT.char,"levelGuideTurnIns"),qid)==true then return true end
    return safe(Q and Q.IsQuestFlaggedCompleted,qid)
end
function AT.GetUldamanNecklaceEvidence(result,place,q,state,arrival)
    local id=field(q,"id")
    local r=records[id]
    if not r or field(q,"name")~=r.name or field(place,"id")~="dungeon:uldaman"
        or field(place,"kind")~="dungeon" or not current(result,r) or not supported(id,r) then return end
    local Q=C_QuestLog
    if state=="completed" or state=="unavailable" or field(field(result,"hiddenQuestIDs"),id)==true
        or field(field(result,"retiredPending"),id)==true or field(q,"journeyFailed") or field(q,"journeyUnavailable")
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or complete(Q,result,id)==true then return end
    local ok,inside,kind=pcall(IsInInstance)
    local inUldaman=ok and plain(inside) and inside==true and plain(kind) and kind=="party"
        and field(arrival,"inside")==true and field(arrival,"instanceID")==70
        and safe(function() return select(8,GetInstanceInfo()) end)==70
    local out={questID=id,canRoute=false,inUldaman=inUldaman and true or false}
    local function step(stage,kind,label,actor)
        out.stage=stage
        out.next={kind=kind,label=label,actor=actor,questID=id,evidenceKind="quest_only",canRoute=false}
        return out
    end
    out.note=r.branch=="gems" and "Alliance: three gems now. The power source belongs to the separate follow-up."
        or r.branch=="complete_necklace" and "Horde: three gems and one Power Source on this quest. Return all four to Kargath."
        or r.branch=="restore" and "Alliance: this is the separate Power Source follow-up to Find the Gems."
        or r.side=="Alliance" and "Alliance: recover the original necklace before looking for the gems."
        or "Horde: this order is for the original necklace, not the later gem-and-power-source quest."
    if state=="pickup" or state=="scout" or state=="locked" then
        if r.item and field(q,"journeyCarriedStartItem")==r.item then
            if state=="pickup" and safe(AT.RecheckLevelGuideCarriedStarter,id,r.item)==true then
                return step("live_offer","pick_up","Your bags currently offer "..r.name..". Open the quest offer on the item.")
            end
            return step("starter_unconfirmed","check_remaining","Check which quest the item currently offers; its name does not identify the phase.")
        end
        if r.after and state~="pickup" and safe(Q and Q.IsOnQuest,id)==false then
            local previous=complete(Q,result,r.after)
            if previous==true then
                return step("prior_complete","check_remaining","Find the Gems is complete. Check for the separate Restoring the Necklace offer.")
            elseif previous==false then
                return step("prior_unfinished","prerequisite","Finish Find the Gems first. Restoring the Necklace is its separate follow-up.")
            end
            return step("prior_unknown","check_remaining","Check your Find the Gems progress before looking for the Power Source follow-up.")
        end
        return
    end
    if (state~="held" and state~="ready") or field(q,"held")~=true or safe(Q and Q.IsOnQuest,id)~=true then return end
    local remaining=pending(Q,id,r)
    if not remaining then
        return step("check_objectives","check_remaining","Check the native objectives for "..r.name..".")
    end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if #remaining==0 and state=="ready" and (ready==true or ready==1) then
        if r.branch=="gems" then
            out.noRecipientMap=true
            return step("phial_contact","quest_preparation","Use the Phial of Scrying to contact Talvash remotely.","Talvash del Kissel")
        end
        local actor,where,map=unpack(r.handoff)
        out.handoffMap=map
        local payload=r.branch=="complete_necklace" and "the three gems and Power Source"
            or r.branch=="restore" and "the Shattered Necklace Power Source" or "the Shattered Necklace"
        return step("handoff","turn_in","Bring "..payload.." to "..actor.." in "..where..".",actor)
    end
    if #remaining==0 or state=="ready" or ready==true or ready==1 then
        return step("check_credit","check_remaining","Check that all native objectives and turn-in credit agree for "..r.name..".")
    end
    local labels={}
    for _,spec in ipairs(remaining) do labels[#labels+1]=spec[3] end
    if #labels==1 then
        local label=labels[1]
        if r.branch then label="Still needed: "..label.."." end
        return step("collect","objectives",label)
    end
    local short={}
    for _,spec in ipairs(remaining) do short[#short+1]=(spec[2]:gsub("^Shattered Necklace ","")) end
    out.note="Uldaman sources: "..table.concat(labels,"; ").."."
    return step("collect","objectives","Still needed: "..table.concat(short,", ")..".")
end

-- Explicit Browse can explain what completion unlocked even if there is
-- no current quest offer or selected row. It is a check, not a pickup.
function AT.GetUldamanNecklaceFollowUp(result,place)
    local qid,r=2204,records[2204]
    if field(place,"id")~="dungeon:uldaman" or field(place,"kind")~="dungeon" or not current(result,r)
        or not supported(qid,r) or not supported(r.after,records[r.after])
        or field(field(result,"hiddenQuestIDs"),qid)==true or field(field(result,"retiredPending"),qid)==true then return end
    local Q=C_QuestLog
    if safe(Q and Q.IsOnQuest,qid)~=false or safe(Q and Q.IsQuestDisabledForSession,qid)~=false
        or complete(Q,result,qid)~=false or complete(Q,result,r.after)~=true then return end
    return {questID=qid,stage="prior_complete",note="The next quest is for the Power Source only. No new pickup has been confirmed.",
        next={questID=qid,kind="check_remaining",label="Find the Gems is complete. Check for Restoring the Necklace.",
            evidenceKind="completion_only",canRoute=false}}
end
