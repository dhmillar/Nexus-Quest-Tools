local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2]
local AT={}
local locale="enUS"
function GetLocale()return locale end
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile((f=="QuestMobs" and patch or root).."/"..f..".lua"))("NQT",AT)
end
local q,item=65610,190232
local names=AT.GetQuestDropMobNames(item,q)
assert(names and #names==3,"Withered Scarf sources were absent")
local cases={{"Shadethicket Stone Mover",3782,9011},{"Shadethicket Bark Ripper",3784,2024},{"Shadethicket Oracle",3931,1549}}
for _,v in ipairs(cases)do
 local name,npc,model=unpack(v)
 local display,id=AT.GetQuestMobDisplayID(name,true,q,item)
 assert(display==model and id==npc)
end
assert(not AT.GetQuestDropMobNames(item,65611))
assert(not AT.GetQuestDropMobNames(210045,q),"shared loot must not escape into the quest record")
assert(not AT.GetQuestLootObjectName(q,item))
assert(not (AT.ObservedQuestCorpseSources or {})[q],"no position proof")
locale="deDE";assert(not AT.GetQuestDropMobNames(item,q))
print("PASS three exact Withered Scarf source portraits without unrelated items or route claims")
