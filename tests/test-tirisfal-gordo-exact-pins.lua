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

local examples={{1,2119.7,875.9,33.20616149902344,2122.6,832.8,32.28349685668945,false,1},{2,2176.4,1090.1,32.51485824584961,2122.6,832.8,32.28349685668945,false,1},{3,2195.6,1188.1,31.376901626586914,2122.6,832.8,32.28349685668945,false,1},{4,2122.6,832.8,32.28349685668945,2399.0310932922475,382.1826985717448,33.98927307128906,true,0},{5,2119.7,875.9,33.20616149902344,2134.1,776.2,34.08091735839844,false,1},{6,2176.4,1090.1,32.51485824584961,2134.1,776.2,34.08091735839844,false,1},{7,2195.6,1188.1,31.376901626586914,2134.1,776.2,34.08091735839844,false,1},{8,2134.1,776.2,34.08091735839844,2399.0310932922475,382.1826985717448,33.98927307128906,true,0},{9,2119.7,875.9,33.20616149902344,2136.6,909.9,33.33335494995117,false,1},{10,2176.4,1090.1,32.51485824584961,2136.6,909.9,33.33335494995117,false,1},{11,2195.6,1188.1,31.376901626586914,2136.6,909.9,33.33335494995117,false,1},{12,2136.6,909.9,33.33335494995117,2399.0310932922475,382.1826985717448,33.98927307128906,true,0},{13,2119.7,875.9,33.20616149902344,2176.3,706.4,34.91899490356445,false,1},{14,2176.4,1090.1,32.51485824584961,2176.3,706.4,34.91899490356445,false,1},{15,2195.6,1188.1,31.376901626586914,2176.3,706.4,34.91899490356445,false,1},{16,2176.3,706.4,34.91899490356445,2399.0310932922475,382.1826985717448,33.98927307128906,true,0},{21,2119.7,875.9,33.20616149902344,2216.4,619,24.74972915649414,false,1},{22,2176.4,1090.1,32.51485824584961,2216.4,619,24.74972915649414,false,1},{23,2195.6,1188.1,31.376901626586914,2216.4,619,24.74972915649414,false,1},{24,2216.4,619,24.74972915649414,2399.0310932922475,382.1826985717448,33.98927307128906,true,0},{25,2040.7,810.5,35.5887336730957,2025.5,879.4,34.315853118896484,false,1},{27,2025.5,879.4,34.315853118896484,2399.0310932922475,382.1826985717448,33.98927307128906,true,0},{28,2040.7,810.5,35.5887336730957,2321.6,604.4,32.778404235839844,false,1},{30,2321.6,604.4,32.778404235839844,2399.0310932922475,382.1826985717448,33.98927307128906,true,0},{31,2040.7,810.5,35.5887336730957,2335.4,680.3,37.2240104675293,false,1},{33,2335.4,680.3,37.2240104675293,2399.0310932922475,382.1826985717448,33.98927307128906,true,0}}

