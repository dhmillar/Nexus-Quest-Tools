-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local addon=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(addon.."/"..f..".lua"))("NQT",AT)end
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
local mapShown=1449
local chart={[1411]={1411,1,3,1414,-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297},[1412]={1412,1,3,1414,-3835.416015625,-3675.0,266.666015625,2479.1669921875},[1413]={1413,1,3,1414,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},[1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},[1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},[1416]={1416,0,3,1415,-366.66665649414,-2016.6666259766,1500.0,783.33331298828},[1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},[1418]={1418,0,3,1415,-7547.9165039062,-4566.6665039062,-5889.5830078125,-2079.1665039062},[1420]={1420,0,3,1415,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531},[1421]={1421,0,3,1415,-1133.3332519531,-750.0,1666.6666259766,3449.9997558594},[1423]={1423,0,3,1415,825.0,-6558.333984375,3691.6669921875,-2256.25},[1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766},[1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},[1428]={1428,0,3,1415,-8983.3330078125,-3195.8332519531,-7031.2495117188,-266.66665649414},[1429]={1429,0,3,1415,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766},[1431]={1431,0,3,1415,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828},[1432]={1432,0,3,1415,-6327.0830078125,-4752.0830078125,-4487.5,-1993.7498779297},[1433]={1433,0,3,1415,-10022.916015625,-3852.083984375,-8575.0,-1681.25},[1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531},[1435]={1435,0,3,1415,-11150.0,-4516.6665039062,-9620.8330078125,-2222.9165039062},[1436]={1436,0,3,1415,-11733.333007812,-483.33331298828,-9400.0,3016.6665039062},[1437]={1437,0,3,1415,-4904.1665039062,-4525.0,-2147.9165039062,-389.58331298828},[1438]={1438,1,3,1414,8437.5,-1277.0832519531,11831.25,3814.5832519531},[1439]={1439,1,3,1414,3966.6665039062,-3608.3332519531,8333.3330078125,2941.6665039062},[1440]={1440,1,3,1414,829.16662597656,-4066.6665039062,4672.9165039062,1699.9998779297},[1441]={1441,1,3,1414,-6899.9995117188,-4833.3330078125,-3966.6665039062,-433.33331298828},[1442]={1442,1,3,1414,-339.58331298828,-1637.4998779297,2916.6665039062,3245.8332519531},[1443]={1443,1,3,1414,-2545.8332519531,-262.5,452.08331298828,4233.3330078125},[1444]={1444,1,3,1414,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},[1445]={1445,1,3,1414,-5533.3330078125,-6225.0,-2033.3332519531,-974.99993896484},[1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121},[1447]={1447,1,3,1414,1960.4166259766,-8347.916015625,5341.6665039062,-3277.0832519531},[1448]={1448,1,3,1414,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766},[1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},[1450]={1450,1,3,1414,6952.0830078125,-3689.5832519531,8491.666015625,-1381.25},[1452]={1452,1,3,1414,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414},[1453]={1453,0,3,1415,-9154.169921875,-14.58399963379,-7995.830078125,1722.9200439453},[1454]={1454,1,3,1414,1338.4605712891,-5083.2055664062,2273.8771972656,-3680.6010742188},[1455]={1455,0,3,1415,-5096.845703125,-1504.2164306641,-4569.2412109375,-713.59136962891},[1456]={1456,1,3,1414,-1545.8332519531,-527.08331298828,-849.99993896484,516.66662597656},[1457]={1457,1,3,1414,9532.5869140625,1880.0295410156,10238.31640625,2938.3627929688},[1458]={1458,0,3,1415,1237.8411865234,-86.18240356445,1877.9453125,873.19262695313},[2482]={2482,1,3,1414,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},[2521]={2521,2991,3,947,1247.9169921875,-1331.25,4956.25,4231.25},[2548]={2548,0,3,1415,-9700.0,-6741.666015625,-6466.666015625,-1891.666015625},[2652]={2652,1,3,1414,-3266.666015625,-25.0,-1900.0,2025.0}}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return mapShown end,GetCanvas=function()return worldCanvas end}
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
 HasUserWaypoint=function()return false end,
 GetUserWaypoint=function()return nil end,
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
local id,objective,native=0,nil,false
local onQuest,ready=true,false
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
C_QuestLog={
 IsOnQuest=function(q)return q==id and onQuest end, ReadyForTurnIn=function(q)return q==id and ready end,
 GetQuestObjectives=function(q)return q==id and objective or {} end,
 GetNextWaypointForMap=function(q,map) if q==id and native and map==tm then return norm(map,tx,ty) end end,
 GetNextWaypoint=function(q) if q==id and native then return tm,norm(tm,tx,ty) end end,
 GetQuestsOnMap=function(map) if ready and native and map==tm then local a,b=norm(tm,tx,ty);return {{questID=id,uiMapID=tm,inProgress=false,isQuestStart=false,x=a,y=b}} end return {} end,
}
function GetLocale()return "enUS"end
for _,f in ipairs({"Quests","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end

AT.InitQuestRoute()


local function painted()
 local a,b=0,0
 for _,l in ipairs(widgetList)do if l.isLine and l.shown and l.parent.shown then
  if l.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return a,b
end

local examples={{1,3161,-8910.4,-3472.3,11.949249267578125,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{2,3161,-8875.8,-3310.3,14.801115989685059,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{3,3161,-8845.4,-3362.3,9.984888076782227,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{4,3161,-8843,-3467.5,12.778630256652832,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{5,3161,-8840.6,-3360.5,10.260655403137207,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{6,3161,-8840.6,-3313.3,8.98412799835205,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{7,3161,-8827.2,-3424.6,8.873132705688477,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{8,3161,-8730,-3194.2,22.25027847290039,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{9,3161,-8637.1,-4053.5,40.22544479370117,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{10,3161,-8534.9,-3914.8,33.06703186035156,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{11,3161,-8474.2,-2708.2,25.811309814453125,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{12,3161,-8282.6,-2729.5,22.81736183166504,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{13,3161,-8277.6,-2729.9,22.69705581665039,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{14,3161,-8251.8,-2937.6,12.0753755569458,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{15,3161,-8247,-2933.5,12.920333862304688,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{16,3161,-8145.8,-3401,36.82417678833008,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{17,3161,-8056,-2981.3,52.449424743652344,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{18,3161,-7876.9,-3028.8,61.06098937988281,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{19,3161,-7679.2,-3037.2,32.78885269165039,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{20,3161,-7667,-3992.9,9.929457664489746,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{21,3161,-7663.4,-3308.6,71.46479797363281,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{22,3161,-7644.6,-3495,22.051219940185547,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{23,3161,-7641.4,-3490.3,22.738697052001953,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{24,3161,-7589.5,-3807.5,9.018827438354492,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{25,3161,-7271.4,-3469.9,9.244535446166992,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}},{26,3161,-7194.3,-3571.7,11.438395500183105,-7988.700000000001,-3858.4997352218884,17.166175842285156,{{382197,8443,30,0},{382198,9978,1,0}}}}


local expected={["1:Horde:1"]={"routed",1157.1706029794,30,142,3161,true},
["1:Horde:2"]={"routed",1157.1706029794,30,142,3161,true},
["1:Horde:3"]={"routed",1157.1706029794,30,142,-1,true},
["2:Horde:1"]={"routed",1187.3322287765,20,120,3161,true},
["2:Horde:2"]={"routed",1187.3322287765,20,120,3161,true},
["2:Horde:3"]={"routed",1187.3322287765,20,120,-1,true},
["3:Horde:1"]={"routed",1076.7526686567,39,220,3161,true},
["3:Horde:2"]={"routed",1076.7526686567,39,220,3161,true},
["3:Horde:3"]={"routed",1076.7526686567,39,220,-1,true},
["4:Horde:1"]={"routed",1138.2002999372,18,122,3161,true},
["4:Horde:2"]={"routed",1138.2002999372,18,122,3161,true},
["4:Horde:3"]={"routed",1138.2002999372,18,122,-1,true},
["5:Horde:1"]={"routed",1130.3445648097,8,140,3161,true},
["5:Horde:2"]={"routed",1130.3445648097,8,140,3161,true},
["5:Horde:3"]={"routed",1130.3445648097,8,140,-1,true},
["6:Horde:1"]={"routed",1088.5758248756,39,218,3161,true},
["6:Horde:2"]={"routed",1088.5758248756,39,218,3161,true},
["6:Horde:3"]={"routed",1088.5758248756,39,218,-1,true},
["7:Horde:1"]={"routed",1092.1233255824,14,78,3161,true},
["7:Horde:2"]={"routed",1092.1233255824,14,78,3161,true},
["7:Horde:3"]={"routed",1092.1233255824,14,78,-1,true},
["8:Horde:1"]={"routed",1133.7864659181,8,72,3161,true},
["8:Horde:2"]={"routed",1133.7864659181,8,72,3161,true},
["8:Horde:3"]={"routed",1133.7864659181,8,72,-1,true},
["9:Horde:1"]={"routed",733.23548656716,41,166,3161,true},
["9:Horde:2"]={"routed",733.23548656716,41,166,3161,true},
["9:Horde:3"]={"routed",733.23548656716,41,166,-1,true},
["10:Horde:1"]={"routed",590.18618905473,39,140,3161,true},
["10:Horde:2"]={"routed",590.18618905473,39,140,3161,true},
["10:Horde:3"]={"routed",590.18618905473,39,140,-1,true},
["11:Horde:1"]={"routed",1350.6966606965,39,288,3161,true},
["11:Horde:2"]={"routed",1350.6966606965,39,288,3161,true},
["11:Horde:3"]={"routed",1350.6966606965,39,288,-1,true},
["12:Horde:1"]={"routed",1275.4261970149,40,284,3161,true},
["12:Horde:2"]={"routed",1275.4261970149,40,284,3161,true},
["12:Horde:3"]={"routed",1275.4261970149,40,284,-1,true},
["13:Horde:1"]={"routed",1278.7234228856,41,284,3161,true},
["13:Horde:2"]={"routed",1278.7234228856,41,284,3161,true},
["13:Horde:3"]={"routed",1278.7234228856,41,284,-1,true},
["14:Horde:1"]={"routed",1027.5285651741,39,230,3161,true},
["14:Horde:2"]={"routed",1027.5285651741,39,230,3161,true},
["14:Horde:3"]={"routed",1027.5285651741,39,230,-1,true},
["15:Horde:1"]={"routed",1035.4887641791,39,232,3161,true},
["15:Horde:2"]={"routed",1035.4887641791,39,232,3161,true},
["15:Horde:3"]={"routed",1035.4887641791,39,232,-1,true},
["16:Horde:1"]={"routed",522.97308656716,39,114,3161,true},
["16:Horde:2"]={"routed",522.97308656716,39,114,3161,true},
["16:Horde:3"]={"routed",522.97308656716,39,114,-1,true},
["17:Horde:1"]={"routed",908.59414925373,39,220,3161,true},
["17:Horde:2"]={"routed",908.59414925373,39,220,3161,true},
["17:Horde:3"]={"routed",908.59414925373,39,220,-1,true},
["18:Horde:1"]={"routed",877.31908457711,39,208,3161,true},
["18:Horde:2"]={"routed",877.31908457711,39,208,3161,true},
["18:Horde:3"]={"routed",877.31908457711,39,208,-1,true},
["19:Horde:1"]={"routed",951.78953233831,39,206,3161,true},
["19:Horde:2"]={"routed",951.78953233831,39,206,3161,true},
["19:Horde:3"]={"routed",951.78953233831,39,206,-1,true},
["20:Horde:1"]={"routed",366.50060099502,39,78,3161,true},
["20:Horde:2"]={"routed",366.50060099502,39,78,3161,true},
["20:Horde:3"]={"routed",366.50060099502,39,78,-1,true},
["21:Horde:1"]={"routed",687.73721791045,39,138,3161,true},
["21:Horde:2"]={"routed",687.73721791045,39,138,3161,true},
["21:Horde:3"]={"routed",687.73721791045,39,138,-1,true},
["22:Horde:1"]={"routed",512.612839801,39,94,3161,true},
["22:Horde:2"]={"routed",512.612839801,39,94,3161,true},
["22:Horde:3"]={"routed",512.612839801,39,94,-1,true},
["23:Horde:1"]={"routed",523.87026467662,39,96,3161,true},
["23:Horde:2"]={"routed",523.87026467662,39,96,3161,true},
["23:Horde:3"]={"routed",523.87026467662,39,96,-1,true},
["24:Horde:1"]={"routed",416.42755820896,39,98,3161,true},
["24:Horde:2"]={"routed",416.42755820896,39,98,3161,true},
["24:Horde:3"]={"routed",416.42755820896,39,98,-1,true},
["25:Horde:1"]={"routed",876.61623084577,39,178,3161,true},
["25:Horde:2"]={"routed",876.61623084577,39,178,3161,true},
["25:Horde:3"]={"routed",876.61623084577,39,178,-1,true},
["26:Horde:1"]={"routed",913.35428457711,39,198,3161,true},
["26:Horde:2"]={"routed",913.35428457711,39,198,3161,true},
["26:Horde:3"]={"routed",913.35428457711,39,198,-1,true},
["1:Alliance:1"]={"routed",1157.1706029794,30,142,3161,true},
["1:Alliance:2"]={"routed",1157.1706029794,30,142,3161,true},
["1:Alliance:3"]={"routed",1157.1706029794,30,142,-1,true},
["2:Alliance:1"]={"routed",1187.3322287765,20,120,3161,true},
["2:Alliance:2"]={"routed",1187.3322287765,20,120,3161,true},
["2:Alliance:3"]={"routed",1187.3322287765,20,120,-1,true},
["3:Alliance:1"]={"routed",1076.7526686567,39,220,3161,true},
["3:Alliance:2"]={"routed",1076.7526686567,39,220,3161,true},
["3:Alliance:3"]={"routed",1076.7526686567,39,220,-1,true},
["4:Alliance:1"]={"routed",1138.2002999372,18,122,3161,true},
["4:Alliance:2"]={"routed",1138.2002999372,18,122,3161,true},
["4:Alliance:3"]={"routed",1138.2002999372,18,122,-1,true},
["5:Alliance:1"]={"routed",1130.3445648097,8,140,3161,true},
["5:Alliance:2"]={"routed",1130.3445648097,8,140,3161,true},
["5:Alliance:3"]={"routed",1130.3445648097,8,140,-1,true},
["6:Alliance:1"]={"routed",1088.5758248756,39,218,3161,true},
["6:Alliance:2"]={"routed",1088.5758248756,39,218,3161,true},
["6:Alliance:3"]={"routed",1088.5758248756,39,218,-1,true},
["7:Alliance:1"]={"routed",1092.1233255824,14,78,3161,true},
["7:Alliance:2"]={"routed",1092.1233255824,14,78,3161,true},
["7:Alliance:3"]={"routed",1092.1233255824,14,78,-1,true},
["8:Alliance:1"]={"routed",1133.7864659181,8,72,3161,true},
["8:Alliance:2"]={"routed",1133.7864659181,8,72,3161,true},
["8:Alliance:3"]={"routed",1133.7864659181,8,72,-1,true},
["9:Alliance:1"]={"routed",733.23548656716,41,166,3161,true},
["9:Alliance:2"]={"routed",733.23548656716,41,166,3161,true},
["9:Alliance:3"]={"routed",733.23548656716,41,166,-1,true},
["10:Alliance:1"]={"routed",590.18618905473,39,140,3161,true},
["10:Alliance:2"]={"routed",590.18618905473,39,140,3161,true},
["10:Alliance:3"]={"routed",590.18618905473,39,140,-1,true},
["11:Alliance:1"]={"routed",1350.6966606965,39,288,3161,true},
["11:Alliance:2"]={"routed",1350.6966606965,39,288,3161,true},
["11:Alliance:3"]={"routed",1350.6966606965,39,288,-1,true},
["12:Alliance:1"]={"routed",1275.4261970149,40,284,3161,true},
["12:Alliance:2"]={"routed",1275.4261970149,40,284,3161,true},
["12:Alliance:3"]={"routed",1275.4261970149,40,284,-1,true},
["13:Alliance:1"]={"routed",1278.7234228856,41,284,3161,true},
["13:Alliance:2"]={"routed",1278.7234228856,41,284,3161,true},
["13:Alliance:3"]={"routed",1278.7234228856,41,284,-1,true},
["14:Alliance:1"]={"routed",1027.5285651741,39,230,3161,true},
["14:Alliance:2"]={"routed",1027.5285651741,39,230,3161,true},
["14:Alliance:3"]={"routed",1027.5285651741,39,230,-1,true},
["15:Alliance:1"]={"routed",1035.4887641791,39,232,3161,true},
["15:Alliance:2"]={"routed",1035.4887641791,39,232,3161,true},
["15:Alliance:3"]={"routed",1035.4887641791,39,232,-1,true},
["16:Alliance:1"]={"routed",522.97308656716,39,114,3161,true},
["16:Alliance:2"]={"routed",522.97308656716,39,114,3161,true},
["16:Alliance:3"]={"routed",522.97308656716,39,114,-1,true},
["17:Alliance:1"]={"routed",908.59414925373,39,220,3161,true},
["17:Alliance:2"]={"routed",908.59414925373,39,220,3161,true},
["17:Alliance:3"]={"routed",908.59414925373,39,220,-1,true},
["18:Alliance:1"]={"routed",877.31908457711,39,208,3161,true},
["18:Alliance:2"]={"routed",877.31908457711,39,208,3161,true},
["18:Alliance:3"]={"routed",877.31908457711,39,208,-1,true},
["19:Alliance:1"]={"routed",951.78953233831,39,206,3161,true},
["19:Alliance:2"]={"routed",951.78953233831,39,206,3161,true},
["19:Alliance:3"]={"routed",951.78953233831,39,206,-1,true},
["20:Alliance:1"]={"routed",366.50060099502,39,78,3161,true},
["20:Alliance:2"]={"routed",366.50060099502,39,78,3161,true},
["20:Alliance:3"]={"routed",366.50060099502,39,78,-1,true},
["21:Alliance:1"]={"routed",687.73721791045,39,138,3161,true},
["21:Alliance:2"]={"routed",687.73721791045,39,138,3161,true},
["21:Alliance:3"]={"routed",687.73721791045,39,138,-1,true},
["22:Alliance:1"]={"routed",512.612839801,39,94,3161,true},
["22:Alliance:2"]={"routed",512.612839801,39,94,3161,true},
["22:Alliance:3"]={"routed",512.612839801,39,94,-1,true},
["23:Alliance:1"]={"routed",523.87026467662,39,96,3161,true},
["23:Alliance:2"]={"routed",523.87026467662,39,96,3161,true},
["23:Alliance:3"]={"routed",523.87026467662,39,96,-1,true},
["24:Alliance:1"]={"routed",416.42755820896,39,98,3161,true},
["24:Alliance:2"]={"routed",416.42755820896,39,98,3161,true},
["24:Alliance:3"]={"routed",416.42755820896,39,98,-1,true},
["25:Alliance:1"]={"routed",876.61623084577,39,178,3161,true},
["25:Alliance:2"]={"routed",876.61623084577,39,178,3161,true},
["25:Alliance:3"]={"routed",876.61623084577,39,178,-1,true},
["26:Alliance:1"]={"routed",913.35428457711,39,198,3161,true},
["26:Alliance:2"]={"routed",913.35428457711,39,198,3161,true},
["26:Alliance:3"]={"routed",913.35428457711,39,198,-1,true}}
local cold={["1:Horde:1"]={"provider_missing",0,0,0,3161,false},
["2:Horde:1"]={"provider_missing",0,0,0,3161,false},
["3:Horde:1"]={"routed",446.99976915423,39,80,3161,false},
["4:Horde:1"]={"provider_missing",0,0,0,3161,false},
["5:Horde:1"]={"provider_missing",0,0,0,3161,false},
["6:Horde:1"]={"routed",404.13583283582,39,80,3161,false},
["7:Horde:1"]={"provider_missing",0,0,0,3161,false},
["8:Horde:1"]={"provider_missing",0,0,0,3161,false},
["9:Horde:1"]={"routed",1233.7908855721,39,252,3161,false},
["10:Horde:1"]={"routed",1097.8046089552,39,246,3161,false},
["11:Horde:1"]={"arrival",0,0,0,3161,false},
["12:Horde:1"]={"routed",194.34200199005,39,48,3161,false},
["13:Horde:1"]={"routed",202.30220099502,39,50,3161,false},
["14:Horde:1"]={"arrival",0,0,0,3161,false},
["15:Horde:1"]={"arrival",0,0,0,3161,false},
["16:Horde:1"]={"routed",512.51567761194,39,118,3161,false},
["17:Horde:1"]={"routed",210.82813134328,39,48,3161,false},
["18:Horde:1"]={"routed",413.69606368159,38,94,3161,false},
["19:Horde:1"]={"routed",615.99826467662,39,144,3161,false},
["20:Horde:1"]={"routed",1299.4039562189,39,266,3161,false},
["21:Horde:1"]={"routed",744.02434228856,39,148,3161,false},
["22:Horde:1"]={"routed",839.07816119403,39,152,3161,false},
["23:Horde:1"]={"routed",843.74113432836,39,154,3161,false},
["24:Horde:1"]={"routed",1149.2916378109,39,220,3161,false},
["25:Horde:1"]={"routed",1200.0186109453,39,246,3161,false},
["26:Horde:1"]={"routed",1322.4845373134,39,266,3161,false},
["1:Alliance:1"]={"provider_missing",0,0,0,3161,false},
["2:Alliance:1"]={"provider_missing",0,0,0,3161,false},
["3:Alliance:1"]={"routed",446.99976915423,39,80,3161,false},
["4:Alliance:1"]={"provider_missing",0,0,0,3161,false},
["5:Alliance:1"]={"provider_missing",0,0,0,3161,false},
["6:Alliance:1"]={"routed",404.13583283582,39,80,3161,false},
["7:Alliance:1"]={"provider_missing",0,0,0,3161,false},
["8:Alliance:1"]={"provider_missing",0,0,0,3161,false},
["9:Alliance:1"]={"routed",1233.7908855721,39,252,3161,false},
["10:Alliance:1"]={"routed",1097.8046089552,39,246,3161,false},
["11:Alliance:1"]={"arrival",0,0,0,3161,false},
["12:Alliance:1"]={"routed",194.34200199005,39,48,3161,false},
["13:Alliance:1"]={"routed",202.30220099502,39,50,3161,false},
["14:Alliance:1"]={"arrival",0,0,0,3161,false},
["15:Alliance:1"]={"arrival",0,0,0,3161,false},
["16:Alliance:1"]={"routed",512.51567761194,39,118,3161,false},
["17:Alliance:1"]={"routed",210.82813134328,39,48,3161,false},
["18:Alliance:1"]={"routed",413.69606368159,38,94,3161,false},
["19:Alliance:1"]={"routed",615.99826467662,39,144,3161,false},
["20:Alliance:1"]={"routed",1299.4039562189,39,266,3161,false},
["21:Alliance:1"]={"routed",744.02434228856,39,148,3161,false},
["22:Alliance:1"]={"routed",839.07816119403,39,152,3161,false},
["23:Alliance:1"]={"routed",843.74113432836,39,154,3161,false},
["24:Alliance:1"]={"routed",1149.2916378109,39,220,3161,false},
["25:Alliance:1"]={"routed",1200.0186109453,39,246,3161,false},
["26:Alliance:1"]={"routed",1322.4845373134,39,266,3161,false}}
local changed={[1]=true,[2]=true,[4]=true,[5]=true,[7]=true,[8]=true}
local canonical=true
m,tm,mapShown,world,ready=1446,1446,1446,1,true
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function sample()
 AT.CancelQuestWalking(); t=t+40; update()
 local a,b=painted()
 local p=AT.snapshot and AT.snapshot.path
 local dst=AT.snapshot and AT.snapshot.selected
 local nx,ny=norm(tm,tx,ty)
 local hit=dst and dst.map==tm and nx and math.abs(dst.x-nx)<1e-7 and math.abs(dst.y-ny)<1e-7
 return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit
end
local function assertResult(k,E)
 assert(E,"missing expected state")
 local st,Y,M,W,nav,hit=sample()
 assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact Tanaris return/active state changed: "..k)
end
local function withRemoved(q,sx,sy,dx,dy,f)
 local j,found
 for k,l in ipairs(q.legs) do local a,b=l[1],l[2]
  if l.forwardOnly and l.returnQuest==id and not l.pinOnly and not l.questOnly and a[4]==sx and a[5]==sy and math.abs(b[4]-dx)<1e-9 and math.abs(b[5]-dy)<1e-9 then j=k;found=table.remove(q.legs,k);break end
 end
 assert(found,"exact guarded Tanaris turn-in record missing")
 local a={f()}
 table.insert(q.legs,j,found)
 return a
end
local function noChange(q,sx,sy,dx,dy,f)
 local with={f()}
 local without=withRemoved(q,sx,sy,dx,dy,f)
 for i,v in ipairs(with)do assert(v==without[i],"guard incorrectly admitted a tagged return") end
end
local function providerWalk(pin)
 local a,b=norm(1446,x,y); local c,d=norm(1446,tx,ty)
 local start,goal={map=1446,x=a,y=b},{map=1446,x=c,y=d}
 local api=AT.GetBundledWalkingAPI(start,true,goal,pin)
 local path,reason=nil,"provider_missing"
 if api then
  local _,msg=api:WalkPath(start,goal,function(p,e)path,reason=p,e end,nil,pin)
  if msg then reason=msg end
  drain()
 end
 return path and path.yards or 0,reason or "routed"
end
for _,s in ipairs({"Horde","Alliance"}) do side=s
 for _,row in ipairs(examples) do
  local i,targetZ,os
  i,id,x,y,z,tx,ty,targetZ,os=unpack(row)
  for mode=1,3 do
   ready=true;native=mode==1; pinned=mode==3; objective={}
   for j,o in ipairs(os) do objective[j]={type=o[4]==1 and "monster" or "item",objectiveID=o[1],itemID=o[4]==0 and o[2] or nil,creatureID=o[4]==1 and o[2] or nil,numRequired=o[3],finished=true} end
   local poi=C_QuestLog.GetQuestsOnMap(1446)[1]
   if mode==1 then assert(poi and poi.questID==id and not poi.inProgress and not poi.isQuestStart) else assert(not poi) end
   local key=i..":"..s..":"..tostring(mode)
   local E=expected[key]
   assertResult(key,E)
   if changed[i] then
    assert(E[2]>100 and E[2]<2600 and (mode==2 or E[6]),"return must remain within original route cap and exact destination scope")
    if canonical and mode==2 then
     local a,b,c=AT.GetQuestTurnInPoint(id,1446);assert(a==1446 and b==.5275 and c==.4595,"no-POI must use canonical Marvon, not current typed location")
    end
   end
   if changed[i] and pinned then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[1446])
    local sx,sy,sz,dx,dy=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=sz+(k==4 and 26 or 0);m=k==5 and 1414 or 1446;ty=dy+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     noChange(q,sx,sy,dx,dy,sample)
    end
    clientBuild="71139";indoors=false;instance=false;z=sz;m=1446;ty=dy;side=s
    x,y,z,tx,ty=dx,dy,targetZ,sx,sy
    noChange(q,sx,sy,dx,dy,sample)
    x,y,z,tx,ty=sx,sy,sz,dx,dy
    pinned=false;native=true;ready=true
    local real=AT.IsQuestTurnInNavigation
    for _,variant in ipairs({function()return false end,function()return nil end,function()error("quest turn-in provider unavailable")end}) do
     AT.IsQuestTurnInNavigation=variant
     noChange(q,sx,sy,dx,dy,function()return providerWalk(false)end)
     local p=providerWalk(true); assert(math.abs(p-E[2])<.01,"false/nil/throw must not suppress real native exact pin")
    end
    AT.IsQuestTurnInNavigation=real
    local nav=AT.GetWalkingNavigationID
    AT.GetWalkingNavigationID=function()return id==2605 and 3161 or 2605,"selected" end
    AT.IsQuestTurnInNavigation=function()return true end
    noChange(q,sx,sy,dx,dy,function()return providerWalk(false)end)
    AT.GetWalkingNavigationID=nav;AT.IsQuestTurnInNavigation=real
   end
  end
  -- Real in-progress caller keeps the exact same stale native XY. Only the
  -- tagged ready route is refused: valid legacy active routes stay in place.
  ready=false; native=true;pinned=false
  for _,o in ipairs(objective)do o.finished=false end
  assert(AT.GetWalkingNavigationID()==id and not AT.IsQuestTurnInNavigation(id))
  local k=i..":"..s..":1"; assertResult("incomplete:"..k,cold[k])
 end
end
print(canonical and "Marvon: six canonical ready/no-POI/native directions and stale selector controls" or "Current Tanaris recipients: ten exact ready/native directions and stale selector controls")
