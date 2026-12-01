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

local examples={{3,99128,1,2,-9532.4,-385.9,57.94823455810547,-9544.5,-221.7,62.06411361694336,{{285,479405,7,1},{735,479404,4,1}}},{4,99128,2,1,-9544.5,-221.7,62.06411361694336,-9532.4,-385.9,57.94823455810547,{{285,479405,7,1},{735,479404,4,1}}},{5,99128,1,2,-9541.3,-224.5,61.289363861083984,-9553.6,-358.2,63.2524528503418,{{285,479405,7,1},{735,479404,4,1}}},{6,99128,2,1,-9553.6,-358.2,63.2524528503418,-9541.3,-224.5,61.289363861083984,{{285,479405,7,1},{735,479404,4,1}}},{9,99128,1,2,-9532.4,-385.9,57.94823455810547,-9543.9,-290.9,60.04108810424805,{{285,479405,7,1},{735,479404,4,1}}},{10,99128,2,1,-9543.9,-290.9,60.04108810424805,-9532.4,-385.9,57.94823455810547,{{285,479405,7,1},{735,479404,4,1}}},{11,99130,1,2,-9933.8,40.2,32.71449279785156,-9886,396.1,35.268272399902344,{{286215,479454,6,0},{286214,479453,18,0}}},{12,99130,2,1,-9886,396.1,35.268272399902344,-9933.8,40.2,32.71449279785156,{{286215,479454,6,0},{286214,479453,18,0}}},{13,99130,1,2,-9933.8,40.2,32.71449279785156,-9904.5,390.7,35.29094696044922,{{286215,479454,6,0},{286214,479453,18,0}}},{14,99130,2,1,-9904.5,390.7,35.29094696044922,-9933.8,40.2,32.71449279785156,{{286215,479454,6,0},{286214,479453,18,0}}},{15,99130,1,2,-10018.4,85.5,33.9106330871582,-9886,396.1,35.268272399902344,{{286215,479454,6,0},{286214,479453,18,0}}},{16,99130,2,1,-9886,396.1,35.268272399902344,-10018.4,85.5,33.9106330871582,{{286215,479454,6,0},{286214,479453,18,0}}},{17,99130,1,2,-10018.4,85.5,33.9106330871582,-9904.5,390.7,35.29094696044922,{{286215,479454,6,0},{286214,479453,18,0}}},{18,99130,2,1,-9904.5,390.7,35.29094696044922,-10018.4,85.5,33.9106330871582,{{286215,479454,6,0},{286214,479453,18,0}}},{19,99130,1,2,-9996.4,94.4,35.215606689453125,-9886,396.1,35.268272399902344,{{286215,479454,6,0},{286214,479453,18,0}}},{20,99130,2,1,-9886,396.1,35.268272399902344,-9996.4,94.4,35.215606689453125,{{286215,479454,6,0},{286214,479453,18,0}}},{21,99130,1,2,-9965.9,88,33.37440872192383,-9886,396.1,35.268272399902344,{{286215,479454,6,0},{286214,479453,18,0}}},{22,99130,2,1,-9886,396.1,35.268272399902344,-9965.9,88,33.37440872192383,{{286215,479454,6,0},{286214,479453,18,0}}},{23,99130,1,2,-9996.4,94.4,35.215606689453125,-9904.5,390.7,35.29094696044922,{{286215,479454,6,0},{286214,479453,18,0}}},{24,99130,2,1,-9904.5,390.7,35.29094696044922,-9996.4,94.4,35.215606689453125,{{286215,479454,6,0},{286214,479453,18,0}}},{25,99130,1,2,-9955,85.7,33.00801086425781,-9904.5,390.7,35.29094696044922,{{286215,479454,6,0},{286214,479453,18,0}}},{26,99130,2,1,-9904.5,390.7,35.29094696044922,-9955,85.7,33.00801086425781,{{286215,479454,6,0},{286214,479453,18,0}}},{27,99130,1,2,-9933.8,40.2,32.71449279785156,-9925.2,348.7,34.390830993652344,{{286215,479454,6,0},{286214,479453,18,0}}},{28,99130,2,1,-9925.2,348.7,34.390830993652344,-9933.8,40.2,32.71449279785156,{{286215,479454,6,0},{286214,479453,18,0}}},{29,99130,1,2,-9881.8,114.4,32.54416275024414,-9886,396.1,35.268272399902344,{{286215,479454,6,0},{286214,479453,18,0}}},{30,99130,2,1,-9886,396.1,35.268272399902344,-9881.8,114.4,32.54416275024414,{{286215,479454,6,0},{286214,479453,18,0}}},{31,99130,1,2,-10018.4,85.5,33.9106330871582,-9925.2,348.7,34.390830993652344,{{286215,479454,6,0},{286214,479453,18,0}}},{32,99130,2,1,-9925.2,348.7,34.390830993652344,-10018.4,85.5,33.9106330871582,{{286215,479454,6,0},{286214,479453,18,0}}},{33,99130,1,2,-9881.8,114.4,32.54416275024414,-9904.5,390.7,35.29094696044922,{{286215,479454,6,0},{286214,479453,18,0}}},{34,99130,2,1,-9904.5,390.7,35.29094696044922,-9881.8,114.4,32.54416275024414,{{286215,479454,6,0},{286214,479453,18,0}}},{35,99130,1,2,-9955,85.7,33.00801086425781,-9925.2,348.7,34.390830993652344,{{286215,479454,6,0},{286214,479453,18,0}}},{36,99130,2,1,-9925.2,348.7,34.390830993652344,-9955,85.7,33.00801086425781,{{286215,479454,6,0},{286214,479453,18,0}}},{37,99130,1,2,-9996.4,94.4,35.215606689453125,-9925.2,348.7,34.390830993652344,{{286215,479454,6,0},{286214,479453,18,0}}},{38,99130,2,1,-9925.2,348.7,34.390830993652344,-9996.4,94.4,35.215606689453125,{{286215,479454,6,0},{286214,479453,18,0}}},{39,99130,1,2,-9881.8,114.4,32.54416275024414,-9925.2,348.7,34.390830993652344,{{286215,479454,6,0},{286214,479453,18,0}}},{40,99130,2,1,-9925.2,348.7,34.390830993652344,-9881.8,114.4,32.54416275024414,{{286215,479454,6,0},{286214,479453,18,0}}},{41,99130,1,2,-9881.8,114.4,32.54416275024414,-10009,68.4,34.75904083251953,{{286215,479454,6,0},{286214,479453,18,0}}},{42,99130,2,1,-10009,68.4,34.75904083251953,-9881.8,114.4,32.54416275024414,{{286215,479454,6,0},{286214,479453,18,0}}},{45,99130,1,2,-9881.8,114.4,32.54416275024414,-9951.8,31.8,33.067726135253906,{{286215,479454,6,0},{286214,479453,18,0}}},{46,99130,2,1,-9951.8,31.8,33.067726135253906,-9881.8,114.4,32.54416275024414,{{286215,479454,6,0},{286214,479453,18,0}}},{49,99130,1,2,-9881.8,114.4,32.54416275024414,-9970.6,59.5,34.09769058227539,{{286215,479454,6,0},{286214,479453,18,0}}},{50,99130,2,1,-9970.6,59.5,34.09769058227539,-9881.8,114.4,32.54416275024414,{{286215,479454,6,0},{286214,479453,18,0}}}}

