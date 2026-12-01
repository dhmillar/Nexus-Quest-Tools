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


local rows={{10,339,-11558.1,644,59.81108856201172,-11612.3,-54.8,10.958620071411133,{{381181,2725,1},{381182,2728,1},{381183,2730,1},{381184,2732,1}}},{20,341,-12471,-195.5,14.509661674499512,-11612.3,-54.8,10.958620071411133,{{380068,2742,1},{380069,2744,1},{380070,2745,1},{380071,2748,1}}},{24,341,-11621,684.1,49.157440185546875,-11612.3,-54.8,10.958620071411133,{{380068,2742,1},{380069,2744,1},{380070,2745,1},{380071,2748,1}}},{26,341,-12036.8,-737.1,13.30870532989502,-11612.3,-54.8,10.958620071411133,{{380068,2742,1},{380069,2744,1},{380070,2745,1},{380071,2748,1}}},{28,342,-11686.5,664,49.70616912841797,-11612.3,-54.8,10.958620071411133,{{380378,2749,1},{380379,2750,1},{380380,2751,1}}}}
m,tm,mapShown,world=1434,1434,1434,0
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function sample()
 AT.CancelQuestWalking(); t=t+40;update()
 local a,b=painted();local p=AT.snapshot and AT.snapshot.path
 local d=AT.snapshot and AT.snapshot.selected
 local nx,ny=norm(tm,tx,ty)
 local hit=d and d.map==tm and nx and math.abs(d.x-nx)<1e-7 and math.abs(d.y-ny)<1e-7
 return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit
end
local function setup(r, faction, mode)
 local _,q,X,Y,Z,TX,TY,TZ,obs=unpack(r)
 side,id,x,y,z,tx,ty=faction,q,X,Y,Z,TX,TY
 objective={}
 pinned=mode=="pin" or mode=="reverse"
 ready=mode=="typed" or mode=="fallback"
 native=mode=="typed" or mode=="active"
 if mode=="reverse" then x,y,z,tx,ty=TX,TY,TZ,X,Y end
 for i,o in ipairs(obs) do
  local done=ready or i~=1
  objective[i]={type="item",objectiveID=o[1],itemID=o[2],numRequired=o[3],numFulfilled=done and o[3] or 0,finished=done}
 end
end

