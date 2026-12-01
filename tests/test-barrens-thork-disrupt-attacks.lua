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

local examples={{28,-471.5,-2600.3,103.85137939453125,-222.1,-2996.3,91.66666412353516,false,1},{30,-471.5,-2600.3,103.85137939453125,-207.1,-3001.3,91.66666412353516,false,1},{32,-471.5,-2600.3,103.85137939453125,-193.2,-2983.2,92.25923156738281,false,1},{34,-471.5,-2600.3,103.85137939453125,-172.5,-3003,91.86517333984375,false,1},{36,-471.5,-2600.3,103.85137939453125,-167.6,-2998.9,92.01819610595703,false,1},{38,-471.5,-2600.3,103.85137939453125,-165.8,-2991.9,92.36842346191406,false,1},{40,-471.5,-2600.3,103.85137939453125,-158.9,-2988.5,92.51712799072266,false,1},{42,-471.5,-2600.3,103.85137939453125,-49.6,-2879.1,91.66666412353516,false,1},{44,-471.5,-2600.3,103.85137939453125,-230.7,-3003.4,91.66666412353516,false,2},{46,-471.5,-2600.3,103.85137939453125,-228.9,-3016.9,91.66666412353516,false,2},{48,-471.5,-2600.3,103.85137939453125,-189.3,-2975,92.76163482666016,false,2},{50,-471.5,-2600.3,103.85137939453125,-163.2,-2993.9,92.13481140136719,false,2},{52,-471.5,-2600.3,103.85137939453125,-148,-2982.7,92.4377670288086,false,2},{54,-471.5,-2600.3,103.85137939453125,-126.9,-2970.1,91.66666412353516,false,2},{56,-471.5,-2600.3,103.85137939453125,-77.4,-2916.8,93.38809204101562,false,2},{60,-471.5,-2600.3,103.85137939453125,-127.3,-2939.2,91.66666412353516,false,3},{62,-471.5,-2600.3,103.85137939453125,-121.8,-2967.9,91.66666412353516,false,3},{64,-471.5,-2600.3,103.85137939453125,-52.4,-3367.8,91.66825866699219,false,1},{66,-471.5,-2600.3,103.85137939453125,-44.5,-3397.8,91.74560546875,false,1},{68,-471.5,-2600.3,103.85137939453125,-42.3,-3390.5,91.76460266113281,false,1},{70,-471.5,-2600.3,103.85137939453125,-37.4,-3354.3,91.70449829101562,false,1},{72,-471.5,-2600.3,103.85137939453125,-33.7,-3259.3,91.69396209716797,false,1},{74,-471.5,-2600.3,103.85137939453125,-30.5,-3307.7,93.51886749267578,false,1},{76,-471.5,-2600.3,103.85137939453125,-13.9,-3323.2,95.34877014160156,false,1},{78,-471.5,-2600.3,103.85137939453125,7.2,-3358.7,93.02022552490234,false,1},{80,-471.5,-2600.3,103.85137939453125,-107.8,-3361.6,93.83050537109375,false,2},{84,-471.5,-2600.3,103.85137939453125,-22.9,-3145.1,94.5311050415039,false,2},{86,-471.5,-2600.3,103.85137939453125,-22.6,-3300.8,93.71989440917969,false,2},{88,-471.5,-2600.3,103.85137939453125,-17.5,-3154.4,94.2825698852539,false,2},{90,-471.5,-2600.3,103.85137939453125,-14.5,-3328.3,95.3912353515625,false,2},{94,-471.5,-2600.3,103.85137939453125,30.3,-3363.8,100.68104553222656,false,2},{96,-471.5,-2600.3,103.85137939453125,-198.5,-3352,91.69027709960938,false,3}}

