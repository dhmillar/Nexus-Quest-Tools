local AT={db={enabled=true}}
local map,faction,x,y=1445,"Horde",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Theramore Isle",parentMapID=1445} end
  return {mapType=3,name=id==1445 and "Dustwallow Marsh" or "Test chart "..id}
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



for _,side in ipairs({"Alliance"}) do
 for _,chart in ipairs({1445,99001}) do
  now=now+20
  map,faction,x,y=chart,side,.64,.475
  local n=0
  for _,r in ipairs(AT.FindTownServices("profession","Herbalism")) do
   if r.id==4898 then
    assert(r.map==1445 and r.x==x and r.y==y and not r.classicReference)
    n=n+1
   end
  end
  assert(n==1,"Brant missing from Nearby Herbalism")
  local best=AT.FindClosestTownService("profession","Herbalism")
  assert(best and best.id==4898 and AT.TrackTownService(best))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==1445 and pin.x==x and pin.y==y)
  AT.UntrackTownService(false)
  for _,group in ipairs({"Alchemy","Engineering"}) do
   for _,r in ipairs(AT.FindTownServices("profession",group)) do assert(r.id~=4898) end
  end
 end
end

map,faction,x,y=1445,"Horde",.64,.475;now=now+20
local nearest=AT.FindClosestTownService("profession","Herbalism")
assert(not nearest or nearest.id~=4898)
for _,r in ipairs(AT.FindTownServices("profession","Herbalism"))do assert(r.id~=4898)end
faction,x,y="Alliance",.674,.474;now=now+20
assert(AT.FindClosestTownService("class","Paladin").id==8140)
print("Theramore: exact Alliance Herbalism waypoint, excludes Horde, Paladin listing retained")
