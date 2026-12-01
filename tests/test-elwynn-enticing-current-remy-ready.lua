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
local chart={[1419]={1419,0,3,1415,-12800,-4591.6665039062,-10566.666015625,-1241.6666259766},[1411]={1411,1,3,1414,-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297},[1412]={1412,1,3,1414,-3835.416015625,-3675.0,266.666015625,2479.1669921875},[1413]={1413,1,3,1414,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},[1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},[1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},[1416]={1416,0,3,1415,-366.66665649414,-2016.6666259766,1500.0,783.33331298828},[1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},[1418]={1418,0,3,1415,-7547.9165039062,-4566.6665039062,-5889.5830078125,-2079.1665039062},[1420]={1420,0,3,1415,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531},[1421]={1421,0,3,1415,-1133.3332519531,-750.0,1666.6666259766,3449.9997558594},[1423]={1423,0,3,1415,825.0,-6558.333984375,3691.6669921875,-2256.25},[1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766},[1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},[1428]={1428,0,3,1415,-8983.3330078125,-3195.8332519531,-7031.2495117188,-266.66665649414},[1429]={1429,0,3,1415,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766},[1431]={1431,0,3,1415,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828},[1432]={1432,0,3,1415,-6327.0830078125,-4752.0830078125,-4487.5,-1993.7498779297},[1433]={1433,0,3,1415,-10022.916015625,-3852.083984375,-8575.0,-1681.25},[1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531},[1435]={1435,0,3,1415,-11150.0,-4516.6665039062,-9620.8330078125,-2222.9165039062},[1436]={1436,0,3,1415,-11733.333007812,-483.33331298828,-9400.0,3016.6665039062},[1437]={1437,0,3,1415,-4904.1665039062,-4525.0,-2147.9165039062,-389.58331298828},[1438]={1438,1,3,1414,8437.5,-1277.0832519531,11831.25,3814.5832519531},[1439]={1439,1,3,1414,3966.6665039062,-3608.3332519531,8333.3330078125,2941.6665039062},[1440]={1440,1,3,1414,829.16662597656,-4066.6665039062,4672.9165039062,1699.9998779297},[1441]={1441,1,3,1414,-6899.9995117188,-4833.3330078125,-3966.6665039062,-433.33331298828},[1442]={1442,1,3,1414,-339.58331298828,-1637.4998779297,2916.6665039062,3245.8332519531},[1443]={1443,1,3,1414,-2545.8332519531,-262.5,452.08331298828,4233.3330078125},[1444]={1444,1,3,1414,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},[1445]={1445,1,3,1414,-5533.3330078125,-6225.0,-2033.3332519531,-974.99993896484},[1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121},[1447]={1447,1,3,1414,1960.4166259766,-8347.916015625,5341.6665039062,-3277.0832519531},[1448]={1448,1,3,1414,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766},[1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},[1450]={1450,1,3,1414,6952.0830078125,-3689.5832519531,8491.666015625,-1381.25},[1452]={1452,1,3,1414,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414},[1453]={1453,0,3,1415,-9154.169921875,-14.58399963379,-7995.830078125,1722.9200439453},[1454]={1454,1,3,1414,1338.4605712891,-5083.2055664062,2273.8771972656,-3680.6010742188},[1455]={1455,0,3,1415,-5096.845703125,-1504.2164306641,-4569.2412109375,-713.59136962891},[1456]={1456,1,3,1414,-1545.8332519531,-527.08331298828,-849.99993896484,516.66662597656},[1457]={1457,1,3,1414,9532.5869140625,1880.0295410156,10238.31640625,2938.3627929688},[1458]={1458,0,3,1415,1237.8411865234,-86.18240356445,1877.9453125,873.19262695313},[2482]={2482,1,3,1414,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},[2521]={2521,2991,3,947,1247.9169921875,-1331.25,4956.25,4231.25},[2548]={2548,0,3,1415,-9700.0,-6741.666015625,-6466.666015625,-1891.666015625},[2652]={2652,1,3,1414,-3266.666015625,-25.0,-1900.0,2025.0}}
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


