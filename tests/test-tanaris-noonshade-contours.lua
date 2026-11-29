-- Actual quest 4787 and user-waypoint walking entries, with the independent
-- Tanaris 1.60.1.71139 chart. Origins bracket the screenshot's 355yd beacon;
-- no exact player coordinate is asserted.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local map,W,now,posX,posY=1446,1,0,0,0
local target,side,pin=nil,"Alliance",nil
local function vector(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=vector
local function world(u,v)return -5875-4600*v,-218.74998474121-6899.99952697759*u end
local function normal(x,y)return (-218.74998474121-y)/6899.99952697759,(-5875-x)/4600 end
local function pp(x,y)local a,b=normal(x,y);return {map=map,x=a,y=b}end
C_Map={
 GetWorldPosFromMapPos=function(m,p)if m==map then return W,vector(world(p:GetXY()))end end,
 GetMapPosFromWorldPos=function(w,p,m)if w==W and (not m or m==map)then return map,vector(normal(p:GetXY()))end end,
 GetBestMapForUnit=function()return map end,GetPlayerMapPosition=function()return vector(normal(posX,posY))end,
 GetMapInfo=function(m)if m==map then return {mapType=3,parentMapID=1414} end end,
 GetUserWaypoint=function()if pin then return {uiMapID=map,position=vector(pin.x,pin.y)}end end
}
function GetBuildInfo()return "1.60.1","71139"end
function GetTime()return now end
function UnitFactionGroup()return side end
function UnitPosition()return posX,posY,0,W end
function AT.IsQuestTurnInNavigation(q)return q==4787 end
function AT.GetQuestNavigationID()return 4787 end
function AT.GetFocusedQuestRouteTargets()return 4787,{target}end
local queue={}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
for _,f in ipairs({"NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1",
 "NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","Walking"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end

local width,height=6899.99952697759,4600
local tx,ty=world(.6691,.224)
target=pp(tx,ty)
local yaw=24*math.pi/180
local function walk(s,usePin,heading,radius)
 local angle=heading and heading*math.pi/180 or yaw
 radius=radius or 355
 AT.CancelQuestWalking()
 side,pin,posX,posY,now=s,usePin and target or nil,tx-radius*math.sin(angle),ty+radius*math.cos(angle),now+8
 local from=pp(posX,posY)
 local nav=AT.GetWalkingNavigationID()
 AT.GetFocusedQuestWalkingPath(nav,from,width,height)
 local n=1;while queue[n] and n<=32 do queue[n]();n=n+1 end
 assert(not queue[n],"unexpected routing work for local area")
 queue={}
 local path,selected,status=AT.GetFocusedQuestWalkingPath(nav,from,width,height)
 if path then
  assert(status=="routed" and selected.x==target.x and selected.y==target.y,"route replaced its destination")
  local previous,dev=nil,0
  for j,p in ipairs(path.waypoints)do
   if previous then assert(AT.IsFactionWalkSegmentSafe(previous,p),"unsafe leg") end
   local x,y=world(p.x,p.y)
   dev=math.max(dev,math.abs((x-posX)*(ty-posY)-(y-posY)*(tx-posX))/radius)
   assert(j==1 and path.cumulativeYards[1]==0 or path.cumulativeYards[j]>path.cumulativeYards[j-1],"invalid geometry cost")
   previous=p
  end
  assert(path.yards==path.cumulativeYards[#path.waypoints],"cost discontinuity")
  local step=path.waypoints[2]
  posX,posY=world(step.x,step.y);now=now+.5
  assert(AT.GetFocusedQuestWalkingPath(nav,step,width,height)==path and #queue==0,"path did not stay locked")
  return path,dev
 end
 return nil,status
end

for _,faction in ipairs({"Alliance","Horde"})do
 for _,waypoint in ipairs({false,true})do
  local path,bow=walk(faction,waypoint)
  assert(path and path.yards>355 and path.yards<357 and bow<17,"Noonshade sand shortcut did not replace long bend")
  local alt,d=walk(faction,waypoint,12)
  assert(alt and alt.yards>356 and alt.yards<358 and d<29,"adjacent origin lost Noonshade improvement")
 end
end
local water,status=walk("Horde",false,0)
assert(not water and status~="routed","missing coastal origin got a guessed path")

-- Certificate applies only to the exact baked data. Incompatible
-- contour data must recover the original signed walk (same endpoint).
local region=AT.NQTDB.LocalDryContours[W]
local original=region.build
region.build="71138"
local old,oldBow=walk("Horde",false)
assert(old and old.yards>377 and old.yards<379 and oldBow>74,"mismatched proof unexpectedly changed graph")
region.build=original

-- A hostile polygon through the interior of a generated shortcut must
-- be honored on every contour leg, not only at snapshot endpoints.
local approved=assert(walk("Alliance",false))
local mid=approved.waypoints[math.floor(#approved.waypoints/2)]
local x,y=world(mid.x,mid.y)
AT.NQTDB.FactionSettlementHazards={[W]={{1,x-.35,y-.35,x+.35,y+.35,"regression barrier"}}}
local friendly=assert(walk("Alliance",false))
assert(math.abs(friendly.yards-approved.yards)<.001,"friendly ground was blocked")
local guarded=assert(walk("Horde",false))
assert(guarded.yards>friendly.yards+.001,"hostile contour reused")
local hidden=assert(walk(nil,false))
assert(hidden.yards>friendly.yards+.001,"unknown faction contour reused")
print("Noonshade checks: turn-ins and pins, both factions, neighboring origins, unsupported ground, build mismatch, friendly/hostile/unknown, retained path")

