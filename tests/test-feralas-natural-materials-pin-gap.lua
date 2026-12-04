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



id,m,world,tm,mapShown=3128,1444,1,1444,1444
local rows={{1,26,29,-4575.5,817.8,49.60614776611328,-4521.1,593.5,62.87519836425781},{-1,29,26,-4521.1,593.5,62.87519836425781,-4575.5,817.8,49.60614776611328},{2,1,4,-5775.4,1640.2,86.5434799194336,-5548.1,1667.4,68.34291076660156},{-2,4,1,-5548.1,1667.4,68.34291076660156,-5775.4,1640.2,86.5434799194336},{3,5,13,-5530.1,1669.4,59.85190200805664,-5321,1577.1,47.65413284301758},{-3,13,5,-5321,1577.1,47.65413284301758,-5530.1,1669.4,59.85190200805664},{4,3,4,-5737.8,1542.3,69.55865478515625,-5548.1,1667.4,68.34291076660156},{-4,4,3,-5548.1,1667.4,68.34291076660156,-5737.8,1542.3,69.55865478515625},{10,9,16,-5398.1,1704.5,60.12641906738281,-5218,1550.7,51.98286819458008},{-10,16,9,-5218,1550.7,51.98286819458008,-5398.1,1704.5,60.12641906738281},{11,9,18,-5398.1,1704.5,60.12641906738281,-5200.3,1569.1,57.82063293457031},{-11,18,9,-5200.3,1569.1,57.82063293457031,-5398.1,1704.5,60.12641906738281},{12,4,12,-5548.1,1667.4,68.34291076660156,-5396.2,1509.2,29.23461151123047},{-12,12,4,-5396.2,1509.2,29.23461151123047,-5548.1,1667.4,68.34291076660156},{13,4,10,-5548.1,1667.4,68.34291076660156,-5396.6,1509.2,29.23461151123047},{-13,10,4,-5396.6,1509.2,29.23461151123047,-5548.1,1667.4,68.34291076660156},{14,9,17,-5398.1,1704.5,60.12641906738281,-5205.3,1602.1,61.85978317260742},{-14,17,9,-5205.3,1602.1,61.85978317260742,-5398.1,1704.5,60.12641906738281},{15,26,28,-4575.5,817.8,49.60614776611328,-4538.7,578.4,63.596717834472656},{-15,28,26,-4538.7,578.4,63.596717834472656,-4575.5,817.8,49.60614776611328},{16,3,5,-5737.8,1542.3,69.55865478515625,-5530.1,1669.4,59.85190200805664},{-16,5,3,-5530.1,1669.4,59.85190200805664,-5737.8,1542.3,69.55865478515625},{17,25,27,-4577.4,774.8,47.52809524536133,-4542.8,561.1,62.9373779296875},{-17,27,25,-4542.8,561.1,62.9373779296875,-4577.4,774.8,47.52809524536133},{18,2,5,-5746.3,1671.2,90.02793884277344,-5530.1,1669.4,59.85190200805664},{-18,5,2,-5530.1,1669.4,59.85190200805664,-5746.3,1671.2,90.02793884277344},{19,26,30,-4575.5,817.8,49.60614776611328,-4447.4,610.3,58.61852264404297},{-19,30,26,-4447.4,610.3,58.61852264404297,-4575.5,817.8,49.60614776611328},{20,4,13,-5548.1,1667.4,68.34291076660156,-5321,1577.1,47.65413284301758},{-20,13,4,-5321,1577.1,47.65413284301758,-5548.1,1667.4,68.34291076660156},{23,1,5,-5775.4,1640.2,86.5434799194336,-5530.1,1669.4,59.85190200805664},{-23,5,1,-5530.1,1669.4,59.85190200805664,-5775.4,1640.2,86.5434799194336},{24,10,17,-5396.6,1509.2,29.23461151123047,-5205.3,1602.1,61.85978317260742},{-24,17,10,-5205.3,1602.1,61.85978317260742,-5396.6,1509.2,29.23461151123047},{25,12,17,-5396.2,1509.2,29.23461151123047,-5205.3,1602.1,61.85978317260742},{-25,17,12,-5205.3,1602.1,61.85978317260742,-5396.2,1509.2,29.23461151123047},{26,9,15,-5398.1,1704.5,60.12641906738281,-5247.5,1507.5,41.70990753173828},{-26,15,9,-5247.5,1507.5,41.70990753173828,-5398.1,1704.5,60.12641906738281},{27,6,17,-5433.5,1701,58.87900924682617,-5205.3,1602.1,61.85978317260742},{-27,17,6,-5205.3,1602.1,61.85978317260742,-5433.5,1701,58.87900924682617},{29,25,30,-4577.4,774.8,47.52809524536133,-4447.4,610.3,58.61852264404297},{-29,30,25,-4447.4,610.3,58.61852264404297,-4577.4,774.8,47.52809524536133},{30,5,12,-5530.1,1669.4,59.85190200805664,-5396.2,1509.2,29.23461151123047},{-30,12,5,-5396.2,1509.2,29.23461151123047,-5530.1,1669.4,59.85190200805664}}
local old={
["1:Alliance:false"]={"no_quest",-1,0,0,false},
["1:Alliance:true"]={"provider_missing",-1,0,0,false},
["1:Horde:false"]={"provider_missing",-1,0,0,false},
["1:Horde:true"]={"provider_missing",-1,0,0,false},
["-1:Alliance:false"]={"no_quest",-1,0,0,false},
["-1:Alliance:true"]={"routed",249.26337910448,39,56,true},
["-1:Horde:false"]={"routed",249.26337910448,39,56,true},
["-1:Horde:true"]={"routed",249.26337910448,39,56,true},
["2:Alliance:false"]={"no_quest",-1,0,0,false},
["2:Alliance:true"]={"routed",240.73744875622,39,58,true},
["2:Horde:false"]={"routed",240.73744875622,39,58,true},
["2:Horde:true"]={"routed",240.73744875622,39,58,true},
["-2:Alliance:false"]={"no_quest",-1,0,0,false},
["-2:Alliance:true"]={"routed",240.73744875622,41,58,true},
["-2:Horde:false"]={"routed",240.73744875622,41,58,true},
["-2:Horde:true"]={"routed",240.73744875622,41,58,true},
["3:Alliance:false"]={"no_quest",-1,0,0,false},
["3:Alliance:true"]={"routed",243.23465870647,39,52,true},
["3:Horde:false"]={"routed",243.23465870647,39,52,true},
["3:Horde:true"]={"routed",243.23465870647,39,52,true},
["-3:Alliance:false"]={"no_quest",-1,0,0,false},
["-3:Alliance:true"]={"routed",243.23465870647,39,52,true},
["-3:Horde:false"]={"routed",243.23465870647,39,52,true},
["-3:Horde:true"]={"routed",243.23465870647,39,52,true},
["4:Alliance:false"]={"no_quest",-1,0,0,false},
["4:Alliance:true"]={"routed",243.80039004975,39,48,true},
["4:Horde:false"]={"routed",243.80039004975,39,48,true},
["4:Horde:true"]={"routed",243.80039004975,39,48,true},
["-4:Alliance:false"]={"no_quest",-1,0,0,false},
["-4:Alliance:true"]={"routed",243.80039004975,41,48,true},
["-4:Horde:false"]={"routed",243.80039004975,41,48,true},
["-4:Horde:true"]={"routed",243.80039004975,41,48,true},
["10:Alliance:false"]={"no_quest",-1,0,0,false},
["10:Alliance:true"]={"routed",258.35504079602,38,50,true},
["10:Horde:false"]={"routed",258.35504079602,38,50,true},
["10:Horde:true"]={"routed",258.35504079602,38,50,true},
["-10:Alliance:false"]={"no_quest",-1,0,0,false},
["-10:Alliance:true"]={"routed",258.35504079602,39,50,true},
["-10:Horde:false"]={"routed",258.35504079602,39,50,true},
["-10:Horde:true"]={"routed",258.35504079602,39,50,true},
["11:Alliance:false"]={"no_quest",-1,0,0,false},
["11:Alliance:true"]={"routed",264.38376119403,42,54,true},
["11:Horde:false"]={"routed",264.38376119403,42,54,true},
["11:Horde:true"]={"routed",264.38376119403,42,54,true},
["-11:Alliance:false"]={"no_quest",-1,0,0,false},
["-11:Alliance:true"]={"routed",264.38376119403,39,54,true},
["-11:Horde:false"]={"routed",264.38376119403,39,54,true},
["-11:Horde:true"]={"routed",264.38376119403,39,54,true},
["12:Alliance:false"]={"no_quest",-1,0,0,false},
["12:Alliance:true"]={"routed",226.51424477612,41,42,true},
["12:Horde:false"]={"routed",226.51424477612,41,42,true},
["12:Horde:true"]={"routed",226.51424477612,41,42,true},
["-12:Alliance:false"]={"no_quest",-1,0,0,false},
["-12:Alliance:true"]={"routed",226.51424477612,39,42,true},
["-12:Horde:false"]={"routed",226.51424477612,39,42,true},
["-12:Horde:true"]={"routed",226.51424477612,39,42,true},
["13:Alliance:false"]={"no_quest",-1,0,0,false},
["13:Alliance:true"]={"routed",226.51424477612,41,42,true},
["13:Horde:false"]={"routed",226.51424477612,41,42,true},
["13:Horde:true"]={"routed",226.51424477612,41,42,true},
["-13:Alliance:false"]={"no_quest",-1,0,0,false},
["-13:Alliance:true"]={"routed",226.51424477612,39,42,true},
["-13:Horde:false"]={"routed",226.51424477612,39,42,true},
["-13:Horde:true"]={"routed",226.51424477612,39,42,true},
["14:Alliance:false"]={"no_quest",-1,0,0,false},
["14:Alliance:true"]={"routed",264.38376119403,42,54,true},
["14:Horde:false"]={"routed",264.38376119403,42,54,true},
["14:Horde:true"]={"routed",264.38376119403,42,54,true},
["-14:Alliance:false"]={"no_quest",-1,0,0,false},
["-14:Alliance:true"]={"routed",264.38376119403,41,54,true},
["-14:Horde:false"]={"routed",264.38376119403,41,54,true},
["-14:Horde:true"]={"routed",264.38376119403,41,54,true},
["15:Alliance:false"]={"no_quest",-1,0,0,false},
["15:Alliance:true"]={"provider_missing",-1,0,0,false},
["15:Horde:false"]={"provider_missing",-1,0,0,false},
["15:Horde:true"]={"provider_missing",-1,0,0,false},
["-15:Alliance:false"]={"no_quest",-1,0,0,false},
["-15:Alliance:true"]={"routed",268.48100298507,39,60,true},
["-15:Horde:false"]={"routed",268.48100298507,39,60,true},
["-15:Horde:true"]={"routed",268.48100298507,39,60,true},
["16:Alliance:false"]={"no_quest",-1,0,0,false},
["16:Alliance:true"]={"routed",259.7207880597,39,52,true},
["16:Horde:false"]={"routed",259.7207880597,39,52,true},
["16:Horde:true"]={"routed",259.7207880597,39,52,true},
["-16:Alliance:false"]={"no_quest",-1,0,0,false},
["-16:Alliance:true"]={"routed",259.7207880597,39,52,true},
["-16:Horde:false"]={"routed",259.7207880597,39,52,true},
["-16:Horde:true"]={"routed",259.7207880597,39,52,true},
["17:Alliance:false"]={"no_quest",-1,0,0,false},
["17:Alliance:true"]={"routed",240.73744875622,39,58,true},
["17:Horde:false"]={"routed",240.73744875622,39,58,true},
["17:Horde:true"]={"routed",240.73744875622,39,58,true},
["-17:Alliance:false"]={"no_quest",-1,0,0,false},
["-17:Alliance:true"]={"routed",240.73744875622,43,58,true},
["-17:Horde:false"]={"routed",240.73744875622,43,58,true},
["-17:Horde:true"]={"routed",240.73744875622,43,58,true},
["18:Alliance:false"]={"no_quest",-1,0,0,false},
["18:Alliance:true"]={"routed",214.92537313433,39,54,true},
["18:Horde:false"]={"routed",214.92537313433,39,54,true},
["18:Horde:true"]={"routed",214.92537313433,39,54,true},
["-18:Alliance:false"]={"no_quest",-1,0,0,false},
["-18:Alliance:true"]={"routed",214.92537313433,39,54,true},
["-18:Horde:false"]={"routed",214.92537313433,39,54,true},
["-18:Horde:true"]={"routed",214.92537313433,39,54,true},
["19:Alliance:false"]={"no_quest",-1,0,0,false},
["19:Alliance:true"]={"provider_missing",-1,0,0,false},
["19:Horde:false"]={"provider_missing",-1,0,0,false},
["19:Horde:true"]={"provider_missing",-1,0,0,false},
["-19:Alliance:false"]={"no_quest",-1,0,0,false},
["-19:Alliance:true"]={"routed",286.33287960199,39,62,true},
["-19:Horde:false"]={"routed",286.33287960199,39,62,true},
["-19:Horde:true"]={"routed",286.33287960199,39,62,true},
["20:Alliance:false"]={"no_quest",-1,0,0,false},
["20:Alliance:true"]={"routed",259.15505671642,39,56,true},
["20:Horde:false"]={"routed",259.15505671642,39,56,true},
["20:Horde:true"]={"routed",259.15505671642,39,56,true},
["-20:Alliance:false"]={"no_quest",-1,0,0,false},
["-20:Alliance:true"]={"routed",259.15505671642,39,56,true},
["-20:Horde:false"]={"routed",259.15505671642,39,56,true},
["-20:Horde:true"]={"routed",259.15505671642,39,56,true},
["23:Alliance:false"]={"no_quest",-1,0,0,false},
["23:Alliance:true"]={"routed",256.65784676617,39,62,true},
["23:Horde:false"]={"routed",256.65784676617,39,62,true},
["23:Horde:true"]={"routed",256.65784676617,39,62,true},
["-23:Alliance:false"]={"no_quest",-1,0,0,false},
["-23:Alliance:true"]={"routed",256.65784676617,39,62,true},
["-23:Horde:false"]={"routed",256.65784676617,39,62,true},
["-23:Horde:true"]={"routed",256.65784676617,39,62,true},
["24:Alliance:false"]={"no_quest",-1,0,0,false},
["24:Alliance:true"]={"routed",230.61148656716,39,48,true},
["24:Horde:false"]={"routed",230.61148656716,39,48,true},
["24:Horde:true"]={"routed",230.61148656716,39,48,true},
["-24:Alliance:false"]={"no_quest",-1,0,0,false},
["-24:Alliance:true"]={"routed",230.61148656716,41,48,true},
["-24:Horde:false"]={"routed",230.61148656716,41,48,true},
["-24:Horde:true"]={"routed",230.61148656716,41,48,true},
["25:Alliance:false"]={"no_quest",-1,0,0,false},
["25:Alliance:true"]={"routed",230.61148656716,39,48,true},
["25:Horde:false"]={"routed",230.61148656716,39,48,true},
["25:Horde:true"]={"routed",230.61148656716,39,48,true},
["-25:Alliance:false"]={"no_quest",-1,0,0,false},
["-25:Alliance:true"]={"routed",230.61148656716,41,48,true},
["-25:Horde:false"]={"routed",230.61148656716,41,48,true},
["-25:Horde:true"]={"routed",230.61148656716,41,48,true},
["26:Alliance:false"]={"no_quest",-1,0,0,false},
["26:Alliance:true"]={"routed",261.65226666667,38,50,true},
["26:Horde:false"]={"routed",261.65226666667,38,50,true},
["26:Horde:true"]={"routed",261.65226666667,38,50,true},
["-26:Alliance:false"]={"no_quest",-1,0,0,false},
["-26:Alliance:true"]={"routed",261.65226666667,39,50,true},
["-26:Horde:false"]={"routed",261.65226666667,39,50,true},
["-26:Horde:true"]={"routed",261.65226666667,39,50,true},
["27:Alliance:false"]={"no_quest",-1,0,0,false},
["27:Alliance:true"]={"routed",283.60138507463,39,58,true},
["27:Horde:false"]={"routed",283.60138507463,39,58,true},
["27:Horde:true"]={"routed",283.60138507463,39,58,true},
["-27:Alliance:false"]={"no_quest",-1,0,0,false},
["-27:Alliance:true"]={"routed",283.60138507463,41,58,true},
["-27:Horde:false"]={"routed",283.60138507463,41,58,true},
["-27:Horde:true"]={"routed",283.60138507463,41,58,true},
["29:Alliance:false"]={"no_quest",-1,0,0,false},
["29:Alliance:true"]={"routed",255.85783084577,39,56,true},
["29:Horde:false"]={"routed",255.85783084577,39,56,true},
["29:Horde:true"]={"routed",255.85783084577,39,56,true},
["-29:Alliance:false"]={"no_quest",-1,0,0,false},
["-29:Alliance:true"]={"routed",255.85783084577,53,56,true},
["-29:Horde:false"]={"routed",255.85783084577,53,56,true},
["-29:Horde:true"]={"routed",255.85783084577,53,56,true},
["30:Alliance:false"]={"no_quest",-1,0,0,false},
["30:Alliance:true"]={"routed",215.2568199005,39,40,true},
["30:Horde:false"]={"routed",215.2568199005,39,40,true},
["30:Horde:true"]={"routed",215.2568199005,39,40,true},
["-30:Alliance:false"]={"no_quest",-1,0,0,false},
["-30:Alliance:true"]={"routed",215.2568199005,39,40,true},
["-30:Horde:false"]={"routed",215.2568199005,39,40,true},
["-30:Horde:true"]={"routed",215.2568199005,39,40,true}
}
local new={["1:Alliance:true"]=419.2989762820176,["15:Alliance:true"]=395.80115573462876,["19:Alliance:true"]=501.1582747153545,["1:Horde:true"]=419.2989762820176,["15:Horde:true"]=395.80115573462876,["19:Horde:true"]=501.1582747153545}
local gained=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1444,position=onMap(1444,tx,ty)} end end
objective={{type="item",itemID=9592,objectiveID=382283,numFulfilled=1,numRequired=40,finished=false,text="Metallic Fragments: 1/40"}}
for _,r in ipairs(rows) do
 local routeIndex,fromIndex,toIndex
 routeIndex,fromIndex,toIndex,x,y,z,tx,ty=unpack(r)
 for _,s in ipairs({"Alliance","Horde"})do
  side=s
  for _,pin in ipairs({false,true})do
   mode=pin;native=not pin;ready=false;onQuest=s=="Horde"
   AT.CancelQuestWalking();t=t+40;update()
   local M,W=painted()
   local path=AT.snapshot and AT.snapshot.path
   local selected=AT.snapshot and AT.snapshot.selected
   local txExpected,tyExpected=norm(1444,tx,ty)
   local exact=selected and selected.map==1444 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
   local k=routeIndex..":"..s..":"..tostring(mode)
   local baseline=assert(old[k])
   if new[k] then
    assert(AT.worldStatus=="routed" and path and exact and M>0 and W>0 and math.abs(path.yards-new[k])<.02,
       "missing Feralas map pin not restored "..k..": "..tostring(AT.worldStatus).." "..tostring(path and path.yards))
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

assert(gained==6)
print("PASS 6 new Feralas map-pin cases; 170 preserved baseline outcomes, both maps")

local r=rows[1]
x,y,z,tx,ty=r[4],r[5],r[6],r[7],r[8]
side="Alliance";mode=true
local function staysBlank()
 AT.CancelQuestWalking();t=t+40;update()
 local a,b=painted()
 assert(not (AT.snapshot and AT.snapshot.path) and a==0 and b==0)
end
local z0=z;z=z+35;staysBlank();z=z0
indoors=true;staysBlank();indoors=false
instance=true;staysBlank();instance=false
clientBuild="71140";staysBlank();clientBuild="71139"
side="Unknown";staysBlank()
print("PASS Feralas route scope and floor controls")
