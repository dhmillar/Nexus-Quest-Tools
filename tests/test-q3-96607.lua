local AT={db={enabled=true},char={}}
local live,ready,held,inside={},{},true,false
function IsInInstance()return inside,inside and "party" or "none"end
local lang="enUS";function GetLocale()return lang end
function UnitFactionGroup()return "Horde"end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
C_QuestLog={IsOnQuest=function()return held end,ReadyForTurnIn=function()return ready end,GetQuestObjectives=function()return live end,GetQuestsOnMap=function()return {}end}
C_Map={GetBestMapForUnit=function()return 1412 end,GetMapInfo=function()return {mapType=3}end}
C_SuperTrack={GetSuperTrackedQuestID=function()return 771 end}
for _,f in ipairs({"Quests","NQTDB","LevelGuideObjectiveText"})do assert(loadfile((NQT_TEST_ADDON or "NQT").."/"..f..".lua"))("NQT",AT)end
if NQT_TEST_INJECT then assert(loadfile(NQT_TEST_INJECT))(AT)end
local labels=assert(AT.LevelGuideInteractionDetails[96607]);assert(labels[1][1]=="Sit near the campfire" and labels[2][1]=="Gain the Boosted Rest buff")
local function o(label,rec,done)return {type="object",numRequired=1,text=label,objectiveID=rec,finished=done==true}end
local function count()local a=AT.GetObservedQuestObjectiveSpots(96607,1420,false);return a and #a or 0 end
ready=false
for i=1,2 do live={o(labels[i][1]..": 0/1")};assert(count()==3);lang="deDE";assert(count()==0);live={o(nil,473700+i)};assert(count()==3);lang="enUS" end
live={o("Sit near a campfire"),o("Gain a buff")};assert(count()==0)
live={o("Sit near the campfire",999999)};assert(count()==0)
live={o("Sit near the campfire",nil,true)};assert(count()==0)
live={o("Sit near the campfire")};inside=true;assert(count()==0);inside=false;held=false;assert(count()==0)
print("PASS exact criterion record or exact enUS label; both steps, locale, wrong and completed stages and instances")
