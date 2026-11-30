local AT={db={enabled=true}}
local map,faction,x,y=1424,"Alliance",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Tarren Mill",parentMapID=1424} end
  return {mapType=3,name=id==1424 and "Hillsbrad Foothills" or "Test chart "..id}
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

for _,side in ipairs({"Horde"}) do
 for _,chart in ipairs({1424,99001}) do
  now=now+20
  map,faction,x,y=chart,side,.617,.195
  local n=0
  for _,r in ipairs(AT.FindTownServices("profession","Herbalism")) do
   if r.id==2390 then
    assert(r.map==1424 and r.x==x and r.y==y and not r.classicReference)
    n=n+1
   end
  end
  assert(n==1,"Aranae missing from Nearby Herbalism")
  local best=AT.FindClosestTownService("profession","Herbalism")
  assert(best and best.id==2390 and AT.TrackTownService(best))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==1424 and pin.x==x and pin.y==y)
  AT.UntrackTownService(false)
  for _,group in ipairs({"Alchemy","Engineering"}) do
   for _,r in ipairs(AT.FindTownServices("profession",group)) do assert(r.id~=2390) end
  end
 end
end

map,faction,x,y=1424,"Alliance",.617,.195; now=now+20
local nearest=AT.FindClosestTownService("profession","Herbalism")
assert(not nearest or nearest.id~=2390,"Horde trainer leaked to Alliance Search All")
for _,r in ipairs(AT.FindTownServices("profession","Herbalism")) do
 assert(r.id~=2390,"Horde trainer leaked to Alliance Nearby")
end

map,faction,x,y=1424,"Horde",.6365,.2085; now=now+20
assert(AT.FindClosestTownService("profession","Tailoring").id==2399,"Known Horde tailor Daryl Stack must be retained")
print("Tarren Mill: canonical Hillsbrad herbalism waypoint; opposing faction excluded; tailoring retained")

