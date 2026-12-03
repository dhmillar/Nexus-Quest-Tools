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

local examples={{1,-1333.7,1704.2,89.9021987915039,-2022.2,1175.9,100.3980941772461,false,1},{2,-1333.1760014343117,1703.5277743164065,89.9021987915039,-2022.2,1175.9,100.3980941772461,false,1},{3,-2022.2,1175.9,100.3980941772461,-1333.1760014343117,1703.5277743164065,89.9021987915039,true,0},{4,-1333.7,1704.2,89.9021987915039,-1999.9,1145.1,105.39451599121094,false,1},{5,-1333.1760014343117,1703.5277743164065,89.9021987915039,-1999.9,1145.1,105.39451599121094,false,1},{6,-1999.9,1145.1,105.39451599121094,-1333.1760014343117,1703.5277743164065,89.9021987915039,true,0},{13,-1333.7,1704.2,89.9021987915039,-1096.1,1191.1,89.73970031738281,false,1},{14,-1333.1760014343117,1703.5277743164065,89.9021987915039,-1096.1,1191.1,89.73970031738281,false,1},{15,-1096.1,1191.1,89.73970031738281,-1333.1760014343117,1703.5277743164065,89.9021987915039,true,0}}

local expected={["1:Horde:1"]={1200.760156611,30,146},["1:Horde:2"]={1197.5722033403,34,148},["1:Horde:3"]={1197.5722238428,24,106},["1:Horde:4"]={1202.4074867624,34,118},["1:Horde:5"]={1199.2195393495,30,118},["1:Horde:6"]={1199.2195481363,16,94},["1:Horde:13"]={935.28660640501,28,96},["1:Horde:14"]={932.09866192112,24,100},["1:Horde:15"]={932.09865606322,22,110},["2:Horde:1"]={1200.760156611,30,146},["2:Horde:2"]={1197.5722033403,34,148},["2:Horde:3"]={1197.5722238428,24,106},["2:Horde:4"]={1202.4074867624,34,118},["2:Horde:5"]={1199.2195393495,30,118},["2:Horde:6"]={1199.2195481363,16,94},["2:Horde:13"]={935.28660640501,28,96},["2:Horde:14"]={932.09866192112,24,100},["2:Horde:15"]={932.09865606322,22,110}}

id,m,world,tm,mapShown=93225,1443,1,1443,1443
local function sample()
 AT.CancelQuestWalking();t=t+40;update()
 local p=AT.snapshot and AT.snapshot.path
 local a,b=painted()
 return p and p.yards,a,b,AT.worldStatus,AT.snapshot and AT.snapshot.selected
end
local function stable(q,check)
 local A,B,C,D=sample()
 local tail={}
 for _=1,9 do table.insert(tail,table.remove(q.legs)) end
 local a,b,c,d=sample()
 for j=9,1,-1 do table.insert(q.legs,tail[j]) end
 assert(A==a and B==b and C==c and D==d,check)
end
for _,mode in ipairs({2,1}) do
 if mode==2 then
  C_Map.HasUserWaypoint=function() return true end
  C_Map.GetUserWaypoint=function() return {uiMapID=1443,position=onMap(1443,tx,ty)} end
 else C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil end
 for _,s in ipairs({"Horde"}) do
  side=s
  for _,row in ipairs(examples) do
   local n,a,b,c,d,e,f,turn=unpack(row)
   x,y,z,tx,ty=a,b,c,d,e; ready=turn
   objective={{type="item",numRequired=5,finished=turn}}
   for _,poi in ipairs(turn and {true,false} or {true}) do
    native=poi
    if mode==2 then assert(AT.GetWalkingNavigationID()==-1) end
    local Y,M,W,st,goal=sample()
    local nx,ny=norm(1443,d,e)
    local E=assert(expected[mode..":"..s..":"..n])
    assert(Y and M>0 and W>0 and math.abs(Y-E[1])<.01 and M==E[2] and W==E[3] and st=="routed" and goal and goal.map==1443 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7, "Centaur Totems exact native pin or unchanged quest must route in both maps: "..mode..":"..s..":"..n)
    if mode==2 and poi and (true) then
     local list=s=="Alliance" and AT.NQTDB.NativeSurveyLegs or AT.NQTDB.HordeNativeSurveyLegs
     local q=assert(list[1443])
     for i=1,8 do
      clientBuild=i==1 and "71140" or "71139"; indoors=i==2; instance=i==3; z=c+(i==4 and 25 or 0); m=i==5 and 1414 or 1443; ty=e+(i==6 and 8 or 0); side=i==7 and "Unknown" or i==8 and "Alliance" or s
      stable(q,"Centaur Totems pins changed unsupported build/chart/floor/nearby pin/invalid faction")
     end
     clientBuild="71139";indoors=false;instance=false;z=c;m=1443;ty=e;side=s
    end
   end
  end
 end
