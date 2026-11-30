local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {92873,465734,254842,"Well Cursed Bone",253360,"Nascent Undead Ravager",11369},


}) do
 local q,obj,item,label,npc,name,art=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=426},label..": 0/426")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"missing exact Proof of Concept ritual source for item "..item)
 local display,actor=A.GetQuestMobDisplayID(n[1],true,q,item,npc)
 assert(actor==npc and display==art)
 local wrong=11561
 assert(not A.GetQuestMobDisplayID(n[1],true,q,item,wrong))
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(254842,92844))
print("PASS exact Proof of Concept ritual quest item sources with verified models and no invented rates")



