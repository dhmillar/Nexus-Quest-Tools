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




m,world,tm,mapShown=1444,1,1444,1444
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,3062,381981,9528,1,0,-2934.4,2661.5,60.4839973449707,-2762.8,2620.1},
 {3,3063,381716,5363,4,1,-3034.6,2764,56.86695098876953,-3124.4,2762.4},
 {6,3124,381834,9595,10,0,-5396.5,1606.5,49.851558685302734,-5470.7,1564.1},
 {7,3125,382211,9596,8,0,-4546.5,616.2,47.68073654174805,-4619.6,670.9},
 {8,3128,382280,9590,2,0,-5775.4,1640.2,86.5434799194336,-5737.8,1542.3},
 {9,3128,382281,9589,6,0,-4546.5,616.2,47.68073654174805,-4632.8,625.2},
 {10,3128,382282,9591,20,0,-5737.8,1542.3,69.55865478515625,-5775.4,1640.2},
 {11,3128,382283,9592,40,0,-5775.4,1640.2,86.5434799194336,-5737.8,1542.3},
 {13,3062,381981,9528,1,0,-2929.2,2512.7,31.786823272705078,-2762.8,2620.1},
 {15,3063,381716,5363,4,1,-3034,2765,57.16695022583008,-3124.4,2762.4},
 {16,3063,381717,5364,4,1,-3124.4,2762.4,72.06403350830078,-3034.6,2764},
 {18,3124,381834,9595,10,0,-5396.6,1509.2,29.23461151123047,-5470.7,1564.1},
 {19,3125,382211,9596,8,0,-4572.9,765.2,47.01689147949219,-4619.6,670.9},
 {20,3128,382280,9590,2,0,-5746.3,1671.2,90.02793884277344,-5737.8,1542.3},
 {21,3128,382281,9589,6,0,-4541.2,579.6,63.5206298828125,-4632.8,625.2},
 {22,3128,382282,9591,20,0,-5548.1,1667.4,68.34291076660156,-5775.4,1640.2},
 {23,3128,382283,9592,40,0,-5746.3,1671.2,90.02793884277344,-5737.8,1542.3},
 {25,3062,381981,9528,1,0,-2968.5,2725.5,52.721717834472656,-2762.8,2620.1},
 {28,3063,381717,5364,4,1,-2991.9,2675.2,58.64192199707031,-3034.6,2764},
 {30,3124,381834,9595,10,0,-5396.2,1509.2,29.23461151123047,-5470.7,1564.1},
 {31,3125,382211,9596,8,0,-4577.4,774.8,47.52809524536133,-4619.6,670.9},
 {32,3128,382280,9590,2,0,-5548.1,1667.4,68.34291076660156,-5737.8,1542.3},
 {33,3128,382281,9589,6,0,-4598.3,721.6,48.87421417236328,-4632.8,625.2},
 {34,3128,382282,9591,20,0,-5530.1,1669.4,59.85190200805664,-5775.4,1640.2},
 {35,3128,382283,9592,40,0,-5548.1,1667.4,68.34291076660156,-5737.8,1542.3},
 {37,3062,381981,9528,1,0,-2993.6,2666.8,58.33308029174805,-2762.8,2620.1},
 {39,3063,381716,5363,4,1,-3036.6,2687.9,61.139427185058594,-3124.4,2762.4},
 {40,3063,381717,5364,4,1,-2993.6,2666.8,58.33308029174805,-3034.6,2764},
 {42,3124,381834,9595,10,0,-5530.1,1669.4,59.85190200805664,-5470.7,1564.1},
 {43,3125,382211,9596,8,0,-4541.2,579.6,63.5206298828125,-4619.6,670.9},
 {44,3128,382280,9590,2,0,-5530.1,1669.4,59.85190200805664,-5737.8,1542.3},
 {45,3128,382281,9589,6,0,-4538.7,578.4,63.596717834472656,-4632.8,625.2},
 {46,3128,382282,9591,20,0,-5470.7,1564.1,36.917911529541016,-5775.4,1640.2},
 {47,3128,382283,9592,40,0,-5530.1,1669.4,59.85190200805664,-5737.8,1542.3},
 {49,3063,381715,5362,4,1,-3010.4,2779.1,52.577266693115234,-3036.6,2687.9},
 {51,3063,381717,5364,4,1,-2934.4,2661.5,60.4839973449707,-3014,2720.6},
 {52,3063,381718,5366,4,1,-3124.4,2762.4,72.06403350830078,-3034,2765},
 {53,3124,381834,9595,10,0,-5339.7,1570.8,40.821224212646484,-5428.5,1605.7},
 {54,3125,382211,9596,8,0,-4546.5,616.2,47.68073654174805,-4610.2,680.1},
 {55,3128,382281,9589,6,0,-4603.8,643.2,47.62896728515625,-4599.4,730.1},
 {56,3128,382282,9591,20,0,-5737.8,1542.3,69.55865478515625,-5746.3,1671.2},
 {57,3128,382283,9592,40,0,-5433.5,1701,58.87900924682617,-5530.1,1669.4},
 {59,3063,381715,5362,4,1,-2934.4,2661.5,60.4839973449707,-3036.6,2687.9},
 {62,3063,381718,5366,4,1,-2991.9,2675.2,58.64192199707031,-3034,2765},
 {63,3124,381834,9595,10,0,-5433.5,1701,58.87900924682617,-5428.5,1605.7},
 {64,3125,382211,9596,8,0,-4572.9,765.2,47.01689147949219,-4610.2,680.1},
 {65,3128,382281,9589,6,0,-4575.5,817.8,49.60614776611328,-4599.4,730.1},
 {66,3128,382282,9591,20,0,-5548.1,1667.4,68.34291076660156,-5746.3,1671.2},
 {67,3128,382283,9592,40,0,-5428.5,1605.7,47.75310134887695,-5530.1,1669.4},
 {69,3063,381715,5362,4,1,-3124.4,2762.4,72.06403350830078,-3036.6,2687.9},
 {72,3063,381718,5366,4,1,-2993.6,2666.8,58.33308029174805,-3034,2765},
 {73,3124,381834,9595,10,0,-5396.6,1509.2,29.23461151123047,-5428.5,1605.7},
 {74,3125,382211,9596,8,0,-4577.4,774.8,47.52809524536133,-4610.2,680.1},
 {75,3128,382281,9589,6,0,-4632.8,625.2,48.47030258178711,-4599.4,730.1},
 {76,3128,382282,9591,20,0,-5530.1,1669.4,59.85190200805664,-5746.3,1671.2},
 {77,3128,382283,9592,40,0,-5470.7,1564.1,36.917911529541016,-5530.1,1669.4},
 {81,3063,381717,5364,4,1,-3124.4,2762.4,72.06403350830078,-3014,2720.6},
 {82,3063,381718,5366,4,1,-2934.4,2661.5,60.4839973449707,-3034,2765},
 {83,3124,381834,9595,10,0,-5396.2,1509.2,29.23461151123047,-5428.5,1605.7},
 {84,3125,382211,9596,8,0,-4541.2,579.6,63.5206298828125,-4610.2,680.1},
 {85,3128,382281,9589,6,0,-4594.6,610.7,48.946136474609375,-4599.4,730.1},
 {86,3128,382282,9591,20,0,-5470.7,1564.1,36.917911529541016,-5746.3,1671.2},
 {87,3128,382283,9592,40,0,-5398.1,1704.5,60.12641906738281,-5530.1,1669.4},
 {89,3063,381715,5362,4,1,-2991.8,2735.5,51.824806213378906,-2934.4,2661.5},
 {90,3063,381716,5363,4,1,-3034.6,2764,56.86695098876953,-2993.6,2666.8},
 {92,3063,381718,5366,4,1,-2934.4,2661.5,60.4839973449707,-2991.8,2735.5},
 {93,3124,381834,9595,10,0,-5428.5,1605.7,47.75310134887695,-5339.7,1570.8},
 {94,3125,382211,9596,8,0,-4599.4,730.1,49.49045944213867,-4603.8,643.2},
 {95,3128,382281,9589,6,0,-4598.3,721.6,48.87421417236328,-4594.6,610.7},
 {96,3128,382282,9591,20,0,-5433.5,1701,58.87900924682617,-5548.1,1667.4},
 {99,3063,381715,5362,4,1,-3014,2720.6,53.53799819946289,-2934.4,2661.5},
 {100,3063,381716,5363,4,1,-3034,2765,57.16695022583008,-2993.6,2666.8},
 {101,3063,381717,5364,4,1,-3036.6,2687.9,61.139427185058594,-3010.4,2779.1},
 {104,3125,382211,9596,8,0,-4541.2,579.6,63.5206298828125,-4603.8,643.2},
 {105,3128,382281,9589,6,0,-4599.4,730.1,49.49045944213867,-4594.6,610.7},
 {106,3128,382282,9591,20,0,-5470.7,1564.1,36.917911529541016,-5548.1,1667.4},
 {109,3063,381715,5362,4,1,-3036.6,2687.9,61.139427185058594,-2934.4,2661.5},
 {110,3063,381716,5363,4,1,-3010.4,2779.1,52.577266693115234,-2993.6,2666.8},
}
local expected={
 ["1:AlliancePin"]={"routed",243.70292684755,150,204,true},
 ["1:HordePin"]={"routed",243.70292684755,150,204,true},
 ["1:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["1:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["3:AlliancePin"]={"routed",98.819613930348,25,24,true},
 ["3:HordePin"]={"routed",98.819613930348,25,24,true},
 ["3:AllianceQuest"]={"routed",98.819613930348,25,24,true},
 ["3:HordeQuest"]={"routed",98.819613930348,25,24,true},
 ["6:AlliancePin"]={"routed",96.088119402985,21,20,true},
 ["6:HordePin"]={"routed",96.088119402985,21,20,true},
 ["6:AllianceQuest"]={"routed",96.088119402985,21,20,true},
 ["6:HordeQuest"]={"routed",96.088119402985,21,20,true},
 ["7:AlliancePin"]={"routed",94.722372139303,19,18,true},
 ["7:HordePin"]={"routed",94.722372139303,19,18,true},
 ["7:AllianceQuest"]={"routed",94.722372139303,19,18,true},
 ["7:HordeQuest"]={"routed",94.722372139303,19,18,true},
 ["8:AlliancePin"]={"routed",119.96871641791,27,26,true},
 ["8:HordePin"]={"routed",119.96871641791,27,26,true},
 ["8:AllianceQuest"]={"routed",119.96871641791,27,26,true},
 ["8:HordeQuest"]={"routed",119.96871641791,27,26,true},
 ["9:AlliancePin"]={"routed",96.088119402985,21,20,true},
 ["9:HordePin"]={"routed",96.088119402985,21,20,true},
 ["9:AllianceQuest"]={"routed",96.088119402985,21,20,true},
 ["9:HordeQuest"]={"routed",96.088119402985,21,20,true},
 ["10:AlliancePin"]={"routed",119.96871641791,27,26,true},
 ["10:HordePin"]={"routed",119.96871641791,27,26,true},
 ["10:AllianceQuest"]={"routed",119.96871641791,27,26,true},
 ["10:HordeQuest"]={"routed",119.96871641791,27,26,true},
 ["11:AlliancePin"]={"routed",119.96871641791,27,26,true},
 ["11:HordePin"]={"routed",119.96871641791,27,26,true},
 ["11:AllianceQuest"]={"routed",119.96871641791,27,26,true},
 ["11:HordeQuest"]={"routed",119.96871641791,27,26,true},
 ["13:AlliancePin"]={"routed",203.43366368159,41,42,true},
 ["13:HordePin"]={"routed",203.43366368159,41,42,true},
 ["13:AllianceQuest"]={"routed",203.43366368159,41,42,true},
 ["13:HordeQuest"]={"routed",203.43366368159,41,42,true},
 ["15:AlliancePin"]={"routed",98.819613930348,25,24,true},
 ["15:HordePin"]={"routed",98.819613930348,25,24,true},
 ["15:AllianceQuest"]={"routed",98.819613930348,25,24,true},
 ["15:HordeQuest"]={"routed",98.819613930348,25,24,true},
 ["16:AlliancePin"]={"routed",173.69113335526,156,156,true},
 ["16:HordePin"]={"routed",173.69113335526,156,156,true},
 ["16:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["16:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["18:AlliancePin"]={"routed",102.68257114428,21,20,true},
 ["18:HordePin"]={"routed",102.68257114428,21,20,true},
 ["18:AllianceQuest"]={"routed",102.68257114428,21,20,true},
 ["18:HordeQuest"]={"routed",102.68257114428,21,20,true},
 ["19:AlliancePin"]={"routed",115.30574328358,25,24,true},
 ["19:HordePin"]={"routed",115.30574328358,25,24,true},
 ["19:AllianceQuest"]={"routed",115.30574328358,25,24,true},
 ["19:HordeQuest"]={"routed",115.30574328358,25,24,true},
 ["20:AlliancePin"]={"routed",137.25486169154,33,32,true},
 ["20:HordePin"]={"routed",137.25486169154,33,32,true},
 ["20:AllianceQuest"]={"routed",137.25486169154,33,32,true},
 ["20:HordeQuest"]={"routed",137.25486169154,33,32,true},
 ["21:AlliancePin"]={"routed",145.7807920398,31,30,true},
 ["21:HordePin"]={"routed",145.7807920398,31,30,true},
 ["21:AllianceQuest"]={"routed",145.7807920398,31,30,true},
 ["21:HordeQuest"]={"routed",145.7807920398,31,30,true},
 ["22:AlliancePin"]={"routed",240.73744875622,41,58,true},
 ["22:HordePin"]={"routed",240.73744875622,41,58,true},
 ["22:AllianceQuest"]={"routed",240.73744875622,41,58,true},
 ["22:HordeQuest"]={"routed",240.73744875622,41,58,true},
 ["23:AlliancePin"]={"routed",137.25486169154,33,32,true},
 ["23:HordePin"]={"routed",137.25486169154,33,32,true},
 ["23:AllianceQuest"]={"routed",137.25486169154,33,32,true},
 ["23:HordeQuest"]={"routed",137.25486169154,33,32,true},
 ["25:AlliancePin"]={"routed",305.55050348259,57,66,true},
 ["25:HordePin"]={"routed",305.55050348259,57,66,true},
 ["25:AllianceQuest"]={"routed",305.55050348259,57,66,true},
 ["25:HordeQuest"]={"routed",305.55050348259,57,66,true},
 ["28:AlliancePin"]={"routed",111.31799878293,96,96,true},
 ["28:HordePin"]={"routed",111.31799824297,20,20,true},
 ["28:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["28:HordeQuest"]={"routed",111.31799824297,20,20,true},
 ["30:AlliancePin"]={"routed",102.68257114428,21,20,true},
 ["30:HordePin"]={"routed",102.68257114428,21,20,true},
 ["30:AllianceQuest"]={"routed",102.68257114428,21,20,true},
 ["30:HordeQuest"]={"routed",102.68257114428,21,20,true},
 ["31:AlliancePin"]={"routed",119.96871641791,27,26,true},
 ["31:HordePin"]={"routed",119.96871641791,27,26,true},
 ["31:AllianceQuest"]={"routed",119.96871641791,27,26,true},
 ["31:HordeQuest"]={"routed",119.96871641791,27,26,true},
 ["32:AlliancePin"]={"routed",243.80039004975,41,48,true},
 ["32:HordePin"]={"routed",243.80039004975,41,48,true},
 ["32:AllianceQuest"]={"routed",243.80039004975,41,48,true},
 ["32:HordeQuest"]={"routed",243.80039004975,41,48,true},
 ["33:AlliancePin"]={"routed",108.71129154229,25,24,true},
 ["33:HordePin"]={"routed",108.71129154229,25,24,true},
 ["33:AllianceQuest"]={"routed",108.71129154229,25,24,true},
 ["33:HordeQuest"]={"routed",108.71129154229,25,24,true},
 ["34:AlliancePin"]={"routed",256.65784676617,39,62,true},
 ["34:HordePin"]={"routed",256.65784676617,39,62,true},
 ["34:AllianceQuest"]={"routed",256.65784676617,39,62,true},
 ["34:HordeQuest"]={"routed",256.65784676617,39,62,true},
 ["35:AlliancePin"]={"routed",243.80039004975,41,48,true},
 ["35:HordePin"]={"routed",243.80039004975,41,48,true},
 ["35:AllianceQuest"]={"routed",243.80039004975,41,48,true},
 ["35:HordeQuest"]={"routed",243.80039004975,41,48,true},
 ["37:AlliancePin"]={"routed",297.30663156354,144,246,true},
 ["37:HordePin"]={"routed",297.30663156354,144,246,true},
 ["37:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["37:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["39:AlliancePin"]={"routed",129.86039402985,27,26,true},
 ["39:HordePin"]={"routed",129.86039402985,27,26,true},
 ["39:AllianceQuest"]={"routed",129.86039402985,27,26,true},
 ["39:HordeQuest"]={"routed",129.86039402985,27,26,true},
 ["40:AlliancePin"]={"routed",114.87566098729,96,96,true},
 ["40:HordePin"]={"routed",114.87566098729,96,96,true},
 ["40:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["40:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["42:AlliancePin"]={"routed",126.5631681592,27,26,true},
 ["42:HordePin"]={"routed",126.5631681592,27,26,true},
 ["42:AllianceQuest"]={"routed",126.5631681592,27,26,true},
 ["42:HordeQuest"]={"routed",126.5631681592,27,26,true},
 ["43:AlliancePin"]={"routed",153.74099104478,33,32,true},
 ["43:HordePin"]={"routed",153.74099104478,33,32,true},
 ["43:AllianceQuest"]={"routed",153.74099104478,33,32,true},
 ["43:HordeQuest"]={"routed",153.74099104478,33,32,true},
 ["44:AlliancePin"]={"routed",259.7207880597,39,52,true},
 ["44:HordePin"]={"routed",259.7207880597,39,52,true},
 ["44:AllianceQuest"]={"routed",259.7207880597,39,52,true},
 ["44:HordeQuest"]={"routed",259.7207880597,39,52,true},
 ["45:AlliancePin"]={"routed",145.7807920398,31,30,true},
 ["45:HordePin"]={"routed",145.7807920398,31,30,true},
 ["45:AllianceQuest"]={"routed",145.7807920398,31,30,true},
 ["45:HordeQuest"]={"routed",145.7807920398,31,30,true},
 ["46:AlliancePin"]={"routed",378.55804179104,49,86,true},
 ["46:HordePin"]={"routed",378.55804179104,49,86,true},
 ["46:AllianceQuest"]={"routed",378.55804179104,49,86,true},
 ["46:HordeQuest"]={"routed",378.55804179104,49,86,true},
 ["47:AlliancePin"]={"routed",259.7207880597,39,52,true},
 ["47:HordePin"]={"routed",259.7207880597,39,52,true},
 ["47:AllianceQuest"]={"routed",259.7207880597,39,52,true},
 ["47:HordeQuest"]={"routed",259.7207880597,39,52,true},
 ["49:AlliancePin"]={"routed",110.07703880597,27,26,true},
 ["49:HordePin"]={"routed",110.07703880597,27,26,true},
 ["49:AllianceQuest"]={"routed",110.07703880597,27,26,true},
 ["49:HordeQuest"]={"routed",110.07703880597,27,26,true},
 ["51:AlliancePin"]={"routed",122.61277397387,110,110,true},
 ["51:HordePin"]={"routed",122.61277397387,110,110,true},
 ["51:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["51:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["52:AlliancePin"]={"routed",173.04647496444,156,156,true},
 ["52:HordePin"]={"routed",173.04647496444,156,156,true},
 ["52:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["52:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["53:AlliancePin"]={"routed",104.15675968452,18,18,true},
 ["53:HordePin"]={"routed",104.15675968452,18,18,true},
 ["53:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["53:HordeQuest"]={"routed",104.15675968452,18,18,true},
 ["54:AlliancePin"]={"routed",90.059399004975,17,16,true},
 ["54:HordePin"]={"routed",90.059399004975,17,16,true},
 ["54:AllianceQuest"]={"routed",90.059399004975,17,16,true},
 ["54:HordeQuest"]={"routed",90.059399004975,17,16,true},
 ["55:AlliancePin"]={"routed",90.515730131224,88,88,true},
 ["55:HordePin"]={"routed",90.515730131224,88,88,true},
 ["55:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["55:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["56:AlliancePin"]={"routed",137.25486169154,33,32,true},
 ["56:HordePin"]={"routed",137.25486169154,33,32,true},
 ["56:AllianceQuest"]={"routed",137.25486169154,33,32,true},
 ["56:HordeQuest"]={"routed",137.25486169154,33,32,true},
 ["57:AlliancePin"]={"routed",108.71129154229,25,24,true},
 ["57:HordePin"]={"routed",108.71129154229,25,24,true},
 ["57:AllianceQuest"]={"routed",108.71129154229,25,24,true},
 ["57:HordeQuest"]={"routed",108.71129154229,25,24,true},
 ["59:AlliancePin"]={"routed",114.00732771352,102,102,true},
 ["59:HordePin"]={"routed",114.00733983141,20,20,true},
 ["59:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["59:HordeQuest"]={"routed",114.00733983141,20,20,true},
 ["62:AlliancePin"]={"routed",113.61961864706,98,98,true},
 ["62:HordePin"]={"routed",113.61961864706,98,98,true},
 ["62:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["62:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["63:AlliancePin"]={"routed",112.00851741294,25,24,true},
 ["63:HordePin"]={"routed",112.00851741294,25,24,true},
 ["63:AllianceQuest"]={"routed",112.00851741294,25,24,true},
 ["63:HordeQuest"]={"routed",112.00851741294,25,24,true},
 ["64:AlliancePin"]={"routed",104.04831840796,23,22,true},
 ["64:HordePin"]={"routed",104.04831840796,23,22,true},
 ["64:AllianceQuest"]={"routed",104.04831840796,23,22,true},
 ["64:HordeQuest"]={"routed",104.04831840796,23,22,true},
 ["65:AlliancePin"]={"routed",97.996521250165,88,88,true},
 ["65:HordePin"]={"routed",97.996521250165,88,88,true},
 ["65:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["65:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["66:AlliancePin"]={"routed",199.00497512438,41,50,true},
 ["66:HordePin"]={"routed",199.00497512438,41,50,true},
 ["66:AllianceQuest"]={"routed",199.00497512438,41,50,true},
 ["66:HordeQuest"]={"routed",199.00497512438,41,50,true},
 ["67:AlliancePin"]={"routed",129.86039402985,27,26,true},
 ["67:HordePin"]={"routed",129.86039402985,27,26,true},
 ["67:AllianceQuest"]={"routed",129.86039402985,27,26,true},
 ["67:HordeQuest"]={"routed",129.86039402985,27,26,true},
 ["69:AlliancePin"]={"routed",164.22262068026,136,136,true},
 ["69:HordePin"]={"routed",164.22262068026,136,136,true},
 ["69:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["69:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["72:AlliancePin"]={"routed",117.17728085141,98,98,true},
 ["72:HordePin"]={"routed",117.17728085141,98,98,true},
 ["72:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["72:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["73:AlliancePin"]={"routed",108.71129154229,25,24,true},
 ["73:HordePin"]={"routed",108.71129154229,25,24,true},
 ["73:AllianceQuest"]={"routed",108.71129154229,25,24,true},
 ["73:HordeQuest"]={"routed",108.71129154229,25,24,true},
 ["74:AlliancePin"]={"routed",108.71129154229,25,24,true},
 ["74:HordePin"]={"routed",108.71129154229,25,24,true},
 ["74:AllianceQuest"]={"routed",108.71129154229,25,24,true},
 ["74:HordeQuest"]={"routed",108.71129154229,25,24,true},
 ["75:AlliancePin"]={"routed",116.67149054726,27,26,true},
 ["75:HordePin"]={"routed",116.67149054726,27,26,true},
 ["75:AllianceQuest"]={"routed",116.67149054726,27,26,true},
 ["75:HordeQuest"]={"routed",116.67149054726,27,26,true},
 ["76:AlliancePin"]={"routed",214.92537313433,39,54,true},
 ["76:HordePin"]={"routed",214.92537313433,39,54,true},
 ["76:AllianceQuest"]={"routed",214.92537313433,39,54,true},
 ["76:HordeQuest"]={"routed",214.92537313433,39,54,true},
 ["77:AlliancePin"]={"routed",126.5631681592,27,26,true},
 ["77:HordePin"]={"routed",126.5631681592,27,26,true},
 ["77:AllianceQuest"]={"routed",126.5631681592,27,26,true},
 ["77:HordeQuest"]={"routed",126.5631681592,27,26,true},
 ["81:AlliancePin"]={"routed",201.48923217578,174,174,true},
 ["81:HordePin"]={"routed",201.48923217578,174,174,true},
 ["81:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["81:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["82:AlliancePin"]={"routed",176.87519344969,154,154,true},
 ["82:HordePin"]={"routed",176.87519344969,154,154,true},
 ["82:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["82:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["83:AlliancePin"]={"routed",108.71129154229,25,24,true},
 ["83:HordePin"]={"routed",108.71129154229,25,24,true},
 ["83:AllianceQuest"]={"routed",108.71129154229,25,24,true},
 ["83:HordeQuest"]={"routed",108.71129154229,25,24,true},
 ["84:AlliancePin"]={"routed",155.67246965174,30,30,true},
 ["84:HordePin"]={"routed",155.67246965174,30,30,true},
 ["84:AllianceQuest"]={"routed",155.67246965174,30,30,true},
 ["84:HordeQuest"]={"routed",155.67246965174,30,30,true},
 ["85:AlliancePin"]={"routed",119.40298507463,31,30,true},
 ["85:HordePin"]={"routed",119.40298507463,31,30,true},
 ["85:AllianceQuest"]={"routed",119.40298507463,31,30,true},
 ["85:HordeQuest"]={"routed",119.40298507463,31,30,true},
 ["86:AlliancePin"]={"routed",336.8255681592,49,78,true},
 ["86:HordePin"]={"routed",336.8255681592,49,78,true},
 ["86:AllianceQuest"]={"routed",336.8255681592,49,78,true},
 ["86:HordeQuest"]={"routed",336.8255681592,49,78,true},
 ["87:AlliancePin"]={"routed",143.84931343284,33,32,true},
 ["87:HordePin"]={"routed",143.84931343284,33,32,true},
 ["87:AllianceQuest"]={"routed",143.84931343284,33,32,true},
 ["87:HordeQuest"]={"routed",143.84931343284,33,32,true},
 ["89:AlliancePin"]={"routed",115.30574328358,25,24,true},
 ["89:HordePin"]={"routed",115.30574328358,25,24,true},
 ["89:AllianceQuest"]={"routed",115.30574328358,25,24,true},
 ["89:HordeQuest"]={"routed",115.30574328358,25,24,true},
 ["90:AlliancePin"]={"routed",127.92891542289,28,28,true},
 ["90:HordePin"]={"routed",127.92891542289,28,28,true},
 ["90:AllianceQuest"]={"routed",127.92891542289,28,28,true},
 ["90:HordeQuest"]={"routed",127.92891542289,28,28,true},
 ["92:AlliancePin"]={"routed",143.12239434882,126,126,true},
 ["92:HordePin"]={"routed",143.12239434882,126,126,true},
 ["92:AllianceQuest"]={"provider_missing",0.0,0,0,false},
 ["92:HordeQuest"]={"provider_missing",0.0,0,0,false},
 ["93:AlliancePin"]={"routed",92.790893532338,21,20,true},
 ["93:HordePin"]={"routed",92.790893532338,21,20,true},
 ["93:AllianceQuest"]={"routed",92.790893532338,21,20,true},
 ["93:HordeQuest"]={"routed",92.790893532338,21,20,true},
 ["94:AlliancePin"]={"routed",79.601990049751,21,20,true},
 ["94:HordePin"]={"routed",79.601990049751,21,20,true},
 ["94:AllianceQuest"]={"routed",79.601990049751,21,20,true},
 ["94:HordeQuest"]={"routed",79.601990049751,21,20,true},
 ["95:AlliancePin"]={"routed",111.44278606965,29,28,true},
 ["95:HordePin"]={"routed",111.44278606965,29,28,true},
 ["95:AllianceQuest"]={"routed",111.44278606965,29,28,true},
 ["95:HordeQuest"]={"routed",111.44278606965,29,28,true},
 ["96:AlliancePin"]={"routed",124.63168955224,29,28,true},
 ["96:HordePin"]={"routed",124.63168955224,29,28,true},
 ["96:AllianceQuest"]={"routed",124.63168955224,29,28,true},
 ["96:HordeQuest"]={"routed",124.63168955224,29,28,true},
 ["99:AlliancePin"]={"routed",102.68257114428,21,20,true},
 ["99:HordePin"]={"routed",102.68257114428,21,20,true},
 ["99:AllianceQuest"]={"routed",102.68257114428,21,20,true},
 ["99:HordeQuest"]={"routed",102.68257114428,21,20,true},
 ["100:AlliancePin"]={"routed",127.92891542289,29,28,true},
 ["100:HordePin"]={"routed",127.92891542289,29,28,true},
 ["100:AllianceQuest"]={"routed",127.92891542289,29,28,true},
 ["100:HordeQuest"]={"routed",127.92891542289,29,28,true},
 ["101:AlliancePin"]={"routed",110.07703880597,27,26,true},
 ["101:HordePin"]={"routed",110.07703880597,27,26,true},
 ["101:AllianceQuest"]={"routed",110.07703880597,27,26,true},
 ["101:HordeQuest"]={"routed",110.07703880597,27,26,true},
 ["104:AlliancePin"]={"routed",112.00851741294,25,24,true},
 ["104:HordePin"]={"routed",112.00851741294,25,24,true},
 ["104:AllianceQuest"]={"routed",112.00851741294,25,24,true},
 ["104:HordeQuest"]={"routed",112.00851741294,25,24,true},
 ["105:AlliancePin"]={"routed",119.40298507463,31,30,true},
 ["105:HordePin"]={"routed",119.40298507463,31,30,true},
 ["105:AllianceQuest"]={"routed",119.40298507463,31,30,true},
 ["105:HordeQuest"]={"routed",119.40298507463,31,30,true},
 ["106:AlliancePin"]={"routed",137.82059303483,29,28,true},
 ["106:HordePin"]={"routed",137.82059303483,29,28,true},
 ["106:AllianceQuest"]={"routed",137.82059303483,29,28,true},
 ["106:HordeQuest"]={"routed",137.82059303483,29,28,true},
 ["109:AlliancePin"]={"routed",108.71129154229,25,24,true},
 ["109:HordePin"]={"routed",108.71129154229,25,24,true},
 ["109:AllianceQuest"]={"routed",108.71129154229,25,24,true},
 ["109:HordeQuest"]={"routed",108.71129154229,25,24,true},
 ["110:AlliancePin"]={"routed",133.9576358209,33,32,true},
 ["110:HordePin"]={"routed",133.9576358209,33,32,true},
 ["110:AllianceQuest"]={"routed",133.9576358209,33,32,true},
 ["110:HordeQuest"]={"routed",133.9576358209,33,32,true},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 local other={
 [3062]={{type="item",itemID=9528,objectiveID=381981,numRequired=1,numFulfilled=1,finished=true}},
 [3063]={{type="monster",npcID=5362,objectiveID=381715,numRequired=4,numFulfilled=4,finished=true},{type="monster",npcID=5363,objectiveID=381716,numRequired=4,numFulfilled=4,finished=true},{type="monster",npcID=5364,objectiveID=381717,numRequired=4,numFulfilled=4,finished=true},{type="monster",npcID=5366,objectiveID=381718,numRequired=4,numFulfilled=4,finished=true}},
 [3124]={{type="item",itemID=9595,objectiveID=381834,numRequired=10,numFulfilled=10,finished=true},{type="item",itemID=9619,objectiveID=381835,numRequired=1,numFulfilled=1,finished=true}},
 [3125]={{type="item",itemID=9596,objectiveID=382211,numRequired=8,numFulfilled=8,finished=true},{type="item",itemID=9620,objectiveID=382212,numRequired=1,numFulfilled=1,finished=true}},
 [3128]={{type="item",itemID=9590,objectiveID=382280,numRequired=2,numFulfilled=2,finished=true},{type="item",itemID=9589,objectiveID=382281,numRequired=6,numFulfilled=6,finished=true},{type="item",itemID=9591,objectiveID=382282,numRequired=20,numFulfilled=20,finished=true},{type="item",itemID=9592,objectiveID=382283,numRequired=40,numFulfilled=40,finished=true}},
 [7734]={{type="item",itemID=18947,objectiveID=384157,numRequired=10,numFulfilled=10,finished=true}},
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
assert(next(expected)==nil,"Unexecuted case"); print("Feralas 312 route/renderer cases passed")