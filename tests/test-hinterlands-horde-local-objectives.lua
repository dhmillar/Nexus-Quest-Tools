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



local cases={{7,7829,4.8,-3495.9,118.17110443115234,82.1,-3658.5,1,{{type="monster",creatureID=2929,objectiveID=384309,numRequired=20,finished=false}}},{8,7828,82.1,-3658.5,132.70957946777344,4.8,-3495.9,2,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=true},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=false}}},{13,7844,239.4,-4254.5,118.9593734741211,332.7,-4100.2,1,{{type="monster",creatureID=4466,objectiveID=383891,numRequired=30,finished=false},{type="monster",creatureID=4467,objectiveID=383892,numRequired=15,finished=true}}},{14,7844,332.7,-4100.2,119.05974578857422,239.4,-4254.5,1,{{type="monster",creatureID=4466,objectiveID=383891,numRequired=30,finished=false},{type="monster",creatureID=4467,objectiveID=383892,numRequired=15,finished=true}}},{15,7844,92,-4466.2,146.36453247070312,199.2,-4320.9,1,{{type="monster",creatureID=4466,objectiveID=383891,numRequired=30,finished=false},{type="monster",creatureID=4467,objectiveID=383892,numRequired=15,finished=true}}},{16,7828,199.2,-4320.9,117.98314666748047,92,-4466.2,1,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=false},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=true}}},{19,7844,307.8,-3700.1,134.5364990234375,447,-3584.9,1,{{type="monster",creatureID=4466,objectiveID=383891,numRequired=30,finished=false},{type="monster",creatureID=4467,objectiveID=383892,numRequired=15,finished=true}}},{20,7829,447,-3584.9,118.53805541992188,307.8,-3700.1,1,{{type="monster",creatureID=2929,objectiveID=384309,numRequired=20,finished=false}}},{23,7844,304.9,-3538.2,129.79603576660156,468.5,-3615.9,2,{{type="monster",creatureID=4466,objectiveID=383891,numRequired=30,finished=true},{type="monster",creatureID=4467,objectiveID=383892,numRequired=15,finished=false}}},{24,7828,468.5,-3615.9,118.63225555419922,304.9,-3538.2,2,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=true},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=false}}},{25,7828,4.7,-3249.9,118.19361114501953,146.6,-3136.9,2,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=true},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=false}}},{26,7828,146.6,-3136.9,124.33247375488281,4.7,-3249.9,2,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=true},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=false}}},{29,7829,262.1,-3906.2,132.8072052001953,287.8,-3726.4,1,{{type="monster",creatureID=2929,objectiveID=384309,numRequired=20,finished=false}}},{30,7828,287.8,-3726.4,135.15325927734375,262.1,-3906.2,1,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=false},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=true}}},{33,7829,355.1,-3478,118.9884033203125,206.9,-3584.2,1,{{type="monster",creatureID=2929,objectiveID=384309,numRequired=20,finished=false}}},{34,7828,206.9,-3584.2,126.62203216552734,355.1,-3478,2,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=true},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=false}}},{35,7829,147.3,-3788.2,128.1207275390625,145.5,-3970.8,1,{{type="monster",creatureID=2929,objectiveID=384309,numRequired=20,finished=false}}},{36,7828,145.5,-3970.8,128.66958618164062,147.3,-3788.2,1,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=false},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=true}}},{37,7844,121.7,-4478.1,135.87196350097656,254.1,-4351.3,1,{{type="monster",creatureID=4466,objectiveID=383891,numRequired=30,finished=false},{type="monster",creatureID=4467,objectiveID=383892,numRequired=15,finished=true}}},{38,7828,254.1,-4351.3,119.21112823486328,121.7,-4478.1,1,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=false},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=true}}},{41,7829,-9.5,-3576.5,121.52735900878906,151.1,-3666.4,1,{{type="monster",creatureID=2929,objectiveID=384309,numRequired=20,finished=false}}},{42,7828,151.1,-3666.4,133.38436889648438,-9.5,-3576.5,2,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=true},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=false}}},{43,7828,203,-3383,120.1328353881836,271.2,-3204.4,2,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=true},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=false}}},{44,7828,271.2,-3204.4,115.32632446289062,203,-3383,2,{{type="monster",creatureID=2926,objectiveID=384060,numRequired=15,finished=true},{type="monster",creatureID=2925,objectiveID=384061,numRequired=15,finished=false}}}}


