local native=C_QuestLog.GetQuestObjectives
local objectiveReads,levelReads,censusReads=0,0,0
C_QuestLog.GetQuestObjectives=function(q)objectiveReads=objectiveReads+1;return native(q)end
local nativeLevel=UnitLevel
UnitLevel=function(...)levelReads=levelReads+1;return nativeLevel(...)end
local original=AT.BuildLevelGuide
AT.BuildLevelGuide=function(...)censusReads=censusReads+1;return original(...)end
local trace={}
local function snap()
 local a=AT.GetLevelingZoneOpportunityStats(w.result)["zone:1429"]
 local r=areaRow("zone:1429")
 if not(a and a.optimal) then return "none" end
 local o=a.optimal
 return table.concat({o.count,o.questXP,o.killXP,o.killCount,o.killUnknown,o.xp,r and r.zoneCard.total:GetText() or "none"},"|")
end
local function event(e,id)
 assert(w.events[e],e)
 local before=w.result
 observe(e,id)
 trace[#trace+1]=tostring(before==w.result)..":"..snap()
end
local function partial()
 progress[47][1].numFulfilled=5;progress[47][1].text="Gold Dust: 5/10"
end
local function partialProof()assert(areaRow("zone:1429").zoneCard.total:GetText()=="2,816")end
if CASE=="native-member-error-and-recovery" then
 local old=progress[47][1]
 old.numFulfilled=nil
 setmetatable(old,{__index=function(t,k)if k=="numFulfilled" then error("native member inaccessible")end end})
 assert(AT.Top10CombatInputsChanged(w.result,true)==true)
 setmetatable(old,nil);partial();event("QUEST_ITEM_UPDATE");partialProof()
 event("QUEST_ITEM_UPDATE")
elseif CASE=="native-whole-row-opaque" then
 local old=progress[47][1];local secret={}
 issecretvalue=function(v)return rawequal(v,secret)end
 progress[47][1]=secret
 event("QUEST_ITEM_UPDATE")
 progress[47][1]=old;partial();event("QUEST_ITEM_UPDATE");partialProof()
 event("QUEST_ITEM_UPDATE")
elseif CASE=="native-list-opaque" then
 local old=progress[47];local secret={}
 issecretvalue=function(v)return rawequal(v,secret)end
 progress[47]=secret
 event("QUEST_ITEM_UPDATE")
 progress[47]=old;partial();event("QUEST_ITEM_UPDATE");partialProof()
elseif CASE=="native-objective-label-without-entity" then
 local r=progress[47][1];r.itemID=nil
 partial();event("QUEST_ITEM_UPDATE");partialProof()
 r.text="Unknown item: 5/10";event("QUEST_ITEM_UPDATE")
 r.text="Gold Dust: 5/10";event("QUEST_ITEM_UPDATE");partialProof()
elseif CASE=="native-objective-add-remove" then
 progress[47][2]={type="event",text="Report",numRequired=1,numFulfilled=0,finished=false}
 event("QUEST_ITEM_UPDATE");event("QUEST_ITEM_UPDATE")
 progress[47][2]=nil;partial();event("QUEST_LOG_UPDATE");partialProof()
elseif CASE=="native-quest-turnin-removal" then
 local old=held[1];table.remove(held,1);progress[47]=nil
 local was=C_QuestLog.IsQuestFlaggedCompleted
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q==47 or was(q)end
 local read=C_QuestLog.GetAllCompletedQuestIDs
 C_QuestLog.GetAllCompletedQuestIDs=function()local x=read();x[#x+1]=47;return x end
 event("QUEST_LOG_UPDATE")
 assert(not C_QuestLog.IsOnQuest(47))
 local z=AT.GetLevelingZoneOpportunityStats(w.result)["zone:1429"]
 assert(z and z.optimal and z.optimal.count==1)
 event("QUEST_ITEM_UPDATE")
elseif CASE=="native-key-alias-conflict" then
 local r=progress[47][1];r.objectiveId=1234;event("QUEST_ITEM_UPDATE")
 r.objectiveId=nil;r.objectiveID=1234;event("QUEST_ITEM_UPDATE")
 r.objectiveID=nil;partial();event("QUEST_ITEM_UPDATE");partialProof()
elseif CASE=="native-required-finished-mismatch" then
 progress[47][1].numRequired=11;event("QUEST_ITEM_UPDATE")
 progress[47][1].numRequired=10;progress[47][1].finished=true;event("QUEST_ITEM_UPDATE")
 progress[47][1].finished=false;partial();event("QUEST_ITEM_UPDATE");partialProof()
else error("unknown") end
return {trace=table.concat(trace,"\n"),objectiveReads=objectiveReads,levelReads=levelReads,censusReads=censusReads,estimateCalls=estimateCalls}
