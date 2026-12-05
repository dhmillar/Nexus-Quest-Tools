local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false}}
local function nop() end
local function vec(x,y) return {GetXY=function() return x,y end} end
CreateVector2D=vec
local now,x,y=.1,.4,.5
local position=true
local secret=setmetatable({}, {__mul=function() error("secret arithmetic") end})
function issecretvalue(o) return rawequal(o,secret) end
function GetTime() return now end
local width,radius,mode=100,100,"ok"
local function obj(parent)
 local f={parent=parent,shown=true,SetAllPoints=nop,SetPoint=nop,ClearAllPoints=nop,SetSize=nop,
   SetFrameLevel=nop,SetFrameStrata=nop,EnableMouse=nop,SetScript=nop,RegisterEvent=nop,
   SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetText=nop}
 function f:SetStartPoint(_,_,u,v) self.sx,self.sy=u,v end
 function f:SetEndPoint(_,_,u,v) self.ex,self.ey=u,v end
 function f:SetParent(p)self.parent=p end
 function f:GetWidth()return self==Minimap and width or 100 end
 function f:GetHeight()return 100 end
 function f:GetFrameLevel()return 1 end
 function f:IsVisible()return self.shown end
 function f:IsShown()return self.shown end
 function f:Show()self.shown=true end
 function f:Hide()self.shown=false end
 return f
