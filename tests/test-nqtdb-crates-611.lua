local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local grouped=false
function GetLocale()return "enUS" end
function IsInGroup()return grouped end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q=5041
for _,r in ipairs({
 {382828,12708,"Crossroads' Supply Crates",175708,"Crossroads' Supply Crates"},
}) do
 local slot,item,label,obj,name=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=slot,itemID=item,numRequired=1},label..": 0/1")==item)
 local n,id=A.GetQuestLootObjectName(q,item)
 assert(n==name and id==obj,"missing exact ground source for "..label)
 assert(not A.GetQuestDropMobNames(item,q))
 for _,v in ipairs({false,true}) do
  A.db.rankQuestLegacyDropRates=v
  for _,p in ipairs({false,true}) do
   grouped=p
   assert(A.GetRankQuestDropRateSuffix(q,item)=="","ground pickup must not show a kill percentage")
  end
 end
 assert(not A.GetQuestLootObjectName(871,item))
end
print("PASS Crossroads supply pickup show exact loot object and no kill odds")

