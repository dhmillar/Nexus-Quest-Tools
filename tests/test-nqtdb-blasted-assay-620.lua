local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale() return "enUS" end
function IsInGroup() return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local exact={
 [8392]={"Blasted Boar Lung","Ashmane Boar",5992,3026},
 [8393]={"Scorpok Pincer","Scorpok Stinger",5988,6068},
 [8396]={"Vulture Gizzard","Black Slayer",5982,10824},
}
for _,entry in ipairs({
 {2581,380475,8392,2},{2581,380476,8393,1},
 {2583,380801,8392,3},{2583,380802,8393,2},
 {2585,381016,8393,3},{2585,381017,8396,2},{2585,381018,8392,1},
 {2601,380350,8396,2},{2603,380555,8396,10},
}) do
 local q,obj,item,n=unpack(entry)
 local text,name,actor,art=unpack(exact[item])
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=n},text..": 0/"..n)==item)
 local names=A.GetQuestDropMobNames(item,q)
 assert(names and names[1]==name, "missing prioritized exact corpse: "..q.."/"..item..": "..tostring(names and names[1]))
 local display,id=A.GetQuestMobDisplayID(name,true,q,item,actor)
 assert(display==art and id==actor)
 local rate=A.GetRankQuestDropRateSuffix(q,item)
 assert(rate=="", "do not convert pooled/non-quest-specific samples to a drop rate")
end
assert(not A.GetQuestDropMobNames(8396,2581))
assert(not A.GetQuestDropMobNames(8392,2603))
assert(A.GetQuestDropMobNames(8391,2581)[1]=="Snickerfang Hyena")
print("PASS exact Blasted Lands assay items: nine native objectives, three portrait-backed sources")
