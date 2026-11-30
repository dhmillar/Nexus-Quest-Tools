local AT={db={enabled=true}}
local map,faction,x,y=1446,"Horde",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Gadgetzan",parentMapID=1446} end
  return {mapType=3,name=id==1446 and "Tanaris" or "Test chart "..id}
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
 for _,chart in ipairs({1446,99001}) do
  now=now+20
  map,faction,x,y=chart,side,.523,.277
  local n=0
  for _,r in ipairs(AT.FindTownServices("profession","Engineering")) do
   if r.id==8736 then
    assert(r.map==1446 and r.x==x and r.y==y and not r.classicReference)
    n=n+1
   end
  end
  assert(n==1,"Buzzek Bracketswing missing from Nearby Engineering")
  local best=AT.FindClosestTownService("profession","Engineering")
  assert(best and best.id==8736 and AT.TrackTownService(best))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==1446 and pin.x==x and pin.y==y)
  AT.UntrackTownService(false)
  for _,group in ipairs({"Herbalism","Alchemy"}) do
   for _,r in ipairs(AT.FindTownServices("profession",group)) do assert(r.id~=8736) end
  end
 end
end



map,faction,x,y=1446,"Horde",.511,.2805;now=now+20
assert(AT.FindClosestTownService("profession","Mining").id==8128)
print("Gadgetzan: neutral exact Engineering waypoint, Mining preserved")
