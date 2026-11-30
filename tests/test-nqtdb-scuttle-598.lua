local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local grouped=false
function GetLocale()return "enUS" end
function IsInGroup()return grouped end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q=99049
for _,r in ipairs({
 {479284,286012,"Orcish Dagger",693674,"Abandoned Dagger"},
 {479285,286011,"Banner Scrap",693670,"Strange Debris"},
 {479286,286010,"Broken Bone Trident",693669,"Weapon Piece"},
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
 assert(not A.GetQuestLootObjectName(99051,item))
end
print("PASS three Threat from Below pickups show exact loot object and no kill odds")
