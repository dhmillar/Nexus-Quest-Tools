local AT={}
function GetLocale()return "enUS" end
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local choices,actors=AT.GetQuestDropMobNames(281038,98025)
assert(choices and #choices==1 and choices[1]=="Jai'vhanel")
assert(select(2,AT.GetQuestMobDisplayID("Jai'vhanel",true,98025,281038))==270196)
local display,id=AT.GetQuestMobDisplayID("Jai'vhanel",true,98025,281038,270196)
assert(display==146349 and id==270196,"correct exact display and NPC")
assert(AT.GetQuestMobDisplayID("Jai'vhanel",true,98025,281038)==146349,"drop row uses exact display")
assert(not AT.GetQuestMobDisplayID("Jai'vhanel",true,98025,281038,270298),"Child of Jai'vhanel is not the parent portrait")
local native={type="monster",npcID=16031,objectiveID=381321,finished=false}
local name,npc,display=AT.GetQuestObjectiveNPC(8945,native,"Ysida freed")
assert(name=="Ysida Harmon" and npc==16031 and display==15967)
assert(not AT.GetQuestKillMobName(8945,native,"Ysida freed"),"rescue NPC is not a kill target")
assert(not AT.GetQuestObjectiveNPC(8945,{type="monster",npcID=16032,objectiveID=381321,finished=false},"Ysida freed"))
print("PASS Jai'vhanel exact named drop target and Ysida Harmon exact current portrait")
