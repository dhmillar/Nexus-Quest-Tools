local A={}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,record,credit,actor=92959,475157,268220,248709
local text="Seed planted in Sunderbark's remains"
local o={type="monster",objectiveID=record,npcID=credit}
local names,ids=A.GetQuestCombatSources(q,o,text..": 0/1")
if (...)=="before" then assert(not names);print("PASS no Sunderbark combat source in baseline");return end
assert(#names==1 and names[1]=="Sunderbark" and ids.Sunderbark==actor)
assert(A.GetQuestMobDisplayID("Sunderbark",true,q,nil,actor)==131637)
assert(not A.GetQuestKillMobName(q,o,text),"no conventional kill-counter identity")
assert(not A.GetQuestCombatSources(92872,o,text),"wrong quest")
assert(not A.GetQuestCombatSources(q,o,"Sunderbark slain"),"wrong quest phase")
for _,wrong in ipairs({{type="monster",objectiveID=475158,npcID=credit},{type="monster",objectiveID=record,npcID=actor},{type="item",objectiveID=record,npcID=credit}})do
 assert(not A.GetQuestCombatSources(q,wrong,text))
end
locale="frFR";assert(not A.GetQuestCombatSources(q,o,text))
print("PASS exact Questie-off summoned combat stage, correct art, independent seed action and wrong identities rejected")
