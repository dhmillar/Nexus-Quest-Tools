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

local examples={{2,-7135.3,-3859.8,9.600686073303223,-7432.3,-4546,9.794785499572754,false,1},{3,-7135.3,-3859.8,9.600686073303223,-7426.3,-4631.3,12.977744102478027,false,1},{4,-7135.3,-3859.8,9.600686073303223,-7417.6,-4613.9,10.573078155517578,false,1},{5,-7135.3,-3859.8,9.600686073303223,-7366.8,-4564.1,12.041255950927734,false,1},{6,-7135.3,-3859.8,9.600686073303223,-7360.1,-4596.3,9.407309532165527,false,1},{7,-7135.3,-3859.8,9.600686073303223,-7359.6,-4612.4,9.092046737670898,false,1},{8,-7135.3,-3859.8,9.600686073303223,-7309.9,-4577,10.190425872802734,false,1},{10,-7135.3,-3859.8,9.600686073303223,-7255.4,-4640.6,10.850564002990723,false,1},{11,-7135.3,-3859.8,9.600686073303223,-7234.2,-4625.3,8.819273948669434,false,1},{12,-7135.3,-3859.8,9.600686073303223,-7222.9,-4593.1,9.095743179321289,false,1},{13,-7135.3,-3859.8,9.600686073303223,-7210.2,-4660.9,10.26828384399414,false,1},{14,-7135.3,-3859.8,9.600686073303223,-7008.8,-4187,10.501154899597168,false,1},{15,-7135.3,-3859.8,9.600686073303223,-6979.5,-4347.2,10.330307006835938,false,1},{16,-7135.3,-3859.8,9.600686073303223,-6969.9,-4262.8,11.257342338562012,false,1},{17,-7135.3,-3859.8,9.600686073303223,-6916,-4418.8,10.964324951171875,false,1},{18,-7135.3,-3859.8,9.600686073303223,-7449.5,-4557.3,11.20284652709961,false,2},{19,-7135.3,-3859.8,9.600686073303223,-7415.8,-4609.1,9.96562385559082,false,2},{20,-7135.3,-3859.8,9.600686073303223,-7366.7,-4600,8.992317199707031,false,2},{21,-7135.3,-3859.8,9.600686073303223,-7360.5,-4612.7,9.353947639465332,false,2},{22,-7135.3,-3859.8,9.600686073303223,-7359.4,-4717.8,12.456021308898926,false,2},{23,-7135.3,-3859.8,9.600686073303223,-7359.3,-4607.5,8.945314407348633,false,2},{24,-7135.3,-3859.8,9.600686073303223,-7343.1,-4620.3,8.862283706665039,false,2},{25,-7135.3,-3859.8,9.600686073303223,-7259.2,-4616.3,8.763100624084473,false,2},{26,-7135.3,-3859.8,9.600686073303223,-7252.1,-4610,8.52310562133789,false,2},{27,-7135.3,-3859.8,9.600686073303223,-7242.3,-4633.5,9.317424774169922,false,2},{29,-7135.3,-3859.8,9.600686073303223,-7049.7,-4206.8,12.617613792419434,false,2},{30,-7135.3,-3859.8,9.600686073303223,-7007.5,-4387.5,9.765401840209961,false,2},{31,-7135.3,-3859.8,9.600686073303223,-7001.6,-4352.1,9.911993980407715,false,2},{32,-7135.3,-3859.8,9.600686073303223,-6992.2,-4293.6,10.178235054016113,false,2},{33,-7135.3,-3859.8,9.600686073303223,-6987.8,-4114.5,11.44439697265625,false,2},{35,-7135.3,-3859.8,9.600686073303223,-6937.3,-4349.2,11.999713897705078,false,2},{36,-7135.3,-3859.8,9.600686073303223,-6915.5,-4381.1,12.179437637329102,false,2}}