local expected={["Horde:7"]={"routed",192.17623880597,39,40,true},["Horde:8"]={"routed",192.17623880597,39,40,true},["Horde:13"]={"routed",129.86039402985,27,26,false},["Horde:14"]={"routed",208.47181391505,28,32,true},["Horde:15"]={"routed",195.77897231118,30,30,true},["Horde:16"]={"routed",195.77897816903,26,26,true},["Horde:19"]={"routed",189.44474427861,37,36,true},["Horde:20"]={"routed",189.44474427861,37,36,true},["Horde:23"]={"routed",201.50218507463,39,44,true},["Horde:24"]={"routed",201.50218507463,43,44,true},["Horde:25"]={"routed",189.44474427861,37,36,true},["Horde:26"]={"routed",189.44474427861,37,36,true},["Horde:29"]={"routed",94.722372139303,19,18,false},["Horde:30"]={"routed",192.3898129898,14,18,true},["Horde:33"]={"routed",221.28554029851,39,44,false},["Horde:34"]={"routed",227.91251135896,16,18,true},["Horde:35"]={"routed",189.67902885572,40,46,true},["Horde:36"]={"routed",189.67902885572,39,46,true},["Horde:37"]={"routed",184.78177114428,35,34,true},["Horde:38"]={"routed",184.78177114428,35,34,true},["Horde:41"]={"routed",195.47346467662,39,40,true},["Horde:42"]={"routed",195.47346467662,39,40,true},["Horde:43"]={"routed",204.79941094527,39,44,true},["Horde:44"]={"routed",204.79941094527,39,44,true},["Alliance:7"]={"routed",192.17623880597,39,40,true},["Alliance:8"]={"routed",192.17623880597,39,40,true},["Alliance:13"]={"routed",129.86039402985,27,26,false},["Alliance:14"]={"provider_missing",0,0,0,false},["Alliance:15"]={"provider_missing",0,0,0,false},["Alliance:16"]={"provider_missing",0,0,0,false},["Alliance:19"]={"routed",189.44474427861,37,36,true},["Alliance:20"]={"routed",189.44474427861,37,36,true},["Alliance:23"]={"routed",201.50218507463,39,44,true},["Alliance:24"]={"routed",201.50218507463,43,44,true},["Alliance:25"]={"routed",189.44474427861,37,36,true},["Alliance:26"]={"routed",189.44474427861,37,36,true},["Alliance:29"]={"routed",94.722372139303,19,18,false},["Alliance:30"]={"provider_missing",0,0,0,false},["Alliance:33"]={"routed",221.28554029851,39,44,false},["Alliance:34"]={"provider_missing",0,0,0,false},["Alliance:35"]={"routed",189.67902885572,40,46,true},["Alliance:36"]={"routed",189.67902885572,39,46,true},["Alliance:37"]={"routed",184.78177114428,35,34,true},["Alliance:38"]={"routed",184.78177114428,35,34,true},["Alliance:41"]={"routed",195.47346467662,39,40,true},["Alliance:42"]={"routed",195.47346467662,39,40,true},["Alliance:43"]={"routed",204.79941094527,39,44,true},["Alliance:44"]={"routed",204.79941094527,39,44,true}}

function UnitLevel(unit) if unit=="player" then return 50 end end
m,tm,mapShown,world=1425,1425,1425,0
local changed={[14]=true,[15]=true,[16]=true,[30]=true,[34]=true}
local function sample()
 AT.CancelQuestWalking();t=t+40;update()
 local M,W=painted();local p=AT.snapshot and AT.snapshot.path
 return AT.worldStatus,p and p.yards or 0,M,W,AT.snapshot and AT.snapshot.selected
end
local function withoutExactQuestPaths(q,case)
 local saved={}
 for i=#q.legs,1,-1 do
  local leg=q.legs[i]
  local a,b=leg[1],leg[2]
  if leg.forwardOnly and leg.questOnly and not leg.pinOnly and leg.maps and leg.maps[1]==1425 and leg.maps[2]==1425 then
   for _,row in ipairs(cases) do
    if changed[row[1]] and a[4]==row[3] and a[5]==row[4] and b[4]==row[6] and b[5]==row[7] then
     saved[#saved+1]={i,table.remove(q.legs,i)};break
    end
   end
  end
 end
 assert(#saved==5,"Hinterlands signed objectives missing")
 local S,Y,M,W=sample()
 for i=#saved,1,-1 do table.insert(q.legs,saved[i][1],saved[i][2]) end
 return S,Y,M,W
end
for _,s in ipairs({"Horde","Alliance"}) do
 side=s
 for _,r in ipairs(cases)do
  local n,index;n,id,x,y,z,tx,ty,index,objective=unpack(r); native=true;ready=false
  local nx,ny=norm(1425,tx,ty)
  local q,goals=AT.GetFocusedQuestRouteTargets(1425)
  assert(q==id and goals and #goals==1 and goals[1].map==1425 and math.abs(goals[1].x-nx)<1e-7
    and math.abs(goals[1].y-ny)<1e-7,"current objective source did not nominate this exact location")
  local S,Y,M,W,goal=sample()
  local E=assert(expected[s..":"..n])
  assert(S==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and (not not(goal and goal.map==1425 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7))==E[5],
   "Hinterlands tracked outcome changed: "..s..":"..n)
  if s=="Horde" and changed[n] then
   local d=AT.NQTDB.HordeNativeSurveyLegs[1425]
   local O,A,B,C=withoutExactQuestPaths(d,n);assert(O=="provider_missing" and A==0 and B==0 and C==0)
   local original=z
   for i=1,6 do
    clientBuild=i==1 and "71140" or "71139";indoors=i==2;instance=i==3;z=original+(i==4 and 25 or 0)
    m=i==5 and 1415 or 1425;side=i==6 and "Unknown" or s
    local S,Y,M,W=sample()
    local O,A,B,C=withoutExactQuestPaths(d,n)
    assert(S==O and Y==A and M==B and W==C,"Horde quest route crossed unsupported floor, build, chart or faction")
   end
   clientBuild,indoors,instance,z,m,side="71139",false,false,original,1425,s
   native,onQuest=false,false
   local _,Y,M,W=sample()
   assert(Y==0 and M==0 and W==0,"abandoned tracked quest painted")
   native,onQuest=true,true
  end
 end
end
print("Hinterlands: five exact Horde typed objective fixes, 19 other tracked results and opposite faction unchanged, 35 scope checks")
