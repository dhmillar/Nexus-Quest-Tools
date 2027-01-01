local base,scenario=arg[1],arg[2]
local frames,pending,sent,notes={},{},{},{}
local now,group,raid,restricted,lockdown,guidReady=100,false,false,false,false,true
local entriesLoaded=true
local closedQuestReads=0
local function questRead()if restricted or lockdown then closedQuestReads=closedQuestReads+1 end end
local qid=294
local held,ready,count=true,false,2
local opaque={}
function issecretvalue(v)return v==opaque end
function GetTime()return now end
function GetBuildInfo()return "1.60.1","71619",nil,16001 end
LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE=1,2
function IsInGroup(cat)return cat~=2 and group end
function IsInRaid(cat)return raid end
function GetNumSubgroupMembers(cat)return group and cat~=2 and 1 or 0 end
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
  assert(c=="PARTY");sent[#sent+1]=m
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
if scenario=="settings-off" then
 group=true;local event=start()
 assert(AT.db.rankQuestPartyAnnouncements==false)
 finish(event);assert(#sent==0)
 count,ready=2,false;AT.db.rankQuestPartyAnnouncements=true;AT.RefreshRankQuestAnnouncements()
 finish(event);assert(#sent==1,"re-enabled new completion")
elseif scenario=="join" then
 local event=start();assert(AT.db.rankQuestPartyAnnouncements==true)
 group=true;event("GROUP_ROSTER_UPDATE");tick(1);finish(event)
 assert(#sent==1,"ordinary join missed completion")
 held=false;event("QUEST_REMOVED",qid);event("QUEST_TURNED_IN",qid);tick(2)
 assert(#sent==1,"duplicate announcement after reward")
 held=true;ready=false;count=2;event("QUEST_ACCEPTED",qid);tick(1)
 finish(event);assert(#sent==2,"genuinely reaccepted quest missed")
elseif scenario=="cold-guid" then
 group=true;guidReady=false;local event=start()
 tick(1);guidReady=true;event("PARTY_MEMBER_ENABLE","party1");tick(1);finish(event)
 assert(#sent==1,"late GUID missed completion")
elseif scenario=="cold-log" then
 group=true;entriesLoaded=false;local event=start()
 tick(1);entriesLoaded=true;event("QUEST_LOG_UPDATE");tick(1)
 finish(event);assert(#sent==1,"late log publication missed completion")
elseif scenario=="locked-login" then
 group=true;lockdown=true;local event=start()
 tick(1);lockdown=false
 event("PARTY_MEMBER_ENABLE","party1");tick(1);finish(event)
 assert(#sent==1,"late party readiness after login lockdown missed completion")
elseif scenario=="locked-login-already-ready" then
 group=true;lockdown=true;ready=true;count=3;local event=start()
 event("UNIT_NAME_UPDATE","party1");event("UNIT_CONNECTION","party1",true)
 tick(1);assert(closedQuestReads==0 and #sent==0,"read/sent with native gate closed")
 lockdown=false
 event("UNIT_CONNECTION","party1",false);tick(.3)
 event("UNIT_CONNECTION","party1",true);tick(1)
 assert(#sent==0,"cold party readiness replayed previously ready completion")
 held=false;event("QUEST_REMOVED",qid);event("QUEST_TURNED_IN",qid);tick(2)
 assert(#sent==0,"already-ready turn-in replayed")
 held=true;count=2;ready=false;event("QUEST_ACCEPTED",qid);tick(1);finish(event)
 assert(#sent==1,"legitimate new completion after quiet baseline missed")
elseif scenario=="mute-reopen" then
 group=true;local event=start()
 lockdown=true;count,ready=3,true;event("QUEST_WATCH_UPDATE",qid);tick(1)
 assert(#sent==0)
 lockdown=false;event("ADDON_RESTRICTION_STATE_CHANGED");tick(3)
 assert(#sent==1,"known same-party completion lost across temporary chat restriction")
else error(scenario)end
print("PASS",scenario,table.concat(sent," | "))
