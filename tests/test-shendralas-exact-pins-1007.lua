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
local chart={[1411]={1411,1,3,1414,-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297},[1412]={1412,1,3,1414,-3835.416015625,-3675.0,266.666015625,2479.1669921875},[1413]={1413,1,3,1414,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},[1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},[1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},[1416]={1416,0,3,1415,-366.66665649414,-2016.6666259766,1500.0,783.33331298828},[1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},[1418]={1418,0,3,1415,-7547.9165039062,-4566.6665039062,-5889.5830078125,-2079.1665039062},[1420]={1420,0,3,1415,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531},[1421]={1421,0,3,1415,-1133.3332519531,-750.0,1666.6666259766,3449.9997558594},[1423]={1423,0,3,1415,825.0,-6558.333984375,3691.6669921875,-2256.25},[1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766},[1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},[1428]={1428,0,3,1415,-8983.3330078125,-3195.8332519531,-7031.2495117188,-266.66665649414},[1429]={1429,0,3,1415,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766},[1431]={1431,0,3,1415,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828},[1432]={1432,0,3,1415,-6327.0830078125,-4752.0830078125,-4487.5,-1993.7498779297},[1433]={1433,0,3,1415,-10022.916015625,-3852.083984375,-8575.0,-1681.25},[1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531},[1435]={1435,0,3,1415,-11150.0,-4516.6665039062,-9620.8330078125,-2222.9165039062},[1436]={1436,0,3,1415,-11733.333007812,-483.33331298828,-9400.0,3016.6665039062},[1437]={1437,0,3,1415,-4904.1665039062,-4525.0,-2147.9165039062,-389.58331298828},[1438]={1438,1,3,1414,8437.5,-1277.0832519531,11831.25,3814.5832519531},[1439]={1439,1,3,1414,3966.6665039062,-3608.3332519531,8333.3330078125,2941.6665039062},[1440]={1440,1,3,1414,829.16662597656,-4066.6665039062,4672.9165039062,1699.9998779297},[1441]={1441,1,3,1414,-6899.9995117188,-4833.3330078125,-3966.6665039062,-433.33331298828},[1442]={1442,1,3,1414,-339.58331298828,-1637.4998779297,2916.6665039062,3245.8332519531},[1443]={1443,1,3,1414,-2545.8332519531,-262.5,452.08331298828,4233.3330078125},[1444]={1444,1,3,1414,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},[1445]={1445,1,3,1414,-5533.3330078125,-6225.0,-2033.3332519531,-974.99993896484},[1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121},[1447]={1447,1,3,1414,1960.4166259766,-8347.916015625,5341.6665039062,-3277.0832519531},[1448]={1448,1,3,1414,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766},[1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},[1450]={1450,1,3,1414,6952.0830078125,-3689.5832519531,8491.666015625,-1381.25},[1452]={1452,1,3,1414,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414},[1453]={1453,0,3,1415,-9154.169921875,-14.58399963379,-7995.830078125,1722.9200439453},[1454]={1454,1,3,1414,1338.4605712891,-5083.2055664062,2273.8771972656,-3680.6010742188},[1455]={1455,0,3,1415,-5096.845703125,-1504.2164306641,-4569.2412109375,-713.59136962891},[1456]={1456,1,3,1414,-1545.8332519531,-527.08331298828,-849.99993896484,516.66662597656},[1457]={1457,1,3,1414,9532.5869140625,1880.0295410156,10238.31640625,2938.3627929688},[1458]={1458,0,3,1415,1237.8411865234,-86.18240356445,1877.9453125,873.19262695313},[2482]={2482,1,3,1414,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},[2521]={2521,2991,3,947,1247.9169921875,-1331.25,4956.25,4231.25},[2548]={2548,0,3,1415,-9700.0,-6741.666015625,-6466.666015625,-1891.666015625},[2652]={2652,1,3,1414,-3266.666015625,-25,-1900,2025}}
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
local clientBuild="71309"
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




