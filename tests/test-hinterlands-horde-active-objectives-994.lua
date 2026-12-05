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




m,world,tm,mapShown=1425,0,1425,1425
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {2,580,380447,3900,12,0,-86.3,-4628.4,12.225244522094727,-302.9,-4594.6},
 {5,3123,381982,9594,10,0,151.1,-3666.4,133.38436889648438,-27.1,-3550.6},
 {6,3128,382282,9591,20,0,264.8,-3169.3,120.72344970703125,95.2,-3038.7},
 {7,3128,382283,9592,40,0,-1.5,-3358.2,120.22708129882812,-152.1,-3196.4},
 {9,7815,383840,2505,15,1,-186.7,-4549.9,12.870718002319336,-404.5,-4497.7},
 {10,7816,384271,19023,1,0,176.8,-4722.1,10.170482635498047,-27.3,-4669.7},
 {11,7828,384060,2926,15,1,88.7,-4343.9,118.39447784423828,-137.1,-4289.4},
 {12,7828,384061,2925,15,1,-269.4,-3307.4,132.73562622070312,-155.4,-3120.4},
 {13,7829,384309,2929,20,1,151.3,-3635.7,134.38580322265625,-56.1,-3580.2},
 {14,7830,384075,19025,1,0,378.1,-3697.1,127.97041320800781,164.5,-3677.8},
 {19,7841,384236,2694,15,1,205.2,-3050.9,128.31570434570312,84.4,-2871.9},
 {20,7841,384237,2693,15,1,307.1,-2987.5,113.11541748046875,189.9,-2796.7},
 {21,7844,383891,4466,30,1,-129.8,-3261.9,117.87342071533203,-311.1,-3371.9},
 {29,7862,384012,2643,20,1,-340.2,-3976.5,195.14947509765625,-462.6,-4158.8},
 {38,3123,381982,9594,10,0,110.2,-3720.8,134.1233673095703,-27.1,-3550.6},
 {39,3128,382282,9591,20,0,307.1,-2987.5,113.11541748046875,95.2,-3038.7},
 {40,3128,382283,9592,40,0,-274.1,-3383.1,150.79058837890625,-152.1,-3196.4},
 {42,7815,383840,2505,15,1,-141,-4564.1,11.591924667358398,-404.5,-4497.7},
 {43,7816,384271,19023,1,0,-216.6,-4574.5,10.984454154968262,-27.3,-4669.7},
 {44,7828,384060,2926,15,1,-8,-4088.4,123.08818054199219,-137.1,-4289.4},
 {45,7828,384061,2925,15,1,-275.3,-3330.5,138.3753204345703,-155.4,-3120.4},
 {46,7829,384309,2929,20,1,110.2,-3720.8,134.1233673095703,-56.1,-3580.2},
 {48,7839,384324,19033,1,0,-97.4,-4270,119.54190826416016,104,-4366.7},
 {50,7841,384234,2692,15,1,214.6,-2720.2,121.56382751464844,54.2,-2862.2},
 {51,7841,384235,2691,15,1,272.9,-2960.5,109.67901611328125,79.3,-2873.1},
 {52,7841,384236,2694,15,1,308.1,-2837.2,117.39595794677734,84.4,-2871.9},
 {53,7841,384237,2693,15,1,110.4,-3022.4,130.4882049560547,189.9,-2796.7},
 {54,7844,383891,4466,30,1,-152.1,-3196.4,118.67887878417969,-311.1,-3371.9},
 {68,580,380447,3900,12,0,-58.6,-4621.2,10.838152885437012,-302.9,-4594.6},
 {71,3123,381982,9594,10,0,57.7,-3340.9,118.77899932861328,-27.1,-3550.6},
 {72,3128,382282,9591,20,0,190.5,-2841.1,107.35977172851562,95.2,-3038.7},
 {73,3128,382283,9592,40,0,-311.1,-3371.9,151.300048828125,-152.1,-3196.4},
 {76,7816,384271,19023,1,0,-223.4,-4586.5,9.210726737976074,-27.3,-4669.7},
 {78,7828,384061,2925,15,1,97.2,-3075.9,133.6092071533203,-155.4,-3120.4},
 {79,7829,384309,2929,20,1,151.1,-3666.4,133.38436889648438,-56.1,-3580.2},
 {80,7830,384075,19025,1,0,18.2,-3510.7,120.1321029663086,164.5,-3677.8},
 {84,7841,384235,2691,15,1,286.6,-2826.2,113.7345199584961,79.3,-2873.1},
 {85,7841,384236,2694,15,1,305.6,-2819.9,115.25884246826172,84.4,-2871.9},
 {86,7841,384237,2693,15,1,150.4,-3037,130.55648803710938,189.9,-2796.7},
 {87,7844,383891,4466,30,1,-56.6,-3381.3,120.413818359375,-311.1,-3371.9},
 {101,580,380447,3900,12,0,-47.6,-4638.3,11.046865463256836,-302.9,-4594.6},
 {104,3123,381982,9594,10,0,164.5,-3677.8,133.01866149902344,-27.1,-3550.6},
 {109,7816,384271,19023,1,0,202.9,-4720.2,4.795889854431152,-27.3,-4669.7},
 {110,7828,384060,2926,15,1,104,-4366.7,120.2315673828125,-137.1,-4289.4},
 {111,7828,384061,2925,15,1,95.2,-3038.7,131.31637573242188,-155.4,-3120.4},
 {112,7829,384309,2929,20,1,-1.5,-3358.2,120.22708129882812,-56.1,-3580.2},
 {113,7830,384075,19025,1,0,-27.1,-3550.6,120.09970092773438,164.5,-3677.8},
 {114,7839,384324,19033,1,0,-137.1,-4289.4,120.84626770019531,104,-4366.7},
 {116,7841,384234,2692,15,1,97.2,-3075.9,133.6092071533203,54.2,-2862.2},
 {118,7841,384236,2694,15,1,312.5,-2853.9,114.10529327392578,84.4,-2871.9},
 {120,7844,383891,4466,30,1,-55.8,-3303.2,121.86170196533203,-311.1,-3371.9},
}
local expected={
 ["2:AlliancePin"]={"routed",228.11427661692,39,54,true},
 ["2:HordePin"]={"routed",228.11427661692,39,54,true},
 ["2:AllianceQuest"]={"arrival",0,0,0,false},
 ["2:HordeQuest"]={"arrival",0,0,0,false},
 ["5:AlliancePin"]={"routed",221.28554029851,39,44,true},
 ["5:HordePin"]={"routed",221.28554029851,39,44,true},
 ["5:AllianceQuest"]={"routed",221.28554029851,39,44,true},
 ["5:HordeQuest"]={"routed",221.28554029851,39,44,true},
 ["6:AlliancePin"]={"routed",231.17721791045,39,44,true},
 ["6:HordePin"]={"routed",231.17721791045,39,44,true},
 ["6:AllianceQuest"]={"routed",231.17721791045,39,44,true},
 ["6:HordeQuest"]={"routed",231.17721791045,39,44,true},
 ["7:AlliancePin"]={"routed",227.9995528758,146,162,true},
 ["7:HordePin"]={"routed",227.9995528758,146,162,true},
 ["7:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["7:HordeQuest"]={"provider_missing",0,0,0,false},
 ["9:AlliancePin"]={"routed",234.70872835821,39,54,true},
 ["9:HordePin"]={"routed",234.70872835821,39,54,true},
 ["9:AllianceQuest"]={"routed",234.70872835821,39,54,true},
 ["9:HordeQuest"]={"routed",234.70872835821,39,54,true},
 ["10:AlliancePin"]={"routed",230.04575522388,38,52,true},
 ["10:HordePin"]={"routed",230.04575522388,38,52,true},
 ["10:AllianceQuest"]={"routed",230.04575522388,38,52,true},
 ["10:HordeQuest"]={"routed",230.04575522388,38,52,true},
 ["11:AlliancePin"]={"routed",255.66385112368,152,226,true},
 ["11:HordePin"]={"routed",255.66385112368,152,226,true},
 ["11:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["11:HordeQuest"]={"routed",255.66385112368,152,226,true},
 ["12:AlliancePin"]={"routed",229.24573930348,39,46,true},
 ["12:HordePin"]={"routed",229.24573930348,39,46,true},
 ["12:AllianceQuest"]={"routed",229.24573930348,39,46,true},
 ["12:HordeQuest"]={"routed",229.24573930348,39,46,true},
 ["13:AlliancePin"]={"routed",238.00595422886,41,54,true},
 ["13:HordePin"]={"routed",238.00595422886,41,54,true},
 ["13:AllianceQuest"]={"routed",238.00595422886,41,54,true},
 ["13:HordeQuest"]={"routed",238.00595422886,41,54,true},
 ["14:AlliancePin"]={"routed",213.55962587065,39,52,true},
 ["14:HordePin"]={"routed",213.55962587065,39,52,true},
 ["14:AllianceQuest"]={"routed",357.97467064677,39,80,false},
 ["14:HordeQuest"]={"routed",357.97467064677,39,80,false},
 ["19:AlliancePin"]={"routed",229.39473901219,146,176,true},
 ["19:HordePin"]={"routed",229.39473901219,146,176,true},
 ["19:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["19:HordeQuest"]={"provider_missing",0,0,0,false},
 ["20:AlliancePin"]={"routed",240.5031641791,39,48,true},
 ["20:HordePin"]={"routed",240.5031641791,39,48,true},
 ["20:AllianceQuest"]={"routed",240.5031641791,39,48,true},
 ["20:HordeQuest"]={"routed",240.5031641791,39,48,true},
 ["21:AlliancePin"]={"routed",229.24573930348,39,46,true},
 ["21:HordePin"]={"routed",229.24573930348,39,46,true},
 ["21:AllianceQuest"]={"routed",229.24573930348,39,46,true},
 ["21:HordeQuest"]={"routed",229.24573930348,39,46,true},
 ["29:AlliancePin"]={"routed",254.49208358209,47,54,true},
 ["29:HordePin"]={"routed",254.49208358209,47,54,true},
 ["29:AllianceQuest"]={"routed",254.49208358209,47,54,true},
 ["29:HordeQuest"]={"routed",254.49208358209,47,54,true},
 ["38:AlliancePin"]={"routed",228.12329977146,144,166,true},
 ["38:HordePin"]={"routed",228.12329977146,144,166,true},
 ["38:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["38:HordeQuest"]={"routed",228.12329977146,144,166,true},
 ["39:AlliancePin"]={"routed",234.70872835821,39,54,true},
 ["39:HordePin"]={"routed",234.70872835821,39,54,true},
 ["39:AllianceQuest"]={"routed",234.70872835821,39,54,true},
 ["39:HordeQuest"]={"routed",234.70872835821,39,54,true},
 ["40:AlliancePin"]={"routed",232.54296517413,41,46,true},
 ["40:HordePin"]={"routed",232.54296517413,41,46,true},
 ["40:AllianceQuest"]={"routed",506.8184039801,39,100,false},
 ["40:HordeQuest"]={"routed",506.8184039801,39,100,false},
 ["42:AlliancePin"]={"routed",289.06437412935,39,66,true},
 ["42:HordePin"]={"routed",289.06437412935,39,66,true},
 ["42:AllianceQuest"]={"routed",289.06437412935,39,66,true},
 ["42:HordeQuest"]={"routed",289.06437412935,39,66,true},
 ["43:AlliancePin"]={"routed",230.61148656716,39,48,true},
 ["43:HordePin"]={"routed",230.61148656716,39,48,true},
 ["43:AllianceQuest"]={"routed",230.61148656716,39,48,true},
 ["43:HordeQuest"]={"routed",230.61148656716,39,48,true},
 ["44:AlliancePin"]={"routed",251.76058905473,39,50,true},
 ["44:HordePin"]={"routed",251.76058905473,39,50,true},
 ["44:AllianceQuest"]={"routed",251.76058905473,39,50,true},
 ["44:HordeQuest"]={"routed",251.76058905473,39,50,true},
 ["45:AlliancePin"]={"routed",256.42356218905,39,52,true},
 ["45:HordePin"]={"routed",256.42356218905,39,52,true},
 ["45:AllianceQuest"]={"routed",256.42356218905,39,52,true},
 ["45:HordeQuest"]={"routed",256.42356218905,39,52,true},
 ["46:AlliancePin"]={"routed",239.23983774887,168,186,true},
 ["46:HordePin"]={"routed",239.23983774887,168,186,true},
 ["46:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["46:HordeQuest"]={"routed",239.23983774887,168,186,true},
 ["48:AlliancePin"]={"routed",244.89906455621,144,200,true},
 ["48:HordePin"]={"routed",244.89906455621,144,200,true},
 ["48:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["48:HordeQuest"]={"provider_missing",0,0,0,false},
 ["50:AlliancePin"]={"routed",264.33903833819,180,200,true},
 ["50:HordePin"]={"routed",264.33903833819,180,200,true},
 ["50:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["50:HordeQuest"]={"provider_missing",0,0,0,false},
 ["51:AlliancePin"]={"routed",235.27445970149,39,50,true},
 ["51:HordePin"]={"routed",235.27445970149,39,50,true},
 ["51:AllianceQuest"]={"routed",235.27445970149,39,50,true},
 ["51:HordeQuest"]={"routed",235.27445970149,39,50,true},
 ["52:AlliancePin"]={"routed",236.07447562189,39,56,true},
 ["52:HordePin"]={"routed",236.07447562189,39,56,true},
 ["52:AllianceQuest"]={"routed",236.07447562189,39,56,true},
 ["52:HordeQuest"]={"routed",236.07447562189,39,56,true},
 ["53:AlliancePin"]={"routed",255.85783084577,39,56,true},
 ["53:HordePin"]={"routed",255.85783084577,39,56,true},
 ["53:AllianceQuest"]={"routed",255.85783084577,39,56,true},
 ["53:HordeQuest"]={"routed",255.85783084577,39,56,true},
 ["54:AlliancePin"]={"routed",243.2931191746,146,174,true},
 ["54:HordePin"]={"routed",243.2931191746,146,174,true},
 ["54:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["54:HordeQuest"]={"routed",243.2931191746,146,174,true},
 ["68:AlliancePin"]={"routed",248.69764776119,39,60,true},
 ["68:HordePin"]={"routed",248.69764776119,39,60,true},
 ["68:AllianceQuest"]={"arrival",0,0,0,false},
 ["68:HordeQuest"]={"arrival",0,0,0,false},
 ["71:AlliancePin"]={"routed",251.19485771144,39,54,true},
 ["71:HordePin"]={"routed",251.19485771144,39,54,true},
 ["71:AllianceQuest"]={"routed",251.19485771144,39,54,true},
 ["71:HordeQuest"]={"routed",251.19485771144,39,54,true},
 ["72:AlliancePin"]={"routed",238.57168557214,41,50,true},
 ["72:HordePin"]={"routed",238.57168557214,41,50,true},
 ["72:AllianceQuest"]={"routed",238.57168557214,41,50,true},
 ["72:HordeQuest"]={"routed",238.57168557214,41,50,true},
 ["73:AlliancePin"]={"routed",233.10869651741,39,42,true},
 ["73:HordePin"]={"routed",233.10869651741,39,42,true},
 ["73:AllianceQuest"]={"routed",540.02494726368,41,110,false},
 ["73:HordeQuest"]={"routed",540.02494726368,41,110,false},
 ["76:AlliancePin"]={"routed",231.97723383085,41,50,true},
 ["76:HordePin"]={"routed",231.97723383085,41,50,true},
 ["76:AllianceQuest"]={"routed",231.97723383085,41,50,true},
 ["76:HordeQuest"]={"routed",231.97723383085,41,50,true},
 ["78:AlliancePin"]={"routed",274.50972338308,39,64,true},
 ["78:HordePin"]={"routed",274.50972338308,39,64,true},
 ["78:AllianceQuest"]={"routed",274.50972338308,39,64,true},
 ["78:HordeQuest"]={"routed",274.50972338308,39,64,true},
 ["79:AlliancePin"]={"routed",243.23465870647,39,52,true},
 ["79:HordePin"]={"routed",243.23465870647,39,52,true},
 ["79:AllianceQuest"]={"routed",243.23465870647,39,52,true},
 ["79:HordeQuest"]={"routed",243.23465870647,39,52,true},
 ["80:AlliancePin"]={"routed",218.55404577114,39,40,true},
 ["80:HordePin"]={"routed",218.55404577114,39,40,true},
 ["80:AllianceQuest"]={"routed",545.48793631841,39,118,false},
 ["80:HordeQuest"]={"routed",545.48793631841,39,118,false},
 ["84:AlliancePin"]={"routed",231.41150248756,41,54,true},
 ["84:HordePin"]={"routed",231.41150248756,41,54,true},
 ["84:AllianceQuest"]={"routed",231.41150248756,41,54,true},
 ["84:HordeQuest"]={"routed",231.41150248756,41,54,true},
 ["85:AlliancePin"]={"routed",242.66892736318,39,56,true},
 ["85:HordePin"]={"routed",242.66892736318,39,56,true},
 ["85:AllianceQuest"]={"routed",242.66892736318,39,56,true},
 ["85:HordeQuest"]={"routed",242.66892736318,39,56,true},
 ["86:AlliancePin"]={"routed",255.29209950249,39,60,true},
 ["86:HordePin"]={"routed",255.29209950249,39,60,true},
 ["86:AllianceQuest"]={"routed",255.29209950249,39,60,true},
 ["86:HordeQuest"]={"routed",255.29209950249,39,60,true},
 ["87:AlliancePin"]={"routed",264.61804577114,39,64,true},
 ["87:HordePin"]={"routed",264.61804577114,39,64,true},
 ["87:AllianceQuest"]={"routed",264.61804577114,39,64,true},
 ["87:HordeQuest"]={"routed",264.61804577114,39,64,true},
 ["101:AlliancePin"]={"routed",271.21249751244,41,64,true},
 ["101:HordePin"]={"routed",271.21249751244,41,64,true},
 ["101:AllianceQuest"]={"routed",43.098220895522,11,10,false},
 ["101:HordeQuest"]={"routed",43.098220895522,11,10,false},
 ["104:AlliancePin"]={"routed",246.43435628607,144,188,true},
 ["104:HordePin"]={"routed",246.43435628607,144,188,true},
 ["104:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["104:HordeQuest"]={"routed",246.43435628607,144,188,true},
 ["109:AlliancePin"]={"routed",250.62912636816,39,58,true},
 ["109:HordePin"]={"routed",250.62912636816,39,58,true},
 ["109:AllianceQuest"]={"routed",250.62912636816,39,58,true},
 ["109:HordeQuest"]={"routed",250.62912636816,39,58,true},
 ["110:AlliancePin"]={"routed",277.22273611763,148,238,true},
 ["110:HordePin"]={"routed",277.22273611763,148,238,true},
 ["110:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["110:HordeQuest"]={"routed",277.22273611763,148,238,true},
 ["111:AlliancePin"]={"routed",283.03565373134,39,62,true},
 ["111:HordePin"]={"routed",283.03565373134,39,62,true},
 ["111:AllianceQuest"]={"routed",283.03565373134,39,62,true},
 ["111:HordeQuest"]={"routed",283.03565373134,39,62,true},
 ["112:AlliancePin"]={"routed",247.26235799052,146,218,true},
 ["112:HordePin"]={"routed",247.26235799052,146,218,true},
 ["112:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["112:HordeQuest"]={"routed",247.26235799052,146,218,true},
 ["113:AlliancePin"]={"routed",240.5031641791,39,48,true},
 ["113:HordePin"]={"routed",240.5031641791,39,48,true},
 ["113:AllianceQuest"]={"routed",525.47029651741,39,108,false},
 ["113:HordeQuest"]={"routed",525.47029651741,39,108,false},
 ["114:AlliancePin"]={"routed",271.77822885572,39,60,true},
 ["114:HordePin"]={"routed",271.77822885572,39,60,true},
 ["114:AllianceQuest"]={"routed",271.77822885572,39,60,true},
 ["114:HordeQuest"]={"routed",271.77822885572,39,60,true},
 ["116:AlliancePin"]={"routed",234.70872835821,39,54,true},
 ["116:HordePin"]={"routed",234.70872835821,39,54,true},
 ["116:AllianceQuest"]={"routed",234.70872835821,39,54,true},
 ["116:HordeQuest"]={"routed",234.70872835821,39,54,true},
 ["118:AlliancePin"]={"routed",237.44022288557,39,58,true},
 ["118:HordePin"]={"routed",237.44022288557,39,58,true},
 ["118:AllianceQuest"]={"routed",237.44022288557,39,58,true},
 ["118:HordeQuest"]={"routed",237.44022288557,39,58,true},
 ["120:AlliancePin"]={"routed",284.40140099502,39,64,true},
 ["120:HordePin"]={"routed",284.40140099502,39,64,true},
 ["120:AllianceQuest"]={"routed",284.40140099502,39,64,true},
 ["120:HordeQuest"]={"routed",284.40140099502,39,64,true},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 local other={
 [77]={{type="item",itemID=8684,objectiveID=380096,numRequired=10,numFulfilled=10,finished=true}},
 [580]={{type="item",itemID=3900,objectiveID=380447,numRequired=12,numFulfilled=12,finished=true}},
 [2641]={{type="item",itemID=8526,objectiveID=381954,numRequired=1,numFulfilled=1,finished=true}},
 [2937]={{type="item",itemID=9324,objectiveID=382148,numRequired=1,numFulfilled=1,finished=true}},
 [3123]={{type="item",itemID=9594,objectiveID=381982,numRequired=10,numFulfilled=10,finished=true},{type="item",itemID=9618,objectiveID=381983,numRequired=1,numFulfilled=1,finished=true}},
 [3128]={{type="item",itemID=9590,objectiveID=382280,numRequired=2,numFulfilled=2,finished=true},{type="item",itemID=9589,objectiveID=382281,numRequired=6,numFulfilled=6,finished=true},{type="item",itemID=9591,objectiveID=382282,numRequired=20,numFulfilled=20,finished=true},{type="item",itemID=9592,objectiveID=382283,numRequired=40,numFulfilled=40,finished=true}},
 [4787]={{type="item",itemID=12402,objectiveID=383439,numRequired=1,numFulfilled=1,finished=true}},
 [7815]={{type="monster",npcID=2505,objectiveID=383840,numRequired=15,numFulfilled=15,finished=true}},
 [7816]={{type="item",itemID=19023,objectiveID=384271,numRequired=1,numFulfilled=1,finished=true}},
 [7828]={{type="monster",npcID=2926,objectiveID=384060,numRequired=15,numFulfilled=15,finished=true},{type="monster",npcID=2925,objectiveID=384061,numRequired=15,numFulfilled=15,finished=true}},
 [7829]={{type="monster",npcID=2929,objectiveID=384309,numRequired=20,numFulfilled=20,finished=true}},
 [7830]={{type="item",itemID=19025,objectiveID=384075,numRequired=1,numFulfilled=1,finished=true}},
 [7839]={{type="item",itemID=19033,objectiveID=384324,numRequired=1,numFulfilled=1,finished=true}},
 [7840]={{type="item",itemID=19034,objectiveID=384159,numRequired=1,numFulfilled=1,finished=true}},
 [7841]={{type="monster",npcID=2692,objectiveID=384234,numRequired=15,numFulfilled=15,finished=true},{type="monster",npcID=2691,objectiveID=384235,numRequired=15,numFulfilled=15,finished=true},{type="monster",npcID=2694,objectiveID=384236,numRequired=15,numFulfilled=15,finished=true},{type="monster",npcID=2693,objectiveID=384237,numRequired=15,numFulfilled=15,finished=true}},
 [7844]={{type="monster",npcID=4466,objectiveID=383891,numRequired=30,numFulfilled=30,finished=true},{type="monster",npcID=4467,objectiveID=383892,numRequired=15,numFulfilled=15,finished=true}},
 [7846]={{type="item",itemID=19064,objectiveID=384010,numRequired=1,numFulfilled=1,finished=true}},
 [7849]={{type="item",itemID=19069,objectiveID=383844,numRequired=1,numFulfilled=1,finished=true},{type="item",itemID=19070,objectiveID=383845,numRequired=1,numFulfilled=1,finished=true}},
 [7850]={{type="item",itemID=19071,objectiveID=383874,numRequired=10,numFulfilled=10,finished=true}},
 [7861]={{type="monster",npcID=7995,objectiveID=384272,numRequired=1,numFulfilled=1,finished=true},{type="monster",npcID=2648,objectiveID=384273,numRequired=20,numFulfilled=20,finished=true}},
 [7862]={{type="monster",npcID=2643,objectiveID=384012,numRequired=20,numFulfilled=20,finished=true},{type="monster",npcID=2645,objectiveID=384013,numRequired=20,numFulfilled=20,finished=true},{type="monster",npcID=2646,objectiveID=384014,numRequired=20,numFulfilled=20,finished=true},{type="monster",npcID=2647,objectiveID=384015,numRequired=20,numFulfilled=20,finished=true}},
 [81924]={{type="monster",npcID=221935,objectiveID=449002,numRequired=1,numFulfilled=1,finished=true},{type="monster",npcID=221933,objectiveID=449003,numRequired=1,numFulfilled=1,finished=true},{type="monster",npcID=221928,objectiveID=449004,numRequired=1,numFulfilled=1,finished=true}},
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
  local caseKey=key..":"..mode
  local want=assert(expected[caseKey],caseKey..": absent fixture")
  local yards=route and route.path and route.path.yards or 0
  assert(AT.worldStatus==want[1] and math.abs(yards-want[2])<0.001 and a==want[3] and b==want[4] and (not not hit)==want[5],
      ("%s: %s %.5f %d %d %s"):format(caseKey,tostring(AT.worldStatus),yards,a,b,tostring(not not hit)))
  expected[caseKey]=nil
 end
end
io.flush()
assert(next(expected)==nil,"Unexecuted case"); print("Hinterlands 204 quest and pin outcome replays passed")

-- The new edge must not outlive the exact active Horde objective.
do
 local binding
 for _,r in ipairs(cases) do if r[1]==11 then binding=r;break end end
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(assert(binding))
 side,pinned,native="Horde",false,true
 objective={{type="monster",npcID=credit,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false}}
 local function step() AT.CancelQuestWalking();t=t+40;update() end
 local function guarded(label)
  step()
  local route=AT.snapshot
  local selected=route and route.selected
  local u,v=norm(tm,tx,ty)
  assert(not (AT.worldStatus=="routed" and selected and selected.map==tm and math.abs(selected.x-u)<1.e-7
        and math.abs(selected.y-v)<1.e-7),label.." still selected the exact active objective edge")
 end
 step();assert(AT.worldStatus=="routed" and AT.snapshot and AT.snapshot.path)
 objective[1].objectiveID=oid+1000000;guarded("wrong objective ID")
 objective[1].objectiveID=oid;objective[1].numFulfilled=need;objective[1].finished=true
 guarded("finished objective")
 objective[1].numFulfilled=1;objective[1].finished=false;onQuest=false
 guarded("quest absent from the log")
 onQuest=true;clientBuild="99999";guarded("unsupported client build")
end
print("PASS exact native objective retires when invalid, complete, untracked or on a different build")
