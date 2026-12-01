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

local examples={{1,2392.5,409.5,33.917362213134766,1970.4,-343.8,35.45219802856445,false,1},{2,2392.5,409.5,33.917362213134766,1973.1,-378.5,35.45219802856445,false,1},{3,2392.5,409.5,33.917362213134766,1984.2,-408.7,35.45219802856445,false,1},{4,2392.5,409.5,33.917362213134766,1992.4,-361.2,35.45220184326172,false,1},{5,2392.5,409.5,33.917362213134766,1995.4,-387.8,35.45219802856445,false,1},{6,2363.8,442.9,33.52824401855469,1954.9,-350.2,35.45220184326172,false,1},{7,2365.8,430.7,33.55153274536133,1954.9,-350.2,35.45220184326172,false,1},{8,2405.9,376.1,33.94693374633789,1954.9,-350.2,35.45220184326172,false,1},{9,2363.8,442.9,33.52824401855469,1964.8,-352,35.45220184326172,false,1},{10,2365.8,430.7,33.55153274536133,1964.8,-352,35.45220184326172,false,1},{11,2405.9,376.1,33.94693374633789,1964.8,-352,35.45220184326172,false,1},{12,2363.8,442.9,33.52824401855469,1973.4,-327.7,35.996463775634766,false,1},{13,2365.8,430.7,33.55153274536133,1973.4,-327.7,35.996463775634766,false,1},{14,2405.9,376.1,33.94693374633789,1973.4,-327.7,35.996463775634766,false,1},{15,2363.8,442.9,33.52824401855469,1992.3,-345.6,35.45219802856445,false,1},{16,2365.8,430.7,33.55153274536133,1992.3,-345.6,35.45219802856445,false,1},{17,2405.9,376.1,33.94693374633789,1992.3,-345.6,35.45219802856445,false,1},{18,2363.8,442.9,33.52824401855469,2004.8,-343.9,35.45894241333008,false,1},{19,2365.8,430.7,33.55153274536133,2004.8,-343.9,35.45894241333008,false,1},{20,2405.9,376.1,33.94693374633789,2004.8,-343.9,35.45894241333008,false,1},{21,2333.6,408.1,33.91318893432617,1984.5,-418.2,35.45219802856445,false,1},{22,2340.2,416.2,33.703453063964844,1984.5,-418.2,35.45219802856445,false,1},{23,2404.3,385.9,34.1693000793457,1984.5,-418.2,35.45219802856445,false,1},{24,2333.6,408.1,33.91318893432617,2010.1,-417.5,35.45219802856445,false,1},{25,2340.2,416.2,33.703453063964844,2010.1,-417.5,35.45219802856445,false,1},{26,2404.3,385.9,34.1693000793457,2010.1,-417.5,35.45219802856445,false,1},{27,2333.6,408.1,33.91318893432617,2038.6,-349.3,35.45220184326172,false,1},{28,2340.2,416.2,33.703453063964844,2038.6,-349.3,35.45220184326172,false,1},{29,2404.3,385.9,34.1693000793457,2038.6,-349.3,35.45220184326172,false,1},{30,2333.6,408.1,33.91318893432617,2056.4,-368.5,35.45220184326172,false,1},{31,2340.2,416.2,33.703453063964844,2056.4,-368.5,35.45220184326172,false,1},{32,2404.3,385.9,34.1693000793457,2056.4,-368.5,35.45220184326172,false,1},{36,2357.6,425.4,33.55155563354492,1941,-400.7,35.45220184326172,false,1},{37,2357.6,425.4,33.55155563354492,1951.1,-444.6,35.45219802856445,false,1},{38,2357.6,425.4,33.55155563354492,1960.9,-353,35.45220184326172,false,1},{39,2357.6,425.4,33.55155563354492,1979.1,-479.1,35.386600494384766,false,1},{40,2357.6,425.4,33.55155563354492,2032.9,-483.9,40.30373001098633,false,1},{41,1970.4,-343.8,35.45219802856445,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{42,1973.1,-378.5,35.45219802856445,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{43,1984.2,-408.7,35.45219802856445,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{44,1992.4,-361.2,35.45220184326172,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{45,1995.4,-387.8,35.45219802856445,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{46,1954.9,-350.2,35.45220184326172,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{47,1964.8,-352,35.45220184326172,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{48,1973.4,-327.7,35.996463775634766,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{49,1992.3,-345.6,35.45219802856445,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{50,2004.8,-343.9,35.45894241333008,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{51,1984.5,-418.2,35.45219802856445,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{52,2010.1,-417.5,35.45219802856445,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{53,2038.6,-349.3,35.45220184326172,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{54,2056.4,-368.5,35.45220184326172,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{55,2059.5,-391.7,36.492164611816406,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{56,1941,-400.7,35.45220184326172,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{57,1951.1,-444.6,35.45219802856445,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{58,1960.9,-353,35.45220184326172,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{59,1979.1,-479.1,35.386600494384766,2357.458595819103,425.5626973998701,33.55155563354492,true,0},{60,2032.9,-483.9,40.30373001098633,2357.458595819103,425.5626973998701,33.55155563354492,true,0}}


local expected={{[1]={937.56632835821,39,190,true},[2]={969.40712437811,39,198,true},[3]={994.65346865672,39,206,true},[4]={943.59504875622,39,194,true},[5]={967.47564577114,39,200,true},[6]={967.05152519347,24,84,true},[7]={953.88879696934,22,82,true},[8]={912.3199840796,39,182,true},[9]={963.10494941777,16,92,true},[10]={949.94222119365,14,90,true},[11]={916.98295721393,39,184,true},[12]={936.17365876596,16,80,true},[13]={923.01093054183,14,78,true},[14]={889.80513432836,39,178,true},[15]={945.27776215034,28,76,true},[16]={932.11503392622,26,74,true},[17]={895.83385472637,39,182,true},[18]={940.17519747164,24,80,true},[19]={927.01246924751,22,78,true},[20]={892.53662885572,39,182,true},[21]={977.6016079602,41,210,true},[22]={980.89883383085,39,210,true},[23]={978.73307064677,39,202,true},[24]={967.70993034826,41,210,true},[25]={971.00715621891,39,210,true},[26]={968.84139303483,39,202,true},[27]={882.8792358209,41,192,true},[28]={886.17646169154,39,192,true},[29]={884.01069850746,39,184,true},[30]={900.16538109453,41,198,true},[31]={903.46260696517,39,198,true},[32]={901.29684378109,39,190,true},[36]={1011.9396139303,41,212,true},[37]={1041.2402542896,18,130,true},[38]={954.28674228856,41,200,true},[39]={1075.0554746269,41,232,true},[40]={1063.232318408,41,234,true},[41]={943.02931741294,39,198,true},[42]={974.87011343284,39,206,true},[43]={1000.1164577114,39,214,true},[44]={949.05803781095,39,202,true},[45]={972.93863482587,39,208,true},[46]={949.62376915423,39,198,true},[47]={954.28674228856,39,200,true},[48]={927.10891940299,39,194,true},[49]={933.13763980099,39,198,true},[50]={929.84041393035,39,198,true},[51]={1008.0766567164,39,216,true},[52]={998.18497910448,39,216,true},[53]={913.35428457711,39,198,true},[54]={930.64042985075,39,204,true},[55]={954.52102686567,39,210,true},[56]={1011.9396139303,39,212,true},[57]={1041.0355562099,14,114,true},[58]={954.28674228856,39,200,true},[59]={1075.0554746269,39,232,true},[60]={1063.232318408,41,234,true}},{[1]={937.56632835821,39,190,true},[2]={969.40712437811,39,198,true},[3]={994.65346865672,39,206,true},[4]={943.59504875622,39,194,true},[5]={967.47564577114,39,200,true},[6]={967.05152519347,24,84,true},[7]={953.88879696934,22,82,true},[8]={912.3199840796,39,182,true},[9]={963.10494941777,16,92,true},[10]={949.94222119365,14,90,true},[11]={916.98295721393,39,184,true},[12]={936.17365876596,16,80,true},[13]={923.01093054183,14,78,true},[14]={889.80513432836,39,178,true},[15]={945.27776215034,28,76,true},[16]={932.11503392622,26,74,true},[17]={895.83385472637,39,182,true},[18]={940.17519747164,24,80,true},[19]={927.01246924751,22,78,true},[20]={892.53662885572,39,182,true},[21]={977.6016079602,41,210,true},[22]={980.89883383085,39,210,true},[23]={978.73307064677,39,202,true},[24]={967.70993034826,41,210,true},[25]={971.00715621891,39,210,true},[26]={968.84139303483,39,202,true},[27]={882.8792358209,41,192,true},[28]={886.17646169154,39,192,true},[29]={884.01069850746,39,184,true},[30]={900.16538109453,41,198,true},[31]={903.46260696517,39,198,true},[32]={901.29684378109,39,190,true},[36]={1011.9396139303,41,212,true},[37]={1048.4433830846,41,222,true},[38]={954.28674228856,41,200,true},[39]={1075.0554746269,41,232,true},[40]={1063.232318408,41,234,true},[41]={943.02931741294,39,198,true},[42]={974.87011343284,39,206,true},[43]={1000.1164577114,39,214,true},[44]={949.05803781095,39,202,true},[45]={972.93863482587,39,208,true},[46]={949.62376915423,39,198,true},[47]={954.28674228856,39,200,true},[48]={927.10891940299,39,194,true},[49]={933.13763980099,39,198,true},[50]={929.84041393035,39,198,true},[51]={1008.0766567164,39,216,true},[52]={998.18497910448,39,216,true},[53]={913.35428457711,39,198,true},[54]={930.64042985075,39,204,true},[55]={954.52102686567,39,210,true},[56]={1011.9396139303,39,212,true},[57]={1041.0355562099,14,114,true},[58]={954.28674228856,39,200,true},[59]={1075.0554746269,39,232,true},[60]={1063.232318408,41,234,true}}}
local changed={[6]=true,[7]=true,[9]=true,[10]=true,[12]=true,[13]=true,[15]=true,[16]=true,[18]=true,[19]=true,[37]=true,[57]=true}

local changedPins={[6]=true,[7]=true,[9]=true,[10]=true,[12]=true,[13]=true,[15]=true,[16]=true,[18]=true,[19]=true,[57]=true}
id,m,world,tm,mapShown=99142,1420,0,1420,1420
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
  objective={{type="item",itemID=286204,numRequired=5,finished=turn}}
  for _,poi in ipairs(turn and {true,false} or {true}) do
   native=poi
   if modeIndex==2 then assert(AT.GetWalkingNavigationID()==-1,"native pin must own navigation") end
   local Y,M,W,status=reset();local E=assert(expected[modeIndex][num]);local goal=AT.snapshot and AT.snapshot.selected;local nx,ny=norm(1420,d,e)
   if E[1]==0 then assert(not Y and M==0 and W==0 and status=="arrival","legitimate nearby arrival is not a routed path") else
   if not E[4] then nx,ny=.5725,.5558 end
   assert(Y and M>0 and W>0 and math.abs(Y-E[1])<.01 and M==E[2] and W==E[3] and status=="routed" and goal.map==1420 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7,modeIndex==2 and "signed Tomb Weed native pin must route in both maps" or "signed Tomb Weed objective must route in both maps") end
   if (modeIndex==2 and changedPins[num] or modeIndex==1 and changed[num]) then
    local q=assert(db.HordeNativeSurveyLegs[1420])
    for j=1,6 do
     side=j==1 and "Unknown" or j==5 and "Alliance" or "Horde"; clientBuild=j==2 and "71140" or "71139"; indoors=j==3;instance=j==4
     z=c+(j==6 and 25 or 0)
     local old={}; for n=1,12 do old[n]=table.remove(q.legs) end
     local y1,m1,w1,s1=reset()
     for n=12,1,-1 do table.insert(q.legs,old[n]) end
     local y2,m2,w2,s2=reset();assert(y1==y2 and m1==m2 and w1==w2 and s1==s2,"survey leaks wrong floor, side, build or world state")
    end
    side="Horde";clientBuild="71139";indoors=false;instance=false;z=c
    if modeIndex==2 then
     tx,ty=d,e+8
     local old={};for n=1,12 do old[n]=table.remove(q.legs) end
     local y1,m1,w1,s1=reset()
     for n=12,1,-1 do table.insert(q.legs,old[n]) end
     local y2,m2,w2,s2=reset();assert(y1==y2 and m1==m2 and w1==w2 and s1==s2,"unsurveyed native pin changed")
     tx,ty=d,e
    end
    reset()
   end
  end
 end
end
