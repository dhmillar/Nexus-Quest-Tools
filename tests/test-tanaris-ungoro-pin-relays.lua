-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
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
local chart={
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1446]={1446,1,3,1414,-10475,-7118.7495117188,-5875,-218.74998474121},
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},
}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return 1414 end,GetCanvas=function()return worldCanvas end}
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
 HasUserWaypoint=function()return true end,
 GetUserWaypoint=function()return {uiMapID=tm,position=onMap(tm,tx,ty)}end,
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
local function run(r,flag,faction,project)
 N,m,x,y,z,tm,tx,ty=r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8]
 world=chart[m][2];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
 AT.CancelQuestWalking();t=t+40
 local nav,d=AT.GetWalkingNavigationID();assert(nav==-1 and d=="waypoint")
 local prev=called
 local n=update()
 local status,path=AT.worldStatus,AT.snapshot and AT.snapshot.path
 local miniLines,worldLines=0,0
 for _,a in ipairs(widgetList) do
  if a.isLine and a.shown and a.parent.shown then
   if a.parent.parent==worldCanvas then worldLines=worldLines+1 else miniLines=miniLines+1 end
  end
 end
 local cs={}
 if path then
  local goal=AT.snapshot.selected;assert(goal and goal.map==tm,"cross-zone selected pin replaced or lost")
  assert(path.cumulativeYards[#path.waypoints]==path.yards,"path and measured distance must agree")
  for i,p in ipairs(path.waypoints) do
   cs[p.map]=true
   if i>1 then
    assert(path.cumulativeYards[i]>path.cumulativeYards[i-1],"strict progress")
    assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],p),"verified path cannot cross blocked settlements")
   end
  end
 elseif indoors or instance then assert(called==prev and status=="interior","open dry or cave guard bypassed") end
 return status,path,miniLines,worldLines,n
end
AT.InitQuestRoute()
local reporterLike={"dry-pin",1446,-8755.98,-2266.6698443481587,9.442,1449,-6275.98648349605,-1557.9065835204801}
local reverse={"reverse",1449,-6275.98648349605,-1557.9065835204801,-230.812,1446,-8755.98,-2266.6698443481587}
local cave={"cave",1446,-9152.04,-4079.989720037869,-45.216,1449,-7959.979705712881,-1809.1365710876153}
for _,who in ipairs({"Alliance","Horde"}) do
 for _,pin in ipairs({reporterLike,reverse}) do
  local status,path,mini,world,work=run(pin,"outdoors",who)
  assert(status=="routed" and path and path.yards>2579 and path.yards<4700,tostring(status))
  assert(mini>=4 and world>=4,"show the full walking geometry, not only distance or a straight bearing")
  assert(work<500,"exact gate must keep the regional solve bounded")
 end
end
assert(run(cave,"indoors","Alliance")=="interior")
assert(run(reporterLike,"instance","Alliance")=="interior")
local state,_,mini,world=run(reporterLike,"outdoors","Alliance","not-ready")
assert(state=="projection" and mini==0 and world==0,"no stale walking line with incomplete client projection")
assert(run(reporterLike,"outdoors","Alliance")=="routed")
print("PASS real Tanaris / Un'Goro dry pin on both maps, both directions and factions; caves and unavailable charts fail closed")

-- Exact terrain fixtures for new pin-only relays. Topology joins signed
-- groups; original native pin remains the goal, not a temporary portal pin.
local pirateToPylon={"pirate-pylon",1446,-7943.62,-5250.2296398132685,.575,1449,-7198.2730893066155,-2325.6565455260848}
local pylonToPirate={"pylon-pirate",1449,-7198.2730893066155,-2325.6565455260848,-230.5,1446,-7943.62,-5250.2296398132685}
local toAsh={"ash",1446,-9169.52,-3056.029790234395,34.546,1449,-7161.273091748021,-1339.2365943420164}
local south={"south-pocket",1446,-10268.92,-4033.7597232071194,.569,1449,-7843.553046728503,-2114.38655598141}
for _,who in ipairs({"Alliance","Horde"}) do
 for _,pin in ipairs({pirateToPylon,pylonToPirate,toAsh}) do
  local status,path,miniCount,worldCount,work=run(pin,"outdoors",who)
  assert(status=="routed" and path and path.yards>3000 and work<500, pin[1].." "..tostring(status))
  assert(miniCount>3 and worldCount>3,"show verified relay geometry on both actual renderers")
 end
 local status,path,miniCount,worldCount=run(south,"outdoors",who)
 assert(status=="unreachable" and not path and miniCount==0 and worldCount==0,"do not shortcut an unproven far-south gap")
end
-- Throttle/replace during active multi-component search. The asynchronous
-- previous destination may never publish after the user's native pin changes.
m,x,y,z,tm,tx,ty=pirateToPylon[2],pirateToPylon[3],pirateToPylon[4],pirateToPylon[5],pirateToPylon[6],pirateToPylon[7],pirateToPylon[8]
AT.CancelQuestWalking();t=t+50;AT.RefreshQuestRoute()
assert(#q>0,"nonblocking cooperative path")
table.remove(q,1)()
tm,tx,ty=south[6],south[7],south[8]
update()
if AT.snapshot then
 local ex,ey=norm(tm,tx,ty)
 assert(AT.snapshot.selected.map==tm and AT.snapshot.selected.x==ex and AT.snapshot.selected.y==ey,"no stale pin/destination")
end
local old=AT.NQTDB.MapPinDryLinks
AT.NQTDB.MapPinDryLinks=nil
local status,path,miniCount,worldCount=run(pirateToPylon,"outdoors","Alliance")
assert(status=="unreachable" and not path and miniCount==0 and worldCount==0,"without verified relay there is no replacement bearing")
AT.NQTDB.MapPinDryLinks=old
assert(run(pirateToPylon,"outdoors","Alliance")=="routed")
print("PASS asymmetric relay roles, exact pin identity, both map surfaces, both factions, south pocket, missing signed data, and replaced pin isolation")
