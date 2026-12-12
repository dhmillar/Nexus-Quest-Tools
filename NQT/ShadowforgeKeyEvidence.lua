local _,AT=...
-- WoW Forever 1.60.1.71139 (Efficient Games CC BY 4.0): native Dark
-- Iron Legacy #3801 → #3802, item objective #382146 and reward #11000.
-- This describes an interior key quest, not the BRD dungeon entrance.
local placeID,instanceID,firstID,questID="dungeon:blackrock depths",230,3801,3802
local ironfelID,objectiveID,keyID=10999,382146,11000
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tbl(v) return plain(v) and type(v)=="table" end
local function field(v,k) if tbl(v) and k~=nil and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function whole(n)
    return plain(n) and type(n)=="number" and n>=0 and n<=100000 and n%1==0
end
local function supports()
    local cat=AT.ForeverLevelGuideQuests
    local a,b=field(cat,firstID),field(cat,questID)
    local objectives=field(b,10)
    return field(a,9)=="Dark Iron Legacy" and field(a,1)==48 and field(a,3)==1584
        and field(b,9)=="Dark Iron Legacy" and field(b,1)==48 and field(b,3)==1584
        and tbl(objectives) and #objectives==1 and field(objectives[1],1)==2
        and field(objectives[1],2)==ironfelID and field(objectives[1],3)==1
        and field(field(AT.ForeverQuestItemOrigins,keyID),questID)==1
        and safe(AT.ForeverDungeonForQuest,firstID,"Blackrock Depths")=="Blackrock Depths"
        and safe(AT.ForeverDungeonForQuest,questID,"Blackrock Depths")=="Blackrock Depths"
end
local function carried(id)
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=safe(api,id,false,false,false,false)
    else n=safe(GetItemCount,id,false,false,false) end
    if whole(n) then return n>0 end
end
local cache=setmetatable({},{__mode="k"})
local function identity(result)
    local guid,owner,level=safe(UnitGUID,"player"),AT.char,safe(UnitLevel,"player")
    local faction,locale=safe(UnitFactionGroup,"player"),safe(GetLocale)
    if not tbl(result) or type(guid)~="string" or guid=="" or not tbl(owner)
        or faction~="Alliance" and faction~="Horde" or locale~="enUS" and locale~="enGB"
        or not whole(level) or level<48 or level~=field(result,"level") then return end
    return guid,owner,faction
end
local function view(result,mode)
    local guid,owner,faction=identity(result)
    if not guid then return end
    local c=cache[result]
    if c and c.guid==guid and c.owner==owner and c.faction==faction then return c end
    if mode=="cached" or not supports() then return end
    c={guid=guid,owner=owner,faction=faction,key=carried(keyID),ironfel=carried(ironfelID)}
    cache[result]=c
    return c
end
function AT.CheckShadowforgeKeyBagChange(result)
    local c=view(result,"cached")
    if not c then return false end
    local key,ironfel=carried(keyID),carried(ironfelID)
    local changed=key~=c.key or ironfel~=c.ironfel
    c.key,c.ironfel=key,ironfel
    return changed
end
local function nativeInstance()
    if not GetInstanceInfo or not IsInInstance then return end
    local inside,kind=IsInInstance()
    if not plain(inside) or not plain(kind) or inside~=true or kind~="party" then return end
    local _,nativeType,_,_,_,_,_,id=GetInstanceInfo()
    if plain(nativeType) and nativeType=="party" and plain(id) then return id end
