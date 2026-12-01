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

local examples={{1,3362,1,2,-8979.7,-2152.1,11.036401748657227,-8727.4,-2215.2,10.368224143981934,{5490,5485}},{2,3362,2,1,-8727.4,-2215.2,10.368224143981934,-8979.7,-2152.1,11.036401748657227,{5490,5485}},{3,3362,1,2,-8968.8,-2205,8.89604377746582,-8727.4,-2215.2,10.368224143981934,{5490,5485}},{4,3362,2,1,-8727.4,-2215.2,10.368224143981934,-8968.8,-2205,8.89604377746582,{5490,5485}},{5,3362,1,2,-8755.9,-2266.9,9.442195892333984,-8915.5,-2115.6,10.208524703979492,{5490,5485}},{6,3362,2,1,-8915.5,-2115.6,10.208524703979492,-8755.9,-2266.9,9.442195892333984,{5490,5485}},{7,3362,1,2,-8915.2,-2114.4,10.57278060913086,-8727.4,-2215.2,10.368224143981934,{5490,5485}},{8,3362,2,1,-8727.4,-2215.2,10.368224143981934,-8915.2,-2114.4,10.57278060913086,{5490,5485}},{9,3362,1,2,-8755.9,-2266.9,9.442195892333984,-8936.3,-2168,8.932771682739258,{5490,5485}},{10,3362,2,1,-8936.3,-2168,8.932771682739258,-8755.9,-2266.9,9.442195892333984,{5490,5485}},{11,3362,1,2,-8921.4,-2266.8,8.877119064331055,-8727.4,-2215.2,10.368224143981934,{5490,5485}},{12,3362,2,1,-8727.4,-2215.2,10.368224143981934,-8921.4,-2266.8,8.877119064331055,{5490,5485}},{15,3362,1,2,-8755.9,-2266.9,9.442195892333984,-8943.2,-2277.4,8.917987823486328,{5490,5485}},{16,3362,2,1,-8943.2,-2277.4,8.917987823486328,-8755.9,-2266.9,9.442195892333984,{5490,5485}},{17,3362,1,2,-8915.2,-2114.4,10.57278060913086,-8902.2,-2294.5,8.878146171569824,{5490,5485}},{18,3362,2,1,-8902.2,-2294.5,8.878146171569824,-8915.2,-2114.4,10.57278060913086,{5490,5485}},{21,5863,1,2,-8533.1,-2884.3,9.529905319213867,-8215,-2951.3,16.06310272216797,{5474,5472,12046}},{22,5863,2,1,-8215,-2951.3,16.06310272216797,-8533.1,-2884.3,9.529905319213867,{5474,5472,12046}},{23,5863,1,2,-8518.9,-2854.4,9.641922950744629,-8215,-2951.3,16.06310272216797,{5474,5472,12046}},{24,5863,2,1,-8215,-2951.3,16.06310272216797,-8518.9,-2854.4,9.641922950744629,{5474,5472,12046}},{25,5863,1,2,-8518.9,-2854.4,9.641922950744629,-8359.8,-3129.1,8.685099601745605,{5474,5472,12046}},{26,5863,2,1,-8359.8,-3129.1,8.685099601745605,-8518.9,-2854.4,9.641922950744629,{5474,5472,12046}},{29,5863,1,2,-8533.1,-2884.3,9.529905319213867,-8359.8,-3129.1,8.685099601745605,{5474,5472,12046}},{30,5863,2,1,-8359.8,-3129.1,8.685099601745605,-8533.1,-2884.3,9.529905319213867,{5474,5472,12046}},{33,5863,1,2,-8501.2,-3024.1,8.898327827453613,-8215,-2951.3,16.06310272216797,{5474,5472,12046}},{34,5863,2,1,-8215,-2951.3,16.06310272216797,-8501.2,-3024.1,8.898327827453613,{5474,5472,12046}},{43,8366,1,3,-7842.1,-5104.5,6.690967082977295,-8086.3,-5313,0.9717534184455872,{7855,7856,7857,7858}},{44,8366,3,1,-8086.3,-5313,0.9717534184455872,-7842.1,-5104.5,6.690967082977295,{7855,7856,7857,7858}},{47,8366,1,3,-7842.1,-5104.5,6.690967082977295,-8033.2,-5353.4,1.4558866024017334,{7855,7856,7857,7858}},{48,8366,3,1,-8033.2,-5353.4,1.4558866024017334,-7842.1,-5104.5,6.690967082977295,{7855,7856,7857,7858}},{51,8366,1,3,-7842.1,-5104.5,6.690967082977295,-8075,-5296.6,0.6133723855018616,{7855,7856,7857,7858}},{52,8366,3,1,-8075,-5296.6,0.6133723855018616,-7842.1,-5104.5,6.690967082977295,{7855,7856,7857,7858}}}

