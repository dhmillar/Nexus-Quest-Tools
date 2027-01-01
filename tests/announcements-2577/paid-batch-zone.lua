local modulePath,scenario=arg[1],arg[2]
local t=10;local timers,frames,sent,diag={},{},{},{}
function GetTime()return t end
function GetBuildInfo()return "1.60.1","71619" end
function issecretvalue()return false end
function CreateFrame()local f={events={}};function f:RegisterEvent(e)self.events[e]=true end;function f:SetScript(k,v)self[k]=v end;frames[#frames+1]=f;return f end
C_Timer={After=function(s,f)timers[#timers+1]={at=t+s,fn=f}end}
local function advance(d)local target=t+d;while true do table.sort(timers,function(a,b)return a.at<b.at end);local e=timers[1];if not e or e.at>target then break end;table.remove(timers,1);t=e.at;e.fn()end;t=target end
LE_PARTY_CATEGORY_HOME=1;LE_PARTY_CATEGORY_INSTANCE=2
function IsInGroup(cat)return cat~=2 end
function IsInRaid(cat)return false end
function GetNumSubgroupMembers(cat)return cat==2 and 0 or 1 end
local peer="Player-100-DEF";local restriction=false
function UnitGUID(u) return ({player="Player-100-ABC",party1=peer})[u] end
C_ChatInfo={AreOutgoingAddonChatMessagesRestricted=function()return restriction end,InChatMessagingLockdown=function()return false end,SendChatMessage=function(m,c) assert(not restriction and c=="PARTY");sent[#sent+1]=m end}
local held,complete,names,objectives={},{},{},{}
for q=101,114 do held[q]=true;names[q]="Quest "..q end
C_QuestLog={GetNumQuestLogEntries=function()return 14,14 end,
 GetInfo=function(i)local q=100+i;if held[q] then return {questID=q,isHeader=false,title=names[q]}end end,
 GetQuestObjectives=function(q)if held[q] then return objectives[q]end end,
 ReadyForTurnIn=function(q)return complete[q]==true end,IsComplete=function(q)return complete[q]==true end,
 GetLogIndexForQuestID=function(q)if held[q] then return q-100 end end,GetTitleForQuestID=function(q)return names[q]end,
 IsOnQuest=function(q)return held[q]==true end,GetNumQuestWatches=function()return 0 end,GetQuestIDForQuestWatchIndex=function()end}
local AT={db={enabled=true,rankQuestPartyAnnouncements=true},char={},Say=function(m)diag[#diag+1]=m end,GetPrimaryMarker=function()return 7 end}
SlashCmdList={}
assert(loadfile(modulePath))("NQT",AT);AT.InitRankQuestAnnouncements()
local frame=frames[#frames];local function event(e,...)assert(frame.events[e]);frame.OnEvent(frame,e,...)end
for q=101,114 do held[q]=false;event("QUEST_TURNED_IN",q,100,0)end
assert(#sent==1,"native pacing control")
if scenario=="changed-roster" then peer="Player-100-GHI" end
if scenario=="restriction" then restriction=true end
if scenario~="control" then event("PLAYER_ENTERING_WORLD",false,false)end
advance(20)
if scenario=="zone-dupe" then event("QUEST_TURNED_IN",114,100,0);advance(2) end
if scenario=="changed-roster" or scenario=="restriction" then assert(#sent==1,"old audience crossed gate")
else assert(#sent==14,"lost "..(14-#sent).." already queued whole paid notices across loading")
 for q=101,114 do local m=sent[q-100];assert(m and m:find("[Quest "..q.."] Quest complete!",1,true),"lost order or duplicate paid message")end
end
print("PASS 14 paid completions",scenario)
