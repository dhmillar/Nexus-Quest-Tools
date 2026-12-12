local _,AT=...
-- WoW Forever 71139 native quest/actor/objective identity. Blizzard 24301455
-- confirms the underwater area west of Grom'gol, not the cave's portal XY
-- or any mandatory access condition. This is one optional Horde quest chain.
local placeID,gameID,outside,actor,witnessName="dungeon:drowned city",2970,1434,2519,"Kin'weelay"
local history,cave,rubbings=95748,95770,95775
local mask="aa2aaaaa4e0ab3b2"
local caveObject,caveObjective=42153,471235
local rubbingsForObjective={[471250]=270308,[471251]=270309,[471252]=270310,[471253]=270311}
local itemIDs={[270308]=true,[270309]=true,[270310]=true,[270311]=true}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tableValue(v) return plain(v) and type(v)=="table" end
local function field(v,k) if k~=nil and tableValue(v) and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local yes,a,b,c,d,e,f,g,h=pcall(fn,...)
    if yes then
        if not plain(a) then a=nil end;if not plain(b) then b=nil end;if not plain(c) then c=nil end;if not plain(d) then d=nil end
        if not plain(e) then e=nil end;if not plain(f) then f=nil end;if not plain(g) then g=nil end;if not plain(h) then h=nil end
        return a,b,c,d,e,f,g,h
    end
end
local function id(v) return type(v)=="number" and v>0 and v<1e9 and v%1==0 end
local function dataMatch()
    local defs=AT.ForeverLevelGuideQuests
    local source=AT.LevelGuideQuestGivers
    local ends=AT.ObservedQuestTurnIns
    local prior=field(AT.NQTDB,"RecordedStartPrerequisites")
    local a,b=field(prior,cave),field(prior,rubbings)
    if field(a,1)~=history or #a~=1 or field(b,1)~=cave or #b~=1 then return end
    if safe(AT.ForeverDungeonForQuest,rubbings)~="The Drowned City" or safe(AT.ForeverDungeonForQuest,cave)~=nil then return end
    for _,qid in ipairs({history,cave,rubbings}) do
        local q=field(defs,qid)
        if field(q,5)~=mask or field(q,1)~=30 or field(q,4)~=(qid==rubbings and 81 or 0) then return end
        local hasSource,hasEnd
        for _,r in ipairs(field(source,qid) or {}) do
            if r[1]==outside and r[4]==2 and r[5]==actor and r[6]==witnessName then hasSource=true end
        end
        for _,r in ipairs(field(ends,qid) or {}) do
            if r[1]==outside and r[4]==1 and r[5]==actor and r[6]==2 and r[7]==witnessName then hasEnd=true end
        end
        if not hasSource or not hasEnd then return end
    end
    local objectives=field(field(defs,rubbings),10)
    if not tableValue(objectives) or #objectives~=4 then return end
    local seen={}
    for _,r in ipairs(objectives) do
        local n=field(r,2)
        if field(r,1)~=2 or not itemIDs[n] or seen[n] or field(r,3)~=1 then return end
        seen[n]=true
    end
    return true
end
local function flags(quest)
    local api=C_QuestLog
    local native=safe(api and api.IsQuestFlaggedCompleted,quest)
    local old=safe(_G.IsQuestFlaggedCompleted,quest)
    if native==true or old==true or field(field(AT.char,"levelGuideTurnIns"),quest)==true then return true end
    if native==false or old==false then return false end
end
local function heldPhase(qid,result)
    local Q=C_QuestLog
    if field(field(result,"hiddenQuestIDs"),qid)==true or field(field(result,"retiredPending"),qid)==true
        or safe(Q and Q.IsQuestDisabledForSession,qid)==true then return "blocked" end
    local held=safe(Q and Q.IsOnQuest,qid)
    if held==true then
        if safe(Q and Q.IsFailed,qid)==true then return "retry" end
        return "held"
    end
    local done=flags(qid)
    if done==true then return "done" end
    if done==false and held==false then return "open" end
    return "unknown"
