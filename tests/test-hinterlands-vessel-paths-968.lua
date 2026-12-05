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
 {1,7850,383874,19071,10,0,-648.5,-4021.2,238.35110473632812,-627.6,-3955.4},
 {2,7850,383874,19071,10,0,-648.5,-4021.2,238.35110473632812,-601.8,-4164.7},
 {26,7850,383874,19071,10,0,-415.7,-4094.5,174.0728302001953,-376.9,-4157.6},
 {53,7850,383874,19071,10,0,-310,-3970.2,195.3219757080078,-234.6,-3962.1},
 {54,7850,383874,19071,10,0,-310,-3970.2,195.3219757080078,-229.6,-3960.6},
 {62,7850,383874,19071,10,0,-280.9,-4017,174.65139770507812,-222,-4039.6},
 {65,3123,381982,9594,10,0,-27.1,-3550.6,120.09970092773438,71.6,-3581.7},
 {66,3123,381982,9594,10,0,-8,-4088.4,123.08818054199219,30.3,-3942.7},
 {67,3123,381982,9594,10,0,30.3,-3942.7,141.1143341064453,93.8,-3849.8},
 {68,3123,381982,9594,10,0,30.3,-3942.7,141.1143341064453,97.5,-3842.2},
 {69,3123,381982,9594,10,0,30.3,-3942.7,141.1143341064453,166.3,-3859.6},
 {70,3123,381982,9594,10,0,93.8,-3849.8,133.09759521484375,166.3,-3859.6},
 {71,3123,381982,9594,10,0,93.8,-3849.8,133.09759521484375,196.7,-3829.8},
 {72,3123,381982,9594,10,0,93.8,-3849.8,133.09759521484375,247.5,-3833},
 {73,3123,381982,9594,10,0,97.5,-3842.2,131.82679748535156,166.3,-3859.6},
 {74,3123,381982,9594,10,0,97.5,-3842.2,131.82679748535156,196.7,-3829.8},
 {75,3123,381982,9594,10,0,97.5,-3842.2,131.82679748535156,247.5,-3833},
 {76,3123,381982,9594,10,0,166.3,-3859.6,132.9154052734375,196.7,-3829.8},
 {77,3123,381982,9594,10,0,166.3,-3859.6,132.9154052734375,247.5,-3833},
 {78,3123,381982,9594,10,0,166.3,-3859.6,132.9154052734375,258.3,-3954.6},
 {79,3123,381982,9594,10,0,196.7,-3829.8,134.99757385253906,247.5,-3833},
 {80,3123,381982,9594,10,0,196.7,-3829.8,134.99757385253906,258.3,-3954.6},
 {81,3123,381982,9594,10,0,247.5,-3833,140.89500427246094,258.3,-3954.6},
 {82,7816,384271,19023,1,0,-27.3,-4669.7,10.609435081481934,130.9,-4716.8},
}
local expected={
 ["1AlliancePin"]={"provider_missing",0,0,0,false},
 ["1HordePin"]={"routed",125.94463961395,110,110,true},
 ["1AllianceQuest"]={"provider_missing",0,0,0,false},
 ["1HordeQuest"]={"routed",125.94463961395,110,110,true},
 ["2AlliancePin"]={"provider_missing",0,0,0,false},
 ["2HordePin"]={"routed",172.20581104486,148,148,true},
 ["2AllianceQuest"]={"provider_missing",0,0,0,false},
 ["2HordeQuest"]={"routed",172.20581104486,148,148,true},
 ["26AlliancePin"]={"provider_missing",0,0,0,false},
 ["26HordePin"]={"routed",80.100837839646,62,62,true},
 ["26AllianceQuest"]={"provider_missing",0,0,0,false},
 ["26HordeQuest"]={"routed",80.100837839646,62,62,true},
 ["53AlliancePin"]={"provider_missing",0,0,0,false},
 ["53HordePin"]={"routed",84.965029702926,74,74,true},
 ["53AllianceQuest"]={"provider_missing",0,0,0,false},
 ["53HordeQuest"]={"routed",84.965029702926,74,74,true},
 ["54AlliancePin"]={"provider_missing",0,0,0,false},
 ["54HordePin"]={"routed",89.503773231706,78,78,true},
 ["54AllianceQuest"]={"provider_missing",0,0,0,false},
 ["54HordeQuest"]={"routed",89.503773231706,78,78,true},
 ["62AlliancePin"]={"provider_missing",0,0,0,false},
 ["62HordePin"]={"routed",71.068676840184,60,60,true},
 ["62AllianceQuest"]={"provider_missing",0,0,0,false},
 ["62HordeQuest"]={"routed",71.068676840184,60,60,true},
 ["65AlliancePin"]={"routed",105.41406567164,25,24,true},
 ["65HordePin"]={"routed",105.41406567164,25,24,true},
 ["65AllianceQuest"]={"routed",105.41406567164,25,24,true},
 ["65HordeQuest"]={"routed",105.41406567164,25,24,true},
 ["66AlliancePin"]={"routed",159.76971144279,37,36,true},
 ["66HordePin"]={"routed",159.76971144279,37,36,true},
 ["66AllianceQuest"]={"routed",159.76971144279,37,36,true},
 ["66HordeQuest"]={"routed",159.76971144279,37,36,true},
 ["67AlliancePin"]={"routed",121.90019502488,25,24,true},
 ["67HordePin"]={"routed",121.90019502488,25,24,true},
 ["67AllianceQuest"]={"routed",121.90019502488,25,24,true},
 ["67HordeQuest"]={"routed",121.90019502488,25,24,true},
 ["68AlliancePin"]={"routed",133.1576199005,27,26,true},
 ["68HordePin"]={"routed",133.1576199005,27,26,true},
 ["68AllianceQuest"]={"routed",133.1576199005,27,26,true},
 ["68HordeQuest"]={"routed",133.1576199005,27,26,true},
 ["69AlliancePin"]={"routed",168.29564179104,35,34,true},
 ["69HordePin"]={"routed",168.29564179104,35,34,true},
 ["69AllianceQuest"]={"routed",863.33016517413,39,202,false},
 ["69HordeQuest"]={"routed",170.57586900869,132,132,true},
 ["70AlliancePin"]={"routed",78.23624278607,19,18,true},
 ["70HordePin"]={"routed",78.23624278607,19,18,true},
 ["70AllianceQuest"]={"routed",741.42997014925,39,178,false},
 ["70HordeQuest"]={"routed",76.964344322226,70,70,true},
 ["71AlliancePin"]={"routed",110.07703880597,27,26,true},
 ["71HordePin"]={"routed",110.07703880597,27,26,true},
 ["71AllianceQuest"]={"routed",110.07703880597,27,26,true},
 ["71HordeQuest"]={"routed",110.07703880597,27,26,true},
 ["72AlliancePin"]={"routed",165.7984318408,39,40,true},
 ["72HordePin"]={"routed",165.7984318408,39,40,true},
 ["72AllianceQuest"]={"routed",165.7984318408,39,40,true},
 ["72HordeQuest"]={"routed",165.7984318408,39,40,true},
 ["73AlliancePin"]={"routed",73.573269651741,17,16,true},
 ["73HordePin"]={"routed",73.573269651741,17,16,true},
 ["73AllianceQuest"]={"routed",730.17254527363,39,176,false},
 ["73HordeQuest"]={"routed",76.392591200972,68,68,true},
 ["74AlliancePin"]={"routed",98.819613930348,25,24,true},
 ["74HordePin"]={"routed",98.819613930348,25,24,true},
 ["74AllianceQuest"]={"routed",98.819613930348,25,24,true},
 ["74HordeQuest"]={"routed",98.819613930348,25,24,true},
 ["75AlliancePin"]={"routed",154.54100696517,39,38,true},
 ["75HordePin"]={"routed",154.54100696517,39,38,true},
 ["75AllianceQuest"]={"routed",154.54100696517,39,38,true},
 ["75HordeQuest"]={"routed",154.54100696517,39,38,true},
 ["76AlliancePin"]={"provider_missing",0,0,0,false},
 ["76HordePin"]={"routed",43.533239129505,32,32,true},
 ["76AllianceQuest"]={"provider_missing",0,0,0,false},
 ["76HordeQuest"]={"routed",43.533239129505,32,32,true},
 ["77AlliancePin"]={"provider_missing",0,0,0,false},
 ["77HordePin"]={"routed",93.170689447448,80,80,true},
 ["77AllianceQuest"]={"provider_missing",0,0,0,false},
 ["77HordeQuest"]={"routed",93.170689447448,80,80,true},
 ["78AlliancePin"]={"provider_missing",0,0,0,false},
 ["78HordePin"]={"routed",141.79398985603,26,26,true},
 ["78AllianceQuest"]={"provider_missing",0,0,0,false},
 ["78HordeQuest"]={"routed",141.79398985603,26,26,true},
 ["79AlliancePin"]={"routed",55.721393034826,15,14,true},
 ["79HordePin"]={"routed",55.721393034826,15,14,true},
 ["79AllianceQuest"]={"routed",55.721393034826,15,14,true},
 ["79HordeQuest"]={"routed",55.721393034826,15,14,true},
 ["80AlliancePin"]={"routed",145.7807920398,31,30,true},
 ["80HordePin"]={"routed",145.7807920398,31,30,true},
 ["80AllianceQuest"]={"routed",145.7807920398,31,30,true},
 ["80HordeQuest"]={"routed",145.7807920398,31,30,true},
 ["81AlliancePin"]={"routed",122.70021094527,31,30,true},
 ["81HordePin"]={"routed",122.70021094527,31,30,true},
 ["81AllianceQuest"]={"routed",122.70021094527,31,30,true},
 ["81HordeQuest"]={"routed",122.70021094527,31,30,true},
 ["82AlliancePin"]={"routed",178.98733532338,39,40,true},
 ["82HordePin"]={"routed",178.98733532338,39,40,true},
 ["82AllianceQuest"]={"routed",178.98733532338,39,40,true},
 ["82HordeQuest"]={"routed",178.98733532338,39,40,true},
}
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false,text="Native live objective"}}
 local other={
 [7850]={{type="item",itemID=19071,objectiveID=383874,numRequired=10,numFulfilled=10,finished=true}},
 [3123]={{type="item",itemID=9594,objectiveID=381982,numRequired=10,numFulfilled=10,finished=true},{type="item",itemID=9618,objectiveID=381983,numRequired=1,numFulfilled=1,finished=true}},
 [7816]={{type="item",itemID=19023,objectiveID=384271,numRequired=1,numFulfilled=1,finished=true}},
 }
 for _,entry in ipairs(other[id] or {}) do if entry.objectiveID~=oid then objective[#objective+1]=entry end end
 for _,mode in ipairs({"AlliancePin","HordePin","AllianceQuest","HordeQuest"}) do
  side=mode:find("Alliance",1,true) and "Alliance" or "Horde"
  pinned=mode:find("Pin",1,true)~=nil;native=not pinned
  AT.CancelQuestWalking();t=t+40;update()
  local a,b=painted()
  local route=AT.snapshot
  local u,v=norm(tm,tx,ty)
  local selected=route and route.selected
  local hit=selected and selected.map==tm and math.abs(selected.x-u)<1.e-7 and math.abs(selected.y-v)<1.e-7
  local e=assert(expected[key..mode]);local yd=route and route.path and route.path.yards or 0
  assert(AT.worldStatus==e[1] and math.abs(yd-e[2])<1.e-5 and a==e[3] and b==e[4] and (not not hit)==e[5],key.." "..mode.." Hinterlands vessel directions")
 end
end
io.flush()
local scoped={[1]=true,[2]=true,[26]=true,[53]=true,[54]=true,[62]=true,[69]=true,[70]=true,[73]=true,[76]=true,[77]=true}
local checks=0
for _,r in ipairs(cases) do
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(r)
 if scoped[key] then
  for _,state in ipairs({"normal","wrong-faction","wrong-build","indoors","instance","wrong-credit","wrong-counter","wrong-count","already-finished","not-held","missing-marker","wrong-coordinate","ready","duplicate"}) do
   side=state=="wrong-faction" and "Alliance" or "Horde"
   clientBuild=state=="wrong-build" and "71140" or "71139"
   indoors,instance=state=="indoors",state=="instance"
   onQuest,ready=state~="not-held",state=="ready"
   pinned,native=false,state~="missing-marker"
   tx=r[10]+(state=="wrong-coordinate" and 23 or 0)
   local who=state=="wrong-credit" and 1 or credit
   objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and who or nil,itemID=monster==0 and who or nil,
    objectiveID=state=="wrong-counter" and 100 or oid,numRequired=state=="wrong-count" and need+1 or need,
    numFulfilled=state=="already-finished" and need or 1,finished=state=="already-finished"}}
   if state=="duplicate" then objective[2]=objective[1] end
   AT.CancelQuestWalking();t=t+40;update()
   local p=AT.snapshot and AT.snapshot.path
   local proof=p and p.questSurveyPhase=="exact-objective-survey" and p.questSurveyItemQuest==id and p.questSurveyItemGoal==oid
   assert(not not proof==(state=="normal"),key.." "..state.." Hinterlands vessel proof scope")
   checks=checks+1
  end
 end
end
assert(checks==154)
print("PASS Hinterlands: 16 blank cases restored, three exact route improvements, 77 unchanged, 154 exact quest scope guards")
