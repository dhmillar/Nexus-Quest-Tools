local AT={}
local active={}
C_QuestLog={GetQuestObjectives=function(q)return active[q]end}
function GetLocale()return "enUS"end
for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs","LevelGuide"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
for _,r in ipairs({{94748,469111,"Rog'mar Scout rescued"},{94888,469299,"Farholde Scouts rescued"}}) do
 local q,oid,label=unpack(r)
 local o={type="monster",objectiveID=oid,npcID=272737,text=label..": 0/5",finished=false}
 active[q]={o}
 local names,ids=AT.GetQuestCombatSources(q,o,o.text)
 assert(#names==1 and names[1]=="Twilight Champion" and ids[names[1]]==256799)
 local guide=AT.GetLevelGuideObjectiveRows(q)
 assert(guide[1].npc==256799 and guide[1].mob=="Twilight Champion" and guide[1].display==139889 and guide[1].text==o.text)
 o.npcID=257450
 assert(not AT.GetQuestCombatSources(q,o,o.text),"never treat scout as the key source")
 o.npcID=272737
 o.objectiveID=q==94748 and 469299 or 469111
 assert(not AT.GetQuestCombatSources(q,o,o.text),"faction branch objectives are distinct")
end
print("PASS faction-distinct scout rescue rows expose exact Twilight Champion key source without treating scouts as combat targets")

