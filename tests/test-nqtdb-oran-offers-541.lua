local A={char={}}
local side,chart="Horde",1458
function UnitFactionGroup() return side end
function GetLocale()return "enUS" end
function UnitLevel()return 60 end
C_Map={GetBestMapForUnit=function()return chart end, GetMapInfo=function(m)
 return {name=({[1458]="Undercity",[1423]="Eastern Plaguelands"})[m] or tostring(m),mapType=3}
end}
C_QuestLog={IsQuestFlaggedCompleted=function()return false end,GetAllCompletedQuestIDs=function()return {}end,GetQuestsOnMap=function()return {}end}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","DungeonCatalog","LevelGuideGivers","NQTDB","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",A)
end
local function g(q,m) return A.GetShareQuestStart(q,m) end
for _,q in ipairs({84398,84400})do
 local s=g(q,1458)
 if (...)=="before" then assert(s:find("Book",1,true)) else
  assert(s=="Starts at: Oran Snakewrithe  |  Undercity 73.4, 33.0",s)
 end
 assert(g(q,1423):find("Starts at: Book",1,true))
 side="Alliance";assert(g(q,1458):find("Starts at: Book",1,true));side="Horde"
end
for _,p in ipairs(A.BuildLevelGuide(60,1).places)do
 for _,q in ipairs(p.quests)do if q.id==84398 or q.id==84400 then assert(not q.confirmed and q.status~="Pick up","Static records do not establish live offers") end end
end
print("PASS both exact Horde alternate start lookups; books preserved, Alliance isolated, no live offer inferred")

