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
local rows={{489,3418,1673,"Fel Cone",381249,3},{79677,213527,422911,"Sealed Barrel",446649,1},{88756,280806,673206,"Stolen Explosives",477543,3},{93951,263493,617839,"Hippogryph Down",467984,8}}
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
