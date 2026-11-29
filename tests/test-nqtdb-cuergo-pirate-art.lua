local AT={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false},char={}}
Questie=nil
function GetLocale()return "enUS" end
function UnitFactionGroup()return "Horde" end
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","ForeverVerifiedEndpoints","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local q,item,actor,name=2882,9275,7899,"Treasure Hunting Pirate"
local names=assert(AT.GetQuestDropMobNames(item,q))
local found=false
for _,n in ipairs(names)do if n==name then found=true end end
assert(found,"quest item source must be independently valid")
local display,id=AT.GetQuestMobDisplayID(name,true,q,item,actor)
if (...)=="before" then assert(not display and id==actor);return end
assert(display==6959 and id==actor)
display,id=AT.GetQuestMobDisplayID(name,true,q,item)
assert(display==6959 and id==actor,"exact source-selected portrait")
assert(not AT.GetQuestMobDisplayID("Treasure Hunting Buccaneer",true,q,item,actor))
assert(not AT.GetQuestMobDisplayID("Treasure Hunting Swashbuckler",true,q,item,actor))
print("PASS Questie-free Cuergo exact pirate portrait, source identity and no wrong-actor art")
