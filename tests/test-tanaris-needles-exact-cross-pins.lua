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


local cases={{3,1446,-6887.5,-4162.8,16.315046310424805,1441,-6613.8,-3885},{4,1441,-6613.8,-3885,-56.83971405029297,1446,-6887.5,-4162.8},{7,1446,-7022,-3497.6,8.822386741638184,1441,-6620.4,-3606.8},{8,1441,-6620.4,-3606.8,-58.74993133544922,1446,-7022,-3497.6},{9,1446,-7041.7,-3779.4,10.199809074401855,1441,-6625.5,-3816},{10,1441,-6625.5,-3816,-58.74995422363281,1446,-7041.7,-3779.4},{13,1446,-6887.5,-4162.8,16.315046310424805,1441,-6469.5,-4078.9},{14,1441,-6469.5,-4078.9,-58.74866485595703,1446,-6887.5,-4162.8},{15,1446,-7032.7,-3967.7,14.091772079467773,1441,-6613.8,-3885},{16,1441,-6613.8,-3885,-56.83971405029297,1446,-7032.7,-3967.7},{17,1446,-7032.7,-3967.7,14.091772079467773,1441,-6625.5,-3816},{18,1441,-6625.5,-3816,-58.74995422363281,1446,-7032.7,-3967.7},{19,1446,-6887.5,-4162.8,16.315046310424805,1441,-6625.5,-3816},{20,1441,-6625.5,-3816,-58.74995422363281,1446,-6887.5,-4162.8},{21,1446,-7041.7,-3779.4,10.199809074401855,1441,-6606.1,-3770.8},{22,1441,-6606.1,-3770.8,-58.74993133544922,1446,-7041.7,-3779.4},{23,1446,-6987.6,-4113.5,11.44439697265625,1441,-6613.8,-3885},{24,1441,-6613.8,-3885,-56.83971405029297,1446,-6987.6,-4113.5},{25,1446,-7041.7,-3779.4,10.199809074401855,1441,-6613.8,-3885},{26,1441,-6613.8,-3885,-56.83971405029297,1446,-7041.7,-3779.4},{27,1446,-7064.3,-3599.9,9.19939136505127,1441,-6620.4,-3606.8},{28,1441,-6620.4,-3606.8,-58.74993133544922,1446,-7064.3,-3599.9},{31,1446,-7022,-3497.6,8.822386741638184,1441,-6573.5,-3501.4},{32,1441,-6573.5,-3501.4,-58.74993896484375,1446,-7022,-3497.6},{33,1446,-7041.7,-3779.4,10.199809074401855,1441,-6620.4,-3606.8},{34,1441,-6620.4,-3606.8,-58.74993133544922,1446,-7041.7,-3779.4},{39,1446,-6987.6,-4113.5,11.44439697265625,1441,-6625.5,-3816},{40,1441,-6625.5,-3816,-58.74995422363281,1446,-6987.6,-4113.5},{41,1446,-7032.7,-3967.7,14.091772079467773,1441,-6606.1,-3770.8},{42,1441,-6606.1,-3770.8,-58.74993133544922,1446,-7032.7,-3967.7},{43,1446,-6887.5,-4162.8,16.315046310424805,1441,-6591.5,-3785.3},{44,1441,-6591.5,-3785.3,-58.74993133544922,1446,-6887.5,-4162.8},{45,1446,-7106.8,-3779.9,8.663338661193848,1441,-6625.5,-3816},{46,1441,-6625.5,-3816,-58.74995422363281,1446,-7106.8,-3779.9},{47,1446,-7041.2,-4113.9,10.226058959960938,1441,-6613.8,-3885},{48,1441,-6613.8,-3885,-56.83971405029297,1446,-7041.2,-4113.9}}


