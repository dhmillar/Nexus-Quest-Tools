local AT={char={}}
local side,locale="Alliance","enUS"
function UnitFactionGroup()return side end
function GetLocale()return locale end
function UnitLevel()return 55 end
function UnitRace()return "Human","Human",1 end
function UnitClass()return "Hunter","HUNTER",3 end
C_Map={GetBestMapForUnit=function()return 2548 end, GetAreaInfo=function(a)if a==16591 then return "Riverglades" end end,
 GetMapInfo=function(m)if m==2548 then return {name="Riverglades",mapType=3}
 elseif m==1447 then return {name="Azshara",mapType=3} end end}
C_QuestLog={IsQuestFlaggedCompleted=function()return false end,GetAllCompletedQuestIDs=function()return {}end}
C_Item={GetItemNameByID=function(i)return ({[266889]="Komuk's Warmaul",[249698]="Feathered Charm Necklace"})[i] end}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","DungeonCatalog","LevelGuideGivers","NQTDB","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local start=AT.GetShareQuestStart
assert(start(94926,2548)=="Pickup: Komuk's Warmaul from Komuk  |  Riverglades")
assert(start(92070,1447,true)=="Pickup: Feathered Charm Necklace from enemies including Felfire Imp  |  Blackmaw Hold")
side="Horde"
assert(not start(94926,2548),"Alliance-only")
assert(start(92070,nil,true)=="Pickup: Feathered Charm Necklace from enemies including Felfire Imp  |  Blackmaw Hold")
side="Alliance"
local c=AT.BuildLevelGuide(47,1)
local seen={}
for _,p in ipairs(c.places)do
 for _,q in ipairs(p.quests)do
  if q.id==94926 or q.id==92070 then
   seen[q.id]=true
   local g=q.giver
   assert(g and g.pickup and not g.map and not g.x and not g.y and #g.areas==0)
   if q.id==94926 then assert(g.source==259056) else assert(not g.source,"multiple sources must not be a single-target identity") end
  end
 end
end
assert(seen[94926] and seen[92070],tostring(seen[94926]).."/"..tostring(seen[92070]))
assert(AT.ForeverQuestFacts[94926][1]==38 and AT.ForeverQuestFacts[92070][1]==47)
locale="deDE"
assert(not start(92070,nil,true):find("Felfire Imp",1,true),"no unlocalized share label")
print("PASS both exact dropped starters, side/min-level facts and actual Level Guide + Share Verify, no pins")
