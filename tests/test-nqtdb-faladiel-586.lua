local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,fixture in ipairs({
 {94440,468587,264693,"Scarlet Crusade Attack Plans",{{1537,"Scarlet Zealot",2472},{1538,"Scarlet Friar",2466}}},
 {97244,475536,277267,"Faladiel's Heart",{{268602,"Skypriest Faladiel",145522}}}
})do
 local q,record,item,label,actors=unpack(fixture)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=record,itemID=item,numRequired=1},label..": 0/1")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==#actors,"missing verified class quest source for "..q)
 local have={}
 for _,name in ipairs(n)do have[name]=true end
 for _,r in ipairs(actors)do
  local id,name,art=unpack(r);assert(have[name])
  local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id);assert(d==art and actor==id)
  assert(not A.GetQuestMobDisplayID(name,true,q,item,263071))
 end
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(264693,94441))
assert(not A.GetQuestDropMobNames(277267,94440))
print("PASS exact Scarlet Plans and Faladiel Heart sources, art and sibling-stage guards")
