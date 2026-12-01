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

local examples={{1,7829,1,1,1425,15.8,-4062.8,127.06658935546875,449.5,-3607.6,119.54672241210938,{{2929,384309,20,1}}},{2,7829,1,1,1425,449.5,-3607.6,119.54672241210938,15.8,-4062.8,127.06658935546875,{{2929,384309,20,1}}},{3,7829,1,1,1425,-56.1,-3580.2,123.09258270263672,309.4,-4054.6,117.24488067626953,{{2929,384309,20,1}}},{4,7829,1,1,1425,309.4,-4054.6,117.24488067626953,-56.1,-3580.2,123.09258270263672,{{2929,384309,20,1}}},{5,7829,1,1,1425,74.6,-4036,132.26039123535156,449.5,-3607.6,119.54672241210938,{{2929,384309,20,1}}},{6,7829,1,1,1425,449.5,-3607.6,119.54672241210938,74.6,-4036,132.26039123535156,{{2929,384309,20,1}}},{7,7829,1,1,1425,96.6,-4041.7,131.9788055419922,449.5,-3607.6,119.54672241210938,{{2929,384309,20,1}}},{8,7829,1,1,1425,449.5,-3607.6,119.54672241210938,96.6,-4041.7,131.9788055419922,{{2929,384309,20,1}}},{9,7829,1,1,1425,92.4,-3559.3,124.61241912841797,309.4,-4054.6,117.24488067626953,{{2929,384309,20,1}}},{10,7829,1,1,1425,309.4,-4054.6,117.24488067626953,92.4,-3559.3,124.61241912841797,{{2929,384309,20,1}}},{11,7829,1,1,1425,133.9,-4044.5,125.34696960449219,449.5,-3607.6,119.54672241210938,{{2929,384309,20,1}}},{12,7829,1,1,1425,449.5,-3607.6,119.54672241210938,133.9,-4044.5,125.34696960449219,{{2929,384309,20,1}}},{13,7829,1,1,1425,15.8,-4062.8,127.06658935546875,251.5,-3586.4,128.6498260498047,{{2929,384309,20,1}}},{14,7829,1,1,1425,251.5,-3586.4,128.6498260498047,15.8,-4062.8,127.06658935546875,{{2929,384309,20,1}}},{15,7829,1,1,1425,-56.1,-3580.2,123.09258270263672,201.2,-4039.7,117.5055160522461,{{2929,384309,20,1}}},{16,7829,1,1,1425,201.2,-4039.7,117.5055160522461,-56.1,-3580.2,123.09258270263672,{{2929,384309,20,1}}},{17,7829,1,1,1425,15.8,-4062.8,127.06658935546875,174.4,-3567.8,129.07003784179688,{{2929,384309,20,1}}},{18,7829,1,1,1425,174.4,-3567.8,129.07003784179688,15.8,-4062.8,127.06658935546875,{{2929,384309,20,1}}},{19,7829,1,1,1425,15.8,-4062.8,127.06658935546875,206.9,-3584.2,126.62203216552734,{{2929,384309,20,1}}},{20,7829,1,1,1425,206.9,-3584.2,126.62203216552734,15.8,-4062.8,127.06658935546875,{{2929,384309,20,1}}},{21,7829,1,1,1425,15.8,-4062.8,127.06658935546875,378.1,-3697.1,127.97041320800781,{{2929,384309,20,1}}},{22,7829,1,1,1425,378.1,-3697.1,127.97041320800781,15.8,-4062.8,127.06658935546875,{{2929,384309,20,1}}},{23,7829,1,1,1425,15.8,-4062.8,127.06658935546875,92.4,-3559.3,124.61241912841797,{{2929,384309,20,1}}},{24,7829,1,1,1425,92.4,-3559.3,124.61241912841797,15.8,-4062.8,127.06658935546875,{{2929,384309,20,1}}},{25,7829,1,1,1425,-56.1,-3580.2,123.09258270263672,144.3,-4045.9,125.02364349365234,{{2929,384309,20,1}}},{26,7829,1,1,1425,144.3,-4045.9,125.02364349365234,-56.1,-3580.2,123.09258270263672,{{2929,384309,20,1}}},{27,7829,1,1,1425,-56.1,-3580.2,123.09258270263672,449.5,-3607.6,119.54672241210938,{{2929,384309,20,1}}},{28,7829,1,1,1425,449.5,-3607.6,119.54672241210938,-56.1,-3580.2,123.09258270263672,{{2929,384309,20,1}}},{29,7829,1,1,1425,174.4,-3567.8,129.07003784179688,309.4,-4054.6,117.24488067626953,{{2929,384309,20,1}}},{30,7829,1,1,1425,309.4,-4054.6,117.24488067626953,174.4,-3567.8,129.07003784179688,{{2929,384309,20,1}}},{31,7829,1,1,1425,15.8,-4062.8,127.06658935546875,331.8,-3672.8,128.04310607910156,{{2929,384309,20,1}}},{32,7829,1,1,1425,331.8,-3672.8,128.04310607910156,15.8,-4062.8,127.06658935546875,{{2929,384309,20,1}}},{33,7829,1,1,1425,158.3,-4013,123.51019287109375,449.5,-3607.6,119.54672241210938,{{2929,384309,20,1}}},{34,7829,1,1,1425,449.5,-3607.6,119.54672241210938,158.3,-4013,123.51019287109375,{{2929,384309,20,1}}},{35,7829,1,1,1425,201.2,-4039.7,117.5055160522461,449.5,-3607.6,119.54672241210938,{{2929,384309,20,1}}},{36,7829,1,1,1425,449.5,-3607.6,119.54672241210938,201.2,-4039.7,117.5055160522461,{{2929,384309,20,1}}},{38,7829,1,1,1425,113.9,-4046.9,130.3649444580078,-56.1,-3580.2,123.09258270263672,{{2929,384309,20,1}}},{39,7829,1,1,1425,92.4,-3559.3,124.61241912841797,201.2,-4039.7,117.5055160522461,{{2929,384309,20,1}}},{40,7829,1,1,1425,201.2,-4039.7,117.5055160522461,92.4,-3559.3,124.61241912841797,{{2929,384309,20,1}}},{42,7829,1,1,1425,313.9,-3672,130.6475067138672,15.8,-4062.8,127.06658935546875,{{2929,384309,20,1}}},{43,7829,1,1,1425,92.4,-3559.3,124.61241912841797,144.3,-4045.9,125.02364349365234,{{2929,384309,20,1}}},{44,7829,1,1,1425,144.3,-4045.9,125.02364349365234,92.4,-3559.3,124.61241912841797,{{2929,384309,20,1}}},{46,7829,1,1,1425,113.9,-4046.9,130.3649444580078,92.4,-3559.3,124.61241912841797,{{2929,384309,20,1}}},{47,7829,1,1,1425,-56.1,-3580.2,123.09258270263672,15.8,-4062.8,127.06658935546875,{{2929,384309,20,1}}},{48,7829,1,1,1425,15.8,-4062.8,127.06658935546875,-56.1,-3580.2,123.09258270263672,{{2929,384309,20,1}}},{49,7829,1,1,1425,74.6,-4036,132.26039123535156,251.5,-3586.4,128.6498260498047,{{2929,384309,20,1}}},{50,7829,1,1,1425,251.5,-3586.4,128.6498260498047,74.6,-4036,132.26039123535156,{{2929,384309,20,1}}},{51,7829,1,1,1425,-56.1,-3580.2,123.09258270263672,158.3,-4013,123.51019287109375,{{2929,384309,20,1}}},{52,7829,1,1,1425,158.3,-4013,123.51019287109375,-56.1,-3580.2,123.09258270263672,{{2929,384309,20,1}}},{53,7829,1,1,1425,113.9,-4046.9,130.3649444580078,174.4,-3567.8,129.07003784179688,{{2929,384309,20,1}}},{55,7829,1,1,1425,206.9,-3584.2,126.62203216552734,309.4,-4054.6,117.24488067626953,{{2929,384309,20,1}}},{56,7829,1,1,1425,309.4,-4054.6,117.24488067626953,206.9,-3584.2,126.62203216552734,{{2929,384309,20,1}}},{57,7829,1,1,1425,96.6,-4041.7,131.9788055419922,251.5,-3586.4,128.6498260498047,{{2929,384309,20,1}}},{58,7829,1,1,1425,251.5,-3586.4,128.6498260498047,96.6,-4041.7,131.9788055419922,{{2929,384309,20,1}}},{59,7829,1,1,1425,144.3,-4045.9,125.02364349365234,174.4,-3567.8,129.07003784179688,{{2929,384309,20,1}}},{60,7829,1,1,1425,174.4,-3567.8,129.07003784179688,144.3,-4045.9,125.02364349365234,{{2929,384309,20,1}}},{61,7829,1,1,1425,74.6,-4036,132.26039123535156,174.4,-3567.8,129.07003784179688,{{2929,384309,20,1}}},{62,7829,1,1,1425,174.4,-3567.8,129.07003784179688,74.6,-4036,132.26039123535156,{{2929,384309,20,1}}},{63,7829,1,1,1425,74.6,-4036,132.26039123535156,92.4,-3559.3,124.61241912841797,{{2929,384309,20,1}}},{64,7829,1,1,1425,92.4,-3559.3,124.61241912841797,74.6,-4036,132.26039123535156,{{2929,384309,20,1}}},{65,7829,1,1,1425,-56.1,-3580.2,123.09258270263672,74.6,-4036,132.26039123535156,{{2929,384309,20,1}}},{66,7829,1,1,1425,74.6,-4036,132.26039123535156,-56.1,-3580.2,123.09258270263672,{{2929,384309,20,1}}},{67,7829,1,1,1425,145.5,-3970.8,128.66958618164062,449.5,-3607.6,119.54672241210938,{{2929,384309,20,1}}},{68,7829,1,1,1425,449.5,-3607.6,119.54672241210938,145.5,-3970.8,128.66958618164062,{{2929,384309,20,1}}},{69,7829,1,1,1425,133.9,-4044.5,125.34696960449219,251.5,-3586.4,128.6498260498047,{{2929,384309,20,1}}},{70,7829,1,1,1425,251.5,-3586.4,128.6498260498047,133.9,-4044.5,125.34696960449219,{{2929,384309,20,1}}},{119,7850,1,1,1425,-451.7,-4194.3,195.0765380859375,-229.6,-3960.6,197.2590789794922,{{19071,383874,10,0}}},{120,7850,1,1,1425,-229.6,-3960.6,197.2590789794922,-451.7,-4194.3,195.0765380859375,{{19071,383874,10,0}}},{195,7815,1,1,1425,-404.5,-4497.7,12.348431587219238,168,-4744.1,0.6082332730293274,{{2505,383840,15,1}}},{196,7815,1,1,1425,168,-4744.1,0.6082332730293274,-404.5,-4497.7,12.348431587219238,{{2505,383840,15,1}}},{197,7815,1,1,1425,-404.5,-4497.7,12.348431587219238,176.8,-4722.1,10.170482635498047,{{2505,383840,15,1}}},{198,7815,1,1,1425,176.8,-4722.1,10.170482635498047,-404.5,-4497.7,12.348431587219238,{{2505,383840,15,1}}},{201,7815,1,1,1425,-394.1,-4522.2,5.860477447509766,176.8,-4722.1,10.170482635498047,{{2505,383840,15,1}}},{202,7815,1,1,1425,176.8,-4722.1,10.170482635498047,-394.1,-4522.2,5.860477447509766,{{2505,383840,15,1}}},{203,7815,1,1,1425,-394.1,-4522.2,5.860477447509766,168,-4744.1,0.6082332730293274,{{2505,383840,15,1}}},{204,7815,1,1,1425,168,-4744.1,0.6082332730293274,-394.1,-4522.2,5.860477447509766,{{2505,383840,15,1}}}}

