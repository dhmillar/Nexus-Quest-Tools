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
 {map=1412,id=267332,name="Garan Sunstrider",role="profession",x=0.44100,y=0.78000,faction=2,group="Herbalism"},
 {map=1453,id=273077,name="Judith Carol",role="profession",x=0.78300,y=0.53000,faction=1,group="Cooking"},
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
print("Nearby/Search All: all 2 verified trainer entries, exact role, nearest/coordinate, faction guard and no Alterac alias")
