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
local rows={{92519,278462,667686,"Packaged Tonics",464921,1},{95204,275521,614679,"Crest of Lordaeron",474232,1},{96139,281046,673515,"Memory of Valor",472414,1},{96776,277140,660652,"Shard of Pure Light",475473,1},{96987,275996,656681,"Dalaran Tome",474658,1},{98387,280839,673385,"Blackrock Supplies",477503,10},{98424,281035,673494,"Shredder Operation Instructions",477614,1},{98424,281036,673496,"Barrens Operations Best Practices",477615,1},{98424,281037,673497,"One \"Gerenzo\", of Stonetalon",477616,1}}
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
