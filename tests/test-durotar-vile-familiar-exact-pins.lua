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

local examples={{3,-628.6,-4232.3,38.37368392944336,-291.1,-4268.2,60.07335662841797,false,1},{4,-627,-4226.8,38.21803283691406,-291.1,-4268.2,60.07335662841797,false,1},{5,-628.6,-4232.3,38.37368392944336,-264.2,-4262.5,61.93708038330078,false,1},{6,-627,-4226.8,38.21803283691406,-264.2,-4262.5,61.93708038330078,false,1},{7,-628.6,-4232.3,38.37368392944336,-240.5,-4404.5,67.45244598388672,false,1},{8,-627,-4226.8,38.21803283691406,-240.5,-4404.5,67.45244598388672,false,1},{9,-628.6,-4232.3,38.37368392944336,-236.5,-4285.1,63.485939025878906,false,1},{10,-627,-4226.8,38.21803283691406,-236.5,-4285.1,63.485939025878906,false,1},{11,-628.6,-4232.3,38.37368392944336,-215.6,-4348.4,64.42180633544922,false,1},{12,-627,-4226.8,38.21803283691406,-215.6,-4348.4,64.42180633544922,false,1},{13,-628.6,-4232.3,38.37368392944336,-215,-4406.4,63.627052307128906,false,1},{14,-627,-4226.8,38.21803283691406,-215,-4406.4,63.627052307128906,false,1},{17,-628.6,-4232.3,38.37368392944336,-207.7,-4316.5,64.14604949951172,false,1},{18,-627,-4226.8,38.21803283691406,-207.7,-4316.5,64.14604949951172,false,1},{19,-628.6,-4232.3,38.37368392944336,-199.5,-4373.6,67.20382690429688,false,1},{20,-627,-4226.8,38.21803283691406,-199.5,-4373.6,67.20382690429688,false,1},{39,-627.8,-4232.6,38.37368392944336,-274.2,-4375.7,57.53328323364258,false,1},{40,-626.1,-4226.5,38.21803283691406,-274.2,-4375.7,57.53328323364258,false,1},{41,-627.8,-4232.6,38.37368392944336,-267.7,-4374.2,59.48241424560547,false,1},{42,-626.1,-4226.5,38.21803283691406,-267.7,-4374.2,59.48241424560547,false,1},{43,-627.8,-4232.6,38.37368392944336,-250.3,-4374.4,63.633121490478516,false,1},{44,-626.1,-4226.5,38.21803283691406,-250.3,-4374.4,63.633121490478516,false,1},{45,-627.8,-4232.6,38.37368392944336,-238.1,-4390.6,67.81233978271484,false,1},{46,-626.1,-4226.5,38.21803283691406,-238.1,-4390.6,67.81233978271484,false,1},{47,-627.8,-4232.6,38.37368392944336,-227.3,-4279.4,65.2051010131836,false,1},{48,-626.1,-4226.5,38.21803283691406,-227.3,-4279.4,65.2051010131836,false,1},{49,-627.8,-4232.6,38.37368392944336,-226.2,-4341.3,64.51060485839844,false,1},{50,-626.1,-4226.5,38.21803283691406,-226.2,-4341.3,64.51060485839844,false,1},{51,-627.8,-4232.6,38.37368392944336,-219,-4424.9,63.35608673095703,false,1},{52,-626.1,-4226.5,38.21803283691406,-219,-4424.9,63.35608673095703,false,1},{53,-627.8,-4232.6,38.37368392944336,-218.9,-4415.6,63.42652893066406,false,1},{54,-626.1,-4226.5,38.21803283691406,-218.9,-4415.6,63.42652893066406,false,1},{55,-627.8,-4232.6,38.37368392944336,-209.8,-4325.9,65.82101440429688,false,1},{56,-626.1,-4226.5,38.21803283691406,-209.8,-4325.9,65.82101440429688,false,1},{57,-627.8,-4232.6,38.37368392944336,-209.4,-4371.6,64.80563354492188,false,1},{58,-626.1,-4226.5,38.21803283691406,-209.4,-4371.6,64.80563354492188,false,1}}


