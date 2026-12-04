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



id,m,world,tm,mapShown=3761,1449,1,1449,1449
local rows={{1,1,2,-6752.9,-926.5,-271.1066589355469,-6705.3,-1098,-271.8128967285156},{-1,2,1,-6705.3,-1098,-271.8128967285156,-6752.9,-926.5,-271.1066589355469},{2,1,3,-6752.9,-926.5,-271.1066589355469,-6516.5,-1048.9,-271.25140380859375},{-2,3,1,-6516.5,-1048.9,-271.25140380859375,-6752.9,-926.5,-271.1066589355469},{3,1,4,-6752.9,-926.5,-271.1066589355469,-6504.9,-1190.8,-272.1156005859375},{-3,4,1,-6504.9,-1190.8,-272.1156005859375,-6752.9,-926.5,-271.1066589355469},{4,1,5,-6752.9,-926.5,-271.1066589355469,-6454.1,-1089.9,-273.8304443359375},{-4,5,1,-6454.1,-1089.9,-273.8304443359375,-6752.9,-926.5,-271.1066589355469},{5,1,6,-6752.9,-926.5,-271.1066589355469,-6414.3,-1092.2,-268.5763244628906},{-5,6,1,-6414.3,-1092.2,-268.5763244628906,-6752.9,-926.5,-271.1066589355469},{6,1,7,-6752.9,-926.5,-271.1066589355469,-6408.4,-1133.1,-268.5322265625},{-6,7,1,-6408.4,-1133.1,-268.5322265625,-6752.9,-926.5,-271.1066589355469},{7,1,8,-6752.9,-926.5,-271.1066589355469,-6392.1,-1195.1,-272.1982727050781},{-7,8,1,-6392.1,-1195.1,-272.1982727050781,-6752.9,-926.5,-271.1066589355469},{8,2,3,-6705.3,-1098,-271.8128967285156,-6516.5,-1048.9,-271.25140380859375},{-8,3,2,-6516.5,-1048.9,-271.25140380859375,-6705.3,-1098,-271.8128967285156},{9,2,4,-6705.3,-1098,-271.8128967285156,-6504.9,-1190.8,-272.1156005859375},{-9,4,2,-6504.9,-1190.8,-272.1156005859375,-6705.3,-1098,-271.8128967285156},{10,2,5,-6705.3,-1098,-271.8128967285156,-6454.1,-1089.9,-273.8304443359375},{-10,5,2,-6454.1,-1089.9,-273.8304443359375,-6705.3,-1098,-271.8128967285156},{11,2,6,-6705.3,-1098,-271.8128967285156,-6414.3,-1092.2,-268.5763244628906},{-11,6,2,-6414.3,-1092.2,-268.5763244628906,-6705.3,-1098,-271.8128967285156},{12,2,7,-6705.3,-1098,-271.8128967285156,-6408.4,-1133.1,-268.5322265625},{-12,7,2,-6408.4,-1133.1,-268.5322265625,-6705.3,-1098,-271.8128967285156},{13,2,8,-6705.3,-1098,-271.8128967285156,-6392.1,-1195.1,-272.1982727050781},{-13,8,2,-6392.1,-1195.1,-272.1982727050781,-6705.3,-1098,-271.8128967285156},{14,3,4,-6516.5,-1048.9,-271.25140380859375,-6504.9,-1190.8,-272.1156005859375},{-14,4,3,-6504.9,-1190.8,-272.1156005859375,-6516.5,-1048.9,-271.25140380859375},{15,3,5,-6516.5,-1048.9,-271.25140380859375,-6454.1,-1089.9,-273.8304443359375},{-15,5,3,-6454.1,-1089.9,-273.8304443359375,-6516.5,-1048.9,-271.25140380859375},{16,3,6,-6516.5,-1048.9,-271.25140380859375,-6414.3,-1092.2,-268.5763244628906},{-16,6,3,-6414.3,-1092.2,-268.5763244628906,-6516.5,-1048.9,-271.25140380859375},{17,3,7,-6516.5,-1048.9,-271.25140380859375,-6408.4,-1133.1,-268.5322265625},{-17,7,3,-6408.4,-1133.1,-268.5322265625,-6516.5,-1048.9,-271.25140380859375},{18,3,8,-6516.5,-1048.9,-271.25140380859375,-6392.1,-1195.1,-272.1982727050781},{-18,8,3,-6392.1,-1195.1,-272.1982727050781,-6516.5,-1048.9,-271.25140380859375},{19,4,5,-6504.9,-1190.8,-272.1156005859375,-6454.1,-1089.9,-273.8304443359375},{-19,5,4,-6454.1,-1089.9,-273.8304443359375,-6504.9,-1190.8,-272.1156005859375},{20,4,6,-6504.9,-1190.8,-272.1156005859375,-6414.3,-1092.2,-268.5763244628906},{-20,6,4,-6414.3,-1092.2,-268.5763244628906,-6504.9,-1190.8,-272.1156005859375},{21,4,7,-6504.9,-1190.8,-272.1156005859375,-6408.4,-1133.1,-268.5322265625},{-21,7,4,-6408.4,-1133.1,-268.5322265625,-6504.9,-1190.8,-272.1156005859375},{22,4,8,-6504.9,-1190.8,-272.1156005859375,-6392.1,-1195.1,-272.1982727050781},{-22,8,4,-6392.1,-1195.1,-272.1982727050781,-6504.9,-1190.8,-272.1156005859375},{23,5,6,-6454.1,-1089.9,-273.8304443359375,-6414.3,-1092.2,-268.5763244628906},{-23,6,5,-6414.3,-1092.2,-268.5763244628906,-6454.1,-1089.9,-273.8304443359375},{24,5,7,-6454.1,-1089.9,-273.8304443359375,-6408.4,-1133.1,-268.5322265625},{-24,7,5,-6408.4,-1133.1,-268.5322265625,-6454.1,-1089.9,-273.8304443359375},{25,5,8,-6454.1,-1089.9,-273.8304443359375,-6392.1,-1195.1,-272.1982727050781},{-25,8,5,-6392.1,-1195.1,-272.1982727050781,-6454.1,-1089.9,-273.8304443359375},{26,6,7,-6414.3,-1092.2,-268.5763244628906,-6408.4,-1133.1,-268.5322265625},{-26,7,6,-6408.4,-1133.1,-268.5322265625,-6414.3,-1092.2,-268.5763244628906},{27,6,8,-6414.3,-1092.2,-268.5763244628906,-6392.1,-1195.1,-272.1982727050781},{-27,8,6,-6392.1,-1195.1,-272.1982727050781,-6414.3,-1092.2,-268.5763244628906},{28,7,8,-6408.4,-1133.1,-268.5322265625,-6392.1,-1195.1,-272.1982727050781},{-28,8,7,-6392.1,-1195.1,-272.1982727050781,-6408.4,-1133.1,-268.5322265625}}
local old={
["1:Alliance:false"]={"routed",952.92099502488,39,198,true},
["1:Alliance:true"]={"routed",952.92099502488,39,198,true},
["1:Horde:false"]={"routed",952.92099502488,39,198,true},
["1:Horde:true"]={"routed",952.92099502488,39,198,true},
["-1:Alliance:false"]={"routed",952.92099502488,39,198,true},
["-1:Alliance:true"]={"routed",952.92099502488,39,198,true},
["-1:Horde:false"]={"routed",952.92099502488,39,198,true},
["-1:Horde:true"]={"routed",952.92099502488,39,198,true},
["2:Alliance:false"]={"routed",865.59309054726,39,186,true},
["2:Alliance:true"]={"routed",865.59309054726,39,186,true},
["2:Horde:false"]={"routed",865.59309054726,39,186,true},
["2:Horde:true"]={"routed",865.59309054726,39,186,true},
["-2:Alliance:false"]={"routed",865.59309054726,39,186,true},
["-2:Alliance:true"]={"routed",865.59309054726,39,186,true},
["-2:Horde:false"]={"routed",865.59309054726,39,186,true},
["-2:Horde:true"]={"routed",865.59309054726,39,186,true},
["3:Alliance:false"]={"routed",1012.1738985075,39,222,true},
["3:Alliance:true"]={"routed",1012.1738985075,39,222,true},
["3:Horde:false"]={"routed",1012.1738985075,39,222,true},
["3:Horde:true"]={"routed",1012.1738985075,39,222,true},
["-3:Alliance:false"]={"routed",1012.1738985075,39,222,true},
["-3:Alliance:true"]={"routed",1012.1738985075,39,222,true},
["-3:Horde:false"]={"routed",1012.1738985075,39,222,true},
["-3:Horde:true"]={"routed",1012.1738985075,39,222,true},
["4:Alliance:false"]={"routed",918.58298905473,39,196,true},
["4:Alliance:true"]={"routed",918.58298905473,39,196,true},
["4:Horde:false"]={"routed",918.58298905473,39,196,true},
["4:Horde:true"]={"routed",918.58298905473,39,196,true},
["-4:Alliance:false"]={"routed",918.58298905473,39,196,true},
["-4:Alliance:true"]={"routed",918.58298905473,39,196,true},
["-4:Horde:false"]={"routed",918.58298905473,39,196,true},
["-4:Horde:true"]={"routed",918.58298905473,39,196,true},
["5:Alliance:false"]={"routed",929.84041393035,39,198,true},
["5:Alliance:true"]={"routed",929.84041393035,39,198,true},
["5:Horde:false"]={"routed",929.84041393035,39,198,true},
["5:Horde:true"]={"routed",929.84041393035,39,198,true},
["-5:Alliance:false"]={"routed",929.84041393035,38,198,true},
["-5:Alliance:true"]={"routed",929.84041393035,38,198,true},
["-5:Horde:false"]={"routed",929.84041393035,38,198,true},
["-5:Horde:true"]={"routed",929.84041393035,38,198,true},
["6:Alliance:false"]={"routed",969.64140895522,39,208,true},
["6:Alliance:true"]={"routed",969.64140895522,39,208,true},
["6:Horde:false"]={"routed",969.64140895522,39,208,true},
["6:Horde:true"]={"routed",969.64140895522,39,208,true},
["-6:Alliance:false"]={"routed",969.64140895522,39,208,true},
["-6:Alliance:true"]={"routed",969.64140895522,39,208,true},
["-6:Horde:false"]={"routed",969.64140895522,39,208,true},
["-6:Horde:true"]={"routed",969.64140895522,39,208,true},
["7:Alliance:false"]={"routed",1035.254479602,39,222,true},
["7:Alliance:true"]={"routed",1035.254479602,39,222,true},
["7:Horde:false"]={"routed",1035.254479602,39,222,true},
["7:Horde:true"]={"routed",1035.254479602,39,222,true},
["-7:Alliance:false"]={"provider_missing",-1,0,0,false},
["-7:Alliance:true"]={"routed",1015.7802874839,12,124,true},
["-7:Horde:false"]={"routed",1015.7802991996,12,128,true},
["-7:Horde:true"]={"routed",1015.7802991996,12,128,true},
["8:Alliance:false"]={"routed",210.82813134328,39,48,true},
["8:Alliance:true"]={"routed",210.82813134328,39,48,true},
["8:Horde:false"]={"routed",210.82813134328,39,48,true},
["8:Horde:true"]={"routed",210.82813134328,39,48,true},
["-8:Alliance:false"]={"routed",210.82813134328,39,48,true},
["-8:Alliance:true"]={"routed",210.82813134328,39,48,true},
["-8:Horde:false"]={"routed",210.82813134328,39,48,true},
["-8:Horde:true"]={"routed",210.82813134328,39,48,true},
["9:Alliance:false"]={"routed",238.57168557214,39,50,true},
["9:Alliance:true"]={"routed",238.57168557214,39,50,true},
["9:Horde:false"]={"routed",238.57168557214,39,50,true},
["9:Horde:true"]={"routed",238.57168557214,39,50,true},
["-9:Alliance:false"]={"routed",238.57168557214,39,50,true},
["-9:Alliance:true"]={"routed",238.57168557214,39,50,true},
["-9:Horde:false"]={"routed",238.57168557214,39,50,true},
["-9:Horde:true"]={"routed",238.57168557214,39,50,true},
["10:Alliance:false"]={"routed",258.02359402985,39,64,true},
["10:Alliance:true"]={"routed",258.02359402985,39,64,true},
["10:Horde:false"]={"routed",258.02359402985,39,64,true},
["10:Horde:true"]={"routed",258.02359402985,39,64,true},
["-10:Alliance:false"]={"routed",258.02359402985,39,64,true},
["-10:Alliance:true"]={"routed",258.02359402985,39,64,true},
["-10:Horde:false"]={"routed",258.02359402985,39,64,true},
["-10:Horde:true"]={"routed",258.02359402985,39,64,true},
["11:Alliance:false"]={"routed",294.52736318408,39,74,true},
["11:Alliance:true"]={"routed",294.52736318408,39,74,true},
["11:Horde:false"]={"routed",294.52736318408,39,74,true},
["11:Horde:true"]={"routed",294.52736318408,39,74,true},
["-11:Alliance:false"]={"routed",294.52736318408,39,74,true},
["-11:Alliance:true"]={"routed",294.52736318408,39,74,true},
["-11:Horde:false"]={"routed",294.52736318408,39,74,true},
["-11:Horde:true"]={"routed",294.52736318408,39,74,true},
["12:Alliance:false"]={"routed",311.01349253731,39,74,true},
["12:Alliance:true"]={"routed",311.01349253731,39,74,true},
["12:Horde:false"]={"routed",311.01349253731,39,74,true},
["12:Horde:true"]={"routed",311.01349253731,39,74,true},
["-12:Alliance:false"]={"routed",311.01349253731,39,74,true},
["-12:Alliance:true"]={"routed",311.01349253731,39,74,true},
["-12:Horde:false"]={"routed",311.01349253731,39,74,true},
["-12:Horde:true"]={"routed",311.01349253731,39,74,true},
["13:Alliance:false"]={"routed",367.30061691542,39,84,true},
["13:Alliance:true"]={"routed",367.30061691542,39,84,true},
["13:Horde:false"]={"routed",367.30061691542,39,84,true},
["13:Horde:true"]={"routed",367.30061691542,39,84,true},
["-13:Alliance:false"]={"provider_missing",-1,0,0,false},
["-13:Alliance:true"]={"routed",364.19551612955,30,46,true},
["-13:Horde:false"]={"routed",364.19551320062,28,50,true},
["-13:Horde:true"]={"routed",364.19551320062,28,50,true},
["14:Alliance:false"]={"routed",146.5808079602,37,36,true},
["14:Alliance:true"]={"routed",146.5808079602,37,36,true},
["14:Horde:false"]={"routed",146.5808079602,37,36,true},
["14:Horde:true"]={"routed",146.5808079602,37,36,true},
["-14:Alliance:false"]={"routed",146.5808079602,37,36,true},
["-14:Alliance:true"]={"routed",146.5808079602,37,36,true},
["-14:Horde:false"]={"routed",146.5808079602,37,36,true},
["-14:Horde:true"]={"routed",146.5808079602,37,36,true},
["15:Alliance:false"]={"routed",94.15664079602,23,22,true},
["15:Alliance:true"]={"routed",94.15664079602,23,22,true},
["15:Horde:false"]={"routed",94.15664079602,23,22,true},
["15:Horde:true"]={"routed",94.15664079602,23,22,true},
["-15:Alliance:false"]={"routed",94.15664079602,23,22,true},
["-15:Alliance:true"]={"routed",94.15664079602,23,22,true},
["-15:Horde:false"]={"routed",94.15664079602,23,22,true},
["-15:Horde:true"]={"routed",94.15664079602,23,22,true},
["16:Alliance:false"]={"routed",137.25486169154,33,32,true},
["16:Alliance:true"]={"routed",137.25486169154,33,32,true},
["16:Horde:false"]={"routed",137.25486169154,33,32,true},
["16:Horde:true"]={"routed",137.25486169154,33,32,true},
["-16:Alliance:false"]={"routed",137.25486169154,32,32,true},
["-16:Alliance:true"]={"routed",137.25486169154,32,32,true},
["-16:Horde:false"]={"routed",137.25486169154,32,32,true},
["-16:Horde:true"]={"routed",137.25486169154,32,32,true},
["17:Alliance:false"]={"routed",153.74099104478,33,32,true},
["17:Alliance:true"]={"routed",153.74099104478,33,32,true},
["17:Horde:false"]={"routed",153.74099104478,33,32,true},
["17:Horde:true"]={"routed",153.74099104478,33,32,true},
["-17:Alliance:false"]={"routed",153.74099104478,33,32,true},
["-17:Alliance:true"]={"routed",153.74099104478,33,32,true},
["-17:Horde:false"]={"routed",153.74099104478,33,32,true},
["-17:Horde:true"]={"routed",153.74099104478,33,32,true},
["18:Alliance:false"]={"routed",210.02811542289,43,42,true},
["18:Alliance:true"]={"routed",210.02811542289,43,42,true},
["18:Horde:false"]={"routed",210.02811542289,43,42,true},
["18:Horde:true"]={"routed",210.02811542289,43,42,true},
["-18:Alliance:false"]={"provider_missing",-1,0,0,false},
["-18:Alliance:true"]={"routed",209.28953596356,28,28,true},
["-18:Horde:false"]={"routed",209.28953596356,28,28,true},
["-18:Horde:true"]={"routed",209.28953596356,28,28,true},
["19:Alliance:false"]={"routed",126.5631681592,27,26,true},
["19:Alliance:true"]={"routed",126.5631681592,27,26,true},
["19:Horde:false"]={"routed",126.5631681592,27,26,true},
["19:Horde:true"]={"routed",126.5631681592,27,26,true},
["-19:Alliance:false"]={"routed",126.5631681592,27,26,true},
["-19:Alliance:true"]={"routed",126.5631681592,27,26,true},
["-19:Horde:false"]={"routed",126.5631681592,27,26,true},
["-19:Horde:true"]={"routed",126.5631681592,27,26,true},
["20:Alliance:false"]={"routed",135.08909850746,25,24,true},
["20:Alliance:true"]={"routed",135.08909850746,25,24,true},
["20:Horde:false"]={"routed",135.08909850746,25,24,true},
["20:Horde:true"]={"routed",135.08909850746,25,24,true},
["-20:Alliance:false"]={"routed",135.08909850746,25,24,true},
["-20:Alliance:true"]={"routed",135.08909850746,25,24,true},
["-20:Horde:false"]={"routed",135.08909850746,25,24,true},
["-20:Horde:true"]={"routed",135.08909850746,25,24,true},
["21:Alliance:false"]={"routed",125.19742089552,25,24,true},
["21:Alliance:true"]={"routed",125.19742089552,25,24,true},
["21:Horde:false"]={"routed",125.19742089552,25,24,true},
["21:Horde:true"]={"routed",125.19742089552,25,24,true},
["-21:Alliance:false"]={"routed",125.19742089552,25,24,true},
["-21:Alliance:true"]={"routed",125.19742089552,25,24,true},
["-21:Horde:false"]={"routed",125.19742089552,25,24,true},
["-21:Horde:true"]={"routed",125.19742089552,25,24,true},
["22:Alliance:false"]={"routed",135.88911442786,31,30,true},
["22:Alliance:true"]={"routed",135.88911442786,31,30,true},
["22:Horde:false"]={"routed",135.88911442786,31,30,true},
["22:Horde:true"]={"routed",135.88911442786,31,30,true},
["-22:Alliance:false"]={"provider_missing",-1,0,0,false},
["-22:Alliance:true"]={"provider_missing",-1,0,0,false},
["-22:Horde:false"]={"provider_missing",-1,0,0,false},
["-22:Horde:true"]={"provider_missing",-1,0,0,false},
["23:Alliance:false"]={"routed",43.098220895522,11,10,true},
["23:Alliance:true"]={"routed",43.098220895522,11,10,true},
["23:Horde:false"]={"routed",43.098220895522,11,10,true},
["23:Horde:true"]={"routed",43.098220895522,11,10,true},
["-23:Alliance:false"]={"routed",43.098220895522,10,10,true},
["-23:Alliance:true"]={"routed",43.098220895522,10,10,true},
["-23:Horde:false"]={"routed",43.098220895522,10,10,true},
["-23:Horde:true"]={"routed",43.098220895522,10,10,true},
["24:Alliance:false"]={"routed",64.247323383085,13,12,true},
["24:Alliance:true"]={"routed",64.247323383085,13,12,true},
["24:Horde:false"]={"routed",64.247323383085,13,12,true},
["24:Horde:true"]={"routed",64.247323383085,13,12,true},
["-24:Alliance:false"]={"routed",64.247323383085,13,12,true},
["-24:Alliance:true"]={"routed",64.247323383085,13,12,true},
["-24:Horde:false"]={"routed",64.247323383085,13,12,true},
["-24:Horde:true"]={"routed",64.247323383085,13,12,true},
["25:Alliance:false"]={"routed",129.86039402985,27,26,true},
["25:Alliance:true"]={"routed",129.86039402985,27,26,true},
["25:Horde:false"]={"routed",129.86039402985,27,26,true},
["25:Horde:true"]={"routed",129.86039402985,27,26,true},
["-25:Alliance:false"]={"provider_missing",-1,0,0,false},
["-25:Alliance:true"]={"provider_missing",-1,0,0,false},
["-25:Horde:false"]={"provider_missing",-1,0,0,false},
["-25:Horde:true"]={"provider_missing",-1,0,0,false},
["26:Alliance:false"]={"routed",39.800995024876,11,10,true},
["26:Alliance:true"]={"routed",39.800995024876,11,10,true},
["26:Horde:false"]={"routed",39.800995024876,11,10,true},
["26:Horde:true"]={"routed",39.800995024876,11,10,true},
["-26:Alliance:false"]={"routed",39.800995024876,11,10,true},
["-26:Alliance:true"]={"routed",39.800995024876,11,10,true},
["-26:Horde:false"]={"routed",39.800995024876,11,10,true},
["-26:Horde:true"]={"routed",39.800995024876,11,10,true},
["27:Alliance:false"]={"routed",105.41406567164,25,24,true},
["27:Alliance:true"]={"routed",105.41406567164,25,24,true},
["27:Horde:false"]={"routed",105.41406567164,25,24,true},
["27:Horde:true"]={"routed",105.41406567164,25,24,true},
["-27:Alliance:false"]={"provider_missing",-1,0,0,false},
["-27:Alliance:true"]={"provider_missing",-1,0,0,false},
["-27:Horde:false"]={"provider_missing",-1,0,0,false},
["-27:Horde:true"]={"provider_missing",-1,0,0,false},
["28:Alliance:false"]={"routed",65.613070646766,15,14,true},
["28:Alliance:true"]={"routed",65.613070646766,15,14,true},
["28:Horde:false"]={"routed",65.613070646766,15,14,true},
["28:Horde:true"]={"routed",65.613070646766,15,14,true},
["-28:Alliance:false"]={"provider_missing",-1,0,0,false},
["-28:Alliance:true"]={"provider_missing",-1,0,0,false},
["-28:Horde:false"]={"provider_missing",-1,0,0,false},
["-28:Horde:true"]={"provider_missing",-1,0,0,false}
}
local new={["-28:Alliance:true"]=71.35207247070602,["-28:Horde:true"]=71.35207247070602,["-27:Alliance:true"]=112.3077404635419,["-27:Horde:true"]=112.3077404635419,["-25:Alliance:true"]=131.0890905969171,["-25:Horde:true"]=131.0890905969171,["-22:Alliance:true"]=125.6177739411708,["-22:Horde:true"]=125.6177739411708,["-7:Alliance:false"]=1015.780285123784,["-13:Alliance:false"]=364.19552377804195,["-18:Alliance:false"]=209.2895326181226,["-22:Alliance:false"]=125.6177739411708,["-25:Alliance:false"]=131.0890905969171,["-27:Alliance:false"]=112.3077404635419,["-28:Alliance:false"]=71.35207247070602,["-22:Horde:false"]=125.6177739411708,["-25:Horde:false"]=131.0890905969171,["-27:Horde:false"]=112.3077404635419,["-28:Horde:false"]=71.35207247070602}
local gained=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1449,position=onMap(1449,tx,ty)} end end

