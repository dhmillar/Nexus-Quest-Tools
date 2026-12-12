local _,AT=...
-- Native 71139 quests, plus shipped native Satchel starter and exact
-- 70790/70862 native loot/recipient observations (Efficient Games CC BY 4.0).
-- Sources witness item identity, not a guaranteed drop, spawn or route.
local maur,troggs,satchel,books,hidden,heart=5722,5723,5724,5725,5728,5761
local profiles={
    [maur]={name="Searching for the Lost Satchel",rows={}},
    [troggs]={name="Testing an Enemy's Strength",actor="Rahauro",map=1456,area="Thunder Bluff",rows={
        {"monster",383908,11318,8,"Ragefire Trogg","Ragefire Troggs"},
        {"monster",383909,11319,8,"Ragefire Shaman","Ragefire Shamans"}}},
    -- The current raw archive omits this objective's indexed record.
    -- Require exact held quest + signed item 14381 or its exact native
    -- English caption. Never use the row's order or infer an equivalent.
    [satchel]={name="Returning the Lost Satchel",starter=14381,actor="Rahauro",map=1456,area="Thunder Bluff",
        rows={{"item",0,14381,1,"Lost Satchel"}}},
    [books]={name="The Power to Destroy...",actor="Varimathras",map=1458,area="Undercity",rows={
        {"item",383842,14395,1,"Spells of Shadow"},{"item",383843,14396,1,"Incantations from the Nether"}}},
    [hidden]={name="Hidden Enemies",actor="Thrall",map=1454,area="Orgrimmar",rows={
        {"monster",383650,11519,1,"Bazzalan"},{"monster",383651,11518,1,"Jergosh the Invoker"}}},
    [heart]={name="Slaying the Beast",actor="Neeru Fireblade",map=1454,area="Orgrimmar",
        rows={{"item",383681,14540,1,"Heart of Taragaman the Hungerer","Taragaman the Hungerer's Heart"}}},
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
    if field(row,1)~=9 or field(row,3)~=2437 or field(row,4)~=81 or field(row,9)~=p.name
        or not tableOK(req) or #req~=#p.rows
        or safe(AT.ForeverDungeonForQuest,id,"Ragefire Chasm")~="Ragefire Chasm" then return end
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
            if v~=nil then
                -- The satchel has signed item identity but no archived
                -- objective ID. An opaque ID is already rejected; a
                -- numeric ID can never replace the known item/caption.
                if id==satchel and key:sub(1,9)=="objective" then
                    if type(v)~="number" or v<1 or v>=math.huge or v%1~=0 then return end
                else ids[key]=v;signed=true end
            end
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
function AT.GetRagefireQuestEvidence(result,place,q,state,arrival)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(q,"name")~=p.name or field(place,"id")~="dungeon:ragefire chasm"
        or field(place,"kind")~="dungeon" or not supported(id,p) then return end
    local level,locale,guid=safe(UnitLevel,"player"),safe(GetLocale),safe(UnitGUID,"player")
    if safe(UnitFactionGroup,"player")~="Horde" or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$")
        or type(level)~="number" or level<9 or level>60 or level%1~=0 or level~=field(result,"level")
        or (locale~="enUS" and locale~="enGB") then return end
    local Q=C_QuestLog
    if safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.IsQuestFlaggedCompleted,id)==true or field(field(result,"hiddenQuestIDs"),id)==true
        or field(field(result,"retiredPending"),id)==true then return end
    local v={questID=id,inside=field(arrival,"inside")==true and field(arrival,"instanceID")==389,canRoute=false,handoffMap=p.map}
    v.note=id==maur and "Maur's body is a quest interaction, not an enemy or an escort."
        or id==satchel and "The bag offer and Rahauro's outside handoff are separate steps."
        or "Only unfinished quest credit is shown. A named source does not prove a route or guaranteed loot."
    local function step(stage,kind,label,actor)
        v.stage=stage
        v.next={questID=id,kind=kind,label=label,actor=actor,evidenceKind="quest_only",canRoute=false}
        return v
    end
    if id==satchel and (state=="pickup" or state=="scout") and field(q,"journeyCarriedStartItem")==p.starter then
        if state=="pickup" and safe(AT.RecheckLevelGuideCarriedStarter,id,p.starter)==true then
            return step("satchel_offer","pick_up","Open the current quest offer on the Lost Satchel in your bags.")
        end
        return step("starter_unconfirmed","scout","Check the Lost Satchel's current offer before continuing.")
    end
    if (state~="held" and state~="ready") or safe(Q and Q.IsOnQuest,id)~=true then return end
    local client=safe(Q and Q.ReadyForTurnIn,id)
    local ready,pending=client==true or client==1,client==false or client==0
    local function check()
        return step("check_credit","check_remaining","Check current quest credit for "..p.name.." before traveling or turning in.")
    end
    if id==maur then
        if ready and v.inside then
            local ref=field(AT.ForeverTurnInAreaReferences,id)
            if field(ref,1)=="Ragefire Chasm" and field(ref,2)=="Maur Grimtotem" and field(ref,3)==true
                and field(ref,4)==2 then
                return step("maur_handoff","turn_in","Finish the quest at Maur Grimtotem's body in Ragefire Chasm.","Maur Grimtotem")
            end
        end
        if state=="ready" or not pending then return check() end
        return step("maur_body","objectives","Search Maur Grimtotem's body for the lost satchel in Ragefire Chasm.")
    end
    local counts=signedCredit(id,p,Q)
    if not counts then return check() end
    local remaining={}
    for i,s in ipairs(p.rows)do
        if counts[i]<s[4] then
            local name=s[6] or s[5]
            remaining[#remaining+1]=s[4]>1 and ("%s (%d/%d)"):format(name,counts[i],s[4]) or name
        end
    end
    if #remaining==0 then
        if ready then return step("handoff","turn_in","Report to "..p.actor.." in "..p.area..".",p.actor) end
        return check()
    end
    if not pending or state=="ready" then return check() end
    if id==books then
        return step("collect","objectives","Recover "..table.concat(remaining," and ").." from Searing Blade Cultists and Warlocks in Ragefire Chasm.")
    elseif id==heart then
        return step("collect","objectives","Recover Taragaman's heart from Taragaman the Hungerer in Ragefire Chasm.")
    elseif id==satchel then
        return step("check_credit","check_remaining","Check your Lost Satchel quest item before heading to Rahauro.")
    end
    return step("collect","objectives","Still needed in Ragefire Chasm: "..table.concat(remaining,", ")..".")
end
