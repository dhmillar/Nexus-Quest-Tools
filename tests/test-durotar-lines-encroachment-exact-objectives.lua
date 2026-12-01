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

local examples={{7,835,1,2,896.4,-4819.4,15.597804069519043,1113,-4677.6,19.192232131958008,{{3117,380644,12,1},{3118,380645,8,1}}},{8,835,2,1,1113,-4677.6,19.192232131958008,896.4,-4819.4,15.597804069519043,{{3117,380644,12,1},{3118,380645,8,1}}},{9,835,1,2,896.4,-4819.4,15.597804069519043,1102.7,-4684.1,18.375869750976562,{{3117,380644,12,1},{3118,380645,8,1}}},{10,835,2,1,1102.7,-4684.1,18.375869750976562,896.4,-4819.4,15.597804069519043,{{3117,380644,12,1},{3118,380645,8,1}}},{11,835,1,2,914.2,-4816.1,14.833131790161133,1113,-4677.6,19.192232131958008,{{3117,380644,12,1},{3118,380645,8,1}}},{12,835,2,1,1113,-4677.6,19.192232131958008,914.2,-4816.1,14.833131790161133,{{3117,380644,12,1},{3118,380645,8,1}}},{13,835,1,2,920.9,-4810,14.833131790161133,1113,-4677.6,19.192232131958008,{{3117,380644,12,1},{3118,380645,8,1}}},{14,835,2,1,1113,-4677.6,19.192232131958008,920.9,-4810,14.833131790161133,{{3117,380644,12,1},{3118,380645,8,1}}},{15,835,1,2,914.2,-4816.1,14.833131790161133,1102.7,-4684.1,18.375869750976562,{{3117,380644,12,1},{3118,380645,8,1}}},{16,835,2,1,1102.7,-4684.1,18.375869750976562,914.2,-4816.1,14.833131790161133,{{3117,380644,12,1},{3118,380645,8,1}}},{17,835,1,2,920.9,-4810,14.833131790161133,1102.7,-4684.1,18.375869750976562,{{3117,380644,12,1},{3118,380645,8,1}}},{18,835,2,1,1102.7,-4684.1,18.375869750976562,920.9,-4810,14.833131790161133,{{3117,380644,12,1},{3118,380645,8,1}}},{21,835,1,2,896.4,-4819.4,15.597804069519043,1077.6,-4712.6,13.790234565734863,{{3117,380644,12,1},{3118,380645,8,1}}},{22,835,2,1,1077.6,-4712.6,13.790234565734863,896.4,-4819.4,15.597804069519043,{{3117,380644,12,1},{3118,380645,8,1}}},{23,835,1,2,914.2,-4816.1,14.833131790161133,1077.6,-4712.6,13.790234565734863,{{3117,380644,12,1},{3118,380645,8,1}}},{24,835,2,1,1077.6,-4712.6,13.790234565734863,914.2,-4816.1,14.833131790161133,{{3117,380644,12,1},{3118,380645,8,1}}},{27,835,1,2,920.9,-4810,14.833131790161133,1077.6,-4712.6,13.790234565734863,{{3117,380644,12,1},{3118,380645,8,1}}},{28,835,2,1,1077.6,-4712.6,13.790234565734863,920.9,-4810,14.833131790161133,{{3117,380644,12,1},{3118,380645,8,1}}},{35,835,1,2,896.4,-4819.4,15.597804069519043,1047.2,-4764.2,16.011024475097656,{{3117,380644,12,1},{3118,380645,8,1}}},{36,835,2,1,1047.2,-4764.2,16.011024475097656,896.4,-4819.4,15.597804069519043,{{3117,380644,12,1},{3118,380645,8,1}}},{41,837,1,4,105.3,-4663.8,33.1370964050293,366.9,-4209.2,26.06131362915039,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{42,837,4,1,366.9,-4209.2,26.06131362915039,105.3,-4663.8,33.1370964050293,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{43,837,1,3,105.3,-4663.8,33.1370964050293,375.8,-4231.2,24.53321647644043,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{44,837,3,1,375.8,-4231.2,24.53321647644043,105.3,-4663.8,33.1370964050293,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{45,837,1,4,105.3,-4663.8,33.1370964050293,373.2,-4235.3,24.124576568603516,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{46,837,4,1,373.2,-4235.3,24.124576568603516,105.3,-4663.8,33.1370964050293,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{47,837,1,3,105.3,-4663.8,33.1370964050293,347.7,-4223.5,24.03015899658203,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{48,837,3,1,347.7,-4223.5,24.03015899658203,105.3,-4663.8,33.1370964050293,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{49,837,1,4,90.3,-4483.5,43.187870025634766,366.9,-4209.2,26.06131362915039,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{50,837,4,1,366.9,-4209.2,26.06131362915039,90.3,-4483.5,43.187870025634766,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{51,837,1,3,90.3,-4483.5,43.187870025634766,385.5,-4237.8,25.16703987121582,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{52,837,3,1,385.5,-4237.8,25.16703987121582,90.3,-4483.5,43.187870025634766,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{53,837,1,4,90.3,-4483.5,43.187870025634766,373.2,-4235.3,24.124576568603516,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{54,837,4,1,373.2,-4235.3,24.124576568603516,90.3,-4483.5,43.187870025634766,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{59,837,2,4,119.1,-4483.7,39.1448974609375,366.9,-4209.2,26.06131362915039,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{60,837,4,2,366.9,-4209.2,26.06131362915039,119.1,-4483.7,39.1448974609375,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{61,837,1,3,90.3,-4483.5,43.187870025634766,347.7,-4223.5,24.03015899658203,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{62,837,3,1,347.7,-4223.5,24.03015899658203,90.3,-4483.5,43.187870025634766,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{63,837,2,3,119.1,-4483.7,39.1448974609375,385.5,-4237.8,25.16703987121582,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{64,837,3,2,385.5,-4237.8,25.16703987121582,119.1,-4483.7,39.1448974609375,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{67,837,2,4,119.1,-4483.7,39.1448974609375,373.2,-4235.3,24.124576568603516,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{68,837,4,2,373.2,-4235.3,24.124576568603516,119.1,-4483.7,39.1448974609375,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{71,837,2,3,119.1,-4483.7,39.1448974609375,347.7,-4223.5,24.03015899658203,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{72,837,3,2,347.7,-4223.5,24.03015899658203,119.1,-4483.7,39.1448974609375,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{75,837,1,2,105.3,-4663.8,33.1370964050293,120.3,-4475.3,38.21897888183594,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}},{76,837,2,1,120.3,-4475.3,38.21897888183594,105.3,-4663.8,33.1370964050293,{{3111,380987,4,1},{3112,380988,4,1},{3113,380989,4,1},{3114,380990,4,1}}}}

-- Official 71139 observation pairs: player kill-credit poses, not claimed creature spawns.
local expected={["7:Alliance:false"]={"routed",59.018618905473,15,14,835,false},
["7:Alliance:true"]={"routed",286.33287960199,39,62,-1,true},
["8:Alliance:false"]={"provider_missing",0,0,0,835,false},
["8:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["9:Alliance:false"]={"routed",286.33287960199,39,62,835,true},
["9:Alliance:true"]={"routed",286.33287960199,39,62,-1,true},
["10:Alliance:false"]={"routed",286.33287960199,49,62,835,true},
["10:Alliance:true"]={"routed",286.33287960199,49,62,-1,true},
["11:Alliance:false"]={"routed",43.098220895522,11,10,835,false},
["11:Alliance:true"]={"routed",270.41248159204,43,58,-1,true},
["12:Alliance:false"]={"provider_missing",0,0,0,835,false},
["12:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["13:Alliance:false"]={"arrival",0,0,0,835,false},
["13:Alliance:true"]={"routed",259.15505671642,45,56,-1,true},
["14:Alliance:false"]={"provider_missing",0,0,0,835,false},
["14:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["15:Alliance:false"]={"routed",270.41248159204,43,58,835,true},
["15:Alliance:true"]={"routed",270.41248159204,43,58,-1,true},
["16:Alliance:false"]={"routed",270.41248159204,49,58,835,true},
["16:Alliance:true"]={"routed",270.41248159204,49,58,-1,true},
["17:Alliance:false"]={"routed",259.15505671642,45,56,835,true},
["17:Alliance:true"]={"routed",259.15505671642,45,56,-1,true},
["18:Alliance:false"]={"routed",259.15505671642,49,56,835,true},
["18:Alliance:true"]={"routed",259.15505671642,49,56,-1,true},
["21:Alliance:false"]={"routed",59.018618905473,15,14,835,false},
["21:Alliance:true"]={"offmesh",0,0,0,-1,false},
["22:Alliance:false"]={"provider_missing",0,0,0,835,false},
["22:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["23:Alliance:false"]={"routed",43.098220895522,11,10,835,false},
["23:Alliance:true"]={"offmesh",0,0,0,-1,false},
["24:Alliance:false"]={"provider_missing",0,0,0,835,false},
["24:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["27:Alliance:false"]={"arrival",0,0,0,835,false},
["27:Alliance:true"]={"offmesh",0,0,0,-1,false},
["28:Alliance:false"]={"provider_missing",0,0,0,835,false},
["28:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["35:Alliance:false"]={"routed",59.018618905473,15,14,835,false},
["35:Alliance:true"]={"offmesh",0,0,0,-1,false},
["36:Alliance:false"]={"provider_missing",0,0,0,835,false},
["36:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["41:Alliance:false"]={"routed",2605.208039801,41,580,837,true},
["41:Alliance:true"]={"routed",2605.208039801,41,580,-1,true},
["42:Alliance:false"]={"routed",2605.208039801,39,580,837,true},
["42:Alliance:true"]={"routed",2605.208039801,39,580,-1,true},
["43:Alliance:false"]={"routed",2587.3561631841,41,578,837,true},
["43:Alliance:true"]={"routed",2587.3561631841,41,578,-1,true},
["44:Alliance:false"]={"routed",2587.3561631841,39,578,837,true},
["44:Alliance:true"]={"routed",2587.3561631841,39,578,-1,true},
["45:Alliance:false"]={"routed",2596.6821094527,41,582,837,true},
["45:Alliance:true"]={"routed",2596.6821094527,41,582,-1,true},
["46:Alliance:false"]={"routed",2596.6821094527,43,582,837,true},
["46:Alliance:true"]={"routed",2596.6821094527,43,582,-1,true},
["47:Alliance:false"]={"routed",2622.4941850746,41,586,837,true},
["47:Alliance:true"]={"routed",2622.4941850746,41,586,-1,true},
["48:Alliance:false"]={"routed",2622.4941850746,39,586,837,true},
["48:Alliance:true"]={"routed",2622.4941850746,39,586,-1,true},
["49:Alliance:false"]={"provider_missing",0,0,0,837,false},
["49:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["50:Alliance:false"]={"routed",379.4552199005,39,68,837,false},
["50:Alliance:true"]={"routed",390.71264477612,41,70,-1,true},
["51:Alliance:false"]={"provider_missing",0,0,0,837,false},
["51:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["52:Alliance:false"]={"routed",377.52374129353,39,70,837,false},
["52:Alliance:true"]={"routed",393.44413930348,39,74,-1,true},
["53:Alliance:false"]={"provider_missing",0,0,0,837,false},
["53:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["54:Alliance:false"]={"routed",361.60334328358,39,66,837,false},
["54:Alliance:true"]={"routed",377.52374129353,39,70,-1,true},
["59:Alliance:false"]={"provider_missing",0,0,0,837,false},
["59:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["60:Alliance:false"]={"routed",2668.0896159204,39,590,837,false},
["60:Alliance:true"]={"routed",372.8607681592,39,68,-1,true},
["61:Alliance:false"]={"provider_missing",0,0,0,837,false},
["61:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["62:Alliance:false"]={"routed",353.64314427861,39,64,837,false},
["62:Alliance:true"]={"routed",360.2375960199,39,64,-1,true},
["63:Alliance:false"]={"provider_missing",0,0,0,837,false},
["63:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["64:Alliance:false"]={"routed",2645.5747661692,39,586,837,false},
["64:Alliance:true"]={"routed",361.60334328358,39,66,-1,true},
["67:Alliance:false"]={"provider_missing",0,0,0,837,false},
["67:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["68:Alliance:false"]={"routed",2659.5636855721,43,592,837,false},
["68:Alliance:true"]={"routed",345.68294527363,39,62,-1,true},
["71:Alliance:false"]={"provider_missing",0,0,0,837,false},
["71:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["72:Alliance:false"]={"routed",2685.375761194,39,596,837,false},
["72:Alliance:true"]={"routed",347.04869253731,39,64,-1,true},
["75:Alliance:false"]={"routed",2825.59640199,41,642,837,true},
["75:Alliance:true"]={"routed",2825.59640199,41,642,-1,true},
["76:Alliance:false"]={"routed",2825.59640199,39,642,837,true},
["76:Alliance:true"]={"routed",2825.59640199,39,642,-1,true},
["7:Horde:false"]={"routed",59.018618905473,15,14,835,false},
["7:Horde:true"]={"routed",286.33287960199,39,62,-1,true},
["8:Horde:false"]={"routed",304.78585760441,36,38,835,true},
["8:Horde:true"]={"routed",304.78585760441,36,38,-1,true},
["9:Horde:false"]={"routed",286.33287960199,39,62,835,true},
["9:Horde:true"]={"routed",286.33287960199,39,62,-1,true},
["10:Horde:false"]={"routed",286.33287960199,49,62,835,true},
["10:Horde:true"]={"routed",286.33287960199,49,62,-1,true},
["11:Horde:false"]={"routed",43.098220895522,11,10,835,false},
["11:Horde:true"]={"routed",270.41248159204,43,58,-1,true},
["12:Horde:false"]={"routed",288.31533157812,32,36,835,true},
["12:Horde:true"]={"routed",288.31533157812,32,36,-1,true},
["13:Horde:false"]={"arrival",0,0,0,835,false},
["13:Horde:true"]={"routed",259.15505671642,45,56,-1,true},
["14:Horde:false"]={"routed",282.91715434085,32,42,835,true},
["14:Horde:true"]={"routed",282.91715434085,32,42,-1,true},
["15:Horde:false"]={"routed",270.41248159204,43,58,835,true},
["15:Horde:true"]={"routed",270.41248159204,43,58,-1,true},
["16:Horde:false"]={"routed",270.41248159204,49,58,835,true},
["16:Horde:true"]={"routed",270.41248159204,49,58,-1,true},
["17:Horde:false"]={"routed",259.15505671642,45,56,835,true},
["17:Horde:true"]={"routed",259.15505671642,45,56,-1,true},
["18:Horde:false"]={"routed",259.15505671642,49,56,835,true},
["18:Horde:true"]={"routed",259.15505671642,49,56,-1,true},
["21:Horde:false"]={"routed",59.018618905473,15,14,835,false},
["21:Horde:true"]={"offmesh",0,0,0,-1,false},
["22:Horde:false"]={"routed",255.02291522681,28,30,835,true},
["22:Horde:true"]={"routed",255.02291522681,28,30,-1,true},
["23:Horde:false"]={"routed",43.098220895522,11,10,835,false},
["23:Horde:true"]={"offmesh",0,0,0,-1,false},
["24:Horde:false"]={"routed",238.55238627159,24,28,835,true},
["24:Horde:true"]={"routed",238.55238627159,24,28,-1,true},
["27:Horde:false"]={"arrival",0,0,0,835,false},
["27:Horde:true"]={"offmesh",0,0,0,-1,false},
["28:Horde:false"]={"routed",233.15421196324,28,32,835,true},
["28:Horde:true"]={"routed",233.15421196324,28,32,-1,true},
["35:Horde:false"]={"routed",59.018618905473,15,14,835,false},
["35:Horde:true"]={"offmesh",0,0,0,-1,false},
["36:Horde:false"]={"routed",191.73479548447,22,24,835,true},
["36:Horde:true"]={"routed",191.73479548447,22,24,-1,true},
["41:Horde:false"]={"routed",571.86574328358,43,118,837,true},
["41:Horde:true"]={"routed",571.86574328358,43,118,-1,true},
["42:Horde:false"]={"routed",571.86574328358,39,118,837,true},
["42:Horde:true"]={"routed",571.86574328358,39,118,-1,true},
["43:Horde:false"]={"routed",551.2823721393,43,112,837,true},
["43:Horde:true"]={"routed",551.2823721393,43,112,-1,true},
["44:Horde:false"]={"routed",551.2823721393,39,112,837,true},
["44:Horde:true"]={"routed",551.2823721393,39,112,-1,true},
["45:Horde:false"]={"routed",540.02494726368,43,110,837,true},
["45:Horde:true"]={"routed",540.02494726368,43,110,-1,true},
["46:Horde:false"]={"routed",540.02494726368,39,110,837,true},
["46:Horde:true"]={"routed",540.02494726368,39,110,-1,true},
["47:Horde:false"]={"routed",546.05366766169,43,114,837,true},
["47:Horde:true"]={"routed",546.05366766169,43,114,-1,true},
["48:Horde:false"]={"routed",546.05366766169,39,114,837,true},
["48:Horde:true"]={"routed",546.05366766169,39,114,-1,true},
["49:Horde:false"]={"routed",401.29524370663,6,20,837,true},
["49:Horde:true"]={"routed",401.29524370663,6,20,-1,true},
["50:Horde:false"]={"routed",379.4552199005,39,68,837,false},
["50:Horde:true"]={"routed",390.71264477612,41,70,-1,true},
["51:Horde:false"]={"routed",401.02642246631,10,32,837,true},
["51:Horde:true"]={"routed",401.02642246631,10,32,-1,true},
["52:Horde:false"]={"routed",377.52374129353,39,70,837,false},
["52:Horde:true"]={"routed",393.44413930348,39,74,-1,true},
["53:Horde:false"]={"routed",390.23662907506,10,24,837,true},
["53:Horde:true"]={"routed",390.23662907506,10,24,-1,true},
["54:Horde:false"]={"routed",361.60334328358,39,66,837,false},
["54:Horde:true"]={"routed",377.52374129353,39,70,-1,true},
["59:Horde:false"]={"routed",389.2470562703,14,32,837,true},
["59:Horde:true"]={"routed",389.2470562703,14,32,-1,true},
["60:Horde:false"]={"routed",637.47881393035,39,132,837,false},
["60:Horde:true"]={"routed",372.8607681592,39,68,-1,true},
["61:Horde:false"]={"routed",374.538008653,10,24,837,true},
["61:Horde:true"]={"routed",374.538008653,10,24,-1,true},
["62:Horde:false"]={"routed",353.64314427861,39,64,837,false},
["62:Horde:true"]={"routed",360.2375960199,39,64,-1,true},
["63:Horde:false"]={"routed",379.21514335716,16,26,837,true},
["63:Horde:true"]={"routed",379.21514335716,16,26,-1,true},
["64:Horde:false"]={"routed",612.23246965174,39,124,837,false},
["64:Horde:true"]={"routed",361.60334328358,39,66,-1,true},
["67:Horde:false"]={"routed",368.42534117913,16,30,837,true},
["67:Horde:true"]={"routed",368.42534117913,16,30,-1,true},
["68:Horde:false"]={"routed",605.63801791045,39,124,837,false},
["68:Horde:true"]={"routed",345.68294527363,39,62,-1,true},
["71:Horde:false"]={"routed",362.48981828773,14,34,837,true},
["71:Horde:true"]={"routed",362.48981828773,14,34,-1,true},
["72:Horde:false"]={"routed",611.66673830846,39,128,837,false},
["72:Horde:true"]={"routed",347.04869253731,39,64,-1,true},
["75:Horde:false"]={"routed",272.343960199,43,56,837,true},
["75:Horde:true"]={"routed",272.343960199,43,56,-1,true},
["76:Horde:false"]={"routed",272.343960199,45,56,837,true},
["76:Horde:true"]={"routed",272.343960199,45,56,-1,true}}
local changed={[8]=true,[12]=true,[14]=true,[22]=true,[24]=true,[28]=true,[36]=true,[49]=true,[51]=true,[53]=true,[59]=true,[61]=true,[63]=true,[67]=true,[71]=true}
m,tm,mapShown,world=1411,1411,1411,1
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
 assert(found,"exact Durotar guard record missing")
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
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Durotar objective changed: "..key)
   if changed[i] and pin and s=="Horde" then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[1411])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 1414 or 1411;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
     guarded(q,srcX,srcY,targetX,targetY)
    end
    clientBuild="71139"; indoors=false; instance=false; z=srcZ;m=1411;ty=targetY;side=s
    local old=AT.NQTDB.FactionSettlementHazards; local check={[1]={},[0]=old[0]}; for _,v in ipairs(old[1]) do table.insert(check[1],v) end; table.insert(check[1],{1,x-2,y-2,x+2,y+2}); AT.NQTDB.FactionSettlementHazards=check; local guardedStatus,d,a,b=sample(); assert(a==0 and b==0 and d==0 and guardedStatus~="routed","exact signed path ignored an opposing-faction guard"); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("Durotar objective hops: 15 independently surveyed Horde active/native directions; 154 other replay outputs and 120 guard controls unchanged")
