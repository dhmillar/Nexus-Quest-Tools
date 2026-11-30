local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {98310,477338,280395,"Heart of Ados",271338,"Ados"},
 {98310,477339,280396,"Heart of Modr",271460,"Modr",473},
 {98310,477340,280397,"Heart of Golm",271462,"Golm",2695},
 {98310,477341,280398,"Heart of Neru",271458,"Neru",146665}
}) do
 local q,obj,item,label,npc,name,art=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=1},label..": 0/1")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"missing exact named Goaz Stone encounter for item "..item)
 local display,actor=A.GetQuestMobDisplayID(n[1],true,q,item,npc)
 assert(actor==npc and display==art)
 local wrong=npc==271338 and 271460 or 271338
 assert(not A.GetQuestMobDisplayID(n[1],true,q,item,wrong))
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(280395,98309));assert(not A.GetQuestDropMobNames(280394,98310),"supplied Goaz Stone is not a heart drop")
print("PASS exact Gleaning Our Future quest item sources with verified models and no invented rates")

