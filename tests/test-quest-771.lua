local AT={db={enabled=true},char={}}
local live,ready,held,inside={},{},true,false
function IsInInstance()return inside,inside and "party" or "none"end
function GetLocale()return "enUS"end
function UnitFactionGroup()return "Horde"end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
C_QuestLog={IsOnQuest=function()return held end,ReadyForTurnIn=function()return ready end,GetQuestObjectives=function()return live end,GetQuestsOnMap=function()return {}end}
C_Map={GetBestMapForUnit=function()return 1412 end,GetMapInfo=function()return {mapType=3}end}
C_SuperTrack={GetSuperTrackedQuestID=function()return 771 end}
for _,f in ipairs({"Quests","NQTDB"})do assert(loadfile((NQT_TEST_ADDON or "NQT").."/"..f..".lua"))("NQT",AT)end
if NQT_TEST_INJECT then assert(loadfile(NQT_TEST_INJECT))(AT)end
local function n()
 local a=AT.GetObservedQuestObjectiveSpots(771,1412,false)
 return a and #a or 0,a
end
local function item(id,record,done)return {type="item",numRequired=2,itemID=id,objectiveID=record,finished=done==true}end
ready=false
live={item(4809),item(4808,nil,true)}
local k,a=n();assert(k==2 and a[1][2]==.3936 and a[2][2]==.4493,"Ambercorn only; finished Well Stones must be skipped")
live={item(nil,380780),item(nil,380781,true)};k,a=n();assert(k==2 and a[1][2]==.5197 and a[2][2]==.5203,"exact Well Stone objective-record ID")
live={item(4808,380781),item(4809,380780)};assert(n()==0,"conflicting typed IDs rejected")
live={item(nil),item(nil)};assert(n()==0,"same count cannot identify two items")
live={item(4808),item(4809)};assert(n()==4,"both exact identities")
ready=true;assert(n()==0);ready=false;held=false;assert(n()==0);held=true;inside=true;assert(n()==0)
print("PASS 771 two typed item identities, both slots reversed, completed and unavailable stages, conflicting and hidden IDs")
