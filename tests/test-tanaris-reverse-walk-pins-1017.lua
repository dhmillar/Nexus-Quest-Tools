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




m,world,tm,mapShown=1446,1,1446,1446
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {2,2605,380348,8428,1,0,-8979.7,-2152.1,11.036401748657227,-8902.2,-2294.5},
 {5,3161,382197,8443,30,0,-8910.4,-3472.3,11.949249267578125,-8875.8,-3310.3},
 {6,3362,382383,5490,8,1,-8979.7,-2152.1,11.036401748657227,-8902.2,-2294.5},
 {7,3362,382384,5485,8,1,-8943.2,-2277.4,8.917987823486328,-8837.5,-2164.3},
 {8,5863,383579,5474,10,1,-8533.1,-2884.3,9.529905319213867,-8376.5,-2877.1},
 {9,5863,383580,5472,10,1,-8518.4,-2855.7,9.728415489196777,-8474.2,-2708.2},
 {11,6610,382882,12207,12,0,-7156,-3826.9,8.684840202331543,-7194.3,-3571.7},
 {12,6610,382883,7974,10,0,-7156,-3826.9,8.684840202331543,-7194.3,-3571.7},
 {13,6610,382884,8932,20,0,-7156,-3826.9,8.684840202331543,-7194.3,-3571.7},
 {15,8366,383490,7855,10,1,-7970.8,-5189.6,1.9726200103759766,-8075,-5296.6},
 {19,82,379952,8587,5,0,-7866.9,-2606.4,8.797954559326172,-7709.5,-2700.6},
 {23,3161,382197,8443,30,0,-8910.4,-3472.3,11.949249267578125,-8840.6,-3313.3},
 {25,3362,382384,5485,8,1,-8943.2,-2277.4,8.917987823486328,-8915.5,-2115.6},
 {26,5863,383579,5474,10,1,-8533.1,-2884.3,9.529905319213867,-8475.7,-3045.6},
 {27,5863,383580,5472,10,1,-8518.4,-2855.7,9.728415489196777,-8501.2,-3024.1},
 {29,6610,382882,12207,12,0,-7156,-3826.9,8.684840202331543,-7271.4,-3469.9},
 {30,6610,382883,7974,10,0,-7156,-3826.9,8.684840202331543,-7271.4,-3469.9},
 {31,6610,382884,8932,20,0,-7156,-3826.9,8.684840202331543,-7271.4,-3469.9},
 {33,8366,383490,7855,10,1,-7970.8,-5189.6,1.9726200103759766,-7842.1,-5104.5},
 {37,82,379952,8587,5,0,-7756.8,-2653.6,10.094983100891113,-7679.2,-3037.2},
 {38,2605,380348,8428,1,0,-8979.7,-2152.1,11.036401748657227,-8755.9,-2266.9},
 {40,2875,382295,9246,1,0,-8043.4,-5283.8,0.668550968170166,-7913.8,-5208.2},
 {41,3161,382197,8443,30,0,-8910.4,-3472.3,11.949249267578125,-8730,-3194.2},
 {42,3362,382383,5490,8,1,-8979.7,-2152.1,11.036401748657227,-8755.9,-2266.9},
 {43,3362,382384,5485,8,1,-8943.2,-2277.4,8.917987823486328,-8915.2,-2114.4},
 {44,5863,383579,5474,10,1,-8533.1,-2884.3,9.529905319213867,-8474.1,-3047.7},
 {45,5863,383580,5472,10,1,-8518.4,-2855.7,9.728415489196777,-8475.7,-3045.6},
 {48,8366,383490,7855,10,1,-7970.8,-5189.6,1.9726200103759766,-8077,-5305.1},
 {50,8366,383492,7857,10,1,-8086.3,-5313,0.9717534184455872,-7946.5,-5251.6},
 {52,82,379952,8587,5,0,-7756.8,-2653.6,10.094983100891113,-7876.9,-3028.8},
 {53,3161,382197,8443,30,0,-8875.8,-3310.3,14.801115989685059,-8843,-3467.5},
 {55,3362,382384,5485,8,1,-8936.3,-2168,8.932771682739258,-8755.9,-2266.9},
 {56,5863,383579,5474,10,1,-8518.9,-2854.4,9.641922950744629,-8474.2,-2708.2},
 {57,5863,383580,5472,10,1,-8474.1,-3047.7,10.270580291748047,-8533.1,-2884.3},
 {59,8366,383490,7855,10,1,-7967.6,-5195,1.6072492599487305,-8075,-5296.6},
 {61,8366,383492,7857,10,1,-8075,-5296.6,0.6133723855018616,-7967.6,-5195},
 {63,82,379952,8587,5,0,-7709.5,-2700.6,16.093318939208984,-7866.9,-2606.4},
 {64,3161,382197,8443,30,0,-8875.8,-3310.3,14.801115989685059,-8910.4,-3472.3},
 {65,3362,382383,5490,8,1,-8968.8,-2205,8.89604377746582,-8755.9,-2266.9},
 {66,3362,382384,5485,8,1,-8936.3,-2168,8.932771682739258,-8727.4,-2215.2},
 {67,5863,383579,5474,10,1,-8518.9,-2854.4,9.641922950744629,-8501.2,-3024.1},
 {68,5863,383580,5472,10,1,-8474.1,-3047.7,10.270580291748047,-8376.5,-2877.1},
 {69,8365,383948,20519,20,0,-8077,-5305.1,1.4816162586212158,-7941.2,-5243.1},
 {70,8366,383490,7855,10,1,-7967.6,-5195,1.6072492599487305,-7842.1,-5104.5},
 {72,8366,383492,7857,10,1,-8075,-5296.6,0.6133723855018616,-7970.8,-5189.6},
 {74,82,379952,8587,5,0,-7709.5,-2700.6,16.093318939208984,-7679.2,-3037.2},
 {75,3161,382197,8443,30,0,-8875.8,-3310.3,14.801115989685059,-8730,-3194.2},
 {76,3362,382383,5490,8,1,-8968.8,-2205,8.89604377746582,-8727.4,-2215.2},
 {77,3362,382384,5485,8,1,-8921.7,-2266,8.877205848693848,-8915.5,-2115.6},
 {78,5863,383579,5474,10,1,-8518.9,-2854.4,9.641922950744629,-8475.7,-3045.6},
 {79,5863,383580,5472,10,1,-8474.1,-3047.7,10.270580291748047,-8518.4,-2855.7},
 {81,8366,383490,7855,10,1,-7967.6,-5195,1.6072492599487305,-8077,-5305.1},
 {85,82,379952,8587,5,0,-7709.5,-2700.6,16.093318939208984,-7876.9,-3028.8},
 {86,3161,382197,8443,30,0,-8845.4,-3362.3,9.984888076782227,-8730,-3194.2},
 {87,3362,382383,5490,8,1,-8921.4,-2266.8,8.877119064331055,-8915.5,-2115.6},
 {88,3362,382384,5485,8,1,-8921.7,-2266,8.877205848693848,-8915.2,-2114.4},
 {89,5863,383579,5474,10,1,-8501.2,-3024.1,8.898327827453613,-8518.4,-2855.7},
 {90,5863,383580,5472,10,1,-8376.5,-2877.1,9.584407806396484,-8533.1,-2884.3},
 {92,8366,383490,7855,10,1,-7964.4,-5188.3,2.860175609588623,-7994.7,-5330.7},
 {93,8366,383491,7856,10,1,-7994.7,-5330.7,1.8785184621810913,-7964.4,-5188.3},
 {97,3161,382197,8443,30,0,-8843,-3467.5,12.778630256652832,-8840.6,-3313.3},
 {98,3362,382383,5490,8,1,-8921.4,-2266.8,8.877119064331055,-8915.2,-2114.4},
 {99,3362,382384,5485,8,1,-8921.7,-2266,8.877205848693848,-8755.9,-2266.9},
 {100,5863,383579,5474,10,1,-8501.2,-3024.1,8.898327827453613,-8518.9,-2854.4},
 {101,5863,383580,5472,10,1,-8376.5,-2877.1,9.584407806396484,-8282.6,-2729.5},
 {103,8366,383490,7855,10,1,-7964.4,-5188.3,2.860175609588623,-7842.1,-5104.5},
 {104,8366,383491,7856,10,1,-7994.7,-5330.7,1.8785184621810913,-7962.9,-5187.7},
 {105,8366,383492,7857,10,1,-8055.4,-5278.1,0.5875707268714905,-7913.8,-5208.2},
 {107,3161,382197,8443,30,0,-8843,-3467.5,12.778630256652832,-8875.8,-3310.3},
 {108,3362,382383,5490,8,1,-8921.4,-2266.8,8.877119064331055,-8755.9,-2266.9},
 {109,3362,382384,5485,8,1,-8915.5,-2115.6,10.208524703979492,-8921.7,-2266},
 {110,5863,383579,5474,10,1,-8501.2,-3024.1,8.898327827453613,-8359.8,-3129.1},
 {111,5863,383580,5472,10,1,-8376.5,-2877.1,9.584407806396484,-8277.6,-2729.9},
 {113,8366,383490,7855,10,1,-7964.4,-5188.3,2.860175609588623,-8075,-5296.6},
 {114,8366,383491,7856,10,1,-7994.7,-5330.7,1.8785184621810913,-7963.5,-5187.4},
 {117,3161,382197,8443,30,0,-8843,-3467.5,12.778630256652832,-8730,-3194.2},
 {118,3362,382383,5490,8,1,-8915.2,-2114.4,10.57278060913086,-8921.7,-2266},
 {119,3362,382384,5485,8,1,-8915.5,-2115.6,10.208524703979492,-8921.4,-2266.8},
 {120,5863,383579,5474,10,1,-8475.7,-3045.6,10.168680191040039,-8533.1,-2884.3},
 {121,5863,383580,5472,10,1,-8359.8,-3129.1,8.685099601745605,-8501.2,-3024.1},
 {124,8366,383491,7856,10,1,-7963.5,-5187.4,3.2119181156158447,-7994.7,-5330.7},
 {127,3161,382197,8443,30,0,-8840.6,-3360.5,10.260655403137207,-8730,-3194.2},
 {128,3362,382383,5490,8,1,-8915.2,-2114.4,10.57278060913086,-8921.4,-2266.8},
 {129,3362,382384,5485,8,1,-8915.5,-2115.6,10.208524703979492,-8943.2,-2277.4},
 {130,5863,383579,5474,10,1,-8475.7,-3045.6,10.168680191040039,-8518.4,-2855.7},
 {134,8366,383491,7856,10,1,-7963.5,-5187.4,3.2119181156158447,-7842.1,-5104.5},
 {137,3161,382197,8443,30,0,-8840.6,-3313.3,8.98412799835205,-8843,-3467.5},
 {138,3362,382383,5490,8,1,-8915.2,-2114.4,10.57278060913086,-8943.2,-2277.4},
 {139,3362,382384,5485,8,1,-8902.2,-2294.5,8.878146171569824,-8837.5,-2164.3},
 {140,5863,383579,5474,10,1,-8475.7,-3045.6,10.168680191040039,-8376.5,-2877.1},
 {141,5863,383580,5472,10,1,-8359.8,-3129.1,8.685099601745605,-8270.3,-2956.4},
 {142,8365,383948,20519,20,0,-8063.2,-5282,0.5748189687728882,-7913.8,-5208.2},
 {143,8366,383490,7855,10,1,-7952.3,-5261.5,0.8583717942237854,-7860.8,-5138.5},
 {144,8366,383491,7856,10,1,-7963.5,-5187.4,3.2119181156158447,-8075,-5296.6},
 {147,3161,382197,8443,30,0,-8840.6,-3313.3,8.98412799835205,-8730,-3194.2},
 {148,3362,382383,5490,8,1,-8894.6,-2184.9,9.207442283630371,-8755.9,-2266.9},
 {149,3362,382384,5485,8,1,-8902.2,-2294.5,8.878146171569824,-8755.9,-2266.9},
 {150,5863,383579,5474,10,1,-8376.5,-2877.1,9.584407806396484,-8533.1,-2884.3},
}
local expected={
 ["2:AlliancePin"]={"routed",175.70965032214,140,140,true},
 ["2:HordePin"]={"routed",175.70965032214,140,140,true},
 ["5:AlliancePin"]={"routed",178.37278379655,144,160,true},
 ["5:HordePin"]={"routed",178.37278379655,144,160,true},
 ["6:AlliancePin"]={"routed",175.70965032214,140,140,true},
 ["6:HordePin"]={"routed",175.70965032214,140,140,true},
 ["7:AlliancePin"]={"routed",166.92989452736,33,32,true},
 ["7:HordePin"]={"routed",166.92989452736,33,32,true},
 ["8:AlliancePin"]={"routed",172.85466505939,30,36,true},
 ["8:HordePin"]={"routed",172.85466505939,30,36,true},
 ["9:AlliancePin"]={"routed",163.06693731343,37,36,true},
 ["9:HordePin"]={"routed",163.06693731343,37,36,true},
 ["11:AlliancePin"]={"routed",277.80694925373,39,64,true},
 ["11:HordePin"]={"routed",277.80694925373,39,64,true},
 ["12:AlliancePin"]={"routed",277.80694925373,39,64,true},
 ["12:HordePin"]={"routed",277.80694925373,39,64,true},
 ["13:AlliancePin"]={"routed",277.80694925373,39,64,true},
 ["13:HordePin"]={"routed",277.80694925373,39,64,true},
 ["15:AlliancePin"]={"routed",202.86793233831,47,46,true},
 ["15:HordePin"]={"routed",202.86793233831,47,46,true},
 ["19:AlliancePin"]={"routed",198.77069054726,39,40,true},
 ["19:HordePin"]={"routed",198.77069054726,39,40,true},
 ["23:AlliancePin"]={"routed",188.16308912649,144,156,true},
 ["23:HordePin"]={"routed",188.16308912649,144,156,true},
 ["25:AlliancePin"]={"routed",177.05585671642,41,42,true},
 ["25:HordePin"]={"routed",177.05585671642,41,42,true},
 ["26:AlliancePin"]={"routed",185.40555862485,8,12,true},
 ["26:HordePin"]={"routed",185.40555862485,8,12,true},
 ["27:AlliancePin"]={"routed",177.05585671642,39,42,true},
 ["27:HordePin"]={"routed",177.05585671642,39,42,true},
 ["29:AlliancePin"]={"routed",407.66734328358,39,90,true},
 ["29:HordePin"]={"routed",407.66734328358,39,90,true},
 ["30:AlliancePin"]={"routed",407.66734328358,39,90,true},
 ["30:HordePin"]={"routed",407.66734328358,39,90,true},
 ["31:AlliancePin"]={"routed",407.66734328358,39,90,true},
 ["31:HordePin"]={"routed",407.66734328358,39,90,true},
 ["33:AlliancePin"]={"routed",160.33544278607,33,32,true},
 ["33:HordePin"]={"routed",160.33544278607,33,32,true},
 ["37:AlliancePin"]={"routed",415.06181094527,39,96,true},
 ["37:HordePin"]={"routed",415.06181094527,39,96,true},
 ["38:AlliancePin"]={"routed",274.66995262585,40,52,true},
 ["38:HordePin"]={"routed",274.66995262585,40,52,true},
 ["40:AlliancePin"]={"routed",164.9984159204,35,34,true},
 ["40:HordePin"]={"routed",164.9984159204,35,34,true},
 ["41:AlliancePin"]={"routed",353.03348728512,144,270,true},
 ["41:HordePin"]={"routed",353.03348728512,144,270,true},
 ["42:AlliancePin"]={"routed",274.66995262585,40,52,true},
 ["42:HordePin"]={"routed",274.66995262585,40,52,true},
 ["43:AlliancePin"]={"routed",180.35308258706,41,42,true},
 ["43:HordePin"]={"routed",180.35308258706,41,42,true},
 ["44:AlliancePin"]={"routed",188.31133799722,146,160,true},
 ["44:HordePin"]={"routed",188.31133799722,146,160,true},
 ["45:AlliancePin"]={"routed",210.82813134328,39,48,true},
 ["45:HordePin"]={"routed",210.82813134328,39,48,true},
 ["48:AlliancePin"]={"routed",206.16515820896,47,46,true},
 ["48:HordePin"]={"routed",206.16515820896,47,46,true},
 ["50:AlliancePin"]={"routed",161.70119004975,35,34,true},
 ["50:HordePin"]={"routed",161.70119004975,35,34,true},
 ["52:AlliancePin"]={"routed",443.37109651741,39,94,true},
 ["52:HordePin"]={"routed",443.37109651741,39,94,true},
 ["53:AlliancePin"]={"routed",173.45493029829,146,156,true},
 ["53:HordePin"]={"routed",173.45493029829,146,156,true},
 ["55:AlliancePin"]={"routed",222.65128756219,39,46,true},
 ["55:HordePin"]={"routed",222.65128756219,39,46,true},
 ["56:AlliancePin"]={"routed",163.06693731343,37,36,true},
 ["56:HordePin"]={"routed",163.06693731343,37,36,true},
 ["57:AlliancePin"]={"routed",185.58178706468,39,40,true},
 ["57:HordePin"]={"routed",185.58178706468,39,40,true},
 ["59:AlliancePin"]={"routed",191.61050746269,45,44,true},
 ["59:HordePin"]={"routed",191.61050746269,45,44,true},
 ["61:AlliancePin"]={"routed",191.61050746269,45,44,true},
 ["61:HordePin"]={"routed",191.61050746269,45,44,true},
 ["63:AlliancePin"]={"routed",198.77069054726,39,40,true},
 ["63:HordePin"]={"routed",198.77069054726,39,40,true},
 ["64:AlliancePin"]={"routed",178.37278379655,146,160,true},
 ["64:HordePin"]={"routed",178.37278379655,146,160,true},
 ["65:AlliancePin"]={"routed",238.00595422886,39,54,true},
 ["65:HordePin"]={"routed",238.00595422886,39,54,true},
 ["66:AlliancePin"]={"routed",231.41150248756,39,54,true},
 ["66:HordePin"]={"routed",231.41150248756,39,54,true},
 ["67:AlliancePin"]={"routed",177.05585671642,39,42,true},
 ["67:HordePin"]={"routed",177.05585671642,39,42,true},
 ["68:AlliancePin"]={"routed",198.77069054726,39,40,true},
 ["68:HordePin"]={"routed",198.77069054726,39,40,true},
 ["69:AlliancePin"]={"routed",161.70119004975,35,34,true},
 ["69:HordePin"]={"routed",161.70119004975,35,34,true},
 ["70:AlliancePin"]={"routed",155.67246965174,31,30,true},
 ["70:HordePin"]={"routed",155.67246965174,31,30,true},
 ["72:AlliancePin"]={"routed",202.86793233831,47,46,true},
 ["72:HordePin"]={"routed",202.86793233831,47,46,true},
 ["74:AlliancePin"]={"routed",347.51726169154,39,84,true},
 ["74:HordePin"]={"routed",347.51726169154,39,84,true},
 ["75:AlliancePin"]={"routed",201.78218503674,144,144,true},
 ["75:HordePin"]={"routed",201.78218503674,144,144,true},
 ["76:AlliancePin"]={"routed",259.95507263682,39,62,true},
 ["76:HordePin"]={"routed",259.95507263682,39,62,true},
 ["77:AlliancePin"]={"routed",151.24378109453,39,38,true},
 ["77:HordePin"]={"routed",151.24378109453,39,38,true},
 ["78:AlliancePin"]={"routed",210.82813134328,39,48,true},
 ["78:HordePin"]={"routed",210.82813134328,39,48,true},
 ["79:AlliancePin"]={"routed",210.82813134328,39,48,true},
 ["79:HordePin"]={"routed",210.82813134328,39,48,true},
 ["81:AlliancePin"]={"routed",194.90773333333,45,44,true},
 ["81:HordePin"]={"routed",194.90773333333,45,44,true},
 ["85:AlliancePin"]={"routed",395.60990248756,39,82,true},
 ["85:HordePin"]={"routed",395.60990248756,39,82,true},
 ["86:AlliancePin"]={"routed",208.6623681592,39,40,true},
 ["86:HordePin"]={"routed",208.6623681592,39,40,true},
 ["87:AlliancePin"]={"routed",151.24378109453,39,38,true},
 ["87:HordePin"]={"routed",151.24378109453,39,38,true},
 ["88:AlliancePin"]={"routed",154.54100696517,39,38,true},
 ["88:HordePin"]={"routed",154.54100696517,39,38,true},
 ["89:AlliancePin"]={"routed",177.05585671642,39,42,true},
 ["89:HordePin"]={"routed",177.05585671642,39,42,true},
 ["90:AlliancePin"]={"routed",172.8546679883,18,20,true},
 ["90:HordePin"]={"routed",172.8546679883,18,20,true},
 ["92:AlliancePin"]={"routed",145.21506069652,35,34,true},
 ["92:HordePin"]={"routed",145.21506069652,35,34,true},
 ["93:AlliancePin"]={"routed",164.63213418316,140,140,true},
 ["93:HordePin"]={"routed",164.63213418316,140,140,true},
 ["97:AlliancePin"]={"routed",157.35688797991,146,152,true},
 ["97:HordePin"]={"routed",157.35688797991,146,152,true},
 ["98:AlliancePin"]={"routed",154.54100696517,39,38,true},
 ["98:HordePin"]={"routed",154.54100696517,39,38,true},
 ["99:AlliancePin"]={"routed",198.20495920398,41,44,true},
 ["99:HordePin"]={"routed",198.20495920398,41,44,true},
 ["100:AlliancePin"]={"routed",177.05585671642,39,42,true},
 ["100:HordePin"]={"routed",177.05585671642,39,42,true},
 ["101:AlliancePin"]={"routed",197.18724543709,160,160,true},
 ["101:HordePin"]={"routed",197.18724543709,160,160,true},
 ["103:AlliancePin"]={"routed",152.37524378109,31,30,true},
 ["103:HordePin"]={"routed",152.37524378109,31,30,true},
 ["104:AlliancePin"]={"routed",164.79879471776,140,140,true},
 ["104:HordePin"]={"routed",164.79879471776,140,140,true},
 ["105:AlliancePin"]={"routed",172.95861492537,37,36,true},
 ["105:HordePin"]={"routed",172.95861492537,37,36,true},
 ["107:AlliancePin"]={"routed",173.45493029829,146,156,true},
 ["107:HordePin"]={"routed",173.45493029829,146,156,true},
 ["108:AlliancePin"]={"routed",198.20495920398,41,44,true},
 ["108:HordePin"]={"routed",198.20495920398,41,44,true},
 ["109:AlliancePin"]={"routed",151.24378109453,39,38,true},
 ["109:HordePin"]={"routed",151.24378109453,39,38,true},
 ["110:AlliancePin"]={"routed",181.48454527363,35,34,true},
 ["110:HordePin"]={"routed",181.48454527363,35,34,true},
 ["111:AlliancePin"]={"routed",201.19022700669,164,164,true},
 ["111:HordePin"]={"routed",201.19022700669,164,164,true},
 ["113:AlliancePin"]={"routed",199.57070646766,47,46,true},
 ["113:HordePin"]={"routed",199.57070646766,47,46,true},
 ["114:AlliancePin"]={"routed",166.76636593925,42,42,true},
 ["114:HordePin"]={"routed",166.76636593925,42,42,true},
 ["117:AlliancePin"]={"routed",320.50139629532,146,266,true},
 ["117:HordePin"]={"routed",320.50139629532,146,266,true},
 ["118:AlliancePin"]={"routed",154.54100696517,39,38,true},
 ["118:HordePin"]={"routed",154.54100696517,39,38,true},
 ["119:AlliancePin"]={"routed",151.24378109453,39,38,true},
 ["119:HordePin"]={"routed",151.24378109453,39,38,true},
 ["120:AlliancePin"]={"routed",185.58178706468,39,40,true},
 ["120:HordePin"]={"routed",185.58178706468,39,40,true},
 ["121:AlliancePin"]={"routed",181.48454527363,35,34,true},
 ["121:HordePin"]={"routed",181.48454527363,35,34,true},
 ["124:AlliancePin"]={"routed",145.21506069652,35,34,true},
 ["124:HordePin"]={"routed",145.21506069652,35,34,true},
 ["127:AlliancePin"]={"routed",215.7145703623,146,164,true},
 ["127:HordePin"]={"routed",215.7145703623,146,164,true},
 ["128:AlliancePin"]={"routed",154.54100696517,39,38,true},
 ["128:HordePin"]={"routed",154.54100696517,39,38,true},
 ["129:AlliancePin"]={"routed",177.05585671642,39,42,true},
 ["129:HordePin"]={"routed",177.05585671642,39,42,true},
 ["130:AlliancePin"]={"routed",210.82813134328,39,48,true},
 ["130:HordePin"]={"routed",210.82813134328,39,48,true},
 ["134:AlliancePin"]={"routed",152.37524378109,31,30,true},
 ["134:HordePin"]={"routed",152.37524378109,31,30,true},
 ["137:AlliancePin"]={"routed",154.54100696517,39,38,true},
 ["137:HordePin"]={"routed",154.54100696517,39,38,true},
 ["138:AlliancePin"]={"routed",180.35308258706,39,42,true},
 ["138:HordePin"]={"routed",180.35308258706,39,42,true},
 ["139:AlliancePin"]={"routed",166.36416318408,37,36,true},
 ["139:HordePin"]={"routed",166.36416318408,37,36,true},
 ["140:AlliancePin"]={"routed",198.77069054726,39,40,true},
 ["140:HordePin"]={"routed",198.77069054726,39,40,true},
 ["141:AlliancePin"]={"routed",214.69108855721,41,44,true},
 ["141:HordePin"]={"routed",214.69108855721,41,44,true},
 ["142:AlliancePin"]={"routed",187.34115312816,146,156,true},
 ["142:HordePin"]={"routed",187.34115312816,146,156,true},
 ["143:AlliancePin"]={"routed",158.96969552239,31,30,true},
 ["143:HordePin"]={"routed",158.96969552239,31,30,true},
 ["144:AlliancePin"]={"routed",199.57070646766,47,46,true},
 ["144:HordePin"]={"routed",199.57070646766,47,46,true},
 ["147:AlliancePin"]={"routed",157.60394825871,29,28,true},
 ["147:HordePin"]={"routed",157.60394825871,29,28,true},
 ["148:AlliancePin"]={"routed",176.25584079602,37,36,true},
 ["148:HordePin"]={"routed",176.25584079602,37,36,true},
 ["149:AlliancePin"]={"routed",164.43268457711,39,38,true},
 ["149:HordePin"]={"routed",164.43268457711,39,38,true},
 ["150:AlliancePin"]={"routed",172.8546679883,18,20,true},
 ["150:HordePin"]={"routed",172.8546679883,18,20,true},
}
local audited={[2]=true,[101]=true,[6]=true,[104]=true,[41]=true,[75]=true,[142]=true,[111]=true,[117]=true,[23]=true,[127]=true}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=math.min(1,need-1),finished=false,text="Native live objective"}}
 local other={
 [82]={{type="item",itemID=8587,objectiveID=379952,numRequired=5,numFulfilled=5,finished=true}},
 [2605]={{type="item",itemID=8428,objectiveID=380348,numRequired=1,numFulfilled=1,finished=true}},
 [2873]={{type="item",itemID=9244,objectiveID=382285,numRequired=1,numFulfilled=1,finished=true}},
 [2875]={{type="item",itemID=9246,objectiveID=382295,numRequired=1,numFulfilled=1,finished=true}},
 [3161]={{type="item",itemID=8443,objectiveID=382197,numRequired=30,numFulfilled=30,finished=true},{type="item",itemID=9978,objectiveID=382198,numRequired=1,numFulfilled=1,finished=true}},
 [3362]={{type="monster",npcID=5490,objectiveID=382383,numRequired=8,numFulfilled=8,finished=true},{type="monster",npcID=5485,objectiveID=382384,numRequired=8,numFulfilled=8,finished=true}},
 [5863]={{type="monster",npcID=5474,objectiveID=383579,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=5472,objectiveID=383580,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=12046,objectiveID=383581,numRequired=1,numFulfilled=1,finished=true}},
 [6610]={{type="item",itemID=12207,objectiveID=382882,numRequired=12,numFulfilled=12,finished=true},{type="item",itemID=7974,objectiveID=382883,numRequired=10,numFulfilled=10,finished=true},{type="item",itemID=8932,objectiveID=382884,numRequired=20,numFulfilled=20,finished=true}},
 [8365]={{type="item",itemID=20519,objectiveID=383948,numRequired=20,numFulfilled=20,finished=true}},
 [8366]={{type="monster",npcID=7855,objectiveID=383490,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=7856,objectiveID=383491,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=7857,objectiveID=383492,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=7858,objectiveID=383493,numRequired=10,numFulfilled=10,finished=true}},
 }
 for _,entry in ipairs(other[id] or {}) do if entry.objectiveID~=oid then objective[#objective+1]=entry end end
 for _,mode in ipairs({"AlliancePin","HordePin"}) do
  side=mode:find("Alliance",1,true) and "Alliance" or "Horde"
  pinned=mode:find("Pin",1,true)~=nil;native=not pinned
  AT.CancelQuestWalking();t=t+40;update()
  local a,b=painted()
  local route=AT.snapshot
  local u,v=norm(tm,tx,ty)
  local selected=route and route.selected
  local hit=selected and selected.map==tm and math.abs(selected.x-u)<1.e-7 and math.abs(selected.y-v)<1.e-7
  local k=key..":"..mode
  local want=assert(expected[k])
  assert(AT.worldStatus==want[1] and math.abs((route and route.path and route.path.yards or 0)-want[2])<1e-4
     and a==want[3] and b==want[4] and (not not hit)==want[5],k)
  if audited[key] then
   local list=route.path.waypoints
   for i=2,#list do assert(AT.IsFactionWalkSegmentSafe(list[i-1],list[i]),"opposing settlement boundary crossed") end
   local floor=z;z=z+6
   AT.CancelQuestWalking();t=t+40;update()
   local other=AT.snapshot and AT.snapshot.path
   assert(not other or math.abs(other.yards-want[2])>1,"wrong floor reused exact proof")
   z=floor
  end
  expected[k]=nil
 end
end
assert(next(expected)==nil)
print("PASS Tanaris: 22 restored reverse pin replays, 174 unchanged, hostile and floor guards")
