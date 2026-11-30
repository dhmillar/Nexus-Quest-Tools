local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local before=(...)=="before"
local cases={{5166,382745,12735,10,"Frayed Abomination Stitching","Ramstein the Gorger",10439,12818},
{7485,383694,12735,1,"Frayed Abomination Stitching","Ramstein the Gorger",10439,12818}}
for _,r in ipairs(cases)do
 local q,record,item,need,label,name,id,art=unpack(r)
 local o={type="item",objectiveID=record,itemID=item,numRequired=need}
 assert(A.ResolveRankQuestObjectiveItem(q,o,label..": 0/"..need)==item)
 local names=A.GetQuestDropMobNames(item,q)
 if before then assert(not names,"baseline has no candidate "..q) else
  assert(#names==1 and names[1]==name)
  local d,a=A.GetQuestMobDisplayID(name,true,q,item)
  assert(a==id and d==art)
  assert(not A.GetQuestMobDisplayID("Different creature",true,q,item,id))
  assert(not A.GetQuestDropMobNames(item,1),"unchanged unrelated quest")
  assert(not A.GetQuestObjectiveVendor(q,item) and not A.GetQuestLootObjectName(q,item))
 end
 assert(A.GetRankQuestDropRateSuffix(q,item)=="","actor evidence adds no made-up rate")
end
assert(not A.GetQuestDropMobNames(12735,5167),"nearby quest asks for a different item")
locale="deDE";assert(not A.GetQuestDropMobNames(12735,5166))
print("PASS exact localized quest source and portrait controls for two exact stitching objectives; before="..tostring(before))
