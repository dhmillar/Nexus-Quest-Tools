local AT={db={enabled=true}}
local map,faction,x,y=1437,"Horde",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Menethil Harbor",parentMapID=1437} end
  return {mapType=3,name=id==1437 and "Wetlands" or "Test chart "..id}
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

for _,d in ipairs({{1461,"ammunition",.114,.5947},{1462,"ammunition",.1107,.5838},{1459,"ammunition",.1127,.5843}}) do
 for _,chart in ipairs({1437,99001}) do
  now=now+20;map,faction,x,y=chart,"Alliance",d[3],d[4]
  local n=0
  for _,r in ipairs(AT.FindTownServices(d[2])) do
   if r.id==d[1] then
    assert(r.map==1437 and r.x==x and r.y==y and not r.classicReference,"wrong Menethil Harbor chart")
    n=n+1
   end
  end
  assert(n==1,"missing verified Menethil Harbor service "..d[1])
  local r=AT.FindClosestTownService(d[2])
  assert(r and r.id==d[1] and AT.TrackTownService(r))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==1437 and pin.x==x and pin.y==y)
  AT.UntrackTownService(false)
  faction="Horde";now=now+20
  for _,r2 in ipairs(AT.FindTownServices(d[2])) do assert(r2.id~=d[1]) end
  local nearest=AT.FindClosestTownService(d[2]);assert(not nearest or nearest.id~=d[1])
 end
end

faction="Alliance";map=1437;x,y=.1065,.6089;now=now+20
assert(AT.FindClosestTownService("innkeeper").id==1464)
x,y=.0946,.5961;now=now+20
assert(AT.FindClosestTownService("flight").id==1571)
print("Menethil Harbor: all three ammunition vendors, both faction checks, inn and flight retained")