for _,r in ipairs(rows) do
 local routeIndex,fromIndex,toIndex
 routeIndex,fromIndex,toIndex,x,y,z,tx,ty=unpack(r)
 for _,s in ipairs({"Alliance","Horde"})do
  side=s;id=s=="Alliance" and 3764 or 3761
  objective={{type="item",itemID=11018,objectiveID=s=="Alliance" and 380640 or 380578,numFulfilled=3,numRequired=20,finished=false,text="Un\'Goro Soil: 3/20"}}
  for _,pin in ipairs({false,true})do
   mode=pin;native=not pin;ready=false;onQuest=true
   AT.CancelQuestWalking();t=t+40;update()
   local M,W=painted()
   local path=AT.snapshot and AT.snapshot.path
   local selected=AT.snapshot and AT.snapshot.selected
   local txExpected,tyExpected=norm(1449,tx,ty)
   local exact=selected and selected.map==1449 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
   local k=routeIndex..":"..s..":"..tostring(mode)
   local baseline=assert(old[k])
   if new[k] then
    assert(AT.worldStatus=="routed" and path and exact and M>0 and W>0 and math.abs(path.yards-new[k])<.02,
       "missing soil route not restored "..k..": "..tostring(AT.worldStatus).." "..tostring(path and path.yards))
    assert(not pin or AT.GetWalkingNavigationID()==-1)
    assert(pin or path.questSurveyPhase=="ungoro-soil" and AT.IsQuestSurveyPhaseCurrent(path))
    for i=2,#path.waypoints do assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]),"crossed hostile area") end
    gained=gained+1
   else
    assert(AT.worldStatus==baseline[1] and (not not exact)==baseline[5] and M==baseline[3] and W==baseline[4] and math.abs((path and path.yards or -1)-baseline[2])<.001,
       "unselected route changed "..k..": "..tostring(AT.worldStatus))
   end
  end
 end
