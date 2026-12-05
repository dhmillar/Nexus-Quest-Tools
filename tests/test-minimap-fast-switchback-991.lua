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
local p={waypoints={{map=20,x=.5,y=.5},{map=20,x=.54,y=.5},{map=20,x=.54,y=.4985},{map=20,x=.49,y=.4985}},yards=91.5}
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
-- The player is still on the outbound edge. Sub-yard map sampling drift
-- makes the parallel edge slightly closer, but does not prove the turn.
x,y=.51,.4991
assert(step()<=.08 and plannerCalls==1 and worldCalls==1)
assert(segments[2].shown and segments[2].endX>20, "fast trim jumped to the return leg before the switchback")
heading=math.pi/2
step()
assert(plannerCalls==1 and worldCalls==1 and segments[2].endY< -20, "rotation must preserve outbound route")
heading=0
x,y=.5399,.5
step()
assert(worldSnap.path==p)
x,y=.54,.4986
step()
x,y=.535,.4985
step()
assert(segments[1].shown and segments[1].endX<0,"real turn failed to advance onto the return leg")
assert(worldSnap.path==p, "the renderer replaced rather than trimmed the verified path")
print("PASS minimap keeps the outbound leg through drift, then follows a real switchback")
