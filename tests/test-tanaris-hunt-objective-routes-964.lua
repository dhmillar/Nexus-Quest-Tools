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




m,world,tm,mapShown=1446,1,1446,1446
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,82,379952,8587,5,0,-7756.8,-2653.6,10.094983100891113,-7709.5,-2700.6},
 {2,82,379952,8587,5,0,-7709.5,-2700.6,16.093318939208984,-7756.8,-2653.6},
 {10,82,379952,8587,5,0,-7866.9,-2606.4,8.797954559326172,-7756.8,-2653.6},
 {13,3362,382383,5490,8,1,-8979.7,-2152.1,11.036401748657227,-8968.8,-2205},
 {14,3362,382383,5490,8,1,-8968.8,-2205,8.89604377746582,-8979.7,-2152.1},
 {15,3362,382383,5490,8,1,-8894.6,-2184.9,9.207442283630371,-8837.5,-2164.3},
 {16,3362,382383,5490,8,1,-8837.5,-2164.3,12.23953914642334,-8894.6,-2184.9},
 {17,3362,382383,5490,8,1,-8915.2,-2114.4,10.57278060913086,-8894.6,-2184.9},
 {18,3362,382383,5490,8,1,-8894.6,-2184.9,9.207442283630371,-8915.2,-2114.4},
 {19,3362,382383,5490,8,1,-8979.7,-2152.1,11.036401748657227,-8915.2,-2114.4},
 {20,3362,382383,5490,8,1,-8915.2,-2114.4,10.57278060913086,-8979.7,-2152.1},
 {21,3362,382383,5490,8,1,-8968.8,-2205,8.89604377746582,-8894.6,-2184.9},
 {22,3362,382383,5490,8,1,-8921.4,-2266.8,8.877119064331055,-8968.8,-2205},
 {23,3362,382384,5485,8,1,-8936.3,-2168,8.932771682739258,-8915.5,-2115.6},
 {24,3362,382384,5485,8,1,-8915.5,-2115.6,10.208524703979492,-8936.3,-2168},
 {25,3362,382384,5485,8,1,-8936.3,-2168,8.932771682739258,-8921.7,-2266},
 {26,3362,382384,5485,8,1,-8921.7,-2266,8.877205848693848,-8936.3,-2168},
 {27,3362,382384,5485,8,1,-8943.2,-2277.4,8.917987823486328,-8936.3,-2168},
 {28,3362,382384,5485,8,1,-8902.2,-2294.5,8.878146171569824,-8936.3,-2168},
 {29,3362,382384,5485,8,1,-8921.7,-2266,8.877205848693848,-8915.5,-2115.6},
 {30,3362,382384,5485,8,1,-8915.5,-2115.6,10.208524703979492,-8921.7,-2266},
 {31,3362,382384,5485,8,1,-8943.2,-2277.4,8.917987823486328,-8915.5,-2115.6},
 {32,3362,382384,5485,8,1,-8902.2,-2294.5,8.878146171569824,-8915.5,-2115.6},
 {33,3362,382384,5485,8,1,-8727.4,-2215.2,10.368224143981934,-8902.2,-2294.5},
 {34,3362,382384,5485,8,1,-8727.4,-2215.2,10.368224143981934,-8921.7,-2266},
 {35,5863,383579,5474,10,1,-8376.5,-2877.1,9.584407806396484,-8289.4,-2898.1},
 {36,5863,383579,5474,10,1,-8289.4,-2898.1,10.701093673706055,-8376.5,-2877.1},
 {37,5863,383579,5474,10,1,-8533.1,-2884.3,9.529905319213867,-8501.2,-3024.1},
 {38,5863,383579,5474,10,1,-8501.2,-3024.1,8.898327827453613,-8533.1,-2884.3},
 {39,5863,383579,5474,10,1,-8518.9,-2854.4,9.641922950744629,-8376.5,-2877.1},
 {40,5863,383579,5474,10,1,-8376.5,-2877.1,9.584407806396484,-8518.9,-2854.4},
 {41,5863,383579,5474,10,1,-8533.1,-2884.3,9.529905319213867,-8376.5,-2877.1},
 {42,5863,383579,5474,10,1,-8518.9,-2854.4,9.641922950744629,-8501.2,-3024.1},
 {43,5863,383579,5474,10,1,-8501.2,-3024.1,8.898327827453613,-8518.9,-2854.4},
 {44,5863,383579,5474,10,1,-8475.7,-3045.6,10.168680191040039,-8533.1,-2884.3},
 {45,5863,383579,5474,10,1,-8475.7,-3045.6,10.168680191040039,-8376.5,-2877.1},
 {46,5863,383579,5474,10,1,-8289.4,-2898.1,10.701093673706055,-8518.9,-2854.4},
 {47,5863,383580,5472,10,1,-8270.3,-2956.4,9.350030899047852,-8215,-2951.3},
 {48,5863,383580,5472,10,1,-8215,-2951.3,16.06310272216797,-8270.3,-2956.4},
 {49,5863,383580,5472,10,1,-8282.3,-2896.8,11.49747085571289,-8270.3,-2956.4},
 {50,5863,383580,5472,10,1,-8270.3,-2956.4,9.350030899047852,-8282.3,-2896.8},
 {51,5863,383580,5472,10,1,-8282.3,-2896.8,11.49747085571289,-8215,-2951.3},
 {52,5863,383580,5472,10,1,-8215,-2951.3,16.06310272216797,-8282.3,-2896.8},
 {53,5863,383580,5472,10,1,-8376.5,-2877.1,9.584407806396484,-8282.3,-2896.8},
 {54,5863,383580,5472,10,1,-8376.5,-2877.1,9.584407806396484,-8270.3,-2956.4},
 {55,5863,383580,5472,10,1,-8474.1,-3047.7,10.270580291748047,-8359.8,-3129.1},
 {56,5863,383580,5472,10,1,-8359.8,-3129.1,8.685099601745605,-8474.1,-3047.7},
 {57,5863,383580,5472,10,1,-8518.4,-2855.7,9.728415489196777,-8376.5,-2877.1},
 {58,5863,383580,5472,10,1,-8359.8,-3129.1,8.685099601745605,-8270.3,-2956.4},
 {71,8366,383490,7855,10,1,-7964.4,-5188.3,2.860175609588623,-7913.8,-5208.2},
 {72,8366,383490,7855,10,1,-7913.8,-5208.2,0.701198935508728,-7964.4,-5188.3},
 {73,8366,383490,7855,10,1,-7967.6,-5195,1.6072492599487305,-7913.8,-5208.2},
 {74,8366,383490,7855,10,1,-7913.8,-5208.2,0.701198935508728,-7967.6,-5195},
 {75,8366,383490,7855,10,1,-7970.8,-5189.6,1.9726200103759766,-7913.8,-5208.2},
 {76,8366,383490,7855,10,1,-7952.3,-5261.5,0.8583717942237854,-7913.8,-5208.2},
 {77,8366,383490,7855,10,1,-7967.6,-5195,1.6072492599487305,-7952.3,-5261.5},
 {78,8366,383490,7855,10,1,-7952.3,-5261.5,0.8583717942237854,-7967.6,-5195},
 {79,8366,383490,7855,10,1,-7964.4,-5188.3,2.860175609588623,-7952.3,-5261.5},
 {80,8366,383490,7855,10,1,-7970.8,-5189.6,1.9726200103759766,-7952.3,-5261.5},
 {81,8366,383490,7855,10,1,-7860.8,-5138.5,6.711959362030029,-7913.8,-5208.2},
 {82,8366,383490,7855,10,1,-7860.8,-5138.5,6.711959362030029,-7964.4,-5188.3},
 {83,8366,383491,7856,10,1,-7887.3,-5184,3.0418765544891357,-7871.6,-5141.8},
 {84,8366,383491,7856,10,1,-7871.6,-5141.8,6.6519951820373535,-7887.3,-5184},
 {87,8366,383491,7856,10,1,-7963.5,-5187.4,3.2119181156158447,-7941.2,-5243.1},
 {88,8366,383491,7856,10,1,-7941.2,-5243.1,0.5920336842536926,-7963.5,-5187.4},
 {89,8366,383491,7856,10,1,-7963.5,-5187.4,3.2119181156158447,-7943.6,-5250.4},
 {90,8366,383491,7856,10,1,-7943.6,-5250.4,0.5748207569122314,-7963.5,-5187.4},
 {91,8366,383491,7856,10,1,-7887.3,-5184,3.0418765544891357,-7963.5,-5187.4},
 {92,8366,383491,7856,10,1,-7941.2,-5243.1,0.5920336842536926,-7887.3,-5184},
 {93,8366,383491,7856,10,1,-7943.6,-5250.4,0.5748207569122314,-7887.3,-5184},
 {94,8366,383491,7856,10,1,-7994.7,-5330.7,1.8785184621810913,-7943.6,-5250.4},
 {95,8366,383492,7857,10,1,-8086.3,-5313,0.9717534184455872,-8055.4,-5278.1},
 {96,8366,383492,7857,10,1,-8055.4,-5278.1,0.5875707268714905,-8086.3,-5313},
 {99,8366,383492,7857,10,1,-8086.3,-5313,0.9717534184455872,-8033.2,-5353.4},
 {100,8366,383492,7857,10,1,-8033.2,-5353.4,1.4558866024017334,-8086.3,-5313},
 {101,8366,383492,7857,10,1,-8075,-5296.6,0.6133723855018616,-8033.2,-5353.4},
 {102,8366,383492,7857,10,1,-8033.2,-5353.4,1.4558866024017334,-8075,-5296.6},
}
local expected={
 ["1AlliancePin"]={"routed",67.544549253731,13,12,true},
 ["1HordePin"]={"routed",67.544549253731,13,12,true},
 ["1AllianceQuest"]={"routed",67.544549253731,13,12,true},
 ["1HordeQuest"]={"routed",67.544549253731,13,12,true},
 ["2AlliancePin"]={"routed",67.544549253731,13,12,true},
 ["2HordePin"]={"routed",67.544549253731,13,12,true},
 ["2AllianceQuest"]={"routed",67.544549253731,13,12,true},
 ["2HordeQuest"]={"routed",67.544549253731,13,12,true},
 ["10AlliancePin"]={"routed",131.22614129353,29,28,true},
 ["10HordePin"]={"routed",131.22614129353,29,28,true},
 ["10AllianceQuest"]={"routed",131.22614129353,29,28,true},
 ["10HordeQuest"]={"routed",131.22614129353,29,28,true},
 ["13AlliancePin"]={"routed",58.555499604089,22,22,true},
 ["13HordePin"]={"routed",58.555499604089,22,22,true},
 ["13AllianceQuest"]={"routed",58.555499604089,22,22,true},
 ["13HordeQuest"]={"routed",58.555499604089,22,22,true},
 ["14AlliancePin"]={"routed",59.018618905473,15,14,true},
 ["14HordePin"]={"routed",59.018618905473,15,14,true},
 ["14AllianceQuest"]={"arrival",0.0,0,0,false},
 ["14HordeQuest"]={"arrival",0.0,0,0,false},
 ["15AlliancePin"]={"routed",65.613070646766,15,14,true},
 ["15HordePin"]={"routed",65.613070646766,15,14,true},
 ["15AllianceQuest"]={"routed",65.613070646766,15,14,true},
 ["15HordeQuest"]={"routed",65.613070646766,15,14,true},
 ["16AlliancePin"]={"routed",65.613070646766,15,14,true},
 ["16HordePin"]={"routed",65.613070646766,15,14,true},
 ["16AllianceQuest"]={"routed",65.613070646766,15,14,true},
 ["16HordeQuest"]={"routed",65.613070646766,15,14,true},
 ["17AlliancePin"]={"routed",82.899215920398,21,20,true},
 ["17HordePin"]={"routed",82.899215920398,21,20,true},
 ["17AllianceQuest"]={"routed",82.899215920398,21,20,true},
 ["17HordeQuest"]={"routed",82.899215920398,21,20,true},
 ["18AlliancePin"]={"routed",82.899215920398,21,20,true},
 ["18HordePin"]={"routed",82.899215920398,21,20,true},
 ["18AllianceQuest"]={"routed",82.899215920398,21,20,true},
 ["18HordeQuest"]={"routed",82.899215920398,21,20,true},
 ["19AlliancePin"]={"routed",83.081204062961,20,20,true},
 ["19HordePin"]={"routed",83.081204062961,20,20,true},
 ["19AllianceQuest"]={"routed",83.081204062961,20,20,true},
 ["19HordeQuest"]={"routed",83.081204062961,20,20,true},
 ["20AlliancePin"]={"routed",76.870495522388,17,16,true},
 ["20HordePin"]={"routed",76.870495522388,17,16,true},
 ["20AllianceQuest"]={"arrival",0.0,0,0,false},
 ["20HordeQuest"]={"arrival",0.0,0,0,false},
 ["21AlliancePin"]={"routed",81.533468656716,19,18,true},
 ["21HordePin"]={"routed",81.533468656716,19,18,true},
 ["21AllianceQuest"]={"routed",81.533468656716,19,18,true},
 ["21HordeQuest"]={"routed",81.533468656716,19,18,true},
 ["22AlliancePin"]={"routed",75.504748258706,15,14,true},
 ["22HordePin"]={"routed",75.504748258706,15,14,true},
 ["22AllianceQuest"]={"routed",75.504748258706,15,14,true},
 ["22HordeQuest"]={"routed",75.504748258706,15,14,true},
 ["23AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["23HordePin"]={"routed",62.315844776119,15,14,true},
 ["23AllianceQuest"]={"routed",62.315844776119,15,14,true},
 ["23HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["24AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["24HordePin"]={"routed",62.315844776119,15,14,true},
 ["24AllianceQuest"]={"routed",62.315844776119,15,14,true},
 ["24HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["25AlliancePin"]={"routed",102.116839801,25,24,true},
 ["25HordePin"]={"routed",102.116839801,25,24,true},
 ["25AllianceQuest"]={"routed",102.116839801,25,24,true},
 ["25HordeQuest"]={"routed",102.116839801,25,24,true},
 ["26AlliancePin"]={"routed",102.116839801,25,24,true},
 ["26HordePin"]={"routed",102.116839801,25,24,true},
 ["26AllianceQuest"]={"routed",102.116839801,25,24,true},
 ["26HordeQuest"]={"routed",102.116839801,25,24,true},
 ["27AlliancePin"]={"routed",114.7400119403,29,28,true},
 ["27HordePin"]={"routed",114.7400119403,29,28,true},
 ["27AllianceQuest"]={"routed",114.7400119403,29,28,true},
 ["27HordeQuest"]={"routed",114.7400119403,29,28,true},
 ["28AlliancePin"]={"routed",140.55208756219,33,32,true},
 ["28HordePin"]={"routed",140.55208756219,33,32,true},
 ["28AllianceQuest"]={"routed",140.55208756219,33,32,true},
 ["28HordeQuest"]={"routed",140.55208756219,33,32,true},
 ["29AlliancePin"]={"routed",151.24378109453,39,38,true},
 ["29HordePin"]={"routed",151.24378109453,39,38,true},
 ["29AllianceQuest"]={"routed",151.24378109453,39,38,true},
 ["29HordeQuest"]={"routed",151.24378109453,39,38,true},
 ["30AlliancePin"]={"routed",151.24378109453,39,38,true},
 ["30HordePin"]={"routed",151.24378109453,39,38,true},
 ["30AllianceQuest"]={"routed",151.24378109453,39,38,true},
 ["30HordeQuest"]={"routed",151.24378109453,39,38,true},
 ["31AlliancePin"]={"routed",177.05585671642,41,42,true},
 ["31HordePin"]={"routed",177.05585671642,41,42,true},
 ["31AllianceQuest"]={"routed",177.05585671642,41,42,true},
 ["31HordeQuest"]={"routed",177.05585671642,41,42,true},
 ["32AlliancePin"]={"routed",189.67902885572,39,46,true},
 ["32HordePin"]={"routed",189.67902885572,39,46,true},
 ["32AllianceQuest"]={"routed",189.67902885572,39,46,true},
 ["32HordeQuest"]={"routed",189.67902885572,39,46,true},
 ["33AlliancePin"]={"routed",212.75960995025,41,46,true},
 ["33HordePin"]={"routed",212.75960995025,41,46,true},
 ["33AllianceQuest"]={"routed",212.75960995025,41,46,true},
 ["33HordeQuest"]={"routed",212.75960995025,41,46,true},
 ["34AlliancePin"]={"routed",233.34298109453,41,52,true},
 ["34HordePin"]={"routed",233.34298109453,41,52,true},
 ["34AllianceQuest"]={"routed",233.34298109453,41,52,true},
 ["34HordeQuest"]={"routed",233.34298109453,41,52,true},
 ["35AlliancePin"]={"routed",98.466122360705,32,32,true},
 ["35HordePin"]={"routed",98.466122360705,32,32,true},
 ["35AllianceQuest"]={"routed",98.466122360705,32,32,true},
 ["35HordeQuest"]={"routed",98.466122360705,32,32,true},
 ["36AlliancePin"]={"routed",89.493667661692,21,20,true},
 ["36HordePin"]={"routed",89.493667661692,21,20,true},
 ["36AllianceQuest"]={"arrival",0.0,0,0,false},
 ["36HordeQuest"]={"arrival",0.0,0,0,false},
 ["37AlliancePin"]={"routed",153.55176464859,32,32,true},
 ["37HordePin"]={"routed",153.55176464859,32,32,true},
 ["37AllianceQuest"]={"routed",153.55176464859,32,32,true},
 ["37HordeQuest"]={"routed",153.55176464859,32,32,true},
 ["38AlliancePin"]={"routed",151.80951243781,35,34,true},
 ["38HordePin"]={"routed",151.80951243781,35,34,true},
 ["38AllianceQuest"]={"arrival",0.0,0,0,false},
 ["38HordeQuest"]={"arrival",0.0,0,0,false},
 ["39AlliancePin"]={"routed",161.13545870647,39,38,true},
 ["39HordePin"]={"routed",161.13545870647,39,38,true},
 ["39AllianceQuest"]={"arrival",0.0,0,0,false},
 ["39HordeQuest"]={"arrival",0.0,0,0,false},
 ["40AlliancePin"]={"routed",157.29460410264,28,28,true},
 ["40HordePin"]={"routed",157.29460410264,28,28,true},
 ["40AllianceQuest"]={"routed",157.29460410264,28,28,true},
 ["40HordeQuest"]={"routed",157.29460410264,28,28,true},
 ["41AlliancePin"]={"routed",172.85466505939,30,36,true},
 ["41HordePin"]={"routed",172.85466505939,30,36,true},
 ["41AllianceQuest"]={"routed",172.85466505939,30,36,true},
 ["41HordeQuest"]={"routed",172.85466505939,30,36,true},
 ["42AlliancePin"]={"routed",177.05585671642,39,42,true},
 ["42HordePin"]={"routed",177.05585671642,39,42,true},
 ["42AllianceQuest"]={"routed",177.05585671642,39,42,true},
 ["42HordeQuest"]={"routed",177.05585671642,39,42,true},
 ["43AlliancePin"]={"routed",177.05585671642,39,42,true},
 ["43HordePin"]={"routed",177.05585671642,39,42,true},
 ["43AllianceQuest"]={"routed",177.05585671642,39,42,true},
 ["43HordeQuest"]={"routed",177.05585671642,39,42,true},
 ["44AlliancePin"]={"routed",185.58178706468,39,40,true},
 ["44HordePin"]={"routed",185.58178706468,39,40,true},
 ["44AllianceQuest"]={"arrival",0.0,0,0,false},
 ["44HordeQuest"]={"arrival",0.0,0,0,false},
 ["45AlliancePin"]={"routed",198.77069054726,39,40,true},
 ["45HordePin"]={"routed",198.77069054726,39,40,true},
 ["45AllianceQuest"]={"arrival",0.0,0,0,false},
 ["45HordeQuest"]={"arrival",0.0,0,0,false},
 ["46AlliancePin"]={"routed",255.29209950249,39,60,true},
 ["46HordePin"]={"routed",255.29209950249,39,60,true},
 ["46AllianceQuest"]={"routed",255.29209950249,39,60,true},
 ["46HordeQuest"]={"routed",255.29209950249,39,60,true},
 ["47AlliancePin"]={"routed",51.058419900498,13,12,true},
 ["47HordePin"]={"routed",51.058419900498,13,12,true},
 ["47AllianceQuest"]={"routed",51.058419900498,13,12,true},
 ["47HordeQuest"]={"routed",51.058419900498,13,12,true},
 ["48AlliancePin"]={"routed",51.058419900498,13,12,true},
 ["48HordePin"]={"routed",51.058419900498,13,12,true},
 ["48AllianceQuest"]={"routed",51.058419900498,13,12,true},
 ["48HordeQuest"]={"routed",51.058419900498,13,12,true},
 ["49AlliancePin"]={"routed",66.696185688328,14,14,true},
 ["49HordePin"]={"routed",66.696185688328,14,14,true},
 ["49AllianceQuest"]={"routed",66.696185688328,14,14,true},
 ["49HordeQuest"]={"routed",66.696185688328,14,14,true},
 ["50AlliancePin"]={"routed",66.696185688328,16,16,true},
 ["50HordePin"]={"routed",66.696185688328,16,16,true},
 ["50AllianceQuest"]={"arrival",0.0,0,0,false},
 ["50HordeQuest"]={"arrival",0.0,0,0,false},
 ["51AlliancePin"]={"routed",94.736534603761,30,30,true},
 ["51HordePin"]={"routed",94.736534603761,30,30,true},
 ["51AllianceQuest"]={"routed",94.736534603761,30,30,true},
 ["51HordeQuest"]={"routed",94.736534603761,30,30,true},
 ["52AlliancePin"]={"routed",94.73653460376,22,22,true},
 ["52HordePin"]={"routed",94.73653460376,22,22,true},
 ["52AllianceQuest"]={"arrival",0.0,0,0,false},
 ["52HordeQuest"]={"arrival",0.0,0,0,false},
 ["53AlliancePin"]={"routed",102.71476768325,22,22,true},
 ["53HordePin"]={"routed",102.71476768325,22,22,true},
 ["53AllianceQuest"]={"routed",102.71476768325,22,22,true},
 ["53HordeQuest"]={"routed",102.71476768325,22,22,true},
 ["54AlliancePin"]={"routed",141.19110566786,24,24,true},
 ["54HordePin"]={"routed",141.19110566786,24,24,true},
 ["54AllianceQuest"]={"routed",141.19110566786,24,24,true},
 ["54HordeQuest"]={"routed",141.19110566786,24,24,true},
 ["55AlliancePin"]={"routed",147.71227064677,29,28,true},
 ["55HordePin"]={"routed",147.71227064677,29,28,true},
 ["55AllianceQuest"]={"routed",147.71227064677,29,28,true},
 ["55HordeQuest"]={"routed",147.71227064677,29,28,true},
 ["56AlliancePin"]={"routed",147.71227064677,29,28,true},
 ["56HordePin"]={"routed",147.71227064677,29,28,true},
 ["56AllianceQuest"]={"routed",147.71227064677,29,28,true},
 ["56HordeQuest"]={"routed",147.71227064677,29,28,true},
 ["57AlliancePin"]={"routed",161.13545870647,39,38,true},
 ["57HordePin"]={"routed",161.13545870647,39,38,true},
 ["57AllianceQuest"]={"arrival",0.0,0,0,false},
 ["57HordeQuest"]={"arrival",0.0,0,0,false},
 ["58AlliancePin"]={"routed",214.69108855721,41,44,true},
 ["58HordePin"]={"routed",214.69108855721,41,44,true},
 ["58AllianceQuest"]={"routed",214.69108855721,41,44,true},
 ["58HordeQuest"]={"routed",214.69108855721,41,44,true},
 ["71AlliancePin"]={"routed",54.355645771144,13,12,true},
 ["71HordePin"]={"routed",54.355645771144,13,12,true},
 ["71AllianceQuest"]={"arrival",0.0,0,0,false},
 ["71HordeQuest"]={"arrival",0.0,0,0,false},
 ["72AlliancePin"]={"routed",59.602564472005,18,18,true},
 ["72HordePin"]={"routed",59.602564472005,18,18,true},
 ["72AllianceQuest"]={"routed",59.602564472005,18,18,true},
 ["72HordeQuest"]={"routed",59.602564472005,18,18,true},
 ["73AlliancePin"]={"routed",51.058419900498,13,12,true},
 ["73HordePin"]={"routed",51.058419900498,13,12,true},
 ["73AllianceQuest"]={"arrival",0.0,0,0,false},
 ["73HordeQuest"]={"arrival",0.0,0,0,false},
 ["74AlliancePin"]={"routed",60.523507480606,20,20,true},
 ["74HordePin"]={"routed",60.523507480606,20,20,true},
 ["74AllianceQuest"]={"routed",60.523507480606,20,20,true},
 ["74HordeQuest"]={"routed",60.523507480606,20,20,true},
 ["75AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["75HordePin"]={"routed",62.315844776119,15,14,true},
 ["75AllianceQuest"]={"arrival",0.0,0,0,false},
 ["75HordeQuest"]={"arrival",0.0,0,0,false},
 ["76AlliancePin"]={"routed",67.544549253731,13,12,true},
 ["76HordePin"]={"routed",67.544549253731,13,12,true},
 ["76AllianceQuest"]={"arrival",0.0,0,0,false},
 ["76HordeQuest"]={"arrival",0.0,0,0,false},
 ["77AlliancePin"]={"routed",66.978817910448,17,16,true},
 ["77HordePin"]={"routed",66.978817910448,17,16,true},
 ["77AllianceQuest"]={"routed",66.978817910448,17,16,true},
 ["77HordeQuest"]={"routed",66.978817910448,17,16,true},
 ["78AlliancePin"]={"routed",66.978817910448,17,16,true},
 ["78HordePin"]={"routed",66.978817910448,17,16,true},
 ["78AllianceQuest"]={"routed",66.978817910448,17,16,true},
 ["78HordeQuest"]={"routed",66.978817910448,17,16,true},
 ["79AlliancePin"]={"routed",74.939016915423,19,18,true},
 ["79HordePin"]={"routed",74.939016915423,19,18,true},
 ["79AllianceQuest"]={"routed",74.939016915423,19,18,true},
 ["79HordeQuest"]={"routed",74.939016915423,19,18,true},
 ["80AlliancePin"]={"routed",78.23624278607,19,18,true},
 ["80HordePin"]={"routed",78.23624278607,19,18,true},
 ["80AllianceQuest"]={"routed",78.23624278607,19,18,true},
 ["80HordeQuest"]={"routed",78.23624278607,19,18,true},
 ["81AlliancePin"]={"routed",86.762173134328,16,16,true},
 ["81HordePin"]={"routed",86.762173134328,16,16,true},
 ["81AllianceQuest"]={"arrival",0.0,0,0,false},
 ["81HordeQuest"]={"arrival",0.0,0,0,false},
 ["82AlliancePin"]={"routed",123.26594228856,26,26,true},
 ["82HordePin"]={"routed",123.26594228856,26,26,true},
 ["82AllianceQuest"]={"routed",123.26594228856,26,26,true},
 ["82HordeQuest"]={"routed",123.26594228856,26,26,true},
 ["83AlliancePin"]={"routed",54.355645771144,13,12,true},
 ["83HordePin"]={"routed",54.355645771144,13,12,true},
 ["83AllianceQuest"]={"routed",54.355645771144,13,12,true},
 ["83HordeQuest"]={"routed",54.355645771144,13,12,true},
 ["84AlliancePin"]={"routed",54.355645771144,13,12,true},
 ["84HordePin"]={"routed",54.355645771144,13,12,true},
 ["84AllianceQuest"]={"routed",54.355645771144,13,12,true},
 ["84HordeQuest"]={"routed",54.355645771144,13,12,true},
 ["87AlliancePin"]={"routed",65.613070646766,15,14,true},
 ["87HordePin"]={"routed",65.613070646766,15,14,true},
 ["87AllianceQuest"]={"routed",65.613070646766,15,14,true},
 ["87HordeQuest"]={"routed",65.613070646766,15,14,true},
 ["88AlliancePin"]={"routed",65.613070646766,15,14,true},
 ["88HordePin"]={"routed",65.613070646766,15,14,true},
 ["88AllianceQuest"]={"routed",65.613070646766,15,14,true},
 ["88HordeQuest"]={"routed",65.613070646766,15,14,true},
 ["89AlliancePin"]={"routed",73.573269651741,17,16,true},
 ["89HordePin"]={"routed",73.573269651741,17,16,true},
 ["89AllianceQuest"]={"routed",73.573269651741,17,16,true},
 ["89HordeQuest"]={"routed",73.573269651741,17,16,true},
 ["90AlliancePin"]={"routed",73.573269651741,17,16,true},
 ["90HordePin"]={"routed",73.573269651741,17,16,true},
 ["90AllianceQuest"]={"routed",73.573269651741,17,16,true},
 ["90HordeQuest"]={"routed",73.573269651741,17,16,true},
 ["91AlliancePin"]={"routed",86.196441791045,21,20,true},
 ["91HordePin"]={"routed",86.196441791045,21,20,true},
 ["91AllianceQuest"]={"routed",86.196441791045,21,20,true},
 ["91HordeQuest"]={"routed",86.196441791045,21,20,true},
 ["92AlliancePin"]={"routed",84.827831602641,14,14,true},
 ["92HordePin"]={"routed",84.827831602641,14,14,true},
 ["92AllianceQuest"]={"routed",84.827831602641,14,14,true},
 ["92HordeQuest"]={"routed",84.827831602641,14,14,true},
 ["93AlliancePin"]={"routed",91.425146268657,19,18,true},
 ["93HordePin"]={"routed",91.425146268657,19,18,true},
 ["93AllianceQuest"]={"routed",91.425146268657,19,18,true},
 ["93HordeQuest"]={"routed",91.425146268657,19,18,true},
 ["94AlliancePin"]={"routed",111.17781499675,22,22,true},
 ["94HordePin"]={"routed",111.17781499675,22,22,true},
 ["94AllianceQuest"]={"routed",111.17781499675,22,22,true},
 ["94HordeQuest"]={"routed",111.17781499675,22,22,true},
 ["95AlliancePin"]={"routed",45.029699502488,9,8,true},
 ["95HordePin"]={"routed",45.029699502488,9,8,true},
 ["95AllianceQuest"]={"routed",45.029699502488,9,8,true},
 ["95HordeQuest"]={"routed",45.029699502488,9,8,true},
 ["96AlliancePin"]={"routed",45.029699502488,9,8,true},
 ["96HordePin"]={"routed",45.029699502488,9,8,true},
 ["96AllianceQuest"]={"routed",45.029699502488,9,8,true},
 ["96HordeQuest"]={"routed",45.029699502488,9,8,true},
 ["99AlliancePin"]={"routed",64.247323383085,13,12,true},
 ["99HordePin"]={"routed",64.247323383085,13,12,true},
 ["99AllianceQuest"]={"routed",64.247323383085,13,12,true},
 ["99HordeQuest"]={"routed",64.247323383085,13,12,true},
 ["100AlliancePin"]={"routed",64.247323383085,13,12,true},
 ["100HordePin"]={"routed",64.247323383085,13,12,true},
 ["100AllianceQuest"]={"routed",64.247323383085,13,12,true},
 ["100HordeQuest"]={"routed",64.247323383085,13,12,true},
 ["101AlliancePin"]={"routed",72.20752238806,15,14,true},
 ["101HordePin"]={"routed",72.20752238806,15,14,true},
 ["101AllianceQuest"]={"routed",72.20752238806,15,14,true},
 ["101HordeQuest"]={"routed",72.20752238806,15,14,true},
 ["102AlliancePin"]={"routed",72.20752238806,15,14,true},
 ["102HordePin"]={"routed",72.20752238806,15,14,true},
 ["102AllianceQuest"]={"routed",72.20752238806,15,14,true},
 ["102HordeQuest"]={"routed",72.20752238806,15,14,true},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 local other={
 [3362]={{type="monster",npcID=5490,objectiveID=382383,numRequired=8,numFulfilled=8,finished=true},{type="monster",npcID=5485,objectiveID=382384,numRequired=8,numFulfilled=8,finished=true}},
 [5863]={{type="monster",npcID=5474,objectiveID=383579,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=5472,objectiveID=383580,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=12046,objectiveID=383581,numRequired=1,numFulfilled=1,finished=true}},
 [8365]={{type="item",itemID=20519,objectiveID=383948,numRequired=20,numFulfilled=20,finished=true}},
 [8366]={{type="monster",npcID=7855,objectiveID=383490,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=7856,objectiveID=383491,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=7857,objectiveID=383492,numRequired=10,numFulfilled=10,finished=true},{type="monster",npcID=7858,objectiveID=383493,numRequired=10,numFulfilled=10,finished=true}},
 [82]={{type="item",itemID=8587,objectiveID=379952,numRequired=5,numFulfilled=5,finished=true}},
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
   assert(AT.worldStatus==e[1] and math.abs(yards-e[2])<1.e-5 and a==e[3] and b==e[4] and (not not hit)==e[5],key.." "..mode.." Tanaris replay")
 end
end
io.flush()
local restored={[13]=true,[19]=true,[35]=true,[49]=true,[51]=true,[72]=true,[74]=true}
local checks=0
for _,r in ipairs(cases) do
 local key,oid,npc,need,monster
 key,id,oid,npc,need,monster,x,y,z,tx,ty=unpack(r)
 if restored[key] then
  assert(monster==1)
  for _,fac in ipairs({"Alliance","Horde"}) do
   for _,mode in ipairs({"normal","wrong-build","indoors","instance","wrong-npc","wrong-counter","wrong-count","already-finished","not-held","missing-marker","wrong-coordinate","ready","duplicate"}) do
    side=fac;clientBuild=mode=="wrong-build" and "71140" or "71139"
    indoors,instance=mode=="indoors",mode=="instance"
    onQuest,ready=mode~="not-held",mode=="ready"
    pinned,native=false,mode~="missing-marker"
    tx=r[10]+(mode=="wrong-coordinate" and 23 or 0)
    objective={{type="monster",npcID=mode=="wrong-npc" and 1 or npc,objectiveID=mode=="wrong-counter" and 100 or oid,numRequired=mode=="wrong-count" and need+1 or need,numFulfilled=mode=="already-finished" and need or 1,finished=mode=="already-finished"}}
    if mode=="duplicate" then objective[2]=objective[1] end
    AT.CancelQuestWalking();t=t+40;update()
    local p=AT.snapshot and AT.snapshot.path
    local proof=p and p.questSurveyPhase=="exact-item-survey" and p.questSurveyItemQuest==id and p.questSurveyItemGoal==oid
    assert(not not proof==(mode=="normal"),key.." "..fac.." "..mode.." Tanaris route proof scope")
    checks=checks+1
   end
  end
 end
end
assert(checks==182)
print("PASS Tanaris: 32 recovered both-map outcomes, 276 unchanged, 182 exact scope checks")
