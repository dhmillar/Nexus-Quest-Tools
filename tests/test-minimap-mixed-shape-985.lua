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
    f.CreateLine=function(owner,_,layer) local l=visual();l.parent=owner;if layer=="OVERLAY" then segments[#segments+1]=l end;return l end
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
local p={waypoints={{map=20,x=.5,y=.5},{map=20,x=.75,y=.25}},yards=353.55339059}
function AT.GetWalkingNavigationID()return nav,source end
function AT.GetFocusedQuestWalkingPath()plannerCalls=plannerCalls+1;return p,p.waypoints[2] end
function AT.RenderWorldQuestRoute(status,_,snap) worldCalls=worldCalls+1;worldStatus,worldSnap=status,snap end
local function step()
    local t=timers[#timers];assert(t and not t.cancelled)
    now=now+t.delay;t.callback()
    return t.delay
end
local function approx(v,w)return math.abs(v-w)<.0001 end
assert(loadfile("NQT/Route.lua"))("NQT",AT)
AT.InitQuestRoute()
local round=84/math.sqrt(2)
local function ends(px,py,description)
 assert(segments[1] and segments[1].shown and segments[1].parent.shown and approx(segments[1].endX,px)
    and approx(segments[1].endY,py),description)
end
assert(worldStatus=="routed" and worldSnap.path==p)
ends(round,round,"default round clipping must stay unchanged")
local shape="CORNER-TOPLEFT"
GetMinimapShape=function()return shape end
step();ends(84,84,"mixed mask should keep the verified line to the square northeast rim")
assert(plannerCalls==1 and worldCalls==1,"mask switching is a cheap repaint")
heading=math.pi/2
step();ends(round,-round,"the same mixed mask must clip the rounded southeast rim")
local getPos=C_Map.GetPlayerMapPosition
C_Map.GetPlayerMapPosition=function()return nil end
shape="CORNER-BOTTOMLEFT"
step()
assert(not segments[1].parent.shown and worldSnap and worldSnap.path==p,"known mask changes invalidate stale pixels, not the world route")
C_Map.GetPlayerMapPosition=getPos
step();ends(84,-84,"the new mask's square southeast rim should return with a fresh position")
shape="SQUARE";step();ends(84,-84,"square clipping stays unchanged")
shape="SIDE-TOP"; step();ends(round,-round,"SIDE-TOP uses the rounded southern half")
shape="TRICORNER-TOPLEFT"; step();ends(84,-84,"three rounded corners leave the named mask's southeast corner square")
shape="ART-UNKNOWN";step();ends(round,-round,"unknown masks fail back to the round clip")
-- The second edge crosses the +Y axis from the rounded northwest
-- quadrant to the square northeast quadrant. It must remain one visible
-- edge across the axis and reach the real north boundary.
shape="SIDE-RIGHT"; heading=0
p={waypoints={{map=20,x=.5,y=.5},{map=20,x=.47,y=.43},{map=20,x=.64,y=.39}},yards=250}
AT.RefreshQuestRoute()
local edge=segments[2]
assert(edge and edge.shown and edge.parent.shown and approx(edge.x,-25.5) and approx(edge.y,59.5)
    and approx(edge.endY,84) and approx(edge.endX,-25.5+170*(84/.85-70)*.85/40),
    "a verified edge crossing rounded and square quadrants must remain continuous to the actual rim")
assert(worldSnap and worldSnap.path==p)
print("PASS hybrid minimap clipping, rotation, changed-mask stale pixels, unknown art and world route independence")