end
local frames,observer={},nil
function CreateFrame(_,_,parent)
 local f=obj(parent)
 function f:SetScript(key,callback) if key=="OnUpdate" and callback then observer={frame=self,fn=callback} end end
 function f:CreateLine(_,layer) local line=obj(self);line.line=layer=="OVERLAY";frames[#frames+1]=line;return line end
 f.CreateFontString=function() return obj(f) end
 f.CreateTexture=function() return obj(f) end
 return f
end
Minimap=obj();UIParent=obj()
local canvas,port=obj(),obj()
local pan,cs,viewport=0,1,"ok"
function canvas:GetRect()return 0,0,100,100 end
function canvas:GetEffectiveScale()return cs end
function port:GetRect()
 if viewport=="secret" then return secret,0,100,100 end
 if viewport=="throw" then error("temporarily unavailable") end
 return pan,0,100,200
end
function port:GetEffectiveScale()return 1 end
function port:IsForbidden()return viewport=="forbidden" end
WorldMapFrame={IsVisible=function() return true end,GetMapID=function()return 20 end,GetCanvas=function()return canvas end,
 ScrollContainer=port}
C_Map={
 GetBestMapForUnit=function()return 20 end, GetMapInfo=function()return {mapType=3} end,
 GetMapWorldSize=function()return 1000,1000 end, GetPlayerMapPosition=function()if position then return vec(x,y) end end,
 GetWorldPosFromMapPos=function(_,v)return 1,v end, GetMapPosFromWorldPos=function(w,v,m)if w==1 then return m,v end end,
 ClearUserWaypoint=function()error("must not clear external pins")end
}
C_Minimap={GetViewRadius=function()
 if mode=="secret" then return secret end
 if mode=="throw" then error("temporarily unavailable") end
 if mode~="nil" then return radius end
end}
function AT.GetQuestNavigationID()return 981,"nearby" end
function AT.GetFocusedQuestRoutePoint()return 981,20,.77,.5 end
function AT.IsFactionWalkSegmentSafe()return true end
local path={waypoints={{map=20,x=.4,y=.5},{map=20,x=.46,y=.5},{map=20,x=.77,y=.5}},yards=370}
function AT.GetFocusedQuestWalkingPath()return path,path.waypoints[3],"routed" end
for _,name in ipairs({"Route","WorldRoute"})do assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/"..name..".lua"))("NQT",AT) end
local function tick()
 now=now+.3
 AT.RefreshQuestRoute()
 local status,_,detail=AT.GetQuestRouteStatus()
 assert(status=="routed" and not detail:find("rendering error:",1,true),detail)
end
local function lines(parent)
 local n,furthest,first=0,0,math.huge
 for _,f in ipairs(frames) do
   if f.line and f.shown and f.parent.shown and f.parent.parent==parent and f.ex then
     n=n+1;furthest=math.max(furthest,math.abs(f.ex));first=math.min(first,f.sx,f.ex)
   end
 end
 return n,furthest,first
end
local function close(a,b) return math.abs(a-b)<.001 end
AT.InitQuestRoute();tick()
local n,last=lines(Minimap)
assert(n==2 and close(last,49),"circle must clip to rim")
radius=50;tick();n,last=lines(Minimap)
assert(n==1 and close(last,49),"zoom-in should reclip without changing planned path")
function GetMinimapShape() return "SQUARE" end
width=160;tick();n,last=lines(Minimap)
assert(n==2 and close(last,79),"rectangular minimap must clip to its true width")
for _,v in ipairs({"secret","throw","nil"}) do
 mode=v;tick()
 assert(lines(Minimap)==0,"unreadable radius must not invent an on-minimap scale: "..v)
 assert(lines(canvas)==2,"unreadable minimap projection must not invalidate solved world path")
end
mode="ok";tick();assert(lines(Minimap)==2 and lines(canvas)==2,"readable zoom restores same route")
cs=2;pan=100;tick()
local _,_,left=lines(canvas)
assert(close(left,50),"scaled visible world route clipped to actual panned left edge")
pan=210;tick();assert(lines(canvas)==0,"pan outside normalized chart must hide geometry")
pan=100;tick()
for _,v in ipairs({"secret","throw","forbidden"}) do
 viewport=v;tick()
 assert(lines(canvas)==0,"unreadable/restricted world viewport may not widen to whole zoomed canvas: "..v)
 assert(lines(Minimap)==2,"unreadable world viewport must not invalidate minimap route")
end
viewport="ok";tick()
local count,_,resumed=lines(canvas)
assert(count==1 and close(resumed,50),"valid pan after transition restores accurate clipped route")
print("PASS real renderers: stable route across zoom, round/rect edge, API throwing/secret/transient, and panning/viewport recovery")



-- The published policy may hold geometry briefly on the same known chart
-- while the player's position is unreadable. It cannot assume old pixels
-- still fit after a genuine zoom change, even with the same route/goal.
position=false;tick()
assert(lines(Minimap)==2 and lines(canvas)==1,"position-only gap may hold the stable projection")
radius=90;tick()
assert(lines(Minimap)==0,"old zoom pixels must hide during a simultaneous position gap")
assert(lines(canvas)==1,"only the stale minimap projection is invalidated")
position=true;tick()
assert(lines(Minimap)>0 and lines(canvas)==1,"readable position repaints the same route at new zoom")
print("PASS stable route and zoom-correct minimap across transient positions")
-- A rotation-only gap has the same projection identity requirement.
local facing=true
function GetCVarBool()return true end
function GetPlayerFacing()if facing then return 0 end end
tick();assert(lines(Minimap)>0)
facing=false;tick();assert(lines(Minimap)>0,"unchanged clip can tolerate a brief heading sample loss")
function GetMinimapShape() return "ROUND" end
tick();assert(lines(Minimap)==0 and lines(canvas)==1,"a changed mask cannot reuse old heading-gap pixels")
facing=true;tick();assert(lines(Minimap)>0 and lines(canvas)==1)
-- When position and native radius data are both unreadable there is
-- no basis for leaving old pixels visible even at unchanged zoom.
position=false;mode="secret";tick()
assert(lines(Minimap)==0 and lines(canvas)==1)
position=true;mode="ok";tick();assert(lines(Minimap)>0 and lines(canvas)==1)
print("PASS held projection also rejects mask changes and unreadable current radius")

-- Position can go unreadable while heading or rotation mode remains live.
-- World geometry is unaffected, but keeping the old minimap orientation
-- points the line sideways relative to the newly rotated map.
local heading,rotating=0,true
local function shortTick()
 now=now+.085
 local o=assert(observer,"fixture has no minimap OnUpdate observer")
 o.fn(o.frame,.085)
end
function GetCVarBool()return rotating end
function GetPlayerFacing()return heading end
tick();assert(lines(Minimap)>0 and lines(canvas)==1)
position=false;heading=math.pi/2
tick()
assert(lines(Minimap)==0 and lines(canvas)==1,"position gap retained wrong minimap heading")
position=true;tick();assert(lines(Minimap)>0 and lines(canvas)==1)
position=false;rotating=false
tick()
assert(lines(Minimap)==0 and lines(canvas)==1,"position gap retained pixels from another rotation mode")
position=true;tick();assert(lines(Minimap)>0 and lines(canvas)==1)
position=false;shortTick()
assert(lines(Minimap)>0 and lines(canvas)==1,"unchanged mode can briefly hold geometry")
rotating=true;heading=math.pi;shortTick()
assert(lines(Minimap)==0 and lines(canvas)==1,"fast redraw kept the wrong orientation")
position=true;tick();assert(lines(Minimap)>0 and lines(canvas)==1)
local function endpointY()
 for _,f in ipairs(frames) do
  if f.line and f.shown and f.parent.shown and f.parent.parent==Minimap and f.ey and math.abs(f.ey)>10 then return f.ey end
 end
end
heading=math.pi/2;tick();assert(endpointY())
position=false;heading=nil;tick();assert(lines(Minimap)>0 and lines(canvas)==1)
heading=-math.pi/2;tick();assert(lines(Minimap)==0 and lines(canvas)==1,"heading recovery did not drop stale held pixels")
position=true;tick();assert(endpointY() and lines(canvas)==1)
rotating=false;tick();assert(lines(Minimap)>0 and lines(canvas)==1)
rotating=true;heading=nil;shortTick()
assert(lines(Minimap)==0 and lines(canvas)==1,"fast redraw retained north-up pixels after enabling rotation without a heading")
heading=math.pi/2;tick();assert(endpointY() and lines(canvas)==1)
print("PASS rotated minimap keeps matching cached pixels only; world-map path stays intact")