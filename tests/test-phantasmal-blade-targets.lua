local AT={}
function GetLocale() return "enUS" end
local active
C_QuestLog={GetQuestObjectives=function(q) if q==96060 then return {active} end end}
for _,f in ipairs({"LevelGuideData","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local label="Shen'dralas wildlife slain with the blade"
active={type="monster",objectiveID=471880,npcID=263491,text=label.." (0/8)"}
local names,ids=AT.GetQuestCombatSources(96060,active,active.text)
assert(#names==3 and names[1]=="Blind Screecher" and names[2]=="Prowler" and names[3]=="Bear")
for i,entry in ipairs({{255174,9074},{255207,599},{263681,707}}) do
 assert(ids[names[i]]==entry[1] and AT.GetQuestMobDisplayID(names[i],true,96060,nil,entry[1])==entry[2])
end
local rows,live=AT.GetLevelGuideObjectiveRows(96060)
assert(live and rows[1].npc==255174 and rows[1].display==9074)
active.npcID=255174
assert(not AT.GetQuestCombatSources(96060,active,active.text))
print("PASS Tempered Expectations uses three exact wildlife targets and published portraits, not hidden credit proxy")
