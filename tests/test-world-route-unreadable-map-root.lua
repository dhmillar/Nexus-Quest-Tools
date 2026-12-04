local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false}}
local function nop() end
local function vec(x,y) return {GetXY=function() return x,y end} end
CreateVector2D=vec
local now,x,y=.1,.4,.5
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
 GetMapWorldSize=function()return 1000,1000 end, GetPlayerMapPosition=function()return vec(x,y) end,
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

-- Installed OpenMap 0.8.15 Map/PadView.lua keeps Blizzard's parent shown
-- but transparent while its separate, private controller canvas owns the map.
local usePad,padShown,stitched,mapOpen=false,false,false,true
function WorldMapFrame:IsShown() return mapOpen end
function WorldMapFrame:IsVisible() return mapOpen end
local dispatch={}
local openModule={PadViewOn=function() return usePad end,
  PadViewShown=function() return padShown and mapOpen end,OwnViewOn=function()return false end,
  IsStitched=function()return stitched end,HostMap=function()return 20 end,FromWorld=function(_,a,b)return a,b end}
OpenMap={GetModule=function(_,name,silent) assert(name=="worldmap");return openModule end}
local apiFile=os.getenv("NQT_OPENMAP_API_FILE")
if apiFile then
 local openNS={MapStitch={FromYards=function(_,a,b)return a,b end},Safe={IsSecret=issecretvalue},GetModule=function(_,name)assert(name=="worldmap");return openModule end}
 assert(loadfile(apiFile))("OpenMap",openNS)
 print("OpenMap API loaded read-only: "..apiFile)
else
 OpenMapAPI={major=1,version=5,IsStitched=openModule.IsStitched,CanvasFromWorldPos=function(_,a,b)return a,b end}
end
assert(OpenMapAPI.IsStitched()==false,"controller mode is not the regular stitched view")
function port:IsMouseOver()return true end
function port:GetNormalizedCursorPosition()return .3,.35 end
local baseCreate=CreateFrame
local coordinateLabel
function port:GetFrameLevel()return 3 end
function CreateFrame(kind,name,parent,...)
 local f=baseCreate(kind,name,parent,...)
 function f:SetScript(event,cb) dispatch[event]=cb end
 if parent==port then coordinateLabel=f end
 return f
end
assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/MapCoordinates.lua"))("NQT",AT)
AT.InitMapCoordinates()
local coord=assert(dispatch.OnUpdate)
coord(nil,.4)
assert(coordinateLabel and coordinateLabel.shown,"the Blizzard fallback keeps the normal cursor label")
assert(lines(canvas)==1 and lines(Minimap)==2)
usePad,padShown=true,true;tick();coord(nil,.4)
assert(lines(canvas)==0,"OpenMap controller view must not paint on its hidden Blizzard underlay")
assert(not coordinateLabel.shown,"OpenMap controller view must not display Blizzard cursor coordinates")
assert(lines(Minimap)==2,"alternate world-map view does not change the minimap")
usePad,padShown=false,false;tick();coord(nil,.4)
assert(lines(canvas)==1 and coordinateLabel.shown,"switching back restores the normal map and cursor")

local originalApi=OpenMapAPI
if originalApi.version<6 then
 -- Replay API 6's public contract without a runtime dependency on OpenMap.
 OpenMapAPI={major=1,version=6,IsStitched=originalApi.IsStitched,CanvasFromWorldPos=originalApi.CanvasFromWorldPos,
  Showing=function()
   if openModule.PadViewShown() then return "pad" end
   return openModule.IsStitched() and WorldMapFrame:IsShown() and "stitched" or false
  end}
end
local public=OpenMapAPI.Showing
usePad,padShown=false,true
assert(public()=="pad" and not openModule.PadViewOn(),"option-off: real public API still reports the visible controller map")
tick();coord(nil,.4)
assert(lines(canvas)==0 and not coordinateLabel.shown,"visible API 6 pad must suppress both stock drawing and cursor after option-off")
assert(lines(Minimap)==2,"pad transition cannot invalidate the independent minimap")
-- A temporarily unreadable newer API still permits conservative legacy detection.
usePad=true
for _,value in ipairs({"throw","secret","absent"}) do
 OpenMapAPI.Showing=value~="absent" and function() if value=="throw" then error("transition") end return secret end or nil
 tick();coord(nil,.4)
 assert(lines(canvas)==0 and not coordinateLabel.shown and lines(Minimap)==2)