-- Official 71139 observation pairs: player kill-credit poses, not claimed creature spawns.
local expected={["1:Alliance:false"]={"routed",283.61735866528,10,34,3362,true},
["1:Alliance:true"]={"routed",283.61735866528,10,34,-1,true},
["2:Alliance:false"]={"routed",277.80694925373,41,64,3362,true},
["2:Alliance:true"]={"routed",277.80694925373,41,64,-1,true},
["3:Alliance:false"]={"routed",259.95507263682,39,62,3362,true},
["3:Alliance:true"]={"routed",259.95507263682,39,62,-1,true},
["4:Alliance:false"]={"routed",259.95507263682,41,62,3362,true},
["4:Alliance:true"]={"routed",259.95507263682,41,62,-1,true},
["5:Alliance:false"]={"routed",234.47444378109,41,44,3362,true},
["5:Alliance:true"]={"routed",234.47444378109,41,44,-1,true},
["6:Alliance:false"]={"routed",234.47444378109,41,44,3362,true},
["6:Alliance:true"]={"routed",234.47444378109,41,44,-1,true},
["7:Alliance:false"]={"routed",230.61148656716,39,48,3362,true},
["7:Alliance:true"]={"routed",230.61148656716,39,48,-1,true},
["8:Alliance:false"]={"routed",230.61148656716,41,48,3362,true},
["8:Alliance:true"]={"routed",230.61148656716,41,48,-1,true},
["9:Alliance:false"]={"routed",222.65128756219,41,46,3362,true},
["9:Alliance:true"]={"routed",222.65128756219,41,46,-1,true},
["10:Alliance:false"]={"routed",222.65128756219,39,46,3362,true},
["10:Alliance:true"]={"routed",222.65128756219,39,46,-1,true},
["11:Alliance:false"]={"routed",233.34298109453,41,52,3362,true},
["11:Alliance:true"]={"routed",233.34298109453,41,52,-1,true},
["12:Alliance:false"]={"routed",233.34298109453,41,52,3362,true},
["12:Alliance:true"]={"routed",233.34298109453,41,52,-1,true},
["15:Alliance:false"]={"routed",210.82813134328,41,48,3362,true},
["15:Alliance:true"]={"routed",210.82813134328,41,48,-1,true},
["16:Alliance:false"]={"routed",210.82813134328,39,48,3362,true},
["16:Alliance:true"]={"routed",210.82813134328,39,48,-1,true},
["17:Alliance:false"]={"routed",192.97625472637,39,46,3362,true},
["17:Alliance:true"]={"routed",192.97625472637,39,46,-1,true},
["18:Alliance:false"]={"routed",192.97625472637,39,46,3362,true},
["18:Alliance:true"]={"routed",192.97625472637,39,46,-1,true},
["21:Alliance:false"]={"routed",345.76899725288,24,46,5863,true},
["21:Alliance:true"]={"routed",345.76899725288,24,46,-1,true},
["22:Alliance:false"]={"routed",91.425146268657,19,18,5863,false},
["22:Alliance:true"]={"routed",344.78576716418,39,80,-1,true},
["23:Alliance:false"]={"routed",346.71724577114,41,78,5863,true},
["23:Alliance:true"]={"routed",346.71724577114,41,78,-1,true},
["24:Alliance:false"]={"routed",346.71724577114,39,78,5863,true},
["24:Alliance:true"]={"routed",346.71724577114,39,78,-1,true},
["25:Alliance:false"]={"routed",344.55148258706,39,70,5863,true},
["25:Alliance:true"]={"routed",344.55148258706,39,70,-1,true},
["26:Alliance:false"]={"routed",344.55148258706,39,70,5863,true},
["26:Alliance:true"]={"routed",344.55148258706,39,70,-1,true},
["29:Alliance:false"]={"routed",317.24983418317,26,32,5863,true},
["29:Alliance:true"]={"routed",317.24983418317,26,32,-1,true},
["30:Alliance:false"]={"routed",147.71227064677,29,28,5863,false},
["30:Alliance:true"]={"routed",319.30513830846,39,62,-1,true},
["33:Alliance:false"]={"routed",308.28199800995,39,70,5863,true},
["33:Alliance:true"]={"routed",308.28199800995,39,70,-1,true},
["34:Alliance:false"]={"routed",308.28199800995,39,70,5863,true},
["34:Alliance:true"]={"routed",308.28199800995,39,70,-1,true},
["43:Alliance:false"]={"routed",343.18573532338,39,68,8366,true},
["43:Alliance:true"]={"routed",343.18573532338,39,68,-1,true},
["44:Alliance:false"]={"routed",343.18573532338,39,68,8366,true},
["44:Alliance:true"]={"routed",343.18573532338,39,68,-1,true},
["47:Alliance:false"]={"routed",325.89959004975,39,62,8366,true},
["47:Alliance:true"]={"routed",325.89959004975,39,62,-1,true},
["48:Alliance:false"]={"routed",325.89959004975,39,62,8366,true},
["48:Alliance:true"]={"routed",325.89959004975,39,62,-1,true},
["51:Alliance:false"]={"routed",328.63108457711,39,66,8366,true},
["51:Alliance:true"]={"routed",328.63108457711,39,66,-1,true},
["52:Alliance:false"]={"routed",328.63108457711,41,66,8366,true},
["52:Alliance:true"]={"routed",328.63108457711,41,66,-1,true},
["1:Horde:false"]={"routed",283.61735866528,10,34,3362,true},
["1:Horde:true"]={"routed",283.61735866528,10,34,-1,true},
["2:Horde:false"]={"routed",277.80694925373,41,64,3362,true},
["2:Horde:true"]={"routed",277.80694925373,41,64,-1,true},
["3:Horde:false"]={"routed",259.95507263682,39,62,3362,true},
["3:Horde:true"]={"routed",259.95507263682,39,62,-1,true},
["4:Horde:false"]={"routed",259.95507263682,41,62,3362,true},
["4:Horde:true"]={"routed",259.95507263682,41,62,-1,true},
["5:Horde:false"]={"routed",234.47444378109,41,44,3362,true},
["5:Horde:true"]={"routed",234.47444378109,41,44,-1,true},
["6:Horde:false"]={"routed",234.47444378109,41,44,3362,true},
["6:Horde:true"]={"routed",234.47444378109,41,44,-1,true},
["7:Horde:false"]={"routed",230.61148656716,39,48,3362,true},
["7:Horde:true"]={"routed",230.61148656716,39,48,-1,true},
["8:Horde:false"]={"routed",230.61148656716,41,48,3362,true},
["8:Horde:true"]={"routed",230.61148656716,41,48,-1,true},
["9:Horde:false"]={"routed",222.65128756219,41,46,3362,true},
["9:Horde:true"]={"routed",222.65128756219,41,46,-1,true},
["10:Horde:false"]={"routed",222.65128756219,39,46,3362,true},
["10:Horde:true"]={"routed",222.65128756219,39,46,-1,true},
["11:Horde:false"]={"routed",233.34298109453,41,52,3362,true},
["11:Horde:true"]={"routed",233.34298109453,41,52,-1,true},
["12:Horde:false"]={"routed",233.34298109453,41,52,3362,true},
["12:Horde:true"]={"routed",233.34298109453,41,52,-1,true},
["15:Horde:false"]={"routed",210.82813134328,41,48,3362,true},
["15:Horde:true"]={"routed",210.82813134328,41,48,-1,true},
["16:Horde:false"]={"routed",210.82813134328,39,48,3362,true},
["16:Horde:true"]={"routed",210.82813134328,39,48,-1,true},
["17:Horde:false"]={"routed",192.97625472637,39,46,3362,true},
["17:Horde:true"]={"routed",192.97625472637,39,46,-1,true},
["18:Horde:false"]={"routed",192.97625472637,39,46,3362,true},
["18:Horde:true"]={"routed",192.97625472637,39,46,-1,true},
["21:Horde:false"]={"routed",345.76899725288,24,46,5863,true},
["21:Horde:true"]={"routed",345.76899725288,24,46,-1,true},
["22:Horde:false"]={"routed",91.425146268657,19,18,5863,false},
["22:Horde:true"]={"routed",344.78576716418,39,80,-1,true},
["23:Horde:false"]={"routed",346.71724577114,41,78,5863,true},
["23:Horde:true"]={"routed",346.71724577114,41,78,-1,true},
["24:Horde:false"]={"routed",346.71724577114,39,78,5863,true},
["24:Horde:true"]={"routed",346.71724577114,39,78,-1,true},
["25:Horde:false"]={"routed",344.55148258706,39,70,5863,true},
["25:Horde:true"]={"routed",344.55148258706,39,70,-1,true},
["26:Horde:false"]={"routed",344.55148258706,39,70,5863,true},
["26:Horde:true"]={"routed",344.55148258706,39,70,-1,true},
["29:Horde:false"]={"routed",317.24983418317,26,32,5863,true},
["29:Horde:true"]={"routed",317.24983418317,26,32,-1,true},
["30:Horde:false"]={"routed",147.71227064677,29,28,5863,false},
["30:Horde:true"]={"routed",319.30513830846,39,62,-1,true},
["33:Horde:false"]={"routed",308.28199800995,39,70,5863,true},
["33:Horde:true"]={"routed",308.28199800995,39,70,-1,true},
["34:Horde:false"]={"routed",308.28199800995,39,70,5863,true},
["34:Horde:true"]={"routed",308.28199800995,39,70,-1,true},
["43:Horde:false"]={"routed",343.18573532338,39,68,8366,true},
["43:Horde:true"]={"routed",343.18573532338,39,68,-1,true},
["44:Horde:false"]={"routed",343.18573532338,39,68,8366,true},
["44:Horde:true"]={"routed",343.18573532338,39,68,-1,true},
["47:Horde:false"]={"routed",325.89959004975,39,62,8366,true},
["47:Horde:true"]={"routed",325.89959004975,39,62,-1,true},
["48:Horde:false"]={"routed",325.89959004975,39,62,8366,true},
["48:Horde:true"]={"routed",325.89959004975,39,62,-1,true},
["51:Horde:false"]={"routed",328.63108457711,39,66,8366,true},
["51:Horde:true"]={"routed",328.63108457711,39,66,-1,true},
["52:Horde:false"]={"routed",328.63108457711,41,66,8366,true},
["52:Horde:true"]={"routed",328.63108457711,41,66,-1,true}}
local changed={[1]=true,[21]=true,[29]=true}
m,tm,mapShown,world=1446,1446,1446,1
local pinned=false
C_Map.HasUserWaypoint=function() return pinned end
C_Map.GetUserWaypoint=function() if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function sample()
 AT.CancelQuestWalking(); t=t+40; update()
 local a,b=painted()
 local p=AT.snapshot and AT.snapshot.path
 local dst=AT.snapshot and AT.snapshot.selected
 local nx,ny=norm(tm,tx,ty)
 local hit=dst and dst.map==tm and math.abs(dst.x-nx)<1e-7 and math.abs(dst.y-ny)<1e-7
 return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit
