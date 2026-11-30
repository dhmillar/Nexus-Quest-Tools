local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return true end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({{8954,384505},{84182,451971},{97413,475888}})do
 local q,slot=unpack(r)
 local item,label,name,npc,art=16728,"Lightforge Legplates","Baron Rivendare",10440,10729
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=slot,itemID=item,numRequired=1},label..": 0/1")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"missing exact source q"..q)
 local display,id=A.GetQuestMobDisplayID(name,true,q,item,npc)
 assert(display==art and id==npc,"incorrect 71139 portrait")
 assert(A.GetRankQuestDropRateSuffix(q,item)=="","one grouped drop does not establish a drop rate")
end
assert(not A.GetQuestDropMobNames(16728,8959),"No Paladin gear on Warrior objective")
print("PASS exact Lightforge Legplates native quest rows resolve to Baron Rivendare and show no inferred rate")
