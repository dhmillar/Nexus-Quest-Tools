local AT={db={enabled=true}}
local map,faction,x,y=1457,"Alliance",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Tradesmen Terrace",parentMapID=1457} end
  return {mapType=3,name=id==1457 and "Darnassus" or "Test chart "..id}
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


for _,a in ipairs({{277042,"barber",.589,.502},{10056,"stable",.393,.101}})do
 for _,m in ipairs({1457,99001})do
  now=now+20
  map,faction,x,y=m,"Alliance",a[3],a[4]
  local n=0
  for _,r in ipairs(AT.FindTownServices(a[2]))do
   if r.id==a[1] then
    n=n+1
    assert(r.map==1457 and r.x==x and r.y==y and not r.classicReference,"outdated service coordinate")
   end
  end
  assert(n==1,"missing exact Darnassus service "..a[1])
  local best=AT.FindClosestTownService(a[2])
  assert(best and best.id==a[1] and AT.TrackTownService(best))
  local point=AT.GetTownServiceWaypoint()
  assert(point and point.map==1457 and point.x==x and point.y==y)
  AT.UntrackTownService(false)
  now=now+20;faction="Horde"
  local other=AT.FindClosestTownService(a[2])
  assert(not other or other.id~=a[1],"enemy service in Search All")
  for _,r in ipairs(AT.FindTownServices(a[2]))do assert(r.id~=a[1],"enemy service in Nearby")end
 end
end
now=now+20;map,faction,x,y=1457,"Alliance",.4764,.5677
local fish=AT.FindClosestTownService("profession","Fishing")
assert(fish and fish.id==4156,"Fishing trainer regression")
assert(AT.FindClosestTownService("profession","Mining")==nil,"invented Darnassus Mining trainer")
print("Darnassus barber and stable: exact current waypoints; opposite faction excluded; fishing retained")
