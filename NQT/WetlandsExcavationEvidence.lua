local _,AT=...
-- 71139 native quest #95647 → #95809, not an entrance requirement.
-- The latter's dungeon tag describes the chain, not the recipient location.
local placeID,instanceID="dungeon:excavation site: wetlands",2998
local first,second,map,ardin,caitlin,heart=95647,95809,1437,262681,1480,270901
local mask="55155555b1354c4d"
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
local function dataMatch()
    local q1,q2=f(AT.ForeverLevelGuideQuests,first),f(AT.ForeverLevelGuideQuests,second)
    if f(q1,5)~=mask or f(q2,5)~=mask or f(q1,1)~=24 or f(q2,1)~=24 then return end
    if safe(AT.ForeverDungeonForQuest,first)~="Excavation Site: Wetlands"
        or safe(AT.ForeverDungeonForQuest,second)~="Excavation Site: Wetlands" then return end
    local db=AT.NQTDB
    local predecessor=f(f(db,"GuideChainPredecessors"),second)
    local actor=f(f(f(db,"ExactInteractionObjectives"),first),1)
    local item=f(f(q2,10),1)
    if f(predecessor,1)~=first or #predecessor~=1 or f(actor,1)~=471712 or f(actor,2)~=ardin
        or f(item,1)~=2 or f(item,2)~=heart or f(item,3)~=1 or #(q2[10])~=1
        or f(f(AT.LevelGuideItemStarts,second),1)~=heart
        or f(AT.LevelGuideObjectiveSummaries,second)~="Return to Caitlin Grassman in Menethil Harbor." then return end
    for _,r in ipairs(f(AT.LevelGuideQuestGivers,first) or {}) do
        if r[1]==map and r[4]==1 and r[5]==caitlin and r[6]=="Caitlin Grassman" then return true end
    end
end
local function phase(qid,result)
    local Q=C_QuestLog
    if f(f(result,"hiddenQuestIDs"),qid)==true or f(f(result,"retiredPending"),qid)==true
        or safe(Q and Q.IsQuestDisabledForSession,qid)==true then return "blocked" end
    local held=safe(Q and Q.IsOnQuest,qid)
    if held==true then return safe(Q and Q.IsFailed,qid)==true and "failed" or "held" end
    local done=safe(Q and Q.IsQuestFlaggedCompleted,qid)
    if done==true or f(f(AT.char,"levelGuideTurnIns"),qid)==true then return "done" end
    if held==false and done==false then return "open" end
end
local function offer(qid,entity)
    local npc=safe(UnitGUID,"npc")
    if type(npc)~="string" or tonumber(npc:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))~=entity then return end
    local list=safe(C_GossipInfo and C_GossipInfo.GetAvailableQuests)
    for _,row in ipairs(t(list) and list or {}) do if f(row,"questID")==qid then return true end end
end
local function progress(qid)
    local Q=C_QuestLog
    local list=safe(Q and Q.GetQuestObjectives,qid)
    if not t(list) or #list~=1 then return end
    local r=list[1]
    local wantedID,wantedObject=qid==first and 471712 or 471428,qid==first and ardin or heart
    local verified
    for _,k in ipairs({"objectiveID","objectiveId","objectID","objectId",
        qid==first and "creatureID" or "itemID",qid==first and "creatureId" or "itemId"}) do
        local v=f(r,k)
        if v~=nil then
            if v~=(k:sub(1,9)=="objective" and wantedID or wantedObject) then return "conflict" end
            verified=true
        end
    end
    if not verified then return end
    if f(r,"finished")==false or f(r,"numFulfilled")==0 and f(r,"numRequired")==1 then return "pending" end
    if f(r,"finished")==true or f(r,"numFulfilled")==1 and f(r,"numRequired")==1 then return "credited" end
end
local function ready(qid)
    local Q=C_QuestLog
    return safe(Q and Q.ReadyForTurnIn,qid)==true or safe(Q and Q.IsComplete,qid)==true
