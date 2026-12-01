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

local examples={{11,470.6,-1932.2,91.66666412353516,786.2105178588977,-1815.4833535156313,91.66666412353516,true,0},{12,786.3,-1813.6,91.66666412353516,470.6,-1932.2,91.66666412353516,false,0},{13,537.4,-1910.8,91.91108703613281,786.2105178588977,-1815.4833535156313,91.66666412353516,true,0},{14,786.3,-1813.6,91.66666412353516,537.4,-1910.8,91.91108703613281,false,0},{15,656.7,-1959,92.58271789550781,786.2105178588977,-1815.4833535156313,91.66666412353516,true,0},{16,786.3,-1813.6,91.66666412353516,656.7,-1959,92.58271789550781,false,0},{17,664,-2015.5,92.52151489257812,786.2105178588977,-1815.4833535156313,91.66666412353516,true,0},{18,786.3,-1813.6,91.66666412353516,664,-2015.5,92.52151489257812,false,0},{19,665.1,-1858.9,93.18441009521484,786.2105178588977,-1815.4833535156313,91.66666412353516,true,0},{20,786.3,-1813.6,91.66666412353516,665.1,-1858.9,93.18441009521484,false,0},{21,678.6,-2118.9,91.66666412353516,786.2105178588977,-1815.4833535156313,91.66666412353516,true,0},{22,786.3,-1813.6,91.66666412353516,678.6,-2118.9,91.66666412353516,false,0},{23,853.6,-1633.4,212.20709228515625,836.8823919433704,-1632.070026074227,213.48046875,true,0},{24,836,-1631.4,213.48046875,853.6,-1633.4,212.20709228515625,false,0},{25,840.9,-1632.7,213.41029357910156,853.6,-1633.4,212.20709228515625,false,0},{29,-1378.7,-3597.4,91.87598419189453,-844.7482026733321,-3767.1632908203,18.07238006591797,true,0},{30,-845,-3765.3,18.2777042388916,-1378.7,-3597.4,91.87598419189453,false,0},{33,-1360.1,-3686.7,92.66812133789062,-844.7482026733321,-3767.1632908203,18.07238006591797,true,0},{34,-845,-3765.3,18.2777042388916,-1360.1,-3686.7,92.66812133789062,false,0},{35,-1358.2,-3666.4,92.95142364501953,-844.7482026733321,-3767.1632908203,18.07238006591797,true,0},{36,-845,-3765.3,18.2777042388916,-1358.2,-3666.4,92.95142364501953,false,0}}


