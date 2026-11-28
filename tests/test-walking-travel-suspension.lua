-- Exercise the real planner/cache/renderer at unchanged readable positions.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=true}}
local phase="walk"
local hidden={}
local now=0
local function nop() end
local function widget()
 local f={visible=false,SetPoint=nop,SetAllPoints=nop,SetSize=nop,EnableMouse=nop,
    SetFrameLevel=nop,SetText=nop,SetTextColor=nop,SetColorTexture=nop,
    SetStartPoint=nop,SetEndPoint=nop,SetThickness=nop,ClearAllPoints=nop,SetScript=nop}
 function f:Hide()self.visible=false end
 function f:Show()self.visible=true end
 return f
end
local frames={}
function CreateFrame()
 local f=widget()
 f.CreateLine=widget;f.CreateFontString=widget
 frames[#frames+1]=f
 return f
end
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
function issecretvalue(v)return v==hidden end
function IsSwimming()return phase=="secret" and hidden or phase=="swim" end
function IsFlying()return phase=="fly" end
function UnitOnTaxi(unit)assert(unit=="player"); return phase=="taxi" end
function IsInInstance()return phase=="instance" end
function GetTime()return now end
local function vec(x,y)return {GetXY=function()return x,y end}end
local origin={map=19,x=.2,y=.2}
local target={map=19,x=.8,y=.3}
C_Map={GetBestMapForUnit=function()return origin.map end,
 GetPlayerMapPosition=function()return vec(origin.x,origin.y)end,
 GetMapWorldSize=function()return 1000,1000 end,GetMapInfo=function()return {mapType=3}end}
function AT.GetQuestNavigationID()return 3 end
function AT.GetFocusedQuestRouteTargets()return 3,{target}end
function AT.GetFocusedQuestRoutePoint()return 3,target.map,target.x,target.y end
function AT.RenderWorldQuestRoute(status,_,snapshot)AT.status,AT.snap=status,snapshot end
local count,cancelled,callbacks=0,0,{}
local function compute(_,start,points,cb)
 count=count+1
 callbacks[count]=function()
  cb({waypoints={start,points[1]},targetIndex=1,yards=609,navVersion="test"})
 end
 return function()cancelled=cancelled+1 end
end
local api={version=2,minor=7,NavVersion=function()return "test"end,WalkBestPath=compute,
 EstimateWalks=function()error("unexpected estimate")end,WalkPath=function()error("unexpected separate route")end}
function AT.GetBundledWalkingAPI()return api end
for _,f in ipairs({"Walking","Route"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local function refresh()
 now=now+.3
 AT.RefreshQuestRoute()
end
AT.InitQuestRoute()
local function publish()
 callbacks[count]();refresh()
 assert(AT.status=="routed" and AT.snap and AT.snap.path and frames[1].visible)
end
publish()
phase="secret";refresh()
assert(count==1 and AT.status=="routed","an unreadable movement flag alone must not alter routing")
for _,v in ipairs({"swim","fly","taxi","instance"})do
 local before=count
 phase=v
 refresh()
 local want=v=="instance" and "interior" or "not_walking"
 assert(AT.status==want and not AT.snap,"cached world route must clear on "..v)
 assert(not frames[1].visible and not frames[2].visible and not frames[3].visible,"walking, yardage and bearing must all hide")
 assert(not AT.WaypointArrivalReached(target,1),"arriving overhead or in water cannot clear a walking pin")
 local route,goal,why=AT.GetFocusedQuestWalkingPath(3,origin,1000,1000)
 assert(not route and not goal and why==want)
 refresh();assert(count==before,"do not search in blocked movement")
 phase="walk";refresh()
 assert(count==before+1 and not AT.snap,"one new route on returning to land")
 publish()
end
AT.ReplanQuestWalking(AT.snap.path);refresh()
local stale=callbacks[count]
phase="fly";refresh();stale();refresh()
assert(cancelled>0 and AT.status=="not_walking" and not AT.snap,"late callback cannot republish an in-flight result")
phase="walk";refresh();publish()
print("PASS published, pending and estimated routes hide while swimming, flying, on a flight, or inside; landing restarts once")
