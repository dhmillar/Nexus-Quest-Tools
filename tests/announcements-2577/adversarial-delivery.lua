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
if scenario=="same-members-reordered" then
 homeRoster={"Player-1-222","Player-1-333"}
 local f=init()
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01)
 complete(101);event(f,"QUEST_WATCH_UPDATE",101)
 homeRoster={"Player-1-333","Player-1-222"}
 event(f,"GROUP_ROSTER_UPDATE");tick(2)
 assert(#sent==2 and attempts==2 and sent[2].at-sent[1].at>=1,"reordered members discarded or duplicated completion")
elseif scenario=="new-party-queue-retire" then
 held[102]=true;progress[102]=1;completed[102]=false
 -- Include a third ordinary quest in the new-party scenario.
 local original=C_QuestLog.GetNumQuestLogEntries
 C_QuestLog.GetNumQuestLogEntries=function()local n=#ids();if held[102]then n=n+1 end;return n,n end
 local get=C_QuestLog.GetInfo
 C_QuestLog.GetInfo=function(i)if i==#ids()+1 then return {questID=102,isHeader=false,title="Quest 102",isComplete=completed[102]}end return get(i)end
 local f=init()
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01)
 complete(101);event(f,"QUEST_WATCH_UPDATE",101)
 homeRoster={"Player-1-444"};event(f,"GROUP_ROSTER_UPDATE");tick(2)
 assert(#sent==1,"old audience's queued message leaked to new party")
 complete(102);event(f,"QUEST_WATCH_UPDATE",102);tick(2)
 assert(#sent==2 and sent[2].message:find("Quest 102",1,true),"new-party legitimate completion suppressed")
elseif scenario=="lost-native-pacing" then
 local f=init();loseNextPacing=true
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01)
 complete(101);event(f,"QUEST_WATCH_UPDATE",101)
 tick(2)
 event(f,"GROUP_ROSTER_UPDATE");tick(2)
 assert(#sent==2 and attempts==2 and sent[2].at-sent[1].at>=1,"lost accepted timer stranded or duplicated pending quest")
elseif scenario=="restriction-after-queue" then
 local f=init()
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01)
 complete(101);event(f,"QUEST_WATCH_UPDATE",101)
 locked=true;event(f,"ADDON_RESTRICTION_STATE_CHANGED");tick(1.4)
 assert(#sent==1 and blockedReads==0)
 locked=false;event(f,"ADDON_RESTRICTION_STATE_CHANGED");tick(2)
 assert(#sent==2 and attempts==2 and sent[2].at-sent[1].at>=1,"same exact roster pending quest lost after gate reopened")
elseif scenario:match("^blocked%-paid%-queued%-loading") then
 local f=init()
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01)
 assert(#sent==1)
 locked=true;event(f,"ADDON_RESTRICTION_STATE_CHANGED")
 event(f,"QUEST_TURNED_IN",777,350,120)
 assert(#sent==1 and blockedReads==0)
 locked=false;event(f,"GROUP_ROSTER_UPDATE")
 -- A normal load happens before retained spacing timer can send the
 -- same-roster paid event. No quest 777 is held because it was turned in.
 local control=scenario:match("^blocked%-paid%-queued%-loading%-(.+)$")
 if control=="changed-party" then homeRoster={"Player-1-444"} end
 if control=="provider" then C_QuestLog.IsOnQuest=function(i)native();return held[i]==true end end
 if control=="clock" then local old=GetTime;GetTime=function()return old()end end
 if control=="reacquired" then
    held[777]=true;progress[777]=1;completed[777]=false
 end
 if control=="gate" then locked=true end
 event(f,"PLAYER_ENTERING_WORLD",false,false)
 tick(2)
 if control then
    assert(#sent==1 and attempts==1 and blockedReads==0,"stale paid proof crossed a changed audience/readiness/gate")
    if control=="gate" then locked=false;event(f,"ADDON_RESTRICTION_STATE_CHANGED");tick(2);assert(#sent==1) end
 else
    assert(#sent==2 and attempts==2 and sent[2].message:find("Quest 777",1,true)
       and sent[2].at-sent[1].at>=1,"same-roster gated native paid event lost during normal loading before spacing elapsed")
    event(f,"QUEST_TURNED_IN",777,350,120);tick(2)
    assert(#sent==2 and attempts==2,"loaded paid event repeated")
 end
elseif scenario=="mixed-queued-loading" then
 local f=init()
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01)
 assert(#sent==1)
 -- Ordinary paid quest and a held Ready completion queue behind the
 -- first announcement before chat becomes temporarily restricted.
 event(f,"QUEST_TURNED_IN",777,350,120)
 complete(101);event(f,"QUEST_WATCH_UPDATE",101)
 locked=true;event(f,"ADDON_RESTRICTION_STATE_CHANGED")
 event(f,"QUEST_TURNED_IN",778,350,120)
 assert(#sent==1 and blockedReads==0)
 locked=false;event(f,"GROUP_ROSTER_UPDATE")
 event(f,"PLAYER_ENTERING_WORLD",false,false)
 tick(5)
 assert(#sent==4 and attempts==4,"mixed held/ordinary-paid/deferred-paid queue lost or duplicated across ordinary zone transfer")
 for i=2,4 do assert(sent[i].at-sent[i-1].at>=1,"mixed transferred queue pacing lost") end
 assert(sent[2].message:find("Quest 777",1,true) and sent[3].message:find("Quest 101",1,true)
    and sent[4].message:find("Quest 778",1,true),"mixed same-audience queue order changed")
 for _,id in ipairs({777,101,778}) do event(f,"QUEST_TURNED_IN",id,350,120) end
 tick(3);assert(#sent==4 and attempts==4,"mixed loaded paid/Ready completion repeated")
elseif scenario=="pending-log-paid-then-gate" then
 local f=init()
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01)
 assert(#sent==1)
 -- A native paid completion is already rate-limited, then the client's
 -- own log updates for a separate newly Ready quest just before zoning.
 event(f,"QUEST_TURNED_IN",777,350,120)
 complete(101);event(f,"UNIT_QUEST_LOG_CHANGED","player")
 event(f,"PLAYER_ENTERING_WORLD",false,false)
 tick(.1);assert(#sent==1,"loading broke pending pacing")
 -- Combat or another legal native restriction can close chat while both
 -- credits are now queued and reopen to the same party.
 locked=true;event(f,"ADDON_RESTRICTION_STATE_CHANGED");tick(1)
 assert(#sent==1 and blockedReads==0)
 locked=false;event(f,"GROUP_ROSTER_UPDATE");tick(4)
 assert(#sent==3 and attempts==3 and sent[2].message:find("Quest 777",1,true)
    and sent[3].message:find("Quest 101",1,true),"mixed pre-load paid and pending own-log completion lost or reordered")
 assert(sent[2].at-sent[1].at>=1 and sent[3].at-sent[2].at>=1)
 event(f,"QUEST_TURNED_IN",777,350,120);event(f,"QUEST_TURNED_IN",101,350,120);tick(2)
 assert(#sent==3 and attempts==3,"mixed credits sent twice")
elseif scenario=="rowless-ready-paid-reorder-loading" then
 homeRoster={"Player-1-222","Player-1-333"}
 local old=C_QuestLog.GetQuestObjectives
 C_QuestLog.GetQuestObjectives=function(id)
    if id==101 then native();return nil end
    return old(id)
 end
 local f=init()
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01)
 assert(#sent==1)
 event(f,"QUEST_TURNED_IN",777,350,120)
 -- Delivery/interaction quests can have no objective table. Native held
 -- Ready transition is positive on the player's own quest log event.
 complete(101);event(f,"UNIT_QUEST_LOG_CHANGED","player")
 event(f,"PLAYER_ENTERING_WORLD",false,false)
 homeRoster={"Player-1-333","Player-1-222"}
 event(f,"GROUP_ROSTER_UPDATE");tick(4)
 assert(#sent==3 and attempts==3 and sent[2].message:find("Quest 777",1,true)
    and sent[3].message:find("Quest 101",1,true),"rowless Ready or paid queue lost across loading and unchanged member reorder")
 assert(sent[2].at-sent[1].at>=1 and sent[3].at-sent[2].at>=1)
 event(f,"QUEST_TURNED_IN",777,350,120);event(f,"QUEST_TURNED_IN",101,350,120);tick(2)
 assert(#sent==3 and attempts==3 and blockedReads==0,"rowless same-party completion repeated")
elseif scenario=="delayed-load-rowless-gated-paid" then
 homeRoster={"Player-1-222","Player-1-333"}
 local old=C_QuestLog.GetQuestObjectives
 C_QuestLog.GetQuestObjectives=function(id)if id==101 then native();return nil end return old(id)end
 local f=init()
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.01);assert(#sent==1)
 locked=true;event(f,"ADDON_RESTRICTION_STATE_CHANGED")
 event(f,"QUEST_TURNED_IN",777,350,120)
 assert(#sent==1 and blockedReads==0)
 locked=false;event(f,"GROUP_ROSTER_UPDATE")
 complete(101);event(f,"UNIT_QUEST_LOG_CHANGED","player")
 -- A normal loading screen can delay previously scheduled UI callbacks.
 -- The monotonic clock continues while no Lua timer has dispatched.
 now=now+3
 event(f,"PLAYER_ENTERING_WORLD",false,false);tick(4)
 assert(#sent==3 and attempts==3 and sent[2].message:find("Quest 777",1,true)
    and sent[3].message:find("Quest 101",1,true),"delayed normal load lost gated paid or rowless own-log ready completion")
 assert(sent[2].at-sent[1].at>=1 and sent[3].at-sent[2].at>=1)
 event(f,"QUEST_TURNED_IN",777,350,120);event(f,"QUEST_TURNED_IN",101,350,120);tick(2)
 assert(#sent==3 and attempts==3 and blockedReads==0,"delayed load queue repeated")
elseif scenario=="explicit-refusal" then
 local f=init();chatRefusal=true
 complete(100);event(f,"QUEST_WATCH_UPDATE",100);tick(.2)
 assert(attempts==1 and #sent==0,"explicit refusal not modeled")
 chatRefusal=false;event(f,"QUEST_LOG_UPDATE");tick(2)
 assert(attempts==1 and #sent==0,"explicitly refused attempted chat was resent")
 complete(101);event(f,"QUEST_WATCH_UPDATE",101);tick(2)
 assert(#sent==1 and attempts==2 and sent[1].message:find("Quest 101",1,true),"next independent completion suppressed")
end
print("PASS",scenario)
