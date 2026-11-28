local AT={db={enabled=true},char={}}
local live,held,complete,instance=nil,true,false,false
C_Map={GetBestMapForUnit=function()return 2521 end,GetMapInfo=function(id)return {mapType=3,mapID=id,parentMapID=1414}end}
C_QuestLog={IsOnQuest=function()return held end,ReadyForTurnIn=function()return complete end,GetQuestObjectives=function()return live end}
function IsInInstance()return instance,instance and "party" or "none"end
function GetLocale()return "enUS"end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","NQTDB","Quests"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local heal={type="monster",npcID=257964,numRequired=7,finished=false}
live={{type="monster",npcID=258130,numRequired=1,finished=false},heal}
local q=94489 local map=2521
local function count(m)return #(AT.GetObservedQuestObjectiveSpots(q,m or map) or {}) end
assert(count()==7)
heal.npcID=nil;assert(count()==0,"never route from count alone")
heal.npcID=258130;assert(count()==0,"separate corpse objective does not match")
heal.npcID=257964;heal.creatureID=258130;assert(count()==0,"conflicting live ids rejected")
heal.creatureID=nil;heal.finished=true;assert(count()==0)
heal.finished=false;table.insert(live,heal);assert(count()==0,"duplicate live matches rejected");table.remove(live)
assert(count(2522)==0)
held=false;assert(count()==0);held=true;complete=true;assert(count()==0);complete=false
instance=true;assert(count()==0)
print("PASS exact injured druid approaches select only the matching unfinished live objective on its map")