local expected={["1:Alliance:11:true"]={"routed",356.60892338308,39,78,true},["1:Alliance:11:false"]={"turnin_missing",0,0,0,false},["1:Alliance:12:true"]={"provider_missing",0,0,0,false},["1:Alliance:13:true"]={"routed",286.33287960199,39,62,true},["1:Alliance:13:false"]={"turnin_missing",0,0,0,false},["1:Alliance:14:true"]={"provider_missing",0,0,0,false},["1:Alliance:15:true"]={"routed",196.0391960199,37,36,true},["1:Alliance:15:false"]={"turnin_missing",0,0,0,false},["1:Alliance:16:true"]={"provider_missing",0,0,0,false},["1:Alliance:17:true"]={"routed",248.46336318408,39,50,true},["1:Alliance:17:false"]={"turnin_missing",0,0,0,false},["1:Alliance:18:true"]={"provider_missing",0,0,0,false},["1:Alliance:19:true"]={"routed",135.88911442786,31,30,true},["1:Alliance:19:false"]={"turnin_missing",0,0,0,false},["1:Alliance:20:true"]={"provider_missing",0,0,0,false},["1:Alliance:21:true"]={"routed",345.35149850746,39,76,true},["1:Alliance:21:false"]={"turnin_missing",0,0,0,false},["1:Alliance:22:true"]={"provider_missing",0,0,0,false},["1:Alliance:23:true"]={"routed",19.217623880597,5,4,true},["1:Alliance:23:false"]={"turnin_missing",0,0,0,false},["1:Alliance:24:true"]={"arrival",0,0,0,false},["1:Alliance:25:true"]={"provider_missing",0,0,0,false},["1:Alliance:29:true"]={"provider_missing",0,0,0,false},["1:Alliance:29:false"]={"provider_missing",0,0,0,false},["1:Alliance:30:true"]={"routed",931.5376079602,41,186,false},["1:Alliance:33:true"]={"routed",939.49780696517,41,188,true},["1:Alliance:33:false"]={"routed",939.49780696517,41,188,true},["1:Alliance:34:true"]={"routed",939.49780696517,41,188,true},["1:Alliance:35:true"]={"routed",929.60612935323,41,188,true},["1:Alliance:35:false"]={"routed",929.60612935323,41,188,true},["1:Alliance:36:true"]={"routed",931.5376079602,41,186,false},["1:Horde:11:true"]={"routed",356.60892338308,39,78,true},["1:Horde:11:false"]={"routed",356.60892338308,39,78,true},["1:Horde:12:true"]={"routed",366.83676770766,16,42,true},["1:Horde:13:true"]={"routed",286.33287960199,39,62,true},["1:Horde:13:false"]={"routed",286.33287960199,39,62,true},["1:Horde:14:true"]={"routed",291.87610934905,18,26,true},["1:Horde:15:true"]={"routed",196.0391960199,37,36,true},["1:Horde:15:false"]={"routed",196.0391960199,37,36,true},["1:Horde:16:true"]={"routed",201.42552451054,28,28,true},["1:Horde:17:true"]={"routed",248.46336318408,39,50,true},["1:Horde:17:false"]={"routed",248.46336318408,39,50,true},["1:Horde:18:true"]={"routed",253.64087742187,14,16,true},["1:Horde:19:true"]={"routed",135.88911442786,31,30,true},["1:Horde:19:false"]={"routed",135.88911442786,31,30,true},["1:Horde:20:true"]={"routed",140.69483986693,26,26,true},["1:Horde:21:true"]={"routed",345.35149850746,39,76,true},["1:Horde:21:false"]={"routed",345.35149850746,39,76,true},["1:Horde:22:true"]={"routed",352.30215872297,24,36,true},["1:Horde:23:true"]={"routed",19.217623880597,5,4,true},["1:Horde:23:false"]={"routed",19.217623880597,5,4,true},["1:Horde:24:true"]={"arrival",0,0,0,false},["1:Horde:25:true"]={"provider_missing",0,0,0,false},["1:Horde:29:true"]={"provider_missing",0,0,0,false},["1:Horde:29:false"]={"provider_missing",0,0,0,false},["1:Horde:30:true"]={"routed",931.5376079602,41,186,false},["1:Horde:33:true"]={"routed",939.49780696517,41,188,true},["1:Horde:33:false"]={"routed",939.49780696517,41,188,true},["1:Horde:34:true"]={"routed",939.49780696517,41,188,true},["1:Horde:35:true"]={"routed",929.60612935323,41,188,true},["1:Horde:35:false"]={"routed",929.60612935323,41,188,true},["1:Horde:36:true"]={"routed",931.5376079602,41,186,false},["2:Alliance:11:true"]={"routed",356.60892338308,39,78,true},["2:Alliance:11:false"]={"routed",356.60892338308,39,78,true},["2:Alliance:12:true"]={"provider_missing",0,0,0,false},["2:Alliance:13:true"]={"routed",286.33287960199,39,62,true},["2:Alliance:13:false"]={"routed",286.33287960199,39,62,true},["2:Alliance:14:true"]={"provider_missing",0,0,0,false},["2:Alliance:15:true"]={"routed",196.0391960199,37,36,true},["2:Alliance:15:false"]={"routed",196.0391960199,37,36,true},["2:Alliance:16:true"]={"provider_missing",0,0,0,false},["2:Alliance:17:true"]={"routed",248.46336318408,39,50,true},["2:Alliance:17:false"]={"routed",248.46336318408,39,50,true},["2:Alliance:18:true"]={"provider_missing",0,0,0,false},["2:Alliance:19:true"]={"routed",135.88911442786,31,30,true},["2:Alliance:19:false"]={"routed",135.88911442786,31,30,true},["2:Alliance:20:true"]={"provider_missing",0,0,0,false},["2:Alliance:21:true"]={"routed",345.35149850746,39,76,true},["2:Alliance:21:false"]={"routed",345.35149850746,39,76,true},["2:Alliance:22:true"]={"provider_missing",0,0,0,false},["2:Alliance:23:true"]={"routed",19.217623880597,5,4,true},["2:Alliance:23:false"]={"routed",19.217623880597,5,4,true},["2:Alliance:24:true"]={"routed",19.217623880597,5,4,true},["2:Alliance:25:true"]={"provider_missing",0,0,0,false},["2:Alliance:29:true"]={"provider_missing",0,0,0,false},["2:Alliance:29:false"]={"provider_missing",0,0,0,false},["2:Alliance:30:true"]={"routed",935.63484975124,41,192,true},["2:Alliance:33:true"]={"routed",939.49780696517,41,188,true},["2:Alliance:33:false"]={"routed",939.49780696517,41,188,true},["2:Alliance:34:true"]={"routed",939.49780696517,41,188,true},["2:Alliance:35:true"]={"routed",929.60612935323,41,188,true},["2:Alliance:35:false"]={"routed",929.60612935323,41,188,true},["2:Alliance:36:true"]={"routed",918.34870447761,41,186,true},["2:Horde:11:true"]={"routed",356.60892338308,39,78,true},["2:Horde:11:false"]={"routed",356.60892338308,39,78,true},["2:Horde:12:true"]={"routed",366.83676770766,16,42,true},["2:Horde:13:true"]={"routed",286.33287960199,39,62,true},["2:Horde:13:false"]={"routed",286.33287960199,39,62,true},["2:Horde:14:true"]={"routed",291.87610934905,18,26,true},["2:Horde:15:true"]={"routed",196.0391960199,37,36,true},["2:Horde:15:false"]={"routed",196.0391960199,37,36,true},["2:Horde:16:true"]={"routed",201.42552451054,28,28,true},["2:Horde:17:true"]={"routed",248.46336318408,39,50,true},["2:Horde:17:false"]={"routed",248.46336318408,39,50,true},["2:Horde:18:true"]={"routed",253.64087742187,14,16,true},["2:Horde:19:true"]={"routed",135.88911442786,31,30,true},["2:Horde:19:false"]={"routed",135.88911442786,31,30,true},["2:Horde:20:true"]={"routed",140.69483986693,26,26,true},["2:Horde:21:true"]={"routed",345.35149850746,39,76,true},["2:Horde:21:false"]={"routed",345.35149850746,39,76,true},["2:Horde:22:true"]={"routed",352.30215872297,24,36,true},["2:Horde:23:true"]={"routed",19.217623880597,5,4,true},["2:Horde:23:false"]={"routed",19.217623880597,5,4,true},["2:Horde:24:true"]={"routed",19.217623880597,5,4,true},["2:Horde:25:true"]={"provider_missing",0,0,0,false},["2:Horde:29:true"]={"provider_missing",0,0,0,false},["2:Horde:29:false"]={"provider_missing",0,0,0,false},["2:Horde:30:true"]={"routed",935.63484975124,41,192,true},["2:Horde:33:true"]={"routed",939.49780696517,41,188,true},["2:Horde:33:false"]={"routed",939.49780696517,41,188,true},["2:Horde:34:true"]={"routed",939.49780696517,41,188,true},["2:Horde:35:true"]={"routed",929.60612935323,41,188,true},["2:Horde:35:false"]={"routed",929.60612935323,41,188,true},["2:Horde:36:true"]={"routed",918.34870447761,41,186,true}}

