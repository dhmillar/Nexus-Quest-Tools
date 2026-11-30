local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=true}}
Questie=nil
local grouped=false
function GetLocale()return "enUS" end
function IsInGroup()return grouped end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local before=(...)=="before"
local q=483
for _,row in ipairs({
 {380557,3405,"Raven Claw Talisman",2740,"Chest of the Raven Claw"},
 {380558,3406,"Black Feather Quill",2739,"Chest of the Black Feather"},
 {380559,3407,"Sapphire of Sky",2741,"Chest of the Sky"},
 {380560,3408,"Rune of Nesting",2742,"Chest of Nesting"},
})do
 local record,item,label,chest,name=unpack(row)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=record,itemID=item,numRequired=1},label..": 0/1")==item)
 local n,id=A.GetQuestLootObjectName(q,item)
 assert(n==name and id==chest,"Preserve exact object")
 assert(not A.GetQuestDropMobNames(item,q))
 for _,party in ipairs({false,true})do
  grouped=party
  local suffix=A.GetRankQuestDropRateSuffix(q,item)
  if before then assert(suffix==" (100%)") else assert(suffix=="")end
 end
 grouped=false
end
assert(A.GetRankQuestDropRateSuffix(303,3704)~=" (100%)","Do not move a percentage from a different item")
assert(A.GetRankQuestDropRateSuffix(6,182):find("%%"),"Unrelated optional Classic rate unaffected")
print("PASS four exact Teldrassil chest pickups preserve names/IDs and suppress false kill rates")

