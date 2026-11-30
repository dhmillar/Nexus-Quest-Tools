local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local expected={
 ["Archivist Galford"]={10811,10544},
 ["Ghoul Ravener"]={10406,10626},
 ["Gordok Mage-Lord"]={11444,11537},
 ["Patchwork Horror"]={10414,1693},
 ["Spirestone Warlord"]={9216,11582},
}
local n=A.GetQuestDropMobNames(18335,7667)
assert(n and #n==5 and n[1]=="Archivist Galford","missing verified Pristine Black Diamond Rank Quest portraits")
assert(A.ResolveRankQuestObjectiveItem(7667,{type="item",objectiveID=384041,itemID=18335,numRequired=1},"Pristine Black Diamond: 0/1")==18335)
for _,name in ipairs(n) do
 local r=assert(expected[name])
 local art,id=A.GetQuestMobDisplayID(name,true,7667,18335,r[1])
 assert(art==r[2] and id==r[1],name)
end
assert(not A.GetQuestDropMobNames(12800,7667),"Azerothian Diamond is a separate acquisition")
assert(not A.GetQuestDropMobNames(18335,8258),"Do not extend this binding into the next stage")
assert(A.GetRankQuestDropRateSuffix(7667,18335)=="","No authenticated current quest-mode odds")
print("PASS exact Questie-off Material Assistance Pristine Black Diamond source portraits")
