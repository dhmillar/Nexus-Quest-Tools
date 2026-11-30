local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,item=97411,22381
assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=475882,itemID=item,numRequired=15},"Silithus Venom Sample: 0/15")==item)
local n=A.GetQuestDropMobNames(item,q)
assert(n and #n==3,"held Silithus Venom Sample sources missing")
local have={}
for _,name in ipairs(n)do have[name]=true end
for _,r in ipairs({{11735,"Stonelash Scorpid",15383},{11738,"Sand Skitterer",8014},{11739,"Rock Stalker",138641}})do
 local id,name,art=unpack(r); assert(have[name])
 local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id);assert(d==art and actor==id)
 assert(not A.GetQuestMobDisplayID(name,true,q,item,11736))
end
assert(A.GetRankQuestDropRateSuffix(q,item)=="")
assert(not A.GetQuestLootObjectName(q,item))
assert(not A.GetQuestDropMobNames(item,91569))
assert(not A.GetQuestDropMobNames(16722,q),"Lightforge Bracers are a separate quest objective")
print("PASS exact Silithus Venom Sample sources and portraits without unrelated bracer loot or pooled rates")


