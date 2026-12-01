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

local examples={{1,14,1,2,-11247.9,1460.9,89.06501770019531,-11092.4,1165,54.02055358886719,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{2,14,2,1,-11092.4,1165,54.02055358886719,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{3,14,1,2,-11247.9,1460.9,89.06501770019531,-11110.9,1182.3,60.3368034362793,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{4,14,2,1,-11110.9,1182.3,60.3368034362793,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{5,14,1,2,-11241,1394.1,89.58550262451172,-11092.4,1165,54.02055358886719,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{6,14,2,1,-11092.4,1165,54.02055358886719,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{7,14,1,2,-11096.3,1170,55.90578842163086,-11241.6,1400.9,89.28545379638672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{8,14,2,1,-11241.6,1400.9,89.28545379638672,-11096.3,1170,55.90578842163086,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{11,14,1,3,-11247.9,1460.9,89.06501770019531,-11202.2,1202.4,87.42765808105469,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{12,14,3,1,-11202.2,1202.4,87.42765808105469,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{13,14,2,3,-11092.4,1165,54.02055358886719,-11226,1384.1,89.20537567138672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{14,14,3,2,-11226,1384.1,89.20537567138672,-11092.4,1165,54.02055358886719,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{15,14,1,3,-11096.3,1170,55.90578842163086,-11226,1384.1,89.20537567138672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{16,14,3,1,-11226,1384.1,89.20537567138672,-11096.3,1170,55.90578842163086,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{17,14,1,2,-11243.2,1151.2,89.33577728271484,-11241.6,1400.9,89.28545379638672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{18,14,2,1,-11241.6,1400.9,89.28545379638672,-11243.2,1151.2,89.33577728271484,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{19,14,1,2,-11241,1394.1,89.58550262451172,-11110.9,1182.3,60.3368034362793,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{20,14,2,1,-11110.9,1182.3,60.3368034362793,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{21,14,1,3,-11247.9,1460.9,89.06501770019531,-11225.6,1213.6,89.35482025146484,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{22,14,3,1,-11225.6,1213.6,89.35482025146484,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{23,14,1,2,-11115.8,1192.3,63.07305908203125,-11241.6,1400.9,89.28545379638672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{24,14,2,1,-11241.6,1400.9,89.28545379638672,-11115.8,1192.3,63.07305908203125,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{25,14,1,3,-11247.9,1460.9,89.06501770019531,-11156.1,1235.7,80.23125457763672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{26,14,3,1,-11156.1,1235.7,80.23125457763672,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{29,14,1,3,-11243.2,1151.2,89.33577728271484,-11226,1384.1,89.20537567138672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{30,14,3,1,-11226,1384.1,89.20537567138672,-11243.2,1151.2,89.33577728271484,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{31,14,2,3,-11110.9,1182.3,60.3368034362793,-11226,1384.1,89.20537567138672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{32,14,3,2,-11226,1384.1,89.20537567138672,-11110.9,1182.3,60.3368034362793,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{33,14,1,2,-11247.9,1460.9,89.06501770019531,-11229.7,1236.6,89.34855651855469,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{34,14,2,1,-11229.7,1236.6,89.34855651855469,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{35,14,1,3,-11247.9,1460.9,89.06501770019531,-11243.5,1236.8,90.78504943847656,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{36,14,3,1,-11243.5,1236.8,90.78504943847656,-11247.9,1460.9,89.06501770019531,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{37,14,1,3,-11115.8,1192.3,63.07305908203125,-11226,1384.1,89.20537567138672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{38,14,3,1,-11226,1384.1,89.20537567138672,-11115.8,1192.3,63.07305908203125,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{39,14,1,2,-11233.1,1185.5,92.72026062011719,-11241.6,1400.9,89.28545379638672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{41,14,2,3,-11241.6,1400.9,89.28545379638672,-11202.2,1202.4,87.42765808105469,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{42,14,3,2,-11202.2,1202.4,87.42765808105469,-11241.6,1400.9,89.28545379638672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{43,14,1,3,-11233.1,1185.5,92.72026062011719,-11226,1384.1,89.20537567138672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{45,14,1,3,-11241,1394.1,89.58550262451172,-11202.2,1202.4,87.42765808105469,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{46,14,3,1,-11202.2,1202.4,87.42765808105469,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{47,14,2,3,-11241.6,1400.9,89.28545379638672,-11225.6,1213.6,89.35482025146484,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{48,14,3,2,-11225.6,1213.6,89.35482025146484,-11241.6,1400.9,89.28545379638672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{49,14,2,3,-11241.6,1400.9,89.28545379638672,-11156.1,1235.7,80.23125457763672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{50,14,3,2,-11156.1,1235.7,80.23125457763672,-11241.6,1400.9,89.28545379638672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{51,14,1,2,-11262,1232.5,94.92391204833984,-11092.4,1165,54.02055358886719,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{52,14,2,1,-11092.4,1165,54.02055358886719,-11262,1232.5,94.92391204833984,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{53,14,1,3,-11241,1394.1,89.58550262451172,-11225.6,1213.6,89.35482025146484,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{54,14,3,1,-11225.6,1213.6,89.35482025146484,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{55,14,1,3,-11241,1394.1,89.58550262451172,-11156.1,1235.7,80.23125457763672,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}},{56,14,3,1,-11156.1,1235.7,80.23125457763672,-11241,1394.1,89.58550262451172,{{122,379978,15,1},{121,379979,5,1},{449,379980,5,1}}}}

-- Official 71139 observation pairs: player kill-credit poses, not claimed creature spawns.
local expected={["1:Alliance:false"]={"routed",94.15664079602,23,22,14,false},
["1:Alliance:true"]={"routed",352.51168159204,39,72,-1,true},
["2:Alliance:false"]={"routed",360.47188059701,39,74,14,true},
["2:Alliance:true"]={"routed",360.47188059701,39,74,-1,true},
["3:Alliance:false"]={"routed",337.95703084577,39,70,14,true},
["3:Alliance:true"]={"routed",337.95703084577,39,70,-1,true},
["4:Alliance:false"]={"routed",337.95703084577,39,70,14,true},
["4:Alliance:true"]={"routed",337.95703084577,39,70,-1,true},
["5:Alliance:false"]={"arrival",0,0,0,14,false},
["5:Alliance:true"]={"routed",285.53286368159,38,56,-1,true},
["6:Alliance:false"]={"routed",293.49306268657,39,58,14,true},
["6:Alliance:true"]={"routed",293.49306268657,39,58,-1,true},
["7:Alliance:false"]={"routed",292.39000944935,42,54,14,true},
["7:Alliance:true"]={"routed",292.39000944935,42,54,-1,true},
["8:Alliance:false"]={"routed",173.75863084577,39,42,14,false},
["8:Alliance:true"]={"routed",282.23563781095,39,56,-1,true},
["11:Alliance:false"]={"routed",274.50972338308,39,64,14,true},
["11:Alliance:true"]={"routed",274.50972338308,39,64,-1,true},
["12:Alliance:false"]={"routed",274.50972338308,39,64,14,true},
["12:Alliance:true"]={"routed",274.50972338308,39,64,-1,true},
["13:Alliance:false"]={"routed",270.97821293532,39,54,14,true},
["13:Alliance:true"]={"routed",270.97821293532,39,54,-1,true},
["14:Alliance:false"]={"arrival",0,0,0,14,false},
["14:Alliance:true"]={"routed",263.01801393035,39,52,-1,true},
["15:Alliance:false"]={"routed",268.97563264333,34,40,14,true},
["15:Alliance:true"]={"routed",268.97563264333,34,40,-1,true},
["16:Alliance:false"]={"routed",154.54100696517,39,38,14,false},
["16:Alliance:true"]={"routed",259.7207880597,39,52,-1,true},
["17:Alliance:false"]={"routed",259.95507263682,39,62,14,true},
["17:Alliance:true"]={"routed",259.95507263682,39,62,-1,true},
["18:Alliance:false"]={"routed",173.75863084577,39,42,14,false},
["18:Alliance:true"]={"routed",248.69764776119,39,60,-1,true},
["19:Alliance:false"]={"routed",270.97821293532,38,54,14,true},
["19:Alliance:true"]={"routed",270.97821293532,38,54,-1,true},
["20:Alliance:false"]={"routed",270.97821293532,39,54,14,true},
["20:Alliance:true"]={"routed",270.97821293532,39,54,-1,true},
["21:Alliance:false"]={"routed",256.65784676617,39,62,14,true},
["21:Alliance:true"]={"routed",256.65784676617,39,62,-1,true},
["22:Alliance:false"]={"routed",256.65784676617,39,62,14,true},
["22:Alliance:true"]={"routed",256.65784676617,39,62,-1,true},
["23:Alliance:false"]={"routed",259.7207880597,39,52,14,true},
["23:Alliance:true"]={"routed",259.7207880597,39,52,-1,true},
["24:Alliance:false"]={"routed",259.7207880597,39,52,14,true},
["24:Alliance:true"]={"routed",259.7207880597,39,52,-1,true},
["25:Alliance:false"]={"routed",262.45228258706,39,56,14,true},
["25:Alliance:true"]={"routed",262.45228258706,39,56,-1,true},
["26:Alliance:false"]={"routed",262.45228258706,39,56,14,true},
["26:Alliance:true"]={"routed",262.45228258706,39,56,-1,true},
["29:Alliance:false"]={"routed",244.03467462687,39,58,14,true},
["29:Alliance:true"]={"routed",244.03467462687,39,58,-1,true},
["30:Alliance:false"]={"routed",154.54100696517,39,38,14,false},
["30:Alliance:true"]={"routed",232.77724975124,39,56,-1,true},
["31:Alliance:false"]={"routed",248.46336318408,39,50,14,true},
["31:Alliance:true"]={"routed",248.46336318408,39,50,-1,true},
["32:Alliance:false"]={"routed",248.46336318408,39,50,14,true},
["32:Alliance:true"]={"routed",248.46336318408,39,50,-1,true},
["33:Alliance:false"]={"routed",232.77724975124,39,56,14,true},
["33:Alliance:true"]={"routed",232.77724975124,39,56,-1,true},
["34:Alliance:false"]={"routed",232.77724975124,39,56,14,true},
["34:Alliance:true"]={"routed",232.77724975124,39,56,-1,true},
["35:Alliance:false"]={"routed",232.77724975124,39,56,14,true},
["35:Alliance:true"]={"routed",232.77724975124,39,56,-1,true},
["36:Alliance:false"]={"routed",232.77724975124,39,56,14,true},
["36:Alliance:true"]={"routed",232.77724975124,39,56,-1,true},
["37:Alliance:false"]={"routed",237.20593830846,39,48,14,true},
["37:Alliance:true"]={"routed",237.20593830846,39,48,-1,true},
["38:Alliance:false"]={"routed",237.20593830846,39,48,14,true},
["38:Alliance:true"]={"routed",237.20593830846,39,48,-1,true},
["39:Alliance:false"]={"routed",224.81705074627,41,54,14,true},
["39:Alliance:true"]={"routed",224.81705074627,41,54,-1,true},
["41:Alliance:false"]={"routed",207.53090547264,39,48,14,true},
["41:Alliance:true"]={"routed",207.53090547264,39,48,-1,true},
["42:Alliance:false"]={"routed",207.53090547264,39,48,14,true},
["42:Alliance:true"]={"routed",207.53090547264,39,48,-1,true},
["43:Alliance:false"]={"routed",208.89665273632,41,50,14,true},
["43:Alliance:true"]={"routed",208.89665273632,41,50,-1,true},
["45:Alliance:false"]={"routed",207.53090547264,38,48,14,true},
["45:Alliance:true"]={"routed",207.53090547264,38,48,-1,true},
["46:Alliance:false"]={"routed",207.53090547264,39,48,14,true},
["46:Alliance:true"]={"routed",207.53090547264,39,48,-1,true},
["47:Alliance:false"]={"routed",189.67902885572,39,46,14,true},
["47:Alliance:true"]={"routed",189.67902885572,39,46,-1,true},
["48:Alliance:false"]={"routed",189.67902885572,39,46,14,true},
["48:Alliance:true"]={"routed",189.67902885572,39,46,-1,true},
["49:Alliance:false"]={"routed",195.47346467662,39,40,14,true},
["49:Alliance:true"]={"routed",195.47346467662,39,40,-1,true},
["50:Alliance:false"]={"routed",195.47346467662,39,40,14,true},
["50:Alliance:true"]={"routed",195.47346467662,39,40,-1,true},
["51:Alliance:false"]={"routed",54.355645771144,13,12,14,false},
["51:Alliance:true"]={"routed",185.58178706468,39,40,-1,true},
["52:Alliance:false"]={"routed",193.54198606965,39,42,14,true},
["52:Alliance:true"]={"routed",193.54198606965,39,42,-1,true},
["53:Alliance:false"]={"routed",189.67902885572,38,46,14,true},
["53:Alliance:true"]={"routed",189.67902885572,38,46,-1,true},
["54:Alliance:false"]={"routed",189.67902885572,39,46,14,true},
["54:Alliance:true"]={"routed",189.67902885572,39,46,-1,true},
["55:Alliance:false"]={"routed",195.47346467662,38,40,14,true},
["55:Alliance:true"]={"routed",195.47346467662,38,40,-1,true},
["56:Alliance:false"]={"routed",195.47346467662,39,40,14,true},
["56:Alliance:true"]={"routed",195.47346467662,39,40,-1,true},
["1:Horde:false"]={"routed",94.15664079602,23,22,14,false},
["1:Horde:true"]={"routed",352.51168159204,39,72,-1,true},
["2:Horde:false"]={"routed",360.47188059701,39,74,14,true},
["2:Horde:true"]={"routed",360.47188059701,39,74,-1,true},
["3:Horde:false"]={"routed",337.95703084577,39,70,14,true},
["3:Horde:true"]={"routed",337.95703084577,39,70,-1,true},
["4:Horde:false"]={"routed",337.95703084577,39,70,14,true},
["4:Horde:true"]={"routed",337.95703084577,39,70,-1,true},
["5:Horde:false"]={"arrival",0,0,0,14,false},
["5:Horde:true"]={"routed",285.53286368159,38,56,-1,true},
["6:Horde:false"]={"routed",293.49306268657,39,58,14,true},
["6:Horde:true"]={"routed",293.49306268657,39,58,-1,true},
["7:Horde:false"]={"provider_missing",0,0,0,14,false},
["7:Horde:true"]={"provider_missing",0,0,0,-1,false},
["8:Horde:false"]={"routed",173.75863084577,39,42,14,false},
["8:Horde:true"]={"routed",282.23563781095,39,56,-1,true},
["11:Horde:false"]={"routed",274.50972338308,39,64,14,true},
["11:Horde:true"]={"routed",274.50972338308,39,64,-1,true},
["12:Horde:false"]={"routed",274.50972338308,39,64,14,true},
["12:Horde:true"]={"routed",274.50972338308,39,64,-1,true},
["13:Horde:false"]={"routed",270.97821293532,39,54,14,true},
["13:Horde:true"]={"routed",270.97821293532,39,54,-1,true},
["14:Horde:false"]={"arrival",0,0,0,14,false},
["14:Horde:true"]={"routed",263.01801393035,39,52,-1,true},
["15:Horde:false"]={"provider_missing",0,0,0,14,false},
["15:Horde:true"]={"provider_missing",0,0,0,-1,false},
["16:Horde:false"]={"routed",154.54100696517,39,38,14,false},
["16:Horde:true"]={"routed",259.7207880597,39,52,-1,true},
["17:Horde:false"]={"routed",259.95507263682,39,62,14,true},
["17:Horde:true"]={"routed",259.95507263682,39,62,-1,true},
["18:Horde:false"]={"routed",173.75863084577,39,42,14,false},
["18:Horde:true"]={"routed",248.69764776119,39,60,-1,true},
["19:Horde:false"]={"routed",270.97821293532,38,54,14,true},
["19:Horde:true"]={"routed",270.97821293532,38,54,-1,true},
["20:Horde:false"]={"routed",270.97821293532,39,54,14,true},
["20:Horde:true"]={"routed",270.97821293532,39,54,-1,true},
["21:Horde:false"]={"routed",256.65784676617,39,62,14,true},
["21:Horde:true"]={"routed",256.65784676617,39,62,-1,true},
["22:Horde:false"]={"routed",256.65784676617,39,62,14,true},
["22:Horde:true"]={"routed",256.65784676617,39,62,-1,true},
["23:Horde:false"]={"routed",259.7207880597,39,52,14,true},
["23:Horde:true"]={"routed",259.7207880597,39,52,-1,true},
["24:Horde:false"]={"routed",259.7207880597,39,52,14,true},
["24:Horde:true"]={"routed",259.7207880597,39,52,-1,true},
["25:Horde:false"]={"routed",262.45228258706,39,56,14,true},
["25:Horde:true"]={"routed",262.45228258706,39,56,-1,true},
["26:Horde:false"]={"routed",262.45228258706,39,56,14,true},
["26:Horde:true"]={"routed",262.45228258706,39,56,-1,true},
["29:Horde:false"]={"routed",244.03467462687,39,58,14,true},
["29:Horde:true"]={"routed",244.03467462687,39,58,-1,true},
["30:Horde:false"]={"routed",154.54100696517,39,38,14,false},
["30:Horde:true"]={"routed",232.77724975124,39,56,-1,true},
["31:Horde:false"]={"routed",248.46336318408,39,50,14,true},
["31:Horde:true"]={"routed",248.46336318408,39,50,-1,true},
["32:Horde:false"]={"routed",248.46336318408,39,50,14,true},
["32:Horde:true"]={"routed",248.46336318408,39,50,-1,true},
["33:Horde:false"]={"routed",232.77724975124,39,56,14,true},
["33:Horde:true"]={"routed",232.77724975124,39,56,-1,true},
["34:Horde:false"]={"routed",232.77724975124,39,56,14,true},
["34:Horde:true"]={"routed",232.77724975124,39,56,-1,true},
["35:Horde:false"]={"routed",232.77724975124,39,56,14,true},
["35:Horde:true"]={"routed",232.77724975124,39,56,-1,true},
["36:Horde:false"]={"routed",232.77724975124,39,56,14,true},
["36:Horde:true"]={"routed",232.77724975124,39,56,-1,true},
["37:Horde:false"]={"routed",237.20593830846,39,48,14,true},
["37:Horde:true"]={"routed",237.20593830846,39,48,-1,true},
["38:Horde:false"]={"routed",237.20593830846,39,48,14,true},
["38:Horde:true"]={"routed",237.20593830846,39,48,-1,true},
["39:Horde:false"]={"routed",224.81705074627,41,54,14,true},
["39:Horde:true"]={"routed",224.81705074627,41,54,-1,true},
["41:Horde:false"]={"routed",207.53090547264,39,48,14,true},
["41:Horde:true"]={"routed",207.53090547264,39,48,-1,true},
["42:Horde:false"]={"routed",207.53090547264,39,48,14,true},
["42:Horde:true"]={"routed",207.53090547264,39,48,-1,true},
["43:Horde:false"]={"routed",208.89665273632,41,50,14,true},
["43:Horde:true"]={"routed",208.89665273632,41,50,-1,true},
["45:Horde:false"]={"routed",207.53090547264,38,48,14,true},
["45:Horde:true"]={"routed",207.53090547264,38,48,-1,true},
["46:Horde:false"]={"routed",207.53090547264,39,48,14,true},
["46:Horde:true"]={"routed",207.53090547264,39,48,-1,true},
["47:Horde:false"]={"routed",189.67902885572,39,46,14,true},
["47:Horde:true"]={"routed",189.67902885572,39,46,-1,true},
["48:Horde:false"]={"routed",189.67902885572,39,46,14,true},
["48:Horde:true"]={"routed",189.67902885572,39,46,-1,true},
["49:Horde:false"]={"routed",195.47346467662,39,40,14,true},
["49:Horde:true"]={"routed",195.47346467662,39,40,-1,true},
["50:Horde:false"]={"routed",195.47346467662,39,40,14,true},
["50:Horde:true"]={"routed",195.47346467662,39,40,-1,true},
["51:Horde:false"]={"routed",54.355645771144,13,12,14,false},
["51:Horde:true"]={"routed",185.58178706468,39,40,-1,true},
["52:Horde:false"]={"routed",193.54198606965,39,42,14,true},
["52:Horde:true"]={"routed",193.54198606965,39,42,-1,true},
["53:Horde:false"]={"routed",189.67902885572,38,46,14,true},
["53:Horde:true"]={"routed",189.67902885572,38,46,-1,true},
["54:Horde:false"]={"routed",189.67902885572,39,46,14,true},
["54:Horde:true"]={"routed",189.67902885572,39,46,-1,true},
["55:Horde:false"]={"routed",195.47346467662,38,40,14,true},
["55:Horde:true"]={"routed",195.47346467662,38,40,-1,true},
["56:Horde:false"]={"routed",195.47346467662,39,40,14,true},
["56:Horde:true"]={"routed",195.47346467662,39,40,-1,true}}
local changed={[7]=true,[15]=true}
m,tm,mapShown,world=1436,1436,1436,0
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
 assert(found,"exact Westfall guard record missing")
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
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Westfall objective changed: "..key)
   if changed[i] and pin and s=="Alliance" then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[1436])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 1415 or 1436;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guarded(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=1436;ty=targetY;side=s
    local old=AT.NQTDB.FactionSettlementHazards; local check={[0]={},[1]=old[1]}; for _,v in ipairs(old[0]) do table.insert(check[0],v) end; table.insert(check[0],{2,x-2,y-2,x+2,y+2}); AT.NQTDB.FactionSettlementHazards=check; local guardedStatus,d,a,b=sample(); assert(a==0 and b==0 and d==0 and guardedStatus~="routed","exact signed path ignored an opposing-faction guard"); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("Westfall objective hops: 2 independently surveyed Alliance active/native directions; 196 other replay outputs and 16 guard controls unchanged")
