-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local addon="NQT"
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
 {1,3761,380578,11018,20,0,-6454.1,-1089.9,-273.8304443359375,-6414.3,-1092.2},
 {2,3761,380578,11018,20,0,-6414.3,-1092.2,-268.5763244628906,-6454.1,-1089.9},
 {3,3761,380578,11018,20,0,-6414.3,-1092.2,-268.5763244628906,-6408.4,-1133.1},
 {4,3761,380578,11018,20,0,-6408.4,-1133.1,-268.5322265625,-6414.3,-1092.2},
 {5,3761,380578,11018,20,0,-6454.1,-1089.9,-273.8304443359375,-6408.4,-1133.1},
 {6,3761,380578,11018,20,0,-6408.4,-1133.1,-268.5322265625,-6454.1,-1089.9},
 {7,3761,380578,11018,20,0,-6392.1,-1195.1,-272.1982727050781,-6408.4,-1133.1},
 {8,3761,380578,11018,20,0,-6516.5,-1048.9,-271.25140380859375,-6454.1,-1089.9},
 {9,3761,380578,11018,20,0,-6392.1,-1195.1,-272.1982727050781,-6414.3,-1092.2},
 {10,3761,380578,11018,20,0,-6516.5,-1048.9,-271.25140380859375,-6414.3,-1092.2},
 {11,3761,380578,11018,20,0,-6504.9,-1190.8,-272.1156005859375,-6408.4,-1133.1},
 {12,3761,380578,11018,20,0,-6504.9,-1190.8,-272.1156005859375,-6392.1,-1195.1},
 {13,3761,380578,11018,20,0,-6752.9,-926.5,-271.1066589355469,-6705.3,-1098},
 {14,3761,380578,11018,20,0,-6705.3,-1098,-271.8128967285156,-6752.9,-926.5},
 {15,3761,380578,11018,20,0,-6705.3,-1098,-271.8128967285156,-6516.5,-1048.9},
 {16,3761,380578,11018,20,0,-6752.9,-926.5,-271.1066589355469,-6516.5,-1048.9},
 {17,4145,383289,6509,5,1,-6579.8,-1989.6,-270.9172058105469,-6562.7,-2029.3},
 {18,4145,383289,6509,5,1,-6562.7,-2029.3,-271.7063293457031,-6579.8,-1989.6},
 {19,4145,383289,6509,5,1,-6562.7,-2029.3,-271.7063293457031,-6505.5,-2021.8},
 {20,4145,383289,6509,5,1,-6505.5,-2021.8,-272.22222900390625,-6562.7,-2029.3},
 {21,4145,383289,6509,5,1,-6579.8,-1989.6,-270.9172058105469,-6505.5,-2021.8},
 {22,4145,383289,6509,5,1,-6505.5,-2021.8,-272.22222900390625,-6579.8,-1989.6},
 {23,4145,383289,6509,5,1,-6657.6,-2115.1,-266.883056640625,-6562.7,-2029.3},
 {24,4145,383289,6509,5,1,-6657.6,-2115.1,-266.883056640625,-6579.8,-1989.6},
 {25,4145,383290,6512,5,1,-6752.8,-926.8,-271.1066589355469,-6710.9,-922.1},
 {26,4145,383290,6512,5,1,-6710.9,-922.1,-269.7366638183594,-6752.8,-926.8},
 {27,4145,383290,6512,5,1,-6875.7,-941.4,-272.7187805175781,-6752.8,-926.8},
 {28,4145,383290,6512,5,1,-6752.8,-926.8,-271.1066589355469,-6875.7,-941.4},
 {29,4145,383290,6512,5,1,-6875.7,-941.4,-272.7187805175781,-6710.9,-922.1},
 {30,4145,383290,6512,5,1,-6710.9,-922.1,-269.7366638183594,-6875.7,-941.4},
 {31,4145,383291,6510,5,1,-6704.2,-1096.9,-271.6192626953125,-6504.9,-1190.8},
 {32,4145,383291,6510,5,1,-6504.9,-1190.8,-272.1156005859375,-6704.2,-1096.9},
 {33,4145,383291,6510,5,1,-6722.7,-1455.4,-271.397216796875,-6490.6,-1582.2},
 {34,4145,383291,6510,5,1,-6490.6,-1582.2,-274.07440185546875,-6722.7,-1455.4},
 {35,4145,383291,6510,5,1,-6722.7,-1455.4,-271.397216796875,-6504.9,-1190.8},
 {36,4145,383291,6510,5,1,-6504.9,-1190.8,-272.1156005859375,-6722.7,-1455.4},
 {37,4145,383291,6510,5,1,-6704.2,-1096.9,-271.6192626953125,-6722.7,-1455.4},
 {38,4145,383291,6510,5,1,-6490.6,-1582.2,-274.07440185546875,-6504.9,-1190.8},
 {39,4145,383292,6511,5,1,-6515.7,-2110,-269.7452392578125,-6508.3,-2022.9},
 {40,4145,383292,6511,5,1,-6508.3,-2022.9,-272.22222900390625,-6515.7,-2110},
 {41,4504,383126,11834,12,0,-6464.3,-1166.7,-272.11798095703125,-6444,-1120.8},
 {42,4504,383126,11834,12,0,-6444,-1120.8,-272.1314392089844,-6464.3,-1166.7},
 {43,4504,383126,11834,12,0,-6464.3,-1166.7,-272.11798095703125,-6392.1,-1195.1},
 {44,4504,383126,11834,12,0,-6392.1,-1195.1,-272.1982727050781,-6464.3,-1166.7},
 {45,4504,383126,11834,12,0,-6444,-1120.8,-272.1314392089844,-6392.1,-1195.1},
 {46,4504,383126,11834,12,0,-6392.1,-1195.1,-272.1982727050781,-6444,-1120.8},
 {47,4504,383126,11834,12,0,-6372.6,-1204.8,-272.0212707519531,-6464.3,-1166.7},
 {48,4504,383126,11834,12,0,-6372.6,-1204.8,-272.0212707519531,-6444,-1120.8},
}
local expected={
 ["1AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["1HordePin"]={"routed",43.098220895522,11,10,true},
 ["1AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["1HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["2AlliancePin"]={"routed",43.098220895522,10,10,true},
 ["2HordePin"]={"routed",43.098220895522,10,10,true},
 ["2AllianceQuest"]={"routed",43.098220895522,10,10,true},
 ["2HordeQuest"]={"routed",43.098220895522,10,10,true},
 ["3AlliancePin"]={"routed",39.800995024876,11,10,true},
 ["3HordePin"]={"routed",39.800995024876,11,10,true},
 ["3AllianceQuest"]={"routed",39.800995024876,11,10,true},
 ["3HordeQuest"]={"routed",39.800995024876,11,10,true},
 ["4AlliancePin"]={"routed",39.800995024876,11,10,true},
 ["4HordePin"]={"routed",39.800995024876,11,10,true},
 ["4AllianceQuest"]={"routed",39.800995024876,11,10,true},
 ["4HordeQuest"]={"routed",39.800995024876,11,10,true},
 ["5AlliancePin"]={"routed",64.247323383085,13,12,true},
 ["5HordePin"]={"routed",64.247323383085,13,12,true},
 ["5AllianceQuest"]={"routed",64.247323383085,13,12,true},
 ["5HordeQuest"]={"routed",64.247323383085,13,12,true},
 ["6AlliancePin"]={"routed",64.247323383085,13,12,true},
 ["6HordePin"]={"routed",64.247323383085,13,12,true},
 ["6AllianceQuest"]={"routed",64.247323383085,13,12,true},
 ["6HordeQuest"]={"routed",64.247323383085,13,12,true},
 ["7AlliancePin"]={"routed",71.352072470706,64,64,true},
 ["7HordePin"]={"routed",71.352072470706,64,64,true},
 ["7AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["7HordeQuest"]={"routed",71.352072470706,64,64,true},
 ["8AlliancePin"]={"routed",94.15664079602,23,22,true},
 ["8HordePin"]={"routed",94.15664079602,23,22,true},
 ["8AllianceQuest"]={"routed",94.15664079602,23,22,true},
 ["8HordeQuest"]={"routed",94.15664079602,23,22,true},
 ["9AlliancePin"]={"routed",112.30774046354,102,102,true},
 ["9HordePin"]={"routed",112.30774046354,102,102,true},
 ["9AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["9HordeQuest"]={"routed",112.30774046354,102,102,true},
 ["10AlliancePin"]={"routed",137.25486169154,33,32,true},
 ["10HordePin"]={"routed",137.25486169154,33,32,true},
 ["10AllianceQuest"]={"routed",137.25486169154,33,32,true},
 ["10HordeQuest"]={"routed",137.25486169154,33,32,true},
 ["11AlliancePin"]={"routed",125.19742089552,25,24,true},
 ["11HordePin"]={"routed",125.19742089552,25,24,true},
 ["11AllianceQuest"]={"routed",125.19742089552,25,24,true},
 ["11HordeQuest"]={"routed",125.19742089552,25,24,true},
 ["12AlliancePin"]={"routed",135.88911442786,31,30,true},
 ["12HordePin"]={"routed",135.88911442786,31,30,true},
 ["12AllianceQuest"]={"routed",135.88911442786,31,30,true},
 ["12HordeQuest"]={"routed",135.88911442786,31,30,true},
 ["13AlliancePin"]={"routed",952.92099502488,39,198,true},
 ["13HordePin"]={"routed",952.92099502488,39,198,true},
 ["13AllianceQuest"]={"routed",952.92099502488,39,198,true},
 ["13HordeQuest"]={"routed",952.92099502488,39,198,true},
 ["14AlliancePin"]={"routed",952.92099502488,39,198,true},
 ["14HordePin"]={"routed",952.92099502488,39,198,true},
 ["14AllianceQuest"]={"routed",952.92099502488,39,198,true},
 ["14HordeQuest"]={"routed",952.92099502488,39,198,true},
 ["15AlliancePin"]={"routed",210.82813134328,39,48,true},
 ["15HordePin"]={"routed",210.82813134328,39,48,true},
 ["15AllianceQuest"]={"routed",210.82813134328,39,48,true},
 ["15HordeQuest"]={"routed",210.82813134328,39,48,true},
 ["16AlliancePin"]={"routed",865.59309054726,39,186,true},
 ["16HordePin"]={"routed",865.59309054726,39,186,true},
 ["16AllianceQuest"]={"routed",865.59309054726,39,186,true},
 ["16HordeQuest"]={"routed",865.59309054726,39,186,true},
 ["17AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["17HordePin"]={"routed",46.395446766169,11,10,true},
 ["17AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["17HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["18AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["18HordePin"]={"routed",46.395446766169,11,10,true},
 ["18AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["18HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["19AlliancePin"]={"routed",59.018618905473,15,14,true},
 ["19HordePin"]={"routed",59.018618905473,15,14,true},
 ["19AllianceQuest"]={"routed",59.018618905473,15,14,true},
 ["19HordeQuest"]={"routed",59.018618905473,15,14,true},
 ["20AlliancePin"]={"routed",59.018618905473,15,14,true},
 ["20HordePin"]={"routed",59.018618905473,15,14,true},
 ["20AllianceQuest"]={"routed",59.018618905473,15,14,true},
 ["20HordeQuest"]={"routed",59.018618905473,15,14,true},
 ["21AlliancePin"]={"routed",84.830694527363,19,18,true},
 ["21HordePin"]={"routed",84.830694527363,19,18,true},
 ["21AllianceQuest"]={"routed",84.830694527363,19,18,true},
 ["21HordeQuest"]={"routed",84.830694527363,19,18,true},
 ["22AlliancePin"]={"routed",84.830694527363,19,18,true},
 ["22HordePin"]={"routed",84.830694527363,19,18,true},
 ["22AllianceQuest"]={"routed",84.830694527363,19,18,true},
 ["22HordeQuest"]={"routed",84.830694527363,19,18,true},
 ["23AlliancePin"]={"routed",131.79187263682,25,24,true},
 ["23HordePin"]={"routed",131.79187263682,25,24,true},
 ["23AllianceQuest"]={"routed",131.79187263682,25,24,true},
 ["23HordeQuest"]={"routed",131.79187263682,25,24,true},
 ["24AlliancePin"]={"routed",160.33544278607,33,32,true},
 ["24HordePin"]={"routed",160.33544278607,33,32,true},
 ["24AllianceQuest"]={"routed",160.33544278607,33,32,true},
 ["24HordeQuest"]={"routed",160.33544278607,33,32,true},
 ["25AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["25HordePin"]={"routed",43.098220895522,11,10,true},
 ["25AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["25HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["26AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["26HordePin"]={"routed",43.098220895522,11,10,true},
 ["26AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["26HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["27AlliancePin"]={"routed",125.99743681592,31,30,true},
 ["27HordePin"]={"routed",125.99743681592,31,30,true},
 ["27AllianceQuest"]={"routed",125.99743681592,31,30,true},
 ["27HordeQuest"]={"routed",125.99743681592,31,30,true},
 ["28AlliancePin"]={"routed",125.99743681592,31,30,true},
 ["28HordePin"]={"routed",125.99743681592,31,30,true},
 ["28AllianceQuest"]={"routed",125.99743681592,31,30,true},
 ["28HordeQuest"]={"routed",125.99743681592,31,30,true},
 ["29AlliancePin"]={"routed",169.09565771144,39,40,true},
 ["29HordePin"]={"routed",169.09565771144,39,40,true},
 ["29AllianceQuest"]={"routed",169.09565771144,39,40,true},
 ["29HordeQuest"]={"routed",169.09565771144,39,40,true},
 ["30AlliancePin"]={"routed",169.09565771144,39,40,true},
 ["30HordePin"]={"routed",169.09565771144,39,40,true},
 ["30AllianceQuest"]={"routed",169.09565771144,39,40,true},
 ["30HordeQuest"]={"routed",169.09565771144,39,40,true},
 ["31AlliancePin"]={"routed",238.57168557214,38,50,true},
 ["31HordePin"]={"routed",238.57168557214,38,50,true},
 ["31AllianceQuest"]={"routed",238.57168557214,38,50,true},
 ["31HordeQuest"]={"routed",238.57168557214,38,50,true},
 ["32AlliancePin"]={"routed",238.57168557214,39,50,true},
 ["32HordePin"]={"routed",238.57168557214,39,50,true},
 ["32AllianceQuest"]={"routed",238.57168557214,39,50,true},
 ["32HordeQuest"]={"routed",238.57168557214,39,50,true},
 ["33AlliancePin"]={"routed",283.60138507463,39,58,true},
 ["33HordePin"]={"routed",283.60138507463,39,58,true},
 ["33AllianceQuest"]={"routed",283.60138507463,39,58,true},
 ["33HordeQuest"]={"routed",283.60138507463,39,58,true},
 ["34AlliancePin"]={"routed",283.60138507463,39,58,true},
 ["34HordePin"]={"routed",283.60138507463,39,58,true},
 ["34AllianceQuest"]={"routed",283.60138507463,39,58,true},
 ["34HordeQuest"]={"routed",283.60138507463,39,58,true},
 ["35AlliancePin"]={"routed",365.70058507463,39,72,true},
 ["35HordePin"]={"routed",365.70058507463,39,72,true},
 ["35AllianceQuest"]={"routed",365.70058507463,39,72,true},
 ["35HordeQuest"]={"routed",365.70058507463,39,72,true},
 ["36AlliancePin"]={"routed",365.70058507463,39,72,true},
 ["36HordePin"]={"routed",365.70058507463,39,72,true},
 ["36AllianceQuest"]={"routed",365.70058507463,39,72,true},
 ["36HordeQuest"]={"routed",365.70058507463,39,72,true},
 ["37AlliancePin"]={"routed",371.39785870647,39,90,true},
 ["37HordePin"]={"routed",371.39785870647,39,90,true},
 ["37AllianceQuest"]={"routed",371.39785870647,39,90,true},
 ["37HordeQuest"]={"routed",371.39785870647,39,90,true},
 ["38AlliancePin"]={"routed",396.64420298507,39,98,true},
 ["38HordePin"]={"routed",396.64420298507,39,98,true},
 ["38AllianceQuest"]={"routed",396.64420298507,39,98,true},
 ["38HordeQuest"]={"routed",396.64420298507,39,98,true},
 ["39AlliancePin"]={"routed",90.859414925373,23,22,true},
 ["39HordePin"]={"routed",90.859414925373,23,22,true},
 ["39AllianceQuest"]={"routed",90.859414925373,23,22,true},
 ["39HordeQuest"]={"routed",90.859414925373,23,22,true},
 ["40AlliancePin"]={"routed",90.859414925373,23,22,true},
 ["40HordePin"]={"routed",90.859414925373,23,22,true},
 ["40AllianceQuest"]={"routed",90.859414925373,23,22,true},
 ["40HordeQuest"]={"routed",90.859414925373,23,22,true},
 ["41AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["41HordePin"]={"routed",57.652871641791,13,12,true},
 ["41AllianceQuest"]={"routed",57.652871641791,13,12,true},
 ["41HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["42AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["42HordePin"]={"routed",57.652871641791,13,12,true},
 ["42AllianceQuest"]={"routed",57.652871641791,13,12,true},
 ["42HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["43AlliancePin"]={"routed",115.30574328358,25,24,true},
 ["43HordePin"]={"routed",115.30574328358,25,24,true},
 ["43AllianceQuest"]={"routed",145.7807920398,31,30,false},
 ["43HordeQuest"]={"routed",145.7807920398,31,30,false},
 ["44AlliancePin"]={"routed",102.89335393868,26,26,true},
 ["44HordePin"]={"routed",102.89335393868,26,26,true},
 ["44AllianceQuest"]={"routed",102.89335393868,26,26,true},
 ["44HordeQuest"]={"routed",102.89335393868,26,26,true},
 ["45AlliancePin"]={"routed",94.722372139303,19,18,true},
 ["45HordePin"]={"routed",94.722372139303,19,18,true},
 ["45AllianceQuest"]={"routed",178.98733532338,39,40,false},
 ["45HordeQuest"]={"routed",178.98733532338,39,40,false},
 ["46AlliancePin"]={"routed",98.537613761483,28,28,true},
 ["46HordePin"]={"routed",98.537613761483,28,28,true},
 ["46AllianceQuest"]={"routed",98.537613761483,28,28,true},
 ["46HordeQuest"]={"routed",98.537613761483,28,28,true},
 ["47AlliancePin"]={"routed",127.92891542289,29,28,true},
 ["47HordePin"]={"routed",127.92891542289,29,28,true},
 ["47AllianceQuest"]={"routed",127.92891542289,29,28,true},
 ["47HordeQuest"]={"routed",127.92891542289,29,28,true},
 ["48AlliancePin"]={"routed",117.23722189055,23,22,true},
 ["48HordePin"]={"routed",117.23722189055,23,22,true},
 ["48AllianceQuest"]={"routed",117.23722189055,23,22,true},
 ["48HordeQuest"]={"routed",117.23722189055,23,22,true},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 local other={
 [3761]={{type="item",itemID=11018,objectiveID=380578,numRequired=20,numFulfilled=20,finished=true}},
 [4145]={{type="monster",npcID=6509,objectiveID=383289,numRequired=5,numFulfilled=5,finished=true},{type="monster",npcID=6512,objectiveID=383290,numRequired=5,numFulfilled=5,finished=true},{type="monster",npcID=6510,objectiveID=383291,numRequired=5,numFulfilled=5,finished=true},{type="monster",npcID=6511,objectiveID=383292,numRequired=5,numFulfilled=5,finished=true}},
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
   local e=assert(expected[key..mode]); local yards=route and route.path and route.path.yards or 0
   assert(AT.worldStatus==e[1] and math.abs(yards-e[2])<1.e-5 and a==e[3] and b==e[4] and (not not hit)==e[5],key.." "..mode.." UnGoro route replay")
 end
end
io.flush()
local checks=0
for _,r in ipairs(cases) do
 local key,oid,item,need,monster
 key,id,oid,item,need,monster,x,y,z,tx,ty=unpack(r)
 if key==44 or key==46 then
  assert(id==4504 and item==11834 and oid==383126 and need==12 and monster==0)
  for _,fac in ipairs({"Alliance","Horde"}) do
   for _,mode in ipairs({"normal","wrong-build","indoors","instance","wrong-item","wrong-counter","wrong-count","already-finished","not-held","missing-marker","wrong-coordinate","ready","duplicate"}) do
    side=fac;clientBuild=mode=="wrong-build" and "71140" or "71139"
    indoors,instance=mode=="indoors",mode=="instance"
    onQuest,ready=mode~="not-held",mode=="ready"
    pinned,native=false,mode~="missing-marker"
    tx=r[10]+(mode=="wrong-coordinate" and 23 or 0)
    objective={{type="item",itemID=mode=="wrong-item" and 1 or item,objectiveID=mode=="wrong-counter" and 100 or oid,numRequired=mode=="wrong-count" and need+1 or need,numFulfilled=mode=="already-finished" and need or 1,finished=mode=="already-finished"}}
    if mode=="duplicate" then objective[2]=objective[1] end
    AT.CancelQuestWalking();t=t+40;update()
    local p=AT.snapshot and AT.snapshot.path
    local proof=p and p.questSurveyPhase=="exact-item-survey" and p.questSurveyItemQuest==id and p.questSurveyItemGoal==oid
    assert(not not proof==(mode=="normal"),key.." "..fac.." "..mode.." Super Sticky route proof scope")
    checks=checks+1
   end
  end
 end
end
assert(checks==52)
print("PASS UnGoro Super Sticky: eight recovered both-map outcomes, 184 unchanged, 52 exact scope checks")