m,world,tm,mapShown=2652,1,2652,2652
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,261,381330,11561,30,1,-2300.6,1331.7,71.90975189208984,-2314.4,1352.1},
 {2,93016,465957,253623,1,1,-2314.4,1352.1,66.5420913696289,-2536.4,1308.4},
 {3,93224,466320,254432,5,0,-2460.4,1079,129.4339599609375,-2527.1,1058},
 {5,261,381330,11561,30,1,-2288.9,1379.1,63.58802032470703,-2314.4,1352.1},
 {6,93016,465957,253623,1,1,-2313.6,1263.7,85.63919830322266,-2536.4,1308.4},
 {9,261,381330,11561,30,1,-2258.6,1378.6,72.06133270263672,-2314.4,1352.1},
 {10,93016,465957,253623,1,1,-2310.3,1335.1,72.55970764160156,-2536.4,1308.4},
 {11,93224,466320,254432,5,0,-2536.4,1308.4,154.59300231933594,-2527.1,1058},
 {13,261,381330,11561,30,1,-2300.6,1331.7,71.90975189208984,-2313.6,1263.7},
 {14,93224,466320,254432,5,0,-2527.1,1058,126.0279312133789,-2460.4,1079},
 {15,261,381330,11561,30,1,-2310.3,1335.1,72.55970764160156,-2313.6,1263.7},
 {17,261,381330,11561,30,1,-2308.4,1349.5,67.3265609741211,-2313.6,1263.7},
 {18,93224,466320,254432,5,0,-2313.6,1263.7,85.63919830322266,-2460.4,1079},
 {19,261,381330,11561,30,1,-2288.9,1379.1,63.58802032470703,-2310.3,1335.1},
 {20,261,381330,11561,30,1,-2258.6,1378.6,72.06133270263672,-2310.3,1335.1},
 {21,261,381330,11561,30,1,-2243,1327,68.94500732421875,-2310.3,1335.1},
 {22,261,381330,11561,30,1,-2288.9,1379.1,63.58802032470703,-2308.4,1349.5},
 {23,261,381330,11561,30,1,-2258.6,1378.6,72.06133270263672,-2308.4,1349.5},
 {24,261,381330,11561,30,1,-2296.1,1416.4,63.79653549194336,-2308.4,1349.5},
 {25,261,381330,11561,30,1,-2314.4,1352.1,66.5420913696289,-2300.6,1331.7},
 {26,261,381330,11561,30,1,-2288.9,1379.1,63.58802032470703,-2300.6,1331.7},
 {27,261,381330,11561,30,1,-2243,1327,68.94500732421875,-2300.6,1331.7},
 {28,261,381330,11561,30,1,-2279.4,1444.9,63.58810806274414,-2296.1,1416.4},
 {29,261,381330,11561,30,1,-2288.9,1379.1,63.58802032470703,-2296.1,1416.4},
 {30,261,381330,11561,30,1,-2280.3,1452.2,64.00485229492188,-2296.1,1416.4},
 {31,261,381330,11561,30,1,-2258.6,1378.6,72.06133270263672,-2288.9,1379.1},
 {32,261,381330,11561,30,1,-2308.4,1349.5,67.3265609741211,-2288.9,1379.1},
 {33,261,381330,11561,30,1,-2314.4,1352.1,66.5420913696289,-2288.9,1379.1},
 {34,261,381330,11561,30,1,-2296.1,1416.4,63.79653549194336,-2280.3,1452.2},
 {35,261,381330,11561,30,1,-2248.9,1404.8,79.36478424072266,-2280.3,1452.2},
 {36,261,381330,11561,30,1,-2288.9,1379.1,63.58802032470703,-2280.3,1452.2},
 {37,261,381330,11561,30,1,-2296.1,1416.4,63.79653549194336,-2279.4,1444.9},
 {38,261,381330,11561,30,1,-2248.9,1404.8,79.36478424072266,-2279.4,1444.9},
 {39,261,381330,11561,30,1,-2288.9,1379.1,63.58802032470703,-2279.4,1444.9},
 {40,261,381330,11561,30,1,-2248.9,1404.8,79.36478424072266,-2258.6,1378.6},
 {42,261,381330,11561,30,1,-2288.9,1379.1,63.58802032470703,-2258.6,1378.6},
 {49,261,381330,11561,30,1,-2258.6,1378.6,72.06133270263672,-2248.9,1404.8},
 {51,261,381330,11561,30,1,-2288.9,1379.1,63.58802032470703,-2248.9,1404.8},
 {58,261,381330,11561,30,1,-2215.5,1370.3,84.03897857666016,-2243,1327},
 {59,261,381330,11561,30,1,-2258.6,1378.6,72.06133270263672,-2243,1327},
 {61,261,381330,11561,30,1,-2215.5,1370.3,84.03897857666016,-2230.6,1315.5},
 {63,261,381330,11561,30,1,-2258.6,1378.6,72.06133270263672,-2230.6,1315.5},
 {67,261,381330,11561,30,1,-2258.6,1378.6,72.06133270263672,-2215.5,1370.3},
 {68,261,381330,11561,30,1,-2248.9,1404.8,79.36478424072266,-2215.5,1370.3},
 {69,261,381330,11561,30,1,-2243,1327,68.94500732421875,-2215.5,1370.3},
 {74,261,381330,11561,30,1,-2017.2,1337.1,63.8974609375,-2099.7,1311.8},
 {80,261,381330,11561,30,1,-2099.7,1311.8,64.2824478149414,-2017.2,1337.1},
 {81,261,381330,11561,30,1,-2215.5,1370.3,84.03897857666016,-2017.2,1337.1},
}
local expected={
 ["1:AlliancePin"]={"routed",19.217623880597,5,4,true},
 ["1:HordePin"]={"routed",19.217623880597,5,4,true},
 ["1:AllianceQuest"]={"arrival",0,0,0,false},
 ["1:HordeQuest"]={"arrival",0,0,0,false},
 ["2:AlliancePin"]={"routed",721.97806169154,39,164,true},
 ["2:HordePin"]={"routed",721.97806169154,39,164,true},
 ["2:AllianceQuest"]={"routed",721.97806169154,39,164,true},
 ["2:HordeQuest"]={"routed",721.97806169154,39,164,true},
 ["3:AlliancePin"]={"routed",73.573269651741,17,16,true},
 ["3:HordePin"]={"routed",73.573269651741,17,16,true},
 ["3:AllianceQuest"]={"routed",73.573269651741,17,16,true},
 ["3:HordeQuest"]={"routed",73.573269651741,17,16,true},
 ["5:AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["5:HordePin"]={"routed",41.732473631841,9,8,true},
 ["5:AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["5:HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["6:AlliancePin"]={"routed",634.41587263682,39,142,true},
 ["6:HordePin"]={"routed",634.41587263682,39,142,true},
 ["6:AllianceQuest"]={"routed",634.41587263682,39,142,true},
 ["6:HordeQuest"]={"routed",634.41587263682,39,142,true},
 ["9:AlliancePin"]={"routed",66.767910927332,56,56,true},
 ["9:HordePin"]={"routed",66.767910927332,56,56,true},
 ["9:AllianceQuest"]={"routed",66.767910927332,56,56,true},
 ["9:HordeQuest"]={"provider_missing",0,0,0,false},
 ["10:AlliancePin"]={"provider_missing",0,0,0,false},
 ["10:HordePin"]={"provider_missing",0,0,0,false},
 ["10:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["10:HordeQuest"]={"provider_missing",0,0,0,false},
 ["11:AlliancePin"]={"routed",322.83664875622,47,72,true},
 ["11:HordePin"]={"routed",322.83664875622,47,72,true},
 ["11:AllianceQuest"]={"routed",322.83664875622,47,72,true},
 ["11:HordeQuest"]={"routed",322.83664875622,47,72,true},
 ["13:AlliancePin"]={"routed",74.939016915423,19,18,true},
 ["13:HordePin"]={"routed",74.939016915423,19,18,true},
 ["13:AllianceQuest"]={"routed",74.939016915423,19,18,true},
 ["13:HordeQuest"]={"routed",74.939016915423,19,18,true},
 ["14:AlliancePin"]={"routed",73.573269651741,17,16,true},
 ["14:HordePin"]={"routed",73.573269651741,17,16,true},
 ["14:AllianceQuest"]={"routed",73.573269651741,17,16,true},
 ["14:HordeQuest"]={"routed",73.573269651741,17,16,true},
 ["15:AlliancePin"]={"routed",73.903226243334,72,72,true},
 ["15:HordePin"]={"routed",73.903226243334,72,72,true},
 ["15:AllianceQuest"]={"routed",73.903226243334,72,72,true},
 ["15:HordeQuest"]={"provider_missing",0,0,0,false},
 ["17:AlliancePin"]={"routed",90.859414925373,23,22,true},
 ["17:HordePin"]={"routed",90.859414925373,23,22,true},
 ["17:AllianceQuest"]={"routed",90.859414925373,23,22,true},
 ["17:HordeQuest"]={"routed",90.859414925373,23,22,true},
 ["18:AlliancePin"]={"routed",283.03565373134,43,62,true},
 ["18:HordePin"]={"routed",283.03565373134,43,62,true},
 ["18:AllianceQuest"]={"routed",283.03565373134,43,62,true},
 ["18:HordeQuest"]={"routed",283.03565373134,43,62,true},
 ["19:AlliancePin"]={"routed",54.593477762049,46,46,true},
 ["19:HordePin"]={"routed",54.593477762049,46,46,true},
 ["19:AllianceQuest"]={"arrival",0,0,0,false},
 ["19:HordeQuest"]={"arrival",0,0,0,false},
 ["20:AlliancePin"]={"routed",73.867257464479,58,58,true},
 ["20:HordePin"]={"routed",73.867257464479,58,58,true},
 ["20:AllianceQuest"]={"routed",73.867257464479,58,58,true},
 ["20:HordeQuest"]={"provider_missing",0,0,0,false},
 ["21:AlliancePin"]={"routed",72.295446887145,68,68,true},
 ["21:HordePin"]={"routed",72.295446887145,68,68,true},
 ["21:AllianceQuest"]={"routed",75.504748258706,15,14,false},
 ["21:HordeQuest"]={"routed",75.504748258706,15,14,false},
 ["22:AlliancePin"]={"routed",38.435247761194,9,8,true},
 ["22:HordePin"]={"routed",38.435247761194,9,8,true},
 ["22:AllianceQuest"]={"routed",38.435247761194,9,8,true},
 ["22:HordeQuest"]={"routed",38.435247761194,9,8,true},
 ["23:AlliancePin"]={"routed",64.105571782623,52,52,true},
 ["23:HordePin"]={"routed",64.105571782623,52,52,true},
 ["23:AllianceQuest"]={"routed",64.105571782623,52,52,true},
 ["23:HordeQuest"]={"provider_missing",0,0,0,false},
 ["24:AlliancePin"]={"routed",66.978817910448,17,16,true},
 ["24:HordePin"]={"routed",66.978817910448,17,16,true},
 ["24:AllianceQuest"]={"routed",66.978817910448,17,16,true},
 ["24:HordeQuest"]={"routed",66.978817910448,17,16,true},
 ["25:AlliancePin"]={"routed",19.217623880597,5,4,true},
 ["25:HordePin"]={"routed",19.217623880597,5,4,true},
 ["25:AllianceQuest"]={"arrival",0,0,0,false},
 ["25:HordeQuest"]={"arrival",0,0,0,false},
 ["26:AlliancePin"]={"routed",54.355645771144,13,12,true},
 ["26:HordePin"]={"routed",54.355645771144,13,12,true},
 ["26:AllianceQuest"]={"routed",54.355645771144,13,12,true},
 ["26:HordeQuest"]={"routed",54.355645771144,13,12,true},
 ["27:AlliancePin"]={"routed",66.978817910448,17,16,true},
 ["27:HordePin"]={"routed",66.978817910448,17,16,true},
 ["27:AllianceQuest"]={"routed",66.978817910448,17,16,true},
 ["27:HordeQuest"]={"routed",66.978817910448,17,16,true},
 ["28:AlliancePin"]={"routed",38.435247761194,9,8,true},
 ["28:HordePin"]={"routed",38.435247761194,9,8,true},
 ["28:AllianceQuest"]={"routed",38.435247761194,9,8,true},
 ["28:HordeQuest"]={"routed",38.435247761194,9,8,true},
 ["29:AlliancePin"]={"routed",35.138021890547,9,8,true},
 ["29:HordePin"]={"routed",35.138021890547,9,8,true},
 ["29:AllianceQuest"]={"routed",35.138021890547,9,8,true},
 ["29:HordeQuest"]={"routed",35.138021890547,9,8,true},
 ["30:AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["30:HordePin"]={"routed",46.395446766169,11,10,true},
 ["30:AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["30:HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["31:AlliancePin"]={"routed",31.114412233386,32,32,true},
 ["31:HordePin"]={"routed",31.114412233386,32,32,true},
 ["31:AllianceQuest"]={"arrival",0,0,0,false},
 ["31:HordeQuest"]={"provider_missing",0,0,0,false},
 ["32:AlliancePin"]={"routed",38.435247761194,9,8,true},
 ["32:HordePin"]={"routed",38.435247761194,9,8,true},
 ["32:AllianceQuest"]={"routed",38.435247761194,9,8,true},
 ["32:HordeQuest"]={"routed",38.435247761194,9,8,true},
 ["33:AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["33:HordePin"]={"routed",41.732473631841,9,8,true},
 ["33:AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["33:HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["34:AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["34:HordePin"]={"routed",41.732473631841,9,8,true},
 ["34:AllianceQuest"]={"arrival",0,0,0,false},
 ["34:HordeQuest"]={"arrival",0,0,0,false},
 ["35:AlliancePin"]={"routed",59.018618905473,15,14,true},
 ["35:HordePin"]={"routed",59.018618905473,15,14,true},
 ["35:AllianceQuest"]={"routed",49.692672636816,10,10,false},
 ["35:HordeQuest"]={"routed",49.692672636816,10,10,false},
 ["36:AlliancePin"]={"routed",70.276043781095,17,16,true},
 ["36:HordePin"]={"routed",70.276043781095,17,16,true},
 ["36:AllianceQuest"]={"arrival",0,0,0,false},
 ["36:HordeQuest"]={"arrival",0,0,0,false},
 ["37:AlliancePin"]={"routed",30.475048756219,7,6,true},
 ["37:HordePin"]={"routed",30.475048756219,7,6,true},
 ["37:AllianceQuest"]={"arrival",0,0,0,false},
 ["37:HordeQuest"]={"arrival",0,0,0,false},
 ["38:AlliancePin"]={"routed",51.058419900498,13,12,true},
 ["38:HordePin"]={"routed",51.058419900498,13,12,true},
 ["38:AllianceQuest"]={"routed",49.692672636816,10,10,false},
 ["38:HordeQuest"]={"routed",49.692672636816,10,10,false},
 ["39:AlliancePin"]={"routed",59.018618905473,15,14,true},
 ["39:HordePin"]={"routed",59.018618905473,15,14,true},
 ["39:AllianceQuest"]={"arrival",0,0,0,false},
 ["39:HordeQuest"]={"arrival",0,0,0,false},
 ["40:AlliancePin"]={"routed",30.475048756219,6,6,true},
 ["40:HordePin"]={"routed",30.475048756219,6,6,true},
 ["40:AllianceQuest"]={"routed",49.692672636816,10,10,false},
 ["40:HordeQuest"]={"routed",49.692672636816,10,10,false},
 ["42:AlliancePin"]={"routed",23.880597014925,7,6,true},
 ["42:HordePin"]={"routed",23.880597014925,7,6,true},
 ["42:AllianceQuest"]={"arrival",0,0,0,false},
 ["42:HordeQuest"]={"arrival",0,0,0,false},
 ["49:AlliancePin"]={"routed",32.719519845213,30,30,true},
 ["49:HordePin"]={"routed",32.719519845213,30,30,true},
 ["49:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["49:HordeQuest"]={"provider_missing",0,0,0,false},
 ["51:AlliancePin"]={"routed",49.692672636816,11,10,true},
 ["51:HordePin"]={"routed",49.692672636816,11,10,true},
 ["51:AllianceQuest"]={"routed",49.692672636816,11,10,true},
 ["51:HordeQuest"]={"routed",49.692672636816,11,10,true},
 ["58:AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["58:HordePin"]={"routed",62.315844776119,15,14,true},
 ["58:AllianceQuest"]={"routed",62.315844776119,15,14,true},
 ["58:HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["59:AlliancePin"]={"routed",63.843888515976,56,56,true},
 ["59:HordePin"]={"routed",63.843888515976,56,56,true},
 ["59:AllianceQuest"]={"routed",63.843888515976,56,56,true},
 ["59:HordeQuest"]={"provider_missing",0,0,0,false},
 ["61:AlliancePin"]={"routed",66.978817910448,17,16,true},
 ["61:HordePin"]={"routed",66.978817910448,17,16,true},
 ["61:AllianceQuest"]={"routed",66.978817910448,17,16,true},
 ["61:HordeQuest"]={"routed",66.978817910448,17,16,true},
 ["63:AlliancePin"]={"routed",78.847619985078,66,66,true},
 ["63:HordePin"]={"routed",78.847619985078,66,66,true},
 ["63:AllianceQuest"]={"routed",78.847619985078,66,66,true},
 ["63:HordeQuest"]={"provider_missing",0,0,0,false},
 ["67:AlliancePin"]={"routed",68.03779863328,58,58,true},
 ["67:HordePin"]={"routed",68.03779863328,58,58,true},
 ["67:AllianceQuest"]={"routed",68.03779863328,58,58,true},
 ["67:HordeQuest"]={"provider_missing",0,0,0,false},
 ["68:AlliancePin"]={"routed",54.355645771144,13,12,true},
 ["68:HordePin"]={"routed",54.355645771144,13,12,true},
 ["68:AllianceQuest"]={"routed",54.355645771144,13,12,true},
 ["68:HordeQuest"]={"routed",54.355645771144,13,12,true},
 ["69:AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["69:HordePin"]={"routed",62.315844776119,15,14,true},
 ["69:AllianceQuest"]={"routed",62.315844776119,15,14,true},
 ["69:HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["74:AlliancePin"]={"routed",94.460929211957,84,84,true},
 ["74:HordePin"]={"routed",94.460929211957,84,84,true},
 ["74:AllianceQuest"]={"routed",316.80792835821,39,68,false},
 ["74:HordeQuest"]={"routed",316.80792835821,39,68,false},
 ["80:AlliancePin"]={"routed",94.460929211958,84,84,true},
 ["80:HordePin"]={"routed",94.460929211958,84,84,true},
 ["80:AllianceQuest"]={"routed",94.460929211958,84,84,true},
 ["80:HordeQuest"]={"provider_missing",0,0,0,false},
 ["81:AlliancePin"]={"routed",246.53188457711,41,52,true},
 ["81:HordePin"]={"routed",246.53188457711,41,52,true},
 ["81:AllianceQuest"]={"routed",246.53188457711,41,52,true},
 ["81:HordeQuest"]={"routed",246.53188457711,41,52,true},
}
for _,supportedBuild in ipairs({"71139","71309"}) do
clientBuild=supportedBuild
local checked=0
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=math.min(1,need-1),finished=false,text="Native live objective"}}
 local other={
 [261]={{type="monster",npcID=11561,objectiveID=381330,numRequired=30,numFulfilled=30,finished=true}},
 [93016]={{type="monster",npcID=253623,objectiveID=465957,numRequired=1,numFulfilled=1,finished=true}},
 [93224]={{type="item",itemID=254432,objectiveID=466320,numRequired=5,numFulfilled=5,finished=true}},
 [96018]={{type="item",itemID=255662,objectiveID=471808,numRequired=1,numFulfilled=1,finished=true},{type="monster",npcID=263435,objectiveID=471842,numRequired=1,numFulfilled=1,finished=true},{type="monster",npcID=263436,objectiveID=471843,numRequired=1,numFulfilled=1,finished=true},{type="item",itemID=271882,objectiveID=471848,numRequired=1,numFulfilled=1,finished=true}},
 }
 for _,entry in ipairs(other[id] or {}) do if entry.objectiveID~=oid then objective[#objective+1]=entry end end
 for _,mode in ipairs({"AlliancePin","HordePin","AllianceQuest","HordeQuest"}) do
  side=mode:find("Alliance",1,true) and "Alliance" or "Horde"
  pinned=mode:find("Pin",1,true)~=nil;native=not pinned
  AT.CancelQuestWalking();t=t+40;update()
  local a,b=painted()
  local route=AT.snapshot
  local u,v=norm(tm,tx,ty)
  local selected=route and route.selected
  local hit=selected and selected.map==tm and math.abs(selected.x-u)<1.e-7 and math.abs(selected.y-v)<1.e-7
  local k=key..":"..mode
  local e=assert(expected[k],k)
  local yds=route and route.path and route.path.yards or 0
  assert(AT.worldStatus==e[1] and math.abs(yds-e[2])<.001 and a==e[3] and b==e[4] and (not not hit)==e[5],supportedBuild..":"..k)
  checked=checked+1
 end
end
io.flush()

assert(checked==192)
end
print("PASS 384 Shendralas route and renderer outcomes across 71139 and 71309")
