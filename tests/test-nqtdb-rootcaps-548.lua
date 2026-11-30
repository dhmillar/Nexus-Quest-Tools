local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({{92343,464441},{92344,464444}}) do
 local q,record=unpack(r)
 local item=250773
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=record,itemID=item,numRequired=10},"Nordrassil Root Cap: 0/10")==item)
 local n,i=A.GetQuestLootObjectName(q,item)
 if (...)=="before" then assert(not n) else assert(n=="Nordrassil Root Cap" and i==571511) end
 assert(not A.GetQuestDropMobNames(item,q) and A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,286415))
end
assert(not A.GetQuestLootObjectName(99187,250773))
locale="deDE";assert(not A.GetQuestLootObjectName(92344,250773))
print("PASS both faction quest records resolve exact object; no corpse, synthetic point or rate")
