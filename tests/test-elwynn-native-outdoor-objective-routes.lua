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



id,m,world,tm,mapShown=213,1429,0,1429,1429
local rows={{1,3,4,-9083.3,-338,73.45172882080078,-9063.2,-309.3,3904,11119,382933,8},{-1,4,3,-9063.2,-309.3,73.45270538330078,-9083.3,-338,3904,11119,382933,8},{2,4,7,-9063.2,-309.3,73.45270538330078,-9024.4,-330.5,3904,11119,382933,8},{-2,7,4,-9024.4,-330.5,73.95488739013672,-9063.2,-309.3,3904,11119,382933,8},{3,3,5,-9083.3,-338,73.45172882080078,-9058.6,-299.5,3904,11119,382933,8},{-3,5,3,-9058.6,-299.5,73.47097778320312,-9083.3,-338,3904,11119,382933,8},{4,5,7,-9058.6,-299.5,73.47097778320312,-9024.4,-330.5,3904,11119,382933,8},{-4,7,5,-9024.4,-330.5,73.95488739013672,-9058.6,-299.5,3904,11119,382933,8},{5,2,5,-9090.4,-344.6,73.45172882080078,-9058.6,-299.5,3904,11119,382933,8},{-5,5,2,-9058.6,-299.5,73.47097778320312,-9090.4,-344.6,3904,11119,382933,8},{6,1,4,-9094.9,-355.1,73.4520263671875,-9063.2,-309.3,3904,11119,382933,8},{-6,4,1,-9063.2,-309.3,73.45270538330078,-9094.9,-355.1,3904,11119,382933,8},{7,3,7,-9083.3,-338,73.45172882080078,-9024.4,-330.5,3904,11119,382933,8},{-7,7,3,-9024.4,-330.5,73.95488739013672,-9083.3,-338,3904,11119,382933,8},{8,1,5,-9094.9,-355.1,73.4520263671875,-9058.6,-299.5,3904,11119,382933,8},{-8,5,1,-9058.6,-299.5,73.47097778320312,-9094.9,-355.1,3904,11119,382933,8},{9,2,7,-9090.4,-344.6,73.45172882080078,-9024.4,-330.5,3904,11119,382933,8},{-9,7,2,-9024.4,-330.5,73.95488739013672,-9090.4,-344.6,3904,11119,382933,8},{10,1,7,-9094.9,-355.1,73.4520263671875,-9024.4,-330.5,3904,11119,382933,8},{-10,7,1,-9024.4,-330.5,73.95488739013672,-9094.9,-355.1,3904,11119,382933,8},{11,3,6,-8767.4,-134.3,83.22176361083984,-8745.4,-111.2,91743,247839,463359,8},{-11,6,3,-8745.4,-111.2,86.60999298095703,-8767.4,-134.3,91743,247839,463359,8},{12,5,8,-8754,-134.6,82.91930389404297,-8736.2,-106.9,91743,247839,463359,8},{-12,8,5,-8736.2,-106.9,86.65872955322266,-8754,-134.6,91743,247839,463359,8},{13,3,8,-8767.4,-134.3,83.22176361083984,-8736.2,-106.9,91743,247839,463359,8},{-13,8,3,-8736.2,-106.9,86.65872955322266,-8767.4,-134.3,91743,247839,463359,8},{14,2,5,-8770.6,-177.3,83.360595703125,-8754,-134.6,91743,247839,463359,8},{-14,5,2,-8754,-134.6,82.91930389404297,-8770.6,-177.3,91743,247839,463359,8},{15,2,4,-8770.6,-177.3,83.360595703125,-8762,-121.5,91743,247839,463359,8},{-15,4,2,-8762,-121.5,83.74591827392578,-8770.6,-177.3,91743,247839,463359,8},{16,2,8,-8770.6,-177.3,83.360595703125,-8736.2,-106.9,91743,247839,463359,8},{-16,8,2,-8736.2,-106.9,86.65872955322266,-8770.6,-177.3,91743,247839,463359,8},{17,1,2,-8838.8,-237.5,82.75759887695312,-8770.6,-177.3,91743,247839,463359,8},{-17,2,1,-8770.6,-177.3,83.360595703125,-8838.8,-237.5,91743,247839,463359,8},{18,1,5,-8838.8,-237.5,82.75759887695312,-8754,-134.6,91743,247839,463359,8},{-18,5,1,-8754,-134.6,82.91930389404297,-8838.8,-237.5,91743,247839,463359,8},{19,1,6,-8838.8,-237.5,82.75759887695312,-8745.4,-111.2,91743,247839,463359,8},{-19,6,1,-8745.4,-111.2,86.60999298095703,-8838.8,-237.5,91743,247839,463359,8},{20,1,7,-8838.8,-237.5,82.75759887695312,-8738.8,-98.4,91743,247839,463359,8},{-20,7,1,-8738.8,-98.4,88.88065338134766,-8838.8,-237.5,91743,247839,463359,8},{21,3,5,-9482.3,-118.6,57.21480178833008,-9465.4,-91.5,99127,286205,479441,7},{-21,5,3,-9465.4,-91.5,57.02529525756836,-9482.3,-118.6,99127,286205,479441,7},{22,2,3,-9504.3,-146.3,57.720184326171875,-9482.3,-118.6,99127,286205,479441,7},{-22,3,2,-9482.3,-118.6,57.21480178833008,-9504.3,-146.3,99127,286205,479441,7},{23,2,4,-9504.3,-146.3,57.720184326171875,-9480.1,-190.1,99127,286205,479441,7},{-23,4,2,-9480.1,-190.1,57.54118347167969,-9504.3,-146.3,99127,286205,479441,7},{24,1,6,-9515.9,-179.7,57.751502990722656,-9455.7,-183.7,99127,286205,479441,7},{-24,6,1,-9455.7,-183.7,57.70380401611328,-9515.9,-179.7,99127,286205,479441,7},{25,2,5,-9504.3,-146.3,57.720184326171875,-9465.4,-91.5,99127,286205,479441,7},{-25,5,2,-9465.4,-91.5,57.02529525756836,-9504.3,-146.3,99127,286205,479441,7},{26,3,6,-9482.3,-118.6,57.21480178833008,-9455.7,-183.7,99127,286205,479441,7},{-26,6,3,-9455.7,-183.7,57.70380401611328,-9482.3,-118.6,99127,286205,479441,7},{27,2,7,-9504.3,-146.3,57.720184326171875,-9437.4,-83.3,99127,286205,479441,7},{-27,7,2,-9437.4,-83.3,57.7456169128418,-9504.3,-146.3,99127,286205,479441,7},{28,4,5,-9480.1,-190.1,57.54118347167969,-9465.4,-91.5,99127,286205,479441,7},{-28,5,4,-9465.4,-91.5,57.02529525756836,-9480.1,-190.1,99127,286205,479441,7},{29,6,7,-9455.7,-183.7,57.70380401611328,-9437.4,-83.3,99127,286205,479441,7},{-29,7,6,-9437.4,-83.3,57.7456169128418,-9455.7,-183.7,99127,286205,479441,7},{30,1,7,-9515.9,-179.7,57.751502990722656,-9437.4,-83.3,99127,286205,479441,7},{-30,7,1,-9437.4,-83.3,57.7456169128418,-9515.9,-179.7,99127,286205,479441,7},{31,2,5,-9505.3,-456.1,56.88127899169922,-9470.3,-475.3,99143,286209,479442,6},{-31,5,2,-9470.3,-475.3,58.05222702026367,-9505.3,-456.1,99143,286209,479442,6}}
local old={
["1:Alliance:false"]={"arrival",-1,0,0,false},
["1:Alliance:true"]={"routed",30.475048756219,7,6,true},
["1:Horde:false"]={"no_quest",-1,0,0,false},
["1:Horde:true"]={"routed",30.475048756219,7,6,true},
["-1:Alliance:false"]={"provider_missing",-1,0,0,false},
["-1:Alliance:true"]={"provider_missing",-1,0,0,false},
["-1:Horde:false"]={"no_quest",-1,0,0,false},
["-1:Horde:true"]={"provider_missing",-1,0,0,false},
["2:Alliance:false"]={"provider_missing",-1,0,0,false},
["2:Alliance:true"]={"provider_missing",-1,0,0,false},
["2:Horde:false"]={"no_quest",-1,0,0,false},
["2:Horde:true"]={"provider_missing",-1,0,0,false},
["-2:Alliance:false"]={"arrival",-1,0,0,false},
["-2:Alliance:true"]={"routed",38.435247761194,9,8,true},
["-2:Horde:false"]={"no_quest",-1,0,0,false},
["-2:Horde:true"]={"routed",38.435247761194,9,8,true},
["3:Alliance:false"]={"routed",52.989898507463,11,10,true},
["3:Alliance:true"]={"routed",52.989898507463,11,10,true},
["3:Horde:false"]={"no_quest",-1,0,0,false},
["3:Horde:true"]={"routed",52.989898507463,11,10,true},
["-3:Alliance:false"]={"routed",52.989898507463,11,10,true},
["-3:Alliance:true"]={"routed",52.989898507463,11,10,true},
["-3:Horde:false"]={"no_quest",-1,0,0,false},
["-3:Horde:true"]={"routed",52.989898507463,11,10,true},
["4:Alliance:false"]={"routed",45.029699502488,9,8,true},
["4:Alliance:true"]={"routed",45.029699502488,9,8,true},
["4:Horde:false"]={"no_quest",-1,0,0,false},
["4:Horde:true"]={"routed",45.029699502488,9,8,true},
["-4:Alliance:false"]={"routed",45.029699502488,9,8,true},
["-4:Alliance:true"]={"routed",45.029699502488,9,8,true},
["-4:Horde:false"]={"no_quest",-1,0,0,false},
["-4:Horde:true"]={"routed",45.029699502488,9,8,true},
["5:Alliance:false"]={"routed",60.950097512438,13,12,true},
["5:Alliance:true"]={"routed",60.950097512438,13,12,true},
["5:Horde:false"]={"no_quest",-1,0,0,false},
["5:Horde:true"]={"routed",60.950097512438,13,12,true},
["-5:Alliance:false"]={"routed",60.950097512438,13,12,true},
["-5:Alliance:true"]={"routed",60.950097512438,13,12,true},
["-5:Horde:false"]={"no_quest",-1,0,0,false},
["-5:Horde:true"]={"routed",60.950097512438,13,12,true},
["6:Alliance:false"]={"arrival",-1,0,0,false},
["6:Alliance:true"]={"routed",49.692672636816,11,10,true},
["6:Horde:false"]={"no_quest",-1,0,0,false},
["6:Horde:true"]={"routed",49.692672636816,11,10,true},
["-6:Alliance:false"]={"provider_missing",-1,0,0,false},
["-6:Alliance:true"]={"provider_missing",-1,0,0,false},
["-6:Horde:false"]={"no_quest",-1,0,0,false},
["-6:Horde:true"]={"provider_missing",-1,0,0,false},
["7:Alliance:false"]={"routed",66.978817910448,17,16,true},
["7:Alliance:true"]={"routed",66.978817910448,17,16,true},
["7:Horde:false"]={"no_quest",-1,0,0,false},
["7:Horde:true"]={"routed",66.978817910448,17,16,true},
["-7:Alliance:false"]={"routed",66.978817910448,17,16,true},
["-7:Alliance:true"]={"routed",66.978817910448,17,16,true},
["-7:Horde:false"]={"no_quest",-1,0,0,false},
["-7:Horde:true"]={"routed",66.978817910448,17,16,true},
["8:Alliance:false"]={"routed",72.20752238806,15,14,true},
["8:Alliance:true"]={"routed",72.20752238806,15,14,true},
["8:Horde:false"]={"no_quest",-1,0,0,false},
["8:Horde:true"]={"routed",72.20752238806,15,14,true},
["-8:Alliance:false"]={"routed",72.20752238806,15,14,true},
["-8:Alliance:true"]={"routed",72.20752238806,15,14,true},
["-8:Horde:false"]={"no_quest",-1,0,0,false},
["-8:Horde:true"]={"routed",72.20752238806,15,14,true},
["9:Alliance:false"]={"routed",70.276043781095,17,16,true},
["9:Alliance:true"]={"routed",70.276043781095,17,16,true},
["9:Horde:false"]={"no_quest",-1,0,0,false},
["9:Horde:true"]={"routed",70.276043781095,17,16,true},
["-9:Alliance:false"]={"routed",70.276043781095,17,16,true},
["-9:Alliance:true"]={"routed",70.276043781095,17,16,true},
["-9:Horde:false"]={"no_quest",-1,0,0,false},
["-9:Horde:true"]={"routed",70.276043781095,17,16,true},
["10:Alliance:false"]={"routed",81.533468656716,19,18,true},
["10:Alliance:true"]={"routed",81.533468656716,19,18,true},
["10:Horde:false"]={"no_quest",-1,0,0,false},
["10:Horde:true"]={"routed",81.533468656716,19,18,true},
["-10:Alliance:false"]={"routed",81.533468656716,19,18,true},
["-10:Alliance:true"]={"routed",81.533468656716,19,18,true},
["-10:Horde:false"]={"no_quest",-1,0,0,false},
["-10:Horde:true"]={"routed",81.533468656716,19,18,true},
["11:Alliance:false"]={"routed",33.772274626866,7,6,true},
["11:Alliance:true"]={"routed",33.772274626866,7,6,true},
["11:Horde:false"]={"no_quest",-1,0,0,false},
["11:Horde:true"]={"routed",33.772274626866,7,6,true},
["-11:Alliance:false"]={"arrival",-1,0,0,false},
["-11:Alliance:true"]={"routed",33.772274626866,7,6,true},
["-11:Horde:false"]={"no_quest",-1,0,0,false},
["-11:Horde:true"]={"routed",33.772274626866,7,6,true},
["12:Alliance:false"]={"arrival",-1,0,0,false},
["12:Alliance:true"]={"routed",30.475048756219,7,6,true},
["12:Horde:false"]={"no_quest",-1,0,0,false},
["12:Horde:true"]={"routed",30.475048756219,7,6,true},
["-12:Alliance:false"]={"arrival",-1,0,0,false},
["-12:Alliance:true"]={"routed",30.475048756219,7,6,true},
["-12:Horde:false"]={"no_quest",-1,0,0,false},
["-12:Horde:true"]={"routed",30.475048756219,7,6,true},
["13:Alliance:false"]={"routed",41.732473631841,9,8,true},
["13:Alliance:true"]={"routed",41.732473631841,9,8,true},
["13:Horde:false"]={"no_quest",-1,0,0,false},
["13:Horde:true"]={"routed",41.732473631841,9,8,true},
["-13:Alliance:false"]={"routed",41.732473631841,9,8,true},
["-13:Alliance:true"]={"routed",41.732473631841,9,8,true},
["-13:Horde:false"]={"no_quest",-1,0,0,false},
["-13:Horde:true"]={"routed",41.732473631841,9,8,true},
["14:Alliance:false"]={"provider_missing",-1,0,0,false},
["14:Alliance:true"]={"provider_missing",-1,0,0,false},
["14:Horde:false"]={"no_quest",-1,0,0,false},
["14:Horde:true"]={"provider_missing",-1,0,0,false},
["-14:Alliance:false"]={"arrival",-1,0,0,false},
["-14:Alliance:true"]={"routed",49.692672636816,11,10,true},
["-14:Horde:false"]={"no_quest",-1,0,0,false},
["-14:Horde:true"]={"routed",49.692672636816,11,10,true},
["15:Alliance:false"]={"provider_missing",-1,0,0,false},
["15:Alliance:true"]={"provider_missing",-1,0,0,false},
["15:Horde:false"]={"no_quest",-1,0,0,false},
["15:Horde:true"]={"provider_missing",-1,0,0,false},
["-15:Alliance:false"]={"arrival",-1,0,0,false},
["-15:Alliance:true"]={"routed",54.355645771144,13,12,true},
["-15:Horde:false"]={"no_quest",-1,0,0,false},
["-15:Horde:true"]={"routed",54.355645771144,13,12,true},
["16:Alliance:false"]={"provider_missing",-1,0,0,false},
["16:Alliance:true"]={"provider_missing",-1,0,0,false},
["16:Horde:false"]={"no_quest",-1,0,0,false},
["16:Horde:true"]={"provider_missing",-1,0,0,false},
["-16:Alliance:false"]={"arrival",-1,0,0,false},
["-16:Alliance:true"]={"routed",80.167721393035,17,16,true},
["-16:Horde:false"]={"no_quest",-1,0,0,false},
["-16:Horde:true"]={"routed",80.167721393035,17,16,true},
["17:Alliance:false"]={"arrival",-1,0,0,false},
["17:Alliance:true"]={"routed",86.762173134328,17,16,true},
["17:Horde:false"]={"no_quest",-1,0,0,false},
["17:Horde:true"]={"routed",86.762173134328,17,16,true},
["-17:Alliance:false"]={"provider_missing",-1,0,0,false},
["-17:Alliance:true"]={"provider_missing",-1,0,0,false},
["-17:Horde:false"]={"no_quest",-1,0,0,false},
["-17:Horde:true"]={"provider_missing",-1,0,0,false},
["18:Alliance:false"]={"routed",144.41504477612,29,28,true},
["18:Alliance:true"]={"routed",144.41504477612,29,28,true},
["18:Horde:false"]={"no_quest",-1,0,0,false},
["18:Horde:true"]={"routed",144.41504477612,29,28,true},
["-18:Alliance:false"]={"routed",144.41504477612,29,28,true},
["-18:Alliance:true"]={"routed",144.41504477612,29,28,true},
["-18:Horde:false"]={"no_quest",-1,0,0,false},
["-18:Horde:true"]={"routed",144.41504477612,29,28,true},
["19:Alliance:false"]={"routed",166.92989452736,33,32,true},
["19:Alliance:true"]={"routed",166.92989452736,33,32,true},
["19:Horde:false"]={"no_quest",-1,0,0,false},
["19:Horde:true"]={"routed",166.92989452736,33,32,true},
["-19:Alliance:false"]={"routed",166.92989452736,33,32,true},
["-19:Alliance:true"]={"routed",166.92989452736,33,32,true},
["-19:Horde:false"]={"no_quest",-1,0,0,false},
["-19:Horde:true"]={"routed",166.92989452736,33,32,true},
["20:Alliance:false"]={"routed",178.18731940299,35,34,true},
["20:Alliance:true"]={"routed",178.18731940299,35,34,true},
["20:Horde:false"]={"no_quest",-1,0,0,false},
["20:Horde:true"]={"routed",178.18731940299,35,34,true},
["-20:Alliance:false"]={"routed",178.18731940299,35,34,true},
["-20:Alliance:true"]={"routed",178.18731940299,35,34,true},
["-20:Horde:false"]={"no_quest",-1,0,0,false},
["-20:Horde:true"]={"routed",178.18731940299,35,34,true},
["21:Alliance:false"]={"provider_missing",-1,0,0,false},
["21:Alliance:true"]={"provider_missing",-1,0,0,false},
["21:Horde:false"]={"no_quest",-1,0,0,false},
["21:Horde:true"]={"provider_missing",-1,0,0,false},
["-21:Alliance:false"]={"provider_missing",-1,0,0,false},
["-21:Alliance:true"]={"provider_missing",-1,0,0,false},
["-21:Horde:false"]={"no_quest",-1,0,0,false},
["-21:Horde:true"]={"provider_missing",-1,0,0,false},
["22:Alliance:false"]={"provider_missing",-1,0,0,false},
["22:Alliance:true"]={"provider_missing",-1,0,0,false},
["22:Horde:false"]={"no_quest",-1,0,0,false},
["22:Horde:true"]={"provider_missing",-1,0,0,false},
["-22:Alliance:false"]={"provider_missing",-1,0,0,false},
["-22:Alliance:true"]={"provider_missing",-1,0,0,false},
["-22:Horde:false"]={"no_quest",-1,0,0,false},
["-22:Horde:true"]={"provider_missing",-1,0,0,false},
["23:Alliance:false"]={"provider_missing",-1,0,0,false},
["23:Alliance:true"]={"provider_missing",-1,0,0,false},
["23:Horde:false"]={"no_quest",-1,0,0,false},
["23:Horde:true"]={"provider_missing",-1,0,0,false},
["-23:Alliance:false"]={"provider_missing",-1,0,0,false},
["-23:Alliance:true"]={"provider_missing",-1,0,0,false},
["-23:Horde:false"]={"no_quest",-1,0,0,false},
["-23:Horde:true"]={"provider_missing",-1,0,0,false},
["24:Alliance:false"]={"routed",259.15505671642,53,56,false},
["24:Alliance:true"]={"offmesh",-1,0,0,false},
["24:Horde:false"]={"no_quest",-1,0,0,false},
["24:Horde:true"]={"offmesh",-1,0,0,false},
["-24:Alliance:false"]={"provider_missing",-1,0,0,false},
["-24:Alliance:true"]={"provider_missing",-1,0,0,false},
["-24:Horde:false"]={"no_quest",-1,0,0,false},
["-24:Horde:true"]={"provider_missing",-1,0,0,false},
["25:Alliance:false"]={"provider_missing",-1,0,0,false},
["25:Alliance:true"]={"provider_missing",-1,0,0,false},
["25:Horde:false"]={"no_quest",-1,0,0,false},
["25:Horde:true"]={"provider_missing",-1,0,0,false},
["-25:Alliance:false"]={"provider_missing",-1,0,0,false},
["-25:Alliance:true"]={"provider_missing",-1,0,0,false},
["-25:Horde:false"]={"no_quest",-1,0,0,false},
["-25:Horde:true"]={"provider_missing",-1,0,0,false},
["26:Alliance:false"]={"provider_missing",-1,0,0,false},
["26:Alliance:true"]={"provider_missing",-1,0,0,false},
["26:Horde:false"]={"no_quest",-1,0,0,false},
["26:Horde:true"]={"provider_missing",-1,0,0,false},
["-26:Alliance:false"]={"provider_missing",-1,0,0,false},
["-26:Alliance:true"]={"provider_missing",-1,0,0,false},
["-26:Horde:false"]={"no_quest",-1,0,0,false},
["-26:Horde:true"]={"provider_missing",-1,0,0,false},
["27:Alliance:false"]={"routed",107.71909649398,24,24,true},
["27:Alliance:true"]={"routed",107.71909649398,24,24,true},
["27:Horde:false"]={"no_quest",-1,0,0,false},
["27:Horde:true"]={"provider_missing",-1,0,0,false},
["-27:Alliance:false"]={"routed",107.71909356507,34,34,true},
["-27:Alliance:true"]={"routed",107.71909356507,34,34,true},
["-27:Horde:false"]={"no_quest",-1,0,0,false},
["-27:Horde:true"]={"provider_missing",-1,0,0,false},
["28:Alliance:false"]={"provider_missing",-1,0,0,false},
["28:Alliance:true"]={"provider_missing",-1,0,0,false},
["28:Horde:false"]={"no_quest",-1,0,0,false},
["28:Horde:true"]={"provider_missing",-1,0,0,false},
["-28:Alliance:false"]={"provider_missing",-1,0,0,false},
["-28:Alliance:true"]={"provider_missing",-1,0,0,false},
["-28:Horde:false"]={"no_quest",-1,0,0,false},
["-28:Horde:true"]={"provider_missing",-1,0,0,false},
["29:Alliance:false"]={"routed",320.86748640604,82,82,true},
["29:Alliance:true"]={"routed",320.86748640604,82,82,true},
["29:Horde:false"]={"no_quest",-1,0,0,false},
["29:Horde:true"]={"provider_missing",-1,0,0,false},
["-29:Alliance:false"]={"routed",320.86749519284,66,92,true},
["-29:Alliance:true"]={"routed",320.86749519284,66,92,true},
["-29:Horde:false"]={"no_quest",-1,0,0,false},
["-29:Horde:true"]={"provider_missing",-1,0,0,false},
["30:Alliance:false"]={"routed",150.44376517413,33,32,true},
["30:Alliance:true"]={"routed",150.44376517413,33,32,true},
["30:Horde:false"]={"no_quest",-1,0,0,false},
["30:Horde:true"]={"routed",150.44376517413,33,32,true},
["-30:Alliance:false"]={"routed",144.87006264417,42,42,true},
["-30:Alliance:true"]={"routed",144.87006264417,42,42,true},
["-30:Horde:false"]={"no_quest",-1,0,0,false},
["-30:Horde:true"]={"provider_missing",-1,0,0,false},
["31:Alliance:false"]={"provider_missing",-1,0,0,false},
["31:Alliance:true"]={"provider_missing",-1,0,0,false},
["31:Horde:false"]={"no_quest",-1,0,0,false},
["31:Horde:true"]={"provider_missing",-1,0,0,false},
["-31:Alliance:false"]={"provider_missing",-1,0,0,false},
["-31:Alliance:true"]={"provider_missing",-1,0,0,false},
["-31:Horde:false"]={"no_quest",-1,0,0,false},
["-31:Horde:true"]={"provider_missing",-1,0,0,false}
}
local gains={["-31:Alliance:false"]=45.84163283737815,["-31:Alliance:true"]=45.84163283737815,["-28:Alliance:false"]=328.78305061999095,["-28:Alliance:true"]=328.78305061999095,["-26:Alliance:false"]=385.2589838344383,["-26:Alliance:true"]=385.2589838344383,["-25:Alliance:false"]=74.62445135984251,["-25:Alliance:true"]=74.62445135984251,["-24:Alliance:false"]=461.25234833639115,["-24:Alliance:true"]=461.25234833639115,["-23:Alliance:false"]=401.6005708798719,["-23:Alliance:true"]=401.6005708798719,["-22:Alliance:false"]=40.625798710271724,["-22:Alliance:true"]=40.625798710271724,["-21:Alliance:false"]=35.78206386282375,["-21:Alliance:true"]=35.78206386282375,["-17:Alliance:false"]=96.00362597312889,["-17:Alliance:true"]=96.00362597312889,["-6:Alliance:false"]=59.28051515777717,["-6:Alliance:true"]=59.28051515777717,["-1:Alliance:false"]=38.42758547870581,["-1:Alliance:true"]=38.42758547870581,["2:Alliance:false"]=49.09186556407245,["2:Alliance:true"]=49.09186556407245,["14:Alliance:false"]=54.43791596858525,["14:Alliance:true"]=54.43791596858525,["15:Alliance:false"]=63.24147857802751,["15:Alliance:true"]=63.24147857802751,["16:Alliance:false"]=87.99053273349891,["16:Alliance:true"]=87.99053273349891,["21:Alliance:false"]=35.78206386282375,["21:Alliance:true"]=35.78206386282375,["22:Alliance:false"]=40.625798710271724,["22:Alliance:true"]=40.625798710271724,["23:Alliance:false"]=401.6005708798719,["23:Alliance:true"]=401.6005708798719,["25:Alliance:false"]=74.62445135984251,["25:Alliance:true"]=74.62445135984251,["26:Alliance:false"]=385.2589838344383,["26:Alliance:true"]=385.2589838344383,["28:Alliance:false"]=328.78305061999095,["28:Alliance:true"]=328.78305061999095,["31:Alliance:false"]=45.84163283737815,["31:Alliance:true"]=45.84163283737815,["-31:Horde:true"]=45.84163283737815,["-30:Horde:true"]=144.87007297558455,["-29:Horde:true"]=320.8674928193856,["-28:Horde:true"]=328.78305061999095,["-27:Horde:true"]=107.7190959706473,["-26:Horde:true"]=385.2589838344383,["-25:Horde:true"]=74.62445135984251,["-24:Horde:true"]=461.25234833639115,["-23:Horde:true"]=401.6005708798719,["-22:Horde:true"]=40.625798710271724,["-21:Horde:true"]=35.78206386282375,["-17:Horde:true"]=96.00362597312889,["-6:Horde:true"]=59.28051515777717,["-1:Horde:true"]=38.42758547870581,["2:Horde:true"]=49.09186556407245,["14:Horde:true"]=54.43791596858525,["15:Horde:true"]=63.24147857802751,["16:Horde:true"]=87.99053273349891,["21:Horde:true"]=35.78206386282375,["22:Horde:true"]=40.625798710271724,["23:Horde:true"]=401.6005708798719,["25:Horde:true"]=74.62445135984251,["26:Horde:true"]=385.2589838344383,["27:Horde:true"]=107.7190959706473,["28:Horde:true"]=328.78305061999095,["29:Horde:true"]=320.8674928193856,["31:Horde:true"]=45.84163283737815}
local passes=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1429,position=onMap(1429,tx,ty)} end end
objective={{type="item",itemID=9592,objectiveID=382283,numFulfilled=1,numRequired=40,finished=false,text="Metallic Fragments: 1/40"}}
for _,r in ipairs(rows) do
 local routeIndex,fromIndex,toIndex
 routeIndex,fromIndex,toIndex,x,y,z,tx,ty,id=unpack(r)
 objective={{type="item",itemID=r[10],objectiveID=r[11],numFulfilled=1,numRequired=r[12],finished=false,text="Items collected: 1/"..r[12]}}
 for _,s in ipairs({"Alliance","Horde"})do
  side=s
  for _,pin in ipairs({false,true})do
   mode=pin;native=not pin;ready=false;onQuest=s=="Alliance"
   AT.CancelQuestWalking();t=t+40;update()
   local M,W=painted()
   local path=AT.snapshot and AT.snapshot.path
   local selected=AT.snapshot and AT.snapshot.selected
   local txExpected,tyExpected=norm(1429,tx,ty)
   local exact=selected and selected.map==1429 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
   local k=routeIndex..":"..s..":"..tostring(mode)
   local baseline=assert(old[k]);local expected=gains[k]
   if expected then
    assert(AT.worldStatus=="routed" and path and exact and M>0 and W>0 and math.abs(path.yards-expected)<.02,"missing verified route "..k..":"..tostring(AT.worldStatus).."/"..tostring(path and path.yards))
    for i=2,#path.waypoints do assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]),"crossed opposing faction settlement") end
    assert(mode and AT.GetWalkingNavigationID()==-1 or not mode and path.questSurveyPhase=="exact-objective-survey" and path.questSurveyItemQuest==id and AT.IsQuestSurveyPhaseCurrent(path))
    passes=passes+1
   else
    assert(AT.worldStatus==baseline[1] and M==baseline[3] and W==baseline[4] and (not not exact)==baseline[5] and math.abs((path and path.yards or -1)-baseline[2])<.001,"unexpected change for "..k..":"..tostring(AT.worldStatus))
   end
  end
 end
