local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local n=A.GetQuestDropMobNames(16666,9011)
assert(n and #n==1 and n[1]=="General Drakkisath","missing exact observed Forever Vest of Elements source")
assert(A.ResolveRankQuestObjectiveItem(9011,{type="item",objectiveID=384539,itemID=16666,numRequired=1},"Vest of Elements: 0/1")==16666)
local art,id=A.GetQuestMobDisplayID(n[1],true,9011,16666,10363)
assert(art==10115 and id==10363)
assert(not A.GetQuestDropMobNames(16667,9011),"Coif did not drop from the same boss")
assert(not A.GetQuestDropMobNames(16666,9006),"Nearby class variant requires different armor")
assert(A.GetRankQuestDropRateSuffix(9011,16666)=="","Classic rate is not a current Forever measurement")
print("PASS exact Questie-off Vest of Elements objective and General Drakkisath portrait")
