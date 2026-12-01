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

local examples={{25,3128,-4632.8,625.2,48.47030258178711,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{26,3128,-4632.8,625.2,48.47030258178711,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{27,3128,-4599.4,730.1,49.49045944213867,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{28,3128,-4599.4,730.1,49.49045944213867,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{29,3128,-4594.6,610.7,48.946136474609375,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{30,3128,-4594.6,610.7,48.946136474609375,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{31,3128,-4594,732.9,49.960777282714844,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{32,3128,-4594,732.9,49.960777282714844,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{33,3128,-4577.4,774.8,47.52809524536133,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{34,3128,-4577.4,774.8,47.52809524536133,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{35,3128,-4575.5,817.8,49.60614776611328,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{36,3128,-4575.5,817.8,49.60614776611328,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{37,3128,-4542.8,561.1,62.9373779296875,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{38,3128,-4542.8,561.1,62.9373779296875,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{39,3128,-4538.7,578.4,63.596717834472656,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{40,3128,-4538.7,578.4,63.596717834472656,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{41,3128,-4521.1,593.5,62.87519836425781,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{42,3128,-4521.1,593.5,62.87519836425781,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{43,3128,-4447.4,610.3,58.61852264404297,-4389.4,271.5,25.42104148864746,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}},{44,3128,-4447.4,610.3,58.61852264404297,-4379.8,268.5,25.78401756286621,{{382280,9590,2},{382281,9589,6},{382282,9591,20},{382283,9592,40}}}}

-- Two exact currently observed Witch Doctor Uzeri ready points for Natural Materials.
local expected={["25:Horde:1"]={"routed",492.26375323383,41,98,3128,true},
["25:Horde:2"]={"routed",504.88692537313,41,102,3128,false},
["25:Horde:3"]={"routed",492.26375323383,41,98,-1,true},
["26:Horde:1"]={"routed",504.88692537313,41,102,3128,true},
["26:Horde:2"]={"routed",504.88692537313,41,102,3128,false},
["26:Horde:3"]={"routed",504.88692537313,41,102,-1,true},
["27:Horde:1"]={"routed",558.11110845771,39,122,3128,true},
["27:Horde:2"]={"routed",570.73428059701,39,126,3128,false},
["27:Horde:3"]={"routed",558.11110845771,39,122,-1,true},
["28:Horde:1"]={"routed",570.73428059701,39,126,3128,true},
["28:Horde:2"]={"routed",570.73428059701,39,126,3128,false},
["28:Horde:3"]={"routed",570.73428059701,39,126,-1,true},
["29:Horde:1"]={"routed",438.70812338308,39,92,3128,true},
["29:Horde:2"]={"routed",451.33129552239,39,96,3128,false},
["29:Horde:3"]={"routed",438.70812338308,39,92,-1,true},
["30:Horde:1"]={"routed",451.33129552239,39,96,3128,true},
["30:Horde:2"]={"routed",451.33129552239,39,96,3128,false},
["30:Horde:3"]={"routed",451.33129552239,39,96,-1,true},
["31:Horde:1"]={"routed",566.07130746269,41,124,3128,true},
["31:Horde:2"]={"routed",578.69447960199,41,128,3128,false},
["31:Horde:3"]={"routed",566.07130746269,41,124,-1,true},
["32:Horde:1"]={"routed",578.69447960199,41,128,3128,true},
["32:Horde:2"]={"routed",578.69447960199,41,128,3128,false},
["32:Horde:3"]={"routed",578.69447960199,41,128,-1,true},
["33:Horde:1"]={"routed",599.27785074627,39,134,3128,true},
["33:Horde:2"]={"routed",611.90102288557,39,138,3128,false},
["33:Horde:3"]={"routed",599.27785074627,39,134,-1,true},
["34:Horde:1"]={"routed",611.90102288557,39,138,3128,true},
["34:Horde:2"]={"routed",611.90102288557,39,138,3128,false},
["34:Horde:3"]={"routed",611.90102288557,39,138,-1,true},
["35:Horde:1"]={"routed",677.21581118313,4,56,3128,true},
["35:Horde:2"]={"provider_missing",0,0,0,3128,false},
["35:Horde:3"]={"routed",677.21581118313,4,56,-1,true},
["36:Horde:1"]={"routed",686.00874959346,4,56,3128,true},
["36:Horde:2"]={"provider_missing",0,0,0,3128,false},
["36:Horde:3"]={"routed",686.00874959346,4,56,-1,true},
["37:Horde:1"]={"routed",367.86634825871,39,80,3128,true},
["37:Horde:2"]={"routed",380.48952039801,39,84,3128,false},
["37:Horde:3"]={"routed",367.86634825871,39,80,-1,true},
["38:Horde:1"]={"routed",380.48952039801,39,84,3128,true},
["38:Horde:2"]={"routed",380.48952039801,39,84,3128,false},
["38:Horde:3"]={"routed",380.48952039801,39,84,-1,true},
["39:Horde:1"]={"routed",383.78674626866,39,84,3128,true},
["39:Horde:2"]={"routed",396.40991840796,39,88,3128,false},
["39:Horde:3"]={"routed",383.78674626866,39,84,-1,true},
["40:Horde:1"]={"routed",396.40991840796,39,88,3128,true},
["40:Horde:2"]={"routed",396.40991840796,39,88,3128,false},
["40:Horde:3"]={"routed",396.40991840796,39,88,-1,true},
["41:Horde:1"]={"routed",389.81546666667,39,88,3128,true},
["41:Horde:2"]={"routed",402.43863880597,39,92,3128,false},
["41:Horde:3"]={"routed",389.81546666667,39,88,-1,true},
["42:Horde:1"]={"routed",402.43863880597,39,92,3128,true},
["42:Horde:2"]={"routed",402.43863880597,39,92,3128,false},
["42:Horde:3"]={"routed",402.43863880597,39,92,-1,true},
["43:Horde:1"]={"routed",409.03309054726,39,92,3128,true},
["43:Horde:2"]={"routed",421.65626268657,39,96,3128,false},
["43:Horde:3"]={"routed",409.03309054726,39,92,-1,true},
["44:Horde:1"]={"routed",421.65626268657,39,96,3128,true},
["44:Horde:2"]={"routed",421.65626268657,39,96,3128,false},
["44:Horde:3"]={"routed",421.65626268657,39,96,-1,true},
["25:Alliance:1"]={"offmesh",0,0,0,3128,false},
["25:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["25:Alliance:3"]={"offmesh",0,0,0,-1,false},
["26:Alliance:1"]={"offmesh",0,0,0,3128,false},
["26:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["26:Alliance:3"]={"offmesh",0,0,0,-1,false},
["27:Alliance:1"]={"offmesh",0,0,0,3128,false},
["27:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["27:Alliance:3"]={"offmesh",0,0,0,-1,false},
["28:Alliance:1"]={"offmesh",0,0,0,3128,false},
["28:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["28:Alliance:3"]={"offmesh",0,0,0,-1,false},
["29:Alliance:1"]={"offmesh",0,0,0,3128,false},
["29:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["29:Alliance:3"]={"offmesh",0,0,0,-1,false},
["30:Alliance:1"]={"offmesh",0,0,0,3128,false},
["30:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["30:Alliance:3"]={"offmesh",0,0,0,-1,false},
["31:Alliance:1"]={"offmesh",0,0,0,3128,false},
["31:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["31:Alliance:3"]={"offmesh",0,0,0,-1,false},
["32:Alliance:1"]={"offmesh",0,0,0,3128,false},
["32:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["32:Alliance:3"]={"offmesh",0,0,0,-1,false},
["33:Alliance:1"]={"offmesh",0,0,0,3128,false},
["33:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["33:Alliance:3"]={"offmesh",0,0,0,-1,false},
["34:Alliance:1"]={"offmesh",0,0,0,3128,false},
["34:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["34:Alliance:3"]={"offmesh",0,0,0,-1,false},
["35:Alliance:1"]={"provider_missing",0,0,0,3128,false},
["35:Alliance:2"]={"provider_missing",0,0,0,3128,false},
["35:Alliance:3"]={"provider_missing",0,0,0,-1,false},
["36:Alliance:1"]={"provider_missing",0,0,0,3128,false},
["36:Alliance:2"]={"provider_missing",0,0,0,3128,false},
["36:Alliance:3"]={"provider_missing",0,0,0,-1,false},
["37:Alliance:1"]={"offmesh",0,0,0,3128,false},
["37:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["37:Alliance:3"]={"offmesh",0,0,0,-1,false},
["38:Alliance:1"]={"offmesh",0,0,0,3128,false},
["38:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["38:Alliance:3"]={"offmesh",0,0,0,-1,false},
["39:Alliance:1"]={"offmesh",0,0,0,3128,false},
["39:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["39:Alliance:3"]={"offmesh",0,0,0,-1,false},
["40:Alliance:1"]={"offmesh",0,0,0,3128,false},
["40:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["40:Alliance:3"]={"offmesh",0,0,0,-1,false},
["41:Alliance:1"]={"offmesh",0,0,0,3128,false},
["41:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["41:Alliance:3"]={"offmesh",0,0,0,-1,false},
["42:Alliance:1"]={"offmesh",0,0,0,3128,false},
["42:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["42:Alliance:3"]={"offmesh",0,0,0,-1,false},
["43:Alliance:1"]={"offmesh",0,0,0,3128,false},
["43:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["43:Alliance:3"]={"offmesh",0,0,0,-1,false},
["44:Alliance:1"]={"offmesh",0,0,0,3128,false},
["44:Alliance:2"]={"turnin_missing",0,0,0,3128,false},
["44:Alliance:3"]={"offmesh",0,0,0,-1,false}}
local changed={[35]=true,[36]=true}
m,tm,mapShown,world,ready=1444,1444,1444,1,true
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function() if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function sample()
 AT.CancelQuestWalking(); t=t+40; update()
 local a,b=painted()
 local p=AT.snapshot and AT.snapshot.path
 local dst=AT.snapshot and AT.snapshot.selected
 local nx,ny=norm(tm,tx,ty)
 local hit=dst and dst.map==tm and nx and math.abs(dst.x-nx)<1e-7 and math.abs(dst.y-ny)<1e-7
 return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit
end
local function guard(q,srcX,srcY,targetX,targetY)
 local before={sample()}
 local j,found
 for k,l in ipairs(q.legs) do local a,b=l[1],l[2]
  if l.forwardOnly and not l.pinOnly and not l.questOnly and a[4]==srcX and a[5]==srcY and math.abs(b[4]-targetX)<1e-9 and math.abs(b[5]-targetY)<1e-9 then j=k;found=table.remove(q.legs,k);break end
 end
 assert(found,"exact Feralas turn-in guard record missing")
 local prior={sample()}
 table.insert(q.legs,j,found)
 for i,a in ipairs(before) do assert(a==prior[i],"invalid signed-cell condition changed runtime output") end
end
for _,s in ipairs({"Horde","Alliance"}) do side=s
 for _,row in ipairs(examples) do
  local i,targetZ,os
  i,id,x,y,z,tx,ty,targetZ,os=unpack(row)
  for mode=1,3 do
   native=mode==1; pinned=mode==3; objective={}
   for j,o in ipairs(os) do objective[j]={type="item",objectiveID=o[1],itemID=o[2],numRequired=o[3],finished=true} end
   local poi=C_QuestLog.GetQuestsOnMap(1444)[1]
   if mode==1 then assert(poi and poi.questID==id and not poi.inProgress and not poi.isQuestStart) else assert(not poi) end
   local key=i..":"..s..":"..tostring(mode)
   local E=assert(expected[key])
   local st,Y,M,W,nav,hit=sample()
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or established Feralas turn-in changed: "..key)
   if changed[i] and s=="Horde" and pinned then
    local q=assert(AT.NQTDB.HordeNativeSurveyLegs[1444])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 1414 or 1444;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guard(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=1444;ty=targetY;side=s
   end
  end
 end
end
print("Feralas Uzeri returns: two exact Horde typed/native legs, 116 replay outputs and 14 scope guard checks unchanged")
