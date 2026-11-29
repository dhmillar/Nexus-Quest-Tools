-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local root=os.getenv("NQT_ADDON_ROOT") or "NQT"
local stage=os.getenv("NQT_AUDIT_OUTPUT") or "."
local function mod(f)assert(loadfile(root.."/"..f..".lua"))("NQT",AT)end
local function nop()end
local widgetList={}
local function widget()
 local f={shown=false,SetPoint=nop,ClearAllPoints=nop,SetAllPoints=nop,SetSize=nop,SetFrameLevel=nop, EnableMouse=nop,
  SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetStartPoint=nop,SetEndPoint=nop,SetScript=nop,RegisterEvent=nop,UnregisterEvent=nop, SetTexture=nop,Hide=function(f)f.shown=false end,Show=function(f)f.shown=true end}
 function f:IsShown()return self.shown end
 function f:SetText(v)self.text=v end
 return f
end
function CreateFrame()
 local f=widget()
 f.CreateLine=function()local line=widget();line.isLine=true;line.parent=f;widgetList[#widgetList+1]=line;return line end
 f.CreateFontString=function()local str=widget();str.isText=true;str.parent=f;widgetList[#widgetList+1]=str;return str end
 f.CreateTexture=widget;return f
end
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
C_Minimap={GetViewRadius=function()return 150 end}
function GetMinimapShape()return "SQUARE" end
local function split(l)
 local t={};for s in l:gmatch("[^\t\r\n]+") do t[#t+1]=tonumber(s) or s end;return t
end
local chart={
 [1411]={1411.0,1.0,3.0,1414.0,-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297},
 [1412]={1412.0,1.0,3.0,1414.0,-3835.416015625,-3675.0,266.666015625,2479.1669921875},
 [1413]={1413.0,1.0,3.0,1414.0,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},
 [1414]={1414.0,1.0,2.0,947.0,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1415]={1415.0,0.0,2.0,947.0,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1416]={1416.0,0.0,3.0,1415.0,-366.66665649414,-2016.6666259766,1500.0,783.33331298828},
 [1417]={1417.0,0.0,3.0,1415.0,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1418]={1418.0,0.0,3.0,1415.0,-7547.9165039062,-4566.6665039062,-5889.5830078125,-2079.1665039062},
 [1419]={1419.0,0.0,3.0,1415.0,-12800.0,-4591.6665039062,-10566.666015625,-1241.6666259766},
 [1420]={1420.0,0.0,3.0,1415.0,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531},
 [1421]={1421.0,0.0,3.0,1415.0,-1133.3332519531,-750.0,1666.6666259766,3449.9997558594},
 [1423]={1423.0,0.0,3.0,1415.0,825.0,-6558.333984375,3691.6669921875,-2256.25},
 [1424]={1424.0,0.0,3.0,1415.0,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766},
 [1425]={1425.0,0.0,3.0,1415.0,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [1426]={1426.0,0.0,3.0,1415.0,-7160.4165039062,-3122.9165039062,-3877.0832519531,1802.0832519531},
 [1428]={1428.0,0.0,3.0,1415.0,-8983.3330078125,-3195.8332519531,-7031.2495117188,-266.66665649414},
 [1429]={1429.0,0.0,3.0,1415.0,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766},
 [1431]={1431.0,0.0,3.0,1415.0,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828},
 [1432]={1432.0,0.0,3.0,1415.0,-6327.0830078125,-4752.0830078125,-4487.5,-1993.7498779297},
 [1433]={1433.0,0.0,3.0,1415.0,-10022.916015625,-3852.083984375,-8575.0,-1681.25},
 [1434]={1434.0,0.0,3.0,1415.0,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531},
 [1435]={1435.0,0.0,3.0,1415.0,-11150.0,-4516.6665039062,-9620.8330078125,-2222.9165039062},
 [1436]={1436.0,0.0,3.0,1415.0,-11733.333007812,-483.33331298828,-9400.0,3016.6665039062},
 [1437]={1437.0,0.0,3.0,1415.0,-4904.1665039062,-4525.0,-2147.9165039062,-389.58331298828},
 [1438]={1438.0,1.0,3.0,1414.0,8437.5,-1277.0832519531,11831.25,3814.5832519531},
 [1439]={1439.0,1.0,3.0,1414.0,3966.6665039062,-3608.3332519531,8333.3330078125,2941.6665039062},
 [1440]={1440.0,1.0,3.0,1414.0,829.16662597656,-4066.6665039062,4672.9165039062,1699.9998779297},
 [1441]={1441.0,1.0,3.0,1414.0,-6899.9995117188,-4833.3330078125,-3966.6665039062,-433.33331298828},
 [1442]={1442.0,1.0,3.0,1414.0,-339.58331298828,-1637.4998779297,2916.6665039062,3245.8332519531},
 [1443]={1443.0,1.0,3.0,1414.0,-2545.8332519531,-262.5,452.08331298828,4233.3330078125},
 [1444]={1444.0,1.0,3.0,1414.0,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},
 [1445]={1445.0,1.0,3.0,1414.0,-5533.3330078125,-6225.0,-2033.3332519531,-974.99993896484},
 [1446]={1446.0,1.0,3.0,1414.0,-10475.0,-7118.7495117188,-5875.0,-218.74998474121},
 [1447]={1447.0,1.0,3.0,1414.0,1960.4166259766,-8347.916015625,5341.6665039062,-3277.0832519531},
 [1448]={1448.0,1.0,3.0,1414.0,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766},
 [1449]={1449.0,1.0,3.0,1414.0,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},
 [1450]={1450.0,1.0,3.0,1414.0,6952.0830078125,-3689.5832519531,8491.666015625,-1381.25},
 [1452]={1452.0,1.0,3.0,1414.0,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414},
 [1453]={1453.0,0.0,3.0,1415.0,-9154.169921875,-14.58399963379,-7995.830078125,1722.9200439453},
 [1454]={1454.0,1.0,3.0,1414.0,1338.4605712891,-5083.2055664062,2273.8771972656,-3680.6010742188},
 [1455]={1455.0,0.0,3.0,1415.0,-5096.845703125,-1504.2164306641,-4569.2412109375,-713.59136962891},
 [1456]={1456.0,1.0,3.0,1414.0,-1545.8332519531,-527.08331298828,-849.99993896484,516.66662597656},
 [1457]={1457.0,1.0,3.0,1414.0,9532.5869140625,1880.0295410156,10238.31640625,2938.3627929688},
 [1458]={1458.0,0.0,3.0,1415.0,1237.8411865234,-86.18240356445,1877.9453125,873.19262695313},
 [2482]={2482.0,1.0,3.0,1414.0,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},
 [2521]={2521.0,2991.0,3.0,947.0,1247.9169921875,-1331.25,4956.25,4231.25},
 [2548]={2548.0,0.0,3.0,1415.0,-9700.0,-6741.666015625,-6466.666015625,-1891.666015625},
 [2652]={2652.0,1.0,3.0,1414.0,-3266.666015625,-25.0,-1900.0,2025.0},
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
function AT.RenderWorldQuestRoute(status,_,route)AT.worldStatus,AT.snapshot=status,route end
for _,f in ipairs({"Route","Walking","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end
local out=assert(io.open(stage.."/all-charts-pin-replays.tsv","wb"))
out:write("case\tmode\tfaction\torigin\tend\tstraightYards\tstate\tpathYards\tvertices\tcharts\tcallbacks\tminimapLines\tmeter\n")
local firstPass
local selectedFixture=os.getenv("NQT_BOUNDARY_FIXTURE")
local function run(r,flag,faction,project)
 N,m,x,y,z,tm,tx,ty=r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8]
 world=chart[m][2];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
 AT.CancelQuestWalking();t=t+40
 local nav,d=AT.GetWalkingNavigationID();assert(nav==-1 and d=="waypoint")
 local prev=called
 local n=update()
 local status,path=AT.worldStatus,AT.snapshot and AT.snapshot.path
 if path and os.getenv("NQT_RECORD_PATH")=="1" then
  local target=stage.."/"..N.."-"..faction.."-path.tsv"
  local file=assert(io.open(target,"wb"))
  file:write("seq\tmap\tx\ty\tyards\n")
  for i,p in ipairs(path.waypoints) do
   local _,w=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y))
   local X,Y=w:GetXY()
   file:write(("%d\t%d\t%.6f\t%.6f\t%.6f\n"):format(i,p.map,X,Y,path.cumulativeYards[i]))
  end
  file:close()
 end
 local visible,meter=0,""
 for _,a in ipairs(widgetList)do if a.isLine and a.shown and a.parent.shown then visible=visible+1 elseif a.isText and a.parent.shown and a.text then meter=tostring(a.text) end end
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
 out:write(table.concat({N,flag,faction,m,tm,r[9],status or "",path and string.format("%.3f",path.yards) or "",path and #path.waypoints or 0,table.concat(strings,","),n,visible,meter},"\t"),"\n")
 return status,path,visible
end
AT.InitQuestRoute()
local cases={
 {"1411-split-5422-11074-1-out",1411.0,-829.5,-4919.2,20.002857208251953,1411.0,-1010.8,-5389.9,504.409,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-split-5422-11074-1-back",1411.0,-1010.8,-5389.9,4.4028401374816895,1411.0,-829.5,-4919.2,504.409,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-split-5422-13632-2-out",1411.0,946.1,-4148.9,-8.975358009338379,1411.0,1098.3,-4143.0,152.314,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-split-5422-13632-2-back",1411.0,1098.3,-4143.0,19.28301429748535,1411.0,946.1,-4148.9,152.314,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-split-5422-11533-3-out",1411.0,-829.5,-4919.2,20.002857208251953,1411.0,-701.3,-5489.1,584.141,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-split-5422-11533-3-back",1411.0,-701.3,-5489.1,2.728398323059082,1411.0,-829.5,-4919.2,584.141,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-split-11074-11533-4-out",1411.0,-1010.8,-5389.9,4.4028401374816895,1411.0,-701.3,-5489.1,325.009,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-split-11074-11533-4-back",1411.0,-701.3,-5489.1,2.728398323059082,1411.0,-1010.8,-5389.9,325.009,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-split-11533-13632-5-out",1411.0,868.1,-4181.6,-13.965958595275879,1411.0,-701.3,-5489.1,2042.688,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-split-11533-13632-5-back",1411.0,-701.3,-5489.1,2.728398323059082,1411.0,868.1,-4181.6,2042.688,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-control-5422-5422-6-out",1411.0,-157.6,-4665.3,34.78797149658203,1411.0,-1075.0,-4744.5,920.812,"dryCell","independent 71139 dry floor","outdoors"},
 {"1411-control-5422-5422-6-back",1411.0,-1075.0,-4744.5,16.937541961669922,1411.0,-157.6,-4665.3,920.812,"dryCell","independent 71139 dry floor","outdoors"},
 {"1412-control-5422-5422-1-out",1412.0,-2346.2,-493.9,-8.854120254516602,1412.0,-3212.5,-803.5,919.961,"dryCell","independent 71139 dry floor","outdoors"},
 {"1412-control-5422-5422-1-back",1412.0,-3212.5,-803.5,35.01411056518555,1412.0,-2346.2,-493.9,919.961,"dryCell","independent 71139 dry floor","outdoors"},
 {"1413-control-5422-5422-1-out",1413.0,-300.8,-2723.2,93.55955505371094,1413.0,-684.7,-3559.6,920.296,"dryCell","independent 71139 dry floor","outdoors"},
 {"1413-control-5422-5422-1-back",1413.0,-684.7,-3559.6,92.02247619628906,1413.0,-300.8,-2723.2,920.296,"dryCell","independent 71139 dry floor","outdoors"},
 {"1416-control-10661-10661-1-out",1416.0,-213.3,-286.0,159.9735870361328,1416.0,383.6,-986.6,920.397,"dryCell","independent 71139 dry floor","outdoors"},
 {"1416-control-10661-10661-1-back",1416.0,383.6,-986.6,110.08683013916016,1416.0,-213.3,-286.0,920.397,"dryCell","independent 71139 dry floor","outdoors"},
 {"1417-split-10661-12686-1-out",1417.0,-1671.1,-1863.2,79.41384887695312,1417.0,-1522.9,-2160.9,332.549,"dryCell","independent 71139 dry floor","outdoors"},
 {"1417-split-10661-12686-1-back",1417.0,-1522.9,-2160.9,17.37167739868164,1417.0,-1671.1,-1863.2,332.549,"dryCell","independent 71139 dry floor","outdoors"},
 {"1417-control-10661-10661-2-out",1417.0,-971.5,-3377.1,58.1585693359375,1417.0,-1717.4,-2839.8,919.27,"dryCell","independent 71139 dry floor","outdoors"},
 {"1417-control-10661-10661-2-back",1417.0,-1717.4,-2839.8,38.56523132324219,1417.0,-971.5,-3377.1,919.27,"dryCell","independent 71139 dry floor","outdoors"},
 {"1418-control-23-23-1-out",1418.0,-6884.5,-2775.1,242.1143798828125,1418.0,-6102.1,-3241.6,910.918,"dryCell","independent 71139 dry floor","outdoors"},
 {"1418-control-23-23-1-back",1418.0,-6102.1,-3241.6,260.86859130859375,1418.0,-6884.5,-2775.1,910.918,"dryCell","independent 71139 dry floor","outdoors"},
 {"1420-control-10661-10661-1-out",1420.0,1913.2,1600.1,85.14644622802734,1420.0,1875.0,681.0,919.893,"dryCell","independent 71139 dry floor","outdoors"},
 {"1420-control-10661-10661-1-back",1420.0,1875.0,681.0,37.5765266418457,1420.0,1913.2,1600.1,919.893,"dryCell","independent 71139 dry floor","outdoors"},
 {"1421-split-10661-15494-1-out",1421.0,402.2,566.9,37.17076110839844,1421.0,702.8,457.8,319.786,"dryCell","independent 71139 dry floor","outdoors"},
 {"1421-split-10661-15494-1-back",1421.0,702.8,457.8,34.871177673339844,1421.0,402.2,566.9,319.786,"dryCell","independent 71139 dry floor","outdoors"},
 {"1421-control-10661-10661-2-out",1421.0,-361.5,1549.4,24.548818588256836,1421.0,82.8,747.0,917.196,"dryCell","independent 71139 dry floor","outdoors"},
 {"1421-control-10661-10661-2-back",1421.0,82.8,747.0,62.973899841308594,1421.0,-361.5,1549.4,917.196,"dryCell","independent 71139 dry floor","outdoors"},
 {"1424-control-10661-10661-1-out",1424.0,-22.9,-919.4,55.30165481567383,1424.0,-852.1,-519.6,920.55,"dryCell","independent 71139 dry floor","outdoors"},
 {"1424-control-10661-10661-1-back",1424.0,-852.1,-519.6,11.992392539978027,1424.0,-22.9,-919.4,920.55,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-10661-13194-1-out",1425.0,342.9,-4103.3,120.41357421875,1425.0,130.9,-4716.8,649.096,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-10661-13194-1-back",1425.0,130.9,-4716.8,12.983413696289062,1425.0,342.9,-4103.3,649.096,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-10661-13565-2-out",1425.0,188.6,-3844.8,135.12400817871094,1425.0,-544.3,-3859.1,733.039,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-10661-13565-2-back",1425.0,-544.3,-3859.1,230.564697265625,1425.0,188.6,-3844.8,733.039,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-10661-13732-3-out",1425.0,188.6,-3844.8,135.12400817871094,1425.0,-188.1,-3879.6,378.304,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-10661-13732-3-back",1425.0,-188.1,-3879.6,216.10797119140625,1425.0,188.6,-3844.8,378.304,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-13194-13565-4-out",1425.0,-346.2,-4612.1,9.620877265930176,1425.0,-614.0,-4132.8,549.04,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-13194-13565-4-back",1425.0,-614.0,-4132.8,238.4165496826172,1425.0,-346.2,-4612.1,549.04,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-13194-13732-5-out",1425.0,-346.2,-4612.1,9.620877265930176,1425.0,-465.0,-3967.0,655.948,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-13194-13732-5-back",1425.0,-465.0,-3967.0,203.2122802734375,1425.0,-346.2,-4612.1,655.948,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-13565-13732-6-out",1425.0,-465.0,-3967.0,203.2122802734375,1425.0,-544.3,-3859.1,133.906,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-split-13565-13732-6-back",1425.0,-544.3,-3859.1,230.564697265625,1425.0,-465.0,-3967.0,133.906,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-control-10661-10661-7-out",1425.0,-358.5,-2829.8,77.22871398925781,1425.0,216.8,-3546.3,918.881,"dryCell","independent 71139 dry floor","outdoors"},
 {"1425-control-10661-10661-7-back",1425.0,216.8,-3546.3,132.93006896972656,1425.0,-358.5,-2829.8,918.881,"dryCell","independent 71139 dry floor","outdoors"},
 {"1429-split-23-3966-1-out",1429.0,-8987.1,-816.2,70.34628295898438,1429.0,-9026.4,-1040.4,227.618,"dryCell","independent 71139 dry floor","outdoors"},
 {"1429-split-23-3966-1-back",1429.0,-9026.4,-1040.4,69.04136657714844,1429.0,-8987.1,-816.2,227.618,"dryCell","independent 71139 dry floor","outdoors"},
 {"1429-control-23-23-2-out",1429.0,-9048.7,-238.7,72.11821746826172,1429.0,-9858.2,197.8,919.686,"dryCell","independent 71139 dry floor","outdoors"},
 {"1429-control-23-23-2-back",1429.0,-9858.2,197.8,15.653676986694336,1429.0,-9048.7,-238.7,919.686,"dryCell","independent 71139 dry floor","outdoors"},
 {"1431-control-23-23-1-out",1431.0,-10902.2,-447.1,44.086891174316406,1431.0,-10775.4,-1360.9,922.556,"dryCell","independent 71139 dry floor","outdoors"},
 {"1431-control-23-23-1-back",1431.0,-10775.4,-1360.9,38.420066833496094,1431.0,-10902.2,-447.1,922.556,"dryCell","independent 71139 dry floor","outdoors"},
 {"1432-control-23-23-1-out",1432.0,-4941.8,-3919.3,304.66058349609375,1432.0,-5747.6,-3396.0,960.81,"dryCell","independent 71139 dry floor","outdoors"},
 {"1432-control-23-23-1-back",1432.0,-5747.6,-3396.0,299.2165222167969,1432.0,-4941.8,-3919.3,960.81,"dryCell","independent 71139 dry floor","outdoors"},
 {"1433-control-23-23-1-out",1433.0,-9077.9,-2388.1,126.95926666259766,1433.0,-9123.4,-3309.9,922.922,"dryCell","independent 71139 dry floor","outdoors"},
 {"1433-control-23-23-1-back",1433.0,-9123.4,-3309.9,103.50039672851562,1433.0,-9077.9,-2388.1,922.922,"dryCell","independent 71139 dry floor","outdoors"},
 {"1434-split-23-964-1-out",1434.0,-12482.3,-95.9,18.0069637298584,1434.0,-12651.4,-103.9,169.289,"dryCell","independent 71139 dry floor","outdoors"},
 {"1434-split-23-964-1-back",1434.0,-12651.4,-103.9,15.744902610778809,1434.0,-12482.3,-95.9,169.289,"dryCell","independent 71139 dry floor","outdoors"},
 {"1434-split-13-23-2-out",1434.0,-14600.8,-238.1,24.97669219970703,1434.0,-14623.2,155.0,393.738,"dryCell","independent 71139 dry floor","outdoors"},
 {"1434-split-13-23-2-back",1434.0,-14623.2,155.0,2.284329414367676,1434.0,-14600.8,-238.1,393.738,"dryCell","independent 71139 dry floor","outdoors"},
 {"1434-split-13-964-3-out",1434.0,-12482.3,-95.9,18.0069637298584,1434.0,-14600.8,-238.1,2123.267,"dryCell","independent 71139 dry floor","outdoors"},
 {"1434-split-13-964-3-back",1434.0,-14600.8,-238.1,24.97669219970703,1434.0,-12482.3,-95.9,2123.267,"dryCell","independent 71139 dry floor","outdoors"},
 {"1434-control-964-964-4-out",1434.0,-12395.2,170.2,2.8616209030151367,1434.0,-11681.0,750.6,920.297,"dryCell","independent 71139 dry floor","outdoors"},
 {"1434-control-964-964-4-back",1434.0,-11681.0,750.6,50.56285858154297,1434.0,-12395.2,170.2,920.297,"dryCell","independent 71139 dry floor","outdoors"},
 {"1435-control-23-23-1-out",1435.0,-10102.6,-3512.3,20.77777862548828,1435.0,-10859.3,-4086.2,949.714,"dryCell","independent 71139 dry floor","outdoors"},
 {"1435-control-23-23-1-back",1435.0,-10859.3,-4086.2,21.843538284301758,1435.0,-10102.6,-3512.3,949.714,"dryCell","independent 71139 dry floor","outdoors"},
 {"1436-control-23-23-1-out",1436.0,-9716.7,1000.0,36.33380889892578,1436.0,-10631.2,1036.3,915.22,"dryCell","independent 71139 dry floor","outdoors"},
 {"1436-control-23-23-1-back",1436.0,-10631.2,1036.3,34.046043395996094,1436.0,-9716.7,1000.0,915.22,"dryCell","independent 71139 dry floor","outdoors"},
 {"1437-control-10661-10661-1-out",1437.0,-2872.8,-2249.0,27.99825096130371,1437.0,-2933.2,-2934.2,687.857,"dryCell","independent 71139 dry floor","outdoors"},
 {"1437-control-10661-10661-1-back",1437.0,-2933.2,-2934.2,33.076942443847656,1437.0,-2872.8,-2249.0,687.857,"dryCell","independent 71139 dry floor","outdoors"},
 {"1438-control-24752-24752-1-out",1438.0,10515.2,635.4,1328.3292236328125,1438.0,9598.2,716.5,920.579,"dryCell","independent 71139 dry floor","outdoors"},
 {"1438-control-24752-24752-1-back",1438.0,9598.2,716.5,1265.6822509765625,1438.0,10515.2,635.4,920.579,"dryCell","independent 71139 dry floor","outdoors"},
 {"1439-control-5422-5422-1-out",1439.0,6235.6,564.5,4.288369178771973,1439.0,7082.4,188.4,926.564,"dryCell","independent 71139 dry floor","outdoors"},
 {"1439-control-5422-5422-1-back",1439.0,7082.4,188.4,0.8450309634208679,1439.0,6235.6,564.5,926.564,"dryCell","independent 71139 dry floor","outdoors"},
 {"1440-control-5422-5422-1-out",1440.0,2593.2,-2236.3,198.48464965820312,1440.0,2702.6,-3146.0,916.255,"dryCell","independent 71139 dry floor","outdoors"},
 {"1440-control-5422-5422-1-back",1440.0,2702.6,-3146.0,156.7504119873047,1440.0,2593.2,-2236.3,916.255,"dryCell","independent 71139 dry floor","outdoors"},
 {"1441-split-979-5923-1-out",1441.0,-5403.9,-2411.5,89.7172622680664,1441.0,-5170.2,-2567.3,280.872,"dryCell","independent 71139 dry floor","outdoors"},
 {"1441-split-979-5923-1-back",1441.0,-5170.2,-2567.3,-50.43758773803711,1441.0,-5403.9,-2411.5,280.872,"dryCell","independent 71139 dry floor","outdoors"},
 {"1441-split-979-6759-2-out",1441.0,-4757.2,-2109.4,83.2058334350586,1441.0,-5104.0,-2336.2,414.377,"dryCell","independent 71139 dry floor","outdoors"},
 {"1441-split-979-6759-2-back",1441.0,-5104.0,-2336.2,-54.54721450805664,1441.0,-4757.2,-2109.4,414.377,"dryCell","independent 71139 dry floor","outdoors"},
 {"1441-split-5923-6759-3-out",1441.0,-4757.2,-2109.4,83.2058334350586,1441.0,-5403.9,-2411.5,713.782,"dryCell","independent 71139 dry floor","outdoors"},
 {"1441-split-5923-6759-3-back",1441.0,-5403.9,-2411.5,89.7172622680664,1441.0,-4757.2,-2109.4,713.782,"dryCell","independent 71139 dry floor","outdoors"},
 {"1441-control-979-979-4-out",1441.0,-4630.0,-1168.1,-47.579673767089844,1441.0,-5396.9,-1667.6,915.224,"dryCell","independent 71139 dry floor","outdoors"},
 {"1441-control-979-979-4-back",1441.0,-5396.9,-1667.6,-54.00481414794922,1441.0,-4630.0,-1168.1,915.224,"dryCell","independent 71139 dry floor","outdoors"},
 {"1442-split-5422-13091-1-out",1442.0,424.7,463.9,98.92137908935547,1442.0,732.5,338.3,332.44,"dryCell","independent 71139 dry floor","outdoors"},
 {"1442-split-5422-13091-1-back",1442.0,732.5,338.3,64.39861297607422,1442.0,424.7,463.9,332.44,"dryCell","independent 71139 dry floor","outdoors"},
 {"1442-control-5422-5422-2-out",1442.0,1013.2,927.1,103.40597534179688,1442.0,835.0,1829.7,920.023,"dryCell","independent 71139 dry floor","outdoors"},
 {"1442-control-5422-5422-2-back",1442.0,835.0,1829.7,-7.590412139892578,1442.0,1013.2,927.1,920.023,"dryCell","independent 71139 dry floor","outdoors"},
 {"1443-control-5422-5422-1-out",1443.0,-1403.3,1514.3,58.9791145324707,1443.0,-1914.6,2280.9,921.468,"dryCell","independent 71139 dry floor","outdoors"},
 {"1443-control-5422-5422-1-back",1443.0,-1914.6,2280.9,59.57482147216797,1443.0,-1403.3,1514.3,921.468,"dryCell","independent 71139 dry floor","outdoors"},
 {"1444-split-979-5422-1-out",1444.0,-5224.9,390.6,59.16002655029297,1444.0,-5258.8,1224.5,834.589,"dryCell","independent 71139 dry floor","outdoors"},
 {"1444-split-979-5422-1-back",1444.0,-5258.8,1224.5,65.28487396240234,1444.0,-5224.9,390.6,834.589,"dryCell","independent 71139 dry floor","outdoors"},
 {"1444-split-979-8123-2-out",1444.0,-4072.7,363.0,56.42905807495117,1444.0,-3967.7,172.1,217.871,"dryCell","independent 71139 dry floor","outdoors"},
 {"1444-split-979-8123-2-back",1444.0,-3967.7,172.1,102.53587341308594,1444.0,-4072.7,363.0,217.871,"dryCell","independent 71139 dry floor","outdoors"},
 {"1444-split-5422-8123-3-out",1444.0,-3967.7,172.1,102.53587341308594,1444.0,-4780.4,1366.0,1444.257,"dryCell","independent 71139 dry floor","outdoors"},
 {"1444-split-5422-8123-3-back",1444.0,-4780.4,1366.0,105.56842803955078,1444.0,-3967.7,172.1,1444.257,"dryCell","independent 71139 dry floor","outdoors"},
 {"1444-control-979-979-4-out",1444.0,-4182.1,336.2,59.354000091552734,1444.0,-5094.6,236.2,917.963,"dryCell","independent 71139 dry floor","outdoors"},
 {"1444-control-979-979-4-back",1444.0,-5094.6,236.2,46.417327880859375,1444.0,-4182.1,336.2,917.963,"dryCell","independent 71139 dry floor","outdoors"},
 {"1445-control-5422-5422-1-out",1445.0,-2964.4,-3009.1,35.664546966552734,1445.0,-2578.0,-3817.9,896.361,"dryCell","independent 71139 dry floor","outdoors"},
 {"1445-control-5422-5422-1-back",1445.0,-2578.0,-3817.9,2.6757583618164062,1445.0,-2964.4,-3009.1,896.361,"dryCell","independent 71139 dry floor","outdoors"},
 {"1446-split-979-2234-1-out",1446.0,-7569.6,-4723.5,10.029889106750488,1446.0,-7842.1,-5104.5,468.42,"dryCell","independent 71139 dry floor","outdoors"},
 {"1446-split-979-2234-1-back",1446.0,-7842.1,-5104.5,6.690967082977295,1446.0,-7569.6,-4723.5,468.42,"dryCell","independent 71139 dry floor","outdoors"},
 {"1446-control-979-979-2-out",1446.0,-7114.2,-3744.3,8.419991493225098,1446.0,-7422.3,-4611.3,920.117,"dryCell","independent 71139 dry floor","outdoors"},
 {"1446-control-979-979-2-back",1446.0,-7422.3,-4611.3,10.253289222717285,1446.0,-7114.2,-3744.3,920.117,"dryCell","independent 71139 dry floor","outdoors"},
 {"1447-control-5422-5422-1-out",1447.0,3591.0,-4415.7,112.63848876953125,1447.0,3745.0,-5287.4,885.199,"dryCell","independent 71139 dry floor","outdoors"},
 {"1447-control-5422-5422-1-back",1447.0,3745.0,-5287.4,86.86325073242188,1447.0,3591.0,-4415.7,885.199,"dryCell","independent 71139 dry floor","outdoors"},
 {"1448-control-5422-5422-1-out",1448.0,4725.1,-802.6,306.68548583984375,1448.0,5611.6,-746.9,888.248,"dryCell","independent 71139 dry floor","outdoors"},
 {"1448-control-5422-5422-1-back",1448.0,5611.6,-746.9,341.3678894042969,1448.0,4725.1,-802.6,888.248,"dryCell","independent 71139 dry floor","outdoors"},
 {"1449-split-2211-3328-1-out",1449.0,-7094.3,-1301.6,-185.523681640625,1449.0,-7171.2,-1123.7,193.809,"dryCell","independent 71139 dry floor","outdoors"},
 {"1449-split-2211-3328-1-back",1449.0,-7171.2,-1123.7,-269.2718200683594,1449.0,-7094.3,-1301.6,193.809,"dryCell","independent 71139 dry floor","outdoors"},
 {"1449-split-2211-3350-2-out",1449.0,-7368.6,-1998.7,-269.5235290527344,1449.0,-7200.6,-2392.9,428.506,"dryCell","independent 71139 dry floor","outdoors"},
 {"1449-split-2211-3350-2-back",1449.0,-7200.6,-2392.9,-217.24472045898438,1449.0,-7368.6,-1998.7,428.506,"dryCell","independent 71139 dry floor","outdoors"},
 {"1449-split-3328-3350-3-out",1449.0,-7200.6,-2392.9,-217.24472045898438,1449.0,-7161.3,-1339.4,1054.233,"dryCell","independent 71139 dry floor","outdoors"},
 {"1449-split-3328-3350-3-back",1449.0,-7161.3,-1339.4,-184.38780212402344,1449.0,-7200.6,-2392.9,1054.233,"dryCell","independent 71139 dry floor","outdoors"},
 {"1449-control-2211-2211-4-out",1449.0,-6868.8,-1997.6,-272.21795654296875,1449.0,-7171.2,-1123.7,924.742,"dryCell","independent 71139 dry floor","outdoors"},
 {"1449-control-2211-2211-4-back",1449.0,-7171.2,-1123.7,-269.2718200683594,1449.0,-6868.8,-1997.6,924.742,"dryCell","independent 71139 dry floor","outdoors"},
 {"1450-control-23206-23206-1-out",1450.0,7858.3,-2215.4,471.61700439453125,1450.0,7870.9,-2594.4,379.209,"dryCell","independent 71139 dry floor","outdoors"},
 {"1450-control-23206-23206-1-back",1450.0,7870.9,-2594.4,486.54693603515625,1450.0,7858.3,-2215.4,379.209,"dryCell","independent 71139 dry floor","outdoors"},
 {"1452-control-19875-19875-1-out",1452.0,7258.7,-4820.5,687.0704345703125,1452.0,6463.8,-5068.0,832.54,"dryCell","independent 71139 dry floor","outdoors"},
 {"1452-control-19875-19875-1-back",1452.0,6463.8,-5068.0,749.0743408203125,1452.0,7258.7,-4820.5,832.54,"dryCell","independent 71139 dry floor","outdoors"},
 {"1456-split-11094-11331-1-out",1456.0,-1181.4,-48.7,162.64935302734375,1456.0,-1057.7,-219.0,210.485,"dryCell","independent 71139 dry floor","outdoors"},
 {"1456-split-11094-11331-1-back",1456.0,-1057.7,-219.0,159.0303497314453,1456.0,-1181.4,-48.7,210.485,"dryCell","independent 71139 dry floor","outdoors"},
 {"1456-control-11331-11331-2-out",1456.0,-1057.7,-219.0,159.0303497314453,1456.0,-1007.2,-289.2,86.477,"dryCell","independent 71139 dry floor","outdoors"},
 {"1456-control-11331-11331-2-back",1456.0,-1007.2,-289.2,159.05421447753906,1456.0,-1057.7,-219.0,86.477,"dryCell","independent 71139 dry floor","outdoors"},
 {"1457-control-24752-24752-1-out",1457.0,10124.1,2230.8,1328.2816162109375,1457.0,9916.6,2630.7,450.529,"dryCell","independent 71139 dry floor","outdoors"},
 {"1457-control-24752-24752-1-back",1457.0,9916.6,2630.7,1316.787841796875,1457.0,10124.1,2230.8,450.529,"dryCell","independent 71139 dry floor","outdoors"},
 {"2482-split-19468-19729-1-out",2482.0,4720.5,-2517.9,1156.5084228515625,2482.0,4925.1,-2493.3,206.074,"dryCell","independent 71139 dry floor","outdoors"},
 {"2482-split-19468-19729-1-back",2482.0,4925.1,-2493.3,1441.71728515625,2482.0,4720.5,-2517.9,206.074,"dryCell","independent 71139 dry floor","outdoors"},
 {"2482-control-19729-19729-2-out",2482.0,4750.0,-2246.8,1191.3525390625,2482.0,5286.4,-2995.1,920.694,"dryCell","independent 71139 dry floor","outdoors"},
 {"2482-control-19729-19729-2-back",2482.0,5286.4,-2995.1,1551.8563232421875,2482.0,4750.0,-2246.8,920.694,"dryCell","independent 71139 dry floor","outdoors"},
 {"2521-control-2-2-1-out",2521.0,2702.8,1163.0,772.502197265625,2521.0,3551.0,807.6,919.648,"dryCell","independent 71139 dry floor","outdoors"},
 {"2521-control-2-2-1-back",2521.0,3551.0,807.6,803.5045166015625,2521.0,2702.8,1163.0,919.648,"dryCell","independent 71139 dry floor","outdoors"},
 {"2548-split-23-4171-1-out",2548.0,-7795.7,-4740.2,12.428214073181152,2548.0,-7924.4,-4779.1,134.45,"dryCell","independent 71139 dry floor","outdoors"},
 {"2548-split-23-4171-1-back",2548.0,-7924.4,-4779.1,21.653528213500977,2548.0,-7795.7,-4740.2,134.45,"dryCell","independent 71139 dry floor","outdoors"},
 {"2548-split-3938-4171-2-out",2548.0,-8942.2,-4600.0,26.17839813232422,2548.0,-9073.2,-4965.1,387.89,"dryCell","independent 71139 dry floor","outdoors"},
 {"2548-split-3938-4171-2-back",2548.0,-9073.2,-4965.1,41.325496673583984,2548.0,-8942.2,-4600.0,387.89,"dryCell","independent 71139 dry floor","outdoors"},
 {"2548-split-23-3938-3-out",2548.0,-9073.2,-4965.1,41.325496673583984,2548.0,-9112.4,-4158.3,807.752,"dryCell","independent 71139 dry floor","outdoors"},
 {"2548-split-23-3938-3-back",2548.0,-9112.4,-4158.3,24.93851661682129,2548.0,-9073.2,-4965.1,807.752,"dryCell","independent 71139 dry floor","outdoors"},
 {"2548-control-4171-4171-4-out",2548.0,-7661.4,-5738.0,58.90791702270508,2548.0,-8261.8,-5040.6,920.243,"dryCell","independent 71139 dry floor","outdoors"},
 {"2548-control-4171-4171-4-back",2548.0,-8261.8,-5040.6,31.552717208862305,2548.0,-7661.4,-5738.0,920.243,"dryCell","independent 71139 dry floor","outdoors"},
 {"2652-control-5422-5422-1-out",2652.0,-2536.6,1308.6,154.59300231933594,2652.0,-2884.9,599.0,790.471,"dryCell","independent 71139 dry floor","outdoors"},
 {"2652-control-5422-5422-1-back",2652.0,-2884.9,599.0,119.61618041992188,2652.0,-2536.6,1308.6,790.471,"dryCell","independent 71139 dry floor","outdoors"},
}
local byStatus={}
for _,r in ipairs(cases)do
 if not selectedFixture or selectedFixture==r[1] then
  for _,faction in ipairs({"Alliance","Horde"})do
   local status=run(r,"outdoors",faction)
   assert(status,"missing stock provider status")
   byStatus[status]=(byStatus[status] or 0)+1
  end
 end
end
out:close()
local sum=0
for k,v in pairs(byStatus)do print(k,v);sum=sum+v end
assert(sum>0)
print("Measured "..sum.." exact native-pin replays (only archived verified outdoor point pairs)")