-- Official 71139 observation pairs: player kill-credit poses, not claimed creature spawns.
local expected={["3:Alliance:false"]={"routed",434.04515024876,91,90,99128,false},
["3:Alliance:true"]={"routed",162.50120597015,38,40,-1,true},
["4:Alliance:false"]={"routed",173.61617413762,24,28,99128,true},
["4:Alliance:true"]={"routed",173.61617413762,24,28,-1,true},
["5:Alliance:false"]={"routed",133.9576358209,33,32,99128,true},
["5:Alliance:true"]={"routed",133.9576358209,33,32,-1,true},
["6:Alliance:false"]={"routed",133.9576358209,33,32,99128,true},
["6:Alliance:true"]={"routed",133.9576358209,33,32,-1,true},
["9:Alliance:false"]={"routed",98.819613930348,24,24,99128,true},
["9:Alliance:true"]={"routed",98.819613930348,24,24,-1,true},
["10:Alliance:false"]={"routed",90.859414925373,23,22,99128,true},
["10:Alliance:true"]={"routed",90.859414925373,23,22,-1,true},
["11:Alliance:false"]={"routed",383.22101492537,39,88,99130,true},
["11:Alliance:true"]={"routed",383.22101492537,39,88,-1,true},
["12:Alliance:false"]={"routed",383.22101492537,39,88,99130,true},
["12:Alliance:true"]={"routed",383.22101492537,39,88,-1,true},
["13:Alliance:false"]={"routed",373.32933731343,39,88,99130,true},
["13:Alliance:true"]={"routed",373.32933731343,39,88,-1,true},
["14:Alliance:false"]={"routed",373.32933731343,41,88,99130,true},
["14:Alliance:true"]={"routed",373.32933731343,41,88,-1,true},
["15:Alliance:false"]={"routed",366.86443983215,28,66,99130,true},
["15:Alliance:true"]={"routed",366.86443983215,28,66,-1,true},
["16:Alliance:false"]={"arrival",0,0,0,99130,false},
["16:Alliance:true"]={"routed",358.54040199005,39,76,-1,true},
["17:Alliance:false"]={"routed",352.65984691257,18,42,99130,true},
["17:Alliance:true"]={"routed",352.65984691257,18,42,-1,true},
["18:Alliance:false"]={"arrival",0,0,0,99130,false},
["18:Alliance:true"]={"routed",348.64872437811,41,76,-1,true},
["19:Alliance:false"]={"routed",348.64872437811,39,76,99130,true},
["19:Alliance:true"]={"routed",348.64872437811,39,76,-1,true},
["20:Alliance:false"]={"routed",348.64872437811,39,76,99130,true},
["20:Alliance:true"]={"routed",348.64872437811,39,76,-1,true},
["21:Alliance:false"]={"routed",335.45982089552,39,76,99130,true},
["21:Alliance:true"]={"routed",335.45982089552,39,76,-1,true},
["22:Alliance:false"]={"routed",335.45982089552,39,76,99130,true},
["22:Alliance:true"]={"routed",335.45982089552,39,76,-1,true},
["23:Alliance:false"]={"routed",338.75704676617,39,76,99130,true},
["23:Alliance:true"]={"routed",338.75704676617,39,76,-1,true},
["24:Alliance:false"]={"routed",338.75704676617,41,76,99130,true},
["24:Alliance:true"]={"routed",338.75704676617,41,76,-1,true},
["25:Alliance:false"]={"routed",330.23111641791,39,78,99130,true},
["25:Alliance:true"]={"routed",330.23111641791,39,78,-1,true},
["26:Alliance:false"]={"routed",330.23111641791,41,78,99130,true},
["26:Alliance:true"]={"routed",330.23111641791,41,78,-1,true},
["27:Alliance:false"]={"routed",318.97369154229,39,76,99130,true},
["27:Alliance:true"]={"routed",318.97369154229,39,76,-1,true},
["28:Alliance:false"]={"routed",318.97369154229,39,76,99130,true},
["28:Alliance:true"]={"routed",318.97369154229,39,76,-1,true},
["29:Alliance:false"]={"routed",327.49962189055,43,74,99130,true},
["29:Alliance:true"]={"routed",327.49962189055,43,74,-1,true},
["30:Alliance:false"]={"routed",327.49962189055,41,74,99130,true},
["30:Alliance:true"]={"routed",327.49962189055,41,74,-1,true},
["31:Alliance:false"]={"routed",314.52636549076,20,48,99130,true},
["31:Alliance:true"]={"routed",314.52636549076,20,48,-1,true},
["32:Alliance:false"]={"routed",33.772274626866,7,6,99130,false},
["32:Alliance:true"]={"routed",294.29307860697,39,64,-1,true},
["33:Alliance:false"]={"routed",321.47090149254,39,70,99130,true},
["33:Alliance:true"]={"routed",321.47090149254,39,70,-1,true},
["34:Alliance:false"]={"routed",321.47090149254,41,70,99130,true},
["34:Alliance:true"]={"routed",321.47090149254,41,70,-1,true},
["35:Alliance:false"]={"routed",275.87547064677,39,66,99130,true},
["35:Alliance:true"]={"routed",275.87547064677,39,66,-1,true},
["36:Alliance:false"]={"routed",275.87547064677,39,66,99130,true},
["36:Alliance:true"]={"routed",275.87547064677,39,66,-1,true},
["37:Alliance:false"]={"routed",284.40140099502,39,64,99130,true},
["37:Alliance:true"]={"routed",284.40140099502,39,64,-1,true},
["38:Alliance:false"]={"routed",284.40140099502,39,64,99130,true},
["38:Alliance:true"]={"routed",284.40140099502,39,64,-1,true},
["39:Alliance:false"]={"routed",267.11525572139,39,58,99130,true},
["39:Alliance:true"]={"routed",267.11525572139,39,58,-1,true},
["40:Alliance:false"]={"routed",267.11525572139,39,58,99130,true},
["40:Alliance:true"]={"routed",267.11525572139,39,58,-1,true},
["41:Alliance:false"]={"routed",90.859414925373,23,22,99130,false},
["41:Alliance:true"]={"routed",135.88911442786,31,30,-1,true},
["42:Alliance:false"]={"routed",147.14653930348,33,32,99130,true},
["42:Alliance:true"]={"routed",147.14653930348,33,32,-1,true},
["45:Alliance:false"]={"routed",117.23722189055,23,22,99130,true},
["45:Alliance:true"]={"routed",117.23722189055,23,22,-1,true},
["46:Alliance:false"]={"routed",117.23722189055,23,22,99130,true},
["46:Alliance:true"]={"routed",117.23722189055,23,22,-1,true},
["49:Alliance:false"]={"routed",110.64277014925,23,22,99130,true},
["49:Alliance:true"]={"routed",110.64277014925,23,22,-1,true},
["50:Alliance:false"]={"routed",110.64277014925,23,22,99130,true},
["50:Alliance:true"]={"routed",110.64277014925,23,22,-1,true},
["3:Horde:false"]={"routed",434.04515024876,91,90,99128,false},
["3:Horde:true"]={"routed",162.50120597015,38,40,-1,true},
["4:Horde:false"]={"provider_missing",0,0,0,99128,false},
["4:Horde:true"]={"provider_missing",0,0,0,-1,false},
["5:Horde:false"]={"routed",133.9576358209,33,32,99128,true},
["5:Horde:true"]={"routed",133.9576358209,33,32,-1,true},
["6:Horde:false"]={"routed",133.9576358209,33,32,99128,true},
["6:Horde:true"]={"routed",133.9576358209,33,32,-1,true},
["9:Horde:false"]={"routed",98.819613930348,24,24,99128,true},
["9:Horde:true"]={"routed",98.819613930348,24,24,-1,true},
["10:Horde:false"]={"routed",90.859414925373,23,22,99128,true},
["10:Horde:true"]={"routed",90.859414925373,23,22,-1,true},
["11:Horde:false"]={"routed",383.22101492537,39,88,99130,true},
["11:Horde:true"]={"routed",383.22101492537,39,88,-1,true},
["12:Horde:false"]={"routed",383.22101492537,39,88,99130,true},
["12:Horde:true"]={"routed",383.22101492537,39,88,-1,true},
["13:Horde:false"]={"routed",373.32933731343,39,88,99130,true},
["13:Horde:true"]={"routed",373.32933731343,39,88,-1,true},
["14:Horde:false"]={"routed",373.32933731343,41,88,99130,true},
["14:Horde:true"]={"routed",373.32933731343,41,88,-1,true},
["15:Horde:false"]={"provider_missing",0,0,0,99130,false},
["15:Horde:true"]={"provider_missing",0,0,0,-1,false},
["16:Horde:false"]={"arrival",0,0,0,99130,false},
["16:Horde:true"]={"routed",358.54040199005,39,76,-1,true},
["17:Horde:false"]={"provider_missing",0,0,0,99130,false},
["17:Horde:true"]={"provider_missing",0,0,0,-1,false},
["18:Horde:false"]={"arrival",0,0,0,99130,false},
["18:Horde:true"]={"routed",348.64872437811,41,76,-1,true},
["19:Horde:false"]={"routed",348.64872437811,39,76,99130,true},
["19:Horde:true"]={"routed",348.64872437811,39,76,-1,true},
["20:Horde:false"]={"routed",348.64872437811,39,76,99130,true},
["20:Horde:true"]={"routed",348.64872437811,39,76,-1,true},
["21:Horde:false"]={"routed",335.45982089552,39,76,99130,true},
["21:Horde:true"]={"routed",335.45982089552,39,76,-1,true},
["22:Horde:false"]={"routed",335.45982089552,39,76,99130,true},
["22:Horde:true"]={"routed",335.45982089552,39,76,-1,true},
["23:Horde:false"]={"routed",338.75704676617,39,76,99130,true},
["23:Horde:true"]={"routed",338.75704676617,39,76,-1,true},
["24:Horde:false"]={"routed",338.75704676617,41,76,99130,true},
["24:Horde:true"]={"routed",338.75704676617,41,76,-1,true},
["25:Horde:false"]={"routed",330.23111641791,39,78,99130,true},
["25:Horde:true"]={"routed",330.23111641791,39,78,-1,true},
["26:Horde:false"]={"routed",330.23111641791,41,78,99130,true},
["26:Horde:true"]={"routed",330.23111641791,41,78,-1,true},
["27:Horde:false"]={"routed",318.97369154229,39,76,99130,true},
["27:Horde:true"]={"routed",318.97369154229,39,76,-1,true},
["28:Horde:false"]={"routed",318.97369154229,39,76,99130,true},
["28:Horde:true"]={"routed",318.97369154229,39,76,-1,true},
["29:Horde:false"]={"routed",327.49962189055,43,74,99130,true},
["29:Horde:true"]={"routed",327.49962189055,43,74,-1,true},
["30:Horde:false"]={"routed",327.49962189055,41,74,99130,true},
["30:Horde:true"]={"routed",327.49962189055,41,74,-1,true},
["31:Horde:false"]={"provider_missing",0,0,0,99130,false},
["31:Horde:true"]={"provider_missing",0,0,0,-1,false},
["32:Horde:false"]={"routed",33.772274626866,7,6,99130,false},
["32:Horde:true"]={"routed",294.29307860697,39,64,-1,true},
["33:Horde:false"]={"routed",321.47090149254,39,70,99130,true},
["33:Horde:true"]={"routed",321.47090149254,39,70,-1,true},
["34:Horde:false"]={"routed",321.47090149254,41,70,99130,true},
["34:Horde:true"]={"routed",321.47090149254,41,70,-1,true},
["35:Horde:false"]={"routed",275.87547064677,39,66,99130,true},
["35:Horde:true"]={"routed",275.87547064677,39,66,-1,true},
["36:Horde:false"]={"routed",275.87547064677,39,66,99130,true},
["36:Horde:true"]={"routed",275.87547064677,39,66,-1,true},
["37:Horde:false"]={"routed",284.40140099502,39,64,99130,true},
["37:Horde:true"]={"routed",284.40140099502,39,64,-1,true},
["38:Horde:false"]={"routed",284.40140099502,39,64,99130,true},
["38:Horde:true"]={"routed",284.40140099502,39,64,-1,true},
["39:Horde:false"]={"routed",267.11525572139,39,58,99130,true},
["39:Horde:true"]={"routed",267.11525572139,39,58,-1,true},
["40:Horde:false"]={"routed",267.11525572139,39,58,99130,true},
["40:Horde:true"]={"routed",267.11525572139,39,58,-1,true},
["41:Horde:false"]={"routed",90.859414925373,23,22,99130,false},
["41:Horde:true"]={"routed",135.88911442786,31,30,-1,true},
["42:Horde:false"]={"routed",147.14653930348,33,32,99130,true},
["42:Horde:true"]={"routed",147.14653930348,33,32,-1,true},
["45:Horde:false"]={"routed",117.23722189055,23,22,99130,true},
["45:Horde:true"]={"routed",117.23722189055,23,22,-1,true},
["46:Horde:false"]={"routed",117.23722189055,23,22,99130,true},
["46:Horde:true"]={"routed",117.23722189055,23,22,-1,true},
["49:Horde:false"]={"routed",110.64277014925,23,22,99130,true},
["49:Horde:true"]={"routed",110.64277014925,23,22,-1,true},
["50:Horde:false"]={"routed",110.64277014925,23,22,99130,true},
["50:Horde:true"]={"routed",110.64277014925,23,22,-1,true}}
local changed={[4]=true,[15]=true,[17]=true,[31]=true}
m,tm,mapShown,world=1429,1429,1429,0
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
 return AT.worldStatus,p and p.yards or 0,a,b,AT.GetWalkingNavigationID(),not not hit
