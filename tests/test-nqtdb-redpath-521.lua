local A={}
local locale="enUS"
function GetLocale()return locale end
Questie=nil
local objectives={}
C_QuestLog={GetQuestObjectives=function(q)return objectives[q]end}
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","ClassicQuestMobReferences","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local rs={{5721,383871,10936,10936,"Accept Redpath's Forgiveness","monster","Joseph Redpath",10229,"exact"}}
for _,r in ipairs(rs)do
 local q,record,actor,credit,label,kind,name,art,mode=unpack(r)
 local v={type=kind,objectiveID=record,npcID=credit,numRequired=1,text=label..": 0/1",finished=false}
 objectives[q]={v}
 local nm,id,display,style=A.GetQuestObjectiveNPC(q,v,v.text)
 if (...)=="before" then assert(not id,"already known "..q); assert(A.GetQuestKillMobName(q,v,v.text)==name,"old explicit actor in wrong combat channel")
 else
  assert(nm==name and id==actor and display==art and (style or "")==mode,"exact target and art")
  local rows,live=A.GetLevelGuideObjectiveRows(q)
  assert(live and rows[1].npc==actor and rows[1].kind=="other" and rows[1].display==art)
  assert(not A.GetQuestKillMobName(q,v,v.text),"no combat action")
  v.objectiveID=record+100; assert(not A.GetQuestObjectiveNPC(q,v,v.text))
  v.objectiveID=record;v.npcID=credit+100; assert(not A.GetQuestObjectiveNPC(q,v,v.text))
 end
end
local highlands={type="monster",objectiveID=466639,npcID=255013,text="Find the secluded house in Shen'dar Highlands: 0/1"}
assert(not A.GetQuestObjectiveNPC(92643,highlands,highlands.text))
assert(A.GetQuestObjectiveNPC(93963,{type="talkTo",objectiveID=479018,npcID=7937},"Speak with High Tinker Mekkatorque"))
assert(not A.GetQuestObjectiveNPC(98095,{type="monster",objectiveID=476860,npcID=270575},"Western vial placed"))
locale="frFR";assert(not A.GetQuestObjectiveNPC(5721,objectives[5721][1],"Accept Redpath's Forgiveness"))
print("PASS phase-accurate friendly Redpath portrait, before="..tostring((...)=="before"))
