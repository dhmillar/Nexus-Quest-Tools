local _,AT=...
local function public(v) return not issecretvalue or not issecretvalue(v) end
local function tbl(v) return public(v) and type(v)=="table" end
local function f(v,k) if tbl(v) and k~=nil and public(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok then
        if not public(a) then a=nil end;if not public(b) then b=nil end
        return a,b
    end
end
local function number(v) return public(v) and type(v)=="number" and v>=0 and v<1e9 and v%1==0 end
local function id(v) return number(v) and v>0 end
local function profile(qid,place)
    local p=f(AT.DungeonQuestPreparations,qid)
    local q=f(AT.ForeverLevelGuideQuests,qid)
    if not p or f(q,9)~=p[1] or f(place,"name")~=p[2]
        or safe(AT.ForeverDungeonForQuest,qid,p[2])~=p[2] then return end
    local item=f(f(AT.LevelGuideItemStarts,qid),1)
    -- 71139 records Blood of Innocents as supplied, even though the
    -- generic bag-start table rightly omits this exact pickup.
    if item~=p[3] and not (qid==5384 and item==nil) then return end
    local authored=f(q,10)
    if not tbl(authored) or #authored~=#p[6] then return end
    for i,o in ipairs(p[6]) do
        local tag,entity=o[1],o[3]
        -- The normalized historical schema records the freed spirits as
        -- scripted credit. Raw objective #382541 still binds creature #11122.
        if qid==5282 then tag,entity=3,0 end
        local actual=authored[i]
        if f(actual,1)~=tag or f(actual,2)~=entity or f(actual,3)~=o[4] then return end
    end
    return p
end
-- Stock QuestObjectiveInfo has no IDs. Limit text matching to independently
-- signed party-instance profiles with ordinary named kill/item counters.
-- The Challenge's proxy encounter caption is deliberately not in this set.
local stockInstances={[5127]=229,[8967]=429,[8968]=329,[8969]=289,
    [8990]=429,[8991]=329,[8992]=289,[8995]=229}
local function stockInstance(qid,instance,ready,complete)
    if stockInstances[qid]~=instance or ready~=false or complete~=false then return end
    local version,build=safe(GetBuildInfo)
    build=(type(build)=="number" or type(build)=="string") and tonumber(build) or nil
    if version=="1.60.1" and (build==71139 or build==71309 or build==71346)
        and safe(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted,qid)==false then return instance end
end
local function ordinaryLabel(value)
    return public(value) and type(value)=="string" and #value>0 and #value<=192
        and not value:find("[%c|]")
end
local function stockCaption(template,name,have,need)
    if not ordinaryLabel(template) then return end
    local remaining,positional=template:gsub("%%[123]%$[sd]","")
    if positional>0 then
        if positional~=3 or not template:find("%1$s",1,true) or not template:find("%2$d",1,true)
            or not template:find("%3$d",1,true) then return end
    else
        local names,counts
        remaining,names=remaining:gsub("%%s","")
        remaining,counts=remaining:gsub("%%d","")
        if names~=1 or counts~=2 then return end
    end
    if remaining:find("%",1,true) then return end
    return safe(format or string.format,template,name,have,need)
end
local function stockCounter(o,p,instance,kind)
    local text,amount,required,done=f(o,"text"),f(o,"numFulfilled"),f(o,"numRequired"),f(o,"finished")
    if not ordinaryLabel(text) or not number(amount) or not id(required) or amount>required
        or type(done)~="boolean" or done~=(amount==required) or (kind~=1 and kind~=2) then return end
    local template=kind==1 and QUEST_MONSTERS_KILLED or QUEST_ITEMS_NEEDED
    if kind==1 and not ordinaryLabel(QUEST_MONSTERS_KILLED) then return end
    local bosses=kind==1 and safe(AT.GetForeverDungeonBossFacts,instance)
    local match
    for _,r in ipairs(p[6]) do
        if kind==r[1] and required==r[4] then
            local name
            if kind==2 then
                name=f(AT.ForeverQuestItemNames,r[3])
                if not ordinaryLabel(name) or safe(C_Item and C_Item.GetItemNameByID,r[3])~=name then return end
            elseif tbl(bosses) then
                for _,b in ipairs(bosses) do
                    if f(b,1)==r[3] then
                        if name then return end
                        name=f(b,2)
                        if not ordinaryLabel(name) then return end
                    end
                end
            end
            if not ordinaryLabel(name) then return end
            if stockCaption(template,name,amount,required)==text then
                if match then return end
                match=r
            end
        end
    end
    return match
end
local function actualCounters(qid,p,stock)
    local Q=C_QuestLog
    local a=safe(Q and Q.GetQuestObjectives,qid)
    if not tbl(a) or #a~=#p[6] then return end
    local states,allDone,killed,killGoals={},true,0,0
    local textOnly
    for _,o in ipairs(a) do
        if not tbl(o) or not public(o.objectiveID) or not public(o.objectiveId) then return end
        local objective,alias=f(o,"objectiveID"),f(o,"objectiveId")
        if objective~=nil and alias~=nil and objective~=alias then return end
        local oID=objective or alias
        local info,exactId
        local kind=f(o,"type")
        if kind=="monster" or kind=="kill" then kind=1 elseif kind=="item" then kind=2
        elseif kind=="event" or kind=="object" or kind=="areatrigger" or kind=="areaTriggerEnter" then kind=3
        else kind=nil end
        local function fits(r)
            return kind==nil or kind==r[1] or qid==5282 and kind==3 and r[1]==1
        end
        for _,k in ipairs({"objectID","objectId","npcID","creatureID","monsterID","itemID","itemId"}) do
            if not public(o[k]) then return end
            local v=f(o,k)
            if v~=nil then
                if not id(v) or exactId and exactId~=v then return end
                exactId=v
            end
        end
        for _,r in ipairs(p[6]) do
            if fits(r) and (oID==r[2] and (exactId==nil or exactId==r[3])
                or oID==nil and exactId==r[3]) then
                if info then return end
                info=r
            end
        end
        if not info and oID==nil and exactId==nil and #a==1 and kind~=nil and fits(p[6][1])
            and f(o,"numRequired")==p[6][1][4] then
            -- The exact known quest has a single objective; some clients
            -- omit IDs. This cannot disambiguate multi-row/boss handoffs.
            info=p[6][1]
        end
        local fromText=false
        if not info and stock and #a>1 and oID==nil and exactId==nil then
            info=stockCounter(o,p,stock,kind)
            fromText=true
        end
        -- A mixed packet must not be upgraded by comparing just its readable rows.
        if not info or states[info[2]] or textOnly~=nil and fromText~=textOnly then return end
        textOnly=fromText
        local done,amount,required=f(o,"finished"),f(o,"numFulfilled"),f(o,"numRequired")
        if type(done)~="boolean" or required~=nil and required~=info[4]
            or amount~=nil and (not number(amount) or amount>info[4] or done~=(amount==info[4])) then return end
        states[info[2]]={done=done,amount=amount}
        allDone=allDone and done
        if info[1]==1 then killGoals=killGoals+1;if done then killed=killed+1 end end
    end
    if textOnly then
        local seen=0
        for index in pairs(a) do
            if not id(index) or index>#p[6] then return end
            seen=seen+1
        end
        for _,r in ipairs(p[6]) do if not states[r[2]] then return end end
        if seen~=#p[6] then return end
    end
    return {complete=allDone,allKills=killGoals>0 and killed==killGoals,states=states,stockCounters=textOnly==true}
end
local cache=setmetatable({},{__mode="k"})
local function progress(result,qid,p,owner,guid,stock)
    local c=cache[result]
    if not c or c.owner~=owner or c.guid~=guid then c={owner=owner,guid=guid,quests={}};cache[result]=c end
    local seen=c.quests[qid]
    if not seen or seen.stock~=stock then
        seen={stock=stock,value=actualCounters(qid,p,stock)};c.quests[qid]=seen
    end
    return seen.value
end
-- Give a carried-stock note only for a signed single tool, not a
-- supplied kit/container or multi-tool task. No bank, charges or bag scan.
local multiToolOrKit={[4743]=true,[7647]=true,[8995]=true,[97185]=true}
local function toolIsCurrent(q,item,kind)
    local sealGift=kind=="seal_gift" and q==4743 and item==12339
    if (multiToolOrKit[q] and not sealGift) or not id(item) or f(f(AT.ForeverQuestItemOrigins,item),q)~=2 then return false end
    local v,b=safe(GetBuildInfo)
    local build=(type(b)=="string" or type(b)=="number") and tonumber(b) or nil
    return v=="1.60.1" and (build==71139 or build==71309 or build==71346)
end
local function carriedState(item,unique)
    local n=safe(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false,false,false)
    if not number(n) or unique and n>1 then return "unknown" end
    return n>0 and "carried" or "absent"
end
local function pendingTool(q,live)
    if not live or live.complete or live.allKills then return false end
    -- #5127's used pike is no longer the next tool once its own credit is
    -- present even though the separate breastplate can remain outstanding.
    if q==5127 and live.states[382240].done then return false end
    return true
end
local function toolScene()
    -- Outdoors and accessible bag state only. A masked zone/transit result
    -- does not prove a new prep state. Navigation/entry remains independent.
    return safe(IsInInstance)==false and safe(UnitOnTaxi,"player")==false
end
-- The exact gift is only a preparation hint for the second Seal quest.
-- The current objective and its existing action/map remain authoritative.
local function sealGiftScope(result,owner,guid)
    local stamp=f(result,"levelingOfferIdentity")
    local faction=f(stamp,"faction")
    local raw=f(stamp,"rawMapID")
    local level=f(stamp,"level")
    if f(stamp,"owner")==owner and f(stamp,"guid")==guid and owner==AT.char
        and type(guid)=="string" and guid:match("^Player%-%d+%-%x+$")
        and (faction=="Alliance" or faction=="Horde") and safe(UnitFactionGroup,"player")==faction
        and id(level) and level>=57 and level<=60 and f(result,"level")==level and safe(UnitLevel,"player")==level
        and id(raw) and f(result,"currentMap")==raw and f(result,"rawPlayerMap")==raw
        and f(result,"currentPlaceID")=="zone:"..raw and safe(C_Map and C_Map.GetBestMapForUnit,"player")==raw
        and toolScene() and f(f(result,"listedQuestIDs"),4743)==true
        and not f(f(result,"pendingAccepted"),4743) and not f(f(result,"hiddenQuestIDs"),4743)
        and not f(f(result,"retiredPending"),4743) and f(f(result,"completed"),4742)==true
        and f(f(result,"completed"),4743)==false
        and not f(f(owner,"levelGuideTurnIns"),4743) then return stamp end
end
local function sealGiftNativeState(Q)
    return safe(Q and Q.IsQuestFlaggedCompleted,4743)==false
        and safe(Q and Q.IsFailed,4743)==false and safe(Q and Q.IsQuestDisabledForSession,4743)==false
end
function AT.HasVisibleDungeonPrepToolChange(result,proof,questID)
    local stamp=f(result,"levelingOfferIdentity")
    local guid=safe(UnitGUID,"player")
    local faction=safe(UnitFactionGroup,"player")
    local signed=f(AT.DungeonQuestPreparations,questID)
    local kind=f(proof,"kind")
    local sealGift=kind=="seal_gift"
    if not (tbl(proof) and f(proof,"questID")==questID and f(proof,"owner")==AT.char
        and type(guid)=="string" and guid~="" and f(proof,"guid")==guid
        and f(stamp,"owner")==AT.char and f(stamp,"guid")==guid
        and (faction=="Alliance" or faction=="Horde") and f(stamp,"faction")==faction
        and f(proof,"item")==f(signed,3) and toolIsCurrent(questID,proof.item,kind)
        and f(f(result,"listedQuestIDs"),questID)==true
        and not f(f(result,"hiddenQuestIDs"),questID) and not f(f(result,"retiredPending"),questID)) then return false end
    local Q=C_QuestLog
    local changed
    if sealGift then
        if f(proof,"stamp")~=stamp or sealGiftScope(result,AT.char,guid)~=stamp
            or not sealGiftNativeState(Q) or safe(Q and Q.IsOnQuest,questID)~=true
            or type(AT.GetDungeonGuideNativeLogEvidence)~="function" then return false end
        local ok,held,ready,row,nativeReady=pcall(AT.GetDungeonGuideNativeLogEvidence,questID,true)
        if not (ok and held==true and f(row,"questID")==questID and f(row,"title")==f(signed,1)
            and f(row,"isHeader")==false and f(row,"isHidden")==false and ready==false and nativeReady==false
            and safe(Q and Q.IsComplete,questID)==false) then return false end
        -- Missing and unreadable both have the same old display. Only
        -- transition into or out of the exact one-carried-gift note.
        changed=(carriedState(proof.item,true)=="carried")~=(proof.state=="carried")
    elseif not toolScene() or safe(Q and Q.IsOnQuest,questID)~=true
        or safe(Q and Q.IsFailed,questID)==true or safe(Q and Q.IsQuestDisabledForSession,questID)==true then
        changed=proof.state~="unknown" -- retain the ordinary scoped withdrawal
    else
        -- The dungeon guide's existing single-quest probe supplies the
        -- current visible row and native phase, not a new log/map census.
        if type(AT.GetDungeonGuideNativeLogEvidence)~="function" then return false end
        local ok,held,ready,row,nativeReady=pcall(AT.GetDungeonGuideNativeLogEvidence,questID,true)
        if not (ok and held==true and f(row,"questID")==questID and f(row,"title")==f(signed,1)
            and f(row,"isHeader")==false and f(row,"isHidden")==false and ready==false
            and (nativeReady==false or nativeReady==0)) then return false end
        -- A bag-only signal may not advance the quest to its Ready phase.
        -- The existing quest-log event owns that transition.
        if safe(Q and Q.IsComplete,questID)==true then return false end
        changed=carriedState(proof.item)~=proof.state
    end
    if changed then
        -- Bag events can lead the quest-log update. Revalidate only this
        -- selected quest's objective before repainting the receipt.
        local c=cache[result]
        if c and c.owner==proof.owner and c.guid==proof.guid then c.quests[questID]=nil end
    end
    return changed==true
end

-- The signed Valthalak branches record a reusable tool and a separate
-- amulet objective. Display only what the current log still needs.
local function remainingAmulet(result,qid,p,owner,guid,stock,progress)
    if not stock or not progress.stockCounters or not progress.allKills then return end
    local stamp=f(result,"levelingOfferIdentity")
    local faction=f(stamp,"faction")
    if f(stamp,"owner")~=owner or f(stamp,"guid")~=guid
        or (faction~="Alliance" and faction~="Horde") or f(stamp,"level")~=f(result,"level")
        or f(f(result,"listedQuestIDs"),qid)~=true or f(f(result,"duplicateListedQuestIDs"),qid)
        or f(f(owner,"levelGuideTurnIns"),qid)==true
        or f(f(AT.ForeverQuestItemOrigins,p[3]),qid)~=2 then return end
    local rows=p[6]
    local n=#rows
    if (n~=3 and n~=4) or rows[1][1]~=1 or n==4 and rows[2][1]~=1 then return end
    local amulet,tool=rows[n-1],rows[n]
    if amulet[1]~=2 or (amulet[3]~=21984 and amulet[3]~=22048) or amulet[4]~=1
        or tool[1]~=2 or tool[3]~=p[3] or tool[4]~=1 then return end
    local needed,credited=progress.states[amulet[2]],progress.states[tool[2]]
    if f(needed,"done")~=false or f(needed,"amount")~=0
        or f(credited,"done")~=true or f(credited,"amount")~=1 then return end
    local name=f(AT.ForeverQuestItemNames,amulet[3])
    if ordinaryLabel(name) then return "Still needed: "..name.." (0/1)." end
end

-- Only exact current Browse row; nothing enters the ranking, map-click,
-- dungeon entry or gear requirement logic. No scans or timers.
function AT.GetDungeonPreparationEvidence(result,place,quest,status,arrival)
    local Q=C_QuestLog
    local qid=f(quest,"id")
    local p=id(qid) and profile(qid,place)
    if not p or f(place,"kind")~="dungeon" or not tbl(result) or f(quest,"confirmed")~=true
        or f(quest,"journeyFailed") or f(quest,"journeyUnavailable")
        or safe(Q and Q.IsFailed,qid)==true or safe(Q and Q.IsQuestDisabledForSession,qid)==true
        or f(f(result,"hiddenQuestIDs"),qid) or f(f(result,"retiredPending"),qid) then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local guid=safe(UnitGUID,"player")
    local live=safe(Q and Q.IsOnQuest,qid)
    local owner=AT.char
    if type(guid)~="string" or guid=="" or not owner then return end
    local s={questID=qid,scope="quest_only",isEntranceRequirement=false,canRoute=false,
        note="Quest preparation: "..p[4]}
    if status=="pickup" and live==false and f(quest,"held")~=true and f(quest,"status")=="Pick up"
        and f(quest,"locked")~=true and f(quest,"dungeonNeedsPrior")~=true and not f(quest,"waitingForSpace")
        and f(result,"pickupCapacity")~="full" and f(result,"pickupCapacity")~="unknown"
        and safe(Q and Q.IsQuestFlaggedCompleted,qid)==false and not f(f(AT.char,"levelGuideTurnIns"),qid) then
        s.phase="pickup"
        s.note="After pickup: "..p[4]
        return s
    end
    if status~="held" or live~=true or f(quest,"held")~=true or f(quest,"status")~="In log" then return end
    local ready=safe(Q and Q.ReadyForTurnIn,qid)
    if ready==true then return end
    local complete=safe(Q and Q.IsComplete,qid)
    if complete==true then return end
    local inside,kind=safe(IsInInstance)
    local function nativeID() if GetInstanceInfo then return select(8,GetInstanceInfo()) end end
    local expected=f(arrival,"instanceID")
    local isHere=not p[8] and inside==true and kind=="party" and f(arrival,"inside")==true and id(expected)
        and safe(nativeID)==expected and safe(AT.ForeverDungeonName,expected)==p[2]
    local stock=isHere and stockInstance(qid,expected,ready,complete) or nil
    local progress=progress(result,qid,p,owner,guid,stock)
    if progress and progress.complete then return end
    s.phase="preparation"
    s.activeLabel=p[4]
    if p[8] then
        -- Seal follow-up is outdoors in the Wyrmbog even though the
        -- preceding Lower Blackrock Spire leg shared the same quest title.
        local chart=safe(C_Map and C_Map.GetMapInfo,p[8])
        if f(chart,"mapType")==3 then s.mapID=p[8] end
        if progress and inside==false and safe(C_Map and C_Map.GetBestMapForUnit,"player")==s.mapID and s.mapID then
            s.phase="objectives";s.activeLabel=p[5]
        end
        if qid==4743 and s.mapID==1445 and ready==false and complete==false and f(quest,"name")==p[1]
            and progress and f(progress.states[383672],"done")==false and f(progress.states[383672],"amount")==0
            and toolIsCurrent(qid,p[3],"seal_gift") then
            local stamp=sealGiftScope(result,owner,guid)
            if stamp and sealGiftNativeState(Q) then
                local state=carriedState(p[3],true)
                s.toolProof={kind="seal_gift",questID=qid,item=p[3],state=state,owner=owner,guid=guid,stamp=stamp}
                if state=="carried" then
                    s.sealGiftNote=true
                    s.note="If you still need a tool, check Vaelan's Gift in your bags before forging."
                end
            end
        end
        return s
    end
    if pendingTool(qid,progress) and toolScene() and toolIsCurrent(qid,p[3]) then
        local item=p[3]
        local state=carriedState(item)
        s.toolProof={questID=qid,item=item,state=state,owner=owner,guid=guid}
        if state=="carried" then
            s.note="Quest tool in your bags. "..p[4]
        elseif state=="absent" then
            s.note="Quest tool not in your bags. "..p[4]
        end
    end
    if isHere and progress then
        s.phase="objectives"
        s.activeLabel=remainingAmulet(result,qid,p,owner,guid,stock,progress)
            or (progress.allKills and p[7] or p[5])
        if qid==5127 then
            local pike,body=progress.states[382240],progress.states[382241]
            if pike.done and not body.done then s.activeLabel="The Soul Stained Pike is credited. Find the Unforged Rune Covered Breastplate."
            elseif body.done and not pike.done then s.activeLabel="The breastplate is credited. Use the Blood Stained Pike on Goraluk Anvilcrack's corpse." end
        elseif qid==5282 then
            local spirit=progress.states[382541]
            if number(spirit.amount) then s.activeLabel=("%d/15 souls freed. %s"):format(spirit.amount,p[5]) end
        elseif stock==329 and (qid==8968 or qid==8991) then
            -- The shared encounter has two separate signed kill objectives.
            -- Do not send the player back to the brazier after one is credited.
            local jarien,sothos=progress.states[p[6][1][2]],progress.states[p[6][2][2]]
            if jarien.done and jarien.amount==1 and not sothos.done and sothos.amount==0 then
                s.activeLabel="Jarien is credited. Finish Sothos."
            elseif sothos.done and sothos.amount==1 and not jarien.done and jarien.amount==0 then
                s.activeLabel="Sothos is credited. Finish Jarien."
            end
        end
    elseif isHere then
        -- If the stock client doesn't report precise progress, this is
        -- reference text only, never a claim the summon or use is pending.
        s.activeLabel=nil;s.phase="reference"
    end
    return s
end
