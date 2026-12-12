local _,AT=...
-- The native English #80411 summary explicitly requires a solo job.
-- Blizzard Forever hotfixes #24315281 corroborate the distinct quest
-- version of Zul'Farrak. A normal chart/instance ID cannot identify it.
local questID,talismanID,objectiveID,ordinaryInstance=80411,217609,447907,209
local title,placeID="The Talisman of Kazdor","dungeon:zul'farrak"
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tbl(v) return plain(v) and type(v)=="table" end
local function field(v,k) if tbl(v) and k~=nil and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function whole(n) return plain(n) and type(n)=="number" and n>=0 and n<=100000 and n%1==0 end
local function class() if UnitClass then return select(3,UnitClass("player")) end end
local function supports()
    local row=field(AT.ForeverLevelGuideQuests,questID)
    local req=field(row,10)
    local native=field(AT.LevelGuideObjectiveSummaries,questID)
    return field(row,9)==title and field(row,1)==45 and tbl(req) and #req==1
        and field(req[1],1)==2 and field(req[1],2)==talismanID and field(req[1],3)==1
        and type(native)=="string" and native:find("You must complete the job alone.",1,true)
        and native:find("Fahrad at Ravenholdt Manor",1,true)
        and safe(AT.ForeverDungeonForQuest,questID,"Zul'Farrak")=="Zul'Farrak"
end
local function identity(result)
    local guid,owner=safe(UnitGUID,"player"),AT.char
    local side,locale,level=safe(UnitFactionGroup,"player"),safe(GetLocale),safe(UnitLevel,"player")
    if not tbl(result) or type(guid)~="string" or guid=="" or not tbl(owner)
        or side~="Alliance" and side~="Horde" or locale~="enUS" and locale~="enGB"
        or not whole(level) or level<45 or level~=field(result,"level") or safe(class)~=4 then return end
    return guid,owner,side
end
local function invalid(result)
    local Q=C_QuestLog
    return field(field(result,"hiddenQuestIDs"),questID)==true or field(field(result,"retiredPending"),questID)==true
        or safe(Q and Q.IsQuestDisabledForSession,questID)==true or safe(Q and Q.IsFailed,questID)==true
        or safe(Q and Q.IsOnQuest,questID)~=true or safe(Q and Q.IsQuestFlaggedCompleted,questID)==true
end
local function carried()
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=safe(api,talismanID,false,false,false,false)
    else n=safe(GetItemCount,talismanID,false,false,false) end
    if whole(n) then return n>0 end
end
local cache=setmetatable({},{__mode="k"})
local function view(result,onlyCached)
    local guid,owner,side=identity(result)
    if not guid then return end
    local c=cache[result]
    if c and c.guid==guid and c.owner==owner and c.side==side then return c end
    if onlyCached or not supports() then return end
    c={guid=guid,owner=owner,side=side,hasItem=carried()}
    cache[result]=c
    return c
end
function AT.CheckKazdorSoloBagChange(result)
    if invalid(result) then return false end
    local c=view(result,true)
    if not c then return false end
    local now=carried()
    local changed=now~=c.hasItem
    c.hasItem=now
    return changed
end
local function group()
    local n,inGroup,inRaid=safe(GetNumGroupMembers),safe(IsInGroup),safe(IsInRaid)
    if inRaid==true or inGroup==true and whole(n) and n>=2 and n<=40 then return "grouped" end
    if inGroup==false and inRaid==false and (n==0 or n==1) then return "solo" end
    return "unknown"
end
local function nativeID()
    if GetInstanceInfo then
        local _,kind,_,_,_,_,_,id=GetInstanceInfo()
        if plain(kind) and kind=="party" and plain(id) then return id end
    end
end
local function credit()
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,questID)
    if not tbl(rows) or #rows==0 then return "unknown" end
    local o=rows[1]
    if #rows~=1 or not tbl(o) then return "conflict" end
    local signed
    for _,k in ipairs({{"objectiveID",objectiveID},{"objectiveId",objectiveID},
        {"itemID",talismanID},{"itemId",talismanID},{"objectID",talismanID},{"objectId",talismanID}}) do
        local v=o[k[1]]
        if not plain(v) then return "conflict" end
        if v~=nil then
            if v~=k[2] then return "conflict" end
            signed=true
        end
    end
    local done,n,total=field(o,"finished"),field(o,"numFulfilled"),field(o,"numRequired")
    if field(o,"type")~="item" or type(done)~="boolean" or total~=1 or n~=(done and 1 or 0) then return "conflict" end
    local text=field(o,"text")
    if text=="Talisman of Kazdor" or text=="The Talisman of Kazdor"
        or text=="Talisman of Kazdor: "..(done and "1/1" or "0/1")
        or text=="The Talisman of Kazdor: "..(done and "1/1" or "0/1") then signed=true end
    if not signed then return done and "unknown" or "unbound_pending" end
    return done and "credited" or "pending"
end
function AT.GetKazdorSoloEvidence(result,place,quest,status)
    if field(place,"kind")~="dungeon" or field(place,"id")~=placeID
        or field(quest,"id")~=questID or field(quest,"name")~=title
        or status~="held" and status~="ready" or invalid(result) then return end
    local c=view(result)
    if not c then return end
    local inside=safe(IsInInstance)
    local visit=inside==false and "outside"
        or inside==true and safe(nativeID)==ordinaryInstance and "normal_id_only" or "other_or_unknown"
    local state={questID=questID,group=group(),variant="unverified",access="unverified",
        canRoute=false,visit=visit,carried=c.hasItem,
        note="Solo Rogue assignment. An ordinary dungeon map does not confirm the quest version."}
    local function step(stage,kind,label,actor)
        state.stage=stage
        state.next={kind=kind,label=label,actor=actor,questID=questID,evidenceKind="kazdor_solo_quest",canRoute=false}
        return state
    end
    local Q=C_QuestLog
    local ready=safe(Q and Q.ReadyForTurnIn,questID)
    local canTurnIn=ready==true or ready==1 or ready==nil and status=="ready"
    local itemState=credit()
    if itemState=="conflict" then
        return step("sync","check_remaining","Check the Talisman and the exact quest objective before continuing.")
    elseif c.hasItem==true then
        if canTurnIn and (itemState=="credited" or itemState=="unknown") then
            return step("handoff","turn_in","Bring the Talisman to Fahrad at Ravenholdt Manor.","Fahrad")
        end
        return step("sync","check_remaining","Talisman on hand. Check the quest log; don't repeat the run yet.")
    elseif canTurnIn or itemState=="credited" then
        return step("sync","check_remaining","Check the Talisman in your bags. Do not restart solely because the map suggests it.")
    elseif c.hasItem==nil then
        return step("item_unknown","check_remaining","Check whether you already have the Talisman before starting another run.")
    end
    if state.group=="grouped" then
        return step("grouped","quest_preparation","You're currently grouped. Do this quest alone; don't take your party into the regular run.")
    elseif state.group~="solo" then
        return step("group_unknown","check_remaining","Verify you're not grouped before attempting the solo quest.")
    elseif visit=="outside" then
        return step("solo_entry","quest_preparation","Enter Zul'Farrak alone for the Talisman of Kazdor.")
    elseif visit=="normal_id_only" then
        return step("check_variant","instance_check","Verify this is the solo quest version before searching for the Talisman.")
    end
    return step("check_visit","instance_check","Can't verify the current instance. Check the solo quest assignment before searching.")
end
