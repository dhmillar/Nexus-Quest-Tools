local AT={}
local loc="enUS"
function GetLocale()return loc end
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local expected={{1013,6283,36738,"The Book of Ur"},{91316,246213,554626,"Lumber Pile"},{91732,247816,562114,"Mining Tools"},
{91733,247813,562103,"Waterlogged Saw"},{91733,247817,562105,"Waterlogged Axe"},{91733,247818,562106,"Waterlogged Toolbox"},
{91754,247889,562377,"Untainted Soil"},{91794,253249,577731,"Horde Flag"},{93787,262640,616740,"Feed Satchel"},
{93407,263227,617435,"Thorn Bush"},{93825,262802,617262,"Moonveil Moss"},{93831,262818,617265,"Bear Berries"},
{94734,265806,620422,"Riverweed"},{94842,266156,626594,"Fresh Manure"},{94879,266424,623246,"Twilight Page"},
{94931,266897,624265,"Stolen Tools"},{95036,267361,629065,"Enchanted Silver Ingot"},
{95319,274412,637622,"Crystallized Fel-Slime"},{95319,268990,652442,"Pristine Crystallized Fel-Slime"},
{96262,273304,651048,"Prickly Pinecone"},{97225,277135,660647,"Forgotten Loa Idol"}}
for _,r in ipairs(expected) do
 local name,obj=AT.GetQuestLootObjectName(r[1],r[2])
 assert(name==r[4] and obj==r[3])
 assert(not AT.GetQuestLootObjectName(r[1]+1,r[2]))
 assert(not AT.GetQuestObjectiveVendor(r[1],r[2]))
end
assert(not AT.GetQuestLootObjectName(91733,247816))
loc="deDE";assert(not AT.GetQuestLootObjectName(91733,247813))
print("PASS 21 exact quest/item/object sources in 18 quests with Questie off")