local expected={["10:Alliance:typed"]={"routed",903.9311761194,83,218,339,true},
["10:Alliance:pin"]={"routed",903.9311761194,83,218,-1,true},
["10:Alliance:fallback"]={"routed",908.59414925373,83,220,339,false},
["10:Alliance:active"]={"routed",903.9311761194,83,218,339,true},
["10:Alliance:reverse"]={"routed",903.9311761194,39,218,-1,true},
["10:Horde:typed"]={"routed",903.9311761194,83,218,339,true},
["10:Horde:pin"]={"routed",903.9311761194,83,218,-1,true},
["10:Horde:fallback"]={"routed",908.59414925373,83,220,339,false},
["10:Horde:active"]={"routed",903.9311761194,83,218,339,true},
["10:Horde:reverse"]={"routed",903.9311761194,39,218,-1,true},
["20:Alliance:typed"]={"routed",966.01273631841,39,222,341,true},
["20:Alliance:pin"]={"routed",966.01273631841,39,222,-1,true},
["20:Alliance:fallback"]={"routed",954.75531144279,39,220,341,false},
["20:Alliance:active"]={"routed",966.01273631841,39,222,341,true},
["20:Alliance:reverse"]={"routed",966.01273631841,41,222,-1,true},
["20:Horde:typed"]={"routed",966.01273631841,39,222,341,true},
["20:Horde:pin"]={"routed",966.01273631841,39,222,-1,true},
["20:Horde:fallback"]={"routed",954.75531144279,39,220,341,false},
["20:Horde:active"]={"routed",966.01273631841,39,222,341,true},
["20:Horde:reverse"]={"routed",966.01273631841,41,222,-1,true},
["24:Alliance:typed"]={"routed",884.48600784401,16,112,341,true},
["24:Alliance:pin"]={"routed",884.48600784401,16,112,-1,true},
["24:Alliance:fallback"]={"provider_missing",0,0,0,341,false},
["24:Alliance:active"]={"provider_missing",0,0,0,341,false},
["24:Alliance:reverse"]={"routed",883.26564481635,12,96,-1,true},
["24:Horde:typed"]={"routed",884.48600784401,16,112,341,true},
["24:Horde:pin"]={"routed",884.48600784401,16,112,-1,true},
["24:Horde:fallback"]={"provider_missing",0,0,0,341,false},
["24:Horde:active"]={"provider_missing",0,0,0,341,false},
["24:Horde:reverse"]={"routed",883.26564481635,12,96,-1,true},
["26:Alliance:typed"]={"routed",1362.1596924214,16,134,341,true},
["26:Alliance:pin"]={"routed",1344.7497557674,39,282,-1,true},
["26:Alliance:fallback"]={"unreachable",0,0,0,341,false},
["26:Alliance:active"]={"unreachable",0,0,0,341,false},
["26:Alliance:reverse"]={"routed",1344.7497557674,41,282,-1,true},
["26:Horde:typed"]={"routed",1362.1596924214,16,134,341,true},
["26:Horde:pin"]={"routed",1344.7497557674,39,282,-1,true},
["26:Horde:fallback"]={"unreachable",0,0,0,341,false},
["26:Horde:active"]={"unreachable",0,0,0,341,false},
["26:Horde:reverse"]={"routed",1344.7497557674,41,282,-1,true},
["28:Alliance:typed"]={"routed",749.39016915423,39,180,342,true},
["28:Alliance:pin"]={"routed",749.39016915423,39,180,-1,true},
["28:Alliance:fallback"]={"routed",754.05314228856,39,182,342,false},
["28:Alliance:active"]={"routed",749.39016915423,39,180,342,true},
["28:Alliance:reverse"]={"routed",749.39016915423,39,180,-1,true},
["28:Horde:typed"]={"routed",749.39016915423,39,180,342,true},
["28:Horde:pin"]={"routed",749.39016915423,39,180,-1,true},
["28:Horde:fallback"]={"routed",754.05314228856,39,182,342,false},
["28:Horde:active"]={"routed",749.39016915423,39,180,342,true},
["28:Horde:reverse"]={"routed",749.39016915423,39,180,-1,true}}
local old={["10:Alliance:typed"]={"routed",903.9311761194,83,218,339,true},
["10:Alliance:pin"]={"routed",903.9311761194,83,218,-1,true},
["10:Alliance:fallback"]={"routed",908.59414925373,83,220,339,false},
["10:Alliance:active"]={"routed",903.9311761194,83,218,339,true},
["10:Alliance:reverse"]={"routed",903.9311761194,39,218,-1,true},
["10:Horde:typed"]={"routed",903.9311761194,83,218,339,true},
["10:Horde:pin"]={"routed",903.9311761194,83,218,-1,true},
["10:Horde:fallback"]={"routed",908.59414925373,83,220,339,false},
["10:Horde:active"]={"routed",903.9311761194,83,218,339,true},
["10:Horde:reverse"]={"routed",903.9311761194,39,218,-1,true},
["20:Alliance:typed"]={"routed",966.01273631841,39,222,341,true},
["20:Alliance:pin"]={"routed",966.01273631841,39,222,-1,true},
["20:Alliance:fallback"]={"routed",954.75531144279,39,220,341,false},
["20:Alliance:active"]={"routed",966.01273631841,39,222,341,true},
["20:Alliance:reverse"]={"routed",966.01273631841,41,222,-1,true},
["20:Horde:typed"]={"routed",966.01273631841,39,222,341,true},
["20:Horde:pin"]={"routed",966.01273631841,39,222,-1,true},
["20:Horde:fallback"]={"routed",954.75531144279,39,220,341,false},
["20:Horde:active"]={"routed",966.01273631841,39,222,341,true},
["20:Horde:reverse"]={"routed",966.01273631841,41,222,-1,true},
["24:Alliance:typed"]={"provider_missing",0,0,0,341,false},
["24:Alliance:pin"]={"provider_missing",0,0,0,-1,false},
["24:Alliance:fallback"]={"provider_missing",0,0,0,341,false},
["24:Alliance:active"]={"provider_missing",0,0,0,341,false},
["24:Alliance:reverse"]={"routed",883.26564481635,12,96,-1,true},
["24:Horde:typed"]={"provider_missing",0,0,0,341,false},
["24:Horde:pin"]={"provider_missing",0,0,0,-1,false},
["24:Horde:fallback"]={"provider_missing",0,0,0,341,false},
["24:Horde:active"]={"provider_missing",0,0,0,341,false},
["24:Horde:reverse"]={"routed",883.26564481635,12,96,-1,true},
["26:Alliance:typed"]={"unreachable",0,0,0,341,false},
["26:Alliance:pin"]={"routed",1344.7497557674,39,282,-1,true},
["26:Alliance:fallback"]={"unreachable",0,0,0,341,false},
["26:Alliance:active"]={"unreachable",0,0,0,341,false},
["26:Alliance:reverse"]={"routed",1344.7497557674,41,282,-1,true},
["26:Horde:typed"]={"unreachable",0,0,0,341,false},
["26:Horde:pin"]={"routed",1344.7497557674,39,282,-1,true},
["26:Horde:fallback"]={"unreachable",0,0,0,341,false},
["26:Horde:active"]={"unreachable",0,0,0,341,false},
["26:Horde:reverse"]={"routed",1344.7497557674,41,282,-1,true},
["28:Alliance:typed"]={"routed",749.39016915423,39,180,342,true},
["28:Alliance:pin"]={"routed",749.39016915423,39,180,-1,true},
["28:Alliance:fallback"]={"routed",754.05314228856,39,182,342,false},
["28:Alliance:active"]={"routed",749.39016915423,39,180,342,true},
["28:Alliance:reverse"]={"routed",749.39016915423,39,180,-1,true},
["28:Horde:typed"]={"routed",749.39016915423,39,180,342,true},
["28:Horde:pin"]={"routed",749.39016915423,39,180,-1,true},
["28:Horde:fallback"]={"routed",754.05314228856,39,182,342,false},
["28:Horde:active"]={"routed",749.39016915423,39,180,342,true},
["28:Horde:reverse"]={"routed",749.39016915423,39,180,-1,true}}
local function assertState(pair,E,mode)
 local st,Y,M,W,nav,hit=sample()
 assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact Chapter III "..pair..":"..mode..": "..tostring(st).." "..tostring(Y))
