local AT={db={enabled=true}}
local map,faction,x,y=2548,"Horde",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Powderfuse Port",parentMapID=2548} end
  return {mapType=3,name=id==2548 and "Riverglades" or "Test chart "..id}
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
 for _,chart in ipairs({2548,99001}) do
  now=now+20
  map,faction,x,y=chart,side,.777,.519
  local n=0
  for _,r in ipairs(AT.FindTownServices("profession","Mining")) do
   if r.id==255891 then
    assert(r.map==2548 and r.x==x and r.y==y and not r.classicReference)
    n=n+1
   end
  end
  assert(n==1,"Grungle missing from Nearby Mining")
  local best=AT.FindClosestTownService("profession","Mining")
  assert(best and best.id==255891 and AT.TrackTownService(best))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==2548 and pin.x==x and pin.y==y)
  AT.UntrackTownService(false)
  for _,group in ipairs({"Herbalism","Alchemy","Engineering"}) do
   for _,r in ipairs(AT.FindTownServices("profession",group)) do assert(r.id~=255891) end
  end
 end
end

map,faction,x,y=2548,"Horde",.7888,.5399; now=now+20
assert(AT.FindClosestTownService("innkeeper").id==255894,"Powderfuse inn must be retained")
assert(AT.FindClosestTownService("profession","Engineering").id==260562,"Engineering specialist must be retained")
print("Powderfuse: Mining specialty waypoint for both factions; nearby inn retained")

