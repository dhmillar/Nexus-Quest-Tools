-- Run actual production sync event handler and Options.updateState lifecycle.
-- Client event registry models delivered vs already-queued callbacks.
local root="NQT"
local function callModule(f,A)assert(loadfile(root.."/"..f..".lua"))("NQT",A)end
local A={db={enabled=false,questPartyProgress=true}}
local registrations,timers,sends={}, {}, {}
local grouped,raid=false,false
local scanned,refresh,clear,reg,unreg=0,0,0,0,0
function IsInGroup()return grouped end
function IsInRaid()return raid end
function CreateFrame()
 local f={events={}};registrations[#registrations+1]=f
 function f:RegisterEvent(k) self.events[k]=true;reg=reg+1 end
 function f:UnregisterEvent(k) self.events[k]=nil;unreg=unreg+1 end
 function f:SetScript(k,fn) self[k]=fn end
 return f
end
C_Timer={After=function(_,fn)timers[#timers+1]=fn end}
C_ChatInfo={RegisterAddonMessagePrefix=function(s)assert(s=="NQTQuestState1");return true end,
 SendAddonMessage=function(_,p,ch) assert(ch=="PARTY");sends[#sends+1]=p;return 0 end}
function GetNumSubgroupMembers() return grouped and 1 or 0 end
function UnitGUID(k) return "PartyGuid" end
function GetUnitName(k) return "Member-Realm" end
function GetTime()return 1 end
C_QuestLog={GetNumQuestLogEntries=function()scanned=scanned+1;return 1 end,
 GetInfo=function()return {questID=123,isHeader=false}end,
 GetQuestObjectives=function()return {{type="item",numFulfilled=2,numRequired=3}}end,
 ReadyForTurnIn=function()return false end}
A.RefreshQuestHUD=function()refresh=refresh+1 end
callModule("PartyProgress",A)
local original=A.ClearRankQuestPartyProgress
A.ClearRankQuestPartyProgress=function()clear=clear+1;return original()end
A.InitQuestPartySync()
local f=assert(registrations[1])
local function count()local n=0;for _ in pairs(f.events)do n=n+1 end;return n end
local function fire(e,...) if f.events[e] then f.OnEvent(f,e,...) end end
for i=1,25 do fire("QUEST_LOG_UPDATE");fire("BAG_UPDATE_DELAYED") end
assert(count()==0 and clear==0 and scanned==0 and #timers==0,"disabled master still subscribes and clears ("..count().." events, "..clear.." clears)")
local options=assert(io.open(root.."/Options.lua","rb")):read("*a")
local start=assert(options:find("local function updateState()",1,true))
local stop=assert(options:find("local function makeText(",start,true))
local apply=assert(loadstring("local AT=...;local function refreshPanel()end;"..options:sub(start,stop-1)..";return updateState"))(A)
local function callback(anchor,body,ending,env)
 local at=assert(options:find(anchor,1,true))
 local first=assert(options:find(body,at,true))
 local last=assert(options:find(ending,first,true))
 return assert(loadstring(env..";return "..options:sub(first,last-1).."end"))
end
local checkbox=callback('local function option(page','function(self)','        end)','local AT,updateState,key=...')
local minimap=callback('minimapButton:SetScript("OnClick"','function(_, button)','    end)','local AT,updateState=...')
local function click(key,value)checkbox(A,apply,key)({GetChecked=function()return value end})end
-- Exercise actual production checkbox and minimap click handler slices.
click("enabled",true)
assert(count()==2 and scanned==0)
grouped=true;fire("GROUP_ROSTER_UPDATE")
assert(count()==10 and scanned==1 and #sends>0)
fire("QUEST_LOG_UPDATE");assert(scanned==2)
fire("BAG_UPDATE_DELAYED")
fire("QUEST_COMPLETE")
assert(#timers==2 and scanned==3)
local before=scanned
click("questPartyProgress",false)
assert(count()==0 and clear==1)
for i=1,25 do fire("QUEST_LOG_UPDATE");fire("BAG_UPDATE_DELAYED");f.OnEvent(f,"BAG_UPDATE_DELAYED") end
assert(scanned==before and clear==1 and #timers==2,"off has recurring work")
click("questPartyProgress",true)
assert(count()==10 and scanned==before+1)
fire("BAG_UPDATE_DELAYED")
local newBag=timers[#timers]
local n=scanned
for i=1,2 do timers[i]() end
assert(scanned==n,"disabled-generation timers leaked across re-enable")
newBag();assert(scanned==n+1,"new legitimate bag scan was clobbered")
raid=true;fire("GROUP_ROSTER_UPDATE");assert(count()==2 and clear==2)
raid=false;fire("GROUP_ROSTER_UPDATE");assert(count()==10)
grouped=false;fire("GROUP_ROSTER_UPDATE");assert(count()==2 and clear==3)
n=scanned;fire("QUEST_LOG_UPDATE");assert(scanned==n)
minimap(A,apply)(nil,"RightButton");assert(count()==0 and clear==3)
assert(not A.IsQuestPartyProgressActive())
A.InitQuestPartySync();assert(#registrations==1)
print("PASS Party Progress: 10 -> 0 settings-off, 2 solo/raid, fresh party and bag scans, stale callbacks rejected")
-- No addon channel still permits client-native party tooltip reports, with
-- one cache cleanup on settings disable and no frame subscriptions.
local native={db={enabled=true,questPartyProgress=true}}
C_ChatInfo=nil
grouped=true
callModule("PartyProgress",native)
local nativeClears=0
local nativeClear=native.ClearRankQuestPartyProgress
native.ClearRankQuestPartyProgress=function()nativeClears=nativeClears+1;nativeClear()end
local nativeApply=assert(loadstring("local AT=...;local function refreshPanel()end;"..options:sub(start,stop-1)..";return updateState"))(native)
native.InitQuestPartySync();assert(#registrations==1 and native.IsQuestPartyProgressActive())
checkbox(native,nativeApply,"questPartyProgress")({GetChecked=function()return false end})
nativeApply();assert(nativeClears==1 and not native.IsQuestPartyProgressActive())
checkbox(native,nativeApply,"questPartyProgress")({GetChecked=function()return true end})
assert(nativeClears==1 and native.IsQuestPartyProgressActive() and #registrations==1)
print("PASS native-only party lifecycle remains independent of addon chat")
