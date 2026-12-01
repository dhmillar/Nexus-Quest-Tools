local AT={}
function GetLocale()return "enUS" end
local active={}
C_QuestLog={GetQuestObjectives=function(q)return active[q]end}
for _,f in ipairs({"LevelGuideData","LevelGuideObjectiveText","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,entry in ipairs({
 {5621,382626,12429,"Heal and fortify Sentinel Shaya","Sentinel Shaya"},
 {8746,384764,15664,"Find Metzen the Reindeer and rescue him","Metzen the Reindeer"},
 {8762,381589,15664,"Find Metzen the Reindeer and rescue him","Metzen the Reindeer"},
 {79495,446337,15664,"Find Metzen the Reindeer and rescue him","Metzen the Reindeer"},
})do
 local q,oid,npc,label,name=unpack(entry)
 active[q]={{type="monster",objectiveID=oid,npcID=npc,text=label..": 0/1",finished=false}}
 local rows,live=AT.GetLevelGuideObjectiveRows(q)
 assert(live and rows[1].mob==name and rows[1].npc==npc and rows[1].kind=="other")
 -- The exact 71139 Shaya portrait is now verified; only that actor may gain art.
 if q==5621 and rows[1].display then assert(rows[1].display==12476) else assert(not rows[1].display) end
 assert(not AT.GetQuestKillMobName(q,active[q][1],label))
 active[q][1].objectiveID=oid+1;rows=AT.GetLevelGuideObjectiveRows(q);assert(not rows[1].npc)
end
print("PASS native-counter Sentinel Shaya and Metzen identities resolve as friendly interaction, never kill")
