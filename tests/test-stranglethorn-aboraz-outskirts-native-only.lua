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


local examples={{4,1434,-11301.2,-205.4,76.06074523925781,-12362.4,156.4,3.436237096786499},{5,1434,-11301.2,-205.4,76.06074523925781,-12415.4,144.9,3.3780295848846436},{8,1434,-11301.2,-205.4,76.06074523925781,-12350.8,168.3,3.1428422927856445},{9,1434,-11301.2,-205.4,76.06074523925781,-12349.7,165.3,3.1428639888763428},{22,1434,-11612.3,-54.8,10.958620071411133,-12362.4,156.4,3.436237096786499},{23,1434,-11612.3,-54.8,10.958620071411133,-12415.4,144.9,3.3780295848846436},{24,1434,-11612.3,-54.8,10.958620071411133,-12350.8,168.3,3.1428422927856445},{25,1434,-11612.3,-54.8,10.958620071411133,-12349.7,165.3,3.1428639888763428},{31,1434,-11619.7,-49,11.061531066894531,-12362.4,156.4,3.436237096786499},{32,1434,-11619.7,-49,11.061531066894531,-12415.4,144.9,3.3780295848846436},{33,1434,-11619.7,-49,11.061531066894531,-12350.8,168.3,3.1428422927856445},{34,1434,-11619.7,-49,11.061531066894531,-12349.7,165.3,3.1428639888763428},{40,1434,-11297.5,-203.3,75.81532287597656,-12362.4,156.4,3.436237096786499},{41,1434,-11297.5,-203.3,75.81532287597656,-12415.4,144.9,3.3780295848846436},{44,1434,-11297.5,-203.3,75.81532287597656,-12350.8,168.3,3.1428422927856445},{45,1434,-11297.5,-203.3,75.81532287597656,-12349.7,165.3,3.1428639888763428},{64,1434,-11322.3,-195.2,76.13253784179688,-12362.4,156.4,3.436237096786499},{65,1434,-11322.3,-195.2,76.13253784179688,-12415.4,144.9,3.3780295848846436},{68,1434,-11322.3,-195.2,76.13253784179688,-12350.8,168.3,3.1428422927856445},{69,1434,-11322.3,-195.2,76.13253784179688,-12349.7,165.3,3.1428639888763428},{87,1434,-12362.4,156.4,3.436237096786499,-11301.2,-205.4,76.06074523925781},{89,1434,-12362.4,156.4,3.436237096786499,-11612.3,-54.8,10.958620071411133},{91,1434,-12362.4,156.4,3.436237096786499,-11297.5,-203.3,75.81532287597656},{92,1434,-12362.4,156.4,3.436237096786499,-11322.3,-195.2,76.13253784179688},{93,1434,-12362.4,156.4,3.436237096786499,-11625.4,-59.6,10.941352844238281},{97,1434,-12415.4,144.9,3.3780295848846436,-11301.2,-205.4,76.06074523925781},{99,1434,-12415.4,144.9,3.3780295848846436,-11612.3,-54.8,10.958620071411133},{101,1434,-12415.4,144.9,3.3780295848846436,-11297.5,-203.3,75.81532287597656},{102,1434,-12415.4,144.9,3.3780295848846436,-11322.3,-195.2,76.13253784179688},{103,1434,-12415.4,144.9,3.3780295848846436,-11625.4,-59.6,10.941352844238281},{109,1434,-11625.4,-59.6,10.941352844238281,-12362.4,156.4,3.436237096786499},{110,1434,-11625.4,-59.6,10.941352844238281,-12415.4,144.9,3.3780295848846436},{111,1434,-11625.4,-59.6,10.941352844238281,-12350.8,168.3,3.1428422927856445},{112,1434,-11625.4,-59.6,10.941352844238281,-12349.7,165.3,3.1428639888763428},{118,1434,-11620,-59.7,10.993732452392578,-12362.4,156.4,3.436237096786499},{119,1434,-11620,-59.7,10.993732452392578,-12415.4,144.9,3.3780295848846436},{120,1434,-11620,-59.7,10.993732452392578,-12350.8,168.3,3.1428422927856445},{121,1434,-11620,-59.7,10.993732452392578,-12349.7,165.3,3.1428639888763428},{275,1434,-12350.8,168.3,3.1428422927856445,-11301.2,-205.4,76.06074523925781},{277,1434,-12350.8,168.3,3.1428422927856445,-11612.3,-54.8,10.958620071411133},{279,1434,-12350.8,168.3,3.1428422927856445,-11297.5,-203.3,75.81532287597656},{280,1434,-12350.8,168.3,3.1428422927856445,-11322.3,-195.2,76.13253784179688},{281,1434,-12350.8,168.3,3.1428422927856445,-11625.4,-59.6,10.941352844238281},{378,1434,-12349.7,165.3,3.1428639888763428,-11301.2,-205.4,76.06074523925781},{380,1434,-12349.7,165.3,3.1428639888763428,-11612.3,-54.8,10.958620071411133},{382,1434,-12349.7,165.3,3.1428639888763428,-11297.5,-203.3,75.81532287597656},{383,1434,-12349.7,165.3,3.1428639888763428,-11322.3,-195.2,76.13253784179688},{384,1434,-12349.7,165.3,3.1428639888763428,-11625.4,-59.6,10.941352844238281},{416,1434,-13648.6,-271.5,8.17560863494873,-14282.7,298.4,31.547029495239258},{732,1434,-14282.7,298.4,31.547029495239258,-13648.6,-271.5,8.17560863494873}}

