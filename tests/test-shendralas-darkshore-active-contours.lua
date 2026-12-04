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

local examples={{3,261,1,1,2652,-2313.6,1263.7,85.63919830322266,-2186.2,1579.1,65.80535888671875,{{11561,381330,30,1}}},{4,261,1,1,2652,-2186.2,1579.1,65.80535888671875,-2313.6,1263.7,85.63919830322266,{{11561,381330,30,1}}},{8,261,1,1,2652,-2254.6,1579.1,67.87639617919922,-2313.6,1263.7,85.63919830322266,{{11561,381330,30,1}}},{9,261,1,1,2652,-2254.6,1579.1,67.87639617919922,-2099.7,1311.8,64.2824478149414,{{11561,381330,30,1}}},{29,261,1,1,2652,-2186.2,1579.1,65.80535888671875,-2099.7,1311.8,64.2824478149414,{{11561,381330,30,1}}},{30,261,1,1,2652,-2099.7,1311.8,64.2824478149414,-2186.2,1579.1,65.80535888671875,{{11561,381330,30,1}}},{35,261,1,1,2652,-2310.3,1335.1,72.55970764160156,-2186.2,1579.1,65.80535888671875,{{11561,381330,30,1}}},{36,261,1,1,2652,-2186.2,1579.1,65.80535888671875,-2310.3,1335.1,72.55970764160156,{{11561,381330,30,1}}},{37,261,1,1,2652,-2230.6,1315.5,66.4078598022461,-2186.2,1579.1,65.80535888671875,{{11561,381330,30,1}}},{38,261,1,1,2652,-2186.2,1579.1,65.80535888671875,-2230.6,1315.5,66.4078598022461,{{11561,381330,30,1}}},{39,261,1,1,2652,-2254.6,1579.1,67.87639617919922,-2230.6,1315.5,66.4078598022461,{{11561,381330,30,1}}},{45,261,1,1,2652,-2243,1327,68.94500732421875,-2186.2,1579.1,65.80535888671875,{{11561,381330,30,1}}},{46,261,1,1,2652,-2186.2,1579.1,65.80535888671875,-2243,1327,68.94500732421875,{{11561,381330,30,1}}},{47,261,1,1,2652,-2254.6,1579.1,67.87639617919922,-2243,1327,68.94500732421875,{{11561,381330,30,1}}},{50,261,1,1,2652,-2254.6,1579.1,67.87639617919922,-2300.6,1331.7,71.90975189208984,{{11561,381330,30,1}}},{83,6124,1,1,1439,6809,251.2,23.83998680114746,7159.3,-134.3,20.440597534179688,{{12299,383497,10,1}}},{84,6124,1,1,1439,7159.3,-134.3,20.440597534179688,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{85,6124,1,1,1439,6809,251.2,23.83998680114746,6811.2,-250.3,41.70851135253906,{{12299,383497,10,1}}},{86,6124,1,1,1439,6811.2,-250.3,41.70851135253906,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{89,6124,1,1,1439,6913,-396.3,45.84634017944336,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{90,6124,1,1,1439,6962,57.5,15.826019287109375,6913,-396.3,45.84634017944336,{{12299,383497,10,1}}},{93,6124,1,1,1439,6962,57.5,15.826019287109375,7049.8,-373.9,39.35898208618164,{{12299,383497,10,1}}},{94,6124,1,1,1439,7049.8,-373.9,39.35898208618164,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{95,6124,1,1,1439,6782,-317,38.148460388183594,7159.3,-134.3,20.440597534179688,{{12299,383497,10,1}}},{96,6124,1,1,1439,7159.3,-134.3,20.440597534179688,6782,-317,38.148460388183594,{{12299,383497,10,1}}},{97,6124,1,1,1439,6782,-317,38.148460388183594,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{98,6124,1,1,1439,6962,57.5,15.826019287109375,6782,-317,38.148460388183594,{{12299,383497,10,1}}},{101,6124,1,1,1439,6811.2,-250.3,41.70851135253906,7159.3,-134.3,20.440597534179688,{{12299,383497,10,1}}},{102,6124,1,1,1439,7159.3,-134.3,20.440597534179688,6811.2,-250.3,41.70851135253906,{{12299,383497,10,1}}},{103,6124,1,1,1439,6913,-396.3,45.84634017944336,7159.3,-134.3,20.440597534179688,{{12299,383497,10,1}}},{104,6124,1,1,1439,7159.3,-134.3,20.440597534179688,6913,-396.3,45.84634017944336,{{12299,383497,10,1}}},{105,6124,1,1,1439,6913,-396.3,45.84634017944336,6936.6,-41.3,20.48090934753418,{{12299,383497,10,1}}},{106,6124,1,1,1439,6936.6,-41.3,20.48090934753418,6913,-396.3,45.84634017944336,{{12299,383497,10,1}}},{109,6124,1,1,1439,6936.6,-41.3,20.48090934753418,7049.8,-373.9,39.35898208618164,{{12299,383497,10,1}}},{110,6124,1,1,1439,7049.8,-373.9,39.35898208618164,6936.6,-41.3,20.48090934753418,{{12299,383497,10,1}}},{111,6124,1,1,1439,6962,57.5,15.826019287109375,7093,-262.7,37.10943603515625,{{12299,383497,10,1}}},{112,6124,1,1,1439,7093,-262.7,37.10943603515625,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{113,6124,1,1,1439,6811.2,-250.3,41.70851135253906,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{114,6124,1,1,1439,6962,57.5,15.826019287109375,6811.2,-250.3,41.70851135253906,{{12299,383497,10,1}}},{117,6124,1,1,1439,6809,251.2,23.83998680114746,6936.6,-41.3,20.48090934753418,{{12299,383497,10,1}}},{118,6124,1,1,1439,6936.6,-41.3,20.48090934753418,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{119,6124,1,1,1439,6782,-317,38.148460388183594,6936.6,-41.3,20.48090934753418,{{12299,383497,10,1}}},{120,6124,1,1,1439,6936.6,-41.3,20.48090934753418,6782,-317,38.148460388183594,{{12299,383497,10,1}}},{121,6124,1,1,1439,6782,-317,38.148460388183594,7093,-262.7,37.10943603515625,{{12299,383497,10,1}}},{122,6124,1,1,1439,7093,-262.7,37.10943603515625,6782,-317,38.148460388183594,{{12299,383497,10,1}}},{123,6124,1,1,1439,6811.2,-250.3,41.70851135253906,7093,-262.7,37.10943603515625,{{12299,383497,10,1}}},{124,6124,1,1,1439,7093,-262.7,37.10943603515625,6811.2,-250.3,41.70851135253906,{{12299,383497,10,1}}},{125,6124,1,1,1439,6962,57.5,15.826019287109375,7159.3,-134.3,20.440597534179688,{{12299,383497,10,1}}},{126,6124,1,1,1439,7159.3,-134.3,20.440597534179688,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{127,6124,1,1,1439,6782,-317,38.148460388183594,7049.8,-373.9,39.35898208618164,{{12299,383497,10,1}}},{128,6124,1,1,1439,7049.8,-373.9,39.35898208618164,6782,-317,38.148460388183594,{{12299,383497,10,1}}},{129,6124,1,1,1439,6936.6,-41.3,20.48090934753418,7093,-262.7,37.10943603515625,{{12299,383497,10,1}}},{130,6124,1,1,1439,7093,-262.7,37.10943603515625,6936.6,-41.3,20.48090934753418,{{12299,383497,10,1}}},{131,6124,1,1,1439,6811.2,-250.3,41.70851135253906,7049.8,-373.9,39.35898208618164,{{12299,383497,10,1}}},{132,6124,1,1,1439,7049.8,-373.9,39.35898208618164,6811.2,-250.3,41.70851135253906,{{12299,383497,10,1}}},{133,6124,1,1,1439,7049.8,-373.9,39.35898208618164,7159.3,-134.3,20.440597534179688,{{12299,383497,10,1}}},{134,6124,1,1,1439,7159.3,-134.3,20.440597534179688,7049.8,-373.9,39.35898208618164,{{12299,383497,10,1}}},{135,6124,1,1,1439,6809,251.2,23.83998680114746,6962,57.5,15.826019287109375,{{12299,383497,10,1}}},{136,6124,1,1,1439,6962,57.5,15.826019287109375,6809,251.2,23.83998680114746,{{12299,383497,10,1}}},{137,6124,1,1,1439,6811.2,-250.3,41.70851135253906,6936.6,-41.3,20.48090934753418,{{12299,383497,10,1}}},{138,6124,1,1,1439,6936.6,-41.3,20.48090934753418,6811.2,-250.3,41.70851135253906,{{12299,383497,10,1}}},{139,6124,1,1,1439,6936.6,-41.3,20.48090934753418,7159.3,-134.3,20.440597534179688,{{12299,383497,10,1}}},{140,6124,1,1,1439,7159.3,-134.3,20.440597534179688,6936.6,-41.3,20.48090934753418,{{12299,383497,10,1}}}}

-- Official 71139 observation pairs: player item-credit poses, not claimed creature spawns.
local expected={["3:Alliance:false"]={"routed",797.48280995025,39,178,261,true},
["3:Alliance:true"]={"routed",797.48280995025,39,178,-1,true},
["4:Alliance:false"]={"routed",797.48280995025,39,178,261,true},
["4:Alliance:true"]={"routed",797.48280995025,39,178,-1,true},
["8:Alliance:false"]={"provider_missing",0,0,0,261,false},
["8:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["9:Alliance:false"]={"provider_missing",0,0,0,261,false},
["9:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["29:Alliance:false"]={"routed",783.49389054726,39,172,261,false},
["29:Alliance:true"]={"offmesh",0,0,0,-1,false},
["30:Alliance:false"]={"routed",482.05371321541,48,98,261,true},
["30:Alliance:true"]={"routed",482.05371321541,48,98,-1,true},
["35:Alliance:false"]={"routed",323.99231804421,24,60,261,true},
["35:Alliance:true"]={"routed",323.99231804421,24,60,-1,true},
["36:Alliance:false"]={"routed",783.49389054726,39,172,261,false},
["36:Alliance:true"]={"offmesh",0,0,0,-1,false},
["37:Alliance:false"]={"routed",701.39469054726,39,158,261,true},
["37:Alliance:true"]={"routed",701.39469054726,39,158,-1,true},
["38:Alliance:false"]={"routed",701.39469054726,39,158,261,true},
["38:Alliance:true"]={"routed",701.39469054726,39,158,-1,true},
["39:Alliance:false"]={"provider_missing",0,0,0,261,false},
["39:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["45:Alliance:false"]={"routed",712.65211542289,39,160,261,true},
["45:Alliance:true"]={"routed",712.65211542289,39,160,-1,true},
["46:Alliance:false"]={"routed",712.65211542289,39,160,261,true},
["46:Alliance:true"]={"routed",712.65211542289,39,160,-1,true},
["47:Alliance:false"]={"provider_missing",0,0,0,261,false},
["47:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["50:Alliance:false"]={"provider_missing",0,0,0,261,false},
["50:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["83:Alliance:false"]={"routed",531.83046368159,39,98,6124,true},
["83:Alliance:true"]={"routed",531.83046368159,39,98,-1,true},
["84:Alliance:false"]={"routed",528.53323781095,39,98,6124,true},
["84:Alliance:true"]={"routed",528.53323781095,39,98,-1,true},
["85:Alliance:false"]={"routed",514.68144079602,39,126,6124,true},
["85:Alliance:true"]={"routed",514.68144079602,39,126,-1,true},
["86:Alliance:false"]={"routed",517.97866666667,39,126,6124,true},
["86:Alliance:true"]={"routed",517.97866666667,39,126,-1,true},
["89:Alliance:false"]={"routed",645.46722112152,18,60,6124,true},
["89:Alliance:true"]={"routed",645.46722112152,18,60,-1,true},
["90:Alliance:false"]={"routed",483.4063761194,39,114,6124,true},
["90:Alliance:true"]={"routed",483.4063761194,39,114,-1,true},
["93:Alliance:false"]={"routed",470.7832039801,39,110,6124,true},
["93:Alliance:true"]={"routed",470.7832039801,39,110,-1,true},
["94:Alliance:false"]={"routed",470.7832039801,41,110,6124,true},
["94:Alliance:true"]={"routed",470.7832039801,41,110,-1,true},
["95:Alliance:false"]={"routed",457.92574726368,41,96,6124,true},
["95:Alliance:true"]={"routed",457.92574726368,41,96,-1,true},
["96:Alliance:false"]={"routed",457.92574726368,39,96,6124,true},
["96:Alliance:true"]={"routed",457.92574726368,39,96,-1,true},
["97:Alliance:false"]={"routed",449.96554825871,39,94,6124,true},
["97:Alliance:true"]={"routed",449.96554825871,39,94,-1,true},
["98:Alliance:false"]={"routed",449.96554825871,39,94,6124,true},
["98:Alliance:true"]={"routed",449.96554825871,39,94,-1,true},
["101:Alliance:false"]={"routed",399.70714427861,39,88,6124,true},
["101:Alliance:true"]={"routed",399.70714427861,39,88,-1,true},
["102:Alliance:false"]={"routed",399.70714427861,39,88,6124,true},
["102:Alliance:true"]={"routed",399.70714427861,39,88,-1,true},
["103:Alliance:false"]={"routed",384.7497316666,24,50,6124,true},
["103:Alliance:true"]={"routed",384.7497316666,24,50,-1,true},
["104:Alliance:false"]={"routed",370.92928955224,39,70,6124,true},
["104:Alliance:true"]={"routed",370.92928955224,39,70,-1,true},
["105:Alliance:false"]={"routed",627.17349834471,32,82,6124,true},
["105:Alliance:true"]={"routed",627.17349834471,32,82,-1,true},
["106:Alliance:false"]={"routed",370.03211144279,39,88,6124,true},
["106:Alliance:true"]={"routed",370.03211144279,39,88,-1,true},
["109:Alliance:false"]={"routed",379.12377313433,39,82,6124,true},
["109:Alliance:true"]={"routed",379.12377313433,39,82,-1,true},
["110:Alliance:false"]={"routed",379.12377313433,39,82,6124,true},
["110:Alliance:true"]={"routed",379.12377313433,39,82,-1,true},
["111:Alliance:false"]={"routed",382.42099900498,39,82,6124,true},
["111:Alliance:true"]={"routed",382.42099900498,39,82,-1,true},
["112:Alliance:false"]={"routed",382.42099900498,41,82,6124,true},
["112:Alliance:true"]={"routed",382.42099900498,41,82,-1,true},
["113:Alliance:false"]={"routed",373.09505273632,39,78,6124,true},
["113:Alliance:true"]={"routed",373.09505273632,39,78,-1,true},
["114:Alliance:false"]={"routed",373.09505273632,39,78,6124,true},
["114:Alliance:true"]={"routed",373.09505273632,39,78,-1,true},
["117:Alliance:false"]={"routed",347.28297711443,39,74,6124,true},
["117:Alliance:true"]={"routed",347.28297711443,39,74,-1,true},
["118:Alliance:false"]={"routed",343.98575124378,39,74,6124,true},
["118:Alliance:true"]={"routed",343.98575124378,39,74,-1,true},
["119:Alliance:false"]={"routed",336.59128358209,39,68,6124,true},
["119:Alliance:true"]={"routed",336.59128358209,39,68,-1,true},
["120:Alliance:false"]={"routed",336.59128358209,39,68,6124,true},
["120:Alliance:true"]={"routed",336.59128358209,39,68,-1,true},
["121:Alliance:false"]={"routed",338.19131542289,41,80,6124,true},
["121:Alliance:true"]={"routed",338.19131542289,41,80,-1,true},
["122:Alliance:false"]={"routed",338.19131542289,41,80,6124,true},
["122:Alliance:true"]={"routed",338.19131542289,41,80,-1,true},
["123:Alliance:false"]={"routed",306.35051940299,39,72,6124,true},
["123:Alliance:true"]={"routed",306.35051940299,39,72,-1,true},
["124:Alliance:false"]={"routed",306.35051940299,41,72,6124,true},
["124:Alliance:true"]={"routed",306.35051940299,41,72,-1,true},
["125:Alliance:false"]={"routed",282.80136915423,39,52,6124,true},
["125:Alliance:true"]={"routed",282.80136915423,39,52,-1,true},
["126:Alliance:false"]={"routed",282.80136915423,39,52,6124,true},
["126:Alliance:true"]={"routed",282.80136915423,39,52,-1,true},
["127:Alliance:false"]={"routed",293.72734726368,41,68,6124,true},
["127:Alliance:true"]={"routed",293.72734726368,41,68,-1,true},
["128:Alliance:false"]={"routed",293.72734726368,39,68,6124,true},
["128:Alliance:true"]={"routed",293.72734726368,39,68,-1,true},
["129:Alliance:false"]={"routed",293.49306268657,41,58,6124,true},
["129:Alliance:true"]={"routed",293.49306268657,41,58,-1,true},
["130:Alliance:false"]={"routed",293.49306268657,41,58,6124,true},
["130:Alliance:true"]={"routed",293.49306268657,41,58,-1,true},
["131:Alliance:false"]={"routed",288.26435820896,39,60,6124,true},
["131:Alliance:true"]={"routed",288.26435820896,39,60,-1,true},
["132:Alliance:false"]={"routed",288.26435820896,39,60,6124,true},
["132:Alliance:true"]={"routed",288.26435820896,39,60,-1,true},
["133:Alliance:false"]={"routed",291.5615840796,39,60,6124,true},
["133:Alliance:true"]={"routed",291.5615840796,39,60,-1,true},
["134:Alliance:false"]={"routed",291.5615840796,39,60,6124,true},
["134:Alliance:true"]={"routed",291.5615840796,39,60,-1,true},
["135:Alliance:false"]={"routed",253.69206766169,39,48,6124,true},
["135:Alliance:true"]={"routed",253.69206766169,39,48,-1,true},
["136:Alliance:false"]={"routed",250.39484179104,39,48,6124,true},
["136:Alliance:true"]={"routed",250.39484179104,39,48,-1,true},
["137:Alliance:false"]={"routed",259.7207880597,39,52,6124,true},
["137:Alliance:true"]={"routed",259.7207880597,39,52,-1,true},
["138:Alliance:false"]={"routed",259.7207880597,39,52,6124,true},
["138:Alliance:true"]={"routed",259.7207880597,39,52,-1,true},
["139:Alliance:false"]={"routed",259.15505671642,39,56,6124,true},
["139:Alliance:true"]={"routed",259.15505671642,39,56,-1,true},
["140:Alliance:false"]={"routed",259.15505671642,39,56,6124,true},
["140:Alliance:true"]={"routed",259.15505671642,39,56,-1,true},
["3:Horde:false"]={"routed",797.48280995025,39,178,261,true},
["3:Horde:true"]={"routed",797.48280995025,39,178,-1,true},
["4:Horde:false"]={"routed",797.48280995025,39,178,261,true},
["4:Horde:true"]={"routed",797.48280995025,39,178,-1,true},
["8:Horde:false"]={"provider_missing",0,0,0,261,false},
["8:Horde:true"]={"provider_missing",0,0,0,-1,false},
["9:Horde:false"]={"provider_missing",0,0,0,261,false},
["9:Horde:true"]={"provider_missing",0,0,0,-1,false},
["29:Horde:false"]={"routed",783.49389054726,39,172,261,false},
["29:Horde:true"]={"offmesh",0,0,0,-1,false},
["30:Horde:false"]={"provider_missing",0,0,0,261,false},
["30:Horde:true"]={"provider_missing",0,0,0,-1,false},
["35:Horde:false"]={"provider_missing",0,0,0,261,false},
["35:Horde:true"]={"provider_missing",0,0,0,-1,false},
["36:Horde:false"]={"routed",783.49389054726,39,172,261,false},
["36:Horde:true"]={"offmesh",0,0,0,-1,false},
["37:Horde:false"]={"routed",701.39469054726,39,158,261,true},
["37:Horde:true"]={"routed",701.39469054726,39,158,-1,true},
["38:Horde:false"]={"routed",701.39469054726,39,158,261,true},
["38:Horde:true"]={"routed",701.39469054726,39,158,-1,true},
["39:Horde:false"]={"provider_missing",0,0,0,261,false},
["39:Horde:true"]={"provider_missing",0,0,0,-1,false},
["45:Horde:false"]={"routed",712.65211542289,39,160,261,true},
["45:Horde:true"]={"routed",712.65211542289,39,160,-1,true},
["46:Horde:false"]={"routed",712.65211542289,39,160,261,true},
["46:Horde:true"]={"routed",712.65211542289,39,160,-1,true},
["47:Horde:false"]={"provider_missing",0,0,0,261,false},
["47:Horde:true"]={"provider_missing",0,0,0,-1,false},
["50:Horde:false"]={"provider_missing",0,0,0,261,false},
["50:Horde:true"]={"provider_missing",0,0,0,-1,false},
["83:Horde:false"]={"routed",531.83046368159,39,98,6124,true},
["83:Horde:true"]={"routed",531.83046368159,39,98,-1,true},
["84:Horde:false"]={"routed",528.53323781095,39,98,6124,true},
["84:Horde:true"]={"routed",528.53323781095,39,98,-1,true},
["85:Horde:false"]={"routed",514.68144079602,39,126,6124,true},
["85:Horde:true"]={"routed",514.68144079602,39,126,-1,true},
["86:Horde:false"]={"routed",517.97866666667,39,126,6124,true},
["86:Horde:true"]={"routed",517.97866666667,39,126,-1,true},
["89:Horde:false"]={"provider_missing",0,0,0,6124,false},
["89:Horde:true"]={"routed",645.46722513615,146,566,-1,true},
["90:Horde:false"]={"routed",483.4063761194,39,114,6124,true},
["90:Horde:true"]={"routed",483.4063761194,39,114,-1,true},
["93:Horde:false"]={"routed",470.7832039801,39,110,6124,true},
["93:Horde:true"]={"routed",470.7832039801,39,110,-1,true},
["94:Horde:false"]={"routed",470.7832039801,41,110,6124,true},
["94:Horde:true"]={"routed",470.7832039801,41,110,-1,true},
["95:Horde:false"]={"routed",457.92574726368,41,96,6124,true},
["95:Horde:true"]={"routed",457.92574726368,41,96,-1,true},
["96:Horde:false"]={"routed",457.92574726368,39,96,6124,true},
["96:Horde:true"]={"routed",457.92574726368,39,96,-1,true},
["97:Horde:false"]={"routed",449.96554825871,39,94,6124,true},
["97:Horde:true"]={"routed",449.96554825871,39,94,-1,true},
["98:Horde:false"]={"routed",449.96554825871,39,94,6124,true},
["98:Horde:true"]={"routed",449.96554825871,39,94,-1,true},
["101:Horde:false"]={"routed",399.70714427861,39,88,6124,true},
["101:Horde:true"]={"routed",399.70714427861,39,88,-1,true},
["102:Horde:false"]={"routed",399.70714427861,39,88,6124,true},
["102:Horde:true"]={"routed",399.70714427861,39,88,-1,true},
["103:Horde:false"]={"provider_missing",0,0,0,6124,false},
["103:Horde:true"]={"routed",384.7497356432,144,288,-1,true},
["104:Horde:false"]={"routed",370.92928955224,39,70,6124,true},
["104:Horde:true"]={"routed",370.92928955224,39,70,-1,true},
["105:Horde:false"]={"provider_missing",0,0,0,6124,false},
["105:Horde:true"]={"routed",627.17350301734,154,492,-1,true},
["106:Horde:false"]={"routed",370.03211144279,39,88,6124,true},
["106:Horde:true"]={"routed",370.03211144279,39,88,-1,true},
["109:Horde:false"]={"routed",379.12377313433,39,82,6124,true},
["109:Horde:true"]={"routed",379.12377313433,39,82,-1,true},
["110:Horde:false"]={"routed",379.12377313433,39,82,6124,true},
["110:Horde:true"]={"routed",379.12377313433,39,82,-1,true},
["111:Horde:false"]={"routed",382.42099900498,39,82,6124,true},
["111:Horde:true"]={"routed",382.42099900498,39,82,-1,true},
["112:Horde:false"]={"routed",382.42099900498,41,82,6124,true},
["112:Horde:true"]={"routed",382.42099900498,41,82,-1,true},
["113:Horde:false"]={"routed",373.09505273632,39,78,6124,true},
["113:Horde:true"]={"routed",373.09505273632,39,78,-1,true},
["114:Horde:false"]={"routed",373.09505273632,39,78,6124,true},
["114:Horde:true"]={"routed",373.09505273632,39,78,-1,true},
["117:Horde:false"]={"routed",347.28297711443,39,74,6124,true},
["117:Horde:true"]={"routed",347.28297711443,39,74,-1,true},
["118:Horde:false"]={"routed",343.98575124378,39,74,6124,true},
["118:Horde:true"]={"routed",343.98575124378,39,74,-1,true},
["119:Horde:false"]={"routed",336.59128358209,39,68,6124,true},
["119:Horde:true"]={"routed",336.59128358209,39,68,-1,true},
["120:Horde:false"]={"routed",336.59128358209,39,68,6124,true},
["120:Horde:true"]={"routed",336.59128358209,39,68,-1,true},
["121:Horde:false"]={"routed",338.19131542289,41,80,6124,true},
["121:Horde:true"]={"routed",338.19131542289,41,80,-1,true},
["122:Horde:false"]={"routed",338.19131542289,41,80,6124,true},
["122:Horde:true"]={"routed",338.19131542289,41,80,-1,true},
["123:Horde:false"]={"routed",306.35051940299,39,72,6124,true},
["123:Horde:true"]={"routed",306.35051940299,39,72,-1,true},
["124:Horde:false"]={"routed",306.35051940299,41,72,6124,true},
["124:Horde:true"]={"routed",306.35051940299,41,72,-1,true},
["125:Horde:false"]={"routed",282.80136915423,39,52,6124,true},
["125:Horde:true"]={"routed",282.80136915423,39,52,-1,true},
["126:Horde:false"]={"routed",282.80136915423,39,52,6124,true},
["126:Horde:true"]={"routed",282.80136915423,39,52,-1,true},
["127:Horde:false"]={"routed",293.72734726368,41,68,6124,true},
["127:Horde:true"]={"routed",293.72734726368,41,68,-1,true},
["128:Horde:false"]={"routed",293.72734726368,39,68,6124,true},
["128:Horde:true"]={"routed",293.72734726368,39,68,-1,true},
["129:Horde:false"]={"routed",293.49306268657,41,58,6124,true},
["129:Horde:true"]={"routed",293.49306268657,41,58,-1,true},
["130:Horde:false"]={"routed",293.49306268657,41,58,6124,true},
["130:Horde:true"]={"routed",293.49306268657,41,58,-1,true},
["131:Horde:false"]={"routed",288.26435820896,39,60,6124,true},
["131:Horde:true"]={"routed",288.26435820896,39,60,-1,true},
["132:Horde:false"]={"routed",288.26435820896,39,60,6124,true},
["132:Horde:true"]={"routed",288.26435820896,39,60,-1,true},
["133:Horde:false"]={"routed",291.5615840796,39,60,6124,true},
["133:Horde:true"]={"routed",291.5615840796,39,60,-1,true},
["134:Horde:false"]={"routed",291.5615840796,39,60,6124,true},
["134:Horde:true"]={"routed",291.5615840796,39,60,-1,true},
["135:Horde:false"]={"routed",253.69206766169,39,48,6124,true},
["135:Horde:true"]={"routed",253.69206766169,39,48,-1,true},
["136:Horde:false"]={"routed",250.39484179104,39,48,6124,true},
["136:Horde:true"]={"routed",250.39484179104,39,48,-1,true},
["137:Horde:false"]={"routed",259.7207880597,39,52,6124,true},
["137:Horde:true"]={"routed",259.7207880597,39,52,-1,true},
["138:Horde:false"]={"routed",259.7207880597,39,52,6124,true},
["138:Horde:true"]={"routed",259.7207880597,39,52,-1,true},
["139:Horde:false"]={"routed",259.15505671642,39,56,6124,true},
["139:Horde:true"]={"routed",259.15505671642,39,56,-1,true},
["140:Horde:false"]={"routed",259.15505671642,39,56,6124,true},
["140:Horde:true"]={"routed",259.15505671642,39,56,-1,true}}
local changed={[30]=true,[35]=true,[103]=true,[105]=true}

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
 local trace={}; for _,v in ipairs(p and p.waypoints or {})do trace[#trace+1]=table.concat({v.map,v.x,v.y},",") end; return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit,table.concat(trace,";")
end
local function guarded(q,srcX,srcY,targetX,targetY)
 local before={sample()}
 local j,found
 for k,l in ipairs(q.legs) do local a,b=l[1],l[2]
  if l.forwardOnly and not l.pinOnly and not l.questOnly and a[4]==srcX and a[5]==srcY and b[4]==targetX and b[5]==targetY then j=k;found=table.remove(q.legs,k);break end
 end
 assert(found,"exact coastal guard record missing")
 local prior={sample()}
 table.insert(q.legs,j,found)
 for i,a in ipairs(before) do assert(a==prior[i],"invalid signed-cell condition changed runtime output") end
end
for _,s in ipairs({"Alliance","Horde"}) do side=s
 for _,row in ipairs(examples) do
  local i,priorIndex,activeIndex,targetZ,units
  i,id,priorIndex,activeIndex,m,x,y,z,tx,ty,targetZ,units=unpack(row);tm=m;mapShown=m;local chartMap=m
  for _,pin in ipairs({false,true}) do
   pinned=pin; native=not pin; objective={}
   for j,unit in ipairs(units) do objective[j]={type=unit[4]==1 and "monster" or "item",creatureID=unit[4]==1 and unit[1] or nil,itemID=unit[4]==0 and unit[1] or nil,objectiveID=unit[2],numRequired=unit[3],numFulfilled=j==activeIndex and 1 or unit[3],finished=j~=activeIndex,text="Monsters slain"} end
   assert(priorIndex==activeIndex and not objective[activeIndex].finished)
   local key=i..":"..s..":"..tostring(pin)
   local E=assert(expected[key])
   local st,Y,M,W,nav,hit=sample()
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Shendralas/Darkshore objective changed: "..key)
   if changed[i] and pin and s=="Alliance" then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[chartMap])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and (chartMap==2652 and 1443 or 1440) or chartMap;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guarded(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=chartMap;ty=targetY;side=s
    x,y,z,tx,ty=targetX,targetY,targetZ,srcX,srcY; guarded(q,srcX,srcY,targetX,targetY); x,y,z,tx,ty=srcX,srcY,srcZ,targetX,targetY
    pinned=false;native=false;ready=true; for _,o in ipairs(objective)do o.finished=true end; assert(AT.IsQuestTurnInNavigation(id)); guarded(q,srcX,srcY,targetX,targetY); pinned=true;ready=false
    local old=AT.NQTDB.FactionSettlementHazards; local check={[1]={},[0]=old[0]}; for _,v in ipairs(old[1]) do table.insert(check[1],v) end; table.insert(check[1],{s=="Horde" and 1 or 2,x-2,y-2,x+2,y+2}); AT.NQTDB.FactionSettlementHazards=check; local guardedStatus,d,a,b=sample(); assert(a==0 and b==0 and d==0 and guardedStatus~="routed","exact signed path ignored an opposing-faction guard"); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("Shendralas/Darkshore objective hops: four independently surveyed Alliance directions; 244 other outputs unchanged")
