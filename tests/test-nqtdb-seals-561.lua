local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local loc="enUS"
function GetLocale()return loc end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q=91497
for _,r in ipairs({
 {462973,246725,"Seal of the Warden",247006,"Lieutenant Suncrest"},
 {462908,246721,"Seal of the Warrior",246991,"Magister Hawkhelm",144436},
 {462974,246722,"Seal of the Ranger",247013,"Ranger Lydrea"},
}) do
 local rec,item,label,id,name,art=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=rec,itemID=item,numRequired=1},label..": 0/1")==item)
 local n=A.GetQuestDropMobNames(item,q)
 if (...)=="before" then assert(not n) else
   assert(#n==1 and n[1]==name)
   local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id)
   assert(actor==id and d==art)
   assert(not A.GetQuestMobDisplayID(name,true,q,item,252865),"Never substitute the Skyborne test NPC")
 end
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 assert(not A.GetQuestLootObjectName(q,item))
end
assert(not A.GetQuestDropMobNames(246722,91500))
loc="deDE";assert(not A.GetQuestDropMobNames(246725,q))
print("PASS exact three seal targets, one native static model plus two honest fallbacks")