local expected={["3:Alliance:1446"]={1146.6972656716,51,250},["3:Alliance:1441"]={1146.6972656716,51,110},["4:Alliance:1441"]={1146.6972656716,41,110},["4:Alliance:1446"]={1146.6972656716,41,250},["7:Alliance:1446"]={718.44655124378,39,154},["7:Alliance:1441"]={718.44655124378,39,82},["8:Alliance:1441"]={718.44655124378,41,82},["8:Alliance:1446"]={718.44655124378,41,154},["9:Alliance:1446"]={708.51214536848,72,140},["9:Alliance:1441"]={708.51214536848,72,74},["10:Alliance:1441"]={607.00376517413,49,88},["10:Alliance:1446"]={607.00376517413,49,126},["13:Alliance:1446"]={1397.0921074627,51,298},["13:Alliance:1441"]={1397.0921074627,51,158},["14:Alliance:1441"]={1397.0921074627,39,158},["14:Alliance:1446"]={1397.0921074627,39,298},["15:Alliance:1446"]={874.91903681592,39,190},["15:Alliance:1441"]={874.91903681592,39,106},["16:Alliance:1441"]={879.58200995025,41,106},["16:Alliance:1446"]={879.58200995025,41,192},["17:Alliance:1446"]={796.68279402985,39,172},["17:Alliance:1441"]={796.68279402985,39,88},["18:Alliance:1441"]={801.34576716418,49,88},["18:Alliance:1446"]={801.34576716418,49,174},["19:Alliance:1446"]={1068.4610228856,51,232},["19:Alliance:1441"]={1068.4610228856,51,92},["20:Alliance:1441"]={1068.4610228856,49,92},["20:Alliance:1446"]={1068.4610228856,49,232},["21:Alliance:1446"]={682.76960851355,72,134},["21:Alliance:1441"]={682.76960851355,72,68},["22:Alliance:1441"]={592.44911442786,43,86},["22:Alliance:1446"]={592.44911442786,43,124},["23:Alliance:1446"]={1036.0544955224,41,228},["23:Alliance:1441"]={1036.0544955224,41,106},["24:Alliance:1441"]={1036.0544955224,41,106},["24:Alliance:1446"]={1036.0544955224,41,228},["25:Alliance:1446"]={773.91457382333,72,156},["25:Alliance:1441"]={773.91457382333,72,90},["26:Alliance:1441"]={685.2400079602,41,106},["26:Alliance:1446"]={685.2400079602,41,144},["27:Alliance:1446"]={631.45009353234,45,128},["27:Alliance:1441"]={631.45009353234,45,82},["28:Alliance:1441"]={631.45009353234,41,82},["28:Alliance:1446"]={631.45009353234,41,128},["31:Alliance:1446"]={824.42634825871,39,174},["31:Alliance:1441"]={824.42634825871,39,102},["32:Alliance:1441"]={843.73932654001,26,86},["32:Alliance:1446"]={843.73932654001,26,132},["33:Alliance:1446"]={679.61690906237,60,136},["33:Alliance:1441"]={679.61690906237,60,82},["34:Alliance:1441"]={576.52871641791,41,82},["34:Alliance:1446"]={576.52871641791,41,120},["39:Alliance:1446"]={957.81825273632,41,210},["39:Alliance:1441"]={957.81825273632,41,88},["40:Alliance:1441"]={957.81825273632,49,88},["40:Alliance:1446"]={957.81825273632,49,210},["41:Alliance:1446"]={782.12814328358,39,170},["41:Alliance:1441"]={782.12814328358,39,86},["42:Alliance:1441"]={786.79111641791,43,86},["42:Alliance:1446"]={786.79111641791,43,172},["43:Alliance:1446"]={1068.4610228856,51,232},["43:Alliance:1441"]={1068.4610228856,51,92},["44:Alliance:1441"]={1068.4610228856,41,92},["44:Alliance:1446"]={1068.4610228856,41,232},["45:Alliance:1446"]={711.40000344941,36,118},["45:Alliance:1441"]={711.40000344941,36,74},["46:Alliance:1441"]={927.10891940299,49,88},["46:Alliance:1446"]={927.10891940299,49,194},["47:Alliance:1446"]={1021.4998447761,39,226},["47:Alliance:1441"]={1021.4998447761,39,106},["48:Alliance:1441"]={1021.4998447761,41,106},["48:Alliance:1446"]={1021.4998447761,41,226},["3:Horde:1446"]={1146.6972656716,51,250},["3:Horde:1441"]={1146.6972656716,51,110},["4:Horde:1441"]={1146.6972656716,41,110},["4:Horde:1446"]={1146.6972656716,41,250},["7:Horde:1446"]={718.44655124378,39,154},["7:Horde:1441"]={718.44655124378,39,82},["8:Horde:1441"]={718.44655124378,41,82},["8:Horde:1446"]={718.44655124378,41,154},["9:Horde:1446"]={708.51214536848,72,140},["9:Horde:1441"]={708.51214536848,72,74},["10:Horde:1441"]={607.00376517413,49,88},["10:Horde:1446"]={607.00376517413,49,126},["13:Horde:1446"]={1397.0921074627,51,298},["13:Horde:1441"]={1397.0921074627,51,158},["14:Horde:1441"]={1397.0921074627,39,158},["14:Horde:1446"]={1397.0921074627,39,298},["15:Horde:1446"]={874.91903681592,39,190},["15:Horde:1441"]={874.91903681592,39,106},["16:Horde:1441"]={879.58200995025,41,106},["16:Horde:1446"]={879.58200995025,41,192},["17:Horde:1446"]={796.68279402985,39,172},["17:Horde:1441"]={796.68279402985,39,88},["18:Horde:1441"]={801.34576716418,49,88},["18:Horde:1446"]={801.34576716418,49,174},["19:Horde:1446"]={1068.4610228856,51,232},["19:Horde:1441"]={1068.4610228856,51,92},["20:Horde:1441"]={1068.4610228856,49,92},["20:Horde:1446"]={1068.4610228856,49,232},["21:Horde:1446"]={682.76960851355,72,134},["21:Horde:1441"]={682.76960851355,72,68},["22:Horde:1441"]={592.44911442786,43,86},["22:Horde:1446"]={592.44911442786,43,124},["23:Horde:1446"]={1036.0544955224,41,228},["23:Horde:1441"]={1036.0544955224,41,106},["24:Horde:1441"]={1036.0544955224,41,106},["24:Horde:1446"]={1036.0544955224,41,228},["25:Horde:1446"]={773.91457382333,72,156},["25:Horde:1441"]={773.91457382333,72,90},["26:Horde:1441"]={685.2400079602,41,106},["26:Horde:1446"]={685.2400079602,41,144},["27:Horde:1446"]={631.45009353234,45,128},["27:Horde:1441"]={631.45009353234,45,82},["28:Horde:1441"]={631.45009353234,41,82},["28:Horde:1446"]={631.45009353234,41,128},["31:Horde:1446"]={824.42634825871,39,174},["31:Horde:1441"]={824.42634825871,39,102},["32:Horde:1441"]={843.73932654001,26,86},["32:Horde:1446"]={843.73932654001,26,132},["33:Horde:1446"]={679.61690906237,60,136},["33:Horde:1441"]={679.61690906237,60,82},["34:Horde:1441"]={576.52871641791,41,82},["34:Horde:1446"]={576.52871641791,41,120},["39:Horde:1446"]={957.81825273632,41,210},["39:Horde:1441"]={957.81825273632,41,88},["40:Horde:1441"]={957.81825273632,49,88},["40:Horde:1446"]={957.81825273632,49,210},["41:Horde:1446"]={782.12814328358,39,170},["41:Horde:1441"]={782.12814328358,39,86},["42:Horde:1441"]={786.79111641791,43,86},["42:Horde:1446"]={786.79111641791,43,172},["43:Horde:1446"]={1068.4610228856,51,232},["43:Horde:1441"]={1068.4610228856,51,92},["44:Horde:1441"]={1068.4610228856,41,92},["44:Horde:1446"]={1068.4610228856,41,232},["45:Horde:1446"]={711.40000344941,36,118},["45:Horde:1441"]={711.40000344941,36,74},["46:Horde:1441"]={927.10891940299,49,88},["46:Horde:1446"]={927.10891940299,49,194},["47:Horde:1446"]={1021.4998447761,39,226},["47:Horde:1441"]={1021.4998447761,39,106},["48:Horde:1441"]={1021.4998447761,41,106},["48:Horde:1446"]={1021.4998447761,41,226}}

