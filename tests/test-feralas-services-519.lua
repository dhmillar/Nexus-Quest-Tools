local AT={db={enabled=true}}
local map,faction,x,y=1425,"Alliance",.145,.426
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Stronghold",parentMapID=1444} end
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
 {map=1444,id=4319,name="Thyssiana",role="flight",x=0.8950,y=0.4585,faction=1},
 {map=1444,id=1695,name="Rendow",role="repair",x=0.8930,y=0.4590,faction=1},
}
for _,e in ipairs(tests) do
 map,x,y,faction=e.map,e.x,e.y,"Alliance"
 local all=AT.FindTownServices(e.role)
 local count=0
 for _,r in ipairs(all)do if r.id==e.id then count=count+1;assert(r.map==e.map and r.x==e.x and r.y==e.y and r.distance<2 and not r.classicReference)end end
 assert(count==1,"missing exact service "..e.id)
 for _,chart in ipairs({1444,99001}) do
  map=chart
  local nearest=AT.FindClosestTownService(e.role);assert(nearest and nearest.id==e.id and nearest.map==1444,"parent context lost Feralas service")
 end
 assert(AT.TrackTownService(AT.FindClosestTownService(e.role)))
 local w=AT.GetTownServiceWaypoint()
 assert(w and w.map==e.map and w.x==e.x and w.y==e.y and w.name==e.name)
 AT.UntrackTownService(false)
 faction="Horde"
 for _,r in ipairs(AT.FindTownServices(e.role))do assert(r.id~=e.id,"wrong faction Feralas service")end
end
for _,e in ipairs({{4319,"flight",.0784,.1788},{1695,"repair",.0761,.1790}}) do
 map,x,y,faction=1441,e[3],e[4],"Alliance"
 local chosen=AT.FindClosestTownService(e[2])
 assert(chosen and chosen.id==e[1] and chosen.map==1441 and not chosen.classicReference,"keep the verified Thousand Needles alias")
end
map,x,y,faction=1444,.7546,.4431,"Horde"
assert(AT.FindClosestTownService("flight").id==8020,"Camp Mojache flight changed")
print("Thalanaar flight master and repair usable in live Nearby Services and parent-map context; Horde unchanged")