end
local original=AT.IsQuestTurnInNavigation
assert(type(original)=="function")
for _,r in ipairs(rows)do for _,f in ipairs({"Alliance","Horde"})do
 for _,mode in ipairs({"typed","pin","fallback","active","reverse"})do
  setup(r,f,mode)
  local k=r[1]..":"..f..":"..mode
  assertState(k,expected[k],"verified")
  if (r[1]==24 or r[1]==26) and mode=="typed" then
   for _,v in ipairs({"false","nil","throw"})do
    AT.IsQuestTurnInNavigation=function()
     if v=="throw" then error("selector unavailable") end
     if v=="false" then return false end
    end
    if v=="throw" then local st,Y,M,W=sample();assert(st~="routed" and Y==0 and M==0 and W==0,"throwing selector painted an unverified route") else assertState(k,old[k],v) end
   end
   AT.IsQuestTurnInNavigation=original
   local key= r[1]..":"..f..":pin"
   setup(r,f,"pin")
   AT.IsQuestTurnInNavigation=function()error("manual path should not query quest readiness")end
   assertState(key,expected[key],"pin-to-same-location")
   AT.IsQuestTurnInNavigation=original
  end
 end
end end
print("PASS verified Barnil Chapter III typed path for pages 24 and 27, true pin only page 24, preserved reverse/canonical/active and faction scope")

