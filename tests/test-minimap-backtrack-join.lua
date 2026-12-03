local AT={db={enabled=true,showQuestRoute=true}}
local now,x,y=0,.5,.5
local timers,lines={},{}
local plannerCalls,worldCalls=0,0
local snap
local function nop()end
local function region()
    return {Show=function(self)self.shown=true end,Hide=function(self)self.shown=false end,
        SetPoint=nop,ClearAllPoints=nop,SetText=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetSize=nop,
        SetStartPoint=function(self,_,_,a,b)self.x,self.y=a,b end,
        SetEndPoint=function(self,_,_,a,b)self.ex,self.ey=a,b end}
end
function CreateFrame()
    local f=region()
    f.SetAllPoints=nop;f.EnableMouse=nop;f.SetFrameLevel=nop;f.SetScript=nop
    f.CreateFontString=region;f.CreateTexture=region;f.IsShown=function(self)return self.shown end
    function f:CreateLine(_,layer)local r=region();if layer=="OVERLAY" then lines[#lines+1]=r end;return r end
    return f
end
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
function GetTime()return now end
C_Minimap={GetViewRadius=function()return 100 end}
C_Map={GetBestMapForUnit=function()return 20 end,
    GetPlayerMapPosition=function()return {GetXY=function()return x,y end}end,
    GetMapWorldSize=function()return 1000,1000 end,GetMapInfo=function()return {mapType=3}end}
C_Timer={NewTimer=function(delay,cb)local t={delay=delay,cb=cb,Cancel=nop};timers[#timers+1]=t;return t end}
local goal={map=20,x=.7,y=.5}
local path={waypoints={{map=20,x=.5,y=.5},goal},yards=200}
function AT.GetWalkingNavigationID()return 981,"manual" end
function AT.GetFocusedQuestWalkingPath()plannerCalls=plannerCalls+1;return path,goal end
function AT.RenderWorldQuestRoute(_,_,value)worldCalls=worldCalls+1;snap=value end
local function close(a,b)return math.abs(a-b)<.0001 end
local function followCenter(distance)
    assert(lines[1].shown and close(lines[1].x,0) and close(lines[1].y,0)
        and close(lines[1].ex,0) and close(lines[1].ey,distance),"retreading the walk should visibly rejoin it at the player")
end
assert(loadfile("NQT/Route.lua"))("NQT",AT)
AT.InitQuestRoute()
x=.58;now=.3;AT.RefreshQuestRoute()
assert(snap.path==path and close(snap.fraction,.4))
x,y=.52,.503;now=.6;AT.RefreshQuestRoute()
assert(snap.path==path and close(snap.fraction,.4),"world trim and path stay stable")
followCenter(2.55)
local t=timers[#timers]
x=.521;now=now+t.delay;t.cb()
followCenter(2.55)
assert(plannerCalls==3 and worldCalls==3,"fast redraw must not force a planner update on a verified backtrack")
AT.IsFactionWalkSegmentSafe=function()return false end
now=1;AT.RefreshQuestRoute()
assert(not close(lines[1].x,0) or not close(lines[1].y,0),"faction veto still blocks a visual join")
print("PASS short safe minimap rejoin after a real reversal, while world progress and planner cadence stay stable")

