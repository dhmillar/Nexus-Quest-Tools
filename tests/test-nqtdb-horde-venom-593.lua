local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local item=22381
for _,fixture in ipairs({{84155,451838},{84156,451844},{84157,451850},{84158,451856},{84159,451862},{84160,451868},{84161,451874},{84162,451880}})do
 local q,record=unpack(fixture)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=record,itemID=item,numRequired=15},"Silithus Venom Sample: 0/15")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==3,"held Horde Silithus Venom Sample sources missing for "..q)
 local have={}
 for _,name in ipairs(n)do have[name]=true end
 for _,r in ipairs({{11735,"Stonelash Scorpid",15383},{11738,"Sand Skitterer",8014},{11739,"Rock Stalker",138641}})do
  local id,name,art=unpack(r); assert(have[name])
  local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id);assert(d==art and actor==id)
  assert(not A.GetQuestMobDisplayID(name,true,q,item,7445))
 end
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(21928,84155))
assert(not A.GetQuestDropMobNames(22381,84147))
print("PASS exact Silithus objective sources for eight Horde variants; no Alliance crossover or unsupported rates")

