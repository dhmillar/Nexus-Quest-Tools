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

local examples={{2,2351.2,438.7,33.33784484863281,2263.7,375.7,36.53548812866211,false,1},{3,2351.2,438.7,33.33784484863281,2292,423.6,34.95498275756836,false,1},{4,2351.2,438.7,33.33784484863281,2308.1,469.5,34.77204895019531,false,1},{5,2351.2,438.7,33.33784484863281,2309.5,510.4,35.96468734741211,false,1},{7,2289.8,394.9,34.068016052246094,2229.6,502.2,40.65268325805664,false,1},{10,2289.8,394.9,34.068016052246094,2259.6,436.8,37.29901885986328,false,1},{11,2289.8,394.9,34.068016052246094,2267.9,379.4,35.53246307373047,false,1},{12,2289.8,394.9,34.068016052246094,2270.2,504,34.781982421875,false,1},{13,2286.4,395.8,34.07008361816406,2230,535.8,41.536895751953125,false,1},{14,2287.1,388.8,34.18483352661133,2230,535.8,41.536895751953125,false,1},{15,2286.4,395.8,34.07008361816406,2263,439.7,35.802772521972656,false,1},{16,2287.1,388.8,34.18483352661133,2263,439.7,35.802772521972656,false,1},{17,2286.4,395.8,34.07008361816406,2271.8,504.5,35.25422286987305,false,1},{18,2287.1,388.8,34.18483352661133,2271.8,504.5,35.25422286987305,false,1},{19,2286.4,395.8,34.07008361816406,2295.8,571.7,33.74734878540039,false,1},{20,2287.1,388.8,34.18483352661133,2295.8,571.7,33.74734878540039,false,1},{21,2286.4,395.8,34.07008361816406,2301.6,525.9,36.622562408447266,false,1},{22,2287.1,388.8,34.18483352661133,2301.6,525.9,36.622562408447266,false,1},{23,2286.4,395.8,34.07008361816406,2305.9,512.3,36.58466339111328,false,1},{24,2287.1,388.8,34.18483352661133,2305.9,512.3,36.58466339111328,false,1},{25,2287.4,393.6,34.105934143066406,2257.3,459.3,35.740360260009766,false,1},{26,2338.8,391.3,33.79819869995117,2257.3,459.3,35.740360260009766,false,1},{27,2287.4,393.6,34.105934143066406,2269.9,504.1,34.781982421875,false,1},{28,2338.8,391.3,33.79819869995117,2269.9,504.1,34.781982421875,false,1},{29,2287.4,393.6,34.105934143066406,2297.9,538.6,36.44625473022461,false,1},{30,2338.8,391.3,33.79819869995117,2297.9,538.6,36.44625473022461,false,1},{33,2287.4,393.6,34.105934143066406,2305.9,515.4,36.20635223388672,false,1},{34,2338.8,391.3,33.79819869995117,2305.9,515.4,36.20635223388672,false,1},{35,2287.4,393.6,34.105934143066406,2322.1,490.2,34.29683303833008,false,1},{36,2338.8,391.3,33.79819869995117,2322.1,490.2,34.29683303833008,false,1},{37,2288.4,392.7,34.10098648071289,2224.5,502.3,43.03989791870117,false,1},{38,2288.4,392.7,34.10098648071289,2225.6,490,44.0282096862793,false,1},{40,2288.4,392.7,34.10098648071289,2245.8,371.9,39.51930618286133,false,1},{41,2288.4,392.7,34.10098648071289,2256.5,438.4,38.07810974121094,false,1},{42,2288.4,392.7,34.10098648071289,2262.2,371.8,36.7764892578125,false,1},{44,2263.7,375.7,36.53548812866211,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{45,2292,423.6,34.95498275756836,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{46,2308.1,469.5,34.77204895019531,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{47,2309.5,510.4,35.96468734741211,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{49,2229.6,502.2,40.65268325805664,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{52,2259.6,436.8,37.29901885986328,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{53,2267.9,379.4,35.53246307373047,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{54,2270.2,504,34.781982421875,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{55,2230,535.8,41.536895751953125,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{56,2263,439.7,35.802772521972656,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{57,2271.8,504.5,35.25422286987305,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{58,2295.8,571.7,33.74734878540039,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{59,2301.6,525.9,36.622562408447266,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{60,2305.9,512.3,36.58466339111328,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{61,2257.3,459.3,35.740360260009766,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{62,2269.9,504.1,34.781982421875,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{63,2297.9,538.6,36.44625473022461,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{65,2305.9,515.4,36.20635223388672,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{66,2322.1,490.2,34.29683303833008,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{67,2224.5,502.3,43.03989791870117,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{68,2225.6,490,44.0282096862793,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{70,2245.8,371.9,39.51930618286133,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{71,2256.5,438.4,38.07810974121094,2166.767357409677,449.0601967651046,67.72208404541016,true,0},{72,2262.2,371.8,36.7764892578125,2166.767357409677,449.0601967651046,67.72208404541016,true,0}}


local expected={{[2]={118.87038418303,20,20,true},[3]={90.478396024244,20,20,true},[4]={84.503312471357,28,28,true},[5]={90.56912252677,24,24,true},[7]={134.52336716418,29,28,true},[10]={52.989898507463,11,10,true},[11]={0,0,0,false},[12]={0,0,0,false},[13]={166.36416318408,37,36,true},[14]={174.32436218905,39,38,true},[15]={57.652871641791,13,12,true},[16]={65.613070646766,15,14,true},[17]={0,0,0,false},[18]={0,0,0,false},[19]={178.4216039801,39,44,true},[20]={186.38180298507,39,46,true},[21]={0,0,0,false},[22]={0,0,0,false},[23]={125.99743681592,31,30,true},[24]={133.9576358209,33,32,true},[25]={0,0,0,false},[26]={112.96615792268,26,26,true},[27]={0,0,0,false},[28]={151.22364337659,26,26,true},[29]={146.5808079602,37,36,true},[30]={175.69010945274,41,40,true},[33]={125.99743681592,31,30,true},[34]={148.51228656716,35,34,true},[35]={0,0,0,false},[36]={108.1071897006,22,22,true},[37]={0,0,0,false},[38]={0,0,0,false},[40]={0,0,0,false},[41]={0,0,0,false},[42]={0,0,0,false},[44]={133.46139340313,36,36,true},[45]={137.25486169154,33,32,false},[46]={149.87803383085,37,36,false},[47]={179.95075481742,34,34,true},[49]={104.04831840796,23,22,false},[52]={102.116839801,25,24,false},[53]={132.6951721881,38,38,true},[54]={138.63585485339,36,36,true},[55]={126.5631681592,27,26,false},[56]={106.77981293532,27,26,false},[57]={139.18634029851,30,30,false},[58]={194.10771741294,39,38,false},[59]={178.98868947533,32,32,true},[60]={169.66138905473,37,36,false},[61]={106.19960819429,26,26,true},[62]={138.65126747236,36,36,true},[63]={180.91881393035,39,38,false},[65]={169.66138905473,37,36,false},[66]={184.13253544522,34,40,true},[67]={96.485029162587,42,42,true},[68]={89.493667661692,21,20,false},[70]={121.95090378499,22,22,true},[71]={95.648775429267,18,18,true},[72]={141.11781890547,29,28,false}},{[2]={118.87038418303,20,20,true},[3]={90.478396024244,20,20,true},[4]={84.503312471357,28,28,true},[5]={90.56912252677,24,24,true},[7]={134.52336716418,29,28,true},[10]={52.989898507463,11,10,true},[11]={19.217623880597,5,4,true},[12]={110.07703880597,27,26,true},[13]={166.36416318408,37,36,true},[14]={174.32436218905,39,38,true},[15]={57.652871641791,13,12,true},[16]={65.613070646766,15,14,true},[17]={110.07703880597,27,26,true},[18]={118.03723781095,29,28,true},[19]={178.4216039801,39,44,true},[20]={186.38180298507,39,46,true},[21]={130.66040995025,33,32,true},[22]={138.62060895522,35,34,true},[23]={125.99743681592,31,30,true},[24]={133.9576358209,33,32,true},[25]={81.533468656716,19,18,true},[26]={110.64277014925,23,22,true},[27]={110.07703880597,27,26,true},[28]={139.18634029851,31,30,true},[29]={146.5808079602,37,36,true},[30]={175.69010945274,41,40,true},[33]={125.99743681592,31,30,true},[34]={148.51228656716,35,34,true},[35]={118.03723781095,29,28,true},[36]={90.859414925373,23,22,true},[37]={126.5631681592,27,26,true},[38]={110.64277014925,23,22,true},[40]={54.355645771144,13,12,true},[41]={52.989898507463,11,10,true},[42]={33.772274626866,7,6,true},[44]={133.46139340313,36,36,true},[45]={132.59188855721,31,30,true},[46]={138.62060895522,35,34,true},[47]={179.95075481742,34,34,true},[49]={92.790893532338,21,20,true},[52]={97.453866666667,23,22,true},[53]={132.6951721881,38,38,true},[54]={138.63585485339,36,36,true},[55]={115.30574328358,25,24,true},[56]={102.116839801,25,24,true},[57]={127.92891542289,28,28,true},[58]={182.85029253731,37,36,true},[59]={178.98868947533,32,32,true},[60]={158.4039641791,35,34,true},[61]={106.19960819429,26,26,true},[62]={138.65126747236,36,36,true},[63]={169.66138905473,37,36,true},[65]={158.4039641791,35,34,true},[66]={184.13253544522,34,40,true},[67]={96.485029162587,42,42,true},[68]={78.23624278607,19,18,true},[70]={121.95090378499,22,22,true},[71]={95.648775429267,18,18,true},[72]={136.45484577114,27,26,true}}}
local changed={[2]=true,[3]=true,[4]=true,[5]=true,[26]=true,[28]=true,[36]=true,[44]=true,[47]=true,[53]=true,[54]=true,[59]=true,[61]=true,[62]=true,[66]=true,[67]=true,[70]=true,[71]=true}

local changedPins={[2]=true,[3]=true,[4]=true,[5]=true,[44]=true,[47]=true,[53]=true,[54]=true,[59]=true,[61]=true,[62]=true,[66]=true,[67]=true,[70]=true,[71]=true}
id,m,world,tm,mapShown=86784,1420,0,1420,1420
local db=AT.NQTDB
local function reset() AT.CancelQuestWalking();t=t+40;update();local p=AT.snapshot and AT.snapshot.path;local m,w=painted();return p and p.yards,m,w,AT.worldStatus end
for _,modeIndex in ipairs({2,1}) do
 if modeIndex==2 then
  C_Map.HasUserWaypoint=function()return true end
  C_Map.GetUserWaypoint=function()return {uiMapID=1420,position=onMap(1420,tx,ty)} end
 else
  C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil
 end
 for _,row in ipairs(examples) do
  local num,a,b,c,d,e,f,turn,idx=unpack(row)
  x,y,z,tx,ty=a,b,c,d,e
  ready=turn;side="Horde"
  objective={{type="item",itemID=279991,numRequired=6,finished=turn}}
  for _,poi in ipairs(turn and {true,false} or {true}) do
   native=poi
   if modeIndex==2 then assert(AT.GetWalkingNavigationID()==-1,"native pin must own navigation") end
   local Y,M,W,status=reset();local E=assert(expected[modeIndex][num]);local goal=AT.snapshot and AT.snapshot.selected;local nx,ny=norm(1420,d,e)
   if E[1]==0 then assert(not Y and M==0 and W==0 and status=="arrival","legitimate nearby arrival is not a routed path") else
   if not E[4] then nx,ny=.5725,.5558 end
   assert(Y and M>0 and W>0 and math.abs(Y-E[1])<.01 and M==E[2] and W==E[3] and status=="routed" and goal.map==1420 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7,modeIndex==2 and "signed Sticks and Bones native pin must route in both maps" or "signed Sticks and Bones objective must route in both maps") end
   if (modeIndex==2 and changedPins[num] or modeIndex==1 and changed[num]) then
    local q=assert(db.HordeNativeSurveyLegs[1420])
    for j=1,6 do
     side=j==1 and "Unknown" or j==5 and "Alliance" or "Horde"; clientBuild=j==2 and "71140" or "71139"; indoors=j==3;instance=j==4
     z=c+(j==6 and 25 or 0)
     local old={}; for n=1,18 do old[n]=table.remove(q.legs) end
     local y1,m1,w1,s1=reset()
     for n=18,1,-1 do table.insert(q.legs,old[n]) end
     local y2,m2,w2,s2=reset();assert(y1==y2 and m1==m2 and w1==w2 and s1==s2,"survey leaks wrong floor, side, build or world state")
    end
    side="Horde";clientBuild="71139";indoors=false;instance=false;z=c
    if modeIndex==2 then
     tx,ty=d,e+8
     local old={};for n=1,18 do old[n]=table.remove(q.legs) end
     local y1,m1,w1,s1=reset()
     for n=18,1,-1 do table.insert(q.legs,old[n]) end
     local y2,m2,w2,s2=reset();assert(y1==y2 and m1==m2 and w1==w2 and s1==s2,"unsurveyed native pin changed")
     tx,ty=d,e
    end
    reset()
   end
  end
 end
end
