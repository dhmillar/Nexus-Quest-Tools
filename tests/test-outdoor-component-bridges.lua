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
for _,f in ipairs(rows) do
 for _,s in ipairs({"Alliance","Horde"})do
  for _,pinMode in ipairs({false,true})do
   for _,reverse in ipairs({false,true})do
    local good=assert(pathFor(f,s,pinMode,reverse))
    assert(good.yards<=f[11]+.015,("far route in map %s: %.3f"):format(f[1],good.yards))
   end
  end
 end
end

-- Force the simultaneous-objective API with a valid but unrelated far goal.
-- Earlier filtering discarded the legitimate nearby goal on the other coarse
-- component; a remote/duplicate POI must not disable the local bridge.
local f=rows[2]
local api
local far={map=f[1],x=.98,y=.98}
pathFor(f,"Alliance",false,false,far)
local source,target=p(f[7],f[8]),p(f[9],f[10])
api=assert(AT.GetBundledWalkingAPI(source))
local results
assert(api:EstimateWalks(source,{target},function(costs)results=costs end))
local i=1;while q[i] do assert(i<26);q[i]();i=i+1 end;q={}
assert(results and type(results[1])=="number" and results[1]<=f[11]+.015,"unreachable estimate despite certified link")

build="71037"
local old,why=pathFor(f,"Alliance",false)
assert(not old and why=="unreachable","cross-build contour use")
build="71139"

-- Invalidate the exact signed source component of all stored bridges.
for _,g in pairs(AT.NQTDB.LocalDryContours)do
 for _,r in ipairs(g.rows)do
  if r[7] then r[9]=r[7][1];r[7][1]=999999 end
 end
end
local pinProof=AT.NQTDB.MapPinDryLinks
AT.NQTDB.MapPinDryLinks=nil -- isolate this mutated certificate from the independent pin proof
old,why=pathFor(f,"Alliance",true)
AT.NQTDB.MapPinDryLinks=pinProof
assert(not old and why=="unreachable","stale bridge certificate opened a component")
for _,g in pairs(AT.NQTDB.LocalDryContours)do
 for _,r in ipairs(g.rows)do
  if r[7] then r[7][1]=r[9];r[9]=nil end
 end
end

-- Path endpoints stay outside this synthetic hostile region; the actual
-- verified corridor geometry itself crosses it. Alliance can still walk.
local mx,my=f[12],f[13]
AT.NQTDB.FactionSettlementHazards={[0]={{1,mx-.4,my-.4,mx+.4,my+.4,"test-only guard"}}}
local safe=assert(pathFor(f,"Alliance",false))
assert(safe.yards<=f[11]+.015)
local hostile,hWhy=pathFor(f,"Horde",false)
assert((hostile and hostile.yards>safe.yards) or hWhy=="unreachable" or hWhy=="hostile_settlement","crossed a hostile contour")
local hidden,xWhy=pathFor(f,"Unknown",false)
assert((hidden and hidden.yards>safe.yards) or xWhy=="unreachable" or xWhy=="hostile_settlement","unknown side crossed a hostile contour")
print("PASS seven verified components, both directions/factions/quest and pin, multiple objectives and estimates, stale-build/ID and guard controls")