end
local function exactIronfel()
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,questID)
    if not tbl(rows) then return "unknown" end
    if #rows==0 then return "unknown" end
    local o=rows[1]
    if #rows~=1 or not tbl(o) then return "conflict" end
    local signed
    for _,entry in ipairs({{"objectiveID",objectiveID},{"objectiveId",objectiveID},{"itemID",ironfelID},{"itemId",ironfelID}}) do
        local v=o[entry[1]]
        if not plain(v) then return "conflict" end
        if v~=nil then
            if v~=entry[2] then return "conflict" end
            signed=true
        end
    end
    local what,done,count,required=field(o,"type"),field(o,"finished"),field(o,"numFulfilled"),field(o,"numRequired")
    if not signed then
        if what=="item" and (done==false or count==0) then return "unbound_pending" end
        return "unknown"
    end
    if what~="item" or required~=1 or type(done)~="boolean" or count~=(done and 1 or 0) then return "conflict" end
    return done and "credited" or "pending"
end
local function invalid(result,id)
    local Q=C_QuestLog
    return field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true or safe(Q and Q.IsFailed,id)==true
end
function AT.GetShadowforgeKeyEvidence(result,place,quest,status,arrival)
    if field(place,"kind")~="dungeon" or field(place,"id")~=placeID then return end
    local id=field(quest,"id")
    if id~=nil and id~=firstID and id~=questID then return end
    if id and (field(quest,"name")~="Dark Iron Legacy" or status~="held" and status~="ready") then return end
    if id and invalid(result,id) then return end
    local Q=C_QuestLog
    local done=safe(Q and Q.IsQuestFlaggedCompleted,questID)==true
    if id and (safe(Q and Q.IsOnQuest,id)~=true or safe(Q and Q.IsQuestFlaggedCompleted,id)==true) then return end
    local c=view(result)
    if not c then return end
    local state={questID=id,personalKey=c.key,ironfel=c.ironfel,canRoute=false,entrance="not_claimed",
        partyAccess="unverified",door="unverified",
        inside=field(arrival,"inside")==true and field(arrival,"instanceID")==instanceID and safe(nativeInstance)==instanceID or false}
    local optional="Shadowforge is an optional interior key; it does not verify a route, door, or party access."
    local function step(stage,kind,label,actor)
        state.stage=stage
        state.next={kind=kind,label=label,questID=id,actor=actor,evidenceKind="shadowforge_quest_scene",canRoute=false}
        return state
    end
    if not id then
        state.stage=c.key==true and "carried" or done and "awarded" or "overview"
        state.note=c.key==true and "Shadowforge Key carried. Interior door and party access are unverified."
            or done and "Key quest complete. Check whether the Shadowforge Key is on hand."
            or "Looking for the Shadowforge Key? Inspect Dark Iron Legacy. It is not an entry check."
        return state
    end
    state.note=optional
    if id==firstID then
        state.stage="introduction"
        -- Retain existing real ready/pickup evidence. These are instructions
        -- from the exact held quest, not a claim that the actor is visible.
        if status=="held" then
            return step("introduction","quest_preparation",
                "Speak with Franclorn Forgewright about the Shadowforge Key before the Ironfel step.","Franclorn Forgewright")
        end
        return state
    end
    local objective=exactIronfel()
    state.objectiveState=objective
    local ready=safe(Q and Q.ReadyForTurnIn,questID)
    local finished=status=="ready" or ready==true or ready==1 or objective=="credited"
    if c.ironfel==true and (objective=="credited" or finished and objective=="unknown") then
        return step("deliver","turn_in","Place Ironfel on Franclorn's statue at the Shrine of Thaurissan.",
            "Franclorn Forgewright's statue")
    end
    if finished or objective=="conflict" then
        return step("sync","check_remaining","Check Ironfel and the quest log before heading to the Shrine of Thaurissan.")
    end
    if c.ironfel==true then
        return step("sync","check_remaining","Syncing Ironfel with the quest log. Don't repeat the fight yet.")
    end
    if c.ironfel==false and objective=="pending" then
        return step("collect","quest_preparation",
            "Recover Ironfel from Fineous Darkvire in the Hall of Crafting, beyond the Ring of Law.","Fineous Darkvire")
    end
    return step("verify","quest_preparation",
        "Check your Ironfel objective: Fineous Darkvire in the Hall of Crafting, then the Shrine of Thaurissan.")
end
