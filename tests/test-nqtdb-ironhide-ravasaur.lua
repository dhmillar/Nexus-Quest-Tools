local A={}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,id,name=95924,261786,"Ironhide Ravasaur"
local objective={type="monster",npcID=id,objectiveID=471735,numRequired=9}
local n,npc=A.GetQuestKillMobName(q,objective,name.." slain: 0/9")
assert(n==name and npc==id)
local display,mob=A.GetQuestMobDisplayID(n,true,q,nil,npc)
if (...)=="before" then assert(not display and mob==id);print("PASS missing-art baseline");return end
assert(display==1337 and mob==id)
n,npc=A.GetQuestKillMobName(q,{type="monster"},name..": 0/9")
assert(n==name and npc==id,"existing bare objective still provides exact actor")
assert(A.GetQuestMobDisplayID(n,true,q,nil,npc)==1337)
assert(not A.GetQuestMobDisplayID("Ravasaur Matriarch",true,q,nil,id),"no art leak to another actor's caption")
assert(A.GetQuestMobDisplayID("Ravasaur Matriarch",true,q,nil,253215)==143340,"adjacent exact objective keeps its own portrait")
assert(not A.GetQuestKillMobName(q,{type="monster",npcID=253215},name.." slain: 0/9"))
assert(not A.GetQuestKillMobName(q,objective,"Speak with "..name))
locale="frFR";assert(not A.GetQuestKillMobName(q,objective,name.." slain: 0/9"))
print("PASS Questie-off Ironhide Ravasaur verified portrait; click target identity preserved")
