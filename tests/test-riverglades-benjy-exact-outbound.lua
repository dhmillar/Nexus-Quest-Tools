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

local examples={{1,-8830.9,-4552.8,27.970129013061523,-9031,-4356.4,11.938097953796387,false,1},{2,-8826.4,-4556,28.151578903198242,-9031,-4356.4,11.938097953796387,false,1},{3,-9031,-4356.4,11.938097953796387,-8830.879825,-4552.861015625,27.970129013061523,true,0},{4,-8830.9,-4552.8,27.970129013061523,-9027.1,-4341.3,12.717008590698242,false,1},{5,-8826.4,-4556,28.151578903198242,-9027.1,-4341.3,12.717008590698242,false,1},{6,-9027.1,-4341.3,12.717008590698242,-8830.879825,-4552.861015625,27.970129013061523,true,0},{7,-8830.9,-4552.8,27.970129013061523,-9026.1,-4354.2,12.25221061706543,false,1},{8,-8826.4,-4556,28.151578903198242,-9026.1,-4354.2,12.25221061706543,false,1},{9,-9026.1,-4354.2,12.25221061706543,-8830.879825,-4552.861015625,27.970129013061523,true,0},{10,-8830.9,-4552.8,27.970129013061523,-9022,-4371.6,13.084328651428223,false,1},{11,-8826.4,-4556,28.151578903198242,-9022,-4371.6,13.084328651428223,false,1},{12,-9022,-4371.6,13.084328651428223,-8830.879825,-4552.861015625,27.970129013061523,true,0},{13,-8830.9,-4552.8,27.970129013061523,-8994.8,-4346.6,12.981298446655273,false,1},{14,-8826.4,-4556,28.151578903198242,-8994.8,-4346.6,12.981298446655273,false,1},{15,-8994.8,-4346.6,12.981298446655273,-8830.879825,-4552.861015625,27.970129013061523,true,0},{16,-8830.9,-4552.8,27.970129013061523,-8980.7,-4340,13.83835220336914,false,1},{17,-8826.4,-4556,28.151578903198242,-8980.7,-4340,13.83835220336914,false,1},{18,-8980.7,-4340,13.83835220336914,-8830.879825,-4552.861015625,27.970129013061523,true,0},{19,-8830.9,-4552.8,27.970129013061523,-8970.2,-4360.6,12.566071510314941,false,1},{20,-8826.4,-4556,28.151578903198242,-8970.2,-4360.6,12.566071510314941,false,1},{21,-8970.2,-4360.6,12.566071510314941,-8830.879825,-4552.861015625,27.970129013061523,true,0},{22,-8830.9,-4552.8,27.970129013061523,-8940.3,-4376.8,12.523453712463379,false,1},{23,-8826.4,-4556,28.151578903198242,-8940.3,-4376.8,12.523453712463379,false,1},{24,-8940.3,-4376.8,12.523453712463379,-8830.879825,-4552.861015625,27.970129013061523,true,0},{25,-8830.9,-4552.8,27.970129013061523,-9034.2,-4371.6,11.851386070251465,false,2},{26,-8826.4,-4556,28.151578903198242,-9034.2,-4371.6,11.851386070251465,false,2},{27,-9034.2,-4371.6,11.851386070251465,-8830.879825,-4552.861015625,27.970129013061523,true,0},{28,-8830.9,-4552.8,27.970129013061523,-9030.9,-4379.5,12.057991981506348,false,2},{29,-8826.4,-4556,28.151578903198242,-9030.9,-4379.5,12.057991981506348,false,2},{30,-9030.9,-4379.5,12.057991981506348,-8830.879825,-4552.861015625,27.970129013061523,true,0},{31,-8830.9,-4552.8,27.970129013061523,-9025.8,-4349.3,12.900161743164062,false,2},{32,-8826.4,-4556,28.151578903198242,-9025.8,-4349.3,12.900161743164062,false,2},{33,-9025.8,-4349.3,12.900161743164062,-8830.879825,-4552.861015625,27.970129013061523,true,0},{34,-8830.9,-4552.8,27.970129013061523,-9022,-4371.6,13.084328651428223,false,2},{35,-8826.4,-4556,28.151578903198242,-9022,-4371.6,13.084328651428223,false,2},{36,-9022,-4371.6,13.084328651428223,-8830.879825,-4552.861015625,27.970129013061523,true,0},{37,-8830.9,-4552.8,27.970129013061523,-8998.5,-4360,13.07557201385498,false,2},{38,-8826.4,-4556,28.151578903198242,-8998.5,-4360,13.07557201385498,false,2},{39,-8998.5,-4360,13.07557201385498,-8830.879825,-4552.861015625,27.970129013061523,true,0},{40,-8830.9,-4552.8,27.970129013061523,-8956,-4371.1,12.658267974853516,false,2},{41,-8826.4,-4556,28.151578903198242,-8956,-4371.1,12.658267974853516,false,2},{42,-8956,-4371.1,12.658267974853516,-8830.879825,-4552.861015625,27.970129013061523,true,0},{43,-8830.9,-4552.8,27.970129013061523,-8954.5,-4351.5,12.488900184631348,false,2},{44,-8826.4,-4556,28.151578903198242,-8954.5,-4351.5,12.488900184631348,false,2},{45,-8954.5,-4351.5,12.488900184631348,-8830.879825,-4552.861015625,27.970129013061523,true,0}}

