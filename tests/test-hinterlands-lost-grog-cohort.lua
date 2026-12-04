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



id,m,world,tm,mapShown=580,1425,0,1425,1425
local rows={{1,1,2,-302.9,-4594.6,10.290103912353516,-216.6,-4574.5,10.984454154968262},{-1,2,1,-216.6,-4574.5,10.984454154968262,-302.9,-4594.6,10.290103912353516},{2,1,3,-302.9,-4594.6,10.290103912353516,-141,-4564.1,11.591924667358398},{-2,3,1,-141,-4564.1,11.591924667358398,-302.9,-4594.6,10.290103912353516},{3,1,4,-302.9,-4594.6,10.290103912353516,-111,-4654.4,6.872229099273682},{-3,4,1,-111,-4654.4,6.872229099273682,-302.9,-4594.6,10.290103912353516},{4,1,5,-302.9,-4594.6,10.290103912353516,-86.3,-4628.4,12.225244522094727},{-4,5,1,-86.3,-4628.4,12.225244522094727,-302.9,-4594.6,10.290103912353516},{6,1,7,-302.9,-4594.6,10.290103912353516,-6,-4654,11.633880615234375},{-6,7,1,-6,-4654,11.633880615234375,-302.9,-4594.6,10.290103912353516},{7,1,8,-302.9,-4594.6,10.290103912353516,45.9,-4696.3,8.924784660339355},{-7,8,1,45.9,-4696.3,8.924784660339355,-302.9,-4594.6,10.290103912353516},{8,1,9,-302.9,-4594.6,10.290103912353516,78.7,-4729.1,8.099431991577148},{-8,9,1,78.7,-4729.1,8.099431991577148,-302.9,-4594.6,10.290103912353516},{10,1,11,-302.9,-4594.6,10.290103912353516,202.9,-4720.2,4.795889854431152},{-10,11,1,202.9,-4720.2,4.795889854431152,-302.9,-4594.6,10.290103912353516},{11,2,3,-216.6,-4574.5,10.984454154968262,-141,-4564.1,11.591924667358398},{-11,3,2,-141,-4564.1,11.591924667358398,-216.6,-4574.5,10.984454154968262},{12,2,4,-216.6,-4574.5,10.984454154968262,-111,-4654.4,6.872229099273682},{-12,4,2,-111,-4654.4,6.872229099273682,-216.6,-4574.5,10.984454154968262},{13,2,5,-216.6,-4574.5,10.984454154968262,-86.3,-4628.4,12.225244522094727},{-13,5,2,-86.3,-4628.4,12.225244522094727,-216.6,-4574.5,10.984454154968262},{15,2,7,-216.6,-4574.5,10.984454154968262,-6,-4654,11.633880615234375},{-15,7,2,-6,-4654,11.633880615234375,-216.6,-4574.5,10.984454154968262},{16,2,8,-216.6,-4574.5,10.984454154968262,45.9,-4696.3,8.924784660339355},{-16,8,2,45.9,-4696.3,8.924784660339355,-216.6,-4574.5,10.984454154968262},{17,2,9,-216.6,-4574.5,10.984454154968262,78.7,-4729.1,8.099431991577148},{-17,9,2,78.7,-4729.1,8.099431991577148,-216.6,-4574.5,10.984454154968262},{19,2,11,-216.6,-4574.5,10.984454154968262,202.9,-4720.2,4.795889854431152},{-19,11,2,202.9,-4720.2,4.795889854431152,-216.6,-4574.5,10.984454154968262},{20,3,4,-141,-4564.1,11.591924667358398,-111,-4654.4,6.872229099273682},{-20,4,3,-111,-4654.4,6.872229099273682,-141,-4564.1,11.591924667358398},{21,3,5,-141,-4564.1,11.591924667358398,-86.3,-4628.4,12.225244522094727},{-21,5,3,-86.3,-4628.4,12.225244522094727,-141,-4564.1,11.591924667358398},{23,3,7,-141,-4564.1,11.591924667358398,-6,-4654,11.633880615234375},{-23,7,3,-6,-4654,11.633880615234375,-141,-4564.1,11.591924667358398},{24,3,8,-141,-4564.1,11.591924667358398,45.9,-4696.3,8.924784660339355},{-24,8,3,45.9,-4696.3,8.924784660339355,-141,-4564.1,11.591924667358398},{25,3,9,-141,-4564.1,11.591924667358398,78.7,-4729.1,8.099431991577148},{-25,9,3,78.7,-4729.1,8.099431991577148,-141,-4564.1,11.591924667358398},{27,3,11,-141,-4564.1,11.591924667358398,202.9,-4720.2,4.795889854431152},{-27,11,3,202.9,-4720.2,4.795889854431152,-141,-4564.1,11.591924667358398},{28,4,5,-111,-4654.4,6.872229099273682,-86.3,-4628.4,12.225244522094727},{-28,5,4,-86.3,-4628.4,12.225244522094727,-111,-4654.4,6.872229099273682},{30,4,7,-111,-4654.4,6.872229099273682,-6,-4654,11.633880615234375},{-30,7,4,-6,-4654,11.633880615234375,-111,-4654.4,6.872229099273682},{31,4,8,-111,-4654.4,6.872229099273682,45.9,-4696.3,8.924784660339355},{-31,8,4,45.9,-4696.3,8.924784660339355,-111,-4654.4,6.872229099273682},{32,4,9,-111,-4654.4,6.872229099273682,78.7,-4729.1,8.099431991577148},{-32,9,4,78.7,-4729.1,8.099431991577148,-111,-4654.4,6.872229099273682},{34,4,11,-111,-4654.4,6.872229099273682,202.9,-4720.2,4.795889854431152},{-34,11,4,202.9,-4720.2,4.795889854431152,-111,-4654.4,6.872229099273682},{36,5,7,-86.3,-4628.4,12.225244522094727,-6,-4654,11.633880615234375},{-36,7,5,-6,-4654,11.633880615234375,-86.3,-4628.4,12.225244522094727},{37,5,8,-86.3,-4628.4,12.225244522094727,45.9,-4696.3,8.924784660339355},{-37,8,5,45.9,-4696.3,8.924784660339355,-86.3,-4628.4,12.225244522094727},{38,5,9,-86.3,-4628.4,12.225244522094727,78.7,-4729.1,8.099431991577148},{-38,9,5,78.7,-4729.1,8.099431991577148,-86.3,-4628.4,12.225244522094727},{40,5,11,-86.3,-4628.4,12.225244522094727,202.9,-4720.2,4.795889854431152},{-40,11,5,202.9,-4720.2,4.795889854431152,-86.3,-4628.4,12.225244522094727},{46,7,8,-6,-4654,11.633880615234375,45.9,-4696.3,8.924784660339355},{-46,8,7,45.9,-4696.3,8.924784660339355,-6,-4654,11.633880615234375},{47,7,9,-6,-4654,11.633880615234375,78.7,-4729.1,8.099431991577148},{-47,9,7,78.7,-4729.1,8.099431991577148,-6,-4654,11.633880615234375},{49,7,11,-6,-4654,11.633880615234375,202.9,-4720.2,4.795889854431152},{-49,11,7,202.9,-4720.2,4.795889854431152,-6,-4654,11.633880615234375},{50,8,9,45.9,-4696.3,8.924784660339355,78.7,-4729.1,8.099431991577148},{-50,9,8,78.7,-4729.1,8.099431991577148,45.9,-4696.3,8.924784660339355},{52,8,11,45.9,-4696.3,8.924784660339355,202.9,-4720.2,4.795889854431152},{-52,11,8,202.9,-4720.2,4.795889854431152,45.9,-4696.3,8.924784660339355},{54,9,11,78.7,-4729.1,8.099431991577148,202.9,-4720.2,4.795889854431152},{-54,11,9,202.9,-4720.2,4.795889854431152,78.7,-4729.1,8.099431991577148}}
local old={
["1:Alliance:false"]={"routed",97.540384820698,14,14,true},
["1:Alliance:true"]={"routed",97.540384820698,14,14,true},
["1:Horde:false"]={"routed",97.540384820698,14,14,true},
["1:Horde:true"]={"routed",97.540384820698,14,14,true},
["-1:Alliance:false"]={"routed",82.899215920398,21,20,false},
["-1:Alliance:true"]={"routed",86.196441791045,21,20,true},
["-1:Horde:false"]={"routed",82.899215920398,21,20,false},
["-1:Horde:true"]={"routed",86.196441791045,21,20,true},
["2:Alliance:false"]={"routed",176.41231737966,28,30,true},
["2:Alliance:true"]={"routed",176.41231737966,28,30,true},
["2:Horde:false"]={"routed",176.41231737966,28,30,true},
["2:Horde:true"]={"routed",176.41231737966,28,30,true},
["-2:Alliance:false"]={"arrival",-1,0,0,false},
["-2:Alliance:true"]={"routed",169.09565771144,39,40,true},
["-2:Horde:false"]={"arrival",-1,0,0,false},
["-2:Horde:true"]={"routed",169.09565771144,39,40,true},
["3:Alliance:false"]={"routed",224.01880692779,14,26,true},
["3:Alliance:true"]={"routed",224.01880692779,14,26,true},
["3:Horde:false"]={"routed",224.01880692779,14,26,true},
["3:Horde:true"]={"routed",224.01880692779,14,26,true},
["-3:Alliance:false"]={"routed",38.435247761194,9,8,false},
["-3:Alliance:true"]={"routed",223.45130348259,45,52,true},
["-3:Horde:false"]={"routed",38.435247761194,9,8,false},
["-3:Horde:true"]={"routed",223.45130348259,45,52,true},
["4:Alliance:false"]={"routed",231.08667794475,20,24,true},
["4:Alliance:true"]={"routed",231.08667794475,20,24,true},
["4:Horde:false"]={"routed",231.08667794475,20,24,true},
["4:Horde:true"]={"routed",231.08667794475,20,24,true},
["-4:Alliance:false"]={"arrival",-1,0,0,false},
["-4:Alliance:true"]={"routed",228.11427661692,39,54,true},
["-4:Horde:false"]={"arrival",-1,0,0,false},
["-4:Horde:true"]={"routed",228.11427661692,39,54,true},
["6:Alliance:false"]={"routed",323.55468347474,22,36,true},
["6:Alliance:true"]={"routed",323.55468347474,22,36,true},
["6:Horde:false"]={"routed",323.55468347474,22,36,true},
["6:Horde:true"]={"routed",323.55468347474,22,36,true},
["-6:Alliance:false"]={"routed",323.55468347472,12,26,true},
["-6:Alliance:true"]={"routed",323.55468347472,12,26,true},
["-6:Horde:false"]={"routed",323.55468347472,12,26,true},
["-6:Horde:true"]={"routed",323.55468347472,12,26,true},
["7:Alliance:false"]={"routed",393.71178835503,16,40,true},
["7:Alliance:true"]={"routed",393.71178835503,16,40,true},
["7:Horde:false"]={"routed",393.71178835503,16,40,true},
["7:Horde:true"]={"routed",393.71178835503,16,40,true},
["-7:Alliance:false"]={"routed",52.989898507463,11,10,false},
["-7:Alliance:true"]={"routed",381.85526766169,39,86,true},
["-7:Horde:false"]={"routed",52.989898507463,11,10,false},
["-7:Horde:true"]={"routed",381.85526766169,39,86,true},
["8:Alliance:false"]={"routed",437.90596217919,16,48,true},
["8:Alliance:true"]={"routed",437.90596217919,16,48,true},
["8:Horde:false"]={"routed",437.90596217919,16,48,true},
["8:Horde:true"]={"routed",437.90596217919,16,48,true},
["-8:Alliance:false"]={"arrival",-1,0,0,false},
["-8:Alliance:true"]={"routed",430.18219303483,39,94,true},
["-8:Horde:false"]={"arrival",-1,0,0,false},
["-8:Horde:true"]={"routed",430.18219303483,39,94,true},
["10:Alliance:false"]={"routed",558.7884954097,34,76,true},
["10:Alliance:true"]={"routed",558.7884954097,34,76,true},
["10:Horde:false"]={"routed",558.7884954097,34,76,true},
["10:Horde:true"]={"routed",558.7884954097,34,76,true},
["-10:Alliance:false"]={"arrival",-1,0,0,false},
["-10:Alliance:true"]={"routed",550.95092537313,39,126,true},
["-10:Horde:false"]={"arrival",-1,0,0,false},
["-10:Horde:true"]={"routed",550.95092537313,39,126,true},
["11:Alliance:false"]={"routed",82.899215920398,21,20,true},
["11:Alliance:true"]={"routed",82.899215920398,21,20,true},
["11:Horde:false"]={"routed",82.899215920398,21,20,true},
["11:Horde:true"]={"routed",82.899215920398,21,20,true},
["-11:Alliance:false"]={"routed",82.899215920398,21,20,true},
["-11:Alliance:true"]={"routed",82.899215920398,21,20,true},
["-11:Horde:false"]={"routed",82.899215920398,21,20,true},
["-11:Horde:true"]={"routed",82.899215920398,21,20,true},
["12:Alliance:false"]={"routed",153.74099104478,33,32,true},
["12:Alliance:true"]={"routed",153.74099104478,33,32,true},
["12:Horde:false"]={"routed",153.74099104478,33,32,true},
["12:Horde:true"]={"routed",153.74099104478,33,32,true},
["-12:Alliance:false"]={"routed",153.74099104478,33,32,true},
["-12:Alliance:true"]={"routed",153.74099104478,33,32,true},
["-12:Horde:false"]={"routed",153.74099104478,33,32,true},
["-12:Horde:true"]={"routed",153.74099104478,33,32,true},
["13:Alliance:false"]={"routed",158.4039641791,35,34,true},
["13:Alliance:true"]={"routed",158.4039641791,35,34,true},
["13:Horde:false"]={"routed",158.4039641791,35,34,true},
["13:Horde:true"]={"routed",158.4039641791,35,34,true},
["-13:Alliance:false"]={"routed",158.4039641791,35,34,true},
["-13:Alliance:true"]={"routed",158.4039641791,35,34,true},
["-13:Horde:false"]={"routed",158.4039641791,35,34,true},
["-13:Horde:true"]={"routed",158.4039641791,35,34,true},
["15:Alliance:false"]={"routed",82.899215920398,21,20,false},
["15:Alliance:true"]={"routed",239.93743283582,39,52,true},
["15:Horde:false"]={"routed",82.899215920398,21,20,false},
["15:Horde:true"]={"routed",239.93743283582,39,52,true},
["-15:Alliance:false"]={"routed",245.50392863954,22,30,true},
["-15:Alliance:true"]={"routed",245.50392863954,22,30,true},
["-15:Horde:false"]={"routed",245.50392863954,22,30,true},
["-15:Horde:true"]={"routed",245.50392863954,22,30,true},
["16:Alliance:false"]={"routed",312.14495522388,39,66,true},
["16:Alliance:true"]={"routed",312.14495522388,39,66,true},
["16:Horde:false"]={"routed",312.14495522388,39,66,true},
["16:Horde:true"]={"routed",312.14495522388,39,66,true},
["-16:Alliance:false"]={"routed",312.14495522388,39,66,true},
["-16:Alliance:true"]={"routed",312.14495522388,39,66,true},
["-16:Horde:false"]={"routed",312.14495522388,39,66,true},
["-16:Horde:true"]={"routed",312.14495522388,39,66,true},
["17:Alliance:false"]={"routed",360.47188059701,39,74,true},
["17:Alliance:true"]={"routed",360.47188059701,39,74,true},
["17:Horde:false"]={"routed",360.47188059701,39,74,true},
["17:Horde:true"]={"routed",360.47188059701,39,74,true},
["-17:Alliance:false"]={"routed",360.47188059701,39,74,true},
["-17:Alliance:true"]={"routed",360.47188059701,39,74,true},
["-17:Horde:false"]={"routed",360.47188059701,39,74,true},
["-17:Horde:true"]={"routed",360.47188059701,39,74,true},
["19:Alliance:false"]={"routed",481.24061293532,39,106,true},
["19:Alliance:true"]={"routed",481.24061293532,39,106,true},
["19:Horde:false"]={"routed",481.24061293532,39,106,true},
["19:Horde:true"]={"routed",481.24061293532,39,106,true},
["-19:Alliance:false"]={"routed",481.24061293532,39,106,true},
["-19:Alliance:true"]={"routed",481.24061293532,39,106,true},
["-19:Horde:false"]={"routed",481.24061293532,39,106,true},
["-19:Horde:true"]={"routed",481.24061293532,39,106,true},
["20:Alliance:false"]={"routed",100.75109253731,23,22,true},
["20:Alliance:true"]={"routed",100.75109253731,23,22,true},
["20:Horde:false"]={"routed",100.75109253731,23,22,true},
["20:Horde:true"]={"routed",100.75109253731,23,22,true},
["-20:Alliance:false"]={"routed",100.75109253731,23,22,true},
["-20:Alliance:true"]={"routed",100.75109253731,23,22,true},
["-20:Horde:false"]={"routed",100.75109253731,23,22,true},
["-20:Horde:true"]={"routed",100.75109253731,23,22,true},
["21:Alliance:false"]={"routed",86.762173134328,17,16,true},
["21:Alliance:true"]={"routed",86.762173134328,17,16,true},
["21:Horde:false"]={"routed",86.762173134328,17,16,true},
["21:Horde:true"]={"routed",86.762173134328,17,16,true},
["-21:Alliance:false"]={"routed",86.762173134328,17,16,true},
["-21:Alliance:true"]={"routed",86.762173134328,17,16,true},
["-21:Horde:false"]={"routed",86.762173134328,17,16,true},
["-21:Horde:true"]={"routed",86.762173134328,17,16,true},
["23:Alliance:false"]={"arrival",-1,0,0,false},
["23:Alliance:true"]={"routed",163.63266865672,33,32,true},
["23:Horde:false"]={"arrival",-1,0,0,false},
["23:Horde:true"]={"routed",163.63266865672,33,32,true},
["-23:Alliance:false"]={"routed",174.37586119848,24,24,true},
["-23:Alliance:true"]={"routed",174.37586119848,24,24,true},
["-23:Horde:false"]={"routed",174.37586119848,24,24,true},
["-23:Horde:true"]={"routed",174.37586119848,24,24,true},
["24:Alliance:false"]={"routed",235.84019104478,39,46,true},
["24:Alliance:true"]={"routed",235.84019104478,39,46,true},
["24:Horde:false"]={"routed",235.84019104478,39,46,true},
["24:Horde:true"]={"routed",235.84019104478,39,46,true},
["-24:Alliance:false"]={"routed",235.84019104478,39,46,true},
["-24:Alliance:true"]={"routed",235.84019104478,39,46,true},
["-24:Horde:false"]={"routed",235.84019104478,39,46,true},
["-24:Horde:true"]={"routed",235.84019104478,39,46,true},
["25:Alliance:false"]={"routed",284.16711641791,39,54,true},
["25:Alliance:true"]={"routed",284.16711641791,39,54,true},
["25:Horde:false"]={"routed",284.16711641791,39,54,true},
["25:Horde:true"]={"routed",284.16711641791,39,54,true},
["-25:Alliance:false"]={"routed",284.16711641791,39,54,true},
["-25:Alliance:true"]={"routed",284.16711641791,39,54,true},
["-25:Horde:false"]={"routed",284.16711641791,39,54,true},
["-25:Horde:true"]={"routed",284.16711641791,39,54,true},
["27:Alliance:false"]={"routed",404.93584875622,39,86,true},
["27:Alliance:true"]={"routed",404.93584875622,39,86,true},
["27:Horde:false"]={"routed",404.93584875622,39,86,true},
["27:Horde:true"]={"routed",404.93584875622,39,86,true},
["-27:Alliance:false"]={"routed",404.93584875622,39,86,true},
["-27:Alliance:true"]={"routed",404.93584875622,39,86,true},
["-27:Horde:false"]={"routed",404.93584875622,39,86,true},
["-27:Horde:true"]={"routed",404.93584875622,39,86,true},
["28:Alliance:false"]={"routed",38.435247761194,9,8,true},
["28:Alliance:true"]={"routed",38.435247761194,9,8,true},
["28:Horde:false"]={"routed",38.435247761194,9,8,true},
["28:Horde:true"]={"routed",38.435247761194,9,8,true},
["-28:Alliance:false"]={"routed",38.435247761194,9,8,true},
["-28:Alliance:true"]={"routed",38.435247761194,9,8,true},
["-28:Horde:false"]={"routed",38.435247761194,9,8,true},
["-28:Horde:true"]={"routed",38.435247761194,9,8,true},
["30:Alliance:false"]={"routed",38.435247761194,9,8,false},
["30:Alliance:true"]={"routed",103.48258706468,27,26,true},
["30:Horde:false"]={"routed",38.435247761194,9,8,false},
["30:Horde:true"]={"routed",103.48258706468,27,26,true},
["-30:Alliance:false"]={"routed",114.39982341628,18,18,true},
["-30:Alliance:true"]={"routed",114.39982341628,18,18,true},
["-30:Horde:false"]={"routed",114.39982341628,18,18,true},
["-30:Horde:true"]={"routed",114.39982341628,18,18,true},
["31:Alliance:false"]={"routed",172.39288358209,41,40,true},
["31:Alliance:true"]={"routed",172.39288358209,41,40,true},
["31:Horde:false"]={"routed",172.39288358209,41,40,true},
["31:Horde:true"]={"routed",172.39288358209,41,40,true},
["-31:Alliance:false"]={"routed",172.39288358209,39,40,true},
["-31:Alliance:true"]={"routed",172.39288358209,39,40,true},
["-31:Horde:false"]={"routed",172.39288358209,39,40,true},
["-31:Horde:true"]={"routed",172.39288358209,39,40,true},
["32:Alliance:false"]={"routed",220.71980895522,41,48,true},
["32:Alliance:true"]={"routed",220.71980895522,41,48,true},
["32:Horde:false"]={"routed",220.71980895522,41,48,true},
["32:Horde:true"]={"routed",220.71980895522,41,48,true},
["-32:Alliance:false"]={"routed",220.71980895522,39,48,true},
["-32:Alliance:true"]={"routed",220.71980895522,39,48,true},
["-32:Horde:false"]={"routed",220.71980895522,39,48,true},
["-32:Horde:true"]={"routed",220.71980895522,39,48,true},
["34:Alliance:false"]={"routed",341.48854129353,41,80,true},
["34:Alliance:true"]={"routed",341.48854129353,41,80,true},
["34:Horde:false"]={"routed",341.48854129353,41,80,true},
["34:Horde:true"]={"routed",341.48854129353,41,80,true},
["-34:Alliance:false"]={"routed",341.48854129353,39,80,true},
["-34:Alliance:true"]={"routed",341.48854129353,39,80,true},
["-34:Horde:false"]={"routed",341.48854129353,39,80,true},
["-34:Horde:true"]={"routed",341.48854129353,39,80,true},
["36:Alliance:false"]={"arrival",-1,0,0,false},
["36:Alliance:true"]={"routed",81.533468656716,19,18,true},
["36:Horde:false"]={"arrival",-1,0,0,false},
["36:Horde:true"]={"routed",81.533468656716,19,18,true},
["-36:Alliance:false"]={"provider_missing",-1,0,0,false},
["-36:Alliance:true"]={"provider_missing",-1,0,0,false},
["-36:Horde:false"]={"provider_missing",-1,0,0,false},
["-36:Horde:true"]={"provider_missing",-1,0,0,false},
["37:Alliance:false"]={"routed",153.74099104478,33,32,true},
["37:Alliance:true"]={"routed",153.74099104478,33,32,true},
["37:Horde:false"]={"routed",153.74099104478,33,32,true},
["37:Horde:true"]={"routed",153.74099104478,33,32,true},
["-37:Alliance:false"]={"routed",153.74099104478,33,32,true},
["-37:Alliance:true"]={"routed",153.74099104478,33,32,true},
["-37:Horde:false"]={"routed",153.74099104478,33,32,true},
["-37:Horde:true"]={"routed",153.74099104478,33,32,true},
["38:Alliance:false"]={"routed",202.06791641791,39,40,true},
["38:Alliance:true"]={"routed",202.06791641791,39,40,true},
["38:Horde:false"]={"routed",202.06791641791,39,40,true},
["38:Horde:true"]={"routed",202.06791641791,39,40,true},
["-38:Alliance:false"]={"routed",202.06791641791,39,40,true},
["-38:Alliance:true"]={"routed",202.06791641791,39,40,true},
["-38:Horde:false"]={"routed",202.06791641791,39,40,true},
["-38:Horde:true"]={"routed",202.06791641791,39,40,true},
["40:Alliance:false"]={"routed",322.83664875622,39,72,true},
["40:Alliance:true"]={"routed",322.83664875622,39,72,true},
["40:Horde:false"]={"routed",322.83664875622,39,72,true},
["40:Horde:true"]={"routed",322.83664875622,39,72,true},
["-40:Alliance:false"]={"routed",322.83664875622,39,72,true},
["-40:Alliance:true"]={"routed",322.83664875622,39,72,true},
["-40:Horde:false"]={"routed",322.83664875622,39,72,true},
["-40:Horde:true"]={"routed",322.83664875622,39,72,true},
["46:Alliance:false"]={"provider_missing",-1,0,0,false},
["46:Alliance:true"]={"provider_missing",-1,0,0,false},
["46:Horde:false"]={"provider_missing",-1,0,0,false},
["46:Horde:true"]={"provider_missing",-1,0,0,false},
["-46:Alliance:false"]={"routed",52.989898507463,11,10,false},
["-46:Alliance:true"]={"routed",68.910296517413,15,14,true},
["-46:Horde:false"]={"routed",52.989898507463,11,10,false},
["-46:Horde:true"]={"routed",68.910296517413,15,14,true},
["47:Alliance:false"]={"routed",116.71125607817,14,14,true},
["47:Alliance:true"]={"routed",116.71125607817,14,14,true},
["47:Horde:false"]={"routed",116.71125607817,14,14,true},
["47:Horde:true"]={"routed",116.71125607817,14,14,true},
["-47:Alliance:false"]={"arrival",-1,0,0,false},
["-47:Alliance:true"]={"routed",117.23722189055,23,22,true},
["-47:Horde:false"]={"arrival",-1,0,0,false},
["-47:Horde:true"]={"routed",117.23722189055,23,22,true},
["49:Alliance:false"]={"routed",237.59377173508,26,30,true},
["49:Alliance:true"]={"routed",237.59377173508,26,30,true},
["49:Horde:false"]={"routed",237.59377173508,26,30,true},
["49:Horde:true"]={"routed",237.59377173508,26,30,true},
["-49:Alliance:false"]={"arrival",-1,0,0,false},
["-49:Alliance:true"]={"routed",238.00595422886,39,54,true},
["-49:Horde:false"]={"arrival",-1,0,0,false},
["-49:Horde:true"]={"routed",238.00595422886,39,54,true},
["50:Alliance:false"]={"routed",52.989898507463,11,10,true},
["50:Alliance:true"]={"routed",52.989898507463,11,10,true},
["50:Horde:false"]={"routed",52.989898507463,11,10,true},
["50:Horde:true"]={"routed",52.989898507463,11,10,true},
["-50:Alliance:false"]={"routed",52.989898507463,11,10,true},
["-50:Alliance:true"]={"routed",52.989898507463,11,10,true},
["-50:Horde:false"]={"routed",52.989898507463,11,10,true},
["-50:Horde:true"]={"routed",52.989898507463,11,10,true},
["52:Alliance:false"]={"routed",169.09565771144,39,40,true},
["52:Alliance:true"]={"routed",169.09565771144,39,40,true},
["52:Horde:false"]={"routed",169.09565771144,39,40,true},
["52:Horde:true"]={"routed",169.09565771144,39,40,true},
["-52:Alliance:false"]={"routed",169.09565771144,39,40,true},
["-52:Alliance:true"]={"routed",169.09565771144,39,40,true},
["-52:Horde:false"]={"routed",169.09565771144,39,40,true},
["-52:Horde:true"]={"routed",169.09565771144,39,40,true},
["54:Alliance:false"]={"routed",133.9576358209,33,32,true},
["54:Alliance:true"]={"routed",133.9576358209,33,32,true},
["54:Horde:false"]={"routed",133.9576358209,33,32,true},
["54:Horde:true"]={"routed",133.9576358209,33,32,true},
["-54:Alliance:false"]={"routed",133.9576358209,33,32,true},
["-54:Alliance:true"]={"routed",133.9576358209,33,32,true},
["-54:Horde:false"]={"routed",133.9576358209,33,32,true},
["-54:Horde:true"]={"routed",133.9576358209,33,32,true}
}
local new={["-36:Alliance:true"]=93.10264646028045,["-36:Horde:true"]=93.10264646028045,["46:Alliance:true"]=72.51708335096512,["46:Horde:true"]=72.51708335096512,["-36:Alliance:false"]=93.10264646028045,["46:Alliance:false"]=72.51708335096512,["-36:Horde:false"]=93.10264646028045,["46:Horde:false"]=72.51708335096512}
local gained=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1425,position=onMap(1425,tx,ty)} end end
objective={{type="item",itemID=3900,objectiveID=380447,numFulfilled=1,numRequired=12,finished=false,text="Pupellyverbos Port 1/12"}}
for _,r in ipairs(rows) do
 local routeIndex,fromIndex,toIndex
 routeIndex,fromIndex,toIndex,x,y,z,tx,ty=unpack(r)
 for _,s in ipairs({"Alliance","Horde"})do
  side=s
  for _,pin in ipairs({false,true})do
   mode=pin;native=not pin;ready=false;onQuest=true
   AT.CancelQuestWalking();t=t+40;update()
   local M,W=painted()
   local path=AT.snapshot and AT.snapshot.path
   local selected=AT.snapshot and AT.snapshot.selected
   local txExpected,tyExpected=norm(1425,tx,ty)
   local exact=selected and selected.map==1425 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
   local k=routeIndex..":"..s..":"..tostring(mode)
   local baseline=assert(old[k])
   if new[k] then
    assert(AT.worldStatus=="routed" and path and exact and M>0 and W>0 and math.abs(path.yards-new[k])<.02,
       "missing grog route not restored "..k..": "..tostring(AT.worldStatus).." "..tostring(path and path.yards))
    assert(not pin or AT.GetWalkingNavigationID()==-1)
    assert(pin or path.questSurveyPhase=="lost-grog" and AT.IsQuestSurveyPhaseCurrent(path))
    for i=2,#path.waypoints do assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]),"crossed hostile area") end
    gained=gained+1
   else
    assert(AT.worldStatus==baseline[1] and (not not exact)==baseline[5] and M==baseline[3] and W==baseline[4] and math.abs((path and path.yards or -1)-baseline[2])<.001,
       "unselected route changed "..k..": "..tostring(AT.worldStatus))
   end
  end
 end
