local AT={}
local loc="enUS"
function GetLocale()return loc end
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs"}) do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,r in ipairs({{250775,571603,"Tangle of Wire"},{269244,572028,"Calcified Excrement"},{269246,572022,"Tarnished Shield Dome"}}) do
 local name,obj=AT.GetQuestLootObjectName(92011,r[1])
 assert(name==r[3] and obj==r[2])
 assert(not AT.GetQuestLootObjectName(92012,r[1]))
 assert(not AT.GetQuestObjectiveVendor(92011,r[1]))
end
assert(not AT.GetQuestLootObjectName(92011,253239))
loc="deDE";assert(not AT.GetQuestLootObjectName(92011,250775))
print("PASS all three exact Rubble Rummage world object sources; no cross-quest, vendor, or wrong-locale output")