end

assert(gained==19)
print("PASS 19 new Un\'Goro Soil routes; 205 preserved baseline outcomes, both maps")

do
 -- First common missing direction (-28) has independent valid quest
 -- and manual proofs, so it exercises the two modes without fixtures
 -- turning an unsafe straight-line fallback into a passing check.
 local here
 for _,r in ipairs(rows) do if r[1]==-28 then here=r;break end end
 assert(here)
 x,y,z,tx,ty=here[4],here[5],here[6],here[7],here[8]
 side,id="Alliance",3764
 mode,native,ready,onQuest=false,true,false,true
 objective={{type="item",itemID=11018,objectiveID=380640,numRequired=20,numFulfilled=3,finished=false,text="Un'Goro Soil: 3/20"}}
 AT.CancelQuestWalking();t=t+40;update()
 local p=assert(AT.snapshot.path)
 assert(p.questSurveyPhase=="ungoro-soil" and AT.IsQuestSurveyPhaseCurrent(p))
 local function withdrawn()
  t=t+40;update()
  assert(not AT.IsQuestSurveyPhaseCurrent(p),"obsolete verified quest route not invalidated")
  local path=AT.snapshot and AT.snapshot.path
  assert(not path or path.questSurveyPhase~="ungoro-soil","obsolete surveyed geometry survived withdrawal")
 end
 objective[1].objectiveID=380578;withdrawn()
 objective[1].objectiveID=380640;objective[1].finished=true;withdrawn()
 objective[1].finished=false;onQuest=false;withdrawn()
 onQuest=true;ready=false
 mode=true;native=false
 AT.CancelQuestWalking();t=t+40;update()
 assert(AT.snapshot.path and AT.GetWalkingNavigationID()==-1,"manual route did not recover")
 local function guard(label)
  AT.CancelQuestWalking();t=t+40;update()
  local M,W=painted()
  assert(not (AT.snapshot and AT.snapshot.path) and M==0 and W==0,label.." admitted unverified route")
 end
 local originalZ=z;z=z+30;guard("wrong height");z=originalZ
 indoors=true;guard("indoors");indoors=false
 instance=true;guard("instance");instance=false
 clientBuild="71140";guard("wrong build");clientBuild="71139"
 side="Unknown";guard("unknown faction");side="Alliance"
 local originalTX=tx;tx=tx+1;guard("unproved pin offset");tx=originalTX
end
print("PASS soil phase withdrawal and six manual scope guards")