end

assert(gained==8)
print("PASS 8 new Hinterlands Lost Grog route cases; 280 preserved baseline outcomes, both maps")
do
 -- First common missing direction (-36) has independent valid quest
 -- and manual proofs, so it exercises the two modes without fixtures
 -- turning an unsafe straight-line fallback into a passing check.
 local here
 for _,r in ipairs(rows) do if r[1]==-36 then here=r;break end end
 assert(here)
 x,y,z,tx,ty=here[4],here[5],here[6],here[7],here[8]
 side,id="Alliance",580
 mode,native,ready,onQuest=false,true,false,true
 objective={{type="item",itemID=3900,objectiveID=380447,numRequired=12,numFulfilled=3,finished=false,text="Pupellyverbos Port 3/12"}}
 AT.CancelQuestWalking();t=t+40;update()
 local p=assert(AT.snapshot.path)
 assert(p.questSurveyPhase=="lost-grog" and AT.IsQuestSurveyPhaseCurrent(p))
 local function withdrawn()
  t=t+40;update()
  assert(not AT.IsQuestSurveyPhaseCurrent(p),"obsolete verified quest route not invalidated")
  local path=AT.snapshot and AT.snapshot.path
  assert(not path or path.questSurveyPhase~="lost-grog","obsolete surveyed geometry survived withdrawal")
 end
 objective[1].objectiveID=380448;withdrawn()
 objective[1].objectiveID=380447;objective[1].finished=true;withdrawn()
 objective[1].finished=false;onQuest=false;withdrawn()
 onQuest=true;ready=false
 mode=true;native=false
 AT.CancelQuestWalking();t=t+40;update()
 assert(AT.snapshot.path and AT.GetWalkingNavigationID()==-1,"manual route did not recover")
 local function guard(label)
  AT.CancelQuestWalking();t=t+40;update()
  local M,W=painted()
  assert(not (AT.snapshot and AT.snapshot.path) and M==0 and W==0,label.." admitted unverified route")
 end
 local originalZ=z;z=z+30;guard("wrong height");z=originalZ
 indoors=true;guard("indoors");indoors=false
 instance=true;guard("instance");instance=false
 clientBuild="71140";guard("wrong build");clientBuild="71139"
 side="Unknown";guard("unknown faction");side="Alliance"
 local originalTX=tx;tx=tx+1;guard("unproved pin offset");tx=originalTX
end
print("PASS Lost Grog phase withdrawal and six manual scope guards")
