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
local rows={{10,3,4,-336.9,-4583.7,10.017956733703613,-302.9,-4594.6,7815,2505,383840,15,1},{-10,4,3,-302.9,-4594.6,10.290103912353516,-336.9,-4583.7,7815,2505,383840,15,1},{14,2,5,-394.1,-4522.2,5.860477447509766,-223.4,-4586.5,7815,2505,383840,15,1},{-14,5,2,-223.4,-4586.5,9.210726737976074,-394.1,-4522.2,7815,2505,383840,15,1},{23,14,18,144.3,-4045.9,125.02364349365234,158.3,-4013,7829,2929,384309,20,1},{-23,18,14,158.3,-4013,123.51019287109375,144.3,-4045.9,7829,2929,384309,20,1},{24,8,13,110.2,-3720.8,134.1233673095703,138.8,-3655.7,7829,2929,384309,20,1},{-24,13,8,138.8,-3655.7,133.7521514892578,110.2,-3720.8,7829,2929,384309,20,1},{25,6,13,92.4,-3559.3,124.61241912841797,138.8,-3655.7,7829,2929,384309,20,1},{-25,13,6,138.8,-3655.7,133.7521514892578,92.4,-3559.3,7829,2929,384309,20,1},{26,17,26,151.1,-3666.4,133.38436889648438,287.8,-3726.4,7829,2929,384309,20,1},{-26,26,17,287.8,-3726.4,135.15325927734375,151.1,-3666.4,7829,2929,384309,20,1},{27,17,30,151.1,-3666.4,133.38436889648438,331.8,-3672.8,7829,2929,384309,20,1},{-27,30,17,331.8,-3672.8,128.04310607910156,151.1,-3666.4,7829,2929,384309,20,1},{28,16,23,145.7,-3772.8,126.12353515625,251.5,-3586.4,7829,2929,384309,20,1},{-28,23,16,251.5,-3586.4,128.6498260498047,145.7,-3772.8,7829,2929,384309,20,1},{29,12,16,133.9,-4044.5,125.34696960449219,145.7,-3772.8,7829,2929,384309,20,1},{-29,16,12,145.7,-3772.8,126.12353515625,133.9,-4044.5,7829,2929,384309,20,1},{30,11,32,130.4,-3652.3,132.57470703125,449.5,-3607.6,7829,2929,384309,20,1},{-30,32,11,449.5,-3607.6,119.54672241210938,130.4,-3652.3,7829,2929,384309,20,1},{31,5,14,92,-3682.7,133.35870361328125,144.3,-4045.9,7829,2929,384309,20,1},{-31,14,5,144.3,-4045.9,125.02364349365234,92,-3682.7,7829,2929,384309,20,1},{32,3,11,74.6,-4036,132.26039123535156,130.4,-3652.3,7829,2929,384309,20,1},{-32,11,3,130.4,-3652.3,132.57470703125,74.6,-4036,7829,2929,384309,20,1},{33,2,19,15.8,-4062.8,127.06658935546875,171.8,-3672,7829,2929,384309,20,1},{-33,19,2,171.8,-3672,133.6100311279297,15.8,-4062.8,7829,2929,384309,20,1},{35,6,28,92.4,-3559.3,124.61241912841797,309.4,-4054.6,7829,2929,384309,20,1},{-35,28,6,309.4,-4054.6,117.24488067626953,92.4,-3559.3,7829,2929,384309,20,1},{45,6,18,-475.3,-4116.7,195.06455993652344,-229.6,-3960.6,7850,19071,383874,10,0},{-45,18,6,-229.6,-3960.6,197.2590789794922,-475.3,-4116.7,7850,19071,383874,10,0}}
local old={
["10:Alliance:false"]={"no_quest",-1,0,0,false},
["10:Alliance:true"]={"routed",35.138021890547,9,8,true},
["10:Horde:false"]={"routed",86.762173134328,17,16,false},
["10:Horde:true"]={"routed",35.138021890547,9,8,true},
["-10:Alliance:false"]={"no_quest",-1,0,0,false},
["-10:Alliance:true"]={"provider_missing",-1,0,0,false},
["-10:Horde:false"]={"routed",53.413100052823,20,20,true},
["-10:Horde:true"]={"provider_missing",-1,0,0,false},
["14:Alliance:false"]={"no_quest",-1,0,0,false},
["14:Alliance:true"]={"provider_missing",-1,0,0,false},
["14:Horde:false"]={"provider_missing",-1,0,0,false},
["14:Horde:true"]={"provider_missing",-1,0,0,false},
["-14:Alliance:false"]={"no_quest",-1,0,0,false},
["-14:Alliance:true"]={"routed",196.8392119403,39,42,true},
["-14:Horde:false"]={"arrival",-1,0,0,false},
["-14:Horde:true"]={"routed",196.8392119403,39,42,true},
["23:Alliance:false"]={"no_quest",-1,0,0,false},
["23:Alliance:true"]={"routed",31.8407960199,9,8,true},
["23:Horde:false"]={"routed",60.950097512438,13,12,false},
["23:Horde:true"]={"routed",31.8407960199,9,8,true},
["-23:Alliance:false"]={"no_quest",-1,0,0,false},
["-23:Alliance:true"]={"provider_missing",-1,0,0,false},
["-23:Horde:false"]={"provider_missing",-1,0,0,false},
["-23:Horde:true"]={"provider_missing",-1,0,0,false},
["24:Alliance:false"]={"no_quest",-1,0,0,false},
["24:Alliance:true"]={"provider_missing",-1,0,0,false},
["24:Horde:false"]={"provider_missing",-1,0,0,false},
["24:Horde:true"]={"provider_missing",-1,0,0,false},
["-24:Alliance:false"]={"no_quest",-1,0,0,false},
["-24:Alliance:true"]={"routed",65.613070646766,15,14,true},
["-24:Horde:false"]={"routed",47.761194029851,13,12,false},
["-24:Horde:true"]={"routed",65.613070646766,15,14,true},
["25:Alliance:false"]={"no_quest",-1,0,0,false},
["25:Alliance:true"]={"routed",115.30574328358,25,24,true},
["25:Horde:false"]={"routed",115.30574328358,25,24,true},
["25:Horde:true"]={"routed",115.30574328358,25,24,true},
["-25:Alliance:false"]={"no_quest",-1,0,0,false},
["-25:Alliance:true"]={"routed",115.30574328358,25,24,true},
["-25:Horde:false"]={"routed",115.30574328358,25,24,true},
["-25:Horde:true"]={"routed",115.30574328358,25,24,true},
["26:Alliance:false"]={"no_quest",-1,0,0,false},
["26:Alliance:true"]={"routed",158.4039641791,35,34,true},
["26:Horde:false"]={"routed",59.018618905473,15,14,false},
["26:Horde:true"]={"routed",158.4039641791,35,34,true},
["-26:Alliance:false"]={"no_quest",-1,0,0,false},
["-26:Alliance:true"]={"provider_missing",-1,0,0,false},
["-26:Horde:false"]={"provider_missing",-1,0,0,false},
["-26:Horde:true"]={"provider_missing",-1,0,0,false},
["27:Alliance:false"]={"no_quest",-1,0,0,false},
["27:Alliance:true"]={"routed",186.38180298507,41,46,true},
["27:Horde:false"]={"routed",186.38180298507,41,46,true},
["27:Horde:true"]={"routed",186.38180298507,41,46,true},
["-27:Alliance:false"]={"no_quest",-1,0,0,false},
["-27:Alliance:true"]={"routed",186.38180298507,39,46,true},
["-27:Horde:false"]={"routed",186.38180298507,39,46,true},
["-27:Horde:true"]={"routed",186.38180298507,39,46,true},
["28:Alliance:false"]={"no_quest",-1,0,0,false},
["28:Alliance:true"]={"routed",225.94851343284,39,46,true},
["28:Horde:false"]={"routed",225.94851343284,39,46,true},
["28:Horde:true"]={"routed",225.94851343284,39,46,true},
["-28:Alliance:false"]={"no_quest",-1,0,0,false},
["-28:Alliance:true"]={"routed",225.94851343284,39,46,true},
["-28:Horde:false"]={"routed",225.94851343284,39,46,true},
["-28:Horde:true"]={"routed",225.94851343284,39,46,true},
["29:Alliance:false"]={"no_quest",-1,0,0,false},
["29:Alliance:true"]={"provider_missing",-1,0,0,false},
["29:Horde:false"]={"provider_missing",-1,0,0,false},
["29:Horde:true"]={"provider_missing",-1,0,0,false},
["-29:Alliance:false"]={"no_quest",-1,0,0,false},
["-29:Alliance:true"]={"routed",277.24121791045,41,68,true},
["-29:Horde:false"]={"routed",35.138021890547,9,8,false},
["-29:Horde:true"]={"routed",277.24121791045,41,68,true},
["30:Alliance:false"]={"no_quest",-1,0,0,false},
["30:Alliance:true"]={"routed",326.93389054726,39,78,true},
["30:Horde:false"]={"routed",43.098220895522,11,10,false},
["30:Horde:true"]={"routed",326.93389054726,39,78,true},
["-30:Alliance:false"]={"no_quest",-1,0,0,false},
["-30:Alliance:true"]={"provider_missing",-1,0,0,false},
["-30:Horde:false"]={"provider_missing",-1,0,0,false},
["-30:Horde:true"]={"provider_missing",-1,0,0,false},
["31:Alliance:false"]={"no_quest",-1,0,0,false},
["31:Alliance:true"]={"routed",389.24973532338,39,92,true},
["31:Horde:false"]={"routed",389.24973532338,39,92,true},
["31:Horde:true"]={"routed",389.24973532338,39,92,true},
["-31:Alliance:false"]={"no_quest",-1,0,0,false},
["-31:Alliance:true"]={"routed",389.24973532338,39,92,true},
["-31:Horde:false"]={"routed",389.24973532338,39,92,true},
["-31:Horde:true"]={"routed",389.24973532338,39,92,true},
["32:Alliance:false"]={"no_quest",-1,0,0,false},
["32:Alliance:true"]={"routed",413.13033233831,41,98,true},
["32:Horde:false"]={"routed",413.13033233831,41,98,true},
["32:Horde:true"]={"routed",413.13033233831,41,98,true},
["-32:Alliance:false"]={"no_quest",-1,0,0,false},
["-32:Alliance:true"]={"routed",413.13033233831,39,98,true},
["-32:Horde:false"]={"routed",413.13033233831,39,98,true},
["-32:Horde:true"]={"routed",413.13033233831,39,98,true},
["33:Alliance:false"]={"no_quest",-1,0,0,false},
["33:Alliance:true"]={"routed",455.99426865672,39,98,true},
["33:Horde:false"]={"routed",455.99426865672,39,98,true},
["33:Horde:true"]={"routed",455.99426865672,39,98,true},
["-33:Alliance:false"]={"no_quest",-1,0,0,false},
["-33:Alliance:true"]={"routed",455.99426865672,39,98,true},
["-33:Horde:false"]={"routed",455.99426865672,39,98,true},
["-33:Horde:true"]={"routed",455.99426865672,39,98,true},
["35:Alliance:false"]={"no_quest",-1,0,0,false},
["35:Alliance:true"]={"routed",582.55743681592,39,124,true},
["35:Horde:false"]={"routed",582.55743681592,39,124,true},
["35:Horde:true"]={"routed",582.55743681592,39,124,true},
["-35:Alliance:false"]={"no_quest",-1,0,0,false},
["-35:Alliance:true"]={"routed",582.55743681592,39,124,true},
["-35:Horde:false"]={"routed",582.55743681592,39,124,true},
["-35:Horde:true"]={"routed",582.55743681592,39,124,true},
["45:Alliance:false"]={"no_quest",-1,0,0,false},
["45:Alliance:true"]={"provider_missing",-1,0,0,false},
["45:Horde:false"]={"provider_missing",-1,0,0,false},
["45:Horde:true"]={"provider_missing",-1,0,0,false},
["-45:Alliance:false"]={"no_quest",-1,0,0,false},
["-45:Alliance:true"]={"provider_missing",-1,0,0,false},
["-45:Horde:false"]={"provider_missing",-1,0,0,false},
["-45:Horde:true"]={"provider_missing",-1,0,0,false}
}
local gains={["-45:Alliance:true"]=338.48612840448277,["-30:Alliance:true"]=339.2050354036299,["-26:Alliance:true"]=164.1262892194977,["-23:Alliance:true"]=41.96795714991618,["-10:Alliance:true"]=38.750283408257474,["14:Alliance:true"]=198.90872890554624,["24:Alliance:true"]=78.52279311297613,["29:Alliance:true"]=279.0852069914241,["45:Alliance:true"]=338.48612840448277,["-45:Horde:false"]=338.48612840448277,["-45:Horde:true"]=338.48612840448277,["-30:Horde:false"]=339.2050354036299,["-30:Horde:true"]=339.2050354036299,["-26:Horde:false"]=164.1262892194977,["-26:Horde:true"]=164.1262892194977,["-23:Horde:false"]=41.96795714991618,["-23:Horde:true"]=41.96795714991618,["-10:Horde:true"]=38.750283408257474,["14:Horde:false"]=198.90872890554624,["14:Horde:true"]=198.90872890554624,["24:Horde:false"]=78.52279311297613,["24:Horde:true"]=78.52279311297613,["29:Horde:false"]=279.0852069914241,["29:Horde:true"]=279.0852069914241,["45:Horde:false"]=338.48612840448277,["45:Horde:true"]=338.48612840448277}
local passes=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1425,position=onMap(1425,tx,ty)} end end
objective={{type="item",itemID=9592,objectiveID=382283,numFulfilled=1,numRequired=40,finished=false,text="Metallic Fragments: 1/40"}}
for _,r in ipairs(rows) do
 local routeIndex,fromIndex,toIndex
 routeIndex,fromIndex,toIndex,x,y,z,tx,ty,id=unpack(r)
 objective={{type=r[13]==0 and "item" or "monster",itemID=r[13]==0 and r[10] or nil,npcID=r[13]==1 and r[10] or nil,objectiveID=r[11],numFulfilled=1,numRequired=r[12],finished=false,text="Progress: 1/"..r[12]}}
 for _,s in ipairs({"Alliance","Horde"})do
  side=s
  for _,pin in ipairs({false,true})do
   mode=pin;native=not pin;ready=false;onQuest=s=="Horde"
   AT.CancelQuestWalking();t=t+40;update()
   local M,W=painted()
   local path=AT.snapshot and AT.snapshot.path
   local selected=AT.snapshot and AT.snapshot.selected
   local txExpected,tyExpected=norm(1425,tx,ty)
   local exact=selected and selected.map==1425 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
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

