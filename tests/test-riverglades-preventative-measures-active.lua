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

local examples={{49,94925,1,1,2548,-8258.3,-4696.6,22.85886573791504,-8222.6,-4816.3,34.374874114990234,{{266888,469337,8,0}}},{50,94925,1,1,2548,-8222.6,-4816.3,34.374874114990234,-8258.3,-4696.6,22.85886573791504,{{266888,469337,8,0}}},{51,94925,1,1,2548,-8294.9,-4721.3,23.3482608795166,-8173.3,-4707.7,27.564451217651367,{{266888,469337,8,0}}},{52,94925,1,1,2548,-8173.3,-4707.7,27.564451217651367,-8294.9,-4721.3,23.3482608795166,{{266888,469337,8,0}}},{55,94925,1,1,2548,-8294.9,-4721.3,23.3482608795166,-8222.6,-4816.3,34.374874114990234,{{266888,469337,8,0}}},{56,94925,1,1,2548,-8222.6,-4816.3,34.374874114990234,-8294.9,-4721.3,23.3482608795166,{{266888,469337,8,0}}},{57,94925,1,1,2548,-8222.6,-4816.3,34.374874114990234,-8173.3,-4707.7,27.564451217651367,{{266888,469337,8,0}}},{58,94925,1,1,2548,-8173.3,-4707.7,27.564451217651367,-8222.6,-4816.3,34.374874114990234,{{266888,469337,8,0}}},{59,94925,1,1,2548,-8294.9,-4721.3,23.3482608795166,-8209,-4784.8,46.49955368041992,{{266888,469337,8,0}}},{60,94925,1,1,2548,-8209,-4784.8,46.49955368041992,-8294.9,-4721.3,23.3482608795166,{{266888,469337,8,0}}},{61,94925,1,1,2548,-8266.6,-4748.1,26.96244239807129,-8173.3,-4707.7,27.564451217651367,{{266888,469337,8,0}}},{62,94925,1,1,2548,-8173.3,-4707.7,27.564451217651367,-8266.6,-4748.1,26.96244239807129,{{266888,469337,8,0}}},{63,94925,1,1,2548,-8258.3,-4696.6,22.85886573791504,-8209,-4784.8,46.49955368041992,{{266888,469337,8,0}}},{64,94925,1,1,2548,-8209,-4784.8,46.49955368041992,-8258.3,-4696.6,22.85886573791504,{{266888,469337,8,0}}},{69,95064,1,1,2548,-7628,-4836.5,13.834978103637695,-7612.6,-4969.4,18.34425926208496,{{256749,473740,12,1}}},{70,95064,1,1,2548,-7612.6,-4969.4,18.34425926208496,-7628,-4836.5,13.834978103637695,{{256749,473740,12,1}}},{71,95064,1,1,2548,-7612.6,-4969.4,18.34425926208496,-7585.3,-4838.6,18.790510177612305,{{256749,473740,12,1}}},{72,95064,1,1,2548,-7585.3,-4838.6,18.790510177612305,-7612.6,-4969.4,18.34425926208496,{{256749,473740,12,1}}},{77,95064,1,1,2548,-7612.6,-4969.4,18.34425926208496,-7597.3,-4870.9,20.07806396484375,{{256749,473740,12,1}}},{78,95064,1,1,2548,-7597.3,-4870.9,20.07806396484375,-7612.6,-4969.4,18.34425926208496,{{256749,473740,12,1}}},{79,95064,1,1,2548,-7649.3,-4914.8,17.45134735107422,-7585.3,-4838.6,18.790510177612305,{{256749,473740,12,1}}},{80,95064,1,1,2548,-7585.3,-4838.6,18.790510177612305,-7649.3,-4914.8,17.45134735107422,{{256749,473740,12,1}}},{83,95288,1,1,2548,-7740.4,-6083.5,2.89422607421875,-7603.8,-6134.7,2.252584457397461,{{268796,470232,8,0}}},{84,95288,1,1,2548,-7603.8,-6134.7,2.252584457397461,-7740.4,-6083.5,2.89422607421875,{{268796,470232,8,0}}},{85,95288,1,1,2548,-7722,-6128.2,1.3735637664794922,-7603.8,-6134.7,2.252584457397461,{{268796,470232,8,0}}},{86,95288,1,1,2548,-7603.8,-6134.7,2.252584457397461,-7722,-6128.2,1.3735637664794922,{{268796,470232,8,0}}},{87,95288,1,1,2548,-7703.6,-6106.7,1.566805362701416,-7603.8,-6134.7,2.252584457397461,{{268796,470232,8,0}}},{88,95288,1,1,2548,-7603.8,-6134.7,2.252584457397461,-7703.6,-6106.7,1.566805362701416,{{268796,470232,8,0}}}}