id,world=0,1
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=tm,position=onMap(tm,tx,ty)} end
local function sample()
 AT.CancelQuestWalking();t=t+40;update();local M,W=painted()
 local p=AT.snapshot and AT.snapshot.path
 return p and p.yards,M,W,AT.worldStatus,AT.snapshot and AT.snapshot.selected
end
local function stable(q,count)
 local a,b,c,d=sample()
 local removed={}
 for j=1,count do removed[j]=table.remove(q.legs) end
 local e,f,g,h=sample()
 for j=count,1,-1 do table.insert(q.legs,removed[j]) end
 assert(a==e and b==f and c==g and d==h,"cross-chart survey may not claim an unverified pin or chart")
end
for _,s in ipairs({"Alliance","Horde"})do
 side=s
 for _,row in ipairs(cases)do
  local i; i,m,x,y,z,tm,tx,ty=unpack(row)
  for _,region in ipairs({m,tm})do
   mapShown=region
   assert(AT.GetWalkingNavigationID()==-1)
   local D,M,W,S,goal=sample()
   local nx,ny=norm(tm,tx,ty)
   local E=expected[i..":"..s..":"..region]
   assert(S=="routed" and D and math.abs(D-E[1])<.01 and M>0 and W>0 and M==E[2] and W==E[3] and goal and goal.map==tm and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7,"Tanaris-Thousand Needles exact native waypoint must draw both maps: "..i..":"..s..":"..region)
   if region==m and (i==9 or i==21 or i==25 or i==32 or i==33 or i==45) then
    local db=AT.NQTDB; local q=(s=="Alliance" and db.NativeSurveyLegs or db.HordeNativeSurveyLegs)[m]
    local orig,dst,px,py,pz=m,tm,tx,ty,z
    for j=1,8 do
     clientBuild=j==1 and "71140" or "71139"; indoors=j==2; instance=j==3
     z=pz+(j==4 and 25 or 0);side=j==5 and "Unknown" or s
     m=j==6 and 1414 or orig; ty=py+(j==7 and 8 or 0);tm=j==8 and orig or dst
     stable(q,orig==1441 and 1 or 5)
    end
    m,tm,tx,ty,z,side=orig,dst,px,py,pz,s
   end
  end
 end
end
print("Six exact cross-chart native pins, 30 established controls, both faction and world chart views; 96 safety checks")