end
local function signedOffer()
    if safe(C_Map and C_Map.GetBestMapForUnit,"player")~=outside or safe(IsInInstance)~=false then return end
    local npc=safe(UnitGUID,"npc")
    if type(npc)~="string" or tonumber(npc:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))~=actor then return end
    local list=safe(C_GossipInfo and C_GossipInfo.GetAvailableQuests)
    local ids={}
    for _,o in ipairs(tableValue(list) and list or {}) do
        local q=field(o,"questID")
        if q==history or q==cave or q==rubbings then ids[q]=true end
    end
    return ids
end
local function liveObjectives(quest)
    local Q=C_QuestLog
    local out=safe(Q and Q.GetQuestObjectives,quest)
    return tableValue(out) and out or {}
end
local function ready(quest)
    local Q=C_QuestLog
    return safe(Q and Q.ReadyForTurnIn,quest)==true or safe(Q and Q.IsComplete,quest)==true
end
local function witnessProgress(o)
    local done=field(o,"finished")
    local n=field(o,"numFulfilled")
    if done==false or n==0 and field(o,"numRequired")==1 then return "pending" end
    if done==true or n==1 and field(o,"numRequired")==1 then return "credited" end
end
local function caveProgress()
    local list=liveObjectives(cave)
    if #list~=1 then return end
    local o=list[1]
    local t=field(o,"type")
    local identified
    for _,k in ipairs({"objectiveID","objectiveId","areaTriggerID","areaTriggerId","objectID","objectId"}) do
        local found=field(o,k)
        if found~=nil then
            local expected=k:sub(1,9)=="objective" and caveObjective or caveObject
            if found~=expected then return end
            identified=true
        end
    end
    if identified then return witnessProgress(o) end
    -- Exact enUS native fallback because the stock objective API often
    -- exposes a caption and type, but not an object/quest-objective ID.
    local locale=safe(GetLocale)
    if (locale=="enUS" or locale=="enGB") and (t=="event" or t=="areatrigger" or t=="areaTriggerEnter")
        and field(o,"text")=="Find the Drowned City Entrance" then return witnessProgress(o) end
end
local function rubbingsProgress()
    local seen={}
    local bad={}
    for _,o in ipairs(liveObjectives(rubbings)) do
        local objective=field(o,"objectiveID") or field(o,"objectiveId")
        local item=field(o,"itemID") or field(o,"itemId")
        local mapped=rubbingsForObjective[objective]
        if mapped and (item==nil or item==mapped) then item=mapped
        elseif objective~=nil then
            if mapped then bad[mapped]=true;seen[mapped]=nil end
            if itemIDs[item] then bad[item]=true;seen[item]=nil end
            item=nil
        end
        if itemIDs[item] then
            local progress=witnessProgress(o)
            if bad[item] or seen[item] and progress~=seen[item] then
                bad[item]=true;seen[item]=nil
            elseif progress then seen[item]=progress end
        end
    end
    local known,credit=0,0
    for _,s in pairs(seen) do
        known=known+1
        if s=="credited" then credit=credit+1 end
    end
    return known,credit,next(bad)~=nil
