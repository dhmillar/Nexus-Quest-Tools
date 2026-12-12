local _,AT=...
-- Forever native quest #4123 (71139): all relic coffers -> Doomgrip ->
-- secret safe -> Heart. The export does not prove key count, safe open
-- state or room geometry. The only optional live witness is current target.
local id,itemID,objectiveID,instanceID,guardID=4123,11309,383232,230,9476
local title,placeID,guard="The Heart of the Mountain","dungeon:blackrock depths","Watchman Doomgrip"
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tbl(v) return plain(v) and type(v)=="table" end
local function f(v,k) if tbl(v) and k~=nil and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function whole(n) return plain(n) and type(n)=="number" and n>=0 and n<=100000 and n%1==0 end
local function supports()
    local q=f(AT.ForeverLevelGuideQuests,id)
    local req=f(q,10)
    return f(q,9)==title and f(q,1)==50 and f(q,3)==1584 and tbl(req) and #req==1
        and f(req[1],1)==2 and f(req[1],2)==itemID and f(req[1],3)==1
        and safe(AT.ForeverDungeonForQuest,id,"Blackrock Depths")=="Blackrock Depths"
end
local function nativeInstance()
    if not IsInInstance or not GetInstanceInfo then return end
    local inside,kind=IsInInstance()
    if not plain(inside) or inside~=true or not plain(kind) or kind~="party" then return end
    local _,actual,_,_,_,_,_,map=GetInstanceInfo()
    if plain(actual) and actual=="party" and plain(map) then return map end
end
local function invalid(result)
    local Q=C_QuestLog
    return f(f(result,"hiddenQuestIDs"),id)==true or f(f(result,"retiredPending"),id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsOnQuest,id)~=true or safe(Q and Q.IsQuestFlaggedCompleted,id)==true
end
local function targetWitness(inVault)
    if not inVault or f(f(f(AT.QuestMobData,"creatures"),guardID),1)~=guard
        or safe(UnitExists,"target")~=true or safe(UnitName,"target")~=guard then return "none" end
    local guid=safe(UnitGUID,"target")
    if type(guid)~="string"
        or tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%da-fA-F]+$"))~=guardID then return "none" end
    local dead=safe(UnitIsDead,"target")
    if dead==true then return "dead" elseif dead==false then return "alive" end
    return "none"
end
function AT.GetBlackVaultTargetWitness()
    return targetWitness(safe(nativeInstance)==instanceID)
end
local function carried()
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=safe(api,itemID,false,false,false,false)
    else n=safe(GetItemCount,itemID,false,false,false) end
    if whole(n) then return n>0 end
end
local cache=setmetatable({},{__mode="k"})
local function view(result,cached)
    local guid,owner,level=safe(UnitGUID,"player"),AT.char,safe(UnitLevel,"player")
    local side,locale=safe(UnitFactionGroup,"player"),safe(GetLocale)
    if not tbl(result) or type(guid)~="string" or guid=="" or not tbl(owner)
        or side~="Alliance" and side~="Horde" or locale~="enUS" and locale~="enGB"
        or not whole(level) or level<50 or level~=f(result,"level") then return end
    local c=cache[result]
    if c and c.guid==guid and c.owner==owner and c.side==side then return c end
    if cached or not supports() then return end
    c={guid=guid,owner=owner,side=side,heart=carried()};cache[result]=c
    return c
end
function AT.CheckBlackVaultBagChange(result)
    if invalid(result) then return false end
    local c=view(result,true)
    if not c then return false end
    local now=carried()
    local changed=now~=c.heart
    c.heart=now
    return changed
end
local function credit()
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not tbl(rows) or #rows==0 then return "unknown" end
    local o=rows[1]
    if #rows~=1 or not tbl(o) then return "conflict" end
    local signed
    for _,k in ipairs({{"objectiveID",objectiveID},{"objectiveId",objectiveID},
        {"itemID",itemID},{"itemId",itemID},{"objectID",itemID},{"objectId",itemID}}) do
        local v=o[k[1]]
        if not plain(v) then return "conflict" end
        if v~=nil then
            if v~=k[2] then return "conflict" end
            signed=true
        end
    end
    local state,n,total=f(o,"finished"),f(o,"numFulfilled"),f(o,"numRequired")
    if f(o,"type")~="item" or type(state)~="boolean" or total~=1 or n~=(state and 1 or 0) then return "conflict" end
    local text=f(o,"text")
    if text=="Heart of the Mountain" or text=="The Heart of the Mountain"
        or text=="Heart of the Mountain: "..(state and "1/1" or "0/1")
        or text=="The Heart of the Mountain: "..(state and "1/1" or "0/1") then signed=true end
    if not signed then return state and "unknown" or "unbound_pending" end
    return state and "credited" or "pending"
end
function AT.GetBlackVaultEvidence(result,place,q,status)
    if f(place,"kind")~="dungeon" or f(place,"id")~=placeID or f(q,"id")~=id or f(q,"name")~=title
        or status~="held" and status~="ready" or invalid(result) then return end
    local c=view(result)
    if not c then return end
    local inside=safe(nativeInstance)==instanceID
    local state={questID=id,heart=c.heart,inside=inside,witness=targetWitness(inside),coffers="unverified",safe="unverified",
        canRoute=false,note="Lower Vault only. Coffer count and safe state are unverified."}
    local function step(stage,kind,label,actor)
        state.stage=stage
        state.next={kind=kind,label=label,actor=actor,questID=id,evidenceKind="lower_vault_quest_scene",canRoute=false}
        return state
    end
    local Q=C_QuestLog
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local canTurnIn=ready==true or ready==1 or ready==nil and status=="ready"
    local hasCredit=credit()
    if hasCredit=="conflict" then
        return step("sync","check_remaining","Check the Heart and exact quest objective before attempting the turn-in.")
    elseif c.heart==true then
        if canTurnIn and (hasCredit=="credited" or hasCredit=="unknown") then
            return step("handoff","turn_in","Bring the Heart of the Mountain to Maxwort Uberglint in the Burning Steppes.","Maxwort Uberglint")
        end
        return step("sync","check_remaining","Heart on hand. Check the quest log; don't reopen the Lower Vault.")
    elseif canTurnIn or hasCredit=="credited" then
        return step("sync","check_remaining","Check the Heart in your bags. Don't restart the vault sequence just to clear a stale marker.")
    elseif c.heart==nil then
        return step("item_unknown","check_remaining","Check whether you already have the Heart before attempting the vault again.")
    elseif state.witness=="dead" then
        return step("safe_check","quest_preparation","Doomgrip's corpse is targeted. Check the secret safe for the Heart.")
    elseif state.witness=="alive" then
        return step("guard_seen","quest_preparation","Watchman Doomgrip is targeted. Defeat him, then check the secret safe.",guard)
    elseif inside then
        return step("vault_sequence","quest_preparation","If Doomgrip hasn't appeared, open every relic coffer. After he falls, check the secret safe.")
    end
    return step("prep","quest_preparation","In the Lower Vault, open every relic coffer to summon Watchman Doomgrip, then check the secret safe.")
end