end
local function calculate(result,arrival)
    if not dataMatch() then return end
    local one,two=phase(first,result),phase(second,result)
    local liveInside,kind=safe(IsInInstance)
    local function nativeInstance() if GetInstanceInfo then return select(8,GetInstanceInfo()) end end
    local inside=liveInside==true and kind=="party" and safe(nativeInstance)==instanceID
        and f(arrival,"instanceID")==instanceID and f(arrival,"inside")==true
    local info=safe(C_Map and C_Map.GetMapInfo,map)
    local zone=f(info,"mapType")==3 and map or nil
    local function step(kind,qid,label,evidence,which,npc,entity)
        return {kind="wetlands_ardin_chain",scope="quest_only",isEntranceRequirement=false,
            arrival={instanceID=instanceID,inside=inside},next={kind=kind,questID=qid,label=label,
                evidenceKind=evidence,mapID=which,actor=npc,entity=entity,canRoute=false}}
    end
    local function pickup(qid,npc,entity,which)
        local quest=AT.ForeverLevelGuideQuests[qid][9]
        local capacity=f(result,"pickupCapacity")
        if capacity=="full" then return step("capacity",qid,"Free a quest-log slot before accepting "..quest..".","native_contact_here",which,npc,entity) end
        if capacity=="unknown" then return step("capacity",qid,"Check quest-log space before accepting "..quest..".","native_contact_here",which,npc,entity) end
        return step("pick_up",qid,"Pick up "..quest.." from "..npc..".","native_contact_here",which,npc,entity)
    end
    if two=="held" then
        local status=progress(second)
        if ready(second) and status~="conflict" and status~="pending" then
            return step("turn_in",second,"Turn in Heartwoven to Caitlin Grassman in Menethil Harbor.",
                "recorded_recipient_area",zone,"Caitlin Grassman",caitlin)
        end
        if status=="credited" then
            return step("check_turn_in",second,"The woven heart is credited. Check your log before returning to Caitlin Grassman.","exact_item_objective")
        end
        return step("check_objective",second,"Check the woven heart in your quest log before returning to Menethil Harbor.","held_chain")
    elseif two=="failed" then return step("retry",second,"Heartwoven failed. Check how to retry it in your quest log.","held_chain")
    elseif two=="done" or two=="blocked" then return end
    if one=="held" then
        local status=progress(first)
        if status=="credited" or ready(first) and status~="conflict" and status~="pending" then
            return step("check_turn_in",first,"Ardin Grassman's objective is credited. Check your quest log before the Heartwoven follow-up.","native_quest_progress")
        end
        if inside then
            return step("objectives",first,"Find Ardin Grassman inside the Excavation Site and learn what happened to him.",
                "native_instance_objective",nil,"Ardin Grassman",ardin)
        end
        if liveInside==false then
            return step("instance_prep",first,"Ardin Grassman is inside the Excavation Site. Look for its entrance near Whelgar's Excavation.",
                "official_entrance_area",zone,"Ardin Grassman",ardin)
        end
        return step("instance_check",first,"Confirm your current instance before looking for Ardin Grassman.","no_arrival_witness")
    end
    if two=="open" and one=="done" and inside and offer(second,ardin) then
        return pickup(second,"Ardin Grassman",ardin,nil)
    end
    if one=="open" and liveInside==false and safe(C_Map and C_Map.GetBestMapForUnit,"player")==map and offer(first,caitlin) then
        return pickup(first,"Caitlin Grassman",caitlin,zone)
    end
    if two=="open" and one=="done" and inside then
        return step("check_contact",second,"Ask Ardin Grassman about Heartwoven. A current offer is not confirmed.",
            "recorded_contact_area",nil,"Ardin Grassman",ardin)
    end
    -- The handoff item in a bag is not proof Heartwoven can start there.
    -- No invitation to re-enter if the client hasn't verified a next offer.
end
local cache=setmetatable({},{__mode="k"})
function AT.GetLevelGuideWetlandsExcavationEvidence(result,place,arrival)
    local level=f(result,"level")
    if f(place,"id")~=placeID or f(place,"kind")~="dungeon" or type(level)~="number" or not (level>=24 and level<1e9)
        or safe(UnitFactionGroup,"player")~="Alliance" then return end
    local guid=safe(UnitGUID,"player")
    if type(guid)~="string" or guid=="" or not AT.char then return end
    local v=cache[result]
    if not v or v.owner~=AT.char or v.guid~=guid then
        v={owner=AT.char,guid=guid,scene=calculate(result,arrival)};cache[result]=v
    end
    return v.scene
end