local expected={{[3]={391.29836827146,30,56},[4]={392.55086354335,24,42},[5]={420.65620304074,28,58},[6]={421.90870709944,30,52},[7]={483.29676289751,34,84},[8]={484.54928160087,30,68},[9]={445.50757253726,26,66},[10]={446.76008538275,26,56},[11]={455.42853731343,39,102},[12]={466.56315888633,32,60},[13]={478.50911840796,39,102},[14]={491.25561751969,36,72},[17]={463.38873631841,39,104},[18]={478.75498241065,26,60},[19]={481.24061293532,39,106},[20]={493.67575091219,26,48},[39]={414.57635726272,42,66},[40]={415.09589887265,36,62},[41]={422.73300136399,36,76},[42]={423.2525605475,30,60},[43]={438.1423920398,39,96},[44]={439.32023648782,30,62},[45]={455.99426865672,39,98},[46]={469.79194584078,32,74},[47]={437.57666069652,39,100},[48]={453.03627806314,30,66},[49]={444.17111243781,39,100},[50]={452.06910205249,26,46},[51]={485.10357014925,39,102},[52]={489.92202889178,26,70},[53]={481.80634427861,39,102},[54]={486.13204248483,30,76},[55]={460.09151044776,39,104},[56]={471.07927836957,26,52},[57]={473.28041393035,39,104},[58]={481.26275349143,26,50}},{[3]={365.93486965174,39,82},[4]={392.55086354335,24,42},[5]={407.66734328358,39,90},[6]={421.90870709944,30,52},[7]={457.92574726368,39,96},[8]={484.54928160087,30,68},[9]={410.39883781095,39,94},[10]={446.76008538275,26,56},[11]={455.42853731343,39,102},[12]={466.56315888633,32,60},[13]={478.50911840796,39,102},[14]={491.25561751969,36,72},[17]={463.38873631841,39,104},[18]={478.75498241065,26,60},[19]={481.24061293532,39,106},[20]={493.67575091219,26,48},[39]={401.63862288557,39,86},[40]={415.09589887265,36,62},[41]={406.3015960199,39,88},[42]={423.2525605475,30,60},[43]={438.1423920398,39,96},[44]={439.32023648782,30,62},[45]={455.99426865672,39,98},[46]={469.79194584078,32,74},[47]={437.57666069652,39,100},[48]={453.03627806314,30,66},[49]={444.17111243781,39,100},[50]={452.06910205249,26,46},[51]={485.10357014925,39,102},[52]={489.92202889178,26,70},[53]={481.80634427861,39,102},[54]={486.13204248483,30,76},[55]={460.09151044776,39,104},[56]={471.07927836957,26,52},[57]={473.28041393035,39,104},[58]={481.26275349143,26,50}}}
local changed={[3]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true,[9]=true,[10]=true,[12]=true,[14]=true,[18]=true,[20]=true,[39]=true,[40]=true,[41]=true,[42]=true,[44]=true,[46]=true,[48]=true,[50]=true,[52]=true,[54]=true,[56]=true,[58]=true}

local changedPins={[4]=true,[6]=true,[8]=true,[10]=true,[12]=true,[14]=true,[18]=true,[20]=true,[40]=true,[42]=true,[44]=true,[46]=true,[48]=true,[50]=true,[52]=true,[54]=true,[56]=true,[58]=true}
id,m,world,tm,mapShown=792,1411,1,1411,1411
local db=AT.NQTDB
local function reset() AT.CancelQuestWalking();t=t+40;update();local p=AT.snapshot and AT.snapshot.path;local m,w=painted();return p and p.yards,m,w,AT.worldStatus end
for _,modeIndex in ipairs({2,1}) do
 if modeIndex==2 then
  C_Map.HasUserWaypoint=function()return true end
  C_Map.GetUserWaypoint=function()return {uiMapID=1411,position=onMap(1411,tx,ty)} end
 else
  C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil
 end
 for _,row in ipairs(examples) do
  local num,a,b,c,d,e,f,turn,idx=unpack(row)
  x,y,z,tx,ty=a,b,c,d,e
  ready=turn;side="Horde"
  objective={{type="monster",creatureID=3101,numRequired=12,finished=turn}}
  for _,poi in ipairs(turn and {true,false} or {true}) do
   native=poi
   if modeIndex==2 then assert(AT.GetWalkingNavigationID()==-1,"native pin must own navigation") end
   local Y,M,W,status=reset();local E=assert(expected[modeIndex][num]);local goal=AT.snapshot and AT.snapshot.selected;local nx,ny=norm(1411,d,e)
   assert(Y and M>0 and W>0 and math.abs(Y-E[1])<.01 and M==E[2] and W==E[3] and status=="routed" and goal.map==1411 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7,modeIndex==2 and "signed Valley of Trials native pin must route in both maps" or "signed Valley of Trials objective must route in both maps")
   if (modeIndex==2 and changedPins[num] or modeIndex==1 and changed[num]) then
    local q=assert(db.HordeNativeSurveyLegs[1411])
    for j=1,6 do
     side=j==1 and "Unknown" or j==5 and "Alliance" or "Horde"; clientBuild=j==2 and "71140" or "71139"; indoors=j==3;instance=j==4
     z=c+(j==6 and 25 or 0)
     local old={}; for n=1,24 do old[n]=table.remove(q.legs) end
     local y1,m1,w1,s1=reset()
     for n=24,1,-1 do table.insert(q.legs,old[n]) end
     local y2,m2,w2,s2=reset();assert(y1==y2 and m1==m2 and w1==w2 and s1==s2,"survey leaks wrong floor, side, build or world state")
    end
    side="Horde";clientBuild="71139";indoors=false;instance=false;z=c
    if modeIndex==2 then
     tx,ty=d,e+8
     local old={};for n=1,24 do old[n]=table.remove(q.legs) end
     local y1,m1,w1,s1=reset()
     for n=24,1,-1 do table.insert(q.legs,old[n]) end
     local y2,m2,w2,s2=reset();assert(y1==y2 and m1==m2 and w1==w2 and s1==s2,"unsurveyed native pin changed")
     tx,ty=d,e
    end
    reset()
   end
  end
 end
end
