-- These recorded Mulgore cells are only a few hundred yards apart in XY,
-- but on the signed, foot-only graph the mesa separates them by ~12,000 yd.
-- Costs below were independently replayed in both directions offline with the
-- unchanged .380 solver on a raised *diagnostic* budget, never the live cap.
local AT={NQTDB={},db={}}
local x,y,now,quest,stage,goal
local function vec(a,b)return {GetXY=function()return a,b end}end
local function norm(a,b)return .5+(a-x)/80000,.5+(b-y)/80000 end
CreateVector2D=vec
C_Map={GetWorldPosFromMapPos=function(m,p)if m~=1412 then return end local u,v=p:GetXY();return 1,vec(x+(u-.5)*80000,y+(v-.5)*80000)end,
 GetMapPosFromWorldPos=function(w,p)if w~=1 then return end local a,b=p:GetXY();return 1412,vec(norm(a,b))end,
 GetMapInfo=function()return {mapType=3}end,GetBestMapForUnit=function()return 1412 end}
function UnitPosition()return x,y,0,1 end
function GetBuildInfo()return "1.60.1","71139"end
function GetTime()return now end
local queue={}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
function AT.GetQuestNavigationID()return quest end
function AT.GetFocusedQuestRouteTargets()return quest,{goal}end
function AT.IsQuestTurnInNavigation()return stage=="return"end
for _,s in ipairs({"NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","Walking"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local cases={
 {744,"outbound",-724.7,467.1,-1024.9,420.4,12038.00},
 {759,"outbound",-641,331.1,-847.2,127.8,11997.96},
 {96776,"return",-1024.9,420.4,-720.6,470.9,12026.74},
 {97196,"return",-976.5,427.2,-676,352.4,12167.29}}
now=0
for _,c in ipairs(cases) do for dir=0,1 do
 local a,b,tx,ty=c[3],c[4],c[5],c[6];if dir==1 then a,b,tx,ty=tx,ty,a,b end
 AT.CancelQuestWalking();now=now+40;quest,stage,x,y=c[1],c[2],a,b
 local u,v=norm(tx,ty);goal={map=1412,x=u,y=v};local origin={map=1412,x=.5,y=.5}
 local function request()return AT.GetFocusedQuestWalkingPath(quest,origin,80000,80000)end
 request();local ticks=0
 while #queue>0 do ticks=ticks+1;assert(ticks<=740,"original per-request budget regressed");table.remove(queue,1)()end
 local route,pin,status=request();assert(route and pin==goal and status=="routed",c[1]..":"..tostring(status))
 assert(not route.nearbyApproach and #route.waypoints>150 and math.abs(route.yards-c[7])<.02,"unexpected walking geometry")
 assert(math.abs(route.cumulativeYards[#route.waypoints]-route.yards)<.001)
end end
print("PASS eight exact Mulgore signed-graph detours at the production budget.")
