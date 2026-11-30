local AT={db={enabled=true}}
local map,faction,x,y=1434,"Horde",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Booty Bay",parentMapID=1434} end
  return {mapType=3,name=id==1434 and "Stranglethorn Vale" or "Test chart "..id}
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



for _,side in ipairs({"Horde","Alliance"}) do
 for _,chart in ipairs({1434,99001}) do
  now=now+20
  map,faction,x,y=chart,side,.2835,.7626
  local n=0
  for _,r in ipairs(AT.FindTownServices("profession","Engineering")) do
   if r.id==7406 then
    assert(r.map==1434 and r.x==x and r.y==y and not r.classicReference)
    n=n+1
   end
  end
  assert(n==1,"Oglethorpe Obnoticus missing from Nearby Engineering")
  local best=AT.FindClosestTownService("profession","Engineering")
  assert(best and best.id==7406 and AT.TrackTownService(best))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==1434 and pin.x==x and pin.y==y)
  AT.UntrackTownService(false)
  for _,group in ipairs({"Herbalism","Alchemy"}) do
   for _,r in ipairs(AT.FindTownServices("profession",group)) do assert(r.id~=7406) end
  end
 end
end


map,faction,x,y=1434,"Horde",.2901,.7548; now=now+20
assert(AT.FindClosestTownService("profession","Blacksmithing").id==2836)
x,y=.2747,.7702;now=now+20
assert(AT.FindClosestTownService("profession","Fishing").id==2834)
print("Booty Bay: neutral Engineering specialty waypoint; Blacksmithing and Fishing retained")
