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

for _,d in ipairs({{2388,"food",.627,.1906},{10057,"stable",.623,.197}}) do
 for _,chart in ipairs({1424,99001}) do
  now=now+20;map,faction,x,y=chart,"Horde",d[3],d[4]
  local n=0
  for _,r in ipairs(AT.FindTownServices(d[2])) do
   if r.id==d[1] then
    assert(r.map==1424 and r.x==x and r.y==y and not r.classicReference,"wrong Tarren Mill chart")
    n=n+1
   end
  end
  assert(n==1,"missing verified Tarren Mill service "..d[1])
  local r=AT.FindClosestTownService(d[2])
  assert(r and r.id==d[1] and AT.TrackTownService(r))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==1424 and pin.x==x and pin.y==y)
  AT.UntrackTownService(false)
  faction="Alliance";now=now+20
  for _,r2 in ipairs(AT.FindTownServices(d[2])) do assert(r2.id~=d[1]) end
  local nearest=AT.FindClosestTownService(d[2]);assert(not nearest or nearest.id~=d[1])
 end
end
faction="Horde";map=1424;x,y=.627,.1906;now=now+20
assert(AT.FindClosestTownService("innkeeper").id==2388)
x,y=.6365,.2085;now=now+20
assert(AT.FindClosestTownService("profession","Tailoring").id==2399)
print("Tarren Mill: same-chart stable and food, exact pins and faction exclusion; existing inn and tailor preserved")
