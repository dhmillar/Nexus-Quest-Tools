local AT={db={enabled=true}}
local map,faction,x,y=1448,"Horde",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Emerald Sanctuary",parentMapID=1448} end
  return {mapType=3,name=id==1448 and "Felwood" or "Test chart "..id}
 end,
 GetPlayerMapPosition=function(id)if id~=99001 then return vec(x,y) end end,
 GetMapWorldSize=function()return 4000,4000 end,
 GetWorldPosFromMapPos=function(id,p)
  local a,b=p:GetXY()
  return id,vec(a*4000,b*4000)
 end,
}
local root="NQT"

for _,f in ipairs({"QuestMobData","ForeverTownPins","NQTDB","LevelGuideGivers","TownServices"}) do
 assert(loadfile(root.."/"..f..".lua"))("NQT",AT)
end

for _,side in ipairs({"Horde","Alliance"}) do
 for _,chart in ipairs({1448,99001}) do
  now=now+20
  map,faction,x,y=chart,side,.515,.820
  local n=0
  for _,r in ipairs(AT.FindTownServices("profession","Alchemy")) do
   if r.id==259585 then
    assert(r.map==1448 and r.x==x and r.y==y and not r.classicReference)
    n=n+1
   end
  end
  assert(n==1,"Shurome missing from Nearby Alchemy")
  local best=AT.FindClosestTownService("profession","Alchemy")
  assert(best and best.id==259585 and AT.TrackTownService(best))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==1448 and pin.x==x and pin.y==y)
  AT.UntrackTownService(false)
  for _,group in ipairs({"Herbalism","Engineering"}) do
   for _,r in ipairs(AT.FindTownServices("profession",group)) do assert(r.id~=259585) end
  end
 end
end
print("Felwood: Shurome found for both factions, exact Alchemy waypoint, no unrelated specialties")
