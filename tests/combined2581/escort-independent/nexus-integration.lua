local base,scenario,packet,escort=...
local frames,timers,sends={}, {}, {}
local now=100
local secret={}
local receiver="Player-1-AAAA"
local giver="Player-1-BBBB"
local other="Player-1-CCCC"
local own=receiver
local party={giver,other}
local names={[giver]="Mira",[receiver]="Rankor",[other]="Kara"}
local function unitGUID(u)
    if u=="player" then return own end
    if u=="party1" then return party[1] end
    if u=="party2" then return party[2] end
    if u=="questnpc" then return nativeActor end
end
local qid,held,actor,title=294,{},giver,"A real quest"
nativeActor=actor
local count,max=3,20
local nativePlayer=true
local nativePvP,auto=false,false
local combat,group,raid,instance=false,true,false,false
local acceptAttempts,accepted=0,0
local selected=294
local heldByOther=true
local protected,forbidden=false,false
local mode="normal"
local connected=true
local restricted,lockdown=false,false
local timerMode="normal"
local failPrefix=false
local registered={}
function issecretvalue(v)return v==secret end
function GetBuildInfo()return "1.60.1","71619",nil,16001 end
function GetTime()return now end
function IsInGroup(cat)return cat==2 and instance or cat~=2 and group end
function IsInRaid()return raid end
LE_PARTY_CATEGORY_INSTANCE=2
function GetNumSubgroupMembers()return group and #party or 0 end
function UnitGUID(u)return unitGUID(u)end
function UnitFullName(u)return names[unitGUID(u)],"Realm"end
function GetNormalizedRealmName()return "Realm"end
function UnitIsConnected()return connected end
function UnitIsPlayer(u)return u=="questnpc" and nativePlayer or u~="questnpc" end
function GetQuestID()return qid end
function GetTitleText()return title end
local nativeObjective="Slay 3 scouts"
function GetObjectiveText()return nativeObjective end
function QuestFlagsPVP()return nativePvP end
function QuestGetAutoAccept()return auto end
function InCombatLockdown()return combat end
function CreateFrame()
 local f={events={}}
 function f:RegisterEvent(e)self.events[e]=true end
 function f:UnregisterEvent(e)self.events[e]=nil end
 function f:IsEventRegistered(e)return self.events[e]==true end
 function f:SetScript(k,fn)self[k]=fn end
 function f:GetScript(k)return self[k]end
 frames[#frames+1]=f;return f
end
local function dispatch(e,...)
 for _,f in ipairs(frames)do if f.events[e] and f.OnEvent then f.OnEvent(f,e,...)end end
end
C_Timer={After=function(delay,fn)
 if timerMode=="error" then error("native refused timer") end
 if timerMode=="sync" then fn();return end
 timers[#timers+1]={at=now+delay,fn=fn}
end}
local function advance(dt)
 local stop=now+dt
 for _=1,30 do
  table.sort(timers,function(a,b)return a.at<b.at end)
  local first=timers[1]
  if not first or first.at>stop then now=stop;return end
  table.remove(timers,1);now=first.at;first.fn()
 end
 error("timer loop")
end
local function widget(shown)
 local f={shown=shown}
 function f:IsForbidden()return forbidden end
 function f:IsProtected()return protected end
 function f:CanBeAccessedInContext()return true end
 function f:IsVisible()return self.shown end
 function f:IsEnabled()return self.enabled~=false end
 return f
end
QuestFrame=widget(true);QuestFrameDetailPanel=widget(true);QuestFrameAcceptButton=widget(true)
function AcceptQuest()
 acceptAttempts=acceptAttempts+1
 assert(qid>0 and nativeActor==giver and nativePlayer==true and not combat and not nativePvP,"unsafe accept call")
 if mode=="native-block" then error("this client refused acceptance") end
 accepted=accepted+1;held[qid]=true;dispatch("QUEST_ACCEPTED",qid)
end
Enum={RegisterAddonMessagePrefixResult={Success=0},SendAddonMessageResult={Success=0}}
C_ChatInfo={
 IsAddonMessagePrefixRegistered=function(p)return registered[p]==true end,
 RegisterAddonMessagePrefix=function(p)if failPrefix then return 2 end;registered[p]=true;return 0 end,
 AreOutgoingAddonChatMessagesRestricted=function()return restricted end,
 InChatMessagingLockdown=function()return lockdown end,
 SendAddonMessage=function(p,m,c)assert(not restricted and not lockdown and not combat);sends[#sends+1]={prefix=p,message=m,channel=c};return 0 end,
}
C_QuestLog={
 GetNumQuestLogEntries=function()return count,count end,
 GetMaxNumQuestsCanAccept=function()return max end,
 IsOnQuest=function(q)return held[q]==true end,
 IsUnitOnQuest=function(u,q)return heldByOther and unitGUID(u)==giver end,
 IsPushableQuest=function(q)return held[q]==true end,
 GetSelectedQuest=function()return selected end,
 SetSelectedQuest=function(q)selected=q end,
}
DEFAULT_CHAT_FRAME={AddMessage=function()end};SlashCmdList={};AutoTrackDB={enabled=true,questHUDEnabled=true}
AutoTrackCharDB={}
if scenario~="off" and scenario~="sender" then AutoTrackDB.nexusAutoAcceptShared=true end
local AT={}
for _,name in ipairs({"EscortOfferData","LevelGuideData","LevelGuideObjectiveText","LevelGuideRewardData"})do assert(loadfile(base.."/NQT_Database/"..name..".lua"))("NQT_Database",AT)end
assert(loadfile(escort))("NQT",AT)

assert(loadfile(base.."/NQT/Core.lua"))("NQT",AT)
local module=loadfile(base.."/NQT/NexusSharedQuests.lua")
if module then module("NQT",AT) end
local core=assert(frames[1])
core.OnEvent(core,"ADDON_LOADED","NQT")
core.OnEvent(core,"PLAYER_LOGIN")
local function receipt(q,who,recipient,token)
 return "O:"..(q or qid)..":"..(token or "100000.1")..":"..(who or giver)..":"..(recipient or receiver)
end
local function intent(payload,prefix,channel,sender)
 dispatch("CHAT_MSG_ADDON",prefix or "NQTShare1",payload or packet or receipt(),channel or "PARTY",sender or "Mira-Realm")
end
local function detail(item)dispatch("QUEST_DETAIL",item)end
local function toggle(v)AT.db.nexusAutoAcceptShared=v;AT.RefreshNexusSharedQuestAcceptance()end
if scenario=="baseline" then
 assert(AT.db.nexusAutoAcceptShared==true and not AT.InitNexusSharedQuests)
 intent();detail();advance(.3);assert(accepted==0)
 return "RED: frozen build has no native Nexus-specific sharing intent or acceptance"
elseif scenario=="sender" or scenario=="sender-cancel" or scenario=="sender-restriction" then
 own=giver;party={receiver,other};held={[qid]=true};heldByOther=false
 if scenario=="sender-restriction" then restricted=true end
 local r=AT.AdvertiseNexusQuestShare(qid,{[receiver]=true})
 if scenario=="sender-restriction" then assert(not r and #sends==0);return "PASS restricted sender no intent" end
 assert(r and #sends==1 and sends[1].channel=="PARTY")
 assert(sends[1].message==receipt(qid,giver,receiver,"100000.1"),sends[1].message)
 if scenario=="sender-cancel" then AT.CancelNexusQuestShareIntent(r);assert(#sends==2 and sends[2].message=="C"..sends[1].message:sub(2)) end
 return sends[1].message
end
assert(module and AT.InitNexusSharedQuests)
if scenario=="off" then
 assert(AT.db.nexusAutoAcceptShared==false)
 for _,f in ipairs(frames)do assert(not f.events.CHAT_MSG_ADDON)end
 intent();detail();advance(.3)
 assert(accepted==0 and acceptAttempts==0)
 return "PASS default off"
end
local function before() intent();detail()end
local function expect(n)
 advance(.5);assert(accepted==n and acceptAttempts==n,scenario.." got attempts "..acceptAttempts.." and accepted "..accepted)
end
if scenario=="nexus-normal-actual" then
 qid=96063;title="Gaseous Gold";nativeObjective=AT.LevelGuideObjectiveSummaries[qid];before();expect(1)
elseif scenario=="nexus-sleebo-actual" then
 qid=96067;title="Rock 'em and Sock 'em";nativeObjective=AT.LevelGuideObjectiveSummaries[qid];before();expect(0)
elseif scenario=="nexus-escort-actual" then
 qid=96811;title="Escaping the Shadows";nativeObjective="";before();expect(0)
elseif scenario=="nexus-walton-actual" then
 qid=95508;title="Unwelcome Guests";nativeObjective=AT.LevelGuideObjectiveSummaries[qid];before();expect(0)
elseif scenario=="nexus-native-group-actual" then
 qid=96067;title="Rock 'em and Sock 'em";nativeObjective=AT.LevelGuideObjectiveSummaries[qid];intent();dispatch("QUEST_ACCEPT_CONFIRM","Mira",title,qid);expect(0)
elseif scenario=="primary" then before();expect(1)
elseif scenario=="native-first" then detail();advance(.1);intent();expect(1)
elseif scenario=="multiple" then
 before();expect(1);qid=295;title="Second quest";intent(receipt(qid,giver,receiver,"100000.2"));detail();expect(2)
elseif scenario=="cold-ui" then
 QuestFrame,QuestFrameDetailPanel,QuestFrameAcceptButton=nil,nil,nil
 before();advance(.07)
 QuestFrame,QuestFrameDetailPanel,QuestFrameAcceptButton=widget(true),widget(true),widget(true)
 expect(1)
elseif scenario=="message-only" then intent();expect(0)
elseif scenario=="native-only" then detail();expect(0)
elseif scenario=="wrong-quest" then intent(receipt(295));detail();expect(0)
elseif scenario=="wrong-guid" then intent(receipt(qid,other));detail();expect(0)
elseif scenario=="wrong-sender" then intent(nil,nil,nil,"Kara-Realm");detail();expect(0)
elseif scenario=="wrong-channel" then intent(nil,nil,"GUILD");detail();expect(0)
elseif scenario=="wrong-prefix" then intent(nil,"NQTQuestState1");detail();expect(0)
elseif scenario=="wrong-recipient" then intent(receipt(qid,giver,other));detail();expect(0)
elseif scenario=="npc" then nativeActor="Creature-1-2-3-4-123-ABCD";nativePlayer=false;before();expect(0)
elseif scenario=="wrong-native-actor" then nativeActor=other;before();expect(0)
elseif scenario=="native-player-unknown" then nativePlayer=nil;before();expect(0)
elseif scenario=="group-start" then intent();dispatch("QUEST_ACCEPT_CONFIRM","Mira",title,qid);expect(0)
elseif scenario=="item-offer" then intent();detail(123);expect(0)
elseif scenario=="item-interleave" then intent();detail(123);detail();expect(0)
elseif scenario=="opaque-item-interleave" then intent();detail(secret);detail();expect(0)
elseif scenario=="item-interleave-replay" then intent();detail(123);intent();detail();expect(0)
elseif scenario=="item-then-new-intent" then intent();detail(123);intent(receipt(qid,giver,receiver,"100000.2"));detail();expect(1)
elseif scenario=="pvp" then nativePvP=true;before();expect(0)
elseif scenario=="escort" then AT.GetGroupEscortReason=function()return "escort"end;before();expect(0)
elseif scenario=="unclassified" then AT.GetGroupEscortReason=function()return "unclassified"end;before();expect(0)
elseif scenario=="full-log" then count=max;before();expect(0)
elseif scenario=="protected" then protected=true;before();expect(0)
elseif scenario=="forbidden" then forbidden=true;before();expect(0)
elseif scenario=="native-block" then
 mode="native-block";before();advance(.3);intent();detail();advance(.3)
 assert(accepted==0 and acceptAttempts==1 and QuestFrame.shown==true)
elseif scenario=="combat" then combat=true;before();expect(0)
elseif scenario=="combat-transition" then before();combat=true;dispatch("PLAYER_REGEN_DISABLED");expect(0)
elseif scenario=="off-transition" then before();toggle(false);expect(0)
elseif scenario=="roster-replaced" then before();party={other};dispatch("GROUP_ROSTER_UPDATE");expect(0)
elseif scenario=="cancel" then intent();intent("C"..receipt():sub(2));detail();expect(0)
elseif scenario=="stale" then intent();advance(3.1);detail();expect(0)
elseif scenario=="old-native" then detail();advance(3.1);intent();expect(0)
elseif scenario=="closed" then before();dispatch("QUEST_FINISHED");expect(0)
elseif scenario=="secret" then nativeActor=secret;before();expect(0)
elseif scenario=="opaque-id" then qid=secret;intent(receipt(294));detail();expect(0)
elseif scenario=="intent-replay" then intent();dispatch("QUEST_FINISHED");intent();detail();expect(0)
elseif scenario=="cancel-roster-replay" then intent();intent("C"..receipt():sub(2));dispatch("GROUP_ROSTER_UPDATE");intent();detail();expect(0)
elseif scenario=="cancel-toggle-replay" then intent();intent("C"..receipt():sub(2));toggle(false);toggle(true);intent();detail();expect(0)
elseif scenario=="cancel-loading-replay" then intent();intent("C"..receipt():sub(2));dispatch("PLAYER_LEAVING_WORLD");dispatch("PLAYER_ENTERING_WORLD");intent();detail();expect(0)
elseif scenario=="accepted-roster-replay" then before();expect(1);held[qid]=nil;dispatch("GROUP_ROSTER_UPDATE");before();expect(1)
elseif scenario=="temporary-no-roster-replay" then intent();intent("C"..receipt():sub(2));party={other};dispatch("GROUP_ROSTER_UPDATE");intent(receipt(qid,other,receiver,"100000.2"),nil,nil,"Kara-Realm");party={giver,other};dispatch("GROUP_ROSTER_UPDATE");before();expect(0)
elseif scenario=="fresh-after-cancel" then intent();intent("C"..receipt():sub(2));dispatch("GROUP_ROSTER_UPDATE");intent(receipt(qid,giver,receiver,"100000.3"));detail();expect(1)
elseif scenario=="replay-saturation" then for i=1,9 do intent(receipt(qid,giver,receiver,"100000."..i))end;dispatch("GROUP_ROSTER_UPDATE");intent(receipt(qid,giver,receiver,"100000.9"));detail();expect(0);advance(12.1);intent(receipt(qid,giver,receiver,"113000.1"));detail();expect(1)
elseif scenario=="native-auto-frame" then QuestFrame.autoQuest=true;before();expect(0)
elseif scenario=="native-auto-frame-opaque" then QuestFrame.autoQuest=secret;before();expect(0)
elseif scenario=="native-fade" then QuestFrameAcceptButton.enabled=false;QuestFrameDetailPanel.fading=1;before();advance(.1);QuestFrameAcceptButton.enabled=true;QuestFrameDetailPanel.fading=nil;expect(1)
elseif scenario=="native-fade-long" then QuestFrameAcceptButton.enabled=false;QuestFrameDetailPanel.fading=1;before();advance(1.25);QuestFrameAcceptButton.enabled=true;QuestFrameDetailPanel.fading=nil;expect(1)
elseif scenario=="native-fade-permanent" then QuestFrameAcceptButton.enabled=false;QuestFrameDetailPanel.fading=1;before();advance(3.1);QuestFrameAcceptButton.enabled=true;QuestFrameDetailPanel.fading=nil;expect(0)
elseif scenario=="native-disabled" then QuestFrameAcceptButton.enabled=false;before();advance(.1);QuestFrameAcceptButton.enabled=true;expect(0)
elseif scenario=="changed-id" then before();qid=295;expect(0)
elseif scenario=="changed-actor" then before();nativeActor=other;expect(0)
elseif scenario=="changed-accept" then before();AcceptQuest=function()error("replaced handler")end;expect(0)
elseif scenario=="reentrant-actor" then AT.GetGroupEscortReason=function()nativeActor=other;return nil end;before();expect(0)
elseif scenario=="unavailable-timer" then timerMode="error";before();expect(0)
elseif scenario=="immediate-timer" then timerMode="sync";before();expect(0)
elseif scenario=="settings-on" then toggle(false);intent();detail();expect(0);toggle(true);before();expect(1)
else error("unknown "..scenario) end
return "PASS "..scenario.." attempts="..acceptAttempts.." accepted="..accepted
