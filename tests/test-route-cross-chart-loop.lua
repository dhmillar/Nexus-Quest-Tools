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
local map=21
C_Map={GetBestMapForUnit=function()return map end,
    GetPlayerMapPosition=function()return {GetXY=function()return x,y end} end,
    GetMapWorldSize=function()return 1000,1000 end,GetMapInfo=function()return {mapType=3}end}
C_Timer={NewTimer=function(delay,callback)
    local t={delay=delay,callback=callback,Cancel=function(self)self.cancelled=true end}
    timers[#timers+1]=t;return t
end}

local function vec(x,y) return {GetXY=function() return x,y end} end
CreateVector2D=vec
local blocked=false
function C_Map.GetWorldPosFromMapPos(m,p) local a,b=p:GetXY();return 1,vec(a*1000,b*1000) end
function C_Map.GetMapPosFromWorldPos(_,p,m) if blocked then return end local a,b=p:GetXY();return m,vec(a/1000,b/1000) end
local p={waypoints={},yards=340}
for i=1,9 do p.waypoints[i]={map=21,x=.5+(i-1)*.02,y=.5} end
p.waypoints[10]={map=20,x=.6,y=.51}
p.waypoints[11]={map=20,x=.5,y=.51}
p.waypoints[12]={map=20,x=.45,y=.51}
function AT.GetWalkingNavigationID() return nav,source end
function AT.GetFocusedQuestWalkingPath() plannerCalls=plannerCalls+1;return p,p.waypoints[12] end
function AT.RenderWorldQuestRoute(status,_,snap) worldStatus,worldSnap=status,snap end
assert(loadfile("NQT/Route.lua"))("NQT",AT)
AT.ProjectRouteZoneBoundary=function()end
AT.InitQuestRoute()
assert(worldStatus=="routed" and worldSnap.segment==1)
map,blocked,now=20,true,.3
AT.RefreshQuestRoute()
print("During projection loss",worldStatus,worldSnap and worldSnap.segment)
blocked,now=false,.6
AT.RefreshQuestRoute()
assert(worldStatus=="routed" and worldSnap.segment==1)
local replans=0
function AT.ReplanQuestWalking(path) assert(path==p);replans=replans+1 end
map,now=21,.9
AT.RefreshQuestRoute()
map,blocked,now=20,true,1.2
AT.RefreshQuestRoute()
assert(worldStatus=="projection" and replans==0)
now=2.6;AT.RefreshQuestRoute()
assert(replans==1 and worldStatus=="replan", tostring(replans)..":"..tostring(worldStatus))
print("Recovered at edge 1 on first chart transition; bounded expiry replanned on second transition")
