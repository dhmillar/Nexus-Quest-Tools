local AT={char={}}
local function load(name) assert(loadfile("NQT/"..name..".lua"))("NQT",AT) end
local live=nil
function GetLocale()return "enUS" end
C_QuestLog={GetQuestObjectives=function()return live end}
C_CreatureInfo={GetCreatureName=function()return "Credit creature" end}
for _,f in ipairs({"LevelGuideData","QuestMobData","QuestMobs","LevelGuide"})do load(f)end
AT.QuestMobData.creatures[256634]={"Confront Lorthuna",1,1,"normal",100}
for _,r in ipairs({{92646,466100},{93835,467563}}) do
 local q,id=r[1],r[2]
 live=nil
 local rows,active=AT.GetLevelGuideObjectiveRows(q)
 assert(not active and rows[1].kind=="other" and not rows[1].npc and not rows[1].mob)
 local score=AT.ScoreLevelGuideQuest(q,AT.ForeverLevelGuideQuests[q],12,1,{})
 assert(score.kind=="other" and score.kills==0)
 for _,done in ipairs({false,true}) do
  local o={text=(done and "1/1" or "0/1").." Confront Lorthuna",type="kill",objectiveID=id,npcID=256634,finished=done}
  live={o}
  assert(AT.IsScriptedQuestObjective(q,o,o.text))
  assert(not AT.GetQuestKillMobName(q,o,o.text) and not AT.GetQuestCombatSources(q,o,o.text))
  assert(not AT.GetQuestObjectiveNPC(q,o,o.text) and not AT.GetQuestObjectiveTargetChoices(q,o,o.text))
  rows,active=AT.GetLevelGuideObjectiveRows(q)
  assert(active and rows[1].kind=="other" and not rows[1].npc and not rows[1].mob)
  assert(rows[1].done==done and rows[1].text==o.text)
 end
 assert(AT.IsScriptedQuestObjective(q,{type="monster"},"Confront Lorthuna: 0/1"))
 assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=id+1,npcID=256634},"Confront Lorthuna"))
 assert(not AT.IsScriptedQuestObjective(q,{type="item",objectiveID=id,npcID=256634},"Confront Lorthuna"))
end
assert(not AT.IsScriptedQuestObjective(11111,{type="monster",npcID=256634},"Confront Lorthuna"))
print("PASS both Lorthuna variants are non-targetable event rows; native unfinished and finished states preserved")
