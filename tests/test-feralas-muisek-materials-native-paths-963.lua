-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local addon="NQT"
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




m,world,tm,mapShown=1444,1,1444,1444
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {3,3124,381834,9595,10,0,-5470.7,1564.1,36.917911529541016,-5428.5,1605.7},
 {4,3124,381834,9595,10,0,-5428.5,1605.7,47.75310134887695,-5470.7,1564.1},
 {5,3124,381834,9595,10,0,-5238,1596.5,58.10221481323242,-5229.3,1537.4},
 {6,3124,381834,9595,10,0,-5229.3,1537.4,50.99653244018555,-5238,1596.5},
 {10,3124,381834,9595,10,0,-5249,1512.3,41.874603271484375,-5238,1596.5},
 {11,3124,381834,9595,10,0,-5328,1584.5,45.386993408203125,-5238,1596.5},
 {12,3124,381834,9595,10,0,-5428.5,1605.7,47.75310134887695,-5339.7,1570.8},
 {13,3124,381834,9595,10,0,-5339.7,1570.8,40.821224212646484,-5428.5,1605.7},
 {14,3125,382211,9596,8,0,-4610.2,680.1,50.50289535522461,-4598.3,721.6},
 {15,3125,382211,9596,8,0,-4598.3,721.6,48.87421417236328,-4610.2,680.1},
 {16,3125,382211,9596,8,0,-4598.3,721.6,48.87421417236328,-4572.9,765.2},
 {17,3125,382211,9596,8,0,-4572.9,765.2,47.01689147949219,-4598.3,721.6},
 {18,3125,382211,9596,8,0,-4546.5,616.2,47.68073654174805,-4527.1,566.2},
 {19,3125,382211,9596,8,0,-4527.1,566.2,60.42058563232422,-4546.5,616.2},
 {20,3125,382211,9596,8,0,-4619.6,670.9,51.209144592285156,-4598.3,721.6},
 {21,3125,382211,9596,8,0,-4603.8,643.2,47.62896728515625,-4546.5,616.2},
 {22,3125,382211,9596,8,0,-4546.5,616.2,47.68073654174805,-4603.8,643.2},
 {23,3125,382211,9596,8,0,-4603.8,643.2,47.62896728515625,-4598.3,721.6},
 {24,3125,382211,9596,8,0,-4541.2,579.6,63.5206298828125,-4603.8,643.2},
 {25,3125,382211,9596,8,0,-4610.2,680.1,50.50289535522461,-4546.5,616.2},
 {26,3125,382211,9596,8,0,-4619.6,670.9,51.209144592285156,-4546.5,616.2},
 {27,3128,382281,9589,6,0,-4577.4,774.8,47.52809524536133,-4575.5,817.8},
 {28,3128,382281,9589,6,0,-4575.5,817.8,49.60614776611328,-4577.4,774.8},
 {29,3128,382281,9589,6,0,-4594,732.9,49.960777282714844,-4577.4,774.8},
 {30,3128,382281,9589,6,0,-4577.4,774.8,47.52809524536133,-4594,732.9},
 {31,3128,382281,9589,6,0,-4599.4,730.1,49.49045944213867,-4577.4,774.8},
 {32,3128,382281,9589,6,0,-4594.6,610.7,48.946136474609375,-4538.7,578.4},
 {33,3128,382281,9589,6,0,-4538.7,578.4,63.596717834472656,-4594.6,610.7},
 {34,3128,382281,9589,6,0,-4594.6,610.7,48.946136474609375,-4542.8,561.1},
 {35,3128,382281,9589,6,0,-4542.8,561.1,62.9373779296875,-4594.6,610.7},
 {36,3128,382281,9589,6,0,-4521.1,593.5,62.87519836425781,-4594.6,610.7},
 {37,3128,382281,9589,6,0,-4521.1,593.5,62.87519836425781,-4447.4,610.3},
 {38,3128,382281,9589,6,0,-4447.4,610.3,58.61852264404297,-4521.1,593.5},
 {39,3128,382281,9589,6,0,-4594,732.9,49.960777282714844,-4575.5,817.8},
 {40,3128,382282,9591,20,0,-5775.4,1640.2,86.5434799194336,-5746.3,1671.2},
 {41,3128,382282,9591,20,0,-5746.3,1671.2,90.02793884277344,-5775.4,1640.2},
 {46,3128,382282,9591,20,0,-5247.5,1507.5,41.70990753173828,-5218,1550.7},
 {47,3128,382282,9591,20,0,-5218,1550.7,51.98286819458008,-5247.5,1507.5},
 {48,3128,382282,9591,20,0,-5218,1550.7,51.98286819458008,-5205.3,1602.1},
 {49,3128,382282,9591,20,0,-5205.3,1602.1,61.85978317260742,-5218,1550.7},
 {50,3128,382282,9591,20,0,-5280.6,1573.8,60.35332489013672,-5218,1550.7},
 {59,3128,382283,9592,40,0,-5280.6,1573.8,60.35332489013672,-5247.5,1507.5},
 {60,3128,382283,9592,40,0,-5247.5,1507.5,41.70990753173828,-5280.6,1573.8},
 {63,3128,382283,9592,40,0,-5247.5,1507.5,41.70990753173828,-5200.3,1569.1},
 {64,3128,382283,9592,40,0,-5200.3,1569.1,57.82063293457031,-5247.5,1507.5},
 {65,3128,382283,9592,40,0,-5280.6,1573.8,60.35332489013672,-5200.3,1569.1},
}
local expected={
 ["3AlliancePin"]={"routed",64.247323383085,13,12,true},
 ["3HordePin"]={"routed",64.247323383085,13,12,true},
 ["3AllianceQuest"]={"routed",64.247323383085,13,12,true},
 ["3HordeQuest"]={"routed",64.247323383085,13,12,true},
 ["4AlliancePin"]={"routed",64.247323383085,13,12,true},
 ["4HordePin"]={"routed",64.247323383085,13,12,true},
 ["4AllianceQuest"]={"routed",64.247323383085,13,12,true},
 ["4HordeQuest"]={"routed",64.247323383085,13,12,true},
 ["5AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["5HordePin"]={"routed",62.315844776119,15,14,true},
 ["5AllianceQuest"]={"routed",62.315844776119,15,14,true},
 ["5HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["6AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["6HordePin"]={"routed",62.315844776119,15,14,true},
 ["6AllianceQuest"]={"routed",62.315844776119,15,14,true},
 ["6HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["10AlliancePin"]={"routed",90.859414925373,23,22,true},
 ["10HordePin"]={"routed",90.859414925373,23,22,true},
 ["10AllianceQuest"]={"routed",90.859414925373,23,22,true},
 ["10HordeQuest"]={"routed",90.859414925373,23,22,true},
 ["11AlliancePin"]={"routed",90.859414925373,23,22,true},
 ["11HordePin"]={"routed",90.859414925373,23,22,true},
 ["11AllianceQuest"]={"routed",90.859414925373,23,22,true},
 ["11HordeQuest"]={"routed",90.859414925373,23,22,true},
 ["12AlliancePin"]={"routed",92.790893532338,21,20,true},
 ["12HordePin"]={"routed",92.790893532338,21,20,true},
 ["12AllianceQuest"]={"routed",92.790893532338,21,20,true},
 ["12HordeQuest"]={"routed",92.790893532338,21,20,true},
 ["13AlliancePin"]={"routed",104.15675968452,18,18,true},
 ["13HordePin"]={"routed",104.15675968452,18,18,true},
 ["13AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["13HordeQuest"]={"routed",104.15675968452,18,18,true},
 ["14AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["14HordePin"]={"routed",46.395446766169,11,10,true},
 ["14AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["14HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["15AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["15HordePin"]={"routed",46.395446766169,11,10,true},
 ["15AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["15HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["16AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["16HordePin"]={"routed",57.652871641791,13,12,true},
 ["16AllianceQuest"]={"routed",57.652871641791,13,12,true},
 ["16HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["17AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["17HordePin"]={"routed",57.652871641791,13,12,true},
 ["17AllianceQuest"]={"routed",57.652871641791,13,12,true},
 ["17HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["18AlliancePin"]={"routed",66.978817910448,17,16,true},
 ["18HordePin"]={"routed",66.978817910448,17,16,true},
 ["18AllianceQuest"]={"routed",66.978817910448,17,16,true},
 ["18HordeQuest"]={"routed",66.978817910448,17,16,true},
 ["19AlliancePin"]={"routed",66.978817910448,17,16,true},
 ["19HordePin"]={"routed",66.978817910448,17,16,true},
 ["19AllianceQuest"]={"routed",66.978817910448,17,16,true},
 ["19HordeQuest"]={"routed",66.978817910448,17,16,true},
 ["20AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["20HordePin"]={"routed",57.652871641791,13,12,true},
 ["20AllianceQuest"]={"routed",57.652871641791,13,12,true},
 ["20HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["21AlliancePin"]={"routed",68.989841991507,20,20,true},
 ["21HordePin"]={"routed",68.989841991507,20,20,true},
 ["21AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["21HordeQuest"]={"routed",68.989841991507,20,20,true},
 ["22AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["22HordePin"]={"routed",57.652871641791,13,12,true},
 ["22AllianceQuest"]={"routed",57.652871641791,13,12,true},
 ["22HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["23AlliancePin"]={"routed",82.441099836004,10,10,true},
 ["23HordePin"]={"routed",82.441099836004,10,10,true},
 ["23AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["23HordeQuest"]={"routed",82.441099836004,10,10,true},
 ["24AlliancePin"]={"routed",112.00851741294,25,24,true},
 ["24HordePin"]={"routed",112.00851741294,25,24,true},
 ["24AllianceQuest"]={"routed",112.00851741294,25,24,true},
 ["24HordeQuest"]={"routed",112.00851741294,25,24,true},
 ["25AlliancePin"]={"routed",90.059399004975,17,16,true},
 ["25HordePin"]={"routed",90.059399004975,17,16,true},
 ["25AllianceQuest"]={"routed",90.059399004975,17,16,true},
 ["25HordeQuest"]={"routed",90.059399004975,17,16,true},
 ["26AlliancePin"]={"routed",94.722372139303,19,18,true},
 ["26HordePin"]={"routed",94.722372139303,19,18,true},
 ["26AllianceQuest"]={"routed",94.722372139303,19,18,true},
 ["26HordeQuest"]={"routed",94.722372139303,19,18,true},
 ["27AlliancePin"]={"routed",39.800995024876,11,10,true},
 ["27HordePin"]={"routed",39.800995024876,11,10,true},
 ["27AllianceQuest"]={"routed",39.800995024876,11,10,true},
 ["27HordeQuest"]={"routed",39.800995024876,11,10,true},
 ["28AlliancePin"]={"routed",46.273181274704,10,10,true},
 ["28HordePin"]={"routed",46.273181274704,10,10,true},
 ["28AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["28HordeQuest"]={"routed",46.273181274704,10,10,true},
 ["29AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["29HordePin"]={"routed",46.395446766169,11,10,true},
 ["29AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["29HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["30AlliancePin"]={"routed",46.395446766169,11,10,true},
 ["30HordePin"]={"routed",46.395446766169,11,10,true},
 ["30AllianceQuest"]={"routed",46.395446766169,11,10,true},
 ["30HordeQuest"]={"routed",46.395446766169,11,10,true},
 ["31AlliancePin"]={"routed",54.355645771144,13,12,true},
 ["31HordePin"]={"routed",54.355645771144,13,12,true},
 ["31AllianceQuest"]={"routed",54.355645771144,13,12,true},
 ["31HordeQuest"]={"routed",54.355645771144,13,12,true},
 ["32AlliancePin"]={"routed",80.167721393035,17,16,true},
 ["32HordePin"]={"routed",80.167721393035,17,16,true},
 ["32AllianceQuest"]={"routed",80.167721393035,17,16,true},
 ["32HordeQuest"]={"routed",80.167721393035,17,16,true},
 ["33AlliancePin"]={"routed",80.167721393035,17,16,true},
 ["33HordePin"]={"routed",80.167721393035,17,16,true},
 ["33AllianceQuest"]={"routed",80.167721393035,17,16,true},
 ["33HordeQuest"]={"routed",80.167721393035,17,16,true},
 ["34AlliancePin"]={"routed",80.167721393035,17,16,true},
 ["34HordePin"]={"routed",80.167721393035,17,16,true},
 ["34AllianceQuest"]={"routed",80.167721393035,17,16,true},
 ["34HordeQuest"]={"routed",80.167721393035,17,16,true},
 ["35AlliancePin"]={"routed",80.167721393035,17,16,true},
 ["35HordePin"]={"routed",80.167721393035,17,16,true},
 ["35AllianceQuest"]={"routed",80.167721393035,17,16,true},
 ["35HordeQuest"]={"routed",80.167721393035,17,16,true},
 ["36AlliancePin"]={"routed",90.859414925373,23,22,true},
 ["36HordePin"]={"routed",90.859414925373,23,22,true},
 ["36AllianceQuest"]={"routed",90.859414925373,23,22,true},
 ["36HordeQuest"]={"routed",90.859414925373,23,22,true},
 ["37AlliancePin"]={"routed",78.23624278607,19,18,true},
 ["37HordePin"]={"routed",78.23624278607,19,18,true},
 ["37AllianceQuest"]={"routed",78.23624278607,19,18,true},
 ["37HordeQuest"]={"routed",78.23624278607,19,18,true},
 ["38AlliancePin"]={"routed",78.23624278607,19,18,true},
 ["38HordePin"]={"routed",78.23624278607,19,18,true},
 ["38AllianceQuest"]={"routed",78.23624278607,19,18,true},
 ["38HordeQuest"]={"routed",78.23624278607,19,18,true},
 ["39AlliancePin"]={"routed",86.196441791045,21,20,true},
 ["39HordePin"]={"routed",86.196441791045,21,20,true},
 ["39AllianceQuest"]={"routed",86.196441791045,21,20,true},
 ["39HordeQuest"]={"routed",86.196441791045,21,20,true},
 ["40AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["40HordePin"]={"routed",41.732473631841,9,8,true},
 ["40AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["40HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["41AlliancePin"]={"routed",41.732473631841,9,8,true},
 ["41HordePin"]={"routed",41.732473631841,9,8,true},
 ["41AllianceQuest"]={"routed",41.732473631841,9,8,true},
 ["41HordeQuest"]={"routed",41.732473631841,9,8,true},
 ["46AlliancePin"]={"routed",52.989898507463,11,10,true},
 ["46HordePin"]={"routed",52.989898507463,11,10,true},
 ["46AllianceQuest"]={"routed",52.989898507463,11,10,true},
 ["46HordeQuest"]={"routed",52.989898507463,11,10,true},
 ["47AlliancePin"]={"routed",52.989898507463,11,10,true},
 ["47HordePin"]={"routed",52.989898507463,11,10,true},
 ["47AllianceQuest"]={"routed",52.989898507463,11,10,true},
 ["47HordeQuest"]={"routed",52.989898507463,11,10,true},
 ["48AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["48HordePin"]={"routed",62.315844776119,15,14,true},
 ["48AllianceQuest"]={"routed",62.315844776119,15,14,true},
 ["48HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["49AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["49HordePin"]={"routed",62.315844776119,15,14,true},
 ["49AllianceQuest"]={"routed",62.315844776119,15,14,true},
 ["49HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["50AlliancePin"]={"routed",73.573269651741,17,16,true},
 ["50HordePin"]={"routed",73.573269651741,17,16,true},
 ["50AllianceQuest"]={"routed",73.573269651741,17,16,true},
 ["50HordeQuest"]={"routed",73.573269651741,17,16,true},
 ["59AlliancePin"]={"routed",76.870495522388,17,16,true},
 ["59HordePin"]={"routed",76.870495522388,17,16,true},
 ["59AllianceQuest"]={"routed",76.870495522388,17,16,true},
 ["59HordeQuest"]={"routed",76.870495522388,17,16,true},
 ["60AlliancePin"]={"routed",76.870495522388,17,16,true},
 ["60HordePin"]={"routed",76.870495522388,17,16,true},
 ["60AllianceQuest"]={"routed",76.870495522388,17,16,true},
 ["60HordeQuest"]={"routed",76.870495522388,17,16,true},
 ["63AlliancePin"]={"routed",83.464947263682,17,16,true},
 ["63HordePin"]={"routed",83.464947263682,17,16,true},
 ["63AllianceQuest"]={"routed",83.464947263682,17,16,true},
 ["63HordeQuest"]={"routed",83.464947263682,17,16,true},
 ["64AlliancePin"]={"routed",83.464947263682,17,16,true},
 ["64HordePin"]={"routed",83.464947263682,17,16,true},
 ["64AllianceQuest"]={"routed",83.464947263682,17,16,true},
 ["64HordeQuest"]={"routed",83.464947263682,17,16,true},
 ["65AlliancePin"]={"routed",79.601990049751,21,20,true},
 ["65HordePin"]={"routed",79.601990049751,21,20,true},
 ["65AllianceQuest"]={"routed",79.601990049751,21,20,true},
 ["65HordeQuest"]={"routed",79.601990049751,21,20,true},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 if id==604 then
  objective[2]={type="item",itemID=3920,objectiveID=381236,numRequired=1,numFulfilled=1,finished=true}
  objective[3]={type="item",itemID=3921,objectiveID=381237,numRequired=1,numFulfilled=1,finished=true}
 end
 for _,mode in ipairs({"AlliancePin","HordePin","AllianceQuest","HordeQuest"}) do
  side=mode:find("Alliance",1,true) and "Alliance" or "Horde"
  pinned=mode:find("Pin",1,true)~=nil;native=not pinned
  AT.CancelQuestWalking();t=t+40;update()
  local a,b=painted()
  local route=AT.snapshot
  local u,v=norm(tm,tx,ty)
  local selected=route and route.selected
  local hit=selected and selected.map==tm and math.abs(selected.x-u)<1.e-7 and math.abs(selected.y-v)<1.e-7
   local e=assert(expected[key..mode]); local yards=route and route.path and route.path.yards or 0
   assert(AT.worldStatus==e[1] and math.abs(yards-e[2])<1.e-5 and a==e[3] and b==e[4] and (not not hit)==e[5],key.." "..mode.." Feralas replay")
 end
end
io.flush()
local restored={[13]=true,[21]=true,[23]=true,[28]=true}
local checks=0
for _,r in ipairs(cases) do
 local key,oid,item,need,monster
 key,id,oid,item,need,monster,x,y,z,tx,ty=unpack(r)
 if restored[key] then
  for _,mode in ipairs({"normal","alliance","wrong-build","indoors","instance","wrong-item","different-counter","wrong-count","already-finished","not-held","missing-marker","wrong-coordinate","ready","duplicate"}) do
   side=mode=="alliance" and "Alliance" or "Horde"
   clientBuild=mode=="wrong-build" and "71140" or "71139"
   indoors,instance=mode=="indoors",mode=="instance"
   onQuest,ready=mode~="not-held",mode=="ready"
   pinned,native=false,mode~="missing-marker"
   tx=r[10]+(mode=="wrong-coordinate" and 23 or 0)
   objective={{type="item",itemID=mode=="wrong-item" and 1 or item,objectiveID=mode=="different-counter" and 382282 or oid,numRequired=mode=="wrong-count" and need+1 or need,numFulfilled=mode=="already-finished" and need or 1,finished=mode=="already-finished"}}
   if id==3124 or id==3125 then
    objective[2]={type="item",itemID=id==3124 and 9619 or 9620,objectiveID=id==3124 and 381835 or 382212,numRequired=1,numFulfilled=1,finished=true}
   else
    objective[2]={type="item",itemID=9590,objectiveID=382280,numRequired=2,numFulfilled=2,finished=true}
   end
   if mode=="duplicate" then objective[3]=objective[1] end
   AT.CancelQuestWalking();t=t+40;update()
   local p=AT.snapshot and AT.snapshot.path
   local proof=p and p.questSurveyPhase=="exact-objective-survey" and p.questSurveyItemQuest==id and p.questSurveyItemGoal==oid
   assert(not not proof==(mode=="normal"),key.." "..mode.." Feralas active proof scope")
   checks=checks+1
  end
 end
end
assert(checks==56)
print("PASS Feralas: 12 recovered both-map outcomes, 172 unchanged, 56 exact scope checks")