local rows={{17,99130,-10018.4,85.5,33.9106330871582,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{19,99130,-9996.4,94.4,35.215606689453125,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{21,99130,-9965.9,88,33.37440872192383,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{23,99130,-9955,85.7,33.00801086425781,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{25,99130,-9933.8,40.2,32.71449279785156,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{27,99130,-9881.8,114.4,32.54416275024414,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{29,99130,-10009,68.4,34.75904083251953,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{31,99130,-9970.6,59.5,34.09769058227539,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{33,99130,-9963.4,56.8,33.559486389160156,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{35,99130,-9951.8,31.8,33.067726135253906,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{37,99130,-9925.2,348.7,34.390830993652344,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{39,99130,-9917.6,376.2,34.99198913574219,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{41,99130,-9904.5,390.7,35.29094696044922,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{45,99130,-9886,396.1,35.268272399902344,-9494.8,69.6,56.32847213745117,1429,1429,{{479454,286215,6,0},{479453,286214,18,0}}},{47,91772,-9201.7,-77.9,74.99054718017578,-9468.3,72.8,56.5672721862793,1429,1429,{{463417,563442,6,0},{463416,247970,1,0}}},{48,91772,-9154.9,-55.3,79.37562561035156,-9468.3,72.8,56.5672721862793,1429,1429,{{463417,563442,6,0},{463416,247970,1,0}}},{49,91772,-9116.7,-37.9,85.45335388183594,-9468.3,72.8,56.5672721862793,1429,1429,{{463417,563442,6,0},{463416,247970,1,0}}},{50,91772,-9000.4,-124,85.22645568847656,-9468.3,72.8,56.5672721862793,1429,1429,{{463417,563442,6,0},{463416,247970,1,0}}},{51,91775,-9877.7,195.2,16.20163345336914,-9468.3,72.8,56.5672721862793,1429,1429,{{463425,248002,1,0},{463426,248001,6,0}}},{52,91775,-9860.5,198.9,16.097782135009766,-9468.3,72.8,56.5672721862793,1429,1429,{{463425,248002,1,0},{463426,248001,6,0}}},{55,91775,-9833.3,217.9,15.796415328979492,-9468.3,72.8,56.5672721862793,1429,1429,{{463425,248002,1,0},{463426,248001,6,0}}}}
m,tm,mapShown,world=1434,1434,1434,0
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function sample()
 AT.CancelQuestWalking(); t=t+40;update()
 local a,b=painted();local p=AT.snapshot and AT.snapshot.path
 local d=AT.snapshot and AT.snapshot.selected
 local nx,ny=norm(tm,tx,ty)
 local hit=d and d.map==tm and nx and math.abs(d.x-nx)<1e-7 and math.abs(d.y-ny)<1e-7
 return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit
end
local function setup(r, faction, mode)
 local _,q,X,Y,Z,TX,TY,TZ,M,TM,obs=unpack(r); m,tm,mapShown=M,TM,TM
 side,id,x,y,z,tx,ty=faction,q,X,Y,Z,TX,TY
 objective={}
 pinned=mode=="pin" or mode=="reverse"
 ready=mode=="typed" or mode=="fallback"
 native=mode=="typed" or mode=="active"
 if mode=="reverse" then x,y,z,tx,ty,m,tm,mapShown=TX,TY,TZ,X,Y,TM,M,M end
 for i,o in ipairs(obs) do
  local done=ready or i~=1
  objective[i]={type=o[4]==1 and "monster" or "item",objectiveID=o[1],itemID=o[4]==0 and o[2] or nil,creatureID=o[4]==1 and o[2] or nil,numRequired=o[3],numFulfilled=done and o[3] or 0,finished=done}
 end
end






local expected={["17:Alliance:typed"]={"routed",604.72823599226,16,72,99130,true},
["17:Alliance:pin"]={"routed",604.72823599226,16,72,-1,true},
["17:Alliance:fallback"]={"provider_missing",0,0,0,99130,false},
["17:Alliance:active"]={"provider_missing",0,0,0,99130,false},
["17:Alliance:reverse"]={"routed",530.60183880597,39,130,-1,true},
["17:Horde:typed"]={"provider_missing",0,0,0,99130,false},
["17:Horde:pin"]={"provider_missing",0,0,0,-1,false},
["17:Horde:fallback"]={"provider_missing",0,0,0,99130,false},
["17:Horde:active"]={"provider_missing",0,0,0,99130,false},
["17:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["19:Alliance:typed"]={"routed",511.38421492537,39,126,99130,true},
["19:Alliance:pin"]={"routed",511.38421492537,39,126,-1,true},
["19:Alliance:fallback"]={"routed",508.08698905473,39,126,99130,false},
["19:Alliance:active"]={"routed",511.38421492537,39,126,99130,true},
["19:Alliance:reverse"]={"routed",511.38421492537,39,126,-1,true},
["19:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["19:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["19:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["19:Horde:active"]={"routed",65.613070646766,15,14,99130,false},
["19:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["21:Alliance:typed"]={"routed",479.54341890547,39,118,99130,true},
["21:Alliance:pin"]={"routed",479.54341890547,39,118,-1,true},
["21:Alliance:fallback"]={"routed",476.24619303483,39,118,99130,false},
["21:Alliance:active"]={"routed",479.54341890547,39,118,99130,true},
["21:Alliance:reverse"]={"routed",479.54341890547,39,118,-1,true},
["21:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["21:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["21:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["21:Horde:active"]={"routed",59.018618905473,15,14,99130,false},
["21:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["23:Alliance:typed"]={"routed",474.88044577114,39,116,99130,true},
["23:Alliance:pin"]={"routed",474.88044577114,39,116,-1,true},
["23:Alliance:fallback"]={"routed",471.5832199005,39,116,99130,false},
["23:Alliance:active"]={"routed",474.88044577114,39,116,99130,true},
["23:Alliance:reverse"]={"routed",474.88044577114,39,116,-1,true},
["23:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["23:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["23:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["23:Horde:active"]={"routed",70.276043781095,17,16,99130,false},
["23:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["25:Alliance:typed"]={"routed",460.89152636816,39,110,99130,true},
["25:Alliance:pin"]={"routed",460.89152636816,39,110,-1,true},
["25:Alliance:fallback"]={"routed",457.59430049751,39,110,99130,false},
["25:Alliance:active"]={"routed",460.89152636816,39,110,99130,true},
["25:Alliance:reverse"]={"routed",460.89152636816,39,110,-1,true},
["25:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["25:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["25:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["25:Horde:active"]={"routed",119.96871641791,27,26,99130,false},
["25:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["27:Alliance:typed"]={"routed",409.83310646766,39,98,99130,true},
["27:Alliance:pin"]={"routed",409.83310646766,39,98,-1,true},
["27:Alliance:fallback"]={"routed",406.53588059701,39,98,99130,false},
["27:Alliance:active"]={"routed",409.83310646766,39,98,99130,true},
["27:Alliance:reverse"]={"routed",409.83310646766,39,98,-1,true},
["27:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["27:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["27:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["27:Horde:active"]={"routed",100.75109253731,23,22,99130,false},
["27:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["29:Alliance:typed"]={"routed",530.60183880597,39,130,99130,true},
["29:Alliance:pin"]={"routed",530.60183880597,39,130,-1,true},
["29:Alliance:fallback"]={"routed",527.30461293532,39,130,99130,false},
["29:Alliance:active"]={"routed",530.60183880597,39,130,99130,true},
["29:Alliance:reverse"]={"routed",522.641639801,39,128,-1,true},
["29:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["29:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["29:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["29:Horde:active"]={"routed",96.088119402985,21,20,99130,false},
["29:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["31:Alliance:typed"]={"routed",494.09806965174,39,120,99130,true},
["31:Alliance:pin"]={"routed",494.09806965174,39,120,-1,true},
["31:Alliance:fallback"]={"routed",490.80084378109,39,120,99130,false},
["31:Alliance:active"]={"routed",494.09806965174,39,120,99130,true},
["31:Alliance:reverse"]={"routed",494.09806965174,39,120,-1,true},
["31:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["31:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["31:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["31:Horde:active"]={"routed",87.562189054726,23,22,99130,false},
["31:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["33:Alliance:typed"]={"routed",486.13787064677,39,118,99130,true},
["33:Alliance:pin"]={"routed",486.13787064677,39,118,-1,true},
["33:Alliance:fallback"]={"routed",482.84064477612,39,118,99130,false},
["33:Alliance:active"]={"routed",486.13787064677,39,118,99130,true},
["33:Alliance:reverse"]={"routed",486.13787064677,39,118,-1,true},
["33:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["33:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["33:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["33:Horde:active"]={"routed",90.859414925373,23,22,99130,false},
["33:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["35:Alliance:typed"]={"routed",491.36657512438,39,116,99130,true},
["35:Alliance:pin"]={"routed",491.36657512438,39,116,-1,true},
["35:Alliance:fallback"]={"routed",488.06934925373,39,116,99130,false},
["35:Alliance:active"]={"routed",491.36657512438,39,116,99130,true},
["35:Alliance:reverse"]={"routed",491.36657512438,39,116,-1,true},
["35:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["35:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["35:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["35:Horde:active"]={"routed",125.99743681592,31,30,99130,false},
["35:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["37:Alliance:typed"]={"routed",545.25365174129,39,108,99130,true},
["37:Alliance:pin"]={"routed",545.25365174129,39,108,-1,true},
["37:Alliance:fallback"]={"routed",541.95642587065,39,108,99130,false},
["37:Alliance:active"]={"routed",545.25365174129,39,108,99130,true},
["37:Alliance:reverse"]={"routed",545.25365174129,39,108,-1,true},
["37:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["37:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["37:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["37:Horde:active"]={"routed",33.772274626866,7,6,99130,false},
["37:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["39:Alliance:typed"]={"routed",550.48235621891,39,106,99130,true},
["39:Alliance:pin"]={"routed",550.48235621891,39,106,-1,true},
["39:Alliance:fallback"]={"routed",547.18513034826,39,106,99130,false},
["39:Alliance:active"]={"routed",550.48235621891,39,106,99130,true},
["39:Alliance:reverse"]={"routed",550.48235621891,39,106,-1,true},
["39:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["39:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["39:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["39:Horde:active"]={"arrival",0,0,0,99130,false},
["39:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["41:Alliance:typed"]={"routed",549.11660895522,39,104,99130,true},
["41:Alliance:pin"]={"routed",549.11660895522,39,104,-1,true},
["41:Alliance:fallback"]={"routed",545.81938308458,39,104,99130,false},
["41:Alliance:active"]={"routed",549.11660895522,39,104,99130,true},
["41:Alliance:reverse"]={"routed",549.11660895522,39,104,-1,true},
["41:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["41:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["41:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["41:Horde:active"]={"arrival",0,0,0,99130,false},
["41:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["45:Alliance:typed"]={"routed",525.2360119403,39,98,99130,true},
["45:Alliance:pin"]={"routed",525.2360119403,39,98,-1,true},
["45:Alliance:fallback"]={"routed",521.93878606965,39,98,99130,false},
["45:Alliance:active"]={"routed",525.2360119403,39,98,99130,true},
["45:Alliance:reverse"]={"routed",525.2360119403,39,98,-1,true},
["45:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["45:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["45:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["45:Horde:active"]={"arrival",0,0,0,99130,false},
["45:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["47:Alliance:typed"]={"routed",325.33385870647,41,66,91772,true},
["47:Alliance:pin"]={"routed",325.33385870647,41,66,-1,true},
["47:Alliance:fallback"]={"routed",322.03663283582,41,66,91772,false},
["47:Alliance:active"]={"routed",325.33385870647,41,66,91772,true},
["47:Alliance:reverse"]={"routed",330.59245230302,24,32,-1,true},
["47:Horde:typed"]={"offmesh",0,0,0,91772,false},
["47:Horde:pin"]={"offmesh",0,0,0,-1,false},
["47:Horde:fallback"]={"turnin_missing",0,0,0,91772,false},
["47:Horde:active"]={"offmesh",0,0,0,91772,false},
["47:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["48:Alliance:typed"]={"routed",355.2431761194,39,76,91772,true},
["48:Alliance:pin"]={"routed",355.2431761194,39,76,-1,true},
["48:Alliance:fallback"]={"routed",351.94595024876,39,76,91772,false},
["48:Alliance:active"]={"routed",355.2431761194,39,76,91772,true},
["48:Alliance:reverse"]={"routed",366.55935055816,38,62,-1,true},
["48:Horde:typed"]={"offmesh",0,0,0,91772,false},
["48:Horde:pin"]={"offmesh",0,0,0,-1,false},
["48:Horde:fallback"]={"turnin_missing",0,0,0,91772,false},
["48:Horde:active"]={"offmesh",0,0,0,91772,false},
["48:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["49:Alliance:typed"]={"routed",388.44971940299,39,86,91772,true},
["49:Alliance:pin"]={"routed",388.44971940299,39,86,-1,true},
["49:Alliance:fallback"]={"routed",385.15249353234,39,86,91772,false},
["49:Alliance:active"]={"routed",388.44971940299,39,86,91772,true},
["49:Alliance:reverse"]={"routed",405.6477625271,18,52,-1,true},
["49:Horde:typed"]={"hostile_settlement",0,0,0,91772,false},
["49:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["49:Horde:fallback"]={"hostile_settlement",0,0,0,91772,false},
["49:Horde:active"]={"hostile_settlement",0,0,0,91772,false},
["49:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["50:Alliance:typed"]={"routed",574.03150646766,49,126,91772,true},
["50:Alliance:pin"]={"routed",574.03150646766,49,126,-1,true},
["50:Alliance:fallback"]={"routed",570.73428059701,49,126,91772,false},
["50:Alliance:active"]={"routed",574.03150646766,49,126,91772,true},
["50:Alliance:reverse"]={"routed",574.94332847752,22,86,-1,true},
["50:Horde:typed"]={"offmesh",0,0,0,91772,false},
["50:Horde:pin"]={"offmesh",0,0,0,-1,false},
["50:Horde:fallback"]={"turnin_missing",0,0,0,91772,false},
["50:Horde:active"]={"offmesh",0,0,0,91772,false},
["50:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["51:Alliance:typed"]={"routed",482.04062885572,49,112,91775,true},
["51:Alliance:pin"]={"routed",482.04062885572,49,112,-1,true},
["51:Alliance:fallback"]={"routed",482.04062885572,49,112,91775,false},
["51:Alliance:active"]={"routed",482.04062885572,49,112,91775,true},
["51:Alliance:reverse"]={"routed",712.68579710725,18,62,-1,true},
["51:Horde:typed"]={"offmesh",0,0,0,91775,false},
["51:Horde:pin"]={"offmesh",0,0,0,-1,false},
["51:Horde:fallback"]={"turnin_missing",0,0,0,91775,false},
["51:Horde:active"]={"offmesh",0,0,0,91775,false},
["51:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["52:Alliance:typed"]={"routed",470.7832039801,51,110,91775,true},
["52:Alliance:pin"]={"routed",470.7832039801,51,110,-1,true},
["52:Alliance:fallback"]={"routed",470.7832039801,51,110,91775,false},
["52:Alliance:active"]={"routed",470.7832039801,51,110,91775,true},
["52:Alliance:reverse"]={"provider_missing",0,0,0,-1,false},
["52:Horde:typed"]={"offmesh",0,0,0,91775,false},
["52:Horde:pin"]={"offmesh",0,0,0,-1,false},
["52:Horde:fallback"]={"turnin_missing",0,0,0,91775,false},
["52:Horde:active"]={"offmesh",0,0,0,91775,false},
["52:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["55:Alliance:typed"]={"routed",513.88142487562,67,120,91775,true},
["55:Alliance:pin"]={"routed",513.88142487562,67,120,-1,true},
["55:Alliance:fallback"]={"routed",513.88142487562,67,120,91775,false},
["55:Alliance:active"]={"routed",513.88142487562,67,120,91775,true},
["55:Alliance:reverse"]={"routed",748.24336924576,18,62,-1,true},
["55:Horde:typed"]={"offmesh",0,0,0,91775,false},
["55:Horde:pin"]={"offmesh",0,0,0,-1,false},
["55:Horde:fallback"]={"turnin_missing",0,0,0,91775,false},
["55:Horde:active"]={"offmesh",0,0,0,91775,false},
["55:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false}}
local old={["17:Alliance:typed"]={"provider_missing",0,0,0,99130,false},
["17:Alliance:pin"]={"provider_missing",0,0,0,-1,false},
["17:Alliance:fallback"]={"provider_missing",0,0,0,99130,false},
["17:Alliance:active"]={"provider_missing",0,0,0,99130,false},
["17:Alliance:reverse"]={"routed",530.60183880597,39,130,-1,true},
["17:Horde:typed"]={"provider_missing",0,0,0,99130,false},
["17:Horde:pin"]={"provider_missing",0,0,0,-1,false},
["17:Horde:fallback"]={"provider_missing",0,0,0,99130,false},
["17:Horde:active"]={"provider_missing",0,0,0,99130,false},
["17:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["19:Alliance:typed"]={"routed",511.38421492537,39,126,99130,true},
["19:Alliance:pin"]={"routed",511.38421492537,39,126,-1,true},
["19:Alliance:fallback"]={"routed",508.08698905473,39,126,99130,false},
["19:Alliance:active"]={"routed",511.38421492537,39,126,99130,true},
["19:Alliance:reverse"]={"routed",511.38421492537,39,126,-1,true},
["19:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["19:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["19:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["19:Horde:active"]={"routed",65.613070646766,15,14,99130,false},
["19:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["21:Alliance:typed"]={"routed",479.54341890547,39,118,99130,true},
["21:Alliance:pin"]={"routed",479.54341890547,39,118,-1,true},
["21:Alliance:fallback"]={"routed",476.24619303483,39,118,99130,false},
["21:Alliance:active"]={"routed",479.54341890547,39,118,99130,true},
["21:Alliance:reverse"]={"routed",479.54341890547,39,118,-1,true},
["21:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["21:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["21:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["21:Horde:active"]={"routed",59.018618905473,15,14,99130,false},
["21:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["23:Alliance:typed"]={"routed",474.88044577114,39,116,99130,true},
["23:Alliance:pin"]={"routed",474.88044577114,39,116,-1,true},
["23:Alliance:fallback"]={"routed",471.5832199005,39,116,99130,false},
["23:Alliance:active"]={"routed",474.88044577114,39,116,99130,true},
["23:Alliance:reverse"]={"routed",474.88044577114,39,116,-1,true},
["23:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["23:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["23:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["23:Horde:active"]={"routed",70.276043781095,17,16,99130,false},
["23:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["25:Alliance:typed"]={"routed",460.89152636816,39,110,99130,true},
["25:Alliance:pin"]={"routed",460.89152636816,39,110,-1,true},
["25:Alliance:fallback"]={"routed",457.59430049751,39,110,99130,false},
["25:Alliance:active"]={"routed",460.89152636816,39,110,99130,true},
["25:Alliance:reverse"]={"routed",460.89152636816,39,110,-1,true},
["25:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["25:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["25:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["25:Horde:active"]={"routed",119.96871641791,27,26,99130,false},
["25:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["27:Alliance:typed"]={"routed",409.83310646766,39,98,99130,true},
["27:Alliance:pin"]={"routed",409.83310646766,39,98,-1,true},
["27:Alliance:fallback"]={"routed",406.53588059701,39,98,99130,false},
["27:Alliance:active"]={"routed",409.83310646766,39,98,99130,true},
["27:Alliance:reverse"]={"routed",409.83310646766,39,98,-1,true},
["27:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["27:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["27:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["27:Horde:active"]={"routed",100.75109253731,23,22,99130,false},
["27:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["29:Alliance:typed"]={"routed",530.60183880597,39,130,99130,true},
["29:Alliance:pin"]={"routed",530.60183880597,39,130,-1,true},
["29:Alliance:fallback"]={"routed",527.30461293532,39,130,99130,false},
["29:Alliance:active"]={"routed",530.60183880597,39,130,99130,true},
["29:Alliance:reverse"]={"routed",522.641639801,39,128,-1,true},
["29:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["29:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["29:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["29:Horde:active"]={"routed",96.088119402985,21,20,99130,false},
["29:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["31:Alliance:typed"]={"routed",494.09806965174,39,120,99130,true},
["31:Alliance:pin"]={"routed",494.09806965174,39,120,-1,true},
["31:Alliance:fallback"]={"routed",490.80084378109,39,120,99130,false},
["31:Alliance:active"]={"routed",494.09806965174,39,120,99130,true},
["31:Alliance:reverse"]={"routed",494.09806965174,39,120,-1,true},
["31:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["31:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["31:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["31:Horde:active"]={"routed",87.562189054726,23,22,99130,false},
["31:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["33:Alliance:typed"]={"routed",486.13787064677,39,118,99130,true},
["33:Alliance:pin"]={"routed",486.13787064677,39,118,-1,true},
["33:Alliance:fallback"]={"routed",482.84064477612,39,118,99130,false},
["33:Alliance:active"]={"routed",486.13787064677,39,118,99130,true},
["33:Alliance:reverse"]={"routed",486.13787064677,39,118,-1,true},
["33:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["33:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["33:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["33:Horde:active"]={"routed",90.859414925373,23,22,99130,false},
["33:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["35:Alliance:typed"]={"routed",491.36657512438,39,116,99130,true},
["35:Alliance:pin"]={"routed",491.36657512438,39,116,-1,true},
["35:Alliance:fallback"]={"routed",488.06934925373,39,116,99130,false},
["35:Alliance:active"]={"routed",491.36657512438,39,116,99130,true},
["35:Alliance:reverse"]={"routed",491.36657512438,39,116,-1,true},
["35:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["35:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["35:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["35:Horde:active"]={"routed",125.99743681592,31,30,99130,false},
["35:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["37:Alliance:typed"]={"routed",545.25365174129,39,108,99130,true},
["37:Alliance:pin"]={"routed",545.25365174129,39,108,-1,true},
["37:Alliance:fallback"]={"routed",541.95642587065,39,108,99130,false},
["37:Alliance:active"]={"routed",545.25365174129,39,108,99130,true},
["37:Alliance:reverse"]={"routed",545.25365174129,39,108,-1,true},
["37:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["37:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["37:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["37:Horde:active"]={"routed",33.772274626866,7,6,99130,false},
["37:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["39:Alliance:typed"]={"routed",550.48235621891,39,106,99130,true},
["39:Alliance:pin"]={"routed",550.48235621891,39,106,-1,true},
["39:Alliance:fallback"]={"routed",547.18513034826,39,106,99130,false},
["39:Alliance:active"]={"routed",550.48235621891,39,106,99130,true},
["39:Alliance:reverse"]={"routed",550.48235621891,39,106,-1,true},
["39:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["39:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["39:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["39:Horde:active"]={"arrival",0,0,0,99130,false},
["39:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["41:Alliance:typed"]={"routed",549.11660895522,39,104,99130,true},
["41:Alliance:pin"]={"routed",549.11660895522,39,104,-1,true},
["41:Alliance:fallback"]={"routed",545.81938308458,39,104,99130,false},
["41:Alliance:active"]={"routed",549.11660895522,39,104,99130,true},
["41:Alliance:reverse"]={"routed",549.11660895522,39,104,-1,true},
["41:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["41:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["41:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["41:Horde:active"]={"arrival",0,0,0,99130,false},
["41:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["45:Alliance:typed"]={"routed",525.2360119403,39,98,99130,true},
["45:Alliance:pin"]={"routed",525.2360119403,39,98,-1,true},
["45:Alliance:fallback"]={"routed",521.93878606965,39,98,99130,false},
["45:Alliance:active"]={"routed",525.2360119403,39,98,99130,true},
["45:Alliance:reverse"]={"routed",525.2360119403,39,98,-1,true},
["45:Horde:typed"]={"hostile_settlement",0,0,0,99130,false},
["45:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["45:Horde:fallback"]={"turnin_missing",0,0,0,99130,false},
["45:Horde:active"]={"arrival",0,0,0,99130,false},
["45:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["47:Alliance:typed"]={"routed",325.33385870647,41,66,91772,true},
["47:Alliance:pin"]={"routed",325.33385870647,41,66,-1,true},
["47:Alliance:fallback"]={"routed",322.03663283582,41,66,91772,false},
["47:Alliance:active"]={"routed",325.33385870647,41,66,91772,true},
["47:Alliance:reverse"]={"routed",330.59245230302,24,32,-1,true},
["47:Horde:typed"]={"offmesh",0,0,0,91772,false},
["47:Horde:pin"]={"offmesh",0,0,0,-1,false},
["47:Horde:fallback"]={"turnin_missing",0,0,0,91772,false},
["47:Horde:active"]={"offmesh",0,0,0,91772,false},
["47:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["48:Alliance:typed"]={"routed",355.2431761194,39,76,91772,true},
["48:Alliance:pin"]={"routed",355.2431761194,39,76,-1,true},
["48:Alliance:fallback"]={"routed",351.94595024876,39,76,91772,false},
["48:Alliance:active"]={"routed",355.2431761194,39,76,91772,true},
["48:Alliance:reverse"]={"routed",366.55935055816,38,62,-1,true},
["48:Horde:typed"]={"offmesh",0,0,0,91772,false},
["48:Horde:pin"]={"offmesh",0,0,0,-1,false},
["48:Horde:fallback"]={"turnin_missing",0,0,0,91772,false},
["48:Horde:active"]={"offmesh",0,0,0,91772,false},
["48:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["49:Alliance:typed"]={"routed",388.44971940299,39,86,91772,true},
["49:Alliance:pin"]={"routed",388.44971940299,39,86,-1,true},
["49:Alliance:fallback"]={"routed",385.15249353234,39,86,91772,false},
["49:Alliance:active"]={"routed",388.44971940299,39,86,91772,true},
["49:Alliance:reverse"]={"routed",405.6477625271,18,52,-1,true},
["49:Horde:typed"]={"hostile_settlement",0,0,0,91772,false},
["49:Horde:pin"]={"hostile_settlement",0,0,0,-1,false},
["49:Horde:fallback"]={"hostile_settlement",0,0,0,91772,false},
["49:Horde:active"]={"hostile_settlement",0,0,0,91772,false},
["49:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["50:Alliance:typed"]={"routed",574.03150646766,49,126,91772,true},
["50:Alliance:pin"]={"routed",574.03150646766,49,126,-1,true},
["50:Alliance:fallback"]={"routed",570.73428059701,49,126,91772,false},
["50:Alliance:active"]={"routed",574.03150646766,49,126,91772,true},
["50:Alliance:reverse"]={"routed",574.94332847752,22,86,-1,true},
["50:Horde:typed"]={"offmesh",0,0,0,91772,false},
["50:Horde:pin"]={"offmesh",0,0,0,-1,false},
["50:Horde:fallback"]={"turnin_missing",0,0,0,91772,false},
["50:Horde:active"]={"offmesh",0,0,0,91772,false},
["50:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["51:Alliance:typed"]={"routed",482.04062885572,49,112,91775,true},
["51:Alliance:pin"]={"routed",482.04062885572,49,112,-1,true},
["51:Alliance:fallback"]={"routed",482.04062885572,49,112,91775,false},
["51:Alliance:active"]={"routed",482.04062885572,49,112,91775,true},
["51:Alliance:reverse"]={"routed",712.68579710725,18,62,-1,true},
["51:Horde:typed"]={"offmesh",0,0,0,91775,false},
["51:Horde:pin"]={"offmesh",0,0,0,-1,false},
["51:Horde:fallback"]={"turnin_missing",0,0,0,91775,false},
["51:Horde:active"]={"offmesh",0,0,0,91775,false},
["51:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["52:Alliance:typed"]={"routed",470.7832039801,51,110,91775,true},
["52:Alliance:pin"]={"routed",470.7832039801,51,110,-1,true},
["52:Alliance:fallback"]={"routed",470.7832039801,51,110,91775,false},
["52:Alliance:active"]={"routed",470.7832039801,51,110,91775,true},
["52:Alliance:reverse"]={"provider_missing",0,0,0,-1,false},
["52:Horde:typed"]={"offmesh",0,0,0,91775,false},
["52:Horde:pin"]={"offmesh",0,0,0,-1,false},
["52:Horde:fallback"]={"turnin_missing",0,0,0,91775,false},
["52:Horde:active"]={"offmesh",0,0,0,91775,false},
["52:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false},
["55:Alliance:typed"]={"routed",513.88142487562,67,120,91775,true},
["55:Alliance:pin"]={"routed",513.88142487562,67,120,-1,true},
["55:Alliance:fallback"]={"routed",513.88142487562,67,120,91775,false},
["55:Alliance:active"]={"routed",513.88142487562,67,120,91775,true},
["55:Alliance:reverse"]={"routed",748.24336924576,18,62,-1,true},
["55:Horde:typed"]={"offmesh",0,0,0,91775,false},
["55:Horde:pin"]={"offmesh",0,0,0,-1,false},
["55:Horde:fallback"]={"turnin_missing",0,0,0,91775,false},
["55:Horde:active"]={"offmesh",0,0,0,91775,false},
["55:Horde:reverse"]={"hostile_settlement",0,0,0,-1,false}}
local function assertState(pair,E,mode)
 local st,Y,M,W,nav,hit=sample()
 assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact Elwynn Remy "..pair..":"..mode..": "..tostring(st).." "..tostring(Y))
end
local original=AT.IsQuestTurnInNavigation
assert(type(original)=="function")
for _,r in ipairs(rows)do for _,f in ipairs({"Alliance","Horde"})do
 for _,mode in ipairs({"typed","pin","fallback","active","reverse"})do
  setup(r,f,mode)
  local k=r[1]..":"..f..":"..mode
  assertState(k,expected[k],"verified")
  if r[1]==17 and mode=="typed" and f=="Alliance" then
   for _,v in ipairs({"false","nil","throw"})do
    AT.IsQuestTurnInNavigation=function()
     if v=="throw" then error("selector unavailable") end
     if v=="false" then return false end
    end
    if v=="throw" then local st,Y,M,W=sample();assert(st~="routed" and Y==0 and M==0 and W==0,"throwing selector painted an unverified route") else assertState(k,old[k],v) end
   end
   AT.IsQuestTurnInNavigation=original
   local key= r[1]..":"..f..":pin"
   setup(r,f,"pin")
   AT.IsQuestTurnInNavigation=function()error("manual path should not query quest readiness")end
   assertState(key,expected[key],"pin-to-same-location")
   AT.IsQuestTurnInNavigation=original
  end
 end
end end
print("PASS current Remy typed and native-waypoint return; preserved canonical fallback, reverse, active and faction guards")



