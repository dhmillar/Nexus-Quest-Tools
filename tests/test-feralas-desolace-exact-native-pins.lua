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


local cases={{1,1444,-2762.8,2620.1,70.07494354248047,1443,-2114.7,2608.5},{2,1443,-2114.7,2608.5,60.95696258544922,1444,-2762.8,2620.1},{3,1444,-2929.2,2512.7,31.786823272705078,1443,-2151.4,2144.7},{4,1443,-2151.4,2144.7,66.8567123413086,1444,-2929.2,2512.7},{5,1444,-2934.4,2661.5,60.4839973449707,1443,-2151.4,2144.7},{6,1443,-2151.4,2144.7,66.8567123413086,1444,-2934.4,2661.5},{15,1444,-3010.4,2779.1,52.577266693115234,1443,-1877.3,3020.7},{16,1443,-1877.3,3020.7,20.466157913208008,1444,-3010.4,2779.1},{17,1444,-3014,2720.6,53.53799819946289,1443,-1877.3,3020.7},{18,1443,-1877.3,3020.7,20.466157913208008,1444,-3014,2720.6},{19,1444,-3034,2765,57.16695022583008,1443,-1873.6,3024.6},{20,1443,-1873.6,3024.6,19.52877426147461,1444,-3034,2765},{21,1444,-3034.6,2764,56.86695098876953,1443,-1873.6,3024.6},{22,1443,-1873.6,3024.6,19.52877426147461,1444,-3034.6,2764},{23,1444,-3036.6,2687.9,61.139427185058594,1443,-1914.6,2280.9},{24,1443,-1914.6,2280.9,59.57482147216797,1444,-3036.6,2687.9}}


local expected={["1:Alliance:1444"]={1369.8706440416,32,120},["1:Alliance:1443"]={1369.8706440416,32,146},["2:Alliance:1443"]={1369.8706440416,50,126},["2:Alliance:1444"]={1369.8706440416,50,100},["3:Alliance:1444"]={1147.8287283582,41,144},["3:Alliance:1443"]={1147.8287283582,41,146},["4:Alliance:1443"]={1147.8287283582,39,146},["4:Alliance:1444"]={1147.8287283582,39,144},["5:Alliance:1444"]={1305.0844740554,30,116},["5:Alliance:1443"]={1305.0844740554,30,116},["6:Alliance:1443"]={1275.7576437811,39,146},["6:Alliance:1444"]={1275.7576437811,39,172},["15:Alliance:1444"]={2012.8560875622,47,210},["15:Alliance:1443"]={2012.8560875622,47,270},["16:Alliance:1443"]={2012.8560875622,39,270},["16:Alliance:1444"]={2012.8560875622,39,210},["17:Alliance:1444"]={1949.1744955224,43,194},["17:Alliance:1443"]={1949.1744955224,43,270},["18:Alliance:1443"]={1949.1744955224,39,270},["18:Alliance:1444"]={1949.1744955224,39,194},["19:Alliance:1444"]={2006.8273671642,47,206},["19:Alliance:1443"]={2006.8273671642,47,270},["20:Alliance:1443"]={2006.8273671642,39,270},["20:Alliance:1444"]={2006.8273671642,39,206},["21:Alliance:1444"]={2006.8273671642,47,206},["21:Alliance:1443"]={2006.8273671642,47,270},["22:Alliance:1443"]={2006.8273671642,39,270},["22:Alliance:1444"]={2006.8273671642,39,206},["23:Alliance:1444"]={1515.6950766169,39,188},["23:Alliance:1443"]={1515.6950766169,39,182},["24:Alliance:1443"]={1515.6950766169,61,182},["24:Alliance:1444"]={1515.6950766169,61,188},["1:Horde:1444"]={1369.8706440416,32,120},["1:Horde:1443"]={1369.8706440416,32,146},["2:Horde:1443"]={1369.8706440416,50,126},["2:Horde:1444"]={1369.8706440416,50,100},["3:Horde:1444"]={1147.8287283582,41,144},["3:Horde:1443"]={1147.8287283582,41,146},["4:Horde:1443"]={1147.8287283582,39,146},["4:Horde:1444"]={1147.8287283582,39,144},["5:Horde:1444"]={1305.0844740554,30,116},["5:Horde:1443"]={1305.0844740554,30,116},["6:Horde:1443"]={1275.7576437811,39,146},["6:Horde:1444"]={1275.7576437811,39,172},["15:Horde:1444"]={2012.8560875622,47,210},["15:Horde:1443"]={2012.8560875622,47,270},["16:Horde:1443"]={2012.8560875622,39,270},["16:Horde:1444"]={2012.8560875622,39,210},["17:Horde:1444"]={1949.1744955224,43,194},["17:Horde:1443"]={1949.1744955224,43,270},["18:Horde:1443"]={1949.1744955224,39,270},["18:Horde:1444"]={1949.1744955224,39,194},["19:Horde:1444"]={2006.8273671642,47,206},["19:Horde:1443"]={2006.8273671642,47,270},["20:Horde:1443"]={2006.8273671642,39,270},["20:Horde:1444"]={2006.8273671642,39,206},["21:Horde:1444"]={2006.8273671642,47,206},["21:Horde:1443"]={2006.8273671642,47,270},["22:Horde:1443"]={2006.8273671642,39,270},["22:Horde:1444"]={2006.8273671642,39,206},["23:Horde:1444"]={1515.6950766169,39,188},["23:Horde:1443"]={1515.6950766169,39,182},["24:Horde:1443"]={1515.6950766169,61,182},["24:Horde:1444"]={1515.6950766169,61,188}}