-- Official 71139 observation pairs: player objective-credit poses, not claimed creature spawns.
local expected={["49:Alliance:false"]={"routed",140.55208756219,33,32,94925,true},
["49:Alliance:true"]={"routed",140.55208756219,33,32,-1,true},
["50:Alliance:false"]={"routed",140.55208756219,32,32,94925,true},
["50:Alliance:true"]={"routed",140.55208756219,32,32,-1,true},
["51:Alliance:false"]={"routed",133.9576358209,33,32,94925,true},
["51:Alliance:true"]={"routed",133.9576358209,33,32,-1,true},
["52:Alliance:false"]={"routed",133.9576358209,33,32,94925,true},
["52:Alliance:true"]={"routed",133.9576358209,33,32,-1,true},
["55:Alliance:false"]={"routed",133.1576199005,27,26,94925,true},
["55:Alliance:true"]={"routed",133.1576199005,27,26,-1,true},
["56:Alliance:false"]={"routed",133.1576199005,26,26,94925,true},
["56:Alliance:true"]={"routed",133.1576199005,26,26,-1,true},
["57:Alliance:false"]={"routed",131.22614129353,29,28,94925,true},
["57:Alliance:true"]={"routed",131.22614129353,29,28,-1,true},
["58:Alliance:false"]={"routed",131.22614129353,29,28,94925,true},
["58:Alliance:true"]={"routed",131.22614129353,29,28,-1,true},
["59:Alliance:false"]={"routed",141.11781890547,29,28,94925,true},
["59:Alliance:true"]={"routed",141.11781890547,29,28,-1,true},
["60:Alliance:false"]={"routed",141.11781890547,29,28,94925,true},
["60:Alliance:true"]={"routed",141.11781890547,29,28,-1,true},
["61:Alliance:false"]={"routed",112.00851741294,24,24,94925,true},
["61:Alliance:true"]={"routed",112.00851741294,24,24,-1,true},
["62:Alliance:false"]={"routed",112.00851741294,25,24,94925,true},
["62:Alliance:true"]={"routed",112.00851741294,25,24,-1,true},
["63:Alliance:false"]={"routed",148.51228656716,35,34,94925,true},
["63:Alliance:true"]={"routed",148.51228656716,35,34,-1,true},
["64:Alliance:false"]={"routed",148.51228656716,35,34,94925,true},
["64:Alliance:true"]={"routed",148.51228656716,35,34,-1,true},
["69:Alliance:false"]={"routed",141.74597850715,20,20,95064,true},
["69:Alliance:true"]={"routed",141.74597850715,20,20,-1,true},
["70:Alliance:false"]={"arrival",0,0,0,95064,false},
["70:Alliance:true"]={"routed",130.66040995025,33,32,-1,true},
["71:Alliance:false"]={"routed",148.51228656716,35,34,95064,true},
["71:Alliance:true"]={"routed",148.51228656716,35,34,-1,true},
["72:Alliance:false"]={"routed",148.51228656716,35,34,95064,true},
["72:Alliance:true"]={"routed",148.51228656716,35,34,-1,true},
["77:Alliance:false"]={"routed",110.07703880597,27,26,95064,true},
["77:Alliance:true"]={"routed",110.07703880597,27,26,-1,true},
["78:Alliance:false"]={"routed",110.07703880597,27,26,95064,true},
["78:Alliance:true"]={"routed",110.07703880597,27,26,-1,true},
["79:Alliance:false"]={"routed",105.97979701493,21,20,95064,true},
["79:Alliance:true"]={"routed",105.97979701493,21,20,-1,true},
["80:Alliance:false"]={"routed",105.97979701493,21,20,95064,true},
["80:Alliance:true"]={"routed",105.97979701493,21,20,-1,true},
["83:Alliance:false"]={"routed",155.10673830846,35,34,95288,true},
["83:Alliance:true"]={"routed",155.10673830846,35,34,-1,true},
["84:Alliance:false"]={"routed",155.10673830846,35,34,95288,true},
["84:Alliance:true"]={"routed",155.10673830846,35,34,-1,true},
["85:Alliance:false"]={"routed",122.70021094527,31,30,95288,true},
["85:Alliance:true"]={"routed",122.70021094527,31,30,-1,true},
["86:Alliance:false"]={"routed",122.70021094527,31,30,95288,true},
["86:Alliance:true"]={"routed",122.70021094527,31,30,-1,true},
["87:Alliance:false"]={"routed",105.41406567164,25,24,95288,true},
["87:Alliance:true"]={"routed",105.41406567164,25,24,-1,true},
["88:Alliance:false"]={"routed",105.41406567164,25,24,95288,true},
["88:Alliance:true"]={"routed",105.41406567164,25,24,-1,true},
["49:Horde:false"]={"routed",140.55208756219,33,32,94925,true},
["49:Horde:true"]={"routed",140.55208756219,33,32,-1,true},
["50:Horde:false"]={"routed",140.55208756219,32,32,94925,true},
["50:Horde:true"]={"routed",140.55208756219,32,32,-1,true},
["51:Horde:false"]={"routed",133.9576358209,33,32,94925,true},
["51:Horde:true"]={"routed",133.9576358209,33,32,-1,true},
["52:Horde:false"]={"routed",133.9576358209,33,32,94925,true},
["52:Horde:true"]={"routed",133.9576358209,33,32,-1,true},
["55:Horde:false"]={"routed",133.1576199005,27,26,94925,true},
["55:Horde:true"]={"routed",133.1576199005,27,26,-1,true},
["56:Horde:false"]={"routed",133.1576199005,26,26,94925,true},
["56:Horde:true"]={"routed",133.1576199005,26,26,-1,true},
["57:Horde:false"]={"routed",131.22614129353,29,28,94925,true},
["57:Horde:true"]={"routed",131.22614129353,29,28,-1,true},
["58:Horde:false"]={"routed",131.22614129353,29,28,94925,true},
["58:Horde:true"]={"routed",131.22614129353,29,28,-1,true},
["59:Horde:false"]={"routed",141.11781890547,29,28,94925,true},
["59:Horde:true"]={"routed",141.11781890547,29,28,-1,true},
["60:Horde:false"]={"routed",141.11781890547,29,28,94925,true},
["60:Horde:true"]={"routed",141.11781890547,29,28,-1,true},
["61:Horde:false"]={"routed",112.00851741294,24,24,94925,true},
["61:Horde:true"]={"routed",112.00851741294,24,24,-1,true},
["62:Horde:false"]={"routed",112.00851741294,25,24,94925,true},
["62:Horde:true"]={"routed",112.00851741294,25,24,-1,true},
["63:Horde:false"]={"routed",148.51228656716,35,34,94925,true},
["63:Horde:true"]={"routed",148.51228656716,35,34,-1,true},
["64:Horde:false"]={"routed",148.51228656716,35,34,94925,true},
["64:Horde:true"]={"routed",148.51228656716,35,34,-1,true},
["69:Horde:false"]={"provider_missing",0,0,0,95064,false},
["69:Horde:true"]={"provider_missing",0,0,0,-1,false},
["70:Horde:false"]={"arrival",0,0,0,95064,false},
["70:Horde:true"]={"routed",130.66040995025,33,32,-1,true},
["71:Horde:false"]={"routed",148.51228656716,35,34,95064,true},
["71:Horde:true"]={"routed",148.51228656716,35,34,-1,true},
["72:Horde:false"]={"routed",148.51228656716,35,34,95064,true},
["72:Horde:true"]={"routed",148.51228656716,35,34,-1,true},
["77:Horde:false"]={"routed",110.07703880597,27,26,95064,true},
["77:Horde:true"]={"routed",110.07703880597,27,26,-1,true},
["78:Horde:false"]={"routed",110.07703880597,27,26,95064,true},
["78:Horde:true"]={"routed",110.07703880597,27,26,-1,true},
["79:Horde:false"]={"routed",105.97979701493,21,20,95064,true},
["79:Horde:true"]={"routed",105.97979701493,21,20,-1,true},
["80:Horde:false"]={"routed",105.97979701493,21,20,95064,true},
["80:Horde:true"]={"routed",105.97979701493,21,20,-1,true},
["83:Horde:false"]={"routed",155.10673830846,35,34,95288,true},
["83:Horde:true"]={"routed",155.10673830846,35,34,-1,true},
["84:Horde:false"]={"routed",155.10673830846,35,34,95288,true},
["84:Horde:true"]={"routed",155.10673830846,35,34,-1,true},
["85:Horde:false"]={"routed",122.70021094527,31,30,95288,true},
["85:Horde:true"]={"routed",122.70021094527,31,30,-1,true},
["86:Horde:false"]={"routed",122.70021094527,31,30,95288,true},
["86:Horde:true"]={"routed",122.70021094527,31,30,-1,true},
["87:Horde:false"]={"routed",105.41406567164,25,24,95288,true},
["87:Horde:true"]={"routed",105.41406567164,25,24,-1,true},
["88:Horde:false"]={"routed",105.41406567164,25,24,95288,true},
["88:Horde:true"]={"routed",105.41406567164,25,24,-1,true}}
local changed={[69]=true}

