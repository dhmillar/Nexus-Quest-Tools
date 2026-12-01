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
 GetQuestsOnMap=function()return {}end,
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

local examples={{1,-2654.7,-2443.7,79.86471557617188,-2933.2,-2934.2,33.076942443847656,false,1},{2,-2654.7908789062,-2443.644781427001,79.86471557617188,-2933.2,-2934.2,33.076942443847656,false,1},{3,-2933.2,-2934.2,33.076942443847656,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{4,-2654.7,-2443.7,79.86471557617188,-2917.1,-2923.6,34.335731506347656,false,1},{5,-2654.7908789062,-2443.644781427001,79.86471557617188,-2917.1,-2923.6,34.335731506347656,false,1},{6,-2917.1,-2923.6,34.335731506347656,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{10,-2654.7,-2443.7,79.86471557617188,-2619.6,-2450.6,81.49796295166016,false,1},{11,-2654.7908789062,-2443.644781427001,79.86471557617188,-2619.6,-2450.6,81.49796295166016,false,1},{12,-2619.6,-2450.6,81.49796295166016,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{13,-2654.7,-2443.7,79.86471557617188,-2618.9,-2377.9,83.0960922241211,false,1},{14,-2654.7908789062,-2443.644781427001,79.86471557617188,-2618.9,-2377.9,83.0960922241211,false,1},{15,-2618.9,-2377.9,83.0960922241211,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{22,-2654.7,-2443.7,79.86471557617188,-2603.8,-2432.1,80.5385513305664,false,1},{23,-2654.7908789062,-2443.644781427001,79.86471557617188,-2603.8,-2432.1,80.5385513305664,false,1},{24,-2603.8,-2432.1,80.5385513305664,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{25,-2654.7,-2443.7,79.86471557617188,-2602.9,-2313.1,90.95191192626953,false,1},{26,-2654.7908789062,-2443.644781427001,79.86471557617188,-2602.9,-2313.1,90.95191192626953,false,1},{27,-2602.9,-2313.1,90.95191192626953,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{28,-2654.7,-2443.7,79.86471557617188,-2597.7,-2390.6,80.21351623535156,false,1},{29,-2654.7908789062,-2443.644781427001,79.86471557617188,-2597.7,-2390.6,80.21351623535156,false,1},{30,-2597.7,-2390.6,80.21351623535156,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{31,-2654.7,-2443.7,79.86471557617188,-2596.6,-2380.5,79.7843246459961,false,1},{32,-2654.7908789062,-2443.644781427001,79.86471557617188,-2596.6,-2380.5,79.7843246459961,false,1},{33,-2596.6,-2380.5,79.7843246459961,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{39,-2625.5,-2313.4,79.9289779663086,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{40,-2654.7,-2443.7,79.86471557617188,-2622.6,-2317.7,79.7110366821289,false,2},{41,-2654.7908789062,-2443.644781427001,79.86471557617188,-2622.6,-2317.7,79.7110366821289,false,2},{42,-2622.6,-2317.7,79.7110366821289,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{52,-2654.7,-2443.7,79.86471557617188,-2607.7,-2364.4,81.14689636230469,false,3},{53,-2654.7908789062,-2443.644781427001,79.86471557617188,-2607.7,-2364.4,81.14689636230469,false,3},{54,-2607.7,-2364.4,81.14689636230469,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0},{61,-2654.7,-2443.7,79.86471557617188,-2620.7,-2320.5,79.7110366821289,false,4},{62,-2654.7908789062,-2443.644781427001,79.86471557617188,-2620.7,-2320.5,79.7110366821289,false,4},{63,-2620.7,-2320.5,79.7110366821289,-2654.7908789062,-2443.644781427001,79.86471557617188,true,0}}

local expected={["1:Alliance:1"]={642.75024653015,58,148},["1:Alliance:2"]={642.66116525915,58,148},["1:Alliance:3"]={626.22138905473,39,130},["1:Alliance:4"]={628.19559578388,58,146},["1:Alliance:5"]={628.10651451288,58,146},["1:Alliance:6"]={611.66673830846,39,128},["1:Alliance:10"]={43.706680360997,24,24},["1:Alliance:11"]={43.617599089998,24,24},["1:Alliance:12"]={27.177822885572,7,6},["1:Alliance:13"]={99.993804739106,34,34},["1:Alliance:14"]={99.904723468107,34,34},["1:Alliance:15"]={83.464947263682,17,16},["1:Alliance:22"]={59.627078370947,28,28},["1:Alliance:23"]={59.537997099948,28,28},["1:Alliance:24"]={43.098220895522,11,10},["1:Alliance:25"]={157.23187681107,34,34},["1:Alliance:26"]={157.14279578162,34,34},["1:Alliance:27"]={157.14279578161,30,30},["1:Alliance:28"]={84.073406729156,30,30},["1:Alliance:29"]={83.984325458157,30,30},["1:Alliance:30"]={67.544549253731,13,12},["1:Alliance:31"]={92.033605734131,32,32},["1:Alliance:32"]={91.944524463132,32,32},["1:Alliance:33"]={75.504748258706,15,14},["1:Alliance:39"]={161.5217300954,42,42},["1:Alliance:40"]={147.75499876896,46,46},["1:Alliance:41"]={147.66591749796,46,46},["1:Alliance:42"]={149.35532732059,48,48},["1:Alliance:52"]={104.65677787343,36,36},["1:Alliance:53"]={104.56769660244,36,36},["1:Alliance:54"]={88.12792039801,19,18},["1:Alliance:61"]={147.75499876896,46,46},["1:Alliance:62"]={147.66591749796,46,46},["1:Alliance:63"]={145.61548322232,44,44},["2:Alliance:1"]={630.44474068106,22,64},["2:Alliance:2"]={630.35565965161,22,64},["2:Alliance:3"]={626.22138905473,39,130},["2:Alliance:4"]={613.76843443562,22,52},["2:Alliance:5"]={613.67935340617,22,52},["2:Alliance:6"]={611.66673830846,39,128},["2:Alliance:10"]={45.136434091369,18,18},["2:Alliance:11"]={45.047353061922,18,18},["2:Alliance:12"]={27.177822885572,7,6},["2:Alliance:13"]={94.798379017561,32,32},["2:Alliance:14"]={94.709297988114,32,32},["2:Alliance:15"]={83.464947263682,17,16},["2:Alliance:22"]={59.434491368164,18,18},["2:Alliance:23"]={59.345410338717,18,18},["2:Alliance:24"]={43.098220895522,11,10},["2:Alliance:25"]={157.23187681107,34,34},["2:Alliance:26"]={157.14279578162,34,34},["2:Alliance:27"]={157.14279578161,30,30},["2:Alliance:28"]={85.507857408573,38,38},["2:Alliance:29"]={85.418776379127,38,38},["2:Alliance:30"]={67.544549253731,13,12},["2:Alliance:31"]={93.059239472561,30,30},["2:Alliance:32"]={92.970158443114,30,30},["2:Alliance:33"]={75.504748258706,15,14},["2:Alliance:39"]={161.5217300954,42,42},["2:Alliance:40"]={155.88341778439,36,36},["2:Alliance:41"]={155.79433675495,36,36},["2:Alliance:42"]={155.79433675493,34,34},["2:Alliance:52"]={107.18120044695,26,26},["2:Alliance:53"]={107.0921194175,26,26},["2:Alliance:54"]={88.12792039801,19,18},["2:Alliance:61"]={153.36395217182,36,36},["2:Alliance:62"]={153.27487114237,36,36},["2:Alliance:63"]={153.27487114235,34,34}}

id,m,world,tm,mapShown=303,1437,0,1437,1437
local function sample()
 AT.CancelQuestWalking();t=t+40;update()
 local p=AT.snapshot and AT.snapshot.path
 local a,b=painted()
 return p and p.yards,a,b,AT.worldStatus,AT.snapshot and AT.snapshot.selected
end
local function stable(q,check)
 local A,B,C,D=sample()
 local tail={}
 for _=1,26 do table.insert(tail,table.remove(q.legs)) end
 local a,b,c,d=sample()
 for j=26,1,-1 do table.insert(q.legs,tail[j]) end
 assert(A==a and B==b and C==c and D==d,check)
end
for _,mode in ipairs({2,1}) do
 if mode==2 then
  C_Map.HasUserWaypoint=function() return true end
  C_Map.GetUserWaypoint=function() return {uiMapID=1437,position=onMap(1437,tx,ty)} end
 else C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil end
 for _,s in ipairs({"Alliance"}) do
  side=s
  for _,row in ipairs(examples) do
   local n,a,b,c,d,e,f,turn,idx=unpack(row)
   x,y,z,tx,ty=a,b,c,d,e; ready=turn
   objective={}; for j,npc in ipairs({1051,1053,1052,1054}) do objective[j]={type="monster",creatureID=npc,numRequired=j==1 and 15 or 5,finished=turn or idx~=j} end
   for _,poi in ipairs(turn and {true,false} or {true}) do
    native=poi
    if mode==2 then assert(AT.GetWalkingNavigationID()==-1) end
    local Y,M,W,st,goal=sample()
    local nx,ny=norm(1437,d,e)
    local E=assert(expected[mode..":"..s..":"..n])
    assert(Y and M>0 and W>0 and math.abs(Y-E[1])<.01 and M==E[2] and W==E[3] and st=="routed" and goal and goal.map==1437 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7, "Dark Iron War exact native pin or unchanged quest must route in both maps: "..mode..":"..s..":"..n)
    if mode==2 and poi and (true) then
     local list=s=="Alliance" and AT.NQTDB.NativeSurveyLegs or AT.NQTDB.HordeNativeSurveyLegs
     local q=assert(list[1437])
     for i=1,8 do
      clientBuild=i==1 and "71140" or "71139"; indoors=i==2; instance=i==3; z=c+(i==4 and 25 or 0); m=i==5 and 1415 or 1437; ty=e+(i==6 and 8 or 0); side=i==7 and "Unknown" or i==8 and "Horde" or s
      stable(q,"Dark Iron War pins changed unsupported build/chart/floor/nearby pin/invalid faction")
     end
     clientBuild="71139";indoors=false;instance=false;z=c;m=1437;ty=e;side=s
    end
   end
  end
 end
end
print("Dark Iron War: 26 exact Alliance native pin directions, one exact hand-in and guarded other routes")
