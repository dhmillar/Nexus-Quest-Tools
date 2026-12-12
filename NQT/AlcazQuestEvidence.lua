local _,AT=...
-- Native Forever 71139 quest observations (Efficient Games CC BY 4.0).
-- B71037 native loot verifies The Questioner #256236 -> Key #274029 and
-- Ca'zass #255997 -> Head #273883. B71037 native takes verify Eitrigg and
-- Ulka. Blizzard Forever hotfix #24315281: the entrance hand-in for Mason
-- applies AFTER he has been freed. Key credit is not rescue evidence.
local mason,treasure,horde,alliance,bands=96335,96337,96332,96381,96334
local profiles={
    [mason]={name="The Man in the Iron Chains",rows={{"item",472871,274029,1,"Ornate Shackle Key","Alcaz Shackle Key"}}},
    [treasure]={name="More Valuable Than Gold",starter=274077,rows={{"gameObject",472910,653847,1,"Find Mason Connery's Treasure"}}},
    [horde]={name="A Little Payback",side="Horde",actor="Sergeant Ulka",map=1445,place="Dustwallow Marsh",rows={
        {"monster",472861,255995,15,"Strashaz Soldier","Strashaz Soldiers"},
        {"monster",472862,255373,8,"Strashaz Enchantress","Strashaz Enchantresses"},
        {"item",472863,273883,1,"Ca'zass's Head","Tidemistress Ca'zass's Head"}}},
    [alliance]={name="A Bit of Wet Work",side="Alliance",actor="Sully McCleary",map=1445,place="Dustwallow Marsh",rows={
        {"monster",473005,255995,15,"Strashaz Soldier","Strashaz Soldiers"},
        {"monster",473006,255373,8,"Strashaz Enchantress","Strashaz Enchantresses"},
        {"item",473007,273883,1,"Ca'zass's Head","Tidemistress Ca'zass's Head"}}},
    [bands]={name="Blood Red Bandanas",side="Horde",actor="Eitrigg",map=1454,place="Orgrimmar",rows={
        {"item",472865,274028,8,"Blood Red Bandanas","Blood Red Bandana"}}},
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
    if field(row,1)~=48 or field(row,3)~=16620 or field(row,4)~=81 or field(row,9)~=p.name
        or not tableOK(req) or #req~=#p.rows
        or safe(AT.ForeverDungeonForQuest,id,"Alcaz Prison")~="Alcaz Prison" then return end
    for i,s in ipairs(p.rows) do
        local kind=s[1]=="gameObject" and 3 or s[1]=="item" and 2 or 1
        if field(req[i],1)~=kind or field(req[i],2)~=(kind==3 and 0 or s[3]) or field(req[i],3)~=s[4] then return end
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
function AT.GetAlcazQuestEvidence(result,place,q,state,arrival)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(q,"name")~=p.name or field(place,"id")~="dungeon:alcaz prison"
        or field(place,"kind")~="dungeon" or not supported(id,p) then return end
    local lvl,guid,side,locale=safe(UnitLevel,"player"),safe(UnitGUID,"player"),safe(UnitFactionGroup,"player"),safe(GetLocale)
    if type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$") or type(lvl)~="number"
        or lvl<48 or lvl>60 or lvl%1~=0 or lvl~=field(result,"level")
        or (side~="Horde" and side~="Alliance") or p.side and side~=p.side
        or (locale~="enUS" and locale~="enGB") then return end
    local Q=C_QuestLog
    if field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.IsQuestFlaggedCompleted,id)==true then return end
    local exactInside=field(arrival,"inside")==true and field(arrival,"instanceID")==2994
    local v={questID=id,inside=exactInside,canRoute=false}
    v.note=id==mason and "The key is not a prison entrance requirement or proof Mason has been rescued."
        or id==treasure and "The clue continues in Westfall, not back inside Alcaz Prison."
        or "Only unfinished quest credit is listed. The named recipient is not a route or a prison entrance."
    local function step(stage,kind,label,actor)
        v.stage,v.handoffMap=stage,p.map
        v.next={questID=id,kind=kind,label=label,actor=actor,evidenceKind="quest_only",canRoute=false}
        return v
    end
    if id==treasure and (state=="pickup" or state=="scout") and field(q,"journeyCarriedStartItem")==p.starter then
        if state=="pickup" and safe(AT.RecheckLevelGuideCarriedStarter,id,p.starter)==true then
            return step("note_offer","pick_up","Open the current quest offer on Mason Connery's note in your bags.")
        end
        return step("starter_unconfirmed","scout","Check the current quest offer on Mason Connery's note.")
    end
    -- After acceptance the native Westfall stage belongs to the existing
    -- outdoor adventure, not a competing selected dungeon objective.
    if id==treasure or (state~="held" and state~="ready") or safe(Q and Q.IsOnQuest,id)~=true then return end
    local counts=signedCredit(id,p,Q)
    local client=safe(Q and Q.ReadyForTurnIn,id)
    local ready,pending=client==true or client==1,client==false or client==0
    local function check()
        return step("check_credit","check_remaining","Check current quest credit for "..p.name..".")
    end
    if not counts then return check() end
    if id==mason then
        if counts[1]==0 then
            if not pending or state=="ready" then return check() end
            return step("recover_key","objectives","Recover the Ornate Shackle Key from The Questioner in Alcaz Prison.")
        end
        if not v.inside then return check() end
        if ready then
            return step("rescue_or_handoff","check_remaining",
                "If Mason has already been freed, speak to him at the entrance. Otherwise return to his cell with the key.","Mason Connery")
        end
        if not pending or state=="ready" then return check() end
        return step("free_mason","objectives","Use the key to free Mason if he is still in his cell near the final boss.","Mason Connery")
    end
    local remaining={}
    for i,s in ipairs(p.rows)do
        local have=counts[i]
        if have<s[4] then
            remaining[#remaining+1]=s[1]=="monster" and ("%s (%d/%d)"):format(s[6],have,s[4])
                or id==bands and ("Blood Red Bandanas (%d/8)"):format(have) or "Ca'zass's Head (0/1)"
        end
    end
    if #remaining==0 then
        if ready then return step("handoff","turn_in","Report to "..p.actor.." in "..p.place..".",p.actor) end
        return check()
    end
    if not pending or state=="ready" then return check() end
    return step("remaining","objectives","Still needed in Alcaz Prison: "..table.concat(remaining,", ")..".")
end
