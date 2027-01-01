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
local hidden=true;local watched=false
local objective={type="event",numRequired=1,numFulfilled=0,finished=false,text="Deliver the letter"}
C_QuestLog={
 GetNumQuestLogEntries=function()return hidden and 1 or 2,1 end,
 GetInfo=function(i) if i==1 then return {isHeader=true,title="Barrens"} elseif not hidden then return {questID=qid,isHeader=false,title="Delivery quest",isComplete=ready} end end,
 GetLogIndexForQuestID=function(q)if q==qid and not hidden then return 2 end end,
 GetTitleForQuestID=function()return "Delivery quest" end,
 ReadyForTurnIn=function(q)return q==qid and ready end,
 IsComplete=function(q)return q==qid and ready end,
 IsOnQuest=function(q)return q==qid and held end,
 GetQuestObjectives=function(q)if q==qid then return objective and {objective} or {} end end,
 GetNumQuestWatches=function()return watched and 1 or 0 end,
 GetQuestIDForQuestWatchIndex=function(i)if watched and i==1 then return qid end end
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
-- Ordinary native watch-list discovery of a held, incomplete quest
-- that was not visible under its collapsed header at addon activation.
-- The watch is later removed, but the held witness must remain valid.
watched=true;event("QUEST_WATCH_LIST_CHANGED",qid,true);advance(101)
assert(#sent==0,"discover watched incomplete remains silent")
watched=false;event("QUEST_WATCH_LIST_CHANGED",qid,false);advance(102)
assert(#sent==0,"unwatch does not invent or announce progress")
objective={type="event",numRequired=1,numFulfilled=1,finished=true,text="Deliver the letter"};ready=true
-- In a grouped kill, the native peer unit event can arrive before the
-- player's own log event. The peer event cannot consume local progress.
event("UNIT_QUEST_LOG_CHANGED","party1");advance(103)
assert(#sent==0,"peer quest log wake must neither announce nor consume local state")
event("UNIT_QUEST_LOG_CHANGED","player");advance(104)
assert(#sent==1 and sent[1]:find("Quest complete!",1,true),"own native quest log event must announce hidden held progress")
held=false;event("QUEST_REMOVED",qid,false);event("QUEST_TURNED_IN",qid,100,20);advance(106)
assert(#sent==1,"actual paid does not double already announced completion")
print("PASS hidden held own-vs-peer UNIT_QUEST_LOG_CHANGED, watch/unwatch, paid dedupe")
