local A={}
Questie=nil
function GetLocale() return "enUS" end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local before=(...)=="before"
for _,r in ipairs({{8950,22224,"Eldreth Sorcerer",11470,11205},{8994,22138,"Scarshield Spellbinder",9098,9618}})do
 local q,i,name,id,art=unpack(r)
 local used=false
 for _,n in ipairs(A.GetQuestDropMobNames(i,q) or {}) do if n==name then used=true end end
 local display,target=A.GetQuestMobDisplayID(name,true,q,i,id)
 assert(used and target==id,"Existing exact target must not change")
 if before then assert(not display) else assert(display==art)end
 assert(not A.GetQuestMobDisplayID(name,true,q,i,11120),"reject mismatched explicit actor")
end
print("PASS exact positive current dungeon corpse portraits without changing loot sources")
