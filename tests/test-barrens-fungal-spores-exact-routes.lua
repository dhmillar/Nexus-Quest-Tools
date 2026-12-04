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



id,m,world,tm,mapShown=848,1413,1,1413,1413
local rows={{1,1,2,82.7,-2609.6,93.70111846923828,84.6,-2567.1},{-1,2,1,84.6,-2567.1,91.8204574584961,82.7,-2609.6},{2,6,7,252.9,-2347.2,214.57725524902344,254.2,-2282.5},{-2,7,6,254.2,-2282.5,213.28768920898438,252.9,-2347.2},{4,4,5,236,-2237.4,212.32948303222656,240.5,-2359.9},{-4,5,4,240.5,-2359.9,211.66195678710938,236,-2237.4},{9,2,3,131.1,-3394.6,37.59322738647461,159.2,-3436},{-9,3,2,159.2,-3436,29.603593826293945,131.1,-3394.6},{10,2,4,131.1,-3394.6,37.59322738647461,177.1,-3454.5},{-10,4,2,177.1,-3454.5,27.456178665161133,131.1,-3394.6},{11,1,4,83.3,-3614.8,28.9130916595459,177.1,-3454.5},{-11,4,1,177.1,-3454.5,27.456178665161133,83.3,-3614.8},{12,1,3,83.3,-3614.8,28.9130916595459,159.2,-3436},{-12,3,1,159.2,-3436,29.603593826293945,83.3,-3614.8},{13,1,2,83.3,-3614.8,28.9130916595459,131.1,-3394.6},{-13,2,1,131.1,-3394.6,37.59322738647461,83.3,-3614.8},{17,3,4,57,-1904.6,89.44844818115234,129.9,-1996.5},{-17,4,3,129.9,-1996.5,94.92354583740234,57,-1904.6},{18,1,4,26,-1891.2,89.58644104003906,129.9,-1996.5},{-18,4,1,129.9,-1996.5,94.92354583740234,26,-1891.2},{19,1,2,-171.8,-1838.5,94.2430419921875,-151.6,-1794},{-19,2,1,-151.6,-1794,91.67259216308594,-171.8,-1838.5},{20,2,5,-151.6,-1794,91.67259216308594,-83.2,-1651.6},{-20,5,2,-83.2,-1651.6,91.66666412353516,-151.6,-1794},{21,1,3,-171.8,-1838.5,94.2430419921875,-142.4,-2016.7},{-21,3,1,-142.4,-2016.7,91.6860580444336,-171.8,-1838.5},{22,1,4,-171.8,-1838.5,94.2430419921875,-118.1,-2015.2},{-22,4,1,-118.1,-2015.2,91.66666412353516,-171.8,-1838.5},{23,2,3,-151.6,-1794,91.67259216308594,-142.4,-2016.7},{-23,3,2,-142.4,-2016.7,91.6860580444336,-151.6,-1794},{24,2,4,-151.6,-1794,91.67259216308594,-118.1,-2015.2},{-24,4,2,-118.1,-2015.2,91.66666412353516,-151.6,-1794},{25,4,5,-118.1,-2015.2,91.66666412353516,-83.2,-1651.6},{-25,5,4,-83.2,-1651.6,91.66666412353516,-118.1,-2015.2},{26,3,5,-142.4,-2016.7,91.6860580444336,-83.2,-1651.6},{-26,5,3,-83.2,-1651.6,91.66666412353516,-142.4,-2016.7},{27,2,4,308.3,-1480.9,91.66666412353516,344,-1458.5},{-27,4,2,344,-1458.5,91.66666412353516,308.3,-1480.9},{28,2,7,308.3,-1480.9,91.66666412353516,359.1,-1448.4},{-28,7,2,359.1,-1448.4,91.66666412353516,308.3,-1480.9},{29,5,8,347.5,-1613.8,91.68714141845703,428.1,-1538.4},{-29,8,5,428.1,-1538.4,91.66666412353516,347.5,-1613.8},{30,1,8,306.5,-1486.2,91.66666412353516,428.1,-1538.4},{-30,8,1,428.1,-1538.4,91.66666412353516,306.5,-1486.2},{31,1,6,306.5,-1486.2,91.66666412353516,357.5,-1613.1},{-31,6,1,357.5,-1613.1,92.7158203125,306.5,-1486.2},{32,2,6,308.3,-1480.9,91.66666412353516,357.5,-1613.1},{-32,6,2,357.5,-1613.1,92.7158203125,308.3,-1480.9},{33,3,5,314.9,-1461.2,91.66666412353516,347.5,-1613.8},{-33,5,3,347.5,-1613.8,91.68714141845703,314.9,-1461.2},{34,5,7,347.5,-1613.8,91.68714141845703,359.1,-1448.4},{-34,7,5,359.1,-1448.4,91.66666412353516,347.5,-1613.8},{35,3,5,10.7,-1576.7,91.66666412353516,36,-1602},{-35,5,3,36,-1602,91.66670227050781,10.7,-1576.7},{36,2,3,-53.6,-1581.9,92.10755157470703,10.7,-1576.7},{-36,3,2,10.7,-1576.7,91.66666412353516,-53.6,-1581.9},{37,1,3,-54,-1576.9,92.0903549194336,10.7,-1576.7},{-37,3,1,10.7,-1576.7,91.66666412353516,-54,-1576.9},{38,2,5,-53.6,-1581.9,92.10755157470703,36,-1602},{-38,5,2,36,-1602,91.66670227050781,-53.6,-1581.9},{39,5,6,36,-1602,91.66670227050781,71.1,-1515.6},{-39,6,5,71.1,-1515.6,91.98722076416016,36,-1602},{40,1,4,-54,-1576.9,92.0903549194336,26.4,-1628.8},{-40,4,1,26.4,-1628.8,91.72193145751953,-54,-1576.9},{41,4,6,26.4,-1628.8,91.72193145751953,71.1,-1515.6},{-41,6,4,71.1,-1515.6,91.98722076416016,26.4,-1628.8},{42,2,6,-53.6,-1581.9,92.10755157470703,71.1,-1515.6},{-42,6,2,71.1,-1515.6,91.98722076416016,-53.6,-1581.9},{43,3,4,656.7,-1959,92.58271789550781,664,-2015.5},{-43,4,3,664,-2015.5,92.52151489257812,656.7,-1959},{44,3,5,656.7,-1959,92.58271789550781,665.1,-1858.9},{-44,5,3,665.1,-1858.9,93.18441009521484,656.7,-1959},{45,2,3,537.4,-1910.8,91.91108703613281,656.7,-1959},{-45,3,2,656.7,-1959,92.58271789550781,537.4,-1910.8},{46,4,5,664,-2015.5,92.52151489257812,665.1,-1858.9},{-46,5,4,665.1,-1858.9,93.18441009521484,664,-2015.5},{47,2,4,537.4,-1910.8,91.91108703613281,664,-2015.5},{-47,4,2,664,-2015.5,92.52151489257812,537.4,-1910.8},{48,1,5,470.6,-1932.2,91.66666412353516,665.1,-1858.9},{-48,5,1,665.1,-1858.9,93.18441009521484,470.6,-1932.2},{49,2,6,537.4,-1910.8,91.91108703613281,678.6,-2118.9},{-49,6,2,678.6,-2118.9,91.66666412353516,537.4,-1910.8},{50,1,6,470.6,-1932.2,91.66666412353516,678.6,-2118.9},{-50,6,1,678.6,-2118.9,91.66666412353516,470.6,-1932.2},{51,5,7,680.7,-1827.4,91.66715240478516,730.3,-1853.7},{-51,7,5,730.3,-1853.7,92.25823974609375,680.7,-1827.4},{52,6,7,720.9,-1971.8,92.61782836914062,730.3,-1853.7},{-52,7,6,730.3,-1853.7,92.25823974609375,720.9,-1971.8},{53,3,6,580.4,-1980.9,91.67897033691406,720.9,-1971.8},{-53,6,3,720.9,-1971.8,92.61782836914062,580.4,-1980.9},{54,3,4,580.4,-1980.9,91.67897033691406,666.1,-1829.3},{-54,4,3,666.1,-1829.3,91.66666412353516,580.4,-1980.9},{55,3,7,580.4,-1980.9,91.67897033691406,730.3,-1853.7},{-55,7,3,730.3,-1853.7,92.25823974609375,580.4,-1980.9},{57,2,6,475.1,-1932,91.66666412353516,720.9,-1971.8},{-57,6,2,720.9,-1971.8,92.61782836914062,475.1,-1932},{58,2,7,475.1,-1932,91.66666412353516,730.3,-1853.7},{-58,7,2,730.3,-1853.7,92.25823974609375,475.1,-1932}}
local old={
["1:Alliance"]={"routed",39.800995024876,11,10,true},
["1:Horde"]={"routed",39.800995024876,11,10,true},
["-1:Alliance"]={"routed",39.800995024876,11,10,true},
["-1:Horde"]={"routed",39.800995024876,11,10,true},
["2:Alliance"]={"routed",63.681592039801,17,16,true},
["2:Horde"]={"routed",63.681592039801,17,16,true},
["-2:Alliance"]={"routed",63.681592039801,17,16,true},
["-2:Horde"]={"routed",63.681592039801,17,16,true},
["4:Alliance"]={"routed",129.29466268657,31,30,true},
["4:Horde"]={"routed",129.29466268657,31,30,true},
["-4:Alliance"]={"routed",129.29466268657,31,30,true},
["-4:Horde"]={"routed",129.29466268657,31,30,true},
["9:Alliance"]={"routed",49.692672636816,11,10,true},
["9:Horde"]={"routed",49.692672636816,11,10,true},
["-9:Alliance"]={"routed",49.692672636816,11,10,true},
["-9:Horde"]={"routed",49.692672636816,11,10,true},
["10:Alliance"]={"routed",75.504748258706,15,14,true},
["10:Horde"]={"routed",75.504748258706,15,14,true},
["-10:Alliance"]={"routed",75.504748258706,15,14,true},
["-10:Horde"]={"routed",75.504748258706,15,14,true},
["11:Alliance"]={"routed",206.73088955224,41,42,true},
["11:Horde"]={"routed",206.73088955224,41,42,true},
["-11:Alliance"]={"routed",206.73088955224,41,42,true},
["-11:Horde"]={"routed",206.73088955224,41,42,true},
["12:Alliance"]={"routed",212.75960995025,41,46,true},
["12:Horde"]={"routed",212.75960995025,41,46,true},
["-12:Alliance"]={"routed",212.75960995025,39,46,true},
["-12:Horde"]={"routed",212.75960995025,39,46,true},
["13:Alliance"]={"routed",242.66892736318,41,56,true},
["13:Horde"]={"routed",242.66892736318,41,56,true},
["-13:Alliance"]={"routed",242.66892736318,39,56,true},
["-13:Horde"]={"routed",242.66892736318,39,56,true},
["17:Alliance"]={"provider_missing",-1,0,0,false},
["17:Horde"]={"provider_missing",-1,0,0,false},
["-17:Alliance"]={"routed",143.84931343284,33,32,true},
["-17:Horde"]={"routed",143.84931343284,33,32,true},
["18:Alliance"]={"provider_missing",-1,0,0,false},
["18:Horde"]={"provider_missing",-1,0,0,false},
["-18:Alliance"]={"routed",174.32436218905,39,38,true},
["-18:Horde"]={"routed",174.32436218905,39,38,true},
["19:Alliance"]={"routed",46.395446766169,11,10,true},
["19:Horde"]={"routed",46.395446766169,11,10,true},
["-19:Alliance"]={"routed",46.395446766169,11,10,true},
["-19:Horde"]={"routed",46.395446766169,11,10,true},
["20:Alliance"]={"routed",172.95861492537,37,36,true},
["20:Horde"]={"routed",172.95861492537,37,36,true},
["-20:Alliance"]={"routed",172.95861492537,37,36,true},
["-20:Horde"]={"routed",172.95861492537,37,36,true},
["21:Alliance"]={"routed",196.27348059701,41,46,true},
["21:Horde"]={"routed",196.27348059701,41,46,true},
["-21:Alliance"]={"routed",196.27348059701,39,46,true},
["-21:Horde"]={"routed",196.27348059701,39,46,true},
["22:Alliance"]={"routed",206.16515820896,41,46,true},
["22:Horde"]={"routed",206.16515820896,41,46,true},
["-22:Alliance"]={"routed",206.16515820896,38,46,true},
["-22:Horde"]={"routed",206.16515820896,38,46,true},
["23:Alliance"]={"routed",229.4800238806,39,56,true},
["23:Horde"]={"routed",229.4800238806,39,56,true},
["-23:Alliance"]={"routed",229.4800238806,39,56,true},
["-23:Horde"]={"routed",229.4800238806,39,56,true},
["24:Alliance"]={"routed",239.37170149254,39,56,true},
["24:Horde"]={"routed",239.37170149254,39,56,true},
["-24:Alliance"]={"routed",239.37170149254,38,56,true},
["-24:Horde"]={"routed",239.37170149254,38,56,true},
["25:Alliance"]={"routed",379.35805771144,39,92,true},
["25:Horde"]={"routed",379.35805771144,39,92,true},
["-25:Alliance"]={"routed",379.35805771144,39,92,true},
["-25:Horde"]={"routed",379.35805771144,39,92,true},
["26:Alliance"]={"routed",389.24973532338,39,92,true},
["26:Horde"]={"routed",389.24973532338,39,92,true},
["-26:Alliance"]={"routed",389.24973532338,39,92,true},
["-26:Horde"]={"routed",389.24973532338,39,92,true},
["27:Alliance"]={"routed",49.692672636816,11,10,true},
["27:Horde"]={"routed",49.692672636816,11,10,true},
["-27:Alliance"]={"routed",49.692672636816,11,10,true},
["-27:Horde"]={"routed",49.692672636816,11,10,true},
["28:Alliance"]={"routed",72.20752238806,15,14,true},
["28:Horde"]={"routed",72.20752238806,15,14,true},
["-28:Alliance"]={"routed",72.20752238806,15,14,true},
["-28:Horde"]={"routed",72.20752238806,15,14,true},
["29:Alliance"]={"routed",109.27702288557,21,20,true},
["29:Horde"]={"routed",109.27702288557,21,20,true},
["-29:Alliance"]={"routed",109.27702288557,21,20,true},
["-29:Horde"]={"routed",109.27702288557,21,20,true},
["30:Alliance"]={"routed",142.48356616915,31,30,true},
["30:Horde"]={"routed",142.48356616915,31,30,true},
["-30:Alliance"]={"routed",142.48356616915,31,30,true},
["-30:Horde"]={"routed",142.48356616915,31,30,true},
["31:Alliance"]={"routed",147.14653930348,33,32,true},
["31:Horde"]={"routed",147.14653930348,33,32,true},
["-31:Alliance"]={"routed",147.14653930348,33,32,true},
["-31:Horde"]={"routed",147.14653930348,33,32,true},
["32:Alliance"]={"routed",147.14653930348,33,32,true},
["32:Horde"]={"routed",147.14653930348,33,32,true},
["-32:Alliance"]={"routed",147.14653930348,33,32,true},
["-32:Horde"]={"routed",147.14653930348,33,32,true},
["33:Alliance"]={"routed",164.43268457711,38,38,true},
["33:Horde"]={"routed",164.43268457711,38,38,true},
["-33:Alliance"]={"routed",164.43268457711,39,38,true},
["-33:Horde"]={"routed",164.43268457711,39,38,true},
["34:Alliance"]={"routed",173.75863084577,39,42,true},
["34:Horde"]={"routed",173.75863084577,39,42,true},
["-34:Alliance"]={"routed",173.75863084577,41,42,true},
["-34:Horde"]={"routed",173.75863084577,41,42,true},
["35:Alliance"]={"routed",33.772274626866,7,6,true},
["35:Horde"]={"routed",33.772274626866,7,6,true},
["-35:Alliance"]={"routed",33.772274626866,7,6,true},
["-35:Horde"]={"routed",33.772274626866,7,6,true},
["36:Alliance"]={"routed",63.681592039801,17,16,true},
["36:Horde"]={"routed",63.681592039801,17,16,true},
["-36:Alliance"]={"routed",63.681592039801,17,16,true},
["-36:Horde"]={"routed",63.681592039801,17,16,true},
["37:Alliance"]={"routed",63.681592039801,17,16,true},
["37:Horde"]={"routed",63.681592039801,17,16,true},
["-37:Alliance"]={"routed",63.681592039801,17,16,true},
["-37:Horde"]={"routed",63.681592039801,17,16,true},
["38:Alliance"]={"routed",97.453866666667,23,22,true},
["38:Horde"]={"routed",97.453866666667,23,22,true},
["-38:Alliance"]={"routed",97.453866666667,23,22,true},
["-38:Horde"]={"routed",97.453866666667,23,22,true},
["39:Alliance"]={"routed",100.75109253731,23,22,true},
["39:Horde"]={"routed",100.75109253731,23,22,true},
["-39:Alliance"]={"routed",100.75109253731,23,22,true},
["-39:Horde"]={"routed",100.75109253731,23,22,true},
["40:Alliance"]={"routed",99.385345273632,21,20,true},
["40:Horde"]={"routed",99.385345273632,21,20,true},
["-40:Alliance"]={"routed",99.385345273632,21,20,true},
["-40:Horde"]={"routed",99.385345273632,21,20,true},
["41:Alliance"]={"routed",127.92891542289,29,28,true},
["41:Horde"]={"routed",127.92891542289,29,28,true},
["-41:Alliance"]={"routed",127.92891542289,29,28,true},
["-41:Horde"]={"routed",127.92891542289,29,28,true},
["42:Alliance"]={"routed",145.7807920398,31,30,true},
["42:Horde"]={"routed",145.7807920398,31,30,true},
["-42:Alliance"]={"routed",145.7807920398,31,30,true},
["-42:Horde"]={"routed",145.7807920398,31,30,true},
["43:Alliance"]={"routed",65.613070646766,15,14,true},
["43:Horde"]={"routed",65.613070646766,15,14,true},
["-43:Alliance"]={"routed",65.613070646766,15,14,true},
["-43:Horde"]={"routed",65.613070646766,15,14,true},
["44:Alliance"]={"routed",95.522388059701,24,24,true},
["44:Horde"]={"routed",95.522388059701,24,24,true},
["-44:Alliance"]={"routed",106.77981293532,27,26,true},
["-44:Horde"]={"routed",106.77981293532,27,26,true},
["45:Alliance"]={"routed",139.18634029851,31,30,true},
["45:Horde"]={"routed",139.18634029851,31,30,true},
["-45:Alliance"]={"routed",139.18634029851,31,30,true},
["-45:Horde"]={"routed",139.18634029851,31,30,true},
["46:Alliance"]={"routed",161.13545870647,39,38,true},
["46:Horde"]={"routed",161.13545870647,39,38,true},
["-46:Alliance"]={"routed",165.7984318408,39,40,true},
["-46:Horde"]={"routed",165.7984318408,39,40,true},
["47:Alliance"]={"routed",170.22712039801,33,32,true},
["47:Horde"]={"routed",170.22712039801,33,32,true},
["-47:Alliance"]={"routed",170.22712039801,33,32,true},
["-47:Horde"]={"routed",170.22712039801,33,32,true},
["48:Alliance"]={"routed",209.4623840796,39,46,true},
["48:Horde"]={"routed",209.4623840796,39,46,true},
["-48:Alliance"]={"routed",220.71980895522,39,48,true},
["-48:Horde"]={"routed",220.71980895522,39,48,true},
["49:Alliance"]={"routed",266.315239801,39,52,true},
["49:Horde"]={"routed",266.315239801,39,52,true},
["-49:Alliance"]={"routed",266.315239801,39,52,true},
["-49:Horde"]={"routed",266.315239801,39,52,true},
["50:Alliance"]={"routed",286.09859502488,39,52,true},
["50:Horde"]={"routed",286.09859502488,39,52,true},
["-50:Alliance"]={"routed",286.09859502488,39,52,true},
["-50:Horde"]={"routed",286.09859502488,39,52,true},
["51:Alliance"]={"routed",57.652871641791,13,12,true},
["51:Horde"]={"routed",57.652871641791,13,12,true},
["-51:Alliance"]={"routed",46.395446766169,11,10,true},
["-51:Horde"]={"routed",46.395446766169,11,10,true},
["52:Alliance"]={"routed",122.70021094527,31,30,true},
["52:Horde"]={"routed",122.70021094527,31,30,true},
["-52:Alliance"]={"routed",122.70021094527,31,30,true},
["-52:Horde"]={"routed",122.70021094527,31,30,true},
["53:Alliance"]={"routed",153.17525970149,37,36,true},
["53:Horde"]={"routed",153.17525970149,37,36,true},
["-53:Alliance"]={"routed",153.17525970149,37,36,true},
["-53:Horde"]={"routed",153.17525970149,37,36,true},
["54:Alliance"]={"routed",187.51326567164,39,38,true},
["54:Horde"]={"routed",187.51326567164,39,38,true},
["-54:Alliance"]={"routed",187.51326567164,39,38,true},
["-54:Horde"]={"routed",187.51326567164,39,38,true},
["55:Alliance"]={"routed",203.99939502488,39,38,true},
["55:Horde"]={"routed",203.99939502488,39,38,true},
["-55:Alliance"]={"routed",203.99939502488,39,38,true},
["-55:Horde"]={"routed",203.99939502488,39,38,true},
["57:Alliance"]={"routed",263.25229850746,39,62,true},
["57:Horde"]={"routed",263.25229850746,39,62,true},
["-57:Alliance"]={"routed",263.25229850746,39,62,true},
["-57:Horde"]={"routed",263.25229850746,39,62,true},
["58:Alliance"]={"routed",287.69862686567,39,64,true},
["58:Horde"]={"routed",287.69862686567,39,64,true},
["-58:Alliance"]={"routed",287.69862686567,39,64,true},
["-58:Horde"]={"routed",287.69862686567,39,64,true}
}
local gains={["17:Alliance"]=147.43763070121136,["18:Alliance"]=184.6301130161008,["17:Horde"]=147.43763070121136,["18:Horde"]=184.6301130161008}
local passes=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1413,position=onMap(1413,tx,ty)} end end
objective={{type="item",itemID=5012,objectiveID=380742,numFulfilled=1,numRequired=4,finished=false,text="Fungal Spores: 1/4"}}
for _,r in ipairs(rows) do
 local routeIndex,fromIndex,toIndex
 routeIndex,fromIndex,toIndex,x,y,z,tx,ty=unpack(r)
 for _,s in ipairs({"Alliance","Horde"})do
  side=s
  for _,pin in ipairs({true})do
   mode=pin;native=not pin;ready=false;onQuest=s=="Horde"
   AT.CancelQuestWalking();t=t+40;update()
   local M,W=painted()
   local path=AT.snapshot and AT.snapshot.path
   local selected=AT.snapshot and AT.snapshot.selected
   local txExpected,tyExpected=norm(1413,tx,ty)
   local exact=selected and selected.map==1413 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
   local k=routeIndex..":"..s
   local baseline=assert(old[k]);local expected=gains[k]
   if expected then
    assert(AT.worldStatus=="routed" and path and exact and M>0 and W>0 and math.abs(path.yards-expected)<.02,"missing verified route "..k..":"..tostring(AT.worldStatus).."/"..tostring(path and path.yards))
    for i=2,#path.waypoints do assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]),"crossed opposing faction settlement") end
    assert(AT.GetWalkingNavigationID()==-1)
    passes=passes+1
   else
    assert(AT.worldStatus==baseline[1] and M==baseline[3] and W==baseline[4] and (not not exact)==baseline[5] and math.abs((path and path.yards or -1)-baseline[2])<.001,"unexpected change for "..k..":"..tostring(AT.worldStatus))
   end
  end
 end
