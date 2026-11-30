local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=true}}
Questie=nil
local grouped=false
function GetLocale()return "enUS" end
function IsInGroup()return grouped end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,item=3962,11179
local before=(...)=="before"
assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=382977,itemID=item,numRequired=1},"Golden Flame: 0/1")==item)
local n,id=A.GetQuestLootObjectName(q,item)
if before then assert(not n and A.GetRankQuestDropRateSuffix(q,item):find("100%%")) else
 assert(n=="Ornate Chest" and id==164910)
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 grouped=true;assert(A.GetRankQuestDropRateSuffix(q,item)=="");grouped=false
end
local name,actor=A.GetQuestKillMobName(q,{type="monster",objectiveID=382976,npcID=9376},"Blazerunner slain: 0/1")
assert(name=="Blazerunner" and actor==9376 and A.GetQuestMobDisplayID(name,true,q,nil,actor)==1204)
assert(not A.GetQuestDropMobNames(item,q))
assert(not A.GetQuestLootObjectName(q,11522))
assert(not A.GetQuestLootObjectName(3882,item))
assert(A.GetRankQuestDropRateSuffix(3922,11143):find("100%%"),"Unrelated verified optional fallback behavior unchanged")
print("PASS Golden Flame exact chest, separate clickable Blazerunner, no mislabeled Classic kill percentage")
