local _,AT=...
-- 71139 native quest IDs, distinct parts and awarded Seal. Blizzard's
-- Forever raid guide #24303009 names both faction blood quests in Upper.
-- Do not infer a player's wing from the shared Blackrock Spire instance ID.
local pid,instanceID,finalID,forgedID="dungeon:blackrock spire",229,12344,12324
local upper={
    [6502]={"Alliance","Drakefire Amulet",16663},
    [6602]={"Horde","Blood of the Black Dragon Champion",16663},
    [7761]={false,"Blackhand's Command"},
}
local parts={
    {383549,12336,"Spirestone from Highlord Omokk"},
    {383550,12335,"Smolderthorn from War Master Voone"},
    {383551,12337,"Bloodaxe from Overlord Wyrmthalak"},
    {383552,12219,"the Unadorned Seal"},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function t(v) return plain(v) and type(v)=="table" end
local function f(v,k) if t(v) and k~=nil and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok then
        if not plain(a) then a=nil end;if not plain(b) then b=nil end
        return a,b
    end
end
local function whole(n) return plain(n) and type(n)=="number" and n>=0 and n<=100000 and n%1==0 end
local function supports()
    local catalog=AT.ForeverLevelGuideQuests
    local a,b=f(catalog,4742),f(catalog,4743)
    if f(a,9)~="Seal of Ascension" or f(b,9)~="Seal of Ascension"
        or f(f(AT.ForeverQuestItemOrigins,finalID),4743)~=1
        or f(f(AT.LevelGuideItemStarts,4743),1)~=12339 then return end
    local ar,br=f(a,10),f(b,10)
    if not t(ar) or #ar~=4 or not t(br) or #br~=1 or f(br[1],1)~=2
        or f(br[1],2)~=forgedID or f(br[1],3)~=1 then return end
    for i,r in ipairs(parts) do
        if f(ar[i],1)~=2 or f(ar[i],2)~=r[2] or f(ar[i],3)~=1 then return end
    end
    for id,p in pairs(upper) do
        local r=f(catalog,id)
        if f(r,9)~=p[2] or safe(AT.ForeverDungeonForQuest,id,"Blackrock Spire")~="Blackrock Spire" then return end
        if p[3] and f(f(f(r,10),1),2)~=p[3] then return end
    end
    return true
end
local function carried(id)
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=safe(api,id,false,false,false,false)
    else n=safe(GetItemCount,id,false,false,false) end
    if whole(n) then return n>0 end
end
local function seals()
    local final,forged=carried(finalID),carried(forgedID)
    if final then return "final_carried" end
    if forged then return "intermediate_carried" end
    return "not_verified"
end
local function groupState(arrival)
    local ctx={wing="unverified",door="unverified",questCredit="unverified",groupAccess="unverified"}
    local count,raid=safe(GetNumGroupMembers),safe(IsInRaid)
    if whole(count) and count<=40 and (raid==false or raid==true) then
        ctx.members=count
        ctx.groupKind=count<=1 and not raid and "solo" or raid and "raid" or "party"
    end
    local function native()
        if not GetInstanceInfo then return end
        local _,kind,_,_,cap,_,_,id=GetInstanceInfo()
        if kind=="party" then return cap,id end
    end
    local inside,kind=safe(IsInInstance)
    if inside==true and kind=="party" and f(arrival,"inside")==true and f(arrival,"instanceID")==instanceID then
        local cap,id=safe(native)
        if id==instanceID then
            ctx.insideThisVisit=true
            if whole(cap) and cap>=2 and cap<=40 then ctx.reportedCap=cap end
        end
    end
    return ctx
end
local function phase(result,id)
    local Q=C_QuestLog
    if f(f(result,"hiddenQuestIDs"),id)==true or f(f(result,"retiredPending"),id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true or safe(Q and Q.IsFailed,id)==true then return end
    return safe(Q and Q.IsOnQuest,id)==true
end
local function exactParts()
    local Q=C_QuestLog
    local a=safe(Q and Q.GetQuestObjectives,4742)
    if not t(a) or #a~=4 then return end
    local got={}
    for _,o in ipairs(a) do
        if not t(o) then return end
        local found
        for i,p in ipairs(parts) do
            local hit,bad=false,false
            for _,k in ipairs({{1,"objectiveID"},{1,"objectiveId"},{2,"itemID"},{2,"itemId"}}) do
                local v=o[k[2]]
                if not plain(v) then return end
                if v~=nil then if v==p[k[1]] then hit=true else bad=true end end
            end
            if hit and not bad then if found then return end;found=i end
        end
        local done,n=f(o,"finished"),f(o,"numFulfilled")
        if not found or got[found]~=nil or type(done)~="boolean" or f(o,"numRequired")~=1 or n~=(done and 1 or 0) then return end
        got[found]=done
    end
    local need={}
    for i,p in ipairs(parts) do
        if got[i]==nil then return end
        if not got[i] then need[#need+1]=p[3] end
    end
    return need
end
local cache=setmetatable({},{__mode="k"})
local function view(result)
    local guid,owner=safe(UnitGUID,"player"),AT.char
    local faction,locale=safe(UnitFactionGroup,"player"),safe(GetLocale)
    if not t(result) or type(guid)~="string" or guid=="" or not owner
        or faction~="Alliance" and faction~="Horde" or locale~="enUS" and locale~="enGB" then return end
    local c=cache[result]
    if not c or c.guid~=guid or c.owner~=owner or c.faction~=faction then
        if not supports() then return end
        c={guid=guid,owner=owner,faction=faction,seal=seals()};cache[result]=c
    end
    return c
end
function AT.CheckBlackrockSpireSealChange(result)
    local c=cache[result]
    if not c or c~=view(result) then return false end
    local change=seals()
    if change==c.seal then return false end
    c.seal=change
    return true
end
function AT.GetBlackrockSpireReadiness(result,place,quest,status,arrival)
    if f(place,"kind")~="dungeon" or f(place,"id")~=pid then return end
    local id=f(quest,"id")
    local expected=upper[id]
    if id~=nil and id~=4742 and not expected then return end
    local c=view(result)
    if not c or expected and expected[1] and expected[1]~=c.faction then return end
    local state=groupState(arrival)
    state.scope="upper_wing_access_check"
    state.personalSeal=c.seal
    state.canRoute=false
    state.note=c.seal=="final_carried" and "Awarded Seal of Ascension carried. Upper door and party access are unverified."
        or c.seal=="intermediate_carried" and "Forged Seal carried; that is not the awarded Seal. Check Upper door access with your group."
        or "Check the Seal of Ascension with your group for the Upper wing."
    if id==4742 then
        state.scope="lower_wing_seal_materials"
        state.note="This is the lower-wing collection step, not the awarded Seal."
        if status~="held" or not phase(result,id) then return state end
        if not c.partsProbed then c.partsProbed=true;c.missing=exactParts() end
        local missing=c.missing
        state.stage="preparation"
        if missing and #missing>0 then
            state.label=("%d/4 Seal parts. Continue collecting the missing pieces in Lower Blackrock Spire."):format(4-#missing)
            local detail=#missing<=2 and table.concat(missing,", ")
                or table.concat(missing,", ",1,2)..(" and %d more"):format(#missing-2)
            state.note="Missing: "..detail.."."
            return state
        elseif missing then
            state.label="All four Seal parts are credited. Check that Seal of Ascension is ready for Vaelan."
            state.note="This is the lower-wing collection step, not the awarded Seal."
            return state
        end
        state.label="Collect the Unadorned Seal and three command gems in Lower Blackrock Spire."
        state.note="Bring the four pieces to Vaelan. This is not an upper-wing pickup."
        return state
    end
    if not expected or status~="held" or not phase(result,id) then return state end
    state.stage="preparation"
    local n=state.members
    if n and state.reportedCap and n>state.reportedCap then
        state.label=("Your group has %d; this instance reports %d spots. Check the roster before continuing."):format(n,state.reportedCap)
    elseif n and state.groupKind=="raid" then
        state.label=("Raid size: %d. Check Upper-wing quest credit before continuing."):format(n)
    elseif not state.insideThisVisit then
        state.label="Plan for Upper Blackrock Spire. Check the group's door access and quest credit."
    else
        state.label="Find General Drakkisath in the Upper wing. Confirm the wing and party quest credit."
    end
    return state
end
