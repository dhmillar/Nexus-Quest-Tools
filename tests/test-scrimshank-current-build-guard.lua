-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local root="NQT"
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
 [1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121},
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},
}
local hostMap=1414
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return hostMap end,GetCanvas=function()return worldCanvas end}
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
local hidePosition
local pinPresent=false
local callsClear=0
C_Map={
 GetBestMapForUnit=function()return m end,
 GetMapInfo=function(i)local a=chart[i];if a then return {mapType=a[3],parentMapID=a[4]}end end,
 GetMapWorldSize=function(i)local a=chart[i];if a then return a[8]-a[6],a[7]-a[5]end end,
 GetPlayerMapPosition=function(i)if not hidePosition then return onMap(i,x,y)end end,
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
 HasUserWaypoint=function()return pinPresent end,
 GetUserWaypoint=function()if pinPresent then return {uiMapID=tm,position=onMap(tm,tx,ty)}end end,
 ClearUserWaypoint=function()callsClear=callsClear+1;pinPresent=false end,
}
local Secret={}
function issecretvalue(v)return v==Secret end
local hideZ,offsetPosition,swapAxis
function UnitPosition()
 if swapAxis then return y,x,z,world end
 return x+(offsetPosition or 0),y,hideZ and Secret or z,world
end
local clientBuild="71309"
function GetBuildInfo()return "1.60.1",clientBuild end
function UnitFactionGroup()return side end
function IsIndoors()return indoors end
function IsInInstance()return instance end
function GetTime()return t end
local q={}
local function jobs()return q end
C_Timer={After=function(_,f)q[#q+1]=f end}
local function drain()
 local callbacks=0
 while #q>0 do callbacks=callbacks+1;assert(callbacks<2500,"cooperative callback cap");table.remove(q,1)()end
 return callbacks
end
function AT.GetQuestNavigationID() return 10,"order" end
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
 world=chart[m][2];hostMap=chart[m][4];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
 AT.CancelQuestWalking();t=t+40
 local nav,d=AT.GetWalkingNavigationID();if pinPresent then assert(nav==-1 and d=="waypoint") end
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
 elseif indoors or instance then assert(called==prev and (status=="interior" or status=="projection" or status=="planning" or status=="no_quest" or status=="hostile_settlement"),"open dry or cave guard bypassed") end
 return status,path,miniLines,worldLines,n
end
AT.InitQuestRoute()




local objective={map=1446,x=.5596,y=.7124}
local completed=false
local held=true
local active=10
local side="Alliance"
AT.GetQuestNavigationID=function() return active,"order" end
AT.GetFocusedQuestRouteTargets=function() return active,{objective} end
C_QuestLog={IsOnQuest=function(q)return held and q==10 end,GetQuestObjectives=function()
 return {{type="item",finished=completed,numFulfilled=completed and 1 or 0,numRequired=1,objectiveID=380049}}
end}
C_QuestLog.GetNextWaypointForMap=function(q,map)
 if q==active and map==objective.map then return objective.x,objective.y end
end
AT.GetFocusedQuestRoutePoint=function() return active,objective.map,objective.x,objective.y end
function GetTaskInfo() return true end -- staging must not treat the entire cave blob as arrival
local function anyLines(parent)
 for _,a in ipairs(widgetList)do if a.isLine and a.shown and a.parent.shown
    and (a.parent.parent==worldCanvas)==parent then return true end end
end
local function check(side)
 assert(AT.GetWalkingNavigationID()==10)
 t=t+45; update()
 assert(AT.worldStatus=="routed",AT.worldStatus or "nil")
 local snap=assert(AT.snapshot)
 assert(snap.caveStaging and snap.selected==objective and snap.path.yards>1000)
 assert(anyLines(true) and anyLines(false))
 return snap
end
m,x,y,z,hostMap=1446,-8754.3,-2268.8,0,1414
local snap=check("Alliance")
local finish=snap.path.waypoints[#snap.path.waypoints]
local _,vec=C_Map.GetWorldPosFromMapPos(finish.map,CreateVector2D(finish.x,finish.y))
local ax,ay=vec:GetXY()
assert(math.abs(ax+9134.328358209)<.001 and math.abs(ay+4095.5223880597)<.001)
x,y=ax,ay; t=t+1; update()
assert(AT.worldStatus=="cave_staging" and not anyLines(true) and not anyLines(false))
assert(AT.snapshot.selected==objective and not AT.snapshot.path and callsClear==0)
AT.UpdateNativeWaypointArrival();assert(callsClear==0)
indoors=true;update();assert(AT.worldStatus=="interior" and not anyLines(true) and not anyLines(false))
indoors=false;x,y=-8754.3,-2268.8;completed=true;update();assert(not (AT.snapshot and AT.snapshot.caveStaging))
held=false;completed=false;update();assert(not (AT.snapshot and AT.snapshot.caveStaging))
held=true;clientBuild="other";update();assert(not (AT.snapshot and AT.snapshot.caveStaging))
clientBuild="71309";objective={map=1446,x=.6,y=.6};update();assert(not (AT.snapshot and AT.snapshot.caveStaging))
objective={map=1446,x=.5596,y=.7124};active=11;update();assert(not (AT.snapshot and AT.snapshot.caveStaging))
active=10;print("actual quest walking + map renderers stage, no arrival/geometry at anchor and no invalid disclosure")
-- Run the genuine QuestLog target provider (navigation focus selection mocked).
local _,prior=AT.GetQuestRouteStatus()
mod("Quests")
AT.GetQuestNavigationID=function() return active,"order" end
C_QuestLog.GetNextWaypointForMap=function() return .5597,.7123 end
C_QuestLog.GetQuestsOnMap=function() return {} end
local hasNative=true
local nx,ny=.5597,.7123
C_QuestLog.GetNextWaypointForMap=function() if hasNative then return nx,ny end end
local wrongItem=false
local liveItem,liveObjective=8593,nil
C_QuestLog.GetQuestObjectives=function()
 return {{type="item",finished=false,numFulfilled=0,numRequired=1,itemID=wrongItem and 8594 or liveItem,objectiveID=liveObjective}}
end
local a,retained=AT.GetScrimshankStagingTarget(10,1446)
assert(a and retained.x==.5597 and retained.y==.7123)
hasNative=false
assert(not AT.GetScrimshankStagingTarget(10,1446),"71309 must not reuse a static marker without native position")
wrongItem=true
assert(not AT.GetScrimshankStagingTarget(10,1446))
wrongItem=false;hasNative=true
nx,ny=.61,.6; assert(not AT.GetScrimshankStagingTarget(10,1446))
nx,ny=.5597,.7123; m=1449; assert(not AT.GetScrimshankStagingTarget(10,1446)); m=1446
x,y=-8754.3,-2268.8
update()
assert(AT.worldStatus=="routed",AT.worldStatus or "none")
assert(AT.snapshot.caveStaging and AT.snapshot.selected.x==.5597 and AT.snapshot.selected.y==.7123)
-- On the new build, do not resurrect staging from a text-only row
-- or a conflicting current native identity.
liveItem=nil;liveObjective=nil
assert(not AT.GetScrimshankStagingTarget(10,1446))
liveObjective=380049
assert(AT.GetScrimshankStagingTarget(10,1446))
liveItem=8593;liveObjective=380050
assert(not AT.GetScrimshankStagingTarget(10,1446))
liveObjective=380049
clientBuild="71310"
assert(not AT.GetScrimshankStagingTarget(10,1446))
clientBuild="71309"
pinPresent=true;tm,tx,ty=1446,-8755,-2275
update()
assert(not (AT.snapshot and AT.snapshot.caveStaging))
assert(callsClear==0)
print("current Quests target provider: native waypoint mandatory, disproven item, existing user pin priority")
