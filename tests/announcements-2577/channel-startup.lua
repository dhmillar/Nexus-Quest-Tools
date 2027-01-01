local base,scenario=arg[1],arg[2]
local frames,pending,sent,notes={},{},{},{}
local now,group,raid,restricted,lockdown,guidReady=100,false,false,false,false,true
local entriesLoaded=true
local closedQuestReads=0
local function questRead()if restricted or lockdown then closedQuestReads=closedQuestReads+1 end end
local instance=false
local qid=294
local held,ready,count=true,false,2
local opaque={}
function issecretvalue(v)return v==opaque end
function GetTime()return now end
function GetBuildInfo()return "1.60.1","71619",nil,16001 end
LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE=1,2
function IsInGroup(cat)return group and (cat==nil or cat==(instance and 2 or 1)) end
function IsInRaid(cat)return raid end
function GetNumSubgroupMembers(cat)return IsInGroup(cat) and 1 or 0 end
function UnitGUID(unit)
 if unit=="player" then return "Player-111-AAAA" end
 if unit=="party1" and group and guidReady then return "Player-111-BBBB" end
end
function UnitName(unit)return unit end
function GetUnitName(unit)return unit end
function UnitIsConnected(unit)return true end
C_ChatInfo={
 AreOutgoingAddonChatMessagesRestricted=function()return restricted end,
 InChatMessagingLockdown=function()return lockdown end,
 SendChatMessage=function(m,c)
  assert(not restricted and not lockdown and group and not raid and guidReady)
  assert(c==(instance and "INSTANCE_CHAT" or "PARTY"),"incorrect native channel: "..tostring(c));sent[#sent+1]=m
 end,
}
C_PartyInfo={IsGUIDInGroup=function()return true end}
function CreateFrame()
 local f={events={}}
 function f:RegisterEvent(e) self.events[e]=true end
 function f:IsEventRegistered(e)return self.events[e]==true end
 function f:UnregisterEvent(e)self.events[e]=nil end
 function f:SetScript(k,v)self[k]=v end
 function f:GetScript(k)return self[k]end
 frames[#frames+1]=f;return f
end
C_Timer={After=function(delay,cb)pending[#pending+1]={at=now+delay,cb=cb}end}
local function tick(seconds)
 local endTime=now+seconds
 for _=1,500 do
   table.sort(pending,function(a,b)return a.at<b.at end)
   local first=pending[1]
   if not first or first.at>endTime then now=endTime;return end
   table.remove(pending,1);now=first.at;first.cb()
 end
 error("timer loop")
end
C_QuestLog={
 GetNumQuestLogEntries=function() questRead();return entriesLoaded and held and 1 or 0,entriesLoaded and held and 1 or 0 end,
 GetInfo=function(i)questRead();if entriesLoaded and held and i==1 then return {questID=qid,isHeader=false,title="Patrol",isComplete=ready} end end,
 GetLogIndexForQuestID=function(id)questRead();if entriesLoaded and held and id==qid then return 1 end end,
 GetTitleForQuestID=function()questRead();return "Patrol"end,
 ReadyForTurnIn=function(id)questRead();return id==qid and held and ready end,
 IsComplete=function(id)questRead();return id==qid and held and ready end,
 IsOnQuest=function(id)questRead();return id==qid and held end,
 GetQuestObjectives=function(id)questRead();if id==qid and held then return {{type="monster",numRequired=3,numFulfilled=count,finished=count==3,text="Scouts slain: "..count.."/3"}} end end,
 GetNumQuestWatches=function()return 0 end,
}
DEFAULT_CHAT_FRAME={AddMessage=function(_,m)notes[#notes+1]=m end}
SlashCmdList={}
AutoTrackDB={}
AutoTrackCharDB={}
if scenario=="settings-off" then AutoTrackDB.rankQuestPartyAnnouncements=false end
local AT={GetPrimaryMarker=function()return 7 end}
assert(loadfile(base.."/NQT/Core.lua"))("NQT",AT)
assert(loadfile(base.."/NQT/PartyProgress.lua"))("NQT",AT)
local loader=frames[1]
loader.OnEvent(loader,"ADDON_LOADED","NQT")
local function start()
 loader.OnEvent(loader,"PLAYER_LOGIN")
 local f
 for _,r in ipairs(frames)do if r.events.QUEST_TURNED_IN and r.events.PARTY_MEMBER_ENABLE then f=r end end
 assert(f,"announcement init missing")
 return function(e,...)assert(f.events[e],e);f.OnEvent(f,e,...)end
end
local function finish(event)
 count,ready=3,true
 event("QUEST_WATCH_UPDATE",qid);event("QUEST_LOG_UPDATE");tick(3)
end
group=true;instance=true;lockdown=true;local event=start()
assert(AT.db.rankQuestPartyAnnouncements==true)
for i=1,10 do
 local before=#sent
 -- Begin a native party after loading with a temporarily closed gate;
 -- alternating exclusive home/instance groups must never cross channels.
 lockdown=true;event("PLAYER_ENTERING_WORLD",false,false);tick(.5)
 instance=(i%2==1)
 guidReady=false
 event("GROUP_ROSTER_UPDATE");tick(.5)
 event("PARTY_MEMBER_ENABLE","party1")
 assert(#sent==before and closedQuestReads==0)
 lockdown=false;guidReady=true
 event("UNIT_CONNECTION","party1",true);tick(1)
 assert(#sent==before)
 finish(event);assert(#sent==before+1,"new ordinary completion lost after category readiness")
 held=false;event("QUEST_REMOVED",qid);event("QUEST_TURNED_IN",qid);tick(2)
 assert(#sent==before+1)
 -- Confirm a raid doesn't function as party and doesn't replay a quest
 -- already finished before the next ordinary party.
 raid=true;event("GROUP_ROSTER_UPDATE")
 held=true;count=2;ready=false;event("QUEST_ACCEPTED",qid);tick(.5)
 finish(event);assert(#sent==before+1,"raid sent visible party announcement")
 raid=false;event("GROUP_ROSTER_UPDATE");tick(.5)
 event("QUEST_LOG_UPDATE");tick(.5)
 assert(#sent==before+1,"raid completion replayed after entering party")
 held=false;event("QUEST_REMOVED",qid);event("QUEST_TURNED_IN",qid);tick(2)
 assert(#sent==before+1)
 held=true;count=2;ready=false;event("QUEST_ACCEPTED",qid);tick(1)
end
assert(#sent==10 and closedQuestReads==0)
print("PASS 10 exclusive home/instance party category transitions with unknown roster and native chat closed, correct native channels, no raid or preexisting completion replay")
