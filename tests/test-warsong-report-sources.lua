local AT={}
function GetLocale()return "enUS" end
for _,name in ipairs({"QuestMobData","QuestMobs"}) do assert(loadfile("NQT/"..name..".lua"))("NQT",AT) end
for _,r in ipairs({{383641,16764,12862,"Warsong Scout","Warsong Scout Update"},{383642,16763,12863,"Warsong Runner","Warsong Runner Update"},{383643,16765,12864,"Warsong Outrider","Warsong Outrider Update"}}) do
 local o={type="item",objectiveID=r[1],itemID=r[2],finished=false}
 local name,npc,art,action=AT.GetQuestObjectiveNPC(6543,o,r[5])
 assert(name==r[4] and npc==r[3] and art and action=="exact")
 assert(not AT.GetQuestObjectiveNPC(6543,o,r[2]==16765 and "Warsong Scout Update" or "Warsong Outrider Update"))
 assert(not AT.GetQuestObjectiveNPC(6546,o,r[5]))
 o.finished=true;assert(not AT.GetQuestObjectiveNPC(6543,o,r[5]))
 o.finished=false;o.itemID=r[2]+1;assert(not AT.GetQuestObjectiveNPC(6543,o,r[5]))
 o.itemID=nil;o.objectiveID=nil
 assert(select(2,AT.GetQuestObjectiveNPC(6543,o,"0/1 "..r[5]))==r[3])
 assert(not AT.GetQuestObjectiveNPC(6543,o,"Report"))
end
print("PASS exact Forever Warsong dialogue handoffs: three targets, no mismatched or finished lines")
