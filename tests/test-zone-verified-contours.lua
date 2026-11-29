-- Actual quest and user-pin callers, both factions, using exact 71139 outdoor chart projections.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local chart,w,x,y,side,t,pin,goal,row
local function V(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=V
local function p(X,Y)return {map=chart,x=(row[6]-Y)/(row[6]-row[4]),y=(row[5]-X)/(row[5]-row[3])}end
C_Map={GetBestMapForUnit=function()return chart end,GetMapInfo=function()return {mapType=3}end,
 GetWorldPosFromMapPos=function(m,P)if m==chart then local a,b=P:GetXY();return w,V(row[5]-(row[5]-row[3])*b,row[6]-(row[6]-row[4])*a)end end,
 GetMapPosFromWorldPos=function(world,P,m)if world==w and (m==chart or not m) then local X,Y=P:GetXY();local Q=p(X,Y);return chart,V(Q.x,Q.y)end end,
 GetPlayerMapPosition=function()local P=p(x,y);return V(P.x,P.y)end,
 GetUserWaypoint=function()if pin then return {uiMapID=pin.map,position=V(pin.x,pin.y)} end end}
function GetTime()return t end
function GetBuildInfo()return "1.60.1","71139"end
function UnitFactionGroup()return side end
function UnitPosition()return x,y,0,w end
function AT.GetQuestNavigationID()return 999 end
function AT.IsQuestTurnInNavigation()return false end
function AT.GetFocusedQuestRouteTargets()return 999,{goal}end
local q={}
C_Timer={After=function(_,f)q[#q+1]=f end}
for _,f in ipairs({"NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","Walking"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local rows=dofile("tests/zone-contour-fixtures.lua")
assert(#rows==38)
t=0
for _,fixture in ipairs(rows)do
 row=fixture;chart,w,x,y=row[1],row[2],row[7],row[8]
 local from,to=p(x,y),p(row[9],row[10]);goal=to
 for _,s in ipairs({"Alliance","Horde"})do
  side=s;pin=side=="Alliance" and to or nil;t=t+60;AT.CancelQuestWalking()
  local nav=AT.GetWalkingNavigationID();local width,height=row[6]-row[4],row[5]-row[3]
  AT.GetFocusedQuestWalkingPath(nav,from,width,height)
  local i=1;while q[i]do assert(i<850,"bounded frame queue");q[i]();i=i+1 end;q={}
  local route,where,reason=AT.GetFocusedQuestWalkingPath(nav,from,width,height)
  assert(route and where and reason=="routed",chart..":"..tostring(reason))
  assert(route.yards<=row[11]-23 and route.yards<=row[12]+.02,chart..":"..route.yards..">"..row[12])
  local a=from;for _,b in ipairs(route.waypoints)do assert(AT.IsFactionWalkSegmentSafe(a,b),"unsafe contour");a=b end
  assert(AT.IsFactionWalkSegmentSafe(a,to))
 end
end
print("PASS all 38 surveyed contours through real quest/pin callers for both factions (76 paths)")
