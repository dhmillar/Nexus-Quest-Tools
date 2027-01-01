local modulePath,scenario=arg[1],arg[2]
local t=10;local timers,frames,sent,diag={},{},{},{}
function GetTime()return t end
function GetBuildInfo()return "1.60.1","71619" end
function issecretvalue()return false end
function CreateFrame()local f={events={}};function f:RegisterEvent(e)self.events[e]=true end;function f:SetScript(k,v)self[k]=v end;frames[#frames+1]=f;return f end
C_Timer={After=function(s,f)timers[#timers+1]={at=t+s,fn=f}end}
local function advance(d)local target=t+d;while true do table.sort(timers,function(a,b)return a.at<b.at end);local e=timers[1];if not e or e.at>target then break end;table.remove(timers,1);t=e.at;e.fn()end;t=target end
LE_PARTY_CATEGORY_HOME=1;LE_PARTY_CATEGORY_INSTANCE=2
local mode="home"
function IsInGroup(cat)if cat==1 then return mode~="instance" elseif cat==2 then return mode~="home" end;return true end
function IsInRaid(cat)return false end
function GetNumSubgroupMembers(cat)if cat==1 then return mode=="instance" and 0 or 1 elseif cat==2 then return mode=="home" and 0 or 4 end;return mode=="home" and 1 or 4 end
local peer="Player-100-DEF";local restriction=false
function UnitGUID(u)return ({player="Player-100-ABC",party1=peer,party2="Player-100-GHI",party3="Player-100-JKL",party4="Player-100-MNO"})[u]end
C_PartyInfo={IsGUIDInGroup=function(guid,category)return category==2 and mode~="home" and (guid=="Player-100-ABC" or guid==peer or guid=="Player-100-GHI" or guid=="Player-100-JKL" or guid=="Player-100-MNO") or category==1 and mode~="instance" and (guid=="Player-100-ABC" or guid==peer)end}
local channels={}
C_ChatInfo={AreOutgoingAddonChatMessagesRestricted=function()return restriction end,InChatMessagingLockdown=function()return false end,SendChatMessage=function(m,c) assert(not restriction);sent[#sent+1]=m;channels[#channels+1]=c end}
local held,complete,names,objectives={},{},{},{}
for q=101,103 do held[q]=true;names[q]="Quest "..q;objectives[q]={{type="monster",text="Wolf slain: 0/1",finished=false,numFulfilled=0,numRequired=1}} end
local function done(q) complete[q]=true;local row=objectives[q][1];row.text="Wolf slain: 1/1";row.finished=true;row.numFulfilled=1 end
C_QuestLog={GetNumQuestLogEntries=function()return 3,3 end,GetInfo=function(i)local q=100+i;if held[q] then return {questID=q,isHeader=false,title=names[q]}end end,GetQuestObjectives=function(q)if held[q] then return objectives[q]end end,ReadyForTurnIn=function(q)return complete[q]==true end,IsComplete=function(q)return complete[q]==true end,GetLogIndexForQuestID=function(q)if held[q] then return q-100 end end,GetTitleForQuestID=function(q)return names[q]end,IsOnQuest=function(q)return held[q]==true end,GetNumQuestWatches=function()return 0 end,GetQuestIDForQuestWatchIndex=function()end}
local AT={db={enabled=true,rankQuestPartyAnnouncements=true},char={},Say=function(m)diag[#diag+1]=m end,GetPrimaryMarker=function()return 7 end}
SlashCmdList={}
assert(loadfile(modulePath))("NQT",AT);AT.InitRankQuestAnnouncements()
local frame=frames[#frames];local function event(e,...)assert(frame.events[e]);frame.OnEvent(frame,e,...)end
done(101);event("QUEST_WATCH_UPDATE",101);assert(#sent==1 and channels[1]=="PARTY")
done(102);event("QUEST_WATCH_UPDATE",102);assert(#sent==1)
mode=scenario
event("GROUP_ROSTER_UPDATE");event("PLAYER_ENTERING_WORLD",false,false)
advance(2)
assert(#sent==1,"old home-party queue crossed native category audience")
done(103);event("QUEST_WATCH_UPDATE",103);advance(3)
assert(#sent==2 and sent[2]:find("[Quest 103]",1,true) and channels[2]=="INSTANCE_CHAT","new ordinary instance audience did not get its own completion")
event("QUEST_TURNED_IN",103,100,0);advance(2);assert(#sent==2)
print("PASS real party-to-instance audience transition",scenario)
