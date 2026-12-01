-- Feed the TSV emitted by audit-nqtdb-route-legs.cjs to the actual Lua planner.
-- This injects recorded endpoint/world coords via simulated chart APIs. It cannot
-- certify live UI map loading, player position disclosure, height, or quest eligibility.
local probes=[=[
518	outbound	connected	0	1424	-39.5	-933.1	1416	573.7	-446.9
518	return	connected	0	1416	573.7	-446.9	1424	-38.7	-935.7
676	outbound	connected	0	1424	-19.4	-915	1417	-1097	-2004.8
1069	outbound	connected	1	1413	-932.7	-3694.9	1442	1596	774.8
1069	return	connected	1	1442	1596	774.8	1413	-932	-3696.9
4061	outbound	connected	0	1418	-6685.6	-2156.2	1428	-7689.9	-2106.7
4061	return	connected	0	1428	-7689.9	-2106.7	1418	-6685.6	-2156.2
6548	outbound	connected	1	1413	-262	-942.3	1442	17.3	-797.9
6548	return	connected	1	1442	17.3	-797.9	1413	-262	-942.3
6629	outbound	connected	1	1413	-262	-942.3	1442	164.3	-573.1
6629	return	connected	1	1442	164.3	-573.1	1413	-262	-942.3
]=]
local first=tonumber(os.getenv("NQT_ROUTE_START")) or 1
local last=tonumber(os.getenv("NQT_ROUTE_END")) or math.huge
local delay=tonumber(os.getenv("NQT_ROUTE_MIN_YARDS")) or 0
local cap=tonumber(os.getenv("NQT_ROUTE_MAX_YARDS")) or math.huge
local AT={NQTDB={},db={}}
local sx,sy,fromMap,goalMap,world,quest,leg,goal
local function vec(a,b)return {GetXY=function()return a,b end}end
local function norm(x,y)return .5+(x-sx)/80000,.5+(y-sy)/80000 end
CreateVector2D=vec
C_Map={
 GetWorldPosFromMapPos=function(m,p)
  if m~=fromMap and m~=goalMap then return end
  local u,v=p:GetXY();return world,vec(sx+(u-.5)*80000,sy+(v-.5)*80000)
 end,
 GetMapPosFromWorldPos=function(w,p,hint)
  if w~=world then return end
  local x,y=p:GetXY();return hint or fromMap,vec(norm(x,y))
 end,
 GetMapInfo=function()return {mapType=3}end,GetBestMapForUnit=function()return fromMap end,
}
function UnitPosition()return sx,sy,0,world end
function GetBuildInfo()return "1.60.1","71139"end
local now=0
function GetTime()return now end
local q={}
C_Timer={After=function(_,fn)q[#q+1]=fn end}
function AT.GetQuestNavigationID()return quest end
function AT.GetFocusedQuestRouteTargets()return quest,{goal}end
function AT.IsQuestTurnInNavigation()return leg=="return"end
for _,s in ipairs({"NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","Walking"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local n,runs,ok,bad,pending=0,0,0,0,0
for ln in probes:gmatch("[^\r\n]+")do
 if not ln:find("^quest") then
  n=n+1
  local a={};for v in ln:gmatch("[^\t\r\n]+")do a[#a+1]=v end
  assert(#a==10)
  quest,leg,world,fromMap,sx,sy,goalMap=tonumber(a[1]),a[2],tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),tonumber(a[7]),tonumber(a[8])
  local tx,ty=tonumber(a[9]),tonumber(a[10])
  local d=((sx-tx)^2+(sy-ty)^2)^.5
  if n>=first and n<=last and d>=delay and d<=cap then
   AT.CancelQuestWalking();now=now+40
   local gx,gy=norm(tx,ty);goal={map=goalMap,x=gx,y=gy}
   local from={map=fromMap,x=.5,y=.5}
   local function drive()return AT.GetFocusedQuestWalkingPath(quest,from,80000,80000)end
   drive()
   local count=0
   while #q>0 do count=count+1;assert(count<20000,"callback safety limit");table.remove(q,1)()end
   local path,pin,status=drive()
   if path then
    assert(pin==goal and path.waypoints and #path.waypoints>=1 and not path.nearbyApproach)
    assert(path.cumulativeYards and math.abs(path.cumulativeYards[#path.waypoints]-path.yards)<.001)
    ok=ok+1 -- Runtime can deliberately restore an audited crossing.
   elseif a[3]=="connected" then bad=bad+1 else pending=pending+1 end
   runs=runs+1
  end
 end
end
assert(runs==11 and ok==11 and bad==0 and pending==0, 'cross-chart handoff regression')
print(("PASS completed %d leg probes: %d exact walks, %d topologically connected but unresolved, %d disconnected controls rejected."):format(runs,ok,bad,pending))

