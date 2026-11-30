local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,item=99050,286017
assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=479310,itemID=item,numRequired=6},"Dewy Lasher Frond: 0/6")==item)
local n=A.GetQuestDropMobNames(item,q)
assert(n and #n==3,"held Dewy Lasher Frond sources missing")
local have={}
for _,name in ipairs(n)do have[name]=true end
for _,r in ipairs({{275703,"Lasher Sproutling"},{275708,"Blooming Lasher"},{276099,"Wrathvine",138256}})do
 local id,name,art=unpack(r); assert(have[name])
 local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id);assert(d==art and actor==id)
 assert(not A.GetQuestMobDisplayID(name,true,q,item,263071))
end
assert(A.GetRankQuestDropRateSuffix(q,item)=="")
assert(not A.GetQuestLootObjectName(q,item))
assert(not A.GetQuestDropMobNames(item,91569))
assert(A.NQTDB.VendorObjectives[q][3371] and A.NQTDB.VendorObjectives[q][159],"Preserve the distinct purchased objectives")
print("PASS exact Dewy Lasher Frond three sources without false display IDs or pooled rates")



