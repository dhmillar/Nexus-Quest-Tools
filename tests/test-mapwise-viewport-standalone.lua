local AT={}
local turnIn=false
AT.IsQuestTurnInNavigation=function() return turnIn end
local function nop() end
local function makeLayer(level)
    return {GetWidth=function()return 100 end,GetHeight=function()return 100 end,
        GetFrameLevel=function()return level end,IsVisible=function(self)return not self.hidden end}
end
local stock,terrain=makeLayer(2),makeLayer(12)
local overlays={}; local writes=0
CreateFrame=function(_,_,parent)
    local overlay={parent=parent,SetAllPoints=nop,EnableMouse=nop,
        SetFrameLevel=function(self,level)self.level=level end,parts={}}
    function overlay:CreateFontString()
        return {SetShadowOffset=nop,SetText=function(_,value) self.legendText=value end,SetTextColor=nop,SetPoint=nop,ClearAllPoints=nop,Show=nop,Hide=nop}
    end
    function overlay:CreateLine(_,layer)
        local line={SetThickness=function(self,n)writes=writes+1;self.thickness=n end,SetColorTexture=function(self,...)writes=writes+1;self.color={...}end,
            SetStartPoint=function(self,_,_,x,y)writes=writes+1;self.x=x;self.y=y end,
            SetEndPoint=function(self,_,_,x,y)writes=writes+1;self.endX=x;self.endY=y end,
            Show=function(self)writes=writes+1;self.shown=true end,Hide=function(self)writes=writes+1;self.shown=false end}
        if layer=="OVERLAY" then self.parts[#self.parts+1]=line end
        return line
    end
    function overlay:Hide() self.shown=false end
    function overlay:Show() self.shown=true end
    overlays[parent]=overlay
    return overlay
end
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return 120 end,GetCanvas=function()return stock end}
CreateVector2D=function(x,y)
    return {GetXY=function()return x,y end}
end
C_Map={
    GetBestMapForUnit=function()return 120 end,
    GetMapInfo=function()return {mapType=3}end,
    GetWorldPosFromMapPos=function(map,p)
        local x,y=p:GetXY();return 0,CreateVector2D(x+(map==121 and .5 or 0),y)
    end
}
local mapWiseDB={map="riverglades",mode="terrain"}
local state={canvas=stock,view=terrain,container={},active=true}
local viewRight=1
state.Viewport=function()return {-.2,0,viewRight,1},2 end
MapWiseAPI={Map=state,UI={frame=makeLayer(5)},Integration={native=WorldMapFrame},db=mapWiseDB,RouteUI={}}
local projectCount=0
MapWiseAPI.RouteUI.Projection=function(_,p)
    assert(p.c==0)
    projectCount=projectCount+1
    return p.x-(mapWiseDB.mode=="paper" and .1 or 0),p.y+.1
end
assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/WorldRoute.lua"))("NQT",AT)
local route={quest=20, path={waypoints={{map=120,x=.1,y=.15},{map=120,x=.4,y=.15},{map=121,x=.2,y=.35}}},
    segment=1,fraction=.5,selected={map=121,x=.2,y=.35}}
AT.RenderWorldQuestRoute("routed",20,route)
local overlay=assert(overlays[terrain])
assert(overlay.shown and not overlays[stock] and overlay.level>12 and projectCount>=3)
assert(#overlay.parts==2 and math.abs(overlay.parts[1].x-25)<.00001)
assert(math.abs(overlay.parts[2].endX-70)<.00001 and math.abs(overlay.parts[2].endY+45)<.00001)
assert(overlay.parts[1].color[1]==1 and overlay.parts[1].color[2]==.85,"in-progress is yellow")
turnIn=true
AT.RenderWorldQuestRoute("routed",20,route)
assert(overlay.parts[1].color[2]==1 and overlay.parts[1].color[1]==.32,"ready turn-in is green")
mapWiseDB.mode="paper"
viewRight=.5
AT.RenderWorldQuestRoute("routed",20,route)
assert(math.abs(overlay.parts[1].x-15)<.00001,"display-mode changes invalidate projection cache")
assert(math.abs(overlay.parts[2].endX-50)<.00001,"continue to edge of visible area, not beyond it")
local originalViewport=state.Viewport
local clearCalls=0
C_Map.ClearUserWaypoint=function()clearCalls=clearCalls+1 end
local token={}
issecretvalue=function(v)return rawequal(v,token)end
for _,api in ipairs({
 function()return nil end,
 function()error("temporary MapWise view transition")end,
 function()return token end,
 function()return {.6,0,.4,1},2 end,
}) do
 state.Viewport=api
 AT.RenderWorldQuestRoute("routed",20,route)
 assert(not overlay.shown,"unreadable or empty active MapWise viewport must not widen to whole map")
end
state.Viewport=originalViewport
AT.RenderWorldQuestRoute("routed",20,route)
assert(overlay.shown and overlay.parts[2].shown and math.abs(overlay.parts[2].endX-50)<.00001)
assert(clearCalls==0)
print("PASS active MapWise clipped route hides during a viewport outage and resumes on the same geometry")
MapWiseAPI.UI.frame.hidden=true
