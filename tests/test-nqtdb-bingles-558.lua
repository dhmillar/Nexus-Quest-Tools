local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=true}}
Questie=nil
local grouped=false
function GetLocale()return "enUS" end
function IsInGroup()return grouped end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local before=(...)=="before"
local q=2038
for _,row in ipairs({
 {381902,7343,"Bingles' Wrench",104564,"Bingles's Toolbucket"},
 {381903,7345,"Bingles' Screwdriver",104569,"Bingles's Toolbucket"},
 {381904,7346,"Bingles' Hammer",104574,"Bingles's Toolbucket"},
 {381905,7376,"Bingles' Blastencapper",104575,"Bingles's Blastencapper"},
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
print("PASS four exact Loch Modan tool pickups preserve names/IDs and suppress false kill rates")


