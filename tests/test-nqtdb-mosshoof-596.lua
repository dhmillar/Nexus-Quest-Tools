local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,item=89001,238463
assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=459465,itemID=item,numRequired=5},"Mosshoof Hide: 0/5")==item)
local n=A.GetQuestDropMobNames(item,q)
assert(n and #n==2,"held Alliance Mosshoof Hide sources missing")
local have={}
for _,name in ipairs(n)do have[name]=true end
for _,r in ipairs({{8759,"Mosshoof Runner",8013},{8761,"Mosshoof Courser",10957}})do
 local id,name,art=unpack(r); assert(have[name])
 local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id);assert(d==art and actor==id)
 assert(not A.GetQuestMobDisplayID(name,true,q,item,8760))
end
assert(A.GetRankQuestDropRateSuffix(q,item)=="")
assert(not A.GetQuestLootObjectName(q,item))
assert(not A.GetQuestDropMobNames(item,91569))
local horde=A.GetQuestDropMobNames(item,91488);assert(horde and #horde==2,"Horde counter remains matched to its own exact quest")
print("PASS exact Alliance Home on the Range sources and portraits without speculative Stag or pooled rates")


