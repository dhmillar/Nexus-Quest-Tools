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
for _,s in ipairs({{4503,1449,11830,382683,8,7,11831,382684,6},{91923,2482,282028,463696,1,1}})do
 local function count()local a=AT.GetObservedQuestObjectiveSpots(s[1],s[2],false);return a and #a or 0 end
 local function o(i,rec,done)return {type="item",numRequired=s[5],itemID=i,objectiveID=rec,finished=done or false}end
 ready=false;held=true;inside=false;live={o(s[3],s[4])};assert(count()==s[6])
 if s[7]then live={o(s[7],s[8]),o(s[3],s[4],true)};assert(count()==s[9]);live={o(s[3],s[8])};assert(count()==0)end
 live={o(999999)};assert(count()==0);live={o()};assert(count()==0)
 live={o(s[3],s[4])};ready=true;assert(count()==0);ready=false;inside=true;assert(count()==0)
end
print("PASS 4503/91923 proper typed and record-bound active item, done/conflict/identity/instance controls")
