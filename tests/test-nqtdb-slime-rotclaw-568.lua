local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {98233,477094,280203,"Jameson's Training Sword",4392,"Corrosive Swamp Ooze",2569},
 {98283,477866,280331,"Malignant Rotclaw Flesh",271334,"Maddened Rotclaw",140708}
}) do
 local q,obj,item,label,npc,name,art=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=1},label..": 0/1")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"held item source missing for "..q)
 local display,actor=A.GetQuestMobDisplayID(n[1],true,q,item,npc)
 assert(actor==npc and display==art)
 assert(not A.GetQuestMobDisplayID(n[1],true,q,item,247006))
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(280203,98283))
assert(not A.GetQuestDropMobNames(280331,98233))
local n=A.GetQuestDropMobNames(280330,98283)
for _,name in ipairs(n or {})do assert(name~="Maddened Rotclaw","the alpha head is not dropped by the pack")end
print("PASS verified slime and rotclaw corpse sources and exact portraits, without unsupported rates")