assert(passes==26)
print("Hinterlands: 18 missing pins and eight active quest cases restored, 94 previous outcomes retained")

local r
for _,v in ipairs(rows) do if v[1]==24 then r=v;break end end
assert(r)
x,y,z,tx,ty,id=r[4],r[5],r[6],r[7],r[8],r[9]
side="Horde";mode=false;native=true;onQuest=true;ready=false
objective={{type="monster",npcID=2929,objectiveID=384309,numFulfilled=1,numRequired=20,finished=false}}
local function reset()
 AT.CancelQuestWalking();t=t+40;update()
 return AT.snapshot and AT.snapshot.path
end
local first=assert(reset())
objective[1].numFulfilled=20
assert(not AT.IsQuestSurveyPhaseCurrent(first));t=t+.75;AT.RefreshQuestRoute()
assert(not (AT.snapshot and AT.snapshot.path and AT.snapshot.path.questSurveyPhase=="exact-objective-survey"))
objective[1].numFulfilled=1
local function noSpecial(label)
 local p=reset();assert(not(p and p.questSurveyPhase=="exact-objective-survey"),label)
end
objective[1].npcID=nil;objective[1].itemID=2929;noSpecial("matching item is not combat NPC");objective[1].itemID=nil;objective[1].npcID=2929
objective[1].objectiveID=383840;noSpecial("unrelated monster counter");objective[1].objectiveID=384309
native=false;noSpecial("no live marker");native=true
onQuest=false;noSpecial("not held");onQuest=true
ready=true;noSpecial("turn-in phase");ready=false
indoors=true;noSpecial("indoors");indoors=false
instance=true;noSpecial("inside instance");instance=false
clientBuild="71140";noSpecial("unsupported build");clientBuild="71139"
side="Alliance";noSpecial("other faction");side="Horde"
z=z+35;noSpecial("different floor")
print("Hinterlands: exact NPC and item scope, live withdrawal, faction and floor guards")
