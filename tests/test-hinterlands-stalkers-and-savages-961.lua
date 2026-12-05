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




m,world,tm,mapShown=1425,0,1425,1425
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {2,7828,384060,2926,15,1,97.1,-4428.8,141.956527709961,121.7,-4478.1},
 {3,7828,384060,2926,15,1,286.2,-3704.9,133.658599853516,331.8,-3672.8},
 {4,7828,384060,2926,15,1,144,-3846,130.413818359375,147.3,-3788.2},
 {5,7828,384060,2926,15,1,-30.2,-4279.7,118.484474182129,21.1,-4310.7},
 {6,7828,384060,2926,15,1,97.1,-4428.8,141.956527709961,143.2,-4389},
 {7,7828,384060,2926,15,1,121.7,-4478.1,135.871963500977,162.2,-4425.1},
 {8,7828,384060,2926,15,1,-97.4,-4270,119.54190826416,-30.2,-4279.7},
 {9,7828,384060,2926,15,1,21.1,-4310.7,122.184524536133,88.7,-4343.9},
 {11,7828,384060,2926,15,1,92,-4466.2,146.364532470703,162.2,-4425.1},
 {12,7828,384060,2926,15,1,286.2,-3704.9,133.658599853516,358.8,-3659},
 {14,7828,384060,2926,15,1,88.7,-4343.9,118.394477844238,92,-4466.2},
 {15,7828,384060,2926,15,1,144,-3846,130.413818359375,262.1,-3906.2},
 {18,7828,384060,2926,15,1,147.3,-3788.2,128.120727539062,151.3,-3635.7},
 {19,7828,384061,2925,15,2,-20.4,-3633.8,117.200904846191,-9.5,-3576.5},
 {20,7828,384061,2925,15,2,-56.6,-3381.3,120.413818359375,-1.5,-3358.2},
 {21,7828,384061,2925,15,2,-1.5,-3358.2,120.227081298828,57.7,-3340.9},
 {22,7828,384061,2925,15,2,355.1,-3478,118.988403320312,385.7,-3534},
 {23,7828,384061,2925,15,2,97.2,-3075.9,133.60920715332,150.4,-3037},
 {24,7828,384061,2925,15,2,304.9,-3538.2,129.796035766602,355.1,-3478},
 {25,7828,384061,2925,15,2,97.2,-3075.9,133.60920715332,146.6,-3136.9},
 {26,7828,384061,2925,15,2,-155.4,-3120.4,121.766502380371,-95.4,-3068.7},
 {27,7828,384061,2925,15,2,304.9,-3538.2,129.796035766602,385.7,-3534},
 {28,7828,384061,2925,15,2,-9.5,-3576.5,121.527359008789,4.8,-3495.9},
 {29,7828,384061,2925,15,2,4.8,-3495.9,118.171104431152,87.1,-3549.8},
 {30,7828,384061,2925,15,2,146.6,-3136.9,124.332473754883,150.4,-3037},
 {32,7828,384061,2925,15,2,4.7,-3249.9,118.19361114502,57.7,-3340.9},
 {33,7828,384061,2925,15,2,4.7,-3249.9,118.19361114502,82,-3346},
 {34,7828,384061,2925,15,2,82,-3346,117.867515563965,203,-3383},
 {35,7828,384061,2925,15,2,-20.4,-3633.8,117.200904846191,90.1,-3557.8},
 {36,7828,384061,2925,15,2,-129.8,-3261.9,117.873420715332,-56.6,-3381.3},
 {37,7829,384309,2929,20,1,130.4,-3652.3,132.57470703125,171.8,-3672},
 {38,7829,384309,2929,20,1,260.6,-3696.4,129.599700927734,307.8,-3700.1},
 {39,7829,384309,2929,20,1,96.6,-4041.7,131.978805541992,144.3,-4045.9},
 {40,7829,384309,2929,20,1,130.1,-3647,132.166625976562,171.8,-3672},
 {41,7829,384309,2929,20,1,82.1,-3658.5,132.709579467773,130.4,-3652.3},
 {42,7829,384309,2929,20,1,82.1,-3658.5,132.709579467773,130.1,-3647},
 {43,7829,384309,2929,20,1,158.3,-4013,123.510192871094,201.2,-4039.7},
 {44,7829,384309,2929,20,1,331.8,-3672.8,128.043106079102,378.1,-3697.1},
 {45,7829,384309,2929,20,1,92,-3682.7,133.358703613281,138.8,-3655.7},
 {47,7829,384309,2929,20,1,144.3,-4045.9,125.023643493652,201.2,-4039.7},
 {49,7829,384309,2929,20,1,74.6,-4036,132.260391235352,133.9,-4044.5},
 {51,7829,384309,2929,20,1,92,-3682.7,133.358703613281,151.1,-3666.4},
 {52,7829,384309,2929,20,1,110.2,-3720.8,134.12336730957,145.7,-3772.8},
 {53,7829,384309,2929,20,1,15.8,-4062.8,127.066589355469,74.6,-4036},
 {54,7829,384309,2929,20,1,110.2,-3720.8,134.12336730957,151.1,-3666.4},
}

