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


local rows={{"shore-14",587,1434,0,-14616.4,330.5,3.2141847610473633,{{-14742.1,507.7,1},{-14695.8,520,1},{-14723.3,472.9,1},{-14701.1,478.6,1}},{{3910,381086,15,0}}},{"shore-73",97328,1434,0,-11667.7,737.4,50.72182083129883,{{-11594.2,573.6,1},{-11682.2,561.7,1},{-11711.8,622,1}},{{277953,475815,8,0}}},{"shore-87",97328,1434,0,-11711.8,622,50.71352005004883,{{-11594.2,573.6,1},{-11667.7,737.4,1}},{{277953,475815,8,0}}},{"tanaris-81",5863,1446,1,-8376.5,-2877.1,9.584407806396484,{{-8359.8,-3129.1,2},{-8474.1,-3047.7,2},{-8475.7,-3045.6,1}},{{5474,383579,10,1},{5472,383580,10,1},{12046,383581,1,1}}},{"tanaris-86",5863,1446,1,-8282.3,-2896.8,11.49747085571289,{{-8359.8,-3129.1,2},{-8474.1,-3047.7,2},{-8518.4,-2855.7,2}},{{5474,383579,10,1},{5472,383580,10,1},{12046,383581,1,1}}},{"ark-76",94889,2548,0,-7826.2,-3438.4,161.182861328125,{{-8010.4,-3275.6,3},{-8010.3,-3285.9,3}},{{256795,469303,8,1},{256797,469302,8,1},{256799,469573,8,1}}},{"ark-163",95121,2548,0,-8476.5,-5334.7,4.439050674438477,{{-8403,-5601.6,1},{-8401.6,-5594.5,1},{-8463.8,-5562.9,1},{-8608.3,-5274.5,1},{-8398.7,-5447.3,1}},{{268344,469859,12,0},{268345,469860,6,0}}},{"ark-202",95122,2548,0,-7540,-5706.3,59.24523162841797,{{-7635.6,-5727.9,1},{-7453,-5668.3,1},{-7454.2,-5716.5,1}},{{257915,469863,8,1},{257916,469864,8,1}}},{"dark-103",6124,1439,1,6913,-396.3,45.84634017944336,{{7159.3,-134.3,1},{6936.6,-41.3,1}},{{12299,383497,10,1}}},{"regular-coarse",887,1413,1,-1560.6,-3887.9,16.158409118652344,{{-1333.3,-3867.9,1},{-1381.8,-3850.8,1}},{{3381,380506,12,1},{3382,380507,6,1}}}}
local goals,which=nil,0
local expected={["shore-14:Alliance:0:1"]={9,0,"provider_missing",0,0,0,false},
["shore-14:Alliance:1:1"]={1,9,"routed",232.50409869084,20,24,0.2684635952981},
["shore-14:Alliance:1:2"]={1,9,"routed",225.45333217832,22,28,0.26653607318713},
["shore-14:Alliance:1:3"]={1,9,"routed",189.8064667824,22,22,0.27391707249009},
["shore-14:Alliance:1:4"]={1,9,"routed",185.8244384806,28,28,0.27302383053623},
["shore-14:Alliance:2:1"]={2,9,"routed",225.45333217832,22,28,0.26653607318713},
["shore-14:Alliance:3:1"]={3,9,"routed",189.8064667824,22,22,0.27391707249009},
["shore-14:Alliance:4:1"]={4,9,"routed",185.8244384806,28,28,0.27302383053623},
["shore-14:Horde:0:1"]={9,0,"provider_missing",0,0,0,false},
["shore-14:Horde:1:1"]={1,9,"routed",232.50409869084,20,24,0.2684635952981},
["shore-14:Horde:1:2"]={1,9,"routed",225.45333217832,22,28,0.26653607318713},
["shore-14:Horde:1:3"]={1,9,"routed",189.8064667824,22,22,0.27391707249009},
["shore-14:Horde:1:4"]={1,9,"routed",185.8244384806,28,28,0.27302383053623},
["shore-14:Horde:2:1"]={2,9,"routed",225.45333217832,22,28,0.26653607318713},
["shore-14:Horde:3:1"]={3,9,"routed",189.8064667824,22,22,0.27391707249009},
["shore-14:Horde:4:1"]={4,9,"routed",185.8244384806,28,28,0.27302383053623},
["shore-73:Alliance:0:1"]={6,0,"provider_missing",0,0,0,false},
["shore-73:Alliance:1:1"]={1,6,"routed",196.77727310392,30,36,0.25813646463855},
["shore-73:Alliance:1:2"]={1,6,"routed",220.12363187377,18,30,0.26000130310362},
["shore-73:Alliance:1:3"]={1,6,"routed",151.68837045153,30,30,0.25055174348646},
["shore-73:Alliance:2:1"]={2,6,"routed",196.77727310392,30,36,0.25813646463855},
["shore-73:Alliance:3:1"]={3,6,"routed",151.68837045153,30,30,0.25055174348646},
["shore-73:Horde:0:1"]={6,0,"provider_missing",0,0,0,false},
["shore-73:Horde:1:1"]={1,6,"routed",196.77727310392,30,36,0.25813646463855},
["shore-73:Horde:1:2"]={1,6,"routed",220.12363187377,18,30,0.26000130310362},
["shore-73:Horde:1:3"]={1,6,"routed",151.68837045153,30,30,0.25055174348646},
["shore-73:Horde:2:1"]={2,6,"routed",196.77727310392,30,36,0.25813646463855},
["shore-73:Horde:3:1"]={3,6,"routed",151.68837045153,30,30,0.25055174348646},
["shore-87:Alliance:0:1"]={6,0,"provider_missing",0,0,0,false},
["shore-87:Alliance:1:1"]={1,6,"routed",137.56993329306,16,16,0.25813646463855},
["shore-87:Alliance:1:2"]={1,6,"routed",151.68837045153,38,38,0.23246751164864},
["shore-87:Alliance:2:1"]={2,6,"routed",137.56993329306,16,16,0.25813646463855},
["shore-87:Horde:0:1"]={6,0,"provider_missing",0,0,0,false},
["shore-87:Horde:1:1"]={1,6,"routed",137.56993329306,16,16,0.25813646463855},
["shore-87:Horde:1:2"]={1,6,"routed",151.68837045153,38,38,0.23246751164864},
["shore-87:Horde:2:1"]={2,6,"routed",137.56993329306,16,16,0.25813646463855},
["tanaris-81:Alliance:0:1"]={8,0,"provider_missing",0,0,0,false},
["tanaris-81:Alliance:1:1"]={1,8,"routed",272.89709563087,14,34,0.42178988619925},
["tanaris-81:Alliance:1:2"]={1,8,"routed",211.26828333703,6,16,0.40999278394124},
["tanaris-81:Alliance:1:3"]={1,8,"routed",210.08840225318,16,18,0.40968843609429},
["tanaris-81:Alliance:2:1"]={2,8,"routed",211.26828333703,6,16,0.40999278394124},
["tanaris-81:Alliance:3:1"]={3,8,"routed",210.08840225318,16,18,0.40968843609429},
["tanaris-81:Horde:0:1"]={8,0,"provider_missing",0,0,0,false},
["tanaris-81:Horde:1:1"]={1,8,"routed",272.89709563087,14,34,0.42178988619925},
["tanaris-81:Horde:1:2"]={1,8,"routed",211.26828333703,6,16,0.40999278394124},
["tanaris-81:Horde:1:3"]={1,8,"routed",210.08840225318,16,18,0.40968843609429},
["tanaris-81:Horde:2:1"]={2,8,"routed",211.26828333703,6,16,0.40999278394124},
["tanaris-81:Horde:3:1"]={3,8,"routed",210.08840225318,16,18,0.40968843609429},
["tanaris-86:Alliance:0:1"]={8,0,"provider_missing",0,0,0,false},
["tanaris-86:Alliance:1:1"]={1,8,"routed",264.31801547618,16,28,0.42178988619925},
["tanaris-86:Alliance:1:2"]={1,8,"routed",254.71122809955,24,28,0.40999278394124},
["tanaris-86:Alliance:1:3"]={1,8,"routed",253.59964146825,14,32,0.38216669507713},
["tanaris-86:Alliance:2:1"]={2,8,"routed",254.71122809955,24,28,0.40999278394124},
["tanaris-86:Alliance:3:1"]={3,8,"routed",253.59964146825,14,32,0.38216669507713},
["tanaris-86:Horde:0:1"]={8,0,"provider_missing",0,0,0,false},
["tanaris-86:Horde:1:1"]={1,8,"routed",264.31801547618,16,28,0.42178988619925},
["tanaris-86:Horde:1:2"]={1,8,"routed",254.71122809955,24,28,0.40999278394124},
["tanaris-86:Horde:1:3"]={1,8,"routed",253.59964146825,14,32,0.38216669507713},
["tanaris-86:Horde:2:1"]={2,8,"routed",254.71122809955,24,28,0.40999278394124},
["tanaris-86:Horde:3:1"]={3,8,"routed",253.59964146825,14,32,0.38216669507713},
["ark-76:Alliance:0:1"]={0,0,"provider_missing",0,0,0,false},
["ark-76:Alliance:1:1"]={1,0,"routed",281.26092279585,14,28,0.2853472132732},
["ark-76:Alliance:1:2"]={1,0,"routed",270.80859779662,14,28,0.2874709246134},
["ark-76:Alliance:2:1"]={2,0,"routed",270.80859779662,14,28,0.2874709246134},
["ark-76:Horde:0:1"]={0,0,"provider_missing",0,0,0,false},
["ark-76:Horde:1:1"]={1,0,"provider_missing",0,0,0,false},
["ark-76:Horde:1:2"]={1,0,"provider_missing",0,0,0,false},
["ark-76:Horde:2:1"]={2,0,"provider_missing",0,0,0,false},
["ark-163:Alliance:0:1"]={10,0,"provider_missing",0,0,0,false},
["ark-163:Alliance:1:1"]={1,10,"routed",298.00375646041,18,34,0.76493484213918},
["ark-163:Alliance:1:2"]={1,10,"routed",292.67447208619,18,32,0.7634709246134},
["ark-163:Alliance:1:3"]={1,10,"routed",235.59792245117,20,22,0.75695546069588},
["ark-163:Alliance:1:4"]={1,10,"routed",157.98188873032,32,32,0.6974915431701},
["ark-163:Alliance:1:5"]={1,10,"routed",145.48818144862,32,32,0.73312040914948},
["ark-163:Alliance:2:1"]={2,10,"routed",292.67447208619,18,32,0.7634709246134},
["ark-163:Alliance:3:1"]={3,10,"routed",235.59792245117,20,22,0.75695546069588},
["ark-163:Alliance:4:1"]={4,10,"routed",157.98188873032,32,32,0.6974915431701},
["ark-163:Alliance:5:1"]={5,10,"provider_missing",0,0,0,false},
["ark-163:Horde:0:1"]={10,0,"provider_missing",0,0,0,false},
["ark-163:Horde:1:1"]={1,10,"routed",298.00375646041,18,34,0.76493484213918},
["ark-163:Horde:1:2"]={1,10,"routed",292.67447208619,18,32,0.7634709246134},
["ark-163:Horde:1:3"]={1,10,"routed",235.59792245117,20,22,0.75695546069588},
["ark-163:Horde:1:4"]={1,10,"routed",157.98188873032,32,32,0.6974915431701},
["ark-163:Horde:1:5"]={1,10,"routed",145.48818144862,32,32,0.73312040914948},
["ark-163:Horde:2:1"]={2,10,"routed",292.67447208619,18,32,0.7634709246134},
["ark-163:Horde:3:1"]={3,10,"routed",235.59792245117,20,22,0.75695546069588},
["ark-163:Horde:4:1"]={4,10,"routed",157.98188873032,32,32,0.6974915431701},
["ark-163:Horde:5:1"]={5,10,"provider_missing",0,0,0,false},
["ark-202:Alliance:0:1"]={5,0,"provider_missing",0,0,0,false},
["ark-202:Alliance:1:1"]={1,5,"routed",109.9740858265,24,24,0.79097607925258},
["ark-202:Alliance:1:2"]={1,5,"routed",105.67287548605,36,36,0.77868741945876},
["ark-202:Alliance:1:3"]={1,5,"routed",105.18281040201,28,28,0.78862556378866},
["ark-202:Alliance:2:1"]={2,5,"routed",105.67287548605,36,36,0.77868741945876},
["ark-202:Alliance:3:1"]={3,5,"routed",105.18281040201,28,28,0.78862556378866},
["ark-202:Horde:0:1"]={5,0,"provider_missing",0,0,0,false},
["ark-202:Horde:1:1"]={1,5,"routed",109.9740858265,24,24,0.79097607925258},
["ark-202:Horde:1:2"]={1,5,"routed",105.67287548605,36,36,0.77868741945876},
["ark-202:Horde:1:3"]={1,5,"routed",105.18281040201,28,28,0.78862556378866},
["ark-202:Horde:2:1"]={2,5,"routed",105.67287548605,36,36,0.77868741945876},
["ark-202:Horde:3:1"]={3,5,"routed",105.18281040201,28,28,0.78862556378866},
["dark-103:Alliance:0:1"]={0,0,"provider_missing",0,0,0,false},
["dark-103:Alliance:1:1"]={1,0,"routed",384.7497316666,24,50,0.46961322420731},
["dark-103:Alliance:1:2"]={1,0,"routed",627.17349834471,32,82,0.45541475039565},
["dark-103:Alliance:2:1"]={2,0,"routed",384.7497316666,24,50,0.46961322420731},
["dark-103:Horde:0:1"]={0,0,"provider_missing",0,0,0,false},
["dark-103:Horde:1:1"]={1,0,"provider_missing",0,0,0,false},
["dark-103:Horde:1:2"]={1,0,"provider_missing",0,0,0,false},
["dark-103:Horde:2:1"]={2,0,"provider_missing",0,0,0,false},
["regular-coarse:Alliance:0:1"]={9,0,"arrival",0,0,0,false},
["regular-coarse:Alliance:1:1"]={1,9,"routed",240.73744875622,41,58,0.64054112293576},
["regular-coarse:Alliance:1:2"]={1,9,"routed",199.57070646766,41,46,0.63885362288156},
["regular-coarse:Alliance:2:1"]={2,9,"routed",199.57070646766,41,46,0.63885362288156},
["regular-coarse:Horde:0:1"]={9,0,"arrival",0,0,0,false},
["regular-coarse:Horde:1:1"]={1,9,"routed",240.73744875622,41,58,0.64054112293576},
["regular-coarse:Horde:1:2"]={1,9,"routed",199.57070646766,41,46,0.63885362288156},
["regular-coarse:Horde:2:1"]={2,9,"routed",199.57070646766,41,46,0.63885362288156}}
local prior={["shore-14:Alliance:0:1"]={9,0,"provider_missing",0,0,0,false},
["shore-14:Alliance:1:1"]={1,9,"routed",232.50409869084,20,24,0.2684635952981},
["shore-14:Alliance:1:2"]={1,9,"routed",225.45333217832,22,28,0.26653607318713},
["shore-14:Alliance:1:3"]={1,9,"routed",189.8064667824,22,22,0.27391707249009},
["shore-14:Alliance:1:4"]={1,9,"routed",185.8244384806,28,28,0.27302383053623},
["shore-14:Alliance:2:1"]={2,9,"provider_missing",0,0,0,false},
["shore-14:Alliance:3:1"]={3,9,"provider_missing",0,0,0,false},
["shore-14:Alliance:4:1"]={4,9,"provider_missing",0,0,0,false},
["shore-14:Horde:0:1"]={9,0,"provider_missing",0,0,0,false},
["shore-14:Horde:1:1"]={1,9,"routed",232.50409869084,20,24,0.2684635952981},
["shore-14:Horde:1:2"]={1,9,"routed",225.45333217832,22,28,0.26653607318713},
["shore-14:Horde:1:3"]={1,9,"routed",189.8064667824,22,22,0.27391707249009},
["shore-14:Horde:1:4"]={1,9,"routed",185.8244384806,28,28,0.27302383053623},
["shore-14:Horde:2:1"]={2,9,"provider_missing",0,0,0,false},
["shore-14:Horde:3:1"]={3,9,"provider_missing",0,0,0,false},
["shore-14:Horde:4:1"]={4,9,"provider_missing",0,0,0,false},
["shore-73:Alliance:0:1"]={6,0,"provider_missing",0,0,0,false},
["shore-73:Alliance:1:1"]={1,6,"routed",196.77727310392,30,36,0.25813646463855},
["shore-73:Alliance:1:2"]={1,6,"routed",220.12363187377,18,30,0.26000130310362},
["shore-73:Alliance:1:3"]={1,6,"routed",151.68837045153,30,30,0.25055174348646},
["shore-73:Alliance:2:1"]={2,6,"provider_missing",0,0,0,false},
["shore-73:Alliance:3:1"]={3,6,"provider_missing",0,0,0,false},
["shore-73:Horde:0:1"]={6,0,"provider_missing",0,0,0,false},
["shore-73:Horde:1:1"]={1,6,"routed",196.77727310392,30,36,0.25813646463855},
["shore-73:Horde:1:2"]={1,6,"routed",220.12363187377,18,30,0.26000130310362},
["shore-73:Horde:1:3"]={1,6,"routed",151.68837045153,30,30,0.25055174348646},
["shore-73:Horde:2:1"]={2,6,"provider_missing",0,0,0,false},
["shore-73:Horde:3:1"]={3,6,"provider_missing",0,0,0,false},
["shore-87:Alliance:0:1"]={6,0,"provider_missing",0,0,0,false},
["shore-87:Alliance:1:1"]={1,6,"routed",137.56993329306,16,16,0.25813646463855},
["shore-87:Alliance:1:2"]={1,6,"routed",151.68837045153,38,38,0.23246751164864},
["shore-87:Alliance:2:1"]={2,6,"provider_missing",0,0,0,false},
["shore-87:Horde:0:1"]={6,0,"provider_missing",0,0,0,false},
["shore-87:Horde:1:1"]={1,6,"routed",137.56993329306,16,16,0.25813646463855},
["shore-87:Horde:1:2"]={1,6,"routed",151.68837045153,38,38,0.23246751164864},
["shore-87:Horde:2:1"]={2,6,"provider_missing",0,0,0,false},
["tanaris-81:Alliance:0:1"]={8,0,"provider_missing",0,0,0,false},
["tanaris-81:Alliance:1:1"]={1,8,"routed",272.89709563087,14,34,0.42178988619925},
["tanaris-81:Alliance:1:2"]={1,8,"routed",211.26828333703,6,16,0.40999278394124},
["tanaris-81:Alliance:1:3"]={1,8,"routed",210.08840225318,16,18,0.40968843609429},
["tanaris-81:Alliance:2:1"]={2,8,"provider_missing",0,0,0,false},
["tanaris-81:Alliance:3:1"]={3,8,"provider_missing",0,0,0,false},
["tanaris-81:Horde:0:1"]={8,0,"provider_missing",0,0,0,false},
["tanaris-81:Horde:1:1"]={1,8,"routed",272.89709563087,14,34,0.42178988619925},
["tanaris-81:Horde:1:2"]={1,8,"routed",211.26828333703,6,16,0.40999278394124},
["tanaris-81:Horde:1:3"]={1,8,"routed",210.08840225318,16,18,0.40968843609429},
["tanaris-81:Horde:2:1"]={2,8,"provider_missing",0,0,0,false},
["tanaris-81:Horde:3:1"]={3,8,"provider_missing",0,0,0,false},
["tanaris-86:Alliance:0:1"]={8,0,"provider_missing",0,0,0,false},
["tanaris-86:Alliance:1:1"]={1,8,"routed",264.31801547618,16,28,0.42178988619925},
["tanaris-86:Alliance:1:2"]={1,8,"routed",254.71122809955,24,28,0.40999278394124},
["tanaris-86:Alliance:1:3"]={1,8,"routed",253.59964146825,14,32,0.38216669507713},
["tanaris-86:Alliance:2:1"]={2,8,"provider_missing",0,0,0,false},
["tanaris-86:Alliance:3:1"]={3,8,"provider_missing",0,0,0,false},
["tanaris-86:Horde:0:1"]={8,0,"provider_missing",0,0,0,false},
["tanaris-86:Horde:1:1"]={1,8,"routed",264.31801547618,16,28,0.42178988619925},
["tanaris-86:Horde:1:2"]={1,8,"routed",254.71122809955,24,28,0.40999278394124},
["tanaris-86:Horde:1:3"]={1,8,"routed",253.59964146825,14,32,0.38216669507713},
["tanaris-86:Horde:2:1"]={2,8,"provider_missing",0,0,0,false},
["tanaris-86:Horde:3:1"]={3,8,"provider_missing",0,0,0,false},
["ark-76:Alliance:0:1"]={0,0,"provider_missing",0,0,0,false},
["ark-76:Alliance:1:1"]={1,0,"routed",281.26092279585,14,28,0.2853472132732},
["ark-76:Alliance:1:2"]={1,0,"routed",270.80859779662,14,28,0.2874709246134},
["ark-76:Alliance:2:1"]={2,0,"provider_missing",0,0,0,false},
["ark-76:Horde:0:1"]={0,0,"provider_missing",0,0,0,false},
["ark-76:Horde:1:1"]={1,0,"provider_missing",0,0,0,false},
["ark-76:Horde:1:2"]={1,0,"provider_missing",0,0,0,false},
["ark-76:Horde:2:1"]={2,0,"provider_missing",0,0,0,false},
["ark-163:Alliance:0:1"]={10,0,"provider_missing",0,0,0,false},
["ark-163:Alliance:1:1"]={1,10,"routed",298.00375646041,18,34,0.76493484213918},
["ark-163:Alliance:1:2"]={1,10,"routed",292.67447208619,18,32,0.7634709246134},
["ark-163:Alliance:1:3"]={1,10,"routed",235.59792245117,20,22,0.75695546069588},
["ark-163:Alliance:1:4"]={1,10,"routed",157.98188873032,32,32,0.6974915431701},
["ark-163:Alliance:1:5"]={1,10,"routed",145.48818144862,32,32,0.73312040914948},
["ark-163:Alliance:2:1"]={2,10,"provider_missing",0,0,0,false},
["ark-163:Alliance:3:1"]={3,10,"provider_missing",0,0,0,false},
["ark-163:Alliance:4:1"]={4,10,"provider_missing",0,0,0,false},
["ark-163:Alliance:5:1"]={5,10,"provider_missing",0,0,0,false},
["ark-163:Horde:0:1"]={10,0,"provider_missing",0,0,0,false},
["ark-163:Horde:1:1"]={1,10,"routed",298.00375646041,18,34,0.76493484213918},
["ark-163:Horde:1:2"]={1,10,"routed",292.67447208619,18,32,0.7634709246134},
["ark-163:Horde:1:3"]={1,10,"routed",235.59792245117,20,22,0.75695546069588},
["ark-163:Horde:1:4"]={1,10,"routed",157.98188873032,32,32,0.6974915431701},
["ark-163:Horde:1:5"]={1,10,"routed",145.48818144862,32,32,0.73312040914948},
["ark-163:Horde:2:1"]={2,10,"provider_missing",0,0,0,false},
["ark-163:Horde:3:1"]={3,10,"provider_missing",0,0,0,false},
["ark-163:Horde:4:1"]={4,10,"provider_missing",0,0,0,false},
["ark-163:Horde:5:1"]={5,10,"provider_missing",0,0,0,false},
["ark-202:Alliance:0:1"]={5,0,"provider_missing",0,0,0,false},
["ark-202:Alliance:1:1"]={1,5,"routed",109.9740858265,24,24,0.79097607925258},
["ark-202:Alliance:1:2"]={1,5,"routed",105.67287548605,36,36,0.77868741945876},
["ark-202:Alliance:1:3"]={1,5,"routed",105.18281040201,28,28,0.78862556378866},
["ark-202:Alliance:2:1"]={2,5,"provider_missing",0,0,0,false},
["ark-202:Alliance:3:1"]={3,5,"provider_missing",0,0,0,false},
["ark-202:Horde:0:1"]={5,0,"provider_missing",0,0,0,false},
["ark-202:Horde:1:1"]={1,5,"routed",109.9740858265,24,24,0.79097607925258},
["ark-202:Horde:1:2"]={1,5,"routed",105.67287548605,36,36,0.77868741945876},
["ark-202:Horde:1:3"]={1,5,"routed",105.18281040201,28,28,0.78862556378866},
["ark-202:Horde:2:1"]={2,5,"provider_missing",0,0,0,false},
["ark-202:Horde:3:1"]={3,5,"provider_missing",0,0,0,false},
["dark-103:Alliance:0:1"]={0,0,"provider_missing",0,0,0,false},
["dark-103:Alliance:1:1"]={1,0,"routed",384.7497316666,24,50,0.46961322420731},
["dark-103:Alliance:1:2"]={1,0,"routed",627.17349834471,32,82,0.45541475039565},
["dark-103:Alliance:2:1"]={2,0,"provider_missing",0,0,0,false},
["dark-103:Horde:0:1"]={0,0,"provider_missing",0,0,0,false},
["dark-103:Horde:1:1"]={1,0,"provider_missing",0,0,0,false},
["dark-103:Horde:1:2"]={1,0,"provider_missing",0,0,0,false},
["dark-103:Horde:2:1"]={2,0,"provider_missing",0,0,0,false},
["regular-coarse:Alliance:0:1"]={9,0,"arrival",0,0,0,false},
["regular-coarse:Alliance:1:1"]={1,9,"routed",240.73744875622,41,58,0.64054112293576},
["regular-coarse:Alliance:1:2"]={1,9,"routed",199.57070646766,41,46,0.63885362288156},
["regular-coarse:Alliance:2:1"]={2,9,"routed",199.57070646766,41,46,0.63885362288156},
["regular-coarse:Horde:0:1"]={9,0,"arrival",0,0,0,false},
["regular-coarse:Horde:1:1"]={1,9,"routed",240.73744875622,41,58,0.64054112293576},
["regular-coarse:Horde:1:2"]={1,9,"routed",199.57070646766,41,46,0.63885362288156},
["regular-coarse:Horde:2:1"]={2,9,"routed",199.57070646766,41,46,0.63885362288156}}

