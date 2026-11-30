local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {8958,384739,16704,"Dreadmist Sandals","Baroness Anastari",10436,10698},
 {9019,384397,16691,"Devout Sandals","Maleki the Pallid",10438,10546},
 {9019,384399,16695,"Devout Mantle","Solakar Flamewreath",10264,9581},
}) do
 local q,obj,item,label,name,npc,art=unpack(r)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"missing verified Anthion armor target: "..label)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=1},label..": 0/1")==item)
 local actual,actor=A.GetQuestMobDisplayID(name,true,q,item,npc)
 assert(actual==art and actor==npc)
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
end
assert(not A.GetQuestDropMobNames(16694,8958),"Do not use the priest set for the warlock upgrade")
assert(not A.GetQuestDropMobNames(16699,8958),"Not an observed current Dreadmist Leggings record")
print("PASS three Questie-off Anthion armor objectives use exact dungeon portraits")
