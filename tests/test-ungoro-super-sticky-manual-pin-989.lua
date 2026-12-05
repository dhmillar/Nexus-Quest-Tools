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




m,world,tm,mapShown=1449,1,1449,1449
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,3761,380578,11018,20,0,-6710.9,-922.1,-269.7366638183594,-6752.9,-926.5},
 {3,4145,383289,6509,5,1,-6562.7,-2029.3,-271.7063293457031,-6657.6,-2115.1},
 {4,4145,383290,6512,5,1,-6752.9,-926.5,-271.1066589355469,-6875.7,-941.4},
 {5,4145,383291,6510,5,1,-6490.6,-1582.2,-274.07440185546875,-6722.7,-1455.4},
 {6,4145,383292,6511,5,1,-6508.3,-2022.9,-272.22222900390625,-6515.7,-2110},
 {7,4501,382253,9167,15,1,-6752.9,-926.5,-271.1066589355469,-6876.3,-939.7},
 {8,4503,382684,11831,8,0,-6752.9,-926.5,-271.1066589355469,-6869.8,-950.4},
 {9,4504,383126,11834,12,0,-6504.9,-1190.8,-272.1156005859375,-6464.3,-1166.7},
 {10,3761,380578,11018,20,0,-6867.1,-950.7,-271.2872009277344,-6752.9,-926.5},
 {12,4145,383289,6509,5,1,-6515.7,-2110,-269.7452392578125,-6657.6,-2115.1},
 {13,4145,383290,6512,5,1,-6752.8,-926.8,-271.1066589355469,-6875.7,-941.4},
 {14,4145,383291,6510,5,1,-6504.9,-1190.8,-272.1156005859375,-6722.7,-1455.4},
 {15,4145,383292,6511,5,1,-6505.5,-2021.8,-272.22222900390625,-6515.7,-2110},
 {16,4501,382253,9167,15,1,-6752.8,-926.8,-271.1066589355469,-6876.3,-939.7},
 {17,4503,382684,11831,8,0,-6752.8,-926.8,-271.1066589355469,-6869.8,-950.4},
 {18,4504,383126,11834,12,0,-6444,-1120.8,-272.1314392089844,-6464.3,-1166.7},
 {19,3761,380578,11018,20,0,-6710.9,-922.1,-269.7366638183594,-6705.3,-1098},
 {20,4145,383289,6509,5,1,-6562.7,-2029.3,-271.7063293457031,-6579.8,-1989.6},
 {21,4145,383290,6512,5,1,-6710.9,-922.1,-269.7366638183594,-6752.8,-926.8},
 {22,4145,383291,6510,5,1,-6710.9,-922.1,-269.7366638183594,-6704.2,-1096.9},
 {23,4145,383292,6511,5,1,-6562.7,-2029.3,-271.7063293457031,-6508.3,-2022.9},
 {24,4501,382253,9167,15,1,-6752.9,-926.5,-271.1066589355469,-6867.1,-950.7},
 {25,4504,383126,11834,12,0,-6454.1,-1089.9,-273.8304443359375,-6444,-1120.8},
 {26,3761,380578,11018,20,0,-6752.8,-926.8,-271.1066589355469,-6705.3,-1098},
 {27,4145,383289,6509,5,1,-6508.3,-2022.9,-272.22222900390625,-6579.8,-1989.6},
 {28,4145,383290,6512,5,1,-6867.1,-950.7,-271.2872009277344,-6752.8,-926.8},
 {29,4145,383291,6510,5,1,-6752.8,-926.8,-271.1066589355469,-6704.2,-1096.9},
 {30,4145,383292,6511,5,1,-6579.8,-1989.6,-270.9172058105469,-6508.3,-2022.9},
 {31,4501,382253,9167,15,1,-6752.8,-926.8,-271.1066589355469,-6867.1,-950.7},
 {32,4504,383126,11834,12,0,-6408.4,-1133.1,-268.5322265625,-6444,-1120.8},
 {33,3761,380578,11018,20,0,-6454.1,-1089.9,-273.8304443359375,-6516.5,-1048.9},
 {34,4145,383289,6509,5,1,-6579.8,-1989.6,-270.9172058105469,-6562.7,-2029.3},
 {35,4145,383290,6512,5,1,-6752.8,-926.8,-271.1066589355469,-6710.9,-922.1},
 {36,4145,383291,6510,5,1,-6464.3,-1166.7,-272.11798095703125,-6504.9,-1190.8},
 {37,4504,383126,11834,12,0,-6372.6,-1204.8,-272.0212707519531,-6392.1,-1195.1},
 {38,3761,380578,11018,20,0,-6444,-1120.8,-272.1314392089844,-6516.5,-1048.9},
 {39,4145,383289,6509,5,1,-6508.3,-2022.9,-272.22222900390625,-6562.7,-2029.3},
 {40,4145,383290,6512,5,1,-6752.9,-926.5,-271.1066589355469,-6710.9,-922.1},
 {41,4145,383291,6510,5,1,-6444,-1120.8,-272.1314392089844,-6504.9,-1190.8},
 {42,4504,383126,11834,12,0,-6408.4,-1133.1,-268.5322265625,-6392.1,-1195.1},
 {43,3761,380578,11018,20,0,-6464.3,-1166.7,-272.11798095703125,-6504.9,-1190.8},
 {44,4145,383289,6509,5,1,-6562.7,-2029.3,-271.7063293457031,-6505.5,-2021.8},
 {45,4145,383291,6510,5,1,-6722.7,-1455.4,-271.397216796875,-6490.6,-1582.2},
 {46,4504,383126,11834,12,0,-6392.1,-1195.1,-272.1982727050781,-6372.6,-1204.8},
 {47,3761,380578,11018,20,0,-6444,-1120.8,-272.1314392089844,-6504.9,-1190.8},
 {48,4145,383289,6509,5,1,-6579.8,-1989.6,-270.9172058105469,-6505.5,-2021.8},
 {49,4504,383126,11834,12,0,-6408.4,-1133.1,-268.5322265625,-6372.6,-1204.8},
 {50,3761,380578,11018,20,0,-6444,-1120.8,-272.1314392089844,-6454.1,-1089.9},
 {51,3761,380578,11018,20,0,-6414.3,-1092.2,-268.5763244628906,-6454.1,-1089.9},
 {52,3761,380578,11018,20,0,-6454.1,-1089.9,-273.8304443359375,-6414.3,-1092.2},
 {53,3761,380578,11018,20,0,-6444,-1120.8,-272.1314392089844,-6414.3,-1092.2},
 {54,3761,380578,11018,20,0,-6444,-1120.8,-272.1314392089844,-6408.4,-1133.1},
 {55,3761,380578,11018,20,0,-6414.3,-1092.2,-268.5763244628906,-6408.4,-1133.1},
 {56,3761,380578,11018,20,0,-6372.6,-1204.8,-272.0212707519531,-6392.1,-1195.1},
 {57,3761,380578,11018,20,0,-6408.4,-1133.1,-268.5322265625,-6392.1,-1195.1},
}
local expected={
 ["1:AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["1:HordePin"]={"routed",43.098220895522,11,10,true},
 ["1:AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["1:HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["3:AlliancePin"]={"routed",131.79187263682,25,24,true},
 ["3:HordePin"]={"routed",131.79187263682,25,24,true},
 ["3:AllianceQuest"]={"routed",131.79187263682,25,24,true},
 ["3:HordeQuest"]={"routed",131.79187263682,25,24,true},
 ["4:AlliancePin"]={"routed",125.99743681592,31,30,true},
 ["4:HordePin"]={"routed",125.99743681592,31,30,true},
 ["4:AllianceQuest"]={"routed",125.99743681592,31,30,true},
 ["4:HordeQuest"]={"routed",125.99743681592,31,30,true},
 ["5:AlliancePin"]={"routed",283.60138507463,39,58,true},
 ["5:HordePin"]={"routed",283.60138507463,39,58,true},
 ["5:AllianceQuest"]={"routed",283.60138507463,39,58,true},
 ["5:HordeQuest"]={"routed",283.60138507463,39,58,true},
 ["6:AlliancePin"]={"routed",90.859414925373,23,22,true},
 ["6:HordePin"]={"routed",90.859414925373,23,22,true},
 ["6:AllianceQuest"]={"routed",90.859414925373,23,22,true},
 ["6:HordeQuest"]={"routed",90.859414925373,23,22,true},
 ["7:AlliancePin"]={"routed",125.99743681592,31,30,true},
 ["7:HordePin"]={"routed",125.99743681592,31,30,true},
 ["7:AllianceQuest"]={"routed",125.99743681592,31,30,true},
 ["7:HordeQuest"]={"routed",125.99743681592,31,30,true},
 ["8:AlliancePin"]={"routed",129.29466268657,31,30,true},
 ["8:HordePin"]={"routed",129.29466268657,31,30,true},
 ["8:AllianceQuest"]={"routed",129.29466268657,31,30,true},
 ["8:HordeQuest"]={"routed",129.29466268657,31,30,true},
 ["9:AlliancePin"]={"routed",49.692672636816,11,10,true},
 ["9:HordePin"]={"routed",49.692672636816,11,10,true},
 ["9:AllianceQuest"]={"routed",49.692672636816,11,10,true},
 ["9:HordeQuest"]={"routed",49.692672636816,11,10,true},
 ["10:AlliancePin"]={"routed",121.33446368159,29,28,true},
 ["10:HordePin"]={"routed",121.33446368159,29,28,true},
 ["10:AllianceQuest"]={"routed",121.33446368159,29,28,true},
 ["10:HordeQuest"]={"routed",121.33446368159,29,28,true},
 ["12:AlliancePin"]={"routed",156.47248557214,37,36,true},
 ["12:HordePin"]={"routed",156.47248557214,37,36,true},
 ["12:AllianceQuest"]={"routed",156.47248557214,37,36,true},
 ["12:HordeQuest"]={"routed",156.47248557214,37,36,true},
 ["13:AlliancePin"]={"routed",125.99743681592,31,30,true},
 ["13:HordePin"]={"routed",125.99743681592,31,30,true},
 ["13:AllianceQuest"]={"routed",125.99743681592,31,30,true},
 ["13:HordeQuest"]={"routed",125.99743681592,31,30,true},
 ["14:AlliancePin"]={"routed",365.70058507463,39,72,true},
 ["14:HordePin"]={"routed",365.70058507463,39,72,true},
 ["14:AllianceQuest"]={"routed",365.70058507463,39,72,true},
 ["14:HordeQuest"]={"routed",365.70058507463,39,72,true},
 ["15:AlliancePin"]={"routed",98.819613930348,25,24,true},
 ["15:HordePin"]={"routed",98.819613930348,25,24,true},
 ["15:AllianceQuest"]={"routed",98.819613930348,25,24,true},
 ["15:HordeQuest"]={"routed",98.819613930348,25,24,true},
 ["16:AlliancePin"]={"routed",125.99743681592,31,30,true},
 ["16:HordePin"]={"routed",125.99743681592,31,30,true},
 ["16:AllianceQuest"]={"routed",125.99743681592,31,30,true},
 ["16:HordeQuest"]={"routed",125.99743681592,31,30,true},
 ["17:AlliancePin"]={"routed",129.29466268657,31,30,true},
 ["17:HordePin"]={"routed",129.29466268657,31,30,true},
 ["17:AllianceQuest"]={"routed",129.29466268657,31,30,true},
 ["17:HordeQuest"]={"routed",129.29466268657,31,30,true},
 ["18:AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["18:HordePin"]={"routed",57.652871641791,13,12,true},
 ["18:AllianceQuest"]={"routed",57.652871641791,13,12,true},
 ["18:HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["19:AlliancePin"]={"routed",928.47466666667,39,196,true},
 ["19:HordePin"]={"routed",928.47466666667,39,196,true},
 ["19:AllianceQuest"]={"routed",928.47466666667,39,196,true},
 ["19:HordeQuest"]={"routed",928.47466666667,39,196,true},
 ["20:AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["20:HordePin"]={"routed",46.395446766169,11,10,true},
 ["20:AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["20:HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["21:AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["21:HordePin"]={"routed",43.098220895522,11,10,true},
 ["21:AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["21:HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["22:AlliancePin"]={"routed",928.47466666667,39,196,true},
 ["22:HordePin"]={"routed",928.47466666667,39,196,true},
 ["22:AllianceQuest"]={"routed",928.47466666667,39,196,true},
 ["22:HordeQuest"]={"routed",928.47466666667,39,196,true},
 ["23:AlliancePin"]={"routed",55.721393034826,15,14,true},
 ["23:HordePin"]={"routed",55.721393034826,15,14,true},
 ["23:AllianceQuest"]={"routed",55.721393034826,15,14,true},
 ["23:HordeQuest"]={"routed",55.721393034826,15,14,true},
 ["24:AlliancePin"]={"routed",121.33446368159,29,28,true},
 ["24:HordePin"]={"routed",121.33446368159,29,28,true},
 ["24:AllianceQuest"]={"routed",121.33446368159,29,28,true},
 ["24:HordeQuest"]={"routed",121.33446368159,29,28,true},
 ["25:AlliancePin"]={"routed",35.138021890547,9,8,true},
 ["25:HordePin"]={"routed",35.138021890547,9,8,true},
 ["25:AllianceQuest"]={"routed",35.138021890547,9,8,true},
 ["25:HordeQuest"]={"routed",35.138021890547,9,8,true},
 ["26:AlliancePin"]={"routed",952.92099502488,39,198,true},
 ["26:HordePin"]={"routed",952.92099502488,39,198,true},
 ["26:AllianceQuest"]={"routed",952.92099502488,39,198,true},
 ["26:HordeQuest"]={"routed",952.92099502488,39,198,true},
 ["27:AlliancePin"]={"routed",88.12792039801,19,18,true},
 ["27:HordePin"]={"routed",88.12792039801,19,18,true},
 ["27:AllianceQuest"]={"routed",88.12792039801,19,18,true},
 ["27:HordeQuest"]={"routed",88.12792039801,19,18,true},
 ["28:AlliancePin"]={"routed",121.33446368159,29,28,true},
 ["28:HordePin"]={"routed",121.33446368159,29,28,true},
 ["28:AllianceQuest"]={"routed",121.33446368159,29,28,true},
 ["28:HordeQuest"]={"routed",121.33446368159,29,28,true},
 ["29:AlliancePin"]={"routed",952.92099502488,39,198,true},
 ["29:HordePin"]={"routed",952.92099502488,39,198,true},
 ["29:AllianceQuest"]={"routed",952.92099502488,39,198,true},
 ["29:HordeQuest"]={"routed",952.92099502488,39,198,true},
 ["30:AlliancePin"]={"routed",88.12792039801,19,18,true},
 ["30:HordePin"]={"routed",88.12792039801,19,18,true},
 ["30:AllianceQuest"]={"routed",88.12792039801,19,18,true},
 ["30:HordeQuest"]={"routed",88.12792039801,19,18,true},
 ["31:AlliancePin"]={"routed",121.33446368159,29,28,true},
 ["31:HordePin"]={"routed",121.33446368159,29,28,true},
 ["31:AllianceQuest"]={"routed",121.33446368159,29,28,true},
 ["31:HordeQuest"]={"routed",121.33446368159,29,28,true},
 ["32:AlliancePin"]={"routed",38.435247761194,9,8,true},
 ["32:HordePin"]={"routed",38.435247761194,9,8,true},
 ["32:AllianceQuest"]={"routed",38.435247761194,9,8,true},
 ["32:HordeQuest"]={"routed",38.435247761194,9,8,true},
 ["33:AlliancePin"]={"routed",94.15664079602,23,22,true},
 ["33:HordePin"]={"routed",94.15664079602,23,22,true},
 ["33:AllianceQuest"]={"routed",94.15664079602,23,22,true},
 ["33:HordeQuest"]={"routed",94.15664079602,23,22,true},
 ["34:AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["34:HordePin"]={"routed",46.395446766169,11,10,true},
 ["34:AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["34:HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["35:AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["35:HordePin"]={"routed",43.098220895522,11,10,true},
 ["35:AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["35:HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["36:AlliancePin"]={"routed",49.692672636816,11,10,true},
 ["36:HordePin"]={"routed",49.692672636816,11,10,true},
 ["36:AllianceQuest"]={"routed",49.692672636816,11,10,true},
 ["36:HordeQuest"]={"routed",49.692672636816,11,10,true},
 ["37:AlliancePin"]={"routed",19.217623880597,5,4,true},
 ["37:HordePin"]={"routed",19.217623880597,5,4,true},
 ["37:AllianceQuest"]={"routed",81.533468656716,19,18,false},
 ["37:HordeQuest"]={"routed",81.533468656716,19,18,false},
 ["38:AlliancePin"]={"routed",115.30574328358,25,24,true},
 ["38:HordePin"]={"routed",115.30574328358,25,24,true},
 ["38:AllianceQuest"]={"routed",115.30574328358,25,24,true},
 ["38:HordeQuest"]={"routed",115.30574328358,25,24,true},
 ["39:AlliancePin"]={"routed",55.721393034826,15,14,true},
 ["39:HordePin"]={"routed",55.721393034826,15,14,true},
 ["39:AllianceQuest"]={"routed",55.721393034826,15,14,true},
 ["39:HordeQuest"]={"routed",55.721393034826,15,14,true},
 ["40:AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["40:HordePin"]={"routed",43.098220895522,11,10,true},
 ["40:AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["40:HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["41:AlliancePin"]={"routed",98.01959800995,19,18,true},
 ["41:HordePin"]={"routed",98.01959800995,19,18,true},
 ["41:AllianceQuest"]={"routed",98.01959800995,19,18,true},
 ["41:HordeQuest"]={"routed",98.01959800995,19,18,true},
 ["42:AlliancePin"]={"routed",65.613070646766,15,14,true},
 ["42:HordePin"]={"routed",65.613070646766,15,14,true},
 ["42:AllianceQuest"]={"routed",149.87803383085,37,36,false},
 ["42:HordeQuest"]={"routed",149.87803383085,37,36,false},
 ["43:AlliancePin"]={"routed",49.692672636816,11,10,true},
 ["43:HordePin"]={"routed",49.692672636816,11,10,true},
 ["43:AllianceQuest"]={"routed",49.692672636816,11,10,true},
 ["43:HordeQuest"]={"routed",49.692672636816,11,10,true},
 ["44:AlliancePin"]={"routed",59.018618905473,15,14,true},
 ["44:HordePin"]={"routed",59.018618905473,15,14,true},
 ["44:AllianceQuest"]={"routed",59.018618905473,15,14,true},
 ["44:HordeQuest"]={"routed",59.018618905473,15,14,true},
 ["45:AlliancePin"]={"routed",283.60138507463,39,58,true},
 ["45:HordePin"]={"routed",283.60138507463,39,58,true},
 ["45:AllianceQuest"]={"routed",283.60138507463,39,58,true},
 ["45:HordeQuest"]={"routed",283.60138507463,39,58,true},
 ["46:AlliancePin"]={"routed",26.66215125133,24,24,true},
 ["46:HordePin"]={"routed",26.66215125133,24,24,true},
 ["46:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["46:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["47:AlliancePin"]={"routed",98.01959800995,19,18,true},
 ["47:HordePin"]={"routed",98.01959800995,19,18,true},
 ["47:AllianceQuest"]={"routed",98.01959800995,19,18,true},
 ["47:HordeQuest"]={"routed",98.01959800995,19,18,true},
 ["48:AlliancePin"]={"routed",84.830694527363,19,18,true},
 ["48:HordePin"]={"routed",84.830694527363,19,18,true},
 ["48:AllianceQuest"]={"routed",84.830694527363,19,18,true},
 ["48:HordeQuest"]={"routed",84.830694527363,19,18,true},
 ["49:AlliancePin"]={"routed",88.12792039801,19,18,true},
 ["49:HordePin"]={"routed",88.12792039801,19,18,true},
 ["49:AllianceQuest"]={"routed",88.12792039801,19,18,true},
 ["49:HordeQuest"]={"routed",88.12792039801,19,18,true},
 ["50:AlliancePin"]={"routed",35.138021890547,9,8,true},
 ["50:HordePin"]={"routed",35.138021890547,9,8,true},
 ["50:AllianceQuest"]={"routed",35.138021890547,9,8,true},
 ["50:HordeQuest"]={"routed",35.138021890547,9,8,true},
 ["51:AlliancePin"]={"routed",43.098220895522,10,10,true},
 ["51:HordePin"]={"routed",43.098220895522,10,10,true},
 ["51:AllianceQuest"]={"routed",43.098220895522,10,10,true},
 ["51:HordeQuest"]={"routed",43.098220895522,10,10,true},
 ["52:AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["52:HordePin"]={"routed",43.098220895522,11,10,true},
 ["52:AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["52:HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["53:AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["53:HordePin"]={"routed",41.732473631841,9,8,true},
 ["53:AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["53:HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["54:AlliancePin"]={"routed",38.435247761194,9,8,true},
 ["54:HordePin"]={"routed",38.435247761194,9,8,true},
 ["54:AllianceQuest"]={"routed",38.435247761194,9,8,true},
 ["54:HordeQuest"]={"routed",38.435247761194,9,8,true},
 ["55:AlliancePin"]={"routed",39.800995024876,11,10,true},
 ["55:HordePin"]={"routed",39.800995024876,11,10,true},
 ["55:AllianceQuest"]={"routed",39.800995024876,11,10,true},
 ["55:HordeQuest"]={"routed",39.800995024876,11,10,true},
 ["56:AlliancePin"]={"routed",19.217623880597,5,4,true},
 ["56:HordePin"]={"routed",19.217623880597,5,4,true},
 ["56:AllianceQuest"]={"routed",19.217623880597,5,4,true},
 ["56:HordeQuest"]={"routed",19.217623880597,5,4,true},
 ["57:AlliancePin"]={"routed",65.613070646766,15,14,true},
 ["57:HordePin"]={"routed",65.613070646766,15,14,true},
 ["57:AllianceQuest"]={"routed",65.613070646766,15,14,true},
 ["57:HordeQuest"]={"routed",65.613070646766,15,14,true},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 local other={
 [3761]={{type="item",itemID=11018,objectiveID=380578,numRequired=20,numFulfilled=20,finished=true}},
 [3882]={{type="item",itemID=11114,objectiveID=382923,numRequired=8,numFulfilled=8,finished=true}},
 [4145]={{type="monster",npcID=6509,objectiveID=383289,numRequired=5,numFulfilled=5,finished=true},{type="monster",npcID=6512,objectiveID=383290,numRequired=5,numFulfilled=5,finished=true},{type="monster",npcID=6510,objectiveID=383291,numRequired=5,numFulfilled=5,finished=true},{type="monster",npcID=6511,objectiveID=383292,numRequired=5,numFulfilled=5,finished=true}},
 [4501]={{type="monster",npcID=9166,objectiveID=382252,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=9167,objectiveID=382253,numRequired=15,numFulfilled=15,finished=true}},
 [4503]={{type="item",itemID=11830,objectiveID=382683,numRequired=8,numFulfilled=8,finished=true},{type="item",itemID=11831,objectiveID=382684,numRequired=8,numFulfilled=8,finished=true}},
 [4504]={{type="item",itemID=11834,objectiveID=383126,numRequired=12,numFulfilled=12,finished=true}},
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
assert(next(expected)==nil,"Unexecuted case"); print("UnGoro 220 route/renderer cases passed")