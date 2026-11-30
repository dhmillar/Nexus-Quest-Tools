-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=true},char={}}
local function mod(f)assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local function nop()end
local widgetList={}
local function widget()
 local f={shown=false,SetPoint=nop,ClearAllPoints=nop,SetAllPoints=nop,SetSize=nop,SetFrameLevel=nop, EnableMouse=nop,
  SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetStartPoint=nop,SetEndPoint=nop,SetScript=nop,RegisterEvent=nop,UnregisterEvent=nop, SetTexture=nop,Hide=function(f)f.shown=false end,Show=function(f)f.shown=true end}
 function f:IsShown()return self.shown end
 function f:SetText(v)self.text=v end
 return f
end
function CreateFrame(_,_,parent)
 local f=widget()
 f.parent=parent
 f.CreateLine=function()local line=widget();line.isLine=true;line.parent=f;widgetList[#widgetList+1]=line;return line end
 f.CreateFontString=function()local str=widget();str.isText=true;str.parent=f;widgetList[#widgetList+1]=str;return str end
 f.CreateTexture=widget;return f
end
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
C_Minimap={GetViewRadius=function()return 150 end}
function GetMinimapShape()return "SQUARE" end
-- Published chart rectangles for WoW Forever build 71139. Test points
-- independently sampled from dry terrain; not a claim about a live pin.
local chart={[1413]={1413,1,3,1414,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062}}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return 1413 end,GetCanvas=function()return worldCanvas end}
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=1446,0,0,0,1449,0,0,0,1,"outdoors","Alliance",false,false,1
local crossProject="available"
local function norm(i,X,Y)
 local a=chart[i];if a then return (a[8]-Y)/(a[8]-a[6]),(a[7]-X)/(a[7]-a[5])end
end
local function vec(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=vec
local function onMap(i,X,Y)
 local u,v=norm(i,X,Y)
 if u and u>=0 and u<=1 and v>=0 and v<=1 then return vec(u,v)end
end
local hasNative=true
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
 HasUserWaypoint=function()return hasNative end,
 GetUserWaypoint=function()if not hasNative then return end;return {uiMapID=tm,position=onMap(tm,tx,ty)}end,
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

-- Devrak, Horde flight master #3615, same exact 71139 service observation.
m,tm,world,side=1413,1413,1,"Horde"
x,y,z=-378.1,-2594.1,96
tx,ty=-438.1,-2599.1
local owner={id=3615}
function AT.IsActiveTownServiceWaypoint()return owner~=nil end
function AT.GetTownServiceWaypoint()return owner end
AT.InitQuestRoute()

local before=(...)=="before"
local function state()
 local mini,wmap=0,0
 for _,a in ipairs(widgetList)do if a.isLine and a.shown and a.parent.shown then
  if a.parent.parent==worldCanvas then wmap=wmap+1 else mini=mini+1 end
 end end
 return AT.worldStatus,AT.snapshot and AT.snapshot.bearing==true,AT.snapshot and AT.snapshot.path,mini,wmap
end
local function expectBearing()
 local status,b,p,mini,wmap=state()
 assert((status=="planning" or status=="replan") and b and not p and mini>0 and wmap>0)
end
local function expectWalk(length)
 local status,b,p,mini,wmap=state()
 assert(status=="routed" and not b and p and math.abs(p.yards-length)<.01 and mini>2 and wmap>2)
end
expectBearing()
update();expectWalk(73.57327)
x,y,z=-378.1,-2534.1,98
for i=1,3 do
 t=t+.25;AT.RefreshQuestRoute()
 if before then expectBearing() else
  local status,b,p,mini,wmap=state()
  assert((status=="planning" or status=="replan") and not b and not p and mini==0 and wmap==0,
    "same service replaced a waiting route with visible straight bearing")
 end
end
-- Replacement with a distinct service owner at identical XY may show its own initial bearing.
owner={id=1}; t=t+.25; AT.RefreshQuestRoute(); expectBearing()
update();expectWalk(99.385345)
-- Changing the native destination to a separately witnessed flight master
-- (Bragok #16227, the Barrens) must not inherit Devrak's live pin lease.
tx,ty=-900.3,-3772.4;owner={id=16227};t=t+1;AT.RefreshQuestRoute();expectBearing()
hasNative=false; owner=nil; t=t+1;AT.RefreshQuestRoute();assert(not (AT.snapshot and AT.snapshot.bearing))
hasNative=true; owner={id=3615};tx,ty=-438.1,-2599.1;t=t+1;AT.RefreshQuestRoute();expectBearing()
AT.db.routeStraightFallback=false
tx,ty=-900.3,-3772.4;owner={id=16227};t=t+1;AT.RefreshQuestRoute()
local status,b,p,mini,wmap=state()
assert(not b,"fallback setting must still disable the straight bearing")
print("PASS real Devrak walks, same-pin replanning, new Bragok bearing and disabled fallback")

