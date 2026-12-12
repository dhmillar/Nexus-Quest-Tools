local _,AT=...
-- Native WoW Forever 71139 quest records, Efficient Games observations (CC BY 4.0).
-- 92752 and 92753 both start from item 254553. Only the current native
-- container slot identifies which offer, if any, the player can accept.
-- The forge counter is scripted quest credit, not a creature to target.
local id,item=92753,254553
local name="Destruction in Deadmines"
local itemName="Extra-Destructive Explosives"
local specs={
    {"monster",465741,253370,"Explosives placed"},
    {"item",477699,item,itemName},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tableOK(v) return plain(v) and type(v)=="table" end
local function field(v,k) if tableOK(v) and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function supported()
    local row=field(AT.ForeverLevelGuideQuests,id)
    local r=field(row,10)
    return field(row,1)==9 and field(row,3)==1581 and field(row,4)==81 and field(row,9)==name
        and field(row,5)=="55155555b1354c4d" and tableOK(r) and #r==2
        and field(r[1],1)==1 and field(r[1],2)==253370 and field(r[1],3)==1
        and field(r[2],1)==2 and field(r[2],2)==item and field(r[2],3)==1
        and safe(AT.ForeverDungeonForQuest,id,"Deadmines")=="Deadmines"
end
local function matches(row,k,n)
    if field(row,"type")~=k[1] then return false end
    local seen
    for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId","creatureID","creatureId"}) do
        local v=row[key]
        if not plain(v) then return false end
        if v~=nil then
            if key:sub(1,4)=="item" and k[1]~="item"
                or key:sub(1,8)=="creature" -- neither signed action is a creature kill
                or v~=(key:sub(1,9)=="objective" and k[2] or k[3]) then return false end
            seen=true
        end
    end
    local caption=field(row,"text")
    return seen or caption==k[4] or caption==k[4]..": "..n.."/1" or caption==k[4].." ("..n.."/1)"
end
local function counters(Q)
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not tableOK(rows) or #rows~=2 then return end
    local values={}
    for _,row in ipairs(rows) do
        local n,total,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        if (n~=0 and n~=1) or total~=1 or type(done)~="boolean" or done~=(n==1) then return end
        local idx
        for i,k in ipairs(specs) do if matches(row,k,n) then idx=i;break end end
        if not idx or values[idx]~=nil then return end
        values[idx]=n
    end
    return values[1],values[2]
end
function AT.GetDeadminesQuestEvidence(result,place,q,state,arrival)
    if field(q,"id")~=id or field(q,"name")~=name or field(place,"id")~="dungeon:deadmines"
        or field(place,"kind")~="dungeon" or not supported() then return end
    local level,faction,guid,locale=safe(UnitLevel,"player"),safe(UnitFactionGroup,"player"),safe(UnitGUID,"player"),safe(GetLocale)
    if faction~="Alliance" or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$")
        or type(level)~="number" or level<9 or level>60 or level%1~=0 or level~=field(result,"level")
        or (locale~="enUS" and locale~="enGB") then return end
    local Q=C_QuestLog
    if field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.IsQuestFlaggedCompleted,id)==true then return end
    local out={questID=id,stage=nil,canRoute=false,inDeadmines=field(arrival,"inside")==true and field(arrival,"instanceID")==36,
        note="The forge objective and the Alba Fairmoon handoff are separate steps. Neither proves the entrance or a route."}
    if not out.inDeadmines then
        out.note=out.note.." Check group access before heading inside."
    end
    local function step(stage,kind,label,actor)
        out.stage=stage
        out.next={questID=id,kind=kind,label=label,actor=actor,evidenceKind="quest_only",canRoute=false}
        return out
    end
    if (state=="pickup" or state=="scout") and field(q,"journeyCarriedStartItem")==item then
        if state=="pickup" and safe(AT.RecheckLevelGuideCarriedStarter,id,item)==true then
            return step("live_offer","pick_up","Your bags currently offer Destruction in Deadmines. Open the quest offer on the item.")
        end
        return step("starter_unconfirmed","scout","Check which quest the item currently offers. The item name alone does not identify the phase.")
    end
    if (state~="held" and state~="ready") or safe(Q and Q.IsOnQuest,id)~=true then return end
    local placed,carried=counters(Q)
    if placed==nil or carried==nil then
        return step("check_objectives","check_remaining","Check the two native quest objectives for Destruction in Deadmines.")
    end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if ready==true or ready==1 then
        if placed==1 and carried==1 then
            return step("exit_handoff","turn_in","Meet Alba Fairmoon at the Deadmines exit, in the hills behind Moonbrook.","Alba Fairmoon")
        end
        return step("check_objectives","check_remaining","Check the two native quest objectives for Destruction in Deadmines.")
    end
    if state=="ready" or (placed==1 and carried==1) then
        return step("check_turn_in","check_remaining","Check the quest log for turn-in credit before leaving for Alba Fairmoon.")
    end
    if placed==1 then
        return step("check_item_credit","check_remaining","The forge objective is credited. Check the separate quest-item requirement.")
    end
    if carried==0 then
        return step("check_item_credit","check_remaining","Check the Extra-Destructive Explosives quest item before continuing to the forge.")
    end
    return step("forge_objective","objectives","Find the hidden forge in the Deadmines and complete the nearby quest interaction.")
end
