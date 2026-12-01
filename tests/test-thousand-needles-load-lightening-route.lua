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

local examples={{1,-6193.3,-3957.2,-58.75,-5965.5,-4038.5,-58.75001525878906,false},{2,-6193.3,-3957.2,-58.75,-5940.6,-3783.8,-58.7499885559082,false},{3,-6193.3,-3957.2,-58.75,-5932.3,-3578.4,-58.74995422363281,false},{4,-6193.3,-3957.2,-58.75,-5911.8,-4264.3,-58.75001525878906,false},{5,-6193.3,-3957.2,-58.75,-5892,-4244.8,-58.75001525878906,false},{7,-6193.3,-3957.2,-58.75,-5883.9,-3465.4,-57.30588912963867,false},{8,-6193.3,-3957.2,-58.75,-5881.2,-4280.7,-58.75001525878906,false},{9,-6193.3,-3957.2,-58.75,-5880.2,-4292.2,-58.75001525878906,false},{10,-6193.3,-3957.2,-58.75,-5877.5,-3605.9,-58.74997329711914,false},{11,-6193.3,-3957.2,-58.75,-5875.2,-4294.1,-58.75001525878906,false},{12,-6193.3,-3957.2,-58.75,-5871.9,-4266.2,-58.75001525878906,false},{13,-6193.3,-3957.2,-58.75,-5866.3,-4283,-58.75001525878906,false},{14,-6193.3,-3957.2,-58.75,-5864.8,-4271.6,-58.75001525878906,false},{15,-6193.3,-3957.2,-58.75,-5856.7,-3460.6,-56.28768539428711,false},{16,-6193.3,-3957.2,-58.75,-5856.1,-4285,-58.75001525878906,false},{17,-6193.3,-3957.2,-58.75,-5844.1,-3974,-61.35901641845703,false},{18,-6193.3,-3957.2,-58.75,-5843.3,-4271.1,-58.75001525878906,false},{19,-6193.3,-3957.2,-58.75,-5826.8,-3655.9,-58.75812911987305,false},{20,-6193.3,-3957.2,-58.75,-5745,-3541.6,-58.751094818115234,false},{22,-6193.3,-3957.2,-58.75,-5646.2,-3581.4,-58.74997329711914,false},{23,-6193.3,-3957.2,-58.75,-5637.5,-3728.3,-58.74997329711914,false},{24,-6193.3,-3957.2,-58.75,-5609.7,-4056.5,-58.74997329711914,false},{25,-6193.3,-3957.2,-58.75,-5582.5,-3499.8,-56.08155822753906,false},{26,-6193.3,-3957.2,-58.75,-5562.6,-3665.1,-58.73808670043945,false},{27,-6193.3,-3957.2,-58.75,-5519.4,-3784.2,-58.75,false},{28,-6190,-3961.8,-58.75,-5965.5,-4038.5,-58.75001525878906,false},{29,-6190,-3961.8,-58.75,-5940.6,-3783.8,-58.7499885559082,false},{30,-6190,-3961.8,-58.75,-5932.3,-3578.4,-58.74995422363281,false},{31,-6190,-3961.8,-58.75,-5911.8,-4264.3,-58.75001525878906,false},{32,-6190,-3961.8,-58.75,-5892,-4244.8,-58.75001525878906,false},{34,-6190,-3961.8,-58.75,-5883.9,-3465.4,-57.30588912963867,false},{35,-6190,-3961.8,-58.75,-5881.2,-4280.7,-58.75001525878906,false},{36,-6190,-3961.8,-58.75,-5880.2,-4292.2,-58.75001525878906,false},{37,-6190,-3961.8,-58.75,-5877.5,-3605.9,-58.74997329711914,false},{38,-6190,-3961.8,-58.75,-5875.2,-4294.1,-58.75001525878906,false},{39,-6190,-3961.8,-58.75,-5871.9,-4266.2,-58.75001525878906,false},{40,-6190,-3961.8,-58.75,-5866.3,-4283,-58.75001525878906,false},{41,-6190,-3961.8,-58.75,-5864.8,-4271.6,-58.75001525878906,false},{42,-6190,-3961.8,-58.75,-5856.7,-3460.6,-56.28768539428711,false},{43,-6190,-3961.8,-58.75,-5856.1,-4285,-58.75001525878906,false},{44,-6190,-3961.8,-58.75,-5844.1,-3974,-61.35901641845703,false},{45,-6190,-3961.8,-58.75,-5843.3,-4271.1,-58.75001525878906,false},{46,-6190,-3961.8,-58.75,-5826.8,-3655.9,-58.75812911987305,false},{47,-6190,-3961.8,-58.75,-5745,-3541.6,-58.751094818115234,false},{49,-6190,-3961.8,-58.75,-5646.2,-3581.4,-58.74997329711914,false},{50,-6190,-3961.8,-58.75,-5637.5,-3728.3,-58.74997329711914,false},{51,-6190,-3961.8,-58.75,-5609.7,-4056.5,-58.74997329711914,false},{52,-6190,-3961.8,-58.75,-5582.5,-3499.8,-56.08155822753906,false},{53,-6190,-3961.8,-58.75,-5562.6,-3665.1,-58.73808670043945,false},{54,-6190,-3961.8,-58.75,-5519.4,-3784.2,-58.75,false},{55,-5965.5,-4038.5,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{56,-5940.6,-3783.8,-58.7499885559082,-6193.359590136744,-3957.293068572997,-58.75,true},{57,-5932.3,-3578.4,-58.74995422363281,-6193.359590136744,-3957.293068572997,-58.75,true},{58,-5911.8,-4264.3,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{59,-5892,-4244.8,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{61,-5883.9,-3465.4,-57.30588912963867,-6193.359590136744,-3957.293068572997,-58.75,true},{62,-5881.2,-4280.7,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{63,-5880.2,-4292.2,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{64,-5877.5,-3605.9,-58.74997329711914,-6193.359590136744,-3957.293068572997,-58.75,true},{65,-5875.2,-4294.1,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{66,-5871.9,-4266.2,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{67,-5866.3,-4283,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{68,-5864.8,-4271.6,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{69,-5856.7,-3460.6,-56.28768539428711,-6193.359590136744,-3957.293068572997,-58.75,true},{70,-5856.1,-4285,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{71,-5844.1,-3974,-61.35901641845703,-6193.359590136744,-3957.293068572997,-58.75,true},{72,-5843.3,-4271.1,-58.75001525878906,-6193.359590136744,-3957.293068572997,-58.75,true},{73,-5826.8,-3655.9,-58.75812911987305,-6193.359590136744,-3957.293068572997,-58.75,true},{74,-5745,-3541.6,-58.751094818115234,-6193.359590136744,-3957.293068572997,-58.75,true},{76,-5646.2,-3581.4,-58.74997329711914,-6193.359590136744,-3957.293068572997,-58.75,true},{77,-5637.5,-3728.3,-58.74997329711914,-6193.359590136744,-3957.293068572997,-58.75,true},{78,-5609.7,-4056.5,-58.74997329711914,-6193.359590136744,-3957.293068572997,-58.75,true},{79,-5582.5,-3499.8,-56.08155822753906,-6193.359590136744,-3957.293068572997,-58.75,true},{80,-5562.6,-3665.1,-58.73808670043945,-6193.359590136744,-3957.293068572997,-58.75,true},{81,-5519.4,-3784.2,-58.75,-6193.359590136744,-3957.293068572997,-58.75,true}}

id,m,world,tm,mapShown=1176,1441,1,1441,1441
local db=AT.NQTDB
local expected={[1]={261.4686709398,10,16},[2]={324.88203239868,40,46},[3]={492.79019542736,18,40},[4]={425.39842993122,10,32},[5]={420.39350453488,10,16},[7]={625.38838998665,18,40},[8]={0},[9]={467.18590932161,14,26},[10]={488.80052184639,20,30},[11]={471.57614597521,14,28},[12]={449.723446613,10,16},[13]={463.27991297881,6,8},[14]={458.85636451271,6,12},[15]={641.29023771336,20,70},[16]={474.66997639044,14,20},[17]={357.33226230898,12,22},[18]={481.87844871971,6,20},[19]={493.41879343027,20,50},[20]={622.10138665496,20,30},[22]={702.88048650302,20,98},[23]={650.74560265859,20,50},[24]={626.20919961836,6,28},[25]={801.73033861046,24,130},[26]={751.65581407176,24,102},[27]={745.56881266747,20,54},[28]={257.77302193811,8,12},[29]={324.63815170271,28,38},[30]={493.76669826159,8,34},[31]={419.26199922455,10,32},[32]={416.69785846213,10,20},[34]={626.36491039447,12,62},[35]={0},[36]={461.0494844728,4,16},[37]={489.77702760953,12,30},[38]={465.43972405533,8,18},[39]={446.02780054024,10,16},[40]={459.58426397713,8,14},[41]={455.16071551103,14,20},[42]={642.26675519222,8,70},[43]={470.97432738876,6,12},[44]={353.63661330731,12,24},[45]={478.1827967891,6,28},[46]={493.17491859217,12,38},[47]={621.857505959,8,18},[49]={702.63660580705,12,76},[50]={650.50172196264,16,54},[51]={622.51354475882,22,38},[52]={801.48646670128,12,82},[53]={751.41192751792,12,76},[54]={745.32492611364,16,52},[55]={259.15505671642,39,56},[56]={316.00791243781,39,62},[57]={479.64058109453,39,94},[58]={425.45096226706,8,30},[59]={416.52472039801,39,74},[61]={610.86672238806,39,122},[62]={0},[63]={470.88036616915,39,86},[64]={478.84056517413,41,88},[65]={470.88036616915,39,86},[66]={449.77598187777,6,14},[67]={463.33244531465,4,8},[68]={458.90889684856,6,18},[69]={632.01582487562,38,124},[70]={472.81184477612,39,84},[71]={352.18023482587,39,86},[72]={481.93097812662,10,26},[73]={488.16651144279,39,92},[74]={617.22688955224,39,112},[76]={696.26314825871,39,136},[77]={650.79812620766,22,92},[78]={623.95846368159,39,146},[79]={801.7828797331,16,92},[80]={747.55585273632,39,158},[81]={737.89845970149,39,168}}
for _,s in ipairs({"Alliance","Horde"}) do side=s
for _,row in ipairs(examples) do
 local num,a,b,c,d,e,f,turn=unpack(row)
 x,y,z,tx,ty=a,b,c,d,e
 ready=turn
 for _,poi in ipairs(turn and {true,false} or {true}) do
   native=poi
   objective={{type="item",itemID=5848,numRequired=10,finished=turn}}
   local function reset() AT.CancelQuestWalking();t=t+40;update();local p=AT.snapshot and AT.snapshot.path;local m,w=painted();return p and p.yards,m,w,AT.worldStatus end
   reset()
   local p=AT.snapshot and AT.snapshot.path;local M,W=painted();local goal=AT.snapshot and AT.snapshot.selected
   local nx,ny=norm(1441,d,e)
   local hit=goal and goal.map==1441 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7
   local E=assert(expected[num])
   if E[1]==0 then assert(not p and M==0 and W==0 and AT.worldStatus=="provider_missing","unverified terrain must stay held")
   else assert(p and hit and M==E[2] and W==E[3] and M>0 and W>0 and AT.worldStatus=="routed" and math.abs(p.yards-E[1])<.01,"Load Lightening exact plan uses both actual renderers") end
   if poi and E[1]>0 then
    local a,h=db.NativeSurveyLegs[1441],db.HordeNativeSurveyLegs[1441]
    local function compare(label)
     local A,H={},{}
     for k=1,55 do A[k]=table.remove(a.legs);H[k]=table.remove(h.legs) end
     local by,bm,bw,bs=reset()
     for k=55,1,-1 do table.insert(a.legs,A[k]);table.insert(h.legs,H[k]) end
     local ay,am,aw,as=reset()
     assert(by==ay and bm==am and bw==aw and bs==as,label)
    end
    for n=1,5 do
     side=n==1 and "Unknown" or s;clientBuild=n==2 and "71140" or "71139";indoors=n==3;instance=n==4;z=c+(n==5 and 25 or 0)
     compare("new survey changes guarded context")
    end
    side=s;clientBuild="71139";indoors=false;instance=false;z=c
    C_Map.HasUserWaypoint=function()return true end
    C_Map.GetUserWaypoint=function()return {uiMapID=1441,position=onMap(1441,tx,ty)} end
    assert(AT.GetWalkingNavigationID()==-1)
    compare("new quest-only survey changes native pin")
    C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil;reset()
   end
 end
end
end
