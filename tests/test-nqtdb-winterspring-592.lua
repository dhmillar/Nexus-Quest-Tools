local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local item=21928
for _,fixture in ipairs({{84147,451790},{84148,451796},{84149,451802},{84150,451808},{84151,451814},{84152,451820},{84153,451826},{84154,451832}})do
 local q,record=unpack(fixture)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=record,itemID=item,numRequired=15},"Winterspring Blood Sample: 0/15")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==2,"held Alliance Winterspring Blood Sample sources missing for "..q)
 local have={}
 for _,name in ipairs(n)do have[name]=true end
 for _,r in ipairs({{7445,"Elder Shardtooth",8837},{7446,"Rabid Shardtooth",3200}})do
  local id,name,art=unpack(r); assert(have[name])
  local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id);assert(d==art and actor==id)
  assert(not A.GetQuestMobDisplayID(name,true,q,item,11735))
 end
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(21928,84155))
assert(not A.GetQuestDropMobNames(22381,84147))
print("PASS exact Winterspring objective sources for eight Alliance variants; no Horde crossover or unsupported rates")
