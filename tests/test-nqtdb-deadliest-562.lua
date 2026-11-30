local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({{89015,459532},{91611,463115}}) do
 local q,obj=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=238507,numRequired=1},"Mammoth Shark Steak: 0/1")==238507)
 local n=A.GetQuestDropMobNames(238507,q)
 assert(n and #n==1 and n[1]=="Mammoth Shark","held shark acquisition missing for "..q)
 local _,actor=A.GetQuestMobDisplayID(n[1],true,q,238507,12125)
 assert(actor==12125)
 assert(not A.GetQuestMobDisplayID(n[1],true,q,238507,267072))
 assert(A.GetRankQuestDropRateSuffix(q,238507)=="")
 assert(not A.GetQuestLootObjectName(q,238507))
end
assert(not A.GetQuestDropMobNames(238507,91497))
print("PASS both exact Deadliest Catch objectives have the witnessed shark without false art/rates")
