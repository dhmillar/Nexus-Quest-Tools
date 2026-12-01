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


local cases={{7,1425,4.8,-3495.9,118.17110443115234,1425,82.1,-3658.5},{8,1425,82.1,-3658.5,132.70957946777344,1425,4.8,-3495.9},{13,1425,239.4,-4254.5,118.9593734741211,1425,332.7,-4100.2},{14,1425,332.7,-4100.2,119.05974578857422,1425,239.4,-4254.5},{15,1425,92,-4466.2,146.36453247070312,1425,199.2,-4320.9},{16,1425,199.2,-4320.9,117.98314666748047,1425,92,-4466.2},{19,1425,307.8,-3700.1,134.5364990234375,1425,447,-3584.9},{20,1425,447,-3584.9,118.53805541992188,1425,307.8,-3700.1},{23,1425,304.9,-3538.2,129.79603576660156,1425,468.5,-3615.9},{24,1425,468.5,-3615.9,118.63225555419922,1425,304.9,-3538.2},{25,1425,4.7,-3249.9,118.19361114501953,1425,146.6,-3136.9},{26,1425,146.6,-3136.9,124.33247375488281,1425,4.7,-3249.9},{29,1425,262.1,-3906.2,132.8072052001953,1425,287.8,-3726.4},{30,1425,287.8,-3726.4,135.15325927734375,1425,262.1,-3906.2},{33,1425,355.1,-3478,118.9884033203125,1425,206.9,-3584.2},{34,1425,206.9,-3584.2,126.62203216552734,1425,355.1,-3478},{35,1425,147.3,-3788.2,128.1207275390625,1425,145.5,-3970.8},{36,1425,145.5,-3970.8,128.66958618164062,1425,147.3,-3788.2},{37,1425,121.7,-4478.1,135.87196350097656,1425,254.1,-4351.3},{38,1425,254.1,-4351.3,119.21112823486328,1425,121.7,-4478.1},{41,1425,-9.5,-3576.5,121.52735900878906,1425,151.1,-3666.4},{42,1425,151.1,-3666.4,133.38436889648438,1425,-9.5,-3576.5},{43,1425,203,-3383,120.1328353881836,1425,271.2,-3204.4},{44,1425,271.2,-3204.4,115.32632446289062,1425,203,-3383}}


local expected={["7:Alliance:1425"]={192.17623880597,39,40},["7:Alliance:1415"]={192.17623880597,39,40},["8:Alliance:1425"]={192.17623880597,39,40},["8:Alliance:1415"]={192.17623880597,39,40},["13:Alliance:1425"]={204.79941094527,39,44},["13:Alliance:1415"]={204.79941094527,39,44},["14:Alliance:1425"]={208.47181391505,28,32},["14:Alliance:1415"]={208.47181391505,28,32},["15:Alliance:1425"]={195.77897231118,30,30},["15:Alliance:1415"]={195.77897231118,30,30},["16:Alliance:1425"]={195.77897816903,26,26},["16:Alliance:1415"]={195.77897816903,26,26},["19:Alliance:1425"]={189.44474427861,37,36},["19:Alliance:1415"]={189.44474427861,37,36},["20:Alliance:1425"]={189.44474427861,37,36},["20:Alliance:1415"]={189.44474427861,37,36},["23:Alliance:1425"]={201.50218507463,39,44},["23:Alliance:1415"]={201.50218507463,39,44},["24:Alliance:1425"]={201.50218507463,43,44},["24:Alliance:1415"]={201.50218507463,43,44},["25:Alliance:1425"]={189.44474427861,37,36},["25:Alliance:1415"]={189.44474427861,37,36},["26:Alliance:1425"]={189.44474427861,37,36},["26:Alliance:1415"]={189.44474427861,37,36},["29:Alliance:1425"]={192.97625472637,39,46},["29:Alliance:1415"]={192.97625472637,39,46},["30:Alliance:1425"]={192.3898129898,14,18},["30:Alliance:1415"]={192.3898129898,14,18},["33:Alliance:1425"]={186.14751840796,37,36},["33:Alliance:1415"]={186.14751840796,37,36},["34:Alliance:1425"]={227.91251135896,16,18},["34:Alliance:1415"]={227.91251135896,16,16},["35:Alliance:1425"]={189.67902885572,40,46},["35:Alliance:1415"]={189.67902885572,40,46},["36:Alliance:1425"]={189.67902885572,39,46},["36:Alliance:1415"]={189.67902885572,39,46},["37:Alliance:1425"]={184.78177114428,35,34},["37:Alliance:1415"]={184.78177114428,35,34},["38:Alliance:1425"]={184.78177114428,35,34},["38:Alliance:1415"]={184.78177114428,35,34},["41:Alliance:1425"]={195.47346467662,39,40},["41:Alliance:1415"]={195.47346467662,39,40},["42:Alliance:1425"]={195.47346467662,39,40},["42:Alliance:1415"]={195.47346467662,39,40},["43:Alliance:1425"]={204.79941094527,39,44},["43:Alliance:1415"]={204.79941094527,39,44},["44:Alliance:1425"]={204.79941094527,39,44},["44:Alliance:1415"]={204.79941094527,39,44},["7:Horde:1425"]={192.17623880597,39,40},["7:Horde:1415"]={192.17623880597,39,40},["8:Horde:1425"]={192.17623880597,39,40},["8:Horde:1415"]={192.17623880597,39,40},["13:Horde:1425"]={204.79941094527,39,44},["13:Horde:1415"]={204.79941094527,39,44},["14:Horde:1425"]={208.47181391505,28,32},["14:Horde:1415"]={208.47181391505,28,32},["15:Horde:1425"]={195.77897231118,30,30},["15:Horde:1415"]={195.77897231118,30,30},["16:Horde:1425"]={195.77897816903,26,26},["16:Horde:1415"]={195.77897816903,26,26},["19:Horde:1425"]={189.44474427861,37,36},["19:Horde:1415"]={189.44474427861,37,36},["20:Horde:1425"]={189.44474427861,37,36},["20:Horde:1415"]={189.44474427861,37,36},["23:Horde:1425"]={201.50218507463,39,44},["23:Horde:1415"]={201.50218507463,39,44},["24:Horde:1425"]={201.50218507463,43,44},["24:Horde:1415"]={201.50218507463,43,44},["25:Horde:1425"]={189.44474427861,37,36},["25:Horde:1415"]={189.44474427861,37,36},["26:Horde:1425"]={189.44474427861,37,36},["26:Horde:1415"]={189.44474427861,37,36},["29:Horde:1425"]={192.97625472637,39,46},["29:Horde:1415"]={192.97625472637,39,46},["30:Horde:1425"]={192.3898129898,14,18},["30:Horde:1415"]={192.3898129898,14,18},["33:Horde:1425"]={186.14751840796,37,36},["33:Horde:1415"]={186.14751840796,37,36},["34:Horde:1425"]={227.91251135896,16,18},["34:Horde:1415"]={227.91251135896,16,16},["35:Horde:1425"]={189.67902885572,40,46},["35:Horde:1415"]={189.67902885572,40,46},["36:Horde:1425"]={189.67902885572,39,46},["36:Horde:1415"]={189.67902885572,39,46},["37:Horde:1425"]={184.78177114428,35,34},["37:Horde:1415"]={184.78177114428,35,34},["38:Horde:1425"]={184.78177114428,35,34},["38:Horde:1415"]={184.78177114428,35,34},["41:Horde:1425"]={195.47346467662,39,40},["41:Horde:1415"]={195.47346467662,39,40},["42:Horde:1425"]={195.47346467662,39,40},["42:Horde:1415"]={195.47346467662,39,40},["43:Horde:1425"]={204.79941094527,39,44},["43:Horde:1415"]={204.79941094527,39,44},["44:Horde:1425"]={204.79941094527,39,44},["44:Horde:1415"]={204.79941094527,39,44}}

