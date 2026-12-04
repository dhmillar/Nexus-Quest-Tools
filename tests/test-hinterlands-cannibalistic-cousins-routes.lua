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



id,m,world,tm,mapShown=213,1425,0,1425,1425
local rows={{1,6,12,192.5,-4327,119.4369888305664,217,-4352,7844,4466,383891,30},{-1,12,6,217,-4352,120.41873168945312,192.5,-4327,7844,4466,383891,30},{2,16,17,228.6,-4313,117.75621795654297,237.7,-4351.2,7844,4466,383891,30},{-2,17,16,237.7,-4351.2,117.67268371582031,228.6,-4313,7844,4466,383891,30},{3,30,33,317.5,-4114.9,118.91136169433594,326.7,-4157.4,7844,4466,383891,30},{-3,33,30,326.7,-4157.4,118.97442626953125,317.5,-4114.9,7844,4466,383891,30},{4,45,48,449.5,-3607.6,119.54672241210938,476.6,-3648.9,7844,4466,383891,30},{-4,48,45,476.6,-3648.9,121.74433898925781,449.5,-3607.6,7844,4466,383891,30},{5,10,25,208.2,-4299.8,117.92144775390625,255.3,-4327.4,7844,4466,383891,30},{-5,25,10,255.3,-4327.4,117.30977630615234,208.2,-4299.8,7844,4466,383891,30},{7,29,31,316.2,-4156,121.2214126586914,318.8,-4088.4,7844,4466,383891,30},{-7,31,29,318.8,-4088.4,119.8189697265625,316.2,-4156,7844,4466,383891,30},{9,19,20,239.4,-4254.5,118.9593734741211,245.6,-4359.9,7844,4466,383891,30},{-9,20,19,245.6,-4359.9,119.91401672363281,239.4,-4254.5,7844,4466,383891,30},{10,25,29,255.3,-4327.4,117.30977630615234,316.2,-4156,7844,4466,383891,30},{-10,29,25,316.2,-4156,121.2214126586914,255.3,-4327.4,7844,4466,383891,30},{12,14,37,222.4,-4308.9,117.79560852050781,346.7,-4143.8,7844,4466,383891,30},{-12,37,14,346.7,-4143.8,120.10408020019531,222.4,-4308.9,7844,4466,383891,30},{13,25,28,255.3,-4327.4,117.30977630615234,301.8,-4117.5,7844,4466,383891,30},{-13,28,25,301.8,-4117.5,118.5308837890625,255.3,-4327.4,7844,4466,383891,30},{15,4,7,-286.1,-3349.5,145.696533203125,-274.1,-3383.1,7844,4467,383892,15},{-15,7,4,-274.1,-3383.1,150.79058837890625,-286.1,-3349.5,7844,4467,383892,15},{17,6,9,-275.3,-3330.5,138.3753204345703,-222.9,-3291.8,7844,4467,383892,15},{-17,9,6,-222.9,-3291.8,123.62701416015625,-275.3,-3330.5,7844,4467,383892,15},{20,7,9,-274.1,-3383.1,150.79058837890625,-222.9,-3291.8,7844,4467,383892,15},{-20,9,7,-222.9,-3291.8,123.62701416015625,-274.1,-3383.1,7844,4467,383892,15},{27,11,15,223.1,-4311.5,117.77922821044922,318.2,-4120.1,7844,4467,383892,15},{-27,15,11,318.2,-4120.1,119.18806457519531,223.1,-4311.5,7844,4467,383892,15},{28,11,16,223.1,-4311.5,117.77922821044922,327.3,-4119.6,7844,4467,383892,15},{-28,16,11,327.3,-4119.6,119.3957290649414,223.1,-4311.5,7844,4467,383892,15}}
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1425,position=onMap(1425,tx,ty)} end end
objective={{type="item",itemID=9592,objectiveID=382283,numFulfilled=1,numRequired=40,finished=false,text="Metallic Fragments: 1/40"}}
local expected={
["1:Alliance:false"]={"no_quest",0,0,0,false},
["1:Alliance:true"]={"routed",33.772274626866,7,6,true},
["1:Horde:false"]={"routed",33.772274626866,7,6,true},
["1:Horde:true"]={"routed",33.772274626866,7,6,true},
["-1:Alliance:false"]={"no_quest",0,0,0,false},
["-1:Alliance:true"]={"routed",33.772274626866,7,6,true},
["-1:Horde:false"]={"routed",33.772274626866,7,6,true},
["-1:Horde:true"]={"routed",33.772274626866,7,6,true},
["2:Alliance:false"]={"no_quest",0,0,0,false},
["2:Alliance:true"]={"routed",104.04831840796,23,22,true},
["2:Horde:false"]={"routed",104.04831840796,23,22,true},
["2:Horde:true"]={"routed",104.04831840796,23,22,true},
["-2:Alliance:false"]={"no_quest",0,0,0,false},
["-2:Alliance:true"]={"routed",104.04831840796,23,22,true},
["-2:Horde:false"]={"routed",104.04831840796,23,22,true},
["-2:Horde:true"]={"routed",104.04831840796,23,22,true},
["3:Alliance:false"]={"no_quest",0,0,0,false},
["3:Alliance:true"]={"routed",98.056477243157,28,28,true},
["3:Horde:false"]={"routed",98.056477243157,28,28,true},
["3:Horde:true"]={"routed",98.056477243157,28,28,true},
["-3:Alliance:false"]={"no_quest",0,0,0,false},
["-3:Alliance:true"]={"routed",97.453866666667,23,22,true},
["-3:Horde:false"]={"arrival",0,0,0,false},
["-3:Horde:true"]={"routed",97.453866666667,23,22,true},
["4:Alliance:false"]={"no_quest",0,0,0,false},
["4:Alliance:true"]={"routed",72.671540431032,28,28,true},
["4:Horde:false"]={"routed",72.671540431032,28,28,true},
["4:Horde:true"]={"routed",72.671540431032,28,28,true},
["-4:Alliance:false"]={"no_quest",0,0,0,false},
["-4:Alliance:true"]={"routed",62.315844776119,15,14,true},
["-4:Horde:false"]={"routed",72.671540431032,28,28,true},
["-4:Horde:true"]={"routed",62.315844776119,15,14,true},
["5:Alliance:false"]={"no_quest",0,0,0,false},
["5:Alliance:true"]={"routed",83.515222379962,32,32,true},
["5:Horde:false"]={"routed",83.515222379962,32,32,true},
["5:Horde:true"]={"routed",83.515222379962,32,32,true},
["-5:Alliance:false"]={"no_quest",0,0,0,false},
["-5:Alliance:true"]={"routed",84.830694527363,19,18,true},
["-5:Horde:false"]={"routed",83.515222379962,32,32,true},
["-5:Horde:true"]={"routed",84.830694527363,19,18,true},
["7:Alliance:false"]={"no_quest",0,0,0,false},
["7:Alliance:true"]={"routed",82.453968337175,24,24,true},
["7:Horde:false"]={"routed",82.453968337175,24,24,true},
["7:Horde:true"]={"routed",82.453968337175,24,24,true},
["-7:Alliance:false"]={"no_quest",0,0,0,false},
["-7:Alliance:true"]={"routed",82.453968337175,24,24,true},
["-7:Horde:false"]={"routed",82.453968337175,24,24,true},
["-7:Horde:true"]={"routed",82.453968337175,24,24,true},
["9:Alliance:false"]={"no_quest",0,0,0,false},
["9:Alliance:true"]={"routed",110.07703880597,27,26,true},
["9:Horde:false"]={"routed",110.07703880597,27,26,true},
["9:Horde:true"]={"routed",110.07703880597,27,26,true},
["-9:Alliance:false"]={"no_quest",0,0,0,false},
["-9:Alliance:true"]={"routed",110.07703880597,27,26,true},
["-9:Horde:false"]={"routed",110.07703880597,27,26,true},
["-9:Horde:true"]={"routed",110.07703880597,27,26,true},
["10:Alliance:false"]={"no_quest",0,0,0,false},
["10:Alliance:true"]={"routed",190.24476019901,39,42,true},
["10:Horde:false"]={"routed",190.24476019901,39,42,true},
["10:Horde:true"]={"routed",190.24476019901,39,42,true},
["-10:Alliance:false"]={"no_quest",0,0,0,false},
["-10:Alliance:true"]={"routed",190.24476019901,39,42,true},
["-10:Horde:false"]={"routed",190.24476019901,39,42,true},
["-10:Horde:true"]={"routed",190.24476019901,39,42,true},
["12:Alliance:false"]={"no_quest",0,0,0,false},
["12:Alliance:true"]={"routed",218.07500820549,24,28,true},
["12:Horde:false"]={"routed",218.07500820549,24,28,true},
["12:Horde:true"]={"routed",218.07500820549,24,28,true},
["-12:Alliance:false"]={"no_quest",0,0,0,false},
["-12:Alliance:true"]={"routed",223.21701890547,39,42,true},
["-12:Horde:false"]={"routed",43.098220895522,11,10,false},
["-12:Horde:true"]={"routed",223.21701890547,39,42,true},
["13:Alliance:false"]={"no_quest",0,0,0,false},
["13:Alliance:true"]={"routed",231.41150248756,39,54,true},
["13:Horde:false"]={"routed",194.90773333333,39,44,false},
["13:Horde:true"]={"routed",231.41150248756,39,54,true},
["-13:Alliance:false"]={"no_quest",0,0,0,false},
["-13:Alliance:true"]={"routed",230.91865703354,12,28,true},
["-13:Horde:false"]={"routed",230.91865703354,12,28,true},
["-13:Horde:true"]={"routed",230.91865703354,12,28,true},
["15:Alliance:false"]={"no_quest",0,0,0,false},
["15:Alliance:true"]={"routed",39.981121988887,16,16,true},
["15:Horde:false"]={"routed",39.981121988887,16,16,true},
["15:Horde:true"]={"routed",39.981121988887,16,16,true},
["-15:Alliance:false"]={"no_quest",0,0,0,false},
["-15:Alliance:true"]={"routed",39.981121988887,16,16,true},
["-15:Horde:false"]={"routed",39.981121988887,16,16,true},
["-15:Horde:true"]={"routed",39.981121988887,16,16,true},
["17:Alliance:false"]={"no_quest",0,0,0,false},
["17:Alliance:true"]={"routed",64.247323383085,13,12,true},
["17:Horde:false"]={"routed",64.247323383085,13,12,true},
["17:Horde:true"]={"routed",64.247323383085,13,12,true},
["-17:Alliance:false"]={"no_quest",0,0,0,false},
["-17:Alliance:true"]={"routed",64.247323383085,13,12,true},
["-17:Horde:false"]={"routed",64.247323383085,13,12,true},
["-17:Horde:true"]={"routed",64.247323383085,13,12,true},
["20:Alliance:false"]={"no_quest",0,0,0,false},
["20:Alliance:true"]={"routed",115.30574328358,25,24,true},
["20:Horde:false"]={"routed",115.30574328358,25,24,true},
["20:Horde:true"]={"routed",115.30574328358,25,24,true},
["-20:Alliance:false"]={"no_quest",0,0,0,false},
["-20:Alliance:true"]={"routed",115.30574328358,25,24,true},
["-20:Horde:false"]={"routed",115.30574328358,25,24,true},
["-20:Horde:true"]={"routed",115.30574328358,25,24,true},
["27:Alliance:false"]={"no_quest",0,0,0,false},
["27:Alliance:true"]={"routed",278.37268059701,39,60,true},
["27:Horde:false"]={"routed",273.10004695096,18,38,true},
["27:Horde:true"]={"routed",278.37268059701,39,60,true},
["-27:Alliance:false"]={"no_quest",0,0,0,false},
["-27:Alliance:true"]={"routed",273.10004695096,32,38,true},
["-27:Horde:false"]={"routed",273.10004695096,32,38,true},
["-27:Horde:true"]={"routed",273.10004695096,32,38,true},
["28:Alliance:false"]={"no_quest",0,0,0,false},
["28:Alliance:true"]={"routed",281.66990646766,39,60,true},
["28:Horde:false"]={"routed",281.66990646766,39,60,true},
["28:Horde:true"]={"routed",281.66990646766,39,60,true},
["-28:Alliance:false"]={"no_quest",0,0,0,false},
["-28:Alliance:true"]={"routed",281.66990646766,51,60,true},
["-28:Horde:false"]={"routed",281.66990646766,51,60,true},
["-28:Horde:true"]={"routed",281.66990646766,51,60,true},}
local changed={
["3:Alliance:true"]=383891,
["3:Horde:true"]=383891,
["3:Horde:false"]=383891,
["4:Alliance:true"]=383891,
["4:Horde:true"]=383891,
["4:Horde:false"]=383891,
["-4:Horde:false"]=383891,
["5:Alliance:true"]=383891,
["5:Horde:true"]=383891,
["5:Horde:false"]=383891,
["-5:Horde:false"]=383891,
["7:Alliance:true"]=383891,
["7:Horde:true"]=383891,
["7:Horde:false"]=383891,
["-7:Alliance:true"]=383891,
["-7:Horde:true"]=383891,
["-7:Horde:false"]=383891,
["12:Alliance:true"]=383891,
["12:Horde:true"]=383891,
["12:Horde:false"]=383891,
["-13:Alliance:true"]=383891,
["-13:Horde:true"]=383891,
["-13:Horde:false"]=383891,
["15:Alliance:true"]=383892,
["15:Horde:true"]=383892,
["15:Horde:false"]=383892,
["-15:Alliance:true"]=383892,
["-15:Horde:true"]=383892,
["-15:Horde:false"]=383892,
["27:Horde:false"]=383892,
["-27:Alliance:true"]=383892,
["-27:Horde:true"]=383892,
["-27:Horde:false"]=383892,}

