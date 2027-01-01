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
local peer="Player-1-222"
function UnitGUID(unit)return unit=="player" and "Player-1-111" or unit=="party1" and peer end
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
local sent={};local locked=false
C_ChatInfo={AreOutgoingAddonChatMessagesRestricted=function()return false end,InChatMessagingLockdown=function()return locked end,
 SendChatMessage=function(msg,ch)assert(not locked,"native restriction must not be bypassed");assert(ch=="PARTY");sent[#sent+1]=msg end}
local qid=1234;local ready,held=false,true
local hidden=scenario:find("hidden")~=nil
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
 GetNumQuestWatches=function()return 0 end,
 GetQuestIDForQuestWatchIndex=function()end
}
if scenario=="initial-ready" or scenario=="initial-ready-paused" then ready=true;objective={type="event",numRequired=1,numFulfilled=1,finished=true,text="Deliver the letter"} end
local blockedReads=0
for name,fn in pairs(C_QuestLog) do
 C_QuestLog[name]=function(...) if locked then blockedReads=blockedReads+1;error("restricted quest API read") end;return fn(...) end
end
local AT={db={enabled=true,rankQuestPartyAnnouncements=true},char={},GetPrimaryMarker=function()return 7 end,Say=print}
SlashCmdList={}
assert(loadfile(src))("NQT",AT);AT.InitRankQuestAnnouncements()
local frame
for _,f in ipairs(frames)do if f.events.QUEST_TURNED_IN and f.events.QUEST_DATA_LOAD_RESULT then frame=f end end
assert(frame and frame.OnEvent,"actual public init registered handlers")
local function event(e,...)assert(frame.events[e],"missing event "..e);frame.OnEvent(frame,e,...) end
assert(#sent==0,"silent initial baseline")
if hidden then
 -- A held quest is under a collapsed header and not watched. The game
 -- later gives its exact criteria update after it has become Ready.
 ready=true;objective={type="event",numRequired=1,numFulfilled=1,finished=true,text="Deliver the letter"}
 event("QUEST_LOG_CRITERIA_UPDATE",qid,22,"Deliver the letter",1,1)
 advance(101)
 assert(#sent==0,"first ready observation without a witnessed baseline stays quiet")
 -- The quest remains collapsed and unwatched after same-party travel.
 -- The new baseline cannot enumerate it, yet a later genuine positive
 -- synchronous paid event during ordinary lockdown must still be
 -- handled by the independent exact-audience native paid lane.
 event("PLAYER_ENTERING_WORLD",false,false);advance(102)
 assert(hidden and #sent==0,"still-hidden ordinary loading remains silent")
 held=false
 if scenario=="hidden-removed-paused" then event("QUEST_REMOVED",qid,false)
 elseif scenario=="hidden-log-exit-paused" then event("QUEST_LOG_UPDATE");advance(102) end
 if scenario:find("paused") then locked=true;event("ADDON_RESTRICTION_STATE_CHANGED") end
 if scenario=="hidden-removed" or scenario=="hidden-paused-removed" then event("QUEST_REMOVED",qid,false)
 elseif scenario=="hidden-log-exit" then event("QUEST_LOG_UPDATE");advance(102) end
 event("QUEST_TURNED_IN",qid,100,20);advance(104)
 if scenario:find("paused") then
  assert(#sent==0 and blockedReads==0,"no native chat or quest reads while locked")
  if scenario=="hidden-paused-other-party" then peer="Player-1-333";event("GROUP_ROSTER_UPDATE") end
  locked=false;event("ADDON_RESTRICTION_STATE_CHANGED");event("GROUP_ROSTER_UPDATE");advance(106)
 end
 if scenario=="hidden-paused-other-party" then
  assert(#sent==0,"paid receipt must not cross changed party")
 else
  assert(#sent==1 and sent[1]:find("Quest complete!",1,true),"native paid event for previously unseen held quest must not be lost because first ready was suppressed")
  event("QUEST_TURNED_IN",qid,100,20);advance(108);assert(#sent==1,"paid duplicate must not resend")
 end
elseif scenario=="initial-ready" or scenario=="initial-ready-paused" then
 event("QUEST_COMPLETE");advance(101);assert(#sent==0,"already-ready baseline remains silent")
 held=false
 if scenario=="initial-ready-paused" then locked=true;event("ADDON_RESTRICTION_STATE_CHANGED") end
 event("QUEST_REMOVED",qid,false);event("QUEST_TURNED_IN",qid,100,20);advance(104)
 if locked then assert(blockedReads==0);locked=false;event("ADDON_RESTRICTION_STATE_CHANGED");event("GROUP_ROSTER_UPDATE");advance(106) end
 assert(#sent==0,"do not replay initially already-ready at payout")
elseif scenario=="late-log" then
 -- A native log/criteria wake precedes publication of the objective and
 -- readiness. The .2s coalesced read sees incomplete, then the exact
 -- native metadata result establishes positive complete after it settles.
 event("QUEST_LOG_UPDATE");advance(100.21)
 objective=nil;ready=true
 event("QUEST_DATA_LOAD_RESULT",qid,true)
 advance(104)
 assert(#sent==1 and sent[1]:find("Quest complete!",1,true),"positive held readiness after metadata wake must announce")
else
 objective={type="event",numRequired=1,numFulfilled=1,finished=true,text="Deliver the letter"};ready=true
 event("QUEST_LOG_UPDATE");advance(104)
 assert(#sent==1 and sent[1]:find("Quest complete!",1,true),"control final native log ready")
 held=false;event("QUEST_REMOVED",qid,false);event("QUEST_TURNED_IN",qid,100,20);advance(106)
 assert(#sent==1,"already announced Ready must not repeat on paid event")
end
print("PASS",scenario,#sent,sent[1])
