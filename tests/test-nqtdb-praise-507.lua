local A={}
local locale="enUS"
function GetLocale()return locale end
Questie=nil
local objectives={}
C_QuestLog={GetQuestObjectives=function(q)return objectives[q]end}
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local rs={{92102,477684,265375,265375,"Veteran of the Third War met in Mount Hyjal","talkTo","Veteran of the Third War",144574,"exact"},{93551,477682,265375,265375,"Veteran of the Third War met in Mount Hyjal","talkTo","Veteran of the Third War",144574,"exact"}}
for _,r in ipairs(rs)do
 local q,record,actor,credit,label,kind,name,art,mode=unpack(r)
 local v={type=kind,objectiveID=record,npcID=credit,numRequired=1,text=label..": 0/1",finished=false}
 objectives[q]={v}
 local nm,id,display,style=A.GetQuestObjectiveNPC(q,v,v.text)
 if (...)=="before" then assert(not id,"already known "..q)
 else
  assert(nm==name and id==actor and display==art and (style or "")==mode,"exact target and art")
  local rows,live=A.GetLevelGuideObjectiveRows(q)
  assert(live and rows[1].npc==actor and rows[1].kind=="other" and rows[1].display==art)
  assert(not A.GetQuestKillMobName(q,v,v.text),"no combat action")
  v.objectiveID=record+100; assert(not A.GetQuestObjectiveNPC(q,v,v.text))
  v.objectiveID=record;v.npcID=credit+100; assert(not A.GetQuestObjectiveNPC(q,v,v.text))
 end
end
assert(not A.GetQuestObjectiveNPC(93551,{type="talkTo",objectiveID=477682,npcID=255009},"Veteran of the Third War met in Mount Hyjal"),"reject older same-name phasing actor")
assert(not A.GetQuestObjectiveNPC(92102,{type="talkTo",objectiveID=477682,npcID=265375},"Veteran of the Third War met in Mount Hyjal"),"do not conflate equal-title quest records")
local highlands={type="monster",objectiveID=466639,npcID=255013,text="Find the secluded house in Shen'dar Highlands: 0/1"}
assert(not A.GetQuestObjectiveNPC(92643,highlands,highlands.text))
locale="frFR";assert(not A.GetQuestObjectiveNPC(93551,objectives[93551][1],"Veteran of the Third War met in Mount Hyjal"))
print("PASS 2 exact noncombat objective portraits, before="..tostring((...)=="before"))
