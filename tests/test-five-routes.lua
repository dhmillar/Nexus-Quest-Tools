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
for _,v in ipairs({{527,1424,"monster",232,1,381337,0.3274,0.3571},{323,1431,"monster",787,3,380324,0.1553,0.3624},{255,1432,"monster",1180,4,380215,0.7275,0.2474},{963,1439,"item",5382,1,380826,0.4366,0.5977},{95379,2482,"monster",260440,1,470467,0.4899,0.6912}})do
local q,m,typ,obj,required,record,x,y=unpack(v);local field=typ=="item" and "itemID" or "npcID";local function get()local p=AT.GetObservedQuestObjectiveSpots(q,m,false);for _,a in ipairs(p or {})do if a[2]==x and a[3]==y then return true end end return false end
ready=false;held=true;inside=false;live={{type=typ,numRequired=required,finished=false,[field]=obj,objectiveID=record}};assert(get());live[1].finished=true;assert(not get());live[1].finished=false;live[1].objectiveID=999999;assert(not get());live[1].objectiveID=nil;live[1][field]=nil;assert(not get());live[1][field]=obj;inside=true;assert(not get());inside=false;held=false;assert(not get());end
print("PASS five independent typed quest stages plus conflicting/absent identity, complete, instance and unheld controls")