end
local function guarded(q,srcX,srcY,targetX,targetY)
 local before={sample()}
 local j,found
 for k,l in ipairs(q.legs) do local a,b=l[1],l[2]
  if l.forwardOnly and not l.pinOnly and not l.questOnly and a[4]==srcX and a[5]==srcY and b[4]==targetX and b[5]==targetY then j=k;found=table.remove(q.legs,k);break end
 end
 assert(found,"exact Elwynn guard record missing")
 local prior={sample()}
 table.insert(q.legs,j,found)
 for i,a in ipairs(before) do assert(a==prior[i],"invalid signed-cell condition changed runtime output") end
end
for _,s in ipairs({"Alliance","Horde"}) do side=s
 for _,row in ipairs(examples) do
  local i,priorIndex,activeIndex,targetZ,units
  i,id,priorIndex,activeIndex,x,y,z,tx,ty,targetZ,units=unpack(row)
  for _,pin in ipairs({false,true}) do
   pinned=pin; native=not pin; objective={}
   for j,unit in ipairs(units) do objective[j]={type=unit[4]==1 and "monster" or "item",creatureID=unit[4]==1 and unit[1] or nil,itemID=unit[4]==0 and unit[1] or nil,objectiveID=unit[2],numRequired=unit[3],finished=j~=activeIndex,text="Monsters slain"} end
   assert(objective[priorIndex].finished and not objective[activeIndex].finished)
   local key=i..":"..s..":"..tostring(pin)
   local E=assert(expected[key])
   local st,Y,M,W,nav,hit=sample()
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Elwynn objective changed: "..key)
   if changed[i] and pin and s=="Alliance" then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[1429])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 1415 or 1429;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guarded(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=1429;ty=targetY;side=s
    local old=AT.NQTDB.FactionSettlementHazards; local check={[0]={},[1]=old[1]}; for _,v in ipairs(old[0]) do table.insert(check[0],v) end; table.insert(check[0],{2,x-2,y-2,x+2,y+2}); AT.NQTDB.FactionSettlementHazards=check; local guardedStatus,d,a,b=sample(); assert(a==0 and b==0 and d==0 and guardedStatus~="routed","exact signed path ignored an opposing-faction guard"); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("Elwynn objective hops: 4 independently surveyed Alliance active/native directions; 160 other replay outputs and 32 guard controls unchanged")
