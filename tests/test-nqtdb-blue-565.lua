local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({{91569,462993}}) do
 local q,obj=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=246680,numRequired=1},"Mana-Siphoning Wand: 0/1")==246680)
 local n=A.GetQuestDropMobNames(246680,q)
 assert(n and #n==1 and n[1]=="Blood Elf Arcanist","held arcanist source missing for "..q)
 local _,actor=A.GetQuestMobDisplayID(n[1],true,q,246680,246920)
 assert(actor==246920)
 assert(not A.GetQuestMobDisplayID(n[1],true,q,246680,247006))
 assert(A.GetRankQuestDropRateSuffix(q,246680)=="")
 assert(not A.GetQuestLootObjectName(q,246680))
end
assert(not A.GetQuestDropMobNames(246680,91497))
print("PASS Blue Gold has the witnessed arcanist without false art/rates")