end
local function calculate(result)
    if not dataMatch() then return end
    local h,c,r=heldPhase(history,result),heldPhase(cave,result),heldPhase(rubbings,result)
    local instance,kind=safe(IsInInstance)
    local _,_,_,_,_,_,_,actual=safe(GetInstanceInfo)
    local inside=instance==true and kind=="party" and actual==gameID
    local chart=safe(C_Map and C_Map.GetMapInfo,outside)
    local outdoorMap=field(chart,"mapType")==3 and outside or nil
    local scene={kind="drowned_quest_chain",scope="quest_only",isEntranceRequirement=false,
        arrival={inside=inside,instanceID=gameID},completion={history=h,cave=c,rubbings=r}}
    local function step(kind,quest,label,evidence,map,npc)
        scene.next={kind=kind,questID=quest,label=label,mapID=map,actor=npc,entity=npc and actor or nil,
            evidenceKind=evidence,canRoute=false}
        return scene
    end
    local function handIn(quest,label)
        return step("turn_in",quest,"Turn in "..label.." to Kin'weelay in Grom'gol.","recorded_recipient_area",outdoorMap,witnessName)
    end
    if r=="held" then
        local total,count,conflict=rubbingsProgress()
        scene.rubbings={known=total,credited=count,total=4}
        if ready(rubbings) and total==count and not conflict then return handIn(rubbings,"The Drowned City") end
        if total==4 and count==4 then
            return step("check_turn_in",rubbings,"All four rubbings are credited. Check your quest log for the turn-in.","exact_objectives")
        end
        if inside then
            return step("objectives",rubbings,total==4
                and ("Make the remaining tablet rubbings inside the Drowned City (%d/4)."):format(count)
                or "Make the four tablet rubbings inside the Drowned City.","native_instance_objectives")
        end
        if instance~=false then
            return step("instance_check",rubbings,"The Drowned City is in your log. Confirm your current instance first.","no_arrival_witness")
        end
        return step("instance_prep",rubbings,"Tablet rubbings are inside the Drowned City. Check the underwater entrance west of Grom'gol.",
            "official_entrance_area",outdoorMap)
    elseif r=="retry" then
        return step("retry",rubbings,"The Drowned City failed. Check whether Kin'weelay offers it again.","advice_only")
    elseif r=="done" or r=="blocked" then return end
    if c=="held" then
        local progress=caveProgress()
        if ready(cave) and progress~="pending" then return handIn(cave,"Locating the Lost City") end
        if progress=="credited" then
            return step("check_turn_in",cave,"The cave discovery is credited. Check your quest log before returning to Kin'weelay.","exact_cave_objective")
        end
        if progress=="pending" and instance==false then
            return step("cave_objective",cave,"For Locating the Lost City, explore the underwater cavern at Vile Reef.",
                "exact_cave_objective",outdoorMap)
        end
        return step("check_objective",cave,"Check the Vile Reef discovery objective in your quest log.","held_quest_scene")
    elseif c=="retry" then
        return step("retry",cave,"Locating the Lost City failed. Check whether Kin'weelay offers it again.","advice_only")
    elseif c=="blocked" then return end
    if h=="held" and c~="done" then
        if ready(history) then return handIn(history,"The Gurubashi Legends of Old") end
        return step("outdoor_prep",history,"Make the Third Troll Legend rubbing for Kin'weelay before continuing the quest chain.","held_quest_scene")
    end
    -- No guessed unlock and no old map dot as a new pickup. Native
    -- dialogue must be open at the exact quest giver for this exact quest.
    local offers=signedOffer()
    local q=(c=="done" and r=="open" and field(offers,rubbings) and rubbings)
        or (h=="done" and c=="open" and field(offers,cave) and cave)
        or (h=="open" and c~="done" and field(offers,history) and history)
    if q then
        local title=AT.ForeverLevelGuideQuests[q][9]
        if field(result,"pickupCapacity")=="full" then
            return step("capacity",q,"Free a quest-log slot to accept "..title.." from Kin'weelay.","native_contact_here",outdoorMap,witnessName)
        elseif field(result,"pickupCapacity")=="unknown" then
            return step("capacity",q,"Check quest-log space before accepting "..title.." from Kin'weelay.","native_contact_here",outdoorMap,witnessName)
        end
        return step("pick_up",q,"Pick up "..title.." from Kin'weelay in Grom'gol.","native_contact_here",outdoorMap,witnessName)
    end
    if c=="done" and r=="open" then
        return step("check_contact",rubbings,"Ask Kin'weelay about The Drowned City. A current offer is not confirmed.",
            "recorded_contact_area",outdoorMap,witnessName)
    elseif h=="done" and c=="open" then
        return step("check_contact",cave,"Ask Kin'weelay about Locating the Lost City. A current offer is not confirmed.",
            "recorded_contact_area",outdoorMap,witnessName)
    end
end

-- The visible Browse census already invalidates on quest/gossip/instance
-- events. Keep exact reads out of the Plan Board and navigation redraws.
local cache=setmetatable({},{__mode="k"})
function AT.GetLevelGuideDrownedCityEvidence(result,place)
    if field(place,"id")~=placeID or field(place,"kind")~="dungeon" or not id(field(result,"level")) or result.level<30
        or safe(UnitFactionGroup,"player")~="Horde" then return end
    local guid=safe(UnitGUID,"player")
    if type(guid)~="string" or guid=="" or not AT.char then return end
    local c=cache[result]
    if not c or c.owner~=AT.char or c.guid~=guid then
        c={owner=AT.char,guid=guid,scene=calculate(result)}
        cache[result]=c
    end
    return c.scene
end
