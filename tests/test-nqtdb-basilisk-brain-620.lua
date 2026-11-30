local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale() return "enUS" end
function IsInGroup() return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({{2583,380803,1},{2601,380349,10}}) do
 local q,obj,n=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=8394,numRequired=n},"Basilisk Brain: 0/"..n)==8394)
 local names=A.GetQuestDropMobNames(8394,q)
 assert(names and #names==2 and names[1]=="Redstone Basilisk" and names[2]=="Redstone Crystalhide","missing two independently observed Forever Basilisk Brain sources")
 local art,actor=A.GetQuestMobDisplayID(names[1],true,q,8394,5990)
 assert(art==2743 and actor==5990)
 art,actor=A.GetQuestMobDisplayID(names[2],true,q,8394,5991)
 assert(art==798 and actor==5991)
 assert(not A.GetQuestMobDisplayID(names[1],true,q,8394,5991))
 assert(A.GetRankQuestDropRateSuffix(q,8394)=="")
end
assert(not A.GetQuestDropMobNames(8394,3383),"unused monster-typed ID is not this acquisition")
assert(not A.GetQuestDropMobNames(8394,2581),"do not leak item into a nearby assay")
print("PASS Basilisk Brain: two native objectives and two distinct Forever corpse portraits")
