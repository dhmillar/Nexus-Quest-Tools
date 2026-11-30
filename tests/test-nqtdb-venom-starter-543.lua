local A={char={}}
local side,chart,locale="Horde",1425,"enUS"
function UnitFactionGroup() return side end
function GetLocale()return locale end
function UnitLevel()return 60 end
C_Map={GetBestMapForUnit=function()return chart end, GetMapInfo=function(m)
 return {name=({[1425]="The Hinterlands",[1424]="Hillsbrad Foothills",[1446]="Tanaris"})[m] or tostring(m),mapType=3}
end}
C_QuestLog={IsQuestFlaggedCompleted=function()return false end,GetAllCompletedQuestIDs=function()return {}end,GetQuestsOnMap=function()return {}end}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","DungeonCatalog","LevelGuideGivers","NQTDB","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",A)
end
local g=A.GetShareQuestStart
local before=(...)=="before"
if before then
 assert(g(2933,1425)=="Pickup: Item #9321  |  The Hinterlands")
else
 assert(g(2933,1425)=="Starts at: Venom Bottle  |  The Hinterlands")
 assert(g(2933,1424)=="Starts at: Venom Bottle  |  The Hinterlands","Do not borrow player origin for source")
 side="Alliance";assert(not g(2933,1425),"Horde-specific")
 side="Horde";locale="deDE";assert(not g(2933,1425):find("Venom Bottle",1,true));locale="enUS"
end
local realItem=g(2882,1446)
assert(realItem:find("Combine",1,true) and realItem:find("Pirate's Footlockers",1,true),"Real item starter is preserved")
for _,p in ipairs(A.BuildLevelGuide(60,1).places)do
 for _,q in ipairs(p.quests)do if q.id==2933 then assert(not q.confirmed and q.status~="Pick up","No offer invented") end end
end
print("PASS verified Venom Bottle area without coordinates, faction and actual item starter guards")
