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




m,world,tm,mapShown=1436,0,1436,1436
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {2,14,379978,122,15,1,-11115.8,1192.3,63.07305908203125,-11262,1232.5},
 {3,14,379979,121,5,1,-11243.5,1236.8,90.78504943847656,-11241.6,1400.9},
 {4,14,379980,449,5,1,-11115.8,1192.3,63.07305908203125,-11243.5,1236.8},
 {5,22,380107,723,8,0,-11092.4,1165,54.02055358886719,-10778.9,1045.1},
 {9,14,379978,122,15,1,-11226,1384.1,89.20537567138672,-11262,1232.5},
 {10,14,379979,121,5,1,-11229.7,1236.6,89.34855651855469,-11241.6,1400.9},
 {11,14,379980,449,5,1,-11110.9,1182.3,60.3368034362793,-11243.5,1236.8},
 {12,22,380107,723,8,0,-11096.3,1170,55.90578842163086,-10778.9,1045.1},
 {16,14,379978,122,15,1,-11110.9,1182.3,60.3368034362793,-11262,1232.5},
 {17,14,379979,121,5,1,-11262,1232.5,94.92391204833984,-11241.6,1400.9},
 {24,14,379979,121,5,1,-11110.9,1182.3,60.3368034362793,-11229.7,1236.6},
 {25,14,379980,449,5,1,-11229.7,1236.6,89.34855651855469,-11226,1384.1},
 {30,14,379980,449,5,1,-11243.5,1236.8,90.78504943847656,-11226,1384.1},
 {34,14,379979,121,5,1,-11226,1384.1,89.20537567138672,-11229.7,1236.6},
 {35,14,379980,449,5,1,-11262,1232.5,94.92391204833984,-11226,1384.1},
 {38,14,379978,122,15,1,-11115.8,1192.3,63.07305908203125,-11243.2,1151.2},
 {39,14,379979,121,5,1,-11229.7,1236.6,89.34855651855469,-11110.9,1182.3},
 {40,14,379980,449,5,1,-11096.3,1170,55.90578842163086,-11225.6,1213.6},
 {43,14,379978,122,15,1,-11110.9,1182.3,60.3368034362793,-11243.2,1151.2},
 {44,14,379979,121,5,1,-11243.2,1151.2,89.33577728271484,-11110.9,1182.3},
 {45,14,379980,449,5,1,-11092.4,1165,54.02055358886719,-11225.6,1213.6},
 {48,14,379978,122,15,1,-11096.3,1170,55.90578842163086,-11243.2,1151.2},
 {49,14,379979,121,5,1,-11243.5,1236.8,90.78504943847656,-11110.9,1182.3},
 {50,14,379980,449,5,1,-11226,1384.1,89.20537567138672,-11225.6,1213.6},
 {52,13,380900,589,15,1,-11247.9,1460.9,89.06501770019531,-10994.7,1505},
 {53,14,379978,122,15,1,-11243.5,1236.8,90.78504943847656,-11241,1394.1},
 {54,14,379979,121,5,1,-11221,1200.2,89.7732925415039,-11092.4,1165},
 {55,14,379980,449,5,1,-11226,1384.1,89.20537567138672,-11202.2,1202.4},
 {57,13,380900,589,15,1,-11223.7,1387.3,89.05045318603516,-10994.7,1505},
 {58,14,379978,122,15,1,-11229.7,1236.6,89.34855651855469,-11241,1394.1},
 {59,14,379979,121,5,1,-11233.6,1163,89.06678009033203,-11092.4,1165},
 {60,14,379980,449,5,1,-11223.7,1387.3,89.05045318603516,-11202.2,1202.4},
 {62,13,380900,589,15,1,-11226,1384.1,89.20537567138672,-10994.7,1505},
 {63,14,379978,122,15,1,-11262,1232.5,94.92391204833984,-11241,1394.1},
 {64,14,379979,121,5,1,-11225.6,1213.6,89.35482025146484,-11092.4,1165},
 {65,14,379980,449,5,1,-11241,1394.1,89.58550262451172,-11202.2,1202.4},
 {67,13,380900,589,15,1,-11247.9,1460.9,89.06501770019531,-10982,1510.1},
 {69,14,379980,449,5,1,-11226,1384.1,89.20537567138672,-11156.1,1235.7},
 {71,13,380900,589,15,1,-11223.7,1387.3,89.05045318603516,-10982,1510.1},
 {73,14,379980,449,5,1,-11223.7,1387.3,89.05045318603516,-11156.1,1235.7},
 {75,13,380900,589,15,1,-11226,1384.1,89.20537567138672,-10982,1510.1},
 {77,14,379980,449,5,1,-11241,1394.1,89.58550262451172,-11156.1,1235.7},
 {79,14,379978,122,15,1,-11096.3,1170,55.90578842163086,-11233.6,1163},
 {81,14,379978,122,15,1,-11092.4,1165,54.02055358886719,-11233.6,1163},
 {83,14,379978,122,15,1,-11226,1384.1,89.20537567138672,-11233.6,1163},
 {88,14,379978,122,15,1,-11096.3,1170,55.90578842163086,-11225.6,1213.6},
 {89,14,379978,122,15,1,-11092.4,1165,54.02055358886719,-11225.6,1213.6},
 {90,14,379978,122,15,1,-11226,1384.1,89.20537567138672,-11225.6,1213.6},
 {91,14,379978,122,15,1,-11229.7,1236.6,89.34855651855469,-11223.7,1387.3},
 {92,14,379978,122,15,1,-11243.5,1236.8,90.78504943847656,-11223.7,1387.3},
 {93,14,379978,122,15,1,-11262,1232.5,94.92391204833984,-11223.7,1387.3},
 {94,14,379978,122,15,1,-11092.4,1165,54.02055358886719,-11221,1200.2},
 {95,14,379978,122,15,1,-11226,1384.1,89.20537567138672,-11221,1200.2},
 {96,14,379978,122,15,1,-11223.7,1387.3,89.05045318603516,-11221,1200.2},
 {97,14,379978,122,15,1,-11226,1384.1,89.20537567138672,-11145,1190.7},
 {98,14,379978,122,15,1,-11223.7,1387.3,89.05045318603516,-11145,1190.7},
 {99,14,379978,122,15,1,-11241,1394.1,89.58550262451172,-11145,1190.7},
 {103,14,379978,122,15,1,-11243.2,1151.2,89.33577728271484,-11115.8,1192.3},
 {104,14,379978,122,15,1,-11243.5,1236.8,90.78504943847656,-11115.8,1192.3},
 {105,14,379978,122,15,1,-11262,1232.5,94.92391204833984,-11115.8,1192.3},
 {106,14,379978,122,15,1,-11225.6,1213.6,89.35482025146484,-11096.3,1170},
 {107,14,379978,122,15,1,-11233.6,1163,89.06678009033203,-11096.3,1170},
}
local expected={
 ["2:AlliancePin"]={"routed",159.76971144279,37,36,true},
 ["2:HordePin"]={"routed",159.76971144279,37,36,true},
 ["2:AllianceQuest"]={"routed",159.76971144279,37,36,true},
 ["2:HordeQuest"]={"routed",159.76971144279,37,36,true},
 ["3:AlliancePin"]={"routed",165.7984318408,39,40,true},
 ["3:HordePin"]={"routed",165.7984318408,39,40,true},
 ["3:AllianceQuest"]={"routed",165.7984318408,39,40,true},
 ["3:HordeQuest"]={"routed",165.7984318408,39,40,true},
 ["4:AlliancePin"]={"routed",147.14653930348,33,32,true},
 ["4:HordePin"]={"routed",147.14653930348,33,32,true},
 ["4:AllianceQuest"]={"routed",147.14653930348,33,32,true},
 ["4:HordeQuest"]={"routed",147.14653930348,33,32,true},
 ["5:AlliancePin"]={"routed",359.90614925373,39,78,true},
 ["5:HordePin"]={"routed",359.90614925373,39,78,true},
 ["5:AllianceQuest"]={"routed",359.90614925373,39,78,true},
 ["5:HordeQuest"]={"routed",359.90614925373,39,78,true},
 ["9:AlliancePin"]={"routed",164.43268457711,39,38,true},
 ["9:HordePin"]={"routed",164.43268457711,39,38,true},
 ["9:AllianceQuest"]={"routed",164.43268457711,39,38,true},
 ["9:HordeQuest"]={"routed",164.43268457711,39,38,true},
 ["10:AlliancePin"]={"routed",165.7984318408,39,40,true},
 ["10:HordePin"]={"routed",165.7984318408,39,40,true},
 ["10:AllianceQuest"]={"routed",165.7984318408,39,40,true},
 ["10:HordeQuest"]={"routed",165.7984318408,39,40,true},
 ["11:AlliancePin"]={"routed",158.4039641791,35,34,true},
 ["11:HordePin"]={"routed",158.4039641791,35,34,true},
 ["11:AllianceQuest"]={"routed",158.4039641791,35,34,true},
 ["11:HordeQuest"]={"routed",158.4039641791,35,34,true},
 ["12:AlliancePin"]={"routed",371.97235639717,146,310,true},
 ["12:HordePin"]={"routed",371.97235639717,146,310,true},
 ["12:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["12:HordeQuest"]={"provider_missing",0,0,0,false},
 ["16:AlliancePin"]={"routed",171.02713631841,39,38,true},
 ["16:HordePin"]={"routed",171.02713631841,39,38,true},
 ["16:AllianceQuest"]={"routed",171.02713631841,39,38,true},
 ["16:HordeQuest"]={"routed",171.02713631841,39,38,true},
 ["17:AlliancePin"]={"routed",180.35308258706,39,42,true},
 ["17:HordePin"]={"routed",180.35308258706,39,42,true},
 ["17:AllianceQuest"]={"routed",180.35308258706,39,42,true},
 ["17:HordeQuest"]={"routed",180.35308258706,39,42,true},
 ["24:AlliancePin"]={"routed",142.48356616915,31,30,true},
 ["24:HordePin"]={"routed",142.48356616915,31,30,true},
 ["24:AllianceQuest"]={"routed",142.48356616915,31,30,true},
 ["24:HordeQuest"]={"routed",142.48356616915,31,30,true},
 ["25:AlliancePin"]={"routed",149.87803383085,37,36,true},
 ["25:HordePin"]={"routed",149.87803383085,37,36,true},
 ["25:AllianceQuest"]={"routed",149.87803383085,37,36,true},
 ["25:HordeQuest"]={"routed",149.87803383085,37,36,true},
 ["30:AlliancePin"]={"routed",149.87803383085,37,36,true},
 ["30:HordePin"]={"routed",149.87803383085,37,36,true},
 ["30:AllianceQuest"]={"routed",149.87803383085,37,36,true},
 ["30:HordeQuest"]={"routed",149.87803383085,37,36,true},
 ["34:AlliancePin"]={"routed",149.87803383085,37,36,true},
 ["34:HordePin"]={"routed",149.87803383085,37,36,true},
 ["34:AllianceQuest"]={"routed",149.87803383085,37,36,true},
 ["34:HordeQuest"]={"routed",149.87803383085,37,36,true},
 ["35:AlliancePin"]={"routed",164.43268457711,39,38,true},
 ["35:HordePin"]={"routed",164.43268457711,39,38,true},
 ["35:AllianceQuest"]={"routed",164.43268457711,39,38,true},
 ["35:HordeQuest"]={"routed",164.43268457711,39,38,true},
 ["38:AlliancePin"]={"routed",137.25486169154,33,32,true},
 ["38:HordePin"]={"routed",137.25486169154,33,32,true},
 ["38:AllianceQuest"]={"arrival",0,0,0,false},
 ["38:HordeQuest"]={"arrival",0,0,0,false},
 ["39:AlliancePin"]={"routed",142.48356616915,31,30,true},
 ["39:HordePin"]={"routed",142.48356616915,31,30,true},
 ["39:AllianceQuest"]={"routed",142.48356616915,31,30,true},
 ["39:HordeQuest"]={"routed",142.48356616915,31,30,true},
 ["40:AlliancePin"]={"routed",148.34559033837,128,128,true},
 ["40:HordePin"]={"routed",148.34559033837,128,128,true},
 ["40:AllianceQuest"]={"routed",148.34559033837,128,128,true},
 ["40:HordeQuest"]={"provider_missing",0,0,0,false},
 ["43:AlliancePin"]={"routed",148.51228656716,35,34,true},
 ["43:HordePin"]={"routed",148.51228656716,35,34,true},
 ["43:AllianceQuest"]={"arrival",0,0,0,false},
 ["43:HordeQuest"]={"arrival",0,0,0,false},
 ["44:AlliancePin"]={"routed",159.76971144279,37,36,true},
 ["44:HordePin"]={"routed",159.76971144279,37,36,true},
 ["44:AllianceQuest"]={"routed",159.76971144279,37,36,true},
 ["44:HordeQuest"]={"routed",159.76971144279,37,36,true},
 ["45:AlliancePin"]={"routed",155.10673830846,35,34,true},
 ["45:HordePin"]={"routed",155.10673830846,35,34,true},
 ["45:AllianceQuest"]={"routed",155.10673830846,35,34,true},
 ["45:HordeQuest"]={"routed",155.10673830846,35,34,true},
 ["48:AlliancePin"]={"routed",184.48684640502,156,156,true},
 ["48:HordePin"]={"routed",184.48684640502,156,156,true},
 ["48:AllianceQuest"]={"routed",184.48684640502,156,156,true},
 ["48:HordeQuest"]={"provider_missing",0,0,0,false},
 ["49:AlliancePin"]={"routed",158.4039641791,35,34,true},
 ["49:HordePin"]={"routed",158.4039641791,35,34,true},
 ["49:AllianceQuest"]={"routed",158.4039641791,35,34,true},
 ["49:HordeQuest"]={"routed",158.4039641791,35,34,true},
 ["50:AlliancePin"]={"routed",173.75863084577,39,42,true},
 ["50:HordePin"]={"routed",173.75863084577,39,42,true},
 ["50:AllianceQuest"]={"routed",173.75863084577,39,42,true},
 ["50:HordeQuest"]={"routed",173.75863084577,39,42,true},
 ["52:AlliancePin"]={"routed",585.85466268657,39,124,true},
 ["52:HordePin"]={"routed",585.85466268657,39,124,true},
 ["52:AllianceQuest"]={"routed",585.85466268657,39,124,true},
 ["52:HordeQuest"]={"routed",585.85466268657,39,124,true},
 ["53:AlliancePin"]={"routed",165.7984318408,39,40,true},
 ["53:HordePin"]={"routed",165.7984318408,39,40,true},
 ["53:AllianceQuest"]={"routed",165.7984318408,39,40,true},
 ["53:HordeQuest"]={"routed",165.7984318408,39,40,true},
 ["54:AlliancePin"]={"routed",132.59188855721,31,30,true},
 ["54:HordePin"]={"routed",132.59188855721,31,30,true},
 ["54:AllianceQuest"]={"routed",51.058419900498,13,12,false},
 ["54:HordeQuest"]={"routed",51.058419900498,13,12,false},
 ["55:AlliancePin"]={"routed",185.01605572139,39,44,true},
 ["55:HordePin"]={"routed",185.01605572139,39,44,true},
 ["55:AllianceQuest"]={"routed",185.01605572139,39,44,true},
 ["55:HordeQuest"]={"routed",185.01605572139,39,44,true},
 ["57:AlliancePin"]={"provider_missing",0,0,0,false},
 ["57:HordePin"]={"provider_missing",0,0,0,false},
 ["57:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["57:HordeQuest"]={"provider_missing",0,0,0,false},
 ["58:AlliancePin"]={"routed",165.7984318408,39,40,true},
 ["58:HordePin"]={"routed",165.7984318408,39,40,true},
 ["58:AllianceQuest"]={"routed",165.7984318408,39,40,true},
 ["58:HordeQuest"]={"routed",165.7984318408,39,40,true},
 ["59:AlliancePin"]={"routed",159.76971144279,37,36,true},
 ["59:HordePin"]={"routed",159.76971144279,37,36,true},
 ["59:AllianceQuest"]={"routed",89.493667661692,21,20,false},
 ["59:HordeQuest"]={"routed",89.493667661692,21,20,false},
 ["60:AlliancePin"]={"routed",195.74435804315,144,180,true},
 ["60:HordePin"]={"routed",195.74435804315,144,180,true},
 ["60:AllianceQuest"]={"routed",195.74435804315,144,180,true},
 ["60:HordeQuest"]={"provider_missing",0,0,0,false},
 ["62:AlliancePin"]={"routed",623.72417910448,39,136,true},
 ["62:HordePin"]={"routed",623.72417910448,39,136,true},
 ["62:AllianceQuest"]={"routed",623.72417910448,39,136,true},
 ["62:HordeQuest"]={"routed",623.72417910448,39,136,true},
 ["63:AlliancePin"]={"routed",180.35308258706,39,42,true},
 ["63:HordePin"]={"routed",180.35308258706,39,42,true},
 ["63:AllianceQuest"]={"routed",180.35308258706,39,42,true},
 ["63:HordeQuest"]={"routed",180.35308258706,39,42,true},
 ["64:AlliancePin"]={"routed",147.14653930348,33,32,true},
 ["64:HordePin"]={"routed",147.14653930348,33,32,true},
 ["64:AllianceQuest"]={"routed",38.435247761194,9,8,false},
 ["64:HordeQuest"]={"routed",38.435247761194,9,8,false},
 ["65:AlliancePin"]={"routed",207.53090547264,38,48,true},
 ["65:HordePin"]={"routed",207.53090547264,38,48,true},
 ["65:AllianceQuest"]={"routed",207.53090547264,38,48,true},
 ["65:HordeQuest"]={"routed",207.53090547264,38,48,true},
 ["67:AlliancePin"]={"routed",597.11208756219,39,126,true},
 ["67:HordePin"]={"routed",597.11208756219,39,126,true},
 ["67:AllianceQuest"]={"routed",597.11208756219,39,126,true},
 ["67:HordeQuest"]={"routed",597.11208756219,39,126,true},
 ["69:AlliancePin"]={"routed",172.95861492537,37,36,true},
 ["69:HordePin"]={"routed",172.95861492537,37,36,true},
 ["69:AllianceQuest"]={"routed",172.95861492537,37,36,true},
 ["69:HordeQuest"]={"routed",172.95861492537,37,36,true},
 ["71:AlliancePin"]={"provider_missing",0,0,0,false},
 ["71:HordePin"]={"provider_missing",0,0,0,false},
 ["71:AllianceQuest"]={"provider_missing",0,0,0,false},
 ["71:HordeQuest"]={"provider_missing",0,0,0,false},
 ["73:AlliancePin"]={"routed",182.25402129947,144,148,true},
 ["73:HordePin"]={"routed",182.25402129947,144,148,true},
 ["73:AllianceQuest"]={"routed",182.25402129947,144,148,true},
 ["73:HordeQuest"]={"provider_missing",0,0,0,false},
 ["75:AlliancePin"]={"routed",639.64457711443,39,140,true},
 ["75:HordePin"]={"routed",639.64457711443,39,140,true},
 ["75:AllianceQuest"]={"routed",639.64457711443,39,140,true},
 ["75:HordeQuest"]={"routed",639.64457711443,39,140,true},
 ["77:AlliancePin"]={"routed",195.47346467662,38,40,true},
 ["77:HordePin"]={"routed",195.47346467662,38,40,true},
 ["77:AllianceQuest"]={"routed",195.47346467662,38,40,true},
 ["77:HordeQuest"]={"routed",195.47346467662,38,40,true},
 ["79:AlliancePin"]={"routed",168.96406489939,144,144,true},
 ["79:HordePin"]={"routed",168.96406489939,144,144,true},
 ["79:AllianceQuest"]={"routed",168.96406489939,144,144,true},
 ["79:HordeQuest"]={"provider_missing",0,0,0,false},
 ["81:AlliancePin"]={"routed",167.72991044776,39,38,true},
 ["81:HordePin"]={"routed",167.72991044776,39,38,true},
 ["81:AllianceQuest"]={"routed",167.72991044776,39,38,true},
 ["81:HordeQuest"]={"routed",167.72991044776,39,38,true},
 ["83:AlliancePin"]={"routed",224.81705074627,39,54,true},
 ["83:HordePin"]={"routed",224.81705074627,39,54,true},
 ["83:AllianceQuest"]={"routed",224.81705074627,39,54,true},
 ["83:HordeQuest"]={"routed",224.81705074627,39,54,true},
 ["88:AlliancePin"]={"routed",148.34559033837,128,128,true},
 ["88:HordePin"]={"routed",148.34559033837,128,128,true},
 ["88:AllianceQuest"]={"routed",148.34559033837,128,128,true},
 ["88:HordeQuest"]={"provider_missing",0,0,0,false},
 ["89:AlliancePin"]={"routed",155.10673830846,35,34,true},
 ["89:HordePin"]={"routed",155.10673830846,35,34,true},
 ["89:AllianceQuest"]={"routed",155.10673830846,35,34,true},
 ["89:HordeQuest"]={"routed",155.10673830846,35,34,true},
 ["90:AlliancePin"]={"routed",173.75863084577,39,42,true},
 ["90:HordePin"]={"routed",173.75863084577,39,42,true},
 ["90:AllianceQuest"]={"routed",173.75863084577,39,42,true},
 ["90:HordeQuest"]={"routed",173.75863084577,39,42,true},
 ["91:AlliancePin"]={"routed",149.87803383085,37,36,true},
 ["91:HordePin"]={"routed",149.87803383085,37,36,true},
 ["91:AllianceQuest"]={"arrival",0,0,0,false},
 ["91:HordeQuest"]={"arrival",0,0,0,false},
 ["92:AlliancePin"]={"routed",149.87803383085,37,36,true},
 ["92:HordePin"]={"routed",149.87803383085,37,36,true},
 ["92:AllianceQuest"]={"arrival",0,0,0,false},
 ["92:HordeQuest"]={"arrival",0,0,0,false},
 ["93:AlliancePin"]={"routed",164.43268457711,39,38,true},
 ["93:HordePin"]={"routed",164.43268457711,39,38,true},
 ["93:AllianceQuest"]={"routed",31.8407960199,9,8,false},
 ["93:HordeQuest"]={"routed",31.8407960199,9,8,false},
 ["94:AlliancePin"]={"routed",140.55208756219,33,32,true},
 ["94:HordePin"]={"routed",140.55208756219,33,32,true},
 ["94:AllianceQuest"]={"routed",140.55208756219,33,32,true},
 ["94:HordeQuest"]={"routed",140.55208756219,33,32,true},
 ["95:AlliancePin"]={"routed",186.38180298507,39,46,true},
 ["95:HordePin"]={"routed",186.38180298507,39,46,true},
 ["95:AllianceQuest"]={"routed",186.38180298507,39,46,true},
 ["95:HordeQuest"]={"routed",186.38180298507,39,46,true},
 ["96:AlliancePin"]={"routed",190.10002153504,14,16,true},
 ["96:HordePin"]={"routed",190.10001661125,144,182,true},
 ["96:AllianceQuest"]={"routed",190.10002153504,14,16,true},
 ["96:HordeQuest"]={"provider_missing",0,0,0,false},
 ["97:AlliancePin"]={"routed",216.0568358209,39,46,true},
 ["97:HordePin"]={"routed",216.0568358209,39,46,true},
 ["97:AllianceQuest"]={"routed",154.54100696517,39,38,false},
 ["97:HordeQuest"]={"routed",154.54100696517,39,38,false},
 ["98:AlliancePin"]={"routed",231.45297645006,20,26,true},
 ["98:HordePin"]={"routed",231.45297209182,144,192,true},
 ["98:AllianceQuest"]={"routed",231.45297645006,20,26,true},
 ["98:HordeQuest"]={"provider_missing",0,0,0,false},
 ["99:AlliancePin"]={"routed",238.57168557214,38,50,true},
 ["99:HordePin"]={"routed",238.57168557214,38,50,true},
 ["99:AllianceQuest"]={"routed",173.75863084577,39,42,false},
 ["99:HordeQuest"]={"routed",173.75863084577,39,42,false},
 ["103:AlliancePin"]={"routed",148.51228656716,35,34,true},
 ["103:HordePin"]={"routed",148.51228656716,35,34,true},
 ["103:AllianceQuest"]={"routed",148.51228656716,35,34,true},
 ["103:HordeQuest"]={"routed",148.51228656716,35,34,true},
 ["104:AlliancePin"]={"routed",147.14653930348,33,32,true},
 ["104:HordePin"]={"routed",147.14653930348,33,32,true},
 ["104:AllianceQuest"]={"routed",147.14653930348,33,32,true},
 ["104:HordeQuest"]={"routed",147.14653930348,33,32,true},
 ["105:AlliancePin"]={"routed",159.76971144279,37,36,true},
 ["105:HordePin"]={"routed",159.76971144279,37,36,true},
 ["105:AllianceQuest"]={"routed",159.76971144279,37,36,true},
 ["105:HordeQuest"]={"routed",159.76971144279,37,36,true},
 ["106:AlliancePin"]={"routed",143.84931343284,33,32,true},
 ["106:HordePin"]={"routed",143.84931343284,33,32,true},
 ["106:AllianceQuest"]={"arrival",0,0,0,false},
 ["106:HordeQuest"]={"arrival",0,0,0,false},
 ["107:AlliancePin"]={"routed",156.47248557214,37,36,true},
 ["107:HordePin"]={"routed",156.47248557214,37,36,true},
 ["107:AllianceQuest"]={"arrival",0,0,0,false},
 ["107:HordeQuest"]={"arrival",0,0,0,false},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=math.min(1,need-1),finished=false,text="Native live objective"}}
 local other={
 [13]={{type="monster",npcID=589,objectiveID=380900,numRequired=15,numFulfilled=15,finished=true},{type="monster",npcID=590,objectiveID=380901,numRequired=15,numFulfilled=15,finished=true}},
 [14]={{type="monster",npcID=122,objectiveID=379978,numRequired=15,numFulfilled=15,finished=true},{type="monster",npcID=121,objectiveID=379979,numRequired=5,numFulfilled=5,finished=true},{type="monster",npcID=449,objectiveID=379980,numRequired=5,numFulfilled=5,finished=true}},
 [22]={{type="item",itemID=723,objectiveID=380107,numRequired=8,numFulfilled=8,finished=true}},
 [92747]={{type="item",itemID=254676,objectiveID=465713,numRequired=8,numFulfilled=8,finished=true}},
 [92819]={{type="monster",npcID=266995,objectiveID=474501,numRequired=1,numFulfilled=1,finished=true}},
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
  local caseKey=key..":"..mode
  local want=assert(expected[caseKey],caseKey..": absent fixture")
  local yards=route and route.path and route.path.yards or 0
  assert(AT.worldStatus==want[1] and math.abs(yards-want[2])<0.001 and a==want[3] and b==want[4] and (not not hit)==want[5],
      ("%s: %s %.5f %d %d %s"):format(caseKey,tostring(AT.worldStatus),yards,a,b,tostring(not not hit)))
  expected[caseKey]=nil
 end
end
io.flush()

assert(next(expected)==nil,"Unexecuted case"); print("Westfall 248 route/renderer cases passed")
