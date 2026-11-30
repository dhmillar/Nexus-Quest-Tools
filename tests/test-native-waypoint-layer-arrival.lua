-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local function mod(f)assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/"..f..".lua"))("NQT",AT)end
local function nop()end
local control,controlCreates=nil,0
local widgetList={}
local function widget()
 local f={shown=false,SetPoint=nop,ClearAllPoints=nop,SetAllPoints=nop,SetSize=nop,SetFrameLevel=nop, EnableMouse=nop,
  SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetStartPoint=nop,SetEndPoint=nop,SetScript=nop,RegisterEvent=nop,UnregisterEvent=nop, SetTexture=nop,Hide=function(f)f.shown=false end,Show=function(f)f.shown=true end}
 function f:IsShown()return self.shown end
 function f:SetText(v)self.text=v end
 return f
end
function CreateFrame(kind,_,parent)
 local f=widget()
 f.parent=parent
 f.SetParent=function(self,p)self.parent=p end
 f.SetFrameStrata=nop
 f.SetScript=function(self,k,v)self[k]=v end
 if kind=="Button" then control=f;controlCreates=controlCreates+1 end
 f.CreateLine=function()local line=widget();line.isLine=true;line.parent=f;widgetList[#widgetList+1]=line;return line end
 f.CreateFontString=function()local str=widget();str.isText=true;str.parent=f;widgetList[#widgetList+1]=str;return str end
 f.CreateTexture=widget;return f
end
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
C_Minimap={GetViewRadius=function()return 150 end}
function GetMinimapShape()return "SQUARE" end
-- Published chart rectangles for WoW Forever build 71139. Test points
-- independently sampled from dry terrain; not a claim about a live pin.
local chart={
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1446]={1446,1,3,1414,-10475,-7118.7495117188,-5875,-218.74998474121},
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},
}
local hostMap=1414
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return hostMap end,GetCanvas=function()return worldCanvas end,
 GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 4 end}
UIParent=widget()
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=1446,0,0,0,1449,0,0,0,1,"outdoors","Alliance",false,false,1
local crossProject="available"
local pin,nativePresentOverride,nativeClears,localClears=nil,false,0,0
local function norm(i,X,Y)
 local a=chart[i];if a then return (a[8]-Y)/(a[8]-a[6]),(a[7]-X)/(a[7]-a[5])end
