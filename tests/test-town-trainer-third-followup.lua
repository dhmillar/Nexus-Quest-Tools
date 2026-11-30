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
 {map=1455,id=5173,name="Alexander Calder",role="class",x=0.50100,y=0.07500,faction=1,group="Warlock"},
 {map=1455,id=5148,name="Beldruk Doombrow",role="class",x=0.24600,y=0.04500,faction=1,group="Paladin"},
 {map=1455,id=5114,name="Bilban Tosslespanner",role="class",x=0.65900,y=0.88400,faction=1,group="Warrior"},
 {map=1455,id=5142,name="Braenna Flintcrag",role="class",x=0.24400,y=0.09200,faction=1,group="Priest"},
 {map=1455,id=5149,name="Brandur Ironhammer",role="class",x=0.23100,y=0.06100,faction=1,group="Paladin"},
 {map=1455,id=5172,name="Briarthorn",role="class",x=0.50400,y=0.05700,faction=1,group="Warlock"},
 {map=1455,id=5115,name="Daera Brightspear",role="class",x=0.71000,y=0.89800,faction=1,group="Hunter"},
 {map=1455,id=5167,name="Fenthwick",role="class",x=0.51500,y=0.15300,faction=1,group="Rogue"},
 {map=1455,id=4254,name="Geofram Bouldertoe",role="profession",x=0.50000,y=0.26300,faction=1,group="Mining"},
 {map=1412,id=3060,name="Gart Mistrunner",role="class",x=0.44700,y=0.76600,faction=2,group="Druid"},
 {map=1412,id=3064,name="Gennia Runetotem",role="class",x=0.47500,y=0.63000,faction=2,group="Druid"},
 {map=1412,id=3059,name="Harutt Thunderhorn",role="class",x=0.43800,y=0.76700,faction=2,group="Warrior"},
 {map=1412,id=3062,name="Meela Dawnstrider",role="class",x=0.44600,y=0.76600,faction=2,group="Shaman"},
 {map=1412,id=3066,name="Narm Skychaser",role="class",x=0.47400,y=0.62500,faction=2,group="Shaman"},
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
print("Nearby/Search All: all 14 verified trainer entries, exact role, nearest/coordinate, faction guard and no Alterac alias")