end

io.flush()

assert(passes==4)
print("Barrens: four missing pins repaired; 192 previous outcomes retained")

side="Horde";mode=false;native=true;onQuest=true;ready=false
local function reset()
 AT.CancelQuestWalking();t=t+40;update()
 local a,b=painted()
 return AT.snapshot and AT.snapshot.path,a,b
end
local r
for _,test in ipairs(rows) do
 if test[1]==17 or test[1]==18 then
  r=test;x,y,z,tx,ty=r[4],r[5],r[6],r[7],r[8]
  local path,M,W=reset()
  assert(path and M>0 and W>0 and path.questSurveyPhase=="barrens-fungal-spores" and AT.IsQuestSurveyPhaseCurrent(path),"exact active Fungal Spores did not route")
  objective[1].numFulfilled=4
  assert(not AT.IsQuestSurveyPhaseCurrent(path),"stale path retained once the count was full")
  objective[1].numFulfilled=1
 end
end
assert(r)
local function blank(label)
 assert(not reset(),label)
end
objective[1].objectiveID=123;blank("wrong objective");objective[1].objectiveID=380742
objective[1].itemID=123;blank("wrong item");objective[1].itemID=5012
native=false;blank("without matching native point");native=true
side="Alliance";blank("opposite faction");side="Horde"
indoors=true;blank("indoors");indoors=false
instance=true;blank("inside instance");instance=false
clientBuild="71140";blank("unsupported build");clientBuild="71139"
z=z+35;blank("different floor")
print("Fungal Spores: two exact active routes plus state, item, authority and floor guards")
