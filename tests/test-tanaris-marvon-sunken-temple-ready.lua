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


local canonical=true
m,tm,mapShown,world,ready=1446,1446,1446,1,true
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function sample()
 AT.CancelQuestWalking(); t=t+40; local cb=update()
 local a,b=painted()
 local p=AT.snapshot and AT.snapshot.path
 local dst=AT.snapshot and AT.snapshot.selected
 local nx,ny=norm(tm,tx,ty)
 local hit=dst and dst.map==tm and nx and math.abs(dst.x-nx)<1e-7 and math.abs(dst.y-ny)<1e-7
 return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit,cb
end

local baseline=[=[
Horde	1	native	provider_missing	0.000000	0	0	3380	false
Horde	1	canonical	provider_missing	0.000000	0	0	3380	false
Horde	1	active	provider_missing	0.000000	0	0	3380	false
Horde	1	wrong	provider_missing	0.000000	0	0	3380	false
Horde	1	pin	routed	1157.170603	30	142	-1	true
Horde	1	reverse	provider_missing	0.000000	0	0	-1	false
Horde	1	floor	provider_missing	0.000000	0	0	3380	false
Horde	1	indoors	interior	0.000000	0	0	3380	false
Horde	2	native	provider_missing	0.000000	0	0	3380	false
Horde	2	canonical	provider_missing	0.000000	0	0	3380	false
Horde	2	active	provider_missing	0.000000	0	0	3380	false
Horde	2	wrong	provider_missing	0.000000	0	0	3380	false
Horde	2	pin	routed	1187.332229	20	120	-1	true
Horde	2	reverse	provider_missing	0.000000	0	0	-1	false
Horde	2	floor	provider_missing	0.000000	0	0	3380	false
Horde	2	indoors	interior	0.000000	0	0	3380	false
Horde	4	native	provider_missing	0.000000	0	0	3380	false
Horde	4	canonical	provider_missing	0.000000	0	0	3380	false
Horde	4	active	provider_missing	0.000000	0	0	3380	false
Horde	4	wrong	provider_missing	0.000000	0	0	3380	false
Horde	4	pin	routed	1138.200300	18	122	-1	true
Horde	4	reverse	provider_missing	0.000000	0	0	-1	false
Horde	4	floor	provider_missing	0.000000	0	0	3380	false
Horde	4	indoors	interior	0.000000	0	0	3380	false
Horde	5	native	provider_missing	0.000000	0	0	3380	false
Horde	5	canonical	provider_missing	0.000000	0	0	3380	false
Horde	5	active	provider_missing	0.000000	0	0	3380	false
Horde	5	wrong	provider_missing	0.000000	0	0	3380	false
Horde	5	pin	routed	1130.344565	8	140	-1	true
Horde	5	reverse	provider_missing	0.000000	0	0	-1	false
Horde	5	floor	provider_missing	0.000000	0	0	3380	false
Horde	5	indoors	interior	0.000000	0	0	3380	false
Alliance	1	native	provider_missing	0.000000	0	0	3380	false
Alliance	1	canonical	provider_missing	0.000000	0	0	3380	false
Alliance	1	active	provider_missing	0.000000	0	0	3380	false
Alliance	1	wrong	provider_missing	0.000000	0	0	3380	false
Alliance	1	pin	routed	1157.170603	30	142	-1	true
Alliance	1	reverse	provider_missing	0.000000	0	0	-1	false
Alliance	1	floor	provider_missing	0.000000	0	0	3380	false
Alliance	1	indoors	interior	0.000000	0	0	3380	false
Alliance	2	native	provider_missing	0.000000	0	0	3380	false
Alliance	2	canonical	provider_missing	0.000000	0	0	3380	false
Alliance	2	active	provider_missing	0.000000	0	0	3380	false
Alliance	2	wrong	provider_missing	0.000000	0	0	3380	false
Alliance	2	pin	routed	1187.332229	20	120	-1	true
Alliance	2	reverse	provider_missing	0.000000	0	0	-1	false
Alliance	2	floor	provider_missing	0.000000	0	0	3380	false
Alliance	2	indoors	interior	0.000000	0	0	3380	false
Alliance	4	native	provider_missing	0.000000	0	0	3380	false
Alliance	4	canonical	provider_missing	0.000000	0	0	3380	false
Alliance	4	active	provider_missing	0.000000	0	0	3380	false
Alliance	4	wrong	provider_missing	0.000000	0	0	3380	false
Alliance	4	pin	routed	1138.200300	18	122	-1	true
Alliance	4	reverse	provider_missing	0.000000	0	0	-1	false
Alliance	4	floor	provider_missing	0.000000	0	0	3380	false
Alliance	4	indoors	interior	0.000000	0	0	3380	false
Alliance	5	native	provider_missing	0.000000	0	0	3380	false
Alliance	5	canonical	provider_missing	0.000000	0	0	3380	false
Alliance	5	active	provider_missing	0.000000	0	0	3380	false
Alliance	5	wrong	provider_missing	0.000000	0	0	3380	false
Alliance	5	pin	routed	1130.344565	8	140	-1	true
Alliance	5	reverse	provider_missing	0.000000	0	0	-1	false
Alliance	5	floor	provider_missing	0.000000	0	0	3380	false
Alliance	5	indoors	interior	0.000000	0	0	3380	false
]=]
local function noWrite() error("do not edit a player's pin") end
C_Map.ClearUserWaypoint,C_Map.SetUserWaypoint=noWrite,noWrite
local expected={
 [1]={1157.1706029794,30,142},[2]={1187.3322287765,20,120},
 [4]={1138.2002999372,18,122},[5]={1130.3445648097,8,140},
}
local controls={}
for line in baseline:gmatch("[^\n]+") do controls[#controls+1]=line end
local index,accepted=0,0
for _,faction in ipairs({"Horde","Alliance"}) do
 side=faction
 for _,r in ipairs(examples)do
  local n=r[1]
  local e=expected[n]
  if e then
   for _,mode in ipairs({"native","canonical","active","wrong","pin","reverse","floor","indoors"})do
    x,y,z,tx,ty=unpack(r,3,7)
    native=mode~="canonical"
    ready=mode~="active"
    pinned=mode=="pin" or mode=="reverse"
    indoors=mode=="indoors"
    if mode=="floor" then z=z+50 end
    if mode=="wrong" then tx=tx+1 end
    if mode=="reverse" then x,y,z,tx,ty=r[6],r[7],r[8],r[3],r[4] end
    id,objective=3380,{}
    local state,yards,mini,big,nav,hit=sample()
    index=index+1
    local actual=table.concat({faction,n,mode,tostring(state),("%.6f"):format(yards),mini,big,nav,tostring(hit)},"\t")
    if faction=="Horde" and (mode=="native" or mode=="canonical") then
     assert(state=="routed" and math.abs(yards-e[1])<.005 and mini==e[2] and big==e[3] and nav==3380 and hit,
       "missing exact Horde #3380 approach "..n.."/"..mode..": "..tostring(state))
     accepted=accepted+1
    else
     assert(actual==controls[index],"changed Marvon control "..actual)
    end
   end
  end
 end
end
assert(index==64)
assert(accepted==8)
print("PASS four Horde #3380 ready approaches and 56 unchanged controls")

-- Marvon's observed 71139 reward stand, distinct from his canonical chart point.
local observed={
 [1]={1157.0929355686,30,142}, [2]={1187.2545613657,20,120},
 [4]={1138.1226325264,18,122}, [5]={1130.2668973989,8,140},
 [7]={1092.0456581716,14,78}, [8]={1133.7087985073,8,72},
}
local hashes={[1]=127253175,[2]=1970991283,[4]=452298737,[5]=515807134,[7]=905338656,[8]=699619635}
local changed,checked=0,0
for _,f in ipairs({"Horde","Alliance"}) do
 for _,qi in ipairs({3380,3444,3161,3445}) do
  for _,j in ipairs({1,2,4,5,7,8}) do
   for _,mode in ipairs({"ready","active","pin","catalog","shift","floor","indoors","wrongbuild"}) do
    local r,e=examples[j],observed[j]
    x,y,z,tx,ty=r[3],r[4],r[5],-7989.2,-3858.9
    side,id,objective=f,qi,{}
    native,ready,pinned,indoors=mode~="catalog",mode~="active",mode=="pin",mode=="indoors"
    clientBuild=mode=="wrongbuild" and "71037" or "71139"
    if mode=="shift" then tx=tx-.5 end
    if mode=="floor" then z=z+12 end
    local state,yd,mi,wo,nav,hit,cb=sample()
    local hash=7
    for _,w in ipairs(AT.snapshot and AT.snapshot.path and AT.snapshot.path.waypoints or {}) do
     hash=(hash*31+w.map*97+math.floor(w.x*1e10)*3+math.floor(w.y*1e10)*11)%2147483647
    end
    local key=table.concat({f,qi,j,mode},":")
    local target=mode=="ready" and (qi==3444 or qi==3380 and f=="Horde")
    if os.getenv("NQT_MARVON_DUMP") then
     print(table.concat({key,target and "new" or "control",tostring(state),("%.9f"):format(yd),mi,wo,nav,tostring(hit),hash,cb},"\t"))
    elseif target then
     assert(state=="routed" and math.abs(yd-e[1])<.005 and mi==e[2] and wo==e[3] and nav==qi and hit and hash==hashes[j] and cb==0,key)
    end
    changed=changed+(target and 1 or 0);checked=checked+1
   end
  end
 end
end
assert(checked==384 and changed==18)
