local AT={db={enabled=true}}
local map,faction,x,y=2482,"Alliance",.145,.426
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
local instance=false;function IsInInstance()return instance end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Elderwild",parentMapID=2482} end
  return {mapType=3,name=id==2482 and "Mount Hyjal" or "Test chart "..id}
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


for _,q in ipairs({
 {258380,"innkeeper",.156,.504},
 {265866,"repair",.156,.506},
})do
 for _,m in ipairs({2482,99001})do
  map,x,y,faction=m,q[3],q[4],"Alliance"
  local matched=0
  for _,r in ipairs(AT.FindTownServices(q[2]))do
   if r.id==q[1] then
    matched=matched+1
    assert(r.map==2482 and r.x==x and r.y==y and not r.classicReference)
   end
  end
  assert(matched==1,"missing exact Elderwild service "..q[1])
  local nearest=AT.FindClosestTownService(q[2])
  assert(nearest and nearest.id==q[1] and AT.TrackTownService(nearest))
  local w=AT.GetTownServiceWaypoint()
  assert(w and w.map==2482 and w.x==x and w.y==y)
  AT.UntrackTownService(false)
  faction="Horde"
  for _,r in ipairs(AT.FindTownServices(q[2]))do assert(r.id~=q[1],"opposing faction service leaked")end
  nearest=AT.FindClosestTownService(q[2])
  assert(not nearest or nearest.id~=q[1],"opposing faction search leaked")
  instance=true
  assert(not AT.FindClosestTownService(q[2]),"instance gave outdoor manual search")
  instance=false
 end
end
map,x,y,faction=2482,.1305,.5288,"Horde"
assert(AT.FindClosestTownService("innkeeper").id==244512)
map,x,y=2482,.1369,.5261
assert(AT.FindClosestTownService("repair").id==265883)
map,x,y=2482,.7089,.5149
assert(AT.FindClosestTownService("innkeeper").id==243815)
print("Elderwild inn and repairs: Nearby, Search All, child chart, original Horde/neutral services, no cross-faction/instance leakage")
