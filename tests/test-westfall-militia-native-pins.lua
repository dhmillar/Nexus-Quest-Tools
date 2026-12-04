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




id,m,world,tm,mapShown=14,1436,0,1436,1436
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,-11233.6,1163,89.06678009033203,-11225.6,1213.6},
 {-1,-11225.6,1213.6,89.35482025146484,-11233.6,1163},
 {2,-11262,1232.5,94.92391204833984,-11221,1200.2},
 {-2,-11221,1200.2,89.7732925415039,-11262,1232.5},
 {3,-11145,1190.7,70.7069091796875,-11096.3,1170},
 {-3,-11096.3,1170,55.90578842163086,-11145,1190.7},
 {4,-11243.2,1151.2,89.33577728271484,-11221,1200.2},
 {-4,-11221,1200.2,89.7732925415039,-11243.2,1151.2},
 {6,-11243.2,1151.2,89.33577728271484,-11225.6,1213.6},
 {-6,-11225.6,1213.6,89.35482025146484,-11243.2,1151.2},
 {7,-11247.9,1460.9,89.06501770019531,-11241,1394.1},
 {-7,-11241,1394.1,89.58550262451172,-11247.9,1460.9},
 {8,-11262,1232.5,94.92391204833984,-11233.6,1163},
 {-8,-11233.6,1163,89.06678009033203,-11262,1232.5},
 {9,-11221,1200.2,89.7732925415039,-11145,1190.7},
 {-9,-11145,1190.7,70.7069091796875,-11221,1200.2},
 {10,-11247.9,1460.9,89.06501770019531,-11223.7,1387.3},
 {-10,-11223.7,1387.3,89.05045318603516,-11247.9,1460.9},
 {11,-11262,1232.5,94.92391204833984,-11243.2,1151.2},
 {-11,-11243.2,1151.2,89.33577728271484,-11262,1232.5},
 {12,-11225.6,1213.6,89.35482025146484,-11145,1190.7},
 {-12,-11145,1190.7,70.7069091796875,-11225.6,1213.6},
 {14,-11233.6,1163,89.06678009033203,-11145,1190.7},
 {-14,-11145,1190.7,70.7069091796875,-11233.6,1163},
 {16,-11221,1200.2,89.7732925415039,-11115.8,1192.3},
 {-16,-11115.8,1192.3,63.07305908203125,-11221,1200.2},
 {17,-11243.2,1151.2,89.33577728271484,-11145,1190.7},
 {-17,-11145,1190.7,70.7069091796875,-11243.2,1151.2},
 {19,-11225.6,1213.6,89.35482025146484,-11115.8,1192.3},
 {-19,-11115.8,1192.3,63.07305908203125,-11225.6,1213.6},
 {24,-11233.6,1163,89.06678009033203,-11115.8,1192.3},
 {-24,-11115.8,1192.3,63.07305908203125,-11233.6,1163},
 {27,-11262,1232.5,94.92391204833984,-11145,1190.7},
 {-27,-11145,1190.7,70.7069091796875,-11262,1232.5},

}
local expect={
 ["1:Alliance:false"]={"routed",51.058419900498,13,12,true},
 ["1:Alliance:true"]={"routed",51.058419900498,13,12,true},
 ["1:Horde:true"]={"routed",51.058419900498,13,12,true},
 ["-1:Alliance:false"]={"routed",51.058419900498,13,12,true},
 ["-1:Alliance:true"]={"routed",51.058419900498,13,12,true},
 ["-1:Horde:true"]={"routed",51.058419900498,13,12,true},
 ["2:Alliance:false"]={"routed",57.652871641791,13,12,true},
 ["2:Alliance:true"]={"routed",57.652871641791,13,12,true},
 ["2:Horde:true"]={"routed",57.652871641791,13,12,true},
 ["-2:Alliance:false"]={"routed",57.652871641791,13,12,true},
 ["-2:Alliance:true"]={"routed",57.652871641791,13,12,true},
 ["-2:Horde:true"]={"routed",57.652871641791,13,12,true},
 ["3:Alliance:false"]={"routed",57.379116158098,18,18,true},
 ["3:Alliance:true"]={"routed",57.379116158098,18,18,true},
 ["3:Horde:true"]={"routed",57.379116158098,18,18,true},
 ["-3:Alliance:false"]={"routed",57.379116158098,18,18,true},
 ["-3:Alliance:true"]={"routed",57.379116158098,18,18,true},
 ["-3:Horde:true"]={"routed",57.379116158098,18,18,true},
 ["4:Alliance:false"]={"routed",57.652871641791,13,12,true},
 ["4:Alliance:true"]={"routed",57.652871641791,13,12,true},
 ["4:Horde:true"]={"routed",57.652871641791,13,12,true},
 ["-4:Alliance:false"]={"arrival",0,0,0,false},
 ["-4:Alliance:true"]={"routed",46.395446766169,11,10,true},
 ["-4:Horde:true"]={"routed",46.395446766169,11,10,true},
 ["6:Alliance:false"]={"routed",70.276043781095,17,16,true},
 ["6:Alliance:true"]={"routed",70.276043781095,17,16,true},
 ["6:Horde:true"]={"routed",70.276043781095,17,16,true},
 ["-6:Alliance:false"]={"arrival",0,0,0,false},
 ["-6:Alliance:true"]={"routed",59.018618905473,15,14,true},
 ["-6:Horde:true"]={"routed",59.018618905473,15,14,true},
 ["7:Alliance:false"]={"routed",66.978817910448,17,16,true},
 ["7:Alliance:true"]={"routed",66.978817910448,17,16,true},
 ["7:Horde:true"]={"routed",66.978817910448,17,16,true},
 ["-7:Alliance:false"]={"routed",66.978817910448,17,16,true},
 ["-7:Alliance:true"]={"routed",66.978817910448,17,16,true},
 ["-7:Horde:true"]={"routed",66.978817910448,17,16,true},
 ["8:Alliance:false"]={"routed",89.493667661692,21,20,true},
 ["8:Alliance:true"]={"routed",89.493667661692,21,20,true},
 ["8:Horde:true"]={"routed",89.493667661692,21,20,true},
 ["-8:Alliance:false"]={"routed",89.493667661692,21,20,true},
 ["-8:Alliance:true"]={"routed",89.493667661692,21,20,true},
 ["-8:Horde:true"]={"routed",89.493667661692,21,20,true},
 ["9:Alliance:false"]={"arrival",0,0,0,false},
 ["9:Alliance:true"]={"routed",71.641791044776,19,18,true},
 ["9:Horde:true"]={"routed",71.641791044776,19,18,true},
 ["-9:Alliance:false"]={"routed",82.833575568928,16,16,true},
 ["-9:Alliance:true"]={"routed",82.833575568928,16,16,true},
 ["-9:Horde:true"]={"routed",82.833575568928,16,16,true},
 ["10:Alliance:false"]={"routed",240.73744875622,39,58,false},
 ["10:Alliance:true"]={"routed",81.533468656716,19,18,true},
 ["10:Horde:true"]={"routed",81.533468656716,19,18,true},
 ["-10:Alliance:false"]={"routed",86.540016118865,16,16,true},
 ["-10:Alliance:true"]={"routed",86.540016118865,16,16,true},
 ["-10:Horde:true"]={"routed",86.540016118865,16,16,true},
 ["11:Alliance:false"]={"routed",31.8407960199,9,8,false},
 ["11:Alliance:true"]={"routed",97.453866666667,23,22,true},
 ["11:Horde:true"]={"routed",97.453866666667,23,22,true},
 ["-11:Alliance:false"]={"routed",108.71129154229,25,24,true},
 ["-11:Alliance:true"]={"routed",108.71129154229,25,24,true},
 ["-11:Horde:true"]={"routed",108.71129154229,25,24,true},
 ["12:Alliance:false"]={"arrival",0,0,0,false},
 ["12:Alliance:true"]={"routed",86.196441791045,21,20,true},
 ["12:Horde:true"]={"routed",86.196441791045,21,20,true},
 ["-12:Alliance:false"]={"routed",91.409318522131,16,16,true},
 ["-12:Alliance:true"]={"routed",91.409318522131,16,16,true},
 ["-12:Horde:true"]={"routed",91.409318522131,16,16,true},
 ["14:Alliance:false"]={"arrival",0,0,0,false},
 ["14:Alliance:true"]={"routed",100.75109253731,23,22,true},
 ["14:Horde:true"]={"routed",100.75109253731,23,22,true},
 ["-14:Alliance:false"]={"routed",112.02779308314,28,28,true},
 ["-14:Alliance:true"]={"routed",112.02779308314,28,28,true},
 ["-14:Horde:true"]={"routed",112.02779308314,28,28,true},
 ["16:Alliance:false"]={"routed",106.77981293532,27,26,true},
 ["16:Alliance:true"]={"routed",106.77981293532,27,26,true},
 ["16:Horde:true"]={"routed",106.77981293532,27,26,true},
 ["-16:Alliance:false"]={"routed",106.77981293532,27,26,true},
 ["-16:Alliance:true"]={"routed",106.77981293532,27,26,true},
 ["-16:Horde:true"]={"routed",106.77981293532,27,26,true},
 ["17:Alliance:false"]={"arrival",0,0,0,false},
 ["17:Alliance:true"]={"routed",119.96871641791,27,26,true},
 ["17:Horde:true"]={"routed",119.96871641791,27,26,true},
 ["-17:Alliance:false"]={"routed",127.55057458877,30,30,true},
 ["-17:Alliance:true"]={"routed",127.55057458877,30,30,true},
 ["-17:Horde:true"]={"routed",127.55057458877,30,30,true},
 ["19:Alliance:false"]={"routed",121.33446368159,29,28,true},
 ["19:Alliance:true"]={"routed",121.33446368159,29,28,true},
 ["19:Horde:true"]={"routed",121.33446368159,29,28,true},
 ["-19:Alliance:false"]={"routed",121.33446368159,29,28,true},
 ["-19:Alliance:true"]={"routed",121.33446368159,29,28,true},
 ["-19:Horde:true"]={"routed",121.33446368159,29,28,true},
 ["24:Alliance:false"]={"routed",133.9576358209,33,32,true},
 ["24:Alliance:true"]={"routed",133.9576358209,33,32,true},
 ["24:Horde:true"]={"routed",133.9576358209,33,32,true},
 ["-24:Alliance:false"]={"routed",133.9576358209,33,32,true},
 ["-24:Alliance:true"]={"routed",133.9576358209,33,32,true},
 ["-24:Horde:true"]={"routed",133.9576358209,33,32,true},
 ["27:Alliance:false"]={"routed",31.8407960199,9,8,false},
 ["27:Alliance:true"]={"routed",124.63168955224,29,28,true},
 ["27:Horde:true"]={"routed",124.63168955224,29,28,true},
 ["-27:Alliance:false"]={"routed",134.72733678135,20,20,true},
 ["-27:Alliance:true"]={"routed",134.72733678135,20,20,true},
 ["-27:Horde:true"]={"routed",134.72733678135,20,20,true},
}
for _,r in ipairs(cases)do
 local key
 key,x,y,z,tx,ty=unpack(r)
 for _,fac in ipairs({"Alliance","Horde"}) do
  for _,pin in ipairs({false,true}) do
   if pin or fac=="Alliance" then
    side,pinned,native=fac,pin,not pin
    objective={
      {type="monster",npcID=122,objectiveID=379978,numRequired=15,numFulfilled=1,finished=false,text="Defias Highwayman: 1/15"},
      {type="monster",npcID=121,objectiveID=379979,numRequired=5,numFulfilled=5,finished=true,text="Defias Pathstalker: 5/5"},
      {type="monster",npcID=449,objectiveID=379980,numRequired=5,numFulfilled=5,finished=true,text="Defias Knuckleduster: 5/5"},
    }
    AT.CancelQuestWalking();t=t+40;update()
    local a,b=painted()
    local route=AT.snapshot
    local u,v=norm(tm,tx,ty)
    local selected=route and route.selected
    local hit=selected and selected.map==tm and math.abs(selected.x-u)<1.e-7 and math.abs(selected.y-v)<1.e-7
    
    local expected=assert(expect[key..":"..fac..":"..tostring(pin)])
    local yards=route and route.path and route.path.yards or 0
    assert(AT.worldStatus==expected[1] and math.abs(yards-expected[2])<.001 and a==expected[3] and b==expected[4] and (not not hit)==expected[5],key..":"..fac..":"..tostring(pin))
    if key==3 and fac=="Alliance" and not pin then
     for test=1,6 do
      objective[1].npcID=(test==1 and 123 or 122)
      objective[1].numFulfilled=test==2 and 15 or 1
      objective[1].finished=test==2
      clientBuild=test==3 and "71140" or "71139"
      indoors=test==4
      instance=test==5
      side=test==6 and "Horde" or fac
      AT.CancelQuestWalking();t=t+40;update()
      local bad=AT.snapshot and AT.snapshot.path
      assert(not bad or bad.questSurveyItemGoal~=379978,"invalid credit/floor context accepted: "..test)
     end
     side,clientBuild,indoors,instance=fac,"71139",false,false
     objective[1].npcID,objective[1].numFulfilled,objective[1].finished=122,1,false
    end

   end
  end
 end
end

print("PASS 24 restored exact Westfall map-pin and Alliance quest cases, 78 preserved outcomes and six active phase/build probes")
