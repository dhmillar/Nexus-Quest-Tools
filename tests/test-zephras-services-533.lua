local AT={db={enabled=true}}
local map,faction,x,y=2521,"Alliance",.145,.426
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


local function listed(role,id)
 local result
 for _,r in ipairs(AT.FindTownServices(role))do if r.id==id then assert(not result);result=r end end
 return result
end
for _,side in ipairs({"Horde","Alliance"}) do
 for _,q in ipairs({{257036,"bank",.577,.771},{265756,"stable",.5381,.8132}})do
  for _,m in ipairs({2521,99001})do
   map,faction,x,y=m,side,q[3],q[4]
   local r=assert(listed(q[2],q[1]),"missing new exact role "..q[1])
   assert(r.map==2521 and r.x==x and r.y==y and not r.classicReference)
   local near=AT.FindClosestTownService(q[2])
   assert(near and near.id==q[1] and AT.TrackTownService(near))
   local w=AT.GetTownServiceWaypoint()
   assert(w and w.map==2521 and w.x==x and w.y==y)
   AT.UntrackTownService(false)
  end
 end
 map,x,y=2521,.5381,.8132
 for _,r in ipairs({"repair","riding","vendor"})do assert(listed(r,265756),"Genn lost role "..r)end
 map,x,y=2521,.5785,.771
 assert(listed("auction",257037),"Existing Zephras auctioneer lost")
end
print("Zephras bank and stable: Horde/Alliance, Nearby and Search All, parent chart, waypoint, existing roles retained")