local expected={["1:Alliance:1"]={278.1383960199,39,50,true},["1:Alliance:2"]={294.30975733094,18,24,true},["1:Alliance:3"]={278.1383960199,39,50,true},["1:Alliance:4"]={289.39582089552,39,52,true},["1:Alliance:5"]={310.14837797276,16,22,true},["1:Alliance:6"]={289.39582089552,39,52,true},["1:Alliance:7"]={278.1383960199,39,50,true},["1:Alliance:8"]={294.48482639246,20,26,true},["1:Alliance:9"]={278.1383960199,41,50,true},["1:Alliance:10"]={263.58374527363,39,48,true},["1:Alliance:11"]={275.3843255864,18,24,true},["1:Alliance:12"]={263.58374527363,39,48,true},["1:Alliance:13"]={264.94949253731,39,50,true},["1:Alliance:14"]={289.13909589848,22,34,true},["1:Alliance:15"]={264.94949253731,39,50,true},["1:Alliance:16"]={269.61246567164,39,52,true},["1:Alliance:17"]={289.86856011871,18,26,true},["1:Alliance:18"]={269.61246567164,39,52,true},["1:Alliance:19"]={247.0976159204,39,48,true},["1:Alliance:20"]={264.87580489363,18,20,true},["1:Alliance:21"]={247.0976159204,39,48,true},["1:Alliance:22"]={225.94851343284,41,46,true},["1:Alliance:23"]={251.38737618821,18,30,true},["1:Alliance:24"]={225.94851343284,41,46,true},["1:Alliance:25"]={271.54394427861,39,50,true},["1:Alliance:26"]={286.68782016929,14,20,true},["1:Alliance:27"]={271.54394427861,39,50,true},["1:Alliance:28"]={268.24671840796,39,50,true},["1:Alliance:29"]={279.73343132785,14,22,true},["1:Alliance:30"]={268.24671840796,39,50,true},["1:Alliance:31"]={278.1383960199,39,50,true},["1:Alliance:32"]={300.14331129159,20,30,true},["1:Alliance:33"]={278.1383960199,39,50,true},["1:Alliance:34"]={263.58374527363,39,48,true},["1:Alliance:35"]={275.3843255864,18,24,true},["1:Alliance:36"]={263.58374527363,39,48,true},["1:Alliance:37"]={260.28651940299,39,48,true},["1:Alliance:38"]={278.86489674901,16,28,true},["1:Alliance:39"]={260.28651940299,39,48,true},["1:Alliance:40"]={232.54296517413,41,46,true},["1:Alliance:41"]={256.69981346834,18,30,true},["1:Alliance:42"]={232.54296517413,41,46,true},["1:Alliance:43"]={253.12633631841,41,52,true},["1:Alliance:44"]={277.26895886525,18,30,true},["1:Alliance:45"]={253.12633631841,41,52,true},["2:Alliance:1"]={278.1383960199,39,50,true},["2:Alliance:2"]={294.30975733094,18,24,true},["2:Alliance:3"]={278.1383960199,39,50,true},["2:Alliance:4"]={289.39582089552,39,52,true},["2:Alliance:5"]={310.14837797276,16,22,true},["2:Alliance:6"]={289.39582089552,39,52,true},["2:Alliance:7"]={278.1383960199,39,50,true},["2:Alliance:8"]={294.48482639246,20,26,true},["2:Alliance:9"]={278.1383960199,41,50,true},["2:Alliance:10"]={263.58374527363,39,48,true},["2:Alliance:11"]={275.3843255864,18,24,true},["2:Alliance:12"]={263.58374527363,39,48,true},["2:Alliance:13"]={264.94949253731,39,50,true},["2:Alliance:14"]={289.13909589848,22,34,true},["2:Alliance:15"]={264.94949253731,39,50,true},["2:Alliance:16"]={269.61246567164,39,52,true},["2:Alliance:17"]={289.86856011871,18,26,true},["2:Alliance:18"]={269.61246567164,39,52,true},["2:Alliance:19"]={247.0976159204,39,48,true},["2:Alliance:20"]={264.87580489363,18,20,true},["2:Alliance:21"]={247.0976159204,39,48,true},["2:Alliance:22"]={225.94851343284,41,46,true},["2:Alliance:23"]={251.38737618821,18,30,true},["2:Alliance:24"]={225.94851343284,41,46,true},["2:Alliance:25"]={271.54394427861,39,50,true},["2:Alliance:26"]={286.68782016929,14,20,true},["2:Alliance:27"]={271.54394427861,39,50,true},["2:Alliance:28"]={268.24671840796,39,50,true},["2:Alliance:29"]={279.73343132785,14,22,true},["2:Alliance:30"]={268.24671840796,39,50,true},["2:Alliance:31"]={278.1383960199,39,50,true},["2:Alliance:32"]={300.14331129159,20,30,true},["2:Alliance:33"]={278.1383960199,39,50,true},["2:Alliance:34"]={263.58374527363,39,48,true},["2:Alliance:35"]={275.3843255864,18,24,true},["2:Alliance:36"]={263.58374527363,39,48,true},["2:Alliance:37"]={260.28651940299,39,48,true},["2:Alliance:38"]={278.86489674901,16,28,true},["2:Alliance:39"]={260.28651940299,39,48,true},["2:Alliance:40"]={232.54296517413,41,46,true},["2:Alliance:41"]={256.69981346834,18,30,true},["2:Alliance:42"]={232.54296517413,41,46,true},["2:Alliance:43"]={253.12633631841,41,52,true},["2:Alliance:44"]={277.26895886525,18,30,true},["2:Alliance:45"]={253.12633631841,41,52,true}}
local changed={[2]=true,[5]=true,[8]=true,[11]=true,[14]=true,[17]=true,[20]=true,[23]=true,[26]=true,[29]=true,[32]=true,[35]=true,[38]=true,[41]=true,[44]=true}

