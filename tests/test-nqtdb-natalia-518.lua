local A={}
local locale="enUS"
function GetLocale()return locale end
Questie=nil
local objectives={}
C_QuestLog={GetQuestObjectives=function(q)return objectives[q]end}
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local rs={{8304,382569,15171,15221,"Frankal Questioned","monster","Frankal Stonebridge",false,"exact"},{8304,382570,15170,15222,"Rutgar Questioned","monster","Rutgar Glyphshaper",false,"exact"}}
for _,r in ipairs(rs)do
 local q,record,actor,credit,label,kind,name,art,mode=unpack(r)
 local v={type=kind,objectiveID=record,npcID=credit,numRequired=1,text=label..": 0/1",finished=false}
 objectives[q]={v}
 local nm,id,display,style=A.GetQuestObjectiveNPC(q,v,v.text)
 if (...)=="before" then assert(not id,"already known "..q)
 else
  assert(nm==name and id==actor and (display or false)==art and (style or "")==mode,"exact target and art")
  local rows,live=A.GetLevelGuideObjectiveRows(q)
  assert(live and rows[1].npc==actor and rows[1].kind=="other" and (rows[1].display or false)==art)
  assert(not A.GetQuestKillMobName(q,v,v.text),"no combat action")
  v.objectiveID=record+100; assert(not A.GetQuestObjectiveNPC(q,v,v.text))
  v.objectiveID=record;v.npcID=credit+100; assert(not A.GetQuestObjectiveNPC(q,v,v.text))
 end
end
local highlands={type="monster",objectiveID=466639,npcID=255013,text="Find the secluded house in Shen'dar Highlands: 0/1"}
assert(not A.GetQuestObjectiveNPC(92643,highlands,highlands.text))
locale="frFR";assert(not A.GetQuestObjectiveNPC(8304,objectives[8304][1],"Rutgar Questioned"))
print("PASS 2 exact noncombat dialogue bindings; no guessed art, before="..tostring((...)=="before"))