local prior={["4:Alliance"]={"provider_missing",0,0,0,-1,false},
["4:Horde"]={"provider_missing",0,0,0,-1,false},
["5:Alliance"]={"provider_missing",0,0,0,-1,false},
["5:Horde"]={"provider_missing",0,0,0,-1,false},
["8:Alliance"]={"provider_missing",0,0,0,-1,false},
["8:Horde"]={"provider_missing",0,0,0,-1,false},
["9:Alliance"]={"provider_missing",0,0,0,-1,false},
["9:Horde"]={"provider_missing",0,0,0,-1,false},
["22:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["22:Horde"]={"routed",861.73013333333,39,190,-1,true},
["23:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["23:Horde"]={"routed",902.33114427861,39,206,-1,true},
["24:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["24:Horde"]={"routed",839.21528358209,39,186,-1,true},
["25:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["25:Horde"]={"routed",842.51250945274,39,186,-1,true},
["31:Alliance"]={"provider_missing",0,0,0,-1,false},
["31:Horde"]={"provider_missing",0,0,0,-1,false},
["32:Alliance"]={"provider_missing",0,0,0,-1,false},
["32:Horde"]={"provider_missing",0,0,0,-1,false},
["33:Alliance"]={"provider_missing",0,0,0,-1,false},
["33:Horde"]={"provider_missing",0,0,0,-1,false},
["34:Alliance"]={"provider_missing",0,0,0,-1,false},
["34:Horde"]={"provider_missing",0,0,0,-1,false},
["40:Alliance"]={"provider_missing",0,0,0,-1,false},
["40:Horde"]={"provider_missing",0,0,0,-1,false},
["41:Alliance"]={"provider_missing",0,0,0,-1,false},
["41:Horde"]={"provider_missing",0,0,0,-1,false},
["44:Alliance"]={"provider_missing",0,0,0,-1,false},
["44:Horde"]={"provider_missing",0,0,0,-1,false},
["45:Alliance"]={"provider_missing",0,0,0,-1,false},
["45:Horde"]={"provider_missing",0,0,0,-1,false},
["64:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["64:Horde"]={"unreachable",0,0,0,-1,false},
["65:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["65:Horde"]={"unreachable",0,0,0,-1,false},
["68:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["68:Horde"]={"unreachable",0,0,0,-1,false},
["69:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["69:Horde"]={"unreachable",0,0,0,-1,false},
["87:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["87:Horde"]={"offmesh",0,0,0,-1,false},
["89:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["89:Horde"]={"routed",861.73013333333,41,190,-1,true},
["91:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["91:Horde"]={"offmesh",0,0,0,-1,false},
["92:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["92:Horde"]={"unreachable",0,0,0,-1,false},
["93:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["93:Horde"]={"routed",849.10696119403,41,186,-1,true},
["97:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["97:Horde"]={"offmesh",0,0,0,-1,false},
["99:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["99:Horde"]={"routed",902.33114427861,43,206,-1,true},
["101:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["101:Horde"]={"offmesh",0,0,0,-1,false},
["102:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["102:Horde"]={"unreachable",0,0,0,-1,false},
["103:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["103:Horde"]={"routed",889.7079721393,43,202,-1,true},
["109:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["109:Horde"]={"routed",849.10696119403,39,186,-1,true},
["110:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["110:Horde"]={"routed",889.7079721393,39,202,-1,true},
["111:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["111:Horde"]={"routed",826.59211144279,39,182,-1,true},
["112:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["112:Horde"]={"routed",829.88933731343,39,182,-1,true},
["118:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["118:Horde"]={"routed",857.06716019901,39,188,-1,true},
["119:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["119:Horde"]={"routed",897.66817114428,39,204,-1,true},
["120:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["120:Horde"]={"routed",834.55231044776,39,184,-1,true},
["121:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["121:Horde"]={"routed",837.84953631841,39,184,-1,true},
["275:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["275:Horde"]={"offmesh",0,0,0,-1,false},
["277:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["277:Horde"]={"routed",839.21528358209,39,186,-1,true},
["279:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["279:Horde"]={"offmesh",0,0,0,-1,false},
["280:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["280:Horde"]={"unreachable",0,0,0,-1,false},
["281:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["281:Horde"]={"routed",826.59211144279,39,182,-1,true},
["378:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["378:Horde"]={"offmesh",0,0,0,-1,false},
["380:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["380:Horde"]={"routed",842.51250945274,39,186,-1,true},
["382:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["382:Horde"]={"offmesh",0,0,0,-1,false},
["383:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["383:Horde"]={"unreachable",0,0,0,-1,false},
["384:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["384:Horde"]={"routed",829.88933731343,39,182,-1,true},
["416:Alliance"]={"provider_missing",0,0,0,-1,false},
["416:Horde"]={"provider_missing",0,0,0,-1,false},
["732:Alliance"]={"offmesh",0,0,0,-1,false},
["732:Horde"]={"offmesh",0,0,0,-1,false}}
local expected={["4:Alliance"]={"provider_missing",0,0,0,-1,false},
["4:Horde"]={"provider_missing",0,0,0,-1,false},
["5:Alliance"]={"provider_missing",0,0,0,-1,false},
["5:Horde"]={"provider_missing",0,0,0,-1,false},
["8:Alliance"]={"provider_missing",0,0,0,-1,false},
["8:Horde"]={"provider_missing",0,0,0,-1,false},
["9:Alliance"]={"provider_missing",0,0,0,-1,false},
["9:Horde"]={"provider_missing",0,0,0,-1,false},
["22:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["22:Horde"]={"routed",861.73013333333,39,190,-1,true},
["23:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["23:Horde"]={"routed",902.33114427861,39,206,-1,true},
["24:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["24:Horde"]={"routed",839.21528358209,39,186,-1,true},
["25:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["25:Horde"]={"routed",842.51250945274,39,186,-1,true},
["31:Alliance"]={"provider_missing",0,0,0,-1,false},
["31:Horde"]={"provider_missing",0,0,0,-1,false},
["32:Alliance"]={"provider_missing",0,0,0,-1,false},
["32:Horde"]={"provider_missing",0,0,0,-1,false},
["33:Alliance"]={"provider_missing",0,0,0,-1,false},
["33:Horde"]={"provider_missing",0,0,0,-1,false},
["34:Alliance"]={"provider_missing",0,0,0,-1,false},
["34:Horde"]={"provider_missing",0,0,0,-1,false},
["40:Alliance"]={"provider_missing",0,0,0,-1,false},
["40:Horde"]={"provider_missing",0,0,0,-1,false},
["41:Alliance"]={"provider_missing",0,0,0,-1,false},
["41:Horde"]={"provider_missing",0,0,0,-1,false},
["44:Alliance"]={"provider_missing",0,0,0,-1,false},
["44:Horde"]={"provider_missing",0,0,0,-1,false},
["45:Alliance"]={"provider_missing",0,0,0,-1,false},
["45:Horde"]={"provider_missing",0,0,0,-1,false},
["64:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["64:Horde"]={"unreachable",0,0,0,-1,false},
["65:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["65:Horde"]={"unreachable",0,0,0,-1,false},
["68:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["68:Horde"]={"unreachable",0,0,0,-1,false},
["69:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["69:Horde"]={"unreachable",0,0,0,-1,false},
["87:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["87:Horde"]={"offmesh",0,0,0,-1,false},
["89:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["89:Horde"]={"routed",861.73013333333,41,190,-1,true},
["91:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["91:Horde"]={"offmesh",0,0,0,-1,false},
["92:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["92:Horde"]={"unreachable",0,0,0,-1,false},
["93:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["93:Horde"]={"routed",849.10696119403,41,186,-1,true},
["97:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["97:Horde"]={"offmesh",0,0,0,-1,false},
["99:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["99:Horde"]={"routed",902.33114427861,43,206,-1,true},
["101:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["101:Horde"]={"offmesh",0,0,0,-1,false},
["102:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["102:Horde"]={"unreachable",0,0,0,-1,false},
["103:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["103:Horde"]={"routed",889.7079721393,43,202,-1,true},
["109:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["109:Horde"]={"routed",849.10696119403,39,186,-1,true},
["110:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["110:Horde"]={"routed",889.7079721393,39,202,-1,true},
["111:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["111:Horde"]={"routed",826.59211144279,39,182,-1,true},
["112:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["112:Horde"]={"routed",829.88933731343,39,182,-1,true},
["118:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["118:Horde"]={"routed",857.06716019901,39,188,-1,true},
["119:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["119:Horde"]={"routed",897.66817114428,39,204,-1,true},
["120:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["120:Horde"]={"routed",834.55231044776,39,184,-1,true},
["121:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["121:Horde"]={"routed",837.84953631841,39,184,-1,true},
["275:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["275:Horde"]={"offmesh",0,0,0,-1,false},
["277:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["277:Horde"]={"routed",839.21528358209,39,186,-1,true},
["279:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["279:Horde"]={"offmesh",0,0,0,-1,false},
["280:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["280:Horde"]={"unreachable",0,0,0,-1,false},
["281:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["281:Horde"]={"routed",826.59211144279,39,182,-1,true},
["378:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["378:Horde"]={"offmesh",0,0,0,-1,false},
["380:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["380:Horde"]={"routed",842.51250945274,39,186,-1,true},
["382:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["382:Horde"]={"offmesh",0,0,0,-1,false},
["383:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["383:Horde"]={"unreachable",0,0,0,-1,false},
["384:Alliance"]={"hostile_settlement",0,0,0,-1,false},
["384:Horde"]={"routed",829.88933731343,39,182,-1,true},
["416:Alliance"]={"routed",1175.857312093,42,118,-1,true},
["416:Horde"]={"routed",1175.857312093,42,118,-1,true},
["732:Alliance"]={"offmesh",0,0,0,-1,false},
["732:Horde"]={"offmesh",0,0,0,-1,false}}
world=0
local pinned=true
C_Map.HasUserWaypoint=function() return pinned end
C_Map.GetUserWaypoint=function() if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local h
local function sample()
 t=t+40;AT.CancelQuestWalking();update()
 local a,b=painted();local p=AT.snapshot and AT.snapshot.path
 local s=AT.snapshot and AT.snapshot.selected
 local u,v=norm(tm,tx,ty)
 return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not(s and s.map==tm and math.abs(s.x-u)<1e-8 and math.abs(s.y-v)<1e-8)
end
local function compare(key,other)
 local st,Y,M,W,nav,hit=sample()
 assert(st==other[1] and math.abs(Y-other[2])<.01 and M==other[3] and W==other[4] and nav==other[5] and hit==other[6],"exact Stranglethorn Aboraz map-pin "..key..": "..tostring(st))
end
for _,r in ipairs(examples)do
 local k
 k,m,x,y,z,tx,ty=unpack(r);tm=m;mapShown=m
 for _,f in ipairs({"Alliance","Horde"})do
  side=f; h=assert((f=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[1434])
  local key=k..":"..f
  compare(key,expected[key])
  if k==416 then
   local I,record
   for i,l in ipairs(h.legs)do
    local src,dst=l[1],l[2]
    if l.pinOnly and l.forwardOnly and src[4]==x and src[5]==y and dst[4]==tx and dst[5]==ty then I,record=i,l;break end
   end
   assert(I and next(record[4])==nil)
   local function without(fn)local a=table.remove(h.legs,I);local s={fn()};table.insert(h.legs,I,a);return s end
   without(function()compare(key..":before",prior[key])end)
   local Z=z
   for _,reason in ipairs({"build","floor","indoors","instance","side","chart","unplaced","nearby"}) do
    clientBuild=reason=="build" and "71140" or "71139"
    z=reason=="floor" and Z+26 or Z
    indoors=reason=="indoors";instance=reason=="instance"
    side=reason=="side" and "Unknown" or f
    m=reason=="chart" and 1415 or r[2]
    pinned=reason~="unplaced"
    tx=reason=="nearby" and r[6]+.4 or r[6]
    compare(key..":"..reason,without(sample))
   end
   clientBuild="71139"; z=Z; indoors=false;instance=false;side=f; h=assert((f=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[1434]);m=r[2];pinned=true;tx=r[6]
  end
 end
end
print("PASS one exact dry Aboraz-to-outskirts native walk in both factions; no quest scope or old route changed")

