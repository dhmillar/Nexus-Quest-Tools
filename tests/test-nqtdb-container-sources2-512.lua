local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false},char={}}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
function UnitFactionGroup()return "Alliance"end
local live={}
C_QuestLog={GetQuestObjectives=function(q)return live[q]end}
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","ForeverVerifiedEndpoints","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local rows={{947,5271,11714,"Scaber Stalk",381214,5},{971,5359,13949,"Pitted Iron Chest",380712,1},{1049,5535,19283,"Compendium of the Fallen",381129,1},{1160,5861,20726,"Beginnings of the Undead Threat",381518,1},{1202,5882,20925,"Captain's Footlocker",381626,1},{7839,19033,179908,"Slagtree's Lost Tools",384324,1},{7849,19069,179915,"Pile of Skulls",383844,1},{7849,19070,179914,"Pile of Bones",383845,1},{7850,19071,179922,"Vessel of Tainted Blood",383874,10}}
for _,r in ipairs(rows)do
 local q,i,obj,expected,record,amount=unpack(r)
 local n,o=A.GetQuestLootObjectName(q,i)
 if (...)=="before" then assert(not n,"already present: "..q.."/"..i)
 else
  assert(n==expected and o==obj,"exact label "..q.."/"..i)
  assert(not A.GetQuestLootObjectName(1,i) and not A.GetQuestLootObjectName(q,99999999))
  assert(not A.GetQuestObjectiveVendor(q,i))
  live[q]={{type="item",itemID=i,objectiveID=record,numRequired=amount,text="Objective: 0/"..amount,finished=false}}
  local shown,held=A.GetLevelGuideObjectiveRows(q)
  assert(held and shown[1].source==expected and shown[1].item==i)
  live[q]=nil
 end
end
locale="frFR";assert(not A.GetQuestLootObjectName(rows[1][1],rows[1][2]))
print("PASS "..#rows.." known object labels; before="..tostring((...)=="before"))
