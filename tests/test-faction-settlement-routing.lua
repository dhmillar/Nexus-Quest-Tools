-- Production NQTDB + terrain + quest and native waypoint callers, with exact Forever chart transforms.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local world,chart,side,px,py,quest,look,pin,now
local charts={
 [1429]={0,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766},
 [1411]={1,-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297},
 [1453]={0,-9154.169921875,-14.58399963379,-7995.830078125,1722.9200439453},
}
local function v(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=v
local function point(m,x,y)local c=charts[m];return {map=m,x=(c[5]-y)/(c[5]-c[3]),y=(c[4]-x)/(c[4]-c[2])}end
local function project(m,u,t)local c=charts[m];return c[4]-(c[4]-c[2])*t,c[5]-(c[5]-c[3])*u end
C_Map={
 GetBestMapForUnit=function()return chart end,
 GetPlayerMapPosition=function(m)local r=point(m,px,py);return v(r.x,r.y)end,
 GetMapWorldSize=function(m)local c=charts[m];return c[5]-c[3],c[4]-c[2] end,
 GetMapInfo=function()return {mapType=3}end,
 GetWorldPosFromMapPos=function(m,p)if charts[m] then local u,vv=p:GetXY();return charts[m][1],v(project(m,u,vv)) end end,
 GetMapPosFromWorldPos=function(w,p,m)m=m or chart;if w==charts[m][1] then local x,y=p:GetXY();local r=point(m,x,y);return m,v(r.x,r.y)end end,
 GetUserWaypoint=function()if pin then return {uiMapID=pin.map,position=v(pin.x,pin.y)}end end}
function UnitPosition()return px,py,0,world end
function UnitFactionGroup()return side end
function IsInInstance()return false end
function GetTime()return now or 0 end
function GetBuildInfo()return "1.60.1","71139"end
function AT.GetQuestNavigationID()return quest end
function AT.IsQuestTurnInNavigation()return false end
function AT.GetFocusedQuestRouteTargets()return quest,look end
local queue={}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
local function drain()local i=1;while queue[i] do assert(i<750,"test exceeded bounded scheduler");queue[i]();i=i+1 end;queue={}end
for _,f in ipairs({"NQTDB","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","Walking"}) do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local function plan(x,y,X,Y,chosen,useWaypoint)
 px,py,side,quest=x,y,chosen,1;now=(now or 0)+40; AT.CancelQuestWalking()
 local from,to=point(chart,x,y),point(chart,X,Y);pin=useWaypoint and to or nil;look={to}
 local key=AT.GetWalkingNavigationID();AT.GetFocusedQuestWalkingPath(key,from,4000,4000);drain()
 return AT.GetFocusedQuestWalkingPath(key,from,4000,4000)
end
local cases={
 {0,1429,"Alliance","Horde",-9620,55,-9220,55,-9460,55},
 {1,1411,"Horde","Alliance",90,-4687,570,-4687,330,-4687},
}
for _,c in ipairs(cases)do
 world,chart=c[1],c[2];local friendly,enemy=c[3],c[4];local a,b,A,B,h,j=c[5],c[6],c[7],c[8],c[9],c[10]
 local from,to,target=point(chart,a,b),point(chart,A,B),point(chart,h,j)
 side=friendly;assert(AT.IsFactionWalkSegmentSafe(from,to),"friendly direct")
 side=enemy;assert(not AT.IsFactionWalkSegmentSafe(from,to),"hostile direct")
 local f,_,fs=plan(a,b,A,B,friendly,false);assert(f and fs=="routed",chart..":"..tostring(fs))
 local hostile,_,hs=plan(a,b,A,B,enemy,true);assert(hostile and hs=="routed",chart..":"..tostring(hs))
 assert(hostile.yards>f.yards+5,"route did not detour")
 local prev=from
 for _,p in ipairs(hostile.waypoints)do assert(AT.IsFactionWalkSegmentSafe(prev,p),"hostile edge");prev=p end
 assert(AT.IsFactionWalkSegmentSafe(prev,to),"hostile endcap")
 local path,_,status=plan(a,b,h,j,enemy,true);assert(not path and status=="hostile_settlement","enemy pin approached")
 path,_,status=plan(h,j,A,B,enemy,false);assert(not path and status=="hostile_settlement","enemy origin not suppressed")
 side=nil;assert(not AT.IsFactionWalkSegmentSafe(from,to),"unknown faction accepted")
 print(chart,f.yards,hostile.yards)
end
world,chart=0,1453
local center=point(1453,-8500,820)
side="Alliance";assert(AT.IsFactionWalkSegmentSafe(center,center))
side="Horde";assert(not AT.IsFactionWalkSegmentSafe(center,center))
side=nil;assert(not AT.IsFactionWalkSegmentSafe(center,center))
print("PASS real friendly / hostile detours, native pins, hostile origins and hostile capitals")
