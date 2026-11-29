-- The outdoor player and map API are simulated with the exact Forever zone chart.
-- This is real NQT quest/waypoint/navigation code on the packaged terrain/contours.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local x,y,quest,points,pin,t,goq,build,swim=0,0,900002,nil,nil,0,900002,"71139",false
local map,left,bottom,width,height=1445,-5533.3330078125,-6225,3500,5250
local function v(a,b)return {GetXY=function()return a,b end}end
local function p(a,b)return {map=map,x=(left+width-a)/width,y=(bottom+height-b)/height}end
local function pos(a,b)return left+width*(1-a),bottom+height*(1-b)end
CreateVector2D=v
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function()return {mapType=3,parentMapID=1414}end,
 GetMapWorldSize=function()return height,width end,
 GetPlayerMapPosition=function()local P=p(x,y);return v(P.x,P.y)end,
 GetWorldPosFromMapPos=function(m,P)if m~=map then return end local u,vv=P:GetXY();return 1,v(pos(u,vv))end,
 GetMapPosFromWorldPos=function(w,P,m)if w~=1 or m~=map then return end local a,b=P:GetXY();local P=p(a,b);return map,v(P.x,P.y)end,
 GetUserWaypoint=function()if pin then return {uiMapID=map,position=v(pin.x,pin.y)}end end,
}
function GetBuildInfo()return "1.60.1",build end
function GetTime()return t end
function UnitPosition()return x,y,0,1 end
function UnitFactionGroup()return "Alliance" end
function IsSwimming()return swim end
local queue={}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
local function drain()local i=1;while queue[i]do assert(i<700,"callback cap");queue[i]();i=i+1 end;queue={} end
function AT.GetQuestNavigationID()return goq,"test"end
function AT.IsQuestTurnInNavigation()return false end
function AT.GetFocusedQuestRouteTargets()return goq,points end
for _,n in ipairs({"NQTDB","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","Walking"})do
 assert(loadfile("NQT/"..n..".lua"))("NQT",AT)
end
for i=1,8 do
 local goal=assert(AT.NQTDB.LocalDryContours[1].rows[i])
 local tab={84.5261,131.2248,145.2591,127.3710,139.7815,142.9260,113.7241,97.2365}
 for reverse=0,1 do
  local a=(reverse==1 and 3 or 1);local b=(reverse==1 and 1 or 3);local step=1600/3/67
  x,y=(goal[a]+.5)*step,(goal[a+1]+.5)*step
  local from,to=p(x,y),p((goal[b]+.5)*step,(goal[b+1]+.5)*step)
  t=t+40;AT.CancelQuestWalking();points={to};pin=reverse==1 and to or nil
  local q=AT.GetWalkingNavigationID();assert(q==(reverse==1 and -1 or goq))
  AT.GetFocusedQuestWalkingPath(q,from,height,width);drain()
  local r,where,status=AT.GetFocusedQuestWalkingPath(q,from,height,width)
  assert(r and where and status=="routed",i..":"..tostring(status))
  assert(math.abs(r.yards-tab[i])<.005 and #r.waypoints>=#goal[5],"missing fine physical turns")
  local sum=0;for n=2,#r.waypoints do
    local a,b=pos(r.waypoints[n-1].x,r.waypoints[n-1].y)
    local A,B=pos(r.waypoints[n].x,r.waypoints[n].y)
    sum=sum+math.sqrt((A-a)^2+(B-b)^2)
    assert(r.cumulativeYards[n]>=r.cumulativeYards[n-1])
  end
  assert(math.abs(sum-r.yards)<.001,"cost diverged from actual polyline")
 end
end
local openWater=p(-3400,-5900)
x,y=-3400,-5900;assert(not AT.GetBundledWalkingAPI(openWater),"no open water starts introduced")
x,y=-3952.2388059701,-3307.4626865672
swim=true;assert(not AT.GetBundledWalkingAPI(p(x,y)),"do not route while swimming")
swim=false;build="71037";local route,why
local api=AT.GetBundledWalkingAPI(p(x,y));assert(api)
api.WalkPath(nil,p(x,y),p(-3888.5572139303,-3387.0646766169),function(r,e)route,why=r,e end);drain()
assert(route and route.yards>1500,"never select 71139 contours for a different build")
print("PASS 16 production quest/waypoint replays both directions with real fine geometry; open water and other client builds untouched")
