local A={}
function GetLocale()return "enUS"end
function UnitFactionGroup()return "Horde"end
Questie=nil
local live={}
C_QuestLog={GetQuestObjectives=function(q)return live[q]end}
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q=93737
local text="Listen to what Riaani Nightwind has to say"
local talk={type="monster",npcID=256083,objectiveID=467280,numRequired=1,text=text..": 0/1",finished=false}
local name,id,art,action=A.GetQuestObjectiveNPC(q,talk,talk.text)
if (...)=="before" then
 assert(A.GetQuestKillMobName(q,talk,talk.text)=="Riaani Nightwind","baseline misclassified dialogue")
 assert(not id and not A.GetQuestLootObjectName(q,260881) and not A.GetQuestLootObjectName(q,260883))
 return print("PASS 0/3 fixes in baseline")
end
assert(name=="Riaani Nightwind" and id==256083 and art==138120 and action=="exact")
assert(not A.GetQuestKillMobName(q,talk,talk.text),"dialogue isn't a kill objective")
assert(not A.GetQuestObjectiveNPC(93738,talk,talk.text))
talk.objectiveID=467281;assert(not A.GetQuestObjectiveNPC(q,talk,talk.text));assert(not A.GetQuestKillMobName(q,talk,talk.text));talk.objectiveID=467280
assert(A.GetQuestLootObjectName(q,260880)=="Construct Parts" and select(2,A.GetQuestLootObjectName(q,260880))==616467,"must preserve core source")
for _,r in ipairs({{260881,616468,467281},{260883,616466,467282}})do
 local item,obj,record=unpack(r)
 local label,witness=A.GetQuestLootObjectName(q,item)
 assert(label=="Construct Parts" and witness==obj)
 assert(not A.GetQuestLootObjectName(93738,item) and not A.GetQuestObjectiveVendor(q,item))
 live[q]={talk,{type="item",itemID=item,objectiveID=record,finished=false,text="Native item: 0/1"}}
 local rows,held=A.GetLevelGuideObjectiveRows(q)
 assert(held and rows[1].kind=="other" and rows[1].npc==256083 and rows[1].display==138120)
 assert(rows[2].kind=="collect" and rows[2].source=="Construct Parts" and not rows[2].npc)
end
print("PASS 3/3 exact active quest fixes and preserved same-name phase/core source")
