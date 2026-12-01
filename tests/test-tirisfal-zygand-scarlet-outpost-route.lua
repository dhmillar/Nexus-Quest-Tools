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

local examples={{1,2275.4,294.8,35.18913269042969,1804.1,674.4,42.26789474487305,false,1},{2,2275.4,294.8,35.18913269042969,1826.3,672.2,44.14302062988281,false,2},{3,2275.4,294.8,35.18913269042969,1855,675.3,39.869972229003906,false,2},{4,2275.4,294.8,35.18913269042969,1875,681,37.5765266418457,false,2},{5,2275.4,294.8,35.18913269042969,1827.1,658.9,43.46670913696289,false,3},{6,2275.4,294.8,35.18913269042969,1862.9,682.7,39.45309066772461,false,3},{7,2274.7,294.3,35.08079147338867,1813.8,670.4,43.08815383911133,false,1},{8,2277,299.3,35.17080307006836,1813.8,670.4,43.08815383911133,false,1},{9,2274.7,294.3,35.08079147338867,1741.2,709.9,48.87181091308594,false,2},{10,2277,299.3,35.17080307006836,1741.2,709.9,48.87181091308594,false,2},{11,2274.7,294.3,35.08079147338867,1745.1,680.7,45.261390686035156,false,2},{12,2277,299.3,35.17080307006836,1745.1,680.7,45.261390686035156,false,2},{13,2274.7,294.3,35.08079147338867,1824.5,670,44.0728645324707,false,2},{14,2277,299.3,35.17080307006836,1824.5,670,44.0728645324707,false,2},{15,2274.7,294.3,35.08079147338867,1763.4,735.6,48.73386001586914,false,3},{16,2277,299.3,35.17080307006836,1763.4,735.6,48.73386001586914,false,3},{19,2274.7,294.3,35.08079147338867,1838.7,694.9,40.868980407714844,false,3},{20,2277,299.3,35.17080307006836,1838.7,694.9,40.868980407714844,false,3},{23,2274,294.6,35.08079147338867,1783,662.9,43.8835334777832,false,2},{24,2277,299.9,35.17080307006836,1783,662.9,43.8835334777832,false,2},{25,2274,294.6,35.08079147338867,1801.1,681.5,43.27931594848633,false,2},{26,2277,299.9,35.17080307006836,1801.1,681.5,43.27931594848633,false,2},{29,2274,294.6,35.08079147338867,1814.9,688.1,44.22789764404297,false,3},{30,2277,299.9,35.17080307006836,1814.9,688.1,44.22789764404297,false,3},{31,2274,294.6,35.08079147338867,1817.4,669.1,43.55237579345703,false,3},{32,2277,299.9,35.17080307006836,1817.4,669.1,43.55237579345703,false,3},{33,2274,294.6,35.08079147338867,1843.3,679.8,41.63671112060547,false,3},{34,2277,299.9,35.17080307006836,1843.3,679.8,41.63671112060547,false,3},{37,2274.6,295.4,35.08079147338867,1859.6,687.6,40.177146911621094,false,2},{38,2274.6,295.4,35.08079147338867,1769.9,762.8,56.45083999633789,false,3},{40,2274.6,295.4,35.08079147338867,1817.2,766.5,43.6971435546875,false,3},{44,2275.3,295.2,35.18913269042969,2161.6,-425,72.24900817871094,false,2},{45,2275.3,295.2,35.18913269042969,1770.4,744.6,51.07598876953125,false,3},{47,2275.3,295.2,35.18913269042969,1822.6,843.8,25.122446060180664,false,3},{48,1804.1,674.4,42.26789474487305,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{49,1826.3,672.2,44.14302062988281,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{50,1855,675.3,39.869972229003906,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{51,1875,681,37.5765266418457,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{52,1827.1,658.9,43.46670913696289,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{53,1862.9,682.7,39.45309066772461,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{54,1813.8,670.4,43.08815383911133,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{55,1741.2,709.9,48.87181091308594,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{56,1745.1,680.7,45.261390686035156,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{57,1824.5,670,44.0728645324707,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{58,1763.4,735.6,48.73386001586914,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{60,1838.7,694.9,40.868980407714844,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{62,1783,662.9,43.8835334777832,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{63,1801.1,681.5,43.27931594848633,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{65,1814.9,688.1,44.22789764404297,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{66,1817.4,669.1,43.55237579345703,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{67,1843.3,679.8,41.63671112060547,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{70,1859.6,687.6,40.177146911621094,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{71,1769.9,762.8,56.45083999633789,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{73,1817.2,766.5,43.6971435546875,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{75,2114.6,-439.5,58.442771911621094,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{77,2161.6,-425,72.24900817871094,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{78,1770.4,744.6,51.07598876953125,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{79,1819.3,802.7,34.23694610595703,2275.217350817881,294.97082592770175,35.18913269042969,true,0},{80,1822.6,843.8,25.122446060180664,2275.217350817881,294.97082592770175,35.18913269042969,true,0}}

id,m,world,tm,mapShown=370,1420,0,1420,1420
local db=AT.NQTDB
local expected={[1]={624.62135721393,39,118},[2]={600.740760199,39,112},[3]={578.22591044776,39,108},[4]={574.92868457711,39,108},[5]={594.14630845771,39,112},[6]={578.22591044776,39,108},[7]={618.51788276201,14,32},[8]={624.62135721393,41,118},[9]={706.72782778141,18,48},[10]={712.74927761194,41,136},[11]={693.94281979383,18,46},[12]={696.15373634234,22,38},[13]={608.02066589056,14,24},[14]={608.70095920398,41,114},[15]={714.6469724864,6,28},[16]={712.74927761194,41,136},[19]={616.82842525474,28,54},[20]={619.9583840796,41,116},[23]={645.20472835821,39,124},[24]={653.16492736318,41,126},[25]={627.91858308458,39,118},[26]={635.87878208955,41,120},[29]={624.91578234683,16,30},[30]={628.14653539873,20,26},[31]={608.70095920398,39,114},[32]={616.66115820896,41,116},[33]={592.78056119403,39,110},[34]={600.740760199,41,112},[37]={602.71967322458,28,60},[38]={720.70947661692,39,138},[40]={685.57145472637,41,130},[44]={781.79669651741,43,184},[45]={716.04650348259,39,136},[47]={746.52155223881,39,142},[48]={624.62135721393,39,118},[49]={600.740760199,39,112},[50]={578.22591044776,39,108},[51]={574.92868457711,39,108},[52]={594.14630845771,39,112},[53]={578.22591044776,39,108},[54]={616.66115820896,39,116},[55]={704.78907860697,39,134},[56]={695.97988385957,16,84},[57]={600.740760199,39,112},[58]={704.78907860697,39,134},[60]={611.99818507463,39,114},[62]={645.20472835821,39,124},[63]={627.91858308458,39,118},[65]={627.64653826207,8,44},[66]={608.70095920398,39,114},[67]={592.78056119403,39,110},[70]={589.48333532338,38,110},[71]={720.70947661692,39,138},[73]={685.57145472637,39,130},[75]={0},[77]={781.79669651741,39,184},[78]={716.04650348259,39,136},[79]={708.08630447761,39,134},[80]={746.52155223881,41,142}}
for _,s in ipairs({"Horde"}) do side=s
for _,row in ipairs(examples) do
 local num,a,b,c,d,e,f,turn,idx=unpack(row)
 x,y,z,tx,ty=a,b,c,d,e
 ready=turn
 for _,poi in ipairs(turn and {true,false} or {true}) do
   native=poi
   objective={{type="monster",creatureID=1662,numRequired=1,finished=turn or idx~=1},{type="monster",creatureID=1537,numRequired=3,finished=turn or idx~=2},{type="monster",creatureID=1536,numRequired=3,finished=turn or idx~=3}}
   local function reset() AT.CancelQuestWalking();t=t+40;update();local p=AT.snapshot and AT.snapshot.path;local m,w=painted();return p and p.yards,m,w,AT.worldStatus end
   reset()
   local p=AT.snapshot and AT.snapshot.path;local M,W=painted();local goal=AT.snapshot and AT.snapshot.selected
   local nx,ny=norm(1420,d,e)
   local hit=goal and goal.map==1420 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7
   local E=assert(expected[num])
   if E[1]==0 then assert(not p and M==0 and W==0 and AT.worldStatus=="provider_missing","unverified terrain must stay held")
   else assert(p and hit and M==E[2] and W==E[3] and M>0 and W>0 and AT.worldStatus=="routed" and math.abs(p.yards-E[1])<.01,"At War With The Scarlet Crusade exact plan uses both actual renderers") end
   if poi and E[1]>0 then
    local h=db.HordeNativeSurveyLegs[1420]
    local function compare(label)
     local A,H={},{}
     for k=1,12 do H[k]=table.remove(h.legs) end
     local by,bm,bw,bs=reset()
     for k=12,1,-1 do table.insert(h.legs,H[k]) end
     local ay,am,aw,as=reset()
     assert(by==ay and bm==am and bw==aw and bs==as,label)
    end
    for n=1,6 do
     side=n==1 and "Unknown" or n==6 and "Alliance" or s;clientBuild=n==2 and "71140" or "71139";indoors=n==3;instance=n==4;z=c+(n==5 and 25 or 0)
     compare("new survey changes guarded context")
    end
    side=s;clientBuild="71139";indoors=false;instance=false;z=c
    C_Map.HasUserWaypoint=function()return true end
    C_Map.GetUserWaypoint=function()return {uiMapID=1420,position=onMap(1420,tx,ty)} end
    assert(AT.GetWalkingNavigationID()==-1)
    compare("new quest-only survey changes native pin")
    C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil;reset()
   end
 end
end
end