end
print("Centaur Totems: nine exact Horde native routes and three new objective routes, existing quest winners unchanged, 72 native scope comparisons")

do
 m,world,tm,mapShown=1443,1,1443,1443
 C_QuestLog.GetQuestsOnMap=function(map)
  if ready and native and map==tm then local a,b=norm(tm,tx,ty);return {{questID=id,uiMapID=tm,inProgress=false,isQuestStart=false,x=a,y=b}} end
  return {}
 end
 local pin=false
 C_Map.HasUserWaypoint=function()return pin end
 C_Map.GetUserWaypoint=function()if pin then return {uiMapID=tm,position=onMap(tm,tx,ty)}end end
 local function noWrite()error("unexpected native map pin write")end
 C_Map.SetUserWaypoint,C_Map.ClearUserWaypoint=noWrite,noWrite
 local distances={{527.15778949909,34,56,29},{262.30194620508,68,76,39}}
 local tested=0
 for _,s in ipairs({"Horde","Alliance"}) do
  for i,row in ipairs({{-2114.7,2608.5,60.95696,-1877.3,3020.7},{-1703.8,3107.6,32.9319,-1873.6,3024.6}}) do
   local ordered
   for _,mode in ipairs({"ready","active","pin","static","shift","floor","indoors","instance","build","other"}) do
    side=s;x,y,z,tx,ty=unpack(row)
    id=mode=="other" and 7065 or 7064;pin=mode=="pin";native=mode~="static";ready=mode~="active";indoors=mode=="indoors";instance=mode=="instance";clientBuild=mode=="build" and "71037" or "71139"
    if mode=="shift" then tx=tx+1 end
    if mode=="floor" then z=z+12 end
    objective={{type="monster",creatureID=12201,objectiveID=383875,numRequired=1,finished=ready}}
    AT.CancelQuestWalking();t=t+40;local runs=update()
    local route=AT.snapshot;local p=route and route.path
    local a,b=painted();local nav,source=AT.GetWalkingNavigationID()
    local success=(s=="Horde" and (mode=="ready" or mode=="pin")) or (s=="Alliance" and i==1 and mode=="pin")
    if success then
     local v=distances[i]
     assert(AT.worldStatus=="routed" and p and math.abs(p.yards-v[1])<.00001 and a==v[2] and b==v[3]
      and runs==0 and nav==(pin and -1 or 7064) and source==(pin and "waypoint" or "turn-in"),
      "signed Selendra replay "..s..i..mode..tostring(AT.worldStatus))
     local nx,ny=norm(tm,tx,ty)
     assert(route.selected.map==tm and math.abs(route.selected.x-nx)+math.abs(route.selected.y-ny)<1e-9)
     if s=="Horde" then
      assert(#p.waypoints==v[4])
      if mode=="ready" then ordered=p.waypoints else
       for j,w in ipairs(p.waypoints)do
        local r=ordered[j]
        assert(w.map==r.map and w.x==r.x and w.y==r.y,"ready hand-in must use unchanged ordered pin geometry")
       end
      end
     end
    else
     local status=(indoors or instance) and "interior" or s=="Alliance" and i==2 and "hostile_settlement" or "provider_missing"
     assert(AT.worldStatus==status and not p and a==0 and b==0 and runs==0,"unchanged Selendra control "..s..i..mode..tostring(AT.worldStatus))
    end
    tested=tested+1
   end
  end
 end
 assert(tested==40)
 print("PASS two exact Horde Selendra hand-ins and 38 unchanged controls")
end
