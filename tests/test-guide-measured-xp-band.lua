local AT={char={}}
local level=49
function UnitLevel()return level end
function UnitFactionGroup()return "Alliance" end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitRace()return "Human","Human",1 end
C_Map={GetBestMapForUnit=function()return 1446 end}
local live
C_QuestLog={IsQuestFlaggedCompleted=function()return false end,GetQuestRewardXP=function()return live end}
function AT.GetLevelGuideQuestLog()return {[2605]={title="The Thirsty Goblin",level=49}} end
for _,f in ipairs({"NQTDB","DungeonCatalog","LevelGuideData","LevelGuide"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local function read()
 for _,p in ipairs(AT.BuildLevelGuide().places) do for _,q in ipairs(p.quests)do if q.id==2605 then return q end end end
 error("held quest missing")
end
local q=read();assert(q.estimatedXP==4686 and not q.exactXP,"level 49 estimate="..tostring(q.estimatedXP))
level=50;assert(read().estimatedXP==4686,"same-level sample regressed")
live=5123;assert(read().exactXP==5123 and not read().estimatedXP,"live reward must win")
live=nil;level=53;assert(read().estimatedXP~=4686,"decayed bracket must not reuse full reward")
print("PASS held Thirsty Goblin cross-level measured XP, same level, live priority and decay boundary")
