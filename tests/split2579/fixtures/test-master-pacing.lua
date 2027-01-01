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
local ids={294,295}
local state={[294]={held=true,ready=false,count=2},[295]={held=true,ready=false,count=2}}
local function heldIDs()
 local out={};for _,k in ipairs(ids)do if state[k].held then out[#out+1]=k end end
 return out
end
C_QuestLog={
 GetNumQuestLogEntries=function()questRead();local h=heldIDs();return #h,#h end,
 GetInfo=function(i)questRead();local q=heldIDs()[i];if q then return {questID=q,isHeader=false,title="Patrol "..q,isComplete=state[q].ready} end end,
 GetLogIndexForQuestID=function(q)questRead();for i,k in ipairs(heldIDs())do if k==q then return i end end end,
 GetTitleForQuestID=function(q)questRead();return "Patrol "..q end,
 ReadyForTurnIn=function(q)questRead();return state[q] and state[q].held and state[q].ready or false end,
 IsComplete=function(q)questRead();return state[q] and state[q].held and state[q].ready or false end,
 IsOnQuest=function(q)questRead();return state[q] and state[q].held or false end,
 GetQuestObjectives=function(q)questRead();local r=state[q];if r and r.held then return {{type="monster",numRequired=3,numFulfilled=r.count,finished=r.count==3,text="Scouts slain: "..r.count.."/3"}} end end,
 GetNumQuestWatches=function()return 0 end,
}

DEFAULT_CHAT_FRAME={AddMessage=function(_,m)notes[#notes+1]=m end}
SlashCmdList={}
AutoTrackDB={questPartyProgress=false}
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
group=true;local event=start();assert(AT.db.rankQuestPartyAnnouncements==true and AT.db.questPartyProgress==false)
local function complete(q)
 local r=state[q];r.ready=true;r.count=3
 event("QUEST_WATCH_UPDATE",q)
end
local function reaccept(q)
 state[q].held=false;event("QUEST_REMOVED",q);event("QUEST_TURNED_IN",q);tick(2)
 state[q].held=true;state[q].ready=false;state[q].count=2;event("QUEST_ACCEPTED",q);tick(1)
end
for i=1,10 do
 local before=#sent
 complete(294);assert(#sent==before+1,"disabled addon peer sync prevented independent visible announcement")
 complete(295);assert(#sent==before+1,"simultaneous messages bypassed pacing")
 -- This is the real Options setGlobalEnabled contract: change master,
 -- then call the public Refresh before unrelated module refreshes.
 AT.db.enabled=false;AT.RefreshRankQuestAnnouncements()
 guidReady=false;event("GROUP_ROSTER_UPDATE");tick(.5)
 guidReady=true;event("UNIT_CONNECTION","party1",true);tick(2)
 assert(#sent==before+1,"queued text leaked while master disabled")
 AT.db.enabled=true;AT.RefreshRankQuestAnnouncements()
 event("PARTY_MEMBER_ENABLE","party1");event("QUEST_LOG_UPDATE");tick(2)
 assert(#sent==before+1,"master re-enable replayed discarded queue")
 reaccept(294);reaccept(295)
 assert(#sent==before+1,"paid replay or acceptance incorrectly announced")
end
assert(#sent==10 and closedQuestReads==0)
print("PASS 10 two-quest paced queue disruptions via actual master pause/resume lifecycle, reconnect, optional sync disabled; no old queued/paid replay")