end
OpenMapAPI.Showing=public
usePad,mapOpen=false,false
tick();coord(nil,.4)
assert(lines(canvas)==0 and not coordinateLabel.shown and lines(Minimap)==2)
padShown,mapOpen=false,true
tick();coord(nil,.4)
assert(lines(canvas)==1 and coordinateLabel.shown and lines(Minimap)==2,"stock map recovers after the controller view closes")
usePad=true;tick();coord(nil,.4)
assert(lines(canvas)==1 and coordinateLabel.shown,"known non-pad API 6 surface overrides stale private preference")
usePad=false
OpenMapAPI=originalApi
print("PASS OpenMap API 6 uses visible pad ownership after option-off without affecting minimap or legacy transitions")
stitched=true;tick();coord(nil,.4)
assert(lines(canvas)==1 and not coordinateLabel.shown,"regular OpenMap uses stitched projection, not the controller guard")
local surface=3
WorldMapFrame.GetMapID=function()return surface==5 and 21 or 20 end
C_Map.GetMapInfo=function(id)return {mapType=id==21 and 5 or 3}end
surface=5;tick()
assert(lines(canvas)==0 and lines(Minimap)==2,"outdoor lines must not paint on a dungeon micro-map")
surface=3;stitched=false;pan=210;tick()
assert(lines(canvas)==0,"return to an empty stock viewport must not flash a route")
pan=100;tick()
assert(lines(canvas)==1,"normal outdoor stock view recovers without new path")
print("PASS installed OpenMap controller surface: no hidden Blizzard route/cursor, independent minimap, stock recovery")

-- OpenMap's combat view is distinct from PadView. It owns route drawing
-- while the stock world-map widget stays shown underneath.
local own,ownReady=true,true
local combatCanvas=obj()
function combatCanvas:GetRect()return 0,0,100,100 end
function combatCanvas:GetEffectiveScale()return 1 end
openModule.OwnViewOn=function()return own end
openModule.OwnCanvas=function()
 if ownReady=="throw" then error("changing surfaces") end
 if ownReady=="forbidden" then return combatCanvas,nil,20 end
 if ownReady then return combatCanvas,nil,20 end
end
function combatCanvas:IsForbidden()return ownReady=="forbidden" end
pan,cs,viewport,stitched=0,1,"ok",true
tick()
assert(lines(combatCanvas)==2 and lines(canvas)==0 and lines(Minimap)==2,"readable combat projection paints its own canvas only")
for _,v in ipairs({false,"throw","forbidden"}) do
 ownReady=v;tick()
 assert(lines(combatCanvas)==0 and lines(canvas)==0,"known combat canvas not usable: do not draw on hidden stock canvas ("..tostring(v)..")")
 assert(lines(Minimap)==2,"combat canvas loss must not reset minimap routing")
end
ownReady=true;stitched=false;tick()
assert(lines(canvas)==0 and lines(combatCanvas)==0,"known alternate canvas without stitched projection must not use a stock projection")
stitched=true;tick()
assert(lines(combatCanvas)==2 and lines(canvas)==0 and lines(Minimap)==2,"return to usable combat canvas restores world route")
own=false;stitched=false;tick()
assert(lines(combatCanvas)==0 and lines(canvas)==2 and lines(Minimap)==2,"leaving combat canvas restores stock world route")
print("PASS OpenMap combat canvas transient, forbidden, projection-lost, recovery and stock return; independent minimap")

-- Open Map can resume projection without replacing its API table or canvas.
-- An exact walking pin must not remain blank for the stock two-second retry.
do
 local nav=AT.GetWalkingNavigationID
 AT.GetWalkingNavigationID=function() return -1,"waypoint" end
 local project=OpenMapAPI.CanvasFromWorldPos
 local available,attempts=false,0
 OpenMapAPI.CanvasFromWorldPos=function(...)
  attempts=attempts+1
  if available then return project(...) end
 end
 stitched=true
 local snapshot={quest=-1,path={waypoints={{map=20,x=.3,y=.5},{map=20,x=.46,y=.5}}},segment=1,fraction=0}
 AT.RenderWorldQuestRoute("routed",-1,snapshot)
 assert(lines(canvas)==0 and attempts==2,"do not draw an unprojectable stitched path")
 available=true;now=now+.1
 AT.RenderWorldQuestRoute("routed",-1,snapshot)
 assert(lines(canvas)==0 and attempts==2,"do not hammer the transient Open Map projector")
 now=now+.3
 AT.RenderWorldQuestRoute("routed",-1,snapshot)
 assert(lines(canvas)==1 and attempts==4,"stitched waypoint must recover on the first eligible refresh")
 assert(lines(Minimap)==2,"world-only recovery does not disturb minimap")
 AT.GetWalkingNavigationID=nav;OpenMapAPI.CanvasFromWorldPos=project;stitched=false
end

