local AT={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false},char={}}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
function UnitFactionGroup()return "Alliance" end
local live={}
C_QuestLog={GetQuestObjectives=function(q)return live[q]end}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","ForeverVerifiedEndpoints","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,r in ipairs({{204,2634,263,"Kurzen Supplies",381029,2633},{97047,216617,424002,"Kurzen Supply Crate",474895,216616}})do
 local q,item,o,name,record,other=unpack(r)
 if (...)=="before" then assert(not AT.GetQuestLootObjectName(q,item))
 else
  local label,id=AT.GetQuestLootObjectName(q,item)
  assert(label==name and id==o)
  assert(not AT.GetQuestLootObjectName(q+1,item) and not AT.GetQuestLootObjectName(q,other))
  assert(not AT.GetQuestDropMobNames(item,q) and not AT.GetQuestObjectiveVendor(q,item))
  local guide=AT.GetLevelGuideObjectiveRows(q)
  local static
  for _,v in ipairs(guide)do if v.item==item then static=v end end
  assert(static and static.source==name and not static.npc)
  live[q]={{type="item",itemID=item,objectiveID=record,numRequired=1,text="Objective item: 0/1",finished=false}}
  local rows,held=AT.GetLevelGuideObjectiveRows(q)
  assert(held and rows[1].source==name and rows[1].item==item and not rows[1].npc)
 end
end
locale="deDE";assert(not AT.GetQuestLootObjectName(97047,216617))
print("PASS Questie-free exact Kurzen object sources, active and catalog rows, no shadow target")
