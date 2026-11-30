local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,item=86574,277917
assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=475774,itemID=item,numRequired=6},"Stonetalon Supply Bundle: 0/6")==item)
local names=A.GetQuestDropMobNames(item,q)
assert(names and #names==3,"missing exact Stonetalon Supply Bundle actors")
local ids={["Young Pridewing"]={4011,2154},["Pridewing Wyvern"]={4012,295},["Pridewing Skyhunter"]={4013,2298}}
for _,name in ipairs(names) do
 local p=assert(ids[name])
 local art,actor=A.GetQuestMobDisplayID(name,true,q,item,p[1])
 assert(art==p[2] and actor==p[1],"wrong source model for "..name)
 assert(not A.GetQuestMobDisplayID(name,true,q,item,4015))
 ids[name]=nil
end
assert(not next(ids))
assert(not A.GetQuestDropMobNames(277915,q))
assert(not A.GetQuestDropMobNames(item,1134))
assert(not A.GetQuestLootObjectName(q,item))
assert(A.GetRankQuestDropRateSuffix(q,item)=="")
print("PASS Stonetalon exact three selectable source portraits; no supplied satchel, other quest or invented rates")
