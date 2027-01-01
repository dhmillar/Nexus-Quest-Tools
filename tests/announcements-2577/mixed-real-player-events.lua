local src=assert(arg[1])
local frames,timers,sent,notes={}, {}, {}, {}
local now=100
local gated=false
local blockedReads=0
local function nativeQuestRead()if gated then blockedReads=blockedReads+1;error("quest read under native chat gate")end end
local roster={"Player-1-222","Player-1-333","Player-1-444","Player-1-555"}
function GetTime()return now end
function GetBuildInfo()return "1.60.1","71619" end
function issecretvalue()return false end
LE_PARTY_CATEGORY_HOME=1;LE_PARTY_CATEGORY_INSTANCE=2
function IsInGroup(c)return c~=2 end
function IsInRaid()return false end
function GetNumSubgroupMembers(c)return c==2 and 0 or #roster end
function UnitGUID(u)if u=="player"then return "Player-1-111"end;return roster[tonumber(u:match("party(%d)"))]end
C_ChatInfo={AreOutgoingAddonChatMessagesRestricted=function()return gated end,InChatMessagingLockdown=function()return false end,
 SendChatMessage=function(m,c)assert(c=="PARTY" and not gated);sent[#sent+1]={message=m,at=now}end}
function CreateFrame()
 local f={events={}};function f:RegisterEvent(e)self.events[e]=true end;function f:SetScript(k,fn)self[k]=fn end
 frames[#frames+1]=f;return f
end
C_Timer={After=function(dt,fn)timers[#timers+1]={at=now+dt,fn=fn}end}
local function tick(dt)
 local finish=now+dt
 for _=1,1000 do
  table.sort(timers,function(a,b)return a.at<b.at end)
  if not timers[1] or timers[1].at>finish then now=finish;return end
  local r=table.remove(timers,1);now=math.max(now,r.at);r.fn()
 end
 error("unexpected timer loop")
end
local qs={101,102,103,104}
local held,ready,counts={},{},{}
local function ids()
 local v={};for _,q in ipairs(qs)do if held[q]then v[#v+1]=q end end;return v
end
local function title(q)nativeQuestRead();return "Repeat Quest "..q end
C_QuestLog={
 GetNumQuestLogEntries=function()nativeQuestRead();local n=#ids();return n,n end,
 GetInfo=function(i)nativeQuestRead();local q=ids()[i];if q then return {questID=q,isHeader=false,title=title(q),isComplete=ready[q]}end end,
 GetLogIndexForQuestID=function(q)nativeQuestRead();for i,v in ipairs(ids())do if v==q then return i end end end,
 GetTitleForQuestID=title,
 ReadyForTurnIn=function(q)nativeQuestRead();return held[q] and ready[q] or false end,
 IsComplete=function(q)nativeQuestRead();return held[q] and ready[q] or false end,
 IsOnQuest=function(q)nativeQuestRead();return held[q]==true end,
 GetQuestObjectives=function(q)
  nativeQuestRead();if not held[q] or q==104 then return nil end
  return {{type="monster",text="Scouts slain: "..(counts[q] or 0).."/3",numRequired=3,numFulfilled=counts[q] or 0,finished=ready[q]==true}}
 end,
 GetNumQuestWatches=function()nativeQuestRead();return 0 end,
}
local AT={db={enabled=true,rankQuestPartyAnnouncements=true},char={},GetPrimaryMarker=function()return 7 end,Say=function(m)notes[#notes+1]=m end}
SlashCmdList={}
assert(loadfile(src))("NQT",AT);AT.InitRankQuestAnnouncements()
local f=frames[#frames];local function event(e,...)assert(f.events[e]);f.OnEvent(f,e,...)end
local all={}
for round=1,20 do
 local first=#sent
 for _,q in ipairs(qs)do
  held[q],ready[q],counts[q]=true,false,2
  event("QUEST_ACCEPTED",q)
 end
 tick(.4)
 -- Two positively scoped completions establish a first native send and
 -- one pending whole notice, then a genuine player-log wake owns the two
 -- remaining completed quests (one has no native objective list).
 for _,q in ipairs({101,102})do ready[q],counts[q]=true,3;event("QUEST_WATCH_UPDATE",q) end
 for _,q in ipairs({103,104})do ready[q],counts[q]=true,3 end
 if round%2==0 then event("UNIT_QUEST_LOG_CHANGED","player") else event("QUEST_LOG_UPDATE") end
 if round%2==0 then now=now+({2,5,10,30})[(round/2)%4+1];event("PLAYER_ENTERING_WORLD",false,false) end
 tick(.3)
 roster[1],roster[2],roster[3],roster[4]=roster[4],roster[1],roster[2],roster[3];event("GROUP_ROSTER_UPDATE")
 if round%3==0 then gated=true;event("ADDON_RESTRICTION_STATE_CHANGED") end
 for j,q in ipairs(qs)do
  held[q]=false
  if j%2==0 then event("QUEST_REMOVED",q,false);event("QUEST_TURNED_IN",q,100,0)
  else event("QUEST_TURNED_IN",q,100,0);event("QUEST_REMOVED",q,false) end
 end
 if gated then gated=false;event("GROUP_ROSTER_UPDATE") end
 tick(5)
 assert(#sent-first==4,"round "..round.." expected 4 unique whole notices, got "..(#sent-first))
 local seen={}
 for i=first+1,#sent do
  local q=assert(tonumber(sent[i].message:match("Repeat Quest (%d+)")),"missing exact quest title")
  assert(sent[i].message:find("Quest complete!",1,true) and not seen[q],"duplicate/nonwhole")
  if i>1 then assert(sent[i].at-sent[i-1].at>=.999,"pacing violated")end
  seen[q]=true;all[q]=(all[q] or 0)+1
 end
end
for _,q in ipairs(qs)do assert(all[q]==20)end
assert(blockedReads==0,"quest read during native restriction")
print("PASS 20 repeatable acceptance cycles, 80 whole quest notices; no duplicate, all paid/removal orderings, same roster reorder, 10 variable 2–30s loading transitions, 4-peer reorder, native own/log wakes, 6 restriction cycles, zero gated quest reads, pacing and objective-list absence")
