local nativeObjectives=C_QuestLog.GetQuestObjectives
local nativeLevel=UnitLevel
local objectiveReads,levelReads,censusReads=0,0,0
C_QuestLog.GetQuestObjectives=function(q) objectiveReads=objectiveReads+1;return nativeObjectives(q) end
UnitLevel=function(...)levelReads=levelReads+1;return nativeLevel(...)end
local originalBuild=AT.BuildLevelGuide
AT.BuildLevelGuide=function(...)censusReads=censusReads+1;return originalBuild(...)end
local prior=w.result
local function measure(n,event)
 local est=estimateCalls
 collectgarbage("collect");local heap=collectgarbage("count");collectgarbage("stop");local t=os.clock()
 for i=1,n do observe(event) end
 local burst=collectgarbage("count")-heap;local wall=os.clock()-t
 collectgarbage("restart");collectgarbage("collect")
 local result={objectiveReads=objectiveReads,levelReads=levelReads,censusReads=censusReads,estimateCalls=estimateCalls-est,
   heapBurstKB=burst,retainedKB=collectgarbage("count")-heap,wallSeconds=wall}
 return result
end
if CASE=="unchanged-native-item-events" then
 local r=measure(600,"QUEST_ITEM_UPDATE")
 assert(w.result==prior and r.censusReads==0 and r.estimateCalls==0)
 assert(areaRow("zone:1429").zoneCard.total:GetText()=="3,377")
 return r
elseif CASE=="unchanged-real-log-events" then
 local r=measure(5,"QUEST_LOG_UPDATE")
 assert(r.censusReads==5 and areaRow("zone:1429").zoneCard.total:GetText()=="3,377")
 return r
elseif CASE=="ordinary-current-item-progress" then
 progress[47][1].numFulfilled=5;progress[47][1].text="Gold Dust: 5/10"
 observe("QUEST_ITEM_UPDATE")
 assert(w.result~=prior and areaRow("zone:1429").zoneCard.total:GetText()=="2,816")
 local second=w.result
 observe("QUEST_ITEM_UPDATE");assert(w.result==second)
 return {censusReads=censusReads,objectiveReads=objectiveReads,levelReads=levelReads,total=areaRow("zone:1429").zoneCard.total:GetText()}
elseif CASE=="ordinary-current-ready-progress" then
 progress[47][1].numFulfilled=10;progress[47][1].finished=true;progress[47][1].text="Gold Dust: 10/10"
 progress[60][1].numFulfilled=8;progress[60][1].finished=true;progress[60][1].text="Large Candle: 8/8"
 observe("QUEST_ITEM_UPDATE")
 assert(w.result~=prior and areaRow("zone:1429").zoneCard.total:GetText()=="2,000")
 return {censusReads=censusReads,objectiveReads=objectiveReads,levelReads=levelReads,total=areaRow("zone:1429").zoneCard.total:GetText()}
elseif CASE=="native-field-opaque-recovery" then
 local secret={}
 issecretvalue=function(v)return rawequal(v,secret)end
 progress[47][1].numFulfilled=secret
 observe("QUEST_ITEM_UPDATE")
 local second=w.result;assert(second~=prior)
 progress[47][1].numFulfilled=5;progress[47][1].text="Gold Dust: 5/10"
 observe("QUEST_ITEM_UPDATE");assert(w.result~=second and areaRow("zone:1429").zoneCard.total:GetText()=="2,816")
 return {censusReads=censusReads,objectiveReads=objectiveReads,levelReads=levelReads,total=areaRow("zone:1429").zoneCard.total:GetText()}
elseif CASE=="native-objective-reader-refusal-recovery" then
 local old=C_QuestLog.GetQuestObjectives
 C_QuestLog.GetQuestObjectives=function(q)if q==47 then error("native objective query unavailable")end;return old(q)end
 observe("QUEST_ITEM_UPDATE");local second=w.result;assert(second~=prior)
 C_QuestLog.GetQuestObjectives=old
 progress[47][1].numFulfilled=5;progress[47][1].text="Gold Dust: 5/10"
 observe("QUEST_ITEM_UPDATE");assert(w.result~=second and areaRow("zone:1429").zoneCard.total:GetText()=="2,816")
 return {censusReads=censusReads,objectiveReads=objectiveReads,levelReads=levelReads,total=areaRow("zone:1429").zoneCard.total:GetText()}
elseif CASE=="native-objective-list-missing-recovery" then
 progress[47]=nil;observe("QUEST_ITEM_UPDATE");local second=w.result;assert(second~=prior)
 progress[47]={{type="item",itemID=773,numRequired=10,numFulfilled=5,finished=false,text="Gold Dust: 5/10"}}
 observe("QUEST_ITEM_UPDATE");assert(w.result~=second and areaRow("zone:1429").zoneCard.total:GetText()=="2,816")
 return {censusReads=censusReads,objectiveReads=objectiveReads,levelReads=levelReads,total=areaRow("zone:1429").zoneCard.total:GetText()}
elseif CASE=="native-objective-identity-change" then
 progress[47][1].objectiveID=1234;observe("QUEST_ITEM_UPDATE")
 assert(w.result~=prior)
 local second=w.result;observe("QUEST_ITEM_UPDATE");assert(w.result==second)
 return {censusReads=censusReads,objectiveReads=objectiveReads,levelReads=levelReads,total=areaRow("zone:1429").zoneCard.total:GetText()}
elseif CASE=="same-zone-change-no-combat-census" then
 local r=measure(600,"ZONE_CHANGED")
 assert(w.result==prior and r.censusReads==0 and r.estimateCalls==0)
 return r
elseif CASE=="closed-guide-item-no-combat-census" then
 w:Hide()
 local r=measure(600,"QUEST_ITEM_UPDATE")
 assert(w.result==prior and r.censusReads==0 and r.estimateCalls==0)
 return r
end
error("unknown case")
