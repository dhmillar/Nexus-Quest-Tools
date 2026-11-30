-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local root=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(root.."/"..f..".lua"))("NQT",AT)end
local function nop()end
local widgetList={}
local function widget()
 local f={shown=false,SetPoint=nop,ClearAllPoints=nop,SetAllPoints=nop,SetSize=nop,SetFrameLevel=nop, EnableMouse=nop,
  SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetStartPoint=nop,SetEndPoint=nop,SetScript=nop,RegisterEvent=nop,UnregisterEvent=nop, SetTexture=nop,Hide=function(f)f.shown=false end,Show=function(f)f.shown=true end}
 function f:IsShown()return self.shown end
 function f:SetText(v)self.text=v end
 return f
end
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return 1425 end,GetCanvas=function()return worldCanvas end}
function CreateFrame(_,_,parent)
 local f=widget();f.parent=parent
 f.CreateLine=function()local line=widget();line.isLine=true;line.parent=f;widgetList[#widgetList+1]=line;return line end
 f.CreateFontString=function()local str=widget();str.isText=true;str.parent=f;widgetList[#widgetList+1]=str;return str end
 f.CreateTexture=widget;return f
end
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
C_Minimap={GetViewRadius=function()return 150 end}
function GetMinimapShape()return "SQUARE" end
 local chart={
 [1425]={1425.0,0.0,3.0,1415.0,-1100.0,-5425.0,1466.6666259766,-1575.0},
}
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
local worldRender=assert(AT.RenderWorldQuestRoute)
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
 for _,a in ipairs(widgetList)do
  if a.isLine and a.shown and a.parent.shown then
   if a.parent.parent==worldCanvas then worldLines=worldLines+1
   elseif a.parent.parent==Minimap then miniLines=miniLines+1
   else error("visible line has unknown host") end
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
 local strings={};for k in pairs(cs) do strings[#strings+1]=k end;table.sort(strings)
 return status,path,miniLines,worldLines
end
AT.InitQuestRoute()
local cases={
 {"east-shelf-13565-13732-out",1425,-545.273631840796,-3856.716417910448,230.564697265625,1425,-433.8308457711443,-3888.5572139303486,115.9022469935207,"dryCell","independent 71139 dry floor","outdoors"},
 {"east-shelf-13565-13732-back",1425,-433.8308457711443,-3888.5572139303486,215.86077880859375,1425,-545.273631840796,-3856.716417910448,115.9022469935207,"dryCell","independent 71139 dry floor","outdoors"},
 {"east-shelf-13565-13886-out",1425,-545.273631840796,-3856.716417910448,230.564697265625,1425,-425.87064676616916,-3832.8358208955224,121.76763017535013,"dryCell","independent 71139 dry floor","outdoors"},
 {"east-shelf-13565-13886-back",1425,-425.87064676616916,-3832.8358208955224,238.35113525390625,1425,-545.273631840796,-3856.716417910448,121.76763017535013,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-10661-13194-1-out",1425.0,342.9,-4103.3,120.41357421875,1425.0,130.9,-4716.8,649.096,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-10661-13194-1-back",1425.0,130.9,-4716.8,12.983413696289062,1425.0,342.9,-4103.3,649.096,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-13565-13732-6-out",1425.0,-465.0,-3967.0,203.2122802734375,1425.0,-544.3,-3859.1,133.906,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-13565-13732-6-back",1425.0,-544.3,-3859.1,230.564697265625,1425.0,-465.0,-3967.0,133.906,"dryCell","independent 71139 dry floor","outdoors"},
 {"off-witness-13732",1425,-545.273631840796,-3856.716417910448,230.564697265625,1425,-433.5308457711443,-3888.5572139303486,116.2},
 {"off-witness-13886",1425,-544.973631840796,-3856.716417910448,230.564697265625,1425,-425.87064676616916,-3832.8358208955224,121.5},
}
local stock=os.getenv("NQT_EXPECT_STOCK")=="1"
local n=0
for _,r in ipairs(cases) do
 for _, faction in ipairs({"Alliance","Horde"}) do
  local name=r[1]
  local expected
  if name:match("^east%-shelf") and not stock then expected=name:match("13886") and 167.298 or 389.474
  elseif name:match("10661%-13194") then expected=0 end
  local state,path,miniLines,worldLines=run(r,"outdoors",faction)
  if expected then
   assert(state=="routed" and path and #path.waypoints>2 and miniLines>0 and worldLines>0,name..": expected measured route and map and minimap lines, got "..tostring(state).."/"..miniLines.."/"..worldLines)
   if expected>0 then assert(math.abs(path.yards-expected)<.005,name..": geometry changed") end
  else
   assert(state=="unreachable" and not path and miniLines==0 and worldLines==0,name..": unsafe unproved route")
  end
  n=n+1
 end
end
for _,r in ipairs({cases[1],cases[3]}) do
 local state,path,miniLines,worldLines=run(r,"indoors","Alliance")
 assert(state=="interior" and not path and miniLines==0 and worldLines==0,r[1]..": route escaped indoor gate")
end
print(("Passed %d exact native-pin caller/dual-renderer checks and 2 indoor guards (%s)"):format(n,stock and "stock" or "candidate"))
