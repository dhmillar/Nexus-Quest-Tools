local _,AT=...
-- Native quest rows: Forever 71139; recipient takes: 70790 native NPC
-- cache. The shard additionally has observed group loot from Mutanus
-- #3654 in 70790. Efficient Games CC BY 4.0 native observations.
-- A named recipient is not an entrance, floor, spawn point or route.
local shard=6981
local profiles={
    [914]={name="Leaders of the Fang",level=10,horde=true,actor="Nara Wildmane",npc=5770,map=1456,where="Thunder Bluff",
        ready="Bring the four gems to Nara Wildmane in Thunder Bluff.",rows={
        {"item",381454,9738,1,"Gem of Cobrahn"},{"item",381455,9739,1,"Gem of Anacondra"},
        {"item",381456,9740,1,"Gem of Pythas"},{"item",381457,9741,1,"Gem of Serpentis"}}},
    [959]={name="Trouble at the Docks",level=14,actor="Crane Operator Bigglefuzz",npc=3665,map=1413,where="Ratchet",
        ready="Bring the 99-Year-Old Port to Crane Operator Bigglefuzz in Ratchet.",rows={{"item",380999,5334,1,"99-Year-Old Port"}}},
    [962]={name="Serpentbloom",level=14,horde=true,actor="Apothecary Zamah",npc=3419,map=1456,where="Thunder Bluff",
        ready="Bring the Serpentbloom to Apothecary Zamah in Thunder Bluff.",rows={{"item",380704,5339,10,"Serpentbloom"}}},
    [1486]={name="Deviate Hides",level=13,actor="Nalpak",npc=5767,cave=true,
        ready="Bring the hides to Nalpak in the Wailing Caverns area.",rows={{"item",381767,6443,20,"Deviate Hide","Deviate Hides"}}},
    [1487]={name="Deviate Eradication",level=15,actor="Ebru",npc=5768,cave=true,
        ready="Report the four completed hunts to Ebru in the Wailing Caverns area.",rows={
        {"monster",381389,3636,7,"Deviate Ravager","Deviate Ravagers"},{"monster",381390,5755,7,"Deviate Viper","Deviate Vipers"},
        {"monster",381391,5761,7,"Deviate Shambler","Deviate Shamblers"},{"monster",381392,5056,7,"Deviate Dreadfang","Deviate Dreadfangs"}}},
    [1491]={name="Smart Drinks",level=13,actor="Mebok Mizzyrix",npc=3446,map=1413,where="Ratchet",
        ready="Bring the Wailing Essence to Mebok Mizzyrix in Ratchet.",rows={{"item",381552,6464,6,"Wailing Essence"}}},
    [6981]={name="The Glowing Shard",level=15,actor="Falla Sagewind",npc=8418,map=1413,starter=10441,
        rows={{"item",383907,10441,1,"Glowing Shard"}}},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tableOK(v) return plain(v) and type(v)=="table" end
local function field(v,k) if tableOK(v) and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function supported(id,p)
    local row=field(AT.ForeverLevelGuideQuests,id)
    local req=field(row,10)
    if field(row,1)~=p.level or field(row,3)~=718 or field(row,4)~=81 or field(row,9)~=p.name
        or not tableOK(req) or #req~=#p.rows
        or safe(AT.ForeverDungeonForQuest,id,"Wailing Caverns")~="Wailing Caverns" then return end
    for i,s in ipairs(p.rows) do
        if field(req[i],1)~=(s[1]=="item" and 2 or 1) or field(req[i],2)~=s[3] or field(req[i],3)~=s[4] then return end
    end
    return true
end
local function captionMatches(c,s,n)
    if type(c)~="string" then return false end
    local part=n.."/"..s[4]
    local function has(label)
        return label and (c==label or c==label..": "..part or c==label.." ("..part..")")
    end
    return has(s[5]) or has(s[6]) or s[1]=="monster" and has(s[5].." slain")
end
local function signedCredit(id,p,Q)
    local live=safe(Q and Q.GetQuestObjectives,id)
    if not tableOK(live) or #live~=#p.rows then return end
    local counts={}
    for _,row in ipairs(live) do
        local kind,n,need,done=field(row,"type"),field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        if type(n)~="number" or type(need)~="number" or n<0 or n>need or n%1~=0 or type(done)~="boolean" or done~=(n==need) then return end
        local ids,signed={},false
        for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId","creatureID","creatureId"}) do
            local v=row[key]
            if not plain(v) then return end
            if v~=nil then ids[key]=v;signed=true end
        end
        local pick,byName
        for i,s in ipairs(p.rows) do
            local named=captionMatches(field(row,"text"),s,n)
            if named then byName=i end
            if kind==s[1] and need==s[4] and (signed or named) then
                local agrees=true
                for key,v in pairs(ids)do
                    if (key:sub(1,4)=="item" and kind~="item") or (key:sub(1,8)=="creature" and kind~="monster")
                        or v~=(key:sub(1,9)=="objective" and s[2] or s[3]) then agrees=false;break end
                end
                if agrees then
                    if pick then return end
                    pick=i
                end
            end
        end
        if not pick or counts[pick]~=nil or byName and byName~=pick then return end
        counts[pick]=n
    end
    return counts
end
local function observedFallaDialog()
    -- ReadyForTurnIn can mean only that the shard item is present. Do not
    -- infer the Ratchet conversation from that, or accept a stale row
    -- label as proof the final recipient is the current interaction.
    if safe(IsInInstance)~=false or safe(C_Map and C_Map.GetBestMapForUnit,"player")~=1413
        or safe(GetQuestID)~=shard or not QuestFrame then return false end
    if safe(function()return QuestFrame:IsShown()end)~=true then return false end
    local questNPC,npc=safe(UnitGUID,"questnpc"),safe(UnitGUID,"npc")
    if type(questNPC)=="string" and type(npc)=="string" and questNPC~=npc then return false end
    local guid=questNPC or npc
    return type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))==8418
