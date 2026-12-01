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

local examples={{3,7828,1,2,21.1,-4310.7,122.18452453613281,4.8,-3495.9,118.17110443115234,{{2926,384060,15,1},{2925,384061,15,1}}},{4,7828,2,1,4.8,-3495.9,118.17110443115234,21.1,-4310.7,122.18452453613281,{{2926,384060,15,1},{2925,384061,15,1}}},{5,7828,1,2,-30.2,-4279.7,118.4844741821289,304.9,-3538.2,129.79603576660156,{{2926,384060,15,1},{2925,384061,15,1}}},{6,7828,2,1,304.9,-3538.2,129.79603576660156,-30.2,-4279.7,118.4844741821289,{{2926,384060,15,1},{2925,384061,15,1}}},{7,7828,1,2,144,-3846,130.413818359375,-95.4,-3068.7,119.64496612548828,{{2926,384060,15,1},{2925,384061,15,1}}},{8,7828,2,1,-95.4,-3068.7,119.64496612548828,144,-3846,130.413818359375,{{2926,384060,15,1},{2925,384061,15,1}}},{12,7828,2,1,-20.4,-3633.8,117.2009048461914,162.2,-4425.1,125.97071838378906,{{2926,384060,15,1},{2925,384061,15,1}}},{13,7828,1,2,144,-3846,130.413818359375,150.4,-3037,130.55648803710938,{{2926,384060,15,1},{2925,384061,15,1}}},{14,7828,2,1,150.4,-3037,130.55648803710938,144,-3846,130.413818359375,{{2926,384060,15,1},{2925,384061,15,1}}},{17,7828,1,2,84.2,-4040.1,131.34251403808594,-129.8,-3261.9,117.87342071533203,{{2926,384060,15,1},{2925,384061,15,1}}},{18,7828,2,1,-129.8,-3261.9,117.87342071533203,84.2,-4040.1,131.34251403808594,{{2926,384060,15,1},{2925,384061,15,1}}},{19,7828,1,2,-137.1,-4289.4,120.84626770019531,4.8,-3495.9,118.17110443115234,{{2926,384060,15,1},{2925,384061,15,1}}},{20,7828,2,1,4.8,-3495.9,118.17110443115234,-137.1,-4289.4,120.84626770019531,{{2926,384060,15,1},{2925,384061,15,1}}},{22,7828,2,1,-20.4,-3633.8,117.2009048461914,97.1,-4428.8,141.95652770996094,{{2926,384060,15,1},{2925,384061,15,1}}},{27,7828,1,2,332.2,-4174.9,120.0346450805664,203,-3383,120.1328353881836,{{2926,384060,15,1},{2925,384061,15,1}}},{28,7828,2,1,203,-3383,120.1328353881836,332.2,-4174.9,120.0346450805664,{{2926,384060,15,1},{2925,384061,15,1}}},{31,7828,1,2,84.2,-4040.1,131.34251403808594,4.7,-3249.9,118.19361114501953,{{2926,384060,15,1},{2925,384061,15,1}}},{32,7828,2,1,4.7,-3249.9,118.19361114501953,84.2,-4040.1,131.34251403808594,{{2926,384060,15,1},{2925,384061,15,1}}},{33,7828,1,2,88.7,-4343.9,118.39447784423828,87.1,-3549.8,123.7015609741211,{{2926,384060,15,1},{2925,384061,15,1}}},{34,7828,2,1,87.1,-3549.8,123.7015609741211,88.7,-4343.9,118.39447784423828,{{2926,384060,15,1},{2925,384061,15,1}}},{39,7828,1,2,88.7,-4343.9,118.39447784423828,90.1,-3557.8,124.52622985839844,{{2926,384060,15,1},{2925,384061,15,1}}},{40,7828,2,1,90.1,-3557.8,124.52622985839844,88.7,-4343.9,118.39447784423828,{{2926,384060,15,1},{2925,384061,15,1}}},{41,7844,1,2,476.6,-3648.9,121.74433898925781,-286.1,-3349.5,145.696533203125,{{4466,383891,30,1},{4467,383892,15,1}}},{42,7844,2,1,-286.1,-3349.5,145.696533203125,476.6,-3648.9,121.74433898925781,{{4466,383891,30,1},{4467,383892,15,1}}},{43,7844,1,2,-311.1,-3371.9,151.300048828125,468.5,-3615.9,118.63225555419922,{{4466,383891,30,1},{4467,383892,15,1}}},{44,7844,2,1,468.5,-3615.9,118.63225555419922,-311.1,-3371.9,151.300048828125,{{4466,383891,30,1},{4467,383892,15,1}}},{49,7844,1,2,-269.4,-3307.4,132.73562622070312,470.8,-3626.2,118.9030990600586,{{4466,383891,30,1},{4467,383892,15,1}}},{50,7844,2,1,470.8,-3626.2,118.9030990600586,-269.4,-3307.4,132.73562622070312,{{4466,383891,30,1},{4467,383892,15,1}}},{51,7844,1,2,471.7,-3620.3,118.51675415039062,-286.1,-3349.5,145.696533203125,{{4466,383891,30,1},{4467,383892,15,1}}},{52,7844,2,1,-286.1,-3349.5,145.696533203125,471.7,-3620.3,118.51675415039062,{{4466,383891,30,1},{4467,383892,15,1}}},{55,7844,1,2,476.6,-3648.9,121.74433898925781,-274.1,-3383.1,150.79058837890625,{{4466,383891,30,1},{4467,383892,15,1}}},{56,7844,2,1,-274.1,-3383.1,150.79058837890625,476.6,-3648.9,121.74433898925781,{{4466,383891,30,1},{4467,383892,15,1}}},{59,7844,1,2,476.6,-3648.9,121.74433898925781,-222.9,-3291.8,123.62701416015625,{{4466,383891,30,1},{4467,383892,15,1}}},{60,7844,2,1,-222.9,-3291.8,123.62701416015625,476.6,-3648.9,121.74433898925781,{{4466,383891,30,1},{4467,383892,15,1}}},{61,7844,1,2,471.7,-3620.3,118.51675415039062,-274.1,-3383.1,150.79058837890625,{{4466,383891,30,1},{4467,383892,15,1}}},{62,7844,2,1,-274.1,-3383.1,150.79058837890625,471.7,-3620.3,118.51675415039062,{{4466,383891,30,1},{4467,383892,15,1}}},{63,7844,1,2,449.5,-3607.6,119.54672241210938,-286.1,-3349.5,145.696533203125,{{4466,383891,30,1},{4467,383892,15,1}}},{64,7844,2,1,-286.1,-3349.5,145.696533203125,449.5,-3607.6,119.54672241210938,{{4466,383891,30,1},{4467,383892,15,1}}},{65,7844,1,2,217,-4352,120.41873168945312,468.5,-3615.9,118.63225555419922,{{4466,383891,30,1},{4467,383892,15,1}}},{66,7844,2,1,468.5,-3615.9,118.63225555419922,217,-4352,120.41873168945312,{{4466,383891,30,1},{4467,383892,15,1}}},{67,7844,1,2,254.1,-4362.9,120.75740051269531,468.5,-3615.9,118.63225555419922,{{4466,383891,30,1},{4467,383892,15,1}}},{68,7844,2,1,468.5,-3615.9,118.63225555419922,254.1,-4362.9,120.75740051269531,{{4466,383891,30,1},{4467,383892,15,1}}},{75,7844,1,2,447,-3584.9,118.53805541992188,-286.1,-3349.5,145.696533203125,{{4466,383891,30,1},{4467,383892,15,1}}},{76,7844,2,1,-286.1,-3349.5,145.696533203125,447,-3584.9,118.53805541992188,{{4466,383891,30,1},{4467,383892,15,1}}},{77,7844,1,2,471.7,-3620.3,118.51675415039062,-222.9,-3291.8,123.62701416015625,{{4466,383891,30,1},{4467,383892,15,1}}},{78,7844,2,1,-222.9,-3291.8,123.62701416015625,471.7,-3620.3,118.51675415039062,{{4466,383891,30,1},{4467,383892,15,1}}},{83,3128,3,4,295.6,-3190.7,118.43647766113281,-131.4,-2563.9,120.98988342285156,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{84,3128,4,3,-131.4,-2563.9,120.98988342285156,295.6,-3190.7,118.43647766113281,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{85,3128,3,4,318.1,-3151.1,120.44037628173828,-131.4,-2563.9,120.98988342285156,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{86,3128,4,3,-131.4,-2563.9,120.98988342285156,318.1,-3151.1,120.44037628173828,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{87,3128,3,4,264.8,-3169.3,120.72344970703125,-131.4,-2563.9,120.98988342285156,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{88,3128,4,3,-131.4,-2563.9,120.98988342285156,264.8,-3169.3,120.72344970703125,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{91,3128,3,4,276.3,-3134.2,121.46826934814453,-131.4,-2563.9,120.98988342285156,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{92,3128,4,3,-131.4,-2563.9,120.98988342285156,276.3,-3134.2,121.46826934814453,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{93,3128,3,4,331.3,-3078.2,120.65726470947266,-131.4,-2563.9,120.98988342285156,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{97,3128,3,4,193.9,-3155.2,120.41448974609375,-131.4,-2563.9,120.98988342285156,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{98,3128,4,3,-131.4,-2563.9,120.98988342285156,193.9,-3155.2,120.41448974609375,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{107,3128,3,4,232.7,-3108.6,120.56884002685547,-131.4,-2563.9,120.98988342285156,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{108,3128,4,3,-131.4,-2563.9,120.98988342285156,232.7,-3108.6,120.56884002685547,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{113,3128,3,4,265.5,-3067.5,120.7107162475586,-131.4,-2563.9,120.98988342285156,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{114,3128,4,3,-131.4,-2563.9,120.98988342285156,265.5,-3067.5,120.7107162475586,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{115,3128,3,4,252,-3559.2,130.15322875976562,199.4,-2923.7,111.45264434814453,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{116,3128,4,3,199.4,-2923.7,111.45264434814453,252,-3559.2,130.15322875976562,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{117,3128,3,4,110.4,-3022.4,130.4882049560547,138.9,-3657.8,133.657958984375,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}},{118,3128,4,3,138.9,-3657.8,133.657958984375,110.4,-3022.4,130.4882049560547,{{9590,382280,2,0},{9589,382281,6,0},{9591,382282,20,0},{9592,382283,40,0}}}}

-- Official 71139 observation pairs: player kill-credit poses, not claimed creature spawns.
local expected={["3:Alliance:false"]={"routed",884.47926766169,39,204,7828,true},
["3:Alliance:true"]={"routed",884.47926766169,39,204,-1,true},
["4:Alliance:false"]={"routed",884.47926766169,39,204,7828,true},
["4:Alliance:true"]={"routed",884.47926766169,39,204,-1,true},
["5:Alliance:false"]={"routed",878.78199402985,39,186,7828,true},
["5:Alliance:true"]={"routed",878.78199402985,39,186,-1,true},
["6:Alliance:false"]={"routed",878.78199402985,39,186,7828,true},
["6:Alliance:true"]={"routed",878.78199402985,39,186,-1,true},
["7:Alliance:false"]={"routed",902.33114427861,39,206,7828,true},
["7:Alliance:true"]={"routed",902.33114427861,39,206,-1,true},
["8:Alliance:false"]={"routed",902.33114427861,49,206,7828,true},
["8:Alliance:true"]={"routed",902.33114427861,49,206,-1,true},
["12:Alliance:false"]={"routed",925.64600995025,57,216,7828,true},
["12:Alliance:true"]={"routed",925.64600995025,57,216,-1,true},
["13:Alliance:false"]={"routed",897.66817114428,39,204,7828,true},
["13:Alliance:true"]={"routed",897.66817114428,39,204,-1,true},
["14:Alliance:false"]={"routed",897.66817114428,39,204,7828,true},
["14:Alliance:true"]={"routed",897.66817114428,39,204,-1,true},
["17:Alliance:false"]={"routed",888.90795621891,39,196,7828,true},
["17:Alliance:true"]={"routed",888.90795621891,39,196,-1,true},
["18:Alliance:false"]={"routed",888.90795621891,39,196,7828,true},
["18:Alliance:true"]={"routed",888.90795621891,39,196,-1,true},
["19:Alliance:false"]={"routed",926.5431880597,39,198,7828,true},
["19:Alliance:true"]={"routed",926.5431880597,39,198,-1,true},
["20:Alliance:false"]={"routed",926.5431880597,39,198,7828,true},
["20:Alliance:true"]={"routed",926.5431880597,39,198,-1,true},
["22:Alliance:false"]={"routed",972.04145671642,57,226,7828,true},
["22:Alliance:true"]={"routed",972.04145671642,57,226,-1,true},
["27:Alliance:false"]={"routed",882.54778905473,39,206,7828,true},
["27:Alliance:true"]={"routed",882.54778905473,39,206,-1,true},
["28:Alliance:false"]={"routed",882.54778905473,47,206,7828,true},
["28:Alliance:true"]={"routed",882.54778905473,47,206,-1,true},
["31:Alliance:false"]={"routed",840.81531542289,39,198,7828,true},
["31:Alliance:true"]={"routed",840.81531542289,39,198,-1,true},
["32:Alliance:false"]={"routed",840.81531542289,39,198,7828,true},
["32:Alliance:true"]={"routed",840.81531542289,39,198,-1,true},
["33:Alliance:false"]={"provider_missing",0,0,0,7828,false},
["33:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["34:Alliance:false"]={"provider_missing",0,0,0,7828,false},
["34:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["39:Alliance:false"]={"provider_missing",0,0,0,7828,false},
["39:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["40:Alliance:false"]={"routed",105.97979701493,21,20,7828,false},
["40:Alliance:true"]={"routed",844.11254129353,41,198,-1,true},
["41:Alliance:false"]={"routed",881.51348855721,39,190,7844,true},
["41:Alliance:true"]={"routed",881.51348855721,39,190,-1,true},
["42:Alliance:false"]={"routed",881.51348855721,39,190,7844,true},
["42:Alliance:true"]={"routed",881.51348855721,39,190,-1,true},
["43:Alliance:false"]={"routed",891.63945074627,41,200,7844,true},
["43:Alliance:true"]={"routed",891.63945074627,41,200,-1,true},
["44:Alliance:false"]={"routed",891.63945074627,43,200,7844,true},
["44:Alliance:true"]={"routed",891.63945074627,43,200,-1,true},
["49:Alliance:false"]={"routed",35.138021890547,9,8,7844,false},
["49:Alliance:true"]={"routed",878.21626268657,39,190,-1,true},
["50:Alliance:false"]={"provider_missing",0,0,0,7844,false},
["50:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["51:Alliance:false"]={"provider_missing",0,0,0,7844,false},
["51:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["52:Alliance:false"]={"arrival",0,0,0,7844,false},
["52:Alliance:true"]={"routed",869.69033233831,39,192,-1,true},
["55:Alliance:false"]={"routed",857.06716019901,39,188,7844,true},
["55:Alliance:true"]={"routed",857.06716019901,39,188,-1,true},
["56:Alliance:false"]={"routed",857.06716019901,39,188,7844,true},
["56:Alliance:true"]={"routed",857.06716019901,39,188,-1,true},
["59:Alliance:false"]={"routed",848.87267661692,39,176,7844,true},
["59:Alliance:true"]={"routed",848.87267661692,39,176,-1,true},
["60:Alliance:false"]={"routed",848.87267661692,41,176,7844,true},
["60:Alliance:true"]={"routed",848.87267661692,41,176,-1,true},
["61:Alliance:false"]={"provider_missing",0,0,0,7844,false},
["61:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["62:Alliance:false"]={"arrival",0,0,0,7844,false},
["62:Alliance:true"]={"routed",845.2440039801,39,190,-1,true},
["63:Alliance:false"]={"provider_missing",0,0,0,7844,false},
["63:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["64:Alliance:false"]={"arrival",0,0,0,7844,false},
["64:Alliance:true"]={"routed",829.88933731343,39,182,-1,true},
["65:Alliance:false"]={"routed",880.38202587065,41,198,7844,true},
["65:Alliance:true"]={"routed",880.38202587065,41,198,-1,true},
["66:Alliance:false"]={"routed",880.38202587065,43,198,7844,true},
["66:Alliance:true"]={"routed",880.38202587065,43,198,-1,true},
["67:Alliance:false"]={"routed",878.45054726368,40,200,7844,true},
["67:Alliance:true"]={"routed",878.45054726368,40,200,-1,true},
["68:Alliance:false"]={"routed",878.45054726368,43,200,7844,true},
["68:Alliance:true"]={"routed",878.45054726368,43,200,-1,true},
["75:Alliance:false"]={"routed",831.25508457711,39,184,7844,true},
["75:Alliance:true"]={"routed",831.25508457711,39,184,-1,true},
["76:Alliance:false"]={"routed",831.25508457711,39,184,7844,true},
["76:Alliance:true"]={"routed",831.25508457711,39,184,-1,true},
["77:Alliance:false"]={"provider_missing",0,0,0,7844,false},
["77:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["78:Alliance:false"]={"arrival",0,0,0,7844,false},
["78:Alliance:true"]={"routed",837.04952039801,41,178,-1,true},
["83:Alliance:false"]={"routed",812.93463880597,39,162,3128,true},
["83:Alliance:true"]={"routed",812.93463880597,39,162,-1,true},
["84:Alliance:false"]={"routed",812.93463880597,39,162,3128,true},
["84:Alliance:true"]={"routed",812.93463880597,39,162,-1,true},
["85:Alliance:false"]={"routed",779.72809552239,39,152,3128,true},
["85:Alliance:true"]={"routed",779.72809552239,39,152,-1,true},
["86:Alliance:false"]={"routed",779.72809552239,39,152,3128,true},
["86:Alliance:true"]={"routed",779.72809552239,39,152,-1,true},
["87:Alliance:false"]={"routed",783.82533731343,39,158,3128,true},
["87:Alliance:true"]={"routed",783.82533731343,39,158,-1,true},
["88:Alliance:false"]={"routed",783.82533731343,39,158,3128,true},
["88:Alliance:true"]={"routed",783.82533731343,39,158,-1,true},
["91:Alliance:false"]={"routed",747.3215681592,39,148,3128,true},
["91:Alliance:true"]={"routed",747.3215681592,39,148,-1,true},
["92:Alliance:false"]={"routed",747.3215681592,39,148,3128,true},
["92:Alliance:true"]={"routed",747.3215681592,39,148,-1,true},
["93:Alliance:false"]={"routed",719.34372935323,39,136,3128,true},
["93:Alliance:true"]={"routed",719.34372935323,39,136,-1,true},
["97:Alliance:false"]={"routed",724.24098706468,38,148,3128,true},
["97:Alliance:true"]={"routed",724.24098706468,38,148,-1,true},
["98:Alliance:false"]={"routed",724.24098706468,39,148,3128,true},
["98:Alliance:true"]={"routed",724.24098706468,39,148,-1,true},
["107:Alliance:false"]={"routed",706.95484179104,39,142,3128,true},
["107:Alliance:true"]={"routed",706.95484179104,39,142,-1,true},
["108:Alliance:false"]={"routed",706.95484179104,39,142,3128,true},
["108:Alliance:true"]={"routed",706.95484179104,39,142,-1,true},
["113:Alliance:false"]={"routed",680.34275024876,38,132,3128,true},
["113:Alliance:true"]={"routed",680.34275024876,38,132,-1,true},
["114:Alliance:false"]={"routed",680.34275024876,39,132,3128,true},
["114:Alliance:true"]={"routed",680.34275024876,39,132,-1,true},
["115:Alliance:false"]={"arrival",0,0,0,3128,false},
["115:Alliance:true"]={"routed",699.4632119403,39,160,-1,true},
["116:Alliance:false"]={"provider_missing",0,0,0,3128,false},
["116:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["117:Alliance:false"]={"routed",702.76043781095,39,160,3128,true},
["117:Alliance:true"]={"routed",702.76043781095,39,160,-1,true},
["118:Alliance:false"]={"routed",702.76043781095,39,160,3128,true},
["118:Alliance:true"]={"routed",702.76043781095,39,160,-1,true},
["3:Horde:false"]={"routed",884.47926766169,39,204,7828,true},
["3:Horde:true"]={"routed",884.47926766169,39,204,-1,true},
["4:Horde:false"]={"routed",884.47926766169,39,204,7828,true},
["4:Horde:true"]={"routed",884.47926766169,39,204,-1,true},
["5:Horde:false"]={"routed",878.78199402985,39,186,7828,true},
["5:Horde:true"]={"routed",878.78199402985,39,186,-1,true},
["6:Horde:false"]={"routed",878.78199402985,39,186,7828,true},
["6:Horde:true"]={"routed",878.78199402985,39,186,-1,true},
["7:Horde:false"]={"routed",902.33114427861,39,206,7828,true},
["7:Horde:true"]={"routed",902.33114427861,39,206,-1,true},
["8:Horde:false"]={"routed",902.33114427861,49,206,7828,true},
["8:Horde:true"]={"routed",902.33114427861,49,206,-1,true},
["12:Horde:false"]={"routed",925.64600995025,57,216,7828,true},
["12:Horde:true"]={"routed",925.64600995025,57,216,-1,true},
["13:Horde:false"]={"routed",897.66817114428,39,204,7828,true},
["13:Horde:true"]={"routed",897.66817114428,39,204,-1,true},
["14:Horde:false"]={"routed",897.66817114428,39,204,7828,true},
["14:Horde:true"]={"routed",897.66817114428,39,204,-1,true},
["17:Horde:false"]={"routed",888.90795621891,39,196,7828,true},
["17:Horde:true"]={"routed",888.90795621891,39,196,-1,true},
["18:Horde:false"]={"routed",888.90795621891,39,196,7828,true},
["18:Horde:true"]={"routed",888.90795621891,39,196,-1,true},
["19:Horde:false"]={"routed",926.5431880597,39,198,7828,true},
["19:Horde:true"]={"routed",926.5431880597,39,198,-1,true},
["20:Horde:false"]={"routed",926.5431880597,39,198,7828,true},
["20:Horde:true"]={"routed",926.5431880597,39,198,-1,true},
["22:Horde:false"]={"routed",972.04145671642,57,226,7828,true},
["22:Horde:true"]={"routed",972.04145671642,57,226,-1,true},
["27:Horde:false"]={"routed",882.54778905473,39,206,7828,true},
["27:Horde:true"]={"routed",882.54778905473,39,206,-1,true},
["28:Horde:false"]={"routed",882.54778905473,47,206,7828,true},
["28:Horde:true"]={"routed",882.54778905473,47,206,-1,true},
["31:Horde:false"]={"routed",840.81531542289,39,198,7828,true},
["31:Horde:true"]={"routed",840.81531542289,39,198,-1,true},
["32:Horde:false"]={"routed",840.81531542289,39,198,7828,true},
["32:Horde:true"]={"routed",840.81531542289,39,198,-1,true},
["33:Horde:false"]={"routed",869.63114551518,16,72,7828,true},
["33:Horde:true"]={"routed",869.63114551518,16,72,-1,true},
["34:Horde:false"]={"routed",869.63114258625,8,52,7828,true},
["34:Horde:true"]={"routed",869.63114258625,8,52,-1,true},
["39:Horde:false"]={"routed",859.24431320184,16,62,7828,true},
["39:Horde:true"]={"routed",859.24431320184,16,62,-1,true},
["40:Horde:false"]={"routed",105.97979701493,21,20,7828,false},
["40:Horde:true"]={"routed",844.11254129353,41,198,-1,true},
["41:Horde:false"]={"routed",881.51348855721,39,190,7844,true},
["41:Horde:true"]={"routed",881.51348855721,39,190,-1,true},
["42:Horde:false"]={"routed",881.51348855721,39,190,7844,true},
["42:Horde:true"]={"routed",881.51348855721,39,190,-1,true},
["43:Horde:false"]={"routed",891.63945074627,41,200,7844,true},
["43:Horde:true"]={"routed",891.63945074627,41,200,-1,true},
["44:Horde:false"]={"routed",891.63945074627,43,200,7844,true},
["44:Horde:true"]={"routed",891.63945074627,43,200,-1,true},
["49:Horde:false"]={"routed",35.138021890547,9,8,7844,false},
["49:Horde:true"]={"routed",878.21626268657,39,190,-1,true},
["50:Horde:false"]={"routed",885.24484943718,24,108,7844,true},
["50:Horde:true"]={"routed",885.24484943718,24,108,-1,true},
["51:Horde:false"]={"routed",877.80519007183,22,84,7844,true},
["51:Horde:true"]={"routed",877.80519007183,22,84,-1,true},
["52:Horde:false"]={"arrival",0,0,0,7844,false},
["52:Horde:true"]={"routed",869.69033233831,39,192,-1,true},
["55:Horde:false"]={"routed",857.06716019901,39,188,7844,true},
["55:Horde:true"]={"routed",857.06716019901,39,188,-1,true},
["56:Horde:false"]={"routed",857.06716019901,39,188,7844,true},
["56:Horde:true"]={"routed",857.06716019901,39,188,-1,true},
["59:Horde:false"]={"routed",848.87267661692,39,176,7844,true},
["59:Horde:true"]={"routed",848.87267661692,39,176,-1,true},
["60:Horde:false"]={"routed",848.87267661692,41,176,7844,true},
["60:Horde:true"]={"routed",848.87267661692,41,176,-1,true},
["61:Horde:false"]={"routed",851.66925285712,32,90,7844,true},
["61:Horde:true"]={"routed",851.66925285712,32,90,-1,true},
["62:Horde:false"]={"arrival",0,0,0,7844,false},
["62:Horde:true"]={"routed",845.2440039801,39,190,-1,true},
["63:Horde:false"]={"routed",843.69457914962,4,82,7844,true},
["63:Horde:true"]={"routed",843.69457914962,4,82,-1,true},
["64:Horde:false"]={"arrival",0,0,0,7844,false},
["64:Horde:true"]={"routed",829.88933731343,39,182,-1,true},
["65:Horde:false"]={"routed",880.38202587065,41,198,7844,true},
["65:Horde:true"]={"routed",880.38202587065,41,198,-1,true},
["66:Horde:false"]={"routed",880.38202587065,43,198,7844,true},
["66:Horde:true"]={"routed",880.38202587065,43,198,-1,true},
["67:Horde:false"]={"routed",878.45054726368,40,200,7844,true},
["67:Horde:true"]={"routed",878.45054726368,40,200,-1,true},
["68:Horde:false"]={"routed",878.45054726368,43,200,7844,true},
["68:Horde:true"]={"routed",878.45054726368,43,200,-1,true},
["75:Horde:false"]={"routed",831.25508457711,39,184,7844,true},
["75:Horde:true"]={"routed",831.25508457711,39,184,-1,true},
["76:Horde:false"]={"routed",831.25508457711,39,184,7844,true},
["76:Horde:true"]={"routed",831.25508457711,39,184,-1,true},
["77:Horde:false"]={"routed",838.46184475807,30,116,7844,true},
["77:Horde:true"]={"routed",838.46184475807,30,116,-1,true},
["78:Horde:false"]={"arrival",0,0,0,7844,false},
["78:Horde:true"]={"routed",837.04952039801,41,178,-1,true},
["83:Horde:false"]={"routed",812.93463880597,39,162,3128,true},
["83:Horde:true"]={"routed",812.93463880597,39,162,-1,true},
["84:Horde:false"]={"routed",812.93463880597,39,162,3128,true},
["84:Horde:true"]={"routed",812.93463880597,39,162,-1,true},
["85:Horde:false"]={"routed",779.72809552239,39,152,3128,true},
["85:Horde:true"]={"routed",779.72809552239,39,152,-1,true},
["86:Horde:false"]={"routed",779.72809552239,39,152,3128,true},
["86:Horde:true"]={"routed",779.72809552239,39,152,-1,true},
["87:Horde:false"]={"routed",783.82533731343,39,158,3128,true},
["87:Horde:true"]={"routed",783.82533731343,39,158,-1,true},
["88:Horde:false"]={"routed",783.82533731343,39,158,3128,true},
["88:Horde:true"]={"routed",783.82533731343,39,158,-1,true},
["91:Horde:false"]={"routed",747.3215681592,39,148,3128,true},
["91:Horde:true"]={"routed",747.3215681592,39,148,-1,true},
["92:Horde:false"]={"routed",747.3215681592,39,148,3128,true},
["92:Horde:true"]={"routed",747.3215681592,39,148,-1,true},
["93:Horde:false"]={"routed",719.34372935323,39,136,3128,true},
["93:Horde:true"]={"routed",719.34372935323,39,136,-1,true},
["97:Horde:false"]={"routed",724.24098706468,38,148,3128,true},
["97:Horde:true"]={"routed",724.24098706468,38,148,-1,true},
["98:Horde:false"]={"routed",724.24098706468,39,148,3128,true},
["98:Horde:true"]={"routed",724.24098706468,39,148,-1,true},
["107:Horde:false"]={"routed",706.95484179104,39,142,3128,true},
["107:Horde:true"]={"routed",706.95484179104,39,142,-1,true},
["108:Horde:false"]={"routed",706.95484179104,39,142,3128,true},
["108:Horde:true"]={"routed",706.95484179104,39,142,-1,true},
["113:Horde:false"]={"routed",680.34275024876,38,132,3128,true},
["113:Horde:true"]={"routed",680.34275024876,38,132,-1,true},
["114:Horde:false"]={"routed",680.34275024876,39,132,3128,true},
["114:Horde:true"]={"routed",680.34275024876,39,132,-1,true},
["115:Horde:false"]={"arrival",0,0,0,3128,false},
["115:Horde:true"]={"routed",699.4632119403,39,160,-1,true},
["116:Horde:false"]={"routed",712.10138206735,20,72,3128,true},
["116:Horde:true"]={"routed",712.10138206735,20,72,-1,true},
["117:Horde:false"]={"routed",702.76043781095,39,160,3128,true},
["117:Horde:true"]={"routed",702.76043781095,39,160,-1,true},
["118:Horde:false"]={"routed",702.76043781095,39,160,3128,true},
["118:Horde:true"]={"routed",702.76043781095,39,160,-1,true}}
local changed={[33]=true,[34]=true,[39]=true,[50]=true,[51]=true,[61]=true,[63]=true,[77]=true,[116]=true}
m,tm,mapShown,world=1425,1425,1425,0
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
 assert(found,"exact Hinterlands guard record missing")
 local prior={sample()}
 table.insert(q.legs,j,found)
 for i,a in ipairs(before) do assert(a==prior[i],"invalid signed-cell condition changed runtime output") end
end
for _,s in ipairs({"Alliance","Horde"}) do side=s
 for _,row in ipairs(examples) do
  local i,priorIndex,activeIndex,targetZ,units
  i,id,priorIndex,activeIndex,x,y,z,tx,ty,targetZ,units=unpack(row)
  for _,pin in ipairs({false,true}) do
   pinned=pin; native=not pin; objective={}
   for j,unit in ipairs(units) do objective[j]={type=unit[4]==1 and "monster" or "item",creatureID=unit[4]==1 and unit[1] or nil,itemID=unit[4]==0 and unit[1] or nil,objectiveID=unit[2],numRequired=unit[3],finished=j~=activeIndex,text="Monsters slain"} end
   assert(objective[priorIndex].finished and not objective[activeIndex].finished)
   local key=i..":"..s..":"..tostring(pin)
   local E=assert(expected[key])
   local st,Y,M,W,nav,hit=sample()
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Hinterlands objective changed: "..key)
   if changed[i] and pin and s=="Horde" then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[1425])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 1415 or 1425;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guarded(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=1425;ty=targetY;side=s
    local old=AT.NQTDB.FactionSettlementHazards; local check={[0]={},[1]=old[1]}; for _,v in ipairs(old[0]) do table.insert(check[0],v) end; table.insert(check[0],{1,x-2,y-2,x+2,y+2}); AT.NQTDB.FactionSettlementHazards=check; local guardedStatus,d,a,b=sample(); assert(a==0 and b==0 and d==0 and guardedStatus~="routed","exact signed path ignored an opposing-faction guard"); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("Hinterlands objective hops: 9 independently surveyed Horde active/native directions; 242 other replay outputs and 72 guard controls unchanged")