id,m,world,tm,mapShown=94614,2548,0,2548,2548
local function sample()
 AT.CancelQuestWalking();t=t+40;update()
 local p=AT.snapshot and AT.snapshot.path
 local a,b=painted()
 return p and p.yards,a,b,AT.worldStatus,AT.snapshot and AT.snapshot.selected
end
local function stable(q,check)
 local A,B,C,D=sample()
 local tail={}
 for _=1,15 do table.insert(tail,table.remove(q.legs)) end
 local a,b,c,d=sample()
 for j=15,1,-1 do table.insert(q.legs,tail[j]) end
 assert(A==a and B==b and C==c and D==d,check)
end
for _,mode in ipairs({2,1}) do
 if mode==2 then
  C_Map.HasUserWaypoint=function() return true end
  C_Map.GetUserWaypoint=function() return {uiMapID=2548,position=onMap(2548,tx,ty)} end
 else C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil end
 for _,s in ipairs({"Alliance"}) do
  side=s
  for _,row in ipairs(examples) do
   local n,a,b,c,d,e,f,turn,idx=unpack(row)
   x,y,z,tx,ty=a,b,c,d,e; ready=turn
   objective={{type="monster",creatureID=258574,objectiveID=468989,numRequired=8,finished=turn or idx~=1},{type="monster",creatureID=258573,objectiveID=468990,numRequired=8,finished=turn or idx~=2}}
   for _,poi in ipairs(turn and {true,false} or {true}) do
    native=poi
    if mode==1 and turn then local p=C_QuestLog.GetQuestsOnMap(2548)[1]; if poi then assert(p and p.questID==94614 and p.uiMapID==2548 and p.inProgress==false) else assert(not p) end end
    if mode==2 then assert(AT.GetWalkingNavigationID()==-1) end
    local Y,M,W,st,goal=sample()
    local nx,ny=norm(2548,d,e)
    local E=assert(expected[mode..":"..s..":"..n])
    assert(Y and M>0 and W>0 and math.abs(Y-E[1])<.01 and M==E[2] and W==E[3] and st=="routed" and goal and ((goal.map==2548 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7)==E[4]), "Benjy exact native pin or unchanged quest must route in both maps: "..mode..":"..s..":"..n)
    if mode==2 and poi and changed[n] then
     local list=s=="Alliance" and AT.NQTDB.NativeSurveyLegs or AT.NQTDB.HordeNativeSurveyLegs
     local q=assert(list[2548])
     for i=1,9 do
      clientBuild=i==1 and "71140" or "71139"; indoors=i==2; instance=i==3; z=c+(i==4 and 25 or 0); m=i==5 and 1415 or 2548; ty=e+(i==6 and 8 or 0); side=i==7 and "Unknown" or i==8 and "Horde" or s; if i==9 then m=2482 end
      stable(q,"Benjy pins changed unsupported build/chart/floor/nearby pin/invalid faction")
     end
     clientBuild="71139";indoors=false;instance=false;z=c;m=2548;ty=e;side=s
    end
   end
  end
 end
end
print("Benjy: 15 exact 2548 Alliance objectives and native pins, 30 older directions unchanged, 135 scope guards")