end
local function collectionLabel(id,p,counts)
    local labels={}
    for i,s in ipairs(p.rows)do
        if counts[i]<s[4] then labels[#labels+1]=("%s (%d/%d)"):format(s[6] or s[5],counts[i],s[4]) end
    end
    if #labels==0 then return end
    if id==959 then return "Recover the 99-Year-Old Port from Mad Magglish in Wailing Caverns." end
    if id==962 then return "Gather Serpentbloom plants in Wailing Caverns: "..labels[1].."." end
    if id==1486 then return "Gather Deviate Hides from deviate creatures: "..labels[1]:match("%b()").."." end
    if id==1491 then return "Gather Wailing Essence from ectoplasmic creatures: "..labels[1]:match("%b()").."." end
    return "Still needed in Wailing Caverns: "..table.concat(labels,", ").."."
end
function AT.GetWailingQuestEvidence(result,place,q,state,arrival)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(q,"name")~=p.name or field(place,"id")~="dungeon:wailing caverns"
        or field(place,"kind")~="dungeon" or not supported(id,p) then return end
    local lvl,guid,side,locale=safe(UnitLevel,"player"),safe(UnitGUID,"player"),safe(UnitFactionGroup,"player"),safe(GetLocale)
    if type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$") or type(lvl)~="number"
        or lvl<p.level or lvl>60 or lvl%1~=0 or lvl~=field(result,"level")
        or (side~="Horde" and side~="Alliance") or p.horde and side~="Horde"
        or (locale~="enUS" and locale~="enGB") then return end
    local Q=C_QuestLog
    if field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.IsQuestFlaggedCompleted,id)==true then return end
    local v={questID=id,canRoute=false,inside=field(arrival,"inside")==true and field(arrival,"instanceID")==43}
    v.note=id==shard and "Falla Sagewind is the documented final recipient. The Ratchet contact and completion of that clue are not inferred."
        or p.cave and "The named cave contact is verified; their exact interior floor is not."
        or "The recipient is outside the dungeon. Only unfinished quest counters are shown."
    local function step(stage,kind,label,actor)
        v.stage,v.handoffMap,v.cave=stage,p.map,p.cave
        v.next={questID=id,kind=kind,label=label,actor=actor,evidenceKind="quest_only",canRoute=false}
        return v
    end
    if id==shard and (state=="pickup" or state=="scout") and field(q,"journeyCarriedStartItem")==p.starter then
        if state=="pickup" and safe(AT.RecheckLevelGuideCarriedStarter,id,p.starter)==true then
            return step("shard_offer","pick_up","Open the Glowing Shard's current quest offer in your bags.")
        end
        return step("starter_unconfirmed","scout","Check whether the Glowing Shard currently offers this quest.")
    end
    if (state~="held" and state~="ready") or safe(Q and Q.IsOnQuest,id)~=true then return end
    local native=safe(Q and Q.ReadyForTurnIn,id)
    local ready=native==true or native==1
    local counts=signedCredit(id,p,Q)
    if not counts then return step("check_credit","check_remaining","Check the current quest objectives for "..p.name..".") end
    if id==shard then
        if counts[1]==0 then
            return step("shard_missing","check_remaining","Check the Glowing Shard in your bags. It has been observed from Mutanus in Wailing Caverns.")
        end
        if ready and observedFallaDialog() then
            return step("falla_handoff","turn_in","Give the Glowing Shard to Falla Sagewind in this quest dialog.","Falla Sagewind")
        end
        return step("ratchet_clue","check_remaining","Ask about the Glowing Shard in Ratchet, then follow the directions you are given.")
    end
    local remaining=collectionLabel(id,p,counts)
    if remaining then
        if state=="ready" or ready or (native~=false and native~=0) then
            return step("check_credit","check_remaining","Check the current quest objectives for "..p.name..".")
        end
        return step("collect","objectives",remaining)
    end
    if ready then return step("handoff","turn_in",p.ready,p.actor) end
    return step("check_credit","check_remaining","Check the quest log for turn-in credit before heading to "..p.actor..".")
end