m,tm,mapShown,world=2548,2548,2548,0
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
 assert(found,"exact Riverglades Preventative Measures guard record missing")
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
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Riverglades Preventative Measures objective changed: "..key)
   if changed[i] and pin and s=="Alliance" then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[chartMap])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 2482 or chartMap;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guarded(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=chartMap;ty=targetY;side=s
    x,y,z,tx,ty=targetX,targetY,targetZ,srcX,srcY; guarded(q,srcX,srcY,targetX,targetY); x,y,z,tx,ty=srcX,srcY,srcZ,targetX,targetY
    pinned=false;native=false;ready=true; for _,o in ipairs(objective)do o.finished=true end; assert(AT.IsQuestTurnInNavigation(id)); guarded(q,srcX,srcY,targetX,targetY); pinned=true;ready=false
    local old=AT.NQTDB.FactionSettlementHazards; local check={[0]={},[1]=old[1]}; for _,v in ipairs(old[0]) do table.insert(check[0],v) end; table.insert(check[0],{s=="Horde" and 1 or 2,x-2,y-2,x+2,y+2}); AT.NQTDB.FactionSettlementHazards=check; local guardedStatus,d,a,b=sample(); assert(a==0 and b==0 and d==0 and guardedStatus~="routed","exact signed path ignored an opposing-faction guard"); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("Riverglades Preventative Measures objective hops: one independently surveyed Alliance direction; 110 other outputs unchanged")