local expected={["1:Horde:1"]={47.761194029851,13,12,true,"routed"},["1:Horde:2"]={277.80694925373,39,64,true,"routed"},["1:Horde:3"]={387.8839880597,39,90,true,"routed"},["1:Horde:4"]={0,0,0,nil,"turnin_missing"},["1:Horde:5"]={110.07703880597,27,26,true,"routed"},["1:Horde:6"]={326.93389054726,39,78,true,"routed"},["1:Horde:7"]={437.01092935323,39,104,true,"routed"},["1:Horde:8"]={0,0,0,nil,"turnin_missing"},["1:Horde:9"]={202.86793233831,41,46,false,"routed"},["1:Horde:10"]={395.27845572139,39,96,false,"routed"},["1:Horde:11"]={498.76104278607,39,122,false,"routed"},["1:Horde:12"]={0,0,0,nil,"provider_missing"},["1:Horde:13"]={202.86793233831,41,46,true,"routed"},["1:Horde:14"]={395.27845572139,39,96,true,"routed"},["1:Horde:15"]={498.76104278607,39,122,true,"routed"},["1:Horde:16"]={0,0,0,nil,"turnin_missing"},["1:Horde:21"]={202.86793233831,41,46,false,"routed"},["1:Horde:22"]={395.27845572139,39,96,false,"routed"},["1:Horde:23"]={498.76104278607,39,122,false,"routed"},["1:Horde:24"]={0,0,0,nil,"provider_missing"},["1:Horde:25"]={78.23624278607,19,18,true,"routed"},["1:Horde:27"]={0,0,0,nil,"turnin_missing"},["1:Horde:28"]={364.33483781095,39,70,true,"routed"},["1:Horde:30"]={0,0,0,nil,"turnin_missing"},["1:Horde:31"]={347.28297711443,39,74,true,"routed"},["1:Horde:33"]={0,0,0,nil,"turnin_missing"},["2:Horde:1"]={47.761194029851,13,12,true,"routed"},["2:Horde:2"]={277.80694925373,39,64,true,"routed"},["2:Horde:3"]={387.8839880597,39,90,true,"routed"},["2:Horde:4"]={561.17404975124,39,112,true,"routed"},["2:Horde:5"]={110.07703880597,27,26,true,"routed"},["2:Horde:6"]={326.93389054726,39,78,true,"routed"},["2:Horde:7"]={437.01092935323,39,104,true,"routed"},["2:Horde:8"]={498.85820497512,39,98,true,"routed"},["2:Horde:9"]={30.475048756219,7,6,true,"routed"},["2:Horde:10"]={183.65030845771,39,42,true,"routed"},["2:Horde:11"]={293.72734726368,39,68,true,"routed"},["2:Horde:12"]={636.48919755592,26,74,true,"routed"},["2:Horde:13"]={202.86793233831,41,46,true,"routed"},["2:Horde:14"]={395.27845572139,39,96,true,"routed"},["2:Horde:15"]={498.76104278607,39,122,true,"routed"},["2:Horde:16"]={424.7192039801,43,86,true,"routed"},["2:Horde:21"]={326.09263461764,16,46,true,"routed"},["2:Horde:22"]={522.51550880736,12,44,true,"routed"},["2:Horde:23"]={618.63435015575,12,42,true,"routed"},["2:Horde:24"]={320.06509542775,12,36,true,"routed"},["2:Horde:25"]={78.23624278607,19,18,true,"routed"},["2:Horde:27"]={657.82790049751,41,128,true,"routed"},["2:Horde:28"]={364.33483781095,39,70,true,"routed"},["2:Horde:30"]={247.8976318408,39,54,true,"routed"},["2:Horde:31"]={347.28297711443,39,74,true,"routed"},["2:Horde:33"]={320.90517014925,39,74,true,"routed"}}
local changed={[12]=true,[21]=true,[22]=true,[23]=true,[24]=true}

id,m,world,tm,mapShown=5481,1420,0,1420,1420
local function sample()
 AT.CancelQuestWalking();t=t+40;update()
 local p=AT.snapshot and AT.snapshot.path
 local a,b=painted()
 return p and p.yards,a,b,AT.worldStatus,AT.snapshot and AT.snapshot.selected
end
local function stable(q,check)
 local A,B,C,D=sample()
 local tail={}
 for _=1,5 do table.insert(tail,table.remove(q.legs)) end
 local a,b,c,d=sample()
 for j=5,1,-1 do table.insert(q.legs,tail[j]) end
 assert(A==a and B==b and C==c and D==d,check)
end
for _,mode in ipairs({2,1}) do
 if mode==2 then
  C_Map.HasUserWaypoint=function() return true end
  C_Map.GetUserWaypoint=function() return {uiMapID=1420,position=onMap(1420,tx,ty)} end
 else C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil end
 for _,s in ipairs({"Horde"}) do
  side=s
  for _,row in ipairs(examples) do
   local n,a,b,c,d,e,f,turn,idx=unpack(row)
   x,y,z,tx,ty=a,b,c,d,e; ready=turn
   objective={{type="item",numRequired=3,finished=turn}}
   for _,poi in ipairs(turn and {true,false} or {true}) do
    native=poi
    if mode==2 then assert(AT.GetWalkingNavigationID()==-1) end
    local Y,M,W,st,goal=sample()
    local nx,ny=norm(1420,d,e)
    local E=assert(expected[mode..":"..s..":"..n])
    if E[1]==0 then assert(not Y and M==0 and W==0 and st==E[5],"previous quest outcome changed") else assert(Y and M>0 and W>0 and math.abs(Y-E[1])<.01 and M==E[2] and W==E[3] and st=="routed" and goal and ((goal.map==1420 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7)==E[4]), "Gordo exact native pin or unchanged quest must route in both maps: "..mode..":"..s..":"..n) end
    if mode==2 and poi and changed[n] then
     local list=s=="Alliance" and AT.NQTDB.NativeSurveyLegs or AT.NQTDB.HordeNativeSurveyLegs
     local q=assert(list[1420])
     for i=1,8 do
      clientBuild=i==1 and "71140" or "71139"; indoors=i==2; instance=i==3; z=c+(i==4 and 25 or 0); m=i==5 and 1415 or 1420; ty=e+(i==6 and 8 or 0); side=i==7 and "Unknown" or i==8 and "Alliance" or s
      stable(q,"Gordo pins changed unsupported build/chart/floor/nearby pin/invalid faction")
     end
     clientBuild="71139";indoors=false;instance=false;z=c;m=1420;ty=e;side=s
    end
   end
  end
 end
end
print("Gordo: five exact Horde waypoint paths and two verified hand-ins, 40 scope controls")