id,m,world,tm,mapShown=871,1413,1,1413,1413
for _,s in ipairs({"Alliance","Horde"}) do side=s
for _,row in ipairs(examples) do
 local num,a,b,c,d,e,f,turn,idx=unpack(row);id=num<=62 and 871 or 872
 x,y,z,tx,ty=a,b,c,d,e
 ready=turn
 for _,poi in ipairs(turn and {true,false} or {true}) do
   native=poi
   if id==871 then objective={{type="monster",creatureID=3267,objectiveID=381072,numRequired=8,finished=idx~=1},{type="monster",creatureID=3268,objectiveID=381073,numRequired=8,finished=idx~=2},{type="monster",creatureID=3265,objectiveID=381074,numRequired=3,finished=idx~=3}} else objective={{type="monster",creatureID=3269,objectiveID=380876,numRequired=8,finished=idx~=1},{type="monster",creatureID=3266,objectiveID=380877,numRequired=8,finished=idx~=2},{type="item",itemID=5063,objectiveID=380878,numRequired=1,finished=idx~=3}} end
   AT.CancelQuestWalking();t=t+40;update()
   local p=AT.snapshot and AT.snapshot.path;local M,W=painted();local goal=AT.snapshot and AT.snapshot.selected
   local nx,ny=norm(1413,d,e)
   local hit=goal and goal.map==1413 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7
   print("TRUE",side,num,turn,poi,AT.worldStatus,p and p.yards,M,W,hit)
 end
end
end

local expected={["1:Alliance:28:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:30:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:32:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:34:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:36:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:38:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:40:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:42:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:44:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:46:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:48:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:50:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:52:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:54:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:56:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:60:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:62:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:64:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:66:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:68:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:70:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:72:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:74:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:76:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:78:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:80:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:84:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:86:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:88:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:90:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:94:true"]={"hostile_settlement",0,0,0,false},["1:Alliance:96:true"]={"hostile_settlement",0,0,0,false},["1:Horde:28:true"]={"routed",527.77054524753,24,46,true},["1:Horde:30:true"]={"routed",532.50437170137,24,58,true},["1:Horde:32:true"]={"routed",520.5061859297,24,52,true},["1:Horde:34:true"]={"routed",549.57347389503,24,70,true},["1:Horde:36:true"]={"routed",546.61835921457,24,54,true},["1:Horde:38:true"]={"routed",541.93532353905,24,50,true},["1:Horde:40:true"]={"routed",540.00726026015,24,46,true},["1:Horde:42:true"]={"routed",539.68663054633,20,64,true},["1:Horde:44:true"]={"routed",537.41822013674,24,46,true},["1:Horde:46:true"]={"routed",551.69508990046,24,46,true},["1:Horde:48:true"]={"routed",516.23767020613,24,54,true},["1:Horde:50:true"]={"routed",545.00943416762,28,46,true},["1:Horde:52:true"]={"routed",538.63686345839,16,26,true},["1:Horde:54:true"]={"routed",538.14973853902,38,46,true},["1:Horde:56:true"]={"routed",531.7924514815,12,30,true},["1:Horde:60:true"]={"routed",511.06179320238,32,40,true},["1:Horde:62:true"]={"routed",537.08608446365,42,46,true},["1:Horde:64:true"]={"provider_missing",0,0,0,false},["1:Horde:66:true"]={"provider_missing",0,0,0,false},["1:Horde:68:true"]={"provider_missing",0,0,0,false},["1:Horde:70:true"]={"provider_missing",0,0,0,false},["1:Horde:72:true"]={"provider_missing",0,0,0,false},["1:Horde:74:true"]={"provider_missing",0,0,0,false},["1:Horde:76:true"]={"provider_missing",0,0,0,false},["1:Horde:78:true"]={"provider_missing",0,0,0,false},["1:Horde:80:true"]={"provider_missing",0,0,0,false},["1:Horde:84:true"]={"provider_missing",0,0,0,false},["1:Horde:86:true"]={"provider_missing",0,0,0,false},["1:Horde:88:true"]={"provider_missing",0,0,0,false},["1:Horde:90:true"]={"provider_missing",0,0,0,false},["1:Horde:94:true"]={"provider_missing",0,0,0,false},["1:Horde:96:true"]={"provider_missing",0,0,0,false},["2:Alliance:28:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:30:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:32:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:34:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:36:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:38:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:40:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:42:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:44:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:46:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:48:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:50:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:52:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:54:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:56:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:60:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:62:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:64:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:66:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:68:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:70:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:72:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:74:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:76:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:78:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:80:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:84:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:86:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:88:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:90:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:94:true"]={"hostile_settlement",0,0,0,false},["2:Alliance:96:true"]={"hostile_settlement",0,0,0,false},["2:Horde:28:true"]={"routed",527.77054524753,24,46,true},["2:Horde:30:true"]={"routed",532.50437170137,24,58,true},["2:Horde:32:true"]={"routed",520.5061859297,24,52,true},["2:Horde:34:true"]={"routed",549.57347389503,24,70,true},["2:Horde:36:true"]={"routed",546.61835921457,24,54,true},["2:Horde:38:true"]={"routed",541.93532353905,24,50,true},["2:Horde:40:true"]={"routed",540.00726026015,24,46,true},["2:Horde:42:true"]={"routed",539.68663054633,20,64,true},["2:Horde:44:true"]={"routed",537.41822013674,24,46,true},["2:Horde:46:true"]={"routed",551.69508990046,24,46,true},["2:Horde:48:true"]={"routed",516.23767020613,24,54,true},["2:Horde:50:true"]={"routed",545.00943416762,28,46,true},["2:Horde:52:true"]={"routed",538.63686345839,16,26,true},["2:Horde:54:true"]={"routed",538.14973853902,38,46,true},["2:Horde:56:true"]={"routed",531.7924514815,12,30,true},["2:Horde:60:true"]={"routed",511.06179320238,32,40,true},["2:Horde:62:true"]={"routed",537.08608446365,42,46,true},["2:Horde:64:true"]={"provider_missing",0,0,0,false},["2:Horde:66:true"]={"provider_missing",0,0,0,false},["2:Horde:68:true"]={"provider_missing",0,0,0,false},["2:Horde:70:true"]={"provider_missing",0,0,0,false},["2:Horde:72:true"]={"provider_missing",0,0,0,false},["2:Horde:74:true"]={"provider_missing",0,0,0,false},["2:Horde:76:true"]={"provider_missing",0,0,0,false},["2:Horde:78:true"]={"provider_missing",0,0,0,false},["2:Horde:80:true"]={"provider_missing",0,0,0,false},["2:Horde:84:true"]={"provider_missing",0,0,0,false},["2:Horde:86:true"]={"provider_missing",0,0,0,false},["2:Horde:88:true"]={"provider_missing",0,0,0,false},["2:Horde:90:true"]={"provider_missing",0,0,0,false},["2:Horde:94:true"]={"provider_missing",0,0,0,false},["2:Horde:96:true"]={"provider_missing",0,0,0,false}}

