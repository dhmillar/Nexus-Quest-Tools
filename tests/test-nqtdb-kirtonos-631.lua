local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({{8959,384828},{84194,452042}}) do
 local q,slot=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=slot,itemID=16734,numRequired=1},"Boots of Valor: 0/1")==16734)
 local n=A.GetQuestDropMobNames(16734,q)
 assert(n and #n==1 and n[1]=="Kirtonos the Herald","missing exact Boots of Valor source q"..q)
 local display,id=A.GetQuestMobDisplayID(n[1],true,q,16734,10506)
 assert(display==143673 and id==10506,"Use the observed Forever model, not the old Classic portrait")
 assert(A.GetRankQuestDropRateSuffix(q,16734)=="")
end
assert(not A.GetQuestDropMobNames(16734,8954),"Lightforge is the Paladin variant")
assert(not A.GetQuestDropMobNames(16732,8959),"No observed current Legplates source")
print("PASS two native Boots of Valor source slots use the real Forever Kirtonos portrait")
