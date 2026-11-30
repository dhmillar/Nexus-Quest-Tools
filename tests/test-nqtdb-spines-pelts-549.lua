local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local before=(...)=="before"
local tests={
 {96874,474495,275719,"Weathered Spine",{{3130,"Thunder Lizard",2179},{3131,"Lightning Hide",1532},{266852,"Halikor",10933}}},
 {98155,476899,279472,"Pristine Pesterhide Pelt",{{4249,"Pesterhide Snarler",10903}}},
}
for _,r in ipairs(tests) do
 local q,record,item,label,actors=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=record,itemID=item,numRequired=5},label..": 0/5")==item)
 local names=A.GetQuestDropMobNames(item,q)
 if before then assert(not names) else
   local n={};for _,name in ipairs(names)do n[name]=true end
   assert(#names==#actors)
   for _,k in ipairs(actors)do
    local id,name,display=unpack(k)
    assert(n[name] and A.GetQuestMobDisplayID(name,true,q,item,id)==display)
    assert(not A.GetQuestMobDisplayID(name,true,q,item,9472))
   end
 end
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(3470,96874),"craft reagent is not a corpse drop")
assert(not A.GetQuestDropMobNames(279472,96874))
locale="deDE";assert(not A.GetQuestDropMobNames(275719,96874))
print("PASS separate exact Spines/Pelts sources and portraits, no fabricated rates")
