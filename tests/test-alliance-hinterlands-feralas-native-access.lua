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
 GetQuestsOnMap=function()return {}end,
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


local cases={{3,0,1425,221.5,-2602.8,160.1708221435547,1425,169.2,-2714.5},{4,0,1425,169.2,-2714.5,117.09697723388672,1425,221.5,-2602.8},{5,0,1425,221.5,-2602.8,160.1708221435547,1425,77.4,-2642.3},{6,0,1425,77.4,-2642.3,112.38553619384766,1425,221.5,-2602.8},{13,0,1425,221.5,-2602.8,160.1708221435547,1425,352.2,-2715.3},{14,0,1425,352.2,-2715.3,117.40624237060547,1425,221.5,-2602.8},{17,0,1425,221.5,-2602.8,160.1708221435547,1425,360.6,-2731.9},{18,0,1425,360.6,-2731.9,122.33129119873047,1425,221.5,-2602.8},{19,0,1425,221.5,-2602.8,160.1708221435547,1425,160,-2783.3},{20,0,1425,160,-2783.3,111.8182601928711,1425,221.5,-2602.8},{21,0,1425,221.5,-2602.8,160.1708221435547,1425,174.1,-2820.7},{22,0,1425,174.1,-2820.7,110.46149444580078,1425,221.5,-2602.8},{23,0,1425,221.5,-2602.8,160.1708221435547,1425,349.4,-2791.2},{24,0,1425,349.4,-2791.2,120.34625244140625,1425,221.5,-2602.8},{25,0,1425,221.5,-2602.8,160.1708221435547,1425,286.6,-2826.2},{26,0,1425,286.6,-2826.2,113.7345199584961,1425,221.5,-2602.8},{27,0,1425,221.5,-2602.8,160.1708221435547,1425,317.1,-2822.9},{28,0,1425,317.1,-2822.9,118.87828063964844,1425,221.5,-2602.8},{29,0,1425,221.5,-2602.8,160.1708221435547,1425,190.5,-2841.1},{30,0,1425,190.5,-2841.1,107.35977172851562,1425,221.5,-2602.8},{33,0,1425,221.5,-2602.8,160.1708221435547,1425,91.6,-2859.6},{34,0,1425,91.6,-2859.6,113.75376892089844,1425,221.5,-2602.8},{35,0,1425,221.5,-2602.8,160.1708221435547,1425,377.9,-2849.6},{36,0,1425,377.9,-2849.6,119.90251159667969,1425,221.5,-2602.8},{37,0,1425,221.5,-2602.8,160.1708221435547,1425,54.2,-2862.2},{38,0,1425,54.2,-2862.2,110.09825897216797,1425,221.5,-2602.8},{39,0,1425,221.5,-2602.8,160.1708221435547,1425,354.5,-2883.5},{40,0,1425,354.5,-2883.5,118.15477752685547,1425,221.5,-2602.8},{41,0,1425,221.5,-2602.8,160.1708221435547,1425,199.4,-2923.7},{42,0,1425,199.4,-2923.7,111.45264434814453,1425,221.5,-2602.8},{51,1,1444,-4487.3,-768,-36.120147705078125,1444,-4311.4,-17.3},{52,1,1444,-4311.4,-17.3,60.47330093383789,1444,-4487.3,-768},{53,1,1444,-4520.4,-772.1,-40.283363342285156,1444,-4311.4,-17.3},{54,1,1444,-4311.4,-17.3,60.47330093383789,1444,-4520.4,-772.1},{55,1,1444,-4491.4,-782.6,-40.901859283447266,1444,-4311.4,-17.3}}


