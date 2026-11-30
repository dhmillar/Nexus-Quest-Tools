local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local before=(...)=="before"
local cases={{92065,464115,249692,1,"Head of Varrox Bleakhoof","Varrox Bleakhoof",247234,130447},
{96088,472150,272026,1,"Ysera's Tear","Shade of Eranikus",5709,7806},
{96088,472151,272027,1,"Mark of Xavius","Varrox Bleakhoof",247234,130447},
{96088,472152,272028,1,"Freya's Sigil","Nanaya",261809,143832}}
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
assert(not A.GetQuestDropMobNames(249692,96088),"trophy is not a Titan Relic objective")
assert(not A.GetQuestDropMobNames(272027,92065),"Mark is not the trophy objective")
locale="deDE";assert(not A.GetQuestDropMobNames(272028,96088))
print("PASS exact localized quest source and portrait controls for four custom item goals; before="..tostring(before))
