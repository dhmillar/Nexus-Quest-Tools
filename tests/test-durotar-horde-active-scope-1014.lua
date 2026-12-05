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




m,world,tm,mapShown=1411,1,1411,1411
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,806,380972,4869,1,0,933.2,-4053.2,-13.376843452453613,919.3,-4158.9},
 {2,813,380953,4886,4,0,1098,-4235.4,23.852357864379883,1059.9,-4351.2},
 {5,834,380769,4918,5,0,889.1,-4648.8,17.703887939453125,849.8,-4636.5},
 {8,837,380987,3111,4,1,119.1,-4483.7,39.1448974609375,90.3,-4483.5},
 {10,837,380989,3113,4,1,373.2,-4235.3,24.124576568603516,347.7,-4223.5},
 {11,837,380990,3114,4,1,385.5,-4237.8,25.16703987121582,366.9,-4209.2},
 {15,806,380972,4869,1,0,943.8,-4262.7,-6.37913703918457,919.3,-4158.9},
 {16,813,380953,4886,4,0,1086.7,-4225.2,19.480884552001953,1059.9,-4351.2},
 {19,834,380769,4918,5,0,904,-4614.3,16.647829055786133,849.8,-4636.5},
 {22,837,380987,3111,4,1,120.3,-4475.3,38.21897888183594,90.3,-4483.5},
 {24,837,380989,3113,4,1,375.8,-4231.2,24.53321647644043,347.7,-4223.5},
 {25,837,380990,3114,4,1,390.7,-4247.7,25.633501052856445,366.9,-4209.2},
 {29,813,380953,4886,4,0,1119.5,-4135.4,19.083782196044922,1086.7,-4225.2},
 {32,835,380644,3117,12,1,936.6,-4787.9,20.306474685668945,896.4,-4819.4},
 {33,835,380645,3118,8,1,961.4,-4740.2,28.651777267456055,967.3,-4686.4},
 {34,837,380987,3111,4,1,88.9,-4487,43.7845573425293,98.8,-4460.6},
 {35,837,380988,3112,4,1,90.3,-4483.5,43.187870025634766,119.1,-4483.7},
 {36,837,380989,3113,4,1,347.7,-4223.5,24.03015899658203,375.8,-4231.2},
 {37,837,380990,3114,4,1,347.7,-4223.5,24.03015899658203,373.2,-4235.3},
 {39,97282,475722,277665,5,0,933.2,-4053.2,-13.376843452453613,914.1,-4023.4},
 {40,813,380953,4886,4,0,1059.9,-4351.2,19.61058235168457,1086.7,-4225.2},
 {42,834,380769,4918,5,0,904,-4614.3,16.647829055786133,889.1,-4648.8},
 {45,837,380987,3111,4,1,119.1,-4483.7,39.1448974609375,98.8,-4460.6},
 {46,837,380988,3112,4,1,88.9,-4487,43.7845573425293,119.1,-4483.7},
 {47,837,380989,3113,4,1,366.9,-4209.2,26.06131362915039,385.5,-4237.8},
 {48,837,380990,3114,4,1,347.7,-4223.5,24.03015899658203,376.3,-4229.3},
 {50,97282,475722,277665,5,0,971.9,-4059.2,-13.352200508117676,914.1,-4023.4},
 {51,813,380953,4886,4,0,1119.5,-4135.4,19.083782196044922,1098,-4235.4},
 {53,834,380769,4918,5,0,889.1,-4648.8,17.703887939453125,904,-4614.3},
 {54,835,380644,3117,12,1,936.6,-4787.9,20.306474685668945,914.2,-4816.1},
 {56,837,380987,3111,4,1,134.3,-4488.8,37.69692611694336,105.3,-4663.8},
 {57,837,380988,3112,4,1,90.3,-4483.5,43.187870025634766,120.3,-4475.3},
 {58,837,380989,3113,4,1,347.7,-4223.5,24.03015899658203,385.5,-4237.8},
 {60,97282,475722,277665,5,0,914.1,-4023.4,-13.415602684020996,933.2,-4053.2},
 {61,813,380953,4886,4,0,1059.9,-4351.2,19.61058235168457,1098,-4235.4},
 {63,834,380769,4918,5,0,849.8,-4636.5,12.740117073059082,904,-4614.3},
 {65,835,380645,3118,8,1,1077.6,-4712.6,13.790234565734863,1047.2,-4764.2},
 {66,837,380987,3111,4,1,88.9,-4487,43.7845573425293,105.3,-4663.8},
 {67,837,380988,3112,4,1,88.9,-4487,43.7845573425293,120.3,-4475.3},
 {68,837,380989,3113,4,1,366.9,-4209.2,26.06131362915039,390.7,-4247.7},
 {70,97282,475722,277665,5,0,971.9,-4059.2,-13.352200508117676,933.2,-4053.2},
 {71,813,380953,4886,4,0,1086.7,-4225.2,19.480884552001953,1119.5,-4135.4},
}
local expected={
 ["1:AlliancePin"]={"routed",131.71140446985,114,114,true},
 ["1:HordePin"]={"routed",131.71140446985,114,114,true},
 ["1:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["1:HordeQuest"]={"provider_missing",0,0,0,false},
 ["2:AlliancePin"]={"routed",127.92891542289,29,28,true},
 ["2:HordePin"]={"routed",127.92891542289,29,28,true},
 ["2:AllianceQuest"]={"routed",95.522388059701,25,24,false},
 ["2:HordeQuest"]={"routed",95.522388059701,25,24,false},
 ["5:AlliancePin"]={"routed",46.184049763225,42,42,true},
 ["5:HordePin"]={"routed",46.184049763225,42,42,true},
 ["5:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["5:HordeQuest"]={"provider_missing",0,0,0,false},
 ["8:AlliancePin"]={"routed",35.738693625362,34,34,true},
 ["8:HordePin"]={"routed",35.738693625362,34,34,true},
 ["8:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["8:HordeQuest"]={"routed",35.738693625362,34,34,true},
 ["10:AlliancePin"]={"routed",30.475048756219,7,6,true},
 ["10:HordePin"]={"routed",30.475048756219,7,6,true},
 ["10:AllianceQuest"]={"arrival",0,0,0,false},
 ["10:HordeQuest"]={"arrival",0,0,0,false},
 ["11:AlliancePin"]={"routed",38.435247761194,9,8,true},
 ["11:HordePin"]={"routed",38.435247761194,9,8,true},
 ["11:AllianceQuest"]={"routed",38.435247761194,9,8,true},
 ["11:HordeQuest"]={"routed",38.435247761194,9,8,true},
 ["15:AlliancePin"]={"routed",117.72672654018,106,106,true},
 ["15:HordePin"]={"routed",117.72672654018,106,106,true},
 ["15:AllianceQuest"]={"routed",164.9984159204,35,34,false},
 ["15:HordeQuest"]={"routed",164.9984159204,35,34,false},
 ["16:AlliancePin"]={"routed",140.55208756219,33,32,true},
 ["16:HordePin"]={"routed",140.55208756219,33,32,true},
 ["16:AllianceQuest"]={"routed",82.899215920398,21,20,false},
 ["16:HordeQuest"]={"routed",82.899215920398,21,20,false},
 ["19:AlliancePin"]={"routed",66.880030210529,58,58,true},
 ["19:HordePin"]={"routed",66.880030210529,58,58,true},
 ["19:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["19:HordeQuest"]={"provider_missing",0,0,0,false},
 ["22:AlliancePin"]={"routed",31.8407960199,9,8,true},
 ["22:HordePin"]={"routed",31.8407960199,9,8,true},
 ["22:AllianceQuest"]={"arrival",0,0,0,false},
 ["22:HordeQuest"]={"arrival",0,0,0,false},
 ["24:AlliancePin"]={"routed",35.138021890547,9,8,true},
 ["24:HordePin"]={"routed",35.138021890547,9,8,true},
 ["24:AllianceQuest"]={"routed",35.138021890547,9,8,true},
 ["24:HordeQuest"]={"routed",35.138021890547,9,8,true},
 ["25:AlliancePin"]={"routed",48.647855932394,40,40,true},
 ["25:HordePin"]={"routed",48.647855932394,40,40,true},
 ["25:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["25:HordeQuest"]={"provider_missing",0,0,0,false},
 ["29:AlliancePin"]={"routed",100.75109253731,23,22,true},
 ["29:HordePin"]={"routed",100.75109253731,23,22,true},
 ["29:AllianceQuest"]={"routed",100.75109253731,23,22,true},
 ["29:HordeQuest"]={"routed",100.75109253731,23,22,true},
 ["32:AlliancePin"]={"routed",52.989898507463,11,10,true},
 ["32:HordePin"]={"routed",52.989898507463,11,10,true},
 ["32:AllianceQuest"]={"routed",52.989898507463,11,10,true},
 ["32:HordeQuest"]={"routed",52.989898507463,11,10,true},
 ["33:AlliancePin"]={"routed",71.1079678394,64,64,true},
 ["33:HordePin"]={"routed",71.1079678394,64,64,true},
 ["33:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["33:HordeQuest"]={"routed",71.1079678394,64,64,true},
 ["34:AlliancePin"]={"routed",30.837004931851,28,28,true},
 ["34:HordePin"]={"routed",30.837004931851,28,28,true},
 ["34:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["34:HordeQuest"]={"provider_missing",0,0,0,false},
 ["35:AlliancePin"]={"routed",35.73869362536,34,34,true},
 ["35:HordePin"]={"routed",35.73869362536,34,34,true},
 ["35:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["35:HordeQuest"]={"provider_missing",0,0,0,false},
 ["36:AlliancePin"]={"routed",35.138021890547,9,8,true},
 ["36:HordePin"]={"routed",35.138021890547,9,8,true},
 ["36:AllianceQuest"]={"arrival",0,0,0,false},
 ["36:HordeQuest"]={"arrival",0,0,0,false},
 ["37:AlliancePin"]={"routed",30.475048756219,7,6,true},
 ["37:HordePin"]={"routed",30.475048756219,7,6,true},
 ["37:AllianceQuest"]={"arrival",0,0,0,false},
 ["37:HordeQuest"]={"arrival",0,0,0,false},
 ["39:AlliancePin"]={"routed",38.634197937616,32,32,true},
 ["39:HordePin"]={"routed",38.634197937616,32,32,true},
 ["39:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["39:HordeQuest"]={"routed",38.634197937616,32,32,true},
 ["40:AlliancePin"]={"routed",137.64231445347,124,124,true},
 ["40:HordePin"]={"routed",137.64231623412,22,22,true},
 ["40:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["40:HordeQuest"]={"routed",137.64231623412,22,22,true},
 ["42:AlliancePin"]={"routed",43.195514235232,38,38,true},
 ["42:HordePin"]={"routed",43.195514235232,38,38,true},
 ["42:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["42:HordeQuest"]={"provider_missing",0,0,0,false},
 ["45:AlliancePin"]={"routed",33.385381739686,26,26,true},
 ["45:HordePin"]={"routed",33.385381739686,26,26,true},
 ["45:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["45:HordeQuest"]={"provider_missing",0,0,0,false},
 ["46:AlliancePin"]={"routed",38.401029737453,36,36,true},
 ["46:HordePin"]={"routed",38.401029737453,36,36,true},
 ["46:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["46:HordeQuest"]={"provider_missing",0,0,0,false},
 ["47:AlliancePin"]={"routed",38.435247761194,9,8,true},
 ["47:HordePin"]={"routed",38.435247761194,9,8,true},
 ["47:AllianceQuest"]={"routed",38.435247761194,9,8,true},
 ["47:HordeQuest"]={"routed",38.435247761194,9,8,true},
 ["48:AlliancePin"]={"routed",35.138021890547,9,8,true},
 ["48:HordePin"]={"routed",35.138021890547,9,8,true},
 ["48:AllianceQuest"]={"arrival",0,0,0,false},
 ["48:HordeQuest"]={"arrival",0,0,0,false},
 ["50:AlliancePin"]={"routed",78.851329915226,68,68,true},
 ["50:HordePin"]={"routed",78.851329915226,68,68,true},
 ["50:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["50:HordeQuest"]={"routed",78.851329915226,68,68,true},
 ["51:AlliancePin"]={"routed",113.37426467662,27,26,true},
 ["51:HordePin"]={"routed",113.37426467662,27,26,true},
 ["51:AllianceQuest"]={"routed",113.37426467662,27,26,true},
 ["51:HordeQuest"]={"routed",113.37426467662,27,26,true},
 ["53:AlliancePin"]={"routed",43.19551423523,38,38,true},
 ["53:HordePin"]={"routed",43.19551423523,38,38,true},
 ["53:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["53:HordeQuest"]={"provider_missing",0,0,0,false},
 ["54:AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["54:HordePin"]={"routed",41.732473631841,9,8,true},
 ["54:AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["54:HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["56:AlliancePin"]={"routed",1318.2715899263,146,1216,true},
 ["56:HordePin"]={"routed",270.92175050872,38,48,true},
 ["56:AllianceQuest"]={"routed",2825.59640199,41,642,true},
 ["56:HordeQuest"]={"routed",270.92175050872,38,48,true},
 ["57:AlliancePin"]={"routed",35.671393333929,34,34,true},
 ["57:HordePin"]={"routed",35.671393333929,34,34,true},
 ["57:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["57:HordeQuest"]={"provider_missing",0,0,0,false},
 ["58:AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["58:HordePin"]={"routed",46.395446766169,11,10,true},
 ["58:AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["58:HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["60:AlliancePin"]={"routed",38.634197937616,32,32,true},
 ["60:HordePin"]={"routed",38.461287752002,30,30,true},
 ["60:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["60:HordeQuest"]={"routed",38.461287752002,30,30,true},
 ["61:AlliancePin"]={"routed",135.01419680867,116,116,true},
 ["61:HordePin"]={"routed",134.24966722511,114,114,true},
 ["61:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["61:HordeQuest"]={"routed",134.24966722511,114,114,true},
 ["63:AlliancePin"]={"routed",66.880030210529,58,58,true},
 ["63:HordePin"]={"routed",66.880030210529,58,58,true},
 ["63:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["63:HordeQuest"]={"provider_missing",0,0,0,false},
 ["65:AlliancePin"]={"routed",64.756487458082,52,52,true},
 ["65:HordePin"]={"routed",64.756487458082,52,52,true},
 ["65:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["65:HordeQuest"]={"routed",64.756487458082,52,52,true},
 ["66:AlliancePin"]={"provider_missing",0,0,0,false},
 ["66:HordePin"]={"routed",324.39655388059,216,264,true},
 ["66:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["66:HordeQuest"]={"provider_missing",0,0,0,false},
 ["67:AlliancePin"]={"routed",38.33372944602,36,36,true},
 ["67:HordePin"]={"routed",38.33372944602,36,36,true},
 ["67:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["67:HordeQuest"]={"provider_missing",0,0,0,false},
 ["68:AlliancePin"]={"routed",48.647855932391,40,40,true},
 ["68:HordePin"]={"routed",48.647855932391,40,40,true},
 ["68:AllianceQuest"]={"routed",41.732473631841,9,8,false},
 ["68:HordeQuest"]={"routed",41.732473631841,9,8,false},
 ["70:AlliancePin"]={"routed",43.260369197592,42,42,true},
 ["70:HordePin"]={"routed",43.260369197592,42,42,true},
 ["70:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["70:HordeQuest"]={"routed",43.260369197592,42,42,true},
 ["71:AlliancePin"]={"routed",100.75109253731,23,22,true},
 ["71:HordePin"]={"routed",100.75109253731,23,22,true},
 ["71:AllianceQuest"]={"routed",100.75109253731,23,22,true},
 ["71:HordeQuest"]={"routed",100.75109253731,23,22,true},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=math.min(1,need-1),finished=false,text="Native live objective"}}
 local other={
 [806]={{type="item",itemID=4869,objectiveID=380972,numRequired=1,numFulfilled=1,finished=true}},
 [813]={{type="item",itemID=4886,objectiveID=380953,numRequired=4,numFulfilled=4,finished=true}},
 [816]={{type="item",itemID=4891,objectiveID=380707,numRequired=1,numFulfilled=1,finished=true}},
 [827]={{type="item",itemID=4871,objectiveID=380845,numRequired=6,numFulfilled=6,finished=true}},
 [834]={{type="item",itemID=4918,objectiveID=380769,numRequired=5,numFulfilled=5,finished=true}},
 [835]={{type="monster",npcID=3117,objectiveID=380644,numRequired=12,numFulfilled=12,finished=true},{type="monster",npcID=3118,objectiveID=380645,numRequired=8,numFulfilled=8,finished=true}},
 [837]={{type="monster",npcID=3111,objectiveID=380987,numRequired=4,numFulfilled=4,finished=true},{type="monster",npcID=3112,objectiveID=380988,numRequired=4,numFulfilled=4,finished=true},{type="monster",npcID=3113,objectiveID=380989,numRequired=4,numFulfilled=4,finished=true},{type="monster",npcID=3114,objectiveID=380990,numRequired=4,numFulfilled=4,finished=true}},
 [5726]={{type="item",itemID=14544,objectiveID=383869,numRequired=1,numFulfilled=1,finished=true}},
 [96825]={{type="item",itemID=275718,objectiveID=474461,numRequired=8,numFulfilled=8,finished=true}},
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
  local k=key..":"..mode
  local want=assert(expected[k])
  local yards=route and route.path and route.path.yards or 0
  assert(AT.worldStatus==want[1] and math.abs(yards-want[2])<1e-4 and a==want[3] and b==want[4] and (not not hit)==want[5],k)
  expected[k]=nil
 end
end
assert(next(expected)==nil)
local scoped={[8]=true,[33]=true,[39]=true,[50]=true,[65]=true,[70]=true}
local checks=0
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 if scoped[key] then
  for _,state in ipairs({"normal","wrong-faction","wrong-build","indoors","instance","wrong-credit","wrong-counter","wrong-count","already-finished","not-held","missing-marker","wrong-coordinate","ready","duplicate"}) do
   side=state=="wrong-faction" and "Alliance" or "Horde"
   clientBuild=state=="wrong-build" and "71140" or "71309"
   indoors,instance=state=="indoors",state=="instance"
   onQuest,ready=state~="not-held",state=="ready"
   pinned,native=false,state~="missing-marker"
   tx=r[10]+(state=="wrong-coordinate" and 23 or 0)
   local who=state=="wrong-credit" and 1 or credit
   objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and who or nil,itemID=monster==0 and who or nil,
    objectiveID=state=="wrong-counter" and 100 or oid,numRequired=state=="wrong-count" and need+1 or need,
    numFulfilled=state=="already-finished" and need or math.min(1,need-1),finished=state=="already-finished"}}
   if state=="duplicate" then objective[2]=objective[1] end
   AT.CancelQuestWalking();t=t+40;update()
   local p=AT.snapshot and AT.snapshot.path
   local proof=p and p.questSurveyPhase=="exact-objective-survey" and p.questSurveyItemQuest==id and p.questSurveyItemGoal==oid
   assert(not not proof==(state=="normal"),key.." "..state.." Durotar quest proof scope")
   checks=checks+1
  end
 end
end
assert(checks==84)
print("PASS six Durotar Horde objective routes, 162 unchanged, 84 scope guards")