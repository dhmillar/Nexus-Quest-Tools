local AT={db={enabled=true}}
local map,faction,x,y=2521,"Horde",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Valanaar",parentMapID=2521} end
  return {mapType=3,name=id==2521 and "Zephras Isle" or "Test chart "..id}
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

for _,side in ipairs({"Alliance"}) do
 for _,chart in ipairs({2521,99001}) do
  now=now+20
  map,faction,x,y=chart,side,.6634,.795
  local n=0
  for _,r in ipairs(AT.FindTownServices("profession","Alchemy")) do
   if r.id==253004 then
    assert(r.map==2521 and r.x==x and r.y==y and not r.classicReference)
    n=n+1
   end
  end
  assert(n==1,"Iaadaria missing from Nearby Alchemy")
  local best=AT.FindClosestTownService("profession","Alchemy")
  assert(best and best.id==253004 and AT.TrackTownService(best))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==2521 and pin.x==x and pin.y==y)
  AT.UntrackTownService(false)
  for _,group in ipairs({"Herbalism","Engineering"}) do
   for _,r in ipairs(AT.FindTownServices("profession",group)) do assert(r.id~=253004) end
  end
 end
end

map,faction,x,y=2521,"Horde",.6634,.795; now=now+20
local nearest=AT.FindClosestTownService("profession","Alchemy")
assert(not nearest or nearest.id~=253004,"Alliance trainer leaked to Horde Search All")
for _,r in ipairs(AT.FindTownServices("profession","Alchemy")) do
 assert(r.id~=253004,"Alliance trainer leaked to Horde Nearby")
end
assert(AT.FindClosestTownService("bank").id==257036,"Known neutral banker should remain available to Horde")
print("Valanaar Alchemy: exact Alliance waypoint, Horde excluded, neutral banker retained")
