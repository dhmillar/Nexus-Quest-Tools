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
local rows={{1110,5798,19868,"Rocket Car Rubble",381053,30},{6563,16784,178184,"Sapphire of Aku'Mai",382201,20},{97977,279082,668482,"Gnarlpine Totem",476637,4}}
for _,r in ipairs(rows)do
 local q,i,obj,expected,record,amount=unpack(r)
 local n,o=A.GetQuestLootObjectName(q,i)
 if (...)=="before" then assert(not n,"already present: "..q.."/"..i)
 else
  assert(n==expected and o==nil,"exact label "..q.."/"..i)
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