end
local function vec(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=vec
local function onMap(i,X,Y)
 local u,v=norm(i,X,Y)
 if u and u>=0 and u<=1 and v>=0 and v<=1 then return vec(u,v)end
end
C_Map={
 GetBestMapForUnit=function()return m end,
 GetMapInfo=function(i)local a=chart[i];if a then return {mapType=a[3],parentMapID=a[4]}end end,
 GetMapWorldSize=function(i)local a=chart[i];if a then return a[8]-a[6],a[7]-a[5]end end,
 GetPlayerMapPosition=function(i)return onMap(i,x,y)end,
 GetMapPosFromWorldPos=function(w,p,i)
  local X,Y=p:GetXY()
  if crossProject=="not-ready" then return end
  if i then
   if not chart[i] or chart[i][2]~=w then return end
   return i,onMap(i,X,Y)
  end
  local best,vec
  for k,r in pairs(chart) do
   local v=r[2]==w and r[3]==3 and onMap(k,X,Y)
   if v and (not best or k<best) then best,vec=k,v end
  end
  return best,vec
 end,
 GetWorldPosFromMapPos=function(i,p)
  local a=chart[i];if not a then return end
  local U,V=p:GetXY();return a[2],vec(a[7]-(a[7]-a[5])*V,a[8]-(a[8]-a[6])*U)
 end,
 HasUserWaypoint=function()return pin~=nil or nativePresentOverride end,
 GetUserWaypoint=function()return pin end,
 ClearUserWaypoint=function()nativeClears=nativeClears+1;pin=nil end,
}
function UnitPosition() return x,y,z,world end
local clientBuild="71139"
function GetBuildInfo()return "1.60.1",clientBuild end
function UnitFactionGroup()return side end
function IsIndoors()return indoors end
function IsInInstance()return instance end
function GetTime()return t end
local q={}
C_Timer={After=function(_,f)q[#q+1]=f end}
local function drain()
 local callbacks=0
 while #q>0 do callbacks=callbacks+1;assert(callbacks<2500,"cooperative callback cap");table.remove(q,1)()end
 return callbacks
end
function AT.GetQuestNavigationID()return 2605 end -- pin override must win
for _,f in ipairs({"Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end


-- Raw signed world-1 tile 33_46 cell 24365 at this Un'Goro native pin:
-- Four spans, standable WMO layers z=-274.042938 and -259.951324, plus
-- a low-clearance ground span and a blocked span in between. The baked
-- 67-cell atlas marks this pin layered/transit-only, not a route endpoint.
local start={-8359.92,-3129.1697852203574,8.629}
local targetX,targetY=-7665.95305844725,-628.0966295348973
local zLow,zHigh=-274.0429382324219,-259.9513244628906
m,tm,world=1446,1449,1
x,y,z=unpack(start)
local function newPin(a,b)return {uiMapID=tm,position=assert(onMap(tm,a,b))} end
local function nowPin(a,b)
 pin=newPin(a,b)
 AT.CancelQuestWalking();t=t+40;update()
 return pin
end
local function lines()
 local a,b=0,0
 for _,f in ipairs(widgetList)do
  if f.isLine and f.shown and f.parent.shown then
   if f.parent.parent==worldCanvas then b=b+1 else a=a+1 end
  end
 end
 return a,b
end
AT.InitQuestRoute()
for _,faction in ipairs({"Alliance","Horde"})do
 side=faction
 m=1446;x,y,z=unpack(start)
 local before=nativeClears
 local selected=nowPin(targetX,targetY)
 local a,b=lines()
 assert(AT.worldStatus=="offmesh" and a==0 and b==0,"stacked goal not a walking route")
 m=1449;x,y=targetX,targetY
 for _,height in ipairs({zLow,zHigh}) do
  z=height;t=t+.35;AT.RefreshQuestRoute()
  -- Identical XY within the 3 yd fallback threshold. No requested Z was
  -- supplied by the native pin, so neither sampled floor can prove arrival.
  for n=1,2 do AT.UpdateNativeWaypointArrival() end
  assert(pin==selected and nativeClears==before,"unverified stacked pin was auto-cleared on one of its floors")
  local a,b=lines()
  assert(a==0 and b==0 and AT.GetWalkingNavigationID()==-1,"must neither publish false path nor let automatic quest override pin")
 end
 assert(control and control.shown)
 control.OnClick()
 assert(not pin and nativeClears==before+1 and AT.GetWalkingNavigationID()==2605,"explicit manual clear must remain available")
end
-- Verified dry-to-dry local route must still draw, and Native exact arrival
-- remains accepted and advances the focus after exactly two samples.
local ax,ay,az=-6275.98648349605,-1557.9065835204801,-230.812
m=1449;x,y,z=-6267.846484033159,-1559.386583447238,az
local dryPin=nowPin(ax,ay)
assert(AT.WaypointArrivalReached({map=tm,x=.5,y=.5},3.0001,true)==false,"do not widen native arrival")
local dryMini,dryWorld=lines()
assert(AT.worldStatus=="routed" and dryMini>0 and dryWorld>0,"known dry route must still draw both maps")
-- These neighboring coarse points both sit on the same surveyed open floor.
-- The current compass route may stop drawing within its visual trim radius;
-- arrival still must require an unchanged close native pin twice.
x,y=ax,ay
AT.RefreshQuestRoute()
local before=nativeClears
AT.UpdateNativeWaypointArrival();assert(pin==dryPin and nativeClears==before)
assert(AT.UpdateNativeWaypointArrival() and not pin and nativeClears==before+1)
-- No atlas match/mismatched build is deliberately neutral, not evidence
-- to guess a floor or change the longstanding tiny-distance fallback.
clientBuild="79999"
m=1449;x,y,z=targetX,targetY,zLow
local unknown=nowPin(targetX,targetY)
AT.UpdateNativeWaypointArrival();assert(pin==unknown)
assert(AT.UpdateNativeWaypointArrival() and not pin)
print("PASS stacked native 2D pin stays selected on both measured floors/factions; ordinary, manual and no-matching-atlas arrivals retain behavior")
