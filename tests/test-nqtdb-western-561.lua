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
 {91488,462899,238463,5,"Mosshoof Hide",{{8759,"Mosshoof Runner",8013},{8761,"Mosshoof Courser",10957}}},
 {91500,462912,10597,1,"Head of Magus Rimtori",{{8578,"Magus Rimtori",7872}}},
 {96222,472537,6077,1,"Maraudine Key Fragment",{{5402,"Khan Hratha",9441}}},
}
for _,r in ipairs(tests) do
 local q,record,item,amount,label,actors=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=record,itemID=item,numRequired=amount},label..": 0/"..amount)==item)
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
assert(not A.GetQuestDropMobNames(238463,91500))
assert(not A.GetQuestDropMobNames(6077,1380),"Do not alias replacement to older quest")
locale="deDE";assert(not A.GetQuestDropMobNames(238463,91488))
print("PASS exact Western quest sources and models, no old quest alias; no invented rates")