id,m,world,tm,mapShown=95494,1413,1,1413,1413
local changed={[12]=true,[14]=true,[16]=true,[18]=true,[20]=true,[22]=true}
local function sample()
 AT.CancelQuestWalking();t=t+40;update()
 local p=AT.snapshot and AT.snapshot.path
 local a,b=painted()
 return p and p.yards or 0,a,b,AT.worldStatus,AT.snapshot and AT.snapshot.selected
end
local function scoped(q)
 local A,B,C,D=sample()
 local saved={}
 local endpoints={[470.6]=-1932.2,[537.4]=-1910.8,[656.7]=-1959,[664]=-2015.5,[665.1]=-1858.9,[678.6]=-2118.9}
 for i=#q.legs,1,-1 do
  local leg=q.legs[i]
  if leg.forwardOnly and not leg.pinOnly and not leg.questOnly and leg[1][4]==786.3 and leg[1][5]==-1813.6
     and endpoints[leg[2][4]]==leg[2][5] then saved[#saved+1]={i,table.remove(q.legs,i)} end
 end
 assert(#saved==6,"exact Vrang guard set missing")
 local a,b,c,d=sample()
 for i=#saved,1,-1 do table.insert(q.legs,saved[i][1],saved[i][2]) end
 assert(A==a and B==b and C==c and D==d,"unsupported or adjacent exact pin changed")
end
for _,mode in ipairs({2,1}) do
 if mode==2 then
  C_Map.HasUserWaypoint=function() return true end
  C_Map.GetUserWaypoint=function() return {uiMapID=1413,position=onMap(1413,tx,ty)} end
 else C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil end
 for _,s in ipairs({"Alliance","Horde"}) do
  side=s
  for _,row in ipairs(examples) do
   local n,a,b,c,d,e,f,turn,idx=unpack(row)
   id=n<=22 and 95494 or n<=25 and 95508 or 97253
   x,y,z,tx,ty=a,b,c,d,e;ready=turn
   objective={{type=id==95508 and "monster" or "item",creatureID=id==95508 and 261367 or nil,itemID=id==95494 and 269715 or id==97253 and 277331 or nil,objectiveID=id==95494 and 470742 or id==95508 and 470749 or 475641,numRequired=id==95494 and 6 or id==95508 and 1 or 5,finished=turn}}
   for _,poi in ipairs(turn and {true,false} or {true}) do
    native=poi
    if mode==1 and turn then local p=C_QuestLog.GetQuestsOnMap(1413)[1];if poi then assert(p and p.questID==id and p.uiMapID==1413 and p.inProgress==false) else assert(not p) end end
    if mode==2 then assert(AT.GetWalkingNavigationID()==-1) end
    local Y,M,W,st,target=sample()
    local nx,ny=norm(1413,d,e)
    local goal=target and target.map==1413 and math.abs(target.x-nx)<1e-7 and math.abs(target.y-ny)<1e-7
    local k=mode..":"..s..":"..n..":"..tostring(poi)
    local E=assert(expected[k])
    -- Wrenix has its own signed, independently validated route after this Vrang
    -- fixture. Recognize that exact new record, not a version or a weaker test.
    if n==29 then
     local list=s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs
     local q=list and list[1413]
     for _,leg in ipairs(q and q.legs or {}) do
      local a,b=leg[1],leg[2]
      if leg.forwardOnly and not leg.pinOnly and not leg.questOnly and a[4]==-1378.7 and a[5]==-3597.4
         and math.abs(b[4]+844.7482)<.00001 and math.abs(b[5]+3767.16329)<.00001 then
       E={"routed",1049.7519166348,18,154,true};break
      end
     end
    end
    assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and (not not goal)==E[5],"Vrang exact route or existing flow changed: "..k)
    if mode==2 and poi and s=="Horde" and changed[n] then
     local q=assert(AT.NQTDB.HordeNativeSurveyLegs[1413])
     for i=1,8 do
      clientBuild=i==1 and "71140" or "71139";indoors=i==2;instance=i==3;z=c+(i==4 and 25 or 0);m=i==5 and 1414 or 1413;ty=e+(i==6 and 8 or 0);side=i==7 and "Unknown" or i==8 and "Alliance" or s
      scoped(q)
     end
     clientBuild="71139";indoors=false;instance=false;z=c;m=1413;ty=e;side=s
    end
   end
  end
 end
end
print("Vrang: six new Horde tracked objectives and true native pins, both renderers; existing returns, opposite faction and other cohorts unchanged, 48 guards")