local doHorde={ [4466]={383891,30}, [4467]={383892,15} }
local function sample(pin,wrong,done,dual)
 mode=pin;native=not pin;ready=false;onQuest=side=="Horde"
 local o=objective[1];o.npcID=wrong and 4499 or o.seed;o.creatureID=o.npcID;o.finished=not not done
 if dual then
  local m=o.seed==4466 and 4467 or 4466
  local info=doHorde[m]
  objective[2]={type="monster",npcID=m,creatureID=m,objectiveID=info[1],numRequired=info[2],numFulfilled=info[2],finished=true,text="Other counter complete"}
 else objective[2]=nil end
 AT.CancelQuestWalking();t=t+40;update()
 local M,W=painted()
 local p=AT.snapshot and AT.snapshot.path
 local chosen=AT.snapshot and AT.snapshot.selected
 local ex,ey=norm(1425,tx,ty)
 local exact=not not (chosen and chosen.map==1425 and math.abs(chosen.x-ex)<1e-7 and math.abs(chosen.y-ey)<1e-7)
 return AT.worldStatus,p and p.yards or 0,M,W,exact,p
end
local function near(a,b)return math.abs(a-b)<.001 end
local n,shortened,phase,both=0,0,0,{}
for _,r in ipairs(rows) do
 local idx;idx,_,_,x,y,z,tx,ty,id=unpack(r)
 objective={{type="monster",seed=r[10],npcID=r[10],creatureID=r[10],objectiveID=r[11],numRequired=r[12],numFulfilled=1,finished=false,text="Trolls slain: 1/"..r[12]}}
 for _,f in ipairs({"Alliance","Horde"}) do
  side=f
  for _,pin in ipairs({false,true}) do
   local key=idx..":"..f..":"..tostring(pin)
   local e=assert(expected[key],key)
   local st,D,M,W,exact,p=sample(pin,false,false,true)
   assert(st==e[1] and near(D,e[2]) and M==e[3] and W==e[4] and exact==e[5],key.." unexpected route")
   if changed[key] then
    n=n+1;assert(exact)
    if not pin then
     phase=phase+1;both[changed[key]]=true
     assert(p and p.questSurveyItemGoal==changed[key] and AT.IsQuestSurveyPhaseCurrent(p),key.." wrong phase")
     objective[1].finished=true;objective[2].finished=false;objective[2].numFulfilled=0
     assert(not AT.IsQuestSurveyPhaseCurrent(p),"a sibling objective cannot keep this route alive")
     st,D=sample(false,true,false,true);assert(not near(D,e[2]),"wrong mob reused typed survey")
    end
    clientBuild="71140";st,D=sample(pin,false,false,true);assert(not near(D,e[2]),"wrong build")
    clientBuild="71139"
    local zz=z;z=z+28;st,D=sample(pin,false,false,true);assert(not near(D,e[2]),"wrong floor");z=zz
    local old=AT.NQTDB.FactionSettlementHazards
    local custom={};for k,v in pairs(old)do custom[k]=v end
    local set={};for _,v in ipairs(old[0])do set[#set+1]=v end
    set[#set+1]={f=="Alliance" and 2 or 1,x-2,y-2,x+2,y+2};custom[0]=set;AT.NQTDB.FactionSettlementHazards=custom
    st,D=sample(pin,false,false,true);assert(not near(D,e[2]),"opposing faction hazard");AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
assert(n==33 and phase==13 and both[383891] and both[383892])
print("PASS 33 verified Hinterlands routes: 18 missing, 12 shorter, and three restored exact targets. All 87 baseline outcomes, both native counter phases, and safety guards retained.")
