local path,scenario,db=...
local messages,alerts,events,timers={}, {},{},{}
local AT={db={enabled=true,groupEscortConfirm=true},char={}}
AT.Say=function(t) messages[#messages+1]=t end
UIErrorsFrame={AddMessage=function(_,t) alerts[#alerts+1]=t end}
local qid=96067
local objective="Help Sleebo test his creation."
local title="Rock 'em and Sock 'em"
local group,shown,held,auto,stock=true,true,false,false,true
local now,callback,accepted=1,nil,0
local popup,declined
local combat,protected=false,false
local objectives=nil
local function frame()
 return {IsShown=function()return shown end,IsForbidden=function()return false end,IsProtected=function()return protected end,
 CanChangeProtectedState=function()return true end,CanBeAccessedInContext=function()return true end,IsVisible=function()return shown end,
 GetScript=function(_,k)return callback end,SetScript=function(_,k,f)callback=f end}
end
QuestFrame,QuestFrameDetailPanel,QuestFrameAcceptButton=frame(),frame(),frame()
GetQuestID=function()return qid end
GetTitleText=function()return title end
GetObjectiveText=function()return objective end
QuestGetAutoAccept=function()return auto end
IsInGroup=function()return group end
IsInRaid=function()return false end
InCombatLockdown=function()return combat end
GetTime=function()return now end
GetBuildInfo=function()return "1.60.1","71619" end
issecretvalue=function(v)return false end
canaccessvalue=function(v)return true end
C_QuestLog={GetQuestTagInfo=function()return nil end, IsOnQuest=function(id)return held and id==qid end,
 GetQuestObjectives=function(id)if id==qid then return objectives end end,
 GetTitleForQuestID=function(id) if id==qid then return title end end,
 GetNumQuestLogEntries=function()return 1,1 end}
MAX_QUESTS=25
C_Timer={After=function(dt,f)timers[#timers+1]={dt,f} end}
local function drain()
 local n=0
 while #timers>0 do local t=table.remove(timers,1);now=now+t[1];t[2]();n=n+1;assert(n<40,"unbounded") end
end
QuestDetailAcceptButton_OnClick=function()accepted=accepted+1 end
callback=QuestDetailAcceptButton_OnClick
StaticPopupDialogs={}
StaticPopup_Show=function(which,label,_,data) popup={which=which,label=label,data=data};return popup end
DeclineQuest=function()declined=(declined or 0)+1 end
StaticPopup_Hide=function() end
CreateFrame=function()
 local e={}
 function e:SetScript(k,f) if k=="OnEvent" then self.handler=f end end
 function e:RegisterEvent(k) events[k]=self end
 return e
end
local function fire(ev,...)
 local f=assert(events[ev],ev);f.handler(f,ev,...)
end
assert(loadfile(db.."/EscortOfferData.lua"))("NQT_Database",AT)
assert(loadfile(db.."/LevelGuideData.lua"))("NQT_Database",AT)
assert(loadfile(db.."/LevelGuideObjectiveText.lua"))("NQT_Database",AT)
assert(loadfile(db.."/LevelGuideRewardData.lua"))("NQT_Database",AT)
assert(loadfile(path))("NQT",AT)
AT.InitEscortConfirm()
local function has(s)
 for _,v in ipairs(alerts) do if v:find(s,1,true) then return true end end
end
local function expect(s)assert(has(s),scenario.." missing visible warning "..s.." alerts="..table.concat(alerts," | "))end
if scenario=="sleebo-solo" then
 group=false;fire("QUEST_DETAIL");drain();expect("Rock 'em and Sock 'em")
elseif scenario=="sleebo-group" then
 fire("QUEST_DETAIL");drain();expect("Rock 'em and Sock 'em")
elseif scenario=="sleebo-accept" then
 group=false;shown=false;held=true;fire("QUEST_ACCEPTED",qid);drain();expect("Rock 'em and Sock 'em")
elseif scenario=="sleebo-invite" then
 shown=false;fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain();expect("Rock 'em and Sock 'em")
elseif scenario=="normal-sleebo" then
 qid=96063;title="Gaseous Gold";objective="Gather 8 Marsh Gas Vials for Sleebo Fizzlespout."
 group=false;fire("QUEST_DETAIL");drain();held=true;fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==0)
elseif scenario=="escort-solo" then
 qid=648;title="Rescue OOX-17/TN!";objective="Escort the homing robot to safety."
 group=false;fire("QUEST_DETAIL");drain();expect("Escort quest")
elseif scenario=="native-event" then
 qid=999999;title="Native event fixture";objective="not used"
 shown=false;held=true;objectives={{type="event",finished=false,numRequired=1,numFulfilled=0}}
 fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==0,"generic native event type is not scripted-start evidence")
elseif scenario=="native-normal" then
 qid=96063;title="Gaseous Gold";objective="not used"
 shown=false;held=true;objectives={{type="item",finished=false,numRequired=8,numFulfilled=0}}
 fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==0)
elseif scenario=="disabled" then
 AT.db.groupEscortConfirm=false;fire("QUEST_DETAIL");drain();held=true;fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==0)
elseif scenario=="late-objective" then
 qid=999999;title="Native event fixture";shown=false;held=false
 fire("QUEST_ACCEPTED",qid);assert(#alerts==0)
 held=true;objectives={{type="escort",finished=false,numRequired=1,numFulfilled=0}}
 drain();expect("Native event fixture");assert(#alerts==1)
 fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==1)
 fire("QUEST_REMOVED",qid,false);fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==2)
elseif scenario=="auto-protected" then
 protected=true;combat=true;auto=true;held=true;group=false
 fire("QUEST_DETAIL");drain();assert(#alerts==0)
 fire("QUEST_ACCEPTED",qid);drain();expect("Rock 'em and Sock 'em");assert(#alerts==1)
elseif scenario=="invite-duplicate" then
 protected=true;shown=false;group=true
 C_QuestLog.GetNumQuestLogEntries=function()return 25,25 end
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid)
 drain();expect("Rock 'em and Sock 'em");assert(#alerts==1)
 qid=648;title="Rescue OOX-17/TN!";fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid)
 expect("Escort quest");assert(#alerts==2)
elseif scenario=="accepted-cancel" then
 qid=999999;title="Native event fixture";shown=false;held=false
 fire("QUEST_ACCEPTED",qid)
 fire("QUEST_REMOVED",qid,false);held=true;objectives={{type="escort",finished=false}}
 drain();assert(#alerts==0)
 held=false;objectives=nil;fire("QUEST_ACCEPTED",qid)
 fire("PLAYER_LEAVING_WORLD");fire("PLAYER_ENTERING_WORLD");held=true;objectives={{type="escort",finished=false}}
 drain();assert(#alerts==0)
 held=false;objectives=nil;fire("QUEST_ACCEPTED",qid)
 AT.db.groupEscortConfirm=false;AT.RefreshEscortConfirm();held=true;objectives={{type="escort",finished=false}}
 drain();assert(#alerts==0)
 AT.db.groupEscortConfirm=true;held=false;objectives=nil;fire("QUEST_ACCEPTED",qid)
 local previous=C_QuestLog;C_QuestLog={GetQuestTagInfo=previous.GetQuestTagInfo,IsOnQuest=previous.IsOnQuest,GetQuestObjectives=previous.GetQuestObjectives}
 held=true;objectives={{type="escort",finished=false}};drain();assert(#alerts==0)
elseif scenario=="manual-confirm" then
 fire("QUEST_DETAIL");drain();expect("Rock 'em and Sock 'em")
 callback(QuestFrameAcceptButton,"LeftButton")
 assert(popup and popup.which=="NQT_GROUP_ESCORT_CONFIRM");assert(accepted==0)
 StaticPopupDialogs[popup.which].OnAccept(nil,popup.data)
 assert(accepted==1,"must be explicit manual yes")
 accepted=0;popup=nil
 fire("QUEST_FINISHED");fire("QUEST_DETAIL");drain()
 callback(QuestFrameAcceptButton,"LeftButton");assert(popup)
 StaticPopupDialogs[popup.which].OnCancel(nil,popup.data,"clicked")
 assert(declined==1 and accepted==0,"must be explicit manual no")
elseif scenario=="late-solo-detail" then
 group=false;shown=false;qid=0;fire("QUEST_DETAIL")
 qid=96067;shown=true;drain();expect("Rock 'em and Sock 'em")
elseif scenario=="ordinary-invite" then
 qid=96063;title="Gaseous Gold";fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain();assert(#alerts==0)
elseif scenario=="three-ordinary-interactions" then
 -- Exact LevelGuideInteractionDetails: report, read, and multiple visits.
 local rows={{79945,"Report back to Katherine the Pure"},{953,"Read the Lay of Ameth'Aran"},{905,"Visit Blue Raptor Nest"}}
 for _,row in ipairs(rows) do
  qid=row[1];title=AT.ForeverLevelGuideQuests[qid][9];shown=false;held=true;group=false
  objectives={{type="event",finished=false,text=row[2],numRequired=1,numFulfilled=0}}
  fire("QUEST_ACCEPTED",qid);drain()
 end
 assert(#alerts==0,"ordinary authored interactions are not scripted starts")
elseif scenario=="ordinary-report-offer" then
 qid=92947;title="Making Our Move";objective="Report to Hyusaa Quickbreeze";group=true
 objectives={{type="event",finished=false,text="Report to Hyusaa Quickbreeze",numRequired=1,numFulfilled=0}}
 fire("QUEST_DETAIL");drain();assert(#alerts==0)
 callback(QuestFrameAcceptButton,"LeftButton")
 assert(accepted==1 and not popup,"ordinary quest retains native Accept path")
 accepted=0
elseif scenario=="signed-event-overrides-generic" then
 qid=96067;title="Rock 'em and Sock 'em";shown=false;held=true;group=false
 objectives={{type="event",finished=false,text="Help Sleebo test his creation.",numRequired=1,numFulfilled=0}}
 fire("QUEST_ACCEPTED",qid);drain();expect("Scripted event quest started")
 assert(#alerts==1)
elseif scenario=="mixed-native-escort" then
 qid=999999;title="Native mixed escort";shown=false;held=true;group=false
 objectives={{type="event",finished=false,text="Report",numRequired=1,numFulfilled=0},
             {type="escort",finished=false,text="Lead the character",numRequired=1,numFulfilled=0}}
 fire("QUEST_ACCEPTED",qid);drain();expect("Escort quest started");assert(#alerts==1)
elseif scenario=="finished-native-escort" then
 qid=999999;title="Native mixed escort";shown=false;held=true;group=false
 objectives={{type="escort",finished=true,numRequired=1,numFulfilled=1},
             {type="event",finished=false,numRequired=1,numFulfilled=0}}
 fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==0)
elseif scenario=="walton-exact-solo" then
 qid=95508;title="Unwelcome Guests";objective=AT.LevelGuideObjectiveSummaries[qid];group=false
 fire("QUEST_DETAIL");drain();expect("Encounter quest: Unwelcome Guests")
 assert(not has("started"),"offer must not claim encounter started")
 held=true;fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==1)
elseif scenario=="walton-mismatched-evidence" then
 qid=95508;title="Unwelcome Guests";objective="Defeat Terry Longdrink.";group=false
 fire("QUEST_DETAIL");drain();assert(#alerts==0)
 fire("QUEST_FINISHED");objective=AT.LevelGuideObjectiveSummaries[qid]
 GetBuildInfo=function()return "1.60.1","71542"end
 fire("QUEST_DETAIL");drain();assert(#alerts==0)
 fire("QUEST_FINISHED");GetBuildInfo=function()return "1.60.1","71619"end
 qid=96063;title="Gaseous Gold";fire("QUEST_DETAIL");drain();assert(#alerts==0)
elseif scenario=="walton-group-manual" then
 qid=95508;title="Unwelcome Guests";objective=AT.LevelGuideObjectiveSummaries[qid]
 fire("QUEST_DETAIL");drain();expect("Encounter quest: Unwelcome Guests")
 assert(AT.GetGroupEscortReason(qid,objective)=="encounter")
 callback(QuestFrameAcceptButton,"LeftButton");assert(popup and popup.label:find("Encounter quest",1,true) and accepted==0)
 StaticPopupDialogs[popup.which].OnAccept(nil,popup.data);assert(accepted==1);accepted=0
elseif scenario=="unknown-native-invite" then
 qid=999999;title="New native group quest";shown=false;group=true
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain()
 expect("Group quest invitation: New native group quest");assert(not has("Scripted"))
 qid=96063;title="Gaseous Gold";fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain();assert(#alerts==1)
elseif scenario=="unknown-native-invite-opaque" then
 qid=999999;title="New native group quest";shown=false;group=true
 canaccessvalue=function(v)return v~=title end
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain();assert(#alerts==0)
 canaccessvalue=function()return true end;group=false
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain();assert(#alerts==0)
else error("unknown case") end
assert(accepted==0,"automatic action")
print("PASS",scenario,#alerts,table.concat(alerts," | "))
