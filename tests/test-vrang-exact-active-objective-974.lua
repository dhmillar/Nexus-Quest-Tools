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




m,world,tm,mapShown=1413,1,1413,1413
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,821,381056,4893,5,0,10.7,-1576.7,91.66666412353516,149.3,-1530.9},
 {2,821,381056,4893,5,0,10.7,-1576.7,91.66666412353516,508.1,-1922.5},
 {3,821,381056,4893,5,0,149.3,-1530.9,91.66666412353516,10.7,-1576.7},
 {4,821,381056,4893,5,0,149.3,-1530.9,91.66666412353516,508.1,-1922.5},
 {5,821,381056,4893,5,0,508.1,-1922.5,91.66666412353516,10.7,-1576.7},
 {6,821,381056,4893,5,0,508.1,-1922.5,91.66666412353516,149.3,-1530.9},
 {7,821,381056,4893,5,0,508.1,-1922.5,91.66666412353516,666.2,-2100},
 {8,821,381056,4893,5,0,666.2,-2100,93.0550537109375,508.1,-1922.5},
 {9,821,381057,4894,5,0,465.5,-1867.7,91.66666412353516,573.2,-1835.7},
 {10,821,381057,4894,5,0,465.5,-1867.7,91.66666412353516,602.9,-1952.7},
 {11,821,381057,4894,5,0,465.5,-1867.7,91.66666412353516,718.5,-1961.4},
 {12,821,381057,4894,5,0,573.2,-1835.7,91.77394104003906,465.5,-1867.7},
 {13,821,381057,4894,5,0,573.2,-1835.7,91.77394104003906,602.9,-1952.7},
 {14,821,381057,4894,5,0,573.2,-1835.7,91.77394104003906,718.5,-1961.4},
 {15,821,381057,4894,5,0,602.9,-1952.7,92.03301239013672,465.5,-1867.7},
 {16,821,381057,4894,5,0,602.9,-1952.7,92.03301239013672,573.2,-1835.7},
 {17,821,381057,4894,5,0,602.9,-1952.7,92.03301239013672,718.5,-1961.4},
 {18,821,381057,4894,5,0,718.5,-1961.4,92.54500579833984,465.5,-1867.7},
 {19,821,381057,4894,5,0,718.5,-1961.4,92.54500579833984,573.2,-1835.7},
 {20,821,381057,4894,5,0,718.5,-1961.4,92.54500579833984,602.9,-1952.7},
 {26,95507,470747,269719,8,0,475.1,-1932,91.66666412353516,580.4,-1980.9},
 {27,95507,470747,269719,8,0,475.1,-1932,91.66666412353516,666.1,-1829.3},
 {28,95507,470747,269719,8,0,475.1,-1932,91.66666412353516,680.7,-1827.4},
 {29,95507,470747,269719,8,0,475.1,-1932,91.66666412353516,720.9,-1971.8},
 {30,95507,470747,269719,8,0,475.1,-1932,91.66666412353516,730.3,-1853.7},
 {32,95507,470747,269719,8,0,580.4,-1980.9,91.67897033691406,475.1,-1932},
 {33,95507,470747,269719,8,0,580.4,-1980.9,91.67897033691406,666.1,-1829.3},
 {34,95507,470747,269719,8,0,580.4,-1980.9,91.67897033691406,680.7,-1827.4},
 {35,95507,470747,269719,8,0,580.4,-1980.9,91.67897033691406,720.9,-1971.8},
 {36,95507,470747,269719,8,0,580.4,-1980.9,91.67897033691406,730.3,-1853.7},
 {38,95507,470747,269719,8,0,666.1,-1829.3,91.66666412353516,475.1,-1932},
 {39,95507,470747,269719,8,0,666.1,-1829.3,91.66666412353516,580.4,-1980.9},
 {40,95507,470747,269719,8,0,666.1,-1829.3,91.66666412353516,720.9,-1971.8},
 {41,95507,470747,269719,8,0,666.1,-1829.3,91.66666412353516,730.3,-1853.7},
 {43,95507,470747,269719,8,0,680.7,-1827.4,91.66715240478516,475.1,-1932},
 {44,95507,470747,269719,8,0,680.7,-1827.4,91.66715240478516,580.4,-1980.9},
 {45,95507,470747,269719,8,0,680.7,-1827.4,91.66715240478516,720.9,-1971.8},
 {46,95507,470747,269719,8,0,680.7,-1827.4,91.66715240478516,730.3,-1853.7},
 {48,95507,470747,269719,8,0,720.9,-1971.8,92.61782836914062,475.1,-1932},
 {49,95507,470747,269719,8,0,720.9,-1971.8,92.61782836914062,580.4,-1980.9},
 {50,95507,470747,269719,8,0,720.9,-1971.8,92.61782836914062,666.1,-1829.3},
 {51,95507,470747,269719,8,0,720.9,-1971.8,92.61782836914062,680.7,-1827.4},
 {52,95507,470747,269719,8,0,720.9,-1971.8,92.61782836914062,730.3,-1853.7},
 {54,95507,470747,269719,8,0,730.3,-1853.7,92.25823974609375,475.1,-1932},
 {55,95507,470747,269719,8,0,730.3,-1853.7,92.25823974609375,580.4,-1980.9},
 {56,95507,470747,269719,8,0,730.3,-1853.7,92.25823974609375,666.1,-1829.3},
 {57,95507,470747,269719,8,0,730.3,-1853.7,92.25823974609375,680.7,-1827.4},
 {58,95507,470747,269719,8,0,730.3,-1853.7,92.25823974609375,720.9,-1971.8},
}
local expected={["1:AlliancePin"]={"routed",155.10673830846,35,34,true},["1:AllianceQuest"]={"routed",155.10673830846,35,34,true},["1:HordePin"]={"routed",155.10673830846,35,34,true},["1:HordeQuest"]={"routed",155.10673830846,35,34,true},["2:AlliancePin"]={"routed",635.31305074627,39,124,true},["2:AllianceQuest"]={"routed",635.31305074627,39,124,true},["2:HordePin"]={"routed",635.31305074627,39,124,true},["2:HordeQuest"]={"routed",635.31305074627,39,124,true},["3:AlliancePin"]={"routed",155.10673830846,35,34,true},["3:AllianceQuest"]={"routed",155.10673830846,35,34,true},["3:HordePin"]={"routed",155.10673830846,35,34,true},["3:HordeQuest"]={"routed",155.10673830846,35,34,true},["4:AlliancePin"]={"routed",557.0768079602,39,106,true},["4:AllianceQuest"]={"routed",557.0768079602,39,106,true},["4:HordePin"]={"routed",557.0768079602,39,106,true},["4:HordeQuest"]={"routed",557.0768079602,39,106,true},["5:AlliancePin"]={"routed",635.31305074627,39,124,true},["5:AllianceQuest"]={"routed",635.31305074627,39,124,true},["5:HordePin"]={"routed",635.31305074627,39,124,true},["5:HordeQuest"]={"routed",635.31305074627,39,124,true},["6:AlliancePin"]={"routed",557.0768079602,39,106,true},["6:AllianceQuest"]={"routed",557.0768079602,39,106,true},["6:HordePin"]={"routed",557.0768079602,39,106,true},["6:HordeQuest"]={"routed",557.0768079602,39,106,true},["7:AlliancePin"]={"routed",241.06889552239,39,44,true},["7:AllianceQuest"]={"routed",241.06889552239,39,44,true},["7:HordePin"]={"routed",241.06889552239,39,44,true},["7:HordeQuest"]={"routed",241.06889552239,39,44,true},["8:AlliancePin"]={"routed",241.06889552239,39,44,true},["8:AllianceQuest"]={"routed",241.06889552239,39,44,true},["8:HordePin"]={"routed",241.06889552239,39,44,true},["8:HordeQuest"]={"routed",241.06889552239,39,44,true},["9:AlliancePin"]={"routed",124.63168955224,29,28,true},["9:AllianceQuest"]={"routed",124.63168955224,29,28,true},["9:HordePin"]={"routed",124.63168955224,29,28,true},["9:HordeQuest"]={"routed",124.63168955224,29,28,true},["10:AlliancePin"]={"routed",171.59286766169,35,34,true},["10:AllianceQuest"]={"routed",171.59286766169,35,34,true},["10:HordePin"]={"routed",171.59286766169,35,34,true},["10:HordeQuest"]={"routed",171.59286766169,35,34,true},["11:AlliancePin"]={"routed",294.29307860697,39,64,true},["11:AllianceQuest"]={"routed",294.29307860697,39,64,true},["11:HordePin"]={"routed",294.29307860697,39,64,true},["11:HordeQuest"]={"routed",294.29307860697,39,64,true},["12:AlliancePin"]={"routed",124.63168955224,29,28,true},["12:AllianceQuest"]={"routed",124.63168955224,29,28,true},["12:HordePin"]={"routed",124.63168955224,29,28,true},["12:HordeQuest"]={"routed",124.63168955224,29,28,true},["13:AlliancePin"]={"routed",129.29466268657,31,30,true},["13:AllianceQuest"]={"routed",129.29466268657,31,30,true},["13:HordePin"]={"routed",129.29466268657,31,30,true},["13:HordeQuest"]={"routed",129.29466268657,31,30,true},["14:AlliancePin"]={"routed",196.0391960199,37,36,true},["14:AllianceQuest"]={"routed",196.0391960199,37,36,true},["14:HordePin"]={"routed",196.0391960199,37,36,true},["14:HordeQuest"]={"routed",196.0391960199,37,36,true},["15:AlliancePin"]={"routed",171.59286766169,35,34,true},["15:AllianceQuest"]={"routed",171.59286766169,35,34,true},["15:HordePin"]={"routed",171.59286766169,35,34,true},["15:HordeQuest"]={"routed",171.59286766169,35,34,true},["16:AlliancePin"]={"routed",129.29466268657,31,30,true},["16:AllianceQuest"]={"routed",129.29466268657,31,30,true},["16:HordePin"]={"routed",129.29466268657,31,30,true},["16:HordeQuest"]={"routed",129.29466268657,31,30,true},["17:AlliancePin"]={"routed",122.70021094527,31,30,true},["17:AllianceQuest"]={"routed",122.70021094527,31,30,true},["17:HordePin"]={"routed",122.70021094527,31,30,true},["17:HordeQuest"]={"routed",122.70021094527,31,30,true},["18:AlliancePin"]={"routed",294.29307860697,39,64,true},["18:AllianceQuest"]={"routed",294.29307860697,39,64,true},["18:HordePin"]={"routed",294.29307860697,39,64,true},["18:HordeQuest"]={"routed",294.29307860697,39,64,true},["19:AlliancePin"]={"routed",196.0391960199,37,36,true},["19:AllianceQuest"]={"routed",196.0391960199,37,36,true},["19:HordePin"]={"routed",196.0391960199,37,36,true},["19:HordeQuest"]={"routed",196.0391960199,37,36,true},["20:AlliancePin"]={"routed",122.70021094527,31,30,true},["20:AllianceQuest"]={"routed",122.70021094527,31,30,true},["20:HordePin"]={"routed",122.70021094527,31,30,true},["20:HordeQuest"]={"routed",122.70021094527,31,30,true},["26:AlliancePin"]={"routed",123.26594228856,27,26,true},["26:AllianceQuest"]={"routed",123.26594228856,27,26,true},["26:HordePin"]={"routed",123.26594228856,27,26,true},["26:HordeQuest"]={"routed",123.26594228856,27,26,true},["27:AlliancePin"]={"routed",233.90871243781,39,48,true},["27:AllianceQuest"]={"routed",233.90871243781,39,48,true},["27:HordePin"]={"routed",233.90871243781,39,48,true},["27:HordeQuest"]={"routed",233.90871243781,39,48,true},["28:AlliancePin"]={"routed",238.57168557214,39,50,true},["28:AllianceQuest"]={"arrival",0,0,0,false},["28:HordePin"]={"routed",238.57168557214,39,50,true},["28:HordeQuest"]={"routed",249.17570623491,144,200,true},["29:AlliancePin"]={"routed",263.25229850746,39,62,true},["29:AllianceQuest"]={"routed",263.25229850746,39,62,true},["29:HordePin"]={"routed",263.25229850746,39,62,true},["29:HordeQuest"]={"routed",263.25229850746,39,62,true},["30:AlliancePin"]={"routed",287.69862686567,39,64,true},["30:AllianceQuest"]={"routed",287.69862686567,39,64,true},["30:HordePin"]={"routed",287.69862686567,39,64,true},["30:HordeQuest"]={"routed",287.69862686567,39,64,true},["32:AlliancePin"]={"routed",123.26594228856,27,26,true},["32:AllianceQuest"]={"routed",123.26594228856,27,26,true},["32:HordePin"]={"routed",123.26594228856,27,26,true},["32:HordeQuest"]={"routed",123.26594228856,27,26,true},["33:AlliancePin"]={"routed",187.51326567164,39,38,true},["33:AllianceQuest"]={"routed",187.51326567164,39,38,true},["33:HordePin"]={"routed",187.51326567164,39,38,true},["33:HordeQuest"]={"routed",187.51326567164,39,38,true},["34:AlliancePin"]={"routed",182.85029253731,37,36,true},["34:AllianceQuest"]={"arrival",0,0,0,false},["34:HordePin"]={"routed",182.85029253731,37,36,true},["34:HordeQuest"]={"routed",195.09841283905,144,150,true},["35:AlliancePin"]={"routed",153.17525970149,37,36,true},["35:AllianceQuest"]={"routed",153.17525970149,37,36,true},["35:HordePin"]={"routed",153.17525970149,37,36,true},["35:HordeQuest"]={"routed",153.17525970149,37,36,true},["36:AlliancePin"]={"routed",203.99939502488,39,38,true},["36:AllianceQuest"]={"routed",203.99939502488,39,38,true},["36:HordePin"]={"routed",203.99939502488,39,38,true},["36:HordeQuest"]={"routed",203.99939502488,39,38,true},["38:AlliancePin"]={"routed",233.90871243781,39,48,true},["38:AllianceQuest"]={"routed",233.90871243781,39,48,true},["38:HordePin"]={"routed",233.90871243781,39,48,true},["38:HordeQuest"]={"routed",233.90871243781,39,48,true},["39:AlliancePin"]={"routed",187.51326567164,39,38,true},["39:AllianceQuest"]={"routed",187.51326567164,39,38,true},["39:HordePin"]={"routed",187.51326567164,39,38,true},["39:HordeQuest"]={"routed",187.51326567164,39,38,true},["40:AlliancePin"]={"routed",166.36416318408,37,36,true},["40:AllianceQuest"]={"routed",166.36416318408,37,36,true},["40:HordePin"]={"routed",166.36416318408,37,36,true},["40:HordeQuest"]={"routed",166.36416318408,37,36,true},["41:AlliancePin"]={"routed",73.573269651741,17,16,true},["41:AllianceQuest"]={"routed",73.573269651741,17,16,true},["41:HordePin"]={"routed",73.573269651741,17,16,true},["41:HordeQuest"]={"routed",73.573269651741,17,16,true},["43:AlliancePin"]={"routed",249.82911044776,39,52,true},["43:AllianceQuest"]={"routed",249.82911044776,39,52,true},["43:HordePin"]={"routed",249.82911044776,39,52,true},["43:HordeQuest"]={"routed",249.82911044776,39,52,true},["44:AlliancePin"]={"routed",194.10771741294,39,38,true},["44:AllianceQuest"]={"routed",194.10771741294,39,38,true},["44:HordePin"]={"routed",194.10771741294,39,38,true},["44:HordeQuest"]={"routed",194.10771741294,39,38,true},["45:AlliancePin"]={"routed",159.76971144279,37,36,true},["45:AllianceQuest"]={"routed",159.76971144279,37,36,true},["45:HordePin"]={"routed",159.76971144279,37,36,true},["45:HordeQuest"]={"routed",159.76971144279,37,36,true},["46:AlliancePin"]={"routed",57.652871641791,13,12,true},["46:AllianceQuest"]={"routed",57.652871641791,13,12,true},["46:HordePin"]={"routed",57.652871641791,13,12,true},["46:HordeQuest"]={"routed",57.652871641791,13,12,true},["48:AlliancePin"]={"routed",263.25229850746,39,62,true},["48:AllianceQuest"]={"routed",263.25229850746,39,62,true},["48:HordePin"]={"routed",263.25229850746,39,62,true},["48:HordeQuest"]={"routed",263.25229850746,39,62,true},["49:AlliancePin"]={"routed",153.17525970149,37,36,true},["49:AllianceQuest"]={"routed",153.17525970149,37,36,true},["49:HordePin"]={"routed",153.17525970149,37,36,true},["49:HordeQuest"]={"routed",153.17525970149,37,36,true},["50:AlliancePin"]={"routed",166.36416318408,37,36,true},["50:AllianceQuest"]={"routed",166.36416318408,37,36,true},["50:HordePin"]={"routed",166.36416318408,37,36,true},["50:HordeQuest"]={"routed",166.36416318408,37,36,true},["51:AlliancePin"]={"routed",148.51228656716,35,34,true},["51:AllianceQuest"]={"routed",73.573269651741,17,16,false},["51:HordePin"]={"routed",148.51228656716,35,34,true},["51:HordeQuest"]={"routed",162.86277029472,142,142,true},["52:AlliancePin"]={"routed",122.70021094527,31,30,true},["52:AllianceQuest"]={"routed",122.70021094527,31,30,true},["52:HordePin"]={"routed",122.70021094527,31,30,true},["52:HordeQuest"]={"routed",122.70021094527,31,30,true},["54:AlliancePin"]={"routed",287.69862686567,39,64,true},["54:AllianceQuest"]={"routed",287.69862686567,39,64,true},["54:HordePin"]={"routed",287.69862686567,39,64,true},["54:HordeQuest"]={"routed",287.69862686567,39,64,true},["55:AlliancePin"]={"routed",203.99939502488,39,38,true},["55:AllianceQuest"]={"routed",203.99939502488,39,38,true},["55:HordePin"]={"routed",203.99939502488,39,38,true},["55:HordeQuest"]={"routed",203.99939502488,39,38,true},["56:AlliancePin"]={"routed",73.573269651741,17,16,true},["56:AllianceQuest"]={"routed",73.573269651741,17,16,true},["56:HordePin"]={"routed",73.573269651741,17,16,true},["56:HordeQuest"]={"routed",73.573269651741,17,16,true},["57:AlliancePin"]={"routed",46.395446766169,11,10,true},["57:AllianceQuest"]={"routed",68.910296517413,15,14,false},["57:HordePin"]={"routed",46.395446766169,11,10,true},["57:HordeQuest"]={"routed",61.813591480044,52,52,true},["58:AlliancePin"]={"routed",122.70021094527,31,30,true},["58:AllianceQuest"]={"routed",122.70021094527,31,30,true},["58:HordePin"]={"routed",122.70021094527,31,30,true},["58:HordeQuest"]={"routed",122.70021094527,31,30,true}}
local checked=0
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 local other={
 [821]={{type="item",itemID=4893,objectiveID=381056,numRequired=5,numFulfilled=5,finished=true},{type="item",itemID=4894,objectiveID=381057,numRequired=5,numFulfilled=5,finished=true},{type="item",itemID=4895,objectiveID=381058,numRequired=1,numFulfilled=1,finished=true}},
 [95507]={{type="item",itemID=269719,objectiveID=470747,numRequired=8,numFulfilled=8,finished=true}},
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
  local e=assert(expected[key..":"..mode])
  local yards=route and route.path and route.path.yards or 0
  assert(e[1]==AT.worldStatus and math.abs(e[2]-yards)<.01 and e[3]==a and e[4]==b and e[5]==(not not hit),key..":"..mode)
  checked=checked+1
 end
end
assert(checked==192)
print("PASS four exact Vrang targets restored; 188 route outcomes unchanged")
local scoped={[28]=true,[34]=true,[51]=true,[57]=true}
local checks=0
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 if scoped[key] then
  for _,state in ipairs({"normal","wrong-faction","wrong-build","indoors","instance","wrong-credit","wrong-counter","wrong-count","already-finished","not-held","missing-marker","wrong-coordinate","ready","duplicate"}) do
   side=state=="wrong-faction" and "Alliance" or "Horde"
   clientBuild=state=="wrong-build" and "71140" or "71139"
   indoors,instance=state=="indoors",state=="instance"
   onQuest,ready=state~="not-held",state=="ready"
   pinned,native=false,state~="missing-marker"
   tx=r[10]+(state=="wrong-coordinate" and 23 or 0)
   local who=state=="wrong-credit" and 1 or credit
   objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and who or nil,itemID=monster==0 and who or nil,
    objectiveID=state=="wrong-counter" and 100 or oid,numRequired=state=="wrong-count" and need+1 or need,
    numFulfilled=state=="already-finished" and need or 1,finished=state=="already-finished"}}
   if state=="duplicate" then objective[2]=objective[1] end
   AT.CancelQuestWalking();t=t+40;update()
   local p=AT.snapshot and AT.snapshot.path
   local proof=p and p.questSurveyPhase=="exact-objective-survey" and p.questSurveyItemQuest==id and p.questSurveyItemGoal==oid
   assert(not not proof==(state=="normal"),key.." "..state.." Vrang proof scope")
   checks=checks+1
  end
 end
end
assert(checks==56)
print("PASS 56 Vrang exact-identity and phase guards")