id,world=0,1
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
    if (row[1]==1 or row[1]==2 or row[1]==5) and leg.maps[1]==row[2] and leg.maps[2]==row[6] and p[4]==row[3]
       and p[5]==row[4] and g[4]==row[7] and g[5]==row[8] then saved[#saved+1]={i,table.remove(q.legs,i)};break end
   end
  end
 end
 local fromFeralas=q==AT.NQTDB.NativeSurveyLegs[1444] or q==AT.NQTDB.HordeNativeSurveyLegs[1444]
 assert(#saved==(fromFeralas and 2 or 1),"exact seam scope missing")
 local e,f,g,h=sample()
 for i=#saved,1,-1 do table.insert(q.legs,saved[i][1],saved[i][2]) end
 assert(a==e and b==f and c==g and d==h,"cross-chart survey may not claim an unverified pin or chart")
end
for _,s in ipairs({"Alliance","Horde"})do
 side=s
 for _,row in ipairs(cases)do
  local i; i,m,x,y,z,tm,tx,ty=unpack(row)
  for _,region in ipairs({m,tm})do
   mapShown=region
   assert(AT.GetWalkingNavigationID()==-1)
   local D,M,W,S,goal=sample()
   local nx,ny=norm(tm,tx,ty)
   local E=expected[i..":"..s..":"..region]
   assert(S=="routed" and D and math.abs(D-E[1])<.01 and M>0 and W>0 and M==E[2] and W==E[3] and goal and goal.map==tm and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7,"Feralas-Desolace exact native waypoint must draw both maps: "..i..":"..s..":"..region)
   if region==m and (i==1 or i==2 or i==5) then
    local db=AT.NQTDB; local q=(s=="Alliance" and db.NativeSurveyLegs or db.HordeNativeSurveyLegs)[m]
    local orig,dst,px,py,pz=m,tm,tx,ty,z
    for j=1,8 do
     clientBuild=j==1 and "71140" or "71139"; indoors=j==2; instance=j==3
     z=pz+(j==4 and 25 or 0);side=j==5 and "Unknown" or s
     m=j==6 and 1414 or orig; ty=py+(j==7 and 8 or 0);tm=j==8 and orig or dst
     stable(q)
    end
    m,tm,tx,ty,z,side=orig,dst,px,py,pz,s
    ty=py+.35;stable(q);ty=py
    local hasWaypoint,getWaypoint=C_Map.HasUserWaypoint,C_Map.GetUserWaypoint
    C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil
    id,ready,native=96010,true,true
    objective={{type="item",numRequired=1,finished=true}}
    stable(q)
    id,ready,native=0,false,false
    C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=hasWaypoint,getWaypoint
   end
  end
 end
end
print("Three exact Feralas-Desolace pins, thirteen earlier routes unchanged, both views and factions, 60 scope comparisons")

-- Fragments of the Pylons: the same signed traces are selected only with the
-- exact live, unfinished Gelkis Shard objective. Pin behavior is unchanged.
local pin=false
C_Map.HasUserWaypoint=function()return pin end
C_Map.GetUserWaypoint=function()if pin then return {uiMapID=tm,position=onMap(tm,tx,ty)}end end
C_Map.SetUserWaypoint=function()error("unexpected pin write")end
C_Map.ClearUserWaypoint=C_Map.SetUserWaypoint
local nav=AT.GetWalkingNavigationID
local capture=os.getenv("NQT_CAPTURE_GELKIS")
local denied={"other","closed","contradict","wrongkind","floor","build","inside","instance","shift","unknown-source","unknown-held","secret-objective","duplicate"}
for _,faction in ipairs({"Horde","Alliance"}) do
    for i,row in ipairs({
        {1444,-2762.8,2620.1,70.07494354248047,1443,-2114.7,2608.5,1369.8706440416,32,120,146,1394710059},
        {1443,-2151.4,2144.7,66.8567123413086,1443,-2114.7,2608.5,616.59880204944,26,82,82,177637324},
        {1443,-1914.6,2280.9,59.57482147216797,1443,-2114.7,2608.5,476.00818831076,42,94,94,2118111018},
    }) do
        local function observe(mode, view)
            side=faction;m,x,y,z,tm,tx,ty=unpack(row);mapShown=view
            id=mode=="other" and 96018 or 96010;pin=mode=="pin";native=true;ready=mode=="ready"
            clientBuild=mode=="build" and "71037" or "71139"
            indoors=mode=="inside";instance=mode=="instance";onQuest=mode~="unknown-held"
            if mode=="floor" then z=z+12 end
            if mode=="shift" then ty=ty+1 end
            local function shard()
                return {type=mode=="wrongkind" and "object" or "item",itemID=mode=="contradict" and 255656 or 255657,
                    objectiveID=471807,numRequired=1,finished=mode=="closed" or ready}
            end
            objective={{type="item",itemID=255656,objectiveID=471806,numRequired=1,finished=true},shard()}
            if mode=="duplicate" then objective[3]=shard() end
            local defaultSecret=issecretvalue
            if mode=="secret-objective" then issecretvalue=function(v)return rawequal(v,objective[2]) end end
            AT.GetWalkingNavigationID=mode=="unknown-source" and function()return id,"unverified" end or nav
            AT.GetFocusedQuestRouteTargets(m)
            AT.CancelQuestWalking();t=t+40;local runs=update()
            local p=AT.snapshot and AT.snapshot.path
            local a,b=painted();local h=7
            for _,w in ipairs(p and p.waypoints or {}) do
                h=(h*31+w.map*97+math.floor(w.x*1e10)*3+math.floor(w.y*1e10)*11)%2147483647
            end
            issecretvalue,AT.GetWalkingNavigationID=defaultSecret,nav
            if capture then print("GELKIS",faction,i,mode,view,AT.worldStatus,p and p.yards or 0,a,b,runs,h) end
            if capture~="baseline" and (mode=="active" or mode=="pin") then
                local expectedWorld=view==row[1] and row[10] or row[11]
                assert(AT.worldStatus=="routed" and p and math.abs(p.yards-row[8])<.01
                    and a==row[9] and b==expectedWorld and h==row[12],
                    "exact active Gelkis objective must match its surveyed pin on both map surfaces: "..faction..":"..i..":"..mode)
            elseif capture~="baseline" and mode~="ready" then
                assert(not p or h~=row[12],"nonmatching quest state must not use the Gelkis shard path: "..mode)
            end
        end
        observe("active",row[1])
        observe("pin",row[1])
        if row[1]~=row[5] then observe("active",row[5]);observe("pin",row[5]) end
        observe("ready",row[1])
        for _,mode in ipairs(denied) do observe(mode,row[1]) end
    end
end
print("Three exact native 71139 Gelkis Shard approaches on both maps and factions; existing pins and nonmatching scopes preserved")
