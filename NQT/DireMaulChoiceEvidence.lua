local _,AT=...
-- Exact Forever 1.60.1.71139 quest recipes and objectives. Kromcrush is
-- optional for the selected suit quest; neither branch reads current wing.
local placeID,instanceID,northID,westID,treasureID,suitID="dungeon:dire maul",429,5518,7461,7877,18258
local north={
    {381690,14048,4,"Bolts of Runecloth"},
    {381691,8170,8,"Rugged Leather"},
    {381692,14341,2,"Rune Threads"},
    {381693,18240,1,"Ogre Tannin"},
}
local west={
    {381591,11496,1,"Immol'thar"},
    {381592,11486,1,"Prince Tortheldrin"},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tbl(v) return plain(v) and type(v)=="table" end
local function field(v,k) if tbl(v) and k~=nil and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function count(n)
    return plain(n) and type(n)=="number" and n>=0 and n<=100000 and n%1==0
end
local names={[northID]="The Gordok Ogre Suit",[westID]="The Madness Within",[treasureID]="The Treasure of the Shen'dralar"}
local function supports(id)
    local row=field(AT.ForeverLevelGuideQuests,id)
    if field(row,9)~=names[id] or field(row,1)~=56 or field(row,3)~=2557
        or safe(AT.ForeverDungeonForQuest,id,"Dire Maul")~="Dire Maul" then return end
    local req=field(row,10)
    if id==treasureID then return tbl(req) and #req==0 end
    local isItem=id==northID
    if isItem and field(field(AT.ForeverQuestItemOrigins,suitID),id)~=1 then return end
    local model=isItem and north or west
    if not tbl(req) or #req~=#model then return end
    for n,e in ipairs(model) do
        if field(req[n],1)~=(isItem and 2 or 1) or field(req[n],2)~=e[2] or field(req[n],3)~=e[3] then return end
    end
    return true
end
local function nativeInstance()
    if not IsInInstance or not GetInstanceInfo then return end
    local inside,kind=IsInInstance()
    if not plain(inside) or not plain(kind) or inside~=true or kind~="party" then return end
    local _,nativeKind,_,_,_,_,_,id=GetInstanceInfo()
    if plain(nativeKind) and nativeKind=="party" and plain(id) then return id end
end
local function identity(result)
    local guid,owner,level=safe(UnitGUID,"player"),AT.char,safe(UnitLevel,"player")
    local faction,locale=safe(UnitFactionGroup,"player"),safe(GetLocale)
    if not tbl(result) or type(guid)~="string" or guid=="" or not tbl(owner)
        or faction~="Alliance" and faction~="Horde" or locale~="enUS" and locale~="enGB"
        or not count(level) or level<56 or level~=field(result,"level") then return end
    return guid,owner,faction
end
local function carried(id)
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=safe(api,id,false,false,false,false)
    else n=safe(GetItemCount,id,false,false,false) end
    if count(n) then return n end
end
local function inventory()
    local n={}
    for i,part in ipairs(north) do n[i]=carried(part[2]) end
    n[5]=carried(suitID)
    return n
end
local cache=setmetatable({},{__mode="k"})
local function view(result,guid,owner,faction,cached)
    local c=cache[result]
    if c and c.guid==guid and c.owner==owner and c.faction==faction then return c end
    if not guid or cached then return end
    c={guid=guid,owner=owner,faction=faction,bags=inventory()}
    cache[result]=c
    return c
end
function AT.CheckDireMaulNorthBagChange(result)
    local guid,owner,faction=identity(result)
    local c=view(result,guid,owner,faction,true)
    if not c then return false end
    local now=inventory()
    local changed
    for i=1,5 do if now[i]~=c.bags[i] then changed=true end end
    c.bags=now
    return changed==true
end
local function objectiveState(id,model,item)
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not tbl(rows) or #rows==0 then return "unknown" end
    if #rows~=#model then return "conflict" end
    local seen,completed,unbound={},{},false
    for _,r in ipairs(rows) do
        if not tbl(r) then return "conflict" end
        local keys=item and {"itemID","itemId","objectID","objectId"} or {"monsterID","creatureID","creatureId","objectID","objectId"}
        local bindings={{"objectiveID",1},{"objectiveId",1}}
        for _,k in ipairs(keys) do bindings[#bindings+1]={k,2} end
        local matched
        for _,b in ipairs(bindings) do
            local v=r[b[1]]
            if not plain(v) then return "conflict" end
            if v~=nil then
                local which
                for j,e in ipairs(model) do if v==e[b[2]] then which=j;break end end
                if not which or matched and which~=matched then return "conflict" end
                matched=which
            end
        end
        local what,done,n,required=field(r,"type"),field(r,"finished"),field(r,"numFulfilled"),field(r,"numRequired")
        if what~=(item and "item" or "monster") or type(done)~="boolean" or not count(n) or not count(required)
            or required==0 or done~=(n>=required) then return "conflict" end
        if not matched then
            -- Keep checking signed rows: an unsigned row must not mask a
            -- conflicting actor/objective pair later in the same table.
            unbound=true
        else
            if seen[matched] or required~=model[matched][3] then return "conflict" end
            seen[matched],completed[matched]=true,done
        end
    end
    return unbound and "unknown" or "exact",completed
end
local function invalid(result,id)
    local Q=C_QuestLog
    return field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true or safe(Q and Q.IsFailed,id)==true
end
function AT.GetDireMaulChoiceEvidence(result,place,quest,status,arrival)
    local id=field(quest,"id")
    if field(place,"kind")~="dungeon" or field(place,"id")~=placeID or id==nil or not names[id]
        or field(quest,"name")~=names[id] or status~="held" and status~="ready"
        or invalid(result,id) then return end
    local guid,owner,faction=identity(result)
    local Q=C_QuestLog
    if not guid or not supports(id) or safe(Q and Q.IsOnQuest,id)~=true
        or safe(Q and Q.IsQuestFlaggedCompleted,id)==true then return end
    local state={questID=id,questWing=id==northID and "north" or "west",currentWing="unverified",
        canRoute=false,access="unverified",partyPlan="unverified",
        inside=field(arrival,"inside")==true and field(arrival,"instanceID")==instanceID and safe(nativeInstance)==instanceID or false}
    local function waypoint(stage,kind,label,actor)
        state.stage=stage
        state.next={kind=kind,label=label,questID=id,actor=actor,evidenceKind="dire_maul_quest_scene",canRoute=false}
        return state
    end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local canTurnIn=ready==true or ready==1 or ready==nil and status=="ready"
    if id==northID then
        local c=view(result,guid,owner,faction)
        local unknown,need,mats=nil,{},{}
        for i,e in ipairs(north) do
            local have=c.bags[i]
            if have==nil then unknown=true
            elseif have<e[3] then
                local missing=e[3]-have
                local name=e[4]
                if missing==1 and i==1 then name="Bolt of Runecloth" elseif missing==1 and i==3 then name="Rune Thread" end
                local label=(i==4 and "" or (missing.." "))..name
                need[#need+1]=label
                if i~=4 then mats[#mats+1]=label end
            end
        end
        if c.bags[5]~=nil then state.personalSuit=c.bags[5]>0 end
        state.missingCount=not unknown and #need or nil
        state.note=state.personalSuit and "Suit carried. Ask your group whether to spare Kromcrush." or
            "If your group wants to spare Kromcrush, the suit is one option. It is not required for a normal clear."
        if unknown then
            return waypoint("verify","quest_preparation","Check your four suit materials in the quest log. Carried quantities are not confirmed.")
        elseif #need>0 and canTurnIn then
            return waypoint("verify","check_remaining","Carried materials and quest readiness disagree. Check the quest log before returning to Knot.")
        elseif #mats>0 then
            return waypoint("materials","quest_preparation","For the optional suit, bring "..table.concat(mats,", ")..".")
        elseif #need>0 then
            return waypoint("tannin","quest_preparation","The three crafting materials are on hand. You still need Ogre Tannin for Knot.")
        end
        local mode,done=objectiveState(id,north,true)
        if mode=="conflict" or canTurnIn and mode=="exact" and not (done[1] and done[2] and done[3] and done[4]) then
            return waypoint("verify","check_remaining","Check the exact suit objectives before speaking with Knot Thimblejack.")
        end
        if canTurnIn then
            return waypoint("handoff","turn_in","Give the four materials to Knot Thimblejack in the Gordok wing.","Knot Thimblejack")
        end
        return waypoint("awaiting_credit","check_remaining","Materials on hand. Check the quest, then speak to Knot Thimblejack in the Gordok wing.","Knot Thimblejack")
    end
    if id==treasureID then
        if safe(Q and Q.IsQuestFlaggedCompleted,westID)~=true then return end
        state.note="This is the separate treasure reward, not another West-wing boss objective."
        return waypoint("treasure","quest_preparation","Find the Treasure of the Shen'dralar in the Athenaeum.","Treasure of the Shen'dralar")
    end
    local mode,done=objectiveState(id,west,false)
    state.note="West-wing quest steps, not live pylon or force-field readings."
    if mode~="exact" or canTurnIn and not (done[1] and done[2]) then
        return waypoint("verify","check_remaining","Verify the two boss credits: Immol'thar in the Prison, then Prince Tortheldrin in the Athenaeum.")
    end
    if done[1] and done[2] then
        return waypoint(canTurnIn and "handoff" or "credited",canTurnIn and "turn_in" or "check_remaining",
            canTurnIn and "Return to the Shen'dralar Ancient in the courtyard." or "Both bosses are credited. Check turn-in with the Shen'dralar Ancient in the courtyard.",
            "Shen'dralar Ancient")
    end
    if done[1] then
        return waypoint("prince","quest_preparation","Immol'thar is credited. Defeat Prince Tortheldrin in the Athenaeum.","Prince Tortheldrin")
    end
    return waypoint("pylons","quest_preparation",
        done[2] and "Immol'thar is still missing. Check the five pylon guardians before entering the Prison."
            or "Check the five pylon guardians, then defeat Immol'thar in the Prison.","Immol'thar")
end
