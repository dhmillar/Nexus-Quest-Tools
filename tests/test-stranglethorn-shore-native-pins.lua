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
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531},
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
function IsSwimming()return mode=="swimming" end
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
 world=chart[m][2];hostMap=chart[m][4];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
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


local cases={
 {"rank-1-out",1434,-12651.4,-103.9,15.744902610778809,1434,-12482.3,-95.9,"Alliance","routed",791.067,3},
 {"rank-1-out",1434,-12651.4,-103.9,15.744902610778809,1434,-12482.3,-95.9,"Horde","routed",791.067,3},
 {"rank-1-back",1434,-12482.3,-95.9,18.0069637298584,1434,-12651.4,-103.9,"Alliance","routed",791.067,3},
 {"rank-1-back",1434,-12482.3,-95.9,18.0069637298584,1434,-12651.4,-103.9,"Horde","routed",791.067,3},
 {"diverse-main-2-out",1434,-12710.9,-207.2,38.245811462402344,1434,-12476,-122.4,"Alliance","routed",781.41,3},
 {"diverse-main-2-out",1434,-12710.9,-207.2,38.245811462402344,1434,-12476,-122.4,"Horde","routed",781.41,3},
 {"diverse-main-2-back",1434,-12476,-122.4,14.339967727661133,1434,-12710.9,-207.2,"Alliance","routed",781.41,4},
 {"diverse-main-2-back",1434,-12476,-122.4,14.339967727661133,1434,-12710.9,-207.2,"Horde","routed",781.41,4},
 {"diverse-main-3-out",1434,-12713,116.2,7.27034330368042,1434,-12412.9,137.6,"Alliance","hostile_settlement",0,0},
 {"diverse-main-3-out",1434,-12713,116.2,7.27034330368042,1434,-12412.9,137.6,"Horde","routed",1275.839,9},
 {"diverse-main-3-back",1434,-12412.9,137.6,3.7211921215057373,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-main-3-back",1434,-12412.9,137.6,3.7211921215057373,1434,-12713,116.2,"Horde","routed",1275.839,8},
 {"diverse-main-4-out",1434,-12754.4,89.9,11.580573081970215,1434,-12482.3,-95.9,"Alliance","routed",1032.936,6},
 {"diverse-main-4-out",1434,-12754.4,89.9,11.580573081970215,1434,-12482.3,-95.9,"Horde","routed",1032.936,6},
 {"diverse-main-4-back",1434,-12482.3,-95.9,18.0069637298584,1434,-12754.4,89.9,"Alliance","routed",1032.936,5},
 {"diverse-main-4-back",1434,-12482.3,-95.9,18.0069637298584,1434,-12754.4,89.9,"Horde","routed",1032.936,5},
 {"diverse-main-5-out",1434,-12820.9,143.4,21.638545989990234,1434,-12412.9,137.6,"Alliance","hostile_settlement",0,0},
 {"diverse-main-5-out",1434,-12820.9,143.4,21.638545989990234,1434,-12412.9,137.6,"Horde","routed",1324.166,10},
 {"diverse-main-5-back",1434,-12412.9,137.6,3.7211921215057373,1434,-12820.9,143.4,"Alliance","hostile_settlement",0,0},
 {"diverse-main-5-back",1434,-12412.9,137.6,3.7211921215057373,1434,-12820.9,143.4,"Horde","routed",1324.166,6},
 {"diverse-main-6-out",1434,-12707.3,-476.3,30.229536056518555,1434,-12476,-122.4,"Alliance","routed",786.639,3},
 {"diverse-main-6-out",1434,-12707.3,-476.3,30.229536056518555,1434,-12476,-122.4,"Horde","routed",786.639,3},
 {"diverse-main-6-back",1434,-12476,-122.4,14.339967727661133,1434,-12707.3,-476.3,"Alliance","routed",786.639,3},
 {"diverse-main-6-back",1434,-12476,-122.4,14.339967727661133,1434,-12707.3,-476.3,"Horde","routed",786.639,3},
 {"diverse-main-7-out",1434,-12448.3,-751.7,37.07835388183594,1434,-12476,-122.4,"Alliance","routed",797.896,3},
 {"diverse-main-7-out",1434,-12448.3,-751.7,37.07835388183594,1434,-12476,-122.4,"Horde","routed",797.896,3},
 {"diverse-main-7-back",1434,-12476,-122.4,14.339967727661133,1434,-12448.3,-751.7,"Alliance","routed",797.896,5},
 {"diverse-main-7-back",1434,-12476,-122.4,14.339967727661133,1434,-12448.3,-751.7,"Horde","routed",797.896,5},
 {"diverse-main-8-out",1434,-11933.1,-580.9,16.910655975341797,1434,-12476,-122.4,"Alliance","routed",757.861,2},
 {"diverse-main-8-out",1434,-11933.1,-580.9,16.910655975341797,1434,-12476,-122.4,"Horde","routed",757.861,2},
 {"diverse-main-8-back",1434,-12476,-122.4,14.339967727661133,1434,-11933.1,-580.9,"Alliance","routed",757.861,2},
 {"diverse-main-8-back",1434,-12476,-122.4,14.339967727661133,1434,-11933.1,-580.9,"Horde","routed",757.861,2},
 {"diverse-main-9-out",1434,-12450.9,-884.9,40.44404220581055,1434,-12476,-122.4,"Alliance","routed",931.854,5},
 {"diverse-main-9-out",1434,-12450.9,-884.9,40.44404220581055,1434,-12476,-122.4,"Horde","routed",931.854,5},
 {"diverse-main-9-back",1434,-12476,-122.4,14.339967727661133,1434,-12450.9,-884.9,"Alliance","routed",931.854,5},
 {"diverse-main-9-back",1434,-12476,-122.4,14.339967727661133,1434,-12450.9,-884.9,"Horde","routed",931.854,5},
 {"diverse-main-10-out",1434,-12156.8,-823.5,42.638519287109375,1434,-12476,-122.4,"Alliance","routed",869.538,3},
 {"diverse-main-10-out",1434,-12156.8,-823.5,42.638519287109375,1434,-12476,-122.4,"Horde","routed",869.538,3},
 {"diverse-main-10-back",1434,-12476,-122.4,14.339967727661133,1434,-12156.8,-823.5,"Alliance","routed",869.538,7},
 {"diverse-main-10-back",1434,-12476,-122.4,14.339967727661133,1434,-12156.8,-823.5,"Horde","routed",869.538,7},
 {"diverse-main-11-out",1434,-12086.5,-838.7,39.722190856933594,1434,-12476,-122.4,"Alliance","routed",901.944,4},
 {"diverse-main-11-out",1434,-12086.5,-838.7,39.722190856933594,1434,-12476,-122.4,"Horde","routed",901.944,4},
 {"diverse-main-11-back",1434,-12476,-122.4,14.339967727661133,1434,-12086.5,-838.7,"Alliance","routed",901.944,8},
 {"diverse-main-11-back",1434,-12476,-122.4,14.339967727661133,1434,-12086.5,-838.7,"Horde","routed",901.944,8},
 {"diverse-main-12-out",1434,-12333.6,-957.7,12.126505851745605,1434,-12476,-122.4,"Alliance","routed",1063.88,6},
 {"diverse-main-12-out",1434,-12333.6,-957.7,12.126505851745605,1434,-12476,-122.4,"Horde","routed",1063.88,6},
 {"diverse-main-12-back",1434,-12476,-122.4,14.339967727661133,1434,-12333.6,-957.7,"Alliance","routed",1063.88,17},
 {"diverse-main-12-back",1434,-12476,-122.4,14.339967727661133,1434,-12333.6,-957.7,"Horde","routed",1063.88,17},
 {"diverse-coast-13-out",1434,-12713,116.2,7.27034330368042,1434,-12399.3,163.5,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-13-out",1434,-12713,116.2,7.27034330368042,1434,-12399.3,163.5,"Horde","routed",1283.8,8},
 {"diverse-coast-13-back",1434,-12399.3,163.5,3.0550761222839355,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-13-back",1434,-12399.3,163.5,3.0550761222839355,1434,-12713,116.2,"Horde","routed",1283.8,8},
 {"diverse-coast-14-out",1434,-12713,116.2,7.27034330368042,1434,-12396.4,164.3,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-14-out",1434,-12713,116.2,7.27034330368042,1434,-12396.4,164.3,"Horde","routed",1283.8,8},
 {"diverse-coast-14-back",1434,-12396.4,164.3,2.930330753326416,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-14-back",1434,-12396.4,164.3,2.930330753326416,1434,-12713,116.2,"Horde","routed",1283.8,8},
 {"diverse-coast-15-out",1434,-12713,116.2,7.27034330368042,1434,-12396.7,169.4,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-15-out",1434,-12713,116.2,7.27034330368042,1434,-12396.7,169.4,"Horde","routed",1291.76,8},
 {"diverse-coast-15-back",1434,-12396.7,169.4,3.067326307296753,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-15-back",1434,-12396.7,169.4,3.067326307296753,1434,-12713,116.2,"Horde","routed",1291.76,8},
 {"diverse-coast-16-out",1434,-12713,116.2,7.27034330368042,1434,-12395.2,170.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-16-out",1434,-12713,116.2,7.27034330368042,1434,-12395.2,170.2,"Horde","routed",1291.76,8},
 {"diverse-coast-16-back",1434,-12395.2,170.2,2.8616209030151367,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-16-back",1434,-12395.2,170.2,2.8616209030151367,1434,-12713,116.2,"Horde","routed",1291.76,8},
 {"diverse-coast-17-out",1434,-12651.4,-103.9,15.744902610778809,1434,-12368.4,85.7,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-17-out",1434,-12651.4,-103.9,15.744902610778809,1434,-12368.4,85.7,"Horde","routed",915.368,3},
 {"diverse-coast-17-back",1434,-12368.4,85.7,4.17611837387085,1434,-12651.4,-103.9,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-17-back",1434,-12368.4,85.7,4.17611837387085,1434,-12651.4,-103.9,"Horde","routed",915.368,3},
 {"diverse-coast-18-out",1434,-12713,116.2,7.27034330368042,1434,-12351.9,169.8,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-18-out",1434,-12713,116.2,7.27034330368042,1434,-12351.9,169.8,"Horde","routed",1314.275,11},
 {"diverse-coast-18-back",1434,-12351.9,169.8,3.1095306873321533,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-18-back",1434,-12351.9,169.8,3.1095306873321533,1434,-12713,116.2,"Horde","routed",1314.275,9},
 {"diverse-coast-19-out",1434,-12713,116.2,7.27034330368042,1434,-12350.5,164.7,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-19-out",1434,-12713,116.2,7.27034330368042,1434,-12350.5,164.7,"Horde","routed",1310.977,12},
 {"diverse-coast-19-back",1434,-12350.5,164.7,3.1607577800750732,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-19-back",1434,-12350.5,164.7,3.1607577800750732,1434,-12713,116.2,"Horde","routed",1310.977,9},
 {"diverse-coast-20-out",1434,-12713,116.2,7.27034330368042,1434,-12350.4,166.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-20-out",1434,-12713,116.2,7.27034330368042,1434,-12350.4,166.2,"Horde","routed",1310.977,12},
 {"diverse-coast-20-back",1434,-12350.4,166.2,3.1607577800750732,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-20-back",1434,-12350.4,166.2,3.1607577800750732,1434,-12713,116.2,"Horde","routed",1310.977,9},
 {"diverse-coast-21-out",1434,-12713,116.2,7.27034330368042,1434,-12350.6,170.7,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-21-out",1434,-12713,116.2,7.27034330368042,1434,-12350.6,170.7,"Horde","routed",1314.275,11},
 {"diverse-coast-21-back",1434,-12350.6,170.7,3.1095306873321533,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-21-back",1434,-12350.6,170.7,3.1095306873321533,1434,-12713,116.2,"Horde","routed",1314.275,9},
 {"diverse-coast-22-out",1434,-12713,116.2,7.27034330368042,1434,-12346.6,166.7,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-22-out",1434,-12713,116.2,7.27034330368042,1434,-12346.6,166.7,"Horde","routed",1310.977,12},
 {"diverse-coast-22-back",1434,-12346.6,166.7,3.070908308029175,1434,-12713,116.2,"Alliance","hostile_settlement",0,0},
 {"diverse-coast-22-back",1434,-12346.6,166.7,3.070908308029175,1434,-12713,116.2,"Horde","routed",1310.977,9},
 {"span-23-out",1434,-12333.6,-957.7,12.126505851745605,1434,-11756.9,889.9,"Alliance","routed",2221.269,29},
 {"span-23-out",1434,-12333.6,-957.7,12.126505851745605,1434,-11756.9,889.9,"Horde","routed",2221.269,29},
 {"span-23-back",1434,-11756.9,889.9,2.6669037342071533,1434,-12333.6,-957.7,"Alliance","routed",2221.269,30},
 {"span-23-back",1434,-11756.9,889.9,2.6669037342071533,1434,-12333.6,-957.7,"Horde","routed",2221.269,30},
 {"old-scope-control-24-out",1434,-11573.3,-426,19.195737838745117,1434,-11653.3,242,"Alliance","routed",1797.778,17},
 {"old-scope-control-24-out",1434,-11573.3,-426,19.195737838745117,1434,-11653.3,242,"Horde","routed",1797.778,17},
 {"old-scope-control-24-back",1434,-11653.3,242,37.15810012817383,1434,-11573.3,-426,"Alliance","routed",1797.778,13},
 {"old-scope-control-24-back",1434,-11653.3,242,37.15810012817383,1434,-11573.3,-426,"Horde","routed",1797.778,13},
 {"old-scope-control-25-out",1434,-11573.3,-426,19.195737838745117,1434,-11643.3,272.1,"Alliance","routed",1814.264,16},
 {"old-scope-control-25-out",1434,-11573.3,-426,19.195737838745117,1434,-11643.3,272.1,"Horde","routed",1814.264,16},
 {"old-scope-control-25-back",1434,-11643.3,272.1,41.12841033935547,1434,-11573.3,-426,"Alliance","routed",1814.264,13},
 {"old-scope-control-25-back",1434,-11643.3,272.1,41.12841033935547,1434,-11573.3,-426,"Horde","routed",1814.264,13},
 {"old-scope-control-26-out",1434,-11580.1,-328.7,38.560054779052734,1434,-11653.3,242,"Alliance","routed",1829.385,16},
 {"old-scope-control-26-out",1434,-11580.1,-328.7,38.560054779052734,1434,-11653.3,242,"Horde","routed",1829.385,16},
 {"old-scope-control-26-back",1434,-11653.3,242,37.15810012817383,1434,-11580.1,-328.7,"Alliance","routed",1829.385,13},
 {"old-scope-control-26-back",1434,-11653.3,242,37.15810012817383,1434,-11580.1,-328.7,"Horde","routed",1829.385,13},
 {"old-scope-control-27-out",1434,-11580.1,-328.7,38.560054779052734,1434,-11643.3,272.1,"Alliance","routed",1845.871,15},
 {"old-scope-control-27-out",1434,-11580.1,-328.7,38.560054779052734,1434,-11643.3,272.1,"Horde","routed",1845.871,15},
 {"old-scope-control-27-back",1434,-11643.3,272.1,41.12841033935547,1434,-11580.1,-328.7,"Alliance","routed",1845.871,13},
 {"old-scope-control-27-back",1434,-11643.3,272.1,41.12841033935547,1434,-11580.1,-328.7,"Horde","routed",1845.871,13},
 {"old-scope-control-28-out",1434,-11572.6,-555,28.90478515625,1434,-11653.3,242,"Alliance","routed",1777.995,15},
 {"old-scope-control-28-out",1434,-11572.6,-555,28.90478515625,1434,-11653.3,242,"Horde","routed",1777.995,15},
 {"old-scope-control-28-back",1434,-11653.3,242,37.15810012817383,1434,-11572.6,-555,"Alliance","routed",1777.995,13},
 {"old-scope-control-28-back",1434,-11653.3,242,37.15810012817383,1434,-11572.6,-555,"Horde","routed",1777.995,13},
 {"old-scope-control-29-out",1434,-11572.6,-555,28.90478515625,1434,-11643.3,272.1,"Alliance","routed",1794.481,14},
 {"old-scope-control-29-out",1434,-11572.6,-555,28.90478515625,1434,-11643.3,272.1,"Horde","routed",1794.481,14},
 {"old-scope-control-29-back",1434,-11643.3,272.1,41.12841033935547,1434,-11572.6,-555,"Alliance","routed",1794.481,13},
 {"old-scope-control-29-back",1434,-11643.3,272.1,41.12841033935547,1434,-11572.6,-555,"Horde","routed",1794.481,13},
 {"southern-island-control-30-out",1434,-14600.8,-238.1,24.97669219970703,1434,-14623.2,155,"Alliance","unreachable",0,1},
 {"southern-island-control-30-out",1434,-14600.8,-238.1,24.97669219970703,1434,-14623.2,155,"Horde","unreachable",0,1},
 {"southern-island-control-30-back",1434,-14623.2,155,2.284329414367676,1434,-14600.8,-238.1,"Alliance","unreachable",0,1},
 {"southern-island-control-30-back",1434,-14623.2,155,2.284329414367676,1434,-14600.8,-238.1,"Horde","unreachable",0,1},
}

local function blank(q,reason,kind,faction,project)
 local status,p,m,w=run(q,kind or "outdoors",faction or "Alliance",project)
 assert(status==reason and not p and m==0 and w==0,q[1].." "..tostring(status)..", wanted "..reason..", "..tostring(kind or "outdoors")..", "..clientBuild..", "..tostring(q.control))
end
local function yes(q,faction)
 local s,path,m,w,work=run(q,"outdoors",faction or q[9])
 assert(s=="routed" and path and math.abs(path.yards-q[11])<.001 and work<=q[12]+2,
  q[1].." "..q[9]..": expected witnessed route, got "..tostring(s).." / "..tostring(path and path.yards).." / "..work)
 assert(m>0 and w>0,"must draw verified geometry on both actual Lua map renderers")
 local pin=AT.snapshot.selected;local x,y=norm(q[6],q[7],q[8])
 assert(pin.map==q[6] and math.abs(pin.x-x)+math.abs(pin.y-y)<1e-10)
 local g=C_Map.GetUserWaypoint()
 local u,v=g.position:GetXY();assert(g.uiMapID==q[6] and u==x and v==y)
end
local target
for _,q in ipairs(cases) do
 if q[10]=="routed" then
  yes(q)
  if q[1]=="rank-1-out" and q[9]=="Horde" then target=q end
 else blank(q,q[10],"outdoors",q[9]) end
end
assert(target,"highest-ranked signed control must be present")
blank(target,"interior","indoors")
blank(target,"interior","instance")
blank(target,"not_walking","swimming")
blank(target,"projection","outdoors","Horde","not-ready")
yes(target,"Horde")
local x={};for i,k in ipairs(target)do x[i]=k end;x[5]=x[5]+37
blank(x,"provider_missing")
clientBuild="71037";blank(target,"unreachable");clientBuild="71139"
local data=AT.NQTDB.MapPinDryLinks[0]
local chosen,old
for _,row in ipairs(data.rows)do
 if row[7][1]==23 and row[7][2]==964 then
  if row[8][1][1]==-1618 then chosen=row else old=row end
 end
end
assert(chosen and old and chosen[5]==old[5] and old[8][1][1]==-1548,"no change to existing proof or old scope")
local original=chosen[8][2];chosen[8][2]={1,1,1,1};target.control="scope";blank(target,"unreachable");chosen[8][2]=original
local gate=chosen[5]
local a,b=gate[1],gate[2]
local p={(a[1]+b[1])*.5,(a[2]+b[2])*.5}
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[0])do r[i]=v end;temp[0]=r
r[#r+1]={2,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
target.control="hostile"
blank(target,"unreachable")
yes(target,"Horde")
AT.NQTDB.FactionSettlementHazards=hs
yes(target,"Alliance")
print("PASS Stranglethorn expanded native-pin coverage: 68 restored, 24 old routes, 24 hostile exclusions, four island exclusions; both production renderers and exact pins")
