local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({{8955,384401},{9019,384398},{84183,451977}}) do
 local q,slot=unpack(r)
 local n=A.GetQuestDropMobNames(16694,q)
 assert(n and #n==1 and n[1]=="Baron Rivendare","missing current Devout Skirt source q"..q)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=slot,itemID=16694,numRequired=1},"Devout Skirt: 0/1")==16694)
 local display,id=A.GetQuestMobDisplayID(n[1],true,q,16694,10440)
 assert(display==10729 and id==10440)
 assert(A.GetRankQuestDropRateSuffix(q,16694)=="")
end
assert(not A.GetQuestDropMobNames(16694,8958),"Separate Dreadmist turn-in")
assert(A.GetQuestDropMobNames(16691,9019)[1]=="Maleki the Pallid")
assert(A.GetQuestDropMobNames(16695,8955)[1]=="Solakar Flamewreath")
print("PASS Devout Skirt: three exact quest variants and Baron Rivendare portrait")
