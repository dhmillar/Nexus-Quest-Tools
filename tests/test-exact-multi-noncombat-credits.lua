local AT={char={}}
local live,locale=nil,"enUS"
local secret={}
function issecretvalue(v)return v==secret end
local function load(name) assert(loadfile("NQT/"..name..".lua"))("NQT",AT) end
function GetLocale() return locale end
C_QuestLog={GetQuestObjectives=function()return live end}
C_CreatureInfo={GetCreatureName=function()return "Credit entity" end}
for _,f in ipairs({"LevelGuideData","QuestMobData","QuestMobs","LevelGuide"})do load(f)end
local cases={
 [98067]={11,{{476834,270418,"Cenarion Hold depths entrance"},{476835,270419,"Darnassus Bank"},{476836,270420,"Craftsman's Terrace Inn"},{476837,270421,"City Gate"}}},
 [95316]={57,{{472684,263806,"Vessel Workstation disrupted"},{472685,263808,"Disease Workstation disrupted"},{472686,263807,"Alchemy Workstation disrupted"},{472687,264352,"Slime Workstation disrupted"}}},
 [95925]={60,{{471744,263458,"Pillar of Assimilation"},{471746,263277,"The Achromatic Crystal"},{471870,263461,"The Western Gates"},{471871,263460,"The Regrowth Vestibule"},{471872,263462,"The Unearthed Stone Watcher"}}},
}
for _,q in ipairs({98067,95316,95925}) do
 local level,credits=unpack(cases[q])
 local catalog=AT.ForeverLevelGuideQuests[q]
 live=nil
 local rows,active=AT.GetLevelGuideObjectiveRows(q)
 assert(not active and #rows==#credits)
 for i,c in ipairs(credits) do
  assert(rows[i].kind=="other" and rows[i].text==c[3]..": 0/1" and not rows[i].npc and not rows[i].mob, "cold credit incorrectly shows as kill: "..q.."/"..i)
 end
 local score=AT.ScoreLevelGuideQuest(q,catalog,level,1,{})
 assert(score.kind=="other" and score.kills==0)
 live={}
 for i,c in ipairs(credits) do
  local id,credit,label=unpack(c)
  local done=i==1
  live[i]={type="monster",objectiveID=id,objectId=credit,text=label..(done and ": 1/1" or ": 0/1"),finished=done,numRequired=1,numFulfilled=done and 1 or 0}
  assert(AT.IsScriptedQuestObjective(q,live[i],live[i].text))
  assert(not AT.GetQuestKillMobName(q,live[i],live[i].text) and not AT.GetQuestCombatSources(q,live[i],live[i].text))
  assert(not AT.GetQuestObjectiveNPC(q,live[i],live[i].text) and not AT.GetQuestObjectiveTargetChoices(q,live[i],live[i].text))
  assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=id,objectId=credits[i%#credits+1][2]},label))
  assert(not AT.IsScriptedQuestObjective(q,{type="item",objectiveID=id,objectId=credit},label))
  assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=id+1000000,objectId=credit},label))
  assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=id},credits[i%#credits+1][3]))
  assert(AT.IsScriptedQuestObjective(q,{type="monster"},label..": 0/1"))
  assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=secret,objectId=credit},label))
  locale="frFR"
  assert(AT.IsScriptedQuestObjective(q,{type="event",objectID=credit},"Localized label"))
  assert(not AT.IsScriptedQuestObjective(q,{type="monster"},label))
  locale="enUS"
 end
 rows,active=AT.GetLevelGuideObjectiveRows(q)
 assert(active and #rows==#credits)
 for i,o in ipairs(live) do assert(rows[i].kind=="other" and rows[i].done==o.finished and rows[i].text==o.text) end
 local solo=AT.ScoreLevelGuideQuest(q,catalog,level,1,{held=true,status="In log"})
 local party=AT.ScoreLevelGuideQuest(q,catalog,level,3,{held=true,status="In log"})
 assert(solo.kind=="other" and solo.kills==0 and solo.work==party.work)
end
-- Test a true kill credit outside the exception catalog.
local q=8366
local data=assert(AT.ForeverLevelGuideQuests[q])
local credit=assert(data[10][1][2])
live={{type="monster",npcID=credit,text="Southsea Dock Worker slain: 0/1",finished=false,numRequired=1,numFulfilled=0}}
assert(not AT.IsScriptedQuestObjective(q,live[1],live[1].text))
local solo=AT.ScoreLevelGuideQuest(q,data,50,1,{held=true,status="In log"})
local party=AT.ScoreLevelGuideQuest(q,data,50,3,{held=true,status="In log"})
assert(solo.kind=="kill" and solo.kills==1 and party.work<solo.work)
print("PASS all 13 exact noncombat credits, live partial progress, cross-identity negatives, and genuine kill party pace")
