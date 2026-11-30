local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {94003,468049,263993,"Skybreaker Bulwark",257196,"Zaal Stormshield",139980,1},
 {95217,470167,267416,"Toughened Boar Hide",1689,"Scarred Crag Boar",193,4}
}) do
 local q,obj,item,label,npc,name,art,qty=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=qty},label..": 0/"..qty)==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"held item source missing for "..q)
 local display,actor=A.GetQuestMobDisplayID(n[1],true,q,item,npc)
 assert(actor==npc and display==art)
 assert(not A.GetQuestMobDisplayID(n[1],true,q,item,247006))
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(263993,95217))
assert(not A.GetQuestDropMobNames(267416,94003))
local n=A.GetQuestDropMobNames(2840,95217)
for _,name in ipairs(n or {})do assert(name~="Scarred Crag Boar","do not add a boar source to the Copper Bar objective")end
print("PASS verified Zaal and boar corpse sources and exact portraits, without unsupported rates")

