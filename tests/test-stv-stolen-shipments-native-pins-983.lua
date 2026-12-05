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



id,m,world,tm,mapShown=97328,1434,0,1434,1434
local rows={{1,1,2,-11711.8,622,50.71352005004883,-11711.1,667.3,50.74424362182617},{-1,2,1,-11711.1,667.3,50.74424362182617,-11711.8,622,50.71352005004883},{2,1,3,-11711.8,622,50.71352005004883,-11708.8,577.8,50.176368713378906},{-2,3,1,-11708.8,577.8,50.176368713378906,-11711.8,622,50.71352005004883},{3,1,4,-11711.8,622,50.71352005004883,-11683.2,679.9,50.61573791503906},{-3,4,1,-11683.2,679.9,50.61573791503906,-11711.8,622,50.71352005004883},{4,1,5,-11711.8,622,50.71352005004883,-11682.2,561.7,50.112815856933594},{-4,5,1,-11682.2,561.7,50.112815856933594,-11711.8,622,50.71352005004883},{5,1,6,-11711.8,622,50.71352005004883,-11667.7,737.4,50.72182083129883},{-5,6,1,-11667.7,737.4,50.72182083129883,-11711.8,622,50.71352005004883},{6,1,7,-11711.8,622,50.71352005004883,-11594.2,573.6,50.74422836303711},{-6,7,1,-11594.2,573.6,50.74422836303711,-11711.8,622,50.71352005004883},{8,2,3,-11711.1,667.3,50.74424362182617,-11708.8,577.8,50.176368713378906},{-8,3,2,-11708.8,577.8,50.176368713378906,-11711.1,667.3,50.74424362182617},{9,2,4,-11711.1,667.3,50.74424362182617,-11683.2,679.9,50.61573791503906},{-9,4,2,-11683.2,679.9,50.61573791503906,-11711.1,667.3,50.74424362182617},{10,2,5,-11711.1,667.3,50.74424362182617,-11682.2,561.7,50.112815856933594},{-10,5,2,-11682.2,561.7,50.112815856933594,-11711.1,667.3,50.74424362182617},{11,2,6,-11711.1,667.3,50.74424362182617,-11667.7,737.4,50.72182083129883},{-11,6,2,-11667.7,737.4,50.72182083129883,-11711.1,667.3,50.74424362182617},{12,2,7,-11711.1,667.3,50.74424362182617,-11594.2,573.6,50.74422836303711},{-12,7,2,-11594.2,573.6,50.74422836303711,-11711.1,667.3,50.74424362182617},{14,3,4,-11708.8,577.8,50.176368713378906,-11683.2,679.9,50.61573791503906},{-14,4,3,-11683.2,679.9,50.61573791503906,-11708.8,577.8,50.176368713378906},{15,3,5,-11708.8,577.8,50.176368713378906,-11682.2,561.7,50.112815856933594},{-15,5,3,-11682.2,561.7,50.112815856933594,-11708.8,577.8,50.176368713378906},{16,3,6,-11708.8,577.8,50.176368713378906,-11667.7,737.4,50.72182083129883},{-16,6,3,-11667.7,737.4,50.72182083129883,-11708.8,577.8,50.176368713378906},{17,3,7,-11708.8,577.8,50.176368713378906,-11594.2,573.6,50.74422836303711},{-17,7,3,-11594.2,573.6,50.74422836303711,-11708.8,577.8,50.176368713378906},{19,4,5,-11683.2,679.9,50.61573791503906,-11682.2,561.7,50.112815856933594},{-19,5,4,-11682.2,561.7,50.112815856933594,-11683.2,679.9,50.61573791503906},{20,4,6,-11683.2,679.9,50.61573791503906,-11667.7,737.4,50.72182083129883},{-20,6,4,-11667.7,737.4,50.72182083129883,-11683.2,679.9,50.61573791503906},{21,4,7,-11683.2,679.9,50.61573791503906,-11594.2,573.6,50.74422836303711},{-21,7,4,-11594.2,573.6,50.74422836303711,-11683.2,679.9,50.61573791503906},{23,5,6,-11682.2,561.7,50.112815856933594,-11667.7,737.4,50.72182083129883},{-23,6,5,-11667.7,737.4,50.72182083129883,-11682.2,561.7,50.112815856933594},{24,5,7,-11682.2,561.7,50.112815856933594,-11594.2,573.6,50.74422836303711},{-24,7,5,-11594.2,573.6,50.74422836303711,-11682.2,561.7,50.112815856933594},{26,6,7,-11667.7,737.4,50.72182083129883,-11594.2,573.6,50.74422836303711},{-26,7,6,-11594.2,573.6,50.74422836303711,-11667.7,737.4,50.72182083129883}}
local old={["-26:Alliance:false"]={"routed",55.721393034826,15,14,false},
["-26:Alliance:true"]={"offmesh",-1,0,0,false},
["-26:Horde:false"]={"routed",55.721393034826,15,14,false},
["-26:Horde:true"]={"offmesh",-1,0,0,false},
["-24:Alliance:false"]={"routed",55.721393034826,15,14,false},
["-24:Alliance:true"]={"routed",141.91783482587,35,34,true},
["-24:Horde:false"]={"routed",55.721393034826,15,14,false},
["-24:Horde:true"]={"routed",141.91783482587,35,34,true},
["-23:Alliance:false"]={"routed",220.12363187377,18,30,true},
["-23:Alliance:true"]={"routed",220.12363187377,18,30,true},
["-23:Horde:false"]={"routed",220.12363187377,18,30,true},
["-23:Horde:true"]={"routed",220.12363187377,18,30,true},
["-21:Alliance:false"]={"routed",144.41504477612,29,28,true},
["-21:Alliance:true"]={"routed",144.41504477612,29,28,true},
["-21:Horde:false"]={"routed",144.41504477612,29,28,true},
["-21:Horde:true"]={"routed",144.41504477612,29,28,true},
["-20:Alliance:false"]={"provider_missing",-1,0,0,false},
["-20:Alliance:true"]={"provider_missing",-1,0,0,false},
["-20:Horde:false"]={"provider_missing",-1,0,0,false},
["-20:Horde:true"]={"provider_missing",-1,0,0,false},
["-19:Alliance:false"]={"routed",171.02713631841,38,38,true},
["-19:Alliance:true"]={"routed",171.02713631841,38,38,true},
["-19:Horde:false"]={"routed",171.02713631841,38,38,true},
["-19:Horde:true"]={"routed",171.02713631841,38,38,true},
["-17:Alliance:false"]={"routed",55.721393034826,15,14,false},
["-17:Alliance:true"]={"routed",114.7400119403,29,28,true},
["-17:Horde:false"]={"routed",55.721393034826,15,14,false},
["-17:Horde:true"]={"routed",114.7400119403,29,28,true},
["-16:Alliance:false"]={"provider_missing",-1,0,0,false},
["-16:Alliance:true"]={"provider_missing",-1,0,0,false},
["-16:Horde:false"]={"provider_missing",-1,0,0,false},
["-16:Horde:true"]={"provider_missing",-1,0,0,false},
["-15:Alliance:false"]={"routed",199.57070646766,47,46,false},
["-15:Alliance:true"]={"routed",38.435247761194,8,8,true},
["-15:Horde:false"]={"routed",199.57070646766,47,46,false},
["-15:Horde:true"]={"routed",38.435247761194,8,8,true},
["-14:Alliance:false"]={"routed",158.4039641791,35,34,false},
["-14:Alliance:true"]={"routed",127.92891542289,29,28,true},
["-14:Horde:false"]={"routed",158.4039641791,35,34,false},
["-14:Horde:true"]={"routed",127.92891542289,29,28,true},
["-12:Alliance:false"]={"routed",55.721393034826,15,14,false},
["-12:Alliance:true"]={"routed",144.41504477612,29,28,true},
["-12:Horde:false"]={"routed",55.721393034826,15,14,false},
["-12:Horde:true"]={"routed",144.41504477612,29,28,true},
["-11:Alliance:false"]={"provider_missing",-1,0,0,false},
["-11:Alliance:true"]={"provider_missing",-1,0,0,false},
["-11:Horde:false"]={"provider_missing",-1,0,0,false},
["-11:Horde:true"]={"provider_missing",-1,0,0,false},
["-10:Alliance:false"]={"routed",199.57070646766,47,46,false},
["-10:Alliance:true"]={"routed",134.52336716418,28,28,true},
["-10:Horde:false"]={"routed",199.57070646766,47,46,false},
["-10:Horde:true"]={"routed",134.52336716418,28,28,true},
["-9:Alliance:false"]={"routed",158.4039641791,35,34,false},
["-9:Alliance:true"]={"routed",31.8407960199,9,8,true},
["-9:Horde:false"]={"routed",158.4039641791,35,34,false},
["-9:Horde:true"]={"routed",31.8407960199,9,8,true},
["-8:Alliance:false"]={"provider_missing",-1,0,0,false},
["-8:Alliance:true"]={"provider_missing",-1,0,0,false},
["-8:Horde:false"]={"provider_missing",-1,0,0,false},
["-8:Horde:true"]={"provider_missing",-1,0,0,false},
["-6:Alliance:false"]={"routed",55.721393034826,15,14,false},
["-6:Alliance:true"]={"routed",127.92891542289,29,28,true},
["-6:Horde:false"]={"routed",55.721393034826,15,14,false},
["-6:Horde:true"]={"routed",127.92891542289,29,28,true},
["-5:Alliance:false"]={"routed",151.68837045153,30,30,true},
["-5:Alliance:true"]={"routed",151.68837045153,30,30,true},
["-5:Horde:false"]={"routed",151.68837045153,30,30,true},
["-5:Horde:true"]={"routed",151.68837045153,30,30,true},
["-4:Alliance:false"]={"routed",199.57070646766,47,46,false},
["-4:Alliance:true"]={"routed",74.939016915423,18,18,true},
["-4:Horde:false"]={"routed",199.57070646766,47,46,false},
["-4:Horde:true"]={"routed",74.939016915423,18,18,true},
["-3:Alliance:false"]={"routed",158.4039641791,35,34,false},
["-3:Alliance:true"]={"routed",105.41406567164,25,24,true},
["-3:Horde:false"]={"routed",158.4039641791,35,34,false},
["-3:Horde:true"]={"routed",105.41406567164,25,24,true},
["-2:Alliance:false"]={"provider_missing",-1,0,0,false},
["-2:Alliance:true"]={"provider_missing",-1,0,0,false},
["-2:Horde:false"]={"provider_missing",-1,0,0,false},
["-2:Horde:true"]={"provider_missing",-1,0,0,false},
["-1:Alliance:false"]={"provider_missing",-1,0,0,false},
["-1:Alliance:true"]={"provider_missing",-1,0,0,false},
["-1:Horde:false"]={"provider_missing",-1,0,0,false},
["-1:Horde:true"]={"provider_missing",-1,0,0,false},
["1:Alliance:false"]={"provider_missing",-1,0,0,false},
["1:Alliance:true"]={"provider_missing",-1,0,0,false},
["1:Horde:false"]={"provider_missing",-1,0,0,false},
["1:Horde:true"]={"provider_missing",-1,0,0,false},
["2:Alliance:false"]={"provider_missing",-1,0,0,false},
["2:Alliance:true"]={"provider_missing",-1,0,0,false},
["2:Horde:false"]={"provider_missing",-1,0,0,false},
["2:Horde:true"]={"provider_missing",-1,0,0,false},
["3:Alliance:false"]={"provider_missing",-1,0,0,false},
["3:Alliance:true"]={"provider_missing",-1,0,0,false},
["3:Horde:false"]={"provider_missing",-1,0,0,false},
["3:Horde:true"]={"provider_missing",-1,0,0,false},
["4:Alliance:false"]={"provider_missing",-1,0,0,false},
["4:Alliance:true"]={"provider_missing",-1,0,0,false},
["4:Horde:false"]={"provider_missing",-1,0,0,false},
["4:Horde:true"]={"provider_missing",-1,0,0,false},
["5:Alliance:false"]={"routed",151.68837045153,38,38,true},
["5:Alliance:true"]={"routed",151.68837045153,38,38,true},
["5:Horde:false"]={"routed",151.68837045153,38,38,true},
["5:Horde:true"]={"routed",151.68837045153,38,38,true},
["6:Alliance:false"]={"routed",137.56993329306,16,16,true},
["6:Alliance:true"]={"routed",137.56993329306,16,16,true},
["6:Horde:false"]={"routed",137.56993329306,16,16,true},
["6:Horde:true"]={"routed",137.56993329306,16,16,true},
["8:Alliance:false"]={"provider_missing",-1,0,0,false},
["8:Alliance:true"]={"provider_missing",-1,0,0,false},
["8:Horde:false"]={"provider_missing",-1,0,0,false},
["8:Horde:true"]={"provider_missing",-1,0,0,false},
["9:Alliance:false"]={"provider_missing",-1,0,0,false},
["9:Alliance:true"]={"provider_missing",-1,0,0,false},
["9:Horde:false"]={"provider_missing",-1,0,0,false},
["9:Horde:true"]={"provider_missing",-1,0,0,false},
["10:Alliance:false"]={"provider_missing",-1,0,0,false},
["10:Alliance:true"]={"provider_missing",-1,0,0,false},
["10:Horde:false"]={"provider_missing",-1,0,0,false},
["10:Horde:true"]={"provider_missing",-1,0,0,false},
["11:Alliance:false"]={"provider_missing",-1,0,0,false},
["11:Alliance:true"]={"provider_missing",-1,0,0,false},
["11:Horde:false"]={"provider_missing",-1,0,0,false},
["11:Horde:true"]={"provider_missing",-1,0,0,false},
["12:Alliance:false"]={"routed",160.3953268608,38,38,true},
["12:Alliance:true"]={"routed",160.3953268608,38,38,true},
["12:Horde:false"]={"routed",160.3953268608,38,38,true},
["12:Horde:true"]={"routed",160.3953268608,38,38,true},
["14:Alliance:false"]={"provider_missing",-1,0,0,false},
["14:Alliance:true"]={"provider_missing",-1,0,0,false},
["14:Horde:false"]={"provider_missing",-1,0,0,false},
["14:Horde:true"]={"provider_missing",-1,0,0,false},
["15:Alliance:false"]={"routed",37.346633776186,14,14,true},
["15:Alliance:true"]={"routed",37.346633776186,14,14,true},
["15:Horde:false"]={"routed",37.346633776186,14,14,true},
["15:Horde:true"]={"routed",37.346633776186,14,14,true},
["16:Alliance:false"]={"provider_missing",-1,0,0,false},
["16:Alliance:true"]={"provider_missing",-1,0,0,false},
["16:Horde:false"]={"provider_missing",-1,0,0,false},
["16:Horde:true"]={"provider_missing",-1,0,0,false},
["17:Alliance:false"]={"routed",122.33360621954,18,18,true},
["17:Alliance:true"]={"routed",122.33360621954,18,18,true},
["17:Horde:false"]={"routed",122.33360621954,18,18,true},
["17:Horde:true"]={"routed",122.33360621954,18,18,true},
["19:Alliance:false"]={"routed",158.4039641791,35,34,false},
["19:Alliance:true"]={"routed",159.76971144279,37,36,true},
["19:Horde:false"]={"routed",158.4039641791,35,34,false},
["19:Horde:true"]={"routed",159.76971144279,37,36,true},
["20:Alliance:false"]={"routed",158.4039641791,35,34,false},
["20:Alliance:true"]={"offmesh",-1,0,0,false},
["20:Horde:false"]={"routed",158.4039641791,35,34,false},
["20:Horde:true"]={"offmesh",-1,0,0,false},
["21:Alliance:false"]={"routed",144.41504477612,29,28,true},
["21:Alliance:true"]={"routed",144.41504477612,29,28,true},
["21:Horde:false"]={"routed",144.41504477612,29,28,true},
["21:Horde:true"]={"routed",144.41504477612,29,28,true},
["23:Alliance:false"]={"routed",199.57070646766,47,46,false},
["23:Alliance:true"]={"offmesh",-1,0,0,false},
["23:Horde:false"]={"routed",199.57070646766,47,46,false},
["23:Horde:true"]={"offmesh",-1,0,0,false},
["24:Alliance:false"]={"routed",153.17525970149,36,36,true},
["24:Alliance:true"]={"routed",153.17525970149,36,36,true},
["24:Horde:false"]={"routed",153.17525970149,36,36,true},
["24:Horde:true"]={"routed",153.17525970149,36,36,true},
["26:Alliance:false"]={"routed",196.77727310392,30,36,true},
["26:Alliance:true"]={"routed",196.77727310392,30,36,true},
["26:Horde:false"]={"routed",196.77727310392,30,36,true},
["26:Horde:true"]={"routed",196.77727310392,30,36,true}}
local fixed={[1]=93.88086694541991,[-1]=93.88086694541991,[2]=45.63725182817391,[-2]=45.63725182817391,[3]=104.0599460748667,[4]=81.66289682414606,[8]=121.19955024621284,[-8]=121.19955024621284,[9]=132.98729384530026,[10]=157.22519524218498,[11]=179.51797899519408,[-11]=179.51797899519408,[14]=137.5673017683217,[16]=184.09798691821553,[-16]=184.09798691821553,[20]=64.19155669314372,[-20]=64.19155669314372,[23]=220.1236319141866,[-26]=196.77726948456797}
local changed={["-11:Alliance:false"]={179.51797899519,160,160},["-11:Horde:false"]={179.51797899519,160,160},["-20:Alliance:false"]={64.191556693144,58,58},["-20:Horde:false"]={64.191556693144,58,58},["-8:Alliance:false"]={121.19955024621,96,96},["-8:Horde:false"]={121.19955024621,96,96},["11:Alliance:false"]={179.51797899519,160,160},["11:Horde:false"]={179.51797899519,160,160},["8:Alliance:false"]={121.19955024621,96,96},["8:Horde:false"]={121.19955024621,96,96},
 ["-2:Alliance:false"]={45.637251828174,46,46},
 ["-2:Horde:false"]={45.637251828174,46,46},
 ["9:Alliance:false"]={132.98729384531,112,112},
 ["9:Horde:false"]={132.98729384531,112,112},
}
local activeFixes=0
local fixes=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1434,position=onMap(1434,tx,ty)} end end
objective={{type="item",itemID=277953,objectiveID=475815,numFulfilled=1,numRequired=8,finished=false,text="Stolen Shipments 1/8"}}
for _,r in ipairs(rows) do
 local routeIndex,fromIndex,toIndex
 routeIndex,fromIndex,toIndex,x,y,z,tx,ty=unpack(r)
 for _,s in ipairs({"Alliance","Horde"})do
  side=s
  for _,pin in ipairs({false,true})do
   mode=pin;native=not pin;ready=false;onQuest=true
   AT.CancelQuestWalking();t=t+40;update()
   local M,W=painted()
   local path=AT.snapshot and AT.snapshot.path
   local selected=AT.snapshot and AT.snapshot.selected
   local txExpected,tyExpected=norm(1434,tx,ty)
   local exact=selected and selected.map==1434 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
   local k=routeIndex..":"..s..":"..tostring(mode)
   local baseline=assert(old[k])
   if mode and fixed[routeIndex] then
    assert(AT.worldStatus=="routed" and path and exact and M>0 and W>0 and math.abs(path.yards-fixed[routeIndex])<.02,"verified missing pin not routed "..k..": "..tostring(AT.worldStatus).." "..tostring(path and path.yards))
    assert(AT.GetWalkingNavigationID()==-1 and #path.waypoints>=2)
    for i=2,#path.waypoints do assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]),"crossed hostile area") end
    fixes=fixes+1
   elseif changed[k] then
    local change=changed[k]
    assert(not mode and AT.worldStatus=="routed" and path and exact and M==change[2] and W==change[3] and math.abs(path.yards-change[1])<.02)
    assert(path.questSurveyPhase=="exact-item-survey" and path.questSurveyItemQuest==97328 and AT.IsQuestSurveyPhaseCurrent(path))
    activeFixes=activeFixes+1
   else
    assert(AT.worldStatus==baseline[1] and (not not exact)==baseline[5] and M==baseline[3] and W==baseline[4] and math.abs((path and path.yards or -1)-baseline[2])<.001,"unselected route changed "..k..": "..tostring(AT.worldStatus))
   end
  end
 end
end

assert(fixes==38 and activeFixes==14)
print("PASS 38 formerly blank Stranglethorn Stolen Shipments map pins, 14 intended active quest improvements, 116 other outcomes unchanged")

local r=rows[1]
x,y,z,tx,ty=r[4],r[5],r[6],r[7],r[8]
mode=true
local function mustHold(tag)
 AT.CancelQuestWalking();t=t+40;update()
 local M,W=painted()
 assert(not (AT.snapshot and AT.snapshot.path) and M==0 and W==0,tag.." admitted an unverified route")
end
for _,s in ipairs({"Alliance","Horde"})do
 side=s
 local old=z;z=old+30;mustHold("wrong height");z=old
 indoors=true;mustHold("indoor");indoors=false
 instance=true;mustHold("instance");instance=false
 clientBuild="71140";mustHold("wrong build");clientBuild="71139"
 local oldTX=tx;tx=oldTX+1;mustHold("shifted pin");tx=oldTX
end
side="Unknown";mustHold("unknown faction")
print("PASS 11 height, floor, build, shifted pin and faction negative controls")
