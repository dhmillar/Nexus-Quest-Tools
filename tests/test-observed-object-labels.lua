local AT={}
local loc="enUS"
function GetLocale()return loc end
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local expected={{483,3405,2740,"Chest of the Raven Claw"},{483,3406,2739,"Chest of the Black Feather"},{483,3407,2741,"Chest of the Sky"},{483,3408,2742,"Chest of Nesting"},{1389,6071,22550,"Draenethyst Crystals"},{3882,11114,161527,"Dinosaur Bone"},{4787,12402,175889,"Ancient Egg"},{3281,5061,147557,"Stolen Silver"},{3902,11127,164662,"Equipment Boxes"},{6394,16332,178087,"Thazz'ril's Pick"},
{92335,253239,650227,"Azgalor's Remains"},{92500,272974,650219,"The Jewel of the Horizon"},
{96252,273164,650902,"Tarnished Highfeather Bangle"},{96616,274979,654624,"Hyjal Silphium"},
{96957,275927,656518,"Sun-Bleached Bonepile"},{96971,275958,656604,"Abandoned Supplies"}}
for _,r in ipairs(expected) do
 local name,obj=AT.GetQuestLootObjectName(r[1],r[2])
 assert(name==r[4] and obj==r[3],r[1].."/"..r[2]..": "..tostring(name))
 assert(not AT.GetQuestLootObjectName(r[1]+1,r[2]))
 assert(not AT.GetQuestObjectiveVendor(r[1],r[2]))
end
assert(not AT.GetQuestLootObjectName(92335,272974))
loc="deDE";assert(not AT.GetQuestLootObjectName(92335,253239))
print("PASS exact object labels for 16 item/object pairs across 13 quests with Questie off")
