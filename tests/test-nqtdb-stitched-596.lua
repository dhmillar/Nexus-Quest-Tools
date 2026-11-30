local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {84319,452329,227689,"Partially-Digested Plate Armor",8543,"Stitched Horror",1693},


}) do
 local q,obj,item,label,npc,name,art=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=1},label..": 0/1")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"missing exact Plaguewood actor for item "..item)
 local display,actor=A.GetQuestMobDisplayID(n[1],true,q,item,npc)
 assert(actor==npc and display==art)
 local wrong=1805
 assert(not A.GetQuestMobDisplayID(n[1],true,q,item,wrong))
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(227689,84330))
print("PASS exact Partially-Digested Plate Armor quest item sources with verified models and no invented rates")




