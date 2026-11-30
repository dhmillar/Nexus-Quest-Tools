local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,item=91862,267412
assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=469661,itemID=item,numRequired=1},"Fenris Isle Key: 0/1")==item)
local n=A.GetQuestDropMobNames(item,q)
assert(n and #n==4,"held Fenris Isle Key sources missing")
local have={}
for _,name in ipairs(n)do have[name]=true end
for _,r in ipairs({{1942,"Rot Hide Savage",858},{1943,"Raging Rot Hide",10856},{1944,"Rot Hide Bruiser",10850},{1948,"Snarlmane",965}})do
 local id,name,art=unpack(r); assert(have[name])
 local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id);assert(d==art and actor==id)
 assert(not A.GetQuestMobDisplayID(name,true,q,item,263071))
end
assert(A.GetRankQuestDropRateSuffix(q,item)=="")
assert(not A.GetQuestLootObjectName(q,item))
assert(not A.GetQuestDropMobNames(item,91569))
for _,name in ipairs(A.GetQuestDropMobNames(3236,q) or {})do assert(name~="Snarlmane","Do not broaden old Gnoll Ichor sources")end
print("PASS exact Fenris Isle Key sources and portraits without unrelated gnoll loot or pooled rates")

