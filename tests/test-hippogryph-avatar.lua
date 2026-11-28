local AT={}
function GetLocale() return "enUS" end
local active={type="monster",objectiveID=449004,npcID=221928,text="Guardian of Azshara: 0/1"}
C_QuestLog={GetQuestObjectives=function()return {active}end}
for _,f in ipairs({"LevelGuideData","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local rows,live=AT.GetLevelGuideObjectiveRows(81924)
assert(live and rows[1].npc==221928 and rows[1].mob=="Hippogryph Avatar" and not rows[1].display)
assert(AT.GetQuestKillMobName(81924,active,active.text)=="Hippogryph Avatar")
active.npcID=221935
assert(not AT.GetQuestKillMobName(81924,active,active.text))
print("PASS Guardian of Azshara chooses verified Hippogryph Avatar, does not borrow a model or accept a sibling ID")
