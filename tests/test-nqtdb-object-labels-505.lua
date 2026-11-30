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
local rows={{64,841,290,"Furlbrow's Wardrobe",379995,1},{509,3502,1723,"Mudsnout Blossom",380571,6},{529,3564,1736,"Shipment of Iron",380628,1},{532,3657,1759,"Hillsbrad Town Registry",380564,1},{651,4483,2689,"Stone of West Binding",380408,1},{651,4484,2691,"Stone of East Binding",380409,1},{651,4485,2690,"Stone of Outer Binding",380410,1},{825,4863,3236,"Gnomish Toolbox",380544,3},{917,5167,4406,"Webwood Eggs",381429,1},{919,5169,4608,"Timberling Sprout",380774,12},{2038,7343,104564,"Bingles's Toolbucket",381902,1},{2038,7345,104569,"Bingles's Toolbucket",381903,1},{2038,7346,104574,"Bingles's Toolbucket",381904,1},{2038,7376,104575,"Bingles's Blastencapper",381905,1},{3521,10641,152095,"Moonpetal Lily",382369,4},{96822,275713,656180,"Raider's Bow",474471,1},{96822,275716,656181,"Raider's Battleaxe",474472,1}}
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
