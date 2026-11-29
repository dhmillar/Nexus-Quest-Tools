local AT={}
function GetLocale()return "enUS" end
for _,name in ipairs({"QuestMobData","QuestMobs"}) do assert(loadfile("NQT/"..name..".lua"))("NQT",AT) end
for _,r in ipairs({{479429,286200,1496,"Deathguard Dillinger","Dillinger's Report"},{479430,286201,251001,"Deathguard Kristof","Kristof's Report"},{479431,286202,10666,"Gordo","Gordo's Report"}}) do
 local o={type="item",objectiveID=r[1],itemID=r[2],finished=false}
 local name,npc,art,action=AT.GetQuestObjectiveNPC(99141,o,r[5])
 assert(name==r[4] and npc==r[3] and art and action=="exact")
 assert(not AT.GetQuestObjectiveNPC(99141,o,r[2]==286202 and "Dillinger's Report" or "Gordo's Report"))
 assert(not AT.GetQuestObjectiveNPC(99142,o,r[5]))
 o.finished=true;assert(not AT.GetQuestObjectiveNPC(99141,o,r[5]))
 o.finished=false;o.itemID=r[2]+1;assert(not AT.GetQuestObjectiveNPC(99141,o,r[5]))
 o.itemID=nil;o.objectiveID=nil
 assert(select(2,AT.GetQuestObjectiveNPC(99141,o,"0/1 "..r[5]))==r[3])
 assert(not AT.GetQuestObjectiveNPC(99141,o,"Report"))
end
print("PASS exact Forever Patience dialogue reports: three targets, no mismatched or finished lines")