local expected={
 ["2AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["2HordePin"]={"routed",57.652871641791,13,12,true},
 ["2HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["3AlliancePin"]={"routed",60.950097512438,13,12,true},
 ["3HordePin"]={"routed",60.950097512438,13,12,true},
 ["3HordeQuest"]={"routed",60.950097512438,13,12,true},
 ["4AlliancePin"]={"routed",63.681592039801,17,16,true},
 ["4HordePin"]={"routed",63.681592039801,17,16,true},
 ["4HordeQuest"]={"routed",63.681592039801,17,16,true},
 ["5AlliancePin"]={"routed",60.950097512438,13,12,true},
 ["5HordePin"]={"routed",60.950097512438,13,12,true},
 ["5HordeQuest"]={"routed",60.950097512438,13,12,true},
 ["6AlliancePin"]={"routed",97.453866666667,23,22,true},
 ["6HordePin"]={"routed",97.453866666667,23,22,true},
 ["6HordeQuest"]={"routed",97.453866666667,23,22,true},
 ["7AlliancePin"]={"routed",72.20752238806,15,14,true},
 ["7HordePin"]={"routed",72.20752238806,15,14,true},
 ["7HordeQuest"]={"routed",72.20752238806,15,14,true},
 ["8AlliancePin"]={"routed",72.054618349567,16,16,true},
 ["8HordePin"]={"routed",72.054618349567,16,16,true},
 ["8HordeQuest"]={"routed",72.054618349567,16,16,true},
 ["9AlliancePin"]={"routed",80.167721393035,17,16,true},
 ["9HordePin"]={"routed",80.167721393035,17,16,true},
 ["9HordeQuest"]={"routed",60.950097512438,13,12,false},
 ["11AlliancePin"]={"routed",92.138513665711,22,22,true},
 ["11HordePin"]={"routed",92.138513665711,22,22,true},
 ["11HordeQuest"]={"routed",92.138513665711,22,22,true},
 ["12AlliancePin"]={"routed",99.385345273632,21,20,true},
 ["12HordePin"]={"routed",99.385345273632,21,20,true},
 ["12HordeQuest"]={"routed",99.385345273632,21,20,true},
 ["14AlliancePin"]={"routed",177.20079968167,42,42,true},
 ["14HordePin"]={"routed",177.20079968167,42,42,true},
 ["14HordeQuest"]={"routed",177.20079968167,42,42,true},
 ["15AlliancePin"]={"routed",134.52336716418,29,28,true},
 ["15HordePin"]={"routed",134.52336716418,29,28,true},
 ["15HordeQuest"]={"routed",134.52336716418,29,28,true},
 ["18AlliancePin"]={"routed",161.13545870647,39,38,true},
 ["18HordePin"]={"routed",161.13545870647,39,38,true},
 ["18HordeQuest"]={"routed",161.13545870647,39,38,true},
 ["19AlliancePin"]={"routed",59.018618905473,15,14,true},
 ["19HordePin"]={"routed",59.018618905473,15,14,true},
 ["19HordeQuest"]={"routed",59.018618905473,15,14,true},
 ["20AlliancePin"]={"routed",70.276043781095,17,16,true},
 ["20HordePin"]={"routed",70.276043781095,17,16,true},
 ["20HordeQuest"]={"routed",329.1968159204,39,62,false},
 ["21AlliancePin"]={"routed",66.746612311154,14,14,true},
 ["21HordePin"]={"routed",66.746612311154,14,14,true},
 ["21HordeQuest"]={"routed",66.746612311154,14,14,true},
 ["22AlliancePin"]={"routed",68.910296517413,15,14,true},
 ["22HordePin"]={"routed",68.910296517413,15,14,true},
 ["22HordeQuest"]={"routed",68.910296517413,15,14,true},
 ["23AlliancePin"]={"routed",64.247323383085,13,12,true},
 ["23HordePin"]={"routed",64.247323383085,13,12,true},
 ["23HordeQuest"]={"routed",64.247323383085,13,12,true},
 ["24AlliancePin"]={"routed",88.12792039801,19,18,true},
 ["24HordePin"]={"routed",88.12792039801,19,18,true},
 ["24HordeQuest"]={"routed",88.12792039801,19,18,true},
 ["25AlliancePin"]={"routed",83.464947263682,17,16,true},
 ["25HordePin"]={"routed",83.464947263682,17,16,true},
 ["25HordeQuest"]={"routed",83.464947263682,17,16,true},
 ["26AlliancePin"]={"routed",86.762173134328,17,16,true},
 ["26HordePin"]={"routed",86.762173134328,17,16,true},
 ["26HordeQuest"]={"routed",86.762173134328,17,16,true},
 ["27AlliancePin"]={"routed",89.493667661692,21,20,true},
 ["27HordePin"]={"routed",89.493667661692,21,20,true},
 ["27HordeQuest"]={"routed",89.493667661692,21,20,true},
 ["28AlliancePin"]={"routed",86.196441791045,21,20,true},
 ["28HordePin"]={"routed",86.196441791045,21,20,true},
 ["28HordeQuest"]={"routed",86.196441791045,21,20,true},
 ["29AlliancePin"]={"routed",102.68257114428,21,20,true},
 ["29HordePin"]={"routed",102.68257114428,21,20,true},
 ["29HordeQuest"]={"routed",417.55902089552,39,90,false},
 ["30AlliancePin"]={"routed",110.07703880597,27,26,true},
 ["30HordePin"]={"routed",110.07703880597,27,26,true},
 ["30HordeQuest"]={"routed",110.07703880597,27,26,true},
 ["32AlliancePin"]={"routed",110.64277014925,23,22,true},
 ["32HordePin"]={"routed",110.64277014925,23,22,true},
 ["32HordeQuest"]={"routed",110.64277014925,23,22,true},
 ["33AlliancePin"]={"routed",128.49464676617,25,24,true},
 ["33HordePin"]={"routed",128.49464676617,25,24,true},
 ["33HordeQuest"]={"routed",128.49464676617,25,24,true},
 ["34AlliancePin"]={"routed",132.59188855721,31,30,true},
 ["34HordePin"]={"routed",132.59188855721,31,30,true},
 ["34HordeQuest"]={"routed",132.59188855721,31,30,true},
 ["35AlliancePin"]={"routed",144.41504477612,29,28,true},
 ["35HordePin"]={"routed",144.41504477612,29,28,true},
 ["35HordeQuest"]={"routed",144.41504477612,29,28,true},
 ["36AlliancePin"]={"routed",149.07801791045,31,30,true},
 ["36HordePin"]={"routed",149.07801791045,31,30,true},
 ["36HordeQuest"]={"routed",149.07801791045,31,30,true},
 ["37AlliancePin"]={"routed",49.692672636816,11,10,true},
 ["37HordePin"]={"routed",49.692672636816,11,10,true},
 ["37HordeQuest"]={"routed",49.692672636816,11,10,true},
 ["38AlliancePin"]={"routed",47.761194029851,13,12,true},
 ["38HordePin"]={"routed",47.761194029851,13,12,true},
 ["38HordeQuest"]={"routed",47.761194029851,13,12,true},
 ["39AlliancePin"]={"routed",51.058419900498,13,12,true},
 ["39HordePin"]={"routed",51.058419900498,13,12,true},
 ["39HordeQuest"]={"routed",51.058419900498,13,12,true},
 ["40AlliancePin"]={"routed",49.692672636816,11,10,true},
 ["40HordePin"]={"routed",49.692672636816,11,10,true},
 ["40HordeQuest"]={"routed",49.692672636816,11,10,true},
 ["41AlliancePin"]={"routed",51.058419900498,13,12,true},
 ["41HordePin"]={"routed",51.058419900498,13,12,true},
 ["41HordeQuest"]={"routed",51.058419900498,13,12,true},
 ["42AlliancePin"]={"routed",51.058419900498,13,12,true},
 ["42HordePin"]={"routed",51.058419900498,13,12,true},
 ["42HordeQuest"]={"routed",51.058419900498,13,12,true},
 ["43AlliancePin"]={"routed",57.051350186549,16,16,true},
 ["43HordePin"]={"routed",57.051350186549,16,16,true},
 ["43HordeQuest"]={"routed",57.051350186549,16,16,true},
 ["44AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["44HordePin"]={"routed",57.652871641791,13,12,true},
 ["44HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["45AlliancePin"]={"routed",57.652871641791,13,12,true},
 ["45HordePin"]={"routed",57.652871641791,13,12,true},
 ["45HordeQuest"]={"routed",57.652871641791,13,12,true},
 ["47AlliancePin"]={"routed",59.018618905473,15,14,true},
 ["47HordePin"]={"routed",59.018618905473,15,14,true},
 ["47HordeQuest"]={"routed",59.018618905473,15,14,true},
 ["49AlliancePin"]={"routed",55.721393034826,15,14,true},
 ["49HordePin"]={"routed",55.721393034826,15,14,true},
 ["49HordeQuest"]={"routed",45.029699502488,9,8,false},
 ["51AlliancePin"]={"routed",62.315844776119,15,14,true},
 ["51HordePin"]={"routed",62.315844776119,15,14,true},
 ["51HordeQuest"]={"routed",62.315844776119,15,14,true},
 ["52AlliancePin"]={"routed",70.573029532525,16,16,true},
 ["52HordePin"]={"routed",70.573029532525,16,16,true},
 ["52HordeQuest"]={"routed",70.573029532525,16,16,true},
 ["53AlliancePin"]={"routed",73.573269651741,17,16,true},
 ["53HordePin"]={"routed",73.573269651741,17,16,true},
 ["53HordeQuest"]={"routed",73.573269651741,17,16,true},
 ["54AlliancePin"]={"routed",73.505585459116,16,16,true},
 ["54HordePin"]={"routed",73.505585459116,16,16,true},
 ["54HordeQuest"]={"routed",73.505585459116,16,16,true},
}
for _,r in ipairs(cases) do
 local key,oid,npc,need,slot
 key,id,oid,npc,need,slot,x,y,z,tx,ty=unpack(r)
 objective={{type="monster",npcID=npc,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live hunt"}}
 if id==7828 then
   local other=slot==1 and {2925,384061} or {2926,384060}
   objective[2]={type="monster",npcID=other[1],objectiveID=other[2],numRequired=15,numFulfilled=15,finished=true,text="Completed second hunt"}
 end
 for _,mode in ipairs({"AlliancePin","HordePin","HordeQuest"}) do
  side=mode=="AlliancePin" and "Alliance" or "Horde"
  pinned,native=mode~="HordeQuest",mode=="HordeQuest"
  AT.CancelQuestWalking();t=t+40;update()
  local a,b=painted()
  local route=AT.snapshot
  local u,v=norm(tm,tx,ty)
  local selected=route and route.selected
  local hit=selected and selected.map==tm and math.abs(selected.x-u)<1.e-7 and math.abs(selected.y-v)<1.e-7
   local e=assert(expected[key..mode]); local yards=route and route.path and route.path.yards or 0
   assert(AT.worldStatus==e[1] and math.abs(yards-e[2])<1e-5 and a==e[3] and b==e[4] and (not not hit)==e[5],key.." "..mode.." packed regression")
 end
end
local restore={[8]=true,[11]=true,[14]=true,[21]=true,[43]=true,[52]=true,[54]=true}
local checked=0
for _,r in ipairs(cases) do
 local key,oid,npc,need,slot
 key,id,oid,npc,need,slot,x,y,z,tx,ty=unpack(r)
 if restore[key] then
  for _,mode in ipairs({"valid","wrong-faction","wrong-build","indoors","instance","wrong-npc","wrong-credit","not-held","finished","missing-waypoint","wrong-target","ready"}) do
   side=mode=="wrong-faction" and "Alliance" or "Horde"
   clientBuild=mode=="wrong-build" and "71140" or "71139"
   indoors,instance=mode=="indoors",mode=="instance"
   pinned,native=false,mode~="missing-waypoint"
   onQuest,ready=mode~="not-held",mode=="ready"
   objective={{type="monster",npcID=mode=="wrong-npc" and 1 or npc,objectiveID=mode=="wrong-credit" and 1 or oid,numRequired=need,numFulfilled=mode=="finished" and need or 1,finished=mode=="finished",text="Native live hunt"}}
   if id==7828 then
    local other=slot==1 and {2925,384061} or {2926,384060}
    objective[2]={type="monster",npcID=other[1],objectiveID=other[2],numRequired=15,numFulfilled=15,finished=true,text="Completed second hunt"}
   end
   tx=r[10]+(mode=="wrong-target" and 23 or 0)
   AT.CancelQuestWalking();t=t+40;update()
   local path=AT.snapshot and AT.snapshot.path
   local used=path and path.questSurveyPhase=="exact-objective-survey" and path.questSurveyItemQuest==id and path.questSurveyItemGoal==oid
   assert(not not used==(mode=="valid"),key.." "..mode.." incorrectly scoped")
   checked=checked+1
  end
 end
end
assert(checked==84)
print("PASS 84 exact Hinterlands quest routing scope checks")
