local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=true}}
Questie=nil
local grouped=false
function GetLocale()return "enUS" end
function IsInGroup()return grouped end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end

local q=585
for _,row in ipairs({
 {380675,3906,"Balia'mah Trophy",2891,"Balia'mah Trophy Skulls"},
 {380676,3907,"Ziata'jai Trophy",2892,"Ziata'jai Trophy Skulls"},
 {380677,3908,"Zul'Mamwe Trophy",2893,"Zul'Mamwe Trophy Skulls"},})do
 local record,item,label,chest,name=unpack(row)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=record,itemID=item,numRequired=1},label..": 0/1")==item)
 local n,id=A.GetQuestLootObjectName(q,item)
 assert(n==name and id==chest,"Preserve exact object")
 assert(not A.GetQuestDropMobNames(item,q))
 for _,party in ipairs({false,true})do
  grouped=party
  local suffix=A.GetRankQuestDropRateSuffix(q,item)
  assert(suffix=="","Object pickup displayed as a creature drop")
 end
 grouped=false
end
assert(A.GetRankQuestDropRateSuffix(303,3704)~=" (100%)","Do not move a percentage from a different item")
assert(A.GetRankQuestDropRateSuffix(6,182):find("%%"),"Unrelated optional Classic rate unaffected")
print("PASS three exact trophy pile pickups preserve names/IDs and suppress false kill rates")





