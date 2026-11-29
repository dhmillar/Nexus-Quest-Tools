local AT={}
function GetLocale()return "enUS" end
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local function source(q,i,name,id)
 local names=AT.GetQuestDropMobNames(i,q)
 local seen=false
 for _,n in ipairs(names or {})do if n==name then seen=true end end
 assert(seen,"missing exact English macro option: "..name)
 assert(select(2,AT.GetQuestMobDisplayID(name,true,q,i))==id)
end
source(963,5382,"Anaya Dawnrunner",3667)
source(2499,8136,"Oakenscowl",2166)
source(1644,2589,"Bloodfeather Wind Witch",2020)
source(1644,2589,"Bloodfeather Matriarch",2021)
print("PASS exact English names retain all four NPC identities at production drop macro entry point")
