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




m,world,tm,mapShown=2548,0,2548,2548
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,94614,468989,258574,8,1,-9031,-4356.4,11.938097953796387,-8994.8,-4346.6},
 {2,94614,468989,258574,8,1,-9031,-4356.4,11.938097953796387,-8980.7,-4340},
 {3,94614,468989,258574,8,1,-9031,-4356.4,11.938097953796387,-8970.2,-4360.6},
 {4,94614,468989,258574,8,1,-9031,-4356.4,11.938097953796387,-8940.3,-4376.8},
 {5,94614,468989,258574,8,1,-9027.1,-4341.3,12.717008590698242,-8980.7,-4340},
 {6,94614,468989,258574,8,1,-9027.1,-4341.3,12.717008590698242,-8970.2,-4360.6},
 {7,94614,468989,258574,8,1,-9027.1,-4341.3,12.717008590698242,-8940.3,-4376.8},
 {8,94614,468989,258574,8,1,-9026.1,-4354.2,12.25221061706543,-8980.7,-4340},
 {9,94614,468989,258574,8,1,-9026.1,-4354.2,12.25221061706543,-8970.2,-4360.6},
 {10,94614,468989,258574,8,1,-9026.1,-4354.2,12.25221061706543,-8940.3,-4376.8},
 {11,94614,468989,258574,8,1,-9022,-4371.6,13.084328651428223,-8994.8,-4346.6},
 {12,94614,468989,258574,8,1,-9022,-4371.6,13.084328651428223,-8980.7,-4340},
 {13,94614,468989,258574,8,1,-9022,-4371.6,13.084328651428223,-8970.2,-4360.6},
 {14,94614,468989,258574,8,1,-9022,-4371.6,13.084328651428223,-8940.3,-4376.8},
 {15,94614,468989,258574,8,1,-8994.8,-4346.6,12.981298446655273,-8940.3,-4376.8},
 {16,94614,468989,258574,8,1,-8980.7,-4340,13.83835220336914,-8940.3,-4376.8},
 {17,94614,468990,258573,8,1,-9034.2,-4371.6,11.851386070251465,-8998.5,-4360},
 {18,94614,468990,258573,8,1,-9034.2,-4371.6,11.851386070251465,-8956,-4371.1},
 {19,94614,468990,258573,8,1,-9034.2,-4371.6,11.851386070251465,-8954.5,-4351.5},
 {20,94614,468990,258573,8,1,-9030.9,-4379.5,12.057991981506348,-8998.5,-4360},
 {21,94614,468990,258573,8,1,-9030.9,-4379.5,12.057991981506348,-8956,-4371.1},
 {22,94614,468990,258573,8,1,-9030.9,-4379.5,12.057991981506348,-8954.5,-4351.5},
 {23,94614,468990,258573,8,1,-9025.8,-4349.3,12.900161743164062,-8956,-4371.1},
 {24,94614,468990,258573,8,1,-9025.8,-4349.3,12.900161743164062,-8954.5,-4351.5},
 {25,94614,468990,258573,8,1,-9022,-4371.6,13.084328651428223,-8956,-4371.1},
 {26,94614,468990,258573,8,1,-9022,-4371.6,13.084328651428223,-8954.5,-4351.5},
 {27,94614,468990,258573,8,1,-8998.5,-4360,13.07557201385498,-8956,-4371.1},
 {28,94614,468990,258573,8,1,-8998.5,-4360,13.07557201385498,-8954.5,-4351.5},
 {30,94678,469074,255770,8,1,-8617.7,-2922.8,192.70372009277344,-8548.1,-2939.2},
 {31,94678,469074,255770,8,1,-8617.7,-2922.8,192.70372009277344,-8533.9,-2990},
 {34,94678,469074,255770,8,1,-8548.1,-2939.2,195.84010314941406,-8533.9,-2990},
 {37,94678,469075,255772,8,1,-8632,-2924.8,190.01663208007812,-8630.1,-2997.7},
 {39,94678,469075,255772,8,1,-8632,-2924.8,190.01663208007812,-8536.5,-2983.2},
 {40,94678,469075,255772,8,1,-8632,-2924.8,190.01663208007812,-8534.2,-2988.9},
 {43,94678,469075,255772,8,1,-8630.1,-2997.7,189.28810119628906,-8536.5,-2983.2},
 {44,94678,469075,255772,8,1,-8630.1,-2997.7,189.28810119628906,-8534.2,-2988.9},
 {49,94678,469075,255772,8,1,-8539.4,-3418.5,169.1419219970703,-8369.6,-3303.8},
 {56,94678,469076,255769,6,1,-8545.9,-2967.3,194.42288208007812,-8512.9,-3043.7},
 {64,94877,469290,256952,8,1,-8161.8,-4114,22.566308975219727,-8141.5,-4033.8},
 {66,94877,469290,256952,8,1,-8161.8,-4114,22.566308975219727,-8094.5,-4047.2},
 {68,94877,469290,256952,8,1,-8161.8,-4114,22.566308975219727,-8085.4,-4136.6},
 {70,94877,469290,256952,8,1,-8141.5,-4033.8,20.491212844848633,-8094.5,-4047.2},
 {72,94877,469290,256952,8,1,-8141.5,-4033.8,20.491212844848633,-8085.4,-4136.6},
 {77,94877,469290,256952,8,1,-8094.5,-4047.2,20.044658660888672,-8085.4,-4136.6},
 {103,94877,469292,256798,8,1,-8138.7,-4028,21.288061141967773,-8087.3,-4137.7},
 {104,94877,469292,256798,8,1,-8138.7,-4028,21.288061141967773,-8022,-4181.9},
 {108,94877,469292,256798,8,1,-8087.3,-4137.7,24.39983367919922,-8022,-4181.9},
}
local expected={
 ["1AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["1HordePin"]={"routed",43.098220895522,11,10,true},
 ["1AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["1HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["2AlliancePin"]={"routed",54.355645771144,13,12,true},
 ["2HordePin"]={"routed",54.355645771144,13,12,true},
 ["2AllianceQuest"]={"routed",54.355645771144,13,12,true},
 ["2HordeQuest"]={"routed",54.355645771144,13,12,true},
 ["3AlliancePin"]={"routed",63.681592039801,17,16,true},
 ["3HordePin"]={"routed",63.681592039801,17,16,true},
 ["3AllianceQuest"]={"routed",63.681592039801,17,16,true},
 ["3HordeQuest"]={"routed",63.681592039801,17,16,true},
 ["4AlliancePin"]={"routed",94.15664079602,23,22,true},
 ["4HordePin"]={"routed",94.15664079602,23,22,true},
 ["4AllianceQuest"]={"routed",94.15664079602,23,22,true},
 ["4HordeQuest"]={"routed",94.15664079602,23,22,true},
 ["5AlliancePin"]={"routed",47.761194029851,13,12,true},
 ["5HordePin"]={"routed",47.761194029851,13,12,true},
 ["5AllianceQuest"]={"routed",47.761194029851,13,12,true},
 ["5HordeQuest"]={"routed",47.761194029851,13,12,true},
 ["6AlliancePin"]={"routed",70.276043781095,17,16,true},
 ["6HordePin"]={"routed",70.276043781095,17,16,true},
 ["6AllianceQuest"]={"routed",70.276043781095,17,16,true},
 ["6HordeQuest"]={"routed",70.276043781095,17,16,true},
 ["7AlliancePin"]={"routed",100.75109253731,23,22,true},
 ["7HordePin"]={"routed",100.75109253731,23,22,true},
 ["7AllianceQuest"]={"routed",100.75109253731,23,22,true},
 ["7HordeQuest"]={"routed",100.75109253731,23,22,true},
 ["8AlliancePin"]={"routed",43.098220895522,11,10,true},
 ["8HordePin"]={"routed",43.098220895522,11,10,true},
 ["8AllianceQuest"]={"routed",43.098220895522,11,10,true},
 ["8HordeQuest"]={"routed",43.098220895522,11,10,true},
 ["9AlliancePin"]={"routed",59.018618905473,15,14,true},
 ["9HordePin"]={"routed",59.018618905473,15,14,true},
 ["9AllianceQuest"]={"routed",59.018618905473,15,14,true},
 ["9HordeQuest"]={"routed",59.018618905473,15,14,true},
 ["10AlliancePin"]={"routed",89.493667661692,21,20,true},
 ["10HordePin"]={"routed",89.493667661692,21,20,true},
 ["10AllianceQuest"]={"routed",89.493667661692,21,20,true},
 ["10HordeQuest"]={"routed",89.493667661692,21,20,true},
 ["11AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["11HordePin"]={"routed",41.732473631841,9,8,true},
 ["11AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["11HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["12AlliancePin"]={"routed",52.989898507463,11,10,true},
 ["12HordePin"]={"routed",52.989898507463,11,10,true},
 ["12AllianceQuest"]={"routed",52.989898507463,11,10,true},
 ["12HordeQuest"]={"routed",52.989898507463,11,10,true},
 ["13AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["13HordePin"]={"routed",62.315844776119,15,14,true},
 ["13AllianceQuest"]={"routed",62.315844776119,15,14,true},
 ["13HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["14AlliancePin"]={"routed",79.601990049751,21,20,true},
 ["14HordePin"]={"routed",79.601990049751,21,20,true},
 ["14AllianceQuest"]={"routed",79.601990049751,21,20,true},
 ["14HordeQuest"]={"routed",79.601990049751,21,20,true},
 ["15AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["15HordePin"]={"routed",57.652871641791,13,12,true},
 ["15AllianceQuest"]={"routed",57.652871641791,13,12,true},
 ["15HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["16AlliancePin"]={"routed",52.989898507463,11,10,true},
 ["16HordePin"]={"routed",52.989898507463,11,10,true},
 ["16AllianceQuest"]={"routed",52.989898507463,11,10,true},
 ["16HordeQuest"]={"routed",52.989898507463,11,10,true},
 ["17AlliancePin"]={"routed",38.435247761194,9,8,true},
 ["17HordePin"]={"routed",38.435247761194,9,8,true},
 ["17AllianceQuest"]={"routed",38.435247761194,9,8,true},
 ["17HordeQuest"]={"routed",38.435247761194,9,8,true},
 ["18AlliancePin"]={"routed",71.641791044776,19,18,true},
 ["18HordePin"]={"routed",71.641791044776,19,18,true},
 ["18AllianceQuest"]={"routed",71.641791044776,19,18,true},
 ["18HordeQuest"]={"routed",71.641791044776,19,18,true},
 ["19AlliancePin"]={"routed",89.493667661692,21,20,true},
 ["19HordePin"]={"routed",89.493667661692,21,20,true},
 ["19AllianceQuest"]={"routed",89.493667661692,21,20,true},
 ["19HordeQuest"]={"routed",89.493667661692,21,20,true},
 ["20AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["20HordePin"]={"routed",41.732473631841,9,8,true},
 ["20AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["20HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["21AlliancePin"]={"routed",74.939016915423,19,18,true},
 ["21HordePin"]={"routed",74.939016915423,19,18,true},
 ["21AllianceQuest"]={"routed",74.939016915423,19,18,true},
 ["21HordeQuest"]={"routed",74.939016915423,19,18,true},
 ["22AlliancePin"]={"routed",92.790893532338,21,20,true},
 ["22HordePin"]={"routed",92.790893532338,21,20,true},
 ["22AllianceQuest"]={"routed",92.790893532338,21,20,true},
 ["22HordeQuest"]={"routed",92.790893532338,21,20,true},
 ["23AlliancePin"]={"routed",73.573269651741,17,16,true},
 ["23HordePin"]={"routed",73.573269651741,17,16,true},
 ["23AllianceQuest"]={"routed",73.573269651741,17,16,true},
 ["23HordeQuest"]={"routed",73.573269651741,17,16,true},
 ["24AlliancePin"]={"routed",71.641791044776,19,18,true},
 ["24HordePin"]={"routed",71.641791044776,19,18,true},
 ["24AllianceQuest"]={"routed",71.641791044776,19,18,true},
 ["24HordeQuest"]={"routed",71.641791044776,19,18,true},
 ["25AlliancePin"]={"routed",63.681592039801,17,16,true},
 ["25HordePin"]={"routed",63.681592039801,17,16,true},
 ["25AllianceQuest"]={"routed",63.681592039801,17,16,true},
 ["25HordeQuest"]={"routed",63.681592039801,17,16,true},
 ["26AlliancePin"]={"routed",81.533468656716,19,18,true},
 ["26HordePin"]={"routed",81.533468656716,19,18,true},
 ["26AllianceQuest"]={"routed",81.533468656716,19,18,true},
 ["26HordeQuest"]={"routed",81.533468656716,19,18,true},
 ["27AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["27HordePin"]={"routed",46.395446766169,11,10,true},
 ["27AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["27HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["28AlliancePin"]={"routed",51.058419900498,13,12,true},
 ["28HordePin"]={"routed",51.058419900498,13,12,true},
 ["28AllianceQuest"]={"routed",51.058419900498,13,12,true},
 ["28HordeQuest"]={"routed",51.058419900498,13,12,true},
 ["30AlliancePin"]={"routed",80.895334741774,68,68,true},
 ["30HordePin"]={"provider_missing",0,0,0,false},
 ["30AllianceQuest"]={"routed",80.895334741774,68,68,true},
 ["30HordeQuest"]={"provider_missing",0,0,0,false},
 ["31AlliancePin"]={"routed",129.17623924259,30,30,true},
 ["31HordePin"]={"provider_missing",0,0,0,false},
 ["31AllianceQuest"]={"routed",129.17623924259,30,30,true},
 ["31HordeQuest"]={"provider_missing",0,0,0,false},
 ["34AlliancePin"]={"routed",51.058419900498,13,12,true},
 ["34HordePin"]={"routed",51.058419900498,13,12,true},
 ["34AllianceQuest"]={"routed",51.058419900498,13,12,true},
 ["34HordeQuest"]={"routed",51.058419900498,13,12,true},
 ["37AlliancePin"]={"routed",78.23624278607,19,18,true},
 ["37HordePin"]={"routed",78.23624278607,19,18,true},
 ["37AllianceQuest"]={"routed",78.23624278607,19,18,true},
 ["37HordeQuest"]={"routed",78.23624278607,19,18,true},
 ["39AlliancePin"]={"routed",133.1576199005,27,26,true},
 ["39HordePin"]={"routed",133.1576199005,27,26,true},
 ["39AllianceQuest"]={"arrival",0,0,0,false},
 ["39HordeQuest"]={"arrival",0,0,0,false},
 ["40AlliancePin"]={"routed",133.1576199005,27,26,true},
 ["40HordePin"]={"routed",133.1576199005,27,26,true},
 ["40AllianceQuest"]={"routed",133.1576199005,27,26,true},
 ["40HordeQuest"]={"routed",133.1576199005,27,26,true},
 ["43AlliancePin"]={"routed",116.67149054726,27,26,true},
 ["43HordePin"]={"routed",116.67149054726,27,26,true},
 ["43AllianceQuest"]={"arrival",0,0,0,false},
 ["43HordeQuest"]={"arrival",0,0,0,false},
 ["44AlliancePin"]={"routed",116.67149054726,27,26,true},
 ["44HordePin"]={"routed",116.67149054726,27,26,true},
 ["44AllianceQuest"]={"routed",116.67149054726,27,26,true},
 ["44HordeQuest"]={"routed",116.67149054726,27,26,true},
 ["49AlliancePin"]={"routed",217.87665387493,142,164,true},
 ["49HordePin"]={"routed",218.08133330272,144,166,true},
 ["49AllianceQuest"]={"routed",217.87665387493,142,164,true},
 ["49HordeQuest"]={"provider_missing",0,0,0,false},
 ["56AlliancePin"]={"routed",92.790893532338,21,20,true},
 ["56HordePin"]={"routed",92.790893532338,21,20,true},
 ["56AllianceQuest"]={"routed",92.790893532338,21,20,true},
 ["56HordeQuest"]={"routed",92.790893532338,21,20,true},
 ["64AlliancePin"]={"routed",89.493667661692,21,20,true},
 ["64HordePin"]={"routed",89.493667661692,21,20,true},
 ["64AllianceQuest"]={"routed",89.493667661692,21,20,true},
 ["64HordeQuest"]={"routed",89.493667661692,21,20,true},
 ["66AlliancePin"]={"routed",86.762173134328,17,16,true},
 ["66HordePin"]={"routed",86.762173134328,17,16,true},
 ["66AllianceQuest"]={"arrival",0,0,0,false},
 ["66HordeQuest"]={"arrival",0,0,0,false},
 ["68AlliancePin"]={"routed",89.493667661692,21,20,true},
 ["68HordePin"]={"routed",89.493667661692,21,20,true},
 ["68AllianceQuest"]={"routed",89.493667661692,21,20,true},
 ["68HordeQuest"]={"routed",89.493667661692,21,20,true},
 ["70AlliancePin"]={"routed",49.692672636816,11,10,true},
 ["70HordePin"]={"routed",49.692672636816,11,10,true},
 ["70AllianceQuest"]={"routed",89.493667661692,21,20,false},
 ["70HordeQuest"]={"routed",89.493667661692,21,20,false},
 ["72AlliancePin"]={"routed",131.22614129353,29,28,true},
 ["72HordePin"]={"routed",131.22614129353,29,28,true},
 ["72AllianceQuest"]={"routed",131.22614129353,29,28,true},
 ["72HordeQuest"]={"routed",131.22614129353,29,28,true},
 ["77AlliancePin"]={"routed",106.20755528755,90,90,true},
 ["77HordePin"]={"provider_missing",0,0,0,false},
 ["77AllianceQuest"]={"routed",106.20755528755,90,90,true},
 ["77HordeQuest"]={"provider_missing",0,0,0,false},
 ["103AlliancePin"]={"routed",131.22614129353,29,28,true},
 ["103HordePin"]={"routed",131.22614129353,29,28,true},
 ["103AllianceQuest"]={"routed",131.22614129353,29,28,true},
 ["103HordeQuest"]={"routed",131.22614129353,29,28,true},
 ["104AlliancePin"]={"routed",205.36514228856,41,40,true},
 ["104HordePin"]={"routed",205.36514228856,41,40,true},
 ["104AllianceQuest"]={"routed",205.36514228856,41,40,true},
 ["104HordeQuest"]={"routed",205.36514228856,41,40,true},
 ["108AlliancePin"]={"routed",102.116839801,25,24,true},
 ["108HordePin"]={"routed",102.116839801,25,24,true},
 ["108AllianceQuest"]={"routed",102.116839801,25,24,true},
 ["108HordeQuest"]={"routed",102.116839801,25,24,true},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 local other={
 [94614]={{type="monster",npcID=258574,objectiveID=468989,numRequired=8,numFulfilled=8,finished=true},{type="monster",npcID=258573,objectiveID=468990,numRequired=8,numFulfilled=8,finished=true}},
 [94678]={{type="monster",npcID=255770,objectiveID=469074,numRequired=8,numFulfilled=8,finished=true},{type="monster",npcID=255772,objectiveID=469075,numRequired=8,numFulfilled=8,finished=true},{type="monster",npcID=255769,objectiveID=469076,numRequired=6,numFulfilled=6,finished=true}},
 [94877]={{type="monster",npcID=256952,objectiveID=469290,numRequired=8,numFulfilled=8,finished=true},{type="monster",npcID=254560,objectiveID=469291,numRequired=8,numFulfilled=8,finished=true},{type="monster",npcID=256798,objectiveID=469292,numRequired=8,numFulfilled=8,finished=true}},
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
  assert(AT.worldStatus==e[1] and math.abs(yd-e[2])<1.e-5 and a==e[3] and b==e[4] and (not not hit)==e[5],key.." "..mode.." Riverglades route")
 end
end
io.flush()
local scoped={[30]=true,[49]=true,[77]=true}
local checks=0
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 if scoped[key] then
  for _,state in ipairs({"normal","wrong-faction","wrong-build","indoors","instance","wrong-credit","wrong-counter","wrong-count","already-finished","not-held","missing-marker","wrong-coordinate","ready","duplicate"}) do
   side=state=="wrong-faction" and "Horde" or "Alliance"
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
   assert(not not proof==(state=="normal"),key.." "..state.." Riverglades proof scope")
   checks=checks+1
  end
 end
end
assert(checks==42)
print("PASS Riverglades: six restored both-map outcomes, 182 unchanged, 42 exact quest scope guards")
