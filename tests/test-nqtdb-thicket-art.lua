local AT={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false},char={}}
Questie=nil
function GetLocale()return "enUS" end
function UnitFactionGroup()return "Horde" end
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","ForeverVerifiedEndpoints","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local q,item,actor,name=95697,271100,271732,"Thicket Stalker"
local names=assert(AT.GetQuestDropMobNames(item,q))
local found=false
for _,n in ipairs(names)do if n==name then found=true end end
assert(found,"quest item source must be independently valid")
local display,id=AT.GetQuestMobDisplayID(name,true,q,item,actor)
if (...)=="before" then assert(not display and id==actor);return end
assert(display==1339 and id==actor)
display,id=AT.GetQuestMobDisplayID(name,true,q,item)
assert(display==1339 and id==actor,"exact source-selected portrait")
assert(not AT.GetQuestMobDisplayID("Thicket Hunter",true,q,item,actor))
assert(not AT.GetQuestMobDisplayID("Thicket Lurker",true,q,item,actor))
assert(AT.GetQuestMobDisplayID("Thicket Hunter",true,q,item)==11315)
assert(AT.GetQuestMobDisplayID("Thicket Lurker",true,q,item)==1337)
print("PASS Questie-free exact Thicket Stalker portrait, source identity and no wrong-actor art")
