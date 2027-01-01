-- Ordinary Forever 71619 native event/clock adapter. No client or saved variables.
local src=assert(arg[1]);local scenario=arg[2] or "late-log"
local frames={}
function CreateFrame()
 local f={events={}}
 function f:RegisterEvent(e)self.events[e]=true end
 function f:SetScript(k,cb)self[k]=cb end
 frames[#frames+1]=f;return f
end
function issecretvalue()return false end
function GetBuildInfo()return "1.60.1","71619" end
LE_PARTY_CATEGORY_HOME=1;LE_PARTY_CATEGORY_INSTANCE=2
function IsInGroup(category)return category~=2 end
function IsInRaid()return false end
function GetNumSubgroupMembers(category)return category==2 and 0 or 1 end
function UnitGUID(unit)return unit=="player" and "Player-1-111" or unit=="party1" and "Player-1-222" end
local now=100
function GetTime()return now end
local timers={}
C_Timer={After=function(delay,fn)timers[#timers+1]={at=now+delay,fn=fn}end}
local function advance(t)
 while true do
  local idx,at
  for i,v in ipairs(timers)do if v.at<=t and (not at or v.at<at)then idx,at=i,v.at end end
  if not idx then break end
  local timer=table.remove(timers,idx);now=timer.at;timer.fn()
 end
 now=t
end
local sent={}
C_ChatInfo={AreOutgoingAddonChatMessagesRestricted=function()return false end,InChatMessagingLockdown=function()return false end,
 SendChatMessage=function(msg,ch)assert(ch=="PARTY");sent[#sent+1]=msg end}
local qid=1234;local ready,held=false,true
local hidden=true
local objective={type="event",numRequired=1,numFulfilled=0,finished=false,text="Deliver the letter"}
C_QuestLog={
 GetNumQuestLogEntries=function()return hidden and 1 or 2,1 end,
 GetInfo=function(i) if i==1 then return {isHeader=true,title="Barrens"} elseif not hidden then return {questID=qid,isHeader=false,title="Delivery quest",isComplete=ready} end end,
 GetLogIndexForQuestID=function(q)if q==qid and not hidden then return 2 end end,
 GetTitleForQuestID=function(q)return q==qid and "Delivery quest" or "Earlier paid quest" end,
 ReadyForTurnIn=function(q)return q==qid and ready end,
 IsComplete=function(q)return q==qid and ready end,
 IsOnQuest=function(q)return q==qid and held end,
 GetQuestObjectives=function(q)if q==qid then return objective and {objective} or {} end end,
 GetNumQuestWatches=function()return 0 end,
 GetQuestIDForQuestWatchIndex=function()end
}
if scenario=="initial-ready" then ready=true;objective={type="event",numRequired=1,numFulfilled=1,finished=true,text="Deliver the letter"} end
local AT={db={enabled=true,rankQuestPartyAnnouncements=true},char={},GetPrimaryMarker=function()return 7 end,Say=print}
SlashCmdList={}
assert(loadfile(src))("NQT",AT);AT.InitRankQuestAnnouncements()
local frame
for _,f in ipairs(frames)do if f.events.QUEST_TURNED_IN and f.events.QUEST_DATA_LOAD_RESULT then frame=f end end
assert(frame and frame.OnEvent,"actual public init registered handlers")
local function event(e,...)assert(frame.events[e],"missing event "..e);frame.OnEvent(frame,e,...) end
assert(#sent==0,"silent initial baseline")
-- Positive scoped native update first exposes already-Ready hidden held
-- quest. Do not invent completion from the first observation itself.
ready=true;objective={type="event",numRequired=1,numFulfilled=1,finished=true,text="Deliver the letter"}
event("QUEST_LOG_CRITERIA_UPDATE",qid,22,"Deliver the letter",1,1)
advance(101);assert(#sent==0,"first-ready silently discovered")
-- Turn in another quest immediately before the held quest: the existing
-- ordinary chat spacing timer now owns the upcoming paid notice.
event("QUEST_TURNED_IN",2001,100,20)
assert(#sent==1 and sent[1]:find("Earlier paid quest",1,true),"earlier real paid notice")
held=false;event("QUEST_TURNED_IN",qid,100,20)
assert(#sent==1,"second real paid is paced, not lost or sent immediately")
-- Native paid can precede native removal. Subsequent unrelated removal,
-- normal log publication and completion dialog cannot cancel or duplicate
-- that already native-authorized paid receipt.
event("QUEST_REMOVED",qid,false);event("QUEST_REMOVED",3001,false)
event("QUEST_LOG_UPDATE");event("QUEST_COMPLETE")
advance(104)
assert(#sent==2 and sent[2]:find("Delivery quest",1,true) and sent[2]:find("Quest complete!",1,true),"paced genuine hidden paid must survive later removal and unrelated wakes")
event("QUEST_TURNED_IN",qid,100,20);event("QUEST_LOG_UPDATE");advance(107)
assert(#sent==2,"paid and log repeats must not duplicate")
print("PASS hidden first-ready then paced native paid, paid-before-removal, unrelated log/dialog and duplicate suppression")
