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
local root=os.getenv("NQT_SERVICE_ROOT") or "NQT"
local data=os.getenv("NQT_SERVICE_DATA")
for _,f in ipairs({"QuestMobData","ForeverTownPins","NQTDB","LevelGuideGivers","TownServices"}) do
 assert(loadfile(f=="ForeverTownPins" and data or root.."/"..f..".lua"))("NQT",AT)
end




for _,d in ipairs({{252479,"Blacksmithing",.654,.802},{252388,"Mining",.654,.805}}) do
 for _,side in ipairs({"Alliance","Horde"}) do
  for _,chart in ipairs({2521,99001}) do
   now=now+20;map,faction,x,y=chart,side,d[3],d[4]
   local n=0
   for _,r in ipairs(AT.FindTownServices("profession",d[2])) do
    if r.id==d[1] then
     assert(r.map==2521 and r.x==x and r.y==y and not r.classicReference)
     n=n+1
    end
   end
   assert(n==1,"missing Valanaar service "..d[2])
   local r=AT.FindClosestTownService("profession",d[2])
   assert(r and r.id==d[1] and AT.TrackTownService(r))
   local p=AT.GetTownServiceWaypoint()
   assert(p and p.map==2521 and p.x==x and p.y==y)
   AT.UntrackTownService(false)
   for _,alt in ipairs(AT.FindTownServices("profession","Engineering")) do assert(alt.id~=d[1]) end
  end
 end
end
x,y=.579,.755;now=now+20
assert(AT.FindClosestTownService("profession","Herbalism").id==254345)
print("Valanaar: Blacksmithing and Mining confirmed; exact pins for both factions, Herbalism retained")