local getOriginal=AT.GetFocusedQuestRouteTargets
C_QuestLog.GetQuestsOnMap=function(map)
 local r={}
 if map==m and which>=2 then
  for j,g in ipairs(goals) do if j<=which then local ax,ay=norm(map,g[1],g[2]);table.insert(r,{questID=id,inProgress=true,uiMapID=map,x=ax,y=ay}) end end
 end
 return r
end
for _,r in ipairs(rows)do
 local label,objs
 label,id,m,world,x,y,z,goals,objs=unpack(r);tm=m;mapShown=m
 for _,side0 in ipairs({"Alliance","Horde"})do
  side=side0
  for i=0,#goals do
   for j=1,(i==1 and #goals or 1) do
    which=i
    objective={}
    for t,a in ipairs(objs)do objective[t]={type=a[4]==1 and "monster" or "item",itemID=a[4]==0 and a[1] or nil,creatureID=a[4]==1 and a[1] or nil,objectiveID=a[2],numRequired=a[3],numFulfilled=goals[1][3]==t and 1 or a[3],finished=goals[1][3]~=t} end
    tx,ty=goals[j][1],goals[j][2];native=i==1
    AT.CancelQuestWalking();t=t+40;update()
    local a,b=painted();local p=AT.snapshot and AT.snapshot.path
    local dst=AT.snapshot and AT.snapshot.selected
    local _,p1,p2=getOriginal(m)
    local key=table.concat({label,side,i,j},":")
    local E=expected[key]
    assert(#p1==E[1] and #p2==E[2] and AT.worldStatus==E[3] and math.abs((p and p.yards or 0)-E[4])<.01 and a==E[5] and b==E[6]
     and (dst and math.abs(dst.x-E[7])<1e-8 or not dst and E[7]==false),"signed choice regression "..key..": "..tostring(AT.worldStatus))
    if E[3]=="routed" and prior[key][3]=="provider_missing" then
     local best=math.huge
     for k=1,i do local S=prior[table.concat({label,side,1,k},":")]; if S[3]=="routed" then best=math.min(best,S[4]) end end
     assert(p and math.abs(p.yards-best)<.01 and a>0 and b>0 and p.signedAlternative,"winner not shortest certified path")
    end
   end
  end
 end
end
-- Same coordinates in the current sampled source; the live response shape
-- is modeled through the public C_QuestLog API, not a captured multi-POI packet.
local label,objs
label,id,m,world,x,y,z,goals,objs=unpack(rows[1]);tm=m;mapShown=m
side="Alliance";which=4;native=false;ready=false;onQuest=true
objective={{type="item",itemID=3910,objectiveID=381086,numRequired=15,numFulfilled=1,finished=false}}
local raw=assert(AT.GetBundledSignedObjectiveAlternative)
local scans=0
AT.GetBundledSignedObjectiveAlternative=function(...)
 scans=scans+1;return raw(...)
end
AT.CancelQuestWalking();t=t+40;update()
local priorPath=assert(AT.snapshot.path)
assert(priorPath.signedAlternative and scans==1)
for _=1,3 do
 t=t+.8;update()
 assert(AT.snapshot.path==priorPath and scans==1,"re-render scanned or replaced unchanged signed plan")
end
which=2;t=t+2;update()
local nextPath=assert(AT.snapshot.path)
assert(nextPath.signedAlternative and scans==2 and nextPath~=priorPath and nextPath.yards>priorPath.yards,"changed target set reused stale winner")
local oldz=z;z=z+25;t=t+.1;update()
local a,b=painted();assert(a==0 and b==0 and AT.worldStatus~="routed","kept an exact signed plan on another origin floor")
z=oldz;ready=true;AT.CancelQuestWalking();t=t+40;update()
local count=scans
for _=1,3 do update() end
assert(scans==count and (not AT.snapshot or not AT.snapshot.path or not AT.snapshot.path.signedAlternative),"ready state used signed objective fallback")
onQuest=false;ready=false;AT.CancelQuestWalking();t=t+40;update()
assert(scans==count,"lost quest still scanned a signed objective")
-- A candidate for another quest never becomes the active search goal.
onQuest=true;ready=false;which=4
local originalPOIs=C_QuestLog.GetQuestsOnMap
C_QuestLog.GetQuestsOnMap=function(map)
 local list=originalPOIs(map)
 if list[4] then list[4].questID=id+1 end
 return list
end
AT.CancelQuestWalking();t=t+40;update()
assert(AT.snapshot.path.signedAlternative and AT.snapshot.path.yards>priorPath.yards,"selected another quest's shorter POI")
C_QuestLog.GetQuestsOnMap=originalPOIs

-- Survey geometry has no active quest-owner tag; reserved scopes must
-- nevertheless never be consumed by the active objective-only fallback.
local priorTags={}
local d=AT.NQTDB.NativeSurveyLegs[m]
for _,leg in ipairs(d.legs) do
 local f=leg[1]
 if math.abs(f[4]-x)<.0001 and math.abs(f[5]-y)<.0001 then
  priorTags[#priorTags+1]={leg,leg.pinOnly,leg.returnQuest}
 end
end
assert(#priorTags>=4)
for _,key in ipairs({"pinOnly","returnQuest"})do
 for _,v in ipairs(priorTags) do v[1][key]=key=="pinOnly" or id end
 AT.CancelQuestWalking();t=t+40;update()
 local A,B=painted()
 assert(A==0 and B==0 and (not AT.snapshot or not AT.snapshot.path or not AT.snapshot.path.signedAlternative),"consumed a role-reserved signed record: "..key)
 for _,v in ipairs(priorTags) do v[1].pinOnly,v[1].returnQuest=v[2],v[3] end
end

-- Secret client readings are not compared or treated as verified cached
-- context. Model them as distinct sentinels accepted by issecretvalue.
local secret={}
local oldBuild,oldIndoor,oldInstance,oldSecret=GetBuildInfo,IsIndoors,IsInInstance,issecretvalue
issecretvalue=function(v)return rawequal(v,secret) end
GetBuildInfo=function()return "1.60.1",secret end
assert(not AT.IsBundledSignedObjectiveAlternativeCurrent(priorPath,priorPath.waypoints[1]))
GetBuildInfo=oldBuild; IsIndoors=function()return secret end
assert(not AT.IsBundledSignedObjectiveAlternativeCurrent(priorPath,priorPath.waypoints[1]))
IsIndoors=oldIndoor;IsInInstance=function()return secret end
assert(not AT.IsBundledSignedObjectiveAlternativeCurrent(priorPath,priorPath.waypoints[1]))
IsInInstance,issecretvalue=oldInstance,oldSecret
print("PASS 32 exact multi-POI routes restored, normal routes and bounded scope unchanged, cache and role controls")

