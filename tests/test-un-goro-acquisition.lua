local AT={}
local loc="enUS"
function GetLocale()return loc end
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs"}) do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,r in ipairs({{3881,11112,161521,"Research Equipment"},{3881,11113,161526,"Crate of Foodstuffs"},{4290,11504,166863,"Fresh Threshadon Carcass"}}) do
 local name,obj=AT.GetQuestLootObjectName(r[1],r[2])
 assert(name==r[4] and obj==r[3])
 assert(not AT.GetQuestLootObjectName(r[1]+1,r[2]))
 assert(not AT.GetQuestObjectiveVendor(r[1],r[2]))
end
assert(not AT.GetQuestLootObjectName(4290,11112))
loc="deDE";assert(not AT.GetQuestLootObjectName(4290,11504))
print("PASS verified Un'Goro object labels are quest and item specific, with no vendor or wrong-locale output")
