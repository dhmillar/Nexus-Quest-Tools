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



id,m,world,tm,mapShown=1322,1445,1,1445,1445
local rows={{1,4,14,-2822.9,-2800.0,34.41706848144531,-2770.5,-2854.8},{-1,14,4,-2770.5,-2854.8,36.46955871582031,-2822.9,-2800.0},{2,2,16,-2828.8,-2792.6,34.12546920776367,-2757.4,-2825.6},{-2,16,2,-2757.4,-2825.6,34.24784851074219,-2828.8,-2792.6},{3,3,14,-2828.3,-2801.4,34.56159591674805,-2770.5,-2854.8},{-3,14,3,-2770.5,-2854.8,36.46955871582031,-2828.3,-2801.4},{4,2,11,-2828.8,-2792.6,34.12546920776367,-2782.6,-2726.1},{-4,11,2,-2782.6,-2726.1,39.399085998535156,-2828.8,-2792.6},{5,9,11,-2789.7,-2808.1,35.57183074951172,-2782.6,-2726.1},{-5,11,9,-2782.6,-2726.1,39.399085998535156,-2789.7,-2808.1},{6,4,11,-2822.9,-2800.0,34.41706848144531,-2782.6,-2726.1},{-6,11,4,-2782.6,-2726.1,39.399085998535156,-2822.9,-2800.0},{7,2,14,-2828.8,-2792.6,34.12546920776367,-2770.5,-2854.8},{-7,14,2,-2770.5,-2854.8,36.46955871582031,-2828.8,-2792.6},{8,3,11,-2828.3,-2801.4,34.56159591674805,-2782.6,-2726.1},{-8,11,3,-2782.6,-2726.1,39.399085998535156,-2828.3,-2801.4},{9,14,20,-2770.5,-2854.8,36.46955871582031,-2895.8,-2978.8},{-9,20,14,-2895.8,-2978.8,33.099666595458984,-2770.5,-2854.8},{10,8,20,-2797.2,-2825.4,35.69595718383789,-2895.8,-2978.8},{-10,20,8,-2895.8,-2978.8,33.099666595458984,-2797.2,-2825.4},{11,5,20,-2818.7,-2811.5,35.75415802001953,-2895.8,-2978.8},{-11,20,5,-2895.8,-2978.8,33.099666595458984,-2818.7,-2811.5},{12,10,20,-2785.5,-2829.2,35.50318145751953,-2895.8,-2978.8},{-12,20,10,-2895.8,-2978.8,33.099666595458984,-2785.5,-2829.2},{13,3,22,-2828.3,-2801.4,34.56159591674805,-3114.8331765136545,-2891.774961248777},{-13,22,3,-3114.8331765136545,-2891.774961248777,35.021549224853516,-2828.3,-2801.4},{14,3,18,-2828.3,-2801.4,34.56159591674805,-3115.0,-2891.5},{-14,18,3,-3115.0,-2891.5,35.21332550048828,-2828.3,-2801.4},{15,2,22,-2828.8,-2792.6,34.12546920776367,-3114.8331765136545,-2891.774961248777},{-15,22,2,-3114.8331765136545,-2891.774961248777,35.021549224853516,-2828.8,-2792.6},{16,4,22,-2822.9,-2800.0,34.41706848144531,-3114.8331765136545,-2891.774961248777},{-16,22,4,-3114.8331765136545,-2891.774961248777,35.021549224853516,-2822.9,-2800.0},{17,4,18,-2822.9,-2800.0,34.41706848144531,-3115.0,-2891.5},{-17,18,4,-3115.0,-2891.5,35.21332550048828,-2822.9,-2800.0},{18,5,22,-2818.7,-2811.5,35.75415802001953,-3114.8331765136545,-2891.774961248777},{-18,22,5,-3114.8331765136545,-2891.774961248777,35.021549224853516,-2818.7,-2811.5},{19,5,18,-2818.7,-2811.5,35.75415802001953,-3115.0,-2891.5},{-19,18,5,-3115.0,-2891.5,35.21332550048828,-2818.7,-2811.5},{20,6,18,-2802.7,-2812.2,36.39216613769531,-3115.0,-2891.5},{-20,18,6,-3115.0,-2891.5,35.21332550048828,-2802.7,-2812.2},{21,15,21,-2770.2,-2837.9,35.531551361083984,-2788.1,-3270.5},{-21,21,15,-2788.1,-3270.5,33.91222381591797,-2770.2,-2837.9},{22,10,21,-2785.5,-2829.2,35.50318145751953,-2788.1,-3270.5},{-22,21,10,-2788.1,-3270.5,33.91222381591797,-2785.5,-2829.2},{23,8,21,-2797.2,-2825.4,35.69595718383789,-2788.1,-3270.5},{-23,21,8,-2788.1,-3270.5,33.91222381591797,-2797.2,-2825.4},{24,16,21,-2757.4,-2825.6,34.24784851074219,-2788.1,-3270.5},{-24,21,16,-2788.1,-3270.5,33.91222381591797,-2757.4,-2825.6}}
local old={
["1:Alliance"]={"routed",75.504748258706,15,14,true},
["1:Horde"]={"routed",75.504748258706,15,14,true},
["-1:Alliance"]={"routed",75.504748258706,15,14,true},
["-1:Horde"]={"routed",75.504748258706,15,14,true},
["2:Alliance"]={"routed",88.12792039801,19,18,true},
["2:Horde"]={"routed",88.12792039801,19,18,true},
["-2:Alliance"]={"provider_missing",-1,0,0,false},
["-2:Horde"]={"provider_missing",-1,0,0,false},
["3:Alliance"]={"routed",78.801974129353,15,14,true},
["3:Horde"]={"routed",78.801974129353,15,14,true},
["-3:Alliance"]={"routed",78.801974129353,15,14,true},
["-3:Horde"]={"routed",78.801974129353,15,14,true},
["4:Alliance"]={"routed",83.464947263682,17,16,true},
["4:Horde"]={"routed",83.464947263682,17,16,true},
["-4:Alliance"]={"routed",83.464947263682,17,16,true},
["-4:Horde"]={"routed",83.464947263682,17,16,true},
["5:Alliance"]={"routed",82.899215920398,21,20,true},
["5:Horde"]={"routed",82.899215920398,21,20,true},
["-5:Alliance"]={"routed",82.899215920398,21,20,true},
["-5:Horde"]={"routed",82.899215920398,21,20,true},
["6:Alliance"]={"routed",88.12792039801,19,18,true},
["6:Horde"]={"routed",88.12792039801,19,18,true},
["-6:Alliance"]={"routed",88.12792039801,19,18,true},
["-6:Horde"]={"routed",88.12792039801,19,18,true},
["7:Alliance"]={"routed",86.762173134328,17,16,true},
["7:Horde"]={"routed",86.762173134328,17,16,true},
["-7:Alliance"]={"routed",86.762173134328,17,16,true},
["-7:Horde"]={"routed",86.762173134328,17,16,true},
["8:Alliance"]={"routed",91.425146268657,19,18,true},
["8:Horde"]={"routed",91.425146268657,19,18,true},
["-8:Alliance"]={"routed",91.425146268657,19,18,true},
["-8:Horde"]={"routed",91.425146268657,19,18,true},
["9:Alliance"]={"routed",440.07387064677,95,94,true},
["9:Horde"]={"routed",440.07387064677,95,94,true},
["-9:Alliance"]={"routed",440.07387064677,41,94,true},
["-9:Horde"]={"routed",440.07387064677,41,94,true},
["10:Alliance"]={"routed",477.14337114428,61,100,true},
["10:Horde"]={"routed",477.14337114428,61,100,true},
["-10:Alliance"]={"routed",477.14337114428,41,100,true},
["-10:Horde"]={"routed",477.14337114428,41,100,true},
["11:Alliance"]={"routed",504.32119402985,41,106,true},
["11:Horde"]={"routed",504.32119402985,41,106,true},
["-11:Alliance"]={"routed",504.32119402985,41,106,true},
["-11:Horde"]={"routed",504.32119402985,41,106,true},
["12:Alliance"]={"routed",457.92574726368,57,96,true},
["12:Horde"]={"routed",457.92574726368,57,96,true},
["-12:Alliance"]={"routed",457.92574726368,41,96,true},
["-12:Horde"]={"routed",457.92574726368,41,96,true},
["13:Alliance"]={"offmesh",-1,0,0,false},
["13:Horde"]={"routed",340.68852537313,39,74,true},
["-13:Alliance"]={"hostile_settlement",-1,0,0,false},
["-13:Horde"]={"provider_missing",-1,0,0,false},
["14:Alliance"]={"offmesh",-1,0,0,false},
["14:Horde"]={"routed",340.68852537313,39,74,true},
["-14:Alliance"]={"hostile_settlement",-1,0,0,false},
["-14:Horde"]={"provider_missing",-1,0,0,false},
["15:Alliance"]={"offmesh",-1,0,0,false},
["15:Horde"]={"routed",343.98575124378,39,74,true},
["-15:Alliance"]={"hostile_settlement",-1,0,0,false},
["-15:Horde"]={"provider_missing",-1,0,0,false},
["16:Alliance"]={"offmesh",-1,0,0,false},
["16:Horde"]={"routed",348.64872437811,39,76,true},
["-16:Alliance"]={"hostile_settlement",-1,0,0,false},
["-16:Horde"]={"provider_missing",-1,0,0,false},
["17:Alliance"]={"offmesh",-1,0,0,false},
["17:Horde"]={"routed",348.64872437811,39,76,true},
["-17:Alliance"]={"hostile_settlement",-1,0,0,false},
["-17:Horde"]={"provider_missing",-1,0,0,false},
["18:Alliance"]={"offmesh",-1,0,0,false},
["18:Horde"]={"routed",342.05427263682,39,76,true},
["-18:Alliance"]={"hostile_settlement",-1,0,0,false},
["-18:Horde"]={"provider_missing",-1,0,0,false},
["19:Alliance"]={"offmesh",-1,0,0,false},
["19:Horde"]={"routed",342.05427263682,39,76,true},
["-19:Alliance"]={"hostile_settlement",-1,0,0,false},
["-19:Horde"]={"provider_missing",-1,0,0,false},
["20:Alliance"]={"offmesh",-1,0,0,false},
["20:Horde"]={"routed",357.97467064677,39,80,true},
["-20:Alliance"]={"hostile_settlement",-1,0,0,false},
["-20:Horde"]={"provider_missing",-1,0,0,false},
["21:Alliance"]={"provider_missing",-1,0,0,false},
["21:Horde"]={"provider_missing",-1,0,0,false},
["-21:Alliance"]={"routed",608.60379701493,59,138,true},
["-21:Horde"]={"routed",608.60379701493,59,138,true},
["22:Alliance"]={"routed",623.15844776119,49,140,true},
["22:Horde"]={"routed",623.15844776119,49,140,true},
["-22:Alliance"]={"routed",623.15844776119,59,140,true},
["-22:Horde"]={"routed",623.15844776119,59,140,true},
["23:Alliance"]={"routed",642.37607164179,53,144,true},
["23:Horde"]={"routed",642.37607164179,53,144,true},
["-23:Alliance"]={"routed",642.37607164179,59,144,true},
["-23:Horde"]={"routed",642.37607164179,59,144,true},
["24:Alliance"]={"provider_missing",-1,0,0,false},
["24:Horde"]={"provider_missing",-1,0,0,false},
["-24:Alliance"]={"routed",613.26677014925,59,140,true},
["-24:Horde"]={"routed",613.26677014925,59,140,true}
}
local gains={["-2:Alliance"]=85.77884901082516,["21:Alliance"]=487.4202380220118,["24:Alliance"]=504.7920927260563,["-20:Horde"]=375.2909378200086,["-19:Horde"]=360.84533944668533,["-18:Horde"]=363.0773788053562,["-17:Horde"]=361.46225729155594,["-16:Horde"]=363.69429665022574,["-15:Horde"]=360.1183129457715,["-14:Horde"]=354.14963862772646,["-13:Horde"]=356.3816779863963,["-2:Horde"]=85.77884901082516,["21:Horde"]=487.4202380220118,["24:Horde"]=504.7920927260563}
local passes=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1445,position=onMap(1445,tx,ty)} end end
objective={{type="item",itemID=9592,objectiveID=382283,numFulfilled=1,numRequired=40,finished=false,text="Metallic Fragments: 1/40"}}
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
   local txExpected,tyExpected=norm(1445,tx,ty)
   local exact=selected and selected.map==1445 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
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

assert(passes==14)
print("Dustwallow: 14 missing pins repaired; 82 previous results retained, including hostile settlement guards")

local r
for _,candidate in ipairs(rows) do if candidate[1]==-2 then r=candidate;break end end
assert(r)
x,y,z,tx,ty=r[4],r[5],r[6],r[7],r[8]
side="Alliance";mode=true
local function staysBlank(label)
 AT.CancelQuestWalking();t=t+40;update()
 local a,b=painted()
 assert(not (AT.snapshot and AT.snapshot.path) and a==0 and b==0,label)
end
local z0=z;z=z+35;staysBlank("wrong floor");z=z0
indoors=true;staysBlank("indoor");indoors=false
instance=true;staysBlank("instance");instance=false
clientBuild="71140";staysBlank("different build");clientBuild="71139"
side="Unknown";staysBlank("unknown faction")
print("PASS Dustwallow route scope and floor controls")
