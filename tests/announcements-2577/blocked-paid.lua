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
C_Timer={After=function(dt,fn)timers[#timers+1]={at=now+dt,fn=fn}end}
local function tick(dt)
 local finish=now+dt
 while true do
    table.sort(timers,function(a,b)return a.at<b.at end)
    if not timers[1] or timers[1].at>finish then break end
    local r=table.remove(timers,1);now=r.at;r.fn()
 end
 now=finish
end
C_ChatInfo={AreOutgoingAddonChatMessagesRestricted=function()return realmRestricted end,
 InChatMessagingLockdown=function()return locked end,
 SendChatMessage=function(message,channel)
   assert(not locked and not realmRestricted,"restricted outbound call")
   assert(channel=="PARTY" or channel=="INSTANCE_CHAT")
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
if scenario=="normal" then
 local f=init();complete(100);event(f,"UNIT_QUEST_LOG_CHANGED","player");tick(.3)
 diag();assert(#sent==1 and sent[1].channel=="PARTY" and sent[1].message:find("Quest complete!",1,true))
 event(f,"QUEST_TURNED_IN",100);tick(2);assert(#sent==1)
elseif scenario=="dual-equal-size" then
 homeRoster={"Player-1-222"};instanceRoster={"Player-1-333"};instance=true
 local f=init();tick(.5);complete(100);event(f,"UNIT_QUEST_LOG_CHANGED","player");tick(.3)
 diag();assert(#sent==1 and sent[1].channel=="INSTANCE_CHAT","active ordinary instance party completion never routed")
elseif scenario=="dual-same-size-same" or scenario=="dual-smaller-home" or scenario=="instance-only" or scenario=="dual-unreadable-instance" then
 if scenario=="dual-same-size-same" then homeRoster={"Player-1-222"};instanceRoster={"Player-1-222"};instance=true
 elseif scenario=="dual-smaller-home" then homeRoster={"Player-1-222"};instanceRoster={"Player-1-222","Player-1-333"};instance=true
 elseif scenario=="instance-only" then home=false;instance=true;instanceRoster={"Player-1-333"}
 else
    homeRoster={"Player-1-222"};instanceRoster={"Player-1-333"};instance=true
    local old=C_PartyInfo.IsGUIDInGroup
    C_PartyInfo.IsGUIDInGroup=function(guid,cat)if guid=="Player-1-333" and cat==2 then return nil end;return old(guid,cat)end
 end
 local f=init();tick(.5);complete(100);event(f,"UNIT_QUEST_LOG_CHANGED","player");tick(.3)
 diag()
 if scenario=="dual-unreadable-instance" then assert(#sent==0,"unreadable membership cannot authorize send")
 else
    local wanted=scenario=="dual-same-size-same" and "PARTY" or "INSTANCE_CHAT"
    assert(#sent==1 and sent[1].channel==wanted,"existing party routing changed")
 end
elseif scenario=="restriction-roster" then
 local f=init()
 locked=true;event(f,"ADDON_RESTRICTION_STATE_CHANGED")
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);assert(#sent==0)
 locked=false;event(f,"GROUP_ROSTER_UPDATE");tick(2)
 diag();assert(#sent==1 and sent[1].message:find("Quest complete!",1,true),"same-party roster reopening lost exact prior scoped completion")
 assert(blockedReads==0)
elseif scenario=="same-roster-rate" then
 local f=init()
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01)
 complete(101);event(f,"QUEST_WATCH_UPDATE",101)
 event(f,"GROUP_ROSTER_UPDATE");tick(2)
 diag();assert(#sent==2 and sent[2].at-sent[1].at>=1)
elseif scenario:match("^blocked%-paid") then
 local kind=scenario:match("^blocked%-paid%-(.+)$")
 if kind=="prior-ready" then complete(100) end
 local f=init()
 if kind=="accepting" then
    event(f,"QUEST_ACCEPTED",777)
 end
 if kind=="cold" then
    AT.db.rankQuestPartyAnnouncements=false;AT.RefreshRankQuestAnnouncements()
 end
 locked=true;event(f,"ADDON_RESTRICTION_STATE_CHANGED")
 if kind=="accepting-blocked" then event(f,"QUEST_ACCEPTED",777) end
 local id=kind=="prior-ready" and 100 or 777
 local xp,money=350,120
 if kind=="opaque" then xp=opaque end
 if kind=="zero" then xp,money=0,0 end
 if kind=="removed" then event(f,"QUEST_REMOVED",id) end
 if kind=="unknown-audience" then homeRoster={} end
 event(f,"QUEST_TURNED_IN",id,xp,money)
 event(f,"QUEST_TURNED_IN",id,xp,money)
 assert(#sent==0 and blockedReads==0,"gated event issued native call or quest read")
 if kind=="changed-audience" then homeRoster={"Player-1-333"} end
 if kind=="unknown-audience" then homeRoster={"Player-1-222"} end
 if kind=="provider" then C_QuestLog.IsOnQuest=function(i)native();return held[i]==true end end
 if kind=="cold" then AT.db.rankQuestPartyAnnouncements=true end
 locked=false;event(f,"ADDON_RESTRICTION_STATE_CHANGED");tick(2)
 diag()
 if kind=="unknown" then
    assert(#sent==1 and sent[1].message:find("Quest 777",1,true),"ordinary paid event under temporary chat restriction lost")
    event(f,"QUEST_TURNED_IN",id,xp,money);tick(2);assert(#sent==1,"duplicate native paid event resent")
 else assert(#sent==0,"unsafe or previously suppressed paid event was announced "..kind) end
elseif scenario=="restrict-at-start" then
 locked=true;local f=init();complete(100);event(f,"QUEST_WATCH_UPDATE",100)
 locked=false;event(f,"ADDON_RESTRICTION_STATE_CHANGED");tick(1);assert(#sent==0)
 complete(101);event(f,"QUEST_WATCH_UPDATE",101);tick(1);diag();assert(#sent==1)
end
print("PASS",scenario)
