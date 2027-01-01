local source,scenario=...
local frames,timers,wire={}, {}, {}
local now=10
local grouped,raid,instance=true,false,false
local ready,held,progress=false,true,1
local restricted=false
local secret={}
function issecretvalue(v)return rawequal(v,secret)end
local c={groups=0,raids=0,registration=0,time=0,quest=0,objective=0,guid=0,send=0,timer=0,refresh=0}
function GetTime()c.time=c.time+1;return now end
function GetBuildInfo()return "1.60.1","71619" end
LE_PARTY_CATEGORY_HOME=1;LE_PARTY_CATEGORY_INSTANCE=2
function IsInGroup(cat)c.groups=c.groups+1;if cat==2 then return grouped and instance end;return grouped end
function IsInRaid()c.raids=c.raids+1;return raid end
function GetNumSubgroupMembers()return grouped and 1 or 0 end
function GetNormalizedRealmName()return "Realm"end
local peer="Kara"
function UnitFullName(u)return u=="party1" and peer or "Self","Realm"end
function GetUnitName(u)return u=="party1" and peer.."-Realm" or "Self-Realm"end
function UnitGUID(u)c.guid=c.guid+1;return u=="party1" and "Player-1-222" or "Player-1-111" end
function UnitIsConnected()return true end
function UnitIsVisible()return false end
function CreateFrame()
 local f={events={}}
 function f:RegisterEvent(e)self.events[e]=true end
 function f:UnregisterEvent(e)self.events[e]=nil end
 function f:IsEventRegistered(e)c.registration=c.registration+1;return self.events[e]==true end
 function f:SetScript(k,fn)self[k]=fn end
 frames[#frames+1]=f;return f
end
local lose=false
C_Timer={After=function(dt,fn)c.timer=c.timer+1;if lose then lose=false;return end;timers[#timers+1]={at=now+dt,fn=fn}end}
local function tick(dt)
 local finish=now+dt
 while true do table.sort(timers,function(a,b)return a.at<b.at end);if not timers[1] or timers[1].at>finish then break end
 local r=table.remove(timers,1);now=math.max(now,r.at);r.fn() end
 now=finish
end
C_ChatInfo={RegisterAddonMessagePrefix=function(p)assert(p=="NQTQuestState1");return scenario=="native-only-no-prefix" and 2 or 0 end,
 AreOutgoingAddonChatMessagesRestricted=function()return restricted end,
 InChatMessagingLockdown=function()return false end,
 SendAddonMessage=function(p,msg,channel)
 assert(not restricted and p=="NQTQuestState1");c.send=c.send+1;wire[#wire+1]={msg,channel};return 0
 end}
local function qread()assert(not restricted,"quest access while restricted");c.quest=c.quest+1 end
C_QuestLog={
 GetNumQuestLogEntries=function()qread();return held and 1 or 0 end,
 GetInfo=function(i)qread();if held and i==1 then return {questID=5010,questLogIndex=1,title="Quest",isHeader=false,isHidden=false,isTask=false}end end,
 GetLogIndexForQuestID=function(id)qread();return held and id==5010 and 1 or nil end,
 GetTitleForQuestID=function(id)qread();return "Quest" end,
 IsOnQuest=function(id)qread();return held and id==5010 end,
 GetQuestWatchType=function(id)qread();return held and id==5010 and 1 or nil end,
 GetNumQuestWatches=function()qread();return 1 end,
 GetQuestIDForQuestWatchIndex=function()qread();return held and 5010 or nil end,
 ReadyForTurnIn=function()qread();return ready end,
 GetQuestObjectives=function()qread();c.objective=c.objective+1;return {{type="item",text=progress.."/7 Pelts",numFulfilled=progress,numRequired=7,finished=progress==7}}end}
Enum={TooltipDataLineType={QuestTitle=1,QuestPlayer=2,QuestObjective=3},SendAddonMessageResult={Success=0}}
C_TooltipInfo={GetQuestPartyProgress=function()return nil end}
local AT={db={enabled=true,questPartyProgress=true},char={},RefreshQuestHUD=function()c.refresh=c.refresh+1 end}
assert(loadfile(source))("NQT",AT);AT.InitQuestPartySync()
local f=assert(frames[1]);local function fire(ev,...)assert(f.events[ev],ev);f.OnEvent(f,ev,...)end
local function foreign()
 fire("CHAT_MSG_ADDON","D4","P:5010:01:1/6/7,","PARTY","Kara-Realm")
end
local function own(payload,ch,sender)
 fire("CHAT_MSG_ADDON","NQTQuestState1",payload,ch or "PARTY",sender or "Kara-Realm")
end
local function zero()for k in pairs(c)do c[k]=0 end end
local function snapshot()return assert(AT.GetQuestPartySnapshot(5010,true)).members[1]end
local function exact(value)local m=snapshot();assert(m.counts and m.counts[1].current==value,"missing exact peer counts")end
if scenario=="foreign-addon-storm" then
 tick(1);zero()
 for i=1,600 do foreign();tick(.025)end
 assert(c.quest==0 and c.send==0 and c.timer==0 and c.refresh==0)
elseif scenario=="foreign-then-own-progress" then
 tick(1);zero()
 for i=1,20 do foreign();tick(.03) end
 own("P:5010:01:1/3/7,");tick(.2);exact(3);assert(c.refresh==1)
 foreign();tick(.2);exact(3)
 own("P:5010:01:1/5/7,");tick(.2);exact(5)
elseif scenario=="own-wrong-channel-and-sender" then
 own("P:5010:01:1/3/7,","WHISPER");own("P:5010:01:1/3/7,","PARTY","Stranger-Realm");tick(.2)
 assert(not snapshot().counts);own("P:5010:01:1/3/7,");tick(.2);exact(3)
elseif scenario=="ordinary-native-quest-log" then
 tick(1);zero();progress=3;foreign();fire("QUEST_LOG_UPDATE");tick(.3)
 assert(c.quest>0 and c.send==1)
elseif scenario=="lost-bag-timer-genuine-wake" then
 tick(1);zero();progress=3;lose=true;fire("BAG_UPDATE_DELAYED");tick(1)
 foreign();tick(.1);fire("QUEST_LOG_UPDATE");tick(.3)
 assert(c.send==1 and c.quest>0)
elseif scenario=="genuine-roster-leave-rejoin" then
 own("P:5010:01:1/3/7,");tick(.2);exact(3)
 grouped=false;fire("GROUP_ROSTER_UPDATE");assert(not f.events.CHAT_MSG_ADDON)
 grouped=true;peer="Mira";fire("GROUP_ROSTER_UPDATE");assert(f.events.CHAT_MSG_ADDON)
 foreign();own("P:5010:01:1/5/7,","PARTY","Kara-Realm");tick(.2);assert(not snapshot().counts)
 own("P:5010:01:1/5/7,","PARTY","Mira-Realm");tick(.2);exact(5)
elseif scenario=="native-registration-audit" then
 f.events.QUEST_LOG_UPDATE=nil;tick(1)
 foreign();fire("UNIT_QUEST_LOG_CHANGED","player");tick(.3)
 assert(f.events.QUEST_LOG_UPDATE==true)
elseif scenario=="opaque-prefix" then
 fire("CHAT_MSG_ADDON",secret,"P:5010:01:1/3/7,","PARTY","Kara-Realm");tick(.1)
 assert(not snapshot().counts);own("P:5010:01:1/3/7,");tick(.2);exact(3)
elseif scenario=="disable-reenable" then
 AT.db.questPartyProgress=false;AT.RefreshQuestPartySync();assert(not f.events.CHAT_MSG_ADDON)
 f.OnEvent(f,"CHAT_MSG_ADDON","D4","unrelated","PARTY","Kara-Realm")
 AT.db.questPartyProgress=true;AT.RefreshQuestPartySync();assert(f.events.CHAT_MSG_ADDON)
 own("P:5010:01:1/3/7,");tick(.2);exact(3)
elseif scenario=="restricted-foreign-and-resume" then
 tick(1);restricted=true;zero();foreign();tick(.2);assert(c.quest==0 and c.send==0)
 restricted=false;progress=5;fire("QUEST_LOG_UPDATE");tick(.3);assert(c.send==1)
elseif scenario=="own-ready-leave-restart-wire" then
 own("P:5010:01:1/3/7,");tick(.2);exact(3)
 foreign();own("D:5010");tick(.2);assert(snapshot().status=="Objectives complete")
 foreign();own("L:5010");tick(.2);assert(not snapshot().counts)
 foreign();own("O:5010");own("P:5010:01:1/1/7,");tick(.2);exact(1)
elseif scenario=="instance-party-channel-switch" then
 own("P:5010:01:1/3/7,");tick(.2);exact(3)
 instance=true;fire("GROUP_ROSTER_UPDATE");tick(.2)
 fire("CHAT_MSG_ADDON","DBM","unrelated","INSTANCE_CHAT","Kara-Realm")
 own("P:5010:01:1/5/7,");tick(.2);assert(not snapshot().counts)
 own("P:5010:01:1/6/7,","INSTANCE_CHAT");tick(.2);exact(6)
elseif scenario=="native-only-no-prefix" then
 assert(not f.events.CHAT_MSG_ADDON and f.events.UNIT_QUEST_LOG_CHANGED)
 zero();f.OnEvent(f,"CHAT_MSG_ADDON","D4","unrelated","PARTY","Kara-Realm");tick(.2)
 assert(c.send==0 and c.quest==0)
elseif scenario=="own-same-frame-with-foreign" then
 own("P:5010:01:1/2/7,");foreign();own("P:5010:01:1/4/7,");foreign();tick(.2);exact(4)
 assert(c.refresh==1,"mixed message burst did not coalesce native refresh")
elseif scenario=="foreign-does-not-refresh-peer-cache" then
 own("P:5010:01:1/3/7,");tick(.2);exact(3);zero()
 for i=1,50 do foreign();tick(.1) end
 assert(c.refresh==0 and c.timer==0 and c.send==0);exact(3)
elseif scenario=="own-prefix-matching-case" then
 fire("CHAT_MSG_ADDON","nqtqueststate1","P:5010:01:1/3/7,","PARTY","Kara-Realm")
 tick(.2);assert(not snapshot().counts)
 own("P:5010:01:1/3/7,");tick(.2);exact(3)
else error("unknown")end
print("PASS",scenario,c.groups,c.raids,c.registration,c.time,c.quest,c.objective,c.guid,c.send,c.timer,c.refresh)
