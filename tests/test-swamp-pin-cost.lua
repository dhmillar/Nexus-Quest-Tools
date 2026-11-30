-- Actual quest and user-pin callers, both factions, using exact 71139 outdoor chart projections.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local chart,w,x,y,side,t,pin,goal,row,build
local function V(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=V
local function p(X,Y)return {map=chart,x=(row[6]-Y)/(row[6]-row[4]),y=(row[5]-X)/(row[5]-row[3])}end
C_Map={GetBestMapForUnit=function()return chart end,GetMapInfo=function()return {mapType=3}end,
 GetWorldPosFromMapPos=function(m,P)if m==chart then local a,b=P:GetXY();return w,V(row[5]-(row[5]-row[3])*b,row[6]-(row[6]-row[4])*a)end end,
 GetMapPosFromWorldPos=function(world,P,m)if world==w and (m==chart or not m) then local X,Y=P:GetXY();local Q=p(X,Y);return chart,V(Q.x,Q.y)end end,
 GetPlayerMapPosition=function()local P=p(x,y);return V(P.x,P.y)end,
 GetUserWaypoint=function()if pin then return {uiMapID=pin.map,position=V(pin.x,pin.y)} end end}
function GetTime()return t end
function GetBuildInfo()return "1.60.1",build end
function UnitFactionGroup()return side end
function UnitPosition()return x,y,0,w end
function AT.GetQuestNavigationID()return 999 end
function AT.IsQuestTurnInNavigation()return false end
function AT.GetFocusedQuestRouteTargets()return 999,goal end
local q={}
C_Timer={After=function(_,f)q[#q+1]=f end}
for _,f in ipairs({"NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","Walking"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local rows=dofile("tests/component-bridge-fixtures.lua")
assert(#rows==7,"the connector fixture inventory changed")
build="71139";t=0
local function pathFor(f,sideArg,pinMode,reverse,extraGoal)
 row=f;chart,w=row[1],row[2]
 local fromX,fromY,toX,toY=f[7],f[8],f[9],f[10]
 if reverse then fromX,fromY,toX,toY=toX,toY,fromX,fromY end
 x,y=fromX,fromY
 local from,to=p(x,y),p(toX,toY)
 goal=extraGoal and {extraGoal,to} or {to}
 side,pin,t=sideArg,pinMode and to or nil,t+60
 AT.CancelQuestWalking()
 local nav=AT.GetWalkingNavigationID()
 local width,height=f[6]-f[4],f[5]-f[3]
 AT.GetFocusedQuestWalkingPath(nav,from,width,height)
 local i=1
 while q[i] do assert(i<=25,"a known local connector shouldn't burn many frames");q[i]();i=i+1 end
 q={}
 local route,finish,reason=AT.GetFocusedQuestWalkingPath(nav,from,width,height)
 if route then
  assert(reason=="routed" and finish and finish.x==to.x and finish.y==to.y,"incorrect active route destination")
  local a=from
  for j,b in ipairs(route.waypoints)do
   assert(AT.IsFactionWalkSegmentSafe(a,b),"unsafe connector");a=b
   assert(j==1 or route.cumulativeYards[j]>route.cumulativeYards[j-1],"invalid elapsed path distance")
  end
  assert(AT.IsFactionWalkSegmentSafe(a,to),"unsafe finish")
  assert(route.cumulativeYards[1]==0 and route.cumulativeYards[#route.waypoints]==route.yards)
  return route
 end
 return nil,reason
end

for _,f in ipairs({rows[2],rows[6]})do
 for _,side in ipairs({"Alliance","Horde"}) do
  for _,reverse in ipairs({false,true}) do
   local quest=assert(pathFor(f,side,false,reverse))
   local pin=assert(pathFor(f,side,true,reverse))
   local proof=AT.NQTDB.MapPinDryLinks
   AT.NQTDB.MapPinDryLinks=nil
   local unforced=assert(pathFor(f,side,true,reverse))
   AT.NQTDB.MapPinDryLinks=proof
   local staleRoute
   local contours=AT.NQTDB.LocalDryContours
   AT.NQTDB.LocalDryContours=nil
   staleRoute=pathFor(f,side,true,reverse)
   AT.NQTDB.LocalDryContours=contours
   assert(math.abs(unforced.yards-quest.yards)<=.015 and math.abs(pin.yards-unforced.yards)<=.015)
   print("pin proof precedence",f[1],f[7],side,reverse,"quest",quest.yards,"native",pin.yards,"native without overlay",unforced.yards,"native with only separate overlay",staleRoute and staleRoute.yards)
   assert(staleRoute and staleRoute.yards>pin.yards)
  end
 end
end

-- The exact preference must not affect a nearby but different native pin,
-- even if both projections happen to be in the same coarse cells.
local orig=rows[6]
local shifted={unpack(orig)}
shifted[9]=shifted[9]+.28
local moved=assert(pathFor(shifted,"Alliance",true,false))
assert(moved.yards>300,"non-witnessed endpoint borrowed exact preference")
-- Current faction hazards must still veto any crossed segment; pathFor
-- already checks each actual emitted segment and exact destination.
local h=AT.NQTDB.FactionSettlementHazards
local copy={};for k,v in pairs(h)do copy[k]=v end
copy[0]={};for i,v in ipairs(h[0])do copy[0][i]=v end
local cx,cy=orig[12],orig[13]
copy[0][#copy[0]+1]={1,cx-.6,cy-.6,cx+.6,cy+.6,"QA proof only"}
AT.NQTDB.FactionSettlementHazards=copy
local blocked,why=pathFor(orig,"Horde",true,false)
assert((blocked and blocked.yards>100) or why=="hostile_settlement" or why=="unreachable")
AT.NQTDB.FactionSettlementHazards=h
print("PASS independent negative controls: nearby pin uses prior detour, hostile corridor cannot be crossed")
local nativePosition=UnitPosition
function UnitPosition() local a,b,_,d=nativePosition();return a,b,1234,d end
local wrongFloor=pathFor(orig,"Alliance",true,false)
assert(not wrongFloor,"impossible live origin height borrowed outdoor proof")
UnitPosition=nativePosition
build="71037"
local wrongBuild=pathFor(orig,"Alliance",true,false)
assert(not wrongBuild,"foreign build used exact Swamp proof")
build="71139"
print("PASS wrong live origin height and foreign build")
