-- Exercise the real minimap renderer and timer; the route solver is a counted fixture.
local AT={db={enabled=true,showQuestRoute=true}}
local now,x,y,heading=0,.5,.5,0
local nav,source=981,"manual"
local timers,segments={},{}
local paintCalls,plannerCalls,worldCalls=0,0,0
local worldStatus,worldSnap
local function nop()end
local function visual()
    return {Show=function(self) self.shown=true end,Hide=function(self) self.shown=false end,
        SetPoint=nop,ClearAllPoints=nop,SetSize=nop,SetText=nop,SetTextColor=nop,SetColorTexture=function(self,_,_,_,a) self.alpha=a end,
        SetThickness=nop,SetStartPoint=function(self,_,_,a,b) self.x,self.y=a,b;paintCalls=paintCalls+1 end,
        SetEndPoint=function(self,_,_,a,b) self.endX,self.endY=a,b end}
end
function CreateFrame()
    local f=visual()
    f.SetScript=nop;f.SetAllPoints=nop;f.EnableMouse=nop;f.SetFrameLevel=nop
    f.CreateFontString=visual;f.CreateTexture=visual
    f.IsShown=function(self) return self.shown end
    f.CreateLine=function(_,_,layer) local l=visual();if layer=="OVERLAY" then segments[#segments+1]=l end;return l end
    return f
end
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
function GetTime()return now end
function GetCVarBool()return true end
function GetPlayerFacing()return heading end
C_Minimap={GetViewRadius=function() return 100 end}
local map=20
C_Map={GetBestMapForUnit=function()return map end,
    GetPlayerMapPosition=function()return {GetXY=function()return x,y end} end,
    GetMapWorldSize=function()return 1000,1000 end,GetMapInfo=function()return {mapType=3}end}
C_Timer={NewTimer=function(delay,callback)
    local t={delay=delay,callback=callback,Cancel=function(self)self.cancelled=true end}
    timers[#timers+1]=t;return t
end}
local p={waypoints={},yards=130}
for i=0,24 do p.waypoints[#p.waypoints+1]={map=20,x=.5+i*.0002,y=.5} end
p.waypoints[#p.waypoints+1]={map=20,x=.63,y=.5}
function AT.GetWalkingNavigationID()return nav,source end
function AT.GetFocusedQuestWalkingPath()plannerCalls=plannerCalls+1;return p,p.waypoints[4] end
function AT.RenderWorldQuestRoute(status,_,snap) worldCalls=worldCalls+1;worldStatus,worldSnap=status,snap end
local function step()
    local t=timers[#timers];assert(t and not t.cancelled)
    now=now+t.delay;t.callback()
    return t.delay
end
local function approx(v,w)return math.abs(v-w)<.0001 end
assert(loadfile("NQT/Route.lua"))("NQT",AT)
AT.InitQuestRoute()
assert(worldStatus=="routed" and worldSnap.path==p and plannerCalls==1 and worldCalls==1)
assert(#segments>=2 and approx(segments[1].y,0))

x=.50183
assert(step()<=.08 and worldCalls==1 and plannerCalls==1)
assert(segments[1].shown and approx(segments[1].x,0) and approx(segments[1].y,0))
print("MINI",segments[1].x,segments[1].endX)
assert(segments[1].endX>segments[1].x,"first drawn edge goes backward into already walked verified geometry")

x=.50361;heading=math.pi/2
assert(step()<=.08 and worldCalls==1 and plannerCalls==1)
assert(segments[1].shown and approx(segments[1].x,0) and approx(segments[1].y,0))
assert(approx(segments[1].endX,0) and segments[1].endY<0,"turning the view must not reintroduce a backward seam")
local before=paintCalls
step()
assert(paintCalls==before,"stationary paint remains cheap and no additional solver call")
assert(worldCalls==1 and plannerCalls==1 and worldSnap.path==p)
print("PASS a mounted stride skips only already-traversed micro-edges while following the same verified route")
