local src,scenario=arg[1],arg[2]
local frames,timers,sent={}, {}, {}
local now=10
local locked,realmRestricted=false,false
local roster={"Player-1-222"}
local home,instance=true,false
local homeRoster,instanceRoster=roster,{}
local held={[100]=true,[101]=true}
local progress={[100]=1,[101]=1}
local completed={[100]=false,[101]=false}
local function currentRoster()return instance and instanceRoster or homeRoster end
local chatRefusal=false
local attempts=0
local loseNextPacing=false
local blockedReads=0
function GetTime()return now end
function GetBuildInfo()return "1.60.1","71619" end
local opaque={}
function issecretvalue(v)return v==opaque end
LE_PARTY_CATEGORY_HOME=1;LE_PARTY_CATEGORY_INSTANCE=2
function IsInGroup(cat)if cat==1 then return home elseif cat==2 then return instance else return home or instance end end
function IsInRaid()return false end
function GetNumSubgroupMembers(cat)if cat==1 then return home and #homeRoster or 0 elseif cat==2 then return instance and #instanceRoster or 0 else return #currentRoster() end end
function UnitGUID(u)if u=="player" then return "Player-1-111" end;return currentRoster()[tonumber(u:match("party(%d)"))] end
C_PartyInfo={IsGUIDInGroup=function(id,cat)
 if id=="Player-1-111" then return IsInGroup(cat) end
 for _,v in ipairs(cat==1 and homeRoster or instanceRoster) do if v==id then return true end end
 return false
end}
function CreateFrame()
 local f={events={}}
 function f:RegisterEvent(e)self.events[e]=true end
 function f:SetScript(k,fn)self[k]=fn end
 frames[#frames+1]=f;return f
end
C_Timer={After=function(dt,fn)
 if loseNextPacing and dt==1 then loseNextPacing=false;return end
 timers[#timers+1]={at=now+dt,fn=fn}
end}
local function tick(dt)
 local finish=now+dt
 while true do
    table.sort(timers,function(a,b)return a.at<b.at end)
    if not timers[1] or timers[1].at>finish then break end
    local r=table.remove(timers,1);now=math.max(now,r.at);r.fn()
 end
 now=finish
end
C_ChatInfo={AreOutgoingAddonChatMessagesRestricted=function()return realmRestricted end,
 InChatMessagingLockdown=function()return locked end,
 SendChatMessage=function(message,channel)
   assert(not locked and not realmRestricted,"restricted outbound call")
   assert(channel=="PARTY" or channel=="INSTANCE_CHAT")
   attempts=attempts+1
   if chatRefusal then return false end
   sent[#sent+1]={message=message,channel=channel,at=now}
 end}
local function native()if locked or realmRestricted then blockedReads=blockedReads+1;error("quest read under restriction") end end
local function ids()local r={};for _,id in ipairs({100,101}) do if held[id]then r[#r+1]=id end end;return r end
C_QuestLog={
 GetNumQuestLogEntries=function()native();local n=#ids();return n,n end,
 GetInfo=function(i)native();local id=ids()[i];if id then return {questID=id,isHeader=false,title="Quest "..id,isComplete=completed[id]} end end,
 GetLogIndexForQuestID=function(id)native();for i,v in ipairs(ids()) do if v==id then return i end end end,
 GetTitleForQuestID=function(id)native();return "Quest "..id end,
 ReadyForTurnIn=function(id)native();return completed[id] end,
 IsComplete=function(id)native();return completed[id] end,
 IsOnQuest=function(id)native();return held[id]==true end,
 GetQuestObjectives=function(id)native();return {{type="monster",text="Scouts slain: "..progress[id].."/3",numRequired=3,numFulfilled=progress[id],finished=progress[id]==3}} end,
 GetNumQuestWatches=function()native();return 2 end,
 GetQuestIDForQuestWatchIndex=function(i)native();return ids()[i] end,
}
local notes={}
local AT={db={enabled=true,rankQuestPartyAnnouncements=true},char={},GetPrimaryMarker=function()return 7 end,Say=function(s)notes[#notes+1]=s end}
SlashCmdList={}
local function init()
 assert(loadfile(src))("NQT",AT)
 AT.InitRankQuestAnnouncements()
 return assert(frames[#frames])
end
local function event(f,e,...)assert(f.events[e],"unregistered "..e);f.OnEvent(f,e,...)end
local function complete(id)progress[id]=3;completed[id]=true end
local function diag()SlashCmdList.NQTANNOUNCEDIAG();print(notes[#notes])end
local function one(qid)
 assert(#sent==1 and attempts==1 and sent[1].message:find("Quest "..qid,1,true),"expected exact one quest notice")
end
local function quiet()assert(#sent==0 and attempts==0,"unexpected notice")end
if scenario=="unwatched-native-log-ready" then
 C_QuestLog.GetNumQuestWatches=function()return 0 end
 local f=init();complete(100);event(f,"QUEST_LOG_UPDATE");tick(.4);one(100)
 held[100]=false;event(f,"QUEST_REMOVED",100);event(f,"QUEST_TURNED_IN",100,350,120);tick(2);one(100)
elseif scenario=="dialog-only-no-credit" then
 local f=init();event(f,"QUEST_COMPLETE");tick(.4);quiet()
 complete(100);event(f,"UNIT_QUEST_LOG_CHANGED","player");tick(.4);one(100)
 event(f,"QUEST_COMPLETE");tick(2);one(100)
elseif scenario=="solo-join-ready-baseline" then
 home=false;local f=init();complete(100);event(f,"QUEST_LOG_UPDATE");tick(.4);quiet()
 home=true;event(f,"GROUP_ROSTER_UPDATE");tick(.4);quiet()
 complete(101);event(f,"QUEST_WATCH_UPDATE",101);tick(.4);one(101)
elseif scenario=="ready-reload-no-reannounce" then
 complete(100);local f=init();event(f,"PLAYER_ENTERING_WORLD",false,true);tick(.4);quiet()
 event(f,"QUEST_WATCH_UPDATE",100);tick(.4);quiet()
 held[100]=false;event(f,"QUEST_REMOVED",100);event(f,"QUEST_TURNED_IN",100,350,120);tick(2);quiet()
 complete(101);event(f,"QUEST_LOG_UPDATE");tick(.4);one(101)
elseif scenario=="two-objective-last-ready" then
 local other=0;local old=C_QuestLog.GetQuestObjectives
 C_QuestLog.GetQuestObjectives=function(qid)
  local row=old(qid);if qid==100 then row[2]={type="item",text="Relics: "..other.."/2",numRequired=2,numFulfilled=other,finished=other==2} end
  return row
 end
 local f=init();progress[100]=3;event(f,"QUEST_WATCH_UPDATE",100);tick(.4);one(100)
 assert(sent[1].message:find("Scouts slain",1,true) and not sent[1].message:find("Quest complete!",1,true))
 other=2;completed[100]=true;event(f,"BAG_UPDATE_DELAYED");event(f,"QUEST_LOG_UPDATE");tick(2)
 assert(#sent==2 and attempts==2 and sent[2].message:find("Relics",1,true) and sent[2].message:find("Quest complete!",1,true))
elseif scenario=="watch-progress-with-setting-off" then
 AT.db.rankQuestPartyAnnouncements=false;local f=init();complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.4);quiet()
 AT.db.rankQuestPartyAnnouncements=true;AT.RefreshRankQuestAnnouncements();tick(.4);quiet()
 complete(101);event(f,"QUEST_WATCH_UPDATE",101);tick(.4);one(101)
elseif scenario=="actual-reaccept-repeatable" then
 local f=init();complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.4);one(100)
 held[100]=false;event(f,"QUEST_REMOVED",100);event(f,"QUEST_TURNED_IN",100,350,120);tick(1);one(100)
 held[100]=true;completed[100]=false;progress[100]=1;event(f,"QUEST_ACCEPTED",100);tick(.3)
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(2)
 assert(#sent==2 and attempts==2,"repeatable quest new acceptance not credited")
elseif scenario=="ready-zero-count-interaction" then
 C_QuestLog.GetQuestObjectives=function(qid)native();return {{type="event",text="Speak to the scout",numRequired=0,numFulfilled=0,finished=completed[qid]}}end
 local f=init();completed[100]=true;event(f,"QUEST_LOG_UPDATE");tick(.4);one(100)
 assert(sent[1].message:find("Quest complete!",1,true))
elseif scenario=="ready-without-objective-list" then
 C_QuestLog.GetQuestObjectives=function(qid)native();return {}end
 local f=init();completed[100]=true;event(f,"QUEST_LOG_UPDATE");tick(.4);one(100)
 assert(sent[1].message:find("Quest complete!",1,true))
else error("unknown case")end
assert(blockedReads==0)
print("PASS ANNOUNCEMENTS2583",scenario)
