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

local examples={{1,6124,1,1,1439,6809,251.2,23.83998680114746,7049.8,-373.9,39.35898208618164,{{12299,383497,10,1}}},{2,6124,1,1,1439,7049.8,-373.9,39.35898208618164,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{3,6124,1,1,1439,6809,251.2,23.83998680114746,6913,-396.3,45.84634017944336,{{12299,383497,10,1}}},{4,6124,1,1,1439,6913,-396.3,45.84634017944336,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{7,6124,1,1,1439,6809,251.2,23.83998680114746,7093,-262.7,37.10943603515625,{{12299,383497,10,1}}},{8,6124,1,1,1439,7093,-262.7,37.10943603515625,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{9,6124,1,1,1439,6782,-317,38.148460388183594,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{10,6124,1,1,1439,6809,251.2,23.83998680114746,6782,-317,38.148460388183594,{{12299,383497,10,1}}},{13,6124,1,1,1439,6809,251.2,23.83998680114746,7159.3,-134.3,20.440597534179688,{{12299,383497,10,1}}},{14,6124,1,1,1439,7159.3,-134.3,20.440597534179688,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{15,6124,1,1,1439,6809,251.2,23.83998680114746,6811.2,-250.3,41.70851135253906,{{12299,383497,10,1}}},{16,6124,1,1,1439,6811.2,-250.3,41.70851135253906,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{19,6124,1,1,1439,6913,-396.3,45.84634017944336,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{20,6124,1,1,1439,6962,57.5,15.826019287109375,6913,-396.3,45.84634017944336,{{12299,383497,10,1}}},{23,6124,1,1,1439,6962,57.5,15.826019287109375,7049.8,-373.9,39.35898208618164,{{12299,383497,10,1}}},{24,6124,1,1,1439,7049.8,-373.9,39.35898208618164,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{25,6124,1,1,1439,6782,-317,38.148460388183594,7159.3,-134.3,20.440597534179688,{{12299,383497,10,1}}},{26,6124,1,1,1439,7159.3,-134.3,20.440597534179688,6782,-317,38.148460388183594,{{12299,383497,10,1}}},{27,6124,1,1,1439,6782,-317,38.148460388183594,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{28,6124,1,1,1439,6962,57.5,15.826019287109375,6782,-317,38.148460388183594,{{12299,383497,10,1}}},{31,3761,1,1,1449,-6752.9,-926.5,-271.1066589355469,-6392.1,-1195.1,-272.1982727050781,{{11018,380578,20,0}}},{32,3761,1,1,1449,-6392.1,-1195.1,-272.1982727050781,-6752.9,-926.5,-271.1066589355469,{{11018,380578,20,0}}},{33,3761,1,1,1449,-6752.9,-926.5,-271.1066589355469,-6408.4,-1133.1,-268.5322265625,{{11018,380578,20,0}}},{34,3761,1,1,1449,-6408.4,-1133.1,-268.5322265625,-6752.9,-926.5,-271.1066589355469,{{11018,380578,20,0}}},{35,3761,1,1,1449,-6752.9,-926.5,-271.1066589355469,-6504.9,-1190.8,-272.1156005859375,{{11018,380578,20,0}}},{36,3761,1,1,1449,-6504.9,-1190.8,-272.1156005859375,-6752.9,-926.5,-271.1066589355469,{{11018,380578,20,0}}},{37,3761,1,1,1449,-6705.3,-1098,-271.8128967285156,-6392.1,-1195.1,-272.1982727050781,{{11018,380578,20,0}}},{38,3761,1,1,1449,-6392.1,-1195.1,-272.1982727050781,-6705.3,-1098,-271.8128967285156,{{11018,380578,20,0}}},{39,3761,1,1,1449,-6705.3,-1098,-271.8128967285156,-6408.4,-1133.1,-268.5322265625,{{11018,380578,20,0}}},{40,3761,1,1,1449,-6408.4,-1133.1,-268.5322265625,-6705.3,-1098,-271.8128967285156,{{11018,380578,20,0}}},{41,3761,1,1,1449,-6752.9,-926.5,-271.1066589355469,-6516.5,-1048.9,-271.25140380859375,{{11018,380578,20,0}}},{42,3761,1,1,1449,-6516.5,-1048.9,-271.25140380859375,-6752.9,-926.5,-271.1066589355469,{{11018,380578,20,0}}},{43,3761,1,1,1449,-6705.3,-1098,-271.8128967285156,-6504.9,-1190.8,-272.1156005859375,{{11018,380578,20,0}}},{44,3761,1,1,1449,-6504.9,-1190.8,-272.1156005859375,-6705.3,-1098,-271.8128967285156,{{11018,380578,20,0}}},{45,3761,1,1,1449,-6705.3,-1098,-271.8128967285156,-6516.5,-1048.9,-271.25140380859375,{{11018,380578,20,0}}},{46,3761,1,1,1449,-6516.5,-1048.9,-271.25140380859375,-6705.3,-1098,-271.8128967285156,{{11018,380578,20,0}}},{47,3761,1,1,1449,-6516.5,-1048.9,-271.25140380859375,-6392.1,-1195.1,-272.1982727050781,{{11018,380578,20,0}}},{48,3761,1,1,1449,-6392.1,-1195.1,-272.1982727050781,-6516.5,-1048.9,-271.25140380859375,{{11018,380578,20,0}}},{53,3161,1,1,1446,-8730,-3194.2,22.25027847290039,-7957.1,-3828.7,27.36301040649414,{{8443,382197,30,0},{9978,382198,1,0}}},{54,3161,1,1,1446,-7957.1,-3828.7,27.36301040649414,-8730,-3194.2,22.25027847290039,{{8443,382197,30,0},{9978,382198,1,0}}},{55,3161,1,1,1446,-8840.6,-3360.5,10.260655403137207,-7957.1,-3828.7,27.36301040649414,{{8443,382197,30,0},{9978,382198,1,0}}},{56,3161,1,1,1446,-7957.1,-3828.7,27.36301040649414,-8840.6,-3360.5,10.260655403137207,{{8443,382197,30,0},{9978,382198,1,0}}},{57,3161,1,1,1446,-8282.6,-2729.5,22.81736183166504,-7644.6,-3495,22.051219940185547,{{8443,382197,30,0},{9978,382198,1,0}}},{58,3161,1,1,1446,-7644.6,-3495,22.051219940185547,-8282.6,-2729.5,22.81736183166504,{{8443,382197,30,0},{9978,382198,1,0}}},{59,3161,1,1,1446,-8277.6,-2729.9,22.69705581665039,-7644.6,-3495,22.051219940185547,{{8443,382197,30,0},{9978,382198,1,0}}},{60,3161,1,1,1446,-7644.6,-3495,22.051219940185547,-8277.6,-2729.9,22.69705581665039,{{8443,382197,30,0},{9978,382198,1,0}}},{61,3161,1,1,1446,-8534.9,-3914.8,33.06703186035156,-7641.4,-3490.3,22.738697052001953,{{8443,382197,30,0},{9978,382198,1,0}}},{62,3161,1,1,1446,-7641.4,-3490.3,22.738697052001953,-8534.9,-3914.8,33.06703186035156,{{8443,382197,30,0},{9978,382198,1,0}}},{63,3161,1,1,1446,-7876.9,-3028.8,61.06098937988281,-7667,-3992.9,9.929457664489746,{{8443,382197,30,0},{9978,382198,1,0}}},{64,3161,1,1,1446,-7667,-3992.9,9.929457664489746,-7876.9,-3028.8,61.06098937988281,{{8443,382197,30,0},{9978,382198,1,0}}},{65,3161,1,1,1446,-8910.4,-3472.3,11.949249267578125,-8056,-2981.3,52.449424743652344,{{8443,382197,30,0},{9978,382198,1,0}}},{66,3161,1,1,1446,-8056,-2981.3,52.449424743652344,-8910.4,-3472.3,11.949249267578125,{{8443,382197,30,0},{9978,382198,1,0}}},{67,3161,1,1,1446,-8910.4,-3472.3,11.949249267578125,-8277.6,-2729.9,22.69705581665039,{{8443,382197,30,0},{9978,382198,1,0}}},{68,3161,1,1,1446,-8277.6,-2729.9,22.69705581665039,-8910.4,-3472.3,11.949249267578125,{{8443,382197,30,0},{9978,382198,1,0}}},{69,3161,1,1,1446,-8910.4,-3472.3,11.949249267578125,-8282.6,-2729.5,22.81736183166504,{{8443,382197,30,0},{9978,382198,1,0}}},{70,3161,1,1,1446,-8282.6,-2729.5,22.81736183166504,-8910.4,-3472.3,11.949249267578125,{{8443,382197,30,0},{9978,382198,1,0}}},{71,3161,1,1,1446,-8637.1,-4053.5,40.22544479370117,-7667,-3992.9,9.929457664489746,{{8443,382197,30,0},{9978,382198,1,0}}},{72,3161,1,1,1446,-7667,-3992.9,9.929457664489746,-8637.1,-4053.5,40.22544479370117,{{8443,382197,30,0},{9978,382198,1,0}}},{73,3161,1,1,1446,-8145.8,-3401,36.82417678833008,-7194.3,-3571.7,11.438395500183105,{{8443,382197,30,0},{9978,382198,1,0}}},{74,3161,1,1,1446,-7194.3,-3571.7,11.438395500183105,-8145.8,-3401,36.82417678833008,{{8443,382197,30,0},{9978,382198,1,0}}},{75,3161,1,1,1446,-8827.2,-3424.6,8.873132705688477,-7957.1,-3828.7,27.36301040649414,{{8443,382197,30,0},{9978,382198,1,0}}},{76,3161,1,1,1446,-7957.1,-3828.7,27.36301040649414,-8827.2,-3424.6,8.873132705688477,{{8443,382197,30,0},{9978,382198,1,0}}},{77,3161,1,1,1446,-7679.2,-3037.2,32.78885269165039,-7667,-3992.9,9.929457664489746,{{8443,382197,30,0},{9978,382198,1,0}}},{78,3161,1,1,1446,-7667,-3992.9,9.929457664489746,-7679.2,-3037.2,32.78885269165039,{{8443,382197,30,0},{9978,382198,1,0}}},{79,3161,1,1,1446,-8534.9,-3914.8,33.06703186035156,-7589.5,-3807.5,9.018827438354492,{{8443,382197,30,0},{9978,382198,1,0}}},{80,3161,1,1,1446,-7589.5,-3807.5,9.018827438354492,-8534.9,-3914.8,33.06703186035156,{{8443,382197,30,0},{9978,382198,1,0}}},{81,3161,1,1,1446,-8056,-2981.3,52.449424743652344,-7589.5,-3807.5,9.018827438354492,{{8443,382197,30,0},{9978,382198,1,0}}},{82,3161,1,1,1446,-7589.5,-3807.5,9.018827438354492,-8056,-2981.3,52.449424743652344,{{8443,382197,30,0},{9978,382198,1,0}}}}

-- Official 71139 observation pairs: player kill-credit poses, not claimed creature spawns.
local expected={["1:Alliance:false"]={"routed",719.81229850746,39,156,6124,true},
["1:Alliance:true"]={"routed",719.81229850746,39,156,-1,true},
["2:Alliance:false"]={"routed",716.51507263682,39,156,6124,true},
["2:Alliance:true"]={"routed",716.51507263682,39,156,-1,true},
["3:Alliance:false"]={"routed",697.53173333333,39,162,6124,true},
["3:Alliance:true"]={"routed",697.53173333333,39,162,-1,true},
["4:Alliance:false"]={"routed",699.16447931709,22,42,6124,true},
["4:Alliance:true"]={"routed",699.16447931709,22,42,-1,true},
["7:Alliance:false"]={"routed",636.11306666667,39,130,6124,true},
["7:Alliance:true"]={"routed",636.11306666667,39,130,-1,true},
["8:Alliance:false"]={"routed",632.81584079602,41,130,6124,true},
["8:Alliance:true"]={"routed",632.81584079602,41,130,-1,true},
["9:Alliance:false"]={"routed",581.66025870647,39,142,6124,true},
["9:Alliance:true"]={"routed",581.66025870647,39,142,-1,true},
["10:Alliance:false"]={"routed",578.36303283582,39,142,6124,true},
["10:Alliance:true"]={"routed",578.36303283582,39,142,-1,true},
["13:Alliance:false"]={"routed",531.83046368159,39,98,6124,true},
["13:Alliance:true"]={"routed",531.83046368159,39,98,-1,true},
["14:Alliance:false"]={"routed",528.53323781095,39,98,6124,true},
["14:Alliance:true"]={"routed",528.53323781095,39,98,-1,true},
["15:Alliance:false"]={"routed",514.68144079602,39,126,6124,true},
["15:Alliance:true"]={"routed",514.68144079602,39,126,-1,true},
["16:Alliance:false"]={"routed",517.97866666667,39,126,6124,true},
["16:Alliance:true"]={"routed",517.97866666667,39,126,-1,true},
["19:Alliance:false"]={"routed",645.46722112152,18,60,6124,true},
["19:Alliance:true"]={"routed",645.46722112152,18,60,-1,true},
["20:Alliance:false"]={"routed",483.4063761194,39,114,6124,true},
["20:Alliance:true"]={"routed",483.4063761194,39,114,-1,true},
["23:Alliance:false"]={"routed",470.7832039801,39,110,6124,true},
["23:Alliance:true"]={"routed",470.7832039801,39,110,-1,true},
["24:Alliance:false"]={"routed",470.7832039801,41,110,6124,true},
["24:Alliance:true"]={"routed",470.7832039801,41,110,-1,true},
["25:Alliance:false"]={"routed",457.92574726368,41,96,6124,true},
["25:Alliance:true"]={"routed",457.92574726368,41,96,-1,true},
["26:Alliance:false"]={"routed",457.92574726368,39,96,6124,true},
["26:Alliance:true"]={"routed",457.92574726368,39,96,-1,true},
["27:Alliance:false"]={"routed",449.96554825871,39,94,6124,true},
["27:Alliance:true"]={"routed",449.96554825871,39,94,-1,true},
["28:Alliance:false"]={"routed",449.96554825871,39,94,6124,true},
["28:Alliance:true"]={"routed",449.96554825871,39,94,-1,true},
["31:Alliance:false"]={"routed",1035.254479602,39,222,3761,true},
["31:Alliance:true"]={"routed",1035.254479602,39,222,-1,true},
["32:Alliance:false"]={"provider_missing",0,0,0,3761,false},
["32:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["33:Alliance:false"]={"routed",969.64140895522,39,208,3761,true},
["33:Alliance:true"]={"routed",969.64140895522,39,208,-1,true},
["34:Alliance:false"]={"routed",969.64140895522,39,208,3761,true},
["34:Alliance:true"]={"routed",969.64140895522,39,208,-1,true},
["35:Alliance:false"]={"routed",1012.1738985075,39,222,3761,true},
["35:Alliance:true"]={"routed",1012.1738985075,39,222,-1,true},
["36:Alliance:false"]={"routed",1012.1738985075,39,222,3761,true},
["36:Alliance:true"]={"routed",1012.1738985075,39,222,-1,true},
["37:Alliance:false"]={"routed",367.30061691542,39,84,3761,true},
["37:Alliance:true"]={"routed",367.30061691542,39,84,-1,true},
["38:Alliance:false"]={"provider_missing",0,0,0,3761,false},
["38:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["39:Alliance:false"]={"routed",311.01349253731,39,74,3761,true},
["39:Alliance:true"]={"routed",311.01349253731,39,74,-1,true},
["40:Alliance:false"]={"routed",311.01349253731,39,74,3761,true},
["40:Alliance:true"]={"routed",311.01349253731,39,74,-1,true},
["41:Alliance:false"]={"routed",865.59309054726,39,186,3761,true},
["41:Alliance:true"]={"routed",865.59309054726,39,186,-1,true},
["42:Alliance:false"]={"routed",865.59309054726,39,186,3761,true},
["42:Alliance:true"]={"routed",865.59309054726,39,186,-1,true},
["43:Alliance:false"]={"routed",238.57168557214,39,50,3761,true},
["43:Alliance:true"]={"routed",238.57168557214,39,50,-1,true},
["44:Alliance:false"]={"routed",238.57168557214,39,50,3761,true},
["44:Alliance:true"]={"routed",238.57168557214,39,50,-1,true},
["45:Alliance:false"]={"routed",210.82813134328,39,48,3761,true},
["45:Alliance:true"]={"routed",210.82813134328,39,48,-1,true},
["46:Alliance:false"]={"routed",210.82813134328,39,48,3761,true},
["46:Alliance:true"]={"routed",210.82813134328,39,48,-1,true},
["47:Alliance:false"]={"routed",210.02811542289,43,42,3761,true},
["47:Alliance:true"]={"routed",210.02811542289,43,42,-1,true},
["48:Alliance:false"]={"provider_missing",0,0,0,3761,false},
["48:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["53:Alliance:false"]={"routed",1071.8765606331,22,66,3161,true},
["53:Alliance:true"]={"routed",1071.8765606331,22,66,-1,true},
["54:Alliance:false"]={"routed",1013.5396457711,39,224,3161,false},
["54:Alliance:true"]={"routed",1047.9748139303,39,202,-1,true},
["55:Alliance:false"]={"routed",1078.1977541265,20,98,3161,true},
["55:Alliance:true"]={"routed",1078.1977541265,20,98,-1,true},
["56:Alliance:false"]={"routed",1013.5396457711,39,224,3161,false},
["56:Alliance:true"]={"routed",1066.8609910448,39,220,-1,true},
["57:Alliance:false"]={"routed",1055.7007283582,40,194,3161,true},
["57:Alliance:true"]={"routed",1055.7007283582,40,194,-1,true},
["58:Alliance:false"]={"routed",1055.7007283582,39,194,3161,true},
["58:Alliance:true"]={"routed",1055.7007283582,39,194,-1,true},
["59:Alliance:false"]={"routed",1058.9979542289,41,194,3161,true},
["59:Alliance:true"]={"routed",1058.9979542289,41,194,-1,true},
["60:Alliance:false"]={"routed",1058.9979542289,39,194,3161,true},
["60:Alliance:true"]={"routed",1058.9979542289,39,194,-1,true},
["61:Alliance:false"]={"routed",1074.2554587065,39,226,3161,true},
["61:Alliance:true"]={"routed",1074.2554587065,39,226,-1,true},
["62:Alliance:false"]={"routed",1074.2554587065,39,226,3161,true},
["62:Alliance:true"]={"routed",1074.2554587065,39,226,-1,true},
["63:Alliance:false"]={"routed",1048.9119522388,39,242,3161,true},
["63:Alliance:true"]={"routed",1048.9119522388,39,242,-1,true},
["64:Alliance:false"]={"routed",1048.9119522388,39,242,3161,true},
["64:Alliance:true"]={"routed",1048.9119522388,39,242,-1,true},
["65:Alliance:false"]={"routed",1059.3372506295,12,92,3161,true},
["65:Alliance:true"]={"routed",1059.3372506295,12,92,-1,true},
["66:Alliance:false"]={"routed",210.82813134328,39,48,3161,false},
["66:Alliance:true"]={"routed",1044.9118726368,39,212,-1,true},
["67:Alliance:false"]={"routed",1029.2652224001,18,102,3161,true},
["67:Alliance:true"]={"routed",1029.2652224001,18,102,-1,true},
["68:Alliance:false"]={"routed",202.30220099502,39,50,3161,false},
["68:Alliance:true"]={"routed",1010.1052975124,39,190,-1,true},
["69:Alliance:false"]={"routed",1025.262217225,22,106,3161,true},
["69:Alliance:true"]={"routed",1025.262217225,22,106,-1,true},
["70:Alliance:false"]={"routed",194.34200199005,39,48,3161,false},
["70:Alliance:true"]={"routed",1002.1450985075,39,188,-1,true},
["71:Alliance:false"]={"routed",997.52208557214,41,244,3161,true},
["71:Alliance:true"]={"routed",997.52208557214,41,244,-1,true},
["72:Alliance:false"]={"routed",997.52208557214,39,244,3161,true},
["72:Alliance:true"]={"routed",997.52208557214,39,244,-1,true},
["73:Alliance:false"]={"routed",1024.4656238806,39,240,3161,true},
["73:Alliance:true"]={"routed",1024.4656238806,39,240,-1,true},
["74:Alliance:false"]={"routed",1024.4656238806,39,240,3161,true},
["74:Alliance:true"]={"routed",1024.4656238806,39,240,-1,true},
["75:Alliance:false"]={"routed",1039.976520757,10,96,3161,true},
["75:Alliance:true"]={"routed",1039.976520757,10,96,-1,true},
["76:Alliance:false"]={"routed",1013.5396457711,39,224,3161,false},
["76:Alliance:true"]={"routed",1035.8202109453,39,218,-1,true},
["77:Alliance:false"]={"routed",965.11555820896,39,240,3161,true},
["77:Alliance:true"]={"routed",965.11555820896,39,240,-1,true},
["78:Alliance:false"]={"routed",965.11555820896,39,240,3161,true},
["78:Alliance:true"]={"routed",965.11555820896,39,240,-1,true},
["79:Alliance:false"]={"routed",990.12761791045,39,238,3161,true},
["79:Alliance:true"]={"routed",990.12761791045,39,238,-1,true},
["80:Alliance:false"]={"routed",990.12761791045,39,238,3161,true},
["80:Alliance:true"]={"routed",990.12761791045,39,238,-1,true},
["81:Alliance:false"]={"routed",1022.3970228856,39,208,3161,true},
["81:Alliance:true"]={"routed",1022.3970228856,39,208,-1,true},
["82:Alliance:false"]={"routed",1022.3970228856,39,208,3161,true},
["82:Alliance:true"]={"routed",1022.3970228856,39,208,-1,true},
["1:Horde:false"]={"routed",719.81229850746,39,156,6124,true},
["1:Horde:true"]={"routed",719.81229850746,39,156,-1,true},
["2:Horde:false"]={"routed",716.51507263682,39,156,6124,true},
["2:Horde:true"]={"routed",716.51507263682,39,156,-1,true},
["3:Horde:false"]={"routed",697.53173333333,39,162,6124,true},
["3:Horde:true"]={"routed",697.53173333333,39,162,-1,true},
["4:Horde:false"]={"provider_missing",0,0,0,6124,false},
["4:Horde:true"]={"routed",699.16448223322,146,626,-1,true},
["7:Horde:false"]={"routed",636.11306666667,39,130,6124,true},
["7:Horde:true"]={"routed",636.11306666667,39,130,-1,true},
["8:Horde:false"]={"routed",632.81584079602,41,130,6124,true},
["8:Horde:true"]={"routed",632.81584079602,41,130,-1,true},
["9:Horde:false"]={"routed",581.66025870647,39,142,6124,true},
["9:Horde:true"]={"routed",581.66025870647,39,142,-1,true},
["10:Horde:false"]={"routed",578.36303283582,39,142,6124,true},
["10:Horde:true"]={"routed",578.36303283582,39,142,-1,true},
["13:Horde:false"]={"routed",531.83046368159,39,98,6124,true},
["13:Horde:true"]={"routed",531.83046368159,39,98,-1,true},
["14:Horde:false"]={"routed",528.53323781095,39,98,6124,true},
["14:Horde:true"]={"routed",528.53323781095,39,98,-1,true},
["15:Horde:false"]={"routed",514.68144079602,39,126,6124,true},
["15:Horde:true"]={"routed",514.68144079602,39,126,-1,true},
["16:Horde:false"]={"routed",517.97866666667,39,126,6124,true},
["16:Horde:true"]={"routed",517.97866666667,39,126,-1,true},
["19:Horde:false"]={"provider_missing",0,0,0,6124,false},
["19:Horde:true"]={"routed",645.46722513615,146,566,-1,true},
["20:Horde:false"]={"routed",483.4063761194,39,114,6124,true},
["20:Horde:true"]={"routed",483.4063761194,39,114,-1,true},
["23:Horde:false"]={"routed",470.7832039801,39,110,6124,true},
["23:Horde:true"]={"routed",470.7832039801,39,110,-1,true},
["24:Horde:false"]={"routed",470.7832039801,41,110,6124,true},
["24:Horde:true"]={"routed",470.7832039801,41,110,-1,true},
["25:Horde:false"]={"routed",457.92574726368,41,96,6124,true},
["25:Horde:true"]={"routed",457.92574726368,41,96,-1,true},
["26:Horde:false"]={"routed",457.92574726368,39,96,6124,true},
["26:Horde:true"]={"routed",457.92574726368,39,96,-1,true},
["27:Horde:false"]={"routed",449.96554825871,39,94,6124,true},
["27:Horde:true"]={"routed",449.96554825871,39,94,-1,true},
["28:Horde:false"]={"routed",449.96554825871,39,94,6124,true},
["28:Horde:true"]={"routed",449.96554825871,39,94,-1,true},
["31:Horde:false"]={"routed",1035.254479602,39,222,3761,true},
["31:Horde:true"]={"routed",1035.254479602,39,222,-1,true},
["32:Horde:false"]={"routed",1015.7802991996,12,128,3761,true},
["32:Horde:true"]={"routed",1015.7802991996,12,128,-1,true},
["33:Horde:false"]={"routed",969.64140895522,39,208,3761,true},
["33:Horde:true"]={"routed",969.64140895522,39,208,-1,true},
["34:Horde:false"]={"routed",969.64140895522,39,208,3761,true},
["34:Horde:true"]={"routed",969.64140895522,39,208,-1,true},
["35:Horde:false"]={"routed",1012.1738985075,39,222,3761,true},
["35:Horde:true"]={"routed",1012.1738985075,39,222,-1,true},
["36:Horde:false"]={"routed",1012.1738985075,39,222,3761,true},
["36:Horde:true"]={"routed",1012.1738985075,39,222,-1,true},
["37:Horde:false"]={"routed",367.30061691542,39,84,3761,true},
["37:Horde:true"]={"routed",367.30061691542,39,84,-1,true},
["38:Horde:false"]={"routed",364.19551320062,28,50,3761,true},
["38:Horde:true"]={"routed",364.19551320062,28,50,-1,true},
["39:Horde:false"]={"routed",311.01349253731,39,74,3761,true},
["39:Horde:true"]={"routed",311.01349253731,39,74,-1,true},
["40:Horde:false"]={"routed",311.01349253731,39,74,3761,true},
["40:Horde:true"]={"routed",311.01349253731,39,74,-1,true},
["41:Horde:false"]={"routed",865.59309054726,39,186,3761,true},
["41:Horde:true"]={"routed",865.59309054726,39,186,-1,true},
["42:Horde:false"]={"routed",865.59309054726,39,186,3761,true},
["42:Horde:true"]={"routed",865.59309054726,39,186,-1,true},
["43:Horde:false"]={"routed",238.57168557214,39,50,3761,true},
["43:Horde:true"]={"routed",238.57168557214,39,50,-1,true},
["44:Horde:false"]={"routed",238.57168557214,39,50,3761,true},
["44:Horde:true"]={"routed",238.57168557214,39,50,-1,true},
["45:Horde:false"]={"routed",210.82813134328,39,48,3761,true},
["45:Horde:true"]={"routed",210.82813134328,39,48,-1,true},
["46:Horde:false"]={"routed",210.82813134328,39,48,3761,true},
["46:Horde:true"]={"routed",210.82813134328,39,48,-1,true},
["47:Horde:false"]={"routed",210.02811542289,43,42,3761,true},
["47:Horde:true"]={"routed",210.02811542289,43,42,-1,true},
["48:Horde:false"]={"routed",209.28953596356,28,28,3761,true},
["48:Horde:true"]={"routed",209.28953596356,28,28,-1,true},
["53:Horde:false"]={"routed",1071.8765606331,22,66,3161,true},
["53:Horde:true"]={"routed",1071.8765606331,22,66,-1,true},
["54:Horde:false"]={"routed",1013.5396457711,39,224,3161,false},
["54:Horde:true"]={"routed",1047.9748139303,39,202,-1,true},
["55:Horde:false"]={"routed",1078.1977541265,20,98,3161,true},
["55:Horde:true"]={"routed",1078.1977541265,20,98,-1,true},
["56:Horde:false"]={"routed",1013.5396457711,39,224,3161,false},
["56:Horde:true"]={"routed",1066.8609910448,39,220,-1,true},
["57:Horde:false"]={"routed",1055.7007283582,40,194,3161,true},
["57:Horde:true"]={"routed",1055.7007283582,40,194,-1,true},
["58:Horde:false"]={"routed",1055.7007283582,39,194,3161,true},
["58:Horde:true"]={"routed",1055.7007283582,39,194,-1,true},
["59:Horde:false"]={"routed",1058.9979542289,41,194,3161,true},
["59:Horde:true"]={"routed",1058.9979542289,41,194,-1,true},
["60:Horde:false"]={"routed",1058.9979542289,39,194,3161,true},
["60:Horde:true"]={"routed",1058.9979542289,39,194,-1,true},
["61:Horde:false"]={"routed",1074.2554587065,39,226,3161,true},
["61:Horde:true"]={"routed",1074.2554587065,39,226,-1,true},
["62:Horde:false"]={"routed",1074.2554587065,39,226,3161,true},
["62:Horde:true"]={"routed",1074.2554587065,39,226,-1,true},
["63:Horde:false"]={"routed",1048.9119522388,39,242,3161,true},
["63:Horde:true"]={"routed",1048.9119522388,39,242,-1,true},
["64:Horde:false"]={"routed",1048.9119522388,39,242,3161,true},
["64:Horde:true"]={"routed",1048.9119522388,39,242,-1,true},
["65:Horde:false"]={"routed",1059.3372506295,12,92,3161,true},
["65:Horde:true"]={"routed",1059.3372506295,12,92,-1,true},
["66:Horde:false"]={"routed",210.82813134328,39,48,3161,false},
["66:Horde:true"]={"routed",1044.9118726368,39,212,-1,true},
["67:Horde:false"]={"routed",1029.2652224001,18,102,3161,true},
["67:Horde:true"]={"routed",1029.2652224001,18,102,-1,true},
["68:Horde:false"]={"routed",202.30220099502,39,50,3161,false},
["68:Horde:true"]={"routed",1010.1052975124,39,190,-1,true},
["69:Horde:false"]={"routed",1025.262217225,22,106,3161,true},
["69:Horde:true"]={"routed",1025.262217225,22,106,-1,true},
["70:Horde:false"]={"routed",194.34200199005,39,48,3161,false},
["70:Horde:true"]={"routed",1002.1450985075,39,188,-1,true},
["71:Horde:false"]={"routed",997.52208557214,41,244,3161,true},
["71:Horde:true"]={"routed",997.52208557214,41,244,-1,true},
["72:Horde:false"]={"routed",997.52208557214,39,244,3161,true},
["72:Horde:true"]={"routed",997.52208557214,39,244,-1,true},
["73:Horde:false"]={"routed",1024.4656238806,39,240,3161,true},
["73:Horde:true"]={"routed",1024.4656238806,39,240,-1,true},
["74:Horde:false"]={"routed",1024.4656238806,39,240,3161,true},
["74:Horde:true"]={"routed",1024.4656238806,39,240,-1,true},
["75:Horde:false"]={"routed",1039.976520757,10,96,3161,true},
["75:Horde:true"]={"routed",1039.976520757,10,96,-1,true},
["76:Horde:false"]={"routed",1013.5396457711,39,224,3161,false},
["76:Horde:true"]={"routed",1035.8202109453,39,218,-1,true},
["77:Horde:false"]={"routed",965.11555820896,39,240,3161,true},
["77:Horde:true"]={"routed",965.11555820896,39,240,-1,true},
["78:Horde:false"]={"routed",965.11555820896,39,240,3161,true},
["78:Horde:true"]={"routed",965.11555820896,39,240,-1,true},
["79:Horde:false"]={"routed",990.12761791045,39,238,3161,true},
["79:Horde:true"]={"routed",990.12761791045,39,238,-1,true},
["80:Horde:false"]={"routed",990.12761791045,39,238,3161,true},
["80:Horde:true"]={"routed",990.12761791045,39,238,-1,true},
["81:Horde:false"]={"routed",1022.3970228856,39,208,3161,true},
["81:Horde:true"]={"routed",1022.3970228856,39,208,-1,true},
["82:Horde:false"]={"routed",1022.3970228856,39,208,3161,true},
["82:Horde:true"]={"routed",1022.3970228856,39,208,-1,true}}
-- Current independently surveyed manual routes added after this fixture.
-- Recognize only the exact new pin-only admissions, not any nearby row or an
-- active/turn-in target. Archived predecessors still assert provider_missing.
local laterUnGoroPins={
 [32]={-6752.9,-926.5,{"routed",1015.7802874839,12,124,-1,true}},
 [38]={-6705.3,-1098,{"routed",364.19551612955,30,46,-1,true}},
 [48]={-6516.5,-1048.9,{"routed",209.28953596356,28,28,-1,true}},
}
local function signedUnGoroPin(i)
 local allowance=laterUnGoroPins[i]
 if not allowance then return end
 local h=AT.NQTDB.NativeSurveyLegs and AT.NQTDB.NativeSurveyLegs[1449]
 if not h or h.world~=1 or h.side~=1 or h.build~="71139" then return end
 for _,l in ipairs(h.legs)do
  local a,b=l[1],l[2]
  if l.pinOnly==true and l.forwardOnly==true and not l.questOnly and not l.returnQuest
   and a[4]==-6392.1 and a[5]==-1195.1 and b[4]==allowance[1] and b[5]==allowance[2] then return allowance[3] end
 end
end

local changed={[4]=true,[19]=true,[32]=true,[38]=true,[48]=true,[53]=true,[55]=true,[65]=true,[67]=true,[69]=true,[75]=true}

m,tm,mapShown,world=1439,1439,1439,1
local pinned=false
C_Map.HasUserWaypoint=function() return pinned end
C_Map.GetUserWaypoint=function() if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function sample()
 AT.CancelQuestWalking(); t=t+40; update()
 local a,b=painted()
 local p=AT.snapshot and AT.snapshot.path
 local dst=AT.snapshot and AT.snapshot.selected
 local nx,ny=norm(tm,tx,ty)
 local hit=dst and dst.map==tm and math.abs(dst.x-nx)<1e-7 and math.abs(dst.y-ny)<1e-7
 return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit
end
local function guarded(q,srcX,srcY,targetX,targetY)
 local before={sample()}
 local j,found
 for k,l in ipairs(q.legs) do local a,b=l[1],l[2]
  if l.forwardOnly and not l.pinOnly and not l.questOnly and a[4]==srcX and a[5]==srcY and b[4]==targetX and b[5]==targetY then j=k;found=table.remove(q.legs,k);break end
 end
 assert(found,"exact Kalimdor guard record missing")
 local prior={sample()}
 table.insert(q.legs,j,found)
 for i,a in ipairs(before) do assert(a==prior[i],"invalid signed-cell condition changed runtime output") end
end
for _,s in ipairs({"Alliance","Horde"}) do side=s
 for _,row in ipairs(examples) do
  local i,priorIndex,activeIndex,targetZ,units
  i,id,priorIndex,activeIndex,m,x,y,z,tx,ty,targetZ,units=unpack(row);tm=m;mapShown=m;local chartMap=m
  for _,pin in ipairs({false,true}) do
   pinned=pin; native=not pin; objective={}
   for j,unit in ipairs(units) do objective[j]={type=unit[4]==1 and "monster" or "item",creatureID=unit[4]==1 and unit[1] or nil,itemID=unit[4]==0 and unit[1] or nil,objectiveID=unit[2],numRequired=unit[3],numFulfilled=j==activeIndex and 1 or unit[3],finished=j~=activeIndex,text="Monsters slain"} end
   assert(priorIndex==activeIndex and not objective[activeIndex].finished)
   local key=i..":"..s..":"..tostring(pin)
   local E=(s=="Alliance" and pin and id==3761 and m==1449 and x==-6392.1 and y==-1195.1
       and laterUnGoroPins[i] and tx==laterUnGoroPins[i][1] and ty==laterUnGoroPins[i][2] and signedUnGoroPin(i))
       or assert(expected[key])
   local st,Y,M,W,nav,hit=sample()
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Kalimdor objective changed: "..key)
   if changed[i] and pin and (id==3161 or (s=="Alliance" and id==6124) or (s=="Horde" and id==3761)) then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[chartMap])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 1414 or chartMap;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guarded(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=chartMap;ty=targetY;side=s
    local old=AT.NQTDB.FactionSettlementHazards; local check={[1]={},[0]=old[0]}; for _,v in ipairs(old[1]) do table.insert(check[1],v) end; table.insert(check[1],{s=="Horde" and 1 or 2,x-2,y-2,x+2,y+2}); AT.NQTDB.FactionSettlementHazards=check; local guardedStatus,d,a,b=sample(); assert(a==0 and b==0 and d==0 and guardedStatus~="routed","exact signed path ignored an opposing-faction guard"); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("Kalimdor objective hops: 11 independently surveyed same-objective directions; 238 other replay outputs and 136 guard controls unchanged")