local expected={["3:Alliance:1425"]={"routed",729.87979808286,54,142,true},
["3:Alliance:1415"]={"routed",729.87979808286,54,142,true},
["4:Alliance:1425"]={"routed",708.55487363184,41,154,true},
["4:Alliance:1415"]={"routed",708.55487363184,41,154,true},
["5:Alliance:1425"]={"routed",635.60080245288,50,126,true},
["5:Alliance:1415"]={"routed",635.60080245288,50,126,true},
["6:Alliance:1425"]={"routed",615.7639800995,39,134,true},
["6:Alliance:1415"]={"routed",615.7639800995,39,134,true},
["13:Alliance:1425"]={"routed",1083.2978742725,40,188,true},
["13:Alliance:1415"]={"routed",1083.2978742725,40,188,true},
["14:Alliance:1425"]={"routed",1083.2978596278,62,226,true},
["14:Alliance:1415"]={"routed",1083.2978596278,62,226,true},
["17:Alliance:1425"]={"routed",1071.2664055323,48,200,true},
["17:Alliance:1415"]={"routed",1071.2664055323,48,200,true},
["18:Alliance:1425"]={"routed",1071.2663850298,58,214,true},
["18:Alliance:1415"]={"routed",1071.2663850298,58,214,true},
["19:Alliance:1425"]={"routed",791.93434350657,58,166,true},
["19:Alliance:1415"]={"routed",791.93434350657,58,166,true},
["20:Alliance:1425"]={"routed",768.939239801,39,170,true},
["20:Alliance:1415"]={"routed",768.939239801,39,170,true},
["21:Alliance:1425"]={"routed",835.20793968612,54,162,true},
["21:Alliance:1415"]={"routed",835.20793968612,54,162,true},
["22:Alliance:1425"]={"routed",812.03746069652,39,180,true},
["22:Alliance:1415"]={"routed",812.03746069652,39,180,true},
["23:Alliance:1425"]={"routed",1006.3165964637,44,186,true},
["23:Alliance:1415"]={"routed",1006.3165964637,44,186,true},
["24:Alliance:1425"]={"routed",1006.3165964637,56,202,true},
["24:Alliance:1415"]={"routed",1006.3165964637,56,202,true},
["25:Alliance:1425"]={"routed",924.97277807268,40,156,true},
["25:Alliance:1415"]={"routed",924.97277807268,40,156,true},
["26:Alliance:1425"]={"routed",902.09685970149,41,196,true},
["26:Alliance:1415"]={"routed",902.09685970149,41,196,true},
["27:Alliance:1425"]={"routed",958.92813758597,40,156,true},
["27:Alliance:1415"]={"routed",958.92813758597,40,156,true},
["28:Alliance:1425"]={"routed",922.68023084577,39,202,true},
["28:Alliance:1415"]={"routed",922.68023084577,39,202,true},
["29:Alliance:1425"]={"routed",862.51669678699,54,162,true},
["29:Alliance:1415"]={"routed",862.51669678699,54,162,true},
["30:Alliance:1425"]={"routed",834.55231044776,39,184,true},
["30:Alliance:1415"]={"routed",834.55231044776,39,184,true},
["33:Alliance:1425"]={"routed",847.25835575619,50,136,true},
["33:Alliance:1415"]={"routed",847.25835575619,50,136,true},
["34:Alliance:1425"]={"routed",832.05510049751,38,190,true},
["34:Alliance:1415"]={"routed",832.05510049751,38,190,true},
["35:Alliance:1425"]={"routed",1023.1475780217,40,164,true},
["35:Alliance:1415"]={"routed",1023.1475780217,40,164,true},
["36:Alliance:1425"]={"routed",1023.1475692348,24,184,true},
["36:Alliance:1415"]={"routed",1023.1475692348,24,184,true},
["37:Alliance:1425"]={"routed",864.26284046893,58,154,true},
["37:Alliance:1415"]={"routed",864.26284046893,58,154,true},
["38:Alliance:1425"]={"routed",848.54122985075,39,190,true},
["38:Alliance:1415"]={"routed",848.54122985075,39,190,true},
["39:Alliance:1425"]={"routed",1015.3467706917,40,166,true},
["39:Alliance:1415"]={"routed",1015.3467706917,40,166,true},
["40:Alliance:1425"]={"routed",988.85903283582,39,212,true},
["40:Alliance:1415"]={"routed",988.85903283582,39,212,true},
["41:Alliance:1425"]={"routed",949.3223123874,50,198,true},
["41:Alliance:1415"]={"routed",949.3223123874,50,198,true},
["42:Alliance:1425"]={"routed",949.32230360058,14,138,true},
["42:Alliance:1415"]={"routed",949.32230360058,14,138,true},
["51:Alliance:1444"]={"routed",896.52329766763,22,106,true},
["51:Alliance:1414"]={"routed",896.52329766763,22,106,true},
["52:Alliance:1444"]={"routed",865.02735920398,39,190,true},
["52:Alliance:1414"]={"routed",865.02735920398,39,190,true},
["53:Alliance:1444"]={"routed",894.13666069652,41,194,true},
["53:Alliance:1414"]={"routed",894.13666069652,41,194,true},
["54:Alliance:1444"]={"routed",894.13666069652,39,194,true},
["54:Alliance:1414"]={"routed",894.13666069652,39,194,true},
["55:Alliance:1444"]={"provider_missing",0,0,0,false},
["55:Alliance:1414"]={"provider_missing",0,0,0,false},
["3:Horde:1425"]={"provider_missing",0,0,0,false},
["3:Horde:1415"]={"provider_missing",0,0,0,false},
["4:Horde:1425"]={"routed",708.55487363184,41,154,true},
["4:Horde:1415"]={"routed",708.55487363184,41,154,true},
["5:Horde:1425"]={"provider_missing",0,0,0,false},
["5:Horde:1415"]={"provider_missing",0,0,0,false},
["6:Horde:1425"]={"routed",615.7639800995,39,134,true},
["6:Horde:1415"]={"routed",615.7639800995,39,134,true},
["13:Horde:1425"]={"provider_missing",0,0,0,false},
["13:Horde:1415"]={"provider_missing",0,0,0,false},
["14:Horde:1425"]={"provider_missing",0,0,0,false},
["14:Horde:1415"]={"provider_missing",0,0,0,false},
["17:Horde:1425"]={"provider_missing",0,0,0,false},
["17:Horde:1415"]={"provider_missing",0,0,0,false},
["18:Horde:1425"]={"provider_missing",0,0,0,false},
["18:Horde:1415"]={"provider_missing",0,0,0,false},
["19:Horde:1425"]={"provider_missing",0,0,0,false},
["19:Horde:1415"]={"provider_missing",0,0,0,false},
["20:Horde:1425"]={"routed",768.939239801,39,170,true},
["20:Horde:1415"]={"routed",768.939239801,39,170,true},
["21:Horde:1425"]={"provider_missing",0,0,0,false},
["21:Horde:1415"]={"provider_missing",0,0,0,false},
["22:Horde:1425"]={"routed",812.03746069652,39,180,true},
["22:Horde:1415"]={"routed",812.03746069652,39,180,true},
["23:Horde:1425"]={"provider_missing",0,0,0,false},
["23:Horde:1415"]={"provider_missing",0,0,0,false},
["24:Horde:1425"]={"provider_missing",0,0,0,false},
["24:Horde:1415"]={"provider_missing",0,0,0,false},
["25:Horde:1425"]={"provider_missing",0,0,0,false},
["25:Horde:1415"]={"provider_missing",0,0,0,false},
["26:Horde:1425"]={"routed",902.09685970149,41,196,true},
["26:Horde:1415"]={"routed",902.09685970149,41,196,true},
["27:Horde:1425"]={"provider_missing",0,0,0,false},
["27:Horde:1415"]={"provider_missing",0,0,0,false},
["28:Horde:1425"]={"routed",922.68023084577,39,202,true},
["28:Horde:1415"]={"routed",922.68023084577,39,202,true},
["29:Horde:1425"]={"provider_missing",0,0,0,false},
["29:Horde:1415"]={"provider_missing",0,0,0,false},
["30:Horde:1425"]={"routed",834.55231044776,39,184,true},
["30:Horde:1415"]={"routed",834.55231044776,39,184,true},
["33:Horde:1425"]={"provider_missing",0,0,0,false},
["33:Horde:1415"]={"provider_missing",0,0,0,false},
["34:Horde:1425"]={"routed",832.05510049751,38,190,true},
["34:Horde:1415"]={"routed",832.05510049751,38,190,true},
["35:Horde:1425"]={"provider_missing",0,0,0,false},
["35:Horde:1415"]={"provider_missing",0,0,0,false},
["36:Horde:1425"]={"provider_missing",0,0,0,false},
["36:Horde:1415"]={"provider_missing",0,0,0,false},
["37:Horde:1425"]={"provider_missing",0,0,0,false},
["37:Horde:1415"]={"provider_missing",0,0,0,false},
["38:Horde:1425"]={"routed",848.54122985075,39,190,true},
["38:Horde:1415"]={"routed",848.54122985075,39,190,true},
["39:Horde:1425"]={"provider_missing",0,0,0,false},
["39:Horde:1415"]={"provider_missing",0,0,0,false},
["40:Horde:1425"]={"routed",988.85903283582,39,212,true},
["40:Horde:1415"]={"routed",988.85903283582,39,212,true},
["41:Horde:1425"]={"provider_missing",0,0,0,false},
["41:Horde:1415"]={"provider_missing",0,0,0,false},
["42:Horde:1425"]={"provider_missing",0,0,0,false},
["42:Horde:1415"]={"provider_missing",0,0,0,false},
["51:Horde:1444"]={"provider_missing",0,0,0,false},
["51:Horde:1414"]={"provider_missing",0,0,0,false},
["52:Horde:1444"]={"routed",865.02735920398,39,190,true},
["52:Horde:1414"]={"routed",865.02735920398,39,190,true},
["53:Horde:1444"]={"routed",894.13666069652,41,194,true},
["53:Horde:1414"]={"routed",894.13666069652,41,194,true},
["54:Horde:1444"]={"routed",894.13666069652,39,194,true},
["54:Horde:1414"]={"routed",894.13666069652,39,194,true},
["55:Horde:1444"]={"provider_missing",0,0,0,false},
["55:Horde:1414"]={"provider_missing",0,0,0,false}}
local changed={[3]={117.09697723388672,7841},[5]={112.38553619384766,3128},[13]={117.40624237060547,7841},[14]={160.1708221435547,7841},[17]={122.33129119873047,7841},[18]={160.1708221435547,7841},[19]={111.8182601928711,7841},[21]={110.46149444580078,7841},[23]={120.34625244140625,7841},[24]={160.1708221435547,7841},[25]={113.7345199584961,7841},[27]={118.87828063964844,7841},[29]={107.35977172851562,7841},[33]={113.75376892089844,7841},[35]={119.90251159667969,7841},[36]={160.1708221435547,7841},[37]={110.09825897216797,7841},[39]={118.15477752685547,7841},[41]={111.45264434814453,3128},[42]={160.1708221435547,3128},[51]={60.47330093383789,3128}}
id,world=0,0
local pin=true
C_Map.HasUserWaypoint=function()return pin end
C_Map.GetUserWaypoint=function()if pin then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function sample()
 AT.CancelQuestWalking();t=t+40;update(); local M,W=painted()
 local p=AT.snapshot and AT.snapshot.path
 local dst=AT.snapshot and AT.snapshot.selected
 local nx,ny=norm(tm,tx,ty)
 local hit=dst and dst.map==tm and nx and math.abs(dst.x-nx)<1e-7 and math.abs(dst.y-ny)<1e-7
 local trace={}
 for _,v in ipairs(p and p.waypoints or {}) do trace[#trace+1]=table.concat({v.map,v.x,v.y},',') end
 return AT.worldStatus,p and p.yards or 0,M,W,not not hit,table.concat(trace,';')
end
local function unaffected(q,sx,sy,dx,dy)
 local cur={sample()}
 local j,r
 for k,l in ipairs(q.legs) do
  local a,b=l[1],l[2]
  if l.forwardOnly and l.pinOnly and not l.questOnly and a[4]==sx and a[5]==sy and b[4]==dx and b[5]==dy then j=k;r=table.remove(q.legs,k);break end
 end
 assert(r,"scoped Alliance-only runtime record disappeared")
 local prior={sample()}
 table.insert(q.legs,j,r)
 for i,v in ipairs(cur)do assert(v==prior[i],"pin-only scope changed an unrelated route") end
end
for _,s in ipairs({"Alliance","Horde"})do
 side=s
 for _,row in ipairs(cases)do
  local i; i,world,m,x,y,z,tm,tx,ty=unpack(row)
  for _,region in ipairs({m,tm~=m and tm or (world==0 and 1415 or 1414)})do
   mapShown=region
   assert(AT.GetWalkingNavigationID()==-1)
   local S,D,M,W,goal=sample()
   local k=i..":"..s..":"..region
   local E=assert(expected[k])
   assert(S==E[1] and math.abs(D-E[2])<.01 and M==E[3] and W==E[4] and goal==E[5],"Alliance native outdoor route changed: "..k)
   if changed[i] and s=="Alliance" and region==m then
    local db=AT.NQTDB;local q=assert(db.NativeSurveyLegs[m]);assert(q.side==1)
    local orig,dst,sx,sy,sz,px,py=m,tm,x,y,z,tx,ty
    for j=1,7 do
     clientBuild=j==1 and "71140" or "71139"; indoors=j==2;instance=j==3
     z=sz+(j==4 and 25 or 0);side=j==5 and "Unknown" or s
     m=j==6 and (world==0 and 1415 or 1414) or orig; ty=py+(j==7 and .4 or 0)
     unaffected(q,sx,sy,px,py)
    end
    clientBuild="71139";indoors=false;instance=false;m=orig;ty=py;z=sz;side=s
    x,y,z,tx,ty=px,py,changed[i][1],sx,sy;m,tm=dst,orig
    unaffected(q,sx,sy,px,py) -- reverse remains under its own independent signature
    x,y,z,tx,ty=sx,sy,sz,px,py;m,tm=orig,dst
    pin=false; id=changed[i][2];native=true;objective={{type="monster",numRequired=10,finished=false}}
    assert(AT.GetWalkingNavigationID()==id)
    unaffected(q,sx,sy,px,py) -- even a same-coordinate supertracked request cannot use this native-only route
    pin=true;id=0;native=false
    local old=db.FactionSettlementHazards; local check={[0]=old[0],[1]=old[1]};check[world]={}
    for _,v in ipairs(old[world]) do table.insert(check[world],v) end;table.insert(check[world],{2,x-2,y-2,x+2,y+2});db.FactionSettlementHazards=check
    local blocked,yards,mini,wm=sample()
    assert(blocked~="routed" and yards==0 and mini==0 and wm==0,"native-only path ignored an actual opposing guard rectangle")
    db.FactionSettlementHazards=old
   end
  end
 end
end
print("Alliance outdoor access: 21 native-only signed directions, 98 unchanged map-view outputs, 210 scope checks with no route/quest cross-bleed")