local expected={{["Alliance:2"]={1021.4998447761,51,226},["Alliance:3"]={1097.8046089552,51,246},["Alliance:4"]={1078.5869850746,51,242},["Alliance:5"]={1011.0424358209,51,230},["Alliance:6"]={1039.5860059701,51,238},["Alliance:7"]={1055.5064039801,51,242},["Alliance:8"]={995.92205373134,51,232},["Alliance:10"]={1036.5230646766,93,248},["Alliance:11"]={1018.6711880597,93,246},["Alliance:12"]={990.12761791045,93,238},["Alliance:13"]={1060.4036616915,93,254},["Alliance:14"]={508.10872430036,38,58},["Alliance:15"]={684.25716690506,30,70},["Alliance:16"]={601.54759956683,34,66},["Alliance:17"]={786.64676344599,26,82},["Alliance:18"]={1036.0544955224,51,228},["Alliance:19"]={1078.5869850746,51,242},["Alliance:20"]={1042.8832318408,51,238},["Alliance:21"]={1055.5064039801,51,242},["Alliance:22"]={1158.9889910448,51,268},["Alliance:23"]={1047.5462049751,51,240},["Alliance:24"]={1056.8721512438,51,244},["Alliance:25"]={1012.6424676617,93,242},["Alliance:26"]={1012.6424676617,93,242},["Alliance:27"]={1029.9286129353,93,248},["Alliance:29"]={512.64599185396,38,48},["Alliance:30"]={711.32734375622,38,56},["Alliance:31"]={678.60441083768,26,54},["Alliance:32"]={621.49871474508,34,60},["Alliance:33"]={450.34529554672,34,56},["Alliance:35"]={727.7460629358,38,80},["Alliance:36"]={763.98903851618,26,86},["Horde:2"]={1021.4998447761,51,226},["Horde:3"]={1097.8046089552,51,246},["Horde:4"]={1078.5869850746,51,242},["Horde:5"]={1011.0424358209,51,230},["Horde:6"]={1039.5860059701,51,238},["Horde:7"]={1055.5064039801,51,242},["Horde:8"]={995.92205373134,51,232},["Horde:10"]={1036.5230646766,93,248},["Horde:11"]={1018.6711880597,93,246},["Horde:12"]={990.12761791045,93,238},["Horde:13"]={1060.4036616915,93,254},["Horde:14"]={508.10872430036,38,58},["Horde:15"]={684.25716690506,30,70},["Horde:16"]={601.54759956683,34,66},["Horde:17"]={786.64676344599,26,82},["Horde:18"]={1036.0544955224,51,228},["Horde:19"]={1078.5869850746,51,242},["Horde:20"]={1042.8832318408,51,238},["Horde:21"]={1055.5064039801,51,242},["Horde:22"]={1158.9889910448,51,268},["Horde:23"]={1047.5462049751,51,240},["Horde:24"]={1056.8721512438,51,244},["Horde:25"]={1012.6424676617,93,242},["Horde:26"]={1012.6424676617,93,242},["Horde:27"]={1029.9286129353,93,248},["Horde:29"]={512.64599185396,38,48},["Horde:30"]={711.32734375622,38,56},["Horde:31"]={678.60441083768,26,54},["Horde:32"]={621.49871474508,34,60},["Horde:33"]={450.34529554672,34,56},["Horde:35"]={727.7460629358,38,80},["Horde:36"]={763.98903851618,26,86}},{["Alliance:2"]={1021.4998447761,51,226},["Alliance:3"]={1097.8046089552,51,246},["Alliance:4"]={1078.5869850746,51,242},["Alliance:5"]={1011.0424358209,51,230},["Alliance:6"]={1039.5860059701,51,238},["Alliance:7"]={1055.5064039801,51,242},["Alliance:8"]={995.92205373134,51,232},["Alliance:10"]={1036.5230646766,93,248},["Alliance:11"]={1018.6711880597,93,246},["Alliance:12"]={990.12761791045,93,238},["Alliance:13"]={1060.4036616915,93,254},["Alliance:14"]={508.10872430036,38,58},["Alliance:15"]={684.25716690506,30,70},["Alliance:16"]={601.54759956683,34,66},["Alliance:17"]={786.64676344599,26,82},["Alliance:18"]={1036.0544955224,51,228},["Alliance:19"]={1078.5869850746,51,242},["Alliance:20"]={1042.8832318408,51,238},["Alliance:21"]={1055.5064039801,51,242},["Alliance:22"]={1158.9889910448,51,268},["Alliance:23"]={1047.5462049751,51,240},["Alliance:24"]={1056.8721512438,51,244},["Alliance:25"]={1012.6424676617,93,242},["Alliance:26"]={1012.6424676617,93,242},["Alliance:27"]={1029.9286129353,93,248},["Alliance:29"]={512.64599185396,38,48},["Alliance:30"]={711.32734375622,38,56},["Alliance:31"]={678.60441083768,26,54},["Alliance:32"]={621.49871474508,34,60},["Alliance:33"]={450.34529554672,34,56},["Alliance:35"]={727.7460629358,38,80},["Alliance:36"]={763.98903851618,26,86},["Horde:2"]={1021.4998447761,51,226},["Horde:3"]={1097.8046089552,51,246},["Horde:4"]={1078.5869850746,51,242},["Horde:5"]={1011.0424358209,51,230},["Horde:6"]={1039.5860059701,51,238},["Horde:7"]={1055.5064039801,51,242},["Horde:8"]={995.92205373134,51,232},["Horde:10"]={1036.5230646766,93,248},["Horde:11"]={1018.6711880597,93,246},["Horde:12"]={990.12761791045,93,238},["Horde:13"]={1060.4036616915,93,254},["Horde:14"]={508.10872430036,38,58},["Horde:15"]={684.25716690506,30,70},["Horde:16"]={601.54759956683,34,66},["Horde:17"]={786.64676344599,26,82},["Horde:18"]={1036.0544955224,51,228},["Horde:19"]={1078.5869850746,51,242},["Horde:20"]={1042.8832318408,51,238},["Horde:21"]={1055.5064039801,51,242},["Horde:22"]={1158.9889910448,51,268},["Horde:23"]={1047.5462049751,51,240},["Horde:24"]={1056.8721512438,51,244},["Horde:25"]={1012.6424676617,93,242},["Horde:26"]={1012.6424676617,93,242},["Horde:27"]={1029.9286129353,93,248},["Horde:29"]={512.64599185396,38,48},["Horde:30"]={711.32734375622,38,56},["Horde:31"]={678.60441083768,26,54},["Horde:32"]={621.49871474508,34,60},["Horde:33"]={450.34529554672,34,56},["Horde:35"]={727.7460629358,38,80},["Horde:36"]={763.98903851618,26,86}}}
local improved={[14]=true,[15]=true,[16]=true,[17]=true,[29]=true,[30]=true,[31]=true,[32]=true,[33]=true,[35]=true,[36]=true}