end
local function guarded(q,srcX,srcY,targetX,targetY)
 local before={sample()}
 local j,found
 for k,l in ipairs(q.legs) do local a,b=l[1],l[2]
  if l.forwardOnly and not l.pinOnly and not l.questOnly and a[4]==srcX and a[5]==srcY and b[4]==targetX and b[5]==targetY then j=k;found=table.remove(q.legs,k);break end
 end
 assert(found,"exact Tanaris guard record missing")
 local prior={sample()}
 table.insert(q.legs,j,found)
 for i,a in ipairs(before) do assert(a==prior[i],"invalid signed-cell condition changed runtime output") end
end
for _,s in ipairs({"Alliance","Horde"}) do side=s
 for _,row in ipairs(examples) do
  local i,priorIndex,activeIndex,targetZ,units
  i,id,priorIndex,activeIndex,x,y,z,tx,ty,targetZ,units=unpack(row)
  for _,pin in ipairs({false,true}) do
   pinned=pin; native=not pin; objective={}
   for j,unit in ipairs(units) do objective[j]={type="monster",creatureID=unit,numRequired=10,finished=j~=activeIndex,text="Monsters slain"} end
   assert(objective[priorIndex].finished and not objective[activeIndex].finished)
   local key=i..":"..s..":"..tostring(pin)
   local E=assert(expected[key])
   local st,Y,M,W,nav,hit=sample()
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Tanaris objective changed: "..key)
   if changed[i] and pin then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[1446])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 1414 or 1446;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guarded(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=1446;ty=targetY;side=s
   end
  end
 end
end
print("Tanaris objective hops: 3 independently surveyed legs; 29 existing native/quest winners and 42 safety controls unchanged")
