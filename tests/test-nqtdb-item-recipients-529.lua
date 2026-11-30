local A={}
local locale="enUS"
function GetLocale()return locale end
Questie=nil
local objectives={}
C_QuestLog={GetQuestObjectives=function(q)return objectives[q]end}
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local rs={{5163,382711,10978,10978,"Scare Legacki","monster","Legacki",10651,"exact",1},{5163,382712,7583,7583,"Scare Sprinkle","monster","Sprinkle",7175,"exact",1},{5163,382713,10977,10977,"Scare Quixxil","monster","Quixxil",10650,"exact",1},{5441,383344,10556,10556,"Peons Awoken","monster","Lazy Peon",10038,"exact",5}}
for _,r in ipairs(rs)do
 local q,record,actor,credit,label,kind,name,art,mode,need=unpack(r)
 local v={type=kind,objectiveID=record,npcID=credit,numRequired=need,text=label..": 0/"..need,finished=false}
 objectives[q]={v}
 local nm,id,display,style=A.GetQuestObjectiveNPC(q,v,v.text)
 if (...)=="before" then assert(not id,"already known "..q);assert(A.GetQuestKillMobName(q,v,v.text)==name,"old false combat classification")
 else
  assert(nm==name and id==actor and display==art and (style or "")==mode,"exact target and art")
  local rows,live=A.GetLevelGuideObjectiveRows(q)
  assert(live and rows[1].npc==actor and rows[1].kind=="other" and rows[1].display==art)
  assert(not A.GetQuestKillMobName(q,v,v.text),"no combat action")
  v.objectiveID=record+100; assert(not A.GetQuestObjectiveNPC(q,v,v.text))
  v.objectiveID=record;v.npcID=credit+100; assert(not A.GetQuestObjectiveNPC(q,v,v.text))
 end
end
assert(A.ForeverProvidedQuestUses[5163][1][1]==12928,"yeti tool remains on separate action")
assert(A.ForeverObservedQuestUses[5441][1][1]==16114,"blackjack remains on separate action")
assert(not A.GetQuestObjectiveNPC(5561,{type="monster",objectiveID=383304,npcID=11627},"Kodos Tamed"),"tamed result must not name a wild target")
local highlands={type="monster",objectiveID=466639,npcID=255013,text="Find the secluded house in Shen'dar Highlands: 0/1"}
assert(not A.GetQuestObjectiveNPC(92643,highlands,highlands.text))
locale="frFR";assert(not A.GetQuestObjectiveNPC(5163,{type="monster",npcID=10978},"Scare Legacki"))
print("PASS 4 exact quest-tool recipient portraits (not combat or autocast), before="..tostring((...)=="before"))
