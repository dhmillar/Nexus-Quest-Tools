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

local examples={{1,-2388.8,-1893.3,95.91703796386719,-2033.7,-2023.4,93.34053802490234,false,1},{2,-2388.8,-1893.3,95.91703796386719,-2023.9,-1919.3,94.39712524414062,false,1},{3,-2388.8,-1893.3,95.91703796386719,-2017,-1970.1,91.92181396484375,false,1},{4,-2388.8,-1893.3,95.91703796386719,-2013.2,-1975.6,92.89176177978516,false,1},{5,-2388.8,-1893.3,95.91703796386719,-2008.7,-1961.5,91.81848907470703,false,1},{6,-2388.8,-1893.3,95.91703796386719,-1996,-1972.5,92.90723419189453,false,1},{7,-2388.8,-1893.3,95.91703796386719,-2302.7,-2597.9,95.25325012207031,false,2},{8,-2388.8,-1893.3,95.91703796386719,-2207.1,-2515.7,91.66666412353516,false,2},{9,-2388.8,-1893.3,95.91703796386719,-2140.8,-2622.6,92.40111541748047,false,2},{10,-2388.8,-1893.3,95.91703796386719,-2109.9,-2621.2,94.80765533447266,false,2},{11,-2388.8,-1893.3,95.91703796386719,-2055.1,-2754.4,91.66666412353516,false,2},{12,-2388.8,-1893.3,95.91703796386719,-2051,-2654,91.66666412353516,false,2},{13,-2388.8,-1893.3,95.91703796386719,-2044.4,-2719.3,92.60662078857422,false,2},{15,-2388.8,-1893.3,95.91703796386719,-2027.6,-2725.4,93.03256225585938,false,2},{16,-2388.8,-1893.3,95.91703796386719,-1988.9,-2723.4,92.61605834960938,false,2},{17,-2388.8,-1893.3,95.91703796386719,-1973.2,-2757.7,91.67232513427734,false,2},{18,-2388.8,-1893.3,95.91703796386719,-1959.9,-2759.5,91.66667175292969,false,2},{20,-2388.8,-1893.3,95.91703796386719,-2285.7,-2550.5,92.00215911865234,false,3},{21,-2388.8,-1893.3,95.91703796386719,-2252.5,-2523.1,93.78213500976562,false,3},{22,-2388.8,-1893.3,95.91703796386719,-2232.7,-2513.2,93.94650268554688,false,3},{23,-2388.8,-1893.3,95.91703796386719,-2221.7,-2539.9,91.71098327636719,false,3},{24,-2388.8,-1893.3,95.91703796386719,-2068.3,-2780.7,91.66666412353516,false,3},{26,-2388.8,-1893.3,95.91703796386719,-2038.9,-2737.6,91.66674041748047,false,3},{27,-2388.8,-1893.3,95.91703796386719,-2034.5,-2782.8,92.70877075195312,false,3},{28,-2388.8,-1893.3,95.91703796386719,-1998.6,-2719.7,93.3257827758789,false,3},{30,-2388.8,-1893.3,95.91703796386719,-1973.1,-2782,91.66666412353516,false,3}}

id,m,world,tm,mapShown=878,1413,1,1413,1413
local db=AT.NQTDB
local expected={[1]={410.05379302903,26,32},[2]={376.94235413395,16,28},[3]={404.18044183488,20,32},[4]={410.72180926915,20,36},[5]={408.96574099446,24,38},[6]={426.17947557965,20,50},[7]={786.89065297448,36,74},[8]={698.84430888315,46,70},[9]={833.2485423373,18,60},[10]={846.3020289647,14,58},[11]={1002.0323563962,14,72},[12]={901.73534255163,14,70},[13]={970.74346400809,14,84},[15]={984.09750021662,14,46},[16]={998.24444478842,18,76},[17]={1037.8162655112,14,96},[18]={1045.6186075805,22,104},[20]={736.41683881258,40,62},[21]={690.77469067661,36,72},[22]={686.73224217548,38,52},[23]={718.34370211022,42,52},[24]={1021.8084267543,10,72},[26]={992.46122750407,14,76},[27]={1037.4530550339,14,88},[28]={989.46953128484,14,60},[30]={1062.8615303014,14,74}}
for _,s in ipairs({"Horde"}) do side=s
for _,row in ipairs(examples) do
 local num,a,b,c,d,e,f,turn,idx=unpack(row)
 x,y,z,tx,ty=a,b,c,d,e
 ready=turn
 for _,poi in ipairs(turn and {true,false} or {true}) do
   native=poi
   objective={{type="monster",creatureID=3260,numRequired=6,finished=turn or idx~=1},{type="monster",creatureID=3261,numRequired=12,finished=turn or idx~=2},{type="monster",creatureID=3263,numRequired=12,finished=turn or idx~=3}}
   local function reset() AT.CancelQuestWalking();t=t+40;update();local p=AT.snapshot and AT.snapshot.path;local m,w=painted();return p and p.yards,m,w,AT.worldStatus end
   reset()
   local p=AT.snapshot and AT.snapshot.path;local M,W=painted();local goal=AT.snapshot and AT.snapshot.selected
   local nx,ny=norm(1413,d,e)
   local hit=goal and goal.map==1413 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7
   local E=assert(expected[num])
   if E[1]==0 then assert(not p and M==0 and W==0 and AT.worldStatus=="provider_missing","unverified terrain must stay held")
   else assert(p and hit and M==E[2] and W==E[3] and M>0 and W>0 and AT.worldStatus=="routed" and math.abs(p.yards-E[1])<.01,"Tribes at War exact plan uses both actual renderers") end
   if poi and E[1]>0 then
    local h=db.HordeNativeSurveyLegs[1413]
    local function compare(label)
     local A,H={},{}
     for k=1,26 do H[k]=table.remove(h.legs) end
     local by,bm,bw,bs=reset()
     for k=26,1,-1 do table.insert(h.legs,H[k]) end
     local ay,am,aw,as=reset()
     assert(by==ay and bm==am and bw==aw and bs==as,label)
    end
    for n=1,6 do
     side=n==1 and "Unknown" or n==6 and "Alliance" or s;clientBuild=n==2 and "71140" or "71139";indoors=n==3;instance=n==4;z=c+(n==5 and 25 or 0)
     compare("new survey changes guarded context")
    end
    side=s;clientBuild="71139";indoors=false;instance=false;z=c
    C_Map.HasUserWaypoint=function()return true end
    C_Map.GetUserWaypoint=function()return {uiMapID=1413,position=onMap(1413,tx,ty)} end
    assert(AT.GetWalkingNavigationID()==-1)
    compare("new quest-only survey changes native pin")
    C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil;reset()
   end
 end
end
end
