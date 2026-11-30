local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {97420,475892,277986,"Drum of Crude Oil",1097,"Venture Co. Mechanic",7200},


}) do
 local q,obj,item,label,npc,name,art=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=4},label..": 0/4")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"missing exact Reduce, Reuse, Reconcile source for item "..item)
 local display,actor=A.GetQuestMobDisplayID(n[1],true,q,item,npc)
 assert(actor==npc and display==art)
 local wrong=11561
 assert(not A.GetQuestMobDisplayID(n[1],true,q,item,wrong))
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 local label,id=A.GetQuestLootObjectName(q,item);assert(label=="Drum of Crude Oil" and id==nil,"keep the true alternate without inventing an object ID")
end
assert(not A.GetQuestDropMobNames(277986,92844))
print("PASS exact Reduce, Reuse, Reconcile quest item sources with verified models and no invented rates")



