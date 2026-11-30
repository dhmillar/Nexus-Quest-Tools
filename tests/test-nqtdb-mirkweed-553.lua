local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local loc="enUS"
function GetLocale()return loc end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,item=97538,278201
assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=476076,itemID=item,numRequired=30},"Mirkweed Pods: 12/30")==item)
local n,id=A.GetQuestLootObjectName(q,item)
if (...)=="before" then assert(not n) else assert(n=="Mirkweed or Dried Mirkweed Pile" and not id) end
assert(A.GetRankQuestDropRateSuffix(q,item)=="")
assert(not A.GetQuestDropMobNames(item,q))
assert(not A.GetQuestLootObjectName(q,250773))
assert(not A.GetQuestLootObjectName(92343,item))
local r=A.NQTDB.NamedObjectPickups[q][item]
local valid=r[2][1];r[2][1]=667363
assert(not A.GetQuestLootObjectName(q,item),"different object is not evidence")
r[2][1]=valid
loc="deDE";assert(not A.GetQuestLootObjectName(q,item),"unlocalized label suppressed")
print("PASS exact alternate Mirkweed labels; no single ID, rate or macro")
