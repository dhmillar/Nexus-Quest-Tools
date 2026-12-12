local _,AT=...
-- Display-only fallback. Never use a quest's start, current map art, or
-- observed interaction XY as a payout location / route proof.
local scopedOwners={[92458]=true,[96984]=true,[95775]=true,[95647]=true,[95809]=true}
local function plain(x) return not issecretvalue or not issecretvalue(x) end
local function t(x) return plain(x) and type(x)=="table" end
local function f(x,k) if t(x) and k~=nil and plain(x[k]) then return x[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok then
        if not plain(a) then a=nil end;if not plain(b) then b=nil end
        return a,b
    end
end
local function id(x) return plain(x) and type(x)=="number" and x>0 and x<1e9 and x%1==0 end
local function name(x,limit) return plain(x) and type(x)=="string" and #x>0 and #x<=limit and not x:find("[%c$|]") end
local function same(a,b) return name(a,120) and name(b,120) and a:lower()==b:lower() end
local function matchingFaction(side,n) return n==0 or n==side end
local function dungeon(n) return name(n,120) and safe(AT.ForeverDungeonName,nil,n) or nil end
local function exactArea(map)
    if not id(map) then return end
    local c=safe(C_Map and C_Map.GetMapInfo,map)
    local label=f(c,"name")
    if f(c,"mapType")==3 and name(label,80) then return label end
end
local function compatibleObserve(qid,side)
    local chosen
    local records=f(AT.ObservedQuestTurnIns,qid)
    for _,row in ipairs(t(records) and records or {}) do
        local author=f(row,6)
        if matchingFaction(side,author) then
            local map,kind,npc,label=f(row,1),f(row,4),f(row,5),f(row,7)
            if kind~=1 or not id(map) or not id(npc) or not name(label,90)
                or (chosen and (chosen.mapID~=map or chosen.entity~=npc or not same(chosen.actor,label))) then return nil,true end
            chosen={mapID=map,entity=npc,actor=label,npc=true}
        elseif author~=1 and author~=2 then return nil,true end
    end
    return chosen,false
end
local function corroborates(records,qid,side,chosen)
    local list=f(records,qid)
    for _,x in ipairs(t(list) and list or {}) do
        local author=f(x,6)
        if matchingFaction(side,author) then
            local label=f(x,7)
            if f(x,1)~=chosen.mapID or f(x,4)~=1 or f(x,5)~=chosen.entity
                or name(label,90) and not same(label,chosen.actor) then return false end
        elseif author~=1 and author~=2 then return false end
    end
    return true
end
-- Structural evidence for a single real dungeon quest; phase admission
-- is separate below. Both carriers share native locale/faction guards.
function AT.GetDungeonRecipientEvidence(qid,placeName)
    if not id(qid) or scopedOwners[qid] or not name(placeName,100) then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side then return end
    local memberships=safe(AT.ForeverDungeonsForQuest,qid)
    local match
    for _,v in ipairs(t(memberships) and memberships or {}) do if v==placeName then match=true;break end end
    if not match then return end
    local observed,ambiguous=compatibleObserve(qid,side)
    if ambiguous then return end
    local ref=f(AT.ForeverTurnInAreaReferences,qid)
    if ref and matchingFaction(side,f(ref,4)) then
        local scope=f(ref,5) or f(ref,1)
        local actor,area,kind=f(ref,2),f(ref,1),f(ref,3)
        if dungeon(scope)==placeName and name(actor,90) and name(area,100) and type(kind)=="boolean" then
            -- Curated named room references may be NPCs or clickable
            -- objects. No unrelated sighting can be used to resolve one.
            if observed then return end
            return {placement="dungeon",scope=placeName,actor=actor,area=area,npc=kind,
                evidenceKind="scoped_dungeon_recipient",canRoute=false}
        end
        if observed and name(actor,90) and not same(observed.actor,actor) then return end
    end
    if not observed then return end
    local summary=f(AT.LevelGuideObjectiveSummaries,qid)
    local area=exactArea(observed.mapID)
    if not area or not name(summary,1600) or not summary:lower():find(observed.actor:lower(),1,true) then return end
    local db=AT.NQTDB
    if not corroborates(f(db,"VerifiedCompletionTurnIns"),qid,side,observed)
        or not corroborates(f(db,"TurnIns"),qid,side,observed)
        or not corroborates(AT.ForeverVerifiedEndpointReferences,qid,side,observed)
        or not corroborates(AT.ForeverSupplementalTurnInReferences,qid,side,observed)
        or not corroborates(AT.ForeverQuestNPCReferences,qid,side,observed)
        or not corroborates(AT.ForeverATTQuestNPCReferences,qid,side,observed) then return end
    observed.area,observed.placement,observed.evidenceKind,observed.canRoute=area,"outdoor_area","observed_recipient_area",false
    return observed
end

local reads=setmetatable({},{__mode="k"})
local function currentReady(qid)
    local Q=C_QuestLog
    if safe(Q and Q.IsOnQuest,qid)~=true or safe(Q and Q.IsQuestDisabledForSession,qid)==true
        or safe(Q and Q.IsFailed,qid)==true then return false end
    if safe(Q and Q.ReadyForTurnIn,qid)~=true and safe(Q and Q.IsComplete,qid)~=true then return false end
    -- Readable negative progress is not confidence. Saved, missing or
    -- secret rows do not become an affirmative witness on their own.
    local live=safe(Q and Q.GetQuestObjectives,qid)
    for _,r in ipairs(t(live) and live or {}) do if f(r,"finished")==false then return false end end
    return true
end
function AT.ResolveDungeonBrowseRecipient(result,place,quest,arrival)
    local qid=f(quest,"id")
    if not t(result) or not id(qid) or f(place,"kind")~="dungeon" or f(quest,"held")~=true or f(quest,"confirmed")~=true
        or f(quest,"status")~="Turn in" or f(quest,"journeyLiveIncomplete") or f(quest,"journeyFailed")
        or f(quest,"journeyUnavailable") or f(f(result,"hiddenQuestIDs"),qid) or f(f(result,"retiredPending"),qid) then return end
    local who,faction=safe(UnitGUID,"player"),safe(UnitFactionGroup,"player")
    if not name(who,120) or not AT.char or faction~="Horde" and faction~="Alliance" then return end
    local c=reads[result]
    if not c or c.who~=who or c.owner~=AT.char or c.faction~=faction then
        c={who=who,owner=AT.char,faction=faction,entries={}}
        reads[result]=c
    end
    local address=f(place,"name")
    if not name(address,100) then return end
    local key=address..":"..qid
    local e=c.entries[key]
    if e==nil then
        e=currentReady(qid) and AT.GetDungeonRecipientEvidence(qid,address) or false
        c.entries[key]=e or false
    end
    if not e then return end
    if e.placement=="outdoor_area" then return e end
    -- A room/interior target is never promoted on chart resemblance.
    -- Away from the exact same native instance, preserve the generic
    -- hand-in guidance and leave the trip/access to existing navigation.
    if f(arrival,"inside")~=true or not id(f(arrival,"instanceID")) then return end
    local inside,kind=safe(IsInInstance)
    local function nativeID() if GetInstanceInfo then return select(8,GetInstanceInfo()) end end
    if inside==true and kind=="party" and safe(nativeID)==arrival.instanceID
        and safe(AT.ForeverDungeonName,arrival.instanceID)==e.scope then return e end
end
