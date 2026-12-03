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
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766},
 [1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},
}
local hostMap=1415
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

-- Native lookup returns no waypoint; API v5 module supplies an owned pin.
-- Mock the OpenMap boundary, not routing, trim or renderer logic.
m,x,y,z,tm,tx,ty=1417,-1593.9,-1803.9,73.55554962158203,1424,-1177.8,-1228
world,hostMap=0,1415
local u,v=norm(tm,tx,ty)
local owned,clearMode,readCount,replaceDuringAction,readBroken,questRefresh=true,"fail",0,false,false,0
local unreadableOwned=false
local function readPoint()
 readCount=readCount+1
 if readBroken then error("private position") end
 if owned and unreadableOwned then return nil,nil,nil,true end
 if owned then return tm,u+(replaceDuringAction and (readCount%2)*.00001 or 0),v,true end
end
local function clearLocal(...)
 assert(select("#",...)==0,"documented OpenMap module method is called without self")
 localClears=localClears+1
 if clearMode=="throw" then error("OpenMap unavailable") end
 if clearMode=="opaque" then owned=false;readBroken=true;return end
 if clearMode=="clear" then owned=false end
end
local addon={WaypointPoint=readPoint,ClearPin=clearLocal}
OpenMapAPI={major=1,version=5}
OpenMap={GetModule=function(_,key) if key=="worldmap" then return addon end end}
local autoPoint
function AT.GetFocusedQuestRouteTargets()
 return 2605,autoPoint and {autoPoint} or {},{}
end
function AT.RefreshQuests()questRefresh=questRefresh+1 end
local function counts()
 local a,b=0,0
 for _,f in ipairs(widgetList) do
  if f.isLine and f.shown and f.parent.shown then
   if f.parent.parent==worldCanvas then b=b+1 else a=a+1 end
  end
 end
 return a,b
end
local function display()
 local a,b=counts()
 assert(a>3 and b>3,"real walking geometry must be visible on both surfaces: "..a.."/"..b)
end
AT.InitQuestRoute();update()
assert(AT.GetWalkingNavigationID()==-1 and AT.snapshot and AT.snapshot.selected.map==tm and AT.snapshot.selected.x==u)
assert(AT.worldStatus=="routed" and math.abs(AT.snapshot.path.yards-1441.262)<.003)
display()
autoPoint=AT.snapshot.path.waypoints[8]
assert(autoPoint.map==m,"independent auto objective fixture must be a regular local start-chart cell")
assert(control and control.shown and control.text=="Clear Waypoint","an active OpenMap-only route has no usable NQT Clear Waypoint button")
assert(controlCreates==1)
-- Owner flag is positively known even though the coordinates are not.
-- Keep automatic quest and temporary town pins from taking over the map.
local untrackCount=0
local priorTown,priorUntrack=AT.GetTownServiceWaypoint,AT.UntrackTownService
AT.GetTownServiceWaypoint=function()return {map=m,x=.42,y=.37} end
AT.UntrackTownService=function()untrackCount=untrackCount+1 end
unreadableOwned=true
assert(AT.HasPriorityWaypoint() and AT.HasNavigationWaypoint())
assert(AT.GetSelectedUserWaypoint()==nil,"a temporarily unreadable manual pin may not become the old town pin")
local watched,navKind=AT.GetWalkingNavigationID()
assert(watched==-1 and navKind=="waypoint","keep explicit manual pin ownership until valid coordinates resume")
assert(not AT.ClearNavigationWaypoint(nil,true) and untrackCount==0 and localClears==0 and questRefresh==0,
 "an unreadable manual pin must not clear another owner")
assert(AT.GetWorldWaypointClearTarget()==nil)
update()
local blankMini,blankWorld=counts()
assert(blankMini==0 and blankWorld==0,"do not draw stale or guessed geometry for the unreadable pin")
AT.GetTownServiceWaypoint,AT.UntrackTownService=priorTown,priorUntrack
unreadableOwned=false
update()
assert(AT.GetSelectedUserWaypoint().x==u and AT.GetWalkingNavigationID()==-1 and control.shown)
display()
print("PASS positive manual pin ownership survives unreadable coordinates; no fallback or collateral clear")

-- Arrival only reads the native waypoint. Even repeated samples can't clear this addon-owned pin.
for _=1,3 do AT.UpdateNativeWaypointArrival() end
assert(owned and localClears==0 and nativeClears==0)
assert(not AT.ClearNavigationWaypoint({map=tm,x=u,y=v}) and owned and localClears==0,
 "a raced native arrival must not clear a newly surfaced local waypoint")
-- Button's actual click handler reads owner again immediately before calling.
replaceDuringAction=true
assert(not AT.ClearNavigationWaypoint(nil,true) and owned and localClears==0 and questRefresh==0)
replaceDuringAction=false
addon.ClearPin=nil
assert(not AT.ClearNavigationWaypoint(nil,true) and owned and localClears==0 and questRefresh==0)
addon.ClearPin=clearLocal
control.OnClick()
assert(owned and localClears==1 and questRefresh==0 and control.shown and AT.GetWalkingNavigationID()==-1)
clearMode="throw";control.OnClick()
assert(owned and localClears==2 and questRefresh==0 and control.shown and AT.GetWalkingNavigationID()==-1)
-- Opaque native presence has priority. Never touch the OpenMap module as fallback.
nativePresentOverride=true
assert(not AT.ClearNavigationWaypoint(nil,true) and owned and localClears==2 and nativeClears==1 and questRefresh==0)
nativePresentOverride=false
pin={uiMapID=tm,position=vec(u,v)}
assert(AT.ClearNavigationWaypoint({map=tm,x=u,y=v}) and not pin and owned)
assert(localClears==2 and nativeClears==2 and questRefresh==1 and AT.GetWalkingNavigationID()==-1)
-- A failed confirmation cannot report success or refresh/publish the auto quest.
clearMode="opaque";control.OnClick()
assert(localClears==3 and questRefresh==1 and readBroken)
owned=true;readBroken=false;clearMode="clear";update()
assert(control.shown and AT.GetWalkingNavigationID()==-1)
control.OnClick();update()
assert(not owned and localClears==4 and nativeClears==2 and questRefresh==2)
assert(AT.GetWalkingNavigationID()==2605 and AT.snapshot and AT.snapshot.quest==2605,"explicit verified clear must resume automatic quest route")
assert(not control.shown and controlCreates==1)
display()
-- Nearby Services also uses the general helper. Its existing behavior
-- must not gain permission to clear an independent OpenMap destination.
owned=true;update()
assert(AT.ClearNavigationWaypoint() and owned and localClears==4)
assert(AT.GetWalkingNavigationID()==-1 and control.shown)
print("PASS OpenMap manual pin, both renderers, clear identity/failure/ownership, and automatic route after explicit clear")