-- Official 71139 observation pairs: player kill-credit poses, not claimed creature spawns.
local expected={["1:Alliance:false"]={"routed",118.60296915423,25,24,7829,false},
["1:Alliance:true"]={"routed",636.44451343284,39,116,-1,true},
["2:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["2:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["3:Alliance:false"]={"routed",661.92514228856,41,134,7829,true},
["3:Alliance:true"]={"routed",661.92514228856,41,134,-1,true},
["4:Alliance:false"]={"routed",661.92514228856,39,134,7829,true},
["4:Alliance:true"]={"routed",661.92514228856,39,134,-1,true},
["5:Alliance:false"]={"routed",45.029699502488,9,8,7829,false},
["5:Alliance:true"]={"routed",581.52313631841,41,108,-1,true},
["6:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["6:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["7:Alliance:false"]={"routed",35.138021890547,9,8,7829,false},
["7:Alliance:true"]={"routed",571.63145870647,39,108,-1,true},
["8:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["8:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["9:Alliance:false"]={"routed",582.55743681592,39,124,7829,true},
["9:Alliance:true"]={"routed",582.55743681592,39,124,-1,true},
["10:Alliance:false"]={"routed",582.55743681592,39,124,7829,true},
["10:Alliance:true"]={"routed",582.55743681592,39,124,-1,true},
["11:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["11:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["12:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["12:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["13:Alliance:false"]={"routed",576.52871641791,39,120,7829,true},
["13:Alliance:true"]={"routed",576.52871641791,39,120,-1,true},
["14:Alliance:false"]={"routed",576.52871641791,39,120,7829,true},
["14:Alliance:true"]={"routed",576.52871641791,39,120,-1,true},
["15:Alliance:false"]={"routed",603.1408079602,41,130,7829,true},
["15:Alliance:true"]={"routed",603.1408079602,41,130,-1,true},
["16:Alliance:false"]={"routed",603.1408079602,39,130,7829,true},
["16:Alliance:true"]={"routed",603.1408079602,39,130,-1,true},
["17:Alliance:false"]={"routed",559.47685572139,39,124,7829,true},
["17:Alliance:true"]={"routed",559.47685572139,39,124,-1,true},
["18:Alliance:false"]={"routed",559.47685572139,39,124,7829,true},
["18:Alliance:true"]={"routed",559.47685572139,39,124,-1,true},
["19:Alliance:false"]={"routed",118.60296915423,25,24,7829,false},
["19:Alliance:true"]={"routed",564.70556019901,39,122,-1,true},
["20:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["20:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["21:Alliance:false"]={"routed",522.50451741294,41,94,7829,true},
["21:Alliance:true"]={"routed",522.50451741294,41,94,-1,true},
["22:Alliance:false"]={"routed",522.50451741294,39,94,7829,true},
["22:Alliance:true"]={"routed",522.50451741294,39,94,-1,true},
["23:Alliance:false"]={"routed",541.05924776119,39,126,7829,true},
["23:Alliance:true"]={"routed",541.05924776119,39,126,-1,true},
["24:Alliance:false"]={"routed",541.05924776119,39,126,7829,true},
["24:Alliance:true"]={"routed",541.05924776119,39,126,-1,true},
["25:Alliance:false"]={"routed",588.02042587065,41,132,7829,true},
["25:Alliance:true"]={"routed",588.02042587065,41,132,-1,true},
["26:Alliance:false"]={"routed",588.02042587065,39,132,7829,true},
["26:Alliance:true"]={"routed",588.02042587065,39,132,-1,true},
["27:Alliance:false"]={"routed",137.82059303483,29,28,7829,false},
["27:Alliance:true"]={"routed",511.38421492537,41,126,-1,true},
["28:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["28:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["29:Alliance:false"]={"routed",541.62497910448,39,122,7829,true},
["29:Alliance:true"]={"routed",541.62497910448,39,122,-1,true},
["30:Alliance:false"]={"routed",541.62497910448,39,122,7829,true},
["30:Alliance:true"]={"routed",541.62497910448,39,122,-1,true},
["31:Alliance:false"]={"routed",521.93878606965,39,98,7829,true},
["31:Alliance:true"]={"routed",521.93878606965,39,98,-1,true},
["32:Alliance:false"]={"routed",521.93878606965,39,98,7829,true},
["32:Alliance:true"]={"routed",521.93878606965,39,98,-1,true},
["33:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["33:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["34:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["34:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["35:Alliance:false"]={"routed",98.01959800995,19,18,7829,false},
["35:Alliance:true"]={"routed",533.43049552239,41,110,-1,true},
["36:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["36:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["38:Alliance:false"]={"routed",574.83152238806,39,132,7829,true},
["38:Alliance:true"]={"routed",574.83152238806,39,132,-1,true},
["39:Alliance:false"]={"routed",523.77310248756,39,120,7829,true},
["39:Alliance:true"]={"routed",523.77310248756,39,120,-1,true},
["40:Alliance:false"]={"routed",523.77310248756,39,120,7829,true},
["40:Alliance:true"]={"routed",523.77310248756,39,120,-1,true},
["42:Alliance:false"]={"routed",515.34433432836,39,98,7829,true},
["42:Alliance:true"]={"routed",515.34433432836,39,98,-1,true},
["43:Alliance:false"]={"routed",508.65272039801,39,122,7829,true},
["43:Alliance:true"]={"routed",508.65272039801,39,122,-1,true},
["44:Alliance:false"]={"routed",508.65272039801,39,122,7829,true},
["44:Alliance:true"]={"routed",508.65272039801,39,122,-1,true},
["46:Alliance:false"]={"routed",495.46381691542,39,122,7829,true},
["46:Alliance:true"]={"routed",495.46381691542,39,122,-1,true},
["47:Alliance:false"]={"routed",620.42695323383,53,136,7829,true},
["47:Alliance:true"]={"routed",620.42695323383,53,136,-1,true},
["48:Alliance:false"]={"routed",620.42695323383,39,136,7829,true},
["48:Alliance:true"]={"routed",620.42695323383,39,136,-1,true},
["49:Alliance:false"]={"routed",526.27031243781,41,114,7829,true},
["49:Alliance:true"]={"routed",526.27031243781,41,114,-1,true},
["50:Alliance:false"]={"routed",526.27031243781,39,114,7829,true},
["50:Alliance:true"]={"routed",526.27031243781,39,114,-1,true},
["51:Alliance:false"]={"routed",137.82059303483,29,28,7829,false},
["51:Alliance:true"]={"routed",543.55645771144,41,120,-1,true},
["52:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["52:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["53:Alliance:false"]={"routed",500.69252139303,39,120,7829,true},
["53:Alliance:true"]={"routed",500.69252139303,39,120,-1,true},
["55:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["55:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["56:Alliance:false"]={"routed",203.43366368159,39,42,7829,false},
["56:Alliance:true"]={"routed",517.17865074627,39,120,-1,true},
["57:Alliance:false"]={"routed",516.37863482587,39,114,7829,true},
["57:Alliance:true"]={"routed",516.37863482587,39,114,-1,true},
["58:Alliance:false"]={"routed",516.37863482587,39,114,7829,true},
["58:Alliance:true"]={"routed",516.37863482587,39,114,-1,true},
["59:Alliance:false"]={"routed",487.50361791045,39,120,7829,true},
["59:Alliance:true"]={"routed",487.50361791045,39,120,-1,true},
["60:Alliance:false"]={"routed",487.50361791045,39,120,7829,true},
["60:Alliance:true"]={"routed",487.50361791045,39,120,-1,true},
["61:Alliance:false"]={"routed",509.21845174129,41,118,7829,true},
["61:Alliance:true"]={"routed",509.21845174129,41,118,-1,true},
["62:Alliance:false"]={"routed",509.21845174129,39,118,7829,true},
["62:Alliance:true"]={"routed",509.21845174129,39,118,-1,true},
["63:Alliance:false"]={"routed",490.80084378109,41,120,7829,true},
["63:Alliance:true"]={"routed",490.80084378109,41,120,-1,true},
["64:Alliance:false"]={"routed",490.80084378109,39,120,7829,true},
["64:Alliance:true"]={"routed",490.80084378109,39,120,-1,true},
["65:Alliance:false"]={"routed",570.16854925373,53,130,7829,true},
["65:Alliance:true"]={"routed",570.16854925373,53,130,-1,true},
["66:Alliance:false"]={"routed",570.16854925373,41,130,7829,true},
["66:Alliance:true"]={"routed",570.16854925373,41,130,-1,true},
["67:Alliance:false"]={"arrival",0,0,0,7829,false},
["67:Alliance:true"]={"routed",480.20631243781,39,90,-1,true},
["68:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["68:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["69:Alliance:false"]={"provider_missing",0,0,0,7829,false},
["69:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["70:Alliance:false"]={"routed",71.641791044776,19,18,7829,false},
["70:Alliance:true"]={"routed",499.89250547264,39,114,-1,true},
["119:Alliance:false"]={"provider_missing",0,0,0,7850,false},
["119:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["120:Alliance:false"]={"provider_missing",0,0,0,7850,false},
["120:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["195:Alliance:false"]={"routed",143.84931343284,33,32,7815,false},
["195:Alliance:true"]={"routed",664.09090547264,39,142,-1,true},
["196:Alliance:false"]={"provider_missing",0,0,0,7815,false},
["196:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["197:Alliance:false"]={"routed",673.41685174129,39,146,7815,true},
["197:Alliance:true"]={"routed",673.41685174129,39,146,-1,true},
["198:Alliance:false"]={"routed",673.41685174129,38,146,7815,true},
["198:Alliance:true"]={"routed",673.41685174129,38,146,-1,true},
["201:Alliance:false"]={"provider_missing",0,0,0,7815,false},
["201:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["202:Alliance:false"]={"arrival",0,0,0,7815,false},
["202:Alliance:true"]={"routed",658.86220099502,38,144,-1,true},
["203:Alliance:false"]={"provider_missing",0,0,0,7815,false},
["203:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["204:Alliance:false"]={"provider_missing",0,0,0,7815,false},
["204:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["1:Horde:false"]={"routed",118.60296915423,25,24,7829,false},
["1:Horde:true"]={"routed",636.44451343284,39,116,-1,true},
["2:Horde:false"]={"routed",639.56863408021,20,42,7829,true},
["2:Horde:true"]={"routed",639.56863408021,20,42,-1,true},
["3:Horde:false"]={"routed",661.92514228856,41,134,7829,true},
["3:Horde:true"]={"routed",661.92514228856,41,134,-1,true},
["4:Horde:false"]={"routed",661.92514228856,39,134,7829,true},
["4:Horde:true"]={"routed",661.92514228856,39,134,-1,true},
["5:Horde:false"]={"routed",45.029699502488,9,8,7829,false},
["5:Horde:true"]={"routed",581.52313631841,41,108,-1,true},
["6:Horde:false"]={"routed",587.1289562531,16,42,7829,true},
["6:Horde:true"]={"routed",587.1289562531,16,42,-1,true},
["7:Horde:false"]={"routed",35.138021890547,9,8,7829,false},
["7:Horde:true"]={"routed",571.63145870647,39,108,-1,true},
["8:Horde:false"]={"routed",584.14317399626,20,48,7829,true},
["8:Horde:true"]={"routed",584.14317399626,20,48,-1,true},
["9:Horde:false"]={"routed",582.55743681592,39,124,7829,true},
["9:Horde:true"]={"routed",582.55743681592,39,124,-1,true},
["10:Horde:false"]={"routed",582.55743681592,39,124,7829,true},
["10:Horde:true"]={"routed",582.55743681592,39,124,-1,true},
["11:Horde:false"]={"routed",570.20574049118,22,52,7829,true},
["11:Horde:true"]={"routed",570.20574049118,22,52,-1,true},
["12:Horde:false"]={"routed",570.20574342011,20,62,7829,true},
["12:Horde:true"]={"routed",570.20574342011,20,62,-1,true},
["13:Horde:false"]={"routed",576.52871641791,39,120,7829,true},
["13:Horde:true"]={"routed",576.52871641791,39,120,-1,true},
["14:Horde:false"]={"routed",576.52871641791,39,120,7829,true},
["14:Horde:true"]={"routed",576.52871641791,39,120,-1,true},
["15:Horde:false"]={"routed",603.1408079602,41,130,7829,true},
["15:Horde:true"]={"routed",603.1408079602,41,130,-1,true},
["16:Horde:false"]={"routed",603.1408079602,39,130,7829,true},
["16:Horde:true"]={"routed",603.1408079602,39,130,-1,true},
["17:Horde:false"]={"routed",559.47685572139,39,124,7829,true},
["17:Horde:true"]={"routed",559.47685572139,39,124,-1,true},
["18:Horde:false"]={"routed",559.47685572139,39,124,7829,true},
["18:Horde:true"]={"routed",559.47685572139,39,124,-1,true},
["19:Horde:false"]={"routed",118.60296915423,25,24,7829,false},
["19:Horde:true"]={"routed",564.70556019901,39,122,-1,true},
["20:Horde:false"]={"routed",560.96900581735,28,62,7829,true},
["20:Horde:true"]={"routed",560.96900581735,28,62,-1,true},
["21:Horde:false"]={"routed",522.50451741294,41,94,7829,true},
["21:Horde:true"]={"routed",522.50451741294,41,94,-1,true},
["22:Horde:false"]={"routed",522.50451741294,39,94,7829,true},
["22:Horde:true"]={"routed",522.50451741294,39,94,-1,true},
["23:Horde:false"]={"routed",541.05924776119,39,126,7829,true},
["23:Horde:true"]={"routed",541.05924776119,39,126,-1,true},
["24:Horde:false"]={"routed",541.05924776119,39,126,7829,true},
["24:Horde:true"]={"routed",541.05924776119,39,126,-1,true},
["25:Horde:false"]={"routed",588.02042587065,41,132,7829,true},
["25:Horde:true"]={"routed",588.02042587065,41,132,-1,true},
["26:Horde:false"]={"routed",588.02042587065,39,132,7829,true},
["26:Horde:true"]={"routed",588.02042587065,39,132,-1,true},
["27:Horde:false"]={"routed",137.82059303483,29,28,7829,false},
["27:Horde:true"]={"routed",511.38421492537,41,126,-1,true},
["28:Horde:false"]={"routed",516.89993522626,16,22,7829,true},
["28:Horde:true"]={"routed",516.89993522626,16,22,-1,true},
["29:Horde:false"]={"routed",541.62497910448,39,122,7829,true},
["29:Horde:true"]={"routed",541.62497910448,39,122,-1,true},
["30:Horde:false"]={"routed",541.62497910448,39,122,7829,true},
["30:Horde:true"]={"routed",541.62497910448,39,122,-1,true},
["31:Horde:false"]={"routed",521.93878606965,39,98,7829,true},
["31:Horde:true"]={"routed",521.93878606965,39,98,-1,true},
["32:Horde:false"]={"routed",521.93878606965,39,98,7829,true},
["32:Horde:true"]={"routed",521.93878606965,39,98,-1,true},
["33:Horde:false"]={"routed",531.27094452713,20,54,7829,true},
["33:Horde:true"]={"routed",531.27094452713,20,54,-1,true},
["34:Horde:false"]={"routed",531.27095038498,20,40,7829,true},
["34:Horde:true"]={"routed",531.27095038498,20,40,-1,true},
["35:Horde:false"]={"routed",98.01959800995,19,18,7829,false},
["35:Horde:true"]={"routed",533.43049552239,41,110,-1,true},
["36:Horde:false"]={"routed",538.80588574342,20,56,7829,true},
["36:Horde:true"]={"routed",538.80588574342,20,56,-1,true},
["38:Horde:false"]={"routed",574.83152238806,39,132,7829,true},
["38:Horde:true"]={"routed",574.83152238806,39,132,-1,true},
["39:Horde:false"]={"routed",523.77310248756,39,120,7829,true},
["39:Horde:true"]={"routed",523.77310248756,39,120,-1,true},
["40:Horde:false"]={"routed",523.77310248756,39,120,7829,true},
["40:Horde:true"]={"routed",523.77310248756,39,120,-1,true},
["42:Horde:false"]={"routed",515.34433432836,39,98,7829,true},
["42:Horde:true"]={"routed",515.34433432836,39,98,-1,true},
["43:Horde:false"]={"routed",508.65272039801,39,122,7829,true},
["43:Horde:true"]={"routed",508.65272039801,39,122,-1,true},
["44:Horde:false"]={"routed",508.65272039801,39,122,7829,true},
["44:Horde:true"]={"routed",508.65272039801,39,122,-1,true},
["46:Horde:false"]={"routed",495.46381691542,39,122,7829,true},
["46:Horde:true"]={"routed",495.46381691542,39,122,-1,true},
["47:Horde:false"]={"routed",620.42695323383,53,136,7829,true},
["47:Horde:true"]={"routed",620.42695323383,53,136,-1,true},
["48:Horde:false"]={"routed",620.42695323383,39,136,7829,true},
["48:Horde:true"]={"routed",620.42695323383,39,136,-1,true},
["49:Horde:false"]={"routed",526.27031243781,41,114,7829,true},
["49:Horde:true"]={"routed",526.27031243781,41,114,-1,true},
["50:Horde:false"]={"routed",526.27031243781,39,114,7829,true},
["50:Horde:true"]={"routed",526.27031243781,39,114,-1,true},
["51:Horde:false"]={"routed",137.82059303483,29,28,7829,false},
["51:Horde:true"]={"routed",543.55645771144,41,120,-1,true},
["52:Horde:false"]={"routed",552.6793614929,14,62,7829,true},
["52:Horde:true"]={"routed",552.6793614929,14,62,-1,true},
["53:Horde:false"]={"routed",500.69252139303,39,120,7829,true},
["53:Horde:true"]={"routed",500.69252139303,39,120,-1,true},
["55:Horde:false"]={"routed",517.81662320178,20,54,7829,true},
["55:Horde:true"]={"routed",517.81662320178,20,54,-1,true},
["56:Horde:false"]={"routed",203.43366368159,39,42,7829,false},
["56:Horde:true"]={"routed",517.17865074627,39,120,-1,true},
["57:Horde:false"]={"routed",516.37863482587,39,114,7829,true},
["57:Horde:true"]={"routed",516.37863482587,39,114,-1,true},
["58:Horde:false"]={"routed",516.37863482587,39,114,7829,true},
["58:Horde:true"]={"routed",516.37863482587,39,114,-1,true},
["59:Horde:false"]={"routed",487.50361791045,39,120,7829,true},
["59:Horde:true"]={"routed",487.50361791045,39,120,-1,true},
["60:Horde:false"]={"routed",487.50361791045,39,120,7829,true},
["60:Horde:true"]={"routed",487.50361791045,39,120,-1,true},
["61:Horde:false"]={"routed",509.21845174129,41,118,7829,true},
["61:Horde:true"]={"routed",509.21845174129,41,118,-1,true},
["62:Horde:false"]={"routed",509.21845174129,39,118,7829,true},
["62:Horde:true"]={"routed",509.21845174129,39,118,-1,true},
["63:Horde:false"]={"routed",490.80084378109,41,120,7829,true},
["63:Horde:true"]={"routed",490.80084378109,41,120,-1,true},
["64:Horde:false"]={"routed",490.80084378109,39,120,7829,true},
["64:Horde:true"]={"routed",490.80084378109,39,120,-1,true},
["65:Horde:false"]={"routed",570.16854925373,53,130,7829,true},
["65:Horde:true"]={"routed",570.16854925373,53,130,-1,true},
["66:Horde:false"]={"routed",570.16854925373,41,130,7829,true},
["66:Horde:true"]={"routed",570.16854925373,41,130,-1,true},
["67:Horde:false"]={"arrival",0,0,0,7829,false},
["67:Horde:true"]={"routed",480.20631243781,39,90,-1,true},
["68:Horde:false"]={"routed",491.56587437563,16,34,7829,true},
["68:Horde:true"]={"routed",491.56587437563,16,34,-1,true},
["69:Horde:false"]={"routed",507.67768526709,20,36,7829,true},
["69:Horde:true"]={"routed",507.67768526709,20,36,-1,true},
["70:Horde:false"]={"routed",71.641791044776,19,18,7829,false},
["70:Horde:true"]={"routed",499.89250547264,39,114,-1,true},
["119:Horde:false"]={"routed",409.75234475062,28,52,7850,true},
["119:Horde:true"]={"routed",409.75234475062,28,52,-1,true},
["120:Horde:false"]={"routed",409.75235060849,14,32,7850,true},
["120:Horde:true"]={"routed",409.75235060849,14,32,-1,true},
["195:Horde:false"]={"routed",143.84931343284,33,32,7815,false},
["195:Horde:true"]={"routed",664.09090547264,39,142,-1,true},
["196:Horde:false"]={"routed",679.88590311641,30,84,7815,true},
["196:Horde:true"]={"routed",679.88590311641,30,84,-1,true},
["197:Horde:false"]={"routed",673.41685174129,39,146,7815,true},
["197:Horde:true"]={"routed",673.41685174129,39,146,-1,true},
["198:Horde:false"]={"routed",673.41685174129,38,146,7815,true},
["198:Horde:true"]={"routed",673.41685174129,38,146,-1,true},
["201:Horde:false"]={"routed",655.23127203759,24,120,7815,true},
["201:Horde:true"]={"routed",655.23127203759,24,120,-1,true},
["202:Horde:false"]={"arrival",0,0,0,7815,false},
["202:Horde:true"]={"routed",658.86220099502,38,144,-1,true},
["203:Horde:false"]={"routed",658.7907532643,24,102,7815,true},
["203:Horde:true"]={"routed",658.7907532643,24,102,-1,true},
["204:Horde:false"]={"routed",658.79075912216,24,76,7815,true},
["204:Horde:true"]={"routed",658.79075912216,24,76,-1,true}}
local changed={[2]=true,[6]=true,[8]=true,[11]=true,[12]=true,[20]=true,[28]=true,[33]=true,[34]=true,[36]=true,[52]=true,[55]=true,[68]=true,[69]=true,[119]=true,[120]=true,[196]=true,[201]=true,[203]=true,[204]=true}

m,tm,mapShown,world=1425,1425,1425,0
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
 assert(found,"exact Hinterlands guard record missing")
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
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Hinterlands objective changed: "..key)
   if changed[i] and pin and (s=="Horde") then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[chartMap])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 1415 or chartMap;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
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
print("Hinterlands objective hops: 20 independently surveyed Horde same-objective directions; 264 other outputs and 200 scope/phase controls unchanged")