id,m,world,tm,mapShown=871,1413,1,1413,1413
local changed={[28]=true,[30]=true,[32]=true,[34]=true,[36]=true,[38]=true,[40]=true,[42]=true,[44]=true,[46]=true,[48]=true,[50]=true,[52]=true,[54]=true,[56]=true,[60]=true,[62]=true}
local function sample()
 AT.CancelQuestWalking();t=t+40;update()
 local p=AT.snapshot and AT.snapshot.path
 local a,b=painted()
 return p and p.yards or 0,a,b,AT.worldStatus,AT.snapshot and AT.snapshot.selected
end
local function scoped(q)
 local A,B,C,D=sample()
 local saved={}
 local destinations={}
 for _,row in ipairs(examples) do if changed[row[1]] then destinations[row[5]]=row[6] end end
 for i=#q.legs,1,-1 do
  local leg=q.legs[i]
  local a,b=leg[1],leg[2]
  if leg.forwardOnly and not leg.pinOnly and not leg.questOnly and a[4]==-471.5 and a[5]==-2600.3
     and destinations[b[4]]==b[5] then saved[#saved+1]={i,table.remove(q.legs,i)} end
 end
 assert(#saved==17,"exact Horde Thork guard records missing")
 local a,b,c,d=sample()
 for i=#saved,1,-1 do table.insert(q.legs,saved[i][1],saved[i][2]) end
 assert(A==a and B==b and C==c and D==d,"unsupported or adjacent exact pin changed")
end
for _,mode in ipairs({2,1}) do
 if mode==2 then
  C_Map.HasUserWaypoint=function() return true end
  C_Map.GetUserWaypoint=function() return {uiMapID=1413,position=onMap(1413,tx,ty)} end
 else C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil end
 for _,s in ipairs({"Alliance","Horde"}) do
  side=s
  for _,row in ipairs(examples) do
   local n,a,b,c,d,e,f,turn,idx=unpack(row)
   id=n<=62 and 871 or 872
   x,y,z,tx,ty=a,b,c,d,e;ready=turn
   if id==871 then objective={{type="monster",creatureID=3267,objectiveID=381072,numRequired=8,finished=idx~=1},{type="monster",creatureID=3268,objectiveID=381073,numRequired=8,finished=idx~=2},{type="monster",creatureID=3265,objectiveID=381074,numRequired=3,finished=idx~=3}} else objective={{type="monster",creatureID=3269,objectiveID=380876,numRequired=8,finished=idx~=1},{type="monster",creatureID=3266,objectiveID=380877,numRequired=8,finished=idx~=2},{type="item",itemID=5063,objectiveID=380878,numRequired=1,finished=idx~=3}} end
   for _,poi in ipairs(turn and {true,false} or {true}) do
    native=poi
    if mode==1 and turn then local p=C_QuestLog.GetQuestsOnMap(1413)[1];if poi then assert(p and p.questID==id and p.uiMapID==1413 and p.inProgress==false) else assert(not p) end end
    if mode==2 then assert(AT.GetWalkingNavigationID()==-1) end
    local Y,M,W,st,target=sample()
    local nx,ny=norm(1413,d,e)
    local goal=target and target.map==1413 and math.abs(target.x-nx)<1e-7 and math.abs(target.y-ny)<1e-7
    local k=mode..":"..s..":"..n..":"..tostring(poi)
    local E=assert(expected[k])
    local disruptionEnds={[64]={971.26588175429,36,68},[66]={998.94578018114,32,64},[68]={993.01587016481,40,72},[70]={961.06935754613,28,60},[72]={865.46976794406,34,70},[74]={914.93497681492,40,80},[76]={938.84212289446,30,66},[78]={982.73070137732,34,78},[80]={987.24938392259,32,72},[84]={756.45532379951,40,76},[86]={912.39917174367,38,74},[88]={768.36225247934,36,80},[90]={943.14423918233,34,74},[94]={998.42346380511,40,96},[96]={1075.1359197923,36,106}}
    if s=="Horde" and id==872 and disruptionEnds[n] and not turn then
     local q=AT.NQTDB.HordeNativeSurveyLegs[1413]
     for _,leg in ipairs(q and q.legs or {}) do
      local p,g=leg[1],leg[2]
      if leg.forwardOnly and not leg.pinOnly and not leg.questOnly and p[4]==a and p[5]==b and g[4]==d and g[5]==e then
       local R=disruptionEnds[n];E={"routed",R[1],R[2],R[3],true};break
      end
     end
    end
    assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and (not not goal)==E[5],"Thork exact route or existing flow changed: "..k)
    if mode==2 and poi and s=="Horde" and changed[n] then
     local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[1413])
     for i=1,8 do
      clientBuild=i==1 and "71140" or "71139";indoors=i==2;instance=i==3;z=c+(i==4 and 25 or 0);m=i==5 and 1414 or 1413;ty=e+(i==6 and 8 or i==8 and .35 or 0);side=i==7 and "Unknown" or s
      scoped(q)
     end
     clientBuild="71139";indoors=false;instance=false;z=c;m=1413;ty=e;side=s
    end
   end
  end
 end
end
print("Disrupt the Attacks: seventeen Horde objective-specific/native approaches, both renderers, 15 adjacent phase cases and Alliance outcomes preserved, 136 guards")
