local AT={db={enabled=true,showQuestRoute=true}}
local function no()end
local function view()
 local o={SetAllPoints=no,SetPoint=no,ClearAllPoints=no,SetSize=no,EnableMouse=no,SetFrameLevel=no,
    SetScript=no,Show=no,Hide=no,SetTexture=no,SetText=no,SetTextColor=no,SetColorTexture=no,SetThickness=no,
    SetStartPoint=no,SetEndPoint=no,GetWidth=function()return 150 end,GetHeight=function()return 150 end,GetFrameLevel=function()return 1 end}
 o.CreateTexture=view;o.CreateFontString=view;o.CreateLine=view
 return o
end
CreateFrame=view
Minimap=view()
C_Minimap={GetViewRadius=function()return 150 end}
local function vec(x,y)return {GetXY=function()return x,y end} end
CreateVector2D=vec
local now,origin,readable=100,.5,false
function GetTime()return now end
C_Map={GetBestMapForUnit=function()return 20 end,GetMapInfo=function()return {mapType=3} end,
 GetMapWorldSize=function()return 1000,1000 end,GetPlayerMapPosition=function()return vec(origin,.5) end,
 GetWorldPosFromMapPos=function(_,v)if readable then return 1,v end end,
 GetMapPosFromWorldPos=function(_,v,m)if readable then return m,v end end}
local target={map=20,x=.8,y=.5}
local path
local function make()
 path={waypoints={{map=21,x=.48,y=.5},{map=21,x=.51,y=.5},{map=20,x=.6,y=.5},target},yards=320}
end
make()
function AT.GetQuestNavigationID()return 981,"test" end
function AT.GetFocusedQuestRoutePoint()return 981,20,.8,.5 end
function AT.GetFocusedQuestWalkingPath()return path,target,"routed" end
function AT.RenderWorldQuestRoute(state,quest,snapshot) AT.state,AT.snapshot=state,snapshot end
local replans=0
function AT.ReplanQuestWalking(p)assert(p==path);replans=replans+1 end
local route=os.getenv("NQT_ROUTE_SOURCE") or "NQT/Route.lua"
assert(loadfile(route))("NQT",AT)
AT.InitQuestRoute()
assert(replans==0 and not AT.snapshot,"do not replan or invent geometry while the nearby seam's projection is incomplete")
now=100.3;AT.RefreshQuestRoute()
assert(replans==0)
now=100.6;readable=true;AT.RefreshQuestRoute()
assert(replans==0 and AT.state=="routed" and AT.snapshot.path==path,"real route should recover before a replan")
now=101;origin=.35;AT.RefreshQuestRoute()
assert(replans==1 and not AT.snapshot,"a genuine off-course walk with all projections available must still replan")
make();readable=false;origin=.5
now=101.4;AT.RefreshQuestRoute()
assert(replans==1 and not AT.snapshot)
now=103;AT.RefreshQuestRoute()
assert(replans==2,"an unresolved near projection must not suppress replans indefinitely")
print("PASS short projection outage does not force a false replan, recovery and real deviation preserved")
