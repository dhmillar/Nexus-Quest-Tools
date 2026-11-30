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
 [1412]={1412.0,1.0,3.0,1414.0,-3835.416015625,-3675.0,266.666015625,2479.1669921875},
 [1413]={1413.0,1.0,3.0,1414.0,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},
 [1414]={1414.0,1.0,2.0,947.0,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1415]={1415.0,0.0,2.0,947.0,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1416]={1416.0,0.0,3.0,1415.0,-366.66665649414,-2016.6666259766,1500.0,783.33331298828},
 [1417]={1417.0,0.0,3.0,1415.0,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1420]={1420.0,0.0,3.0,1415.0,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531},
 [1421]={1421.0,0.0,3.0,1415.0,-1133.3332519531,-750.0,1666.6666259766,3449.9997558594},
 [1425]={1425.0,0.0,3.0,1415.0,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [1438]={1438.0,1.0,3.0,1414.0,8437.5,-1277.0832519531,11831.25,3814.5832519531},
 [1439]={1439.0,1.0,3.0,1414.0,3966.6665039062,-3608.3332519531,8333.3330078125,2941.6665039062},
 [1441]={1441.0,1.0,3.0,1414.0,-6899.9995117188,-4833.3330078125,-3966.6665039062,-433.33331298828},
 [1444]={1444.0,1.0,3.0,1414.0,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},
 [1448]={1448.0,1.0,3.0,1414.0,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766},
 [1452]={1452.0,1.0,3.0,1414.0,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414},
 [1456]={1456.0,1.0,3.0,1414.0,-1545.8332519531,-527.08331298828,-849.99993896484,516.66662597656},
 [1457]={1457.0,1.0,3.0,1414.0,9532.5869140625,1880.0295410156,10238.31640625,2938.3627929688},
 [2482]={2482.0,1.0,3.0,1414.0,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},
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

-- Only observed pseudo-player positions: no game login, SavedVariables or external addon.
local fixtures={
 {"1420-1421-1",1420,1772.3,1338.0,89.8929214477539,1421,1292.7,1256.9,"Alliance","routed",8819.701},
 {"1420-1421-1",1420,1772.3,1338.0,89.8929214477539,1421,1292.7,1256.9,"Horde","routed",2129.293},
 {"1421-1420-1",1421,1292.7,1256.9,53.383636474609375,1420,1772.3,1338.0,"Alliance","routed",8819.701},
 {"1421-1420-1",1421,1292.7,1256.9,53.383636474609375,1420,1772.3,1338.0,"Horde","routed",2129.293},
 {"1438-1457-1",1438,10521.7,1984.5,1329.08984375,1457,10124.1,2230.8,"Horde","hostile_settlement",false},
 {"1457-1438-1",1457,10124.1,2230.8,1328.2816162109375,1438,10521.7,1984.5,"Horde","hostile_settlement",false},
 {"1416-1421-1",1416,484.3,204.8,44.18817901611328,1421,702.8,457.8,"Alliance","unreachable",false},
 {"1416-1421-1",1416,484.3,204.8,44.18817901611328,1421,702.8,457.8,"Horde","unreachable",false},
 {"1421-1416-1",1421,702.8,457.8,34.871177673339844,1416,484.3,204.8,"Alliance","unreachable",false},
 {"1421-1416-1",1421,702.8,457.8,34.871177673339844,1416,484.3,204.8,"Horde","unreachable",false},
 {"1417-1425-1",1417,-1011.4,-3671.6,82.85478210449219,1425,-544.3,-3859.1,"Alliance","unreachable",false},
 {"1417-1425-1",1417,-1011.4,-3671.6,82.85478210449219,1425,-544.3,-3859.1,"Horde","unreachable",false},
 {"1425-1417-1",1425,-544.3,-3859.1,230.564697265625,1417,-1011.4,-3671.6,"Alliance","unreachable",false},
 {"1425-1417-1",1425,-544.3,-3859.1,230.564697265625,1417,-1011.4,-3671.6,"Horde","unreachable",false},
 {"1417-1425-2",1417,-1011.4,-3671.6,82.85478210449219,1425,-465.0,-3967.0,"Alliance","unreachable",false},
 {"1417-1425-2",1417,-1011.4,-3671.6,82.85478210449219,1425,-465.0,-3967.0,"Horde","unreachable",false},
 {"1425-1417-2",1425,-465.0,-3967.0,203.2122802734375,1417,-1011.4,-3671.6,"Alliance","unreachable",false},
 {"1425-1417-2",1425,-465.0,-3967.0,203.2122802734375,1417,-1011.4,-3671.6,"Horde","unreachable",false},
 {"1412-1444-1",1412,-3428.7,-137.1,103.1875228881836,1444,-3672.3,211.1,"Alliance","unreachable",false},
 {"1412-1444-1",1412,-3428.7,-137.1,103.1875228881836,1444,-3672.3,211.1,"Horde","unreachable",false},
 {"1444-1412-1",1444,-3672.3,211.1,131.03248596191406,1412,-3428.7,-137.1,"Alliance","unreachable",false},
 {"1444-1412-1",1444,-3672.3,211.1,131.03248596191406,1412,-3428.7,-137.1,"Horde","unreachable",false},
 {"1412-1456-1",1412,-847.2,127.8,-11.706340789794922,1456,-1092.0,2.6,"Alliance","hostile_settlement",false},
 {"1412-1456-1",1412,-847.2,127.8,-11.706340789794922,1456,-1092.0,2.6,"Horde","unreachable",false},
 {"1456-1412-1",1456,-1092.0,2.6,140.59609985351562,1412,-847.2,127.8,"Alliance","hostile_settlement",false},
 {"1456-1412-1",1456,-1092.0,2.6,140.59609985351562,1412,-847.2,127.8,"Horde","unreachable",false},
 {"1412-1456-2",1412,-847.2,127.8,-11.706340789794922,1456,-1181.4,-48.7,"Alliance","hostile_settlement",false},
 {"1412-1456-2",1412,-847.2,127.8,-11.706340789794922,1456,-1181.4,-48.7,"Horde","unreachable",false},
 {"1456-1412-2",1456,-1181.4,-48.7,162.64935302734375,1412,-847.2,127.8,"Alliance","hostile_settlement",false},
 {"1456-1412-2",1456,-1181.4,-48.7,162.64935302734375,1412,-847.2,127.8,"Horde","unreachable",false},
 {"1413-1441-1",1413,-4572.5,-2313.6,94.07472229003906,1441,-5104.0,-2336.2,"Alliance","unreachable",false},
 {"1413-1441-1",1413,-4572.5,-2313.6,94.07472229003906,1441,-5104.0,-2336.2,"Horde","unreachable",false},
 {"1441-1413-1",1441,-5104.0,-2336.2,-54.54721450805664,1413,-4572.5,-2313.6,"Alliance","unreachable",false},
 {"1441-1413-1",1441,-5104.0,-2336.2,-54.54721450805664,1413,-4572.5,-2313.6,"Horde","unreachable",false},
 {"1439-1448-1",1439,5001.9,92.0,52.802982330322266,1448,5115.0,-359.2,"Alliance","unreachable",false},
 {"1439-1448-1",1439,5001.9,92.0,52.802982330322266,1448,5115.0,-359.2,"Horde","unreachable",false},
 {"1448-1439-1",1448,5115.0,-359.2,357.9176940917969,1439,5001.9,92.0,"Alliance","unreachable",false},
 {"1448-1439-1",1448,5115.0,-359.2,357.9176940917969,1439,5001.9,92.0,"Horde","unreachable",false},
 {"1448-1452-1",1448,6816.7,-2081.9,624.0742797851562,1452,6898.0,-2287.7,"Alliance","unreachable",false},
 {"1448-1452-1",1448,6816.7,-2081.9,624.0742797851562,1452,6898.0,-2287.7,"Horde","unreachable",false},
 {"1452-1448-1",1452,6898.0,-2287.7,586.9157104492188,1448,6816.7,-2081.9,"Alliance","unreachable",false},
 {"1452-1448-1",1452,6898.0,-2287.7,586.9157104492188,1448,6816.7,-2081.9,"Horde","unreachable",false},
 {"1448-2482-1",1448,4725.1,-802.6,306.68548583984375,2482,5076.0,-1372.7,"Alliance","unreachable",false},
 {"1448-2482-1",1448,4725.1,-802.6,306.68548583984375,2482,5076.0,-1372.7,"Horde","unreachable",false},
 {"2482-1448-1",2482,5076.0,-1372.7,1344.065673828125,1448,4725.1,-802.6,"Alliance","unreachable",false},
 {"2482-1448-1",2482,5076.0,-1372.7,1344.065673828125,1448,4725.1,-802.6,"Horde","unreachable",false},
 -- v1.5.507 introduced a signed exact-pair Camp Mojache bypass. Keep the
 -- faction safety assertions and separate enemy-destination tests.
 {"feralas-1-E",1444,-4072.7,363.0,56.42905807495117,1444,-3967.7,172.1,"Alliance","routed",1845.666},
 {"feralas-1-E",1444,-4072.7,363.0,56.42905807495117,1444,-3967.7,172.1,"Horde","routed",1492.9},
 {"feralas-1-W",1444,-3967.7,172.1,102.53587341308594,1444,-4072.7,363.0,"Alliance","routed",1845.666},
 {"feralas-1-W",1444,-3967.7,172.1,102.53587341308594,1444,-4072.7,363.0,"Horde","routed",1492.9},
 {"feralas-2-E",1444,-4072.7,363.0,56.42905807495117,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-2-E",1444,-4072.7,363.0,56.42905807495117,1444,-3672.3,211.1,"Horde","routed",1803.114},
 {"feralas-2-W",1444,-3672.3,211.1,131.03248596191406,1444,-4072.7,363.0,"Alliance","budget",false},
 {"feralas-2-W",1444,-3672.3,211.1,131.03248596191406,1444,-4072.7,363.0,"Horde","routed",1803.114},
 {"feralas-3-E",1444,-4182.1,336.2,59.354000091552734,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-3-E",1444,-4182.1,336.2,59.354000091552734,1444,-3967.7,172.1,"Horde","routed",1384.755},
 {"feralas-3-W",1444,-3967.7,172.1,102.53587341308594,1444,-4182.1,336.2,"Alliance","budget",false},
 {"feralas-3-W",1444,-3967.7,172.1,102.53587341308594,1444,-4182.1,336.2,"Horde","routed",1384.755},
 {"feralas-4-E",1444,-4182.1,336.2,59.354000091552734,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-4-E",1444,-4182.1,336.2,59.354000091552734,1444,-3672.3,211.1,"Horde","routed",1694.968},
 {"feralas-4-W",1444,-3672.3,211.1,131.03248596191406,1444,-4182.1,336.2,"Alliance","budget",false},
 {"feralas-4-W",1444,-3672.3,211.1,131.03248596191406,1444,-4182.1,336.2,"Horde","routed",1694.968},
 {"feralas-5-E",1444,-4349.5,161.3,34.49576187133789,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-5-E",1444,-4349.5,161.3,34.49576187133789,1444,-3967.7,172.1,"Horde","routed",(os.getenv("NQT_599_FERALAS_ALT_BEFORE")=="1" and 885.662 or 720.892)},
 {"feralas-5-W",1444,-3967.7,172.1,102.53587341308594,1444,-4349.5,161.3,"Alliance","hostile_settlement",false},
 {"feralas-5-W",1444,-3967.7,172.1,102.53587341308594,1444,-4349.5,161.3,"Horde","routed",(os.getenv("NQT_599_FERALAS_ALT_BEFORE")=="1" and 885.662 or 720.892)},
 {"feralas-13-E",1444,-4168.2,397.7,59.87117004394531,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-13-E",1444,-4168.2,397.7,59.87117004394531,1444,-3967.7,172.1,"Horde","routed",1403.972},
 {"feralas-13-W",1444,-3967.7,172.1,102.53587341308594,1444,-4168.2,397.7,"Alliance","budget",false},
 {"feralas-13-W",1444,-3967.7,172.1,102.53587341308594,1444,-4168.2,397.7,"Horde","routed",1403.972},
 {"feralas-14-E",1444,-4168.2,397.7,59.87117004394531,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-14-E",1444,-4168.2,397.7,59.87117004394531,1444,-3672.3,211.1,"Horde","routed",1714.186},
 {"feralas-14-W",1444,-3672.3,211.1,131.03248596191406,1444,-4168.2,397.7,"Alliance","budget",false},
 {"feralas-14-W",1444,-3672.3,211.1,131.03248596191406,1444,-4168.2,397.7,"Horde","routed",1714.186},
 {"feralas-15-E",1444,-4163.7,416.8,57.273109436035156,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-15-E",1444,-4163.7,416.8,57.273109436035156,1444,-3967.7,172.1,"Horde","routed",1413.864},
 {"feralas-15-W",1444,-3967.7,172.1,102.53587341308594,1444,-4163.7,416.8,"Alliance","budget",false},
 {"feralas-15-W",1444,-3967.7,172.1,102.53587341308594,1444,-4163.7,416.8,"Horde","routed",1413.864},
 {"feralas-16-E",1444,-4163.7,416.8,57.273109436035156,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-16-E",1444,-4163.7,416.8,57.273109436035156,1444,-3672.3,211.1,"Horde","routed",1724.077},
 {"feralas-16-W",1444,-3672.3,211.1,131.03248596191406,1444,-4163.7,416.8,"Alliance","budget",false},
 {"feralas-16-W",1444,-3672.3,211.1,131.03248596191406,1444,-4163.7,416.8,"Horde","routed",1724.077},
 {"feralas-27-E",1444,-4178.6,590.1,70.70952606201172,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-27-E",1444,-4178.6,590.1,70.70952606201172,1444,-3967.7,172.1,"Horde","routed",1497.095},
 {"feralas-27-W",1444,-3967.7,172.1,102.53587341308594,1444,-4178.6,590.1,"Alliance","budget",false},
 {"feralas-27-W",1444,-3967.7,172.1,102.53587341308594,1444,-4178.6,590.1,"Horde","routed",1497.095},
 {"feralas-28-E",1444,-4178.6,590.1,70.70952606201172,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-28-E",1444,-4178.6,590.1,70.70952606201172,1444,-3672.3,211.1,"Horde","routed",1807.308},
 {"feralas-28-W",1444,-3672.3,211.1,131.03248596191406,1444,-4178.6,590.1,"Alliance","budget",false},
 {"feralas-28-W",1444,-3672.3,211.1,131.03248596191406,1444,-4178.6,590.1,"Horde","routed",1807.308},
 {"feralas-29-E",1444,-4559.4,552.9,63.3575325012207,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-29-E",1444,-4559.4,552.9,63.3575325012207,1444,-3967.7,172.1,"Horde","routed",1348.251},
 {"feralas-29-W",1444,-3967.7,172.1,102.53587341308594,1444,-4559.4,552.9,"Alliance","budget",false},
 {"feralas-29-W",1444,-3967.7,172.1,102.53587341308594,1444,-4559.4,552.9,"Horde","routed",1348.251},
 {"feralas-30-E",1444,-4559.4,552.9,63.3575325012207,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-30-E",1444,-4559.4,552.9,63.3575325012207,1444,-3672.3,211.1,"Horde","routed",1658.464},
 {"feralas-30-W",1444,-3672.3,211.1,131.03248596191406,1444,-4559.4,552.9,"Alliance","budget",false},
 {"feralas-30-W",1444,-3672.3,211.1,131.03248596191406,1444,-4559.4,552.9,"Horde","routed",1658.464},
 {"feralas-31-E",1444,-4905.5,298.3,35.390663146972656,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-31-E",1444,-4905.5,298.3,35.390663146972656,1444,-3967.7,172.1,"Horde","routed",1553.285},
 {"feralas-31-W",1444,-3967.7,172.1,102.53587341308594,1444,-4905.5,298.3,"Alliance","budget",false},
 {"feralas-31-W",1444,-3967.7,172.1,102.53587341308594,1444,-4905.5,298.3,"Horde","routed",1553.285},
 {"feralas-32-E",1444,-4905.5,298.3,35.390663146972656,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-32-E",1444,-4905.5,298.3,35.390663146972656,1444,-3672.3,211.1,"Horde","routed",1863.498},
 {"feralas-32-W",1444,-3672.3,211.1,131.03248596191406,1444,-4905.5,298.3,"Alliance","budget",false},
 {"feralas-32-W",1444,-3672.3,211.1,131.03248596191406,1444,-4905.5,298.3,"Horde","routed",1863.498},
 {"feralas-33-E",1444,-4941.0,327.0,22.563825607299805,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-33-E",1444,-4941.0,327.0,22.563825607299805,1444,-3967.7,172.1,"Horde","routed",1598.314},
 {"feralas-33-W",1444,-3967.7,172.1,102.53587341308594,1444,-4941.0,327.0,"Alliance","budget",false},
 {"feralas-33-W",1444,-3967.7,172.1,102.53587341308594,1444,-4941.0,327.0,"Horde","routed",1598.314},
 {"feralas-34-E",1444,-4941.0,327.0,22.563825607299805,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-34-E",1444,-4941.0,327.0,22.563825607299805,1444,-3672.3,211.1,"Horde","routed",1908.528},
 {"feralas-34-W",1444,-3672.3,211.1,131.03248596191406,1444,-4941.0,327.0,"Alliance","budget",false},
 {"feralas-34-W",1444,-3672.3,211.1,131.03248596191406,1444,-4941.0,327.0,"Horde","routed",1908.528},
 {"feralas-35-E",1444,-5094.6,236.2,46.417327880859375,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-35-E",1444,-5094.6,236.2,46.417327880859375,1444,-3967.7,172.1,"Horde","routed",1770.707},
 {"feralas-35-W",1444,-3967.7,172.1,102.53587341308594,1444,-5094.6,236.2,"Alliance","budget",false},
 {"feralas-35-W",1444,-3967.7,172.1,102.53587341308594,1444,-5094.6,236.2,"Horde","routed",1770.707},
 {"feralas-36-E",1444,-5094.6,236.2,46.417327880859375,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-36-E",1444,-5094.6,236.2,46.417327880859375,1444,-3672.3,211.1,"Horde","routed",2080.921},
 {"feralas-36-W",1444,-3672.3,211.1,131.03248596191406,1444,-5094.6,236.2,"Alliance","budget",false},
 {"feralas-36-W",1444,-3672.3,211.1,131.03248596191406,1444,-5094.6,236.2,"Horde","routed",2080.921},
 {"feralas-37-E",1444,-5224.9,390.6,59.16002655029297,1444,-3967.7,172.1,"Alliance","hostile_settlement",false},
 {"feralas-37-E",1444,-5224.9,390.6,59.16002655029297,1444,-3967.7,172.1,"Horde","routed",1976.072},
 {"feralas-37-W",1444,-3967.7,172.1,102.53587341308594,1444,-5224.9,390.6,"Alliance","budget",false},
 {"feralas-37-W",1444,-3967.7,172.1,102.53587341308594,1444,-5224.9,390.6,"Horde","routed",1976.072},
 {"feralas-38-E",1444,-5224.9,390.6,59.16002655029297,1444,-3672.3,211.1,"Alliance","hostile_settlement",false},
 {"feralas-38-E",1444,-5224.9,390.6,59.16002655029297,1444,-3672.3,211.1,"Horde","routed",2286.286},
 {"feralas-38-W",1444,-3672.3,211.1,131.03248596191406,1444,-5224.9,390.6,"Alliance","budget",false},
 {"feralas-38-W",1444,-3672.3,211.1,131.03248596191406,1444,-5224.9,390.6,"Horde","routed",2286.286},
 {"feralas-39-E",1441,-4630.0,-1168.1,-47.579673767089844,1444,-3967.7,172.1,"Alliance","routed",1873.721},
 {"feralas-39-E",1441,-4630.0,-1168.1,-47.579673767089844,1444,-3967.7,172.1,"Horde","routed",1873.721},
 {"feralas-39-W",1444,-3967.7,172.1,102.53587341308594,1441,-4630.0,-1168.1,"Alliance","routed",1873.721},
 {"feralas-39-W",1444,-3967.7,172.1,102.53587341308594,1441,-4630.0,-1168.1,"Horde","routed",1873.721},
 {"feralas-40-E",1441,-4630.0,-1168.1,-47.579673767089844,1444,-3672.3,211.1,"Alliance","routed",2183.935},
 {"feralas-40-E",1441,-4630.0,-1168.1,-47.579673767089844,1444,-3672.3,211.1,"Horde","routed",2183.935},
 {"feralas-40-W",1444,-3672.3,211.1,131.03248596191406,1441,-4630.0,-1168.1,"Alliance","routed",2183.935},
 {"feralas-40-W",1444,-3672.3,211.1,131.03248596191406,1441,-4630.0,-1168.1,"Horde","routed",2183.935},
 {"feralas-41-E",1441,-5059.7,-984.6,-5.09454870223999,1444,-3967.7,172.1,"Alliance","routed",2156.523},
 {"feralas-41-E",1441,-5059.7,-984.6,-5.09454870223999,1444,-3967.7,172.1,"Horde","routed",2156.523},
 {"feralas-41-W",1444,-3967.7,172.1,102.53587341308594,1441,-5059.7,-984.6,"Alliance","routed",2156.523},
 {"feralas-41-W",1444,-3967.7,172.1,102.53587341308594,1441,-5059.7,-984.6,"Horde","routed",2156.523},
}

local guardedRecoveryYards={[3]=1978.257,[4]=2331.569,[13]=1954.377,[14]=2307.689,[27]=2133.364,[28]=2486.676,[29]=2410.371,[30]=2763.683,[31]=2761.420,[32]=3114.732,[33]=2806.450,[34]=3159.761,[35]=2978.843,[36]=3332.154,[37]=3151.235,[38]=3504.547}
local function settledRecovery(q)
 if q[9]=="Alliance" then return guardedRecoveryYards[tonumber(q[1]:match("^feralas%-(%d+)%-[EW]$"))] end
end
for _,q in ipairs(fixtures)do
 local yards=settledRecovery(q)
 if yards then
  assert(q[10]=="budget" or q[10]=="hostile_settlement")
  q[10],q[11]="routed",yards
 end
end
local hordeExactShortcut=false
for _,r in ipairs(AT.NQTDB.MapPinDryLinks[1].rows) do
 if r[6]==2 and r[9]=="exact-pair" and r[11] and r[11][1]==1444
    and r[7][1]==8123 and r[7][2]==979 then hordeExactShortcut=true;break end
end
local tests={
 {"signed-A-B",1444,-4072.7,363,56.42905807495117,1444,-3967.7,172.1},
 {"signed-B-A",1444,-3967.7,172.1,102.53587341308594,1444,-4072.7,363},
 {"B-C suffix",1444,-3967.7,172.1,102.53587341308594,1444,-3672.3,211.1},
 {"C-B suffix",1444,-3672.3,211.1,131.03248596191406,1444,-3967.7,172.1},
 {"A-C request",1444,-4072.7,363,56.42905807495117,1444,-3672.3,211.1},
 {"C-A request",1444,-3672.3,211.1,131.03248596191406,1444,-4072.7,363},
}
local f,b=tests[5],tests[6]
local domain=AT.NQTDB.MapPinDryLinks[1]
local signed
for _,r in ipairs(domain.rows)do
 if r[9]=="exact-pair" and r[7][1]==979 and r[7][2]==8123 then signed=r;break end
end
assert(signed and #signed[5]==130 and signed[6]==1)
local candidate=signed[10]~=nil
local function verify(r,side,want,wstatus)
 local status,p,mini,world,n=run(r,"outdoors",side)
 assert((wstatus=="closed" and not p and status~="routed") or status==wstatus,r[1].."/"..side..": expected "..wstatus.." got "..tostring(status))
 if not want then assert(not p and mini==0 and world==0);return end
 assert(p and math.abs(p.yards-want)<.001 and mini>0 and world>0,tostring(p and p.yards))
 local u,v=norm(r[6],r[7],r[8])
 local pin=AT.snapshot.selected
 assert(pin.map==r[6] and math.abs(pin.x-u)+math.abs(pin.y-v)<1e-10)
end
local hordeAC=hordeExactShortcut and 1651.533 or 1803.114
verify(f,"Horde",hordeAC,"routed");verify(b,"Horde",hordeAC,"routed")
verify(tests[1],"Alliance",1845.666,"routed");verify(tests[2],"Alliance",1845.666,"routed")
verify(tests[3],"Alliance",353.312,"routed");verify(tests[4],"Alliance",353.312,"routed")
if candidate then
 verify(f,"Alliance",2198.977,"routed");verify(b,"Alliance",2198.977,"routed")
 local short={unpack(f)};short[1]="off-witness-pin";short[7]=short[7]+1
 verify(short,"Alliance",false,"hostile_settlement")
 local shifted={unpack(b)};shifted[1]="off-witness-origin";shifted[3]=shifted[3]+1
 verify(shifted,"Alliance",false,"budget")
 local raised={unpack(f)};raised[1]="wrong-floor";raised[5]=raised[5]+2
 verify(raised,"Alliance",false,"hostile_settlement")
 local old=clientBuild;clientBuild="71037"
 verify(f,"Alliance",false,"closed")
 clientBuild=old
 for _,flag in ipairs({"indoors","instance"}) do
  local status,p,a,b=run(f,flag,"Alliance")
  assert(status=="interior" and not p and a==0 and b==0)
 end
 local orig=AT.NQTDB.FactionSettlementHazards
 local h,temp={},{}
 for k,v in pairs(orig)do temp[k]=v end
 for i,v in ipairs(orig[1])do h[i]=v end
 local a,bp=signed[5][62],signed[5][63]
 local u,v=(a[1]+bp[1])*.5,(a[2]+bp[2])*.5
 h[#h+1]={2,u-.5,v-.5,u+.5,v+.5};temp[1]=h
 AT.NQTDB.FactionSettlementHazards=temp
 verify(f,"Alliance",false,"closed")
 AT.NQTDB.FactionSettlementHazards=orig
 verify(f,"Alliance",2198.977,"routed")
 -- Cancel in renderer-driven first/second sections. Drive its actual queued callbacks
 -- and require no terminal callback and no lingering route after removing the native pin.
 for _,stop in ipairs({2,5}) do
  local fu,fv=norm(1444,x,y);local tu,tv=norm(1444,tx,ty)
  local from,to={map=1444,x=fu,y=fv},{map=1444,x=tu,y=tv}
  local api=assert(AT.GetBundledWalkingAPI(from))
  local canc,work,results=nil,0,0
  canc=api:WalkPinnedPath(from,to,function()results=results+1 end,function()
   work=work+1;if work==stop then assert(canc,"async continuation");canc() end
  end)
  drain()
  assert(work==stop and results==0,"cancel allowed work after route was cancelled")
 end
else
 verify(f,"Alliance",false,"hostile_settlement");verify(b,"Alliance",false,"budget")
end
print("PASS exact Camp Mojache both-surface composition, scope/faction/elevation/proof/cancellation controls "..(candidate and "candidate" or "baseline"))
