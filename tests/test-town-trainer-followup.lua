local AT={db={enabled=true}}
local map,faction,x,y=1425,"Alliance",.145,.426
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Wildhammer Keep",parentMapID=1425} end
  return {mapType=3,name=id==1425 and "The Hinterlands" or "Test chart "..id}
 end,
 GetPlayerMapPosition=function(id)if id~=99001 then return vec(x,y) end end,
 GetMapWorldSize=function()return 4000,4000 end,
 GetWorldPosFromMapPos=function(id,p)
  local a,b=p:GetXY()
  return id,vec(a*4000,b*4000)
 end,
}
local root=os.getenv("NQT_SERVICE_ROOT") or "NQT"
local data=os.getenv("NQT_SERVICE_DATA")
for _,f in ipairs({"QuestMobData","ForeverTownPins","NQTDB","LevelGuideGivers","TownServices"}) do
 assert(loadfile(f=="ForeverTownPins" and data or root.."/"..f..".lua"))("NQT",AT)
end

local tests={
 {map=1457,id=4211,name="Dannelor",role="profession",x=0.51700,y=0.12200,faction=1,group="First Aid"},
 {map=1426,id=1701,name="Dank Drizzlecut",role="profession",x=0.69300,y=0.55500,faction=1,group="Mining"},
 {map=1426,id=1699,name="Gremlock Pilsnor",role="profession",x=0.47700,y=0.52300,faction=1,group="Cooking"},
 {map=1431,id=3137,name="Matt Johnson",role="profession",x=0.74100,y=0.49600,faction=1,group="Mining"},
 {map=1454,id=3332,name="Lumak",role="profession",x=0.69800,y=0.29200,faction=2,group="Fishing"},
 {map=1453,id=5493,name="Arnold Leland",role="profession",x=0.55000,y=0.69700,faction=1,group="Fishing"},
 {map=1438,id=267335,name="Eleyna Duskbreeze",role="profession",x=0.59900,y=0.41300,faction=1,group="Herbalism"},
 {map=1420,id=267326,name="Florence Nightshade",role="profession",x=0.32500,y=0.65100,faction=2,group="Herbalism"},
 {map=1437,id=3181,name="Fremal Doohickey",role="profession",x=0.10800,y=0.61400,faction=1,group="First Aid"},
 {map=1437,id=3179,name="Harold Riggs",role="profession",x=0.08100,y=0.58600,faction=1,group="Fishing"},
 {map=1437,id=1458,name="Telurinon Moonshadow",role="profession",x=0.08000,y=0.55800,faction=1,group="Herbalism"},
 {map=2521,id=251902,name="Illaya Amberwind",role="class",x=0.43570,y=0.44820,faction=2,group="Shaman"},
}
for _,e in ipairs(tests) do
 map,x,y,faction=e.map,e.x,e.y,e.faction==1 and "Alliance" or "Horde"
 local found
 for _,r in ipairs(AT.FindTownServices(e.role)) do
  if r.id==e.id then assert(not found,"duplicate exact trainer");found=r end
 end
 assert(found and not found.classicReference and found.map==e.map and found.group==e.group and found.distance<2,"missing matching live trainer "..e.id)
 local nearest=AT.FindClosestTownService(e.role,e.group)
 assert(nearest and nearest.id==e.id,"not routed to staged trainer "..e.id)
 faction=faction=="Horde" and "Alliance" or "Horde"
 for _,r in ipairs(AT.FindTownServices(e.role,e.group))do assert(r.id~=e.id,"wrong-faction trainer leaked")end
end
map,x,y=1416,.118,.566
for _,role in ipairs({"class","profession"}) do for _,r in ipairs(AT.FindTownServices(role))do assert(r.id~=270459 and r.id~=246797 and r.id~=252084 and r.id~=251978,"Dalaran false chart")end end
print("Nearby/Search All: all 12 verified trainer entries, exact role, nearest/coordinate, faction guard and no Alterac alias")
