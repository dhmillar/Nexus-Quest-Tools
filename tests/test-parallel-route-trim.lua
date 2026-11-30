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
local frames={}
function CreateFrame(_,_,parent)
 local f=obj(parent)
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
local path={waypoints={{map=20,x=.4,y=.5},{map=20,x=.54,y=.5},{map=20,x=.54,y=.504},{map=20,x=.4,y=.504},{map=20,x=.4,y=.7}},yards=480}
function AT.GetFocusedQuestWalkingPath()return path,path.waypoints[5],"routed" end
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
local render=AT.RenderWorldQuestRoute
local snapshot
function AT.RenderWorldQuestRoute(status,id,snap)
 snapshot=snap
 return render(status,id,snap)
end
AT.InitQuestRoute();tick()
x=.42;y=.5;tick()
assert(snapshot.segment==1 and snapshot.fraction>.1)
-- A 2.1-yard lateral fluctuation sees the return edge .2 yards
-- nearer, but the player hasn't covered either long connecting leg.
x=.422;y=.5021;tick()
assert(snapshot.segment==1,"2.1yd side drift cannot trim away 235yd of unwalked hairpin")
x=.427;y=.5;tick()
assert(snapshot.segment==1,"visible route must remain attached to the present outbound edge")
print("PASS verified hairpin keeps outbound trim through a near-equal parallel branch sample")
assert(lines(Minimap)>0 and lines(canvas)>0)
-- A changed square mask does not change geographic progress.
function GetMinimapShape()return "SQUARE" end
radius=60;width=160;tick()
assert(snapshot.segment==1 and lines(Minimap)>0 and lines(canvas)>0)
-- Cover the outbound and adjacent turn, then genuinely enter the return.
x=.54;y=.5;tick();assert(snapshot.segment<=2)
x=.54;y=.502;tick();assert(snapshot.segment==2)
x=.53;y=.504;tick();assert(snapshot.segment==3 and snapshot.fraction>.05)
x=.50;y=.504;tick();assert(snapshot.segment==3 and snapshot.fraction>.25)
print("PASS square mask, actual adjacent turn, strong return-edge rejoin, both map overlays")
-- A new route instance resets trim. At a clear position on the
-- nonadjacent return edge (>3 yd separation), retain normal reacquire.
path={waypoints=path.waypoints,yards=path.yards}
x=.42;y=.5;tick();assert(snapshot.segment==1)
x=.42;y=.504;tick();assert(snapshot.segment==3 and lines(Minimap)>0 and lines(canvas)>0)
print("PASS clear nonadjacent rejoin is not suppressed by near-tie hysteresis")
