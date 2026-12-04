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



id,m,world,tm,mapShown=6124,1439,1,1439,1439
local rows={{1,1,2,6782,-317,38.148460388183594,6809,251.2,23.83998680114746},{-1,2,1,6809,251.2,23.83998680114746,6782,-317,38.148460388183594},{2,1,3,6782,-317,38.148460388183594,6811.2,-250.3,41.70851135253906},{-2,3,1,6811.2,-250.3,41.70851135253906,6782,-317,38.148460388183594},{3,1,4,6782,-317,38.148460388183594,6913,-396.3,45.84634017944336},{-3,4,1,6913,-396.3,45.84634017944336,6782,-317,38.148460388183594},{4,1,5,6782,-317,38.148460388183594,6936.6,-41.3,20.48090934753418},{-4,5,1,6936.6,-41.3,20.48090934753418,6782,-317,38.148460388183594},{5,1,6,6782,-317,38.148460388183594,6962,57.5,15.826019287109375},{-5,6,1,6962,57.5,15.826019287109375,6782,-317,38.148460388183594},{6,1,7,6782,-317,38.148460388183594,7049.8,-373.9,39.35898208618164},{-6,7,1,7049.8,-373.9,39.35898208618164,6782,-317,38.148460388183594},{7,1,8,6782,-317,38.148460388183594,7093,-262.7,37.10943603515625},{-7,8,1,7093,-262.7,37.10943603515625,6782,-317,38.148460388183594},{8,1,9,6782,-317,38.148460388183594,7159.3,-134.3,20.440597534179688},{-8,9,1,7159.3,-134.3,20.440597534179688,6782,-317,38.148460388183594},{10,2,3,6809,251.2,23.83998680114746,6811.2,-250.3,41.70851135253906},{-10,3,2,6811.2,-250.3,41.70851135253906,6809,251.2,23.83998680114746},{11,2,4,6809,251.2,23.83998680114746,6913,-396.3,45.84634017944336},{-11,4,2,6913,-396.3,45.84634017944336,6809,251.2,23.83998680114746},{12,2,5,6809,251.2,23.83998680114746,6936.6,-41.3,20.48090934753418},{-12,5,2,6936.6,-41.3,20.48090934753418,6809,251.2,23.83998680114746},{13,2,6,6809,251.2,23.83998680114746,6962,57.5,15.826019287109375},{-13,6,2,6962,57.5,15.826019287109375,6809,251.2,23.83998680114746},{14,2,7,6809,251.2,23.83998680114746,7049.8,-373.9,39.35898208618164},{-14,7,2,7049.8,-373.9,39.35898208618164,6809,251.2,23.83998680114746},{15,2,8,6809,251.2,23.83998680114746,7093,-262.7,37.10943603515625},{-15,8,2,7093,-262.7,37.10943603515625,6809,251.2,23.83998680114746},{16,2,9,6809,251.2,23.83998680114746,7159.3,-134.3,20.440597534179688},{-16,9,2,7159.3,-134.3,20.440597534179688,6809,251.2,23.83998680114746},{18,3,4,6811.2,-250.3,41.70851135253906,6913,-396.3,45.84634017944336},{-18,4,3,6913,-396.3,45.84634017944336,6811.2,-250.3,41.70851135253906},{19,3,5,6811.2,-250.3,41.70851135253906,6936.6,-41.3,20.48090934753418},{-19,5,3,6936.6,-41.3,20.48090934753418,6811.2,-250.3,41.70851135253906},{20,3,6,6811.2,-250.3,41.70851135253906,6962,57.5,15.826019287109375},{-20,6,3,6962,57.5,15.826019287109375,6811.2,-250.3,41.70851135253906},{21,3,7,6811.2,-250.3,41.70851135253906,7049.8,-373.9,39.35898208618164},{-21,7,3,7049.8,-373.9,39.35898208618164,6811.2,-250.3,41.70851135253906},{22,3,8,6811.2,-250.3,41.70851135253906,7093,-262.7,37.10943603515625},{-22,8,3,7093,-262.7,37.10943603515625,6811.2,-250.3,41.70851135253906},{23,3,9,6811.2,-250.3,41.70851135253906,7159.3,-134.3,20.440597534179688},{-23,9,3,7159.3,-134.3,20.440597534179688,6811.2,-250.3,41.70851135253906},{25,4,5,6913,-396.3,45.84634017944336,6936.6,-41.3,20.48090934753418},{-25,5,4,6936.6,-41.3,20.48090934753418,6913,-396.3,45.84634017944336},{26,4,6,6913,-396.3,45.84634017944336,6962,57.5,15.826019287109375},{-26,6,4,6962,57.5,15.826019287109375,6913,-396.3,45.84634017944336},{27,4,7,6913,-396.3,45.84634017944336,7049.8,-373.9,39.35898208618164},{-27,7,4,7049.8,-373.9,39.35898208618164,6913,-396.3,45.84634017944336},{28,4,8,6913,-396.3,45.84634017944336,7093,-262.7,37.10943603515625},{-28,8,4,7093,-262.7,37.10943603515625,6913,-396.3,45.84634017944336},{29,4,9,6913,-396.3,45.84634017944336,7159.3,-134.3,20.440597534179688},{-29,9,4,7159.3,-134.3,20.440597534179688,6913,-396.3,45.84634017944336},{31,5,6,6936.6,-41.3,20.48090934753418,6962,57.5,15.826019287109375},{-31,6,5,6962,57.5,15.826019287109375,6936.6,-41.3,20.48090934753418},{32,5,7,6936.6,-41.3,20.48090934753418,7049.8,-373.9,39.35898208618164},{-32,7,5,7049.8,-373.9,39.35898208618164,6936.6,-41.3,20.48090934753418},{33,5,8,6936.6,-41.3,20.48090934753418,7093,-262.7,37.10943603515625},{-33,8,5,7093,-262.7,37.10943603515625,6936.6,-41.3,20.48090934753418},{34,5,9,6936.6,-41.3,20.48090934753418,7159.3,-134.3,20.440597534179688},{-34,9,5,7159.3,-134.3,20.440597534179688,6936.6,-41.3,20.48090934753418},{36,6,7,6962,57.5,15.826019287109375,7049.8,-373.9,39.35898208618164},{-36,7,6,7049.8,-373.9,39.35898208618164,6962,57.5,15.826019287109375},{37,6,8,6962,57.5,15.826019287109375,7093,-262.7,37.10943603515625},{-37,8,6,7093,-262.7,37.10943603515625,6962,57.5,15.826019287109375},{38,6,9,6962,57.5,15.826019287109375,7159.3,-134.3,20.440597534179688},{-38,9,6,7159.3,-134.3,20.440597534179688,6962,57.5,15.826019287109375},{40,7,8,7049.8,-373.9,39.35898208618164,7093,-262.7,37.10943603515625},{-40,8,7,7093,-262.7,37.10943603515625,7049.8,-373.9,39.35898208618164},{41,7,9,7049.8,-373.9,39.35898208618164,7159.3,-134.3,20.440597534179688},{-41,9,7,7159.3,-134.3,20.440597534179688,7049.8,-373.9,39.35898208618164},{43,8,9,7093,-262.7,37.10943603515625,7159.3,-134.3,20.440597534179688},{-43,9,8,7159.3,-134.3,20.440597534179688,7093,-262.7,37.10943603515625}}
local old={
["1:Alliance:false"]={"routed",581.66025870647,39,142,true},
["1:Alliance:true"]={"routed",581.66025870647,39,142,true},
["1:Horde:false"]={"no_quest",-1,0,0,false},
["1:Horde:true"]={"routed",581.66025870647,39,142,true},
["-1:Alliance:false"]={"routed",578.36303283582,39,142,true},
["-1:Alliance:true"]={"routed",578.36303283582,39,142,true},
["-1:Horde:false"]={"no_quest",-1,0,0,false},
["-1:Horde:true"]={"routed",578.36303283582,39,142,true},
["2:Alliance:false"]={"routed",76.870495522388,17,16,true},
["2:Alliance:true"]={"routed",76.870495522388,17,16,true},
["2:Horde:false"]={"no_quest",-1,0,0,false},
["2:Horde:true"]={"routed",76.870495522388,17,16,true},
["-2:Alliance:false"]={"routed",76.870495522388,17,16,true},
["-2:Alliance:true"]={"routed",76.870495522388,17,16,true},
["-2:Horde:false"]={"no_quest",-1,0,0,false},
["-2:Horde:true"]={"routed",76.870495522388,17,16,true},
["3:Alliance:false"]={"routed",163.63266865672,33,32,true},
["3:Alliance:true"]={"routed",163.63266865672,33,32,true},
["3:Horde:false"]={"no_quest",-1,0,0,false},
["3:Horde:true"]={"routed",163.63266865672,33,32,true},
["-3:Alliance:false"]={"provider_missing",-1,0,0,false},
["-3:Alliance:true"]={"provider_missing",-1,0,0,false},
["-3:Horde:false"]={"no_quest",-1,0,0,false},
["-3:Horde:true"]={"provider_missing",-1,0,0,false},
["4:Alliance:false"]={"routed",336.59128358209,39,68,true},
["4:Alliance:true"]={"routed",336.59128358209,39,68,true},
["4:Horde:false"]={"no_quest",-1,0,0,false},
["4:Horde:true"]={"routed",336.59128358209,39,68,true},
["-4:Alliance:false"]={"routed",336.59128358209,39,68,true},
["-4:Alliance:true"]={"routed",336.59128358209,39,68,true},
["-4:Horde:false"]={"no_quest",-1,0,0,false},
["-4:Horde:true"]={"routed",336.59128358209,39,68,true},
["5:Alliance:false"]={"routed",449.96554825871,39,94,true},
["5:Alliance:true"]={"routed",449.96554825871,39,94,true},
["5:Horde:false"]={"no_quest",-1,0,0,false},
["5:Horde:true"]={"routed",449.96554825871,39,94,true},
["-5:Alliance:false"]={"routed",449.96554825871,39,94,true},
["-5:Alliance:true"]={"routed",449.96554825871,39,94,true},
["-5:Horde:false"]={"no_quest",-1,0,0,false},
["-5:Horde:true"]={"routed",449.96554825871,39,94,true},
["6:Alliance:false"]={"routed",293.72734726368,41,68,true},
["6:Alliance:true"]={"routed",293.72734726368,41,68,true},
["6:Horde:false"]={"no_quest",-1,0,0,false},
["6:Horde:true"]={"routed",293.72734726368,41,68,true},
["-6:Alliance:false"]={"routed",293.72734726368,39,68,true},
["-6:Alliance:true"]={"routed",293.72734726368,39,68,true},
["-6:Horde:false"]={"no_quest",-1,0,0,false},
["-6:Horde:true"]={"routed",293.72734726368,39,68,true},
["7:Alliance:false"]={"routed",338.19131542289,41,80,true},
["7:Alliance:true"]={"routed",338.19131542289,41,80,true},
["7:Horde:false"]={"no_quest",-1,0,0,false},
["7:Horde:true"]={"routed",338.19131542289,41,80,true},
["-7:Alliance:false"]={"routed",338.19131542289,41,80,true},
["-7:Alliance:true"]={"routed",338.19131542289,41,80,true},
["-7:Horde:false"]={"no_quest",-1,0,0,false},
["-7:Horde:true"]={"routed",338.19131542289,41,80,true},
["8:Alliance:false"]={"routed",457.92574726368,41,96,true},
["8:Alliance:true"]={"routed",457.92574726368,41,96,true},
["8:Horde:false"]={"no_quest",-1,0,0,false},
["8:Horde:true"]={"routed",457.92574726368,41,96,true},
["-8:Alliance:false"]={"routed",457.92574726368,39,96,true},
["-8:Alliance:true"]={"routed",457.92574726368,39,96,true},
["-8:Horde:false"]={"no_quest",-1,0,0,false},
["-8:Horde:true"]={"routed",457.92574726368,39,96,true},
["10:Alliance:false"]={"routed",514.68144079602,39,126,true},
["10:Alliance:true"]={"routed",514.68144079602,39,126,true},
["10:Horde:false"]={"no_quest",-1,0,0,false},
["10:Horde:true"]={"routed",514.68144079602,39,126,true},
["-10:Alliance:false"]={"routed",517.97866666667,39,126,true},
["-10:Alliance:true"]={"routed",517.97866666667,39,126,true},
["-10:Horde:false"]={"no_quest",-1,0,0,false},
["-10:Horde:true"]={"routed",517.97866666667,39,126,true},
["11:Alliance:false"]={"routed",697.53173333333,39,162,true},
["11:Alliance:true"]={"routed",697.53173333333,39,162,true},
["11:Horde:false"]={"no_quest",-1,0,0,false},
["11:Horde:true"]={"routed",697.53173333333,39,162,true},
["-11:Alliance:false"]={"routed",699.16447931709,22,42,true},
["-11:Alliance:true"]={"routed",699.16447931709,22,42,true},
["-11:Horde:false"]={"no_quest",-1,0,0,false},
["-11:Horde:true"]={"provider_missing",-1,0,0,false},
["12:Alliance:false"]={"routed",347.28297711443,39,74,true},
["12:Alliance:true"]={"routed",347.28297711443,39,74,true},
["12:Horde:false"]={"no_quest",-1,0,0,false},
["12:Horde:true"]={"routed",347.28297711443,39,74,true},
["-12:Alliance:false"]={"routed",343.98575124378,39,74,true},
["-12:Alliance:true"]={"routed",343.98575124378,39,74,true},
["-12:Horde:false"]={"no_quest",-1,0,0,false},
["-12:Horde:true"]={"routed",343.98575124378,39,74,true},
["13:Alliance:false"]={"routed",253.69206766169,39,48,true},
["13:Alliance:true"]={"routed",253.69206766169,39,48,true},
["13:Horde:false"]={"no_quest",-1,0,0,false},
["13:Horde:true"]={"routed",253.69206766169,39,48,true},
["-13:Alliance:false"]={"routed",250.39484179104,39,48,true},
["-13:Alliance:true"]={"routed",250.39484179104,39,48,true},
["-13:Horde:false"]={"no_quest",-1,0,0,false},
["-13:Horde:true"]={"routed",250.39484179104,39,48,true},
["14:Alliance:false"]={"routed",719.81229850746,39,156,true},
["14:Alliance:true"]={"routed",719.81229850746,39,156,true},
["14:Horde:false"]={"no_quest",-1,0,0,false},
["14:Horde:true"]={"routed",719.81229850746,39,156,true},
["-14:Alliance:false"]={"routed",716.51507263682,39,156,true},
["-14:Alliance:true"]={"routed",716.51507263682,39,156,true},
["-14:Horde:false"]={"no_quest",-1,0,0,false},
["-14:Horde:true"]={"routed",716.51507263682,39,156,true},
["15:Alliance:false"]={"routed",636.11306666667,39,130,true},
["15:Alliance:true"]={"routed",636.11306666667,39,130,true},
["15:Horde:false"]={"no_quest",-1,0,0,false},
["15:Horde:true"]={"routed",636.11306666667,39,130,true},
["-15:Alliance:false"]={"routed",632.81584079602,41,130,true},
["-15:Alliance:true"]={"routed",632.81584079602,41,130,true},
["-15:Horde:false"]={"no_quest",-1,0,0,false},
["-15:Horde:true"]={"routed",632.81584079602,41,130,true},
["16:Alliance:false"]={"routed",531.83046368159,39,98,true},
["16:Alliance:true"]={"routed",531.83046368159,39,98,true},
["16:Horde:false"]={"no_quest",-1,0,0,false},
["16:Horde:true"]={"routed",531.83046368159,39,98,true},
["-16:Alliance:false"]={"routed",528.53323781095,39,98,true},
["-16:Alliance:true"]={"routed",528.53323781095,39,98,true},
["-16:Horde:false"]={"no_quest",-1,0,0,false},
["-16:Horde:true"]={"routed",528.53323781095,39,98,true},
["18:Alliance:false"]={"routed",194.10771741294,39,38,true},
["18:Alliance:true"]={"routed",194.10771741294,39,38,true},
["18:Horde:false"]={"no_quest",-1,0,0,false},
["18:Horde:true"]={"routed",194.10771741294,39,38,true},
["-18:Alliance:false"]={"provider_missing",-1,0,0,false},
["-18:Alliance:true"]={"provider_missing",-1,0,0,false},
["-18:Horde:false"]={"no_quest",-1,0,0,false},
["-18:Horde:true"]={"provider_missing",-1,0,0,false},
["19:Alliance:false"]={"routed",259.7207880597,39,52,true},
["19:Alliance:true"]={"routed",259.7207880597,39,52,true},
["19:Horde:false"]={"no_quest",-1,0,0,false},
["19:Horde:true"]={"routed",259.7207880597,39,52,true},
["-19:Alliance:false"]={"routed",259.7207880597,39,52,true},
["-19:Alliance:true"]={"routed",259.7207880597,39,52,true},
["-19:Horde:false"]={"no_quest",-1,0,0,false},
["-19:Horde:true"]={"routed",259.7207880597,39,52,true},
["20:Alliance:false"]={"routed",373.09505273632,39,78,true},
["20:Alliance:true"]={"routed",373.09505273632,39,78,true},
["20:Horde:false"]={"no_quest",-1,0,0,false},
["20:Horde:true"]={"routed",373.09505273632,39,78,true},
["-20:Alliance:false"]={"routed",373.09505273632,39,78,true},
["-20:Alliance:true"]={"routed",373.09505273632,39,78,true},
["-20:Horde:false"]={"no_quest",-1,0,0,false},
["-20:Horde:true"]={"routed",373.09505273632,39,78,true},
["21:Alliance:false"]={"routed",288.26435820896,39,60,true},
["21:Alliance:true"]={"routed",288.26435820896,39,60,true},
["21:Horde:false"]={"no_quest",-1,0,0,false},
["21:Horde:true"]={"routed",288.26435820896,39,60,true},
["-21:Alliance:false"]={"routed",288.26435820896,39,60,true},
["-21:Alliance:true"]={"routed",288.26435820896,39,60,true},
["-21:Horde:false"]={"no_quest",-1,0,0,false},
["-21:Horde:true"]={"routed",288.26435820896,39,60,true},
["22:Alliance:false"]={"routed",306.35051940299,39,72,true},
["22:Alliance:true"]={"routed",306.35051940299,39,72,true},
["22:Horde:false"]={"no_quest",-1,0,0,false},
["22:Horde:true"]={"routed",306.35051940299,39,72,true},
["-22:Alliance:false"]={"routed",306.35051940299,41,72,true},
["-22:Alliance:true"]={"routed",306.35051940299,41,72,true},
["-22:Horde:false"]={"no_quest",-1,0,0,false},
["-22:Horde:true"]={"routed",306.35051940299,41,72,true},
["23:Alliance:false"]={"routed",399.70714427861,39,88,true},
["23:Alliance:true"]={"routed",399.70714427861,39,88,true},
["23:Horde:false"]={"no_quest",-1,0,0,false},
["23:Horde:true"]={"routed",399.70714427861,39,88,true},
["-23:Alliance:false"]={"routed",399.70714427861,39,88,true},
["-23:Alliance:true"]={"routed",399.70714427861,39,88,true},
["-23:Horde:false"]={"no_quest",-1,0,0,false},
["-23:Horde:true"]={"routed",399.70714427861,39,88,true},
["25:Alliance:false"]={"routed",627.17349834471,32,82,true},
["25:Alliance:true"]={"routed",627.17349834471,32,82,true},
["25:Horde:false"]={"no_quest",-1,0,0,false},
["25:Horde:true"]={"provider_missing",-1,0,0,false},
["-25:Alliance:false"]={"routed",370.03211144279,39,88,true},
["-25:Alliance:true"]={"routed",370.03211144279,39,88,true},
["-25:Horde:false"]={"no_quest",-1,0,0,false},
["-25:Horde:true"]={"routed",370.03211144279,39,88,true},
["26:Alliance:false"]={"routed",645.46722112152,18,60,true},
["26:Alliance:true"]={"routed",645.46722112152,18,60,true},
["26:Horde:false"]={"no_quest",-1,0,0,false},
["26:Horde:true"]={"provider_missing",-1,0,0,false},
["-26:Alliance:false"]={"routed",483.4063761194,39,114,true},
["-26:Alliance:true"]={"routed",483.4063761194,39,114,true},
["-26:Horde:false"]={"no_quest",-1,0,0,false},
["-26:Horde:true"]={"routed",483.4063761194,39,114,true},
["27:Alliance:false"]={"provider_missing",-1,0,0,false},
["27:Alliance:true"]={"provider_missing",-1,0,0,false},
["27:Horde:false"]={"no_quest",-1,0,0,false},
["27:Horde:true"]={"provider_missing",-1,0,0,false},
["-27:Alliance:false"]={"routed",137.25486169154,33,32,true},
["-27:Alliance:true"]={"routed",137.25486169154,33,32,true},
["-27:Horde:false"]={"no_quest",-1,0,0,false},
["-27:Horde:true"]={"routed",137.25486169154,33,32,true},
["28:Alliance:false"]={"provider_missing",-1,0,0,false},
["28:Alliance:true"]={"provider_missing",-1,0,0,false},
["28:Horde:false"]={"no_quest",-1,0,0,false},
["28:Horde:true"]={"provider_missing",-1,0,0,false},
["-28:Alliance:false"]={"routed",227.8799920398,41,44,true},
["-28:Alliance:true"]={"routed",227.8799920398,41,44,true},
["-28:Horde:false"]={"no_quest",-1,0,0,false},
["-28:Horde:true"]={"routed",227.8799920398,41,44,true},
["29:Alliance:false"]={"routed",384.7497316666,24,50,true},
["29:Alliance:true"]={"routed",384.7497316666,24,50,true},
["29:Horde:false"]={"no_quest",-1,0,0,false},
["29:Horde:true"]={"provider_missing",-1,0,0,false},
["-29:Alliance:false"]={"routed",370.92928955224,39,70,true},
["-29:Alliance:true"]={"routed",370.92928955224,39,70,true},
["-29:Horde:false"]={"no_quest",-1,0,0,false},
["-29:Horde:true"]={"routed",370.92928955224,39,70,true},
["31:Alliance:false"]={"routed",113.37426467662,27,26,true},
["31:Alliance:true"]={"routed",113.37426467662,27,26,true},
["31:Horde:false"]={"no_quest",-1,0,0,false},
["31:Horde:true"]={"routed",113.37426467662,27,26,true},
["-31:Alliance:false"]={"routed",113.37426467662,27,26,true},
["-31:Alliance:true"]={"routed",113.37426467662,27,26,true},
["-31:Horde:false"]={"no_quest",-1,0,0,false},
["-31:Horde:true"]={"routed",113.37426467662,27,26,true},
["32:Alliance:false"]={"routed",379.12377313433,39,82,true},
["32:Alliance:true"]={"routed",379.12377313433,39,82,true},
["32:Horde:false"]={"no_quest",-1,0,0,false},
["32:Horde:true"]={"routed",379.12377313433,39,82,true},
["-32:Alliance:false"]={"routed",379.12377313433,39,82,true},
["-32:Alliance:true"]={"routed",379.12377313433,39,82,true},
["-32:Horde:false"]={"no_quest",-1,0,0,false},
["-32:Horde:true"]={"routed",379.12377313433,39,82,true},
["33:Alliance:false"]={"routed",293.49306268657,41,58,true},
["33:Alliance:true"]={"routed",293.49306268657,41,58,true},
["33:Horde:false"]={"no_quest",-1,0,0,false},
["33:Horde:true"]={"routed",293.49306268657,41,58,true},
["-33:Alliance:false"]={"routed",293.49306268657,41,58,true},
["-33:Alliance:true"]={"routed",293.49306268657,41,58,true},
["-33:Horde:false"]={"no_quest",-1,0,0,false},
["-33:Horde:true"]={"routed",293.49306268657,41,58,true},
["34:Alliance:false"]={"routed",259.15505671642,39,56,true},
["34:Alliance:true"]={"routed",259.15505671642,39,56,true},
["34:Horde:false"]={"no_quest",-1,0,0,false},
["34:Horde:true"]={"routed",259.15505671642,39,56,true},
["-34:Alliance:false"]={"routed",259.15505671642,39,56,true},
["-34:Alliance:true"]={"routed",259.15505671642,39,56,true},
["-34:Horde:false"]={"no_quest",-1,0,0,false},
["-34:Horde:true"]={"routed",259.15505671642,39,56,true},
["36:Alliance:false"]={"routed",470.7832039801,39,110,true},
["36:Alliance:true"]={"routed",470.7832039801,39,110,true},
["36:Horde:false"]={"no_quest",-1,0,0,false},
["36:Horde:true"]={"routed",470.7832039801,39,110,true},
["-36:Alliance:false"]={"routed",470.7832039801,41,110,true},
["-36:Alliance:true"]={"routed",470.7832039801,41,110,true},
["-36:Horde:false"]={"no_quest",-1,0,0,false},
["-36:Horde:true"]={"routed",470.7832039801,41,110,true},
["37:Alliance:false"]={"routed",382.42099900498,39,82,true},
["37:Alliance:true"]={"routed",382.42099900498,39,82,true},
["37:Horde:false"]={"no_quest",-1,0,0,false},
["37:Horde:true"]={"routed",382.42099900498,39,82,true},
["-37:Alliance:false"]={"routed",382.42099900498,41,82,true},
["-37:Alliance:true"]={"routed",382.42099900498,41,82,true},
["-37:Horde:false"]={"no_quest",-1,0,0,false},
["-37:Horde:true"]={"routed",382.42099900498,41,82,true},
["38:Alliance:false"]={"routed",282.80136915423,39,52,true},
["38:Alliance:true"]={"routed",282.80136915423,39,52,true},
["38:Horde:false"]={"no_quest",-1,0,0,false},
["38:Horde:true"]={"routed",282.80136915423,39,52,true},
["-38:Alliance:false"]={"routed",282.80136915423,39,52,true},
["-38:Alliance:true"]={"routed",282.80136915423,39,52,true},
["-38:Horde:false"]={"no_quest",-1,0,0,false},
["-38:Horde:true"]={"routed",282.80136915423,39,52,true},
["40:Alliance:false"]={"routed",129.86039402985,27,26,true},
["40:Alliance:true"]={"routed",129.86039402985,27,26,true},
["40:Horde:false"]={"no_quest",-1,0,0,false},
["40:Horde:true"]={"routed",129.86039402985,27,26,true},
["-40:Alliance:false"]={"routed",129.86039402985,27,26,true},
["-40:Alliance:true"]={"routed",129.86039402985,27,26,true},
["-40:Horde:false"]={"no_quest",-1,0,0,false},
["-40:Horde:true"]={"routed",129.86039402985,27,26,true},
["41:Alliance:false"]={"routed",291.5615840796,39,60,true},
["41:Alliance:true"]={"routed",291.5615840796,39,60,true},
["41:Horde:false"]={"no_quest",-1,0,0,false},
["41:Horde:true"]={"routed",291.5615840796,39,60,true},
["-41:Alliance:false"]={"routed",291.5615840796,39,60,true},
["-41:Alliance:true"]={"routed",291.5615840796,39,60,true},
["-41:Horde:false"]={"no_quest",-1,0,0,false},
["-41:Horde:true"]={"routed",291.5615840796,39,60,true},
["43:Alliance:false"]={"routed",161.70119004975,35,34,true},
["43:Alliance:true"]={"routed",161.70119004975,35,34,true},
["43:Horde:false"]={"no_quest",-1,0,0,false},
["43:Horde:true"]={"routed",161.70119004975,35,34,true},
["-43:Alliance:false"]={"routed",161.70119004975,35,34,true},
["-43:Alliance:true"]={"routed",161.70119004975,35,34,true},
["-43:Horde:false"]={"no_quest",-1,0,0,false},
["-43:Horde:true"]={"routed",161.70119004975,35,34,true}
}
local new={["-3:Alliance:true"]=165.59789365590078,["-18:Alliance:true"]=192.13373529766562,["27:Alliance:true"]=146.54270078993264,["28:Alliance:true"]=236.0758665159278,["-3:Horde:true"]=165.59789365590078,["-11:Horde:true"]=699.164482233221,["-18:Horde:true"]=192.13373529766562,["25:Horde:true"]=627.1735030173395,["26:Horde:true"]=645.4672251361478,["27:Horde:true"]=146.54270078993264,["28:Horde:true"]=236.0758665159278,["29:Horde:true"]=384.7497356432043}
local gained=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1439,position=onMap(1439,tx,ty)} end end
objective={{type="monster",npcID=12299,objectiveID=383497,numFulfilled=1,numRequired=10,finished=false,text="Sickly Deer cured: 1/10"}}
for _,r in ipairs(rows) do
 local routeIndex,fromIndex,toIndex
 routeIndex,fromIndex,toIndex,x,y,z,tx,ty=unpack(r)
 for _,s in ipairs({"Alliance","Horde"})do
  side=s
  for _,pin in ipairs({false,true})do
   mode=pin;native=not pin;ready=false;onQuest=s=="Alliance"
   AT.CancelQuestWalking();t=t+40;update()
   local M,W=painted()
   local path=AT.snapshot and AT.snapshot.path
   local selected=AT.snapshot and AT.snapshot.selected
   local txExpected,tyExpected=norm(1439,tx,ty)
   local exact=selected and selected.map==1439 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
   local k=routeIndex..":"..s..":"..tostring(mode)
   local baseline=assert(old[k])
   if new[k] then
    assert(AT.worldStatus=="routed" and path and exact and M>0 and W>0 and math.abs(path.yards-new[k])<.02,
       "missing Darkshore map pin not restored "..k..": "..tostring(AT.worldStatus).." "..tostring(path and path.yards))
    assert(not pin or AT.GetWalkingNavigationID()==-1)
    for i=2,#path.waypoints do assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]),"crossed hostile area") end
    gained=gained+1
   else
    assert(AT.worldStatus==baseline[1] and (not not exact)==baseline[5] and M==baseline[3] and W==baseline[4] and math.abs((path and path.yards or -1)-baseline[2])<.001,
       "unselected route changed "..k..": "..tostring(AT.worldStatus))
   end
  end
 end
end

assert(gained==12)
print("PASS 12 new Darkshore map-pin cases; 276 preserved baseline outcomes, both maps")

do
 local from
 for _,r in ipairs(rows) do if r[1]==-3 then from=r;break end end
 assert(from)
 x,y,z,tx,ty=from[4],from[5],from[6],from[7],from[8]
 mode,native=false,false
 mode=true
 local function guard(tag)
  AT.CancelQuestWalking();t=t+40;update()
  local M,W=painted()
  assert(not (AT.snapshot and AT.snapshot.path) and M==0 and W==0,tag.." admitted an unverified route")
 end
 for _,s in ipairs({"Alliance","Horde"}) do
  side=s
  local Z=z;z=z+30;guard("wrong height");z=Z
  indoors=true;guard("indoors");indoors=false
  instance=true;guard("instance");instance=false
  clientBuild="71140";guard("wrong build");clientBuild="71139"
 end
 side="Unknown";guard("unknown faction")
end
print("PASS nine Darkshore route scope controls")
