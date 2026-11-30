local AT={db={enabled=true}}
local map,faction,x,y=1420,"Alliance",.145,.426
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Bandarion Keep",parentMapID=1420} end
  return {mapType=3,name=id==1420 and "Tirisfal Glades" or "Test chart "..id}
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


for _,mapID in ipairs({1420,99001}) do
 map,x,y,faction=mapID,.202,.4655,"Horde"
 local seen={}
 for _,r in ipairs(AT.FindTownServices("stable"))do
  assert(not seen[r.id]);seen[r.id]=r
 end
 local r=assert(seen[259190],"Bandarion stable absent in Nearby Services")
 assert(r.role=="stable" and r.map==1420 and r.x==.202 and r.y==.4655 and not r.classicReference)
 local nearest=AT.FindClosestTownService("stable")
 assert(nearest and nearest.id==259190,"Search All did not choose exact stable")
 assert(AT.TrackTownService(nearest))
 local w=AT.GetTownServiceWaypoint()
 assert(w and w.x==.202 and w.y==.4655 and w.map==1420)
 AT.UntrackTownService(false)
 faction="Alliance"
 for _,e in ipairs(AT.FindTownServices("stable"))do assert(e.id~=259190)end
 nearest=AT.FindClosestTownService("stable")
 assert(not nearest or nearest.id~=259190)
end
-- A stable-related title is not proof that a hostile or lootable creature runs a stable.
map,x,y,faction=2548,.582,.449,"Horde"
for _,e in ipairs(AT.FindTownServices("stable"))do assert(e.id~=256673 and e.id~=256410)end
print("Bandarion Keep stable: exact Horde Nearby Services, Search All, child chart, waypoint and hostile-name exclusion")
