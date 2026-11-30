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
 {map=1425,id=8018,name="Guthrum Thunderfist",role="flight",x=0.111,y=0.461,faction=1},
 {map=1425,id=7744,name="Innkeeper Thulfram",role="innkeeper",x=0.142,y=0.416,faction=1},
 {map=1425,id=8161,name="Harggan",role="repair",x=0.134,y=0.441,faction=1},
}
for _,e in ipairs(tests) do
 map,x,y,faction=e.map,e.x,e.y,"Alliance"
 local all=AT.FindTownServices(e.role)
 local count=0
 for _,r in ipairs(all)do if r.id==e.id then count=count+1;assert(r.map==e.map and r.x==e.x and r.y==e.y and r.distance<2 and not r.classicReference)end end
 assert(count==1,"missing exact service "..e.id)
 for _,chart in ipairs({1425,99001}) do
  map=chart
  local nearest=AT.FindClosestTownService(e.role);assert(nearest and nearest.id==e.id and nearest.map==1425,"parent context lost Aerie Peak service")
 end
 assert(AT.TrackTownService(AT.FindClosestTownService(e.role)))
 local w=AT.GetTownServiceWaypoint()
 assert(w and w.map==e.map and w.x==e.x and w.y==e.y and w.name==e.name,"wrong staged waypoint")
 AT.UntrackTownService(false)
 faction="Horde"
 for _,r in ipairs(AT.FindTownServices(e.role))do assert(r.id~=e.id,"wrong faction Aerie Peak service")end
end
map,x,y,faction=1425,.8162,.8188,"Horde"
assert(AT.FindClosestTownService("flight").id==4314,"Revantusk flight changed")
print("Aerie Peak exact flight master, inn and repair usable in live Nearby Services and parent-map context; Horde unchanged")