id,world=0,0
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=tm,position=onMap(tm,tx,ty)} end
local function sample()
 AT.CancelQuestWalking();t=t+40;update();local M,W=painted()
 local p=AT.snapshot and AT.snapshot.path
 return p and p.yards,M,W,AT.worldStatus,AT.snapshot and AT.snapshot.selected
end
local function stable(q)
 local a,b,c,d=sample()
 local saved={}
 for i=#q.legs,1,-1 do
  local leg=q.legs[i]
  local p,g=leg[1],leg[2]
  if leg.forwardOnly and leg.pinOnly and not leg.questOnly and leg.maps then
   for _,row in ipairs(cases) do
    if (row[1]==14 or row[1]==15 or row[1]==16 or row[1]==30 or row[1]==34)
       and leg.maps[1]==1425 and leg.maps[2]==1425 and p[4]==row[3] and p[5]==row[4] and g[4]==row[7] and g[5]==row[8]
    then saved[#saved+1]={i,table.remove(q.legs,i)};break end
   end
  end
 end
 assert(#saved==5,"exact local native signed scope missing")
 local e,f,g,h=sample()
 for i=#saved,1,-1 do table.insert(q.legs,saved[i][1],saved[i][2]) end
 assert(a==e and b==f and c==g and d==h,"cross-chart survey may not claim an unverified pin or chart")
end
for _,s in ipairs({"Alliance","Horde"})do
 side=s
 for _,row in ipairs(cases)do
  local i; i,m,x,y,z,tm,tx,ty=unpack(row)
  for _,region in ipairs({m,1415})do
   mapShown=region
   assert(AT.GetWalkingNavigationID()==-1)
   local D,M,W,S,goal=sample()
   local nx,ny=norm(tm,tx,ty)
   local E=expected[i..":"..s..":"..region]
   assert(S=="routed" and D and math.abs(D-E[1])<.01 and M>0 and W>0 and M==E[2] and W==E[3] and goal and goal.map==tm and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7,"Hinterlands exact native waypoint must draw both maps: "..i..":"..s..":"..region)
   if region==m and (i==14 or i==15 or i==16 or i==30 or i==34) then
    local db=AT.NQTDB; local q=(s=="Alliance" and db.NativeSurveyLegs or db.HordeNativeSurveyLegs)[m]
    local orig,dst,px,py,pz=m,tm,tx,ty,z
    for j=1,8 do
     clientBuild=j==1 and "71140" or "71139"; indoors=j==2; instance=j==3
     z=pz+(j==4 and 25 or 0);side=j==5 and "Unknown" or s
     m=j==6 and 1415 or orig; ty=py+(j==7 and 8 or 0);tm=j==8 and 1415 or dst
     stable(q)
    end
    m,tm,tx,ty,z,side=orig,dst,px,py,pz,s
    ty=py+.35;stable(q);ty=py
    local hasWaypoint,getWaypoint=C_Map.HasUserWaypoint,C_Map.GetUserWaypoint
    C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil
    id,ready,native=7844,false,true
    objective={{type="monster",creatureID=4466,numRequired=30,finished=false},{type="monster",creatureID=4467,numRequired=15,finished=false}}
    stable(q)
    id,ready,native=0,false,false
    C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=hasWaypoint,getWaypoint
   end
  end
 end
end
print("Five exact Hinterlands pins, 19 earlier routes unchanged, zone and continent views and both factions; 100 scope comparisons")
