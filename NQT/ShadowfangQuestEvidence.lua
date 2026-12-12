local _,AT=...
-- Forever 71139 native quest credit. 70790, 70862 and 70938 separately
-- observe Book #6283 from object #36738 and Arugal's head #5442 from
-- NPC #4275. Native NPC takes identify Bel'dugur and Dawnweaver on
-- different charts. Efficient Games observations, CC BY 4.0.
local book,head,contact=1013,1014,1098
local profiles={
    [book]={name="The Book of Ur",level=16,item=6283,objective=381306,caption="The Book of Ur",alias="Book of Ur",
        actor="Keeper Bel'dugur",map=1458,where="the Undercity"},
    [head]={name="Arugal Must Die",level=18,item=5442,objective=380886,caption="Head of Arugal",alias="Arugal's Head",
        actor="Dalar Dawnweaver",map=1421,where="the Sepulcher"},
    [contact]={name="Deathstalkers in Shadowfang",level=18},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function field(v,k) if plain(v) and type(v)=="table" and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function supported(id,p)
    local row=field(AT.ForeverLevelGuideQuests,id)
    local req=field(row,10)
    if field(row,1)~=p.level or field(row,3)~=209 or field(row,4)~=81 or field(row,9)~=p.name
        or type(req)~="table" or safe(AT.ForeverDungeonForQuest,id,"Shadowfang Keep")~="Shadowfang Keep" then return end
    if not p.item then return #req==0 end
    return #req==1 and field(req[1],1)==2 and field(req[1],2)==p.item and field(req[1],3)==1
end
local function itemCredit(Q,id,p)
    local list=safe(Q and Q.GetQuestObjectives,id)
    if type(list)~="table" or #list~=1 then return end
    local row=list[1]
    local n,need,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
    if field(row,"type")~="item" or need~=1 or (n~=0 and n~=1) or type(done)~="boolean" or done~=(n==1) then return end
    local proof
    for _,k in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId","creatureID","creatureId"})do
        local v=row[k]
        if not plain(v) then return end
        if v~=nil then
            if k:sub(1,8)=="creature" or v~=(k:sub(1,9)=="objective" and p.objective or p.item) then return end
            proof=true
        end
    end
    if proof then return n end
    local caption=field(row,"text")
    for _,label in ipairs({p.caption,p.alias})do
        if caption==label or caption==label..": "..n.."/1" or caption==label.." ("..n.."/1)" then return n end
    end
end
function AT.GetShadowfangQuestEvidence(result,place,q,state,arrival)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(q,"name")~=p.name or field(place,"id")~="dungeon:shadowfang keep" or field(place,"kind")~="dungeon"
        or (state~="held" and state~="ready") or not supported(id,p) then return end
    local guid,level,locale=safe(UnitGUID,"player"),safe(UnitLevel,"player"),safe(GetLocale)
    if safe(UnitFactionGroup,"player")~="Horde" or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$")
        or type(level)~="number" or level<p.level or level>60 or level%1~=0 or level~=field(result,"level")
        or (locale~="enUS" and locale~="enGB") then return end
    local Q=C_QuestLog
    if safe(Q and Q.IsOnQuest,id)~=true or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true or safe(Q and Q.IsQuestFlaggedCompleted,id)==true
        or field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true then return end
    local client=safe(Q and Q.ReadyForTurnIn,id)
    local ready,pending=client==true or client==1,client==false or client==0
    local v={questID=id,inside=field(arrival,"inside")==true and field(arrival,"instanceID")==33,
        canRoute=false,handoffMap=p.map}
    v.note=id==book and "The Book of Ur is obtained from a book object, not an enemy drop."
        or id==head and "Arugal's head is a separate item credit; the handoff is in Silverpine."
        or "This is a scripted contact quest. No escort, room, or route is inferred."
    local function step(stage,kind,label,actor)
        v.stage=stage
        v.next={questID=id,kind=kind,label=label,actor=actor,evidenceKind="quest_only",canRoute=false}
        return v
    end
    local function check() return step("check_credit","check_remaining","Check the current quest log before traveling or turning in.") end
    if id==contact then
        if ready and v.inside then
            local ref=field(AT.ForeverTurnInAreaReferences,id)
            if field(ref,1)=="Shadowfang Keep" and field(ref,2)=="Deathstalker Vincent"
                and field(ref,3)==true and field(ref,4)==2 then
                return step("vincent_handoff","turn_in","Speak to Deathstalker Vincent in Shadowfang Keep.","Deathstalker Vincent")
            end
        end
        if state=="ready" or not pending then return check() end
        return step("find_contacts","objectives","Find Deathstalker Adamant and Deathstalker Vincent in Shadowfang Keep.")
    end
    local credit=itemCredit(Q,id,p)
    if credit==1 and ready then
        local label=id==book and "Bring the Book of Ur to " or "Bring Arugal's head to "
        return step(id==book and "book_handoff" or "head_handoff","turn_in",
            label..p.actor..(id==book and " in " or " at ")..p.where..".",p.actor)
    end
    if credit~=0 or state=="ready" or not pending then return check() end
    if id==book then return step("book_object","objectives","Retrieve the Book of Ur from the book object in Shadowfang Keep.") end
    return step("arugal_loot","objectives","Recover Arugal's head from Archmage Arugal in Shadowfang Keep.")
end
