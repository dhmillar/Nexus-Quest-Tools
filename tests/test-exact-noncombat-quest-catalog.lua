local AT={char={}}
local function load(name) assert(loadfile("NQT/"..name..".lua"))("NQT",AT) end
local live,locale=nil,"enUS"
local secret={}
function issecretvalue(v)return v==secret end
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function()return live end,GetTitleForQuestID=function()return "Localized quest" end}
C_CreatureInfo={GetCreatureName=function()return "Credit entity" end}
for _,f in ipairs({"LevelGuideData","QuestMobData","QuestMobs","LevelGuide"})do load(f)end
for _,r in ipairs({{984,385490,277995,"Find a corrupt furbolg camp",1},{97536,476060,269319,"Experimental Refuse discarded",5},{9419,381845,17090,"Return Silithyst",1},{9422,381953,18199,"Deliver Silithyst",1}}) do
 local q,id,credit,label,count=unpack(r)
 AT.QuestMobData.creatures[credit]={label,1,1,"normal",100}
 live=nil
 local rows,active=AT.GetLevelGuideObjectiveRows(q)
 assert(not active and rows[1].kind=="other" and not rows[1].npc and not rows[1].mob,"catalog class for "..q)
 assert(rows[1].text==label..": 0/"..count,"bad generic/wrong label for "..q)
 local score=AT.ScoreLevelGuideQuest(q,AT.ForeverLevelGuideQuests[q],12,1,{})
 assert(score.kind=="other" and score.kills==0,"rank should not charge kills for "..q)
 for _,done in ipairs({false,true}) do
  local o={text=label..": "..(done and count or 0).."/"..count,type="monster",objectiveID=id,npcID=credit,finished=done,numRequired=count,numFulfilled=done and count or 0}
  live={o}
  assert(AT.IsScriptedQuestObjective(q,o,o.text))
  assert(not AT.GetQuestKillMobName(q,o,o.text) and not AT.GetQuestCombatSources(q,o,o.text))
  assert(not AT.GetQuestObjectiveNPC(q,o,o.text) and not AT.GetQuestObjectiveTargetChoices(q,o,o.text))
  rows,active=AT.GetLevelGuideObjectiveRows(q)
  assert(active and rows[1].kind=="other" and not rows[1].npc and not rows[1].mob)
  assert(rows[1].done==done and rows[1].text==o.text)
 end
 assert(AT.IsScriptedQuestObjective(q,{type="monster"},label..": 0/"..count))
 assert(AT.IsScriptedQuestObjective(q,{type="event",objectID=credit},nil))
 assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=id+1,npcID=credit},label))
 assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=id,objectID=credit+1},label))
 assert(not AT.IsScriptedQuestObjective(q,{type="item",objectiveID=id,npcID=credit},label))
 assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=secret,npcID=credit},label))
 locale="frFR";live=nil
 rows=AT.GetLevelGuideObjectiveRows(q)
 assert(rows[1].kind=="other" and rows[1].text=="Localized quest: 0/"..count)
 assert(not AT.IsScriptedQuestObjective(q,{type="monster"},label))
 locale="enUS"
end
assert(not AT.IsScriptedQuestObjective(9419,{type="monster",objectiveID=381953,npcID=18199},"Deliver Silithyst"))
assert(not AT.IsScriptedQuestObjective(9422,{type="monster",objectiveID=381845,npcID=17090},"Return Silithyst"))
assert(not AT.IsScriptedQuestObjective(985,{type="monster",npcID=277995},"Find a corrupt furbolg camp"))
assert(not AT.IsScriptedQuestObjective(97536,{type="monster"},"Some other objective"))
print("PASS four passive action credits, including both exact faction Silithyst deliveries; no kill pacing or targeting; native progress unchanged")
