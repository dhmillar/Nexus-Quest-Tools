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




m,world,tm,mapShown=1411,1,1411,1411
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,813,380953,4886,4,0,1059.9,-4351.2,19.61058235168457,1086.7,-4225.2},
 {2,813,380953,4886,4,0,1059.9,-4351.2,19.61058235168457,1098,-4235.4},
 {3,813,380953,4886,4,0,1059.9,-4351.2,19.61058235168457,1119.5,-4135.4},
 {4,813,380953,4886,4,0,1086.7,-4225.2,19.480884552001953,1119.5,-4135.4},
 {5,813,380953,4886,4,0,1098,-4235.4,23.852357864379883,1119.5,-4135.4},
 {15,835,380644,3117,12,1,896.4,-4819.4,15.597804069519043,936.6,-4787.9},
 {17,835,380644,3117,12,1,896.4,-4819.4,15.597804069519043,953.4,-4757.7},
 {21,835,380644,3117,12,1,914.2,-4816.1,14.833131790161133,936.6,-4787.9},
 {23,835,380644,3117,12,1,914.2,-4816.1,14.833131790161133,953.4,-4757.7},
 {28,835,380644,3117,12,1,920.9,-4810,14.833131790161133,953.4,-4757.7},
 {52,835,380645,3118,8,1,1047.2,-4764.2,16.011024475097656,1077.6,-4712.6},
 {53,835,380645,3118,8,1,1047.2,-4764.2,16.011024475097656,1084.3,-4704.3},
 {54,835,380645,3118,8,1,1047.2,-4764.2,16.011024475097656,1102.7,-4684.1},
 {55,835,380645,3118,8,1,1047.2,-4764.2,16.011024475097656,1113,-4677.6},
 {56,835,380645,3118,8,1,1077.6,-4712.6,13.790234565734863,1102.7,-4684.1},
 {57,835,380645,3118,8,1,1077.6,-4712.6,13.790234565734863,1113,-4677.6},
 {58,835,380645,3118,8,1,1084.3,-4704.3,14.705695152282715,1113,-4677.6},
 {59,837,380987,3111,4,1,90.3,-4483.5,43.187870025634766,105.3,-4663.8},
 {60,837,380987,3111,4,1,90.3,-4483.5,43.187870025634766,129.4,-4486.9},
 {61,837,380987,3111,4,1,98.8,-4460.6,40.37373733520508,105.3,-4663.8},
 {62,837,380987,3111,4,1,98.8,-4460.6,40.37373733520508,129.4,-4486.9},
 {63,837,380987,3111,4,1,105.3,-4663.8,33.1370964050293,129.4,-4486.9},
 {67,837,380989,3113,4,1,347.7,-4223.5,24.03015899658203,385.5,-4237.8},
 {68,837,380989,3113,4,1,347.7,-4223.5,24.03015899658203,390.7,-4247.7},
 {73,97282,475722,277665,5,0,914.1,-4023.4,-13.415602684020996,933.2,-4053.2},
 {74,97282,475722,277665,5,0,914.1,-4023.4,-13.415602684020996,943.8,-4262.7},
 {75,97282,475722,277665,5,0,914.1,-4023.4,-13.415602684020996,971.9,-4059.2},
 {76,97282,475722,277665,5,0,933.2,-4053.2,-13.376843452453613,943.8,-4262.7},
 {77,97282,475722,277665,5,0,933.2,-4053.2,-13.376843452453613,971.9,-4059.2},
 {78,97282,475722,277665,5,0,943.8,-4262.7,-6.37913703918457,971.9,-4059.2},
}
local expected={
 ["1AlliancePin"]={"routed",137.64231445347,124,124,true},
 ["1HordePin"]={"routed",137.64231623412,22,22,true},
 ["1AllianceQuest"]={"provider_missing",0,0,0,false},
 ["1HordeQuest"]={"routed",137.64231623412,22,22,true},
 ["2AlliancePin"]={"routed",135.01419680867,116,116,true},
 ["2HordePin"]={"routed",134.24966722511,114,114,true},
 ["2AllianceQuest"]={"provider_missing",0,0,0,false},
 ["2HordeQuest"]={"routed",134.24966722511,114,114,true},
 ["3AlliancePin"]={"provider_missing",0,0,0,false},
 ["3HordePin"]={"routed",243.30611984319,10,20,true},
 ["3AllianceQuest"]={"provider_missing",0,0,0,false},
 ["3HordeQuest"]={"routed",243.30611984319,10,20,true},
 ["4AlliancePin"]={"routed",100.75109253731,23,22,true},
 ["4HordePin"]={"routed",100.75109253731,23,22,true},
 ["4AllianceQuest"]={"routed",100.75109253731,23,22,true},
 ["4HordeQuest"]={"routed",100.75109253731,23,22,true},
 ["5AlliancePin"]={"routed",113.37426467662,26,26,true},
 ["5HordePin"]={"routed",113.37426467662,26,26,true},
 ["5AllianceQuest"]={"routed",113.37426467662,26,26,true},
 ["5HordeQuest"]={"routed",113.37426467662,26,26,true},
 ["15AlliancePin"]={"routed",52.989898507463,11,10,true},
 ["15HordePin"]={"routed",52.989898507463,11,10,true},
 ["15AllianceQuest"]={"routed",52.989898507463,11,10,true},
 ["15HordeQuest"]={"routed",52.989898507463,11,10,true},
 ["17AlliancePin"]={"offmesh",0,0,0,false},
 ["17HordePin"]={"routed",117.21841426025,104,104,true},
 ["17AllianceQuest"]={"arrival",0,0,0,false},
 ["17HordeQuest"]={"arrival",0,0,0,false},
 ["21AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["21HordePin"]={"routed",41.732473631841,9,8,true},
 ["21AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["21HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["23AlliancePin"]={"offmesh",0,0,0,false},
 ["23HordePin"]={"routed",98.68723480882,88,88,true},
 ["23AllianceQuest"]={"arrival",0,0,0,false},
 ["23HordeQuest"]={"arrival",0,0,0,false},
 ["28AlliancePin"]={"offmesh",0,0,0,false},
 ["28HordePin"]={"routed",90.547015342541,80,80,true},
 ["28AllianceQuest"]={"arrival",0,0,0,false},
 ["28HordeQuest"]={"arrival",0,0,0,false},
 ["52AlliancePin"]={"routed",64.756487458082,52,52,true},
 ["52HordePin"]={"routed",64.699831398763,50,50,true},
 ["52AllianceQuest"]={"provider_missing",0,0,0,false},
 ["52HordeQuest"]={"routed",64.699831398763,50,50,true},
 ["53AlliancePin"]={"provider_missing",0,0,0,false},
 ["53HordePin"]={"routed",75.088553042037,58,58,true},
 ["53AllianceQuest"]={"provider_missing",0,0,0,false},
 ["53HordeQuest"]={"routed",75.088553042037,58,58,true},
 ["54AlliancePin"]={"provider_missing",0,0,0,false},
 ["54HordePin"]={"routed",103.28317768402,78,78,true},
 ["54AllianceQuest"]={"provider_missing",0,0,0,false},
 ["54HordeQuest"]={"routed",103.28317768402,78,78,true},
 ["55AlliancePin"]={"provider_missing",0,0,0,false},
 ["55HordePin"]={"routed",114.51942975817,26,26,true},
 ["55AllianceQuest"]={"provider_missing",0,0,0,false},
 ["55HordeQuest"]={"routed",114.51942975817,26,26,true},
 ["56AlliancePin"]={"provider_missing",0,0,0,false},
 ["56HordePin"]={"routed",39.201477531197,30,30,true},
 ["56AllianceQuest"]={"provider_missing",0,0,0,false},
 ["56HordeQuest"]={"routed",39.201477531197,30,30,true},
 ["57AlliancePin"]={"provider_missing",0,0,0,false},
 ["57HordePin"]={"routed",51.962425047027,38,38,true},
 ["57AllianceQuest"]={"provider_missing",0,0,0,false},
 ["57HordeQuest"]={"routed",51.962425047027,38,38,true},
 ["58AlliancePin"]={"routed",22.514849751244,5,4,true},
 ["58HordePin"]={"routed",22.514849751244,5,4,true},
 ["58AllianceQuest"]={"arrival",0,0,0,false},
 ["58HordeQuest"]={"arrival",0,0,0,false},
 ["59AlliancePin"]={"provider_missing",0,0,0,false},
 ["59HordePin"]={"routed",321.73422109716,46,56,true},
 ["59AllianceQuest"]={"provider_missing",0,0,0,false},
 ["59HordeQuest"]={"routed",321.73422109716,46,56,true},
 ["60AlliancePin"]={"provider_missing",0,0,0,false},
 ["60HordePin"]={"routed",45.207515664388,42,42,true},
 ["60AllianceQuest"]={"provider_missing",0,0,0,false},
 ["60HordeQuest"]={"routed",45.207515664388,42,42,true},
 ["61AlliancePin"]={"routed",2842.8825472637,39,648,true},
 ["61HordePin"]={"routed",302.81900895522,47,62,true},
 ["61AllianceQuest"]={"routed",2842.8825472637,39,648,true},
 ["61HordeQuest"]={"routed",302.81900895522,47,62,true},
 ["62AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["62HordePin"]={"routed",41.732473631841,9,8,true},
 ["62AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["62HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["63AlliancePin"]={"routed",2825.59640199,41,642,true},
 ["63HordePin"]={"routed",261.08653532338,43,54,true},
 ["63AllianceQuest"]={"routed",2825.59640199,41,642,true},
 ["63HordeQuest"]={"routed",261.08653532338,43,54,true},
 ["67AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["67HordePin"]={"routed",46.395446766169,11,10,true},
 ["67AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["67HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["68AlliancePin"]={"offmesh",0,0,0,false},
 ["68HordePin"]={"routed",53.326668698396,44,44,true},
 ["68AllianceQuest"]={"routed",54.355645771144,13,12,false},
 ["68HordeQuest"]={"routed",54.355645771144,13,12,false},
 ["73AlliancePin"]={"routed",38.634197937616,32,32,true},
 ["73HordePin"]={"routed",38.461287752002,30,30,true},
 ["73AllianceQuest"]={"provider_missing",0,0,0,false},
 ["73HordeQuest"]={"routed",38.461287752002,30,30,true},
 ["74AlliancePin"]={"provider_missing",0,0,0,false},
 ["74HordePin"]={"routed",266.69903385204,12,26,true},
 ["74AllianceQuest"]={"provider_missing",0,0,0,false},
 ["74HordeQuest"]={"routed",266.69903385204,12,26,true},
 ["75AlliancePin"]={"routed",78.851329915226,68,68,true},
 ["75HordePin"]={"routed",78.165699533048,66,66,true},
 ["75AllianceQuest"]={"provider_missing",0,0,0,false},
 ["75HordeQuest"]={"routed",78.165699533048,66,66,true},
 ["76AlliancePin"]={"provider_missing",0,0,0,false},
 ["76HordePin"]={"routed",231.1080721694,10,24,true},
 ["76AllianceQuest"]={"provider_missing",0,0,0,false},
 ["76HordeQuest"]={"routed",231.1080721694,10,24,true},
 ["77AlliancePin"]={"routed",43.260369197592,42,42,true},
 ["77HordePin"]={"routed",41.729472885806,40,40,true},
 ["77AllianceQuest"]={"provider_missing",0,0,0,false},
 ["77HordeQuest"]={"routed",41.729472885806,40,40,true},
 ["78AlliancePin"]={"offmesh",0,0,0,false},
 ["78HordePin"]={"routed",215.93167602698,144,198,true},
 ["78AllianceQuest"]={"routed",92.790893532338,21,20,false},
 ["78HordeQuest"]={"routed",92.790893532338,21,20,false},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 local other={
 [813]={{type="item",itemID=4886,objectiveID=380953,numRequired=4,numFulfilled=4,finished=true}},
 [835]={{type="monster",npcID=3117,objectiveID=380644,numRequired=12,numFulfilled=12,finished=true},{type="monster",npcID=3118,objectiveID=380645,numRequired=8,numFulfilled=8,finished=true}},
 [837]={{type="monster",npcID=3111,objectiveID=380987,numRequired=4,numFulfilled=4,finished=true},{type="monster",npcID=3112,objectiveID=380988,numRequired=4,numFulfilled=4,finished=true},{type="monster",npcID=3113,objectiveID=380989,numRequired=4,numFulfilled=4,finished=true},{type="monster",npcID=3114,objectiveID=380990,numRequired=4,numFulfilled=4,finished=true}},
 [97282]={{type="item",itemID=277665,objectiveID=475722,numRequired=5,numFulfilled=5,finished=true}},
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
  local e=assert(expected[key..mode]);local yd=route and route.path and route.path.yards or 0
  assert(AT.worldStatus==e[1] and math.abs(yd-e[2])<1.e-5 and a==e[3] and b==e[4] and (not not hit)==e[5],key.." "..mode.." Durotar route")
 end
end
io.flush()
local scoped={[2]=true,[52]=true,[53]=true,[54]=true,[56]=true,[57]=true,[60]=true,[73]=true,[75]=true,[77]=true}
local checks=0
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 if scoped[key] then
  for _,state in ipairs({"normal","wrong-faction","wrong-build","indoors","instance","wrong-credit","wrong-counter","wrong-count","already-finished","not-held","missing-marker","wrong-coordinate","ready","duplicate"}) do
   side=state=="wrong-faction" and "Alliance" or "Horde"
   clientBuild=state=="wrong-build" and "71140" or "71139"
   indoors,instance=state=="indoors",state=="instance"
   onQuest,ready=state~="not-held",state=="ready"
   pinned,native=false,state~="missing-marker"
   tx=r[10]+(state=="wrong-coordinate" and 23 or 0)
   local who=state=="wrong-credit" and 1 or credit
   objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and who or nil,itemID=monster==0 and who or nil,
    objectiveID=state=="wrong-counter" and 100 or oid,numRequired=state=="wrong-count" and need+1 or need,
    numFulfilled=state=="already-finished" and need or 1,finished=state=="already-finished"}}
   if state=="duplicate" then objective[2]=objective[1] end
   AT.CancelQuestWalking();t=t+40;update()
   local p=AT.snapshot and AT.snapshot.path
   local proof=p and p.questSurveyPhase=="exact-objective-survey" and p.questSurveyItemQuest==id and p.questSurveyItemGoal==oid
   assert(not not proof==(state=="normal"),key.." "..state.." Durotar quest proof scope")
   checks=checks+1
  end
 end
end
assert(checks==140)
print("PASS Durotar: 28 restored both-map outcomes, 92 unchanged, 140 exact quest scope guards")
