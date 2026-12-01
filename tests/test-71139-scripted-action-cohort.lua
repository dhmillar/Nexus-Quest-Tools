local AT={char={}}
local live,locale=nil,"enUS"
local secret={}
function issecretvalue(v) return v==secret end
function GetLocale() return locale end
C_QuestLog={GetQuestObjectives=function() return live end,GetTitleForQuestID=function() return "Localized quest" end}
C_CreatureInfo={GetCreatureName=function() return "Credit entity" end}
for _,f in ipairs({"LevelGuideData","QuestMobData","QuestMobs","LevelGuide"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local cases={
 {974,380862,10541,"Find the hottest area of Fire Plume Ridge",2,1},
 {3912,477491,271897,"Videre Elixir Used at Gravestone",1,0},
 {92753,465741,253370,"Explosives placed",2,1},
 {92819,474501,266995,"Detonator used",1,0},
 {92872,476295,269668,"Pouch of Tomb Dust thrown into the sea behind Stromgarde",1,0},
 {93045,465999,253754,"Dispel the Accursed Skull",2,1},
 {93196,466302,254362,"Khan Jehn resurrected",1,0},
 {93383,466461,254777,"Personal Survival Pack safely discharged",1,0},
 {96302,472782,264528,"Warding Ritual performed",1,0},
 {96435,474262,266513,"Warlock Bones Thrown on Slime Altar",1,0},
 {96979,474629,267213,"Galvinquam's Drinking Gourd refilled",2,1},
 {97485,476016,269255,"Spread incense",2,1},
 {98252,477150,271182,"Eye of Kilrogg guided to the road",1,0},
}
for _,c in ipairs(cases) do
 local q,oid,credit,caption,total,items=unpack(c)
 local record=assert(AT.ForeverLevelGuideQuests[q])
 live=nil
 local rows,active=AT.GetLevelGuideObjectiveRows(q)
 assert(not active and #rows==total,"cold row count: "..q)
 local matched,seenItems
 seenItems=0
 for _,r in ipairs(rows)do
   if r.kind=="collect" then seenItems=seenItems+1 end
   if r.text==caption..": 0/1" and r.kind=="other" then matched=r end
 end
 assert(matched and not matched.npc and not matched.mob,"cold objective should read as an action, not a kill: "..q)
 assert(seenItems==items,"item objectives unaffected: "..q..":"..seenItems)
 local scored=AT.ScoreLevelGuideQuest(q,record,record[2],1,{})
 assert(scored.kills==0 and scored.kind==(items>0 and "collect" or "other"),"cold estimate charges a kill: "..q)
 for n=0,1 do
  local objective={type="monster",objectiveID=oid,objectId=credit, numRequired=1,numFulfilled=n,finished=n==1,text=caption..": "..n.."/1"}
  live={objective}
  local r,present=AT.GetLevelGuideObjectiveRows(q)
  assert(present and #r==1 and r[1].kind=="other" and r[1].text==objective.text and r[1].done==(n==1))
  assert(not r[1].npc and not r[1].mob)
  assert(not AT.GetQuestKillMobName(q,objective,objective.text) and not AT.GetQuestCombatSources(q,objective,objective.text) and not AT.GetQuestObjectiveNPC(q,objective,objective.text))
 end
 assert(AT.IsScriptedQuestObjective(q,{type="monster"},caption..": 0/1"))
 assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=oid,npcID=credit+1},caption))
 assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=oid+1,objectID=credit},caption))
 assert(not AT.IsScriptedQuestObjective(q,{type="monster",objectiveID=secret,objectID=credit},caption))
 assert(not AT.IsScriptedQuestObjective(q,{type="item",objectiveID=oid,objectID=credit},caption))
 assert(not AT.IsScriptedQuestObjective(83929,{type="event",objectiveID=oid,objectID=credit},caption))
 locale="frFR"
 assert(AT.IsScriptedQuestObjective(q,{type="event",objectID=credit},"Localized action"))
 assert(not AT.IsScriptedQuestObjective(q,{type="monster"},caption))
 live=nil
 local localized=AT.GetLevelGuideObjectiveRows(q)
 for _,r in ipairs(localized) do if r.kind=="other" then assert(r.text=="Localized quest: 0/1") end end
 locale="enUS"
end
print("PASS 13 verified 71139 passive objectives: guide rows/scoring, native completion, item siblings, locale and mismatch controls")