id,m,world,tm,mapShown=1690,1446,1,1446,1446
local db=AT.NQTDB
local function reset() AT.CancelQuestWalking();t=t+40;update();local p=AT.snapshot and AT.snapshot.path;local a,b=painted();return p and p.yards,a,b,AT.worldStatus end
for _,who in ipairs({"Alliance","Horde"}) do
 for _,modeIndex in ipairs({2,1}) do
  if modeIndex==2 then
   C_Map.HasUserWaypoint=function()return true end
   C_Map.GetUserWaypoint=function()return {uiMapID=1446,position=onMap(1446,tx,ty)} end
  else
   C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil
  end
  for _,row in ipairs(examples) do
   local num,a,b,c,d,e,_,_,idx=unpack(row)
   m=1446;x,y,z,tx,ty=a,b,c,d,e;ready=false;side=who;native=true
   objective={{type="monster",creatureID=5618,numRequired=10,finished=idx~=1},{type="monster",creatureID=5616,numRequired=10,finished=idx~=2}}
   if modeIndex==2 then assert(AT.GetWalkingNavigationID()==-1,"native pin must retain navigation ownership") end
   local length,ms,ws,status=reset();local E=expected[modeIndex][who..":"..num];local goal=AT.snapshot and AT.snapshot.selected;local ux,uy=norm(1446,d,e)
   assert(length and status=="routed" and math.abs(length-E[1])<.01 and ms==E[2] and ws==E[3] and ms>0 and ws>0 and goal.map==1446 and math.abs(ux-goal.x)<1e-7 and math.abs(uy-goal.y)<1e-7,modeIndex==2 and "Tanaris waypoint takes the audited shorter path on both maps" or "Wastewander quest takes audited shorter path to the exact objective")
   if improved[num] then
    local q=assert((who=="Horde" and db.HordeNativeSurveyLegs or db.NativeSurveyLegs)[1446])
    local function compare(message)
     local old={}
     for n=1,11 do old[n]=table.remove(q.legs) end
     local y0,m0,w0,s0=reset()
     for n=11,1,-1 do table.insert(q.legs,old[n]) end
     local y1,m1,w1,s1=reset()
     assert(y0==y1 and m0==m1 and w0==w1 and s0==s1,message)
    end
    for j=1,6 do
     side=j==1 and "Unknown" or who;clientBuild=j==2 and "71140" or "71139";indoors=j==3;instance=j==4;z=c+(j==5 and 25 or 0);m=j==6 and 1414 or 1446
     compare("signed shortcut must not override route outside known build, faction, floor or native chart")
    end
    side=who;clientBuild="71139";indoors=false;instance=false;z=c;m=1446
    if modeIndex==2 then
     tx,ty=d,e+8;compare("ordinary adjacent pin changed");tx,ty=d,e
    end
    reset()
   end
  end
 end
end