end

io.flush()

assert(passes==71)
print("Elwynn: 49 missing pins and 22 active quest cases restored; 177 previous outcomes retained")

local r
for _,v in ipairs(rows) do if v[1]==-1 then r=v;break end end
assert(r)
x,y,z,tx,ty,id=r[4],r[5],r[6],r[7],r[8],r[9]
side="Alliance";mode=false;native=true;onQuest=true;ready=false
objective={{type="item",itemID=11119,objectiveID=382933,numFulfilled=1,numRequired=8,finished=false}}
local function reset()
 AT.CancelQuestWalking();t=t+40;update()
 return AT.snapshot and AT.snapshot.path
end
local first=assert(reset())
assert(first.questSurveyPhase=="exact-objective-survey")
objective[1].numFulfilled=8
assert(not AT.IsQuestSurveyPhaseCurrent(first));t=t+.75;AT.RefreshQuestRoute()
assert(not (AT.snapshot and AT.snapshot.path and AT.snapshot.path.questSurveyPhase=="exact-objective-survey"))
objective[1].numFulfilled=1
local function noSpecial(label)
 local p=reset();assert(not(p and p.questSurveyPhase=="exact-objective-survey"),label)
end
objective[1].itemID=286205;noSpecial("wrong item");objective[1].itemID=11119
objective[1].objectiveID=463359;noSpecial("unrelated counter");objective[1].objectiveID=382933
native=false;noSpecial("no live marker");native=true
onQuest=false;noSpecial("not held");onQuest=true
ready=true;noSpecial("turn-in phase");ready=false
indoors=true;noSpecial("indoors");indoors=false
instance=true;noSpecial("inside instance");instance=false
clientBuild="71140";noSpecial("unsupported build");clientBuild="71139"
side="Horde";noSpecial("other faction");side="Alliance"
z=z+35;noSpecial("different floor")
print("Elwynn: exact item scope, live withdrawal, faction and floor guards")
