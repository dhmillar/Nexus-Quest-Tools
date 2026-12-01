local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale() return "enUS" end
function IsInGroup() return false end
for _,name in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..name..".lua"))("NQT",A)
end
assert(A.ResolveRankQuestObjectiveItem(8414,{type="item",objectiveID=382656,itemID=12840,numRequired=20},"Minion's Scourgestone: 0/20")==12840)
local names=A.GetQuestDropMobNames(12840,8414)
assert(names and #names==1 and names[1]=="Skeletal Flayer","Missing documented WPL Scourgestone combat source")
local art,id=A.GetQuestMobDisplayID(names[1],true,8414,12840,1783)
assert(art==733 and id==1783)
assert(A.GetQuestLootPreparationHint(8414,12840)=="Equip an Argent Dawn Commission before looting")
assert(A.GetRankQuestDropRateSuffix(8414,12840)=="")
assert(not A.GetQuestLootPreparationHint(8414,12841))
assert(not A.GetQuestDropMobNames(12840,5510))
print("PASS Questie-off Dispelling Evil native collectible binder and required equipment")
