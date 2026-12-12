local _,AT=...
-- Alliance #95925: supplied explorer's map #271770 / use #1289422
-- and five 71139 passive survey objectives, not five mobs to attack.
local qid,pid,gameID=95925,"dungeon:shaper's terrace",3001
local tool,spell,receiver,zone=271770,1289422,8256,1455
local landmarks={
    {471744,263458,"Pillar of Assimilation"},
    {471746,263277,"The Achromatic Crystal"},
    {471870,263461,"The Western Gates"},
    {471871,263460,"The Regrowth Vestibule"},
    {471872,263462,"The Unearthed Stone Watcher"},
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
local function supports()
    local d=f(AT.ForeverLevelGuideQuests,qid)
    local objs=f(d,10)
    if f(d,5)~="55155555b1354c4d" or f(d,9)~="Mapping the Way Forward"
        or not t(objs) or #objs~=5 or safe(AT.ForeverDungeonForQuest,qid)~="Shaper's Terrace"
        or f(f(AT.LevelGuideItemStarts,qid),1)~=tool or f(f(AT.ForeverQuestItemOrigins,tool),qid)~=2 then return end
    local p=f(f(AT.ForeverProvidedQuestUses,qid),1)
    if f(p,1)~=tool or f(p,2)~=spell then return end
    for i,v in ipairs(landmarks) do
        if f(objs[i],1)~=1 or f(objs[i],2)~=v[2] or f(objs[i],3)~=1 then return end
    end
    return true
end
local function progress()
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,qid)
    if not t(rows) or #rows~=5 then return end
    local observed={}
    for _,o in ipairs(rows) do
        if not t(o) then return end
        local ids={
            {1,"objectiveID"},{1,"objectiveId"},
            {2,"objectID"},{2,"objectId"},{2,"npcID"},{2,"creatureID"},{2,"monsterID"},
        }
        local found
        local text=f(o,"text")
        local title=type(text)=="string" and text:gsub(":%s*[01]%s*/%s*1%s*$","") or nil
        local kind=f(o,"type")
        if kind~="monster" and kind~="event" and kind~="object" then return end
        for i,v in ipairs(landmarks) do
            local matched=title==v[3]
            local contradiction=title~=nil and not matched
            for _,k in ipairs(ids) do
                local got=o[k[2]]
                if not plain(got) then return end
                if got~=nil then
                    if got==v[k[1]] then matched=true else contradiction=true end
                end
            end
            if matched and not contradiction then
                if found then return end
                found=i
            end
        end
        local done,amount,required=f(o,"finished"),f(o,"numFulfilled"),f(o,"numRequired")
        if not found or type(done)~="boolean" or observed[found]~=nil
            or required~=nil and required~=1 or amount~=nil and amount~=(done and 1 or 0) then return end
        observed[found]=done
    end
    local remaining={}
    for i,v in ipairs(landmarks) do
        if observed[i]==nil then return end
        if not observed[i] then remaining[#remaining+1]=v[3] end
    end
    return {remaining=remaining,mapped=5-#remaining}
end
local cache=setmetatable({},{__mode="k"})
local function current(result,witness)
    local guid,owner=safe(UnitGUID,"player"),AT.char
    if type(guid)~="string" or guid=="" or not owner then return end
    local c=cache[result]
    if not c or c.owner~=owner or c.guid~=guid then
        c={owner=owner,guid=guid,seen=witness and progress() or false,probed=witness};cache[result]=c
    elseif witness and not c.probed then
        c.probed=true;c.seen=progress()
    end
    return c.seen
end
local function recipient()
    local name="Curator Thorius"
    local rows=f(AT.ForeverSupplementalTurnInReferences,qid)
    if not t(rows) or #rows~=1 then return end
    local r=rows[1]
    if f(r,1)~=zone or f(r,4)~=1 or f(r,5)~=receiver or f(r,6)~=1 or f(r,7)~=name then return end
    local function noConflict(records)
        for _,p in ipairs(f(records,qid) or {}) do
            if f(p,6)~=2 and (f(p,1)~=zone or f(p,4)~=1 or f(p,5)~=receiver or f(p,7)~=name) then return false end
        end
        return true
    end
    if not noConflict(AT.ObservedQuestTurnIns) or not noConflict(AT.ForeverVerifiedEndpointReferences)
        or not noConflict(f(AT.NQTDB,"VerifiedCompletionTurnIns")) or not noConflict(f(AT.NQTDB,"TurnIns")) then return end
    local m=safe(C_Map and C_Map.GetMapInfo,zone)
    local area=f(m,"name")
    if f(m,"mapType")==3 and area=="Ironforge" then
        return {actor=name,entity=receiver,mapID=zone,area=area,npc=true,
            placement="outdoor_area",evidenceKind="verified_recipient_area",canRoute=false}
    end
end

function AT.GetShaperLandmarkEvidence(result,place,quest,status,arrival)
    local Q=C_QuestLog
    if not t(result) or f(place,"id")~=pid or f(place,"kind")~="dungeon" or f(quest,"id")~=qid
        or f(quest,"confirmed")~=true or f(quest,"journeyFailed") or f(quest,"journeyUnavailable")
        or f(f(result,"hiddenQuestIDs"),qid) or f(f(result,"retiredPending"),qid)
        or safe(UnitFactionGroup,"player")~="Alliance" or safe(Q and Q.IsQuestDisabledForSession,qid)==true
        or safe(Q and Q.IsFailed,qid)==true then return end
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or not supports() then return end
    local held=safe(Q and Q.IsOnQuest,qid)
    if status=="pickup" and held==false and f(quest,"status")=="Pick up" and f(quest,"held")~=true
        and f(quest,"locked")~=true and not f(quest,"waitingForSpace")
        and f(result,"pickupCapacity")~="full" and f(result,"pickupCapacity")~="unknown"
        and safe(Q and Q.IsQuestFlaggedCompleted,qid)==false and not f(f(AT.char,"levelGuideTurnIns"),qid) then
        return {questID=qid,scope="quest_only",phase="pickup",canRoute=false,
            note="After pickup: Bring the explorer's map to Shaper's Terrace."}
    end
    if held~=true or f(quest,"held")~=true or (status~="held" and status~="ready") then return end
    local ready=safe(Q and Q.ReadyForTurnIn,qid)==true or safe(Q and Q.IsComplete,qid)==true
    local inside,kind=safe(IsInInstance)
    local function nativeID() if GetInstanceInfo then return select(8,GetInstanceInfo()) end end
    local active=inside==true and kind=="party" and f(arrival,"inside")==true and f(arrival,"instanceID")==gameID
        and safe(nativeID)==gameID
    local state=current(result,active or status=="ready")
    local e={questID=qid,scope="quest_only",isEntranceRequirement=false,canRoute=false}
    if status=="ready" and ready then
        if not state or state.mapped~=5 then return end
        e.phase="ready";e.recipient=recipient();return e
    end
    if status~="held" or ready then return end
    e.phase="preparation";e.note="Quest preparation: Bring the explorer's map."
    if not active then
        e.activeLabel="Use the explorer's map on landmarks inside Shaper's Terrace."
    elseif not state then
        e.phase="reference"
    elseif state.mapped==5 then
        e.phase="objectives"
        e.note="All five landmarks are recorded."
        e.activeLabel="Check that the quest is ready before returning to Ironforge."
    else
        e.phase="objectives";e.remainingLandmarks=state.remaining
        e.activeLabel=("%d/5 mapped. Use the explorer's map at remaining landmarks."):format(state.mapped)
        if #state.remaining<=2 then e.note="Remaining: "..table.concat(state.remaining," and ").."."
        else e.note="Remaining: "..table.concat(state.remaining,", ").."." end
    end
    return e
end
