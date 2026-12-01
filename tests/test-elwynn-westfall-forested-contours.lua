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

local examples={{1,99127,1,1,1429,-9515.9,-179.7,57.751502990722656,-9437.4,-83.3,57.7456169128418,{{286205,479441,7,0}}},{2,99127,1,1,1429,-9437.4,-83.3,57.7456169128418,-9515.9,-179.7,57.751502990722656,{{286205,479441,7,0}}},{3,99127,1,1,1429,-9455.7,-183.7,57.70380401611328,-9437.4,-83.3,57.7456169128418,{{286205,479441,7,0}}},{4,99127,1,1,1429,-9437.4,-83.3,57.7456169128418,-9455.7,-183.7,57.70380401611328,{{286205,479441,7,0}}},{5,99127,1,1,1429,-9515.9,-179.7,57.751502990722656,-9465.4,-91.5,57.02529525756836,{{286205,479441,7,0}}},{6,99127,1,1,1429,-9465.4,-91.5,57.02529525756836,-9515.9,-179.7,57.751502990722656,{{286205,479441,7,0}}},{7,99127,1,1,1429,-9465.4,-91.5,57.02529525756836,-9455.7,-183.7,57.70380401611328,{{286205,479441,7,0}}},{8,99127,1,1,1429,-9455.7,-183.7,57.70380401611328,-9465.4,-91.5,57.02529525756836,{{286205,479441,7,0}}},{9,99127,1,1,1429,-9504.3,-146.3,57.720184326171875,-9437.4,-83.3,57.7456169128418,{{286205,479441,7,0}}},{10,99127,1,1,1429,-9437.4,-83.3,57.7456169128418,-9504.3,-146.3,57.720184326171875,{{286205,479441,7,0}}},{13,99128,1,1,1429,-9541.3,-224.5,61.289363861083984,-9532.4,-385.9,57.94823455810547,{{285,479405,7,1},{735,479404,4,1}}},{14,99128,1,1,1429,-9532.4,-385.9,57.94823455810547,-9541.3,-224.5,61.289363861083984,{{285,479405,7,1},{735,479404,4,1}}},{15,99128,2,2,1429,-9553.6,-358.2,63.2524528503418,-9544.5,-221.7,62.06411361694336,{{285,479405,7,1},{735,479404,4,1}}},{16,99128,2,2,1429,-9544.5,-221.7,62.06411361694336,-9553.6,-358.2,63.2524528503418,{{285,479405,7,1},{735,479404,4,1}}},{17,99130,2,2,1429,-9951.8,31.8,33.067726135253906,-9886,396.1,35.268272399902344,{{286215,479454,6,0},{286214,479453,18,0}}},{18,99130,2,2,1429,-9886,396.1,35.268272399902344,-9951.8,31.8,33.067726135253906,{{286215,479454,6,0},{286214,479453,18,0}}},{19,99130,2,2,1429,-10009,68.4,34.75904083251953,-9886,396.1,35.268272399902344,{{286215,479454,6,0},{286214,479453,18,0}}},{20,99130,2,2,1429,-9886,396.1,35.268272399902344,-10009,68.4,34.75904083251953,{{286215,479454,6,0},{286214,479453,18,0}}},{21,99130,2,2,1429,-9963.4,56.8,33.559486389160156,-9886,396.1,35.268272399902344,{{286215,479454,6,0},{286214,479453,18,0}}},{22,99130,2,2,1429,-9886,396.1,35.268272399902344,-9963.4,56.8,33.559486389160156,{{286215,479454,6,0},{286214,479453,18,0}}},{23,99130,2,2,1429,-9951.8,31.8,33.067726135253906,-9925.2,348.7,34.390830993652344,{{286215,479454,6,0},{286214,479453,18,0}}},{24,99130,2,2,1429,-9925.2,348.7,34.390830993652344,-9951.8,31.8,33.067726135253906,{{286215,479454,6,0},{286214,479453,18,0}}},{27,99130,2,2,1429,-9963.4,56.8,33.559486389160156,-9925.2,348.7,34.390830993652344,{{286215,479454,6,0},{286214,479453,18,0}}},{28,99130,2,2,1429,-9925.2,348.7,34.390830993652344,-9963.4,56.8,33.559486389160156,{{286215,479454,6,0},{286214,479453,18,0}}},{29,99130,2,2,1429,-10009,68.4,34.75904083251953,-9925.2,348.7,34.390830993652344,{{286215,479454,6,0},{286214,479453,18,0}}},{30,99130,2,2,1429,-9925.2,348.7,34.390830993652344,-10009,68.4,34.75904083251953,{{286215,479454,6,0},{286214,479453,18,0}}},{33,99130,1,1,1429,-10018.4,85.5,33.9106330871582,-9881.8,114.4,32.54416275024414,{{286215,479454,6,0},{286214,479453,18,0}}},{34,99130,1,1,1429,-9881.8,114.4,32.54416275024414,-10018.4,85.5,33.9106330871582,{{286215,479454,6,0},{286214,479453,18,0}}},{37,99130,1,1,1429,-9996.4,94.4,35.215606689453125,-9881.8,114.4,32.54416275024414,{{286215,479454,6,0},{286214,479453,18,0}}},{38,99130,1,1,1429,-9881.8,114.4,32.54416275024414,-9996.4,94.4,35.215606689453125,{{286215,479454,6,0},{286214,479453,18,0}}},{39,99130,1,1,1429,-10018.4,85.5,33.9106330871582,-9933.8,40.2,32.71449279785156,{{286215,479454,6,0},{286214,479453,18,0}}},{40,99130,1,1,1429,-9933.8,40.2,32.71449279785156,-10018.4,85.5,33.9106330871582,{{286215,479454,6,0},{286214,479453,18,0}}},{41,99130,1,1,1429,-9933.8,40.2,32.71449279785156,-9881.8,114.4,32.54416275024414,{{286215,479454,6,0},{286214,479453,18,0}}},{42,99130,1,1,1429,-9881.8,114.4,32.54416275024414,-9933.8,40.2,32.71449279785156,{{286215,479454,6,0},{286214,479453,18,0}}},{47,7,1,1,1429,-8826.7,-214.8,83.96636199951172,-8796.7,-95.8,84.58348083496094,{{6,380079,10,1}}},{48,7,1,1,1429,-8796.7,-95.8,84.58348083496094,-8826.7,-214.8,83.96636199951172,{{6,380079,10,1}}},{49,7,1,1,1429,-8826.7,-214.8,83.96636199951172,-8795.9,-122.4,83.64485168457031,{{6,380079,10,1}}},{50,7,1,1,1429,-8795.9,-122.4,83.64485168457031,-8826.7,-214.8,83.96636199951172,{{6,380079,10,1}}},{63,14,1,1,1436,-11247.9,1460.9,89.06501770019531,-11096.3,1170,55.90578842163086,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{64,14,1,1,1436,-11096.3,1170,55.90578842163086,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{65,14,1,1,1436,-11247.9,1460.9,89.06501770019531,-11243.2,1151.2,89.33577728271484,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{66,14,1,1,1436,-11243.2,1151.2,89.33577728271484,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{67,14,1,1,1436,-11247.9,1460.9,89.06501770019531,-11233.6,1163,89.06678009033203,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{68,14,1,1,1436,-11233.6,1163,89.06678009033203,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{69,14,1,1,1436,-11247.9,1460.9,89.06501770019531,-11145,1190.7,70.7069091796875,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{70,14,1,1,1436,-11145,1190.7,70.7069091796875,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{71,14,2,2,1436,-11241.6,1400.9,89.28545379638672,-11092.4,1165,54.02055358886719,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{72,14,2,2,1436,-11092.4,1165,54.02055358886719,-11241.6,1400.9,89.28545379638672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{73,14,1,1,1436,-11241,1394.1,89.58550262451172,-11096.3,1170,55.90578842163086,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{74,14,1,1,1436,-11096.3,1170,55.90578842163086,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{75,14,1,1,1436,-11247.9,1460.9,89.06501770019531,-11221,1200.2,89.7732925415039,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{76,14,1,1,1436,-11221,1200.2,89.7732925415039,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{77,14,1,1,1436,-11223.7,1387.3,89.05045318603516,-11096.3,1170,55.90578842163086,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{78,14,1,1,1436,-11096.3,1170,55.90578842163086,-11223.7,1387.3,89.05045318603516,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{79,14,1,1,1436,-11243.2,1151.2,89.33577728271484,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{80,14,1,1,1436,-11241,1394.1,89.58550262451172,-11243.2,1151.2,89.33577728271484,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{81,14,1,1,1436,-11243.2,1151.2,89.33577728271484,-11223.7,1387.3,89.05045318603516,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{82,14,1,1,1436,-11223.7,1387.3,89.05045318603516,-11243.2,1151.2,89.33577728271484,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{83,14,1,1,1436,-11241,1394.1,89.58550262451172,-11233.6,1163,89.06678009033203,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{84,14,1,1,1436,-11233.6,1163,89.06678009033203,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{85,14,1,1,1436,-11262,1232.5,94.92391204833984,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{86,14,1,1,1436,-11247.9,1460.9,89.06501770019531,-11262,1232.5,94.92391204833984,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{87,14,1,1,1436,-11241,1394.1,89.58550262451172,-11145,1190.7,70.7069091796875,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{88,14,1,1,1436,-11145,1190.7,70.7069091796875,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{89,14,1,1,1436,-11233.6,1163,89.06678009033203,-11223.7,1387.3,89.05045318603516,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{90,14,1,1,1436,-11223.7,1387.3,89.05045318603516,-11233.6,1163,89.06678009033203,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{91,14,1,1,1436,-11223.7,1387.3,89.05045318603516,-11145,1190.7,70.7069091796875,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{92,14,1,1,1436,-11145,1190.7,70.7069091796875,-11223.7,1387.3,89.05045318603516,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{93,14,1,1,1436,-11241,1394.1,89.58550262451172,-11221,1200.2,89.7732925415039,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{94,14,1,1,1436,-11221,1200.2,89.7732925415039,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{95,14,1,1,1436,-11223.7,1387.3,89.05045318603516,-11221,1200.2,89.7732925415039,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{96,14,1,1,1436,-11221,1200.2,89.7732925415039,-11223.7,1387.3,89.05045318603516,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}}}

-- Official 71139 observation pairs: player item-credit poses, not claimed creature spawns.
local expected={["1:Alliance:false"]={"routed",150.44376517413,33,32,99127,true},
["1:Alliance:true"]={"routed",150.44376517413,33,32,-1,true},
["2:Alliance:false"]={"routed",144.87006264417,42,42,99127,true},
["2:Alliance:true"]={"routed",144.87006264417,42,42,-1,true},
["3:Alliance:false"]={"routed",320.86748640604,82,82,99127,true},
["3:Alliance:true"]={"routed",320.86748640604,82,82,-1,true},
["4:Alliance:false"]={"routed",320.86749519284,66,92,99127,true},
["4:Alliance:true"]={"routed",320.86749519284,66,92,-1,true},
["5:Alliance:false"]={"routed",96.088119402985,21,20,99127,true},
["5:Alliance:true"]={"routed",96.088119402985,21,20,-1,true},
["6:Alliance:false"]={"routed",111.77542502858,26,26,99127,true},
["6:Alliance:true"]={"routed",111.77542502858,26,26,-1,true},
["7:Alliance:false"]={"routed",351.28385539122,104,104,99127,true},
["7:Alliance:true"]={"routed",351.28385539122,104,104,-1,true},
["8:Alliance:false"]={"routed",351.28385832013,88,88,99127,true},
["8:Alliance:true"]={"routed",351.28385832013,88,88,-1,true},
["9:Alliance:false"]={"routed",107.71909649398,24,24,99127,true},
["9:Alliance:true"]={"routed",107.71909649398,24,24,-1,true},
["10:Alliance:false"]={"routed",107.71909356507,34,34,99127,true},
["10:Alliance:true"]={"routed",107.71909356507,34,34,-1,true},
["13:Alliance:false"]={"routed",154.54100696517,39,38,99128,true},
["13:Alliance:true"]={"routed",154.54100696517,39,38,-1,true},
["14:Alliance:false"]={"routed",162.50120597015,38,40,99128,true},
["14:Alliance:true"]={"routed",162.50120597015,38,40,-1,true},
["15:Alliance:false"]={"routed",469.1831721393,71,98,99128,false},
["15:Alliance:true"]={"routed",133.9576358209,33,32,-1,true},
["16:Alliance:false"]={"routed",144.90579571038,20,20,99128,true},
["16:Alliance:true"]={"routed",144.90579571038,20,20,-1,true},
["17:Alliance:false"]={"routed",395.84418706468,41,92,99130,true},
["17:Alliance:true"]={"routed",395.84418706468,41,92,-1,true},
["18:Alliance:false"]={"routed",395.84418706468,39,92,99130,true},
["18:Alliance:true"]={"routed",395.84418706468,39,92,-1,true},
["19:Alliance:false"]={"routed",379.12377313433,39,82,99130,true},
["19:Alliance:true"]={"routed",379.12377313433,39,82,-1,true},
["20:Alliance:false"]={"routed",49.692672636816,11,10,99130,false},
["20:Alliance:true"]={"routed",367.86634825871,39,80,-1,true},
["21:Alliance:false"]={"routed",367.30061691542,39,84,99130,true},
["21:Alliance:true"]={"routed",367.30061691542,39,84,-1,true},
["22:Alliance:false"]={"routed",367.30061691542,39,84,99130,true},
["22:Alliance:true"]={"routed",367.30061691542,39,84,-1,true},
["23:Alliance:false"]={"routed",331.59686368159,41,80,99130,true},
["23:Alliance:true"]={"routed",331.59686368159,41,80,-1,true},
["24:Alliance:false"]={"routed",331.59686368159,39,80,99130,true},
["24:Alliance:true"]={"routed",331.59686368159,39,80,-1,true},
["27:Alliance:false"]={"routed",303.05329353234,39,72,99130,true},
["27:Alliance:true"]={"routed",303.05329353234,39,72,-1,true},
["28:Alliance:false"]={"routed",303.05329353234,39,72,99130,true},
["28:Alliance:true"]={"routed",303.05329353234,39,72,-1,true},
["29:Alliance:false"]={"routed",314.87644975124,39,70,99130,true},
["29:Alliance:true"]={"routed",314.87644975124,39,70,-1,true},
["30:Alliance:false"]={"routed",49.692672636816,11,10,99130,false},
["30:Alliance:true"]={"routed",303.61902487562,39,68,-1,true},
["33:Alliance:false"]={"routed",153.47814821231,18,18,99130,true},
["33:Alliance:true"]={"routed",153.47814821231,18,18,-1,true},
["34:Alliance:false"]={"routed",100.75109253731,23,22,99130,false},
["34:Alliance:true"]={"routed",140.55208756219,33,32,-1,true},
["37:Alliance:false"]={"routed",121.33446368159,29,28,99130,true},
["37:Alliance:true"]={"routed",121.33446368159,29,28,-1,true},
["38:Alliance:false"]={"routed",121.33446368159,29,28,99130,true},
["38:Alliance:true"]={"routed",121.33446368159,29,28,-1,true},
["39:Alliance:false"]={"routed",105.43539122845,28,28,99130,true},
["39:Alliance:true"]={"routed",105.43539122845,28,28,-1,true},
["40:Alliance:false"]={"routed",119.96871641791,27,26,99130,false},
["40:Alliance:true"]={"routed",96.088119402985,21,20,-1,true},
["41:Alliance:false"]={"routed",91.425146268657,19,18,99130,true},
["41:Alliance:true"]={"routed",91.425146268657,19,18,-1,true},
["42:Alliance:false"]={"routed",91.425146268657,19,18,99130,true},
["42:Alliance:true"]={"routed",91.425146268657,19,18,-1,true},
["47:Alliance:false"]={"routed",125.99743681592,31,30,7,true},
["47:Alliance:true"]={"routed",125.99743681592,31,30,-1,true},
["48:Alliance:false"]={"routed",125.99743681592,31,30,7,true},
["48:Alliance:true"]={"routed",125.99743681592,31,30,-1,true},
["49:Alliance:false"]={"routed",105.41406567164,25,24,7,true},
["49:Alliance:true"]={"routed",105.41406567164,25,24,-1,true},
["50:Alliance:false"]={"routed",105.41406567164,25,24,7,true},
["50:Alliance:true"]={"routed",105.41406567164,25,24,-1,true},
["63:Alliance:false"]={"routed",240.73744875622,39,58,14,false},
["63:Alliance:true"]={"routed",349.21445572139,39,72,-1,true},
["64:Alliance:false"]={"routed",355.57746905946,38,54,14,true},
["64:Alliance:true"]={"routed",355.57746905946,38,54,-1,true},
["65:Alliance:false"]={"routed",240.73744875622,39,58,14,false},
["65:Alliance:true"]={"routed",315.67646567164,39,76,-1,true},
["66:Alliance:false"]={"routed",326.93389054726,39,78,14,true},
["66:Alliance:true"]={"routed",326.93389054726,39,78,-1,true},
["67:Alliance:false"]={"routed",307.71626666667,39,74,14,true},
["67:Alliance:true"]={"routed",307.71626666667,39,74,-1,true},
["68:Alliance:false"]={"routed",307.71626666667,39,74,14,true},
["68:Alliance:true"]={"routed",307.71626666667,39,74,-1,true},
["69:Alliance:false"]={"routed",240.73744875622,39,58,14,false},
["69:Alliance:true"]={"routed",305.55050348259,39,66,-1,true},
["70:Alliance:false"]={"routed",314.5062436185,36,54,14,true},
["70:Alliance:true"]={"routed",314.5062436185,36,54,-1,true},
["71:Alliance:false"]={"arrival",0,0,0,14,false},
["71:Alliance:true"]={"routed",285.53286368159,39,56,-1,true},
["72:Alliance:false"]={"routed",293.49306268657,39,58,14,true},
["72:Alliance:true"]={"routed",293.49306268657,39,58,-1,true},
["73:Alliance:false"]={"routed",173.75863084577,39,42,14,false},
["73:Alliance:true"]={"routed",282.23563781095,38,56,-1,true},
["74:Alliance:false"]={"routed",285.94155974494,38,52,14,true},
["74:Alliance:true"]={"routed",285.94155974494,38,52,-1,true},
["75:Alliance:false"]={"routed",275.87547064677,39,66,14,true},
["75:Alliance:true"]={"routed",275.87547064677,39,66,-1,true},
["76:Alliance:false"]={"routed",275.87547064677,39,66,14,true},
["76:Alliance:true"]={"routed",275.87547064677,39,66,-1,true},
["77:Alliance:false"]={"routed",272.52419896209,24,34,14,true},
["77:Alliance:true"]={"routed",272.52419896209,24,34,-1,true},
["78:Alliance:false"]={"routed",272.52419603316,24,42,14,true},
["78:Alliance:true"]={"routed",272.52419603316,24,42,-1,true},
["79:Alliance:false"]={"routed",259.95507263682,39,62,14,true},
["79:Alliance:true"]={"routed",259.95507263682,39,62,-1,true},
["80:Alliance:false"]={"routed",173.75863084577,39,42,14,false},
["80:Alliance:true"]={"routed",248.69764776119,39,60,-1,true},
["81:Alliance:false"]={"arrival",0,0,0,14,false},
["81:Alliance:true"]={"routed",244.03467462687,39,58,-1,true},
["82:Alliance:false"]={"routed",244.58012354682,10,22,14,true},
["82:Alliance:true"]={"routed",244.58012354682,10,22,-1,true},
["83:Alliance:false"]={"routed",240.73744875622,38,58,14,true},
["83:Alliance:true"]={"routed",240.73744875622,38,58,-1,true},
["84:Alliance:false"]={"routed",240.73744875622,39,58,14,true},
["84:Alliance:true"]={"routed",240.73744875622,39,58,-1,true},
["85:Alliance:false"]={"routed",247.33190049751,39,58,14,true},
["85:Alliance:true"]={"routed",247.33190049751,39,58,-1,true},
["86:Alliance:false"]={"routed",247.33190049751,39,58,14,true},
["86:Alliance:true"]={"routed",247.33190049751,39,58,-1,true},
["87:Alliance:false"]={"routed",173.75863084577,39,42,14,false},
["87:Alliance:true"]={"routed",238.57168557214,38,50,-1,true},
["88:Alliance:false"]={"routed",244.87034016183,18,20,14,true},
["88:Alliance:true"]={"routed",244.87034016183,18,20,-1,true},
["89:Alliance:false"]={"arrival",0,0,0,14,false},
["89:Alliance:true"]={"routed",224.81705074627,39,54,-1,true},
["90:Alliance:false"]={"routed",229.05734318037,10,14,14,true},
["90:Alliance:true"]={"routed",229.05734318037,10,14,-1,true},
["91:Alliance:false"]={"routed",231.45297645006,20,26,14,true},
["91:Alliance:true"]={"routed",231.45297645006,20,26,-1,true},
["92:Alliance:false"]={"routed",231.45297352113,22,30,14,true},
["92:Alliance:true"]={"routed",231.45297352113,22,30,-1,true},
["93:Alliance:false"]={"routed",208.89665273632,38,50,14,true},
["93:Alliance:true"]={"routed",208.89665273632,38,50,-1,true},
["94:Alliance:false"]={"routed",208.89665273632,39,50,14,true},
["94:Alliance:true"]={"routed",208.89665273632,39,50,-1,true},
["95:Alliance:false"]={"routed",190.10002153504,14,16,14,true},
["95:Alliance:true"]={"routed",190.10002153504,14,16,-1,true},
["96:Alliance:false"]={"arrival",0,0,0,14,false},
["96:Alliance:true"]={"routed",186.38180298507,39,46,-1,true},
["1:Horde:false"]={"routed",150.44376517413,33,32,99127,true},
["1:Horde:true"]={"routed",150.44376517413,33,32,-1,true},
["2:Horde:false"]={"provider_missing",0,0,0,99127,false},
["2:Horde:true"]={"provider_missing",0,0,0,-1,false},
["3:Horde:false"]={"provider_missing",0,0,0,99127,false},
["3:Horde:true"]={"provider_missing",0,0,0,-1,false},
["4:Horde:false"]={"provider_missing",0,0,0,99127,false},
["4:Horde:true"]={"provider_missing",0,0,0,-1,false},
["5:Horde:false"]={"routed",96.088119402985,21,20,99127,true},
["5:Horde:true"]={"routed",96.088119402985,21,20,-1,true},
["6:Horde:false"]={"provider_missing",0,0,0,99127,false},
["6:Horde:true"]={"provider_missing",0,0,0,-1,false},
["7:Horde:false"]={"provider_missing",0,0,0,99127,false},
["7:Horde:true"]={"provider_missing",0,0,0,-1,false},
["8:Horde:false"]={"provider_missing",0,0,0,99127,false},
["8:Horde:true"]={"provider_missing",0,0,0,-1,false},
["9:Horde:false"]={"provider_missing",0,0,0,99127,false},
["9:Horde:true"]={"provider_missing",0,0,0,-1,false},
["10:Horde:false"]={"provider_missing",0,0,0,99127,false},
["10:Horde:true"]={"provider_missing",0,0,0,-1,false},
["13:Horde:false"]={"routed",154.54100696517,39,38,99128,true},
["13:Horde:true"]={"routed",154.54100696517,39,38,-1,true},
["14:Horde:false"]={"routed",162.50120597015,38,40,99128,true},
["14:Horde:true"]={"routed",162.50120597015,38,40,-1,true},
["15:Horde:false"]={"routed",469.1831721393,71,98,99128,false},
["15:Horde:true"]={"routed",133.9576358209,33,32,-1,true},
["16:Horde:false"]={"provider_missing",0,0,0,99128,false},
["16:Horde:true"]={"provider_missing",0,0,0,-1,false},
["17:Horde:false"]={"routed",395.84418706468,41,92,99130,true},
["17:Horde:true"]={"routed",395.84418706468,41,92,-1,true},
["18:Horde:false"]={"routed",395.84418706468,39,92,99130,true},
["18:Horde:true"]={"routed",395.84418706468,39,92,-1,true},
["19:Horde:false"]={"routed",379.12377313433,39,82,99130,true},
["19:Horde:true"]={"routed",379.12377313433,39,82,-1,true},
["20:Horde:false"]={"routed",49.692672636816,11,10,99130,false},
["20:Horde:true"]={"routed",367.86634825871,39,80,-1,true},
["21:Horde:false"]={"routed",367.30061691542,39,84,99130,true},
["21:Horde:true"]={"routed",367.30061691542,39,84,-1,true},
["22:Horde:false"]={"routed",367.30061691542,39,84,99130,true},
["22:Horde:true"]={"routed",367.30061691542,39,84,-1,true},
["23:Horde:false"]={"routed",331.59686368159,41,80,99130,true},
["23:Horde:true"]={"routed",331.59686368159,41,80,-1,true},
["24:Horde:false"]={"routed",331.59686368159,39,80,99130,true},
["24:Horde:true"]={"routed",331.59686368159,39,80,-1,true},
["27:Horde:false"]={"routed",303.05329353234,39,72,99130,true},
["27:Horde:true"]={"routed",303.05329353234,39,72,-1,true},
["28:Horde:false"]={"routed",303.05329353234,39,72,99130,true},
["28:Horde:true"]={"routed",303.05329353234,39,72,-1,true},
["29:Horde:false"]={"routed",314.87644975124,39,70,99130,true},
["29:Horde:true"]={"routed",314.87644975124,39,70,-1,true},
["30:Horde:false"]={"routed",49.692672636816,11,10,99130,false},
["30:Horde:true"]={"routed",303.61902487562,39,68,-1,true},
["33:Horde:false"]={"provider_missing",0,0,0,99130,false},
["33:Horde:true"]={"provider_missing",0,0,0,-1,false},
["34:Horde:false"]={"routed",100.75109253731,23,22,99130,false},
["34:Horde:true"]={"routed",140.55208756219,33,32,-1,true},
["37:Horde:false"]={"routed",121.33446368159,29,28,99130,true},
["37:Horde:true"]={"routed",121.33446368159,29,28,-1,true},
["38:Horde:false"]={"routed",121.33446368159,29,28,99130,true},
["38:Horde:true"]={"routed",121.33446368159,29,28,-1,true},
["39:Horde:false"]={"provider_missing",0,0,0,99130,false},
["39:Horde:true"]={"provider_missing",0,0,0,-1,false},
["40:Horde:false"]={"routed",119.96871641791,27,26,99130,false},
["40:Horde:true"]={"routed",96.088119402985,21,20,-1,true},
["41:Horde:false"]={"routed",91.425146268657,19,18,99130,true},
["41:Horde:true"]={"routed",91.425146268657,19,18,-1,true},
["42:Horde:false"]={"routed",91.425146268657,19,18,99130,true},
["42:Horde:true"]={"routed",91.425146268657,19,18,-1,true},
["47:Horde:false"]={"routed",125.99743681592,31,30,7,true},
["47:Horde:true"]={"routed",125.99743681592,31,30,-1,true},
["48:Horde:false"]={"routed",125.99743681592,31,30,7,true},
["48:Horde:true"]={"routed",125.99743681592,31,30,-1,true},
["49:Horde:false"]={"routed",105.41406567164,25,24,7,true},
["49:Horde:true"]={"routed",105.41406567164,25,24,-1,true},
["50:Horde:false"]={"routed",105.41406567164,25,24,7,true},
["50:Horde:true"]={"routed",105.41406567164,25,24,-1,true},
["63:Horde:false"]={"routed",240.73744875622,39,58,14,false},
["63:Horde:true"]={"routed",349.21445572139,39,72,-1,true},
["64:Horde:false"]={"provider_missing",0,0,0,14,false},
["64:Horde:true"]={"provider_missing",0,0,0,-1,false},
["65:Horde:false"]={"routed",240.73744875622,39,58,14,false},
["65:Horde:true"]={"routed",315.67646567164,39,76,-1,true},
["66:Horde:false"]={"routed",326.93389054726,39,78,14,true},
["66:Horde:true"]={"routed",326.93389054726,39,78,-1,true},
["67:Horde:false"]={"routed",307.71626666667,39,74,14,true},
["67:Horde:true"]={"routed",307.71626666667,39,74,-1,true},
["68:Horde:false"]={"routed",307.71626666667,39,74,14,true},
["68:Horde:true"]={"routed",307.71626666667,39,74,-1,true},
["69:Horde:false"]={"routed",240.73744875622,39,58,14,false},
["69:Horde:true"]={"routed",305.55050348259,39,66,-1,true},
["70:Horde:false"]={"provider_missing",0,0,0,14,false},
["70:Horde:true"]={"provider_missing",0,0,0,-1,false},
["71:Horde:false"]={"arrival",0,0,0,14,false},
["71:Horde:true"]={"routed",285.53286368159,39,56,-1,true},
["72:Horde:false"]={"routed",293.49306268657,39,58,14,true},
["72:Horde:true"]={"routed",293.49306268657,39,58,-1,true},
["73:Horde:false"]={"routed",173.75863084577,39,42,14,false},
["73:Horde:true"]={"routed",282.23563781095,38,56,-1,true},
["74:Horde:false"]={"provider_missing",0,0,0,14,false},
["74:Horde:true"]={"provider_missing",0,0,0,-1,false},
["75:Horde:false"]={"routed",275.87547064677,39,66,14,true},
["75:Horde:true"]={"routed",275.87547064677,39,66,-1,true},
["76:Horde:false"]={"routed",275.87547064677,39,66,14,true},
["76:Horde:true"]={"routed",275.87547064677,39,66,-1,true},
["77:Horde:false"]={"provider_missing",0,0,0,14,false},
["77:Horde:true"]={"provider_missing",0,0,0,-1,false},
["78:Horde:false"]={"provider_missing",0,0,0,14,false},
["78:Horde:true"]={"provider_missing",0,0,0,-1,false},
["79:Horde:false"]={"routed",259.95507263682,39,62,14,true},
["79:Horde:true"]={"routed",259.95507263682,39,62,-1,true},
["80:Horde:false"]={"routed",173.75863084577,39,42,14,false},
["80:Horde:true"]={"routed",248.69764776119,39,60,-1,true},
["81:Horde:false"]={"arrival",0,0,0,14,false},
["81:Horde:true"]={"routed",244.03467462687,39,58,-1,true},
["82:Horde:false"]={"provider_missing",0,0,0,14,false},
["82:Horde:true"]={"provider_missing",0,0,0,-1,false},
["83:Horde:false"]={"routed",240.73744875622,38,58,14,true},
["83:Horde:true"]={"routed",240.73744875622,38,58,-1,true},
["84:Horde:false"]={"routed",240.73744875622,39,58,14,true},
["84:Horde:true"]={"routed",240.73744875622,39,58,-1,true},
["85:Horde:false"]={"routed",247.33190049751,39,58,14,true},
["85:Horde:true"]={"routed",247.33190049751,39,58,-1,true},
["86:Horde:false"]={"routed",247.33190049751,39,58,14,true},
["86:Horde:true"]={"routed",247.33190049751,39,58,-1,true},
["87:Horde:false"]={"routed",173.75863084577,39,42,14,false},
["87:Horde:true"]={"routed",238.57168557214,38,50,-1,true},
["88:Horde:false"]={"provider_missing",0,0,0,14,false},
["88:Horde:true"]={"provider_missing",0,0,0,-1,false},
["89:Horde:false"]={"arrival",0,0,0,14,false},
["89:Horde:true"]={"routed",224.81705074627,39,54,-1,true},
["90:Horde:false"]={"provider_missing",0,0,0,14,false},
["90:Horde:true"]={"provider_missing",0,0,0,-1,false},
["91:Horde:false"]={"provider_missing",0,0,0,14,false},
["91:Horde:true"]={"provider_missing",0,0,0,-1,false},
["92:Horde:false"]={"provider_missing",0,0,0,14,false},
["92:Horde:true"]={"provider_missing",0,0,0,-1,false},
["93:Horde:false"]={"routed",208.89665273632,38,50,14,true},
["93:Horde:true"]={"routed",208.89665273632,38,50,-1,true},
["94:Horde:false"]={"routed",208.89665273632,39,50,14,true},
["94:Horde:true"]={"routed",208.89665273632,39,50,-1,true},
["95:Horde:false"]={"provider_missing",0,0,0,14,false},
["95:Horde:true"]={"provider_missing",0,0,0,-1,false},
["96:Horde:false"]={"arrival",0,0,0,14,false},
["96:Horde:true"]={"routed",186.38180298507,39,46,-1,true}}
local changed={[2]=true,[3]=true,[4]=true,[6]=true,[7]=true,[8]=true,[9]=true,[10]=true,[16]=true,[33]=true,[39]=true,[64]=true,[70]=true,[74]=true,[77]=true,[78]=true,[82]=true,[88]=true,[90]=true,[91]=true,[92]=true,[95]=true}

m,tm,mapShown,world=1425,1425,1425,0
local pinned=false
C_Map.HasUserWaypoint=function() return pinned end
C_Map.GetUserWaypoint=function() if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function sample()
 AT.CancelQuestWalking(); t=t+40; update()
 local a,b=painted()
 local p=AT.snapshot and AT.snapshot.path
 local dst=AT.snapshot and AT.snapshot.selected
 local nx,ny=norm(tm,tx,ty)
 local hit=dst and dst.map==tm and math.abs(dst.x-nx)<1e-7 and math.abs(dst.y-ny)<1e-7
 local trace={}; for _,v in ipairs(p and p.waypoints or {})do trace[#trace+1]=table.concat({v.map,v.x,v.y},",") end; return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit,table.concat(trace,";")
end
local function guarded(q,srcX,srcY,targetX,targetY)
 local before={sample()}
 local j,found
 for k,l in ipairs(q.legs) do local a,b=l[1],l[2]
  if l.forwardOnly and not l.pinOnly and not l.questOnly and a[4]==srcX and a[5]==srcY and b[4]==targetX and b[5]==targetY then j=k;found=table.remove(q.legs,k);break end
 end
 assert(found,"exact coastal guard record missing")
 local prior={sample()}
 table.insert(q.legs,j,found)
 for i,a in ipairs(before) do assert(a==prior[i],"invalid signed-cell condition changed runtime output") end
end
for _,s in ipairs({"Alliance","Horde"}) do side=s
 for _,row in ipairs(examples) do
  local i,priorIndex,activeIndex,targetZ,units
  i,id,priorIndex,activeIndex,m,x,y,z,tx,ty,targetZ,units=unpack(row);tm=m;mapShown=m;local chartMap=m
  for _,pin in ipairs({false,true}) do
   pinned=pin; native=not pin; objective={}
   for j,unit in ipairs(units) do objective[j]={type=unit[4]==1 and "monster" or "item",creatureID=unit[4]==1 and unit[1] or nil,itemID=unit[4]==0 and unit[1] or nil,objectiveID=unit[2],numRequired=unit[3],numFulfilled=j==activeIndex and 1 or unit[3],finished=j~=activeIndex,text="Monsters slain"} end
   assert(priorIndex==activeIndex and not objective[activeIndex].finished)
   local key=i..":"..s..":"..tostring(pin)
   local E=assert(expected[key])
   local st,Y,M,W,nav,hit=sample()
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Elwynn/Westfall objective changed: "..key)
   if changed[i] and pin and s=="Alliance" then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[chartMap])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and (chartMap==1429 and 1436 or 1429) or chartMap;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guarded(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=chartMap;ty=targetY;side=s
    x,y,z,tx,ty=targetX,targetY,targetZ,srcX,srcY; guarded(q,srcX,srcY,targetX,targetY); x,y,z,tx,ty=srcX,srcY,srcZ,targetX,targetY
    pinned=false;native=false;ready=true; for _,o in ipairs(objective)do o.finished=true end; assert(AT.IsQuestTurnInNavigation(id)); guarded(q,srcX,srcY,targetX,targetY); pinned=true;ready=false
    local old=AT.NQTDB.FactionSettlementHazards; local check={[0]={},[1]=old[1]}; for _,v in ipairs(old[0]) do table.insert(check[0],v) end; table.insert(check[0],{s=="Horde" and 1 or 2,x-2,y-2,x+2,y+2}); AT.NQTDB.FactionSettlementHazards=check; local guardedStatus,d,a,b=sample(); assert(a==0 and b==0 and d==0 and guardedStatus~="routed","exact signed path ignored an opposing-faction guard"); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("Elwynn/Westfall objective hops: 22 independently surveyed Alliance directions; 244 other outputs unchanged")
