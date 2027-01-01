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

if scenario=="ordinary-report-event" then
 qid=92947;title="Making Our Move";objective="Slay 7 Al'Aketh Guardians, 7 Al'Aketh Spiritcallers, and 7 Al'Aketh Blademasters, then report to Hyusaa Quickbreeze at the Shrine of Akir."
 shown=false;held=true;group=false
 objectives={
 {type="monster",numRequired=7,numFulfilled=0,finished=false,text="Al'Aketh Guardians"},
 {type="monster",numRequired=7,numFulfilled=0,finished=false,text="Al'Aketh Spiritcallers"},
 {type="monster",numRequired=7,numFulfilled=0,finished=false,text="Al'Aketh Blademasters"},
 {type="event",numRequired=1,numFulfilled=0,finished=false,text="Report to Hyusaa Quickbreeze"}}
 fire("QUEST_ACCEPTED",qid);drain()
 assert(#alerts==0,"ordinary kill+report objective misclassified as scripted event: "..table.concat(alerts," | "))
elseif scenario=="walton-battle-offer" then
 qid=95508;title="Unwelcome Guests";objective="Help Walton survive the encounter with Terry Longdrink and the Kul Tiras marines."
 shown=true;held=false;group=false
 fire("QUEST_DETAIL");drain()
 expect("Unwelcome Guests")
elseif scenario=="ordinary-accept-path" then
 qid=96063;title="Gaseous Gold";objective="Gather 8 Marsh Gas Vials for Sleebo Fizzlespout."
 group=true
 fire("QUEST_DETAIL");drain();assert(#alerts==0 and popup==nil)
 callback(QuestFrameAcceptButton,"LeftButton")
 assert(accepted==1 and popup==nil,"ordinary grouped quest blocked")
 accepted=0
 held=true;shown=false;objectives={{type="item",numRequired=8,numFulfilled=0,finished=false,text="Marsh Gas Vial"}}
 fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==0)
elseif scenario=="event-offer-lifecycle" then
 group=true
 fire("QUEST_DETAIL");fire("QUEST_DETAIL");drain();assert(#alerts==1)
 fire("GROUP_ROSTER_UPDATE");group=false;fire("GROUP_ROSTER_UPDATE")
 fire("QUEST_DETAIL");drain();assert(#alerts==1)
 shown=false;held=true;fire("QUEST_ACCEPTED",qid);fire("QUEST_ACCEPTED",qid);drain()
 assert(#alerts==2 and alerts[2]:find("started",1,true))
 fire("QUEST_REMOVED",qid,false)
 held=false;shown=true;group=true;fire("QUEST_DETAIL");drain()
 assert(#alerts==3 and not popup)
elseif scenario=="protected-invite-sequence" then
 shown=false;protected=true;combat=true;group=true
 StaticPopup_FindVisible=function()error("must not inspect native popup")end
 C_QuestLog.GetNumQuestLogEntries=function()error("must not inspect full quest log")end
 local originalShow=StaticPopup_Show
 StaticPopup_Show=function()error("must not mutate native invitation popup")end
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);assert(#alerts==1)
 fire("GROUP_ROSTER_UPDATE")
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);assert(#alerts==1)
 qid=96063;title="Gaseous Gold"
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);assert(#alerts==1)
 qid=96067;title="Rock 'em and Sock 'em"
 now=now+1.1;fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);assert(#alerts==2)
 qid=648;title="Rescue OOX-17/TN!"
 fire("QUEST_ACCEPT_CONFIRM","Friend2",title,qid);assert(#alerts==3 and alerts[3]:find("Escort quest",1,true))
 assert(not popup)
 StaticPopup_Show=originalShow
elseif scenario=="escort-localized-protected" then
 qid=96811;title="Escaping the Shadows";objective=""
 group=false;protected=true;combat=true
 fire("QUEST_DETAIL");drain()
 assert(#alerts==1 and alerts[1]:find("Escort quest",1,true))
 shown=false;held=true;fire("QUEST_ACCEPTED",qid);drain()
 assert(#alerts==2 and alerts[2]:find("Stay with and protect",1,true))
 assert(not popup)
elseif scenario=="ordinary-campfire-event" then
 qid=96607;title="The Great Outdoors";objective="Sit near Eleanor's Basic Campfire and wait until you receive the Boosted Rest buff."
 group=false;shown=false;held=true
 objectives={{type="event",numRequired=1,numFulfilled=0,finished=false,text="Sit near the campfire"},
 {type="event",numRequired=1,numFulfilled=0,finished=false,text="Gain the Boosted Rest buff"}}
 fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==0,"ordinary campfire interaction incorrectly warned")
elseif scenario=="manual-consent-retirement" then
 group=true;fire("QUEST_DETAIL");drain();assert(#alerts==1)
 callback(QuestFrameAcceptButton,"LeftButton");assert(popup)
 local stale=popup
 fire("GROUP_ROSTER_UPDATE") -- roster settles after prompt; no stale click consent
 StaticPopupDialogs[stale.which].OnAccept(nil,stale.data)
 assert(accepted==0)
 popup=nil
 callback(QuestFrameAcceptButton,"LeftButton");assert(popup)
 local newer=popup
 qid=96063;title="Gaseous Gold";objective="Gather 8 Marsh Gas Vials for Sleebo Fizzlespout."
 fire("QUEST_DETAIL");drain()
 StaticPopupDialogs[newer.which].OnAccept(nil,newer.data)
 assert(accepted==0)
 AT.db.groupEscortConfirm=false;AT.RefreshEscortConfirm()
 assert(callback==QuestDetailAcceptButton_OnClick)
 assert(not declined)
elseif scenario=="foreign-accept-handler" then
 local foreign=function()error("foreign handler must not be invoked")end
 callback=foreign;group=true
 fire("QUEST_DETAIL");drain()
 assert(#alerts==1 and callback==foreign and not popup)
 fire("PLAYER_REGEN_ENABLED");assert(callback==foreign)
 AT.db.groupEscortConfirm=false;AT.RefreshEscortConfirm();assert(callback==foreign)
 AT.db.groupEscortConfirm=true;AT.RefreshEscortConfirm();assert(callback==foreign)
elseif scenario=="walton-exact-identity-chain" then
 group=true;qid=95508;title="Unwelcome Guests";objective=AT.LevelGuideObjectiveSummaries[qid]
 fire("QUEST_DETAIL");drain();assert(#alerts==1 and alerts[1]:find("Encounter quest",1,true))
 callback(QuestFrameAcceptButton,"LeftButton");assert(popup and accepted==0)
 fire("QUEST_FINISHED");shown=false;held=true;objectives={{type="monster",finished=false,numRequired=1,numFulfilled=0}}
 fire("QUEST_ACCEPTED",qid);drain()
 assert(#alerts==1,"offer-only encounter fabricated start")
 fire("QUEST_REMOVED",qid,false);held=false;shown=true;objective="Defeat Terry Longdrink."
 fire("QUEST_DETAIL");drain();assert(#alerts==1)
 fire("QUEST_FINISHED");objective=AT.LevelGuideObjectiveSummaries[95508];qid=96063;title="Gaseous Gold"
 fire("QUEST_DETAIL");drain();assert(#alerts==1)
 fire("QUEST_FINISHED");qid=95508;title="Unwelcome Guests"
 GetBuildInfo=function()return "1.60.1","71542"end
 fire("QUEST_DETAIL");drain();assert(#alerts==1)
elseif scenario=="native-category-invite" then
 qid=999999;title="New native group invite";shown=false
 LE_PARTY_CATEGORY_HOME=1;LE_PARTY_CATEGORY_INSTANCE=2
 IsInGroup=function(cat)if cat==2 then return true elseif cat==1 then return false end end
 IsInRaid=function()return false end
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain()
 assert(#alerts==1 and alerts[1]:find("Group quest invitation",1,true) and not alerts[1]:find("Scripted",1,true))
 now=now+2
 IsInGroup=function(cat)if cat==1 then return false end end
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain();assert(#alerts==1)
 -- An ordinary known native invite remains ordinary even with explicit party state.
 IsInGroup=function(cat)if cat==2 then return true elseif cat==1 then return false end end
 qid=96063;title="Gaseous Gold"
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain();assert(#alerts==1)
elseif scenario=="native-objective-accessibility" then
 qid=999999;title="Native unknown identity";shown=false;held=true
 local secret=setmetatable({},{__index=function()error("do not inspect secret")end,__tostring=function()error("do not stringify secret")end})
 issecretvalue=function(v)return rawequal(v,secret)end
 objectives={{type=secret,finished=false,numRequired=1,numFulfilled=0}}
 fire("QUEST_ACCEPTED",qid);assert(#alerts==0)
 objectives={{type="escort",finished=false,numRequired=1,numFulfilled=0}}
 drain();assert(#alerts==1 and alerts[1]:find("Escort quest started",1,true))
 fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==1)
 fire("QUEST_REMOVED",qid,false)
 objectives={{type="escort",finished=true,numRequired=1,numFulfilled=1},secret}
 fire("QUEST_ACCEPTED",qid);drain();assert(#alerts==1)
elseif scenario=="opaque-known-invitation" then
 shown=false;group=true;protected=true;combat=true
 local secret={}
 issecretvalue=function(v)return rawequal(v,secret)end
 fire("QUEST_ACCEPT_CONFIRM",secret,title,qid)
 fire("QUEST_ACCEPT_CONFIRM","Friend",secret,qid)
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,secret)
 canaccessvalue=function(v)return v~=title end
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid)
 assert(#alerts==0)
 canaccessvalue=function()return true end
 fire("QUEST_ACCEPT_CONFIRM","Friend",title,qid);drain();assert(#alerts==1)
else error("unknown") end
assert(accepted==0 and not declined)
print("PASS",scenario,#alerts)