-- A verified neighboring-zone vertex can get an expected chart ID from
-- the native inverse even while the returned vector is not readable.
-- Keep existing vetted chart-boundary recovery available in that shape.
OpenMapAPI,OpenMap=nil,nil
C_Map.GetMapInfo=function(id) return {mapType=3,parentMapID=1} end
C_Map.GetWorldPosFromMapPos=function(id,v)
 local a,b=v:GetXY(); return 1,vec((a+(id==21 and 1 or 0))*1000,b*1000)
end
local inverse
C_Map.GetMapPosFromWorldPos=function(world,v,id)
 local a,b=v:GetXY()
 if a<=1000 then return id,vec(a/1000,b/1000) end
 if inverse=="throw" then return id,{GetXY=function() error("switching charts") end} end
 if inverse=="secret" then return id,vec(secret,.5) end
 if inverse=="nan" then return id,vec(0/0,.5) end
 if inverse=="infinite" then return id,vec(math.huge,.5) end
 return id,vec(nil,nil)
end
x=.98
local function newSeam(yards)
 path={waypoints={{map=20,x=.98,y=.5},{map=21,x=yards/1000,y=.5}},yards=yards+20}
end
for _,v in ipairs({"nil","throw","secret","nan","infinite"}) do
 inverse=v; newSeam(60)
 if os.getenv("NQT_SEAM_CHECK")~="minimap" then
  AT.RenderWorldQuestRoute("routed",981,{quest=981,path=path,segment=1,fraction=0})
  local count,edge=lines(canvas)
  assert(count==1 and close(edge,100),"existing verified seam reaches the world map edge: "..v)
 end
 if os.getenv("NQT_SEAM_CHECK")~="world" then
  now=now+.3;AT.RefreshQuestRoute()
  assert(lines(Minimap)==1,"existing verified seam remains drawn on the minimap: "..v)
 end
end
newSeam(700);now=now+.3;AT.RefreshQuestRoute()
assert(lines(canvas)==0 and lines(Minimap)==0,"unreadable native vectors cannot expand the chart safety envelope")
print("PASS unreadable native inverse vectors preserve a verified seam in both renderers without expanding the chart boundary")

-- A protected stock map root can still report as allocated while a map is
-- being opened. Model warning-producing reads with counters (pcall cannot
-- undo that side effect). At every state the minimap remains independent.
local rootMode,protectedReads,flightReads="ready",0,0
local origVisible,origMapID,origCanvas=WorldMapFrame.IsVisible,WorldMapFrame.GetMapID,WorldMapFrame.GetCanvas
local function observe(fn)
 return function(...)
  if rootMode~="ready" then protectedReads=protectedReads+1;error("protected map root read") end
  return fn(...)
 end
end
WorldMapFrame.IsVisible=observe(origVisible)
WorldMapFrame.GetMapID=observe(origMapID)
WorldMapFrame.GetCanvas=observe(origCanvas)
function WorldMapFrame:IsForbidden()
 if rootMode=="unknown" then return nil end
 if rootMode=="throwing" then error("protection state unavailable") end
 if rootMode=="secret" then return secret end
 return rootMode=="forbidden"
end
function WorldMapFrame:CanBeAccessedInContext()return rootMode~="inaccessible" end
function WorldMapFrame:IsAnchoringRestricted()return rootMode=="restricted" end
AT.GetFlightRouteAdvice=function()flightReads=flightReads+1 end
x=.98;newSeam(60)
tick();assert(lines(canvas)==1 and lines(Minimap)==1)
for _,phase in ipairs({"forbidden","inaccessible","restricted","unknown","throwing","secret"})do
 rootMode=phase;protectedReads,flightReads=0,0
 AT.RenderWorldQuestRoute("unreachable",981,nil)
 assert(protectedReads==0 and flightReads==0,"opening a restricted map with no route queried its root: "..phase)
 tick()
 assert(protectedReads==0 and flightReads==0 and lines(canvas)==0 and lines(Minimap)==1,"root gate must not interrupt the legal minimap route: "..phase)
 rootMode="ready";tick()
 assert(lines(canvas)==1 and lines(Minimap)==1,"world route resumes on readable stock root")
end
print("PASS restricted stock map root is not read with or without a walking route")

local readyRoot=WorldMapFrame
for _,root in ipairs({true,72,setmetatable({}, {__index=function() error("map root not published") end})}) do
 WorldMapFrame=root; flightReads=0
 local ok=pcall(AT.RenderWorldQuestRoute,"unreachable",981,nil)
 assert(ok and flightReads==0 and lines(canvas)==0 and lines(Minimap)==1,
        "world-map transition sentinel must never be measured or remove the minimap route")
 WorldMapFrame=readyRoot; tick()
 assert(lines(canvas)==1 and lines(Minimap)==1,"readable map root must recover after transition sentinel")
end
print("PASS stock map root with unreadable protections and transition sentinels fails closed")
