local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,item=98282,280319
assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=477235,itemID=item,numRequired=1},"Unruptured Stalker Gland: 0/1")==item)
local n=A.GetQuestDropMobNames(item,q)
assert(n and #n==2,"held gland sources missing")
local have={}
for _,name in ipairs(n)do have[name]=true end
for _,r in ipairs({{1111,"Leech Stalker",711},{4040,"Cave Stalker",959}})do
 local id,name,art=unpack(r); assert(have[name])
 local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id);assert(d==art and actor==id)
 assert(not A.GetQuestMobDisplayID(name,true,q,item,211967),"Never switch the target to a corpse despite shared art")
end
assert(A.GetRankQuestDropRateSuffix(q,item)=="")
assert(not A.GetQuestLootObjectName(q,item))
assert(not A.GetQuestDropMobNames(item,98283))
print("PASS exact living Stalker sources and portraits with no corpse action or guessed rate")
